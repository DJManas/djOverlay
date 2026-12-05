# OpenApoc/OpenApoc -- open-source reimplementation of X-COM: Apocalypse.
# Upstream publishes date-named rolling releases (tag = build date), pinned
# here to the latest one.
#
# Needs the original game: copy cd.iso (Steam's cd.iso, a CD image, or
# GOG's XCOM.cue renamed to cd.iso plus XCOM.BIN beside it) into
# ~/.local/share/OpenApoc/data/, then run `openapoc`.
#
# Upstream expects to run from a writable ./data that holds both the shipped
# data and the gamestate its extractor pulls out of cd.iso (normally at build
# time). The store is read-only and has no cd.iso, so the `openapoc` wrapper
# keeps a per-user copy of data/ and runs the extractor on first start
# (and again after each package update).
{
  lib,
  stdenv,
  fetchFromGitHub,
  cmake,
  pkg-config,
  copyDesktopItems,
  makeDesktopItem,
  runtimeShell,
  coreutils,
  util-linux,
  SDL2,
  boost,
  libvorbis,
  libunwind,
  libGL,
  libX11,
}:

stdenv.mkDerivation (finalAttrs: {
  pname = "openapoc";
  version = "20261205";

  # Submodules are required: physfs is a patched fork (ISO reading), and
  # the rest (glm, pugixml, libsmacker, miniz, lodepng, fmt, magic_enum)
  # are vendored by upstream's CMake with no system-library switch.
  src = fetchFromGitHub {
    owner = "OpenApoc";
    repo = "OpenApoc";
    tag = finalAttrs.version;
    fetchSubmodules = true;
    hash = "sha256-DczioRosPjWnSeWmBtJf+EKTOaeSwrxR0sFHqOgTZtI=";
  };

  nativeBuildInputs = [
    cmake
    pkg-config
    copyDesktopItems
  ];

  buildInputs = [
    SDL2
    boost
    libvorbis
    libunwind
    libGL
    libX11
  ];

  cmakeFlags = [
    # Extraction needs cd.iso, which the wrapper handles at runtime.
    (lib.cmakeBool "EXTRACT_DATA" false)
    (lib.cmakeBool "ENABLE_TESTS" false)
    # The Qt launcher starts <its dir>/OpenApoc with no arguments, so it
    # can't pass the per-user data path -- the wrapper replaces it.
    (lib.cmakeBool "BUILD_LAUNCHER" false)
    # A runtime error dialog would block in headless/extractor runs.
    (lib.cmakeBool "DIALOG_ON_ERROR" false)
  ];

  # The version string comes from `git describe`, which fails without
  # .git and leaves the variable empty (string(REPLACE) then errors).
  # Also: upstream's install(DIRECTORY ${CMAKE_SOURCE_DIR}data/) is missing
  # a slash ("/build/sourcedata"), so `make install` fails outright.
  postPatch = ''
    substituteInPlace CMakeLists.txt \
      --replace-fail '$'{CMAKE_SOURCE_DIR}data/ '$'{CMAKE_SOURCE_DIR}/data/
    substituteInPlace CMakeLists.txt \
      --replace-fail 'string(REPLACE "heads/" "branch/" OPENAPOC_VERSION_STRING_RAW' \
        'set(OPENAPOC_VERSION_STRING_RAW "${finalAttrs.version}")
    string(REPLACE "heads/" "branch/" OPENAPOC_VERSION_STRING_RAW'
  '';

  desktopItems = [
    (makeDesktopItem {
      name = "openapoc";
      desktopName = "OpenApoc";
      comment = "Open-source reimplementation of X-COM: Apocalypse";
      exec = "openapoc";
      icon = "openapoc";
      categories = [
        "Game"
        "StrategyGame"
      ];
    })
  ];

  # Upstream's install() only covers the game binary and data/ (and puts
  # data under share/OpenApoc directly); also ship the extractor.
  # The vendored physfs installs its static lib + header too; drop them.
  postInstall = ''
    rm -r "$out/include" "$out/lib"
    install -Dm755 bin/OpenApoc_DataExtractor "$out/libexec/openapoc/OpenApoc_DataExtractor"
    mv "$out/bin/OpenApoc" "$out/libexec/openapoc/OpenApoc"

    install -Dm755 /dev/stdin "$out/bin/openapoc" <<'SCRIPT'
    #!@shell@
    set -eu
    export PATH="@coreutils@:$PATH"
    dataDir="''${XDG_DATA_HOME:-$HOME/.local/share}/OpenApoc/data"
    stamp="$dataDir/.nix-package"
    mkdir -p "$dataDir"
    if [ ! -e "$dataDir/cd.iso" ]; then
      echo "openapoc: copy the X-COM: Apocalypse cd.iso into $dataDir first" >&2
      echo "          (GOG: XCOM.cue renamed to cd.iso, plus XCOM.BIN beside it)" >&2
      exit 1
    fi
    # Check the stamp under the same lock as the refresh, then release it
    # before starting the game.
    (
      "@flock@" 9
      if [ "$(cat "$stamp" 2>/dev/null || true)" != "@out@" ]; then
        echo "openapoc: refreshing data and extracting gamestate from cd.iso..." >&2
        rm -f "$stamp"
        cp -rT --no-preserve=mode "@out@/share/OpenApoc" "$dataDir"
        rm -rf "$dataDir/mods/base/base_gamestate"
        cd "$dataDir/.."
        "@out@/libexec/openapoc/OpenApoc_DataExtractor" \
          --Framework.Data="$dataDir" --Framework.CD="$dataDir/cd.iso"
        echo "@out@" > "$stamp"
      fi
    ) 9>>"$dataDir/.nix-refresh.lock"
    cd "$dataDir/.."
    exec "@out@/libexec/openapoc/OpenApoc" \
      --Framework.Data="$dataDir" --Framework.CD="$dataDir/cd.iso" "$@"
    SCRIPT
    substituteInPlace "$out/bin/openapoc" \
      --replace-fail '@shell@' '${runtimeShell}' \
      --replace-fail '@coreutils@' '${lib.makeBinPath [ coreutils ]}' \
      --replace-fail '@flock@' '${lib.getExe' util-linux "flock"}' \
      --replace-fail '@out@' "$out"

    install -Dm644 ../data/logo.svg "$out/share/icons/hicolor/scalable/apps/openapoc.svg"
  '';

  meta = {
    description = "Open-source reimplementation of X-COM: Apocalypse (needs the original game data)";
    homepage = "https://github.com/OpenApoc/OpenApoc";
    license = lib.licenses.gpl3Only;
    platforms = lib.platforms.linux;
    mainProgram = "openapoc";
  };
})
