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

      updateFor = system:
        let
          pkgs = nixpkgs.legacyPackages.${system};
        in pkgs.writeShellApplication {
          name = "update";
          runtimeInputs = [
            pkgs.coreutils
            pkgs.nix-update
          ];
          # nix-update edits the flake in the working directory.
          #
          # --use-github-releases: the default atom feed has no prerelease
          # flag, so nix-update guesses from the tag name and takes e.g.
          # opend2k's v0.0.6-test1 as stable. The API marks prereleases.
          # --nightly: include prereleases (nix-update's --version=unstable).
          # --use-update-script: packages nix-update can't handle itself
          # (e.g. openz, two sources) carry a passthru.updateScript; others
          # take the normal path. --nightly/--version don't reach such scripts.
          #
          # The result is built, and if anything fails pkgs/<name> is put back
          # as it was, so a broken upstream commit never replaces a working
          # pin. --no-build keeps the new pin unbuilt (to fix the package).
          text = ''
            if [[ ! -f flake.nix || ! -d pkgs ]]; then
              echo "update: run this from the djOverlay repository root" >&2
              exit 1
            fi
            args=()
            nightly=false
            explicitVersion=false
            build=true
            package=""
            while [[ $# -gt 0 ]]; do
              case "$1" in
                --)
                  args+=("$@")
                  break
                  ;;
                --nightly)
                  nightly=true
                  args+=("--version=unstable")
                  ;;
                --version|--version=*)
                  explicitVersion=true
                  args+=("$1")
                  ;;
                --no-build) build=false ;;
                *)
                  if [[ -z "$package" && "$1" != -* && -f "pkgs/$1/package.nix" ]]; then
                    package="$1"
                  fi
                  args+=("$1")
                  ;;
              esac
              shift
            done
            if [[ "$nightly" == true && "$explicitVersion" == true ]]; then
              echo "update: use either --nightly or --version" >&2
              exit 2
            fi
            if [[ -z "$package" ]]; then
              echo "update: name a package from pkgs/" >&2
              exit 2
            fi

            # passthru.versionedSources: further sources of the package that
            # follow its version (e.g. trx-tombraider's release zip); their
            # hashes are updated too.
            sources=$(nix eval --raw ".#$package" --apply 'p: toString (p.versionedSources or [ ])')
            for source in $sources; do
              args=("--custom-dep=$source" "''${args[@]}")
            done

            # passthru.versionRegex: only take upstream tags matching it (e.g.
            # remc2 publishes several release lines). An explicit --version
            # isn't filtered.
            versionRegex=$(nix eval --raw ".#$package" --apply 'p: p.versionRegex or ""')
            if [[ -n "$versionRegex" && "$explicitVersion" == false ]]; then
              args=("--version-regex=$versionRegex" "''${args[@]}")
            fi

            updatePackage() {
              nix-update --flake --use-github-releases --use-update-script "''${args[@]}"
            }
            if [[ "$build" == false ]]; then
              updatePackage
              exit
            fi

            backup=$(mktemp -d)
            cp -a "pkgs/$package" "$backup/"
            # Also on Ctrl-C: anything but a successful build restores.
            restore() {
              rm -rf "pkgs/$package"
              cp -a "$backup/$package" "pkgs/$package"
              rm -rf "$backup"
              echo "update: $package failed, pkgs/$package is back as it was" >&2
              echo "update: to fix it, repeat with --no-build and run: nix build .#$package -L" >&2
            }
            trap restore EXIT
            trap 'exit 130' INT TERM

            updatePackage
            echo "update: building $package"
            nix build --no-link --print-build-logs ".#$package"

            trap - EXIT
            rm -rf "$backup"
            echo "update: $package builds"
          '';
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

        # `nix run .#update -- <package> [nix-update options]`: bumps the
        # version and recomputes all hashes (src, cargo/npm deps, ...) in
        # place. `--version=skip` keeps a version edited by hand and only
        # fixes the hashes. Run it from the repository root.
        update = {
          type = "app";
          program = lib.getExe (updateFor system);
          meta.description = "Bump a package and recompute its hashes (nix-update)";
        };
      });

      checks = lib.genAttrs systems (system: {
        check-updates = checkUpdatesFor system;
      });
    };
}
