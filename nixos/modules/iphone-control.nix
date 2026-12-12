# iPhone over USB for AI agents (iphone-control). System side: usbmuxd and its
# pairing records; the daemon itself is a user unit (home/iphone-control.nix).
{ config, lib, ... }:
{
  options.vol.iphone-control.enable = lib.mkEnableOption "iphone-control (iPhone over USB as MCP tools)";

  config = lib.mkIf config.vol.iphone-control.enable {
    services.usbmuxd.enable = true;
    # nixpkgs ships Restart=no and iphone-control depends on it.
    systemd.services.usbmuxd.serviceConfig = {
      Restart = "always";
      RestartSec = 3;
    };
    # usbmuxd's pair records; losing them means re-trusting the phone. usbmuxd
    # chowns/chmods the dir itself at every start.
    environment.persistence."/persist".directories = [ "/var/lib/lockdown" ];
  };
}
