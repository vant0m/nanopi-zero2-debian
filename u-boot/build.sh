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

case "$(uname -m)" in
	aarch64 | arm64) CROSS_COMPILE=${CROSS_COMPILE:-} ;;
	*) CROSS_COMPILE=${CROSS_COMPILE:-aarch64-linux-gnu-} ;;
esac
export CROSS_COMPILE

log() { printf '\033[1;34m==>\033[0m %s\n' "$*"; }
die() {
	printf '\033[1;31merror:\033[0m %s\n' "$*" >&2
	exit 1
}

for tool in git make "${CROSS_COMPILE}gcc" dtc swig xz sha256sum; do
	command -v "$tool" >/dev/null || die "missing tool: $tool (see README, Prerequisites)"
done
python3 -c 'import elftools' 2>/dev/null || die "missing Python module: pyelftools (python3-pyelftools)"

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

mkdir -p "$BUILD" "$OUT"

# Sources
fetch "$SRC" https://github.com/u-boot/u-boot "refs/tags/$UBOOT_VERSION" "$UBOOT_COMMIT"
fetch "$RKBIN" https://github.com/rockchip-linux/rkbin "$RKBIN_COMMIT" "$RKBIN_COMMIT" \
	"/$RKBIN_BL31" "/$RKBIN_DDR"
check_sha256 "$RKBIN/$RKBIN_BL31" "$RKBIN_BL31_SHA256"
check_sha256 "$RKBIN/$RKBIN_DDR" "$RKBIN_DDR_SHA256"

# Start from the pinned tree every time, then apply our patches.
git -C "$SRC" reset -q --hard
git -C "$SRC" clean -q -fdx
shopt -s nullglob
for patch in "$ROOT"/u-boot/patches/*.patch; do
	log "Applying $(basename "$patch")"
	git -C "$SRC" apply "$patch"
done
shopt -u nullglob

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
