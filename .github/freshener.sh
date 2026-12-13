#!/usr/bin/env bash
# Print a markdown bullet for each repo-local package (pkgs/) whose upstream has
# moved past its pin. iphone-control's new version also goes to $GITHUB_OUTPUT:
# nix-update bumps it mechanically. The others are coupled pins, bumped by hand.
# Needs gh (authenticated), curl, jq. Run from anywhere in the repo.
set -euo pipefail
cd "$(git rev-parse --show-toplevel)"
out=${GITHUB_OUTPUT:-/dev/null}

version_of() { sed -n 's/^  version = "\([0-9.]*\).*";/\1/p' "$1"; }
latest_tag() { gh api "repos/$1/releases/latest" --jq .tag_name; }

cur=$(version_of pkgs/iphone-control/package.nix)
new=$(latest_tag derrors/iphone-control)
new=${new#v}
if [[ $new != "$cur" ]]; then
  echo "- **iphone-control** $cur → [$new](https://github.com/derrors/iphone-control/releases/tag/v$new)"
  echo "iphone-control=$new" >>"$out"
fi

# Pinned past a release (x.y.z-unstable-…) until the next one lands.
cur=$(version_of pkgs/tweakcc/package.nix)
new=$(latest_tag Piebald-AI/tweakcc)
if [[ ${new#v} != "$cur" ]]; then
  echo "- **tweakcc** pinned after $cur, released [$new](https://github.com/Piebald-AI/tweakcc/releases/tag/$new): re-pin (\`src\` + \`pnpmDeps\` hashes; repro \`--apply\` under a memory cap first)"
fi

cur=$(find pkgs/claude-code-tweaked -name 'manifest-*.zst.json' -printf '%f\n' | sed 's/manifest-\(.*\)\.zst\.json/\1/')
new=$(curl -fsSL https://registry.npmjs.org/@anthropic-ai/claude-code/latest | jq -r .version)
if [[ $new != "$cur" ]]; then
  echo "- **claude-code** $cur → $new: vendor the manifest; tweakcc must carry prompt data for $new"
fi

cur=$(awk '/repo = "nodecode";/ { f = 1 } f && /rev = / { gsub(/.*rev = "|".*/, ""); print; exit }' pkgs/nodecode/package.nix)
new=$(gh api repos/nodecode-ai/nodecode/commits/HEAD --jq .sha)
if [[ $new != "$cur" ]]; then
  echo "- **nodecode** main moved: [${cur:0:7}…${new:0:7}](https://github.com/nodecode-ai/nodecode/compare/$cur...$new); \`cellsSrc.rev\` must match \`src/cells/bundle.json\`"
fi
