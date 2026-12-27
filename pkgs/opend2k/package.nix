# OpenD2K/opend2k -- native open-source rebuild of Dune 2000 (Westwood, 1998)
# in C++20/SDL3 (unrelated to OpenRA's d2k mod).
#
# Ships no original game data: on first start pick the free "Dune 2000
# Gruntmods Edition" installer .exe (the game unpacks it itself, no Wine), an
# existing "Dune 2000" folder, or pass --install-from FILE.exe / --data DIR.
# Unpacked data and settings go to ~/.local/share/OpenD2K/, so running from
# the read-only store works.
{
  lib,
  stdenv,
  fetchFromGitHub,
  cmake,
  ninja,
  copyDesktopItems,
  makeDesktopItem,
  sdl3,
  zlib,
  curl,
}:

stdenv.mkDerivation (finalAttrs: {
  pname = "opend2k";
  version = "0.0.8";

  src = fetchFromGitHub {
    owner = "OpenD2K";
    repo = "opend2k";
    tag = "v${finalAttrs.version}";
    hash = "sha256-PdkoDN2jrnEF6vApEocbcGckstr6b9y2cjUGUdG6Oso=";
  };

  nativeBuildInputs = [
    cmake
    ninja
    copyDesktopItems
  ];

  # Without an installed SDL3 >= 3.4 / zlib, CMake would FetchContent them
  # (no network in the sandbox) -- these keep it on the nixpkgs ones.
  buildInputs = [
    sdl3
    zlib
  ];

  # opend2k-server is the standalone online-play relay -- only needed to
  # host one, not to play (the game client talks to upstream's).
  cmakeFlags = [
    (lib.cmakeBool "D2K_SERVER" false)
  ];

  # Only the game: upstream always builds its ~25 test programs too (no
  # option to turn them off), and 0.0.8's don't compile with GCC 16.
  ninjaFlags = [ "d2k" ];

  # share/ isn't in the default strip list; the game binary lives there.
  stripDebugList = [ "share/opend2k" ];

  desktopItems = [
    (makeDesktopItem {
      name = "opend2k";
      desktopName = "OpenD2K";
      comment = "Open-source rebuild of Dune 2000 (needs the original game data)";
      exec = "opend2k";
      icon = "opend2k";
      categories = [
        "Game"
        "StrategyGame"
      ];
    })
  ];

  # Upstream's `cmake --install` lays out a flat portable folder (d2k plus
  # assets/, campaigns/ next to it) and the game looks for those via
  # SDL_GetBasePath(), i.e. the real binary's directory. So install the
  # folder under share/ and symlink the binary: /proc/self/exe resolves the
  # symlink, so the base path is still share/opend2k/.
  installPhase = ''
    runHook preInstall

    cmake --install . --prefix "$out/share/opend2k"

    # The portable layout also copies libSDL3 next to d2k (RUNPATH $ORIGIN
    # finds it first), but fixup's RPATH shrinking would cut that copy's
    # dlopen() paths (Wayland/X11/audio). Drop it so nixpkgs' SDL3 loads.
    rm "$out/share/opend2k"/libSDL3.so*

    mkdir -p "$out/bin"
    ln -s "$out/share/opend2k/d2k" "$out/bin/opend2k"

    install -Dm644 "$src/assets/icon/png/opend2k-256.png" \
      "$out/share/icons/hicolor/256x256/apps/opend2k.png"

    runHook postInstall
  '';

  # libcurl (art pack downloads) is dlopen()ed at run time from d2k itself
  # ("libcurl.so.4", src/platform/http_client_curl.cpp), so it isn't linked
  # and fixup's RPATH shrinking would drop it -- add it after that runs.
  postFixup = ''
    patchelf --add-rpath "${lib.getLib curl}/lib" "$out/share/opend2k/d2k"
  '';

  meta = {
    description = "Native open-source rebuild of the real-time strategy game Dune 2000";
    homepage = "https://github.com/OpenD2K/opend2k";
    changelog = "https://github.com/OpenD2K/opend2k/blob/v${finalAttrs.version}/CHANGELOG.md";
    license = lib.licenses.gpl3Plus;
    platforms = lib.platforms.linux;
    mainProgram = "opend2k";
  };
})
