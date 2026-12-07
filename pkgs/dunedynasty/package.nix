# gameflorist/dunedynasty -- remaster of Dune II on the reverse-engineered
# OpenDUNE engine (continuation of the abandoned SourceForge project).
#
# Needs the original game: copy the Dune II 1.07eu .PAK files (see
# data/FILELIST.TXT for the list and md5 sums) into
# ~/.local/share/dunedynasty/data/, then run `dunedynasty`.
#
# The game reads its shipped files (campaigns, music sets, gfx) from the
# same directory as DUNE.PAK, so -- like upstream's Flatpak launcher -- the
# `dunedynasty` wrapper keeps a per-user copy of share/dunedynasty in
# ~/.local/share/dunedynasty, refreshed after each package update. Files
# the user added (the .PAK files, extra music packs) are left alone.
# Settings and saves are in ~/.config/dunedynasty.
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
  findutils,
  util-linux,
  allegro5,
  alsa-lib,
  enet,
  fluidsynth,
  libmad,
  libGL,
}:

stdenv.mkDerivation (finalAttrs: {
  pname = "dunedynasty";
  version = "1.6.4";

  src = fetchFromGitHub {
    owner = "gameflorist";
    repo = "dunedynasty";
    tag = "v${finalAttrs.version}";
    hash = "sha256-1c6uXLouqY0IpvPih6Kw+OKQg3A/qhGRhqEKh4FSJMw=";
  };

  nativeBuildInputs = [
    cmake
    pkg-config
    copyDesktopItems
  ];

  buildInputs = [
    allegro5
    alsa-lib
    enet
    fluidsynth
    libmad
    libGL
  ];

  # Music set names passed as the format string (still so on master): an
  # error with Nix's -Werror=format-security hardening.
  postPatch = ''
    substituteInPlace src/newui/menu_extras.c \
      --replace-fail 'sizeof(si->text), g_table_music_set[availableSets[i]].name)' \
        'sizeof(si->text), "%s", g_table_music_set[availableSets[i]].name)' \
      --replace-fail 'sizeof(si->text), g_table_music_set[unavailableSets[i]].name)' \
        'sizeof(si->text), "%s", g_table_music_set[unavailableSets[i]].name)'
  '';

  # Upstream's entry starts the Flatpak launcher and names the icon with
  # its .png extension.
  desktopItems = [
    (makeDesktopItem {
      name = "dunedynasty";
      desktopName = "Dune Dynasty";
      comment = "Remaster of the real-time strategy game Dune II";
      exec = "dunedynasty";
      icon = "dunedynasty";
      startupWMClass = "dunedynasty";
      keywords = [
        "Dune"
      ];
      categories = [
        "Game"
        "StrategyGame"
      ];
    })
  ];

  # Upstream's install() puts docs in $out/doc and ships its Flatpak
  # launcher (hardcoded /app paths) and desktop entry; replace those.
  postInstall = ''
    rm "$out/bin/dunedynasty-launcher" "$out/share/applications/io.github.gameflorist.dunedynasty.desktop"
    mkdir -p "$out/share/doc" "$out/libexec/dunedynasty"
    mv "$out/doc/dunedynasty-${finalAttrs.version}" "$out/share/doc/dunedynasty"
    rmdir "$out/doc"
    mv "$out/share/icons/hicolor/512x512/apps/io.github.gameflorist.dunedynasty.png" \
      "$out/share/icons/hicolor/512x512/apps/dunedynasty.png"
    mv "$out/bin/dunedynasty" "$out/libexec/dunedynasty/dunedynasty"

    install -Dm755 /dev/stdin "$out/bin/dunedynasty" <<'SCRIPT'
    #!@shell@
    set -eu
    export PATH="@coreutils@:$PATH"
    dataDir="''${XDG_DATA_HOME:-$HOME/.local/share}/dunedynasty"
    stamp="$dataDir/.nix-package"
    mkdir -p "$dataDir/data"
    # Check the stamp under the same lock as the refresh, then release it
    # before starting the game.
    (
      "@flock@" 9
      if [ "$(cat "$stamp" 2>/dev/null || true)" != "@out@" ]; then
        rm -f "$stamp"
        cp -rT --no-preserve=mode "@out@/share/dunedynasty" "$dataDir"
        echo "@out@" > "$stamp"
      fi
    ) 9>>"$dataDir/.nix-refresh.lock"
    if [ -z "$("@find@" "$dataDir/data" -maxdepth 1 -iname dune.pak -print -quit)" ]; then
      echo "dunedynasty: copy the Dune II 1.07eu .PAK files into $dataDir/data first" >&2
      echo "             (list and md5 sums: $dataDir/data/FILELIST.TXT)" >&2
      exit 1
    fi
    exec "@out@/libexec/dunedynasty/dunedynasty" "$@"
    SCRIPT
    substituteInPlace "$out/bin/dunedynasty" \
      --replace-fail '@shell@' '${runtimeShell}' \
      --replace-fail '@coreutils@' '${lib.makeBinPath [ coreutils ]}' \
      --replace-fail '@find@' '${lib.getExe findutils}' \
      --replace-fail '@flock@' '${lib.getExe' util-linux "flock"}' \
      --replace-fail '@out@' "$out"
  '';

  meta = {
    description = "Remaster of Dune II on the OpenDUNE engine (needs the original game data)";
    homepage = "https://github.com/gameflorist/dunedynasty";
    license = lib.licenses.gpl2Plus;
    platforms = lib.platforms.linux;
    mainProgram = "dunedynasty";
  };
})
