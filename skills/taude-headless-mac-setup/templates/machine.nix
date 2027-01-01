# This Mac's config. settings.json holds the headless module's options.
# Splash has its own plain launchd service (/Library/LaunchDaemons/local.splash.plist).
{ ... }:
{
  headless = builtins.fromJSON (builtins.readFile ./settings.json);

  nixpkgs.hostPlatform = "aarch64-darwin";
  system.stateVersion = 6;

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
