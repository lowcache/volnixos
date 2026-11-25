# Graphical session: greetd + noctalia-greeter launching niri via uwsm, plus the
# xdg portal routing overrides. niri itself is enabled in programs.nix.
{
  pkgs,
  lib,
  username,
  ...
}:
let
  # niri under uwsm (wayland-wm@niri.desktop) as a pickable session; the plain
  # niri.desktop entry would start bare niri-session instead.
  niriUwsm = pkgs.writeTextFile {
    name = "niri-uwsm";
    destination = "/share/wayland-sessions/niri-uwsm.desktop";
    text = ''
      [Desktop Entry]
      Name=Niri (UWSM)
      Comment=niri managed by uwsm
      Exec=${lib.getExe pkgs.uwsm} start niri.desktop
      Type=Application
      DesktopNames=niri
    '';
    derivationArgs.passthru.providedSessions = [ "niri-uwsm" ];
  };
in
{
  services.displayManager = {
    sessionPackages = [ niriUwsm ];
    noctalia-greeter = {
      enable = true;
      # Noctalia can push its theme to the greeter without a polkit prompt.
      passwordlessSyncUsers = [ username ];
      # greeter.toml. Remembered state lives in sync.toml (upstream 1.7.0 docs),
      # so declaring this doesn't reset the last session.
      settings = {
        session.default = "niri-uwsm";
        user.default = username;
        # The greeter doesn't read niri's layout and otherwise orders outputs by
        # discovery (HDMI came up left). An absent output is skipped; a listed one
        # without a `scales` entry renders at 1.0.
        output.layout = "eDP-1:0,0; HDMI-A-1:1920,0";
      };
    };
  };

  # sync.toml (last session, synced theme and outputs) and the synced wallpaper.
  environment.persistence."/persist".directories = [
    {
      directory = "/var/lib/noctalia-greeter";
      user = "greeter";
      group = "greeter";
      mode = "0750";
    }
  ];

  xdg.portal = {
    enable = true;
    extraPortals = [ pkgs.xdg-desktop-portal-gtk ];
    config.common.default = "*";
  };

  # Opt-in since 26.11. GUI tools that self-elevate (gparted) call pkexec,
  # which only works through the setuid wrapper plus a polkit agent (Noctalia's).
  security.polkit.enablePkexecWrapper = true;
}
