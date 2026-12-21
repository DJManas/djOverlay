# reG2-project/reG2 -- GTA2 (1999) rebuilt natively from the gta2_re
# decompilation, with SDL3, OpenGL and OpenAL Soft (the port in port/).
#
# Needs the original game: on first start reG2 asks for a GTA2 folder, the
# free 2004 Rockstar Classics installer (GTA2.exe) or a disc image and
# copies the data into ~/.local/share/reG2 (settings and saves go there
# too). Message boxes use zenity when it is on PATH, else SDL's X11 box.
#
# Upstream's release is built with the commit id of its tag (GTA2_COMMIT),
# which a network game's join compares: the source fetch records it in
# COMMIT, so this build can join servers running the official release.
{
  lib,
  llvmPackages,
  overrideCC,
  fetchFromGitHub,
  cmake,
  ninja,
  python3,
  makeWrapper,
  sdl3,
  libarchive,
  unshield,
  openal,
  libGL,
  zenity,
}:

let
  appId = "io.github.reG2_project.reG2";
  # Upstream builds with clang (MSVC extensions, inline asm blocks) and links
  # with lld (--no-dependent-libraries): Nix's wrapped lld as clang's ld.
  stdenv = overrideCC llvmPackages.stdenv (
    llvmPackages.stdenv.cc.override { bintools = llvmPackages.bintools; }
  );
in
stdenv.mkDerivation (finalAttrs: {
  pname = "reg2";
  version = "0.10.1";

  # The submodules are tools for the matching VC6 build only.
  src = fetchFromGitHub {
    owner = "reG2-project";
    repo = "reG2";
    tag = "v${finalAttrs.version}";
    leaveDotGit = true;
    postFetch = ''
      git -C "$out" rev-parse HEAD > "$out/COMMIT"
      rm -rf "$out/.git"
    '';
    hash = "sha256-34q8U7zVml3VWT3GWtulhtiXjPBCCnclGfeIFm34Pt8=";
  };

  cmakeDir = "../port";

  nativeBuildInputs = [
    cmake
    ninja
    python3
    makeWrapper
  ];

  buildInputs = [
    sdl3
    libarchive
    unshield
    openal
    libGL
  ];

  # Gang::SetName copies a zone's whole gang name into char mName[4] and on
  # into the unused fields after it, as the original did; Nix's
  # _FORTIFY_SOURCE strncpy aborts there on starting a game ("buffer
  # overflow detected"). The patch makes mName span those fields (same
  # layout, size asserted) so hardening can stay on. Upstream only drops
  # fortify for Android (port/CMakeLists.txt).
  patches = [ ./gang-name-buffer.patch ];

  cmakeFlags = [
    (lib.cmakeFeature "CMAKE_BUILD_TYPE" "RelWithDebInfo")
    (lib.cmakeFeature "GTA2_VERSION" finalAttrs.version)
    # Nix updates the package; the check would point at upstream's downloads.
    (lib.cmakeBool "GTA2_UPDATE_CHECK" false)
  ];

  # OpenAL Soft (3D sound) is dlopen'ed by name, next to the executable or
  # from the loader's path: neither finds the store copy.
  postPatch = ''
    substituteInPlace port/compat/src/miles3d.cpp \
      --replace-fail '{"libopenal.so.1", "libopenal.so"}' \
        '{"${lib.getLib openal}/lib/libopenal.so.1"}'
  '';

  preConfigure = ''
    cmakeFlagsArray+=("-DGTA2_COMMIT=$(cat COMMIT)")
  '';

  # No install() rules upstream.
  installPhase = ''
    runHook preInstall

    install -Dm755 reg2 "$out/bin/reg2"
    install -Dm644 ../port/packaging/linux/reG2.desktop "$out/share/applications/${appId}.desktop"
    substituteInPlace "$out/share/applications/${appId}.desktop" \
      --replace-fail '@APP_ID@' '${appId}'
    for size in 256 512 1024; do
      install -Dm644 "../port/resources/reg2_$size.png" \
        "$out/share/icons/hicolor/''${size}x$size/apps/${appId}.png"
    done
    install -Dm644 ../port/NOTICE "$out/share/doc/reg2/NOTICE"

    runHook postInstall
  '';

  postFixup = ''
    wrapProgram "$out/bin/reg2" --suffix PATH : ${lib.makeBinPath [ zenity ]}
  '';

  meta = {
    description = "GTA2 rebuilt natively from its decompiled source (needs the original game data)";
    homepage = "https://github.com/reG2-project/reG2";
    # The port is AGPL; the reconstructed game code in Source/ is not
    # licensed (upstream: AGPL-3.0-or-later AND LicenseRef-proprietary).
    license = with lib.licenses; [
      agpl3Plus
      unfree
    ];
    platforms = [ "x86_64-linux" ];
    mainProgram = "reg2";
  };
})
