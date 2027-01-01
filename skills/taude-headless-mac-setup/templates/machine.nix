# This Mac's config. settings.json holds the headless module's options.
# Splash has its own plain launchd service (/Library/LaunchDaemons/local.splash.plist).
{ pkgs, ... }:
{
  headless = builtins.fromJSON (builtins.readFile ./settings.json);

  nixpkgs.hostPlatform = "aarch64-darwin";
  system.stateVersion = 6;

  # Editors. Doom Emacs runs on this Emacs; its config comes from dot-local.
  environment.systemPackages = [
    pkgs.neovim
    pkgs.emacs
    pkgs.ripgrep # Doom search
    pkgs.fd # Doom file finding
  ];
  # The doom command.
  environment.systemPath = [ "/Users/@USER@/.config/emacs/bin" ];

  # Rex server at boot, with nobody signed in on the screen.
  launchd.daemons.rex.serviceConfig = {
    Label = "local.rex";
    UserName = "@USER@";
    ProgramArguments = [ "/opt/homebrew/bin/rex" "server" "run" "--log-max-size" "50MiB" ];
    EnvironmentVariables = {
      HOME = "/Users/@USER@";
      USER = "@USER@";
      LOGNAME = "@USER@";
      SHELL = "/bin/zsh";
      PATH = "/Users/@USER@/.local/bin:/opt/homebrew/bin:/run/current-system/sw/bin:/nix/var/nix/profiles/default/bin:/usr/bin:/bin:/usr/sbin:/sbin";
    };
    WorkingDirectory = "/Users/@USER@";
    RunAtLoad = true;
    KeepAlive = true;
    ThrottleInterval = 30;
    StandardOutPath = "/Users/@USER@/rex-server/rex.log";
    StandardErrorPath = "/Users/@USER@/rex-server/rex.log";
  };
}
