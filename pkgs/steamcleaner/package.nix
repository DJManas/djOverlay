# Solganis/SteamCleaner -- Flet (Flutter) GUI that reclaims disk space left
# behind by Steam, Epic, EA App, GOG Galaxy and Ubisoft Connect (shader
# caches, redistributables, logs, ...).
#
# Uses upstream's prebuilt Linux tarball (a `flet build` bundle: Flutter
# runner + embedded CPython 3.14 + site-packages) instead of building from
# source. A source build was tried: it needs flet >= 1.0.3, nixpkgs ships
# flet 0.80 (marked broken, and its flet-desktop has the wrong build
# backend); with those patched it builds but crashes at startup on 1.0-only
# API (PopupMenuButton(border_radius=...)). Bumping flet means also bumping
# flet-client-flutter and regenerating its Flutter pubspec lock -- revisit
# once nixpkgs has flet 1.x.
{
  lib,
  stdenv,
  fetchurl,
  autoPatchelfHook,
  makeWrapper,
  wrapGAppsHook3,
  at-spi2-core,
  cairo,
  fontconfig,
  gdk-pixbuf,
  glib,
  gtk3,
  harfbuzz,
  libepoxy,
  pango,
  zlib,
  xdg-utils,
}:

stdenv.mkDerivation (finalAttrs: {
  pname = "steamcleaner";
  version = "2.0.0";

  src = fetchurl {
    url = "https://github.com/Solganis/SteamCleaner/releases/download/v${finalAttrs.version}/SteamCleaner-linux.tar.xz";
    hash = "sha256-AgD7HRcMWFyLOERt3Sw5GeHRGCFO0MprYhYVqM/hBhY=";
  };

  # Tarball has no top-level directory.
  sourceRoot = ".";

  nativeBuildInputs = [
    autoPatchelfHook
    makeWrapper
    wrapGAppsHook3
  ];

  # Exactly what autoPatchelf resolves against (checked in the build log);
  # the bundled CPython carries its own ssl/sqlite/etc.
  buildInputs = [
    at-spi2-core
    cairo
    fontconfig
    gdk-pixbuf
    glib
    gtk3
    harfbuzz
    libepoxy
    pango
    zlib
  ];

  # libdartjni.so is Flutter's Android JNI bridge (wants libjvm.so) and
  # _tkinter wants Tcl/Tk 9 -- neither is ever loaded by this app.
  autoPatchelfIgnoreMissingDeps = [
    "libjvm.so"
    "libtcl9.0.so"
    "libtcl9tk9.0.so"
  ];

  dontConfigure = true;
  dontBuild = true;

  # SteamCleaner 2.0.0 hides its window during page setup. On Hyprland
  # this leaves it unmapped on XWayland and can crash Flutter on Wayland.
  # Keep it visible during setup while retaining upstream initialization.
  postPatch = ''
    rm app/main.pyc
    cat > app/main.py <<'PY'
    from steamcleaner.app import main
    from steamcleaner.ui.gui.app import SteamCleanerGUI

    original_setup_page = SteamCleanerGUI._setup_page

    def setup_page(self):
        original_setup_page(self)
        self._page.window.visible = True

    SteamCleanerGUI._setup_page = setup_page
    main()
    PY
  '';

  installPhase = ''
    runHook preInstall
    mkdir -p "$out/opt/steamcleaner" "$out/bin"
    # Everything but share/ (app/, data/, lib/, python3.14/, site-packages/,
    # the runner) -- the runner locates them relative to its own path.
    for f in *; do
      [ "$f" = share ] || cp -r "$f" "$out/opt/steamcleaner/"
    done
    cp -r share "$out/"
    runHook postInstall
  '';

  # One wrapper carrying both the GTK env (GSettings schemas, icons) and
  # xdg-open (used by "Open folder"); gappsWrapperArgs is only filled in
  # during preFixup, hence postFixup rather than installPhase.
  dontWrapGApps = true;
  postFixup = ''
    makeWrapper "$out/opt/steamcleaner/steamcleaner" "$out/bin/steamcleaner" \
      "''${gappsWrapperArgs[@]}" \
      --suffix PATH : ${lib.makeBinPath [ xdg-utils ]}
  '';

  meta = {
    description = "GUI tool for reclaiming disk space from Steam, Epic, EA App, GOG Galaxy and Ubisoft Connect";
    homepage = "https://github.com/Solganis/SteamCleaner";
    license = lib.licenses.mit;
    sourceProvenance = with lib.sourceTypes; [
      binaryNativeCode
      binaryBytecode
    ];
    platforms = [ "x86_64-linux" ];
    mainProgram = "steamcleaner";
  };
})
