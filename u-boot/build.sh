#!/usr/bin/env bash
# Build U-Boot for the NanoPi Zero2 (milestone J1).
#
# Usage: u-boot/build.sh
#
# Fetches U-Boot and the two Rockchip binaries pinned in versions.env, checks
# them, applies u-boot/patches/*.patch and builds nanopi-zero2-rk3528_defconfig.
#
# Output, in out/u-boot/:
#   u-boot-rockchip.bin   DDR init + SPL + FIT (BL31, U-Boot); goes at sector 64
#   u-boot-sd.img.xz      16 MiB microSD image holding only U-Boot, for testing
#   SHA256SUMS
#
# Environment: BUILD_DIR (default build/), OUT_DIR (default out/), JOBS,
# CROSS_COMPILE (default aarch64-linux-gnu- on hosts other than arm64).
set -euo pipefail

ROOT=$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)
# shellcheck source=versions.env source-path=SCRIPTDIR/..
. "$ROOT/versions.env"

BUILD=${BUILD_DIR:-$ROOT/build}/u-boot
OUT=${OUT_DIR:-$ROOT/out}/u-boot
SRC=$BUILD/src
OBJ=$BUILD/obj
RKBIN=$BUILD/rkbin
DEFCONFIG=nanopi-zero2-rk3528_defconfig
JOBS=${JOBS:-$(nproc)}

# shellcheck source=lib/common.sh
. "$ROOT/lib/common.sh"
set_cross_compile
need_tools git make "${CROSS_COMPILE}gcc" dtc swig xz sha256sum
python3 -c 'import elftools' 2>/dev/null || die "missing Python module: pyelftools (python3-pyelftools)"

mkdir -p "$BUILD" "$OUT"

# Sources
fetch "$SRC" https://github.com/u-boot/u-boot "refs/tags/$UBOOT_VERSION" "$UBOOT_COMMIT"
fetch "$RKBIN" https://github.com/rockchip-linux/rkbin "$RKBIN_COMMIT" "$RKBIN_COMMIT" \
	"/$RKBIN_BL31" "/$RKBIN_DDR"
check_sha256 "$RKBIN/$RKBIN_BL31" "$RKBIN_BL31_SHA256"
check_sha256 "$RKBIN/$RKBIN_DDR" "$RKBIN_DDR_SHA256"

# Start from the pinned tree every time, then apply our patches.
reset_and_patch "$SRC" "$ROOT/u-boot/patches"

# Build. The date in U-Boot's banner is the commit's, so builds are repeatable.
SOURCE_DATE_EPOCH=$(git -C "$SRC" log -1 --format=%ct)
export SOURCE_DATE_EPOCH
log "Building U-Boot $UBOOT_VERSION ($DEFCONFIG)"
make -C "$SRC" O="$OBJ" -s "$DEFCONFIG"
make -C "$SRC" O="$OBJ" -s -j"$JOBS" \
	BL31="$RKBIN/$RKBIN_BL31" \
	ROCKCHIP_TPL="$RKBIN/$RKBIN_DDR"

# Outputs
BIN=$OUT/u-boot-rockchip.bin
IMG=$OUT/u-boot-sd.img
cp "$OBJ/u-boot-rockchip.bin" "$BIN"

# The SD image: U-Boot at sector 64 (32 KiB), zeros elsewhere. Writing it over
# a card's first 16 MiB also wipes the card's old partition table.
size=$(stat -c %s "$BIN")
max=$(((16 * 1024 - 32) * 1024))
((size <= max)) || die "u-boot-rockchip.bin is $size bytes, more than the $max that fit before 16 MiB"
rm -f "$IMG" "$IMG.xz"
truncate -s 16M "$IMG"
dd if="$BIN" of="$IMG" bs=512 seek=64 conv=notrunc status=none
xz -T0 -9 "$IMG"

(cd "$OUT" && sha256sum u-boot-rockchip.bin u-boot-sd.img.xz >SHA256SUMS)
log "Done: $OUT"
cat "$OUT/SHA256SUMS"
