{
  description = "djOverlay -- additional and updated Nix packages (games, console tools, misc), best-effort";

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

      checkUpdatesFor = system:
        let
          pkgs = nixpkgs.legacyPackages.${system};
        in pkgs.writeShellApplication {
          name = "check-updates";
          runtimeInputs = [
            pkgs.coreutils
            pkgs.curl
            pkgs.gnugrep
            pkgs.jq
          ];
          text = ''
            set -- "''${1:-${self}}"
          '' + builtins.readFile ./scripts/check-updates.sh;
        };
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

      # `nix run .#check-updates`: compares upstream releases and branch tips
      # with the pins. Uses `nix` from PATH and defaults to this flake's source.
      apps = lib.genAttrs systems (system: {
        check-updates = {
          type = "app";
          program = lib.getExe (checkUpdatesFor system);
          meta.description = "Compare package pins with upstream releases and branch tips";
        };
      });

      checks = lib.genAttrs systems (system: {
        check-updates = checkUpdatesFor system;
      });
    };
}
