#!/usr/bin/env bash
# Boot the image's Debian system in QEMU, without a board (J3).
#
# Usage: image/test/qemu-boot.sh [IMAGE.img.xz]   (default: the newest in out/image/)
#
# QEMU cannot run the board's U-Boot, so this starts the image's own kernel
# and initramfs (from /boot) on QEMU's "virt" machine with a Cortex-A53, the
# image as its disk, 512 MiB larger than the image (KVM instead when the host
# is arm64 and allows it). It checks that:
#   - the board's kernel command line does not make the USB serial gadget
#     /dev/console (QEMU has no USB device port to show that hang),
#   - the root file system is found by its label and mounted,
#   - the first-boot service grows it and creates the SSH host keys,
#   - systemd reaches the login prompt,
#   - SSH answers on the network.
#
# Needs: qemu-system-aarch64, xz, debugfs (e2fsprogs), sfdisk, python3.
set -euo pipefail

ROOT=$(cd "$(dirname "${BASH_SOURCE[0]}")/../.." && pwd)
# shellcheck source=lib/common.sh
. "$ROOT/lib/common.sh"

need_tools qemu-system-aarch64 xz debugfs sfdisk python3 timeout
IMAGE=${1:-$(find "${OUT_DIR:-$ROOT/out}/image" -name '*.img.xz' -printf '%T@ %p\n' 2>/dev/null | sort -n | tail -1 | cut -d' ' -f2-)}
[[ -n $IMAGE && -f $IMAGE ]] || die "no image: run image/mk-image.sh, or give one"

work=$(mktemp -d)
qemu_pid=
cleanup() {
	[[ -n $qemu_pid ]] && kill "$qemu_pid" 2>/dev/null || true
	rm -rf "$work"
}
trap cleanup EXIT
failures=0
pass() { printf '  \033[1;32mok\033[0m   %s\n' "$*"; }
fail() {
	printf '  \033[1;31mFAIL\033[0m %s\n' "$*"
	failures=$((failures + 1))
}

log "Preparing $(basename "$IMAGE")"
xz -dc "$IMAGE" >"$work/disk.img"
truncate -s +512M "$work/disk.img"
# Kernel and initramfs, read from partition 1 without mounting it.
start=$(sfdisk -J "$work/disk.img" 2>/dev/null | python3 -c 'import json,sys; print(json.load(sys.stdin)["partitiontable"]["partitions"][0]["start"])')
dd if="$work/disk.img" of="$work/part.ext4" bs=512 skip="$start" status=none
vmlinuz=$(debugfs -R 'ls -p /boot' "$work/part.ext4" 2>/dev/null | tr '/' '\n' | grep -m1 '^vmlinuz-')
initrd=$(debugfs -R 'ls -p /boot' "$work/part.ext4" 2>/dev/null | tr '/' '\n' | grep -m1 '^initrd.img-')
[[ -n $vmlinuz && -n $initrd ]] || die "no kernel or initramfs in /boot"
debugfs -R "dump /boot/$vmlinuz $work/vmlinuz" "$work/part.ext4" >/dev/null 2>&1
debugfs -R "dump /boot/$initrd $work/initrd" "$work/part.ext4" >/dev/null 2>&1
debugfs -R 'cat /boot/extlinux/extlinux.conf' "$work/part.ext4" >"$work/extlinux.conf" 2>/dev/null || true
rm -f "$work/part.ext4"

# QEMU boots with its own console below; the board uses extlinux.conf's.
cmdline=$(sed -n '/^[[:space:]]*append[[:space:]]/{s/^[[:space:]]*append[[:space:]]*//;p;q}' "$work/extlinux.conf")
if [[ -z $cmdline ]]; then
	fail "no kernel command line in /boot/extlinux/extlinux.conf"
elif console=$(check_board_console "$cmdline"); then
	pass "/dev/console on the board is $console, not the USB serial gadget"
else
	fail "/dev/console on the board would be $console: init would hang without a computer on the USB-C port"
fi

read -ra accel <<<"$(qemu_accel)"
log "Booting $vmlinuz in QEMU (${accel[*]}; emulated, it takes a few minutes)"
qemu-system-aarch64 -M virt "${accel[@]}" -smp 4 -m 2048 -nographic -no-reboot \
	-kernel "$work/vmlinuz" -initrd "$work/initrd" \
	-append "root=LABEL=rootfs rootwait console=ttyAMA0 panic=-1" \
	-drive if=none,file="$work/disk.img",format=raw,id=disk -device virtio-blk-device,drive=disk \
	-netdev user,id=net,hostfwd=tcp:127.0.0.1:10022-:22 -device virtio-net-device,netdev=net \
	>"$work/console.log" 2>&1 </dev/null &
qemu_pid=$!

# Wait for the login prompt (or QEMU's end), at most 15 minutes.
deadline=$((SECONDS + 900))
until grep -aq ' login: ' "$work/console.log" || ! kill -0 "$qemu_pid" 2>/dev/null || ((SECONDS > deadline)); do
	sleep 5
done

if grep -aq 'nanopi-firstboot: growing' "$work/console.log"; then
	pass "first boot: root partition grown"
else
	fail "first boot did not grow the root partition"
fi
if grep -aq 'nanopi-firstboot: creating SSH host keys' "$work/console.log"; then
	pass "first boot: SSH host keys created"
else
	fail "first boot did not create SSH host keys"
fi
if grep -aq ' login: ' "$work/console.log"; then
	pass "login prompt: $(grep -a -m1 ' login: ' "$work/console.log" | tr -d '\r')"
else
	fail "no login prompt"
fi
if timeout 20 bash -c 'exec 3<>/dev/tcp/127.0.0.1/10022 && head -c 7 <&3' 2>/dev/null | grep -q 'SSH-2.0'; then
	pass "SSH answers"
else
	fail "SSH does not answer"
fi

if ((failures)); then
	log "Console (last 40 lines)"
	tail -40 "$work/console.log" | tr -d '\r' | sed 's/^/  /'
	die "$failures check(s) failed"
fi
grep -aE 'Failed to start|FAILED' "$work/console.log" | tr -d '\r' | sed 's/^/  note: /' || true
log "All checks passed"
