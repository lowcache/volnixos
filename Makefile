# Vol NixOS Makefile
# Unifies system rebuilds, MicroVM guest management, SOPS secrets, and maintenance tasks.

# --- Configuration & Environment Defaults ---
HOST           ?= volnix
REBUILD_TMPDIR ?= $(HOME)/Storage/tmp
# Rebuilds refuse to compile source locally (CI + caches build packages);
# host-specific config files still build. GATE=0 to allow source builds.
GATE           ?= 1
FLAKE_DIR      := /persist/home/lowcache/.nix-config

# --- Dotfiles Subtree Config ---
DOTS_PREFIX       ?= dots
DOTS_REMOTE       ?= dotfiles
DOTS_BRANCH       ?= main
DOTS_SPLIT_BRANCH ?= dots-history

# --- SOPS / Secret Management ---
# The secrets are split by TRUST BOUNDARY, and nixos/.sops.yaml encrypts the two
# files to different key sets: host-secrets.yaml to the admin user AND the host
# key; vm-secrets.yaml to the admin user AND net-gate's own key, so anything in
# it is readable by the guest. Editing the wrong file puts a secret behind the
# wrong keys.
#
# These paths MUST name files that already exist. `sops <path>` on a missing
# path CREATES it rather than failing, so a stale default here does not error —
# it silently writes a new encrypted file that nothing reads, and the rebuild
# then fails at activation hunting a secret that went somewhere else. That is
# exactly what the old default did: it still said nixos/secrets.yaml after the
# file was split into host- and vm-secrets, so every sops-edit was one keystroke
# from a decoy. The targets below assert existence for that reason.
SOPS_FILE         ?= nixos/host-secrets.yaml
SOPS_VM_FILE      ?= nixos/vm-secrets.yaml
# $(HOME), not ~ — a tilde inside a make variable only survives because the
# shell happens to expand it in a leading assignment; it breaks the moment the
# value is used anywhere else, such as the test -f guards below.
SOPS_AGE_KEY_FILE ?= $(HOME)/.config/sops/age/keys.txt

# --- Documentation site ---
# The wiki is its own repo now (~/Code/ORGs/cacheflow/lowcache/hugo.web/wiki.infernalcode), alongside the other
# sites. Its serve/build/deploy targets live in that repo's Makefile. The `docs`
# and `site` entries here were symlinks into it and have been removed, along
# with the duplicated mkdocs.yml and wrangler.toml.

# --- All Targets Declared PHONY ---
.PHONY: help cache-gate switch switch-detached build test dry-activate boot \
        droid-check droid-plan droid-switch \
        run-netgate run-tailscale gate-restart \
        anon-status anon-arm anon-disarm anon-selftest anon-run \
        anon-shell anon-box-rebuild \
        anon-logs anon-guest-logs \
        sops-edit sops-edit-vm sops-rekey sops-view sops-view-vm \
        backup backup-force backup-mount backup-umount \
        check fmt update update-nixpkgs trash tweakcc vulnix \
        git comm push \
        dots-log dots-split dots-remote dots-push dots-pull

.DEFAULT_GOAL := help

## :help: ..........: Display available targets and descriptions
help:
	@echo ""	
	@echo "Vol NixOS Helper Makefile"
	@echo "Usage- make [command]"
	@sed -n 's/^##//p' $(MAKEFILE_LIST) | column -t -s ':' -o '' -C color=yellow,right -C color=white,left -C color=white,left -C color=green

# ==============================================================================
# System Operations
# ==============================================================================
## System Operations
# nh builds as the user and elevates only for activation, so no leading sudo.
# Lists what the rebuild would build here and fails on any derivation with a
# src/srcs (a real compile, e.g. kernel, tweakcc). Units, pam.d, etc, wrappers
# have no src and pass. Eval is cached, so the dry-run costs well under a second.
cache-gate:
	@[ "$(GATE)" = 0 ] && exit 0; \
	drvs=$$(nix build --dry-run .#nixosConfigurations.$(HOST).config.system.build.toplevel 2>&1 \
	  | awk '/will be built/{b=1;next} /will be fetched/{b=0} b{print $$1}'); \
	[ -z "$$drvs" ] && exit 0; \
	src=$$(nix derivation show $$drvs | jq -r 'to_entries[] | select(.value.env.src or .value.env.srcs or ((.value.env.__json // "{}") | fromjson | (.src or .srcs))) | .key'); \
	[ -z "$$src" ] && exit 0; \
	echo "++ These would compile from source here (not in any cache yet):"; \
	echo "$$src" | sed -E 's#^/nix/store/[a-z0-9]+-#   #'; \
	echo "++ Push and wait for CI ('make ci'), or rerun with GATE=0 to build locally."; \
	exit 1

## :switch: ..........: Rebuild and switch system live (Default HOST- volnix)
switch: cache-gate
	TMPDIR=$(REBUILD_TMPDIR) nh os switch . -H $(HOST)

## :switch-detached: ..........: Switch as a detached system unit (survives session manager/greetd teardowns)
switch-detached: cache-gate
	sudo systemd-run --collect --unit=nixos-switch \
		--setenv=TMPDIR=$(REBUILD_TMPDIR) \
		--setenv=SUDO_UID=$$(id -u) \
		--setenv=PATH=/run/current-system/sw/bin:/run/wrappers/bin \
		nixos-rebuild switch --flake $(FLAKE_DIR)/#$(HOST)
	@echo ""
	@echo "++ Switch running detached as system unit 'nixos-switch'."
	@echo "++ Follow:  journalctl -u nixos-switch -f"
	@echo "++ Status:  systemctl status nixos-switch"

## :build: ..........: Build system configuration without switching
build: cache-gate
	TMPDIR=$(REBUILD_TMPDIR) nh os build . -H $(HOST)

## :test: ..........: Temporarily switch to configuration (no boot entry)
test: cache-gate
	TMPDIR=$(REBUILD_TMPDIR) nh os test . -H $(HOST)

## :dry-activate: ..........: See what service transitions will happen
# nh has no dry-activate equivalent.
dry-activate:
	sudo TMPDIR=$(REBUILD_TMPDIR) nixos-rebuild dry-activate --flake .#$(HOST)

## :boot: ..........: Stage the rebuild for the next boot
boot: cache-gate
	TMPDIR=$(REBUILD_TMPDIR) nh os boot . -H $(HOST)

# ==============================================================================
# Nix-on-Droid (aarch64 phone target)
# ==============================================================================
# The phone builds and switches itself — volnix has no aarch64 emulation, so
# these laptop-side targets are evaluation gates only. `droid-switch` is what
# you run ON the phone, from a clone of this repo.
#
# `--impure` is required: nix-on-droid's own CLI passes it too, because the
# bootstrap proot binary is referenced via `builtins.storePath`.

# NOTE: the '#' must be escaped — in a Make variable assignment an unescaped
# '#' starts a comment and would silently truncate this to '.'.
DROID_ATTR := .\#nixOnDroidConfigurations.default
## Nix-On-Droid
## :droid-check: ..........: Evaluate the phone's Home Manager layer from the laptop (no build)
droid-check:
	@echo "==Evaluating $(DROID_ATTR) home-manager layer (aarch64-linux)=="
	nix eval --impure --raw \
		'$(DROID_ATTR).config.home-manager.config.home.activationPackage.drvPath'
	@echo ""
	@echo "++ Evaluates clean. The system layer's uid/gid probe is import-from-"
	@echo "++ derivation and can only run on the device."

## :droid-plan: ..........: List what the phone would fetch vs. compile (dry-run, laptop-side)
droid-plan:
	nix build --impure --dry-run \
		'$(DROID_ATTR).config.home-manager.config.home.activationPackage'

## :droid-switch: ..........: Build+activate on the PHONE (run this inside Nix-on-Droid)
droid-switch:
	nix-on-droid switch --flake .

# ==============================================================================
# MicroVM Guest Operations
# ==============================================================================
## MicroVM
## :run-netgate: ..........: Start the Tor net-gate MicroVM runner
run-netgate:
	nix run .#net-gate

## :run-tailscale: ..........: Start the Tailscale-vm MicroVM runner
run-tailscale:
	nix run .#tailscale-vm

## :gate-restart: ..........: Restart the net-gate VM (REQUIRED after guest config changes)
# microvm@.service carries X-RestartIfChanged=false, so `make switch` updates
# /var/lib/microvms/net-gate/current but leaves the OLD guest running. A change
# to the guest half of nixos/vms.nix — torrc, the nat REDIRECT rules, anything
# under microvm.vms.net-gate.config — does not take effect until this runs, and
# nothing warns you. Verifying against a guest that never picked up the change
# has already cost one debugging session.
gate-restart:
	sudo systemctl restart microvm@net-gate.service
	@echo "++ net-gate restarted. Anonymous mode is disarmed (anon-routing is"
	@echo "++ partOf the VM). Re-arm with: make anon-arm"

# ==============================================================================
# Anonymous Mode (net-gate Tor VM + uid jail)
# ==============================================================================
# Handles on nixos/modules/anonymous-mode.nix. The invariant that module enforces
# is: an anonymous workload either traverses the net-gate Tor VM in a
# VERIFIED-ready state, or it has no network connectivity at all.
#
# Arming is therefore not "turn it on" — it is "prove the path, then release the
# workload". `anon-arm` fails rather than arming when the proof fails.
ANON_STAMP         := /run/anon-mode/ready
# Mirrors vol.anon-mode.routingTable; change both together.
ANON_TABLE         := 100
ANON_GUEST_JOURNAL := /persist/var/log/net-gate-journal
# Mirrors the bridge name in nixos/vms.nix.
ANON_BRIDGE        := br-anon

## Anonymous Mode
## :anon-status: ..........: Show jail, readiness, and path state (no sudo, no side effects)
anon-status:
	@echo ""
	@echo "== units =="
	@for u in anon-jail anon-routing anon-check anon-reap anonymous.target \
	          anon-watch.timer microvm@net-gate; do \
	  printf '   %-22s %s\n' "$$u" "$$(systemctl is-active $$u 2>&1)"; \
	done
	@echo ""
	@echo "== readiness (only L4 writes this; anon-exec refuses without it) =="
	@if [ -e $(ANON_STAMP) ]; then sed 's/^/   /' $(ANON_STAMP); \
	 else echo "   DISARMED - no $(ANON_STAMP)"; fi
	@echo ""
	@echo "== jail (uidrange rule must exist, table must have a default) =="
	@ip rule list | grep uidrange | sed 's/^/   /' \
	  || echo "   *** NO uidrange rule - the jail is NOT installed ***"
	@ip route show table $(ANON_TABLE) | sed 's/^/   /'
	@echo ""
	@echo "== reverse-path filter (strict silently kills the enforced path) =="
	@fw=$$(grep -oP 'ExecStart=@?\K\S+' /etc/systemd/system/firewall.service 2>/dev/null | head -1); \
	 mode=$$(grep -oE 'rpfilter --validmark( --loose)?' "$$fw" 2>/dev/null | head -1); \
	 case "$$mode" in \
	   *--loose) echo "   loose - correct for this asymmetric path" ;; \
	   "")       echo "   (could not read $$fw)" ;; \
	   *)        echo "   *** STRICT - return traffic on the tap will be DROPPED ***" ;; \
	 esac
	@echo ""
	@echo "== workstation (anon-box) =="
	@printf '   %-22s %s\n' "microvm@anon-box" "$$(systemctl is-active microvm@anon-box 2>&1)"
	@if ip link show $(ANON_BRIDGE) >/dev/null 2>&1; then \
	   echo "   bridge $(ANON_BRIDGE): up, members: $$(ls /sys/class/net/$(ANON_BRIDGE)/brif 2>/dev/null | tr '\n' ' ')"; \
	   addr=$$(ip -br addr show $(ANON_BRIDGE) 2>/dev/null | awk '{print $$3}'); \
	   if [ -n "$$addr" ]; then echo "   *** host HAS an address on $(ANON_BRIDGE) ($$addr) - it should hold none ***"; \
	   else echo "   host holds no address on $(ANON_BRIDGE) - correct"; fi; \
	 else echo "   bridge $(ANON_BRIDGE) absent"; fi
	@echo ""

## :anon-arm: ..........: Arm anonymous mode (runs the L0-L4 ladder; fails if unproven)
anon-arm:
	@echo "== arming: the readiness ladder runs now =="
	@echo "++ systemctl start blocks with NO OUTPUT until the ladder finishes."
	@echo "++ Seconds when tor is warm; minutes on a cold bootstrap. Not a hang."
	@echo "++ Watch it live in another pane:  journalctl -fu anon-check"
	@sudo systemctl start anonymous.target || { \
	  echo ""; \
	  echo "-- ARM FAILED. The jail re-sealed itself; you are not exposed."; \
	  echo "-- Ladder output:"; \
	  journalctl -u anon-check -n 25 --no-pager | sed 's/^/   /'; \
	  exit 1; }
	@echo ""
	@sed 's/^/++ verified: /' $(ANON_STAMP)
	@echo "++ Prove the negative paths too:  make anon-selftest"

## :anon-disarm: ..........: Disarm (re-seal the jail and reap running workloads)
anon-disarm:
	sudo systemctl stop anonymous.target
	@echo "++ Re-sealed. anon.slice reaped; the uid keeps its blackhole default."

## :anon-selftest: ..........: Prove the NEGATIVE paths (leak tests; needs an armed target)
# The half a working exit IP cannot establish. "It has a Tor IP" says nothing
# about whether it could ALSO have left another way, so this asserts the
# loopback resolver is unreachable, IPv6 is refused, binding the WAN device is
# blackholed, and withdrawing the gateway leaves no clearnet fallback.
anon-selftest:
	sudo anon-selftest

## :anon-shell: ..........: Enter the anon-box workstation VM (verifies L5 first)
# The stronger of the two handles. anon-run is the host uid jail — same kernel,
# instant, weaker. This is a separate machine reached over vsock, and it refuses
# to open if the workstation's own path is not provably Tor'd.
anon-shell:
	anon-shell

## :anon-box-rebuild: ..........: Rebuild the workstation closure and restart it (after adding a tool)
# The guest's toolset is declared in nixos/vms.nix under microvm.vms.anon-box.
#
# Unlike net-gate, anon-box DOES restart on a plain `make switch`: declaring unit
# dependencies on it in anonymous-mode.nix re-emits restartIfChanged, which
# overrides the microvm@ template's X-RestartIfChanged=false. That is the right
# behaviour for an ephemeral guest with no state to lose. This target exists to
# make the intent explicit and to force a fresh VM even when the closure did not
# change — a restart is also how you discard whatever a session left in tmpfs.
anon-box-rebuild:
	@$(MAKE) --no-print-directory switch
	sudo systemctl restart microvm@anon-box.service
	@echo "++ workstation restarted on the new closure. Enter it with: make anon-shell"

## :anon-run: ..........: Run a command as the jailed workload, e.g. CMD="curl -s example.com"
anon-run:
	@test -n "$(CMD)" || { \
	  echo 'Usage- make anon-run CMD="curl https://check.torproject.org/api/ip"'; \
	  exit 64; }
	anon-run $(CMD)

## :anon-logs: ..........: Host-side ladder and jail journal
anon-logs:
	journalctl -u anon-check -u anon-jail -u anon-routing -u anon-watch \
		-b --no-pager -n $(or $(N),80)

## :anon-guest-logs: ..........: net-gate guest tor journal (bootstrap, circuits, rejections)
anon-guest-logs:
	sudo journalctl -D $(ANON_GUEST_JOURNAL) -u tor --no-pager -n $(or $(N),80)

# ==============================================================================
# Secrets Management (SOPS / Age)
# ==============================================================================
## Secret Management
## :sops-edit: ..........: Decrypt and edit host secrets (nixos/host-secrets.yaml)
sops-edit:
	@test -f "$(SOPS_FILE)" || { echo "no such secrets file: $(SOPS_FILE)"; \
	  echo "(sops would CREATE it — refusing, check the path)"; exit 1; }
	SOPS_AGE_KEY_FILE=$(SOPS_AGE_KEY_FILE) sops $(SOPS_FILE)

## :sops-edit-vm: ..........: Decrypt and edit VM secrets (admin user + net-gate key)
sops-edit-vm:
	@test -f "$(SOPS_VM_FILE)" || { echo "no such secrets file: $(SOPS_VM_FILE)"; \
	  echo "(sops would CREATE it — refusing, check the path)"; exit 1; }
	SOPS_AGE_KEY_FILE=$(SOPS_AGE_KEY_FILE) sops $(SOPS_VM_FILE)

## :sops-rekey: ..........: Re-encrypt BOTH files against the keys in .sops.yaml
sops-rekey:
	@for f in $(SOPS_FILE) $(SOPS_VM_FILE); do \
	  test -f "$$f" || { echo "missing: $$f"; exit 1; }; \
	  echo "== rekeying $$f"; \
	  SOPS_AGE_KEY_FILE=$(SOPS_AGE_KEY_FILE) sops --config nixos/.sops.yaml updatekeys "$$f" || exit 1; \
	done

## :sops-view: ..........: Print decrypted host secrets without an editor
sops-view:
	@test -f "$(SOPS_FILE)" || { echo "no such secrets file: $(SOPS_FILE)"; exit 1; }
	SOPS_AGE_KEY_FILE=$(SOPS_AGE_KEY_FILE) sops -d $(SOPS_FILE)

## :sops-view-vm: ..........: Print decrypted VM secrets without an editor
sops-view-vm:
	@test -f "$(SOPS_VM_FILE)" || { echo "no such secrets file: $(SOPS_VM_FILE)"; exit 1; }
	SOPS_AGE_KEY_FILE=$(SOPS_AGE_KEY_FILE) sops -d $(SOPS_VM_FILE)

# ==============================================================================
# External-Drive Backup
# ==============================================================================
# Same systemd unit udev starts on plug-in, so a manual run and an automatic one
# are the same code path — there is no second implementation to drift.
## Backup
## :backup: ..........: Run the external-drive backup now (obeys the 12h cooldown)
backup:
	@test -e /dev/disk/by-label/VOLBAK || { \
	  echo "++ VOLBAK not found - is the drive plugged in?"; exit 1; }
	@sudo systemctl start --wait vol-backup.service; rc=$$?; \
	journalctl -u vol-backup.service -n 25 --no-pager -o cat; \
	exit $$rc

## :backup-force: ..........: Run it now even if a backup succeeded within the cooldown
backup-force:
	sudo rm -f /var/lib/vol-backup/last-success
	@$(MAKE) --no-print-directory backup

## :backup-mount: ..........: Mount the repo for manual restic work (restore, snapshots)
backup-mount:
	sudo systemctl start mnt-backup.mount
	@echo "++ /mnt/backup mounted. Try: restic-volnix snapshots"
	@echo "++ Browse a snapshot: mkdir -p /tmp/r && restic-volnix mount /tmp/r"

## :backup-umount: ..........: Unmount and power down the drive
backup-umount:
	-sudo systemctl stop mnt-backup.mount mnt-models.mount
	@sync; echo "++ Drive unmounted; safe to remove."

# ==============================================================================
# Flake & Code Maintenance
# ==============================================================================
## Flake & Code Maintenance
## :check: ..........: Check flake lock and schema validity
check:
	nix flake check
	@echo "==Dead Code & Antipattern Checks=="
	@echo "==Running Deadnix=="
	@deadnix --fail .
	@echo "==Running Statix Check=="
	@statix check .

## :fmt: ..........: Auto-format all Nix expressions
fmt:
	nix fmt
	@echo "==Statix Fix=="
	@statix fix .

## :update: ..........: Update all flake inputs
update:
	nix flake update

## :update-nixpkgs: ..........: Update only the nixpkgs input
update-nixpkgs:
	nix flake update nixpkgs

## :trash: ..........: Delete generations older than 7 days (keeping 3) and clean store
# Mirrors programs.nh.clean.extraArgs in nixos/modules/nix-settings.nix; change both together.
trash:
	nh clean all --keep-since 7d --keep 3

## :vulnix: ..........: Scan the nixpkgs closure for known vulnerabilities
vulnix:
	nix run nixpkgs#vulnix -- --system

## :tweakcc: ..........: Edit Claude Code's tweakcc config (applied by the next build)
# The UI patches a scratch copy of the unpatched binary; the installed one comes from the build.
tweakcc:
	@raw=$(REBUILD_TMPDIR)/tweakcc-claude; \
	src=$$(nix build --no-link --print-out-paths .#nixosConfigurations.volnix.pkgs.claude-code.src) || exit 1; \
	zstd -dqf "$$src" -o "$$raw" && chmod u+w "$$raw" || exit 1; \
	TWEAKCC_CONFIG_DIR=$(CURDIR)/pkgs/claude-code-tweaked/tweakcc TWEAKCC_CC_INSTALLATION_PATH="$$raw" \
	  nix run .#tweakcc; \
	rm -f "$$raw" pkgs/claude-code-tweaked/tweakcc/native-binary.backup; \
	echo "++ Track edited prompts with: git add -f pkgs/claude-code-tweaked/tweakcc/system-prompts/<name>.md"

# ==============================================================================
# Git Operations
# ==============================================================================
## Git Ops
## :git: ..........: Automated procedure to commit changes and sync with remote
git:
	@run() { $(MAKE) --no-print-directory push && $(MAKE) --no-print-directory comm && $(MAKE) --no-print-directory push; }; \
	if ssh-add -l >/dev/null 2>&1; then \
		run; \
	else \
		eval "$$(ssh-agent -s)" >/dev/null 2>&1; \
		trap 'kill "$$SSH_AGENT_PID" 2>/dev/null' EXIT; \
		echo "++ Starting ssh-agent (passphrase required once)..."; \
		ssh-add ~/.ssh/id_ed25519 || exit 1; \
		run; \
	fi && echo "++ Git Repo Updated."
# Hand the run off to the background poller instead of blocking here.
# `gh run watch` held the terminal for the whole build to print a spinner;
# ci-poll writes the same progress into the starship prompt (see
# home/scripts.nix and dots/starship/starship.toml) and returns now. `make
# ci` below is still the way to sit and watch a run in the foreground.
#
# Follow the sha the push actually delivered, not HEAD. Bare `ci-poll`
# defaults to `git rev-parse HEAD` (home/scripts.nix), and HEAD drifts away
# from what GitHub has: memd lands a "sweep distill" commit after this
# target returns, and the second `push` above is a no-op when `comm` had
# nothing to commit. Watching a sha that was never pushed means `gh run list
# --commit` finds nothing, so the prompt shows " queued" for CI_POLL_APPEAR
# seconds and then clears -- indistinguishable from a real queue. The
# upstream ref is updated by the push itself, so it is what GitHub has.
	@sha=$$(git rev-parse '@{upstream}' 2>/dev/null || git rev-parse HEAD); \
	command -v ci-poll >/dev/null 2>&1 && ci-poll "$$sha" || \
	  echo "++ ci-poll not on PATH yet (needs a switch); 'make ci' watches in the foreground."

## :ci: ..........: Watch the CI run for HEAD in the foreground (blocks; 'make git' polls instead)
ci:
	@command -v gh >/dev/null 2>&1 || { echo "++ gh not on PATH; skipping CI watch."; exit 0; }; \
	sha=$$(git rev-parse HEAD); short=$$(git rev-parse --short HEAD); \
	printf "++ Locating CI run for %s" "$$short"; \
	id=""; \
	for i in $$(seq 1 20); do \
		id=$$(gh run list --commit "$$sha" --limit 1 --json databaseId --jq '.[0].databaseId' 2>/dev/null); \
		[ -n "$$id" ] && break; \
		printf "."; sleep 3; \
	done; \
	echo ""; \
	if [ -z "$$id" ]; then \
		echo "++ No run for $$short - docs-only pushes match paths-ignore (**.md, docs/, assets/, LICENSE)."; \
		exit 0; \
	fi; \
	gh run view "$$id" --json url --jq '"++ " + .url'; \
	st=$$(gh run view "$$id" --json status --jq '.status'); \
	if [ "$$st" = "completed" ]; then \
		gh run view "$$id" --json conclusion --jq '"++ already finished: " + .conclusion'; \
		[ "$$(gh run view "$$id" --json conclusion --jq '.conclusion')" = "success" ] || exit 1; \
		exit 0; \
	fi; \
	echo "++ Ctrl-C detaches; the build keeps running on the runner."; \
	echo "++ cachix:volnixos upload is cachix-action's post step, so it finishes last."; \
	gh run watch "$$id" --compact --exit-status

## :comm: ..........: Scan repo, stage changes, and prompt for commit message
comm:
	@echo "++ Scanning Repo..."; \
	git add .; \
	echo "++ Staging Commit..."; \
	if read -p "++ Enter Commit Message: " cm && [ -n "$$cm" ]; then \
		echo ""; \
		git commit -m "$$cm" || true; \
	else \
		echo "++ ERROR: Commit Message Invalid."; \
		echo "++ Aborting..."; \
		exit 1; \
	fi

## :push: ..........: Push local commits to remote using ssh-agent
push:
	@echo "++ Pushing to Remote..."; \
	if ssh-add -l >/dev/null 2>&1; then \
		git push; \
	else \
		echo "++ No usable ssh-agent found; starting one (passphrase required)..."; \
		eval "$$(ssh-agent -s)" >/dev/null 2>&1; \
		ssh-add ~/.ssh/id_ed25519 && git push; rc=$$?; \
		kill "$$SSH_AGENT_PID" 2>/dev/null; \
		exit $$rc; \
	fi

# ==============================================================================
# Dotfiles Subtree Operations
# ==============================================================================
## Dotfiles
## :dots-log: ..........: Show git log scoped to dots/ prefix
dots-log:
	git log --oneline -- $(DOTS_PREFIX)

## :dots-split: ..........: Regenerate the projection branch of dots/
dots-split:
	@echo "Regenerating '$(DOTS_SPLIT_BRANCH)' projection of $(DOTS_PREFIX)/ ..."
	-@git branch -D $(DOTS_SPLIT_BRANCH) >/dev/null 2>&1 || true
	git subtree split --prefix=$(DOTS_PREFIX) -b $(DOTS_SPLIT_BRANCH)

## :dots-remote: ..........: Add standalone dotfiles remote (Usage- make dots-remote URL=<url>)
dots-remote:
	@test -n "$(URL)" || { echo "Usage: make dots-remote URL=<git-url>"; exit 1; }
	git remote add $(DOTS_REMOTE) "$(URL)"
	@echo "Added remote '$(DOTS_REMOTE)' -> $(URL)"

## :dots-push: ..........: Publish dots/ history to remote
dots-push:
	git subtree push --prefix=$(DOTS_PREFIX) $(DOTS_REMOTE) $(DOTS_BRANCH)

## :dots-pull: ..........: Merge changes from remote back into dots/
dots-pull:
	git subtree pull --prefix=$(DOTS_PREFIX) $(DOTS_REMOTE) $(DOTS_BRANCH)

# ==============================================================================
# Documentation Wiki
# ==============================================================================
# Moved out. The wiki is a standalone repo at ~/Code/ORGs/cacheflow/lowcache/hugo.web/wiki.infernalcode with its own
# Makefile:
#   make -C ~/Code/ORGs/cacheflow/lowcache/hugo.web/wiki.infernalcode serve       # live preview
#   make -C ~/Code/ORGs/cacheflow/lowcache/hugo.web/wiki.infernalcode build       # strict build to ./site
#   make -C ~/Code/ORGs/cacheflow/lowcache/hugo.web/wiki.infernalcode deploy      # publish to Cloudflare
