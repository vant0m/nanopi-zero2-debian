#!/usr/bin/env bash
# Install packages on a CI runner, retrying while the mirror is being updated.
#
# Usage: scripts/ci-apt-install.sh PACKAGE...
#
# During a mirror sync, the package index can list versions whose files are
# not there yet (404 Not Found). Each attempt refreshes the index and waits a
# little longer: 30 s, 60 s, 90 s.
set -euo pipefail

(($#)) || {
	echo "usage: $0 PACKAGE..." >&2
	exit 2
}

for attempt in 1 2 3 4; do
	if sudo apt-get update -qq &&
		sudo DEBIAN_FRONTEND=noninteractive apt-get install -y -qq --no-install-recommends \
			-o Acquire::Retries=3 "$@"; then
		exit 0
	fi
	((attempt < 4)) || break
	echo "apt-get failed (attempt $attempt of 4); retrying in $((attempt * 30)) s" >&2
	sleep $((attempt * 30))
done
echo "apt-get failed 4 times" >&2
exit 1
