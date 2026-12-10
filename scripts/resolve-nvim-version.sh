#!/usr/bin/env bash

# Resolve Neovim stable and nightly for CI cache keys.
# stdout is KEY=VALUE lines. Progress and errors go to stderr.
# When GITHUB_OUTPUT is set, the same KEY=VALUE lines are appended there.

set -euo pipefail

log() {
	printf '%s\n' "$*" >&2
}

emit() {
	printf '%s\n' "$1"
	if [[ -n "${GITHUB_OUTPUT:-}" ]]; then
		printf '%s\n' "$1" >>"$GITHUB_OUTPUT"
	fi
}

if ! command -v jq >/dev/null 2>&1; then
	log "jq is required to resolve Neovim versions"
	exit 1
fi

api() {
	local url=$1
	local -a headers
	headers=(
		-H "Accept: application/vnd.github+json"
		-H "X-GitHub-Api-Version: 2022-11-28"
	)
	if [[ -n "${GITHUB_TOKEN:-}" ]]; then
		headers+=(-H "Authorization: Bearer ${GITHUB_TOKEN}")
	fi
	curl -fsSL --retry 3 --retry-delay 2 "${headers[@]}" "$url"
}

# Stable must be a release tag. major > 0 is accepted; 0.x must be >= 0.13.
version_at_least_0_13() {
	local tag=$1
	local ver major rest minor
	ver=${tag#v}
	major=${ver%%.*}
	rest=${ver#*.}
	minor=${rest%%.*}
	minor=${minor%%[^0-9]*}
	if ((major > 0)); then
		return 0
	fi
	if ((major == 0 && minor >= 13)); then
		return 0
	fi
	return 1
}

stable_json=$(api "https://api.github.com/repos/neovim/neovim/releases/latest")
stable_tag=$(jq -er '.tag_name' <<<"$stable_json")

if [[ ! "$stable_tag" =~ ^v[0-9]+\.[0-9]+\.[0-9]+$ ]]; then
	log "Unexpected Neovim stable tag: ${stable_tag}"
	exit 1
fi

if ! version_at_least_0_13 "$stable_tag"; then
	log "Neovim stable ${stable_tag} is below v0.13.0"
	exit 1
fi

ref_json=$(api "https://api.github.com/repos/neovim/neovim/git/refs/tags/nightly")
obj_type=$(jq -er '.object.type' <<<"$ref_json")
nightly_sha=$(jq -er '.object.sha' <<<"$ref_json")

if [[ "$obj_type" == "tag" ]]; then
	tag_json=$(api "https://api.github.com/repos/neovim/neovim/git/tags/${nightly_sha}")
	nightly_sha=$(jq -er '.object.sha' <<<"$tag_json")
fi

if [[ ! "$nightly_sha" =~ ^[0-9a-f]{40}$ ]]; then
	log "Unexpected Neovim nightly commit: ${nightly_sha}"
	exit 1
fi

log "Resolved Neovim stable ${stable_tag}"
log "Resolved Neovim nightly ${nightly_sha}"
emit "stable_tag=${stable_tag}"
emit "nightly_sha=${nightly_sha}"
