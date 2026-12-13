# Keep driver crash dumps (amdgpu hangs and the like) that the kernel exposes
# under /sys/class/devcoredump and deletes after 5 minutes. kdump only covers
# panics. udev hands off to a systemd unit: udev kills slow workers, and zstd
# over a multi-MB dump is slow. Dumps can hold memory contents: root-only.
#
# Adapted from wimpysworld/nix-config (Blue Oak Model License 1.0.0,
# https://blueoakcouncil.org/license/1.0.0).
{ pkgs, ... }:
let
  outdir = "/var/lib/devcoredump";
  capture = pkgs.writeShellApplication {
    name = "devcoredump-capture";
    runtimeInputs = with pkgs; [
      coreutils
      gnused
      systemd
      util-linux
      zstd
    ];
    text = ''
      dev=''${1:?usage: devcoredump-capture devcdN}
      sys=/sys/class/devcoredump/$dev
      [[ -e $sys/data ]] || { logger -t devcoredump "$dev already expired"; exit 0; }

      failing=unknown
      if [[ -L $sys/failing_device ]]; then
        failing=$(readlink -f "$sys/failing_device" | sed 's|/sys/devices/||; s|/|-|g')
      fi
      stem=${outdir}/$(date -u +%Y%m%dT%H%M%SZ)-$failing

      zstd -q -19 -o "$stem.bin.zst" "$sys/data"
      journalctl -b -n 2000 --no-pager | zstd -q -19 -o "$stem.journal.zst" || true
      # Any write to data releases the kernel's copy.
      echo 0 >"$sys/data" || true
      logger -t devcoredump "captured $stem.bin.zst"
    '';
  };
in
{
  environment.systemPackages = [ capture ];
  environment.persistence."/persist".directories = [
    {
      directory = outdir;
      mode = "0700";
    }
  ];

  services.udev.extraRules = ''
    SUBSYSTEM=="devcoredump", ACTION=="add", KERNEL=="devcd[0-9]*", TAG+="systemd", ENV{SYSTEMD_WANTS}+="devcoredump-capture@%k.service"
  '';

  systemd.services."devcoredump-capture@" = {
    description = "Save kernel devcoredump %i before it expires";
    unitConfig.RequiresMountsFor = outdir;
    serviceConfig = {
      Type = "oneshot";
      ExecStart = "${capture}/bin/devcoredump-capture %i";
      TimeoutStartSec = "2min";
      # strict leaves /sys writable (no ProtectKernelTunables), as the release needs.
      ProtectSystem = "strict";
      ReadWritePaths = [ outdir ];
      ProtectHome = true;
      PrivateTmp = true;
      PrivateNetwork = true;
      ProtectKernelModules = true;
      ProtectControlGroups = true;
      ProtectClock = true;
      ProtectHostname = true;
      RestrictNamespaces = true;
      RestrictRealtime = true;
      RestrictSUIDSGID = true;
      LockPersonality = true;
      MemoryDenyWriteExecute = true;
      NoNewPrivileges = true;
      SystemCallArchitectures = "native";
      SystemCallFilter = [
        "@system-service"
        "~@privileged"
      ];
      CapabilityBoundingSet = [ "" ];
    };
  };
}
