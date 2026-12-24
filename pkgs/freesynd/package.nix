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
  tracy,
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
  version = "0-unstable-2026-12-24";

  src = fetchFromGitHub {
    owner = "bni";
    repo = "freesynd";
    rev = "d5a842c8f8c7ccc0451c92f856c4801cd6f800f6";
    hash = "sha256-L6NxUodpNziS2npOBh0u6D06skTN++EcAjTrd/Vu3ho=";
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
  postPatch = ''
    # Upstream forces the Tracy profiler on, in release builds too: it listens
    # on the network and collects data in memory for as long as the game runs.
    substituteInPlace CMakeLists.txt \
      --replace-fail "set(TRACY_ENABLE ON " "set(TRACY_ENABLE OFF "
    substituteInPlace engine/CMakeLists.txt \
      --replace-fail "target_compile_definitions(fs_engine PUBLIC TRACY_ENABLE)" ""
    substituteInPlace kernel/CMakeLists.txt \
      --replace-fail "target_compile_definitions(fs_kernel PUBLIC TRACY_ENABLE)" ""
    substituteInPlace game/CMakeLists.txt \
      --replace-fail "target_compile_definitions(freesynd PRIVATE TRACY_ENABLE)" ""
    # The error text was used as the printf format (-Werror=format-security).
    substituteInPlace engine/src/system/sdl/system_sdl.cpp \
      --replace-fail '"showError", (errorMsg));' '"showError", ("%s", errorMsg));'
    substituteInPlace utils/src/file.cpp \
      --replace-fail "dataPath_ = ourDataPath_;" \
        'if (const char *home = getenv("HOME")) { dataPath_ = fs::path(home) / ".freesynd" / "data"; } else { dataPath_ = ourDataPath_; }'
  '';

  # Without a build type upstream builds Debug (and the editor).
  cmakeBuildType = "Release";

  # Upstream fetches these with git at configure time; use nixpkgs' sources.
  cmakeFlags = [
    (lib.cmakeFeature "FETCHCONTENT_SOURCE_DIR_CLI11" "${cli11.src}")
    (lib.cmakeFeature "FETCHCONTENT_SOURCE_DIR_UTF8CPP" "${utf8cpp.src}")
    (lib.cmakeFeature "FETCHCONTENT_SOURCE_DIR_CRCCPP" "${crcpp.src}")
    # Only its headers, profiling is off (see postPatch).
    (lib.cmakeFeature "FETCHCONTENT_SOURCE_DIR_TRACY" "${tracy.src}")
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

  # The install rules of libADLMIDI, utfcpp, CRCpp and Tracy run too (static library,
  # headers, CMake and pkg-config files); drop them, nothing needs them at
  # runtime. -f: which files there are depends on nixpkgs' CRCpp/utfcpp version.
  postInstall = ''
    rm -r "$out/lib" "$out/include"
    rm -rf "$out/share/"{utf8cpp,pkgconfig,cmake,cps}
    install -Dm644 ../resources/icons/freesynd-logo.svg "$out/share/icons/hicolor/scalable/apps/freesynd.svg"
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
