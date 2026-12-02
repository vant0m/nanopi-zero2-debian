#!/usr/bin/env bash
# Check the kernel built by kernel/build.sh without a board (J2).
#
# Usage: kernel/test/smoke.sh
#
# 1. The packages hold what the board needs (Wi-Fi module, firmware loader
#    path, device tree).
# 2. The board's device tree has our patches: PCIe and its PHY enabled, the
#    ramoops region.
# 3. The kernel boots in QEMU on a Cortex-A53 and reaches userspace (a tiny
#    static /init, kernel/test/init.c).
#
# Needs: qemu-system-aarch64, dtc (device-tree-compiler), cpio, gzip.
set -euo pipefail

ROOT=$(cd "$(dirname "${BASH_SOURCE[0]}")/../.." && pwd)
# shellcheck source=versions.env source-path=SCRIPTDIR/../..
. "$ROOT/versions.env"
# shellcheck source=lib/common.sh
. "$ROOT/lib/common.sh"

OUT=${OUT_DIR:-$ROOT/out}/kernel
VERSION=$LINUX_VERSION-$LINUX_PKG_REVISION
set_cross_compile
need_tools qemu-system-aarch64 dtc fdtget cpio gzip dpkg-deb timeout "${CROSS_COMPILE}gcc"

shopt -s nullglob
images=("$OUT"/linux-image-*_"${VERSION}"_arm64.deb)
shopt -u nullglob
((${#images[@]} == 1)) || die "expected one linux-image package for $VERSION in $OUT; run kernel/build.sh"
IMAGE_DEB=${images[0]}
RELEASE=$(dpkg-deb -f "$IMAGE_DEB" Package)
RELEASE=${RELEASE#linux-image-}

work=$(mktemp -d)
trap 'rm -rf "$work"' EXIT
failures=0
pass() { printf '  \033[1;32mok\033[0m   %s\n' "$*"; }
fail() {
	printf '  \033[1;31mFAIL\033[0m %s\n' "$*"
	failures=$((failures + 1))
}

log "Package contents ($RELEASE)"
dpkg-deb -x "$IMAGE_DEB" "$work/pkg"
mods=$work/pkg/lib/modules/$RELEASE
[[ -d $mods ]] || mods=$work/pkg/usr/lib/modules/$RELEASE
kernel=$work/pkg/boot/vmlinuz-$RELEASE
dtb_pkg=$(find "$work/pkg" -path "*/rockchip/rk3528-nanopi-zero2.dtb" | head -1)
if [[ -f $kernel ]]; then pass "kernel: /boot/vmlinuz-$RELEASE"; else fail "no /boot/vmlinuz-$RELEASE"; fi
if [[ -n $dtb_pkg ]]; then
	pass "device tree: ${dtb_pkg#"$work/pkg"}"
else
	fail "no rk3528-nanopi-zero2.dtb in the package"
fi
for mod in rtw88_8822ce rtw88_pci cfg80211 mac80211 btusb wireguard overlay nf_tables; do
	if find "$mods" -name "$mod.ko*" | grep -q .; then pass "module $mod"; else fail "module $mod missing"; fi
done

log "Device tree"
if [[ -n $dtb_pkg ]]; then
	check_dt() { # PATH PROPERTY EXPECTED DESCRIPTION
		local got
		got=$(fdtget -t s "$dtb_pkg" "$1" "$2" 2>/dev/null || true)
		if [[ $got == "$3" ]]; then pass "$4"; else fail "$4 ($1 $2 is '${got:-absent}')"; fi
	}
	check_dt /soc/pcie@fe000000 status okay "PCIe controller enabled (M.2 slot)"
	check_dt /soc/phy@ffdc0000 status okay "PCIe combo PHY enabled"
	check_dt /reserved-memory/ramoops@110000 compatible ramoops "ramoops region at 0x110000"
	check_dt / model "FriendlyElec NanoPi Zero2" "model"
fi

read -ra accel <<<"$(qemu_accel)"
log "Boot in QEMU (${accel[*]})"
"${CROSS_COMPILE}gcc" -static -Os -o "$work/init" "$ROOT/kernel/test/init.c"
mkdir -p "$work/initramfs/proc" "$work/initramfs/sys" "$work/initramfs/dev"
cp "$work/init" "$work/initramfs/init"
(cd "$work/initramfs" && find . | cpio -o -H newc --quiet | gzip -9) >"$work/initrd.gz"
timeout 180 qemu-system-aarch64 -M virt "${accel[@]}" -smp 2 -m 1024 \
	-nographic -no-reboot -nic none -kernel "$kernel" -initrd "$work/initrd.gz" \
	-append "console=ttyAMA0 panic=-1 rdinit=/init" >"$work/qemu.log" 2>&1 || true
grep -a '^SMOKE' "$work/qemu.log" | sed 's/^/       /' || true
if grep -aq '^SMOKE-OK' "$work/qemu.log"; then
	pass "booted to userspace"
else
	fail "did not reach userspace; last lines:"
	tail -20 "$work/qemu.log" | sed 's/^/       /'
fi

((failures == 0)) || die "$failures check(s) failed"
log "All checks passed"
