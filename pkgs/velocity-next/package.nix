# Mordaur/Velocity-Next -- Qt6 GUI tool to browse/edit Xbox 360 files
# (STFS/GOD packages, FATX drives, GPD, XEX, etc.).
# Repo has no tags/releases (never versioned), so this pins the latest
# commit on master.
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
  # Upstream's own FindBotan.cmake normally downloads Botan's source tarball
  # over the network at CMake *configure* time (incompatible with Nix's
  # sandboxed, network-less build). CMakeLists.txt does have a documented
  # offline path -- a `botan/` submodule dir containing configure.py -- but
  # in practice its `set(Botan_PATH ...)` (a plain, non-CACHE set()) doesn't
  # reliably win over FindBotan.cmake's own `set(Botan_PATH "" CACHE ...)`
  # (verified empirically: vendoring source at ./botan still hit the
  # download branch). So postPatch instead force-injects a CACHE value with
  # FORCE right before the find_package(Botan) call, which unambiguously
  # takes precedence. Version must match CMakeLists.txt's `BOTAN_VERSION`
  # (3.9.0) -- FindBotan.cmake cross-checks it against botan/news.rst and
  # errors on a mismatch.
  botanSrc = fetchFromGitHub {
    owner = "randombit";
    repo = "botan";
    tag = "3.9.0";
    hash = "sha256-VtdpGVG5HWj7OtgEqOt5xs6VGdDVC0+5cuuclYb1rcw=";
  };
in
stdenv.mkDerivation {
  pname = "velocity-next";
  version = "0-unstable-2025-11-16";

  src = fetchFromGitHub {
    owner = "Mordaur";
    repo = "Velocity-Next";
    rev = "c77461c31f8b1c6259828fdc6014b3fa913261f5";
    hash = "sha256-E1m2fQTvfG47qqEQt0JAjSxXC8LZtc3kXLPR7rEQ274=";
  };

  postPatch = ''
    sed -i \
      '/find_package(Botan ''${BOTAN_VERSION} REQUIRED)/i set(Botan_PATH "${botanSrc}" CACHE PATH "" FORCE)' \
      CMakeLists.txt

    # Utils::NormalizeFilePath() defaults to '/' -> '\' (the separator FATX
    # paths on an Xbox drive use), but Svod.cpp also runs it over *local*
    # filesystem paths, so opening a GOD/SVOD package from disk on Linux
    # tries to open "\home\...\5D278B66" and fails with ENOENT. Pass the
    # local-disk paths through untouched (Windows accepts '/' too); the
    # FATX-drive branches keep their conversion, FatxDrive splits on '\'.
    substituteInPlace XboxInternals/src/Disc/Svod.cpp \
      --replace-fail \
        'std::filesystem::path p(Utils::NormalizeFilePath(dataFileDirectoryPath));' \
        'std::filesystem::path p(dataFileDirectoryPath);' \
      --replace-fail \
        'std::make_unique<FileIO>(Utils::NormalizeFilePath(rootPath));' \
        'std::make_unique<FileIO>(rootPath);' \
      --replace-fail \
        'std::string normalizedDirectory = Utils::NormalizeFilePath(contentDirectory);' \
        'std::string normalizedDirectory = contentDirectory;'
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
  ];

  # zipviewer.cpp reaches into Qt's private API (<QtCore/private/qzipreader_p.h>)
  # for its ZIP reader -- the only private-header use in the whole tree
  # (checked). CMakeLists.txt references ${Qt6Core_PRIVATE_INCLUDE_DIRS}
  # but never actually does `find_package(Qt6 COMPONENTS CorePrivate)` to
  # populate it, so the private (versioned) include dir never makes it
  # onto the compile line. Nixpkgs' qtbase does ship the header, just under
  # its version-numbered private-headers path -- add that explicitly.
  env.NIX_CFLAGS_COMPILE = "-I${qt6.qtbase}/include/QtCore/${qt6.qtbase.version}";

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
}
