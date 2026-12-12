# bni/freesynd -- FreeSynd fork with quality-of-life improvements:
# fullscreen with the original aspect ratio, integer scaling (scale_factor
# in user.conf), zoomed-out view, WASD/Tab/mouse-wheel panning, high frame
# rate, keys 1-4 select agents, better enemy AI.
#
# Needs the original Syndicate data files in ~/.freesynd/data (the DATA
# directory of the game). Upstream only supports the floppy release; with
# the GOG "Syndicate Plus" files (SYNDICAT/DATA) only the mission briefings
# and one sound bank differ, so set test_data = false in
# ~/.freesynd/user.conf to skip the checksum test. Settings and saves are
# in ~/.freesynd too.
{
  lib,
  stdenv,
  fetchFromGitHub,
  cmake,
  copyDesktopItems,
  makeDesktopItem,
  SDL2,
  SDL2_image,
  SDL2_mixer,
  libpng,
  cli11,
  utf8cpp,
  crcpp,
}:

let
  # Fetched by upstream's CMake (engine/extern) at configure time; same pin.
  libadlmidi = fetchFromGitHub {
    owner = "Wohlstand";
    repo = "libADLMIDI";
    rev = "2b350f9ef5fa7bafd90b8ce3beb2a77c1e87af25";
    hash = "sha256-kN7vwH+CxJAYo2I/6mub3vOesFHB6SunKZJ10PHsbzU=";
  };
in
stdenv.mkDerivation (finalAttrs: {
  pname = "freesynd";
  version = "0.958";

  src = fetchFromGitHub {
    owner = "bni";
    repo = "freesynd";
    tag = "v${finalAttrs.version}";
    hash = "sha256-bG6uhfHegfj/B4fJ7RfyCFjgdrAgWZnufhUORapWyoQ=";
  };

  nativeBuildInputs = [
    cmake
    copyDesktopItems
  ];

  buildInputs = [
    SDL2
    SDL2_image
    SDL2_mixer
    libpng
    cli11
    utf8cpp
    crcpp
  ];

  patches = [
    # Hand SDL_mixer each sound only up to its VOC terminator: the GOG
    # Syndicate Plus samples have junk after it, which SDL_mixer 2.8 parses
    # as a silence block and writes past its buffer (crash at start).
    ./voc-terminator.patch
    # The viewport is computed once at startup; on Wayland the fullscreen
    # size arrives later, leaving the picture small in the top-left corner.
    ./window-resize.patch
  ];

  # The default original data directory is FreeSynd's own data directory,
  # which is in the read-only store here; use ~/.freesynd/data (next to
  # user.conf) instead. data_dir in freesynd.ini (-i <dir>) still wins.
  #
  # nixpkgs' CRCpp is the bare header without the CMake package (Conan
  # generates one upstream).
  postPatch = ''
    cat > cmake/FindCRCpp.cmake <<EOF
    add_library(crcpp::crcpp INTERFACE IMPORTED)
    target_include_directories(crcpp::crcpp INTERFACE ${crcpp}/include)
    set(CRCpp_FOUND TRUE)
    EOF
    # The error text was used as the printf format (-Werror=format-security).
    substituteInPlace engine/src/system/sdl/system_sdl.cpp \
      --replace-fail '"showError", (errorMsg));' '"showError", ("%s", errorMsg));'
    # Conan's target name; utf8cpp's own CMake package exports utf8cpp::utf8cpp.
    substituteInPlace engine/CMakeLists.txt \
      --replace-fail " utf8cpp)" " utf8cpp::utf8cpp)"
    substituteInPlace utils/src/file.cpp \
      --replace-fail "dataPath_ = ourDataPath_;" \
        'if (const char *home = getenv("HOME")) { dataPath_ = fs::path(home) / ".freesynd" / "data"; } else { dataPath_ = ourDataPath_; }'
  '';

  # Without a build type upstream builds Debug (and the editor).
  cmakeBuildType = "Release";

  cmakeFlags = [
    (lib.cmakeFeature "FETCHCONTENT_SOURCE_DIR_LIBADL" "${libadlmidi}")
  ];

  desktopItems = [
    (makeDesktopItem {
      name = "freesynd";
      desktopName = "FreeSynd";
      comment = "Reimplementation of Bullfrog's Syndicate";
      exec = "freesynd";
      icon = "freesynd";
      categories = [
        "Game"
        "StrategyGame"
      ];
    })
  ];

  # libADLMIDI's install rules run too (static library, header, CMake and
  # pkg-config files); it is linked in statically, so drop them.
  postInstall = ''
    rm -r "$out/lib" "$out/include"
    install -Dm644 ../packaging/icon/freesynd-logo.svg "$out/share/icons/hicolor/scalable/apps/freesynd.svg"
  '';

  meta = {
    description = "Reimplementation of Bullfrog's Syndicate, fork with quality-of-life improvements (needs the original game data)";
    homepage = "https://github.com/bni/freesynd";
    license = with lib.licenses; [
      gpl3Plus
      # libADLMIDI (OPL3 music), besides GPL-3.0+ parts
      lgpl21Plus
      gpl2Plus
      mit
    ];
    platforms = lib.platforms.linux;
    mainProgram = "freesynd";
  };
})
