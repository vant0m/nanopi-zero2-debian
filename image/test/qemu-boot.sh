#!/usr/bin/env bash
# Boot the image's Debian system in QEMU, without a board (J3).
#
# Usage: image/test/qemu-boot.sh [IMAGE.img.xz]   (default: the newest in out/image/)
#
# QEMU cannot run the board's U-Boot, so this starts the image's own kernel
# and initramfs (from /boot) on QEMU's "virt" machine with a Cortex-A53, the
# image as its disk, 512 MiB larger than the image (KVM instead when the host
# is arm64 and allows it), with root= from extlinux.conf as U-Boot passes it.
# It checks that:
#   - the board's kernel command line does not make the USB serial gadget
#     /dev/console (QEMU has no USB device port to show that hang),
#   - the files keep their owners: the user's home is the user's,
#     /etc/shadow the group shadow's, the overlay root's (v0.1.0's image,
#     built on a CI runner, had every file root's),
#   - root= names the root partition by the PARTUUID it has on the disk,
#   - the first-boot service grows it and creates the SSH host keys,
#   - systemd reaches the login prompt,
#   - SSH answers on the network,
#   - the first boot gave the partition a new PARTUUID, and extlinux.conf,
#     /etc/default/u-boot and /etc/fstab name it,
#   - a second boot finds the root by that new PARTUUID, without running the
#     first-boot service again.
#
# Needs: qemu-system-aarch64, xz, debugfs and e2fsck (e2fsprogs), sfdisk, python3.
set -euo pipefail

ROOT=$(cd "$(dirname "${BASH_SOURCE[0]}")/../.." && pwd)
# shellcheck source=lib/common.sh
. "$ROOT/lib/common.sh"

need_tools qemu-system-aarch64 xz debugfs e2fsck sfdisk python3 timeout
IMAGE=${1:-$(find "${OUT_DIR:-$ROOT/out}/image" -name '*.img.xz' -printf '%T@ %p\n' 2>/dev/null | sort -n | tail -1 | cut -d' ' -f2-)}
[[ -n $IMAGE && -f $IMAGE ]] || die "no image: run image/mk-image.sh, or give one"

work=$(mktemp -d)
qemu_pid=
stop_qemu() {
	if [[ -n $qemu_pid ]]; then
		kill "$qemu_pid" 2>/dev/null || true
		wait "$qemu_pid" 2>/dev/null || true
		qemu_pid=
	fi
}
cleanup() {
	stop_qemu
	rm -rf "$work"
}
trap cleanup EXIT
failures=0
pass() { printf '  \033[1;32mok\033[0m   %s\n' "$*"; }
fail() {
	printf '  \033[1;31mFAIL\033[0m %s\n' "$*"
	failures=$((failures + 1))
}

# read_root: copies partition 1 of the disk to $work/part.ext4, with its
# journal replayed (QEMU is stopped without unmounting it), and sets
# partuuid (lower case, as U-Boot prints it) and cmdline (extlinux.conf's
# first append line).
read_root() {
	local start
	start=$(sfdisk -J "$work/disk.img" 2>/dev/null | python3 -c 'import json,sys; print(json.load(sys.stdin)["partitiontable"]["partitions"][0]["start"])')
	dd if="$work/disk.img" of="$work/part.ext4" bs=512 skip="$start" conv=sparse status=none
	e2fsck -p "$work/part.ext4" >/dev/null 2>&1 || true
	debugfs -R 'cat /boot/extlinux/extlinux.conf' "$work/part.ext4" >"$work/extlinux.conf" 2>/dev/null || true
	cmdline=$(sed -n '/^[[:space:]]*append[[:space:]]/{s/^[[:space:]]*append[[:space:]]*//;p;q}' "$work/extlinux.conf")
	# (sfdisk warns that the disk is larger than its GPT says: QEMU's 512 MiB.)
	partuuid=$(sfdisk --part-uuid "$work/disk.img" 1 2>/dev/null)
	partuuid=${partuuid,,}
}

# owner PATH: "uid gid" of PATH in $work/part.ext4.
owner() {
	debugfs -R "stat $1" "$work/part.ext4" 2>/dev/null | sed -n 's/^User: *\([0-9]*\) *Group: *\([0-9]*\).*/\1 \2/p'
}

# root_arg: the root= word of cmdline.
root_arg() {
	local word
	for word in $cmdline; do
		if [[ $word == root=* ]]; then echo "$word"; fi
	done
}

# boot CONSOLE_LOG ROOT_ARG: starts QEMU and waits for the login prompt (or
# QEMU's end), at most 15 minutes.
boot() {
	qemu-system-aarch64 -M virt "${accel[@]}" -smp 4 -m 2048 -nographic -no-reboot \
		-kernel "$work/vmlinuz" -initrd "$work/initrd" \
		-append "$2 rootwait console=ttyAMA0 panic=-1" \
		-drive if=none,file="$work/disk.img",format=raw,id=disk -device virtio-blk-device,drive=disk \
		-netdev user,id=net,hostfwd=tcp:127.0.0.1:10022-:22 -device virtio-net-device,netdev=net \
		>"$1" 2>&1 </dev/null &
	qemu_pid=$!
	local deadline=$((SECONDS + 900))
	until grep -aq ' login: ' "$1" || ! kill -0 "$qemu_pid" 2>/dev/null || ((SECONDS > deadline)); do
		sleep 5
	done
}

show_console() { # CONSOLE_LOG
	log "Console (last 40 lines)"
	tail -40 "$1" | tr -d '\r' | sed 's/^/  /'
}

log "Preparing $(basename "$IMAGE")"
xz -dc "$IMAGE" >"$work/disk.img"
truncate -s +512M "$work/disk.img"
read_root
# Kernel and initramfs, read from partition 1 without mounting it.
vmlinuz=$(debugfs -R 'ls -p /boot' "$work/part.ext4" 2>/dev/null | tr '/' '\n' | grep -m1 '^vmlinuz-')
initrd=$(debugfs -R 'ls -p /boot' "$work/part.ext4" 2>/dev/null | tr '/' '\n' | grep -m1 '^initrd.img-')
[[ -n $vmlinuz && -n $initrd ]] || die "no kernel or initramfs in /boot"
debugfs -R "dump /boot/$vmlinuz $work/vmlinuz" "$work/part.ext4" >/dev/null 2>&1
debugfs -R "dump /boot/$initrd $work/initrd" "$work/part.ext4" >/dev/null 2>&1

# The first user (uid 1000 and up) and its home, from /etc/passwd.
read -r user uid home < <(debugfs -R 'cat /etc/passwd' "$work/part.ext4" 2>/dev/null |
	awk -F: '$3 >= 1000 && $3 < 60000 { print $1, $3, $6; exit }') || true
read -r home_uid _ <<<"$(owner "${home:-/nonexistent}")"
read -r _ shadow_gid <<<"$(owner /etc/shadow)"
overlay_owner=$(owner /usr/local/sbin/nanopi-firstboot)
if [[ -n ${uid:-} && ${home_uid:-} == "$uid" && ${shadow_gid:-0} != 0 && $overlay_owner == "0 0" ]]; then
	pass "owners kept: $home is $user's, /etc/shadow group $shadow_gid, the overlay root's"
else
	fail "owners lost: ${home:-no home} is uid ${home_uid:-?} (${user:-no user} is ${uid:-?}), /etc/shadow group ${shadow_gid:-?}, /usr/local/sbin/nanopi-firstboot ${overlay_owner:-?}"
fi
rm -f "$work/part.ext4"

# QEMU boots with its own console below; the board uses extlinux.conf's.
if [[ -z $cmdline ]]; then
	fail "no kernel command line in /boot/extlinux/extlinux.conf"
elif console=$(check_board_console "$cmdline"); then
	pass "/dev/console on the board is $console, not the USB serial gadget"
else
	fail "/dev/console on the board would be $console: init would hang without a computer on the USB-C port"
fi
first_root=$(root_arg)
first_partuuid=$partuuid
if [[ $first_root == "root=PARTUUID=$partuuid" ]]; then
	pass "extlinux.conf: $first_root, the root partition's"
else
	fail "extlinux.conf has ${first_root:-no root=}, the root partition is PARTUUID=$partuuid"
fi

read -ra accel <<<"$(qemu_accel)"
log "First boot of $vmlinuz in QEMU (${accel[*]}; emulated, it takes a few minutes)"
boot "$work/console.log" "${first_root:-root=PARTUUID=$partuuid}"

if grep -aq 'nanopi-firstboot: growing' "$work/console.log"; then
	pass "first boot: root partition grown"
else
	fail "first boot did not grow the root partition"
fi
if grep -aq 'nanopi-firstboot: new PARTUUID' "$work/console.log"; then
	pass "first boot: $(grep -a -m1 -o 'new PARTUUID .*' "$work/console.log" | tr -d '\r')"
else
	fail "first boot did not give the root partition a new PARTUUID"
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
stop_qemu
if ((failures)); then
	show_console "$work/console.log"
	die "$failures check(s) failed"
fi

log "After the first boot"
read_root
second_root=$(root_arg)
if [[ $partuuid != "$first_partuuid" && $second_root == "root=PARTUUID=$partuuid" ]]; then
	pass "extlinux.conf: $second_root, the partition's new PARTUUID"
else
	fail "extlinux.conf has ${second_root:-no root=}, the partition is PARTUUID=$partuuid (PARTUUID=$first_partuuid before)"
fi
for f in /etc/default/u-boot /etc/fstab; do
	debugfs -R "cat $f" "$work/part.ext4" >"$work/file" 2>/dev/null || true
	if grep -q "^[^#]*PARTUUID=$partuuid" "$work/file" && ! grep -q "$first_partuuid" "$work/file"; then
		pass "$f names PARTUUID=$partuuid"
	else
		fail "$f does not name PARTUUID=$partuuid: $(grep -v '^#' "$work/file" | grep -m1 'root\|/' || true)"
	fi
done
rm -f "$work/part.ext4" "$work/file"

log "Second boot, with ${second_root:-root=PARTUUID=$partuuid}"
boot "$work/console2.log" "${second_root:-root=PARTUUID=$partuuid}"
if grep -aq ' login: ' "$work/console2.log"; then
	pass "second boot: login prompt, root found by the new PARTUUID"
else
	fail "second boot: no login prompt"
fi
if grep -aq 'nanopi-firstboot:' "$work/console2.log"; then
	fail "second boot: the first-boot service ran again"
else
	pass "second boot: the first-boot service did not run again"
fi
stop_qemu

if ((failures)); then
	show_console "$work/console2.log"
	die "$failures check(s) failed"
fi
grep -aE 'Failed to start|FAILED' "$work/console.log" "$work/console2.log" | tr -d '\r' | sed 's/^/  note: /' || true
log "All checks passed"
