#!/usr/bin/env bash
# Build the diagnostic image, for a board where the image does not boot and
# there is no serial console (docs/bring-up.md).
#
# Usage: [DIAG_SET=boot|sdmmc|sdphase] image/mk-diag-image.sh
#        (after u-boot/build.sh, kernel/build.sh, rootfs/build.sh; as root)
#
# DIAG_SET picks the four variants (image/diag/variants-<set>.cmd): "boot"
# (the default) for a kernel that does not get to userspace, "sdmmc" to
# compare the microSD's bus modes, "sdphase" to compare the sample phases
# SDR104 falls back to.
#
# Layout (GPT):
#   sector 64            u-boot-rockchip.bin
#   16 MiB, 64 MiB       partition 1, FAT, label DIAG: boot.scr (from
#                        image/diag/diag-boot.cmd), two device trees, the logs
#   80 MiB               partition 2, ext4, label rootfs: the normal root
#                        file system, named by a PARTUUID of its own
#
# U-Boot finds boot.scr on partition 1 first; each power-on boots the next
# of four variants and records how far it got (see diag-boot.cmd).
#
# Output: out/image/nanopi-zero2-diag[-<set>]-linux<version>-<revision>.img.xz
set -euo pipefail

ROOT=$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)
# shellcheck source=versions.env source-path=SCRIPTDIR/..
. "$ROOT/versions.env"
# shellcheck source=lib/common.sh
. "$ROOT/lib/common.sh"

BUILD=${BUILD_DIR:-$ROOT/build}/diag-image
OUT=${OUT_DIR:-$ROOT/out}/image
UBOOT=${OUT_DIR:-$ROOT/out}/u-boot/u-boot-rockchip.bin
ROOTFS=${OUT_DIR:-$ROOT/out}/rootfs/rootfs.tar
FULL_DTB=${OUT_DIR:-$ROOT/out}/kernel/rk3528-nanopi-zero2.dtb
KSRC=${BUILD_DIR:-$ROOT/build}/kernel/src
RELEASE=$LINUX_VERSION-zero2
MKIMAGE=${BUILD_DIR:-$ROOT/build}/u-boot/obj/tools/mkimage
DIAG_SET=${DIAG_SET:-boot}
VARIANTS=$ROOT/image/diag/variants-$DIAG_SET.cmd
NAME=nanopi-zero2-diag-linux$LINUX_VERSION-$LINUX_PKG_REVISION
[[ $DIAG_SET == boot ]] || NAME=nanopi-zero2-diag-$DIAG_SET-linux$LINUX_VERSION-$LINUX_PKG_REVISION
IMG=$OUT/$NAME.img
ROOT_TYPE=B921B045-1DF0-41C3-AF44-4C6F280D3FAE
MIB=$((1024 * 1024))

need_tools sfdisk mkfs.ext4 mkfs.vfat mcopy tar xz cpp dtc fdtget git sha256sum
[[ $(id -u) == 0 ]] || die "run as root: the root file system's owners must be kept"
[[ -f $VARIANTS ]] || die "no variant set '$DIAG_SET': no $VARIANTS"
for f in "$UBOOT" "$ROOTFS" "$FULL_DTB" "$MKIMAGE"; do
	[[ -e $f ]] || die "missing $f: run the u-boot, kernel and rootfs builds first"
done
[[ -d $KSRC/.git ]] || die "missing the kernel sources in $KSRC: run kernel/build.sh first"

rm -rf "$BUILD"
mkdir -p "$BUILD/fat" "$BUILD/rootfs" "$OUT"

log "Device trees: ours, and upstream's without our patches"
cp "$FULL_DTB" "$BUILD/fat/zero2-full.dtb"
git -C "$KSRC" show "$LINUX_COMMIT:arch/arm64/boot/dts/rockchip/rk3528-nanopi-zero2.dts" \
	>"$BUILD/upstream.dts"
cpp -nostdinc -undef -D__DTS__ -x assembler-with-cpp \
	-I "$KSRC/include" -I "$KSRC/arch/arm64/boot/dts" -I "$KSRC/arch/arm64/boot/dts/rockchip" \
	-o "$BUILD/upstream.pp.dts" "$BUILD/upstream.dts"
dtc -q -I dts -O dtb -o "$BUILD/fat/zero2-upstream.dtb" "$BUILD/upstream.pp.dts"
fdtget -t s "$BUILD/fat/zero2-upstream.dtb" /soc/pcie@fe000000 status | grep -qx disabled ||
	die "the upstream device tree should have PCIe disabled"

log "Partition 2: the root file system"
tar --numeric-owner --xattrs --xattrs-include='*' -xpf "$ROOTFS" -C "$BUILD/rootfs"
# The same PARTUUID naming as the normal image (image/mk-image.sh): the
# boot script passes root=PARTUUID, and /etc/fstab must name the same disk.
partuuid=$(cat /proc/sys/kernel/random/uuid)
set_root_partuuid "$BUILD/rootfs" "$partuuid"

# Where the kernel keeps its log: the script copies it after a reset.
map=$BUILD/rootfs/boot/System.map-$RELEASE
[[ -f $map ]] || die "no $map in the root file system"
text=$(awk '$3 == "_text" { print $1 }' "$map")
logbuf=$(awk '$3 == "__log_buf" { print $1 }' "$map")
shift_bits=$(sed -n 's/^CONFIG_LOG_BUF_SHIFT=//p' "$BUILD/rootfs/boot/config-$RELEASE")
[[ -n $text && -n $logbuf && -n $shift_bits ]] || die "cannot find __log_buf in $map"
# Copied as a 4 KiB-aligned range around it: U-Boot's FAT and MMC code
# prefer aligned buffers.
phys=$((0x02000000 + 0x$logbuf - 0x$text))
start=$((phys & ~0xfff))
end=$(((phys + (1 << shift_bits) + 0xfff) & ~0xfff))
logbuf_addr=$(printf '0x%x' "$start")
logbuf_size=$(printf '0x%x' $((end - start)))
log "Kernel log buffer at $(printf '0x%x' "$phys"): saving $logbuf_size bytes from $logbuf_addr"

log "boot.scr, variant set $DIAG_SET"
sed -e "s/@RELEASE@/$RELEASE/g" -e "s/@LOGBUF_ADDR@/$logbuf_addr/g" -e "s/@LOGBUF_SIZE@/$logbuf_size/g" \
	-e "/^@VARIANTS@\$/{r $VARIANTS" -e "d}" \
	"$ROOT/image/diag/diag-boot.cmd" >"$BUILD/fat/diag-boot.cmd"
if grep -q "^@VARIANTS@" "$BUILD/fat/diag-boot.cmd"; then die "@VARIANTS@ left in boot.scr"; fi
"$MKIMAGE" -A arm64 -O linux -T script -C none -n "nanopi-zero2-debian diagnostic boot" \
	-d "$BUILD/fat/diag-boot.cmd" "$BUILD/fat/boot.scr" >/dev/null
cat >"$BUILD/fat/README.txt" <<'EOF'
NanoPi Zero2 Debian - diagnostic boot

Ethernet plugged; power from a computer or a power bank. Each boot starts
the next of four variants. When the board seems stuck (green LED on, red
off, for one minute), press the RESET button, not the power: the next boot
saves the stuck kernel's log. When the red LED is on and the green one off,
the four are done: power off, read this card's DIAG partition on a computer
and send back every v*.started, v*.txt and v*.bin file.

Demarrage de diagnostic : alimenter la carte depuis un ordinateur (cable
USB-C) ou une batterie, Ethernet branche. Chaque demarrage lance la
variante suivante. Si la carte semble bloquee (LED verte allumee, rouge
eteinte, pendant une minute), appuyer sur le bouton RESET, pas sur
l'alimentation : le demarrage suivant sauve le log du noyau bloque. Quand la
LED rouge est allumee et la verte eteinte, les quatre sont faites : eteindre,
lire la partition DIAG de cette carte sur un ordinateur et renvoyer tous les
fichiers v*.started, v*.txt et v*.bin.
EOF

log "Partition 1: FAT, label DIAG"
truncate -s 64M "$BUILD/diag.vfat"
mkfs.vfat -F 32 -n DIAG "$BUILD/diag.vfat" >/dev/null
mcopy -i "$BUILD/diag.vfat" "$BUILD/fat/"* ::/

used=$(du -s --block-size=1M "$BUILD/rootfs" | cut -f1)
size_mib=$(((used + used / 4 + 256 + 63) / 64 * 64))
mkfs.ext4 -q -L rootfs -O ^orphan_file,^metadata_csum_seed -E root_owner=0:0 \
	-d "$BUILD/rootfs" "$BUILD/rootfs.ext4" "${size_mib}M"

log "Writing $NAME.img"
rm -f "$IMG" "$IMG.xz"
truncate -s $(((80 + size_mib) * MIB + MIB)) "$IMG"
sfdisk -q "$IMG" <<EOF
label: gpt
first-lba: 34
start=$((16 * MIB / 512)), size=$((64 * MIB / 512)), type=EBD0A0A2-B9E5-4433-87C0-68B6B72699C7, name=DIAG
start=$((80 * MIB / 512)), size=$((size_mib * MIB / 512)), type=$ROOT_TYPE, uuid=$partuuid, name=rootfs
EOF
dd if="$UBOOT" of="$IMG" bs=512 seek=64 conv=notrunc status=none
dd if="$BUILD/diag.vfat" of="$IMG" bs=1M seek=16 conv=notrunc status=none
dd if="$BUILD/rootfs.ext4" of="$IMG" bs=1M seek=80 conv=notrunc status=none
rm -rf "$BUILD/rootfs" "$BUILD/rootfs.ext4" "$BUILD/diag.vfat"

xz -T0 -6 "$IMG"
(cd "$OUT" && sha256sum "$NAME.img.xz" >"$NAME.img.xz.sha256")
log "Done: $IMG.xz ($(du -h "$IMG.xz" | cut -f1))"
