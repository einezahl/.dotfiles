#!/usr/bin/env bash
# Update every package manager on the MacBook in one go.
#
# usage: update.sh
#
# A failing step is reported and skipped, so one broken tool does not stop
# the rest; the list of failed steps is printed at the end.
set -uo pipefail

failed=()

step() {
	local name="$1"
	shift
	printf '\n\033[1;34m==> %s\033[0m\n' "$name"
	if ! "$@"; then
		printf '\033[1;31m==> %s failed\033[0m\n' "$name"
		failed+=("$name")
	fi
}

have() { command -v "$1" >/dev/null 2>&1; }

# Ask for the password once and keep sudo alive while the script runs.
sudo -v || exit 1
while true; do sudo -n true; sleep 60; kill -0 "$$" 2>/dev/null || exit; done &

step "macOS" sudo softwareupdate --install --all

if have brew; then
	step "Homebrew" bash -c 'brew update && brew upgrade && brew cleanup'
fi

if have port; then
	step "MacPorts" bash -c 'sudo port selfupdate && sudo port upgrade outdated'
fi

if have uv; then
	step "uv" uv self update
	step "uv tools" uv tool upgrade --all
fi

if have rustup; then
	step "Rust" rustup update
fi

if have npm; then
	step "npm globals" npm update -g
fi

if have nvim; then
	# Rewrites nvim/lazy-lock.json; commit it afterwards.
	step "Neovim plugins" nvim --headless "+Lazy! sync" +qa
fi

if [[ -x "$HOME/.tmux/plugins/tpm/bin/update_plugins" ]]; then
	step "tmux plugins" "$HOME/.tmux/plugins/tpm/bin/update_plugins" all
fi

echo
if ((${#failed[@]})); then
	printf '\033[1;31mFailed: %s\033[0m\n' "${failed[*]}"
	exit 1
fi
printf '\033[1;32mAll updates done.\033[0m\n'
