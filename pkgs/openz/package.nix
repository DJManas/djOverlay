# playopenz/OpenZ -- fan-made 3D remake of Z (The Bitmap Brothers, 1996).
# Made in Unity: the GitHub repo only has the C# scripts (the Unity project
# needs the proprietary editor to build), so this repackages the official
# prebuilt Linux release (experimental, says upstream), shipped as one
# .tar.xz cut into parts.
#
# Settings, saves and Player.log live in ~/.config/unity3d/OpenZ/OpenZ/, so
# running straight from the read-only store works.
{
  lib,
  stdenv,
  fetchurl,
  autoPatchelfHook,
  makeWrapper,
  copyDesktopItems,
  makeDesktopItem,
  writeShellApplication,
  coreutils,
  curl,
  gnugrep,
  gnused,
  jq,
  zlib,
  cairo,
  pango,
  glib,
  dbus,
  alsa-lib,
  libGL,
  libpulseaudio,
  libX11,
  libXcursor,
  libXext,
  libXi,
  libXinerama,
  libXrandr,
  libXScrnSaver,
  libXxf86vm,
  libxkbcommon,
  udev,
  vulkan-loader,
  wayland,
}:

let
  # One per part, in order; written by update.sh.
  partHashes = [
    "sha256-2+Iybi0iPLg0tvOggKe/L9A0WF27/TEK+fqXHoJ57kM="
    "sha256-4vioo2KL67IHV7O+Ct5wjQqz/Fpbm4ym+FX0JsqrGGs="
    "sha256-UJWHKDeA9vzVlQaIUs8wMUnwUIgRJ0nmlwL1lkoyO0g="
  ];

  # Unity dlopen()s these at runtime instead of linking them, so
  # autoPatchelfHook can't see them; added to RPATH via runtimeDependencies.
  runtimeLibs = [
    alsa-lib
    libGL
    libpulseaudio
    libX11
    libXcursor
    libXext
    libXi
    libXinerama
    libXrandr
    libXScrnSaver
    libXxf86vm
    libxkbcommon
    udev
    vulkan-loader
    wayland
  ];
in
stdenv.mkDerivation (finalAttrs: {
  pname = "openz";
  version = "1.7.1";

  srcs = lib.imap1 (
    i: hash:
    fetchurl {
      url = "https://github.com/playopenz/OpenZ/releases/download/v${finalAttrs.version}/${finalAttrs.sourceRoot}_part${toString i}_of_${toString (lib.length partHashes)}.tar.xz";
      inherit hash;
    }
  ) partHashes;
  sourceRoot = "OpenZ_${finalAttrs.version}_linux";

  # The parts are pieces of a single archive, not archives of their own.
  unpackPhase = ''
    runHook preUnpack
    cat $srcs | xz -dc | tar -xf -
    chmod -R u+w "$sourceRoot"
    runHook postUnpack
  '';

  nativeBuildInputs = [
    autoPatchelfHook
    makeWrapper
    copyDesktopItems
  ];

  # Linked libs of OpenZ.x86_64 / UnityPlayer.so / the bundled libdecor
  # (its cairo plugin needs cairo + pango) / the Burst-compiled plugin.
  buildInputs = [
    stdenv.cc.cc.lib
    zlib
    cairo
    pango
    glib
    dbus
  ]
  ++ runtimeLibs;

  runtimeDependencies = runtimeLibs;

  dontConfigure = true;
  dontBuild = true;
  # Unity binaries break when stripped; nothing to gain on 5 GB of assets.
  dontStrip = true;

  desktopItems = [
    (makeDesktopItem {
      name = "openz";
      desktopName = "OpenZ";
      comment = "3D fan remake of Z (The Bitmap Brothers, 1996)";
      exec = "openz";
      icon = "openz";
      categories = [
        "Game"
        "StrategyGame"
      ];
    })
  ];

  installPhase = ''
    runHook preInstall

    mkdir -p "$out/share"
    cp -r . "$out/share/openz"

    # Unity finds OpenZ_Data via /proc/self/exe, so the binary has to be
    # exec'd from its own directory, not copied/linked elsewhere.
    #
    # LD_LIBRARY_PATH as well as RUNPATH: the dlopen() calls come from
    # UnityPlayer.so, and dlopen() searches the *calling* object's RUNPATH,
    # not the executable's (where runtimeDependencies puts them). Without
    # this, libwayland-egl/-cursor (and X11) aren't found and Unity
    # segfaults calling a null wl_egl_window_create() at startup.
    makeWrapper "$out/share/openz/OpenZ.x86_64" "$out/bin/openz" \
      --prefix LD_LIBRARY_PATH : "${lib.makeLibraryPath runtimeLibs}"

    install -Dm644 OpenZ_Data/Resources/UnityPlayer.png \
      "$out/share/icons/hicolor/128x128/apps/openz.png"

    runHook postInstall
  '';

  passthru = {
    # nix-update can't handle several sources (it only reads `src`), so
    # `nix run .#update -- openz` runs this instead (--use-update-script).
    # Hashes come from upstream's RELEASE_SHA256.txt instead of downloading
    # 5 GB; the fixed-output fetch still verifies them at build time.
    updateScript = lib.getExe (writeShellApplication {
      name = "openz-update";
      runtimeInputs = [
        coreutils
        curl
        gnugrep
        gnused
        jq
      ];
      text = builtins.readFile ./update.sh;
    });
  };

  meta = {
    description = "Fan-made 3D remake of the real-time strategy game Z (prebuilt, experimental Linux build)";
    homepage = "https://github.com/playopenz/OpenZ";
    # Code GPL-3.0, all game assets CC BY-NC-SA 4.0 (non-commercial => unfree).
    license = with lib.licenses; [
      gpl3Only
      cc-by-nc-sa-40
    ];
    sourceProvenance = with lib.sourceTypes; [
      binaryNativeCode
      binaryBytecode
    ];
    platforms = [ "x86_64-linux" ];
    mainProgram = "openz";
  };
})
