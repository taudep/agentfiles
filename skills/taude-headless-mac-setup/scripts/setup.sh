#!/bin/bash
# setup.sh - runs ON the headless Mac, from ~/headless, where stage.sh put it.
# Homebrew, dev tools, Splash, Nix, nix-darwin and the boot services. Run as the
# admin account, not with sudo; it asks for the password. Safe to run again.
set -euo pipefail
[ "$(id -u)" -ne 0 ] || { echo "Run without sudo"; exit 1; }
C="$HOME/headless"; S="$HOME/splash-server"
NIX=/nix/var/nix/profiles/default/bin/nix
T="$(mktemp -d)"; trap 'rm -rf "$T"' EXIT
[ -s "$HOME/.ssh/authorized_keys" ] || { echo "No authorized SSH key; key-only SSH would lock you out"; exit 1; }
mkdir -p "$HOME/rex-server"
sudo -v
[ -e "$C/pmset-before.txt" ] || pmset -g custom > "$C/pmset-before.txt"

if [ ! -x /opt/homebrew/bin/brew ]; then
  echo "==> Homebrew (also installs Apple's Command Line Tools; can take a while)"
  curl -fsSL https://raw.githubusercontent.com/Homebrew/install/HEAD/install.sh -o "$T/brew-install.sh"
  /bin/bash "$T/brew-install.sh"
fi
eval "$(/opt/homebrew/bin/brew shellenv)"

echo "==> Dev tools"
/bin/bash "$C/dev-tools.sh"
echo "==> Splash"
brew list splash > /dev/null 2>&1 || brew install incoai/tap/splash

if [ ! -x "$NIX" ]; then
  echo "==> Determinate Nix"
  curl -fsSL --retry 3 -o "$T/nix-installer" https://github.com/DeterminateSystems/nix-installer/releases/download/v3.24.1/nix-installer-aarch64-darwin
  echo "34199f983d1a08e76a4fb33b28691faa637fc4a8677b4de20bd951126e1bdada  $T/nix-installer" | shasum -a 256 -c -
  chmod 755 "$T/nix-installer"
  sudo "$T/nix-installer" install --no-confirm
fi

echo "==> nix-darwin: settings, key-only SSH and Rex at boot"
SYSTEM="$("$NIX" build --no-link --print-out-paths "path:$C#darwinConfigurations.machine.system" | tail -n 1)"
[[ "$SYSTEM" =~ ^/nix/store/[a-z0-9]{32}-darwin-system-[A-Za-z0-9._-]+$ ]] || { echo "The build gave no system path"; exit 1; }
sudo /bin/bash "$C/activate.sh" "$SYSTEM"

echo "==> Splash at boot"
P=/Library/LaunchDaemons/local.splash.plist
if ! cmp -s "$S/local.splash.plist" "$P" || ! launchctl print system/local.splash > /dev/null 2>&1; then
  sudo launchctl bootout system/local.splash 2> /dev/null || true
  sudo install -o root -g wheel -m 644 "$S/local.splash.plist" "$P"
  sudo launchctl bootstrap system "$P"
fi

sudo -k # so verify.sh sees that sudo asks for a password
echo "==> Checking"
/bin/bash "$C/verify.sh"
echo "==> SETUP DONE. On first start Splash downloads its model; see $S/splash.log"
