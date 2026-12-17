# This flake's packages for tools that use `nix-build <repo> -A <package>`
# instead of the flake -- nix-update's NuGet step (`.#update -- rapx`,
# openra-playtest) runs `<package>.fetch-deps`, which writes deps.json next
# to package.nix. Evaluated from the working tree, not from a store copy as
# builtins.getFlake would, so that file is writable. Same nixpkgs (flake.lock)
# and same pkgs/<name>/package.nix discovery as flake.nix.
{
  system ? builtins.currentSystem,
}:

let
  lock = builtins.fromJSON (builtins.readFile ./flake.lock);
  nixpkgs = builtins.fetchTree lock.nodes.${lock.nodes.root.inputs.nixpkgs}.locked;
  pkgs = import nixpkgs {
    inherit system;
    config.allowUnfree = true;
  };
  inherit (pkgs) lib;
in
lib.mapAttrs (name: _: pkgs.callPackage (./pkgs + "/${name}/package.nix") { }) (
  lib.filterAttrs (_: type: type == "directory") (builtins.readDir ./pkgs)
)
