# Boot loader & secure boot (kernel/perf config lives in
# ./hardware/asus-ryzen-nvidia/kernel.nix)
{
  config,
  lib,
  pkgs,
  ...
}:
let
  # Kernel, module tree (incl. NVIDIA) and initrd only take effect on reboot.
  # Default target is the system profile, so it also answers after `make boot`.
  # Idea from wimpysworld/nix-config (Blue Oak Model License 1.0.0,
  # https://blueoakcouncil.org/license/1.0.0).
  needsReboot = pkgs.writeShellApplication {
    name = "nixos-needsreboot";
    runtimeInputs = [ pkgs.coreutils ];
    text = ''
      new=''${1:-/nix/var/nix/profiles/system}
      changed=0
      for c in kernel kernel-modules initrd; do
        old=$(readlink -m "/run/booted-system/$c")
        cur=$(readlink -m "$new/$c")
        if [[ $old != "$cur" ]]; then
          echo "reboot advised: $c ''${old#/nix/store/*-} -> ''${cur#/nix/store/*-}"
          changed=1
        fi
      done
      ((changed)) || echo "no reboot needed"
      ((changed))
    '';
  };
in
{
  environment.systemPackages = [ needsReboot ];
  # Every switch/test path (nh, switch-detached) prints the verdict when it applies.
  system.activationScripts.needsReboot = ''
    if [[ -e /run/booted-system ]]; then
      ${lib.getExe needsReboot} "$systemConfig" | ${pkgs.gnugrep}/bin/grep -v '^no reboot' || true
    fi
  '';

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
