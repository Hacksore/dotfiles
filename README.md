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

Run `pnpm test` to build the Linux test image and run the Busted integration suite.
After building, use `pnpm hack test --nightly` for nightly Neovim or add
`--frozen-lock` to exercise the plugin commits in `lazy-lock.json`. CI runs all
four combinations. The tests need network access for plugin and Mason updates.

The runner installs the two language servers. The [maintenance specs](test/nvim/spec/maintenance_spec.lua) wait for lazy.nvim
and the Mason registry to finish updating. The runner then starts a fresh headless Neovim with the updated plugins. The
[editor specs](test/nvim/spec/editor_spec.lua) check startup messages and logs,
open the TypeScript and Rust projects, and assert that each configured client
reports the intentional type error. Add fixture-based checks there using the
[shared LSP assertions](test/nvim/support/lsp.lua).

Demo
[![asciicast](https://asciinema.org/a/748382.svg)](https://asciinema.org/a/748382?autoplay=1)
