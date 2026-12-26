# Icedomega13/StrikeHDCollection -- Desert, Jungle and Urban Strike (Sega
# Genesis), statically recompiled to C, with widescreen, HD packs and more.
#
# The C code is generated from the original ROMs at build time, so this can't
# be built without them (see romMessage). A game whose ROM you don't have can
# be left out: strike-hd.override { withUrban = false; }
#
# The result contains the recompiled games and links to the ROMs: don't push
# it to a public binary cache. The links also keep the ROMs from being garbage
# collected while the package is installed.
{
  lib,
  stdenv,
  fetchFromGitHub,
  requireFile,
  cmake,
  ninja,
  python3,
  makeWrapper,
  copyDesktopItems,
  makeDesktopItem,
  sdl3,
  withDesert ? true,
  withJungle ? true,
  withUrban ? true,
}:

let
  # SHA-1 as in upstream's games/<id>/game.json.
  allGames = {
    desert = {
      enable = withDesert;
      title = "Desert Strike: Return to the Gulf";
      sha1 = "d7e7d8c358eb845b84fb08f904cc0b95d0a4053d";
    };
    jungle = {
      enable = withJungle;
      title = "Jungle Strike";
      sha1 = "7a7568e39341b1bb218280ee05c2b37c273317b5";
    };
    urban = {
      enable = withUrban;
      title = "Urban Strike";
      sha1 = "897a8f6a08d6d7d6e5316f8047532b3e4603e705";
    };
  };

  games = lib.filterAttrs (_: game: game.enable) allGames;
  gameIds = lib.attrNames games;

  romMessage = id: game: ''
    strike-hd is generated from the original Genesis ROMs, which you have to
    provide. Missing: ${game.title} (USA/Europe), unzipped raw dump, SHA-1
      ${game.sha1}

    Name it ${id}_strike.bin and add it to the Nix store:
      nix-store --add-fixed sha1 ${id}_strike.bin

    Or build without this game:
      strike-hd.override { with${lib.toSentenceCase id} = false; }
  '';

  roms = lib.mapAttrs (
    id: game:
    requireFile {
      name = "${id}_strike.bin";
      inherit (game) sha1;
      message = romMessage id game;
    }
  ) games;
in
assert lib.assertMsg (games != { }) "strike-hd: enable at least one game";
stdenv.mkDerivation (finalAttrs: {
  pname = "strike-hd";
  version = "1.0.0";

  src = fetchFromGitHub {
    owner = "Icedomega13";
    repo = "StrikeHDCollection";
    tag = "v${finalAttrs.version}";
    hash = "sha256-IKspER2b8utPaUJsPAVXuAr6t4B8sSC2+KN7FxnIcEE=";
  };

  strictDeps = true;

  nativeBuildInputs = [
    cmake
    ninja
    (python3.withPackages (ps: [ ps.capstone ]))
    makeWrapper
    copyDesktopItems
  ];

  buildInputs = [
    sdl3
  ];

  cmakeFlags = [
    (lib.cmakeBool "DS_SYSTEM_SDL" true)
    (lib.cmakeBool "DS_BUILD_TESTS" false)
  ];

  # Limit the collection to the enabled games.
  postPatch = ''
    substituteInPlace CMakeLists.txt \
      --replace-fail 'set(DS_GAMES desert jungle urban)' \
                     'set(DS_GAMES ${toString gameIds})'
    substituteInPlace games/registry.c \
      --replace-fail '{ &game_desert, &game_jungle, &game_urban }' \
                     '{ ${lib.concatMapStringsSep ", " (id: "&game_${id}") gameIds} }'
  '';

  # The tools check the ROMs' SHA-1 themselves.
  preConfigure = lib.concatStrings (
    lib.mapAttrsToList (id: rom: ''
      echo "recompiling ${id}"
      ln -s ${rom} rom/${id}_strike.bin
      python3 tools/trace.py --game ${id}
      python3 tools/recomp.py --game ${id}
    '') roms
  );

  desktopItems = [
    (makeDesktopItem {
      name = "strike-hd";
      desktopName = "Strike Collection HD";
      genericName = "Helicopter action game";
      comment = "Desert Strike, Jungle Strike and Urban Strike, recompiled for PC";
      exec = "strike-hd";
      icon = "strike-hd";
      startupWMClass = "strike-hd";
      keywords = [
        "desert strike"
        "jungle strike"
        "urban strike"
      ];
      categories = [
        "Game"
        "ActionGame"
      ];
    })
  ];

  # Upstream has no install rules. The game looks for roms/ and hdpack_xbrz
  # beside its binary.
  installPhase = ''
    runHook preInstall

    install -Dm755 -t "$out/lib/strike-hd" StrikeCollectionHD hdpack_xbrz
    mkdir "$out/lib/strike-hd/roms"
    ${lib.concatStrings (
      lib.mapAttrsToList (id: rom: ''
        ln -s ${rom} "$out/lib/strike-hd/roms/${id}.bin"
      '') roms
    )}
    makeWrapper "$out/lib/strike-hd/StrikeCollectionHD" "$out/bin/strike-hd" \
      --set-default SDL_APP_ID strike-hd

    install -Dm644 ../res/icon_256.png "$out/share/icons/hicolor/256x256/apps/strike-hd.png"
    install -Dm644 -t "$out/share/doc/strike-hd" ../LICENSE ../README.md
    install -Dm644 ../tools/xbrz/License.txt "$out/share/doc/strike-hd/LICENSE.xbrz"

    runHook postInstall
  '';

  # Contains the games' code: build locally only.
  allowSubstitutes = false;

  # CI skips packages with this set, it has no ROMs.
  passthru.needsUserFiles = true;

  meta = {
    description = "Desert Strike, Jungle Strike and Urban Strike recompiled from the Genesis ROMs (needs your own ROMs to build)";
    homepage = "https://github.com/Icedomega13/StrikeHDCollection";
    changelog = "https://github.com/Icedomega13/StrikeHDCollection/releases/tag/v${finalAttrs.version}";
    license = with lib.licenses; [
      mit
      bsd3 # ymfm
      ofl # Chakra Petch
      gpl3Only # xBRZ, separate program hdpack_xbrz
      unfree # the recompiled games
    ];
    platforms = lib.platforms.linux;
    hydraPlatforms = [ ];
    mainProgram = "strike-hd";
  };
})
