# disable shell cheeck
# shellcheck disable=SC2034
# shellcheck disable=SC1091

export EDITOR="nvim"

work_dir="$HOME/work"
if [ -d "$work_dir" ] && [ -z "${_WORK_INIT_SH_LOADED_IN_THIS_SHELL:-}" ]; then
  _WORK_INIT_SH_LOADED_IN_THIS_SHELL=1
  source "$work_dir/init.sh"
fi

# Set up zsh
export ZSH="$HOME/.oh-my-zsh"

# good zsh theme
ZSH_THEME=""

# some programs require this for ~/.config
export XDG_CONFIG_HOME="$HOME/.config"

# no auto update brew
export HOMEBREW_NO_AUTO_UPDATE="1"

# make path either linux or mac for brew
if [ -x "/opt/homebrew/bin/brew" ]; then
  export HOMEBREW_PATH="/opt/homebrew"
  export HOMEBREW_REPOSITORY="/opt/homebrew"
else
  export HOMEBREW_PATH="/home/linuxbrew/.linuxbrew"
  export HOMEBREW_REPOSITORY="/home/linuxbrew/.linuxbrew/Homebrew"
fi

export HOMEBREW_PREFIX="$HOMEBREW_PATH"
export HOMEBREW_CELLAR="$HOMEBREW_PATH/Cellar"
export PATH="$HOMEBREW_PATH/bin:$HOMEBREW_PATH/sbin:$PATH"
export MANPATH="$HOMEBREW_PATH/share/man:${MANPATH:-}"
export INFOPATH="$HOMEBREW_PATH/share/info:${INFOPATH:-}"

if [ -x "$HOMEBREW_PATH/bin/brew" ]; then
  eval "$("$HOMEBREW_PATH/bin/brew" shellenv)"
fi

# Use the system's UTF-8 locale when en_US.UTF-8 is unavailable.
if [[ $(LC_ALL=en_US.UTF-8 locale charmap 2>/dev/null) == UTF-8 ]]; then
  export LC_ALL=en_US.UTF-8
  export LANG=en_US.UTF-8
elif [[ $(LC_ALL=C.UTF-8 locale charmap 2>/dev/null) == UTF-8 ]]; then
  export LC_ALL=C.UTF-8
  export LANG=C.UTF-8
fi

# load ohmyzsh
source "$ZSH/oh-my-zsh.sh"

# load starship prompt
export STARSHIP_CONFIG="$HOME/dotfiles/.config/starship.toml"
eval "$(starship init zsh)"

# Load fzf key bindings and completion when the Zsh line editor is active.
if [[ -t 0 && -o zle ]] && command -v fzf >/dev/null; then
  eval "$(fzf --zsh)"
fi

# load fnm
if command -v fnm >/dev/null; then
  eval "$(fnm env --use-on-cd)"
fi

# profile
source "$HOME/scripts/utils.sh"
source "$HOME/scripts/aliases.sh"
source "$HOME/scripts/tmux.sh"

# load zsh plugins
source "$HOMEBREW_PATH/share/zsh-autosuggestions/zsh-autosuggestions.zsh"
source "$HOMEBREW_PATH/share/zsh-syntax-highlighting/zsh-syntax-highlighting.zsh"

# add 1p goodies for mac only
if [ "$(uname)" = "Darwin" ]; then
  export SSH_AUTH_SOCK="$HOME/Library/Group Containers/2BUA8C4S2C.com.1password/t/agent.sock"

  # op cli plugins
  source "$HOME/.config/op/plugins.sh"
fi


# hist settings
HISTSIZE=1000000
SAVEHIST=1000000

# some good settings for hist
setopt HIST_IGNORE_ALL_DUPS
setopt HIST_SAVE_NO_DUPS
setopt HIST_REDUCE_BLANKS
setopt INC_APPEND_HISTORY_TIME
setopt EXTENDED_HISTORY

# make new astro theme work
export ZSH_AUTOSUGGEST_HIGHLIGHT_STYLE="fg=#5e5e5e"

# add bins to path
export PATH="$HOME/bin:$PATH"

# clear the suggestion with ctrl + space
bindkey '^ ' autosuggest-clear

# accept the suggestion with ctrl + j
bindkey '^j' autosuggest-accept

# add aws autocomplet
if command -v aws_completer >/dev/null; then
  autoload bashcompinit && bashcompinit
  complete -C "$(command -v aws_completer)" aws
fi

# allow alias to be expanded
setopt completealiases

export LIBRARY_PATH="$LIBRARY_PATH:$HOMEBREW_PATH/lib"

# various path adds
export PATH="$PATH:$HOME/go/bin"
export PATH="$HOME/.govm/shim:$PATH"
export PATH="$HOME/.deno/bin:$PATH"
export PATH="$HOMEBREW_PATH/opt/rustup/bin:$PATH"
export PATH="$HOME/.local/bin:$PATH"
export PATH="$HOMEBREW_PATH/opt/libpq/bin:$PATH"

# cargo
export PATH="$HOME/.cargo/bin:$PATH"

# ruby
export PATH="$HOMEBREW_PATH/opt/ruby/bin:$PATH"

# java
export JAVA_HOME="$HOMEBREW_PATH/opt/openjdk/libexec/openjdk.jdk/Contents/Home"
export PATH="$JAVA_HOME/bin:$PATH"

# python
export PATH="$HOMEBREW_PATH/opt/python/libexec/bin:$PATH"

# pnpm
export PNPM_HOME="$HOME/Library/pnpm"
case ":$PATH:" in
*":$PNPM_HOME:"*) ;;
*) export PATH="$PNPM_HOME:$PATH" ;;
esac
# pnpm end

# hack cli
# shellcheck disable=SC2139
alias hack="$HOME/dotfiles/packages/hack/src/cli.ts"
