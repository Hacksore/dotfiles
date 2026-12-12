# dotfiles

my setup for neovim, tmux, zsh, wezterm, and moar!

> [!WARNING]  
> This is not a neovim distro, it's my personal configs for a lot tools so use at your own risk!

<img width="4096" height="2304" alt="image" src="https://github.com/user-attachments/assets/c9a9d332-472c-4566-b203-c875233548f4" />

## Runtime container

`hacksore/dotfiles-container` is a standalone Linux home environment with the
dotfiles, zsh, Homebrew tools, and language toolchains installed in the image.

```sh
docker run --rm -it hacksore/dotfiles-container:latest
```

The runtime image is separate from `.devcontainer`: IDEs build the devcontainer
when they open the repository, while the runtime image is built from
[`.container/Dockerfile`](.container/Dockerfile) and published by its own CI
workflow.

## Testing Neovim Configs

Probably one of the only degens to setup testing for their neovim config in CI 😂.

As of now you can take a look at the following code snippets on how this works.

- The test image uses `node:trixie-slim`, installs stable and nightly Neovim at build time, and runs `npx hack test` as its entrypoint. [Dockerfile](Dockerfile), [setup-nvim.sh](setup-nvim.sh)
- The `hack` CLI builds the image and runs the tests. Inside the container, the runner installs the TypeScript and Rust language servers through Mason, runs both Busted suites in headless Neovim, then prints any Lazy lockfile changes. [CLI](packages/hack/src/cli.ts), [Container test runner](packages/hack/src/commands/test.ts)
- Neovim disables the pager when `CI` is set. [Lazy setup](.config/nvim/lua/hacksore/lazy.lua#L1-L3)
- GitHub Actions tests stable and nightly Neovim with both updated and frozen plugin versions. [Neovim CI](.github/workflows/nvim-ci.yaml)

Testing locally is as easy as `pnpm test` with Docker running and the workspace dependencies installed. That builds the test image and runs the stable Neovim suite. After building, use `pnpm hack test --nightly` for nightly Neovim. Add `--frozen-lock` to restore the plugin commits from `lazy-lock.json` and fail if the lockfile changes. The suite needs network access for plugins and Mason packages.

In CI here are some of the things these tests are for.

- Neovim starts with clean messages and logs. [Editor specs](test/nvim/spec/editor_spec.lua)
- `ts_ls` attaches to the TypeScript fixture and reports `TS2322`. [simple.ts](test/typescript/simple.ts)
- `rust-analyzer` attaches to the Rust fixture and reports `E0308`. [main.rs](test/rust/src/main.rs)
- lazy.nvim updates plugins or restores the pinned commits, and Mason updates its registry. [Maintenance specs](test/nvim/spec/maintenance_spec.lua), [lazy-lock.json](.config/nvim/lazy-lock.json)

Demo
[![asciicast](https://asciinema.org/a/748382.svg)](https://asciinema.org/a/748382?autoplay=1)
