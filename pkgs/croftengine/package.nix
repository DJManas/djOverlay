# stohrendorf/CroftEngine -- open-source Tomb Raider 1 engine remake.
#
# Master snapshot, 3 commits past the v3.0.0-beta prerelease (the last
# non-prerelease, 2.5.0, is from 2024): respects XDG_DATA_HOME and fixes an
# etcpak texture compression bug.
#
# Needs the original Tomb Raider 1 (+ Unfinished Business) data. The Qt
# launcher's setup wizard imports it (e.g. from the GOG/Steam game) into
# ~/.local/share/croftengine/data/tr1/; settings, saves and ghosts go to
# ~/.local/share/croftengine too. Engine data (shaders, gameflow scripts,
# fonts) is found in $out/share/croftengine, compiled in.
#
# The engine refuses to start without the soundtrack (data/tr1/Music/
# TrackNN.flac or data/tr1/AUDIO/NNN.ogg). The wizard downloads the OGGs
# from opentomb.earvillage.net, whose certificate has expired (2026-12);
# rip them from your own game (GOG: GAME.GOG/GAME.DAT with bchunk) instead.
{
  lib,
  stdenv,
  fetchFromGitHub,
  fetchurl,
  cmake,
  ninja,
  pkg-config,
  gettext,
  python3,
  qt6,
  wrapGAppsHook3,
  gtk3,
  gsettings-desktop-schemas,
  boost,
  glfw,
  libGL,
  openal,
  ffmpeg,
  freetype,
  libpng,
  libjpeg,
  libarchive,
  utf8cpp,
}:

let
  # Downloaded into 3rdparty/ by upstream's CMake (cmake/get_*.cmake) at
  # configure time unless the tarball is already there; same pins.
  thirdParty = {
    "glm-1.0.1.tar.gz" = fetchurl {
      url = "https://github.com/g-truc/glm/archive/refs/tags/1.0.1.tar.gz";
      hash = "sha256-nzF0Vh/SaQSyPw215WCXHL+bPL2gsoDwTVw3nQO/I0w=";
    };
    "gsl-lite-v1.0.1.tar.gz" = fetchurl {
      url = "https://github.com/gsl-lite/gsl-lite/archive/refs/tags/v1.0.1.tar.gz";
      hash = "sha256-BjoLQkiir9gVSytf6dZEcoaKFm05Y2gugj+BUWGUr3k=";
    };
    "pybind11-v2.13.6.tar.gz" = fetchurl {
      url = "https://github.com/pybind/pybind11/archive/v2.13.6.tar.gz";
      hash = "sha256-4Iy4f0dz2pf6e18DXeh2OrxlbYfVdz5i9toFh9Hw7CA=";
    };
    "CImg-v.3.5.3.tar.gz" = fetchurl {
      url = "https://github.com/GreycLab/CImg/archive/v.3.5.3.tar.gz";
      hash = "sha256-S0XkE6du3iPLFk/qdLStySUAqHPP2H3WbPjJPOV6tic=";
    };
  };
in
stdenv.mkDerivation (finalAttrs: {
  pname = "croftengine";
  version = "3.0.0-beta-unstable-2026-10-04";

  src = fetchFromGitHub {
    owner = "stohrendorf";
    repo = "CroftEngine";
    rev = "f2f2d708ee116bc82515bd223d3df0c5ed10ade6";
    fetchSubmodules = true;
    hash = "sha256-owo3FElJaXBrPJT7Z41uGG1g/p1R4o99v3/IYYKfo5w=";
  };

  nativeBuildInputs = [
    cmake
    ninja
    pkg-config
    gettext
    python3
    qt6.qttools
    qt6.wrapQtAppsHook
    wrapGAppsHook3
  ];

  buildInputs = [
    # The gameflow scripts run in an embedded Python.
    python3
    qt6.qtbase
    qt6.qtwayland
    # GSettings schemas for Qt's GTK integration (file dialogs); without
    # them GLib aborts with "No GSettings schemas are installed".
    gtk3
    gsettings-desktop-schemas
    boost
    glfw
    libGL
    openal
    ffmpeg
    freetype
    libpng
    libjpeg
    libarchive
    utf8cpp
  ];

  patches = [
    # The setup launcher is the only Qt user: Qt5 -> Qt6 CMake names and
    # QRegExp -> QRegularExpression. Upstream still builds with Qt 5.
    ./qt6.patch
  ];

  # Boost.System is header-only since 1.69; Boost 1.89 dropped its CMake
  # package, so asking for the component fails.
  postPatch = ''
    substituteInPlace cmake/get_boost.cmake \
      --replace-fail "COMPONENTS system " "COMPONENTS "
    substituteInPlace src/CMakeLists.txt cmake/boost_test.cmake \
      --replace-fail "Boost::system" ""
  ''
  # Boost 1.87 removed the asio::io_service alias of io_context.
  + ''
    substituteInPlace src/network/hauntedcoopclient.cpp \
      --replace-fail "#include <boost/asio/io_service.hpp>" "" \
      --replace-fail "boost::asio::io_service m_ioService;" "boost::asio::io_context m_ioService;"
  ''
  + lib.concatStrings (
    lib.mapAttrsToList (name: tarball: ''
      cp ${tarball} 3rdparty/${name}
    '') thirdParty
  );

  cmakeFlags = [
    # Old minimums in the submodules.
    (lib.cmakeFeature "CMAKE_POLICY_VERSION_MINIMUM" "3.5")
    # Only the release-irrelevant warning flags.
    (lib.cmakeBool "PERMISSIVE_BUILD" true)
  ];

  doCheck = true;

  # One wrapper: the GApps environment goes into the Qt wrapper.
  dontWrapGApps = true;
  preFixup = ''
    qtWrapperArgs+=("''${gappsWrapperArgs[@]}")
  '';

  # The engine reads its in-game translations from
  # share/croftengine/po/<lang>/LC_MESSAGES/croftengine.mo; upstream's
  # install skips the .po files and nothing in the default build compiles
  # them.
  postInstall = ''
    for po in ../share/po/*/croftengine.po; do
      lang=$(basename "$(dirname "$po")")
      mkdir -p "$out/share/croftengine/po/$lang/LC_MESSAGES"
      msgfmt "$po" -o "$out/share/croftengine/po/$lang/LC_MESSAGES/croftengine.mo"
    done
  '';

  meta = {
    description = "Open-source Tomb Raider 1 engine remake (needs the original game data)";
    homepage = "https://github.com/stohrendorf/CroftEngine";
    license = with lib.licenses; [
      lgpl3Only
      # src/dosbox-cdrom, from DOSBox
      gpl2Plus
      # fonts
      ofl
      asl20
    ];
    platforms = [ "x86_64-linux" ];
    mainProgram = "croftengine";
  };
})
