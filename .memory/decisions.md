---
type: decisions
project: Vol NixOS
last_updated: 2026-12-13
status: active
---

# Architectural Decisions (`memory/decisions.md`)

This file catalogs the active, canonical design decisions and system configurations of **Vol NixOS**. AI agents must refer to this document before making any changes.

---

## 16. Quake Terminal Architecture for niri — kitten QAT + Remote Control

* **Decision (2026-06-18):** Use `kitten quick-access-terminal` (wlr-layer-shell singleton) for the quake terminal on niri. niri only spawns the shell script; kitty owns all window and geometry logic.
* **Mechanism:** Toggle via `kitten @ --to unix:<listen_sock> resize-os-window --action=toggle-visibility` (preserves geometry across cycles). Live geometry via `--action=os-panel --incremental edge=<edge> lines=<N>` (no toggle side-effect). State file `/run/user/1001/kitty-quake.state` tracks three orthogonal knobs: `pos` (top/bottom), `height` (normal/full), `aspect` (landscape/portrait). Config: `dots/kitty/quick-access-terminal.conf`. Script: `dots/niri/scripts/quake.sh`.
* **Keybind layout:** `Mod+Return` = toggle | `Mod+Shift+Return` = position (top↔bottom) | `Mod+Alt+Return` = height (normal↔full) | `Mod+Ctrl+Return` = aspect (landscape↔portrait).
* **Rules out:** niri workspace-based scratchpad (spawned multiple windows, index instability); re-invoking `kitten quick-access-terminal` for geometry changes (resets panel to conf defaults on re-show); `pkill -f quick-access-terminal` for cleanup (matches calling shell process, causes exit 144).
* **Rationale:** The wlr-layer-shell singleton + `kitten @` remote control is the only approach that (1) keeps niri as a pure launcher with no window-management role, (2) preserves geometry across toggle cycles, and (3) supports live geometry reconfiguration without a toggle side-effect.

---

## 17. Work-Routing Rule for Scoped Memory — Path-Prefix Based (Amended 2026-06-18)

* **Original decision (2026-06-18):** Attribute session work to scoped memory using a pure **filesystem path-prefix check** (no interpretation of file nature or purpose):
  * `<repo>/dots/**` → `dots/.memory/`
  * All else (nix code, location-locked root infra, root-level tools) → root `.memory/`
  * **Abstain on `<repo>/scripts/`** and meta-infrastructure (memd, tether, agent-scaffold) — these are transient workshop helpers whose final destination is unknown; route via explicit inbox notes only, decided case-by-case.

* **Amendment (2026-06-18):** Resolved the open question about memd's long-term destination: it graduates to its own repo in `~/CodeRepo` (Decision #18), making it a self-contained tool, not a root-scoped piece of machinery. This answers the "where does memd live?" question and unblocks Decision #19 (scripts/ ephemeralness).

* **Rationale:** `scripts/` is structurally transient (task-scoped helpers that graduate or die); root and dots are stable and auto-classifiable. Meta-tools (memd, tether, scaffold) are now *permanent* and require their own repos — at that point, the "transient scripts" category cleanly contains only helpers, and the routing rule becomes deterministic without guessing.

* **Implementation:** SessionEnd hook will perform path-prefix check for dots/root; explicit inbox for `scripts/` and graduating tools (decided case-by-case, but now the tools have a clear destination, so the decision is sharpened).

* **Blocked by:** Decision #18 (tool graduation must complete before scripts/ can be symlinked).

---

## 18. Tool Graduation — memd, tether, agent-scaffold → ~/CodeRepo (2026-06-18 — ALL COMPLETE; MEMD PHASE 3 & SCAFFOLD COMPLETED 2026-09-06)

* **Decision:** Relocate `memd`, `tether`, and `agent-scaffold` from `.nix-config/scripts/` to independent git repositories under `~/CodeRepo/`, giving them logical independence and permanent organizational homes.

* **Why:** These tools are permanent, not transient workshops. They serve all projects, not just `.nix-config`. Keeping them in `scripts/` conflates them with task-scoped cruft and creates coupling in deployment (`home/scripts.nix` hardcodes their paths). Separate repos enable independent versioning, documentation, flake packaging, and removal from `.nix-config`'s concerns.

* **Keystone for:** Decision #19 (scripts/ symlink to ephemeral storage) and the work-routing hook (once tools have permanent homes, the routing rule is complete).

* **Status (2026-09-06 — ALL COMPLETE):**
  * **memd Phase 3 COMPLETE (2026-07-09):** Home-manager module integration live. Binary accessible via `which memd` → HM profile wrapper. Sweep timer active, `memd --version 0.2.0`. Verified: status, sync, hook integration working.
  * **tether COMPLETE (2026-06-27):** Graduated to `~/CodeRepo/tether` (standalone repo, `lowcache/clemini` remote). 2 commits pushed; symlinks retargeted. Live-tested.
  * **agent-scaffold COMPLETE (2026-09-06):** Rewritten and moved to `~/CodeRepo/agent-scaffold` (independent repo, `lowcache/agent-scaffold` remote). Independently versioned. Migration checklist applied: source copied, git history established, `.nix-config` references removed, standalone flake.nix in place.

* **Migration checklist (completed for all three):**
  1. ✓ Create new git repo in `~/CodeRepo/{memd,tether,agent-scaffold}` with README, flake.nix skeleton, tool self-registration.
  2. ✓ Copy source from `.nix-config/scripts/` → new repo; establish git history (initial commit).
  3. ✓ Rewrite `home/scripts.nix` or use HM modules: out-of-store symlinks point at `~/CodeRepo/` (Phase 2) or HM module integration (Phase 3).
  4. ✓ Update docs: replace hardcoded `scripts/` paths with `~/CodeRepo/` or HM module paths.
  5. ✓ Verify self-curation in new repos; verify tools work from new location.

* **Enabler:** This completes the prerequisite for Decision #19 (making scripts/ ephemeral via symlink to persistent scratch storage).

## 19. Make scripts/ Ephemeral — Symlink to ~/Storage/tmp/scripts (2026-06-18 — DEFERRED)

* **Decision:** Convert `.nix-config/scripts/` to a symlink pointing to `~/Storage/tmp/scripts` (persistent scratch storage, not tmpfs; lives outside git). Pair with `.gitignore scripts/` (no committed symlink, avoids dangling links on other checkouts).

* **Why:** `scripts/` is a structural workshop — task-scoped helpers that either graduate into the logic they serve (and vanish from the repo) or die as cruft. Making this *structurally* ephemeral (outside git, on external scratch) enforces the convention and prevents accumulation of dead helpers.

* **Routing rule payoff:** Enables the work-routing hook to ignore root-level symlinks (`result`, `scripts/`, etc.) without special-casing. The rule becomes: path-prefix classifies files; symlinks are transparently ignored.

* **Prerequisites:** Decision #18 must be complete (memd ✓, tether ✓; scaffold pending).

* **Implementation:**
  1. Create directory: `mkdir -p ~/Storage/tmp/scripts`.
  2. Symlink: `ln -s ~/Storage/tmp/scripts ~/.nix-config/scripts` (or, when current `scripts/` exists, `rm -rf scripts && ln -s`).
  3. Add to `.gitignore`: `scripts/` (ensure no dangling symlink is committed).
  4. Verify: `git status` shows only the ignore change; no `scripts/` entry.
  5. Test: Create a helper in `~/Storage/tmp/scripts/test.sh`; verify it's accessible as `./scripts/test.sh` and not git-tracked.

* **Blocked by:** Decision #18 (memd ✓ + tether ✓; scaffold pending).

---

## 20. Noctalia v5 Palette Emission Strategy — Neutral Foundation, Neon Accents (2026-06-18)

* **Decision:** Emit M3 palettes with true-neutral surfaces/outlines (grays/near-black) and chroma **only** in `mPrimary`, `mSecondary`, `mTertiary`, `mError` roles.

* **Why:** Noctalia v5 renders accents more aggressively than v4 (solid fills, gradients). A contaminated foundation (green-tinted neutral roles) stacks with this rendering to produce visual horror (green bloom, neon text, muddy panels). Noctalia's documented schema prescribes neutral roles for "secondary background," "hover highlights," "borders" — chroma-tainted neutrals break legibility and aesthetic.

* **Implementation:** `dots/color-engine/apply_theme.py` lines 286–292 desaturate `mSurface`, `mOnSurface`, `mSurfaceVariant`, `mOutline`, `mHover` toward true gray during emission from master theme. Keep reference palettes (Oxocarbon, etc.) as validation.

* **Rationale:** Matches known-good v5 palettes and enables the master theme's green neon to live only in the accents (mPrimary), not the foundation.

---

## 21. Native Krita 6.0.2.1 + Font Gallery pykrita Plugin (Amended 2026-08-24 — SVG Text Engine Fixed, Swap Hazard, Plugin Refactoring)

* **Original decision (2026-06-21):** Keep native Krita 6.0.1 with Font Gallery pykrita plugin as the text-tool font browser workaround.

* **Amendment 1 (2026-06-22):** SVG `<text>` shape insertion crashed Krita 6.0.1's glyph rasterizer (FreeType err=84 RenderGlyph). Workaround: rewrote `_insert_sample` to bypass Krita's text engine, using Qt `QPainter.drawText()` to render text onto a raster paint layer instead. Plugin adds user-text input + insert-size spinbox. Verified working.

* **Amendment 2 (2026-07-14):** G'MIC plugin crash fixed via `overrides/gmic-qt-filtersview-nullptr-contextmenu.patch` (null guards around `deleteLater()` calls). Bundled into `krita-wrapped`.

* **Amendment 3 (2026-08-24 — SVG Text Engine FIXED):** Testing confirms Krita 6.0.2.1 (current nixpkgs version, since 2026-08-16) does NOT exhibit the err=84 glyph crash. FreeType 0x54 = `FT_Err_Invalid_Stream_Read` — Krita 6.0.1 had a text-processing bug that triggered this; 6.0.2+ ships the fix (upstream 2026-05-27). **The rasterize-to-paint-layer workaround is now obsolete.** SVG `<text>` shapes render correctly and are genuinely editable vectors. Empirical verification: 5 font families, zero render errors, no crashes, PNGs visually confirmed.

* **Amendment 4 (2026-08-24 — Swap Hazard, Plugin Refactoring, Testing Harness):** `kritarc:291` `swaplocation=/tmp` with `maxSwapSize=10240` (10 GB mmap into 4 GB tmpfs root) caused SIGBUS crashes. Root cause: impermanence tmpfs cannot back 10 GB mmap page faults. Moved to `~/Storage/tmp/krita-swap` (NVMe, 269 GB free). Font Gallery plugin refactored (2026-08-24) to insert native SVG text shapes via `createVectorLayer() + addShapesFromSvg()`, replacing rasterize-to-paint-layer workaround (no longer necessary post-6.0.2 glyph fix). Plugin tested end-to-end; XML escaping and multi-line layout verified correct. Testing harness at `<scratchpad>/ktest/` (isolated XDG, Xvfb, reusable for future verification). Prevention: on impermanence hosts, configure any mmap-based caching to use persistent backing storage; do NOT rely on `$TMPDIR` mitigation for apps with custom temp paths (Krita ignores it).

* **Separate defect (2026-08-24):** `Shape.remove()` in the Python API SEGVs on 6.0.2.1 (crashes in `Document::document()`, not text-specific). Avoid in pykrita plugins. Unrelated to text rendering.

* **Why keep Krita 6:** Canvas superior for stylus/tablet (Weylus, native Wayland). G'MIC patch keeps filters usable.

* **Next step (user deferred):** Refactor Font Gallery plugin to use native SVG shapes (`doc.createVectorLayer() + addShapesFromSvg()`) instead of rasterize workaround (no longer necessary, but not yet implemented). Keep the 3966-font browser UI — that is the plugin's real value.

* **Installation (2026-08-24):** Only **Nix** `pkgs.krita` (6.0.2.1) with patched G'MIC plugin (Flatpak uninstalled 2026-06-22). SVG text now works; avoid `Shape.remove()` calls.

* **Fallback options (if ever needed):** GIMP 3.2.4 (Flatpak) or 3.0.8 native (Pango/fontconfig, proven at 2000+ fonts).

---

## 22. XWayland Satellite — Permanent niri X11 Bridge (2026-06-23)

* **Decision:** Make `xwayland-satellite :0` a permanent niri startup service to support (1) Flatpak Qt5 xcb-only apps and (2) xcb-only AppImages (e.g., FireAlpaca).
* **Why:** niri is pure Wayland with no built-in X11 support. AppImages often bundle only Qt's `xcb` plugin, and Flatpak Qt5 apps are similar. Without an X server, these apps fail to initialize the Qt platform plugin. xwayland-satellite provides X11 for these legacy apps without requiring a full-featured X session.
* **Implementation:** Add `spawn-at-startup "xwayland-satellite" ":0"` to `dots/niri/config.kdl`; then xcb-only apps can run with environment `DISPLAY=:0 QT_QPA_PLATFORM=xcb` (or by default if DISPLAY is set and no QT var conflicts).
* **Trade-off:** Small permanent overhead of one xwayland-satellite process; eliminates per-app workarounds and enables broad legacy-app support on niri.
* **Root cause (2026-06-23):** FireAlpaca 2.16.0 AppImage bundles only Qt's `xcb` plugin; global `QT_QPA_PLATFORM=wayland` tried to use the missing wayland plugin → "Could not find the Qt platform plugin". Manual test with `xwayland-satellite :0` + `DISPLAY=:0 QT_QPA_PLATFORM=xcb` succeeded; Qt initialized cleanly, app proceeded past plugin init.

---

## 23. Noctalia v5 Plugin Model — Upstream Shipped, Fork Superseded (2026-06-24)

* **Original decision (2026-06-23):** Expose `ui.input` and `ui.scroll` to plugins via a fork branch to enable text-input + scrollable controls in plugins.

* **Status update (2026-06-24, upstream shipped):** Upstream `noctalia-dev/noctalia` shipped `[[panel]]` entry kind + full `ui.*` control exposure (`ui.input`, `ui.scroll`, `ui.select`, `ui.slider`, `ui.toggle`) today (commit `918add87c` + follow-ups). Panels inherit `keyboardMode = OnDemand`, making text-input immediately typeable (solves keyboard interactivity problem entirely by using the correct surface).

* **Our fork work (superseded):** Fork branch `lowcache/noctalia:plugin-ui-input` exposed controls on `desktop_widget`. Architecturally inferior (not typeable without the keyboard routing work). Now redundant. No PR opened (correct — moot now).

* **Decision update:** Upstream resolved this completely and better. Pivot to designing NEW v5 plugins inspired by v4 (not ports) that leverage native panel + controls + bidirectional MCP integration. See decisions.md #24-26.

---

## 24. Claude Code × Noctalia v5 Plugin Philosophy — Native Design, Not Port (2026-06-24)

* **Decision:** Do NOT port the v4 claude-code-panel (ACP/QML). Instead, design NEW v5 plugins inspired by v4's functionality that take native advantage of v5's capabilities and architecture.

* **Why:** The v4 plugin reimplemented Claude's chat UI inside the shell (100+ KB of QML/JS) over ACP (bidirectional JSON-RPC). Porting it means fighting v5's medium (no stdin to processes → no true ACP), rebuilding a degraded copy (limited interactivity, mid-turn permission loss), and high effort for lower fidelity than the original.

* **The thesis:** Shell as Claude's **desktop senses and actuators**, not a chat client reimplementation. The shell is persistent, environment-aware, and can (via MCP) translate Claude's tool calls into environment actions (theme, wallpaper, notifications, app launch). The terminal remains the home for full-power agentic work (permissions, tools, mid-turn control).

* **Three-nerve foundation (IPC verified 2026-06-24):**
  - **Perceive:** MCP shim queries system directly (`niri msg`, `playerctl`, `/sys`); noctalia IPC used only for noctalia-internal state.
  - **Act:** `noctalia msg <target> <action>` request/response (verified working; action path proven).
  - **Pulse:** claude Stop-hook → `noctalia msg <plugin> attention` → plugin animates via `onFrameTick`. Animation confirmed working.

* **No C++ fork required:** The three nerves are fully served by Luau plugins + MCP shim + hooks. Frame-tick capability confirmed; plugin IPC is request/response (stdout reply). A future engine change (plugin `onIpc` *return* flows back as reply) would unlock queryable plugin services (nice-to-have, not v1), justified by real need.

* **Downstream plugin designs** (deferred to v1.1 or as expansion):
  - **Launcher `/cc <task>`:** `runInTerminal("claude --append-system-prompt '…' '<task>'"` — real TUI with full fidelity.
  - **Quick-ask panel:** One-shot `claude -p … --output-format stream-json` for read-only questions (no terminal).
  - **Status widget/bar:** Show session state, token burn, model, workspace info.
  - **Bidirectional MCP:** Teach Claude `noctalia msg` + shell controls via `--append-system-prompt`; Claude invokes shell tools mid-session (theme switch, notifications, focus windows).

* **Constraints honored:**
  - No stdin to processes (v5 API limit) — accounted for in design.
  - Plugins are isolated + time-budgeted — designs respect this.
  - Shell is ambient, not transactional — leverage for standing context, not chat emulation.

* **Rationale:** Matches v5's architecture (native capabilities, no fighting the medium). Adds value that v4 couldn't (bidirectional environment integration). Scales cleanly (MCP is standardized, Claude integrations are proven). Honest about limitations (terminal is the home for heavy work; shell degrades gracefully).

---

## 25. Three-Layer Memory Model — CLAUDE.md / Global memd / Project memd (2026-06-24)

* **Decision:** Maintain three distinct scopes of memory, each serving a different purpose and lifespan.
  - **`~/.claude/CLAUDE.md`** = hand-authored *policy* (how I behave). Static, authored once, kept durable. Governs Claude's operation across all projects.
  - **Global memd** (`~/.memory/`, system-scoped instance) = curator-maintained *learned facts* (what's true about the system, environment, user preferences). Dynamic, agent-fed. This is the missing middle that compounds over time.
  - **Project `.memory/`** = per-repo facts and context. Dynamic, curator-maintained, project-specific.

* **Why keep the file model (not database):**
  - Git history, diffability, human-readable form, curator ownership, inbox-protocol invariants, append-only `mistakes.md`, flock safety, and redaction filters all depend on markdown files.
  - Global memd is **low-volume** durable facts (not telemetry). Markdown handles low-volume perfectly; databases earn their keep at scale/query-complexity you'll never hit.
  - The **membrane holds**: ephemeral senses (focused window, dark mode, media playing) → `noctalia.state` (never memd); durable learnings → global memd. Conflating them is the failure mode.

* **Global memd implementation (memd enhancements):**
  - Add non-repo "global root" concept in `~/.config/memd/config.json` (memd currently auto-detects git repos; extend for system-scoped root).
  - Routing rule: project-specific facts → project `.memory/`; cross-project/system/user facts → global memd. Path-prefix check in the work-routing hook.
  - Minimal global schema to seed: `environment.md` (system state, hardware, network, services), `preferences.md` (user-established conventions, learned behaviors), existing `mistakes.md` + `todo.md`. Let the curator grow sectioning rather than over-designing now.

* **Sources for global truth:** Desktop agent's durable learnings written as inbox notes (user observations, system discoveries, preference deltas). The curator folds these into global memd over time, building a compounding system-understanding.

---

## 26. Backend Normalization & V1 Claude-Only with Open Seam for Future Models (2026-06-24)

* **Decision:** Ship v1 with claude as the sole backend, but normalize all agent invocation at a single choicepoint with an event vocabulary that enables future backend swaps (ollama, claude-router, other models) with zero call-site changes.

* **The choicepoint:** All agent work → `backend.invoke(prompt, opts)` / `backend.parse(line)` seam. v1 has one implementation (claude-code), but nothing calls `claude` directly — hardcoding the claude *parser* is fine; leaking `claude`-isms past the choicepoint breaks extensibility.

* **The load-bearing seam: event vocabulary.** Parser converts whatever the backend emits into a small internal vocabulary: `{ turn_start, text_delta, tool_start, tool_end, usage, needs_attention, turn_end, error }`. The **pulse state-language and transcript consume ONLY that vocabulary, never raw stream-json.** This is the key decision that makes future backends swap-transparent.

* **Config shape (not a registry):** `default_backend = "claude"` + one `backends.claude` block with trivial capability flags `{ agentic, tools, streaming, local }`. Don't build a registry, plugin-loader, or selector UI now — YAGNI. Adding ollama later = one config block + one parser function that emits the vocabulary. Zero call-site changes.

* **Privacy ceiling couples to model locality:** Remote/frontier backend → low/medium perception tier (workspace, dark mode, window class). Local backend (ollama) → high tier allowed (screen/clipboard/file context) because data never leaves the machine. The `local` flag gates it — wired in advance.

* **Rationale:** Leaves a cheap seam at an obvious extension point without building speculative machinery. Matches "necessity over redundancy" — build for current requirements, leave the door where we'll obviously walk through.

* **Amendment (2026-09-30):** omo (Senpi-based agent CLI, `omo-ai` package) is now wired into the pulse protocol as a second backend via `hooks/omo-pulse.js` in the noctalia-claude-plugin companion repo, translating omo's own lifecycle events (`session_start`, `agent_start`, `tool_execution_start`/`end`, `message_update`/`end`, `ui_prompt_start`/`end`, `agent_end`, `session_shutdown`) into the same pulse vocabulary Claude Code emits. No call-site changes were needed in the plugin's transcript/pulse-state consumers — validates the original seam design. A companion `dots/omo/statusline.js` extension (using omo's `setWidget`/`setFooter` API) renders the same 5h/7d plan-usage bars as the Claude Code starship statusline, reusing the `starship statusline claude-code` profile. Built and smoke-tested in-session (2026-09-30); not yet committed. Note: this session's Write/Edit calls targeted the companion repo at `~/CodeRepo/noctalia-plugs/noctalia-claude-plugin/`, while prior memory records it at `~/CodeRepo/claude-companion/noctalia-claude-plugin/` — confirm the current path before the next edit there.

* **Amendment 2 (2026-10-01/2026-10-02 — Path Resolved, Extension Set Expanded):** The companion-repo path ambiguity from Amendment 1 is resolved: the live repo is `~/CodeRepo/noctalia-plugs/noctalia-claude-plugin/`; `~/CodeRepo/claude-companion/noctalia-claude-plugin/` does not exist on disk (confirmed via failed `ls`). State.md §7 and the luau-discovery backport todo now reference the noctalia-plugs path. `pulse.js` (symlinked from that repo's `hooks/omo-pulse.js` into `~/.omo/agent/extensions/`) is confirmed dispatching its full lifecycle event set (idle, turn_start, turn_end, session_end) to pulse-emit in a live omo session (2026-10-01). Two more omo extensions were added under `dots/omo/`: `memd.js` (joins memd's project-memory brief into omo's system prompt, mirroring the Claude Code SessionStart hook) and `rtk.js` (routes omo's bash tool calls through rtk's own command-rewrite rules, mirroring the Claude Code PreToolUse hook). `dots/omo/mcp.json` was also written, porting Claude Code's MCP server definitions into omo's own MCP config. All four files (`memd.js`, `rtk.js`, `mcp.json`, pre-existing `statusline.js`) are symlinked into `~/.omo/agent/extensions/` from their persisted repo path and syntax-check clean. End-to-end functional verification (live omo run exercising rtk rewrite, memd brief injection, and MCP startup together) was started but not confirmed complete in-session — see todo.md.

* **Amendment 3 (2026-10-02 — Live Verification Confirmed, Phone-Agent Blocked by Offline Device):** The end-to-end verification flagged as incomplete in Amendment 2 is now confirmed for three of four ported pieces. In a live omo session: `memd.js` injected the project-memory brief into the system prompt and fired on compaction/session-end; `rtk.js` rewrote a bash call (`git status --short | head -3` → `rtk git status --short | head -3`), confirming it reuses Claude Code's own rewrite rules via `rtk hook claude`; the `gateway` and `noctalia` MCP servers connected and their tools surfaced via `tool_search`. `phone-agent` could not be verified — it failed with `fetch failed` because the phone was off the tailnet at test time (`curl` timed out, exit 28), not a config or secret-handling defect (`PHONE_AGENT_TOKEN` is read by name, no secret committed). Separately, this session recommended consolidating on `rtk` alone inside omo (dropping `snip`, which duplicates the same bash-rewrite job) and floated the same consolidation for Claude Code's own `PreToolUse` hooks, which currently run both — user decision pending (see todo.md).

## 27. Debt Tracking via Ceiling-Markers — Code Annotation + Harvest Skill (2026-06-24)

* **Decision:** Mark intentional shortcuts/technical debt in code with a one-line `CEILING:` comment naming the limit and upgrade path. Harvest these markers periodically into durable memory (memd inbox notes) to prevent accumulation of invisible debt.

* **Code-side (always-on instruction):** Any `TODO`, `FIXME`, `HACK`, or acknowledged limitation gets a one-line `CEILING: <limit condition> | upgrade via <path>` annotation. Cost: one line per decision point. Constraint: must name the ceiling (what breaks if you don't upgrade) and the upgrade path (how to fix it). Motivates the decision-making, not just the deferral.

* **Harvest-side (on-demand skill):** A small skill (~15 LOC) runs `grep 'CEILING:'` across the repo, collects findings into a dated inbox note, writes to `.memory/inbox/`. The curator folds these into `todo.md` (or grows a `debt.md` section if volume warrants). No new store, no new machinery — memd already does the work.

* **When to harvest:** Manually via skill on demand (`/debt` or similar), or periodically (e.g., monthly sweep timer). Starting small, scale if needed.

* **Why this shape:** Prevents debt accumulation (the known failure mode of "we'll refactor later" that never happens). Keeps the record durable and durable in git history. Ties each debt to a specific condition (not vague), making future decisions about "is this worth fixing" concrete. Couples to memd, so debt becomes part of the system's learned facts, not floating in code comments.

* **Rationale:** Inspired by Mimocode-ponytail's debt ledger (`/debt`). Lightweight, integrated into existing memory discipline, grepable.

---

## 28. Vol NixOS as Portfolio, Not Distro (2026-06-28 — Decision Enacted)

* **Decision:** The config + wiki are published for **public ingestion as proof of concept, labor, ability, skill, and experience**—NOT as a turnkey install for others to use.

* **Why:** limbo (a "generic, portable" secondary profile) was an attempt to maintain both opinionated richness and reproducibility. These goals conflict: removing the exemplary parts to make it generic gutted its value. The config's true value is as a working exemplar, not a reusable abstraction.

* **Implication:** Removed `nixosConfigurations.limbo` entirely (commit 650fbde). volnix is the sole configuration. The repo is now unambiguously a personal system description, not a buildable template.

* **Documentation framing:** Updated README and docs/index from "reference — use limbo for reproducible builds" to **"portfolio — read it and borrow patterns"**. The wiki documents decisions, architectures, and solutions; readers consume it as exemplars, not build instructions.

* **What this clarifies:** Every custom decision (niri over i3, Noctalia over stock bar, aggressive impermanence, aggressive caching, cost trade-offs) is now published honestly as "this is what works for this machine and this person" — not as "the correct way to do things." The portfolio stance is more useful and more true.

---

## 29. Claude Code Status Line — Oxide Palette + Rate Limits Display (2026-07-07)

* **Decision:** Implement custom Claude Code status line that displays system context (time, model, branch, directory), Claude session state (context%, rate limits), and token burn, using `│` dividers and Oxide palette colors.

* **Why:** Provides at-a-glance visibility into (1) code repository state (branch + dirty), (2) Claude session constraints (context remaining, rate limit usage), (3) cost awareness (tokens burned this session). Dividers (`│`) are cleaner than powerline arrows on a uniformly-colored surface. Oxide palette maintains visual coherence with the broader system theme.

* **Design details:** Rendered as a single uniform bar on Oxide's `#2E2623` surface with muted dividers. Conditional coloring: context/rate/tokens use traffic-light (green/amber/red) to surface constraints approaching limits. Graceful degradation: missing `rate_limits` field omits those segments rather than rendering empty or erroring.

* **Rules out:** Powerline-style arrows (too visual hierarchy for status line); bright/saturated colors on surface (reduces signal); multi-line status (incompatible with status-line UI).

* **Version caveat:** Rate limit percentages require Claude Code version that emits `rate_limits` in the statusline JSON payload. Earlier versions show only time/model/branch/dir/tokens.

---

## 30. Imperative nix-env Profile Persistence — Persist Generation Store, Not Compat Symlink (2026-07-27)

* **Decision (2026-07-27):** When persisting imperative `nix-env -iA` installs across tmpfs-root wipe, persist the canonical **generation store** `~/.local/state/nix/profiles/`, not the non-canonical compat symlink `~/.nix-profile`.

* **Why:** `~/.nix-profile` is a symlink (`~/.nix-profile → ~/.local/state/nix/profiles/profile`) created and owned by nix. It is not canonical. Listing it under home-manager impermanence `directories` (a) treats the symlink as a directory and (b) tries to own a resource already owned by nix, causing activation conflicts. The real data (the `profile-N-link` generations, `channels` generation, manifest) live in `~/.local/state/nix/profiles/`, which existed on tmpfs and was wiped on boot.

* **Implementation:**
  - Remove `.nix-profile` from impermanence `directories` — you don't persist the symlink.
  - Add `.local/state/nix/profiles` to impermanence `local` directories — the canonical store where `nix-env -iA` writes generations and channels.
  - Recreate the compat symlink `~/.nix-profile → ~/.local/state/nix/profiles/profile` declaratively via `home.file` with `force = true` at each activation. This ensures `~/.nix-profile/bin` hits PATH immediately after boot without needing a prior nix command.
  - **Pre-switch:** Seed `/persist/…/.local/state/nix/profiles` with current generations (via `cp -a` preserving symlinks) so the first activation doesn't orphan existing profile.

* **Caveat:** `nix-env -iA nixos.*` requires the `nixos` channel to be present. Since the `channels` generation is now persisted alongside profiles, it should carry over post-boot — but verify `nix-channel --list` after reboot if an install ever can't resolve the channel.

* **Prevention rule (mistakes.md #11 analog):** Non-canonical symlinks cannot be persisted by impermanence as directories. Identify the canonical data (where the tool writes the actual state), persist that. Recreate compat symlinks declaratively if needed.

---

## 31. Nix-on-Droid Architecture — One Flake, Portable Home Manager Layer, Phone Agent MCP Unchanged (2026-08-02, Amended With glibc 2.42 Pin & proot Unpack Fix, Generation 5 Activated 2026-08-03)

* **Original decision:** Ship `nixOnDroidConfigurations.default` as a new output in the existing volnixos flake (not a separate flake). Extract a portable Home Manager layer (`home/common/`) shared by both volnix and droid; host-specific layers on top.

* **Amendment 1 (2026-08-02 — glibc 2.42 Root Cause & Fix):** The apparent "login-path hang" was caused by glibc 2.42's reimplementation of `isatty()`/`tcgetattr()` to use the `TCGETS2` ioctl (termios2 for arbitrary baud rates). Android's SELinux allowlist for `untrusted_app` permits `TCGETS` but not `TCGETS2`, so every glibc-2.42 binary on the phone receives `EACCES` and reports "not a terminal". Interactive shells then start in non-interactive mode with no prompt. **Fix: pin nix-on-droid's package set to `nixos-25.11` (glibc 2.40, pre-regression).** This avoids rebuilding the graph on the phone. Commit `5270d12` + `871c6d9`.

* **Amendment 2 (2026-08-03 — proot Unpack Bug & Backports):** Directory-source derivations failed with `cp: setting permissions for 'source': No such file or directory` during unpack. Root cause: nixpkgs' `_defaultUnpack` uses `cp -pr`; cp creates the destination then chmods it. Under proot (ptrace-based sandbox), chmod returns `ENOENT` even though the directory exists — proot denies ownership/mode operations on directories it creates. **Fix:** `droid/backports.nix` provides `prootUnpack` override: pre-create destination, copy *contents* with `cp -r --no-preserve=mode,ownership $src/. $dest/`, then `chmod -R u+w $dest`. Also fixes cargo's vendor hook by placing vendor tree in `postUnpack` and setting `cargoVendorDir = "vendor"` (required pairing — takes the no-copy branch). Verified: rtk 0.44.0, mcp-gateway 3.3.2, termux-am all build natively on phone; all link glibc-2.40-224 (zero glibc-2.42 in runtime closure). Commit `d4f2968`.

* **Amendment 3 (2026-08-03 — Generation 5 Verified Live):** claude-code's full Ink/React TUI verified rendering on phone terminal (critical test passed). opencode 1.1.14 added from nixos-25.11 (no backport needed). Phone now daily-usable; strategic decision to backport only essentials (rtk, mcp-gateway) rather than re-package llm-agents overlay (cache-key mismatch). Android-integration investigated; termux-am now builds but wiring decision deferred.

* **Why one flake, not separate:** One `flake.lock` means both systems evaluate against identical nixpkgs (lazy evaluation skips non-droid outputs, so volnix-only inputs like lanzaboote don't affect the phone). Simpler to understand, easier to maintain, avoids duplicate `flake.nix` boilerplate. nix-on-droid's own `nixpkgs` and `home-manager` inputs follow the primary ones via `follows = "nixpkgs"` and `follows = "home-manager"`. **Amended:** `nixpkgs-droid` pinned to `nixos-25.11` (glibc 2.40); `home-manager-droid` follows release-25.11.

* **Portable layer design (`home/common/`):** Platform-agnostic — fish shell (aliases, abbrs, functions, PATH assembly), git config, micro (syntax/tools), direnv, common CLI packages (ripgrep, fd, fzf, eza, jq, yq, coreutils, etc.). Extracted from prior volnix `home/shell.nix` and `home/pkgs.nix`; both hosts import it via `imports = [ ../home/common ]`. Works because `programs.fish.{shellInit,interactiveShellInit}` are `types.lines` (mergeable) and aliases/functions/packages are merging options (no host redefines a shared value). **Verified behavior-preserving refactor (2026-08-02):** Desktop package list (224 entries), aliases, functions, git settings, micro settings identical before/after. Same layer deployed to phone in generation 3 with zero changes.

* **Host-specific layers:**
  - **volnix** keeps `home/shell.nix` (niri/Noctalia integration, systemd units, sops-nix secrets), `home/pkgs.nix` (build toolchains node/go/pandoc, dev runners, ripgrep-all) — evaluates against nixos-unstable (glibc 2.42).
  - **droid** has `droid/home.nix` (nix-on-droid module configuration) + `droid/agents.nix` (claude-code/codex/opencode; 25.11-compatible) + `droid/backports.nix` (rtk, mcp-gateway, prootUnpack override) — evaluates against nixos-25.11 (glibc 2.40).

* **Phone-agent MCP unchanged:** nix-on-droid is not Termux. It is a separate Android package (`com.termux.nix`) with its own sandbox — not an authorized caller of Termux:API. Phone-agent MCP server stays in Termux and is accessed over the network (Tailscale loopback or local network) exactly as before. nix-on-droid provides the declarative dev environment **alongside** Termux, not replacing it.

* **Makefile targets:** `make droid-check` (evaluate HM layer), `make droid-plan` (dry-run closure size), `make droid-switch` (build and activate on phone via adb).

---

## 32. proot Unpack Override — Pre-Create Destination, Copy Contents, chmod (2026-08-03)

* **Decision:** When building derivations with directory sources on proot (nix-on-droid sandbox), override `_defaultUnpack` to sidestep proot's structural chmod denial.

* **Why:** nixpkgs' `_defaultUnpack` uses `cp -pr --reflink=auto` which creates the destination directory, then chmods it to preserve source mode. Under proot, the chmod call returns `ENOENT` even though the directory exists — proot denies ownership/mode operations on directories it creates, a **structural sandbox isolation rule**, not a permissions issue. The failure is **not** about `--preserve` flags; `cp -r --no-preserve=mode,ownership` fails identically because cp still applies a default mode to directories it creates, and proot still denies chmod.

* **Solution:** Pre-create the destination with `mkdir -p`, copy *contents* into it with `cp -r --no-preserve=mode,ownership $src/. $dest/`, then `chmod -R u+w $dest` to enable subsequent phases. This avoids letting cp create the destination and sidesteps proot's chmod restriction entirely.

* **Cargo pairing:** cargo's `cargoSetupPostUnpackHook` has a no-copy branch when `cargoVendorDir` is set. Place the vendor tree in `postUnpack` (which fires *before* `postUnpackHooks`) so cargo skips its broken `cp -Lr` entirely. Setting `cargoVendorDir = "vendor"` is **required**; the two mechanisms form a pair.

* **Implementation:** `droid/backports.nix` provides `prootUnpack` override implementing this logic. Apply to any directory-source derivation that would otherwise fail under proot with the `cp: setting permissions` error.

* **Prevention rule (for mistakes.md):** Do not retry `cp -pr` with `--no-preserve=*` flags; that treats the symptom. The root cause is proot's denial of chmod on directories it creates. The solution is structural: pre-create, copy contents, then chmod.

* **Verified on (2026-08-03):** rtk 0.44.0, mcp-gateway 3.3.2, termux-am — all build natively on phone.

---

## 33. Documentation Platform — Hugo + E25DX Theme (2026-08-15, Activated)

* **Decision:** Migrate wiki from MkDocs to Hugo (0.164.0) + E25DX theme. Host in separate independent repo (`lowcache/volnixos-wiki`) rather than symlinked into `.nix-config`.
* **Why:** Hugo + Module-based themes decouple docs toolchain from system config; E25DX provides modern Material-inspired design out-of-box. Separate repo allows independent versioning and cleaner build process.
* **Build shape:** `build.sh` is single source of truth; used by both `make build` and Workers Builds CI. Pagefind post-build for search.
* **Load-bearing gotchas (E25DX):** Five traps discovered during migration (see state.md §8); all cost real time but produce no build error. Documented to prevent future regressions.
* **Process note:** Conversion was scripted (27 pages, 47 admonitions→alerts, 3 tab blocks→shortcodes, .md links→pretty URLs); delegation would have been slower for deterministic text transformation.

---

## 34. Waydroid Hardware-Backed Attestation Ceiling — Payment Apps Unsupported (2026-08-21)

* **Decision:** Waydroid structurally cannot run apps requiring hardware-backed attestation (STRONG integrity tier). This is an unfixable architectural limit, not a configuration defect.

* **Why:** Payment apps (Cash App, Venmo, banking) and competitive-game anti-cheat use Android's TEE (Trusted Execution Environment) — a hardware cryptographic chip on the phone's SoC — to sign device-authenticity proofs that cannot be forged. Waydroid is a Linux container on a laptop with no TEE. Hardware attestation requires real cryptographic hardware; it cannot be spoofed or bypassed via software (unlike BASIC/DEVICE tier, which Magisk + PlayIntegrityFix defeat). The ceiling is structural.

* **Technical detail:** Android's Play Integrity API has tiers:
  - **BASIC / DEVICE integrity:** Software-level checks (artifact presence, qemu markers, root binaries). Defeatable via Magisk + PlayIntegrityFix modules.
  - **STRONG integrity:** Hardware-backed cryptographic attestation. Not defeatable. Requires a physical phone with a real TEE.

* **Scope of unsupported apps:** Payment processors, corporate security policies, competitive game anti-cheat. All require STRONG tier.

* **Realistic alternatives:**
  1. Physical Android phone for payment-app access.
  2. Web interfaces (cash.app browser version) for partial functionality.
  3. Waydroid remains useful for dev/test, ARM apps with libhoudini, and apps doing only software-level checks.

* **Why this decision matters:** Prevents future agents from attempting impossible workarounds (wasting time on increasingly-sophisticated Magisk modules). Couples to Decision #27 (ceiling markers) — this is a *structural* ceiling, not deferred debt. Honest scoping of what waydroid solves.

---

## 35. Phone-Agent — Standalone MCP Server, Not Fronted by mcp-gateway (2026-08-24)

* **Decision:** phone-agent is a standalone MCP server and is NOT fronted by the `mcp-gateway`. The `nixos/phone-agent/mcp-gateway.nix` module was removed (2026-08-24); it contained only invalid examples and unconditional warnings.

* **Why:** Two independent reasons: (1) **Incompatible.** The module's `gateway-peer.example.yaml` used outdated mcp-gateway 3.3.2 schema; auth test failed. (2) **Architectural.** phone-agent serves a dedicated purpose (phone-specific file transfer + system calls) and does not benefit from gateway multiplexing. Consistent with established exceptions: the **Noctalia MCP shim at `.model/.claude/.mcp.json` also bypasses the gateway**, proving not every MCP server goes through it.

* **Implementation:** phone-agent runs as standalone stdio server registered in `.model/.claude/.mcp.json` with `type: stdio`. No gateway intermediary.

---

## 36. Persistence Strategy — Impermanence Bind-Mount vs. Storage Symlink Split (2026-08-24)

* **Decision:** When persisting application state across tmpfs-root wipe, use a split strategy based on growth and lifecycle:
  - **Small, bounded config (<100 MB, well-defined):** impermanence bind-mount into `/persist` (Spotify `~/.config/spotify`, 32 KB).
  - **Large/unbounded data:** Storage symlink via `home.file` + `home.activation` pre-create (Thunderbird `~/.thunderbird`, mail stores + caches).
  - **Never mix both for the same path:** impermanence refuses symlink targets (causes shadowing/collision).

* **Why:** Bind-mounts are atomic, ideal for durable config. Symlinks are cheap, flexible for variable-size stores. Conflating them causes activation failures.

* **Prevention rule:** Estimate growth curve. Stable config → impermanence. Growing data → symlink. Pre-seed impermanence targets from live tmpfs before switch. Pre-create symlink targets via `home.activation.ensureScratchDirs`.

---

## 37. Audio Stack — Option-Typed Module, vol.audio Namespace (2026-08-25 — Built, Awaiting Activation)

* **Decision:** Implement the audio stack (PipeWire, ALSA, Pulse compat, WirePlumber, rtkit, Bluetooth codecs, parked-card rules) as a declarative option-typed module in `nixos/modules/audio.nix`, following the `vol.*` namespace pattern established by `ai-stack.nix`.

* **Module structure:** Options namespace `vol.audio` with switches for: (1) enable the full stack, (2) enable pulse client tools (pactl/pacmd), (3) list of ALSA device names to park as "off", (4) Bluetooth codec support (enable/disable), (5) codec priority list, (6) auto-switch-to-headset-profile policy.

* **Rationale:** Bluetooth codec and headset-switching policies are non-obvious and machine-specific. Declarative options allow future machines (or this one, when audio changes) to reconfigure codec priority or auto-switch behavior without code duplication or git-history churn. Parked-card rules solve the "HDMI audio buries two real outputs on the main profile" UX problem by explicitly silencing cards whose outputs are not in use.

* **Host-side configuration (nixos/hosts/volnix.nix):** `vol.audio = { enable = true; parkedCards = [ "alsa_card.pci-0000_01_00.1" "alsa_card.pci-0000_66_00.1" ]; }` (parked devices are NVIDIA HDMI and AMD HDMI; default Realtek ALC256 is not parked).

* **Implementation details:** Module uses `mkMerge` of four guarded blocks: the stack itself (services.pipewire, services.wireplumber, security.rtkit, hardware.pulseaudio), pulse client tools (environment.systemPackages), parked-card rules (wireplumber extraConfig), Bluetooth codec policy (wireplumber extraConfig). WirePlumber drop-ins are generated via `mapConfigToFiles` and collected into `wireplumber-extra-config` package.

* **Verified in closure (2026-08-25):** Built system contains all three drop-in configs (50-bluez-codecs.conf: codec list with libfdk-aac, libldacBT, libfreeaptx verified in closure; 51-bluez-policy.conf: `"bluetooth.autoswitch-to-headset-profile": false`; 52-park-cards.conf: monitor.alsa.rules entries for both devices). pactl and rtkit-daemon.service both present. Bluetooth main.conf includes `Enable=Source,Sink,Media,Socket` and `Experimental=true`.

* **Status:** Built in `/nix/store/zqlbavrgxnz93w8ahx8rxjg9rjiyw9mq-nixos-system-volnix-26.11.20260823.56c02bc`. **Not yet live** — requires `make switch` to activate, then post-switch WirePlumber restart to apply parked-card rules: `sed -i '/pci-0000_01_00.1/d; /pci-0000_66_00.1/d' ~/.local/state/wireplumber/default-profile && systemctl --user restart wireplumber`.

* **Why this design:** Mirrors the pattern of `vol.ai-stack` (options describe the feature, config block activates it). Keeps audio configuration in one place (`nixos/modules/audio.nix`) rather than scattered across `services.pipewire`, `services.wireplumber`, `security.rtkit`, `hardware.pulseaudio`, and `hardware.bluetooth` (which it synthesizes). Enables future re-configuration by tweaking `nixos/hosts/` without touching the module logic.
## 38. Noctalia as Single Source of Truth for Theming — Starship/Shell/UI Driven from M3 Roles (2026-09-05)

* **Decision:** Noctalia is the sole, authoritative source of theming. Shell (starship) and UI (niri, kitty, fuzzel) all consume Noctalia's published M3 roles and palette; no hand-authored color config outside Noctalia exists.

* **Implementation:** Starship uses a community M3 template (`starship-m3`, live at `~/.local/state/noctalia/community-templates/starship-m3/`). Template `post_hook` (`apply.sh`) splices Noctalia's rendered role set into `dots/starship/starship.toml` between markers. `~/.config/starship.toml` is symlinked to the repo via `mkOutOfStoreSymlink`; survives reboots.

* **What this kills:** Dormant `dots/color-engine/apply_theme.py` and custom palette layer (`dots/noctalia/palettes/volnix.json`). Both are superseded; Noctalia owns palette selection and emission. apply_theme.py contains a hazardous greedy regex (line 145) that would destroy the file if invoked.

* **Consequence:** Single control surface (Noctalia's theme command `color-scheme-set <source> <name>`) drives the entire desktop. Changes propagate to niri, kitty, starship, fuzzel in one operation. Starship now uses M3 role names only (`primary`, `on_primary`, `tertiary`, `surface_container`, etc.), no terminal ANSI ramp fallback.

* **Verified:** Round-trip scheme Rosewater → Sapphire → Rosewater. Prompt accent now equals niri `active-color` exactly (`#f4dbd6`, `#7dc4e4`, `#f4dbd6` confirmed).

* **Why this design:** Prevents config drift and color misalignment. Terminal ramp (8 colors + shades) is a lossy subset; M3 roles are the full semantic set. Hand-authored layers invite inconsistency. Noctalia's community template system makes this possible without forking upstream.
## 39. Flake Templates — Five Languages, No Default Enforced (2026-09-05)

* **Decision:** Provide five language templates (`templates/{ruby,hugo,python,go,lua}`) for rapid project scaffolding. Each template is a complete mold with flake.nix, .envrc, .gitignore, and README.md. Intentionally no `templates.default`.

* **Why no default:** With five templates, a bare `nix flake init -t ~/.nix-config` would scaffold into a random language, often wrong. Requiring the language name (`nix flake init -t ~/.nix-config#python`) forces explicit choice and prevents silent mismatches.

* **Gitignore placement:** `.gitignore` sits at `templates/.gitignore` (one level above individual templates), so `nix flake init` never copies it into stamped projects. This prevents each new project from inheriting a stale `flake.lock` (templates must not commit locks; projects must). Testing pattern: stamp templates into scratch directories, not `direnv allow` in-place (which leaves artifacts in the config repo).

* **Checks pattern (all five templates):** Each template includes a `checks` attrset mapping gate names to `runCommand` derivations (e.g., `check-unit`, `check-fmt`). Enables granular failure reporting in `nix flake check` (failures name the gate, not an opaque script). Each gate runs against a writable `$TMPDIR` copy to allow temp file writes without spurious failures. Empty by default.

* **Lua template specificity:** Single live consumer: drive-health (33 `.lua` harnesses). Lua 5.4 and LuaJIT pass the test suite; Lua 5.1 fails. Gotcha: `pkgs.luarocks` is built against lua5.2 by default; use `pkgs.${luaAttr}.pkgs.luarocks` to match your Lua version. Known gap: lua template should be `luau` (community-plugins has 337 `.luau` files against 33 `.lua`), but user does not use nvim/wezterm. Deferred, low priority.

* **Implementation constraint:** All template `.nix` files sit inside `${self}` and must pass this flake's nixfmt/statix/deadnix gates. Rules out lambda-based option lists (deadnix flags unused arguments); use attrset of strings instead.

* **Verification (measurement-based, real consumers):** lua → drive-health `make unit` rc=0 (lua5.4, luajit); python → memd 255 pytest tests; hugo → site builds rc=0; go → produces running binary; ruby → bundlerEnv build succeeds.

* **Usage:** `nix flake init -t ~/.nix-config#<language>` to scaffold new project. Do not work inside template directory itself (stamp into a new directory for each project).
## 40. Luau Template — Discovery-Driven Gate Strategy (2026-09-06)

* **Decision:** The luau template (`templates/luau/`) uses runtime discovery of `*.luau` files in the project root rather than hardcoding a file list in the flake. This prevents the silent-ship-of-broken-code failure mode where undeclared local functions pass type-check gates (because the gate ran on a fixed list of files that happened to include the definition).
* **Why:** Controlled regression testing showed: (1) hardcoded nine-file list (current state of claude-companion/noctalia-claude-plugin/flake.nix) misses a tenth entry that calls an undeclared local — gate passes (false negative). (2) Discovery mechanism over `builtins.readDir` catches the undeclared reference — gate fails as intended (true positive). The hardcoded approach silently ships a broken plugin.
* **Implementation:** `builtins.readDir .` returns all files; filter to `*.luau` via `lib.filterAttrs (n: t: lib.hasSuffix ".luau" n && t == "regular")`. Exclude `definitionsFile` (input to the analyser, not a target). Advantages: scales with project growth, catches missing declarations, no sync burden.
* **Toolchain (same as source plugin):** Luau compiler, stylua (formatter, opt-in gate), luau-lsp (analyzer, required gate). Python 3 for cross-file analysis helpers. Comments preserved from source plugin flake.nix.
* **Known gap (load-bearing):** The source plugin flake.nix (`claude-companion/noctalia-claude-plugin/flake.nix`) still uses the hardcoded nine-file list. This gap is load-bearing — new plugin functions could be added with silently missing declarations (gate passes, plugin breaks at runtime). Backport required before any further plugin development (see todo.md).
* **Rationale:** Discovery is superior to hardcoding for any sufficiently-large project. Catches a class of errors that list-based gates miss. Load-bearing to prevent regression into the same silent-failure mode.
## 41. Gradient Design — Warm Gold Ramp with Differential Stepping (2026-09-07)

* **Decision:** Use a warm gold gradient ramp for role-based color scales (primary_1 through primary_13 in Noctalia M3 schema). The gradient walks from light (`#fddeaf` L*90) to dark (`#1a0f00` L*5) following a warm color path (R>G>B cast on every step). Luminance stepping is differential: larger steps (10 units) in the light half (L*90→L*50, better separation where text contrast matters), smaller steps (5 units) in the dark half (L*50→L*5, reduces false granularity where contrast is naturally high).

* **Gradient verified:** 13 role-based steps with accessible text contrast at key points (L*90: 16.2:1, L*60: 6.6:1, L*35: 7.8:1, L*20: 13.2:1). All intermediate roles fall into high-signal regions where semantic distinctions are perceptually clear.

* **Why warm gold:** Coherent with existing Ayu Green theme family. Warm cast provides visual warmth without competing with the primary (lime) accent.

* **Why differential stepping:** Prevents wasted granularity in the dark half. Ensures accessible text contrast at semantically-important role boundaries (e.g., `surface_container` at L*60 meets 6.6:1 requirement). Smaller steps in dark half avoid the false-emphasis problem (where too many dark variants suggest importance hierarchy that doesn't exist).

* **Implementation:** Noctalia community template + starship will consume this gradient. Each role-based variant (primary_1-13) is independently selectable for UI zones (buttons, backgrounds, accents, disabled states) while maintaining visual coherence.

* **Stability across color schemes:** The hex values shown here (`#fddeaf` through `#1a0f00`) are specific to the Ayu Green palette. When you change color schemes via `color-scheme-set source name`, Noctalia regenerates the primary gradient using the same *strategy* (warm cast, differential luminance stepping) applied to the new palette's dominant hue. The role-based architecture (primary_1-13) and step magnitudes remain constant; only the actual hex values change. Verified in decision #38: scheme change Rosewater → Sapphire produced hex updates (`#f4dbd6` → `#7dc4e4`) while maintaining M3 role semantics.
## 42. Anon-Mode Fail-Closed Invariant — Readiness Ladder L0-L4 with Per-Failure-Class Testing (2026-09-12, Amended 2026-09-15 with Implementation Refinements)

* **Decision:** Rebuild anon-mode around a fail-closed invariant: jail armed at boot with per-uid blackhole default (v4+v6); arming only swaps in gateway route; readiness ladder L0-L4 where only L4 (enforced path returns IsTor:true) releases workloads via `/run/anon-mode/ready`; `anon-selftest` proves negative paths (loopback resolver, IPv6, SO_BINDTODEVICE to WAN, gateway withdrawn). Health check re-runs every 10 min via `anon-watch`; disarms on loss.

* **Why:** Prior design's readiness checks could not distinguish listener-dead from not-bootstrapped from path-broken (see mistakes.md 2026-09-08). Absence of checks produces four-day silent outages; blind checks produce false-green and routed-through-dead-gateway hazards. Fail-closed (default blackhole, require proven path) prevents both.

* **Health check design (critical):** L0 = can bind listener? L1 = can bootstrap circuit? L2 = does SOCKS handshake succeed? L3 = does stream egress return IsTor:true? L4 = can withstand path loss (loopback resolver, IPv6 block, SO_BINDTODEVICE to WAN, gateway withdrawal)? Only L4 passes unblocks `/run/anon-mode/ready`.

* **Open decision (sealOnHealthLoss):** Current design disarms on L4 loss, coupling anonymity uptime to check.torproject.org availability (Cloudflare CDN). Future: self-hosted onion check (onion-only verification endpoint) to remove upstream dependency. Transparent path cannot do per-invocation stream isolation (one client addr → one circuit), so separate identities still need separate SOCKS credentials or separate uids.

* **Status:** Built and checked (2026-09-12); activated 2026-09-12 16:11. L0-L4 ladder and fail-closed path remain untested in live operation.

* **Amendment 1 (2026-09-15 — Implementation Refinements):** Seven specific design refinements and bug fixes applied during build and pre-activation testing:
  1. **`anon-jail` idempotency:** ExecStop removed; `jailUp` made idempotent (rules remain installed at rest, not destroyed on systemd stop). Prevents brief unjailed windows on systemd restart cycles.
  2. **Gateway route isolation:** Route factored into shared `routingUp`/`routingDown` scripts. Direct route manipulation required (systemctl stop the service cascades via `Require=` dependencies, triggering full disarm). Callers now manipulate route directly, not via systemctl.
  3. **Re-sealing on failure:** `anon-check` re-seals the jail on every failure, not just on arm time. Failed paths do not linger in false-safe states.
  4. **Health watch supervision (critical bug fix):** `anon-watch` now checks `jailUp` exit status explicitly. Prior code discarded exit status; every test run left the system disarmed while printing "all assertions held," masking the re-seal failure. Exit status is load-bearing.
  5. **Migration guard validation:** nft read and pattern-match now explicitly validated (was failing open; unreadable ruleset looked identical to clean state). Validates read success before pattern-checking.
  6. **Timeout scaling:** `TimeoutStartSec` raised from `+150s` to `bootstrapTimeout + 300` (L4 suite can run up to 105s, old limit risked premature SIGTERM).
  7. **Virtual address range collision avoidance:** `VirtualAddrNetworkIPv4` moved from 172.16.0.0/12 to 10.192.0.0/10. Host WAN is 172.16.32.111/22; docker0 is 172.17.0.1/16. Collision would cause hostnames resolving to those addresses to route locally (via priority 0 local table) instead of via tor, with routing appearing correct.
  
  Refinements live in: gen 247+ (commit 665710c, 2026-09-12 16:09). System rebooted 2026-09-15 14:26 (cleared transient kernel state). anon-check untested; see todo.md for testing steps.

* **Amendment 2 (2026-09-15 — rpfilter Discovery & Fix):** Enforced path timeout bug diagnosed: NixOS strict `networking.firewall.checkReversePath` (default) emits `-m rpfilter --validmark` in mangle PREROUTING (priority -150), dropping enforced-path replies because the source is a public address whose reverse route is the WAN, not the tap. The SOCKS path (L3) appeared healthy (DNS worked, because guest's own address has correct reverse route via tap); the enforced path (L4c) silently timed out. **Fix:** Declare `networking.firewall.checkReversePath = "loose"` inside `nixos/modules/anonymous-mode.nix` so the module owns the firewall configuration it depends on. rpfilter loose still validates reverse paths but does not enforce them strictly (RETURN on fail instead of DROP). Applied 2026-09-15 post-diagnosis, in-system, uncommitted. Full root-cause narrative: mistakes.md 2026-09-15 (rpfilter discovery entry, pending formal addition).
## 43. Measurement Reliability — Silence Is Not Evidence (2026-09-16)

* **Decision:** When a diagnostic check returns empty/null/silence/no-response, the first hypothesis must be that the check itself is broken, not that the thing under test is healthy. Silence is the absence of a measurement, not a measurement of absence.

* **Why:** Three anon-box debugging steps each manufactured silence: (1) wrong vsock transport (socat EXEC gave empty output), (2) relay abandoning socket on stdin EOF (command substitution closes stdin, returns empty), (3) `curl -sS` writing to stderr that socat EXEC did not relay (captured separately, appeared as silence). At each step, empty output was misread as evidence about network state, when the probe was broken. Only under load (actual stream attempt) did the asymmetry break. Silence coupled to absence-of-evidence produces false confidence — the check looks like it succeeded because the expected success and the check's own failure both produce "nothing."

* **Prevention:** Before blaming the target, verify the probe. (1) Test the probe in isolation, confirm it produces output under normal conditions. (2) Verify output reaches you (not lost to closed pipes, unreachable stderr, buffering delays, timeout). (3) Distinguish "absence of problem" (positive signal) from "absence of measurement" (check broken). Where feasible, design probes with explicit positive/negative signals rather than silent/loud.
## 44. Phone-Ingest Double-Fetch Architecture — Temporary, Upgrade Path to Single-Pass ACK (2026-09-19)

* **Decision:** phone-ingest-sync implements two-fetch protocol: (1) fetch with `delete_after:false`, sha256-verify locally, (2) delete from phone via second fetch (`delete_after:true`). Files transit network twice per ingestion.

* **Why:** Termux phone-agent server lacks post-verification ACK tool. Two-fetch is the safe fallback — phone remains authoritative for deletion; file remains recoverable if laptop verification fails.

* **Cost:** ~2× network transit. On 10 Mbps Tailscale link, 100 MB file costs ~80s round-trip instead of ~40s. Not a blocker for typical use (photos, documents, configs).

* **Upgrade path:** Implement `phone.ingest.ack` tool in Termux server. Client sends ACK post-verification; phone deletes. Single transit thereafter. Deferred, low priority.

* **Status (2026-09-19):** Refactored and verified on real device. Shared client wrapper at `nixos/phone-agent/client.nix` unifies ingest-sync, proximity, network-routing, CLI interface.
## 45. Persistent Storage Encryption — /persist LUKS2 (2026-09-23 — Planning Phase)

## 45. Persistent Storage Encryption — /persist LUKS2 (2026-09-23 — COMPLETE, Stick Gate Implemented 2026-10-04)

* **Status (2026-10-03 — COMPLETE; unlock superseded 2026-10-23):** LUKS2 encryption of `/persist` deployed and verified (migration steps 00-06). Mapper: `/dev/mapper/cryptpersist`. Impermanence bind-mounts work through the decrypted mount.

* **Decision:** Encrypt the `/persist` partition (nvme0n1p3, PARTUUID f994fab7-…) using LUKS2. `/boot` and `/nix` remain plaintext.

* **Why:** Protects persisted application state, home directories, and secrets from cold-boot attacks or disk theft. `/nix` must stay readable for boot; `/boot` must stay plaintext for SEC and TPM.

* **Implementation:** LUKS UUID `d3307480-8eb3-4305-b5d6-d8d67c679022` (nixos/hosts/volnix.nix). Module `nixos/modules/persist-luks.nix`. Migration scripts in `~/Storage/luks-migration/` (steps 00-06 executed 2026-10-03). Header backup: `~/Storage/luks-migration/luks0.header.backup`.

* **Unlock (current, 2026-10-23):** TPM2 + PIN. `persist-luks.nix` sets `crypttabExtraOpts = [ "tpm2-device=auto" ]`; `vol.persistLuks.stickGate` is no longer set in `nixos/hosts/volnix.nix` (option default `enable = false`). Gate and build passed; crypttab verified. TPM2 enrollment (PCR7 + PIN) is a user sudo step not yet run. Recovery key remains the fallback.

* **Superseded:** USB stick + key-chord dual factor (2026-10-04) and the "TPM binding deliberately deferred" stance. The stick is discarded. `08-kill-slot.sh` removed the passphrase slot, so the recovery key is the only working unlock until TPM2 enrollment completes. `nixos/modules/chordgate/` is dead code (removal candidate).

## 46. Cachix CI Token — Cache-Scoped with Annual Rotation (2026-09-28)

* **Decision:** Use cache-scoped (not account-scoped) Cachix auth tokens for CI. Set expiry to one year; rotate annually. Stored as GitHub repo secret `CACHIX_AUTH_TOKEN` (`.github/workflows/build.yml:8`).

* **Why:** Cache-scoped tokens are safer if leaked — they cannot change cache settings or create signing keys, limiting damage to push/pull on that one cache (`volnixos`). Account-scoped tokens grant broader permissions (manage all caches, change settings, revoke keys). For CI secrets exposed in GitHub Actions, cache-scoped is lower blast-radius.

* **Lifecycle (this cycle):** Previous token created 2026-08-26 with misconfigured 30-day expiry, expired 2026-09-25 (CI red: "Cachix Auth token has expired"). Replaced 2026-09-28 with new cache-scoped read/write token, one-year expiry (commit 3f2e952). Next rotation due ~2027-09-20.

* **Gotcha:** GitHub CLI `gh secret set` reads stdin without stripping trailing newlines (cli/cli#5031). Use interactive prompt or `printf %s` to set tokens without newline bloat.

* **Implementation detail:** The `volnixos` cache is public, so pull operations don't require auth; only push requires the token. `.github/workflows/build.yml:8` comment was inaccurate (said "account-scoped", was actually cache-scoped); corrected in commit 3f2e952.

* **Amendment (2026-09-30):** CI workflow actions are now pinned by commit SHA (not floating tags), and the lint gate was moved to run before the long build step — implements the mistakes.md 2026-09-25 recommendation to catch formatting/lint errors locally/early rather than burning CI build time. Applied in the uncommitted 2026-09-30 audit fix pass; not yet merged.

## 47. Noctalia Session Wrapper — LD_LIBRARY_PATH for Plugin Runtime Dependencies (2026-09-28)

* **Decision:** Wrap noctalia startup with `LD_LIBRARY_PATH` exporting `libstdc++.so.6` and `libz.so.1` from nixpkgs stdenv. Implementation: `noctalia-session` shell script wrapper in `home/shell.nix` that exports the libs and execs the noctalia binary.

* **Why:** The wallpaper_depth plugin dynamically loads (`dlopen`) libstdc++ and libz at runtime. These libraries are in the nixpkgs closure but nix-ld (which patches ELF interpreters) only affects direct executable invocation, not dlopened libraries in subprocesses. The plugin's venv and dependencies were fine; the venv's python child process couldn't find the libs at dlopen time. LD_LIBRARY_PATH in the parent process makes both libs available to all children.

* **Rejected alternatives:**
  - **sh-at-startup with `/run/current-system/sw/share/nix-ld/lib`:** One-line fix, but shadows 635+ lib entries (openssl, icu, nss, X11) for noctalia *and all descendants*, ahead of RUNPATH. Invisible to `nix flake check`. Silent regression if `programs.nix-ld.enable` or that path changes.
  - **Pre-provisioning venv from `python3.withPackages`:** Would not need LD_LIBRARY_PATH anywhere, but writes into a mutable dir the plugin owns and `--clear`s. Mutable dir sits inside impermanence-persisted `.local/state/noctalia`, runs off-pin from plugin's `PACKAGES`. Breaks on plugin updates (user doesn't control those). Also requires an extra build that nixpkgs may not have cached (onnxruntime for python 3.14.7 at the exact plugin version).

* **Zero shadowing risk:** Despite LD_LIBRARY_PATH preceding RUNPATH in the search order, `.noctalia-wrapped`'s RUNPATH already ends with `gcc-15.3.0-lib/lib`, which is byte-identical to what LD_LIBRARY_PATH exports. The wrapper shadows identically-stored library.

* **Status (2026-09-28):** Built and tested. `make check` and `make build` pass. Venv and model on disk are intact; plugin status now reports `{"modelReady":true,"ready":true,"runtimeReady":true}`. Not yet activated (awaiting `make switch`). Once live, Noctalia must be restarted (`kill $(pgrep -f noctalia-wrapped); niri msg action spawn -- noctalia`) or wait for next niri launch to pick up the new wrapper.

* **Amendment 1 (2026-10-12 — Wrapper Now Obsolete):** wallpaper_depth plugin was disabled as of 2026-10-12 (pruned from `~/.local/state/noctalia/settings.toml`; see state.md §7 Plugin Ecosystem Cleanup). The LD_LIBRARY_PATH wrapper in `home/shell.nix` is now dead weight — it exists only for wallpaper_depth's runtime dependency injection, but the plugin is not running. Decision pending: either remove the wrapper entirely (if wallpaper_depth will not be re-enabled) or document it as conditional-on-plugin-enabled pending future restoration. See todo.md for cleanup decision.

## 48. Flake Input Pruning — Single Nixpkgs Lineage Where Possible (2026-09-30)

* **Decision:** Remove the unused NUR input and overlay. Make `nixos-hardware` and impermanence's `home-manager` input follow the primary `nixpkgs` via `follows`, reducing flake.lock from five nixpkgs nodes to four. `nix-cachyos-kernel` deliberately keeps its own independent nixpkgs (kernel build needs a pin the primary lockfile doesn't carry).

* **Why:** Fewer nixpkgs lineages means less evaluation duplication, smaller lockfile diffs on update, and one fewer place package versions can silently diverge across inputs that don't need an independent pin.

* **Verification technique:** A parallel username-parameterization sweep (replacing hardcoded `lowcache` paths with the config's own username option across `nixos/hosts/volnix.nix`, `vms.nix`, `windows-vm.nix`, `backup.nix`, `phone-agent`) was proven behavior-neutral by comparing the toplevel system derivation hash before and after — identical hash confirms the substitution changed no runtime behavior. Entry-point files (`home/default.nix`, `flake.nix`, `home/common/tools.nix`) correctly keep the literal username; that's actual system identity, not portability debt.

* **Status (2026-09-30):** Built via `nix build --no-link` (exit 0); uncommitted, unswitched. See todo.md for the commit/switch sequence.
## 49. Remove volinit from volnixos During Active Revamp (2026-10-03)

* **Decision:** Temporarily remove volinit from the volnixos flake during its active revamp phase to prevent flake evaluation failures from incomplete changes.

* **Why:** volinit is mid-revamp. Any unvetted git push would break flake evaluation, blocking system builds and switches. Removing it temporarily protects the main configuration's stability until the revamp is complete, tested, and ready for integration.

* **Scope:** Remove volinit references from flake.nix, nixos/hosts/volnix.nix, home-manager configuration, and dependent modules. Search for volo-* patterns across the nix codebase.

* **Re-enable condition:** Once volinit revamp is complete and stabilized, restore with a conditional guard (e.g., `vol.volinit.enable`) for easy toggling in future.

* **Verification:** Post-removal, run `nix flake check` and `make build --no-link` to confirm flake evaluates and system builds cleanly without volinit.

* **Amendment (2026-10-07 — Re-integration Complete):** volinit revamp completed and successfully re-integrated via commit 49b9408. Flake input: `github:lowcache/volinit/rewrite/go-cockpit` (nixpkgs follows). Package added to `home/shell.nix` `home.packages` (volnix-only; phone unaffected). Runtime dependency: `ttfx-rs` from `~/.cargo/bin` (not packaged in Nix; without it volinit is silent no-op, skipping fastfetch). Verification: `make check` and `make build` both pass. Status: awaiting user `make switch` to activate.
## 50. Cursor Management — vn1k/cursor Plugin Ownership (2026-10-12)

* **Decision:** The vn1k/cursor Noctalia plugin (community v1.0.0) is the sole owner and manager of cursor theming. Nix prepares the cursor package ecosystem and symlinks themes into `~/.icons`, then delegates live cursor selection to the plugin.

* **Why:** Home-Manager's declarative `home.pointerCursor.name` approach has two fatal flaws on NixOS: (1) theme name mismatch (bibata-cursors-translucent 1.1.2 ships only three variants, not the four that HM was configured to select), producing silent fallbacks; (2) the plugin's cursor scan ignores NixOS `XDG_DATA_DIRS` and `XCURSOR_PATH` entirely, seeing only `/usr/share/icons`, `~/.icons`, `~/.local/share/icons`. HM-declared cursor never loads. Delegating to the plugin (which is noctalia-aware) resolves both.

* **Implementation:**
  - Nix: Install `bibata-cursors` (all variants) + `vn1k-cursor-noctalia-plugin` (community); symlink into `~/.icons/`.
  - HM: Disable `gtk.gtk3.settings`, `gtk.gtk4.settings` cursor overrides; keep dconf gtk-theme.
  - Plugin: Owns `~/.icons/default/index.theme` (symlink target created once by Nix, then written by plugin on scheme change).
  - Persistence: Plugin writes go to `~/.config/noctalia/cursor-cache` (impermanence bind-mount into `/persist`).

* **Gotchas discovered:**
  - `home.pointerCursor.name = "Bibata-Modern-Translucent"` was configured against a theme that never existed in the installed package version. Silent fallback: every layer rendered with the fallback cursor until the plugin took over.
  - The plugin's `curmgr.py` hardcodes cursor search paths; `XDG_DATA_DIRS` and `XCURSOR_PATH` are ignored. On NixOS, theme discovery appears empty until the plugin's directory list is patched or Nix symlinks into the hardcoded paths.
  - The plugin writes to `~/.icons/default/` (which was an HM-managed read-only store symlink). Raised uncaught `PermissionError` with no JSON response, after niri had already committed. Those targets must be writable (file on persisted storage, not tmpfs).
  - `gsettings` (used by plugin for theme application) only works inside noctalia's process environment (wrapper adds `gsettings-desktop-schemas` to `XDG_DATA_DIRS`). Plain shell invocations print "No schemas installed".

* **Upstream bugs (2026-10-12 — FILED):** Both issues filed upstream at https://github.com/noctalia-dev/community-plugins/issues/996. Bug 1: plugin should honor `XCURSOR_PATH` / `XDG_DATA_DIRS` in cursor scan, not hardcode paths. Bug 2: uncaught PermissionError in `apply()` should emit JSON error reply instead of raw traceback. Once fixed upstream, `~/.icons` theme symlinks in `home/default.nix` can be dropped.

* **Rationale:** Noctalia plugins are the correct abstraction for theme/appearance management on a Wayland compositor. HM's static declarative approach doesn't compose with dynamic plugin ecosystems.
## 51. Claude Code Customization — tweakcc Applied at Build Time (2026-10-13)

* **Decision:** Claude Code customizations come from tweakcc, applied in `claude-code-tweaked`'s `postInstall` (`pkgs/claude-code-tweaked`), before fixupPhase. Not via `sudo npx tweakcc --apply` against the installed binary.
* **Why:** The Nix store is read-only, and mutating a store path breaks its hash. tweakcc 4.4.0's node-lief (LIEF) segfaults (exit 139, "Can't read the number of buckets") when parsing an autoPatchelf/patchelf-rewritten ELF. The raw Bun binary parses fine, so tweakcc must run before fixupPhase.
* **Rules out:** Running tweakcc (including the interactive UI) against the installed `claude`. `make tweakcc` points tweakcc at a scratch copy of the unpatched `claude-code.src`.
* **Build constraints:** tweakcc fetches per-version prompt JSON from GitHub at runtime. The build instead seeds `prompt-data-cache/` from tweakcc's own source, so an uncovered claude-code version fails the build loudly. With an empty config, tweakcc enables its default-on patches (session memory, MCP non-blocking, thinking visibility, model list, etc.).
* **Amendment (2026-11-29, OOM pin):** tweakcc v4.4.0 `--apply` blows up off-heap (~11 GB anon RSS, kernel OOM kill of node) on claude-code >= 2.1.310 native binaries regardless of patches or config. Fixed on tweakcc main in c44c88c3c (#1053), unreleased as of 2026-11-29. `pkgs/tweakcc` pinned to main `0d87972ac`; apply now peaks ~3 GB and claude-code-tweaked 2.1.317 builds.
* **Rules out:** bumping tweakcc without a capped repro first (`systemd-run --user -p MemoryMax=… tweakcc --apply` on the raw `claude-code.src`), and letting the daemon run an unverified tweakcc bump.

## 52. Travel Bubble — Fail-Closed Forwarding Policy (2026-10-19)

* **Decision:** The laptop Wi-Fi AP (`vol-bubble`) forwards only bubble to Pi DNS and bubble to uplink (plus replies). All other bubble traffic is dropped. The bubble never reaches tethering, VMs, or Docker.
* **Match scope:** FORWARD rules live in chain `vol-bubble-fwd` and match subnet 10.74.0.0/24, not the wlp4s0 interface. Interface-scoped rules would break VM egress whenever wlp4s0 is a client.
* **Autostart:** The bubble starts only when enp3s0 leases from the Pi's DHCP server (10.73.0.1) and stops when enp3s0 goes down. autoconnect stays false.
* **Rules out:** interface-scoped FORWARD rules on wlp4s0; bubble access to tether, VMs, or Docker; autoconnect on the `vol-bubble` profile.
* **Why:** Fail-closed by default. The bubble exists to reach the Pi-routed uplink only.

## 54. Lantian Substituter Restored with Rotated Key (2026-10-28 — amends 2026-10-19 removal)

* **Decision (2026-10-28):** Substituter `https://cache.lantian.pub/lantian` with key `lantian:WVGO7vsRMSEN+h7Lp7kv6SAmrkEXgUGbbXm7jMDjBuQ=` is in `nixos/modules/nix-settings.nix` and the CI NIX_CONFIG. The attic `https://attic.xuyh0120.win/lantian` URL and its old key stay removed.
* **Why:** The 2026-10-19 re-add condition is met: upstream rotated the key and rebuilt the servers.
* **Kernel input:** `nix-cachyos-kernel` now follows the release branch (Hydra-built, cached). Kernel 7.3.0 substitutes from lantian; signature checked 2026-10-28. This supersedes the 7.2.9 lock pin (see archived #53).
* **Rules out:** Re-adding the attic URL or the old lantian key.
* **Provenance method:** The 2026-10-19 independent chroot-store build check (narHash comparison, cache.nixos.org substituter only) remains the reproducible verification for future cachyos bumps.
* **Activation:** Done 2026-10-28 (`make boot`, reboot). Running kernel 7.3.0-cachyos; NVIDIA userspace and module at 595.112.07 with no mismatch (see mistakes #6).
* **Cost:** NVIDIA closure +151 paths / +425 MiB from duplicate base libs, because the cachyos pinned nixpkgs is newer than the system's.

## 55. No Automatic Bluetooth Power-Cycle in vol-bubble (2026-10-19)

* **Decision:** Do not add a BT power-cycle (bluetoothctl or rfkill) to `vol-bubble` ExecStartPre. Manual recovery: `bluetoothctl power off && bluetoothctl power on`, then `systemctl --user restart pipewire pipewire-pulse wireplumber`.
* **Why:** User decision, 2026-10-19. Resolved bubble outage was a stuck BT state; a BT cycle also left user PipeWire unresponsive.
* **Rules out:** Automatic BT reset at bubble start (former option a).
## 56. Agent Email Access — thunderbird-cli with Mandatory Bridge Auth (2026-10-23)

* **Decision:** Agent email access goes through nixpkgs `thunderbird-cli` (tb / tb-bridge / tb-mcp 1.1.0) with bridge auth required via sops `tb_auth_token`. Do not use the upstream no-auth bridge default.
* **Why:** The bridge on 127.0.0.1:7700 can read and send mail for all 10 accounts. Loopback bypasses anon-jail's blackhole table, so without a token any local uid, including the anon-mode uid, could deanonymize via mail.
* **Rules out:** Running the bridge without `TB_AUTH_TOKEN`. Not chosen: nixpkgs `thunderbird-mcp` 0.9.2 (no bridge, experiment API), because the installed skill targets thunderbird-cli.
* **Note:** The 2026-10-23 sweep distill referenced a decision #56 for stick-gate abandonment; no such entry exists in this file. That abandonment is recorded in #45 (Superseded clause).
## 57. Host Tailscale CLI — Read-Only LocalAPI Socket (2026-10-23)

* **Decision (user, 2026-10-23):** The tailscale LocalAPI socket exposed to the host is read-only. The noctalia tailscale plugin (uid 1001) may view tailnet state but may not change it.
* **Mechanism:** Guest tailscaled read-only access for a non-root, non-operator unix peer (IsReadonlyConn, tailscale 1.104.1), relayed by a host socket unit. Details in state.md §19.
* **Why:** Plugin `down`, `--shields-up`, or `--advertise-exit-node=false` would cut host-to-tailnet paths (phone-agent, ollama DNAT). `set` changes also persist in the share outside Nix; autoconnect re-applies flags only when the node is not Running.
* **Rules out:** Setting `--operator` in the guest; running the guest relay as root; any writable host LocalAPI socket.
## 58. Pre-Wipe Backup for /persist+Storage Migration — Existing Restic Repo, Not Plain Rsync Pre-Image (2026-10-30)

* **Decision:** Use the vol.backup restic repo on VOLBAK (multi-snapshot, structural check clean) as the pre-wipe backup of `/persist` and `~/Storage`. No separate `rsync -aHAX` pre-image.
* **Why:** The restic repo already holds a snapshot chain and restores with a short command. A second plain copy would take ~3 h on the slow Seagate (~12 MB/s) and adds no safety.
* **Rules out:** Plain rsync pre-image of /persist to VOLBAK. Wiping nvme1 or nvme0p3 before the full `restic check --read-data` passes.
* **Constraint:** The Seagate bridge stays in BOT mode (usb-storage quirk 0bc2:ac19:u). Do not force UAS (`data cmplt err -71` under sustained write).
* **Restore dependency:** The restic repo password must be stored off-box (Bitwarden) because sops is unreadable from a live USB environment.
## 59. Dev Tree Consolidation — Single Persisted ~/Code Root (2026-11-02)

* **Decision (2026-11-02, user):** `~/CodeRepo`, `~/Projects`, and `~/unDevel` are retired. `home/persist.nix` persists only `~/Code`.
* **Layout:** `Code/lowcache` (lowcache-owned repos and workspaces), `Code/infernalbits` (org repos), `Code/ORGs` (empty, for other orgs), `Code/stash` (former Projects/*, unDevel/*, third-party Dark-Moon), `Code/.pnpm-store`.
* **Path rule for legacy memory:** `~/CodeRepo/<x>` → `~/Code/lowcache/<x>`; infernalbits repos → `~/Code/infernalbits/<x>`. Earlier entries (e.g. #18) referencing `~/CodeRepo` are read through this rule.
* **Rules out:** new repos under `~/CodeRepo`, `~/Projects`, or `~/unDevel`; persisting any dev path other than `~/Code`.
* **Migration:** one-shot script `~/Storage/tmp/code-migrate/migrate.sh apply|post`, run with Claude closed. Backup of Projects/unDevel retained at `~/Storage/org-stash` until user deletes it.
## 60. Wiki Sync — Sonnet via claude -p, Local Commit + Wrangler Deploy, No Push (2026-11-03)

* **Decision (2026-11-03, user):** `docs/wikifixins` is drained automatically by `wiki-sync` (see state.md §22). Model is Sonnet via `claude -p --model sonnet`.
* **Rules out:** Gemini/agy and Opus as the wiki-sync model. Any automated `git push` from wiki-sync; the user owns pushes. The pipeline commits locally and deploys with wrangler.
* **Gate:** Sandboxed agent may only edit `./content/**`. The script verifies only `content/` changed before committing.
## 61. Gateway Code-Tool Backends — ripwire Only (2026-11-03)

* **Decision (2026-11-03, user-approved):** Of the three code-tool backends added to mcp-gateway on 2026-11-03, keep only ripwire (`ripwire --mcp`, for non-Nix repos).
* **Rationale:** codebase-memory-mcp duplicates ripwire, ignores XDG_CACHE_HOME (index lands on tmpfs `~/.cache`; `CBM_CACHE_DIR` exists), and serves a loopback UI on 127.0.0.1:9749 by default (anon uid can reach loopback). context-mode needs Claude Code hooks to be useful (opt-in only behind the gateway), its `ctx_execute` runs arbitrary code past Bash permissions and RTK, and `ctx_upgrade` pushes npm upgrades over the nix package. nixpkgs `fastcrw` `crw mcp` downloads a nightly LightPanda binary from GitHub at start, so it is not usable as packaged (nixpkgs rev 7fd4004).
* **Rules out:** re-adding codebase-memory-mcp or context-mode to gateway.yaml; running `fastcrw`'s `crw mcp` as packaged; bare `ripwire` as a gateway entry.
## 62. MCP Server Sourcing — GitHub MCP Registry, Paywall Exclusion (2026-11-03)

* **Decision (2026-11-03, user):** Source MCP servers from the GitHub MCP registry (`api.mcp.github.com/v0/servers`, backs github.com/mcp). `gh` has no command for this registry; `gh skill search` finds only SKILL.md files, not MCP servers.
* **User rule:** Discard any MCP server that is paywalled; build our own equivalent instead.
* **Applied 2026-11-03:** netdata (agent's own `/mcp`, `http_url`) and chrome-devtools (`chrome-devtools-mcp-nix` wrapper) added to the gateway.
* **Rules out:** adding paywalled MCP servers to the gateway.
## 63. Telemetry Opt-Out — DISABLE_TELEMETRY + DO_NOT_TRACK, Not NONESSENTIAL_TRAFFIC (2026-11-04)

* **Decision (2026-11-04):** Telemetry is disabled via `DISABLE_TELEMETRY=1` and `DO_NOT_TRACK=1`, set in the shared `sessionVariables` in `home/default.nix` (applies to home and systemd user). Superpowers' visual-companion logo ping honours `DISABLE_TELEMETRY`.
* **Rules out:** `CLAUDE_CODE_DISABLE_NONESSENTIAL_TRAFFIC`. In claude-code 2.1.296 it also disables Artifact publishing, file uploads, claude.ai plugin archive downloads, Projects, DesignSync, built-in `gh api`, session tunnels, `/bug`, and `/feedback` (found by grepping the binary).
* **Rationale:** Telemetry opt-out must not break user-facing features. The narrower pair suppresses telemetry only.
## 64. HDMI-A-1 on dGPU — Replay DRM Add on cardwire Unblock (2026-11-12)

* **Decision:** Keep cardwire as the GPU-block authority. Do not patch cardwire. A system unit `cardwire-drm-replay` watches cardwire's D-Bus `Block` property and replays a udev `add` for the card on `Block`→false.
* **Rules out:** relying on the AC→Hybrid transition to surface card1 to niri; treating manual `udevadm trigger` as a recurring workaround.
* **Rationale:** cardwire 0.12.3 does not emit the DRM uevent its code comment describes. smithay's UdevBackend dedupes known devnums, so replayed adds are harmless.
## 65. Phone Desktop on HDMI — scrcpy Virtual Display with DeX + 4Zones (2026-11-12)

* **Decision:** Show the phone desktop on HDMI-A-1 via scrcpy `--new-display` virtual display. Keep DeX as the display's launcher and tile windows with 4Zones (`uk.mr_biz.fourzones` 0.9.1-beta). niri fullscreens the scrcpy window by title `phone-display`.
* **Rules out:** DroidOS (user dislikes its tiling). ATWM (i3-style, Apache-2.0) for now: v0.1.0 is hard-wired to the primary display (displayMetrics, unfiltered getTasks, overlays on default display). ATWM remains a fork candidate, not a dependency.
* **Rationale:** DeX plus 4Zones works without forking a WM. `--no-vd-system-decorations` leaves the display free for another WM if DeX is later dropped.
## 66. nodecode — Local Release-Style Package Replaces llm-agents Overlay (2026-11-13)

* **Decision (2026-11-13):** Package nodecode locally in `pkgs/nodecode/package.nix` (overlay `nodecode`, `home/pkgs.nix`) instead of using `pkgs.llm-agents.nodecode`.
* **Why:** The llm-agents package (49704da, unchanged at 860075d) is broken. Its run-from-source wrapper never fetches the `nodecode-context` cell that `nodecode/bin` requires. It also passes argv to SBCL without `--end-toplevel-options`, so `nodecode --help` dies as a C runtime option. The recipe is vendored from upstream's own nix/package.nix, so upstream carries the same bugs.
* **Rules out:** `pkgs.llm-agents.nodecode`. Wrapping the binary in a shell script, because the gateway systemd units bake the resolved path and bypass any wrapper. Shipping `src/fasl` in the store output (store mtimes are 1970, so ASDF treats shipped fasls as stale and tries to recompile into the read-only store).
* **Constraints:** Keep `dontStrip`/`dontPatchELF`. Keep `resources/` beside `src/`. Keep the cells pin tied to bundle.json. Keep the build step that deletes `src/fasl` after the compile-cells gate.
## 67. Bubble Client Reporting — Host Push to Pi over Tailnet (2026-11-16)

* **Decision:** volnix pushes bubble client inventory (dnsmasq leases + neighbor table) to the Pi every 30 s while `vol-bubble` runs. The Pi accepts reports only from volnix tailnet IPs.
* **Why:** Bubble clients are masqueraded behind enp3s0, so the Pi cannot enumerate them from its side.
* **Rules out:** Pi-side enumeration of bubble clients; accepting bubble reports from non-tailnet sources.
## 68. iphone-control — Package-Managed Install, No Fork, Native iOS 27+ Route (2026-11-17)

* **Decision:** Package `github.com/derrors/iphone-control` v0.2.7 from source via `pkgs/iphone-control` (buildRustPackage). Do not fork. Install via the Nix-declared unit; do not use `iphone-control update` (refuses non-installer binaries).
* **Target:** iPhone 18 Pro on iOS 27+, native route (no Apple ID, no WebDriverAgent).
* **MCP wiring:** Only via gateway backend `iphone` in `~/.config/mcp-gateway/gateway.yaml`. Rules out `iphone-control`'s setup-guide registration into `~/.claude.json` / Codex (embeds /nix/store exe path, goes stale on version bump).
* **Rationale:** Upstream already leaves package-managed installs alone (`service install` detects the declared unit), so a fork is unnecessary.
## 69. Devon-Systems Review — k3s, Flux, Comin, autoUpgrade Rejected for volnix (2026-11-23)

* **Decision:** Do not adopt k3s, Flux, Comin, or `system.autoUpgrade` on volnix. Reviewed github.com/devon-systems/{johto,hoenn,kanto,wg-hoenn}; selected patterns only.
* **Why:** Single host; RTD3 battery invariant; anon-mode routing; switches are manual (`make boot`).
* **Rules out:** GitOps reconciliation controllers and unattended auto-upgrade timers that switch generations.
* **Adopted patterns (tracked in todo.md):** noctalia-greeter trial, offsite restic copy, stale-backup nag, journald caps, net-gate nftables check, Renovate lockfile maintenance, deferred auditd exec trail.
## 70. noctalia-greeter Promoted to Default Login Greeter (2026-11-23)

* **Decision (2026-11-23, user):** noctalia-greeter replaces tuigreet as the default login greeter on volnix. The trial specialisation is removed.
* **Why:** Trial on gen 379 passed (greeter, niri-uwsm session, remembered choice, Noctalia theme sync). Only defect was reversed outputs on the login screen, addressed by declaring `output.layout`.
* **Config location:** `services.displayManager.noctalia-greeter.settings` in `nixos/modules/desktop.nix`.
* **Rules out:** tuigreet as the default greeter, and a separate specialisation for the greeter.
* **Fallback:** gen 379 `default` boot entry (tuigreet).
## 71. CLAUDE_CODE_OAUTH_TOKEN — File-Only Secret, Not Exported to Shells (2026-12-09)

* **Decision:** `CLAUDE_CODE_OAUTH_TOKEN` is delivered only as the file `/run/secrets/claude_code_oauth_token` (owner lowcache, mode 0400), declared in the plain secrets list in `nixos/modules/secrets.nix`. It is not in `envSecrets`.
* **Why:** As an unwrapped `envSecrets` entry, fish shellInit exported the token into every shell and every agent tool started from one.
* **Rules out:** re-adding the token to `envSecrets` or exporting it via shellInit. Consumers read the file: rubberbandbox `cleanroom/claude_mount_run.sh` uses `CLAUDE_CODE_OAUTH_TOKEN_FILE`.
* **Fallback:** the impeccable live-copy agent falls back to `claude /login` credentials (`~/.claude` and `~/.claude.json` are persisted).
## 72. Rebuild Targets Never Compile Source Locally — cache-gate (2026-12-11)

* **Decision (2026-12-11):** Rebuild targets (`switch`, `switch-detached`, `build`, `test`, `boot`) depend on `cache-gate`, which fails if any derivation to be built has `src`/`srcs`. Override per invocation with `GATE=0`.
* **Why:** CI, cachix:volnixos, and upstream caches exist so 8–12 h builds run remotely, never on the laptop.
* **Rules out:** `fallback = true` as a global nix setting and `--fallback` on `switch` (both build locally on a substitute miss). Rules out `--max-jobs 0` as the enforcement mechanism: Lix then builds only `preferLocalBuild` derivations, host-file derivations (pam.d, etc, activate, toplevel) lack that attribute, so any PAM/etc change failed `make build` until CI had built that exact commit.
* **Origin:** xddxdd/nixos-config comparison.

## 73. sops-nix Post-Quantum Recipients — Hybrid age 1.3 Recipients, Two-Phase Migration (2026-12-11)

* **Decision (2026-12-11):** Hybrid age 1.3 post-quantum recipients `&user_pq`, `&host_pq`, `&netgate_pq` in `nixos/.sops.yaml` are the recipients. Phase A (2026-12-11) added them alongside the X25519 recipients. Phase B (2026-12-12) removed the X25519 recipients and re-encrypted via `make sops-rekey`; live. `host-secrets.yaml`: admin + host. `vm-secrets.yaml`: admin + net-gate.
* **Rules out:** X25519 recipients in `nixos/.sops.yaml` or in re-encrypted secret files.
* **Caveat:** Re-encryption does not protect ciphertext already in the public git history. Rotate long-lived secret values (open, see todo.md).

## 74. sudo-rs Replaces sudo (2026-12-11)

* **Decision (2026-12-11):** `security.sudo.enable = false`; `sudo-rs.execWheelOnly`. Password still required.
* **Rules out:** The `sudo` package as the active privilege-escalation path.
* **Makefile:** `sudo VAR=value cmd` is supported (sudo-rs man page; sudoers grants SETENV).
## 75. Wimpy-Derived Adoptions: Scope, Rejections, Freshener Channel (2026-12-12)

* **Decision (2026-12-12):** Adopt four pieces reviewed from wimpysworld/nix-config (8065cfd). Uncommitted at time of writing.
* **Captive portal:** `nixos/modules/captive-portal.nix` (NM connectivity check against nmcheck.gnome.org plus dispatcher hook) lives on volnix, not the Panhandler. Hook gated on PrimaryConnectionType == 802-11-wireless, so bubble mode (wired primary, Pi handles portals) stays quiet. Portal opens via plain `xdg-open http://neverssl.com`, not wimpy's captive-browser wrapper, because resolved has DoT off and uses DHCP DNS (no DNS bypass needed). Root-to-user launch uses `systemd-run --user --machine=lowcache@.host`; tested only as the user, not from the real dispatcher (no sudo in session).
* **nixos-needsreboot:** activation snippet in `boot.nix` compares kernel, kernel-modules, and initrd against /run/booted-system.
* **devcoredump:** `nixos/modules/devcoredump.nix` maps udev to a `devcoredump-capture@` unit that dumps to persisted `/var/lib/devcoredump`.
* **Freshener channel:** `.github/workflows/freshener.yml` + `.github/freshener.sh` report to a tracking issue, not PRs, because repo Actions has can_approve_pull_request_reviews false (Actions cannot create PRs). iphone-control is auto-bumped via nix-update onto a `freshen/*` branch.
* **Rejected:** noughty broadcast-and-gate (single host); HM sops lock wrapper (volnix has no HM sops); activation-exit lint (no offenders); fence and agent-guard (user declined).
* **Attribution:** adapted files carry an attribution line with the Blue Oak licence link.
## 76. volinit Input Follows main — Rust Admin Panel (2026-12-13)

* **Decision:** `inputs.volinit.url` points at `github:lowcache/volinit` (main), not the `rewrite/go-cockpit` branch named in the #49 amendment. `home/common/fish.nix` sources `volinit init fish` ahead of `volinit`.
* **Why:** volinit is now the Rust terminal admin panel (v0.4.0). The Go rewrite branch is superseded. The wrapper function must exist so a panel endpoint can cd the shell and run a command via the NUL-separated handoff file.
* **Rules out:** pinning the input to `rewrite/go-cockpit`.
* **Unchanged:** volinit updates reach volnix only through `nix flake update volinit` (#49 re-integration guard still applies).
