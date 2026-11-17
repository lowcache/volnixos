# iphone-control daemon as a declared user unit (adapted from upstream's
# deploy/deb/iphone-control.service). Its own `service install` / `update`
# detect this unit and the store path and leave both alone.
{
  lib,
  osConfig,
  pkgs,
  ...
}:
lib.mkIf osConfig.vol.iphone-control.enable {
  home.packages = [ pkgs.iphone-control ];

  systemd.user.services.iphone-control = {
    Unit = {
      Description = "iphone-control daemon (iPhone over USB, MCP)";
      After = [ "network-online.target" ];
    };
    Service = {
      ExecStart = "${lib.getExe pkgs.iphone-control} daemon";
      EnvironmentFile = "-%h/.config/iphone-control/env";
      Environment = [ "MALLOC_ARENA_MAX=2" ];
      Restart = "on-failure";
      RestartSec = 10;
      # Stop ends the phone's HID session (and WDA) first.
      TimeoutStopSec = 30;
    };
    Install.WantedBy = [ "default.target" ];
  };

  # Pairing/trust state, signing keys and the env file (passcode, alert tokens).
  home.persistence."/persist".directories = [
    ".local/share/iphone-control"
    ".config/iphone-control"
  ];
}
