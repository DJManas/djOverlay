# Red Alert: Project X (RAPX) -- a standalone OpenRA mod: modern HD RTS in
# the style of Red Alert with its own art, sounds and music. Needs no
# original game files. Pilot version without releases yet, so this follows
# main.
#
# The repository is an OpenRA Mod SDK project: engine/ is OpenRA
# release-20250330 with RAPX's patches already applied (patches/ is only a
# record), OpenRA.Mods.RAPX/ the mod's C# code and mods/rapx/ the data
# (~2.4 GB). Built like nixpkgs' OpenRA engine (pkgs/games/openra/
# build-engine.nix): net6.0 retargeted to net8.0, native libraries from
# nixpkgs. Settings, logs and replays live in ~/.config/openra (shared
# with other OpenRA games, sorted per mod).
#
# Updating: `nix run .#update -- rapx --nightly`, then regenerate the
# NuGet lock (only changes when a .csproj does):
#   nix build .#rapx.fetch-deps && ./result pkgs/rapx/deps.json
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
  dotnet-sdk = dotnetCorePackages.sdk_8_0;
  modId = "rapx";
  modName = "Red Alert: Project X";
in
buildDotnetModule (finalAttrs: {
  pname = "rapx";
  version = "0-unstable-2026-12-21";

  src = fetchFromGitHub {
    owner = "heshamhabib";
    repo = "rapx";
    rev = "6382edaf05c260dee6adb0ccc0b5c02a5544f372";
    hash = "sha256-t8PULhTBgpra7mHRZMWwoXsuwLXYMZBEkOcTDgtfbYM=";
    # Art sources (Blender/Python) and the website are not needed to build
    # or play; drop them to keep the source closure smaller.
    postFetch = ''
      rm -rf "$out/artsrc" "$out/docs"
    '';
  };

  inherit dotnet-sdk;
  nugetDeps = ./deps.json;

  projectFile = [
    "engine/OpenRA.sln"
    "RedAlertProjectX.sln"
  ];

  # net6.0 is EOL and no longer in nixpkgs.
  postPatch = ''
    substituteInPlace engine/Directory.Build.props \
      --replace-fail ">net6.0<" ">net8.0<"

    # Upstream bug (since the weather detail setting): a plain Label with
    # TooltipContainer/TooltipText, which labels don't have (LabelWithTooltip
    # takes its text from code only), so opening Settings crashes ("Missing
    # field `TooltipContainer` on `LabelWidget`"). The dropdown below shows
    # the same tooltip: drop the label's two lines. Remove this once
    # upstream fixes it (the grep fails when the label has no tooltip).
    grep -A5 "Label@PX_WEATHER_DETAIL_LABEL:" mods/rapx/chrome/settings-display.yaml |
      grep -q "TooltipContainer:"
    sed -i '/Label@PX_WEATHER_DETAIL_LABEL:/,/DropDownButton@PX_WEATHER_DETAIL_DROPDOWN:/{/Tooltip\(Container\|Text\):/d}' \
      mods/rapx/chrome/settings-display.yaml
  '';

  useAppHost = false;
  dotnetFlags = [ "-p:Version=0.0.0.0" ];
  dotnetBuildFlags = [ "-p:TargetPlatform=unix-generic" ];
  dontDotnetFixup = true;

  # Both solutions write into engine/bin; parallel builds race on shared
  # output files (nixpkgs openra: MSB3021 "Access to the path ... is denied").
  enableParallelBuilding = false;

  # Not `dotnet publish`: like the SDK's launch-game.sh, run the build
  # output in engine/bin, where both solutions put their assemblies.
  installPhase = ''
    runHook preInstall

    lib="$out/lib/${finalAttrs.pname}"
    install -d "$lib/mods"

    cp -r engine/bin/. "$lib/"
    # The launchers prefer native apphosts, which cannot find the runtime;
    # without them they run `dotnet OpenRA.dll` from the wrapper's PATH.
    rm -f "$lib"/*.pdb "$lib"/OpenRA "$lib"/OpenRA.Server "$lib"/OpenRA.Utility

    # The engine's install_data minus the GeoIP database (optional, only
    # shows server flags) and the removed original-game mods.
    for file in VERSION AUTHORS COPYING "global mix database.dat"; do
      install -m644 "engine/$file" "$lib/"
    done
    cp -r engine/glsl "$lib/"
    cp -r engine/mods/common engine/mods/common-content "$lib/mods/"
    cp -r mods/${modId} "$lib/mods/"

    ln -sf ${lua51Packages.lua}/lib/liblua.so "$lib/lua51.so"
    ln -sf ${SDL2}/lib/libSDL2.so "$lib/SDL2.so"
    ln -sf ${openal}/lib/libopenal.so "$lib/soft_oal.so"
    ln -sf ${freetype}/lib/libfreetype.so "$lib/freetype6.so"

    # Launchers, desktop entry and link handler from the engine templates
    # (as the SDK's AppImage and the engine's install_linux_shortcuts do).
    # The mod's own version (kept as upstream: multiplayer needs the same
    # version on all sides) names the openra-<mod>-<version>:// link scheme.
    tag=$(awk '/^\tVersion:/ { print $2; exit }' "$lib/mods/${modId}/mod.yaml")
    [[ -n "$tag" ]]
    linux=engine/packaging/linux
    install -d "$out/libexec/${finalAttrs.pname}" "$out/share/applications" "$out/share/mime/packages"
    sed -e 's/{DEBUG}/--debug/' -e "s|{GAME_INSTALL_DIR}|$lib|" -e "s|{BIN_DIR}|$out/bin|" \
      -e 's/{MODID}/${modId}/g' -e "s/{TAG}/$tag/g" -e 's/{MODNAME}/${modName}/g' \
      "$linux/openra.in" > "$out/libexec/${finalAttrs.pname}/openra-${modId}"
    sed -e 's/{DEBUG}/--debug/' -e "s|{GAME_INSTALL_DIR}|$lib|" -e 's/{MODID}/${modId}/g' \
      "$linux/openra-server.in" > "$out/libexec/${finalAttrs.pname}/openra-${modId}-server"
    chmod 755 "$out/libexec/${finalAttrs.pname}"/*
    sed -e 's/{MODID}/${modId}/g' -e "s/{TAG}/$tag/g" -e 's/{MODNAME}/${modName}/g' \
      -e 's/^Name=OpenRA - /Name=/' \
      "$linux/openra.desktop.in" > "$out/share/applications/openra-${modId}.desktop"
    sed -e 's/{MODID}/${modId}/g' -e "s/{TAG}/$tag/g" \
      "$linux/openra-mimeinfo.xml.in" > "$out/share/mime/packages/openra-${modId}.xml"

    for size in 16x16 24x24 32x32 48x48 64x64 128x128 256x256 512x512 1024x1024; do
      install -Dm644 "packaging/artwork/icon_$size.png" \
        "$out/share/icons/hicolor/$size/apps/openra-${modId}.png"
    done

    for bin in openra-${modId} openra-${modId}-server; do
      makeWrapper "$out/libexec/${finalAttrs.pname}/$bin" "$out/bin/$bin" \
        --prefix PATH : ${lib.makeBinPath [ dotnet-sdk.runtime ]}
    done

    runHook postInstall
  '';

  meta = {
    description = "Red Alert: Project X, a standalone HD real-time strategy mod for OpenRA (no original game files needed)";
    homepage = "https://github.com/heshamhabib/rapx";
    # Mod code AGPL-3.0+, engine GPL-3.0+; models, textures and sounds
    # mostly CC BY / CC0, two CC BY-NC(-SA) (mods/rapx/CREDITS), so the
    # whole game must not be sold (unfree in nixpkgs terms).
    license = with lib.licenses; [
      agpl3Plus
      gpl3Plus
      cc-by-40
      cc0
      cc-by-nc-40
      cc-by-nc-sa-40
    ];
    platforms = [ "x86_64-linux" ];
    mainProgram = "openra-${modId}";
  };
})
