# freeserf/freeserf -- open-source remake of The Settlers 1 (Serf City).
#
# Master snapshot: since the v0.5 release upstream fixed, among others, a
# crash closing the options box, loaded games not going on as saved, Amiga
# data loading, merged roads of different players (#609) and new serfs
# keeping old memory with GCC 15 (the compiler nixpkgs uses).
#
# Needs the original game data: the DOS file SPAE.PA (SPAD/SPAF/SPAU for
# other languages) or the Amiga files (gfxheader, gfxfast, gfxchip, gfxpics,
# sounds, music) in ~/.local/share/freeserf/. Settings and saves go there
# too. The DOS MIDI music is played with the TimGM6mb SoundFont installed
# next to the program (SDL_SOUNDFONTS selects another one).
{
  lib,
  stdenv,
  fetchFromGitHub,
  fetchurl,
  cmake,
  copyDesktopItems,
  makeDesktopItem,
  makeWrapper,
  sdl3,
  sdl3-image,
  sdl3-mixer,
  sdl3-ttf,
}:

let
  # Downloaded by upstream's CMake at configure time; same pins.
  tinygettext = fetchFromGitHub {
    owner = "tinygettext";
    repo = "tinygettext";
    rev = "0ebef71ef7aa07ec6d026164fbe9472e6f82a583";
    hash = "sha256-F87aC8pCcC3q7Vm3pEOk2GYjNh71ncojrlWloXbe9E4=";
  };
  soundfont = fetchurl {
    url = "https://raw.githubusercontent.com/musescore/musescore-old/master/mscore/share/sound/TimGM6mb.sf2";
    hash = "sha256-xTeLYgKMkgyxHkgDMnmD/uLyzf9dyJxwjjnaQX5RyFQ=";
  };
in
stdenv.mkDerivation (finalAttrs: {
  pname = "freeserf";
  version = "0.5-unstable-2026-12-10";

  src = fetchFromGitHub {
    owner = "freeserf";
    repo = "freeserf";
    rev = "9abc80b25064b5295357fe6f7e40ddc2ea8c7ec0";
    hash = "sha256-/5ELNkEs0uAfUYDrWBY03mF4gpuSm/2i0jaKLL5DSRc=";
  };

  nativeBuildInputs = [
    cmake
    copyDesktopItems
    makeWrapper
  ];

  buildInputs = [
    sdl3
    sdl3-image
    sdl3-mixer
    sdl3-ttf
  ];

  cmakeFlags = [
    (lib.cmakeFeature "FETCHCONTENT_SOURCE_DIR_TINYGETTEXT" "${tinygettext}")
    # The tests download googletest.
    (lib.cmakeBool "ENABLE_TESTS" false)
  ];

  # Upstream's CMake skips the SoundFont download when the file with the
  # right hash is already there.
  preConfigure = ''
    mkdir -p build/src
    cp ${soundfont} build/src/TimGM6mb.sf2
  '';

  desktopItems = [
    (makeDesktopItem {
      name = "freeserf";
      desktopName = "Freeserf";
      comment = "Remake of The Settlers 1 (Serf City)";
      exec = "freeserf";
      icon = "freeserf";
      startupWMClass = "freeserf";
      keywords = [
        "settlers"
        "serf city"
      ];
      categories = [
        "Game"
        "StrategyGame"
      ];
    })
  ];

  # Upstream installs the program with its resources/, po/ and the
  # SoundFont into the prefix root; it finds them next to the executable.
  # Without XDG_DATA_HOME the saves would go to ~/freeserf, while settings
  # and game data use ~/.local/share/freeserf.
  postInstall = ''
    mkdir -p "$out/libexec/freeserf"
    mv "$out/FreeSerf" "$out/resources" "$out/po" "$out"/TimGM6mb.* "$out/GPL-2.txt" "$out/libexec/freeserf/"
    install -Dm644 "$out/libexec/freeserf/resources/icon.png" "$out/share/icons/hicolor/256x256/apps/freeserf.png"
    makeWrapper "$out/libexec/freeserf/FreeSerf" "$out/bin/freeserf" \
      --run 'export XDG_DATA_HOME="''${XDG_DATA_HOME:-$HOME/.local/share}"' \
      --set-default SDL_APP_ID freeserf
  '';

  meta = {
    description = "Open-source remake of The Settlers 1 (needs the original game data)";
    homepage = "https://github.com/freeserf/freeserf";
    license = with lib.licenses; [
      gpl3Plus
      # TimGM6mb SoundFont
      gpl2Only
    ];
    platforms = lib.platforms.linux;
    mainProgram = "freeserf";
  };
})
