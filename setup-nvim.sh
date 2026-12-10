#!/bin/bash

set -euo pipefail

# Constants
APP_DIR="/app"
NVIM_BASE_DIR="$APP_DIR/nvim"

# CI passes the resolved stable tag (v0.13.0) and nightly commit. Those values
# are also interpolated into the Docker RUN instruction so BuildKit cannot
# reuse a layer that downloaded an older Neovim. Defaults keep a manual
# `docker build` working: stable follows GitHub's latest release, nightly
# follows the moving nightly tag.
NVIM_STABLE_VERSION="${NVIM_STABLE_VERSION:-latest}"
NVIM_NIGHTLY_VERSION="${NVIM_NIGHTLY_VERSION:-nightly}"

if [[ "$NVIM_STABLE_VERSION" == "latest" ]]; then
	STABLE_URL="https://github.com/neovim/neovim/releases/latest/download/nvim-linux-x86_64.tar.gz"
else
	STABLE_URL="https://github.com/neovim/neovim/releases/download/${NVIM_STABLE_VERSION}/nvim-linux-x86_64.tar.gz"
fi

# Nightly assets live on the moving tag. NVIM_NIGHTLY_VERSION is the commit
# that tag pointed at when CI resolved it; the URL itself stays "nightly".
NIGHTLY_URL="https://github.com/neovim/neovim/releases/download/nightly/nvim-linux-x86_64.tar.gz"

STABLE_DIR="$NVIM_BASE_DIR/stable"
NIGHTLY_DIR="$NVIM_BASE_DIR/nightly"

mkdir -p "$STABLE_DIR" "$NIGHTLY_DIR"

echo "Neovim stable ref: ${NVIM_STABLE_VERSION}"
echo "Neovim nightly ref: ${NVIM_NIGHTLY_VERSION}"

echo "Downloading Neovim stable from ${STABLE_URL}"
wget -q --tries=3 --timeout=60 "$STABLE_URL" -O "$STABLE_DIR/nvim.tar.gz"

echo "Downloading Neovim nightly from ${NIGHTLY_URL}"
wget -q --tries=3 --timeout=60 "$NIGHTLY_URL" -O "$NIGHTLY_DIR/nvim.tar.gz"

echo "Extracting stable version..."
tar xzf "$STABLE_DIR/nvim.tar.gz" -C "$STABLE_DIR" --strip-components=1

echo "Extracting nightly version..."
tar xzf "$NIGHTLY_DIR/nvim.tar.gz" -C "$NIGHTLY_DIR" --strip-components=1

echo "Creating symlinks..."
ln -sf "$STABLE_DIR/bin/nvim" "/usr/local/bin/nvim-stable"
ln -sf "$NIGHTLY_DIR/bin/nvim" "/usr/local/bin/nvim-nightly"

"$STABLE_DIR/bin/nvim" --version | tee /tmp/nvim-stable-version.txt
"$NIGHTLY_DIR/bin/nvim" --version | tee /tmp/nvim-nightly-version.txt

bash ./check-nvim-version.sh stable /tmp/nvim-stable-version.txt "$NVIM_STABLE_VERSION"
bash ./check-nvim-version.sh nightly /tmp/nvim-nightly-version.txt "$NVIM_NIGHTLY_VERSION"

echo "Neovim installation complete!"
echo "Use 'nvim-stable' for the stable version"
echo "Use 'nvim-nightly' for the nightly version"
