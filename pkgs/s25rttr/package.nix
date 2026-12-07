# Return-To-The-Roots/s25client -- open-source remake of The Settlers II.
# The last tag (v0.9.5) is from 2022; the official "stable" downloads on
# siedler25.org are rebuilt from master, so this pins master too.
#
# Named s25rttr like upstream's Linux packages: nixpkgs' `rttr` is an
# unrelated C++ reflection library.
#
# Needs the original game: copy the DATA and GFX folders of The Settlers II
# (Gold Edition, e.g. GOG) into ~/.s25rttr/S2/, then run `s25client`.
# Settings, saves and logs are in ~/.s25rttr as upstream does it; the
# wrappers only point the game data path there (RTTR_GAME_DIR) instead of
# the read-only store.
{
  lib,
  stdenv,
  fetchFromGitHub,
  cmake,
  gettext,
  makeWrapper,
  icoutils,
  copyDesktopItems,
  makeDesktopItem,
  boost,
  SDL2,
  SDL2_mixer,
  libsamplerate,
  bzip2,
  lua5_1,
  curl,
  libGL,
  miniupnpc,
}:

stdenv.mkDerivation (finalAttrs: {
  pname = "s25rttr";
  version = "0.9.5-unstable-2026-11-30";

  # Submodules: libsiedler2/libutil/liblobby/... (RTTR's own libraries, no
  # releases of their own), kaguya (Lua binding), languages and maps.
  src = fetchFromGitHub {
    owner = "Return-To-The-Roots";
    repo = "s25client";
    rev = "ae98f3f488e688a8d0826e9306087fd374a3c23e";
    fetchSubmodules = true;
    hash = "sha256-EvfBjOdRoKczQk10MLBEFshLduQCgvFn0v7N2uawIc4=";
  };

  nativeBuildInputs = [
    cmake
    gettext
    makeWrapper
    icoutils
    copyDesktopItems
  ];

  buildInputs = [
    boost
    SDL2
    SDL2_mixer
    libsamplerate
    bzip2
    lua5_1
    curl
    libGL
    miniupnpc
  ];

  cmakeFlags = [
    # Version and revision normally come from the build date and `git` (no
    # .git here). Use the commit date, like upstream's nightly builds.
    (lib.cmakeFeature "RTTR_VERSION" (
      lib.replaceStrings [ "-" ] [ "" ] (lib.last (lib.splitString "unstable-" finalAttrs.version))
    ))
    (lib.cmakeFeature "RTTR_REVISION" finalAttrs.src.rev)
    # The updater replaces files next to the binary with official builds.
    (lib.cmakeBool "RTTR_BUILD_UPDATER" false)
    # Points into the store; the wrapper sets the real location.
    (lib.cmakeBool "RTTR_INSTALL_PLACEHOLDER" false)
    (lib.cmakeBool "RTTR_INCLUDE_DEVTOOLS" false)
    (lib.cmakeBool "RTTR_ENABLE_WERROR" false)
    (lib.cmakeBool "BUILD_TESTING" false)
  ];

  # Upstream's Debian entry (with its German strings) plus one for the
  # editor, which upstream ships no entry for. No Terminal=true like
  # upstream's: the console only shows the log.
  desktopItems = [
    (makeDesktopItem {
      name = "s25rttr";
      desktopName = "Return To The Roots";
      genericName = "Construction Strategy Game";
      comment = "Open-source remake of The Settlers II";
      exec = "s25client";
      icon = "s25rttr";
      startupWMClass = "s25rttr";
      keywords = [
        "Settlers"
        "Siedler"
        "RTTR"
      ];
      categories = [
        "Game"
        "StrategyGame"
      ];
      extraConfig = {
        "GenericName[de]" = "Aufbaustrategiespiel";
        "Comment[de]" = "Eine Siedler II Nachprogrammierung";
      };
    })
    (makeDesktopItem {
      name = "s25edit";
      desktopName = "Return To The Roots Map Editor";
      genericName = "Map Editor";
      comment = "Map editor for Return To The Roots / The Settlers II";
      exec = "s25edit";
      icon = "s25edit";
      startupWMClass = "s25edit";
      keywords = [
        "Settlers"
        "Siedler"
        "RTTR"
        "map"
      ];
      categories = [
        "Game"
        "StrategyGame"
      ];
      extraConfig = {
        "GenericName[de]" = "Karteneditor";
      };
    })
  ];

  # Fail early with a hint where the S2 data goes (--help/--version work
  # without it).
  postInstall = ''
    gameDataCheck='case "''${1:-}" in -h|--help|--version) ;; *)
      if [ ! -d "$RTTR_GAME_DIR/DATA" ]; then
        echo "s25rttr: copy the DATA and GFX folders of The Settlers II into $RTTR_GAME_DIR first" >&2
        exit 1
      fi ;;
    esac'
    # SDL_APP_ID: the Wayland app_id / X11 class, which would otherwise be
    # the wrapped binary's name and not match the desktop entries.
    for prog in s25client:s25rttr s25edit:s25edit; do
      wrapProgram "$out/bin/''${prog%%:*}" \
        --set-default SDL_APP_ID "''${prog#*:}" \
        --run 'export RTTR_GAME_DIR="''${RTTR_GAME_DIR:-$HOME/.s25rttr/S2}"' \
        --run "$gameDataCheck"
    done
    install -Dm644 ../tools/release/debian/s25rttr.png \
      "$out/share/icons/hicolor/64x64/apps/s25rttr.png"
    # The editor only has a Windows .ico (64/48/32/16 px).
    icotool -x -o . ../external/s25edit/s25edit.ico
    for png in s25edit_*x*x32.png; do
      size=''${png#s25edit_*_}
      size=''${size%x32.png}
      install -Dm644 "$png" "$out/share/icons/hicolor/$size/apps/s25edit.png"
    done
  '';

  meta = {
    description = "Open-source remake of The Settlers II (needs the original game data)";
    homepage = "https://www.siedler25.org";
    license = lib.licenses.gpl2Plus;
    platforms = lib.platforms.linux;
    mainProgram = "s25client";
  };
})
