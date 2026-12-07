# OpenRA playtest builds -- the open-source engine for Red Alert, Tiberian
# Dawn and Dune 2000. nixpkgs only has the last stable release (20250330)
# and an older bleed snapshot; upstream has published only playtests since.
#
# Based on nixpkgs' OpenRA engine builder (pkgs/by-name/op/openra/
# build-engine.nix). Everything user-facing is renamed with a -playtest
# suffix (openra-ra-playtest, openra-cnc-playtest, openra-d2k-playtest, menu
# entries, icons, link handlers) so it installs next to nixpkgs' `openra`.
# Settings and downloaded game content are shared with it, as with
# upstream's own playtest builds: ~/.config/openra, or the legacy ~/.openra
# when only that exists. Saves and replays are version-specific.
#
# Updating: bump the version and hash, then regenerate the NuGet lock:
#   nix build .#openra-playtest.fetch-deps && ./result pkgs/openra-playtest/deps.json
{
  lib,
  buildDotnetModule,
  dotnetCorePackages,
  fetchFromGitHub,
  SDL2,
  freetype,
  openal,
  lua51Packages,
}:

let
  dotnet-sdk = dotnetCorePackages.sdk_10_0;
  mods = [
    "cnc"
    "d2k"
    "ra"
  ];
in
buildDotnetModule (finalAttrs: {
  pname = "openra-playtest";
  version = "20261026";

  src = fetchFromGitHub {
    owner = "OpenRA";
    repo = "OpenRA";
    tag = "playtest-${finalAttrs.version}";
    hash = "sha256-ZEUsHmc98sXaiH+U4fUt4JbtlAVnIrjnZ1Q1Skj6k0U=";
  };

  inherit dotnet-sdk;
  nugetDeps = ./deps.json;

  useAppHost = false;

  # The version is written to the VERSION file and mod.yaml by `make version`.
  dotnetFlags = [ "-p:Version=0.0.0.0" ];

  dotnetBuildFlags = [ "-p:TargetPlatform=unix-generic" ];
  dotnetInstallFlags = [
    "-p:TargetPlatform=unix-generic"
    "-p:CopyGenericLauncher=True"
    "-p:CopyCncDll=True"
    "-p:CopyD2kDll=True"
    "-p:UseAppHost=False"
  ];

  dontDotnetFixup = true;

  # Parallel publishing races on shared output files (nixpkgs: MSB3021
  # "Access to the path ... is denied").
  enableParallelBuilding = false;

  preBuild = ''
    make VERSION=playtest-${finalAttrs.version} version
  '';

  postInstall = ''
    # install_data copies this GeoIP database if present and would otherwise
    # try to download it.
    touch IP2LOCATION-LITE-DB1.IPV6.BIN.ZIP

    (
      . ./packaging/functions.sh
      install_data . "$out/lib/openra-playtest" ${lib.concatStringsSep " " mods}
    )

    # The bundled native libraries are replaced by nixpkgs' (like upstream's
    # configure-system-libraries.sh does for distribution packages).
    ln -sf ${lua51Packages.lua}/lib/liblua.so "$out/lib/openra-playtest/lua51.so"
    ln -sf ${SDL2}/lib/libSDL2.so "$out/lib/openra-playtest/SDL2.so"
    ln -sf ${openal}/lib/libopenal.so "$out/lib/openra-playtest/soft_oal.so"
    ln -sf ${freetype}/lib/libfreetype.so "$out/lib/openra-playtest/freetype6.so"
  '';

  postFixup = ''
    (
      . ./packaging/functions.sh
      install_linux_shortcuts . "" "$out/lib/openra-playtest" "$out/libexec/openra-playtest" \
        "$out/share" "playtest-${finalAttrs.version}" ${lib.concatStringsSep " " mods}
    )

    for mod in ${lib.concatStringsSep " " mods}; do
      makeWrapper "$out/libexec/openra-playtest/openra-$mod" "$out/bin/openra-$mod-playtest" \
        --prefix PATH : ${lib.makeBinPath [ dotnet-sdk.runtime ]}
      makeWrapper "$out/libexec/openra-playtest/openra-$mod-server" "$out/bin/openra-$mod-server-playtest" \
        --prefix PATH : ${lib.makeBinPath [ dotnet-sdk.runtime ]}

      mv "$out/share/applications/openra-$mod.desktop" "$out/share/applications/openra-$mod-playtest.desktop"
      substituteInPlace "$out/share/applications/openra-$mod-playtest.desktop" \
        --replace-fail "Name=OpenRA - " "Name=OpenRA Playtest - " \
        --replace-fail "Icon=openra-$mod" "Icon=openra-$mod-playtest" \
        --replace-fail "Exec=openra-$mod %U" "Exec=openra-$mod-playtest %U"
      mv "$out/share/mime/packages/openra-$mod.xml" "$out/share/mime/packages/openra-$mod-playtest.xml"
      substituteInPlace "$out/share/mime/packages/openra-$mod-playtest.xml" \
        --replace-fail "name=\"openra-$mod\"" "name=\"openra-$mod-playtest\""
      for icon in "$out"/share/icons/hicolor/*/apps/openra-$mod.*; do
        mv "$icon" "''${icon%/*}/openra-$mod-playtest.''${icon##*.}"
      done
    done
  '';

  meta = {
    description = "Open-source engine for early Westwood strategy games, playtest builds (needs the original game data, which it can download)";
    homepage = "https://www.openra.net/";
    license = lib.licenses.gpl3Plus;
    platforms = [ "x86_64-linux" ];
    mainProgram = "openra-ra-playtest";
  };
})
