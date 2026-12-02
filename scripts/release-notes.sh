#!/usr/bin/env bash
# Print the CHANGELOG.md section of one version, for its GitHub Release.
#
# Usage: scripts/release-notes.sh X.Y.Z
set -euo pipefail

ROOT=$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)
version=${1:?usage: $0 X.Y.Z}

notes=$(awk -v v="$version" '
	index($0, "## [" v "]") == 1 { found = 1; next }
	found && /^## \[/ { exit }
	found && /^\[[^]]+\]: / { exit }
	found { print }
' "$ROOT/CHANGELOG.md")
[[ -n ${notes//[[:space:]]/} ]] || {
	echo "error: no section for $version in CHANGELOG.md" >&2
	exit 1
}
printf '%s\n' "$notes" | sed -e '/./,$!d'
