#!/usr/bin/env bash
# Build the Debian root file system for the NanoPi Zero2 (J3).
#
# Usage: rootfs/build.sh           (after kernel/build.sh)
#
# Runs mmdebstrap for Debian $DEBIAN_SUITE arm64 with rootfs/packages.list and
# the kernel package from out/kernel/, copies rootfs/overlay/ in, has
# u-boot-menu write /boot/extlinux/extlinux.conf with our settings, and
# creates the user. On a host other than arm64, arm64 programs run through
# qemu-user, registered with binfmt_misc.
#
# Output, in out/rootfs/:
#   rootfs.tar      the root file system (owners and permissions kept;
#                   checked on the user's home, /etc/shadow and the overlay)
#   packages.txt    every installed package and its version
#   SHA256SUMS
#
# Environment:
#   ROOTFS_USER             user to create (default: zero2). Its password is
#                           its name, and must be changed at the first login.
#   ROOTFS_AUTHORIZED_KEYS  optional file of SSH public keys for that user.
#   OUT_DIR                 default out/

# The hooks' "$1" is for mmdebstrap to expand, not this script.
# shellcheck disable=SC2016
set -euo pipefail

ROOT=$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)
# shellcheck source=versions.env source-path=SCRIPTDIR/..
. "$ROOT/versions.env"
# shellcheck source=lib/common.sh
. "$ROOT/lib/common.sh"

OUT=${OUT_DIR:-$ROOT/out}/rootfs
KERNEL_OUT=${OUT_DIR:-$ROOT/out}/kernel
USER_NAME=${ROOTFS_USER:-zero2}
KEYS=${ROOTFS_AUTHORIZED_KEYS:-}
RELEASE=$LINUX_VERSION-zero2
KDEB=$KERNEL_OUT/linux-image-${RELEASE}_${LINUX_VERSION}-${LINUX_PKG_REVISION}_arm64.deb

need_tools mmdebstrap tar sha256sum
[[ -f $KDEB ]] || die "missing $(basename "$KDEB"): run kernel/build.sh first"
[[ -z $KEYS || -f $KEYS ]] || die "ROOTFS_AUTHORIZED_KEYS: no such file: $KEYS"
[[ $USER_NAME =~ ^[a-z][a-z0-9-]*$ ]] || die "ROOTFS_USER: not a valid user name: $USER_NAME"
case "$(uname -m)" in
aarch64 | arm64) ;;
*)
	[[ -e /proc/sys/fs/binfmt_misc/qemu-aarch64 ]] ||
		die "arm64 programs cannot run on this host: install qemu-user-static and register it with binfmt_misc (README, Prerequisites)"
	;;
esac

packages=$(sed -e 's/#.*//' -e '/^[[:space:]]*$/d' "$ROOT/rootfs/packages.list" | paste -sd, -)

# The overlay goes in as a tarball whose entries are all root's. mmdebstrap's
# sync-in would carry the checkout's owners in, its top directory's onto the
# chroot's own: on a CI runner that is not root, and mmdebstrap then packs
# every file of the tarball as root's (v0.1.0: the user's home, /etc/shadow,
# /var/mail, all root:root). Group and others never get write access,
# whatever the checkout's umask.
work=$(mktemp -d)
trap 'rm -rf "$work"' EXIT
tar --numeric-owner --owner=0 --group=0 --mode=go-w --sort=name \
	-C "$ROOT/rootfs/overlay" -cf "$work/overlay.tar" .

# Hooks run on the host, with the root file system's directory as $1. The
# kernel package is installed with the others (--include); mmdebstrap's
# file-mirror-automount hooks make its path visible to dpkg in the chroot.
# MMDEBSTRAP_VERBOSE=1 shows mmdebstrap's full output.
hooks=(
	--customize-hook="tar-in $work/overlay.tar /"
	# The kernel was installed with the other packages, possibly before
	# initramfs-tools, and before our initramfs hooks: build its initramfs
	# again, then write extlinux.conf now that /etc/default/u-boot is ours.
	--customize-hook="chroot \"\$1\" update-initramfs -c -k $RELEASE || chroot \"\$1\" update-initramfs -u -k $RELEASE"
	--customize-hook='chroot "$1" u-boot-update'
	--customize-hook='chroot "$1" systemctl enable systemd-networkd.service nanopi-firstboot.service nanopi-diag.service'
	# The user: sudo rights, password = name, to be changed at the first login.
	--customize-hook="chroot \"\$1\" useradd --create-home --shell /bin/bash --groups sudo,adm $USER_NAME"
	--customize-hook="echo '$USER_NAME:$USER_NAME' | chroot \"\$1\" chpasswd"
	--customize-hook="chroot \"\$1\" passwd --quiet --expire $USER_NAME"
)
if [[ -n $KEYS ]]; then
	hooks+=(
		--customize-hook="mkdir -p \"\$1/home/$USER_NAME/.ssh\""
		--customize-hook="copy-in $(realpath "$KEYS") /home/$USER_NAME/.ssh"
		--customize-hook="mv \"\$1/home/$USER_NAME/.ssh/$(basename "$KEYS")\" \"\$1/home/$USER_NAME/.ssh/authorized_keys\""
		--customize-hook="chroot \"\$1\" chown -R $USER_NAME: /home/$USER_NAME/.ssh"
		--customize-hook="chmod 700 \"\$1/home/$USER_NAME/.ssh\""
	)
fi
hooks+=(
	# Per-board identity is created at the first boot, not shipped.
	--customize-hook='rm -f "$1"/etc/ssh/ssh_host_*'
	--customize-hook=': > "$1/etc/machine-id"'
	--customize-hook="chroot \"\$1\" dpkg-query -W -f='\${Package}\t\${Version}\n' > '$OUT/packages.txt'"
)

mkdir -p "$OUT"
rm -f "$OUT/rootfs.tar" "$OUT/packages.txt"
log "Building Debian $DEBIAN_SUITE arm64 with Linux $RELEASE"
mmdebstrap ${MMDEBSTRAP_VERBOSE:+--verbose} \
	--architectures=arm64 \
	--variant=minbase \
	--include="$packages" \
	--include="$KDEB" \
	--hook-dir=/usr/share/mmdebstrap/hooks/file-mirror-automount \
	"${hooks[@]}" \
	"$DEBIAN_SUITE" "$OUT/rootfs.tar" "$ROOT/rootfs/debian.sources"

# The files must keep their owners (see the overlay above): the user's home is
# the user's, /etc/shadow the group shadow's, the overlay root's.
tar_owner() { # MEMBER: its uid/gid in rootfs.tar
	tar --numeric-owner --no-recursion -tvf "$OUT/rootfs.tar" "$1" 2>/dev/null | awk '{print $2}' || true
}
home_owner=$(tar_owner "./home/$USER_NAME/")
shadow_owner=$(tar_owner ./etc/shadow)
overlay_owner=$(tar_owner ./usr/local/sbin/nanopi-firstboot)
if [[ -z $home_owner || $home_owner == 0/* || $shadow_owner != 0/[1-9]* || $overlay_owner != 0/0 ]]; then
	rm -f "$OUT/rootfs.tar"
	die "rootfs.tar lost the files' owners: /home/$USER_NAME is ${home_owner:-missing}, /etc/shadow ${shadow_owner:-missing}, /usr/local/sbin/nanopi-firstboot ${overlay_owner:-missing} (expected the user's, root:shadow and root:root)"
fi

(cd "$OUT" && sha256sum rootfs.tar packages.txt >SHA256SUMS)
log "Done: $OUT ($(du -h "$OUT/rootfs.tar" | cut -f1), $(wc -l <"$OUT/packages.txt") packages)"
