{ config, lib, ... }:
let
  inherit (config.lib.file) mkOutOfStoreSymlink;
  home = config.home.homeDirectory;
  # Live-edit links into the repo checkout (via /persist, its canonical path).
  dot = path: mkOutOfStoreSymlink "/persist${home}/.nix-config/dots/${path}";
  storage = path: mkOutOfStoreSymlink "${home}/Storage/${path}";
in
{
  xdg = {
    enable = true;
    # XDG_CACHE_HOME off the 4G tmpfs root, session-wide.
    cacheHome = "${home}/Storage/.cache";
    configFile =
      # Color engine for the niri/Noctalia session, then the live-edit dotfile dirs.
      # Home Manager writes no files under these (see home/shell.nix).
      lib.genAttrs
        [
          "color-engine"
          "niri"
          "noctalia"
          "kitty"
          "fastfetch"
          "cava"
          "fuzzel"
          "wlogout"
        ]
        (name: {
          source = dot name;
        })
      // {
        # force: Noctalia themes starship by replacing this link with a real file,
        # which would make HM refuse to clobber it and fail the switch.
        "starship.toml" = {
          source = dot "starship/starship.toml";
          force = true;
        };
        "kritarc".source = storage "krita-master/kritarc";
        "kritadisplayrc".source = storage "krita-master/kritadisplayrc";
      };
  };

  home = {
    file = {
      ".local/share/krita".source = storage "krita-master/krita";
      "Pictures/fromAi/outputs".source = storage "ai-generation/fooocus/outputs";
      # Android SDK and AVDs: multi-GB and re-downloadable, so Storage, not /persist.
      "Android".source = storage "Android";
      ".android".source = storage ".android";
      # Thunderbird's profile root (not ~/.config). Mail stores grow without bound,
      # so Storage rather than /persist; a path can be a symlink OR persisted, never
      # both (impermanence refuses a non-canonical target).
      ".thunderbird".source = storage "thunderbird";
      # Non-hidden alias of the repo: antigravity rejects hidden workspace paths
      # and doesn't resolve symlinks.
      "volnix" = {
        source = mkOutOfStoreSymlink "/persist${home}/.nix-config";
        force = true;
      };
    };
    persistence."/persist" = {
      directories =
        let
          dotfiles = [
            ".npm"
            ".cargo"
            ".rustup"
            ".ssh"
            ".ollama"
            ".gnupg"
            ".claude"
            ".codex"
            ".context-mode"
            ".gemini"
            ".nix-config"
            ".vscode-oss"
            ".antigravity"
            ".antigravity-ide"
            ".solc-select"
            ".foundry"
            ".ZAP"
            ".java"
            # nodecode is a living organism in lisp one SBCL process with a gateway that
            # stays runing in the background. it lives in ~/.nodecode thats its profile
            # its generations  everything that it defines for itself
            ".nodecode"
            # mcp-gateway runtime state (OAuth client ids + refresh tokens for remote
            # backends); unpersisted, every reboot forces re-authorization.
            ".mcp-gateway"
          ];
          config = [
            ".config/dconf"
            ".config/VSCodium"
            ".config/Antigravity"
            ".config/Antigravity IDE"
            ".config/Google"
            ".config/BraveSoftware"
            ".config/micro"
            # Prefs + logged-in session (32K); the audio cache follows XDG_CACHE_HOME.
            ".config/spotify"
            ".config/mcp-gateway"
            ".config/sops"
            ".config/memd"
            # rbw's imperative config and the desktop client's session.
            ".config/rbw"
            ".config/Bitwarden"
            # Vault registry, window state, per-vault plugin trust.
            ".config/obsidian"
            # settings.ini (vn1k/cursor plugin) + Noctalia's gtk.css.
            ".config/gtk-3.0"
            ".config/gtk-4.0"
            # rclone.conf holds the Google Drive OAuth refresh token (gd setup).
            ".config/rclone"
            ".config/gd"
            # Panhandler laptop agent: ph-unlock config and the quorum key share.
            ".config/panhandler"
            # Muse-Code Configuration
            ".config/muse"
          ];
          # Safety net for apps that hardcode ~/.cache and ignore XDG_CACHE_HOME.
          cache = [
            ".cache/pip"
            ".cache/noctalia"
            ".cache/nvidia"
            ".cache/llmfit"
          ];
          local = [
            ".local/share/npm-global"
            ".local/share/go"
            ".local/share/gem"
            ".local/share/fish"
            ".local/share/direnv"
            ".local/share/fonts"
            ".local/share/noctalia"
            ".local/share/keyrings"
            ".local/share/Google"
            ".local/share/flatpak"
            # waydroid's userdata partition (installed apps and their data).
            ".local/share/waydroid"
            ".local/share/applications"
            # opencode sessions, backing `tether continue`.
            ".local/share/opencode"
            ".local/share/Antigravity-x64"
            ".local/share/Antigravity IDE"
            ".local/bin"
            ".local/state/noctalia"
            ".local/state/wireplumber"
            ".local/state/memd"
            # rbw's encrypted vault cache.
            ".local/share/rbw"
            ".local/share/panhandler"
            # Cursor themes the vn1k/cursor plugin imports/builds; its default
            # theme pointer for X11 clients.
            ".local/share/icons"
            ".icons/default"
          ];
          flatpak-var = [
            ".var/app"
          ];
          home-dirs = [
            # Sole dev tree: lowcache/ (own repos), infernalbits/, ORGs/, stash/.
            "Code"
            "Monero"
            "Documents"
            "Downloads"
            "Pictures"
            "AppImage"
            "ZAP-Sessions"
            ".bin"
          ];
        in
        dotfiles ++ config ++ cache ++ local ++ flatpak-var ++ home-dirs;
      # Claude Code config/state, outside ~/.claude.
      files = [
        ".claude.json"
        # XCURSOR_* for the systemd --user session, written by vn1k/cursor.
        ".config/environment.d/90-xcursor.conf"
      ];
    };
  };
}
