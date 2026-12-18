# KarelMazanek/UFO-Alien-Atak-OpenSource -- UFO Alien Atak, Czech
# UFO-defense strategy game (C++17/SDL2 port of the original HTML game),
# with the UAA Mapeditor 0.1.4.
#
# Development version: tactical combat and mission evaluation are not
# finished upstream, the Graphs menu is empty. Game data (graphics, music)
# is in the repository with the author's consent; the music is all rights
# reserved, hence unfree.
#
# The game finds data/ and mapeditor/ next to its executable
# (lib/ufo-alien-atak). User data goes to the SDL pref path
# ~/.local/share/UFOAlienAtak/NativeDev. maps-dir.patch moves the map
# editor's working folder from <install>/maps (read-only here) to
# ~/.local/share/ufo-alien-atak/maps.
{
  lib,
  stdenv,
  fetchFromGitHub,
  cmake,
  copyDesktopItems,
  makeDesktopItem,
  makeWrapper,
  python3,
  SDL2,
  zenity,
}:

stdenv.mkDerivation (finalAttrs: {
  pname = "ufo-alien-atak";
  version = "0.4.0-dev.57";

  src = fetchFromGitHub {
    owner = "KarelMazanek";
    repo = "UFO-Alien-Atak-OpenSource";
    tag = "v${finalAttrs.version}";
    hash = "sha256-g2LTgy5XEkzSlrr7pr2zz34lKVFXt9Mi34QdB2A6cA8=";
  };

  sourceRoot = "${finalAttrs.src.name}/native";

  patches = [ ./maps-dir.patch ];
  patchFlags = [ "-p2" ];

  nativeBuildInputs = [
    cmake
    copyDesktopItems
    makeWrapper
    python3
  ];

  buildInputs = [ SDL2 ];

  # Editor asset pack, built the way upstream's README describes.
  preConfigure = ''
    python3 tools/mapeditor_data.py build \
      --graphics external/mapeditor-0.1.4/graphics \
      --config external/mapeditor-0.1.4/runtime/config.json \
      --font external/mapeditor-0.1.4/runtime/font.ttf \
      --output "$NIX_BUILD_TOP/uaa-data.pak"
    cmakeFlagsArray+=("-DUAA_MAPEDITOR_DATA=$NIX_BUILD_TOP/uaa-data.pak")
  '';

  doCheck = true;

  # Upstream installs only in its 32-bit installer mode; same layout here.
  installPhase = ''
    runHook preInstall

    lib="$out/lib/ufo-alien-atak"
    install -Dm755 uaa-native "$lib/uaa-native"
    cp -r ../data "$lib/data"
    install -Dm755 mapeditor/uaa-mapeditor "$lib/mapeditor/uaa-mapeditor"
    install -Dm644 mapeditor/uaa-data.pak "$lib/mapeditor/uaa-data.pak"

    doc="$out/share/doc/ufo-alien-atak"
    install -Dm644 -t "$doc" ../../LICENSE ../../LICENSING.md ../../MUSIC-LICENSE.txt \
      ../README.md ../GAMESET-EDITOR.md
    cp -r ../LICENSES "$doc/LICENSES"

    # The editor opens/saves maps through zenity. Wrapped in place: the game
    # starts <install>/mapeditor/uaa-mapeditor itself.
    wrapProgram "$lib/mapeditor/uaa-mapeditor" \
      --prefix PATH : ${lib.makeBinPath [ zenity ]} \
      --set-default SDL_APP_ID uaa-mapeditor

    makeWrapper "$lib/uaa-native" "$out/bin/ufo-alien-atak" \
      --set-default SDL_APP_ID ufo-alien-atak
    makeWrapper "$lib/mapeditor/uaa-mapeditor" "$out/bin/uaa-mapeditor" \
      --add-flags "--data $lib/mapeditor/uaa-data.pak"

    runHook postInstall
  '';

  desktopItems = [
    (makeDesktopItem {
      name = "ufo-alien-atak";
      desktopName = "UFO Alien Atak";
      comment = "UFO defense strategy game (development version)";
      exec = "ufo-alien-atak";
      startupWMClass = "ufo-alien-atak";
      categories = [
        "Game"
        "StrategyGame"
      ];
    })
    (makeDesktopItem {
      name = "uaa-mapeditor";
      desktopName = "UAA Mapeditor";
      comment = "Map editor for UFO Alien Atak";
      exec = "uaa-mapeditor";
      startupWMClass = "uaa-mapeditor";
      categories = [
        "Game"
        "Graphics"
      ];
    })
  ];

  meta = {
    description = "Czech UFO defense strategy game with a map editor (development version)";
    homepage = "https://github.com/KarelMazanek/UFO-Alien-Atak-OpenSource";
    changelog = "https://github.com/KarelMazanek/UFO-Alien-Atak-OpenSource/blob/main/CHANGELOG.md";
    license = with lib.licenses; [
      mit
      # Music: all rights reserved; other media without a license grant.
      unfree
    ];
    platforms = lib.platforms.linux;
    mainProgram = "ufo-alien-atak";
  };
})
