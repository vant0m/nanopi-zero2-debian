# shellcheck shell=bash
# Helpers shared by the build scripts. Source it after setting ROOT.

# OUT_DIR and BUILD_DIR may be given relative to where the script is run:
# make them absolute, since some tools (mmdebstrap) read a relative path to
# a package as a package name.
if [[ -n ${OUT_DIR:-} ]]; then OUT_DIR=$(realpath -m "$OUT_DIR"); fi
if [[ -n ${BUILD_DIR:-} ]]; then BUILD_DIR=$(realpath -m "$BUILD_DIR"); fi

log() { printf '\033[1;34m==>\033[0m %s\n' "$*"; }

die() {
	printf '\033[1;31merror:\033[0m %s\n' "$*" >&2
	exit 1
}

# Cross-compile on anything but an arm64 host, unless CROSS_COMPILE is set.
set_cross_compile() {
	case "$(uname -m)" in
	aarch64 | arm64) CROSS_COMPILE=${CROSS_COMPILE:-} ;;
	*) CROSS_COMPILE=${CROSS_COMPILE:-aarch64-linux-gnu-} ;;
	esac
	export CROSS_COMPILE
}

need_tools() {
	local tool
	for tool in "$@"; do
		command -v "$tool" >/dev/null || die "missing tool: $tool (see README, Prerequisites)"
	done
}

# fetch REPO_DIR URL REF EXPECTED_COMMIT [SPARSE_PATTERN...]
# Shallow-fetches REF into REPO_DIR and checks out EXPECTED_COMMIT, refusing
# anything else. With sparse patterns, only those files are downloaded.
fetch() {
	local dir=$1 url=$2 ref=$3 expected=$4
	shift 4
	if [[ ! -d $dir/.git ]]; then
		git init -q "$dir"
		git -C "$dir" remote add origin "$url"
		if (($#)); then
			git -C "$dir" config core.sparseCheckout true
			printf '%s\n' "$@" >"$dir/.git/info/sparse-checkout"
		fi
	fi
	if [[ $(git -C "$dir" rev-parse -q --verify 'HEAD^{commit}' || true) != "$expected" ]]; then
		log "Fetching $url ($ref)"
		if (($#)); then
			git -C "$dir" fetch -q --depth 1 --filter=blob:none origin "$ref"
		else
			git -C "$dir" fetch -q --depth 1 origin "$ref"
		fi
		local got
		got=$(git -C "$dir" rev-parse 'FETCH_HEAD^{commit}')
		[[ $got == "$expected" ]] || die "$url $ref is $got, expected $expected"
		git -C "$dir" -c advice.detachedHead=false checkout -q --force "$got"
	fi
}

check_sha256() {
	local file=$1 expected=$2 got
	got=$(sha256sum "$file" | cut -d' ' -f1)
	[[ $got == "$expected" ]] || die "$file: SHA-256 is $got, expected $expected"
}

# reset_and_patch SRC_DIR PATCH_DIR
# Puts SRC_DIR back to its pinned commit, then applies PATCH_DIR/*.patch.
reset_and_patch() {
	local src=$1 dir=$2 patch
	git -C "$src" reset -q --hard
	git -C "$src" clean -q -fdx
	shopt -s nullglob
	for patch in "$dir"/*.patch; do
		log "Applying $(basename "$patch")"
		git -C "$src" apply "$patch"
	done
	shopt -u nullglob
}

# Use KVM when the host is arm64 and allows it, otherwise emulate a Cortex-A53.
qemu_accel() {
	if [[ $(uname -m) == aarch64 && -w /dev/kvm ]]; then
		echo "-accel kvm -cpu host"
	else
		echo "-accel tcg -cpu cortex-a53"
	fi
}

# check_board_console CMDLINE
# Prints the console that /dev/console is on the board for this kernel command
# line (the last console=; none means the device tree's stdout-path, UART0),
# and fails if it is the USB serial gadget (ttyGS*). Writes to the gadget block
# until a computer opens the port, so init would hang at its first message on
# a board powered by a charger. QEMU has no USB device port and cannot show
# it, hence this check of the command line (docs/adr/0004).
check_board_console() {
	local word console=
	local -a words
	read -ra words <<<"$1"
	for word in "${words[@]}"; do
		if [[ $word == console=* ]]; then console=${word#console=}; fi
	done
	console=${console%%,*}
	echo "${console:-stdout-path}"
	[[ $console != ttyGS* ]]
}

# set_root_partuuid ROOTFS_DIR UUID
# Names the root partition by its PARTUUID instead of LABEL=rootfs in an
# image's root file system: root= in /boot/extlinux/extlinux.conf and in
# /etc/default/u-boot (which u-boot-update reads at each kernel update), and
# the root line of /etc/fstab. Every disk written from this project's images
# has a partition labelled rootfs, so the label alone could pick another disk's
# (docs/adr/0005).
set_root_partuuid() {
	local f
	for f in boot/extlinux/extlinux.conf etc/default/u-boot etc/fstab; do
		grep -q '^[^#]*LABEL=rootfs' "$1/$f" || die "no LABEL=rootfs to replace in /$f"
		sed -i "/^[[:space:]]*#/!s/LABEL=rootfs/PARTUUID=$2/g" "$1/$f"
	done
}
