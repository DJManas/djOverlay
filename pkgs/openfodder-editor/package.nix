# OpenFodder/editor -- campaign and map editor for Open Fodder / Cannon Fodder.
# Its last release (2.0, 2018) is a Windows-only zip, so this pins master.
#
# The editor compiles the engine in from its own submodule (pinned by the
# editor, newer than the `openfodder` package's 2.0.0 release), and needs
# game data: run `openfodder` once (bundled demos) or install the retail
# data as described there.
#
# The `openfodder-editor` wrapper runs in the same ~/.local/share/OpenFodder
# as the game, because "Play map" writes the map to the first data directory
# (cwd) and starts `openfodder` from PATH with only the map's name. The
# editor's own Campaigns/Scripts are added via XDG_DATA_DIRS, so it also
# starts before the game has populated that directory.
{
  lib,
  stdenv,
  fetchFromGitHub,
  cmake,
  pkg-config,
  qt6,
  copyDesktopItems,
  makeDesktopItem,
  sdl3,
  sdl3-mixer,
  curl,
  runtimeShell,
}:

stdenv.mkDerivation (finalAttrs: {
  pname = "openfodder-editor";
  version = "2.0-unstable-2026-12-12";

  # Submodules: the engine (Dependencies/OpenFodder) and its Run data.
  src = fetchFromGitHub {
    owner = "OpenFodder";
    repo = "editor";
    rev = "e640e6f6a04d4d058ff80df60efa579f8e97a1d3";
    fetchSubmodules = true;
    hash = "sha256-E+Y81ODaRNS8n86gTE5dUggmDJ9LM3WrYw47+MaKzV0=";
  };

  nativeBuildInputs = [
    cmake
    pkg-config
    qt6.wrapQtAppsHook
    copyDesktopItems
  ];

  buildInputs = [
    qt6.qtbase
    sdl3
    sdl3-mixer
    curl
  ];

  # The editor always opens the retail "Cannon Fodder" campaign at startup
  # and segfaults (null game version) when only the bundled demos are
  # installed; tell the user instead.
  postPatch = ''
    substituteInPlace Source/OFED.cpp \
      --replace-fail '    if (!g_Fodder->Campaign_Load("Cannon Fodder")) {' \
        '    if (!g_Fodder->mVersions->GetForCampaign("Cannon Fodder", g_Fodder->mParams->mDefaultPlatform)) {
            QMessageBox::critical(nullptr, "Open Fodder Editor",
                "The editor needs the retail Cannon Fodder data (the demos are not enough).\n"
                "Copy it into ~/.local/share/OpenFodder/Data/, see the openfodder package.");
            exit(1);
        }
    if (!g_Fodder->Campaign_Load("Cannon Fodder")) {'
  '';

  desktopItems = [
    (makeDesktopItem {
      name = "openfodder-editor";
      desktopName = "Open Fodder Editor";
      comment = "Campaign and map editor for Open Fodder";
      exec = "openfodder-editor";
      icon = "openfodder-editor";
      categories = [
        "Game"
        "ActionGame"
      ];
    })
  ];

  # Upstream's CMake has no install rules; the build puts the binary and
  # the matching Campaigns/Scripts into the source tree's Run/.
  installPhase = ''
    runHook preInstall

    install -Dm755 ../Run/editor "$out/libexec/openfodder-editor/editor"
    root="$out/share/openfodder-editor/OpenFodder"
    mkdir -p "$root/Data"
    cp -r ../Run/Campaigns ../Run/Scripts ../Run/about.png "$root/"
    rm -r "$root/Scripts/.vscode"

    install -Dm755 /dev/stdin "$out/bin/openfodder-editor" <<'SCRIPT'
    #!@shell@
    set -eu
    dataDir="''${XDG_DATA_HOME:-$HOME/.local/share}/OpenFodder"
    mkdir -p "$dataDir/Data"
    export XDG_DATA_DIRS="@out@/share/openfodder-editor''${XDG_DATA_DIRS:+:$XDG_DATA_DIRS}"
    cd "$dataDir"
    exec "@out@/libexec/openfodder-editor/editor" "$@"
    SCRIPT
    substituteInPlace "$out/bin/openfodder-editor" \
      --replace-fail '@shell@' '${runtimeShell}' \
      --replace-fail '@out@' "$out"

    install -Dm644 ../Dependencies/OpenFodder/FreeDesktop/openfodder.png \
      "$out/share/icons/hicolor/128x128/apps/openfodder-editor.png"

    runHook postInstall
  '';

  meta = {
    description = "Campaign and map editor for Open Fodder (master snapshot; needs Open Fodder's game data)";
    homepage = "https://github.com/OpenFodder/editor";
    # The repository has no LICENSE file; it compiles in the GPL-3.0+
    # engine and its own sources carry the same header where they have one.
    license = lib.licenses.gpl3Plus;
    platforms = lib.platforms.linux;
    mainProgram = "openfodder-editor";
  };
})
