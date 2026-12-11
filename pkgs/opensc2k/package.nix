# OpenSC2K/OpenSC2K -- open-source remake of SimCity 2000 (Rust + Godot).
#
# Built like upstream's Linux release (tools/build_desktop_release.py): the
# Rust GDExtension libraries go into game/bin/, Godot imports the project and
# exports the "Linux" preset with the export template of nixpkgs' Godot 4.7.
# FluidSynth comes from nixpkgs instead of upstream's own 2.6.1 build (the
# audio library loads libfluidsynth.so.3 at run time); the FluidR3Mono
# SoundFont that upstream's Linux package includes sits beside the program.
#
# Needs the original game: on the first start choose Import Assets (or
# Settings > Import Data) and pick an installed SimCity 2000 folder (GOG:
# the installed game), extracted files or a mounted CD. Imported data,
# settings and cities are in ~/.local/share/godot/app_userdata/OpenSC2K.
# `opensc2k` runs on native Wayland in a Wayland session, else on X11.
{
  lib,
  stdenv,
  fetchFromGitHub,
  fetchurl,
  rustPlatform,
  cargo,
  rustc,
  godot_4_7,
  fluidsynth,
  copyDesktopItems,
  makeDesktopItem,
  runtimeShell,
}:

let
  godot = godot_4_7;
  # Pinned by upstream's tools/build_desktop_release.py (SOUNDFONT).
  soundfont = fetchurl {
    url = "https://raw.githubusercontent.com/musescore/MuseScore/v2.3.2/share/sound/FluidR3Mono_GM.sf3";
    hash = "sha256-z81m2J6DhoI0AOymSTSxT76nv0i6HwDSEYmvEmJ5TsI=";
  };
  modules = [
    "simulation"
    "rendering"
    "formats"
    "audio"
    "scripting"
  ];
in
stdenv.mkDerivation (finalAttrs: {
  pname = "opensc2k";
  version = "0.4.0";

  src = fetchFromGitHub {
    owner = "OpenSC2K";
    repo = "OpenSC2K";
    tag = "v${finalAttrs.version}";
    hash = "sha256-oozoSb5aJuTO+oMHoFWIhReT6yfgCKdROnka6jDWqIA=";
  };

  cargoRoot = "native";
  cargoDeps = rustPlatform.fetchCargoVendor {
    inherit (finalAttrs) pname version src;
    sourceRoot = "${finalAttrs.src.name}/native";
    hash = "sha256-u60+GZlyf4X2UNYlRlF3HKgHPbZIbaG0EHAg+HGVAd4=";
  };

  strictDeps = true;

  nativeBuildInputs = [
    rustPlatform.cargoSetupHook
    cargo
    rustc
    godot
    copyDesktopItems
  ];

  # Godot and the export template must be the version the project is made
  # for (config/features in project.godot).
  preConfigure = ''
    godotVersion="${lib.versions.majorMinor godot.version}"
    projectVersion=$(sed -n -E 's@config/features=PackedStringArray\("([0-9]+\.[0-9]+)"\)@\1@p' game/project.godot)
    if [ "$godotVersion" != "$projectVersion" ]; then
      echo "OpenSC2K needs Godot $projectVersion, nixpkgs has $godotVersion" >&2
      exit 1
    fi
  '';

  buildPhase = ''
    runHook preBuild

    # tools/build_native.py: the five GDExtension libraries into game/bin/
    (cd native && cargo build --release --frozen ${
      lib.concatMapStringsSep " " (m: "-p opensc2k_${m}") modules
    })
    for module in ${lib.concatStringsSep " " modules}; do
      install -Dm755 "native/target/release/libopensc2k_$module.so" \
        "game/bin/opensc2k_$module/linux-x86_64/libopensc2k_$module.so"
    done
    install -Dm755 "${lib.getLib fluidsynth}/lib/libfluidsynth.so.3" \
      game/bin/opensc2k_audio/linux-x86_64/libfluidsynth.so.3

    # tools/build_desktop_release.py: import single-threaded, then export
    export HOME=$(mktemp -d)
    mkdir -p "$HOME/.local/share/godot"
    ln -s "${godot.export-template}/share/godot/export_templates" "$HOME/.local/share/godot/"
    printf '\n[editor]\n\nimport/use_multiple_threads=false\n' >> game/project.godot
    godot --headless --audio-driver Dummy --path game --editor --import
    mkdir -p export
    godot --headless --audio-driver Dummy --path game --export-release Linux "$PWD/export/OpenSC2K.x86_64"

    runHook postBuild
  '';

  installPhase = ''
    runHook preInstall

    mkdir -p "$out/libexec/opensc2k" "$out/bin"
    cp -r export/. "$out/libexec/opensc2k/"
    install -Dm644 ${soundfont} "$out/libexec/opensc2k/FluidR3Mono_GM.sf3"
    # Godot uses X11 unless told otherwise (XWayland in a Wayland session).
    # Native Wayland when the session has it; an explicit --display-driver
    # on the command line wins.
    install -Dm755 /dev/stdin "$out/bin/opensc2k" <<'SCRIPT'
    #!@shell@
    driver=()
    if [ -n "''${WAYLAND_DISPLAY:-}" ]; then
      driver=(--display-driver wayland)
      for arg in "$@"; do
        case "$arg" in
          --display-driver | --display-driver=*) driver=() ;;
        esac
      done
    fi
    exec "@out@/libexec/opensc2k/OpenSC2K.x86_64" "''${driver[@]}" "$@"
    SCRIPT
    substituteInPlace "$out/bin/opensc2k" \
      --replace-fail '@shell@' '${runtimeShell}' \
      --replace-fail '@out@' "$out"
    install -Dm644 game/assets/icons/OpenSC2K.png "$out/share/icons/hicolor/256x256/apps/opensc2k.png"
    mkdir -p "$out/share/doc/opensc2k"
    cp -r LICENSE THIRD_PARTY_NOTICES.md game/assets/licenses "$out/share/doc/opensc2k/"

    runHook postInstall
  '';

  desktopItems = [
    (makeDesktopItem {
      name = "opensc2k";
      desktopName = "OpenSC2K";
      comment = "Remake of SimCity 2000";
      exec = "opensc2k";
      icon = "opensc2k";
      keywords = [
        "simcity"
        "city"
      ];
      categories = [
        "Game"
        "Simulation"
      ];
    })
  ];

  meta = {
    description = "Open-source remake of SimCity 2000 in Rust and Godot (needs the original game data)";
    homepage = "https://github.com/OpenSC2K/OpenSC2K";
    changelog = "https://github.com/OpenSC2K/OpenSC2K/releases/tag/v${finalAttrs.version}";
    license = with lib.licenses; [
      mit
      # Rajdhani and other bundled fonts
      ofl
      # FluidSynth
      lgpl21Plus
    ];
    platforms = [
      "x86_64-linux"
    ];
    mainProgram = "opensc2k";
  };
})
