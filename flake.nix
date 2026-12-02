{
  description = "djOverlay -- Nix packages not in nixpkgs (games, console tools, misc), best-effort";

  inputs = {
    nixpkgs.url = "github:NixOS/nixpkgs/nixos-26.05";
  };

  outputs = { self, nixpkgs }:
    let
      lib = nixpkgs.lib;

      # Everything packaged here is only built and tested on x86_64-linux.
      systems = [
        "x86_64-linux"
      ];

      # Every pkgs/<name>/package.nix becomes the package <name>.
      packagesFor = pkgs:
        lib.mapAttrs
          (name: _: pkgs.callPackage ./pkgs/${name}/package.nix { })
          (lib.filterAttrs (_: type: type == "directory") (builtins.readDir ./pkgs));
    in
    {
      # Add to your nixpkgs.overlays to get pkgs.opend2k etc. built against
      # your own nixpkgs.
      overlays.default = final: prev: packagesFor final;

      # `nix run github:<owner>/djOverlay#opend2k`, built against the
      # nixpkgs pinned in flake.lock. allowUnfree here only so the unfree
      # packages (e.g. openz's non-commercial assets) can be built at all
      # from this output -- asking for one by name is the opt-in. The
      # overlay still follows the user's own nixpkgs config.
      packages = lib.genAttrs systems (system:
        packagesFor (import nixpkgs {
          inherit system;
          config.allowUnfree = true;
        }));
    };
}
