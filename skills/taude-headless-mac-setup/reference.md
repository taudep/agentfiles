# Reference

## What ends up on the Mac

| Part | Installed by | Where |
| --- | --- | --- |
| Command Line Tools (git) | Homebrew's installer | |
| Homebrew | its installer | `/opt/homebrew` |
| Splash | `brew install incoai/tap/splash` | config and log in `~/splash-server` |
| Rex | `brew install --cask rex-app` | log in `~/rex-server` |
| Codex | `brew install --cask codex` | |
| OpenCode, Pi, uv, gh | `brew install opencode pi-coding-agent uv gh` | |
| Claude Code | `claude.ai/install.sh`, which updates itself | `~/.local/bin/claude` |
| Neovim, Emacs, ripgrep, fd | `environment.systemPackages` in `machine.nix` | |
| Doom Emacs | `scripts/doom.sh` | `~/.config/emacs`; config linked from `dot-local` |
| Nix, nix-darwin | Determinate installer, pinned by hash | config in `~/headless` |

Settings come from the [headless](https://github.com/kunchenguid/headless)
nix-darwin module, pinned to a reviewed commit in `templates/flake.nix` and
`scripts/stage.sh` (change both together, after reading the diff): no system or
disk sleep, start after power loss, wake for network, key-only SSH, and Power
Nap, Spotlight indexing and Siri off.

## Choices, and why

- **The headless module without its own scripts.** Those need the admin password
  in a secret store. Here Todd types it into one script instead.
- **Automatic login off.** It would store the login password in
  `/etc/kcpassword`, readable by anyone with root. LaunchDaemons start without a
  login, so only GUI apps would need it. To turn it on, FileVault must be off and
  the headless skill's `admin.sh` has to write the password.
- **LaunchDaemons with `UserName`**, rather than LaunchAgents, which wait for a
  login. Neither service runs as root.
- **Tailscale as the open-source daemon**, through nix-darwin, because the Mac
  app needs a login. It carries plain SSH: Tailscale SSH stays off, so the same
  keys apply.
- **Rex needs our own daemon.** `rex server install` supports Linux and Windows
  only, and Rex's docs do not cover a headless Mac.
- **Splash listens on localhost**, reached by SSH tunnel. It has no
  authentication by default. For LAN use, add `--host 0.0.0.0`,
  `--allowed-host HOST` and `SPLASH_API_KEY` in `serve.sh`.
- **`--idle-release off`** keeps the model in memory; the default frees it after
  10 idle minutes, and the next request waits for a reload.

## Changing Splash

Edit `~/splash-server/serve.sh`, then stop the server; launchd starts it again
within a minute, without sudo:

```sh
ssh HOST 'kill "$(launchctl print system/local.splash | awk "/^\tpid = /{print \$3}")"'
```

**Models.** `UD-Q4_K_M` is the smaller usual choice. About 22 GB of the Q8_0 and
12 GB of the Q4 download is a lookup table that stays on the SSD, so RAM has to
hold the rest. Splash's `docs/performance.md` lists picks for 16 and 24 GB Macs.
Measured with Q8_0 on an M4 Pro with 64 GB: 41 GB in use before context, no swap,
143 tokens/s on a short coding prompt.

## Changing the nix-darwin config

Edit `~/headless/machine.nix` or `settings.json` on the Mac; Todd then runs
`ssh -t HOST '~/headless/setup.sh'` again.

## Gotchas

- **`command not found` over SSH** for brew-installed tools: non-interactive SSH
  reads `~/.zshenv`, not `~/.zprofile`. `dev-tools.sh` writes the PATH there. Rex
  reports this as "rex was not found on HOST".
- **Locked out**: with password login off, a lost key means a screen and
  keyboard. Add keys to `sshKeys` in `settings.json`.
- **Rex down right after a restart**: `launchctl print system/local.rex` shows
  `OS_REASON_EXEC`, and the system log says "Security policy would not allow
  process". macOS refused the first launch, seconds into boot; launchd's retry 30
  seconds later ran. `check.sh` waits for it. If the retries fail too, check the
  app with `spctl -a -vv /Applications/Rex.app` before clearing its quarantine.
- **A host key prompt on the tailnet name** is expected the first time. Compare
  it with the fingerprint already known for the local name.
- **Wi-Fi**: Ethernet is the safer link for a headless Mac, above all with
  FileVault on, where unlocking over Wi-Fi is untested.
- **macOS updates** install and restart by themselves. That is fine with
  FileVault off; with it on, each one waits for an unlock.
- **gh's token** may land in plain text in `~/.config/gh/hosts.yml`, because the
  login keychain is locked without a GUI login. FileVault off makes that readable
  to a thief; revoke it on GitHub if the Mac goes missing.
- **Doom after an Emacs upgrade**: run `doom sync --rebuild` on the Mac, or packages
  compiled for the old Emacs misbehave.
- **Xcode** is not installed and Splash does not need it.

## Undoing it

`sudo /run/current-system/sw/bin/darwin-uninstaller` removes nix-darwin, then
`sudo /nix/nix-installer uninstall` removes Nix. Move `/etc/*.before-nix-darwin`
back and delete `/etc/ssh/sshd_config.d/000-headless.conf`. For Splash,
`sudo launchctl bootout system/local.splash` and delete its plist. The original
power settings are in `~/headless/pmset-before.txt`.
