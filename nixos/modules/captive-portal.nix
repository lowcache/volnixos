# Captive portals when volnix joins hotel Wi-Fi directly. NetworkManager reports a
# portal only with a connectivity URI set (unset upstream); on PORTAL the hook
# notifies and opens the login page in the user session. DNS needs no bypass:
# resolved runs without DoT and uses the network's own servers.
#
# Cabled to the Panhandler, the Pi handles portals, so the hook acts only when
# the primary connection is Wi-Fi (in bubble mode wlp4s0 is an AP, the primary
# is the enp3s0 cable). Side effect of the check: a device without full
# connectivity gets +20000 route metric, so e.g. the phone tether wins until login.
#
# Adapted from wimpysworld/nix-config (Blue Oak Model License 1.0.0,
# https://blueoakcouncil.org/license/1.0.0).
{
  config,
  pkgs,
  username,
  ...
}:
let
  hook = pkgs.writeShellApplication {
    name = "captive-portal-hook";
    runtimeInputs = [
      config.systemd.package
      pkgs.coreutils
      pkgs.util-linux
    ];
    # Dispatcher args: $1 interface, $2 action.
    text = ''
      [[ ''${2:-} == connectivity-change && ''${CONNECTIVITY_STATE:-} == PORTAL ]] || exit 0
      primary=$(busctl get-property org.freedesktop.NetworkManager /org/freedesktop/NetworkManager \
        org.freedesktop.NetworkManager PrimaryConnectionType)
      [[ $primary == 's "802-11-wireless"' ]] || exit 0
      uid=$(id -u ${username}) || exit 0
      [[ -S /run/user/$uid/bus ]] || exit 0

      logger -t captive-portal "portal on Wi-Fi; opening login page for ${username}"
      # Runs in the user manager, which carries the session's Wayland/D-Bus env.
      systemd-run --user --machine=${username}@.host --collect --quiet \
        ${pkgs.bash}/bin/sh -c '
          ${pkgs.libnotify}/bin/notify-send -a captive-portal -u critical \
            "Captive portal" "Wi-Fi needs a login; opening it in the browser."
          exec ${pkgs.xdg-utils}/bin/xdg-open http://neverssl.com
        ' || logger -t captive-portal "could not reach the ${username} session"
    '';
  };
in
{
  networking.networkmanager = {
    settings.connectivity = {
      uri = "http://nmcheck.gnome.org/check_network_status.txt";
      response = "NetworkManager is online";
    };
    dispatcherScripts = [ { source = "${hook}/bin/captive-portal-hook"; } ];
  };
}
