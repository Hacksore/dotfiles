#!/usr/bin/env bash

# Check `nvim --version` output.
# Usage: check-nvim-version.sh <stable|nightly> <version-file> [expected]
#
# stable: major.minor must be >= 0.13. When expected is a release tag
# (vX.Y.Z), the binary version must equal that tag.
# nightly: when expected is a 40-char commit, the version line must contain
# +g followed by that commit's prefix (Neovim prints an abbreviated sha).

set -euo pipefail

usage() {
	printf '%s\n' "Usage: check-nvim-version.sh <stable|nightly> <version-file> [expected]" >&2
	exit 2
}

if [[ $# -lt 2 || $# -gt 3 ]]; then
	usage
fi

channel=$1
file=$2
expected=${3:-}

if [[ "$channel" != "stable" && "$channel" != "nightly" ]]; then
	printf 'Unknown channel: %s\n' "$channel" >&2
	usage
fi

if [[ ! -f "$file" ]]; then
	printf 'Neovim version file not found: %s\n' "$file" >&2
	exit 1
fi

line=$(head -n 1 "$file" || true)
line=${line%$'\r'}

printf 'Neovim %s version:\n' "$channel"
cat "$file"
printf '\n'

if [[ ! "$line" =~ ^NVIM\ v([0-9]+)\.([0-9]+) ]]; then
	printf 'Unrecognized Neovim version line: %s\n' "$line" >&2
	exit 1
fi

major=${BASH_REMATCH[1]}
minor=${BASH_REMATCH[2]}
token=$(awk '{print $2; exit}' <<<"$line")

if [[ "$channel" == "stable" ]]; then
	if ((major == 0 && minor < 13)); then
		printf 'Stable Neovim %s.%s is below 0.13 (%s)\n' "$major" "$minor" "$line" >&2
		exit 1
	fi
	if [[ -n "$expected" && "$expected" != "latest" ]]; then
		if [[ "$token" != "$expected" ]]; then
			printf 'Stable binary %s does not match resolved release %s\n' "$token" "$expected" >&2
			exit 1
		fi
	fi
fi

if [[ "$channel" == "nightly" && "$expected" =~ ^[0-9a-f]{40}$ ]]; then
	short=${expected:0:7}
	if [[ "$line" != *"+g${short}"* ]]; then
		printf 'Nightly binary does not match commit %s: %s\n' "$expected" "$line" >&2
		exit 1
	fi
fi

printf 'Neovim %s version check passed: %s\n' "$channel" "$line"
