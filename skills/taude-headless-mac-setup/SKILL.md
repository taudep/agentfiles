---
name: taude-headless-mac-setup
description: Set up an Apple silicon Mac as Todd's always-on headless machine over SSH - key-only SSH, never sleeps, recovers from restarts, Nix/nix-darwin, Homebrew, Splash local inference, Rex at boot, and his dev tools (Claude Code, Codex, Pi, OpenCode, uv, gh). Use to set up a new headless Mac or Mac mini, or to check, repair or add tools to one already set up this way.
---

# taude-headless-mac-setup

Takes a Mac from "admin account, Remote Login on" to a **headless** machine: it
restarts, and SSH, Splash and Rex all answer with nobody signed in at the screen.

`$SKILL` is this folder. `HOST` is the Mac's SSH name, such as `mini.local`.
Todd types every password himself: hand him the `ssh -t` command to run in his
own Terminal, then verify the result over SSH. Before changing a choice made
here, or when something fails, read [reference.md](reference.md).

**The machine is declared in Nix**, in `nix-darwin-config`
(`~/dev/repos/nix-darwin-config`, public GitHub repo `taudep/taude-nix`):
`modules/headless-mac.nix` is the machine and its services, `modules/dev-tools.nix` the
tools, shell and dotfiles. Scripts here only bootstrap what Nix can't install.

**Only want the dev tools on a Mac that isn't headless?** Use that repo's `dev-tools`
configuration, as its README describes, instead of this skill.

**Already set up?** Run `$SKILL/scripts/check.sh HOST` and fix only what it
reports. To add a tool or change a setting, edit the module, build it, get
the change merged, then have Todd run step 4's command. Add the tool to
`scripts/check.sh` too.

## 1. SSH access

1. Show Todd the fingerprint from `ssh-keyscan HOST | ssh-keygen -lf -`. He can
   compare it at the Mac with `ssh-keygen -lf /etc/ssh/ssh_host_ed25519_key.pub`.
   A *changed* key (rather than an unknown one) is a stop: find out why first.
2. Todd runs, on this computer, skipping `ssh-keygen` if the key exists:

   ```sh
   ssh-keygen -t ed25519 -N "" -f ~/.ssh/id_ed25519
   ssh-copy-id -i ~/.ssh/id_ed25519.pub USER@HOST
   ```

Done when `ssh -o BatchMode=yes HOST true` exits 0. "Permission denied" with
`id_ed25519` missing locally means `ssh-keygen` never ran.

## 2. Survey

```sh
ssh HOST 'sw_vers; sysctl -n machdep.cpu.brand_string hw.memsize; df -h /System/Volumes/Data; fdesetup status; ls -d /nix /opt/homebrew ~/headless ~/splash-server; ls /Library/LaunchDaemons'
```

Done when each of these is settled:

- **Chip and macOS**: M3 or newer on macOS 26.4 or later, for Splash.
- **Model**: the default, `unsloth/Qwen4-35B-A3B-GGUF:Q8_0`, needs 64 GB of RAM
  and 61 GB of disk. With less RAM, pick a smaller variant (see reference.md).
- **Existing setup**: anything already in the listed paths is looked at, and
  Todd has said whether to keep it.
- **FileVault**: Todd has chosen (next step).

## 3. FileVault

Off is what lets the Mac restart unattended; it also means a thief can read the
disk. Say both, and suggest signing out of iCloud if the Mac is purely a server.
Once Todd chooses off, he runs:

```sh
ssh -t HOST 'sudo fdesetup disable; fdesetup status'
```

Done when `ssh HOST fdesetup isactive` prints `false`. Decryption runs in the
background, and a restart before it ends stops at the unlock screen.

If he keeps it on, every restart waits until he runs `ssh USER@HOST` and types
his password to unlock the disk; the rest of this skill still applies.

## 4. Declare and apply

1. In `nix-darwin-config`, use the `headless-mini` entry or add one beside it with
   the Mac's `headless.user`, `headless.sshKeys`, `devTools.remotePrompt = true` and,
   if wanted, `splash.model`. Give it a
   generic name: the repo is public, so the real hostname stays out.
2. Key-only SSH is about to lock out every machine without a listed key. Ask for
   a second device's public key, or a backup of this one, and list them in
   `headless.sshKeys`.
3. Build it: `nix build --no-link .#darwinConfigurations.NAME.system`. Push it.
4. Copy the script over, then Todd runs it. `BRANCH` is only for an unmerged change:

   ```sh
   ssh HOST mkdir -p headless && scp $SKILL/scripts/setup.sh HOST:headless/
   ssh -t HOST '~/headless/setup.sh NAME [BRANCH]'
   ```

The first time, it has Todd sign in to GitHub: the dotfiles are in a private repo.
It asks for the admin password, possibly more than once, and Homebrew may want
Return pressed. It is safe to run again after a failure. To build without
switching, put `BUILD_ONLY=1` before it.

**Tailscale** is on in `headless-mac.nix`. Todd joins it, opening
the link this prints in a browser signed in to his tailnet:

```sh
ssh -t HOST 'sudo /run/current-system/sw/bin/tailscale up --hostname=NAME'
```

Then in the admin console he turns off **key expiry** for this machine;
otherwise it drops off the tailnet in about six months. `setup.sh` reports
`FAIL Tailscale connected` until he has joined.

Done when it prints `SETUP DONE` **and** `check.sh` passes:

```sh
$SKILL/scripts/check.sh HOST
```

Splash downloads the model on first start, so its checks fail until
`~/splash-server/splash.log` says `Ready`. Wait for that in the background.

## 5. Sign-ins and Doom Emacs

Todd signs in to what he wants: `claude`,
`codex`, `pi` and `opencode` once each. Splash needs no sign-in.

Install Doom Emacs; Nix has already linked its config:

```sh
ssh HOST bash -s < $SKILL/scripts/doom.sh
```

Done when its last line is `doom installed`.

Install LazyVim's plugins now, so the first `nvim` opens ready:

```sh
ssh HOST 'nvim --headless "+Lazy! sync" +qa'
```

## 6. Restart test

The setup is finished only when this passes. Todd restarts it and leaves the
screen alone:

```sh
ssh -t HOST 'sudo shutdown -r now'
```

Done when `check.sh HOST --rebooted` passes, which also requires a recent boot
and nobody signed in at the screen. Then give Todd the connection commands:

| To | Run |
| --- | --- |
| Chat in a browser | `ssh -N -L 8000:127.0.0.1:8000 HOST`, then open <http://127.0.0.1:8000> |
| Call the API | Same tunnel, base URL `http://127.0.0.1:8000/v1` |
| Run a coding agent on the local model | `ssh -t HOST splash opencode` (or `claude`, `codex`, `pi`) |
| Connect away from home | The same commands with the tailnet name in place of HOST |
| Open Rex sessions | Rex app: **Add Remote Host…** `ssh://HOST`, or `rex -S ssh://HOST ls` |
