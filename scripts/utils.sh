# shellcheck disable=SC2207

function d {
	local cmd=$1

	case $cmd in
	"l" | "link")
		cd "$HOME/dotfiles" || exit 1
		stow_wrapper .
		echo "🔒 Linked your dotfiles successfully!"
		;;
	"u" | "unlink")
		cd "$HOME/dotfiles" || exit 1
		stow_wrapper -D .
		echo "🔓 Unlinked your dotfiles successfully!"
		;;
	"r" | "reload")
		cd "$HOME/dotfiles" || exit 1
		stow_wrapper -D . && stow_wrapper .
		echo "🔃 Reloaded your dotfiles successfully!"
		;;
	*)
		echo "[dotfiles] 🤔 Command not found!"
		echo "Try one of these:"
		echo "  d l|link - link dotfiles with stow"
		echo "  d u|unlink - unlink dotfiles with stow"
		echo "  d r|reload - reload dotfiles with stow"

		;;
	esac
}

# https://github.com/aspiers/stow/issues/65#issuecomment-1465060710
function stow_wrapper {
	stow "$@" 2> >(grep -v 'BUG in find_stowed_path? Absolute/relative mismatch' 1>&2)
}

function dotfiles {
	cd "$HOME/dotfiles" || exit 1
	echo "You have been moved to dotfiles directory 😎"
}

function demoprompt {
	if [[ "$DEMO_PROMPT_ACTIVE" == "1" ]]; then
		PROMPT="$DEMO_PROMPT_ORIGINAL_PROMPT"
		RPROMPT="$DEMO_PROMPT_ORIGINAL_RPROMPT"
		RPS1="$DEMO_PROMPT_ORIGINAL_RPS1"
		PS2="$DEMO_PROMPT_ORIGINAL_PS2"

		unset DEMO_PROMPT_ACTIVE
		unset DEMO_PROMPT_ORIGINAL_PROMPT
		unset DEMO_PROMPT_ORIGINAL_RPROMPT
		unset DEMO_PROMPT_ORIGINAL_RPS1
		unset DEMO_PROMPT_ORIGINAL_PS2
	else
		DEMO_PROMPT_ORIGINAL_PROMPT="$PROMPT"
		DEMO_PROMPT_ORIGINAL_RPROMPT="$RPROMPT"
		DEMO_PROMPT_ORIGINAL_RPS1="$RPS1"
		DEMO_PROMPT_ORIGINAL_PS2="$PS2"
		DEMO_PROMPT_ACTIVE="1"

		PROMPT='%F{green}demo%f $ '
		RPROMPT=''
		RPS1=''
		PS2='> '
	fi

	if [[ -n "${ZLE_STATE:-}" ]]; then
		zle reset-prompt
	fi
}

# print the environment without values starting with SECRET_ and OP_
function safeenv {
	normalOutput=$(command env)
	echo "$normalOutput" | awk '$0 !~ /SECRET_|OP_/'
}

# nice timeing func
function timezsh {
	shell=${1-$SHELL}
	for _i in $(seq 1 10); do /usr/bin/time "$shell" -i -c exit; done
}

# very useful command for monorepos where you switch branch a lot and old dirs are left behind
function gitclean {
	# Use command substitution to capture the output of the git command
	ignored_dirs=($(git ls-files --others --exclude-standard --directory))

	for dir in "${ignored_dirs[@]}"; do
		# Check if the directory contains any non-gitignored files/folders
		if [[ -z $(git ls-files --directory "$dir") ]]; then
			echo "removing $dir"
			rm -rf "$dir"
		fi
	done
}

function canary {
	download_url=$(curl -s https://update.overlayed.dev/latest/canary | jq -r '.downloads[] | select(.platform == "mac") | .url')

	# download the latest canary build
	wget -O /tmp/overlayed-canary.zip "$download_url"

	# unzip the file
	unzip -o /tmp/overlayed-canary.zip -d /tmp/overlayed-canary

	# remove the old app
	killall "Overlayed Canary"

	# remove the old app
	rm -rf /Applications/Overlayed\ Canary.app

	# mount the dmg file
	hdiutil attach /tmp/overlayed-canary/Overlayed\ Canary_0.0.0-canary.*_universal.dmg

	# copy the app to the applications folder
	cp -R /Volumes/Overlayed\ Canary/Overlayed\ Canary.app /Applications

	# unmount the dmg file
	hdiutil detach /Volumes/Overlayed\ Canary

	# remove the zip and the extracted folder
	rm -rf /tmp/overlayed-canary.zip /tmp/overlayed-canary

	# remove xattr quaruatine
	xattr -r -d com.apple.quarantine /Applications/Overlayed\ Canary.app
}

amp() {
	case "${1-}" in
	dev)
		shift
		set -- local run "$@"
		;;
	status | stop)
		set -- local "$@"
		;;
	tail)
		shift
		set -- local logs --follow "$@"
		;;
	migrate)
		shift
		set -- local migration apply "$@"
		;;
	esac
	aws amplifygen3 "$@"
}
