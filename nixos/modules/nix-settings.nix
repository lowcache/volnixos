# Nix daemon settings (Lix from nixpkgs), substituters, GC, and the nixpkgs
# config block.
{
  pkgs,
  username,
  ...
}:
{
  nix = {
    # Lix from nixpkgs (binary-cached, tracks nixpkgs updates). Replaces the
    # lix-project/nixos-module flake input, whose release branches lag behind
    # the lixPackageSets versions nixpkgs keeps around.
    package = pkgs.lixPackageSets.stable.lix;
    settings = {
      experimental-features = [
        "nix-command"
        "flakes"
      ];
      trusted-users = [
        "root"
        username
      ];
      # Own cache first: every miss elsewhere costs a round-trip, so query
      # volnixos before falling through to upstreams. Populated by CI
      # (.github/workflows/build.yml); key is public by design.
      substituters = [
        "https://volnixos.cachix.org"
        "https://nix-community.cachix.org"
        # ollama-cuda is substituted only from here.
        "https://cache.nixos-cuda.org"
        "https://cache.lix.systems"
        # cuda-maintainers.cachix.org removed 2026-09-17: the cache now answers
        # 401 ("doesn't exist or you're not authorized") on nix-cache-info, so
        # Lix rejected it as "not a binary cache" and warned on every command.
        # Nothing was being substituted from it. Re-add the URL and its key
        # together if it goes public again.
        "https://cache.numtide.com"
        # CachyOS kernel (nix-cachyos-kernel `release`). The old
        # attic.xuyh0120.win/lantian URL and key were dropped 2026-10-19 after
        # the server compromise (xddxdd/nix-cachyos-kernel#110); upstream
        # rebuilt it under this URL with a rotated key on 2026-10-24.
        "https://cache.lantian.pub/lantian"
      ];
      trusted-public-keys = [
        "volnixos.cachix.org-1:GUKpgN2Tzh67uYZtUaEsFr1U7UVLrFG1iCoF860CY5Y="
        "nix-community.cachix.org-1:mB9FSh9qf2dCimDSUo8Zy7bkq5CX+/rkCWyvRCYg3Fs="
        "cache.nixos-cuda.org:74DUi4Ye579gUqzH4ziL9IyiJBlDpMRn9MBN8oNan9M="
        "cache.lix.systems:aBnZU3F19808R5N0sczBmsWwI5YI+433R9M2iS2Hcy4="
        "niks3.numtide.com-1:DTx8wZduET09hRmMtKdQDxNNthLQETkc/yaX7M4qK0g="
        "lantian:WVGO7vsRMSEN+h7Lp7kv6SAmrkEXgUGbbXm7jMDjBuQ="
      ];
      min-free = 536870912; # 512MB
      max-free = 1073741824; # 1GB
      # GC roots for devshells (nix-direnv) keep their build inputs too.
      keep-outputs = true;
      keep-derivations = true;
      warn-dirty = false;
    };
    channel.enable = false;
    optimise.automatic = true;
    # Builds (make check, GATE=0 overrides) yield CPU and disk to the desktop.
    daemonCPUSchedPolicy = "idle";
    daemonIOSchedClass = "idle";
  };
  # Under OOM, builds die before the desktop; builders inherit it.
  systemd.services.nix-daemon.serviceConfig.OOMScoreAdjust = 1000;
  # QEMU user-mode for aarch64 builds (Panhandler Pi image, Nix-on-Droid);
  # also adds aarch64-linux to nix.settings.extra-platforms.
  boot.binfmt.emulatedSystems = [ "aarch64-linux" ];
  # Replaces nix.gc: --keep guarantees rollback targets regardless of age.
  programs.nh = {
    enable = true;
    clean.enable = true;
    clean.extraArgs = "--keep-since 7d --keep 3";
  };

  nixpkgs = {
    config = {
      allowUnfree = true;
      android_sdk.accept_license = true;
      permittedInsecurePackages = [
        "pulsar-1.133.1"
        "python3.14-python-jose-3.5.0"
      ];
    };
  };
}
