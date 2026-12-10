FROM node:trixie-slim AS base

WORKDIR /app

# native deps
RUN apt update -y && apt install -y \
  curl unzip wget git file make cmake gcc clang \
  pkg-config build-essential \
  fd-find ripgrep fzf \
  libstdc++6 libc-dev

# Install pnpm + tree-sitter CLI (nvim-treesitter main requires `tree-sitter` >= 0.26.1 in PATH;
# Debian's tree-sitter-cli package is too old for that.)
RUN npm install -g pnpm tree-sitter-cli

# copy setup script
COPY setup-nvim.sh ./
COPY scripts/check-nvim-version.sh ./check-nvim-version.sh
COPY ./test ./test

# These ARGs are referenced by the setup RUN, so BuildKit invalidates that
# layer when the resolved Neovim version changes. Without them, releases/latest
# and the moving nightly tag stay cached until this Dockerfile changes.
ARG NVIM_STABLE_VERSION=latest
ARG NVIM_NIGHTLY_VERSION=nightly

# setup nvim
RUN chmod +x setup-nvim.sh \
 && echo "Neovim build refs stable=${NVIM_STABLE_VERSION} nightly=${NVIM_NIGHTLY_VERSION}" \
 && NVIM_STABLE_VERSION="${NVIM_STABLE_VERSION}" \
    NVIM_NIGHTLY_VERSION="${NVIM_NIGHTLY_VERSION}" \
    ./setup-nvim.sh

# Prune stage - create a pruned workspace
FROM base AS pruner
WORKDIR /app
COPY . .
RUN npx turbo prune @hack/cli --docker

# Install stage - install dependencies in pruned workspace
FROM base AS installer
WORKDIR /app
COPY --from=pruner /app/out/json/ .
COPY --from=pruner /app/out/pnpm-lock.yaml ./pnpm-lock.yaml
COPY --from=pruner /app/out/full/ .
RUN pnpm install --frozen-lockfile

# Runtime stage - copy everything from installer
FROM base AS runner
WORKDIR /app
COPY --from=installer /app/ .

# copy configs
COPY ./.config/nvim/ ./localdotfiles/.config/nvim

ENTRYPOINT ["npx", "hack", "test"]
