#!/bin/bash
# setup.sh - runs ON the headless Mac: bootstraps what Nix can't install, then
# applies the nix-darwin-config repo. Use it for the first setup and for every
# later change. Run as the admin account, not with sudo; it asks for the password.
#
# usage: setup.sh [CONFIG] [BRANCH]    (defaults: headless-mini, main)
set -euo pipefail
[ "$(id -u)" -ne 0 ] || { echo "Run without sudo"; exit 1; }
CONFIG="${1:-headless-mini}"; BRANCH="${2:-main}"
REPO="$HOME/dev/repos/nix-darwin-config"
NIX=/nix/var/nix/profiles/default/bin/nix
T="$(mktemp -d)"; trap 'rm -rf "$T"' EXIT
[ -s "$HOME/.ssh/authorized_keys" ] || { echo "No authorized SSH key; key-only SSH would lock you out"; exit 1; }
mkdir -p "$HOME/headless" "$HOME/rex-server" "$HOME/splash-server" "$HOME/dev/repos"
[ -e "$HOME/headless/pmset-before.txt" ] || pmset -g custom > "$HOME/headless/pmset-before.txt"

if [ ! -x /opt/homebrew/bin/brew ]; then
  echo "==> Homebrew (also installs Apple's Command Line Tools; can take a while)"
  curl -fsSL https://raw.githubusercontent.com/Homebrew/install/HEAD/install.sh -o "$T/brew-install.sh"
  /bin/bash "$T/brew-install.sh"
fi
if [ ! -x "$NIX" ]; then
  echo "==> Determinate Nix"
  curl -fsSL --retry 3 -o "$T/nix-installer" https://github.com/DeterminateSystems/nix-installer/releases/download/v3.24.1/nix-installer-aarch64-darwin
  echo "34199f983d1a08e76a4fb33b28691faa637fc4a8677b4de20bd951126e1bdada  $T/nix-installer" | shasum -a 256 -c -
  chmod 755 "$T/nix-installer"
  sudo "$T/nix-installer" install --no-confirm
fi
if [ ! -x "$HOME/.local/bin/claude" ]; then
  echo "==> Claude Code"
  curl -fsSL https://claude.ai/install.sh -o "$T/claude.sh"
  bash "$T/claude.sh" < /dev/null
fi

# The dotfiles are in a private repo, so Nix needs a GitHub token to fetch them.
export PATH="/opt/homebrew/bin:$PATH"
command -v gh > /dev/null || brew install gh
gh auth status > /dev/null 2>&1 || gh auth login --hostname github.com --git-protocol https --web
NIX_CONFIG="access-tokens = github.com=$(gh auth token)"; export NIX_CONFIG

echo "==> Configuration: $CONFIG from $BRANCH"
[ -e "$REPO" ] || git clone -q https://github.com/taudep/taude-nix "$REPO"
[ -z "$(git -C "$REPO" status --porcelain)" ] || { echo "$REPO has uncommitted changes; commit or discard them first"; exit 1; }
git -C "$REPO" fetch -q origin
git -C "$REPO" switch -q "$BRANCH"
git -C "$REPO" merge -q --ff-only "origin/$BRANCH"
SYSTEM="$("$NIX" build --no-link --print-out-paths "$REPO#darwinConfigurations.$CONFIG.system" | tail -n 1)"
[[ "$SYSTEM" =~ ^/nix/store/[a-z0-9]{32}-darwin-system-[A-Za-z0-9._-]+$ ]] || { echo "The build gave no system path"; exit 1; }

# The headless module's own switch and check scripts, from the commit in use.
REV="$(plutil -extract nodes.headless.locked.rev raw "$REPO/flake.lock")"
for f in activate verify; do
  curl -fsSL "https://raw.githubusercontent.com/kunchenguid/headless/$REV/skills/headless/scripts/mac/remote/$f.sh" -o "$HOME/headless/$f.sh"
done
[ -z "${BUILD_ONLY:-}" ] || { echo "Built $SYSTEM"; exit 0; }

unset NIX_CONFIG
# An earlier setup linked this whole folder to a dot-local clone; Nix links the files.
if [ -L "$HOME/.config/doom" ]; then rm "$HOME/.config/doom"; fi

echo "==> Switching"
sudo /bin/bash "$HOME/headless/activate.sh" "$SYSTEM"
sudo -k # so verify.sh sees that sudo asks for a password
echo "==> Checking"
/bin/bash "$HOME/headless/verify.sh"
echo "==> SETUP DONE. On first start Splash downloads its model; see ~/splash-server/splash.log"
