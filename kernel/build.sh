#!/usr/bin/env bash
# Build the Linux kernel for the NanoPi Zero2 as Debian packages (J2).
#
# Usage: kernel/build.sh
#
# Fetches Linux $LINUX_VERSION (checked against LINUX_COMMIT), applies
# kernel/patches/*.patch, configures arm64 defconfig with every SoC platform
# but Rockchip turned off, merges kernel/zero2.config, checks that every line
# of the fragment stuck, and builds with `make bindeb-pkg`.
#
# Output, in out/kernel/:
#   linux-image-<release>_<version>_arm64.deb
#   linux-headers-<release>_<version>_arm64.deb
#   rk3528-nanopi-zero2.dtb   the board's device tree, patches applied
#   config-<release>          the full kernel configuration
#   SHA256SUMS
#
# Environment: BUILD_DIR (default build/), OUT_DIR (default out/), JOBS,
# CROSS_COMPILE (default aarch64-linux-gnu- on hosts other than arm64),
# CCACHE (e.g. "ccache": compile through it, so unchanged files are not
# compiled again), KERNEL_PATCHES_ALT (a directory whose patches replace the
# ones of kernel/patches/ with the same number, to compare fixes; e.g.
# kernel/patches-alt/no-stay-on).
set -euo pipefail

ROOT=$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)
# shellcheck source=versions.env source-path=SCRIPTDIR/..
. "$ROOT/versions.env"
# shellcheck source=lib/common.sh
. "$ROOT/lib/common.sh"

BUILD=${BUILD_DIR:-$ROOT/build}/kernel
OUT=${OUT_DIR:-$ROOT/out}/kernel
SRC=$BUILD/src
OBJ=$BUILD/obj
FRAGMENT=$ROOT/kernel/zero2.config
DTB=rockchip/rk3528-nanopi-zero2.dtb
JOBS=${JOBS:-$(nproc)}
export ARCH=arm64

set_cross_compile
need_tools git make "${CROSS_COMPILE}gcc" bc bison flex dpkg-buildpackage rsync depmod cpio sha256sum

mkdir -p "$BUILD" "$OUT"

# Sources
fetch "$SRC" "$LINUX_GIT" "refs/tags/v$LINUX_VERSION" "$LINUX_COMMIT"
patches=$BUILD/patches
rm -rf "$patches"
mkdir -p "$patches"
cp "$ROOT"/kernel/patches/*.patch "$patches/"
if [[ -n ${KERNEL_PATCHES_ALT:-} ]]; then
	[[ -d $KERNEL_PATCHES_ALT ]] || die "KERNEL_PATCHES_ALT: no such directory: $KERNEL_PATCHES_ALT"
	for alt in "$KERNEL_PATCHES_ALT"/*.patch; do
		number=$(basename "$alt" | cut -d- -f1)
		rm -f "$patches/$number"-*.patch
		cp "$alt" "$patches/"
		log "Using $(basename "$alt") instead of patch $number"
	done
fi
reset_and_patch "$SRC" "$patches"

# Repeatable builds: the date is the release's, the user and host are fixed.
SOURCE_DATE_EPOCH=$(git -C "$SRC" log -1 --format=%ct)
export SOURCE_DATE_EPOCH
export KBUILD_BUILD_TIMESTAMP="@$SOURCE_DATE_EPOCH"
export KBUILD_BUILD_USER=nanopi-zero2-debian
export KBUILD_BUILD_HOST=build
# The release is <version>-zero2 (CONFIG_LOCALVERSION): an empty LOCALVERSION
# stops the kernel adding "+" because our patches make the git tree dirty.
export LOCALVERSION=

make_args=()
if [[ -n ${CCACHE:-} ]]; then
	need_tools "$CCACHE"
	make_args+=("CC=$CCACHE ${CROSS_COMPILE}gcc")
fi
kmake() { make -C "$SRC" O="$OBJ" -s "${make_args[@]}" "$@"; }

# Configuration: defconfig, other SoC platforms off, then our fragment.
log "Configuring Linux $LINUX_VERSION"
mkdir -p "$OBJ"
kmake defconfig
sed -n 's/^config \(ARCH_[A-Z0-9_]*\)$/\1/p' "$SRC/arch/arm64/Kconfig.platforms" |
	grep -vx ARCH_ROCKCHIP |
	sed 's/.*/# CONFIG_& is not set/' >"$OBJ/platforms.config"
(cd "$OBJ" && "$SRC/scripts/kconfig/merge_config.sh" -m -O "$OBJ" \
	"$OBJ/.config" "$OBJ/platforms.config" "$FRAGMENT" >/dev/null)
kmake olddefconfig

# Every line of the fragment must have stuck.
missing=0
while IFS= read -r line; do
	case $line in
	CONFIG_*=*) want=$line ;;
	"# CONFIG_"*" is not set") want=$line ;;
	*) continue ;;
	esac
	if ! grep -qxF -- "$want" "$OBJ/.config"; then
		symbol=${want#\# }
		symbol=${symbol%%[= ]*}
		printf '  wanted: %s\n  got:    %s\n' "$want" \
			"$(grep -E "^(# )?${symbol}[= ]" "$OBJ/.config" || echo "(absent: missing dependency or wrong name)")" >&2
		missing=$((missing + 1))
	fi
done <"$FRAGMENT"
((missing == 0)) || die "$missing line(s) of $(basename "$FRAGMENT") did not stick"

# Build the packages. bindeb-pkg writes them next to the build directory.
# dpkg-buildpackage -d: the generated debian/control lists libssl-dev and
# libdw-dev, which this configuration does not use (no module signing, no
# BTF); a tool that is really missing still fails the build.
kmake syncconfig
RELEASE=$(kmake kernelrelease)
[[ $RELEASE == "$LINUX_VERSION-zero2" ]] || die "unexpected kernel release: $RELEASE"
VERSION=$LINUX_VERSION-$LINUX_PKG_REVISION
log "Building $RELEASE, packages $VERSION ($JOBS jobs)"
rm -f "$BUILD"/*.deb "$BUILD"/*.buildinfo "$BUILD"/*.changes
kmake -j"$JOBS" KDEB_PKGVERSION="$VERSION" KDEB_SOURCENAME=linux-zero2 \
	KDEB_COMPRESS=xz KDEB_CHANGELOG_DIST="$DEBIAN_SUITE" DPKG_FLAGS=-d bindeb-pkg

# Outputs
rm -f "$OUT"/*.deb "$OUT"/config-* "$OUT"/*.dtb
for pkg in linux-image linux-headers; do
	deb=$BUILD/${pkg}-${RELEASE}_${VERSION}_arm64.deb
	[[ -f $deb ]] || die "not built: $(basename "$deb")"
	cp "$deb" "$OUT/"
done
cp "$OBJ/arch/arm64/boot/dts/$DTB" "$OUT/"
cp "$OBJ/.config" "$OUT/config-$RELEASE"
(cd "$OUT" && sha256sum ./*.deb ./*.dtb "config-$RELEASE" | sed 's| \./| |' >SHA256SUMS)
log "Done: $OUT"
cat "$OUT/SHA256SUMS"
