# playopenz/OpenZ -- fan-made 3D remake of Z (The Bitmap Brothers, 1996).
# Made in Unity: the GitHub repo only has the C# scripts (the Unity project
# needs the proprietary editor to build), so this repackages the official
# prebuilt Linux release (marked EXPERIMENTAL by upstream), shipped as two
# tarballs that unpack into one folder.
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
  version = "1.5";

  srcs =
    let
      baseUrl = "https://github.com/playopenz/OpenZ/releases/download/v${finalAttrs.version}";
    in
    [
      (fetchurl {
        url = "${baseUrl}/${finalAttrs.sourceRoot}_part1_of_2.tar.xz";
        hash = "sha256-LJlQmCKq1z6ebLhkeezAfTV42gVqyn+iRV1drws5kUA=";
      })
      (fetchurl {
        url = "${baseUrl}/${finalAttrs.sourceRoot}_part2_of_2.tar.xz";
        hash = "sha256-/lxP1+MDyvbtbW6A1n7QWBgws87msZKlrw3dJG9uUY0=";
      })
    ];
  sourceRoot = "OpenZ_${finalAttrs.version}_linux_EXPERIMENTAL";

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
