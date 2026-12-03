#!/usr/bin/env bash
# Check the diagnostic image's Linux side in QEMU, without a board.
#
# Usage: image/test/qemu-diag.sh [IMAGE.img.xz]  (default: the newest diag image)
#
# QEMU cannot run U-Boot's script, so this boots the image's kernel and
# initramfs as variant 1 would (root=PARTUUID= of partition 2, as the script
# passes it), with the image as the disk, and checks that
# the initramfs and then the system write their logs to the DIAG partition,
# and that the system reboots afterwards.
set -euo pipefail

ROOT=$(cd "$(dirname "${BASH_SOURCE[0]}")/../.." && pwd)
# shellcheck source=lib/common.sh
. "$ROOT/lib/common.sh"

need_tools qemu-system-aarch64 xz debugfs mcopy sfdisk timeout
IMAGE=${1:-$(find "${OUT_DIR:-$ROOT/out}/image" -name 'nanopi-zero2-diag-*.img.xz' -printf '%T@ %p\n' 2>/dev/null | sort -n | tail -1 | cut -d' ' -f2-)}
[[ -n $IMAGE && -f $IMAGE ]] || die "no diagnostic image: run image/mk-diag-image.sh, or give one"

work=$(mktemp -d)
trap 'rm -rf "$work"' EXIT
failures=0
pass() { printf '  \033[1;32mok\033[0m   %s\n' "$*"; }
fail() {
	printf '  \033[1;31mFAIL\033[0m %s\n' "$*"
	failures=$((failures + 1))
}

log "Preparing $(basename "$IMAGE")"
xz -dc "$IMAGE" >"$work/disk.img"
# Partition 2 starts at 80 MiB (image/mk-diag-image.sh).
dd if="$work/disk.img" of="$work/root.ext4" bs=1M skip=80 status=none
vmlinuz=$(debugfs -R 'ls -p /boot' "$work/root.ext4" 2>/dev/null | tr '/' '\n' | grep -m1 '^vmlinuz-')
initrd=$(debugfs -R 'ls -p /boot' "$work/root.ext4" 2>/dev/null | tr '/' '\n' | grep -m1 '^initrd.img-')
debugfs -R "dump /boot/$vmlinuz $work/vmlinuz" "$work/root.ext4" >/dev/null 2>&1
debugfs -R "dump /boot/$initrd $work/initrd" "$work/root.ext4" >/dev/null 2>&1
rm -f "$work/root.ext4"
# U-Boot's "part uuid" prints it in lower case.
partuuid=$(sfdisk --part-uuid "$work/disk.img" 2)
partuuid=${partuuid,,}

# QEMU boots with its own console below; the board uses boot.scr's.
fat="$work/disk.img@@16M"
# Files are copied out of the FAT before being searched: "mtype | grep -q"
# fails under pipefail when grep stops reading early.
fatcopy() { # NAME: copy ::/NAME to $work/NAME, empty if missing
	mcopy -n -i "$fat" "::/$1" "$work/$1" 2>/dev/null || : >"$work/$1"
}
fatcopy boot.scr
cmdline=$(sed -n '/^setenv bootargs "/{s/^setenv bootargs "//;s/"$//;p;q}' "$work/boot.scr")
if [[ -z $cmdline ]]; then
	fail "no kernel command line in boot.scr"
elif console=$(check_board_console "$cmdline"); then
	pass "/dev/console on the board is $console, not the USB serial gadget"
else
	fail "/dev/console on the board would be $console: init would hang without a computer on the USB-C port"
fi
# shellcheck disable=SC2016 # U-Boot's variables, not the shell's
if [[ $cmdline == '${diag_rootarg} '* ]] && grep -qF 'setenv diag_rootarg root=PARTUUID=${diag_root}' "$work/boot.scr"; then
	pass "boot.scr passes the root file system by its partition UUID"
else
	fail "boot.scr does not pass root=PARTUUID=: a system on the eMMC labelled rootfs could be mounted instead"
fi

read -ra accel <<<"$(qemu_accel)"
log "Booting variant 1 in QEMU (${accel[*]}), until it reboots"
timeout 900 qemu-system-aarch64 -M virt "${accel[@]}" -smp 4 -m 2048 -nographic -no-reboot \
	-kernel "$work/vmlinuz" -initrd "$work/initrd" \
	-append "root=PARTUUID=$partuuid rootwait panic=10 console=ttyAMA0 diag.variant=1" \
	-drive if=none,file="$work/disk.img",format=raw,id=disk -device virtio-blk-device,drive=disk \
	-netdev user,id=net -device virtio-net-device,netdev=net \
	>"$work/console.log" 2>&1 </dev/null || true

fatcopy v1-initramfs.txt
fatcopy v1-system.txt
if grep -q 'Linux version' "$work/v1-initramfs.txt"; then
	pass "initramfs wrote v1-initramfs.txt (kernel log)"
else
	fail "no kernel log from the initramfs"
fi
if grep -q '===== journalctl -b' "$work/v1-system.txt"; then
	pass "system wrote v1-system.txt (log, journal, report)"
else
	fail "no log from the system"
fi
if sed -n '/^===== microSD read test/,/^===== dmesg/p' "$work/v1-system.txt" | grep -c ' copied, ' >/dev/null; then
	pass "system ran the read test of the boot disk"
else
	fail "no read test in v1-system.txt"
fi
if grep -aqE 'reboot: Restarting system|Reached target.*Reboot' "$work/console.log"; then
	pass "the system rebooted afterwards"
else
	fail "the system did not reboot"
fi

if ((failures)); then
	tail -30 "$work/console.log" | tr -d '\r' | sed 's/^/  /'
	die "$failures check(s) failed"
fi
log "All checks passed"
