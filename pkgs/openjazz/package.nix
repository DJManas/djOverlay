# AlisterT/openjazz -- open-source engine for Jazz Jackrabbit (episode 1,
# Holiday Hare, Christmas Edition; the shareware version works too).
#
# Needs the original game data. Two launchers (menu entries and commands),
# because a standalone Holiday Hare release shares file names (MENU.000,
# PANEL.000, SOUNDS.000, fonts) with Jazz Jackrabbit and can't go in the same
# folder:
#   Jazz Jackrabbit  `OpenJazz`     ~/.local/share/openjazz/
#   Holiday Hare     `openjazz-hh`  ~/.local/share/openjazz-hh/
# Neither folder is created automatically. `OpenJazz <dir>` plays from any
# other folder. Without data the game shows its own error dialog. Settings
# (shared by both) go to ~/.config/openjazz.
{
  lib,
  stdenv,
  fetchFromGitHub,
  cmake,
  asciidoctor,
  copyDesktopItems,
  makeDesktopItem,
  makeWrapper,
  runtimeShell,
  SDL2,
}:

stdenv.mkDerivation (finalAttrs: {
  pname = "openjazz";
  version = "20260301";

  src = fetchFromGitHub {
    owner = "AlisterT";
    repo = "openjazz";
    tag = finalAttrs.version;
    hash = "sha256-jvZwaGG6DFY5VnBNqigGAebeHE2mSeC/pwVA+/z6ajM=";
  };

  nativeBuildInputs = [
    cmake
    # Builds the OpenJazz(6) manual page.
    asciidoctor
    copyDesktopItems
    makeWrapper
  ];

  buildInputs = [
    SDL2
  ];

  # "built on <date>" in --version and the log: CMake takes it from
  # SOURCE_DATE_EPOCH, which is 1980-01-01 for GitHub sources. Use the
  # release date the version is named after (YYYYMMDD) instead.
  postPatch =
    let
      v = finalAttrs.version;
      releaseDate = "${lib.substring 0 4 v}-${lib.substring 4 2 v}-${lib.substring 6 2 v}";
    in
    ''
      substituteInPlace CMakeLists.txt \
        --replace-fail 'string(TIMESTAMP OJ_DATE "%Y-%m-%d")' 'set(OJ_DATE "${releaseDate}")'
    ''
    # The engine writes openjazz.log into whatever directory it is started
    # from (the home directory from a desktop launcher). Log to the terminal
    # only; `OpenJazz --verbose=debug 2>log.txt` gives the same detail.
    + ''
      substituteInPlace src/io/log.cpp \
        --replace-fail 'logfile = fopen("openjazz.log", "w");' 'logfile = nullptr;'
    '';

  # Replace upstream's single entry. SDL_APP_ID (set by the wrappers below)
  # becomes the window class, so each launcher gets its own taskbar entry.
  desktopItems = [
    (makeDesktopItem {
      name = "openjazz";
      desktopName = "Jazz Jackrabbit";
      genericName = "OpenJazz";
      comment = "Jazz Jackrabbit on the OpenJazz engine";
      exec = "OpenJazz";
      icon = "OpenJazz";
      startupWMClass = "openjazz";
      keywords = [
        "jazz"
        "jackrabbit"
        "openjazz"
      ];
      categories = [
        "Game"
        "ActionGame"
      ];
    })
    (makeDesktopItem {
      name = "openjazz-hh";
      desktopName = "Jazz Jackrabbit: Holiday Hare";
      genericName = "OpenJazz";
      comment = "Jazz Jackrabbit Holiday Hare on the OpenJazz engine";
      exec = "openjazz-hh";
      icon = "OpenJazz";
      startupWMClass = "openjazz-hh";
      keywords = [
        "jazz"
        "jackrabbit"
        "holiday"
        "hare"
        "christmas"
        "openjazz"
      ];
      categories = [
        "Game"
        "ActionGame"
      ];
    })
  ];

  # openjazz-hh: the engine looks for each file in the current directory,
  # then the folder given on the command line, then
  # $XDG_DATA_HOME/openjazz. Pointing XDG_DATA_HOME at an empty path stops
  # Holiday Hare from quietly picking up Jazz Jackrabbit's files (the engine
  # ignores unreadable paths); only the data path uses it.
  postInstall = ''
    rm "$out/share/applications/OpenJazz.desktop"
    wrapProgram "$out/bin/OpenJazz" --set-default SDL_APP_ID openjazz

    install -Dm755 /dev/stdin "$out/bin/openjazz-hh" <<'SCRIPT'
    #!@shell@
    dataDir="''${XDG_DATA_HOME:-$HOME/.local/share}/openjazz-hh"
    export SDL_APP_ID=openjazz-hh
    XDG_DATA_HOME=/var/empty/openjazz-hh exec "@out@/bin/OpenJazz" "$@" -- "$dataDir"
    SCRIPT
    substituteInPlace "$out/bin/openjazz-hh" \
      --replace-fail '@shell@' '${runtimeShell}' \
      --replace-fail '@out@' "$out"
  '';

  meta = {
    description = "Open-source engine for Jazz Jackrabbit (needs the original game data)";
    homepage = "https://github.com/AlisterT/openjazz";
    changelog = "https://github.com/AlisterT/openjazz/releases/tag/${finalAttrs.version}";
    license = lib.licenses.gpl2Plus;
    platforms = lib.platforms.linux;
    mainProgram = "OpenJazz";
  };
})
