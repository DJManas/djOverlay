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

  desktopItems = [
    (makeDesktopItem {
      name = "s25rttr";
      desktopName = "Return To The Roots";
      genericName = "Construction Strategy Game";
      comment = "Open-source remake of The Settlers II";
      exec = "s25client";
      icon = "s25rttr";
      categories = [
        "Game"
        "StrategyGame"
      ];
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
    for prog in s25client s25edit; do
      wrapProgram "$out/bin/$prog" \
        --run 'export RTTR_GAME_DIR="''${RTTR_GAME_DIR:-$HOME/.s25rttr/S2}"' \
        --run "$gameDataCheck"
    done
    install -Dm644 ../tools/release/debian/s25rttr.png \
      "$out/share/icons/hicolor/64x64/apps/s25rttr.png"
  '';

  meta = {
    description = "Open-source remake of The Settlers II (needs the original game data)";
    homepage = "https://www.siedler25.org";
    license = lib.licenses.gpl2Plus;
    platforms = lib.platforms.linux;
    mainProgram = "s25client";
  };
})
