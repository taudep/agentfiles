#!/bin/bash
# Started at boot by /Library/LaunchDaemons/local.splash.plist, as @USER@.
export HOME=/Users/@USER@
export PATH=/opt/homebrew/bin:/usr/bin:/bin:/usr/sbin:/sbin
cd "$HOME" || exit 1
# Localhost only; reach it from another machine with an SSH tunnel.
exec /opt/homebrew/bin/splash serve \
  --model @MODEL@ \
  --host 127.0.0.1 --port 8000 \
  --idle-release off
