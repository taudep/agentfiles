#!/bin/bash
# check.sh - read a headless Mac's setup back over SSH. Changes nothing.
# Prints one ok/FAIL line per check; exits 1 if any failed.
#
# usage: check.sh HOST [--rebooted]
#   --rebooted  also require a boot in the last 30 minutes, FileVault off and
#               nobody signed in on the screen
set -uo pipefail
HOST="${1:?usage: check.sh HOST [--rebooted]}"; MODE="${2-}"
OUT="$(ssh -o BatchMode=yes -o ConnectTimeout=10 "$HOST" bash -s -- "$MODE" <<'R'
ok() { echo "ok    $1"; }; fail() { echo "FAIL  $1"; }
t() { local n="$1"; shift; if "$@" > /dev/null 2>&1; then ok "$n"; else fail "$n"; fi; }
if [ -f ~/headless/verify.sh ]; then bash ~/headless/verify.sh < /dev/null; else fail "~/headless/verify.sh present"; fi
for c in brew git claude codex pi opencode uv gh nvim emacs doom lazygit jq just fd rg fzf bat go node spf glow mise autojump tv starship rex splash nix; do
  p="$(zsh -c "command -v $c" < /dev/null)" && ok "$c: $p" || fail "$c on the SSH PATH"
done
for a in "$HOME/.claude/skills" "$HOME/.agents/skills"; do # Claude Code; Codex, OpenCode and Pi
  n=0; for d in ~/dev/repos/agentfiles/skills/*/; do [ "$(readlink "$a/$(basename "$d")")" = "${d%/}" ] || n=1; done
  [ $n = 0 ] && ok "agentfiles skills linked in $a" || fail "agentfiles skills linked in $a"
done
t "Screen Sharing on" nc -z -w 2 127.0.0.1 5900
[ "$(defaults read /Library/Preferences/com.apple.SoftwareUpdate AutomaticallyInstallMacOSUpdates 2> /dev/null)" = 0 ] \
  && ok "macOS updates wait to be installed" || fail "macOS updates wait to be installed"
# Just after a restart, macOS may refuse the first launch of Rex (launchd retries
# after 30 seconds) and Splash is still loading its model.
for _ in $(seq 1 15); do
  launchctl print system/local.rex 2> /dev/null | grep -q '^	state = running' \
    && curl -sf -m 2 http://127.0.0.1:8000/ready > /dev/null && break
  sleep 4
done
for s in rex splash; do
  launchctl print system/local.$s 2> /dev/null | grep -q '^	state = running' && ok "local.$s service running" || fail "local.$s service running"
done
t "Rex server answers" /opt/homebrew/bin/rex --autostart=false server status
t "Splash ready" curl -sf -m 5 http://127.0.0.1:8000/ready
m="$(curl -sf -m 5 http://127.0.0.1:8000/v1/models | plutil -extract data.0.id raw - 2> /dev/null)"
if [ -n "$m" ] && curl -sf -m 120 http://127.0.0.1:8000/v1/chat/completions -H 'Content-Type: application/json' \
  -d "{\"model\":\"$m\",\"reasoning_effort\":\"none\",\"max_tokens\":8,\"messages\":[{\"role\":\"user\",\"content\":\"Say hi\"}]}" | grep -q '"choices"'; then
  ok "Splash answers a prompt: $m"; else fail "Splash answers a prompt"; fi
if [ "${1-}" = --rebooted ]; then
  b="$(sysctl -n kern.boottime | sed -n 's/.*{ sec = \([0-9]*\),.*/\1/p')"
  up=$(( $(date +%s) - b )); [ "$up" -lt 1800 ] && ok "restarted $((up / 60)) minutes ago" || fail "restarted recently (up $((up / 3600)) hours)"
  [ "$(fdesetup isactive)" = false ] && ok "FileVault off" || fail "FileVault off"
  u="$(stat -f %Su /dev/console)"; [ "$u" = root ] && ok "nobody signed in on the screen" || fail "nobody signed in on the screen ($u is)"
fi
R
)" || { echo "FAIL  SSH sign-in with a key to $HOST"; exit 1; }
printf '%s\n' "$OUT"
auth="$(ssh -o BatchMode=yes -o ConnectTimeout=10 -o PubkeyAuthentication=no "$HOST" true 2>&1)"
case "$auth" in
  *"Permission denied (publickey)"*) echo "ok    SSH offers keys only" ;;
  *) echo "FAIL  SSH offers keys only"; OUT+=$'\nFAIL' ;;
esac
! printf '%s\n' "$OUT" | grep -q '^FAIL'
