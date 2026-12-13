---
type: state
project: Vol NixOS
last_updated: 2026-12-13
status: active
---

# System State Inventory (`memory/state.md`)

This file is the single source of truth for the active configuration, mapping, and hardware state of **Vol NixOS**.

---

## 1. System & Hardware Profile

* **Hostname:** `volnix` | **OS:** NixOS 26.11 (Zokor) | **Shell:** Fish (HM)
* **Current generation (2026-10-02):** live via `make switch` — `/nix/store/ba3w51v9f4wqfz5v5jgxk4n8h73vn30a-nixos-system-volnix-26.11.20260917.f4a6f27`. Activates the 2026-09-30 audit fix pass (decisions.md #48) plus declarative `~/.omo` persistence; see mistakes.md 2026-10-02 for a bind-mount/Home-Manager-links ordering issue hit during this switch.
* **Desktop:** niri (Wayland, sole WM, default session) + Noctalia v5 (C++ shell)
* **Display:** Wayland native; XWayland via `xwayland-satellite` (`:0`, for xcb-only AppImages and Flatpak Qt5 apps; permanent startup pending).
* **GPU:** Hybrid AMD HawkPoint2 iGPU + NVIDIA RTX 4050 Mobile dGPU.
* **Audio (2026-09-24 — MODULE ACTIVATED, SPEAKER REGRESSION FIXED, HEADPHONE JACK-SENSE FAILING):** PipeWire 1.6.8 + WirePlumber 0.5.15 + ALSA/Pulse compat module `nixos/modules/audio.nix` activated via `make switch` (gen 247+). Codec mute bits were set at bootstrap (speaker pin 0x14 and headphone pin 0x21 both `Amp-Out vals: [0x80 0x80]`), causing all audio to be muted despite software volume controls at 100+%. Speaker mute bit cleared manually (`pactl set-sink-mute alsa_output.pci-0000_66_00.6.analog-stereo false`), sound restored. **Headphones detected by codec (hp_outs=1, node 0x21) but jack-sense reports "not available" — physical headphone insertion does not trigger detection.** Root cause under investigation (kernel driver, BIOS ACPI DSDT, or missing jack-detect kcontrol configuration). Audio module verified in closure; parked-card rules not yet applied (pending post-switch WirePlumber restart). Workaround: speaker output working; headphones troubleshooting deferred (todo.md).

## 2. Impermanence & Persistence Mappings

Ephemeral root (`tmpfs`, ~4 GB, wiped on boot). Permanent data on `/persist` (LUKS2-encrypted via `/dev/mapper/cryptpersist` mapper since 2026-10-03; see decisions.md #45 for architecture).

**User dotfiles (`~/.nix-config/dots/`):** `niri`, `noctalia`, `quickshell`, `kitty`, `cava`, `fuzzel`, `wlogout`, `starship.toml`, `color-engine`.

**Persisted home directories (not repo-tracked):** `~/.codex`, `~/.gemini` (Gemini/Antigravity agent state; moved from `dots/gemini` to persisted real directory via home-manager impermanence 2026-07-24).

**Krita:** Native `~/.config/kritarc`, `~/.config/kritadisplayrc`, `~/.local/share/krita` → `~/Storage/krita-master/`. Pykrita plugins live at `~/Storage/krita-master/krita/pykrita/`. Swap location: `~/Storage/tmp/krita-swap` (persistent NVMe, 269 GB free; prevents SIGBUS crashes from mmap-based caching on impermanence tmpfs). Swap directory persistence LIVE in gen 247 via `home.activation.ensureScratchDirs` (see mistakes.md 2026-08-24, decisions.md #36).

**AI outputs:** `~/Pictures/fromAi/outputs` → `~/Storage/ai-generation/fooocus/outputs`.

**Imperative nix-env profiles (2026-07-27):** `~/.local/state/nix/profiles` persisted to `persist.nix` (canonical store where `nix-env -iA nixos.<pkg>` writes `profile-N-link` + `channels` generation + manifest). Compat symlink `~/.nix-profile → ~/.local/state/nix/profiles/profile` recreated declaratively via `home.file` with `force = true` at each activation. Caveat: `nix-env -iA nixos.*` requires the `nixos` channel; confirm `nix-channel --list` post-boot if installs can't resolve it. Rationale: decisions.md #30.

**Cache enforcement (active 2026-06-17):** `xdg.cacheHome = "$HOME/Storage/.cache"`; `TMPDIR`, `PIP_CACHE_DIR`, `CLAUDE_CODE_TMPDIR` → `~/Storage/tmp`. `.cache/llmfit`, `.cache/noctalia` persisted.

**Quarantined fonts (2026-06-21):** Corrupt font `NoracleNerdFont-Regular.otf` moved to `~/Storage/tmp/quarantined-fonts/`. `fc-cache -f` rebuilt.

**Flatpak data (persisted 2026-06-22):** `/var/lib/flatpak` and `~/.local/share/flatpak` persisted (`hardware-configuration.nix:91`, `persist.nix:110`). Flathub remote added; `org.gimp.GIMP` 3.2.4 installed. Host fonts (`~/.local/share/fonts`, 2772 files) mounted read-only into Flatpak sandboxes via `filesystems=host`.

**Phone-agent ingest (2026-08-06):** Staged files from phone arrive at `~/ingest/staged/` (managed by phone-ingest-sync.timer). Delivered files moved to `~/ingest/delivered/` after hash verification.

**Android tools (2026-08-21):** `~/Android` (Studio SDK, ~1.4 GB) and `~/.android` symlink to `~/Storage/`. `/var/lib/waydroid` bind-mounted from `/persist/var/lib/waydroid` (~2.4 GB). Both moved to avoid filling the 4 GB impermanence tmpfs root (mistakes.md #13).

**Waydroid userdata (2026-08-21):** `~/.local/share/waydroid` bind-mounted from `/persist/.local/share/waydroid` to persist app installs/data across reboots.

**Spotify config (2026-08-24 — LIVE, verified gen 247):** `~/.config/spotify` persistence via impermanence bind-mount (bounded 32 KB config, lives in `/persist`). Verified active via findmnt.

**Thunderbird profile (2026-08-25 — WIRED & VERIFIED, AWAITING FIRST LAUNCH):** Symlink target `~/Storage/thunderbird` wired via home-manager `home.file` mkOutOfStoreSymlink. Symlink chain verified: `~/.thunderbird → home-manager-files/.thunderbird → hm_thunderbird → /home/lowcache/Storage/thunderbird`. Target directory exists (4.0K, created 2026-08-24) but is empty — Thunderbird has not run since persistence was configured. First launch will populate `profiles.ini`, account setup, filters, and mail stores. Persistence correctly wired; email/profile data will persist across tmpfs-root wipe once initialized.

**Obsidian vault (2026-10-09 — TRIAL ACTIVE, VERDICT 2026-10-16):** `~/Documents/Brain` (PARA folder structure: Projects, Areas, Resources, Archive; Daily notes template; Inbox) with config at `~/.config/obsidian` persisted via `home/persist.nix` impermanence bind-mount. Wired in home/default.nix via `programs.obsidian`; core plugins enabled, no community plugins during trial. Vault survives tmpfs-root wipe. Trial goal: evaluate second-brain workflow effectiveness (distinct from project-scoped `.memory/` system). Verdict checklist in Trial.md.

**Secrets (2026-06-09 rules, 2026-08-24 state):** Encrypted sops-nix credentials in `nixos/secrets.yaml`, persisted agent/tool state in `/persist`. `nixos/host-secrets.yaml` has uncommitted modifications (2026-08-24) tracking secret rotation state — commit before major branches.

## 3. MicroVMs — net-gate (Tor Relay) and anon-box (Workstation) (2026-08-06+)

### net-gate (Tor relay, rebuilt 2026-09-12, refined 2026-09-15, BOOT FAILURE 2026-09-16)

Host `vm-netgate` → `192.168.100.1`; guest → `192.168.100.2`. Tor `9040`/DNS `5353`/SOCKS `9050`. Fail-closed with readiness ladder L0-L4; only L4 releases workloads (decisions.md #42). Reverse-path filter set to loose in `nixos/modules/anonymous-mode.nix` (decisions.md #42 Amendment 2). Status: live. L4 selftest passed 2026-09-16 15:29 UTC (exit 185.100.85.25, loopback resolver unreachable, IPv6 egress blocked).

### anon-box (Anonymity Workstation Microvm, Verified 2026-09-16)

* **Status:** Working end-to-end. Guest has no direct routing; all traffic flows through net-gate to Tor. **L4 selftest passed 2026-09-16 15:29 UTC:** enforced path verified through Tor (exit node 185.100.85.25 detected), loopback resolver confirmed unreachable, IPv6 egress blocked. Verified from inside guest: `uid=1000(anon)`, `IsTor:true` with exit distinct from host, `/in` read-only, `/out` writable, single default route only.
* **Design:** Cloud-hypervisor microvm with read-only `/in` (host filesystem bind), writable `/out`, single default route via tap to net-gate gateway. Accessed from host via `anon-shell` command over vsock. Firewall + routing isolation intact.
* **Platform constraints (load-bearing, discovered 2026-09-16):**
  - cloud-hypervisor rejects `type = "bridge"` interfaces; bridges formed host-side (networkd enslaves plain taps into `br-anon`, host holds NO address on bridge).
  - Vsock is hybrid protocol (Unix socket + CONNECT/OK handshake), not kernel AF_VSOCK. `socat VSOCK-CONNECT` and `systemd-ssh-proxy` incompatible. Socket is 0700 microvm (requires root access from host).
  - iptables REDIRECT targets arriving interface primary address; dual-leg gateway must have listeners bound to both legs (silent blackhole if secondary listener missing).
  - `microvm.storeOnDisk = true` by default unless guest shares host `/nix/store`; guest closures curated, guest learns nothing of host packages.
  - Microvm share mounts have no `readOnly` option; read-only inputs require host-side `bind,ro` mounts that are then shared into guest.
  - Unit deps on `microvm@anon-box` re-emit `restartIfChanged`, overriding template `X-RestartIfChanged=false`. Unlike net-gate, anon-box restarts on `make switch`.
* **Guest network:** Guest 192.168.102.2, gateway 192.168.102.1 (tap created by microvm). Single default route `0.0.0.0/0` via gateway. No loopback resolver (uses host's if configured).

## 4. Active Workarounds

* **XWayland Satellite (2026-06-23):** `xwayland-satellite :0` running for Flatpak Qt5 apps and xcb-only AppImages (e.g. FireAlpaca). Manual-start only — permanent `spawn-at-startup` wiring still open (todo.md).

* **Ollama Pinned to 0.31.1 (2026-07-28):** `nixos/overlays/ollama.nix` pins `ollama-cuda` to pre-update nixpkgs rev `d407951`. Upstream 0.32.3 fails to build (CUDA Toolkit not found via setup-cuda-hook). Revert condition: retry 0.32.x+ on next flake update.

* **Flake-Update Overlays Active (2026-07-28):** `nixos/overlays/pandas-stubs.nix` (pytest 9.1.1 promotes a warning to a hard error under `filterwarnings=error`; overlay sets `PYTEST_ADDOPTS="-W ignore::pytest.PytestRemovedIn10Warning"`) and `nixos/overlays/niri.nix` (pins `libdisplay-info` to 0.3.0; niri 26.04's vendored `libdisplay-info-sys` caps at `<0.4.0`, nixpkgs bumped past it). Both cache-hit, no rebuild cost. Revert conditions documented in each overlay header.

* **TMPDIR split (2026-06-17):** User → `~/Storage/tmp`; daemon → `/nix/tmp`; Makefile `REBUILD_TMPDIR := $(HOME)/Storage/tmp`. Rationale: decisions.md #13.

* **Build fallback (2026-06-24):** Makefile `switch` carries `--option fallback true` — substituter redirect fallback. Revert condition: once upstream cert renewed.

* **statix lint failure (2026-08-24):** `nix flake check` fails at statix lint gate on `flake.nix:177-178` (assignment vs inherit). Trivial fixup (low priority). Host and droid targets evaluate clean.

* **Nixpkgs lock pin (2026-09-18, temporary):** flake.lock pinned to f4a6f271 (2026-09-17, nixos-unstable-small) ahead of flake.nix ref. Reason: playwright 1.63.0 at channel rev b1b8759 requires libmanette-0.2.so.0; upstream fix (commit 67bf9043) postdates channel by 47 minutes. auto-patchelf fails without it, blocking playwright-mcp → home-manager-path → toplevel. Workaround duration: ~2 days until nixos-unstable advances. Rollback: `nix flake update nixpkgs` once 67bf9043 lands (see todo.md).

* **Noctalia × PipeWire Reconnect (2026-09-19):** After `make switch` restarts wireplumber/pipewire, Noctalia (v5.0.1) does not reconnect to the new PipeWire daemon. Audio widgets show stale state (muted/wrong volume, visualizer flat, new sinks invisible). Workaround: `kill $(pgrep -f noctalia-wrapped); niri msg action spawn -- noctalia` (Noctalia is a niri spawn-at-startup scope, not a systemd unit). Root cause: upstream noctalia-dev/noctalia#3396 (no reconnect code in `pipewire_service.cpp`; open). User plans pipewire-tethered auto-restart later (see todo.md).

## 7. Niri Compositor + Noctalia v5 — PRIMARY DESKTOP

**Status:** niri + Noctalia v5 are the sole desktop (Hyprland + ii/quickshell fully removed, commit ee2efb4). 191 keybinds, `center-focused-column "on-overflow"`, `#B4FF00` focus-ring, starship `force=true`, compositor-aware Krita.

**Noctalia v5 plugin API (locked, verified against source rev 623210223c):** `[[panel]]` entry kind + full `ui.*` control exposure (input/scroll/select/slider/toggle) shipped upstream 2026-06-25; our fork branch is superseded/archived (decisions.md #23). IPC: `noctalia msg plugin <id> all <event> [payload]`; bar widget table is `barWidget.*`; theme commands are `color-scheme-set <source> <name>`; `runInTerminal(cmd)` takes one string via `/bin/sh -c`.

**Workspace navigation (2026-06-20):** `Mod+Shift+Page_Up/Down` and `Ctrl+Mod+Shift+Left/Right` move focused column to adjacent workspaces.

**Quake terminal (2026-06-25, live):** `kitten quick-access-terminal` (wlr-layer-shell singleton) — niri only spawns the script, kitty owns window/geometry via remote control on `unix:/run/user/1001/kitty-quake`. Keybinds: `Mod+Return` toggle, `Mod+Shift+Return` position, `Mod+Alt+Return` height, `Mod+Ctrl+Return` aspect (`dots/niri/config.kdl:136-139`). Focus policy `on-demand` (not `exclusive`, which blocked compositor keybinds). Cold-start socket bug fixed (`sock()` helper now ends `|| true` under `set -euo pipefail`). Architecture rationale: decisions.md #16. Gotchas: kitty conf has no trailing `#` comments; orphaned `.kitty-wrapped` processes hold the abstract socket (kill by pid). Full narrative archived (see archive_entries).

**Bar — dual wrap-around L-frame (2026-06-22, live, NOT yet committed to git — user-deferred):** Top bar (full width) + left bar (full height) join at top-left corner via `reserve_space = true` on both, squared seam corners, rounded outer corners. Ayu Green palette (`#AAD94C` lime primary, `#E6B450` gold secondary) unified across bar/kitty/starship via `dots/color-engine/apply_theme.py`. Backup: `~/.local/state/noctalia/settings.toml.bak.20260622-112626`. Next: capture to `dots/noctalia/config.toml` and commit (deferred, see todo.md). Full technical-constraints narrative archived (see archive_entries).

**Claude Code Companion Plugin (2026-06-26, V1 live; path corrected 2026-10-02):** `~/.local/share/noctalia/plugins/claude` → `~/CodeRepo/noctalia-plugs/noctalia-claude-plugin/` (own repo, `github.com/lowcache/noctalia-claude-plugin`; confirmed 2026-10-02 — the previously recorded `~/CodeRepo/claude-companion/` path no longer exists on disk). Pulse widget (`bell-ringing` glyph, top bar center) driven by Claude session hooks (SessionStart/UserPromptSubmit/PreToolUse/PostToolUse/Notification/Stop, merged into `~/.claude/settings.json`). MCP shim registered at `~/.nix-config/.mcp.json` (stdio): `get_window`, `get_workspace`, `get_media`, `get_shell_state`, `notify`, `set_theme_mode`, `set_color_scheme`, `remember`. Launcher `/cc` runs one-shot `claude` invocations via `runInTerminal`. Design philosophy (shell as senses/actuators, not a chat-UI port): decisions.md #24. Full verification narrative archived (see archive_entries).

**Plugin token optimization (2026-06-25):** 14 of 18 installed Claude Code plugins disabled to cut per-turn system-prompt overhead; 4 enabled (`nix-dev`, `devenv`, `feature-dev`, `impeccable`). Reversible via `claude plugin enable <name>@<marketplace>`.

**Scratchpad plugin (2026-06-24, active):** Note-taking widget + launcher provider at `~/.local/share/noctalia/plugins/scratchpad/`, shares state via `noctalia.state` + `notes.json`.

**Shell Prompt Theming — Starship M3 Roles (2026-09-05 — LIVE, Verified):** Starship prompt uses Noctalia M3 color role names (`primary`, `secondary`, `tertiary`, `on_primary`, `on_surface`, `surface_container`, `error`, `outline`) instead of terminal ANSI ramp (color0-color15). M3 supplies 36 role-based definitions; ANSI ramp covers only 16, discarding 20 role definitions and limiting prompt fidelity to terminal color capabilities. Implementation: community template at `~/.local/state/noctalia/community-templates/starship-m3/template.toml` (symlinked via `home.file` on activation). Template renders M3 palette to `$XDG_CACHE_HOME/noctalia/noctalia-palette.toml`, post-hook (`apply.sh`) injects it into `dots/starship/starship.toml` between `# >>> NOCTALIA M3 PALETTE >>>` markers. `dots/starship/starship.toml` uses `palette = "m3"` and M3 role names only; zero terminal indices remain. **Verified (2026-09-05):** Round-tripped scheme changes (Rosewater → Sapphire → Rosewater) confirms prompt accent matches M3 primary (RGB exact). Benefits: terminal-agnostic (works over SSH, restricted shells, any emulator). **Cleanup:** Deleted `dots/noctalia/palettes/volnix.json` (custom-palette layer redundant; Noctalia owns M3 emission). Corrected `home/shell.nix:137` comment. **Outstanding:** `dots/color-engine/apply_theme.py` is dormant; potentially destructive if run (line 145 greedy regex consumes M3 palette block). Decision pending (decisions.md #38, todo.md).

**Cursor Management (2026-10-12):** vn1k/cursor Noctalia plugin (community v1.0.0) owns cursor selection and switching. Nix installs `bibata-cursors` (all variants) and symlinks into `~/.icons/`; plugin manages `~/.icons/default/index.theme` and updates cursor on scheme change. Home-Manager's declarative `home.pointerCursor.name` setting disabled (was silent-failing on NixOS due to theme name mismatch and plugin's hardcoded XDG search paths). Plugin write targets persisted via impermanence bind-mount to `/persist`. `gsettings` available only in noctalia process environment (wrapper adds `gsettings-desktop-schemas` to `XDG_DATA_DIRS`). Upstream bugs filed at https://github.com/noctalia-dev/community-plugins/issues/996 (2026-10-12); both pending fix. See decisions.md #50 for gotchas and technical detail.

**Plugin Ecosystem Cleanup (2026-10-12):** 
- Visualizer+ (al3x/visualizerp) now working: Entire plugin built as `noctalia-visualizerp` in `home/shell.nix` (catalog rev 00d3171, helper prebuilt in bin/), linked to `~/.local/share/noctalia/plugins/visualizerp` via `xdg.dataFile`. Local data dir outranks catalog sources; plugin only rebuilds when dependencies change; blank-widget issue resolved.
- Settings.toml pruned: removed plugin_settings for 7 uninstalled plugins, cleared c3p-no from `plugins.enabled`, removed orphaned c3p-no orb/pulse widgets and wallpaper_depth bar_2 widget from `~/.local/state/noctalia/settings.toml`.
- Scratchpad prototype (June 2026 draft, no plugin_api) moved from `~/.local/share/noctalia/plugins/` to `~/CodeRepo/noctalia-plugs/scratchpad-Noctaliav5-plugin`.
- wallpaper_depth plugin disabled. LD_LIBRARY_PATH wrapper in `home/shell.nix` (see decisions.md #47) is now dead weight; cleanup decision pending.

## 9. Application Status

**Krita 6.0.2.1 + Font Gallery pykrita Plugin (SVG Text Engine, Native Shapes, 2026-08-24):** Native Krita (Nix build; Flatpak uninstalled 2026-06-22) with Font Gallery pykrita plugin providing a 3966-font browser UI. Krita 6.0.1 crashed on SVG text insertion (FreeType glyph rendering bug, upstream fix 2026-05-27); 6.0.2.1 (current nixpkgs version) fixed this — SVG `<text>` shapes now render correctly and are fully editable vectors. Full technical narrative: decisions.md #21. Font Gallery plugin refactored (2026-08-24) to insert native editable SVG text shapes via `createVectorLayer() + addShapesFromSvg()`, replacing the rasterize-to-paint-layer workaround (obsolete post-6.0.2). Plugin tested end-to-end in isolated harness (`<scratchpad>/ktest/`, Xvfb-driven Krita 6.0.2.1); 4/4 cases pass. Caveat: `Shape.remove()` in the Python API SEGVs on 6.0.2.1 (separate defect); avoid in plugins. Swap file location: `~/Storage/tmp/krita-swap` (persistent NVMe, 269 GB free; prevents SIGBUS crashes from mmap-based caching on impermanence tmpfs). Swap directory persistence LIVE in gen 247 via `home.activation.ensureScratchDirs` (see mistakes.md 2026-08-24, decisions.md #36). Testing harness at `<scratchpad>/ktest/` available for headless verification. G'MIC plugin patched and bundled (`overrides/gmic-qt-filtersview-nullptr-contextmenu.patch`). Fallback: GIMP 3.2.4 (Flatpak) or 3.0.8 native. Interactive on-canvas text tool (GUI) remains unverified.

**Brave Browser (2026-10-02 — Diagnostics Pending):** Version 153.1.95.101 experiencing unwanted popups/new-tab opens and page hangs requiring manual refresh to navigate (both behaviors never seen in this install before). Diagnostic procedure started; see todo.md "Brave Browser — Popups and Page Hangs" for investigation steps.

**Color Scheme — Ayu Green:** Live and synced across Noctalia bar, kitty, starship. Theme file `dots/color-engine/themes/ayu_green.json` (35 tokens, 77 roles). Palette: lime `#AAD94C`, gold `#E6B450`, cyan `#39BAE6`, navy base `#1F2430`.

**Cargo-installed tools:** `lonkero` 3.5.0 (2026-07-31) via `cargo install`, linked against `/run/current-system/sw/share/nix-ld/lib` (openssl) per `programs.nix-ld.libraries`; required clearing a stale fish universal var `OPENSSL_DIR` (mistakes.md #12).

**J-Space skill (2026-08-19, trial active):** Claude Code skill for workspace reasoning; locally patched for CLAUDE.md precedence + configurable `LEDGER_DIR`. Backups: `SKILL.md.bak.pre-houserules`, `scripts/jspace.py.bak.pre-houserules` in `~/.claude/skills/j-space/`. Discontinue if problems arise (user: trial run).

**Waydroid — Android container (2026-08-21, fully operational, GAPPS):** Session + container RUNNING, DHCP lease obtained, GAPPS images (system 2462.4M, vendor 535.5M). Persistence: `/var/lib/waydroid` and `~/.local/share/waydroid` both bind-mounted from `/persist`; `~/.Android`/`~/.android` symlinked to `~/Storage/`. tmpfs root stable at 3% (down from 100% before persistence — mistakes.md #13). Device registered for Play Store certification at google.com/android/uncertified; propagation in progress. Plain `waydroid` package in use, not `waydroid-nftables` (removed 2026-08-21 — was shadowing the system package on PATH, mistakes.md 2026-08-21 entry). **Structural ceiling:** hardware-backed (STRONG-tier) attestation apps (payment, banking, anti-cheat) cannot run under Waydroid — no TEE in a Linux container; not fixable (decisions.md #34). Full setup narrative archived (see archive_entries).

### Status and Restart

- 14 backends configured in `~/.config/mcp-gateway/gateway.yaml`: 11 previously live, ripwire (2026-11-03), netdata and chrome-devtools (added 2026-11-03).
- Gateway reads backend configs once per launch; no hot-reload (SIGHUP has no effect). Restart: `systemctl --user restart mcp-gateway`. netdata and chrome-devtools load on the next restart.
- Backups: `~/.config/mcp-gateway/gateway.yaml.bak.pre-netdata-cdm-20261103` (pre-2026-11-03 edit); `gateway.yaml.bak.pre-codetools-20261103`.
- Backend sourcing rule: decisions.md #62.

### Backend List (2026-08-24, updated 2026-11-03)
- **Cloudflare:** cloudflare-builds (6 tools, OAuth to Builds dashboard), cloudflare-docs (2 tools, static)
- **External APIs:** gsc (Google Search Console, 8 tools, service-account auth), github (44 tools, PAT auth), context7 (2 tools)
- **Content tools:** markitdown (1 tool, local), open-websearch (6 tools, free Brave API)
- **Utilities:** filesystem (14 tools, local), noctalia MCP shim (8 tools, stdio, not via gateway)
- **Playwright:** browser automation (23 tools via managed service, requires auth)
- **Code tools:** ripwire (per-call `path` argument; no Nix grammar, for non-Nix repos such as memd, volinit, tweakcc). Gateway entry must be `ripwire --mcp`; bare `ripwire` is the CLI and exits, causing `Backend timeout: ripwire`.
- **Observability:** netdata (agent's own `/mcp` endpoint, `http_url`). Sensitive `execute_function` targets (systemd-journal, processes) need a Netdata MCP API key; not wired.
- **Browser:** chrome-devtools (`chrome-devtools-mcp-nix` wrapper).
- Code-tools gotcha: `gateway_list_servers` reports tools_count 0 for hot-reload-added backends until tools are listed. Stale counter, not failure.

### GSC Integration (2026-08-24, Live and Verified)
- Service account: `cache-poor-blogs@dogwood-envoy-506516-e3.iam.gserviceaccount.com`
- Properties: `sc-domain:infernalcode.com` (siteFullUser), `sc-domain:hotelevangelism.blog` (siteFullUser)
- Tools: `list_sites`, `search_analytics`, `index_inspect`, `list_sitemaps`, `get_sitemaps_report`, `list_crawl_issues`, `get_crawl_issue_report`, `detect_quick_wins`
- Search analytics are NOT cached in memory (stale rapidly). Query `gsc/search_analytics` at query time.
- Opportunity: infernalcode.com `/desktop/noctalia/` has high impressions at position ~9 with CTR well below expected for that position. Title/meta-description rewrite is the lever.

### Hot-Reload and Security
- Restart required for any backend config change (see Status).
- Outstanding: GitHub PAT in `~/.config/systemd/user/mcp-gateway.service` is plaintext. Move to sops secrets once gateway supports `sops-nix` credential injection (not implemented).

## 11. Flake Templates — Five Language Scaffolds

* **Location:** `.nix-config/templates/{ruby,hugo,python,go,lua,luau}`. Each is a complete project mold.
* **Contents per template:** flake.nix (with `checks` attrset for named gates), .envrc (direnv flake integration), .gitignore (project-scoped, not copied), README.md (template-specific guidance).
* **Usage:** `nix flake init -t ~/.nix-config#<language>` (must specify language; no `templates.default` by design, prevents silent mismatches).
* **Verification status (all live-tested on real consumers):** lua → drive-health `make unit` rc=0 (lua5.4 + LuaJIT tested); luau → claude-companion noctalia plugin (type-check verified, discovery-driven gates prevent false negatives); python → memd 255 pytest tests pass; hugo → wiki builds rc=0; go → produces working binary; ruby → bundlerEnv build succeeds.
* **Lua vs Luau (2026-09-06):** Separate templates for two Lua variants. `lua` (Lua 5.4/LuaJIT) = drive-health (33 `.lua` harnesses). `luau` (strict Lua) = community-plugins + plugin projects (337+ `.luau` files). Luau template uses discovery-driven gates to prevent undeclared-reference false negatives (decisions.md #40). Lua template uses list-based gates. Gotcha: `pkgs.luarocks` defaults to lua5.2; use `pkgs.${luaAttr}.pkgs.luarocks` to match your version.
* **Known gap:** luau-lsp for nvim/wezterm integration (user does not use these; discovery mechanism suffices for current consumers). Deferred, low priority.
* **Implementation constraint:** All template `.nix` files sit inside `${self}` and must pass this flake's nixfmt/statix/deadnix gates. Rules out lambda-based option lists (deadnix flags unused arguments); use attrset of strings instead.
## 12. Backup Hardware Status (External USB Drives)

**Seagate 2TB Backup Drive (`sda`, VID 0bc2, PID ac19; SN 00000000NAEA54PH):**
- Capacity: 2.00 TB. Partitions: sda1, sda2 (ext4), sda3 VOLBAK (ext4, UUID 965cca42-99f0-4b1a-becf-5024d644ffc6, restic repo). Also labels MODELS, RESCUE.
- Mount point: `/mnt/models/...` (restic repo + model mirrors). User reports the backup automount is not `/mnt/backup` (2026-10-31).
- By-id alias differs by bus driver: `...NAEA54PH` under uas, `...ZDZSRV15` under usb-storage (2026-10-30). Key ops off ID_FS_UUID or label VOLBAK, not by-id.
- Bus mode: forced BOT via kernel cmdline `usb-storage.quirks=0bc2:ac19:u`; built-in IGNORE_UAS quirk also matches. Do NOT force UAS: bridge drops under sustained write (`data cmplt err -71`), corruption risk on backup.
- Throughput: ceiling ~10-15 MB/s (BOT, SMR 2.5"). Restore of ~122 GiB ~3 h. Sustained read ~7.7 MB/s measured (anomaly, open in todo).
- Runtime power: usbcore autosuspend disabled (`echo -1 > /sys/module/usbcore/parameters/autosuspend`) and `power/control=on` pinned for 0bc2:ac19 via `~/Storage/tmp/seagate-catch.sh`. Idle-disconnect fixed. A 4K direct read every ~3 s keeps it awake through quiet phases.
- Power-off: vol-backup teardown (`powerOffWhenDone=true`, `udisksctl power-off` in ExecStopPost) powers the drive off after each run. Path: udev -> vol-backup.service (12 h cooldown skip -> teardown). Mask vol-backup.service to inspect manually.
- SMART (2026-10-30): PASSED. Current_Pending 0, Offline_Uncorrectable 0, CRC 0, Reallocated 8. One historical uncorrectable (old, stable). Unrecovered read at sector 3574956888 logged 2026-09-24 during vol-backup run; restic check passed then.
- Health rule: trend pending/reallocated counts across backup runs. If climbing, replace drive and re-seed restic repo. Do NOT rely on `restic check` alone.

**Backup system (vol.backup):** `nixos/modules/backup.nix`, enabled at `nixos/hosts/volnix.nix:53`. Restic repo on VOLBAK backs up `/persist` and `~/Storage` (minus throwaway excludes). Restic password is sops `restic_password`. Latest snapshot 7f678a5e (2026-10-30 21:06); 10 snapshots since 2026-10-22; structural `restic check` clean.

## 13. CI/Deployment Infrastructure

**Cachix CI Token (2026-09-28 Rotated):** GitHub Actions credential for pushing to public `volnixos` cache. Prior token (cache-scoped, created 2026-08-26) carried Cachix default 30-day expiry and expired 2026-09-25T10:11Z, causing CI build failures 2026-09-25/26 (runs 36094076894, 36231008195 failed with auth error at cachix-action step; 1m45s in). Token was cache-scoped (correct, safer than account-scoped), but 30-day expiry was unnecessarily aggressive. Replaced with new cache-scoped read/write token, 1-year expiry (expires ~2027-09-28). Token stored via GitHub secret `CACHIX_AUTH_TOKEN` using interactive `gh secret set` prompt (avoids trailing newline gotcha from piped echo). Documentation in `.github/workflows/build.yml:8` corrected to reflect cache-scoped nature (commit 3f2e952). Also fixed in same commit: stray double blank line in flake.nix that failed formatting gate after 1h39m CI burn (cost of discovering lint error late in build cycle). Gotcha: `cachix-action` accepts only `authToken` and `signingKey` — no OIDC/tokenless auth path available. Public cache `volnixos` requires write token for CI push; read-only substituter access is unrestricted.
## 14. Cross-Architecture Build — binfmt aarch64 (2026-10-16, NOT YET SWITCHED)

- `boot.binfmt.emulatedSystems = [ "aarch64-linux" ]` in `nixos/modules/nix-settings.nix` (added 2026-10-16, uncommitted).
- Adds qemu-user 11.1.1 + `qemu-aarch64-binfmt-P` to the closure (+126 MiB).
- Purpose: build the Panhandler Pi image (aarch64) on this host; also makes Nix-on-Droid closures buildable here (see 03f3a02).
- Status: gate and build pass; not yet activated via `make switch`.
## 15. Travel Bubble — Laptop Wi-Fi AP (2026-10-19)

- Module: `nixos/modules/travel-bubble.nix`, enabled as `vol.travel-bubble` in `nixos/hosts/volnix.nix`. wlp4s0 = AP, enp3s0 = uplink.
- NM profile `vol-bubble`: AP, 5 GHz ch36, WPA2-CCMP, shared 10.74.0.1/24, autoconnect=false. SSID/PSK come from host-secrets.yaml keys `bubble_ssid`/`bubble_psk` via sops template `vol-bubble.env`.
- Clients get DNS 10.73.0.1 (Pi blocky) via `/etc/NetworkManager/dnsmasq-shared.d`.
- Lifecycle: NM dispatcher starts `vol-bubble.service` when enp3s0 leases with DHCP4_DHCP_SERVER_IDENTIFIER=10.73.0.1, and stops it when enp3s0 goes down. The service holds the AP up and a systemd-inhibit (lid/sleep/idle) for its lifetime. Unit has Restart=on-failure, RestartSec=5, startLimitIntervalSec=120, startLimitBurst=10 (uncommitted in `.nix-config` as of 2026-11-11). The dispatcher event is one-shot, so a unit that fails before wlp4s0 is ready otherwise stays down while NM autoconnects the hotel profile. Cold-boot effect not yet observed.
- Firewall: wlp4s0 input allows udp 53/67 and tcp 53 only. Chain `vol-bubble-fwd` in FORWARD matches 10.74.0.0/24, not wlp4s0. Bubble to Pi DNS only; bubble to enp3s0 plus replies; all other bubble traffic dropped (fail-closed). See decisions.md #52.
- Hardware: RTL8852BE (rtw89, firmware rtw8852b 0.29.29.18). Driver accepts AP mode; combos #channels<=1, so AP and STA cannot run off-channel concurrently. US regdomain; ch36 has no NO-IR flag. Kernel regdomain is not yet pinned in config (todo.md).
- Status (2026-10-19): AP on air and working. Phone associated on 5 GHz ch36 (lease 10.74.0.40, -25 dBm, ~1.5 MB traffic). AP visible at signal 100 on 2.4 GHz ch6 to the Pi scanner. DNS reaches Pi blocky (BLOCKED responses seen). Uplink reachability and drop of all other bubble traffic not yet verified.
- Gotcha (2026-10-19): a stuck Bluetooth state (laptop held an A2DP link to earbuds sitting in their case) suppressed AP beacons. Clear with `bluetoothctl power off && bluetoothctl power on`; this left user PipeWire unresponsive, fix with `systemctl --user restart pipewire pipewire-pulse wireplumber`. No automatic BT power-cycle (decisions.md #55).
- Kernel: flake.lock pinned to cachyos 7.2.9 (cachyos-kernel 7.2.11 and its nixpkgs node bump reverted to c157d99^). See decisions.md #53.

## 16. Google Drive CLI — gd (2026-10-19)

- Package: `pkgs/gd/` (overlay attr `gd-drive`; installed binary is `gd`; `termUi` in `home/pkgs.nix`; `checks.gd`). The attr was renamed from `gd` because `pkgs.gd` is nixpkgs libgd (commit 1ca450b; see mistakes.md 2026-10-19). Built over rclone. Verbs: push/pull/pick/find/cat/put/mv/rm/link, sync up|down (dry-run + confirm), bisync, mount.
- Persistence: `.config/rclone` (OAuth refresh token) and `.config/gd` → `/persist`.
- Session vars: `GD_SYNC_LOCAL` = `~/Storage/Drive` (synced folder); `GD_BACKUP_DIR` = `~/Storage/gd-backup` (sync-down backups). rclone cache follows XDG_CACHE_HOME into Storage.
- fuse deliberately not in runtimeInputs: a store `fusermount3` would shadow the setuid wrapper.
- Not verified on volnix: `gd setup`, `gd mount`, full-system eval (built and tested standalone only, from a cloud session).
## 17. /persist Unlock — TPM2 + PIN (2026-10-23)

- Config: `persist-luks.nix` sets `crypttabExtraOpts = [ "tpm2-device=auto" ]`; stick gate disabled in `nixos/hosts/volnix.nix`. Gate and build passed; crypttab verified.
- Not yet enrolled or booted: TPM2 + PIN enrollment, stick keyslot wipe, and header backup are user sudo steps (todo.md).
- Until enrollment, the recovery key is the only working unlock (passphrase slot removed by `08-kill-slot.sh`).
- Decision: decisions.md #45.
## 18. Agent Email — Thunderbird Bridge (2026-10-23)

- Access path: nixpkgs `thunderbird-cli` (`tb`, `tb-bridge`, `tb-mcp` 1.1.0) reaches the Thunderbird bridge on 127.0.0.1:7700 for all 10 configured accounts.
- Bridge runs as a user service defined in `home/thunderbird-bridge.nix`. Auth is mandatory: requests without the matching token are rejected (AUTH_REQUIRED). Token is the sops secret `tb_auth_token`, exported as `TB_AUTH_TOKEN`.
- `tb` is wrapped with `TB_AUTH_TOKEN` via envSecrets. `mcp-gateway-start` exports `TB_AUTH_TOKEN`. Gateway backend `thunderbird` is defined in `gateway.yaml`.
- Packaging: bin-only buildEnv, because the three packages collide on `lib/node_modules/thunderbird-cli`. The release XPI is unsigned; Thunderbird accepts it (`signatures.required=false`).
- Verified 2026-10-23: bridge rejects missing and wrong tokens; gateway `email_stats` returns data.
## 19. Tailscale Host LocalAPI Bridge — Read-Only (2026-10-23)

- Host `tailscale` CLI reads the guest tailscaled over `/run/tailscale-vm/tailscaled.sock` (lowcache 0600), served by `tailscale-vm-localapi.socket` (Accept=yes, defined in `nixos/vms.nix`).
- Each connection relays through `anon-vsock.py` hybrid-vsock handshake as microvm:kvm to guest `tailscale-localapi-vsock` (socat VSOCK-LISTEN:1024 -> tailscaled.sock, DynamicUser).
- Access is read-only: tailscaled grants a non-root, non-operator unix peer read-only access (ipn/ipnauth IsReadonlyConn, tailscale 1.104.1). `tailscale` wrapper on PATH adds `--socket`.
- Verified 2026-10-23: `tailscale status` lists peers; `tailscale set --shields-up=true` returns "Access denied: checkprefs access denied"; ShieldsUp stays false.
- Built uncommitted (inbox 2026-10-23). Activated in generation 340 on the first switch, which exited 4 (see mistakes.md 2026-10-23).
- Do not set `--operator` in the guest or run the guest relay as root; either makes the socket writable. See decisions.md #57.
## 20. Kernel and Binary Caches (2026-10-28)

* **Running kernel:** cachyos 7.3.0 (`uname -r` 7.3.0-cachyos, verified 2026-10-28 after reboot).
* **NVIDIA:** userspace and module 595.112.07 active; `nvidia-smi` reports no driver/library mismatch.
* **Substituters:** `https://cache.lantian.pub/lantian` active (key in `nixos/modules/nix-settings.nix`). `attic.xuyh0120.win` removed.
* **Kernel input:** `nix-cachyos-kernel` follows the release branch; 7.3.0 substitutes from lantian. Lantian substituter, CI NIX_CONFIG, and kernel input changes are uncommitted.
* **ollama-cuda 0.40.15:** absent from volnixos.cachix and cache.nixos.org (404); present in cache.nixos-cuda.org (narinfo 200; key `cache.nixos-cuda.org:74DUi4Ye579gUqzH4ziL9IyiJBlDpMRn9MBN8oNan9M=`, verified by `nix store verify`). Otherwise builds once in CI.

## 21. Dev Tree Layout — ~/Code Consolidation (2026-11-02)

- Persisted dev root: `~/Code` (only dev tree persisted by `home/persist.nix`). Retired as persisted roots: `~/CodeRepo`, `~/Projects`, `~/unDevel`.
- `~/Code/lowcache/`: lowcache-owned repos and own workspaces. Profile repo `lowcache/lowcache` at `~/Code/lowcache/lowcache`.
- `~/Code/infernalbits/`: org repos.
- `~/Code/ORGs/`: empty, reserved for other orgs.
- `~/Code/stash/`: former `Projects/*`, `unDevel/*`, and third-party Dark-Moon.
- pnpm store: `~/Code/.pnpm-store`.
- Backup of former Projects/unDevel: `~/Storage/org-stash` (kept until user deletes it).
- Lowcache GitHub repos with no local clone are not cloned; user prunes/archives via web UI.
- Path rule for legacy references: `~/CodeRepo/<x>` → `~/Code/lowcache/<x>`; infernalbits repos → `~/Code/infernalbits/<x>`.
## 22. Wiki Sync Pipeline — docs/wikifixins Auto-Drain (2026-11-03)

- Implemented in `home/wiki-sync.nix` + `home/wiki-sync.sh`. A user path unit (PathChanged on `docs/wikifixins`) starts a oneshot service that waits 90 s of quiet.
- Pending = fixin files whose sha256+name is not in the wiki repo's committed `.wikifixins-applied` ledger.
- Each pending batch runs `claude -p --model sonnet` in a wiki worktree on branch `wiki-sync/<ts>` (worktree root `~/Storage/tmp/wiki-sync`), then `make build`, local commit, `make deploy` (wrangler, sops `cloudflare_api_token`, verify), then fast-forward wiki main. Never pushes.
- Wiki repo: `~/Code/lowcache/hugo.web/wiki.infernalcode`.
- Agent sandbox: `--setting-sources project`, `--strict-mcp-config`, `dontAsk`, Edit/Write limited to `./content/**`, no Bash, Read denied on `/run`, `~/.ssh`, `~/.config`, `~/.claude`. The script re-checks that only `content/` changed.
- Ledger seeded 2026-11-03 with every fixin through 2026-10-28. 2026-11-24: drain of 2026-11-12-phone-display and 2026-11-17-iphone-control ran (wiki ff555a2, deployed, 40-URL verify OK); both seeded at current hashes (wiki 9965789); `wiki-sync status` empty.
- Ledger dedup is newest-wins (`tac | sort -k2 -u | tac`, repo commit ff94b2b). The installed script keeps the old dedup until the next home-manager activation (user gate).
- Removed: `scripts/wikifixin-drift.py`, its PostToolUse hook in `.claude/settings.local.json`, and the wiki's `.drift-pending` queue.
- Full drain of remaining fixins gated on Phase 3 hardware tests.

## 23. Netdata Monitoring Dashboard — Web UI Build (2026-11-03)

- `monitoring.nix` (2026-10-29) runs Netdata on :19999.
- Web dashboard enabled via `package = pkgs.netdata.override { withCloudUi = true; }`. nixpkgs default `withCloudUi = false` disables the dashboard and serves API only (every page 404).
- Cloud UI build is unfree (NCUL1): built locally, not substituted from cache.
- Netdata MCP wiring: see §10 (netdata backend); API key for sensitive functions outstanding (todo.md).
## 24. 2nd Brain — `brain` Command, Idle Capture, Niri Mod+B (2026-11-06)

- Flake input `brain` = `github:lowcache/2nd-brain` (follows nixpkgs). Modules: `home/2nd-brain.nix`; script `home/2nd-brain.sh` provides the `brain` command; `brain-check.timer` runs the check.
- Idle resume command: `dots/noctalia/2nd-brain.toml`.
- niri `Mod+B` runs `brain capture`. The untracked `dots/niri/scripts/brain-capture.sh` was removed.
- Gotcha: `.gitignore` pattern `[Ss]cripts` ignores all of `dots/niri/scripts/`; scripts there are never versioned.
- Privacy: this repo is public. 2nd Brain personal settings live only in the vault's plugin `data.json`, never in this repo.
## 25. HDMI-A-1 (NVIDIA card1) Hotplug — cardwire-drm-replay (2026-11-12)

- HDMI-A-1 is wired to the NVIDIA dGPU (card1, PCI 0000:01:00.0).
- cardwire 0.12.3 `battery_auto_switch` on battery sets Integrated and blocks card1 via eBPF/LSM. cardwire emits only a D-Bus `Block` PropertiesChanged on unblock and no DRM uevent. niri/smithay enumerate DRM cards at startup and on udev `add` only, so card1 is missed on AC→Hybrid.
- System unit `cardwire-drm-replay` (nixos services.nix): `gdbus monitor` on cardwire; on `'Block': <false>` resolves PCI via Gpu.GetDevice and runs `udevadm trigger --action=add` on that card. Repeat adds are no-ops (smithay UdevBackend dedupes known devnums).
- Manual equivalent: `sudo udevadm trigger --action=add --subsystem-match=drm --sysname-match=card1`.
- dGPU cycles D0↔D3cold roughly every 22 s before niri holds it (cardwire log). Cause unknown.

## 26. Phone Agent — Shevery (Shizuku fork), adb TCP 5555 (2026-11-12)

- Phone runs Shevery (Shizuku fork) with built-in re-initialisation. The Automate-driven Shizuku persistence script is retired.
- adb TCP 5555 remains open for phone-agent. The mechanism that re-establishes `adb tcpip 5555` after a phone reboot is unconfirmed.
- CLAUDE.md Phone agent section reflects this.
## 27. Phone Desktop on HDMI-A-1 — scrcpy Virtual Display (2026-11-12)

- Module: `nixos/phone-agent/display.nix`, option `phone-agent.enableDisplay`. Built into config; built script live-tested (DeX on virtual display, window fullscreen on HDMI-A-1).
- niri rule: window title `phone-display` → fullscreen on HDMI-A-1. Match on title because scrcpy app-id is `.scrcpy-wrapped` (Nix wrapper).
- scrcpy `--new-display` on S26 Ultra (One UI, Android 17) starts DeX (`com.honeyspace.dexservice.SecondaryLauncher`). `--no-vd-system-decorations` suppresses DeX so another WM can own the display.
- Phone has 4Zones installed via adb: `uk.mr_biz.fourzones` 0.9.1-beta (sha256 verified).
- Unresolved: Noctalia per-monitor `layer = "top"` override for bar/datetime on HDMI-A-1 (proposed, unanswered); HDMI scale 1.25 sharpness; phone fingerprint prompt flicker (no evidence captured).
## 28. nodecode — Local Release-Style Package (2026-11-13)

- Package: `pkgs/nodecode/package.nix`; overlay `nodecode`; flake output `packages.x86_64-linux.nodecode`; installed via `home/pkgs.nix`. Replaces `pkgs.llm-agents.nodecode` (broken; see mistakes.md 2026-11-13).
- Mirrors upstream `just release` + pack.sh: `nodecode-context` cells fetched at the rev pinned in bundle.json (build fails if `cellsSrc.rev` drifts from bundle.json); dump via program-op into `$out/lib/nodecode/`.
- Build runs upstream compile-cells.sh as a gate (its trial score gates the build), then deletes `$out/lib/nodecode/src/fasl`. No shipped fasls: Nix store mtimes are 1970, older than the ASDF action stamps in the dumped image, so every shipped fasl read as stale and recompiled into the read-only `src/fasl` (failed at runtime with "Read-only file system"). Cells compile at runtime into XDG_CACHE_HOME instead.
- Fasl fix not yet activated (needs `make switch`; see todo.md).
- Built with stock nixpkgs SBCL 2.6.9.
- No wrapper. The binary locates `src/` beside its resolved path and bakes that path into `nodecode gateway on` systemd units. `resources/` must sit beside `src/` (theme.lisp reads it at compile time).
- `dontStrip` and `dontPatchELF` are load-bearing (core is appended to the ELF). The build patchelfs a copy of the SBCL runtime with a RUNPATH and dumps on that copy, because the image reopens libssl/libsqlite3 by soname at start.
- Runtime state: `~/.nodecode` (persisted). Warm image (~660 MB) under XDG_CACHE_HOME (`~/Storage/.cache`). Self-update auto-disables (no installer `current` link).
- Bumping: update both revs and hashes, then rerun the build.
## 29. Travel Bubble Client Reporting — Panhandler Feed (2026-11-16)

- Module: `nixos/modules/travel-bubble.nix`. Option `vol.travel-bubble.reportUrl` = `http://100.81.123.86:8080/api/bubble` (Pi, reached over tailnet).
- Units `vol-bubble-report.service` and `vol-bubble-report.timer`: run every 30 s while `vol-bubble.service` is up (wantedBy/partOf `vol-bubble.service`).
- Each run reads `/var/lib/NetworkManager/dnsmasq-wlp4s0.leases` and `ip -j neigh`, then POSTs JSON to the Pi. DynamicUser; IPAddressAllow restricted to tailnet.
- Why: bubble clients are masqueraded behind enp3s0, so the Pi cannot enumerate them. The Pi accepts reports only from volnix tailnet IPs.
- Commit 3df1b3a. Gate exit 0; build adds exactly 3 units. Not switched as of 2026-11-16 ~01:45 UTC (user runs `make switch`).
## 30. iphone-control — vol.iphone-control Package (2026-11-17)

- Package: `pkgs/iphone-control` (github.com/derrors/iphone-control v0.2.7, buildRustPackage from source; no fork). Exposed as `vol.iphone-control`.
- Build: nativeCheckInputs include `cacert` (reqwest loads system roots) and `bashInteractive` (completion test uses `complete` builtin). Completions generated with `IPHONE_CONTROL_LANG=en` (unset defaults to Chinese).
- Install: package-managed; `service install` detects the declared unit via `systemctl --user cat`; `update` refuses non-installer binary ("Development build").
- Persistence: `/var/lib/lockdown` persisted as plain path (usbmuxd chowns/chmods it to 02775 usbmux at every start). The daemon's logs dir is also a persistence bind mount; on the first switch that creates it the daemon must be restarted once (see mistakes.md 2026-11-17).
- MCP: gateway backend `iphone` runs `iphone-control mcp`, defined in persisted `~/.config/mcp-gateway/gateway.yaml` (backup `gateway.yaml.bak.pre-iphone-control-20261117`). The backend declares `env: ICTL_SOCKET: "${XDG_RUNTIME_DIR}/iphone-control/ctl.sock"` because mcp-gateway passes backends only HOME/PATH/TMPDIR. Claude/Codex registration not used (would write /nix/store exe path into `~/.claude.json`).
- Target device: iPhone 18 Pro, iOS 27+ native route (no Apple ID / WDA).
- Status: switched 2026-11-17; daemon running. Gateway → mcp → daemon verified via `iphone_status` (no phone attached). Live phone test pending.
## 31. noctalia-greeter — Login Greeter (2026-11-23, Default)

* Login greeter is `services.displayManager.noctalia-greeter` (nixpkgs 1.7.0) in `nixos/modules/desktop.nix`. tuigreet and the trial specialisation are removed.
* `services.displayManager.noctalia-greeter.settings`: `session.default = "niri-uwsm"` (`uwsm start niri.desktop`, session `wayland-wm@niri.desktop`), `user.default = lowcache`, `output.layout = "eDP-1:0,0; HDMI-A-1:1920,0"` (commit 1beebdc).
* Live DRM (2026-11-24): card1 = NVIDIA 0000:01:00.0 (eDP-1 disconnected; HDMI-A-1 connected/enabled). card2 = iGPU 0000:66:00.0 (eDP-2 connected/enabled, the internal panel niri drives). The declared layout names eDP-1, so the internal output may be skipped on the login screen. Unverified; candidate fix `eDP-2:0,0; HDMI-A-1:1920,0` is not applied.
* Built, not activated: `/nix/store/bmy88iy90zh4m9vydwpdgg13ydmz2icl-nixos-system-volnix-26.11.20261111.d4f25a3` (statix and nixfmt clean, config evaluates, toplevel builds). Activation is a user gate: `make boot`, then reboot.
* Persists `/var/lib/noctalia-greeter` (greeter:greeter 0750). `passwordlessSyncUsers = [ lowcache ]`.
* Remembered session/user state lives in `/var/lib/noctalia-greeter/sync.toml` (upstream 1.7.0). Declaring greeter.toml does not clobber it; the nixpkgs warning about clobbering predates this.
* Trial (gen 379 specialisation) passed: greeter, niri-uwsm session, remembered choice, Noctalia theme sync. Trial defect: login-screen outputs reversed (HDMI left) because the greeter does not read niri's layout. Login-screen result under the promoted `output.layout` is unverified (todo.md).
* Fallback: gen 379 `default` boot entry (tuigreet).
* Greeter compositor is wlroots 0.20 and may open the NVIDIA card on AC. `WLR_DRM_DEVICES` cannot take `/dev/dri/by-path` names (colons); pinning requires a udev symlink.
* Wikifixin: `2026-11-23-noctalia-greeter.md`.
## 32. Kernel Memory, Swap, and Build Pins (2026-11-29)

- **zswap:** disabled via `zswap.enabled=0` in `nixos/hardware/asus-ryzen-nvidia/kernel.nix`. zram is the primary swap; the CachyOS kernel is built with `CONFIG_ZSWAP_DEFAULT_ON=y`.
- **KSM:** `hardware.ksm.enable = false` in `nixos/vms.nix`. microvm.nix host module mkDefaults it on; virtiofs guests force cloud-hypervisor `shared=on`, which excludes `mergeable=on`. Measured: pages_sharing=0 across 421k scans.
- **`processor.max_cstate=1`:** kept. Ryzen hybrid-GPU stability workaround; only C1 idle available (costs battery).
- **phone-agent:** `--print-fps` removed from `phone-agent.displayArgs` default (about 1 journal line/s).
- **Netdata:** ~6.3% of a core average plus 463 MB RSS (1 s collection + apps.plugin). Tuning knob: `services.netdata.config.global."update every"`.
- **tweakcc:** `pkgs/tweakcc` pinned to tweakcc main `0d87972ac` (`4.4.0-unstable-2026-11-25`); pnpmDeps hash unchanged. See decisions.md #51.
- **Doc map:** CLAUDE.md, AGENTS.md, GEMINI.md map `scripts/` to `home/scripts.nix`; binfmt aarch64 emulation acknowledged there.
## 33. Build Scheduling, Rebuild Policy, and Journald Size (2026-12-11)

- `nixos/modules/nix-settings.nix`: `nix.daemonCPUSchedPolicy = idle` and `daemonIOSchedClass = idle` (were `other`/`best-effort`). Locally run builds yield CPU and disk to the desktop. Under sustained load (e.g. Ollama inference) they can stall until the load ends.
- Rebuild targets (`switch`, `switch-detached`, `build`, `test`, `boot`) depend on `cache-gate`: dry-run the toplevel, inspect the to-be-built derivations, fail if any has `src`/`srcs`. Override: `GATE=0`. `switch` no longer passes `--fallback`. The gate passes when only host-specific derivations (pam.d, etc, activate, toplevel) are pending. Dry-run takes about 0.1 s with a warm eval cache.
- Journald: default SystemMaxUse is 10% of the filesystem, capped at 4G. Observed 2026-12-11: 3.4G on disk, oldest boot 2026-11-08, rotation active. No explicit cap set.

## 34. sops Post-Quantum Key Files (2026-12-11 — Phase B Live 2026-12-12, Uncommitted)

- Recipients: `nixos/.sops.yaml` holds only hybrid age 1.3 PQ recipients `&user_pq`, `&host_pq`, `&netgate_pq`. X25519 recipients removed by `make sops-rekey` (2026-12-12). `host-secrets.yaml`: admin + host. `vm-secrets.yaml`: admin + net-gate; holds only a placeholder.
- Host: `sops.age.keyFile = /persist/var/lib/sops-nix/key.txt` (tmpfiles 0700 root). Switch to in2djhid… at 2026-12-12 11:26 is live: `/run/secrets.d/10` created, all 14 user secrets and the phone-agent token present. Last SSH-host-key age import in journal is 2026-12-09; host decrypts via PQ keyFile only.
- net-gate guest: `age.keyFile = /etc/ssh/age-pq.key` via the `/persist/var/lib/net-gate-ssh` share; `net-gate-ssh-key` mints it if absent and prints the recipient. net-gate declares no sops secrets, so its PQ key path is exercised only by the offline decrypt test, not at boot.
- Offline decrypt matrix (`env -i`, empty HOME): admin opens both files; host opens host-secrets only; net-gate opens vm-secrets only; no key opens neither.
- Keys: generated with age 1.3.2 (`age-keygen -pq`). Admin identity appended to `~/.config/sops/age/keys.txt` (backup `keys.txt.bak-20261211`). Bitwarden items `volnix sops age-pq {admin,host,netgate}` verified by sha256 match after rbw sync (2026-12-12). Scratch dir `~/Storage/tmp/sops-pq` deleted 2026-12-12.
- Hazard: sops-nix aborts with `cannot read keyfile` if `age.keyFile` is missing, which also loses `user_password`/`root_password` (`mutableUsers = false`). Install the host key before any switch that changes the keyFile.
- `make sops-rekey` passes `--config nixos/.sops.yaml` (sops searches for `.sops.yaml` from cwd).

## 35. scx-loader sched_ext (2026-12-11 — Trial)

- `services.scx-loader.enable` is set with no `default_sched`.
- Manual trial: `scxctl start -s scx_lavd -m auto`; back out with `scxctl stop`.
- An earlier sched_ext attempt clashed with NVIDIA. Driver and scx are both newer now; retry approved 2026-12-11. `config.default_sched` is set once stable.
## 36. volinit Admin Panel — Input Tracks main (2026-12-13, Uncommitted, Not Activated)

- `inputs.volinit.url` = `github:lowcache/volinit` (main), locked ea38387 (was 3b4c71e on `rewrite/go-cockpit`).
- volinit is the Rust terminal admin panel (v0.4.0). The Go banner is gone.
- `home/common/fish.nix`: `volinit init fish | source` precedes `volinit`. The wrapper function lets a panel endpoint cd the shell and run its command via a NUL-separated handoff file.
- Changes reach volnix only via `nix flake update volinit` (decisions.md #49).
- Uncommitted; not activated.
