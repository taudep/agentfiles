#!/bin/bash
# dev-tools.sh - Todd's dev tools, installed ON the headless Mac. Needs Homebrew
# but no admin password. setup.sh runs it; to run it alone from another machine:
#   ssh HOST bash -s < dev-tools.sh
set -euo pipefail
FORMULAE=(gh uv opencode pi-coding-agent)
CASKS=(codex rex-app)
BREW=/opt/homebrew/bin/brew
[ -x "$BREW" ] || { echo "Homebrew is missing; run setup.sh"; exit 1; }

grep -qs 'brew shellenv' "$HOME/.zprofile" || echo 'eval "$(/opt/homebrew/bin/brew shellenv)"' >> "$HOME/.zprofile"
if ! grep -qs '/opt/homebrew/bin' "$HOME/.zshenv"; then
  cat >> "$HOME/.zshenv" <<'Z'
# Commands run over SSH (rex, claude, codex, ...) do not read ~/.zprofile.
typeset -U path
path=("$HOME/.local/bin" /opt/homebrew/bin /opt/homebrew/sbin $path)
Z
fi

for f in "${FORMULAE[@]}"; do "$BREW" list --formula "$f" > /dev/null 2>&1 || "$BREW" install "$f" < /dev/null; done
for c in "${CASKS[@]}"; do "$BREW" list --cask "$c" > /dev/null 2>&1 || "$BREW" install --cask "$c" < /dev/null; done
if [ ! -x "$HOME/.local/bin/claude" ]; then
  T="$(mktemp -d)"; trap 'rm -rf "$T"' EXIT
  curl -fsSL https://claude.ai/install.sh -o "$T/claude.sh"
  bash "$T/claude.sh" < /dev/null
fi
echo "dev tools installed"
