---
type: todo
project: Vol NixOS
last_updated: 2026-12-14
status: active
---

# Open Tasks and Enhancement Roadmap (`memory/todo.md`)

---

### Krita Font Gallery Plugin — Refactor to Native SVG Shapes (2026-08-24)

✓ Refactored `_insert_sample` to insert native editable SVG text shapes via `createVectorLayer() + addShapesFromSvg()`
✓ Replaced QPainter/QImage/`setPixelData` rasterize path with pure `build_text_svg()` function (independently testable)
✓ XML escaping verified (metacharacters render literally; space entities used for whitespace)
✓ Multi-line text verified (one `<tspan>` per line; vertical advance correct)
✓ End-to-end tested in isolated harness (`<scratchpad>/ktest/`, Xvfb-driven Krita 6.0.2.1); 4/4 cases pass
✓ Krita swap file moved from `/tmp` (4 GB tmpfs) to `~/Storage/tmp/krita-swap` (269 GB NVMe, 2026-08-24) to prevent SIGBUS crashes
- [ ] Interactive on-canvas text tool (GUI, not engine) — human verification pending (~10 min)

### Audio Module — Implemented, Built, Awaiting Activation (2026-08-25)

## IN PROGRESS / AWAITING ACTION

## IN PROGRESS / AWAITING ACTION

### Rollback Nixpkgs Lock Pin — Playwright libmanette (2026-09-18 — READY TO MERGE)

**Status (2026-10-03):** The upstream fix ("playwright-webkit: add missing libmanette", commit 67bf9043) landed in nixos-unstable at c59305b (2026-10-01). Lock bump is now safe.

**Changes already made (uncommitted):**
- Bumped flake.lock (nixpkgs now points to c59305b)
- Removed flake.nix input comment explaining the pin

**Steps to complete:**
- [ ] Run `nix build --no-link` to verify full system builds cleanly with the bumped lock
- [ ] Run `make check` to verify all CI gates pass
- [ ] Commit the flake.lock update with message mentioning 67bf9043 landed
- [ ] No user-facing changes; playwright-mcp will simply work without the intermediate workaround

### Rollback Nixpkgs Lock Pin — Playwright libmanette (2026-09-18 — READY TO MERGE)

**Status (2026-10-03):** The upstream fix ("playwright-webkit: add missing libmanette", commit 67bf9043) landed in nixos-unstable at c59305b (2026-10-01). Lock bump is now safe.

**Changes already made (uncommitted):**
- Bumped flake.lock (nixpkgs now points to c59305b)
- Removed flake.nix input comment explaining the pin

**Steps to complete:**
- [ ] Run `nix build --no-link` to verify full system builds cleanly with the bumped lock
- [ ] Run `make check` to verify all CI gates pass
- [ ] Commit the flake.lock update with message mentioning 67bf9043 landed
- [ ] No user-facing changes; playwright-mcp will simply work without the intermediate workaround

### Backport Discovery Mechanism to claude-companion Plugin (2026-09-06 — Load-Bearing)

**Context:** The luau template uses runtime discovery of `*.luau` files via `builtins.readDir` (decisions.md #40). The plugin flake still used a hardcoded nine-file list, which allows undeclared-reference false negatives.

- [ ] Replace hardcoded `luauFiles` string in `~/CodeRepo/noctalia-plugs/noctalia-claude-plugin/flake.nix` with discovery logic from `templates/luau/flake.nix`

### Plugin Attribution — Email Drafted, PR Staged (2026-08-25)

**Status:** Two community-plugins PRs staged locally in `/home/lowcache/CodeRepo/claude-companion/community-plugins` on branches `attribution/opencode-companion` (commit db9fe8d) and `attribution/9router-control` (commit 10648ea). Email draft written to `scratchpad/weinguyen-email.txt`. Nothing pushed.

**Sequence:** Email first at `weinguyen1224@gmail.com`, then PR if no response within ~1 week.

- [ ] Review email draft at `scratchpad/weinguyen-email.txt`
- [ ] Send email to weinguyen1224@gmail.com
- [ ] If no response in ~1 week, push branches and open PRs against upstream/main
  - PR 1: `attribution/opencode-companion` (4 lines: notice + Credits section + version bump)
  - PR 2: `attribution/9router-control` (4 lines: notice + Credits section + version bump)
- [ ] Note: repo policy is "One plugin per PR" (enforced by `enforce-pr-template` workflow)
- [ ] Note: PR author can request changes before merge unless fix is broken or mechanical repo-wide change

### Wire android-integration — Choose Strategy (2026-08-03 — USER DECISION PENDING)

**Status:** termux-am builds successfully. Two approaches:

1. **disabledModules approach** (~60 lines): Full feature set (termux-open-url, termux-wake-lock), but track upstream drift.
2. **xdg-open shim** (~5 lines): Gets OAuth's browser opening; skips wake-lock and setup-storage.

**User decision needed:** Which approach (1 or 2)? Or defer entirely?

### Verify tether × gemini-cli 0.25.2 (AWAITING USER DECISION)

**Question:** Does tether require antigravity-cli specifically, or will gemini-cli 0.25.2 (nixos-25.11) suffice?

- [ ] User clarifies antigravity vs 0.25.2
- [ ] If 0.25.2 works: add to `droid/agents.nix` (no backport)
- [ ] If antigravity required: backport (lower priority than rtk/mcp-gateway)

### apply_theme.py — Decision: Keep Dormant Code or Delete (2026-09-05 — USER DECISION PENDING)

**Context:** `dots/color-engine/apply_theme.py` no longer invoked (replaced by Noctalia's community template system for M3 palette and starship theming). File remains but **is destructive if executed**: line 145 uses a greedy regex that, when run, consumes the M3 palette block in `dots/starship/starship.toml`, erases the file tail, and recreates `volnix.json`.

**Options:**
1. Delete `apply_theme.py` entirely (recommended: M3 management is now Noctalia's responsibility; apply_theme.py serves no function).
2. Keep for historical reference; add prominent warning comment on line 145 documenting the hazard.

- [ ] User specifies preference (delete or warn)
- [ ] Curator implements decision and documents in decisions.md #38

---

## BACKLOG / DEFERRED

### Wiki SEO Optimization — Noctalia Title & Meta-Description (Identified 2026-08-24, High ROI)

**Context:** GSC shows noctalia page has 701 impressions at position 9.29 with only 0.43% CTR (should be ~1.5-2.5% at that position). Title and meta-description are likely misaligned with search intent. Rewrite alone could yield 3-4× more clicks without changing ranking — highest-leverage SEO work available.

**Discovery:** Measured via GSC `search_analytics` (infernalcode.com domain property, 2026-07-25 to 2026-08-21 window).

- [ ] Analyze current title and meta-description for alignment with top search queries
- [ ] Rewrite title and meta to better match user intent (40-60 chars title, 140-160 char meta)
- [ ] Publish change to wiki
- [ ] Monitor CTR recovery via `gsc/search_analytics` over next 2-3 weeks

### Hotelevangelism Blog Post Series & Social Promotion Research (2026-08-24 — BACKLOG)

**Context:** User plans to write blog posts for hotelevangelism. GSC integration now enables discovery-based outreach (finding open questions that existing content answers). Two tracks: content production + promotional channel research.

**Content track:**
- [ ] Write blog post(s) for hotelevangelism
- [ ] Publish to ~/CodeRepo/blogs/ (hotelevangelism.blog)

**Promotion research + execution:**
- [ ] Identify relevant subreddits and HN threads where hotelevangelism content answers open questions
- [ ] Use `reddit-research-mcp` (semantic search: 20k+ subreddits) or `hackernews-mcp` (ask_hn filter) to find threads
- [ ] Craft response posts framed as answering the specific question (not bare link-drops; outreach strategy proven to work per blogs/CLAUDE.md)
- [ ] Post responses with citations to the wiki/blog

**Constraint:** Avoid bare promotional link-drops (reddit/HN ban for this). Frame as answering open questions. Proven approach: "outreach framed as answering an open question works" (noted in blogs/CLAUDE.md).

**MCP servers:**
- `reddit-research-mcp` (king-of-the-grackles/reddit-research-mcp): semantic search + citation
- `hackernews-mcp` (cyanheads/hn-mcp-server): Algolia full-text search, `ask_hn` filter, no auth

### MCP Server Evaluation — Cloudflare Official Tier + Third-Party Triage (2026-08-24 — Survey Complete, Partial Activation)

**Status:** MCP server landscape surveyed via tether (198 lines at `scratchpad/mcp-survey.md`). Results categorized and prioritized. GSC (Tier 1, Cloudflare official) is now live and verified.

**Phone-agent MCP connectivity (2026-10-02):** Tested in omo post-make-switch; tool connection failed with `fetch failed` (curl timeout, exit 28). Cause: phone offline/unreachable on Tailscale at test time, not a config or secret-handling defect (`PHONE_AGENT_TOKEN` read by name from env, zero secrets committed). Re-test once phone is back on tailnet.

**Findings:**
- **Tier 1 (Cloudflare official, recommended):** 12 servers (Workers Builds, Observability, GraphQL, DNS Analytics, Cloudflare API, Docs, Radar, Browser Run, Logpush, Audit Logs, AI Gateway, Bindings). All require `http_url:` / `streamable_http:` config in gateway.yaml (not `command:`, since these are remote stdio endpoints). Workers Builds connects directly to your open CI todo. GSC verified live (2026-08-24).
- **Tier 2 (SEO, third-party OAuth-required):** GSC (activated 2026-08-24), GA4, Bing. Require OAuth grant to your Search Console + analytics accounts.
- **Tier 3 (Other high-value third-party):** Sentry (official remote, free with account), Stripe (official, monetization-coupled), CVE MCP (free, NVD+CISA+GitHub Advisories, local uvx), SAST MCP (local Semgrep/Bandit/Trivy wrapper).

**Caution:** Survey lists Postgres as "Official + Active" in upstream servers repo; this is likely stale (most reference servers were archived). Verify before using.

**Security constraint:** Each MCP server credential grant expands trust surface. MCPS Audit ([razashariff/mcps-audit](https://github.com/razashariff/mcps-audit)) scans MCP configs against OWASP MCP Top 10. Before expanding beyond current 11 backends, run audit on `.model/.claude/.mcp.json` + `gateway.yaml`.

**Next steps:**
- [ ] Run MCPS Audit on existing 11 backends; resolve any medium/high findings before expansion
- [ ] Prioritize Cloudflare Workers Builds + Observability (aligns with wiki/deployment CI todo)
- [ ] Conditional: Activate Sentry (free, error/trace querying) + CVE MCP (security scanning)
- [ ] Defer: Stripe MCP (monetization not yet live), full GSC/GA4 suite (SEO work now underway, additional analytics less urgent)
- [ ] Archive `scratchpad/mcp-survey.md` post-implementation (reference only, not durable)

### Wiki — Polish and CI Integration (2026-08-15, partially done)

- [ ] Connect Workers Builds CI (set command `./build.sh`, build var `HUGO_VERSION=0.164.0`)
- [ ] Convert home page to native data-driven layout (currently markdown, should be hero/card-grid yaml)
- [ ] Visual overhaul: port Material palette to E25DX, center content (currently left-aligned)
- [ ] Re-check GSC Page Indexing report ~2026-08-30: confirm whether the 40 "Crawled – currently not indexed" URLs (spiked 2026-08-17, post MkDocs→Hugo port) are draining out — recovery signal, not yet confirmed
- [ ] If the nix-on-droid #480 reporter confirms the same proot `_defaultUnpack` bug, open an upstream PR contributing `prootUnpack` (decisions.md #32) rather than leaving it as a local backport

### Noctalia Bar — Dual Wrap-Around Layout (2026-06-22 — LIVE, CAPTURE PENDING)

- [ ] Capture runtime state to `dots/noctalia/config.toml`
- [ ] Commit Ayu Green color-engine theme
- [ ] Commit regenerated dotfiles

### XWayland Satellite Startup — Permanent niri Integration (2026-06-23)

- [ ] Add `spawn-at-startup "xwayland-satellite" ":0"` to `dots/niri/config.kdl`
- [ ] Test: launch FireAlpaca without manual `:0` start

### SessionEnd Hook — Work-Routing (2026-06-18)

- [ ] Code path-prefix routing logic (dots/ → dots inbox, else → root)
- [ ] Register hook in `~/.claude/settings.json` as SessionEnd event
- [ ] Test with dummy work note

### Nix-on-Droid Blog Series (2026-08-03 — Functional Work Complete)

**Pending posts (user writing, lower priority):**
- [ ] Architecture post (portable layer, one-flake strategy, glibc pin)
- [ ] Deployment post (phone setup, Makefile targets, adb debug channel)
- [ ] MCP integration post (phone-agent Termux shim, Tailscale)
- [ ] proot portability post (chmod denial & structural sandbox fix)
- [ ] (Optional) Performance/runtime gotchas, troubleshooting recovery ladder

### Blog Post: "The workaround that outlived its bug" (Krita post — Outline Ready 2026-08-24)

**Status:** Outline complete at `volnixos-blog/content/posts/drafts/krita-on-a-volatile-root.md` with `draft: true`. Comprehensive beat structure, verified citations, angle: one story covering both the swap SIGBUS hazard and the philosophical cost of undeclared state on an impermanence system.

- [ ] Write full body (user authoring)
- [ ] Cross-check cited numbers against decisions.md #21, mistakes.md 2026-08-24, state.md §9 (Krita section)
- [ ] Publish (remove `draft: true`, then `cd volnixos-blog && make build && make deploy`)

### Backup Hardware Monitoring — Install smartmontools & Monitor SMART (2026-09-24)

**Context:** External Seagate 2TB USB backup drive reported unrecovered read error on 2026-09-24 (sector 3574956888) during a routine backup run. SMART readout 2026-10-30: PASSED, 0 pending, 0 offline-uncorrectable, 8 reallocated (state §12).

**Actions:**
- [x] SMART readout run 2026-10-30 (PASSED).
- [ ] Install `pkgs.smartmontools` (smartctl, smartd) to system package set.
- [ ] Long self-test: `sudo smartctl -t long -d sat /dev/sda` (leave attached for hours; check results after).
- [ ] Trend pending and reallocated counts across backup runs. If non-zero and climbing, replace the Seagate drive and re-seed the restic repo.
- [ ] If self-test reports uncorrectable errors, copy the restic repo to a new drive before the medium fails.
- [ ] Document trend results in state.md §12 (SMART history).

### Audit Fix Pass — Commit, Switch, and User-Only Follow-Ups (2026-09-30, Activated 2026-10-02)

✓ Committed as b0d38fc (2026-10-02): flake input pruning (NUR removal, nixos-hardware/impermanence follows per decisions.md #48), statix lint fixes, omo integration
✓ Switched 2026-10-02; system live
✓ ~/.omo bind-mount recovery post-switch: `systemctl restart home-manager-lowcache.service` placed symlinks correctly on mounted view (see mistakes.md 2026-10-02)
✓ Omo extension verification (2026-10-02): memd.js injected project-memory brief; rtk.js rewrote bash via `rtk hook claude`; gateway/noctalia MCP connected
✓ phone-agent MCP tested; `fetch failed` because phone offline (not config/secret issue, `PHONE_AGENT_TOKEN` read by name). Retest pending when phone reachable.
✓ CI dry-run analyzed: 1001 total derivations, 354 non-trivial
✓ GitHub key rotated and added to sops-nix (2026-10-03); live
✓ snip removed from home/pkgs.nix (2026-10-03); rtk consolidation complete (decisions.md #26 amendment 3)
✓ Executor (pkgs.llm-agents.executor) cut from home/pkgs.nix (2026-10-03); evaluated vs mcp-gateway and found unsuitable
✓ devenv plugin MCP disabled in Claude Code settings.json (2026-10-03) to resolve Lix 2.95.2 coredump cascade; nix-dev MCP provides equivalent coverage (see mistakes.md 2026-10-03)

**Stale todos closed:**
✓ "Fix statix Lint on flake.nix:177-178" — fixed in pass
✓ "Revoke `ghp_` token exposed in public git history" — rotated and in sops (2026-10-03)
✓ "snip Removal from home/pkgs.nix" — removed and confirmed intentional (2026-10-03)

**Outstanding:** Nixpkgs lock pin status (see separate todo) — verify whether playwright libmanette fix landed; expected rollback window ~2026-09-20 (now past, may be ready).

**User-only items (not automatable):**
- [ ] **Add LICENSE (user approved 2026-10-03):** MIT license appropriate for Nix configuration portfolio. Implementation ready.
- [ ] Give net-gate its own age key (currently holds host key)
- [ ] Remove `test_secret` from `host-secrets.yaml`
- [ ] Decide whether `.memory/` stays tracked in public repo

### rtk vs snip Consolidation — Drop Duplicate Bash-Rewrite Hook (2026-10-02 — USER DECISION PENDING)

### rtk vs snip Consolidation (2026-10-02 — COMPLETED)

**Status:** snip removed from home/pkgs.nix (2026-10-03). rtk consolidation complete; omo now uses rtk exclusively. Both Claude Code and omo running rtk-only bash-rewrite path.

**Outstanding:** Remove `snip hook` from Claude Code's `PreToolUse` in `~/.claude/settings.json` (low priority; rtk provides same coverage). User decision deferred.

### Reduce omo Token/System-Prompt Overhead — Fish Wrapper Implemented, Awaiting Switch (2026-10-02)

✓ Fish `omo` wrapper implemented in `home/common/fish.nix` (disables memory, comment-checker, lsp, todo-fanout-reminder via `--omo-senpi-*=true` flags)
✓ System prompt overhead cut ~8% (64,973 → 60,035 chars)
✓ Fixed flag bug: bare flags swallowed next word; now use `=true` syntax. Subcommands pass through bare.
✓ Committed in audit-fix-pass b0d38fc (2026-10-02)
✓ Switched 2026-10-02; post-switch verification completed: lean prompt active, nags absent
✓ Wrapper verified working in live omo sessions
- [ ] User decision: trim `<available_skills>` block (23,000 chars, ~38% of lean prompt)? No mechanism proposed yet.

### Compare omo vs Claude Code Token Baseline — Harness Options Presented (2026-10-02 — USER DECISION PENDING)

**A/B test completed (2026-10-02, both on `claude-opus-5`):**
- Fixed overhead ("Reply: ok", cold): Claude Code 37,127 tokens; omo lean 35,199 (wash)
- Lookup with known answer ×2: Claude Code ~27k cache-write per run; omo 3.5k/833 (warm cache mixed in). Cache-read variance (Claude 48k-87k, omo 70k-140k) driven by cache state, not tool.
- **Verdict:** Per-request cost is comparable. Earlier omo "burn" was memory component (now off) + nag hooks.

**Discoveries:**
- Claude Code 2.1.272 cannot run Opus 5.5 (needs >= 2.1.280); bare `--model claude-opus-5` is current pin
- omo quirks: bare model name fails; use `anthropic-subscription/claude-opus-5`. `--mode json` without `--no-session` also produces no output.

**Harness options given:**
1. Fixed-overhead probe only (~15 min): trivial "ok" ×5 per config
2. **Recommended:** Scripted `bench.sh`, three task tiers, fresh worktree per run, usage sum via `jq` over `~/.claude/projects/` transcripts, correctness check, comparison table
3. (Third option partially described; not recorded)

**Next steps:**
- [ ] User picks option (recommended: #2)
- [ ] Fix Claude Code model ID mismatch in test config (verify against 2.1.272)
- [ ] Fix omo JSON/session mode invocation (confirm flag order, `--no-session` behavior)
- [ ] If #2: build `bench.sh`, run, report baseline

### Brave Browser — Popups and Page Hangs (2026-10-02 — Diagnostics Pending)

**Symptom:** Version 153.1.95.101 experiencing unwanted popups/new-tab opens and page hangs requiring manual refresh. Both behaviors never seen before in this install.

**Diagnostic procedure:**
- [ ] Check Brave version; update to latest stable if behind
- [ ] Disable all extensions, restart, reproduce symptom
- [ ] If gone: re-enable one-by-one to identify culprit
- [ ] If persists: check `about://crashes` and DevTools console for errors
- [ ] Test in fresh profile (Settings → Profiles → Add) to isolate profile-specific state
- [ ] Monitor resources (top/htop) during hangs for CPU/memory spike
- [ ] If reproducible: capture console output and JavaScript errors

**Likely causes:** (1) Misbehaving extension, (2) Corrupted profile state, (3) Brave version regression. Isolating variables required to diagnose.
### Ollama Hardening — ProtectHome + BindPaths vs Relocate ~/.ollama Identity (2026-10-03 — USER DECISION PENDING)

**Context:** ollama runs as lowcache user with `ProtectHome=false`, making it reachable tailnet-wide via the tailscale VM DNAT. Two hardening options:

1. **ProtectHome + BindPaths approach:** Set `ProtectHome = true` in nixos/ollama.nix systemd service, then `BindPaths = [ "/home/lowcache/Storage/ollama" ]` to allow only the model cache. Reduces attack surface: home directory invisible to ollama.
2. **Relocate identity:** Move `~/.ollama` (identity/config) to `~/Storage/ollama` (persistent storage like krita-swap), symlink it back via `home.file`. Keeps `ProtectHome=false` but clusters ollama state in external storage.

**Trade-off:** Option 1 is cleaner isolation; option 2 is simpler (no systemd hardening, follows existing Storage symlink pattern). Option 1 breaks if models live in `~/.ollama` instead of `~/Storage/ollama` (needs verification).

**Recommendation:** Option 1 if models are in Storage; Option 2 if identity is tied to home.

- [ ] User decides: hardening (1) or relocation (2)?
- [ ] Implement the chosen option
- [ ] Verify ollama still functions and models load correctly

### Phone-Network-Routing User Unit — Orphaned, Wire or Delete (2026-10-03 — USER DECISION PENDING)

**Context:** `nixos/phone-agent/network-routing.nix` defines a systemd user unit but it has no `wantedBy`, `timer`, or explicit caller. The unit exists but is never started.

**Options:**
1. **Delete:** If network routing is handled elsewhere, remove the orphaned unit
2. **Wire:** If it should run automatically, add `wantedBy = [ "default.target" ]` or attach to an existing timer/service
3. **Document:** If it's intentionally manual-invoke-only, add a comment explaining the use case

- [ ] User clarifies intent
- [ ] Implement (delete/wire/document)

### ~/.config/phone-agent Ownership — tmpfiles Rule (2026-10-03 — Low Priority)

**Context:** `~/.config/phone-agent` is created by sops-nix with ownership `root:root` and mode `755`. Should be `0700` and owned by lowcache user (follows typical home config conventions).

**Fix:** Add tmpfiles.d rule: `d /home/lowcache/.config/phone-agent 0700 lowcache users -`

**Priority:** Low (current permissions are readable by group, which is acceptable for config; harmless but not ideal).

- [ ] Add tmpfiles rule to nixos/tmpfiles.nix or phone-agent module
- [ ] Test: verify ownership post-switch

### Lix Coredumps — devenv Plugin MCP Duplicate Server (2026-10-03 — REGRESSION)

### Lix Coredumps — devenv Plugin MCP Duplicate Server (2026-10-03 — FIXED)

**Symptom:** 56 Lix 2.95.2 coredumps in 3 days, all triggered by `nix-shell -p uv --run 'uvx mcp-nixos'` (devenv Claude Code plugin's MCP invocation).

**Root cause:** devenv plugin and nix-dev plugin both start mcp-nixos servers; duplication caused resource contention.

**Resolution (2026-10-03):** Disabled devenv plugin MCP in Claude Code settings.json; nix-dev MCP provides equivalent coverage. Implementation confirmed done. Monitoring for coredump cessation ongoing (1-week window from 2026-10-03).

### Tether Brief Size Limit — MAX_ARG_STRLEN (2026-10-03 — BLOCKER FOR LARGE BRIEFS)

**Context:** tether's `-f` flag (full project state) embeds the entire brief into a single argv string. With briefs >128 KiB, this hits kernel `MAX_ARG_STRLEN` limit (~131 KiB), causing "Argument list too long" error when invoking the agent via agy.

**Current workaround:** Use smaller `-f` scope or pass via stdin.

**Fix:** Refactor tether to pass large briefs via file descriptor or stdin instead of argv.

**Priority:** Low (only blocks very large memd/system briefs; typical project briefs fit).

- [ ] Refactor tether brief passing (file/stdin path)
- [ ] Test with >200 KiB brief (volnixos full state) to verify
### Submit vn1k/cursor Upstream Bug Reports (2026-10-12 — Pending User Approval)

### Submit vn1k/cursor Upstream Bug Reports (2026-10-12 — COMPLETED)

✓ Both bugs filed upstream (2026-10-12): https://github.com/noctalia-dev/community-plugins/issues/996
  - Bug 1: cursor scan ignores `XCURSOR_PATH` / `XDG_DATA_DIRS`, hardcodes paths
  - Bug 2: uncaught PermissionError in apply() gives raw traceback, no JSON error reply
- [ ] Once upstream fixes released, remove `~/.icons` theme symlinks from `home/default.nix` (currently needed as workaround)
### Claude Code tweakcc — Config Review (2026-10-13)

- [ ] Review the empty tweakcc config's default-on patches (see decisions.md #51) and decide which to keep or disable explicitly.
### Binfmt aarch64 Emulation — Added to Config, Not Switched (2026-10-16)

- Config: `boot.binfmt.emulatedSystems = [ "aarch64-linux" ]` in `nixos/modules/nix-settings.nix`. Purpose: build the Panhandler Pi image (aarch64) on the laptop; also makes Nix-on-Droid closures buildable here (see 03f3a02).
- Closure adds qemu-user 11.1.1 and qemu-aarch64-binfmt-P (+126 MiB). Gate and build pass.
- [ ] Run `make switch` to activate.
- [ ] After switch, update stale comments: `droid/README.md:56` and the `flake.nix:155` comment ("no aarch64 emulation on volnix").
### Travel Bubble — Regdomain and AP Verification (2026-10-19)

- [ ] Set the kernel regdomain via `boot.extraModprobeConfig` (cfg80211 `ieee80211_regdom`). For a no-reboot effect before AP start: `iw reg set <CC>`.
- ✓ AP bring-up on ch36 verified (2026-10-19): phone associated on 5 GHz; AP visible on 2.4 GHz to the Pi scanner. On-air check done with BT streaming. Blocker closed; no BT auto-reset (decisions.md #55).
- [ ] Verify remaining bubble forwarding: uplink reachable through the bubble, and all other bubble traffic dropped. DNS to 10.73.0.1 already seen working (2026-10-19).
- [ ] Re-apply the saved lock (decisions.md #53) once a cache serves cachyos-kernel 7.2.11.

### Kernel Cache Recovery — Commit, Activate, CI Verify (2026-10-28)

- [ ] Commit uncommitted changes: lantian substituter in `nixos/modules/nix-settings.nix` and CI NIX_CONFIG; `nix-cachyos-kernel` following release branch (decisions.md #54).
- [x] Activate: `make boot` and reboot done 2026-10-28; running 7.3.0-cachyos, NVIDIA 595.112.07 verified.
- [ ] Verify CI 'Assert the kernel is a cache hit' passes after push. ollama-cuda is in no cache and builds once in CI.
- [ ] Re-verify lantian-signed local store paths not covered by the independent build: `55-nixos-aslr-entropy.conf` (content checked, benign sysctl) and `setup-module-compression`.

Done: local kernel build step superseded by lantian cache restore (2026-10-28). Running kernel 7.2.9 provenance verified 2026-10-19.

### gd — Google Drive CLI: Verify on volnix (2026-10-19)

- [ ] `gd setup` (rclone OAuth) on volnix.
- [ ] `gd mount` (fuse path; store fusermount3 deliberately excluded so the setuid wrapper is used).
- [ ] Full-system eval: only built and tested standalone from a cloud session so far.
- [ ] Confirm session vars `GD_SYNC_LOCAL` (`~/Storage/Drive`) and `GD_BACKUP_DIR` (`~/Storage/gd-backup`), and persistence of `.config/rclone` and `.config/gd`.
### /persist Unlock — TPM2 + PIN Enrollment (2026-10-23)

Stick discarded; the passphrase slot was removed earlier by `08-kill-slot.sh`, so the recovery key is the only working unlock until enrollment.

- [ ] User (sudo): enroll TPM2 with PCR7 + PIN on LUKS UUID `d3307480-8eb3-4305-b5d6-d8d67c679022`.
- [ ] Wipe the stick keyslot.
- [ ] Take a fresh LUKS header backup.
- [ ] Delete `persist-luks-header-2026-10-04.img` (holds the stick slot; volume key unchanged).
- [ ] `make boot`, reboot, verify unlock by TPM2 + PIN.
- [ ] After verification, remove `nixos/modules/chordgate/` (dead code).
### Tailscale LocalAPI Bridge — Commit (2026-10-23)

- [ ] Commit the uncommitted `nixos/vms.nix` changes (CollectMode fix on `tailscale-vm-localapi@` and read-only guest relay). See state.md §19 and decisions.md #57.
### /persist + Storage LVM-Pool Migration (2026-10-30 — IN PROGRESS, PRE-REBOOT)

Plan: `docs/wikifixins/persist-storage-pool-migration.md`. Single LV, ext4 + LVM-linear under ONE LUKS. `/boot` and `/nix` stay on KIOXIA untouched. All destructive ops key off by-id, never sdX/nvmeX (letters float).

### Devices
- KEEP (system + persist): `nvme-KBG40ZNV512G_KIOXIA_Z0SPDF48Q9D2` (nvme0; BOOT/NIX/CRYPTPERSIST). Persist LUKS UUID `d3307480-8eb3-4305-b5d6-d8d67c679022`.
- WIPE and fold into pool: `nvme-WD_PC_SN5000S_SDEQNSJ-512G-1002_25210B804867` (nvme1; ext4 STORAGE at ~/Storage). SMART PASS (2% used, 100% spare, 0 media-integrity errors, 210 h).
- LIVE-USB TARGET (128 GB SD reader): `usb-Generic_STORAGE_DEVICE_000000000819-0:0`.
- BACKUP (2 TB Seagate, see state §12): VOLBAK restic repo. Use label VOLBAK or ID_FS_UUID; by-id alias varies by driver.

### Pre-wipe backup gate
- Pre-image is the vol.backup restic repo on VOLBAK (decisions.md #58). No separate rsync pre-image.
- [ ] Full `restic check --read-data` on VOLBAK: running 2026-10-30 via `~/Storage/tmp/verify-backup-full.sh` (~2.5-3 h at ~12 MB/s). PASS = wipe-ready.
- [ ] Restic repo password (sops `restic_password`) stored plaintext in Bitwarden. Capture before wipe.
- HARD GATE: no wipe of nvme1 or nvme0p3 until read-data check passes and the password is in Bitwarden.
- Gate 0d: do not retire or overwrite the backup until the new system is verified booting.

### Drive stability gate
- [ ] `sudo bash ~/Storage/tmp/seagate-fstest.sh` (1 GB write+read on VOLBAK). Pass = full 1 GB, reasonable MB/s, device stays attached, no kernel I/O errors. If it fails: drive faulty, STOP, select another backup target.
- Script targets `/mnt/backup`, which the user reports is not the automount point (2026-10-31). Correct the path before running.
- Open anomalies: sustained read ~7.7 MB/s; `dd count=3000` stopped at 90 MB with clean EOF (unexplained). Do not force UAS.

### Restore path (live USB)
- Boot option `copytoram`: boot SD, copy live system to RAM, eject SD, plug backup, restore. Solves the one-fast-port constraint.
- `nix-shell -p restic`; `RESTIC_REPOSITORY=/mnt/backup/restic restic restore latest --target /mnt/persist` (~122 GiB, ~3 h).

### Reboot and install
- [ ] Disable Secure Boot in ASUS firmware (disable, do not clear keys); re-enable after.
- [ ] Copy the runbook onto the 2 TB (or print) before rebooting. The runbook lives on the WD that gets wiped.
- [ ] Live-USB dd (user, sudo, after ISO verify and unmounting -part1): `sudo dd if=~/Storage/tmp/nixos-minimal-26.05.iso of=/dev/disk/by-id/usb-Generic_STORAGE_DEVICE_000000000819-0:0 bs=4M status=progress conv=fsync; sync`.

### Repo
- [ ] `make push`: 3 local commits unpushed (Netdata, wiki-drift hook, migration doc).

### Done
- ✓ ISO: NixOS 26.05.13164 minimal at `~/Storage/tmp/nixos-minimal-26.05.iso`, sha256 `028681c3...413960` matches official sidecar (2026-10-30).
- ✓ SMART on WD: PASS.
- ✓ SMART on Seagate: PASSED 2026-10-30.
- ✓ Secure Boot keys in Bitwarden.
- ✓ sops host key (`/persist/etc/ssh/ssh_host_ed25519_key`, age `age1eweg3j5...763mk`) backed up to Bitwarden (rbw), verified byte-for-byte (2026-10-30). `keys.txt` age `age1hd3e46h...` is NOT a sops recipient.
- ✓ Seagate idle-disconnect fixed at runtime (state §12).
- ✓ Backup = vol.backup restic repo; latest snapshot 7f678a5e (2026-10-30 21:06), structural check clean.

**Next action:** user reconnects the 2 TB and pins it awake; complete the `restic check --read-data` run; correct and run the stability test; dd the SD; copy the runbook to the 2 TB; reboot to the installer.
### Dev Tree Migration — ~/Code Consolidation (2026-11-02)

- [ ] Run `~/Storage/tmp/code-migrate/migrate.sh apply` with Claude closed, then `post`.
- [ ] Verify `~/Code/{lowcache,infernalbits,ORGs,stash,.pnpm-store}` layout after migration.
- [ ] Update `home/persist.nix` to persist only `~/Code` (drop `~/CodeRepo`, `~/Projects`, `~/unDevel`).
- [ ] User: delete `~/Storage/org-stash` backup when satisfied.
- [ ] User: prune/archive lowcache GitHub repos with no local clone via web UI.
### wiki-sync — First Live Drain Verification (2026-11-03)

Progress 2026-11-24: drain of 2026-11-12-phone-display and 2026-11-17-iphone-control ran (wiki ff555a2, deployed, 40-URL verify OK); ledger seeded both at current hashes (wiki 9965789); `wiki-sync status` empty. Dedup fix ff94b2b reaches /etc/profiles only on next home-manager activation (user gate). Full drain gated on Phase 3 hardware tests.

- [ ] Confirm the path unit fires on a new file in `docs/wikifixins` and the 90 s quiet window is honored.
- [ ] Confirm the three pending fixins (`2026-11-02-code-tree.md`, `persist-storage-pool-migration.md`, `2026-11-03-wiki-sync.md`) are processed into `wiki-sync/<ts>` commits.
- [ ] Confirm `make deploy` succeeds and wiki main fast-forwards with no push.
- [ ] Confirm already-seeded fixins (through 2026-10-28) are skipped by the ledger.

### Netdata MCP and Gateway Restart — Verify New Backends (2026-11-03)

- [ ] Restart gateway: `systemctl --user restart mcp-gateway`; confirm netdata and chrome-devtools connect (`gateway_list_servers`; tools_count 0 may be stale until tools are listed).
- [ ] Netdata MCP: obtain Netdata MCP API key and wire it for sensitive `execute_function` calls (systemd-journal, processes).
- [ ] Verify Netdata dashboard serves pages at :19999 after switch (see mistakes.md 2026-11-03 Netdata entry).
### 2nd Brain Activation — First Switch (2026-11-06)

- [ ] Remove hand-made symlinks in the vault's plugin folder (they point to the plugin checkout) before the first `make switch`; otherwise home-manager reports the files would be clobbered.
- [ ] First `make switch` to activate the 2nd Brain modules (`home/2nd-brain.nix`, `brain-check.timer`, Mod+B capture bind).
### Travel Bubble — Cold-Boot Start Verification (2026-11-11)

- [ ] Commit the `travel-bubble.nix` Restart=on-failure change (uncommitted in `.nix-config`).
- [ ] Cold-boot test: confirm `vol-bubble` comes up without manual start when enp3s0 leases before wlp4s0 is ready. Manual start after the failure succeeded, which confirms the race (2026-11-11).
### HDMI-A-1 / dGPU — Verify cardwire-drm-replay (2026-11-12)

- [ ] Confirm niri holds card1 with the monitor attached across AC→Hybrid without a manual trigger.
- [ ] After unplug and cardwire re-block, verify `/sys/bus/pci/devices/0000:01:00.0/power/runtime_status` reaches suspended.
- [ ] Identify the cause of the dGPU D0↔D3cold cycling (~22 s) seen before niri holds card1 (cardwire log).
- [ ] Next step after the above: scrcpy `--new-display` phone-as-display on HDMI-A-1.

### Shevery Phone Agent — adb TCP 5555 Re-establishment After Reboot (2026-11-12)

- [ ] Determine what re-establishes `adb tcpip 5555` after a phone reboot now that the Automate Shizuku persistence script is retired (Shevery built-in re-init is assumed, unconfirmed).
### Phone Desktop on HDMI-A-1 — Open Items (2026-11-12)

- [ ] Decide Noctalia per-monitor `layer = "top"` override for bar/datetime on HDMI-A-1 (proposed, unanswered).
- [ ] Assess HDMI scale 1.25 sharpness on HDMI-A-1.
- [ ] Capture evidence for phone fingerprint prompt flicker before diagnosing (no fprintd on laptop; issue observed on phone).
- [ ] Deferred: ATWM fork for the primary-display limit (clone at `~/Storage/tmp/atwm`); only if DeX + 4Zones proves insufficient.
### nodecode Upstream Bug Report (2026-11-13)

- [ ] File upstream issue for the llm-agents nodecode wrapper bugs (missing `nodecode-context` cell fetch; missing `--end-toplevel-options`). No issue filed yet as of 2026-11-14. Target: nodecode-ai/nodecode and llm-agents.nix.

### nodecode Fasl Fix — Activate and Verify (2026-11-13)

- [ ] `make switch` to activate the `pkgs/nodecode` build change that deletes `src/fasl` (fix verified with `nodecode trial` against a scratch home: old build score 0, new build score 1).
- [ ] Verify `nodecode-gateway.service` cells load with no "Read-only file system" error after activation.
### CI Green Verification — f1fe1c7 (2026-11-14)

- [ ] Confirm CI run 43619276991 on f1fe1c7 (manifest-drift fix; see mistakes.md 2026-11-14) is green. The background wait on 2026-11-14 18:34 UTC exited 1 with no result recorded. Check with `gh run view 43619276991`.
### Travel Bubble — Client Report Activation (2026-11-16)

- [ ] Run `make switch` to activate `vol-bubble-report.{service,timer}` (commit 3df1b3a).
- [ ] Verify the timer fires while `vol-bubble` is up and the Pi receives client JSON at `http://100.81.123.86:8080/api/bubble`.
### iphone-control — Live Phone Test (2026-11-17)

- [ ] Test native iOS 27+ route against the iPhone 18 Pro (USB/usbmuxd, `/var/lib/lockdown` pairing).
### noctalia-greeter — Post-Promotion Verification (2026-11-23)

Done (per inbox 2026-11-23): trial boot passed; promoted to default; tuigreet and specialisation removed; nixtastic volnixos profile updated (allnix-skills source, not reinstalled); wikifixin written.
Built 2026-11-24 (Phase 0): closure `/nix/store/bmy88iy90zh4m9vydwpdgg13ydmz2icl-nixos-system-volnix-26.11.20261111.d4f25a3`, not activated.

- [ ] Activate: `make boot` and reboot (user gate).
- [ ] Verify login-screen outputs match `output.layout`. Connector check (2026-11-24): the layout names eDP-1 (NVIDIA card, disconnected); the internal panel is eDP-2 under the iGPU. If the internal output is skipped, use `eDP-2:0,0; HDMI-A-1:1920,0`.
- [ ] Verify dGPU `runtime_status` returns to suspended after login with HDMI unplugged. If not, pin the card with a udev symlink (WLR_DRM_DEVICES cannot use by-path names).
- [ ] Update root CLAUDE.md to reflect the greeter change (not yet recorded as done).

### Devon-Systems Adoptions — Backlog (2026-11-23)

- [ ] Offsite restic copy: second `services.restic.backups` job with `rclone:` repo, `rcloneConfigFile` from sops, `Persistent` timer, `RandomizedDelaySec`, skip on battery (`ConditionACPower`) and metered NM connections. Decide B2 (default; needs bucket and key) vs existing `gdrive` remote (rclone cannot persist refreshed tokens to a read-only file). First upload over hotel Wi-Fi needs babysitting. Pattern: johto `nix/hosts/nixos/olivine/k3s.nix`.
- [ ] Stale-backup nag: user timer reading `/var/lib/vol-backup/last-success`, notify after N days (brain-check style). Current module only notifies on failure.
- [ ] Flake check for net-gate nftables ruleset, like johto `nix/check-monitoring.nix`. Unverified that `nft -c` works in the build sandbox; drop if not.
- [ ] Renovate lockFileMaintenance (johto `renovate.json`): nightly flake.lock PR, automerge after required checks. Needs user to install GitHub app and set required checks; CI cannot run `checks.anon-jail`.
- [ ] Deferred: auditd exec trail with `EXECVE`/`PROCTITLE` excluded (johto `nix/modules/default/services/audit.nix`); constant disk writes.

### Phase 0 Commits — Push Pending (2026-11-24 — USER AUTHORIZATION PENDING)

- [ ] Push `main` to origin. Branch is ahead 7 and not pushed; user authorizes the push. Includes 1beebdc (greeter promotion) and ff94b2b (wiki-sync ledger fix).
- Phase 0 gate passed: statix clean, nixfmt clean on touched files, config evaluates, toplevel builds. No switch or boot performed.

### nixtastic volnixos Profile — Skill Source Drift (2026-11-24)

- [ ] Update the allnix-skills `volnixos.md` source (not this repo): greetd/tuigreet is now noctalia-greeter; says no aarch64 binfmt, but binfmt is added to config (todo 2026-10-16) and not switched; stale ~/CodeRepo path.
### memd-sweep.service — Failing Every Run (2026-11-29)

- [ ] Diagnose `FAILED distill` on every run for .nix-config, tether, rubberbandbox, iReply. Journal gives no cause.

### tweakcc 2.1.317 — Patch Failure and Stale Vendored Data (2026-11-29)

- [ ] `Skip skill shell validation` patch fails (pattern not found) on claude-code 2.1.317. Soft failure.
- [ ] Remove stale header comment in `pkgs/claude-code-tweaked/package.nix` ("tweakcc stays 4.4.0 … data ends at 2.1.296"). Vendored prompt data is redundant with main's `prompts-2.1.317.json`.
- [ ] Re-pin tweakcc to a released version once upstream #1053 ships.

### Perf Audit Changes — Activate and Verify (2026-11-29)

- [ ] `make switch`, then confirm zswap is disabled and KSM is off (`/sys/module/zswap/parameters/enabled`, KSM `pages_sharing`).
- [ ] Deferred: drop `processor.max_cstate=1` only after a stability test.
- [ ] Optional: Netdata `update every` if its ~6.3% CPU / 463 MB footprint is a problem.

### CLAUDE_CODE_OAUTH_TOKEN File-Only — Activate and Verify (2026-12-09)

- [ ] Commit the uncommitted `nixos/modules/secrets.nix` change.
- [ ] `make switch` (fish shellInit changed; open shells keep the old export until restarted).
- [ ] If interactive claude asks to log in after the switch, run `/login` once.
- [ ] Verify rubberbandbox `cleanroom/claude_mount_run.sh` still reads `CLAUDE_CODE_OAUTH_TOKEN_FILE`.
### sops Post-Quantum Migration (2026-12-11 — Phase B Live 2026-12-12; Commit and Rotation Open)

- [ ] Commit the sops PQ changes: Phase A nix changes and Phase B re-encrypted `host-secrets.yaml` / `vm-secrets.yaml`.
- [ ] Verify net-gate decrypts at boot via `/etc/ssh/age-pq.key`. Offline decrypt passed; net-gate declares no sops secrets, so boot path is unexercised.
- [ ] Rotate long-lived secret values (X25519 ciphertext remains in public git history).

### scx-loader sched_ext Trial (2026-12-11 — IN PROGRESS)

- [ ] Trial `scxctl start -s scx_lavd -m auto`; back out with `scxctl stop` if unstable.
- [ ] Set `config.default_sched` once stable.

### sudo-rs — Activate and Verify (2026-12-11)

- [ ] Build verified 2026-12-11; switch and confirm the wheel password prompt.
- [ ] Confirm `sudo VAR=value cmd` passes the variable (SETENV grant).
### anon-net-gate Tor Bootstrap Stall at 5% (2026-12-12)

- [ ] Persisted net-gate journal shows Tor at "Bootstrapped 5%" as its last line on every boot, including the pre-change boot of 2026-12-09. Not caused by the sops PQ change.
- [ ] Run `make anon-arm` (L0–L4) end-to-end after the next switch to confirm the enforced path.
### xddxdd Candidates — Implemented Uncommitted, Not Switched (2026-12-12)

- [ ] Commit and switch the xddxdd batch (implemented by tether workers, reviewed by Claude; working notes `~/Storage/tmp/xddxdd/review-notes.md`). Contents: CUDA substituter cache.nixos-cuda.org (+key) on host and CI NIX_CONFIG; smartd -> systembus-notify; upower criticalPowerAction PowerOff; usbmuxd Restart=always/3s; `/` and `/nix` nosuid,nodev; `/boot` nosuid,nodev,noexec with assertion; su/su-l requireWheel; modprobe blacklist+install true for esp4 esp6 rxrpc rds rds_tcp (algif_aead skipped: NetworkManager); sysctl vm.mem_profiling=never, watermark_scale_factor 125, tcp_mtu_probing 1; adios udev rule for NVMe; crashDump 512M (nmi_watchdog=panic, softlockup_panic=1; kexec_load_disabled must stay 0; lockdown=none); nix-daemon OOMScoreAdjust 1000; git fsckObjects; fish_should_add_to_history secret filter; npm min-release-age 3 days via HM programs.npm (package=null) plus prefix ~/.local/share/npm-global; pnpm ~/.config/pnpm/config.yaml minimumReleaseAge 4320; Makefile `vulnix` target.
- Behavior change on switch: npm prefix previously pointed at the store nodejs path, so `npm i -g` could not install.
- [ ] Verify after switch.
- [ ] Owed: wikifixin for these changes, written only after commit/switch so wiki-sync does not document unswitched config.
- [ ] User: run sudo sed on /etc/asusd/asusd.ron (quiet->Power, balanced->BalancePower) for EPP; not done by tether.
- [ ] Blocked: remote builders (paid account and SSH key in sops).
- [ ] Gemini/agy review failed ("account not eligible for Antigravity"); needs browser re-verification.
- [ ] User picks the next candidate: build-time service-hardening checks, port audit, or disabling the NMI watchdog.

### cache-gate False Positive — Trivial src-Carrying Drvs (2026-12-12)

- [ ] stage-2-init.sh and HM fish-completions drvs carry src (in __json) and trip cache-gate though trivial. Fix candidate: exclude derivations whose builder is bash with no fetch inputs, or allowlist by name.
### Wimpy Adoptions: Commit, Test, Switch (2026-12-12)

- [ ] Commit adopted files: nixos/modules/captive-portal.nix, nixos-needsreboot + snippet in boot.nix, nixos/modules/devcoredump.nix, .github/workflows/freshener.yml, .github/freshener.sh.
- [ ] Test captive-portal dispatcher hook from the real NM dispatcher (root context); only user-context launch tested so far.
- [ ] Verify devcoredump-capture@ unit and /var/lib/devcoredump persistence after switch.
- [ ] Verify nixos-needsreboot output after switch.
- [ ] Verify freshener tracking-issue workflow on the repo's Actions (can_approve_pull_request_reviews false).

### tweakcc v4.5.0 Re-pin and Upstream Bumps (2026-12-12)

- [ ] tweakcc v4.5.0 is released: re-pin trigger for the `pkgs/tweakcc` main pin 0d87972ac (decisions.md #51). Before re-pinning, verify apply memory peak stays capped and claude-code-tweaked still builds on the target version.
- [ ] Behind upstream: iphone-control 0.2.7 to 0.5.1 (freshener branch candidate); claude-code 2.1.317 to 2.1.346 (prompt-data coverage must match or the build fails loudly, decisions.md #51); nodecode main c6418bc to 9daaa24.
### Travel Bubble — watchAp Fix Commit and Verify (2026-12-13)

- [ ] Commit the uncommitted `vol-bubble.service` change: `watchAp` loop as ExecStart (exit 1 when the profile is no longer `activated`, so Restart=on-failure fires) plus `ExecCondition` on enp3s0 carrier.
- [ ] `make switch`, then confirm the AP survives a NetworkManager restart while the cable is in (the 2026-12-12 switch restarted NM and dropped the AP).
- [ ] Confirm the AP does not rise without the cable (ExecCondition).
- [ ] Regression check (user report, 2026-12-13 session): the bubble may no longer yield to the Panhandler when it is connected over ethernet; the bubble should start only when the Panhandler is not connected over ethernet. Unconfirmed; diagnose the autoswitch behavior before or alongside the commit.

### volinit main Switch and Branch Cleanup (2026-12-13)

- [ ] Commit volinit input change (`flake.nix`/`flake.lock` ea38387) and `home/common/fish.nix` wrapper
- [ ] `make switch`; verify `volinit` panel runs and endpoint cd/handoff works from fish
- [ ] After switch, delete `origin/rewrite/go-cockpit` (no remaining references)
