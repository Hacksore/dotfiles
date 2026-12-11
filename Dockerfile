FROM node:trixie-slim AS base

WORKDIR /app

# native deps
RUN apt update -y && apt install -y \
  curl unzip wget git file make cmake gcc clang \
  pkg-config build-essential lua-busted \
  fd-find ripgrep fzf \
  libstdc++6 libc-dev

# Install pnpm + tree-sitter CLI (nvim-treesitter main requires `tree-sitter` >= 0.26.1 in PATH;
# Debian's tree-sitter-cli package is too old for that.)
RUN npm install -g pnpm tree-sitter-cli

# copy setup script
COPY setup-nvim.sh ./

# setup nvim
RUN chmod +x setup-nvim.sh && ./setup-nvim.sh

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

# Install the Rust toolchain once, before copying the CLI, fixtures, or config.
ENV PATH="/root/.cargo/bin:${PATH}"
RUN curl --proto '=https' --tlsv1.2 -fsSL https://sh.rustup.rs -o /tmp/rustup-init.sh \
    && sh /tmp/rustup-init.sh -y --no-modify-path --profile minimal --default-toolchain nightly \
    && rm /tmp/rustup-init.sh \
    && cargo --version && rustc --version

COPY --from=installer /app/ .

# Debian's lua-busted modules for Neovim's embedded LuaJIT (linux/amd64).
ENV LUA_PATH="/usr/share/lua/5.1/?.lua;/usr/share/lua/5.1/?/init.lua;;" \
    LUA_CPATH="/usr/lib/x86_64-linux-gnu/lua/5.1/?.so;;"

COPY ./test ./test

# copy configs
COPY ./.config/nvim/ ./localdotfiles/.config/nvim

ENTRYPOINT ["npx", "hack", "test"]
