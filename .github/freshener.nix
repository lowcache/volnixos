# nix-update entry for freshener.yml: the repo's package overlay on the locked
# nixpkgs, evaluated from the working tree. `nix-update --flake` copies the flake
# to a store path it never materialises and fails on the cargoHash step.
# nix-update calls the file like nixpkgs' default.nix, hence the lambda.
_:
let
  lock = builtins.fromJSON (builtins.readFile ../flake.lock);
  nixpkgs = builtins.fetchTree lock.nodes.${lock.nodes.root.inputs.nixpkgs}.locked;
in
import nixpkgs { overlays = [ (import ../pkgs) ]; }
