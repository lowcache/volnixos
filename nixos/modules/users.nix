# Human accounts. The anon-mode policy uid lives in anonymous-mode/.
{
  config,
  username,
  ...
}:
{
  security = {
    # Only wheel may su (the anon uid included).
    pam.services.su.requireWheel = true;
    pam.services."su-l".requireWheel = true;
    # Memory-safe sudo; only wheel may execute it. Password still required.
    sudo.enable = false;
    sudo-rs = {
      enable = true;
      execWheelOnly = true;
    };
  };

  users = {
    # Root is tmpfs and passwords come from sops, so /etc/passwd is rebuilt
    # from this file every boot anyway; say so, and refuse imperative drift.
    mutableUsers = false;
    users = {
      root = {
        hashedPasswordFile = config.sops.secrets.root_password.path;
      };
      ${username} = {
        isNormalUser = true;
        hashedPasswordFile = config.sops.secrets.user_password.path;
        extraGroups = [
          "adbusers"
          "networkmanager"
          "wheel"
          "video"
          "docker"
          "uinput"
        ];
      };
    };
  };
}
