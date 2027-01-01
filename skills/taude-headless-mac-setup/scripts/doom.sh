#!/bin/bash
# doom.sh - Doom Emacs, installed ON the headless Mac, with its config linked
# from the private dot-local repo. Needs setup.sh done and gh signed in. Safe to
# run again: it updates nothing that is already there, then syncs packages.
#   ssh HOST bash -s < doom.sh
set -euo pipefail
export PATH="/run/current-system/sw/bin:/opt/homebrew/bin:$PATH"
REPO="$HOME/dev/repos/dot-local"
command -v emacs > /dev/null || { echo "No Emacs; run setup.sh first"; exit 1; }
gh auth status > /dev/null 2>&1 || { echo "Sign in first: gh auth login"; exit 1; }

mkdir -p "$HOME/dev/repos" "$HOME/.config"
[ -e "$HOME/.config/emacs" ] || git clone -q --depth 1 https://github.com/doomemacs/doomemacs "$HOME/.config/emacs" < /dev/null
[ -e "$REPO" ] || gh repo clone taudep/dot-local "$REPO" -- -q < /dev/null
[ -e "$HOME/.config/doom" ] || ln -s "$REPO/doom" "$HOME/.config/doom"
"$HOME/.config/emacs/bin/doom" install --force --no-config --no-env < /dev/null
echo "doom installed"
