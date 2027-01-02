# bni/revolt (bni/freesynd until 2026-12-26) -- FreeSynd fork with
# quality-of-life improvements:
# fullscreen with the original aspect ratio, integer scaling (scale_factor
# in user.conf), zoomed-out view, WASD/Tab/mouse-wheel panning, high frame
# rate, keys 1-4 select agents, better enemy AI.
#
# Needs the original Syndicate data files in ~/.revolt/data (the DATA
# directory of the game). Both the floppy release and the GOG "Syndicate
# Plus" files (SYNDICAT/DATA) work, the game detects which one it has.
# Settings and saves are in ~/.revolt too (~/.freesynd before the rename).
{
  lib,
  stdenv,
  fetchFromGitHub,
  cmake,
  librsvg,
  sdl3,
  sdl3-image,
  sdl3-mixer,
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
  version = "0.961-unstable-2027-01-02";

  src = fetchFromGitHub {
    owner = "bni";
    repo = "revolt";
    rev = "5fc8f6333342e2a43f9352dda0e775014462a1e0";
    hash = "sha256-BjgIuNe84WPfoH1+fSXCAEHuT40TWnV510UnHK56RCY=";
  };

  nativeBuildInputs = [
    cmake
    librsvg
  ];

  buildInputs = [
    sdl3
    sdl3-image
    sdl3-mixer
    libpng
    cli11
  ];

  # Upstream moves fast, so these edits match single lines, not whole diff
  # hunks, and the ones that only switch something off do nothing once
  # upstream drops the line. --replace-fail is for what the game needs here.
  postPatch = ''
    # Upstream forces the Tracy profiler on, in release builds too: it listens
    # on the network and collects data in memory for as long as the game runs.
    find . -name CMakeLists.txt -exec sed -i -E \
      -e 's/set\(TRACY_ENABLE ON /set(TRACY_ENABLE OFF /' \
      -e '/target_compile_definitions\(.*TRACY_ENABLE\)/d' {} +
    if grep -rnE --include=CMakeLists.txt 'TRACY_ENABLE' . | grep -v 'TRACY_ENABLE OFF '; then
      echo "freesynd: Tracy is still enabled above, adjust postPatch" >&2
      exit 1
    fi

    # The viewport is computed once at startup; on Wayland the fullscreen
    # size arrives later, leaving the picture small in the top-left corner.
    substituteInPlace engine/src/system/sdl/system_sdl.cpp \
      --replace-fail "case SDL_EVENT_QUIT:" \
        "case SDL_EVENT_WINDOW_RESIZED: setNativeAspectRatio(nativeAspectRatio_); break;
        case SDL_EVENT_QUIT:"

    # The default original data directory is Revolt's own data directory,
    # which is in the read-only store here; use ~/.revolt/data (next to
    # user.conf) instead. original_data_dir in user.conf still wins.
    # Matches only the start of the assignment, upstream changes the rest.
    substituteInPlace utils/src/file.cpp \
      --replace-fail "dataPath_ = ourDataPath_" \
        'if (const char *home = getenv("HOME")) dataPath_ = fs::path(home) / ".revolt" / "data"; else dataPath_ = ourDataPath_'

    # Upstream uses std::find and co. without the header, which GCC's standard
    # library needs. Harmless once upstream adds it.
    sed -i '0,/^#include/s//#include <algorithm>\n&/' \
      kernel/src/model/{train,weaponholder}.cpp

    # The same for uint8_t, which this header uses without <cstdint>.
    sed -i '0,/^#include/s//#include <cstdint>\n&/' \
      engine/include/fs-engine/enginecommon.h

    # Upstream stages the data in build/data and empties it first, which is
    # also where CMake keeps the install script of the data subdirectory.
    substituteInPlace CMakeLists.txt \
      --replace-fail 'set(FS_DATA_STAGE "''${CMAKE_BINARY_DIR}/data")' \
        'set(FS_DATA_STAGE "''${CMAKE_BINARY_DIR}/data-stage")'

    # Upstream installs Linux icons and a desktop entry that are not in its
    # repository (only sword.svg is). Create the missing ones; once upstream
    # adds them, its own files are used.
    for size in 48 128 256 512; do
      icon="resources/icons/linux/''${size}x$size/sword.png"
      if [ ! -e "$icon" ]; then
        mkdir -p "$(dirname "$icon")"
        rsvg-convert -w "$size" -h "$size" -o "$icon" resources/icons/sword.svg
      fi
    done
    if [ ! -e resources/revolt.desktop ]; then
      printf '%s\n' \
        '[Desktop Entry]' \
        'Type=Application' \
        'Name=Revolt' \
        'Comment=Remaster of the classic Bullfrog game Syndicate' \
        'Exec=revolt' \
        'Icon=revolt' \
        'Terminal=false' \
        'Categories=Game;StrategyGame;' \
        > resources/revolt.desktop
    fi
  '';

  # Upstream passes error texts as printf formats, which nixpkgs' hardening
  # turns into an error.
  env.NIX_CFLAGS_COMPILE = "-Wno-error=format-security";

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

  # The install rules of libADLMIDI, utfcpp, CRCpp and Tracy run too (static library,
  # headers, CMake and pkg-config files); drop them, nothing needs them at
  # runtime. -f: which files there are depends on nixpkgs' CRCpp/utfcpp version.
  postInstall = ''
    rm -rf "$out/lib" "$out/include"
    rm -rf "$out/share/"{utf8cpp,pkgconfig,cmake,cps}
    # The command's name before upstream's rename.
    ln -s revolt "$out/bin/freesynd"
  '';

  meta = {
    description = "Reimplementation of Bullfrog's Syndicate, fork with quality-of-life improvements (needs the original game data)";
    homepage = "https://github.com/bni/revolt";
    license = with lib.licenses; [
      gpl3Plus
      # libADLMIDI (OPL3 music), besides GPL-3.0+ parts
      lgpl21Plus
      gpl2Plus
      mit
    ];
    platforms = lib.platforms.linux;
    mainProgram = "revolt";
  };
})
