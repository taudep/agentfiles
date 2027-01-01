# taude-headless-mac-setup

Sets up an Apple silicon Mac as an always-on headless machine over SSH, with Todd's dev tools and a local model, or checks one that is already set up.

## Trigger phrases

- "set up this Mac mini as a headless machine"
- "check my headless Mac"
- "add a tool to the headless Mac"
- `/taude-headless-mac-setup`

## What it sets up

- **Always on:** never sleeps, starts after a power cut, key-only SSH, services that start with nobody logged in. Siri, Spotlight indexing and Power Nap off.
- **Away from home:** Tailscale, started at boot (optional)
- **Local model:** [Splash](https://github.com/incoai/splash) serving Qwen4-35B-A3B in 8-bit, on localhost
- **Dev tools:** Rex, Claude Code, Codex, Pi, OpenCode, Neovim with LazyVim, Doom Emacs, lazygit, jq, just, fd, ripgrep, fzf, bat, superfile, Go, Node, glow, mise, autojump, television, starship, uv, gh, git, Homebrew, Nix and nix-darwin

The settings, tools and services are declared in [nix-darwin-config](https://github.com/taudep/taude-nix), in two modules: `headless-mac` and `dev-tools`. The scripts only do what Nix can't.

## Scripts

| Script | Runs on | Does |
|---|---|---|
| `setup.sh` | the Mac | Bootstraps Homebrew, Nix and Claude Code, then applies `nix-darwin-config`; you type the password |
| `doom.sh` | the Mac | Doom Emacs; Nix links its config |
| `check.sh HOST` | your computer | Reads every setting and service back |

## Caveats

- Needs an M3 or newer on macOS 26.4 or later; the default model needs 64 GB of RAM and 61 GB of disk.
- Restarting unattended requires FileVault off, so a thief could read the disk. The skill asks first.
- SSH becomes key-only. Keep a backup key, or you will need a screen and keyboard to get back in.
- System settings come from the [headless](https://github.com/kunchenguid/headless) nix-darwin module, pinned to a commit.
