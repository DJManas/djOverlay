# AliveTeam/alive_reversing -- R.E.L.I.V.E., open-source engine replacement
# for Oddworld: Abe's Oddysee (AO) and Abe's Exoddus (AE), reverse-engineered
# from the original games.
#
# Needs the original game (GOG or Steam). Start "Abe's Oddysee" / "Abe's
# Exoddus" from the menu (or `relive-ao` / `relive-ae`). The launchers look
# for the game in this order:
#   1. ~/.local/share/relive/ao (ae) -- copy the GOG/Steam game folder there
#   2. the Steam install in ~/.local/share/Steam/steamapps/common/
#   3. a folder picked once and remembered in
#      ~/.config/relive-ao/install_folder (relive-ae)
# The engine runs in that folder and writes its settings, saves and logs/
# there, so it must be writable.
# `relive` alone plays the game found in the current directory.
{
  lib,
  stdenv,
  fetchFromGitHub,
  cmake,
  copyDesktopItems,
  makeDesktopItem,
  sdl3,
  zenity,
}:

stdenv.mkDerivation (finalAttrs: {
  pname = "relive";
  version = "1.1.0";

  src = fetchFromGitHub {
    owner = "AliveTeam";
    repo = "alive_reversing";
    tag = "github-v${finalAttrs.version}";
    fetchSubmodules = true;
    hash = "sha256-3RtvDVfzvzYuiFh4ywBQ6E/S74FL22tQ1vrhu9fhM+4=";
  };

  nativeBuildInputs = [
    cmake
    copyDesktopItems
  ];

  buildInputs = [
    sdl3
  ];

  # Upstream's entries run from /usr/bin in a terminal and name the icon
  # with its extension. SDL_APP_ID (set by the launchers) is the window class.
  desktopItems = [
    (makeDesktopItem {
      name = "relive-ao";
      desktopName = "Oddworld: Abe's Oddysee";
      genericName = "R.E.L.I.V.E.";
      comment = "Abe's Oddysee on the R.E.L.I.V.E. engine";
      exec = "relive-ao";
      icon = "relive";
      startupWMClass = "relive-ao";
      keywords = [
        "oddworld"
        "abe"
        "relive"
      ];
      categories = [
        "Game"
        "ActionGame"
      ];
    })
    (makeDesktopItem {
      name = "relive-ae";
      desktopName = "Oddworld: Abe's Exoddus";
      genericName = "R.E.L.I.V.E.";
      comment = "Abe's Exoddus on the R.E.L.I.V.E. engine";
      exec = "relive-ae";
      icon = "relive";
      startupWMClass = "relive-ae";
      keywords = [
        "oddworld"
        "abe"
        "relive"
      ];
      categories = [
        "Game"
        "ActionGame"
      ];
    })
  ];

  # Launchers: call the engine and zenity by store path, own window class,
  # and try ~/.local/share/relive/<game> before upstream's Steam path and
  # folder picker (r1.lvl / ba.lvl: the files upstream's picker checks for).
  postInstall = ''
    rm "$out/share/applications/relive-ao.desktop" "$out/share/applications/relive-ae.desktop"
    for game in ao ae; do
      if [ "$game" = ao ]; then marker=r1.lvl; else marker=ba.lvl; fi
      substituteInPlace "$out/bin/relive-$game" \
        --replace-fail 'zenity ' '${lib.getExe zenity} ' \
        --replace-fail '  relive' "  exec $out/bin/relive"
      {
        echo "export SDL_APP_ID=relive-$game"
        echo "dataDir=\"\''${XDG_DATA_HOME:-\$HOME/.local/share}/relive/$game\""
        echo "if test -f \"\$dataDir/$marker\"; then"
        echo "  cd \"\$dataDir\""
        echo "  exec $out/bin/relive"
        echo "fi"
      } > launcher-head
      sed -i "1r launcher-head" "$out/bin/relive-$game"
    done
  '';

  meta = {
    description = "Open-source engine for Oddworld: Abe's Oddysee and Abe's Exoddus (needs the original games)";
    homepage = "https://aliveteam.github.io/";
    changelog = "https://github.com/AliveTeam/alive_reversing/releases/tag/github-v${finalAttrs.version}";
    # No license yet (upstream plans MIT); reverse-engineered game code.
    license = lib.licenses.unfree;
    platforms = lib.platforms.linux;
    mainProgram = "relive";
  };
})
