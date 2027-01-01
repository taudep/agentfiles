#!/bin/bash
# stage.sh - render the headless config for a Mac and copy it there. Changes no
# settings and needs no admin password.
#
# usage: stage.sh HOST [--model MODEL] [--key PUBKEY_FILE]... [--no-tailscale] [--replace] [--render-only]
#
#   --model MODEL   Splash model (default unsloth/Qwen4-35B-A3B-GGUF:Q8_0)
#   --key FILE      another public key that may sign in (repeatable);
#                   ~/.ssh/id_ed25519.pub is always included
#   --no-tailscale  leave Tailscale off
#   --replace       overwrite an earlier ~/headless and ~/splash-server/serve.sh
#   --render-only   write the files locally and stop
set -euo pipefail
die() { echo "stage: $*" >&2; exit 1; }
HERE="$(cd "$(dirname "$0")/.." && pwd)"
REV=e9168b7977b39c488241fbfb62bbb12268cd2862 # same commit as templates/flake.nix
HOST="${1:?usage: stage.sh HOST [options]}"; shift
MODEL=unsloth/Qwen4-35B-A3B-GGUF:Q8_0
KEYS=("$HOME/.ssh/id_ed25519.pub"); TAILSCALE=true; REPLACE=""; RENDER_ONLY=""
while [ $# -gt 0 ]; do
  case "$1" in
    --model) MODEL="${2:?}"; shift 2 ;;
    --key) KEYS+=("${2:?}"); shift 2 ;;
    --no-tailscale) TAILSCALE=false; shift ;;
    --replace) REPLACE=1; shift ;;
    --render-only) RENDER_ONLY=1; shift ;;
    *) die "unknown option $1" ;;
  esac
done
[[ "$MODEL" =~ ^[A-Za-z0-9._/:-]+$ ]] || die "odd model name: $MODEL"
grep -q "$REV" "$HERE/templates/flake.nix" || die "templates/flake.nix pins a different headless commit"
on() { ssh -o BatchMode=yes -o ConnectTimeout=10 "$HOST" "$@"; }

USER_THERE="$(on id -un)" || die "cannot sign in to $HOST with a key"
[[ "$USER_THERE" =~ ^[a-z0-9_][a-z0-9_-]*$ ]] || die "odd account name: $USER_THERE"
on 'test "$HOME" = "/Users/$(id -un)"' || die "home folder is not /Users/$USER_THERE"
on 'id -Gn | tr " " "\n" | grep -qx admin' || die "$USER_THERE is not an admin on $HOST"

if [ "$TAILSCALE" = true ] && on 'test -d /Applications/Tailscale.app'; then
  die "$HOST has the Tailscale app, and two Tailscales conflict; use --no-tailscale"
fi

OUT="$(mktemp -d)"; mkdir "$OUT/headless" "$OUT/splash-server"
render() { sed -e "s|@USER@|$USER_THERE|g" -e "s|@MODEL@|$MODEL|g" "$HERE/templates/$1" > "$2"; }
render flake.nix "$OUT/headless/flake.nix"
render machine.nix "$OUT/headless/machine.nix"
render serve.sh "$OUT/splash-server/serve.sh"
render local.splash.plist "$OUT/splash-server/local.splash.plist"

keys=""
for f in "${KEYS[@]}"; do
  [ -f "$f" ] || die "no public key at $f"
  k="$(awk 'NR==1 {print $1" "$2}' "$f")"
  [[ "$k" =~ ^(ssh-|ecdsa-|sk-)[A-Za-z0-9@.-]+\ [A-Za-z0-9+/=]+$ ]] || die "$f is not a public key"
  keys+="${keys:+, }\"$k\""
done
cat > "$OUT/headless/settings.json" <<J
{
  "user": "$USER_THERE",
  "hostName": null,
  "sshKeys": [$keys],
  "keyOnlySsh": true,
  "autoLogin": false,
  "tailscale": { "enable": $TAILSCALE },
  "extras": {
    "neverSleep": true,
    "startAfterPowerLoss": true,
    "wakeOnLan": true,
    "powerNapOff": true,
    "spotlightOff": true,
    "siriOff": true
  }
}
J
for f in activate verify; do
  curl -fsSL "https://raw.githubusercontent.com/kunchenguid/headless/$REV/skills/headless/scripts/mac/remote/$f.sh" -o "$OUT/headless/$f.sh"
done
cp "$HERE/scripts/setup.sh" "$HERE/scripts/dev-tools.sh" "$OUT/headless/"
chmod +x "$OUT"/headless/*.sh "$OUT/splash-server/serve.sh"
plutil -lint "$OUT/splash-server/local.splash.plist" > /dev/null
echo "Rendered in $OUT"
echo "Trial build: nix build --no-link 'path:$OUT/headless#darwinConfigurations.machine.system'"
[ -z "$RENDER_ONLY" ] || exit 0

if [ -z "$REPLACE" ] && on 'test -e ~/headless || test -e ~/splash-server'; then
  die "$HOST already has ~/headless or ~/splash-server; look at them, then use --replace"
fi
on 'mkdir -p ~/headless ~/splash-server ~/rex-server'
scp -q -o BatchMode=yes "$OUT"/headless/* "$HOST:headless/"
scp -q -o BatchMode=yes "$OUT"/splash-server/* "$HOST:splash-server/"
echo "Staged. Next, in a Terminal: ssh -t $HOST '~/headless/setup.sh'"
