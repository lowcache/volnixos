# The volnix instance: machine identity, feature switches, and host-specific
# option values. How each feature WORKS lives in ../modules/; this file says
# what THIS machine IS.
{
  config,
  username,
  ...
}:
{
  imports = [
    ../modules
    ../vms.nix
    ../windows-vm.nix
    ../phone-agent
  ];

  networking.hostName = "volnix";
  time.timeZone = "America/Chicago";
  system.stateVersion = "24.11"; # do not bump

  vol = {
    anon-mode.enable = true;
    iphone-control.enable = true;

    # Cabled to the Panhandler → the Wi-Fi radio serves the Roku/phones (RTL8852BE, AP-capable).
    travel-bubble = {
      enable = true;
      apInterface = "wlp4s0";
      uplinkInterface = "enp3s0";
      # Galaxy ("InfernalDevice"), hardware MAC: "Phone MAC" set for the bubble SSID. Web UI for portal recovery.
      webuiMacs = [ "78:33:c6:76:66:50" ];
      # The Pi's tailnet IP: the device list in its web UI.
      reportUrl = "http://100.81.123.86:8080/api/bubble";
    };

    # Flipped to true by ~/Storage/luks-migration/05-post-boot.sh once the
    # partition was actually encrypted (migration done 2026-09).
    persistLuks = {
      enable = true; # persistLuks-flag
      uuid = "5ed6b5fc-331f-47cd-95a0-5f4ff9d613f2";
    };

    # NVIDIA (01:00.1) and AMD (66:00.1) HDMI audio sit on `pro-audio`, which
    # publishes one sink per PCM and buries the two outputs actually in use.
    # Realtek ALC256 (66:00.6) is the analog card and stays live.
    audio = {
      enable = true;
      parkedCards = [
        "alsa_card.pci-0000_01_00.1"
        "alsa_card.pci-0000_66_00.1"
      ];
    };

    # External 2 TB Seagate BUP Slim, bound by serial so it fires in any port
    # and never for another USB disk. Partition labels: RESCUE / MODELS / VOLBAK.
    backup = {
      enable = true;
      # Filesystem UUID of VOLBAK, not a USB serial — the serial differs per
      # driver (see the module's repoFsUuid description).
      repoFsUuid = "965cca42-99f0-4b1a-becf-5024d644ffc6";
      # Seagate BUP Slim bridge (ST2000LM007): UAS drops the device off the bus
      # under sustained writes. Force BOT.
      usbQuirks = [ "0bc2:ac19:u" ];
      passwordFile = config.sops.secrets.restic_password.path;
      # Plugging in is deliberate and restic is incremental (~3 min); the cooldown only
      # needs to absorb USB re-enumeration and replug loops, not half a day of work.
      cooldownHours = 1;

      # Two sources, two devices. /persist carries the machine (including
      # ~/.nix-config); ~/Storage is the second NVMe. The mkOutOfStoreSymlinks
      # from /persist into Storage are stored AS symlinks, so nothing is
      # captured twice by listing both.
      paths = [
        "/persist"
        "/home/${username}/Storage"
      ];

      exclude = [
        "/persist/swapfile" # 17G of nothing
        "/persist/lost+found"
        "/persist/var/lib/docker" # re-pullable images
        "/persist/var/lib/waydroid" # re-downloadable system/vendor img
        "/persist/home/${username}/.local/share/waydroid"
        "/home/${username}/Storage/.cache" # 30G, XDG_CACHE_HOME target
        "/home/${username}/Storage/tmp" # 23G, the TMPDIR scratch volume
        "/home/${username}/Storage/libvirt" # Windows VM disks, reinstallable
        "/home/${username}/Storage/lost+found"
        # Weights go to the MODELS partition instead — see models.mirrors.
        # fooocus/outputs is deliberately NOT excluded: that is artwork, and
        # ~/Pictures/fromAi/outputs symlinks into it.
        "/home/${username}/Storage/ollama"
        "/home/${username}/Storage/ai-generation/fooocus/models"
        "/home/${username}/Storage/ai-generation/forge/models"
        "**/node_modules"
        "**/__pycache__"
        "**/.venv"
      ];

      models = {
        enable = true;
        mirrors = {
          ollama = "/home/${username}/Storage/ollama";
          fooocus-models = "/home/${username}/Storage/ai-generation/fooocus/models";
          forge-models = "/home/${username}/Storage/ai-generation/forge/models";
        };
      };
    };

    ai-stack = {
      ollama = {
        enable = true;
        exposeToTailscaleVm = true;
        tailnetClients = [ config.phone-agent.phoneTailscaleIP ];
      };
      open-webui.enable = true;
    };
  };

  # Phone agent (S26 Ultra MCP integration, Phase 8). Bearer token is the
  # laptop's sops-materialized copy of the phone's token (matches the phone's
  # ~/.config/phone-agent/token). phoneTailscaleIP is stable per node key.
  phone-agent = {
    enable = true;
    phoneTailscaleIP = "100.65.161.34";
    tokenFile = config.sops.secrets.phone_agent_token.path;
    # Read-only, token-gated, bound to the MicroVM tap: the phone pulls from
    # ~/push, the laptop never pushes unsolicited. Needs the :8463 forwardPorts
    # entry in vms.nix to be reachable from the tailnet.
    enablePush = true;
    enableDisplay = true;
  };
}
