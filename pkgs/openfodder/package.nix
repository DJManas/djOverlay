# OpenFodder/openfodder -- open-source engine for Cannon Fodder 1 and 2.
#
# Playable out of the box with the bundled magazine demos (Amiga Format,
# PC Format, ...). For the full games copy the retail data into
# ~/.local/share/OpenFodder/Data/<version>/ (e.g. Dos_CD gets CF_ENG.DAT from
# the CD or a GOG install; see upstream INSTALL.md for Amiga/CD32), then run
# `openfodder`.
#
# The engine searches cwd, XDG_DATA_HOME, XDG_DATA_DIRS and ~/.local/share
# for OpenFodder/Data, needs each game version's files together in one
# directory, and writes saves to the first match and openfodder.ini to cwd.
# So the shipped data lives outside share/OpenFodder (a profile's share/ is
# in XDG_DATA_DIRS, saves would land in the store), and the `openfodder`
# wrapper keeps a per-user copy and runs the game from there (refreshed
# after each package update; retail files and saves are left alone).
{
  lib,
  stdenv,
  fetchFromGitHub,
  cmake,
  runtimeShell,
  coreutils,
  util-linux,
  SDL2,
  SDL2_mixer,
}:

stdenv.mkDerivation (finalAttrs: {
  pname = "openfodder";
  version = "2.0.0";

  # The Run submodule (OpenFodder/data) holds the campaign definitions and
  # the demo data the engine needs.
  src = fetchFromGitHub {
    owner = "OpenFodder";
    repo = "openfodder";
    tag = finalAttrs.version;
    fetchSubmodules = true;
    hash = "sha256-bSb/8259XNBYVjIMoGQWftNZ7Q3STbOzPlwlcfQK6B8=";
  };

  nativeBuildInputs = [
    cmake
  ];

  buildInputs = [
    SDL2
    SDL2_mixer
  ];

  # Without git the version string falls back to "deadbeef".
  postPatch = ''
    substituteInPlace CMakeLists.txt \
      --replace-fail '"deadbeef"' '"${finalAttrs.version}"'
  '';

  # Upstream's CMake has no install rules.
  installPhase = ''
    runHook preInstall

    install -Dm755 openfodder "$out/libexec/openfodder/openfodder"
    mkdir -p "$out/share/openfodder"
    cp -r ../Run "$out/share/openfodder/data"
    rm "$out/share/openfodder/data/README.md" "$out/share/openfodder/data/.gitmodules"
    rm -r "$out/share/openfodder/data/Scripts/.vscode"
    install -Dm644 ../openfodder.ini.example "$out/share/openfodder/data/openfodder.ini.example"

    install -Dm755 /dev/stdin "$out/bin/openfodder" <<'SCRIPT'
    #!@shell@
    set -eu
    export PATH="@coreutils@:$PATH"
    dataDir="''${XDG_DATA_HOME:-$HOME/.local/share}/OpenFodder"
    stamp="$dataDir/.nix-package"
    mkdir -p "$dataDir"
    (
      "@flock@" 9
      if [ "$(cat "$stamp" 2>/dev/null || true)" != "@out@" ]; then
        rm -f "$stamp"
        cp -rT --no-preserve=mode "@out@/share/openfodder/data" "$dataDir"
        echo "@out@" > "$stamp"
      fi
    ) 9>>"$dataDir/.nix-refresh.lock"
    cd "$dataDir"
    exec "@out@/libexec/openfodder/openfodder" "$@"
    SCRIPT
    substituteInPlace "$out/bin/openfodder" \
      --replace-fail '@shell@' '${runtimeShell}' \
      --replace-fail '@coreutils@' '${lib.makeBinPath [ coreutils ]}' \
      --replace-fail '@flock@' '${lib.getExe' util-linux "flock"}' \
      --replace-fail '@out@' "$out"

    install -Dm644 ../FreeDesktop/openfodder.desktop -t "$out/share/applications"
    install -Dm644 ../FreeDesktop/openfodder.png -t "$out/share/icons/hicolor/128x128/apps"
    install -Dm644 ../FreeDesktop/openfodder.appdata.xml -t "$out/share/metainfo"

    runHook postInstall
  '';

  meta = {
    description = "Open-source engine for Cannon Fodder 1 and 2 (bundled demos; full games need the original data)";
    homepage = "https://github.com/OpenFodder/openfodder";
    # Engine GPL-3.0; the bundled demo levels/graphics are the original
    # magazine-cover demos, redistributed by upstream without a license.
    license = with lib.licenses; [
      gpl3Plus
      unfreeRedistributable
    ];
    platforms = lib.platforms.linux;
    mainProgram = "openfodder";
  };
})
