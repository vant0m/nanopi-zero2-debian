#!/usr/bin/env bash
# Build the J1 test image for boards without a serial console.
#
# Usage: u-boot/test-image.sh        (after u-boot/build.sh)
#
# The image holds U-Boot at sector 64 and a small FAT partition with
# boot.scr, built from u-boot/test/j1-boot.cmd: U-Boot runs it on its own,
# writes j1-result.txt to the partition, then shows the card over USB-C.
#
# Output: out/u-boot/j1-test-sd.img.xz, and out/u-boot/SHA256SUMS refreshed.
set -euo pipefail

ROOT=$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)
if [[ -n ${OUT_DIR:-} ]]; then OUT_DIR=$(realpath -m "$OUT_DIR"); fi
if [[ -n ${BUILD_DIR:-} ]]; then BUILD_DIR=$(realpath -m "$BUILD_DIR"); fi
OUT=${OUT_DIR:-$ROOT/out}/u-boot
OBJ=${BUILD_DIR:-$ROOT/build}/u-boot/obj
BIN=$OUT/u-boot-rockchip.bin
MKIMAGE=$OBJ/tools/mkimage
CMD=$ROOT/u-boot/test/j1-boot.cmd
IMG=$OUT/j1-test-sd.img

log() { printf '\033[1;34m==>\033[0m %s\n' "$*"; }
die() {
	printf '\033[1;31merror:\033[0m %s\n' "$*" >&2
	exit 1
}

[[ -f $BIN && -x $MKIMAGE ]] || die "run u-boot/build.sh first"
for tool in sfdisk mkfs.vfat mcopy xz sha256sum; do
	command -v "$tool" >/dev/null || die "missing tool: $tool (fdisk, dosfstools, mtools, xz-utils)"
done

# Fixed timestamps and IDs, so the same inputs give the same image.
SOURCE_DATE_EPOCH=$(git -C "$ROOT" log -1 --format=%ct -- "$CMD" 2>/dev/null || true)
SOURCE_DATE_EPOCH=${SOURCE_DATE_EPOCH:-$(git -C "$ROOT" log -1 --format=%ct)}
export SOURCE_DATE_EPOCH

work=$(mktemp -d)
trap 'rm -rf "$work"' EXIT

log "Building boot.scr from $(basename "$CMD")"
"$MKIMAGE" -A arm64 -O linux -T script -C none -n "nanopi-zero2-debian J1 test" \
	-d "$CMD" "$work/boot.scr" >/dev/null
cp "$CMD" "$work/j1-boot.cmd"
touch -d "@$SOURCE_DATE_EPOCH" "$work/boot.scr" "$work/j1-boot.cmd"

# Partition 1: FAT16, 16 MiB, starting at 16 MiB (after U-Boot).
truncate -s 16M "$work/fat.img"
mkfs.vfat -F 16 -n J1TEST -i 5a320001 --invariant "$work/fat.img" >/dev/null
mcopy -m -i "$work/fat.img" "$work/boot.scr" "$work/j1-boot.cmd" ::/

log "Writing $(basename "$IMG").xz"
rm -f "$IMG" "$IMG.xz"
truncate -s 32M "$IMG"
printf 'label: dos\nlabel-id: 0x5a320001\nstart=32768, size=32768, type=e\n' | sfdisk -q "$IMG"
dd if="$BIN" of="$IMG" bs=512 seek=64 conv=notrunc status=none
dd if="$work/fat.img" of="$IMG" bs=512 seek=32768 conv=notrunc status=none
xz -T0 -9 "$IMG"

(cd "$OUT" && sha256sum ./*.bin ./*.xz | sed 's| \./| |' >SHA256SUMS)
log "Done: $OUT"
cat "$OUT/SHA256SUMS"
