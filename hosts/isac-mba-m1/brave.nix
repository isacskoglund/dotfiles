{ config, pkgs, ... }:
let
  home = config.users.users.isacskoglund.home;
  profile = "${home}/Library/Application Support/BraveSoftware/Brave-Browser/Default";

  # Service Worker Cache Storage holds copies of web-app assets (Teams, SharePoint,
  # Slack, ...) that are re-downloaded on demand; it has no size cap of its own.
  # IndexedDB (where unsynced site data lives), cookies and SW registrations are
  # left alone. Only runs while Brave is closed, to avoid corrupting its cache.
  cleanup = pkgs.writeShellScript "brave-sw-cache-cleanup" ''
    set -u
    sw="${profile}/Service Worker"
    limit_kb=$((1024 * 1024)) # 1 GB

    if /usr/bin/pgrep -xq "Brave Browser"; then
      echo "$(date '+%F %T') Brave is running, skipping"
      exit 0
    fi
    [ -d "$sw/CacheStorage" ] || exit 0

    size_kb=$(/usr/bin/du -sk "$sw/CacheStorage" "$sw/ScriptCache" 2>/dev/null \
      | /usr/bin/awk '{ s += $1 } END { print s + 0 }')
    if [ "$size_kb" -gt "$limit_kb" ]; then
      rm -rf "$sw/CacheStorage" "$sw/ScriptCache"
      echo "$(date '+%F %T') cleared $((size_kb / 1024)) MB of Service Worker cache"
    fi
  '';
in
{
  # Chromium policies for Brave, read from its preferences domain.
  # Verify at brave://policy (shows as Platform / Current user / Recommended).
  system.defaults.CustomUserPreferences."com.brave.Browser" = {
    DiskCacheSize = 524288000; # cap the HTTP disk cache at 500 MB
  };

  launchd.user.agents.brave-sw-cache-cleanup.serviceConfig = {
    ProgramArguments = [ "${cleanup}" ];
    RunAtLoad = true; # at login, usually before Brave is opened
    StartInterval = 6 * 60 * 60; # and every 6 hours
    ProcessType = "Background";
    LowPriorityIO = true;
    StandardOutPath = "${home}/Library/Logs/brave-sw-cache-cleanup.log";
    StandardErrorPath = "${home}/Library/Logs/brave-sw-cache-cleanup.log";
  };
}
