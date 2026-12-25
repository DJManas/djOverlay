# dunecity-project/dunecity -- Dune Legacy (Dune II engine remake) combined
# with a Micropolis-style city simulation.
#
# Upstream bundles the original Dune II 1.07eu .PAK files; this package
# removes them (and loose copies of retail images), so it needs the
# original game like the other engines here: copy the Dune II .PAK files
# (the same set as for dunedynasty) into ~/.config/DuneCity/data/, then run
# `dunecity`. DuneCity's own PAKs (LEGACY, Extra, GFXHD, OPENSD2, Tornie)
# and the mods are kept. Settings and saves are in ~/.config/DuneCity.
#
# The Tornie mod packs still embed four retail mentat portraits; they are
# kept so the mods work.
#
# Upstream releases almost daily, plus android-v* and v*-mac releases, so
# update with `nix run .#update -- dunecity --version-regex '^v([0-9.]+)$'`
# and check the libdatachannel and p2pkit pins below against the new tag.
{
  lib,
  stdenv,
  fetchFromGitHub,
  cmake,
  pkg-config,
  SDL2,
  SDL2_mixer,
  SDL2_ttf,
  curl,
  zlib,
  openssl,
  miniupnpc,
}:

let
  # CMakeLists.txt pins this libdatachannel commit (v0.24.5) and fetches it
  # at configure time; provide it up front instead. Must match
  # DUNECITY_LIBDATACHANNEL_COMMIT when updating.
  libdatachannelSrc = fetchFromGitHub {
    owner = "paullouisageneau";
    repo = "libdatachannel";
    rev = "443f6934d9007eb7076ab7825ba330f355fcbead";
    fetchSubmodules = true;
    hash = "sha256-rr3au3JMqLd/sjNtXtXY2mcuW0CeOgG+Xj2RgEQCWys=";
  };

  # Header-only SDK for the peer-to-peer packet streams, normally installed
  # by `npm install` in platform/web. Must match the revision pinned in
  # platform/web/package.json when updating.
  p2pkitSrc = fetchFromGitHub {
    owner = "QuixThe2nd";
    repo = "p2pkit";
    rev = "257f3c8eb0c0cf373298225e54c8d09d2f896a42";
    hash = "sha256-gSbqXV9SWtk4rJQ8lCIeehkzh/5iQUQF3S3H+qNcM58=";
  };

  # The Dune II 1.07eu files upstream ships in data/.
  retailPaks = [
    "ATRE.PAK"
    "DUNE.PAK"
    "ENGLISH.PAK"
    "FINALE.PAK"
    "FRENCH.PAK"
    "GERMAN.PAK"
    "HARK.PAK"
    "INTRO.PAK"
    "INTROVOC.PAK"
    "MENTAT.PAK"
    "MERC.PAK"
    "ORDOS.PAK"
    "SCENARIO.PAK"
    "SOUND.PAK"
    "VOC.PAK"
  ];
in
stdenv.mkDerivation (finalAttrs: {
  pname = "dunecity";
  version = "1.0.897";

  src = fetchFromGitHub {
    owner = "dunecity-project";
    repo = "dunecity";
    tag = "v${finalAttrs.version}";
    hash = "sha256-zXnwKZ1eOXuRmgTQ1aFj+8AEZcNaDZ309B3ZIWfzBes=";
  };

  nativeBuildInputs = [
    cmake
    pkg-config
  ];

  buildInputs = [
    SDL2
    SDL2_mixer
    SDL2_ttf
    curl
    zlib
    openssl
    miniupnpc
  ];

  # Retail data out; also the loose MENTAT?.CPS portraits, which are
  # byte-identical copies from DUNE.PAK (the game falls back to the user's).
  postPatch = ''
    mkdir -p platform/web/node_modules
    ln -s ${p2pkitSrc} platform/web/node_modules/p2pkit

    rm ${lib.concatMapStringsSep " " (pak: "data/${pak}") retailPaks}
    find data mods -name 'MENTAT[AHMO].CPS' -delete
  '';

  cmakeFlags = [
    (lib.cmakeFeature "FETCHCONTENT_SOURCE_DIR_LIBDATACHANNEL" "${libdatachannelSrc}")
    (lib.cmakeBool "FETCHCONTENT_FULLY_DISCONNECTED" true)
    (lib.cmakeBool "DUNECITY_RELEASE_BUILD" true)
    # The updater replaces the game with upstream's signed builds.
    (lib.cmakeBool "DUNECITY_ENABLE_UPDATER" false)
    (lib.cmakeBool "DUNECITY_BUILD_TESTS" false)
  ];

  # The statically linked libdatachannel installs its headers and archives
  # too. (No wrapper for missing data: the game lists missing PAKs and where
  # to put them in a dialog itself.)
  postInstall = ''
    rm -r "$out/include" "$out/lib"
  '';

  meta = {
    description = "Dune II engine remake with city simulation (needs the original game data)";
    homepage = "https://github.com/dunecity-project/dunecity";
    license = lib.licenses.gpl2Plus;
    platforms = lib.platforms.linux;
    mainProgram = "dunecity";
  };
})
