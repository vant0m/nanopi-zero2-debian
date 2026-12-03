#!/usr/bin/env bash
# Validate the board's device tree against the kernel's DT bindings (J5).
#
# Usage: kernel/test/dtbs-check.sh      (after kernel/build.sh)
#
# Rebuilds rk3528-nanopi-zero2.dtb with CHECK_DTBS=y in the kernel build tree,
# so dt-validate checks every node against its binding, and fails on any
# warning: what the kernel's device tree maintainers run before taking a patch.
#
# Needs: dtschema and yamllint (pip install dtschema yamllint).
set -euo pipefail

ROOT=$(cd "$(dirname "${BASH_SOURCE[0]}")/../.." && pwd)
# shellcheck source=lib/common.sh
. "$ROOT/lib/common.sh"

BUILD=${BUILD_DIR:-$ROOT/build}/kernel
SRC=$BUILD/src
OBJ=$BUILD/obj
DTS=arch/arm64/boot/dts/rockchip/rk3528-nanopi-zero2.dts
DTB=rockchip/rk3528-nanopi-zero2.dtb

set_cross_compile
need_tools make dt-validate yamllint
[[ -f $OBJ/.config && -f $SRC/$DTS ]] || die "no kernel build tree: run kernel/build.sh first"

log "Checking $DTB against the DT bindings"
touch "$SRC/$DTS"
output=$(make -C "$SRC" O="$OBJ" ARCH=arm64 CHECK_DTBS=y "$DTB" 2>&1)
printf '%s\n' "$output" | sed 's/^/  /'
# dtc prints "Warning (...)", dt-validate "<file>.dtb: <node>: <problem>".
# A here-string, not a pipe: under pipefail, grep -q stopping early would
# make a long output with a warning look clean.
if grep -qE '[Ww]arning|[Ee]rror|\.dtb: ' <<<"$output"; then
	die "the device tree does not match its bindings"
fi
log "No warnings"
