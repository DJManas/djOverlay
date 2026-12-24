# LostArtefacts/TRX -- open-source engine for Tomb Raider I, II and III and
# their expansions (Unfinished Business, The Golden Mask, The Lost Artifact).
# Named trx-tombraider: nixpkgs' `trx` is an unrelated audio streaming tool.
#
# The engine is built from source; upstream's shipped data (cfg/, games/,
# modules/, scripts/ -- the release adds images, level fixes and the free
# TR1 demo and TR2 Golden Mask levels, downloaded from unversioned URLs by
# tools/download_assets) is taken from the matching release zip.
#
# TRX wants its shipped files and the original game files in the same
# games/ tree, and its own settings next to the shipped cfg/ files. The
# `TRX` wrapper therefore keeps per-user trees of symlinks to the shipped
# files, refreshed after each package update:
#   ~/.local/share/trx/games/<id>/  shipped files + the original game files
#                                   (e.g. games/tr1/data/*.PHD, fmv/, music/,
#                                   see INSTALLING.md upstream)
#   ~/.config/trx/                  shipped cfg/ + TRX's own settings
#   ~/.local/share/trx/saves, screenshots; ~/.cache/trx
# Files the user adds are left alone. `TRX --mod tr2` etc. picks the game;
# without it TRX starts the one played last.
{
  lib,
  stdenv,
  fetchFromGitHub,
  fetchzip,
  meson,
  ninja,
  pkg-config,
  python3,
  copyDesktopItems,
  makeDesktopItem,
  runtimeShell,
  coreutils,
  findutils,
  util-linux,
  ffmpeg,
  SDL2,
  glew,
  libGL,
  lua5_4,
  pcre2,
  uthash,
  zlib,
}:

let
  mods = [
    {
      id = "tr1";
      name = "Tomb Raider";
    }
    {
      id = "tr1-ub";
      name = "Tomb Raider: Unfinished Business";
    }
    {
      id = "tr2";
      name = "Tomb Raider II";
    }
    {
      id = "tr2-gm";
      name = "Tomb Raider II: The Golden Mask";
    }
    {
      id = "tr3";
      name = "Tomb Raider III";
    }
    {
      id = "tr3-la";
      name = "Tomb Raider III: The Lost Artifact";
    }
    {
      id = "tr1-demo-pc";
      name = "Tomb Raider (PC demo)";
    }
  ];
in
stdenv.mkDerivation (finalAttrs: {
  pname = "trx-tombraider";
  version = "1.13";

  src = fetchFromGitHub {
    owner = "LostArtefacts";
    repo = "TRX";
    tag = "trx-${finalAttrs.version}";
    hash = "sha256-nv28SdD9qeboRTuFeAHSnp3ij1cIkVXb3thR9RH+/JM=";
  };

  # Upstream's Linux release of the same version: its data, not its binary.
  release = fetchzip {
    url = "https://github.com/LostArtefacts/TRX/releases/download/trx-${finalAttrs.version}/TRX-${finalAttrs.version}-Linux.zip";
    stripRoot = false;
    hash = "sha256-7wYkXnnhhxVoNd20wbQ8MB8I2hKvRfMY6QnUnGta55A=";
  };

  sourceRoot = "${finalAttrs.src.name}/src";

  strictDeps = true;

  nativeBuildInputs = [
    meson
    ninja
    pkg-config
    python3
    copyDesktopItems
  ];

  buildInputs = [
    ffmpeg
    SDL2
    glew
    libGL
    lua5_4
    pcre2
    uthash
    zlib
  ];

  mesonFlags = [
    (lib.mesonBool "staticdeps" false)
    (lib.mesonOption "trx_version" finalAttrs.version)
  ];

  postPatch = ''
    patchShebangs ../tools
  '';

  desktopItems = [
    (makeDesktopItem {
      name = "trx-tombraider";
      desktopName = "TRX";
      genericName = "Tomb Raider";
      comment = "Tomb Raider I-III on the TRX engine (the game played last)";
      exec = "TRX";
      icon = "trx-tombraider";
      keywords = [
        "tomb"
        "raider"
        "lara"
      ];
      categories = [
        "Game"
        "ActionGame"
      ];
      # Numbered ids: the actions are listed in id order.
      actions = lib.listToAttrs (
        lib.imap1 (i: mod: {
          name = "game${toString i}";
          value = {
            name = mod.name;
            exec = "TRX --mod ${mod.id}";
          };
        }) mods
      );
    })
  ];

  # Upstream installs only the binary; the shipped data comes from the
  # release zip (same version).
  postInstall = ''
    mkdir -p "$out/libexec/trx" "$out/share/trx"
    mv "$out/bin/TRX" "$out/libexec/trx/TRX"
    cp -r ${finalAttrs.release}/{cfg,games,modules,scripts} "$out/share/trx/"
    install -Dm644 ../../data/trx/icon.png "$out/share/icons/hicolor/256x256/apps/trx-tombraider.png"
    install -Dm644 ../../COPYING.md "$out/share/doc/trx-tombraider/COPYING.md"

    install -Dm755 /dev/stdin "$out/bin/TRX" <<'SCRIPT'
    #!@shell@
    set -eu
    export PATH="@path@:$PATH"
    share="@out@/share/trx"
    dataDir="''${XDG_DATA_HOME:-$HOME/.local/share}/trx"
    configDir="''${XDG_CONFIG_HOME:-$HOME/.config}/trx"
    cacheDir="''${XDG_CACHE_HOME:-$HOME/.cache}/trx"
    mkdir -p "$dataDir/games" "$dataDir/saves" "$dataDir/screenshots" "$configDir" "$cacheDir"
    # Symlinks to the shipped files, renewed when the package changes:
    # links into an older package are removed, then the missing ones added
    # (-n: a user's file of the same name wins).
    (
      flock 9
      if [ "$(cat "$dataDir/.nix-package" 2>/dev/null || true)" != "@out@" ]; then
        for tree in "$share/games:$dataDir/games" "$share/cfg:$configDir"; do
          from="''${tree%%:*}"
          to="''${tree#*:}"
          find "$to" -type l -lname '/nix/store/*' ! -lname "@out@/*" -delete
          cp -rsnT "$from" "$to"
          # The new directories take the store's read-only mode.
          find "$to" -type d ! -perm -u+w -exec chmod u+w {} +
        done
        echo "@out@" > "$dataDir/.nix-package"
      fi
    ) 9>>"$dataDir/.nix-refresh.lock"
    export TRX_DIR="$share"
    export TRX_GAMES_DIR="$dataDir/games"
    export TRX_CONFIG_DIR="$configDir"
    export TRX_SAVES_DIR="$dataDir/saves"
    export TRX_SCREENSHOTS_DIR="$dataDir/screenshots"
    export TRX_CACHE_DIR="$cacheDir"
    exec "@out@/libexec/trx/TRX" "$@"
    SCRIPT
    substituteInPlace "$out/bin/TRX" \
      --replace-fail '@shell@' '${runtimeShell}' \
      --replace-fail '@path@' '${
        lib.makeBinPath [
          coreutils
          findutils
          util-linux
        ]
      }' \
      --replace-fail '@out@' "$out"
  '';

  # `nix run .#update` renews the hash of `release` too.
  passthru.versionedSources = [
    "release"
  ];

  meta = {
    description = "Open-source engine for Tomb Raider I, II and III (needs the original game data)";
    homepage = "https://github.com/LostArtefacts/TRX";
    changelog = "https://github.com/LostArtefacts/TRX/releases/tag/trx-${finalAttrs.version}";
    license = with lib.licenses; [
      gpl3Only
      # Shipped game images and the TR1 demo / TR2 Golden Mask levels
      unfreeRedistributable
    ];
    platforms = lib.platforms.linux;
    mainProgram = "TRX";
  };
})
