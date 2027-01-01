#!/bin/bash
# doom.sh - Doom Emacs, installed ON the headless Mac. Needs setup.sh done first:
# it installs Emacs and links Doom's config from dot-local. Safe to run again: it
# syncs packages with that config.
#   ssh HOST bash -s < doom.sh
set -euo pipefail
export PATH="/run/current-system/sw/bin:/opt/homebrew/bin:$PATH"
command -v emacs > /dev/null || { echo "No Emacs; run setup.sh first"; exit 1; }
[ -e "$HOME/.config/doom/init.el" ] || { echo "No Doom config; run setup.sh first"; exit 1; }

[ -e "$HOME/.config/emacs" ] || git clone -q --depth 1 https://github.com/doomemacs/doomemacs "$HOME/.config/emacs" < /dev/null
"$HOME/.config/emacs/bin/doom" install --force --no-config --no-env < /dev/null
echo "doom installed"
