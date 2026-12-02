# Mordaur/Velocity-Next -- Qt6 GUI tool to browse/edit Xbox 360 files
# (STFS/GOD packages, FATX drives, GPD, XEX, etc.).
# Pinned to the latest GitHub release (upstream started tagging releases
# with v0.3.0 in 2026-11).
{
  lib,
  stdenv,
  fetchFromGitHub,
  cmake,
  ninja,
  python3,
  qt6,
  wrapGAppsHook3,
  patchelf,
  gtk3,
  gsettings-desktop-schemas,
}:

let
  # Upstream's FindBotan.cmake downloads Botan's source at CMake configure
  # time unless Botan_PATH points at a Botan checkout. CMakeLists.txt's own
  # BOTAN_SUBMODULE_DIR option doesn't help: it hands the path over with a
  # plain set(Botan_PATH ...), which FindBotan.cmake's
  # `set(Botan_PATH "" CACHE ...)` discards (its cmake_minimum_required(3.19)
  # puts CMP0126 back to OLD). A cache value from the command line survives,
  # so cmakeFlags sets Botan_PATH directly. Version must match
  # CMakeLists.txt's BOTAN_VERSION -- FindBotan.cmake cross-checks it
  # against botan/news.rst and errors on a mismatch.
  botanSrc = fetchFromGitHub {
    owner = "randombit";
    repo = "botan";
    tag = "3.14.1";
    hash = "sha256-A9OBDsBB1DGQiNaMZXs76XlSo2wEV/XzxjwkaDsmYlM=";
  };
in
stdenv.mkDerivation (finalAttrs: {
  pname = "velocity-next";
  version = "0.3.2";

  src = fetchFromGitHub {
    owner = "Mordaur";
    repo = "Velocity-Next";
    tag = "v${finalAttrs.version}";
    hash = "sha256-ArDJOLbls1loakKOO16Lfds0NQqiinVfe3b/8GnviKk=";
  };

  # v0.3.2 raised QT_MIN_VERSION to 6.12 together with a CI change
  # (upstream commit f36aeb9, "require Qt 6.12 and build both fuzz targets
  # in CI"); v0.3.1 still accepted 6.7.3 and it builds fine against 6.11.
  postPatch = ''
    substituteInPlace CMakeLists.txt \
      --replace-fail 'set(QT_MIN_VERSION "6.12.0")' 'set(QT_MIN_VERSION "6.11.0")'

    # FindBotan.cmake reads Botan's version from news.rst with a regex that
    # only allows single-digit parts, so it skips "3.14.1" and finds an older
    # entry (3.7.0), then fails the version check. Upstream builds never
    # hit this: they download Botan instead of passing Botan_PATH.
    substituteInPlace cmake/FindBotan.cmake \
      --replace-fail '"[0-9]\\.[0-9]\\.[0-9]"' '"[0-9]+\\.[0-9]+\\.[0-9]+"'
  '';

  nativeBuildInputs = [
    cmake
    ninja
    python3
    qt6.wrapQtAppsHook
    wrapGAppsHook3
    patchelf
  ];

  # Qt's GTK3 platform theme hands file dialogs off to GTK, which aborts
  # outright ("No GSettings schemas are installed on the system") unless
  # XDG_DATA_DIRS points at compiled GSettings schemas -- wrapGAppsHook3
  # provides that. dontWrapGApps + preFixup merge its env into the single
  # Qt wrapper instead of double-wrapping the binary.
  buildInputs = [
    qt6.qtbase
    gtk3
    gsettings-desktop-schemas
  ];

  dontWrapGApps = true;
  preFixup = ''
    qtWrapperArgs+=("''${gappsWrapperArgs[@]}")
  '';

  cmakeFlags = [
    "-DCMAKE_BUILD_TYPE=Release"
    "-DBotan_PATH=${botanSrc}"
  ];

  # Velocity/CMakeLists.txt never installs the VelocityNext executable
  # itself (only XboxInternals/CMakeLists.txt has install() rules, for its
  # own shared library) -- upstream only ever documents running it
  # straight out of the build tree. The default installPhase still runs
  # (`ninja install`), which installs libXboxInternals.so into $out/lib via
  # XboxInternals's own install() rules; postInstall then places the
  # executable by hand and fixes up its rpath, which as-built points at
  # the (ephemeral, build-tree-only) location of that library.
  postInstall = ''
    install -Dm755 VelocityNext/VelocityNext "$out/bin/VelocityNext"
    patchelf --set-rpath "$out/lib:$(patchelf --print-rpath "$out/bin/VelocityNext")" "$out/bin/VelocityNext"
  '';

  meta = {
    description = "Cross-platform Qt tool to browse and edit Xbox 360 files (STFS/GOD packages, FATX drives, etc.)";
    homepage = "https://github.com/Mordaur/Velocity-Next";
    license = lib.licenses.gpl3Only;
    platforms = lib.platforms.linux;
    mainProgram = "VelocityNext";
  };
})
