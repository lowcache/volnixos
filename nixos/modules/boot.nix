# Boot loader & secure boot (kernel/perf config lives in
# ./hardware/asus-ryzen-nvidia/kernel.nix)
{
  config,
  lib,
  ...
}:
{
  assertions = [
    {
      assertion = lib.all (opt: lib.elem opt config.fileSystems."/boot".options) [
        "nosuid"
        "nodev"
        "noexec"
      ];
      message = "/boot must be mounted with nosuid, nodev, and noexec.";
    }
  ];
  boot = {
    #iinitrd.systemd.enable = true;
    loader = {
      systemd-boot = {
        # lanzaboote replaces systemd-boot and needs it off.
        enable = lib.mkForce false;
        configurationLimit = 10;
      };
      efi.canTouchEfiVariables = true;
    };
    lanzaboote = {
      enable = true;
      pkiBundle = "/etc/secureboot";
    };
  };
}
