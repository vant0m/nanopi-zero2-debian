#!/usr/bin/env bash
# Assemble the flashable image for the NanoPi Zero2 (J3).
#
# Usage: image/mk-image.sh         (after u-boot/build.sh and rootfs/build.sh)
#
# Layout (GPT):
#   sector 64 (32 KiB)   u-boot-rockchip.bin (DDR init, SPL, then BL31 + U-Boot
#                        from sector 16384)
#   16 MiB               partition 1, ext4, label "rootfs": Debian, with
#                        /boot/extlinux/extlinux.conf; grown to the whole card
#                        or eMMC at the first boot. root= names it by a
#                        PARTUUID drawn for this image, and the first boot
#                        draws another for each copy (docs/adr/0005)
#
# Output, in out/image/:
#   nanopi-zero2-debian13-linux<version>-<date>.img.xz
#   SHA256SUMS
#
# Environment: BUILD_DIR (default build/), OUT_DIR (default out/),
# IMAGE_DATE (default: the date of the last commit, YYYYMMDD).
set -euo pipefail

ROOT=$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)
# shellcheck source=versions.env source-path=SCRIPTDIR/..
. "$ROOT/versions.env"
# shellcheck source=lib/common.sh
. "$ROOT/lib/common.sh"

BUILD=${BUILD_DIR:-$ROOT/build}/image
OUT=${OUT_DIR:-$ROOT/out}/image
UBOOT=${OUT_DIR:-$ROOT/out}/u-boot/u-boot-rockchip.bin
ROOTFS=${OUT_DIR:-$ROOT/out}/rootfs/rootfs.tar
IMAGE_DATE=${IMAGE_DATE:-$(git -C "$ROOT" log -1 --format=%cd --date=format:%Y%m%d)}
NAME=nanopi-zero2-debian13-linux$LINUX_VERSION-$IMAGE_DATE
IMG=$OUT/$NAME.img
# GPT type of a Linux arm64 root partition (Discoverable Partitions).
ROOT_TYPE=B921B045-1DF0-41C3-AF44-4C6F280D3FAE
MIB=$((1024 * 1024))

need_tools sfdisk mkfs.ext4 tar xz sha256sum du
[[ $(id -u) == 0 ]] || die "run as root: the root file system's owners must be kept"
[[ -f $UBOOT ]] || die "missing $UBOOT: run u-boot/build.sh first"
[[ -f $ROOTFS ]] || die "missing $ROOTFS: run rootfs/build.sh first"

log "Unpacking the root file system"
rm -rf "$BUILD"
mkdir -p "$BUILD/rootfs" "$OUT"
tar --numeric-owner --xattrs --xattrs-include='*' -xpf "$ROOTFS" -C "$BUILD/rootfs"
[[ -f $BUILD/rootfs/boot/extlinux/extlinux.conf ]] || die "no /boot/extlinux/extlinux.conf in the root file system"

# The root partition's name for root= and /etc/fstab: a PARTUUID of its own,
# where the label rootfs is the same on every disk written from our images.
partuuid=$(cat /proc/sys/kernel/random/uuid)
set_root_partuuid "$BUILD/rootfs" "$partuuid"

# Partition size: what the files use, plus a quarter and 256 MiB, rounded up
# to 64 MiB. The first boot grows it to the whole card anyway.
used=$(du -s --block-size=1M "$BUILD/rootfs" | cut -f1)
size_mib=$(((used + used / 4 + 256 + 63) / 64 * 64))

log "Making the ext4 file system (${size_mib} MiB)"
# U-Boot reads ext4, but not every newer feature: leave out orphan_file and
# metadata_csum_seed.
mkfs.ext4 -q -L rootfs -O ^orphan_file,^metadata_csum_seed -E root_owner=0:0 \
	-d "$BUILD/rootfs" "$BUILD/rootfs.ext4" "${size_mib}M"

log "Writing $NAME.img"
rm -f "$IMG" "$IMG.xz"
truncate -s $(((16 + size_mib) * MIB + MIB)) "$IMG"
sfdisk -q "$IMG" <<EOF
label: gpt
first-lba: 34
start=$((16 * MIB / 512)), size=$((size_mib * MIB / 512)), type=$ROOT_TYPE, uuid=$partuuid, name=rootfs, attrs=LegacyBIOSBootable
EOF
dd if="$UBOOT" of="$IMG" bs=512 seek=64 conv=notrunc status=none
dd if="$BUILD/rootfs.ext4" of="$IMG" bs=1M seek=16 conv=notrunc status=none
rm -f "$BUILD/rootfs.ext4"

log "Compressing"
xz -T0 -6 "$IMG"
(cd "$OUT" && sha256sum "$NAME.img.xz" >SHA256SUMS)
log "Done: $IMG.xz ($(du -h "$IMG.xz" | cut -f1))"
