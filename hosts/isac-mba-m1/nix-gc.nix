{ config, pkgs, ... }:
# Periodic Nix store cleanup. nix-darwin's nix.gc / nix.optimise options need
# nix.enable = true, but Determinate Nix manages the daemon here, so this uses
# plain launchd jobs instead. Missed runs (Mac asleep) fire on wake.
let
  home = config.users.users.isacskoglund.home;
  nixBin = "/nix/var/nix/profiles/default/bin";
  keep = "14d"; # keep generations newer than this, for rollbacks

  weekly = [{ Weekday = 0; Hour = 12; Minute = 0; }]; # Sundays

  # Root: system generations, then GC the whole store, then dedupe.
  systemGc = pkgs.writeShellScript "nix-gc-system" ''
    echo "$(date '+%F %T') start"
    ${nixBin}/nix-collect-garbage --delete-older-than ${keep}
    ${nixBin}/nix store optimise
    echo "$(date '+%F %T') done"
  '';

  # User: home-manager generations (root's run doesn't touch these).
  userGc = pkgs.writeShellScript "nix-gc-user" ''
    echo "$(date '+%F %T') start"
    ${nixBin}/nix-collect-garbage --delete-older-than ${keep}
    echo "$(date '+%F %T') done"
  '';

  background = {
    ProcessType = "Background";
    LowPriorityIO = true;
    Nice = 10;
  };
in
{
  launchd.daemons.nix-gc.serviceConfig = background // {
    ProgramArguments = [ "${systemGc}" ];
    StartCalendarInterval = weekly;
    StandardOutPath = "/var/log/nix-gc.log";
    StandardErrorPath = "/var/log/nix-gc.log";
  };

  launchd.user.agents.nix-gc-user.serviceConfig = background // {
    ProgramArguments = [ "${userGc}" ];
    StartCalendarInterval = weekly;
    StandardOutPath = "${home}/Library/Logs/nix-gc-user.log";
    StandardErrorPath = "${home}/Library/Logs/nix-gc-user.log";
  };
}
