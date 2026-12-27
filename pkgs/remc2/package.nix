# turican0/remc2 -- Magic Carpet 2 (and Magic Carpet 1) recoded from the
# original binaries to C++, with HD/Vulkan rendering, VR and more. Releases
# are tagged on the development branch, all marked prerelease.
#
# Needs the original game. remc2 looks up its files first in
# ~/.local/share/remc2 (XDG_DATA_HOME), then next to the executable, where the
# shipped HD graphics, music and fonts are; config in ~/.config/remc2/config.json,
# else the shipped default. The game folders are relative to those
# (config.json: MC2/NETHERW, MC2/CD_Files, MC1/CARPET.CD, MC1/CD_Files).
# `remc2` plays Magic Carpet 2, `remc2 --game mc1` / `--game mc1hw` Magic
# Carpet 1 / Hidden Worlds (desktop actions).
#
# Not exposed: remc2-configurator (in libexec; its launch button runs
# "remc2.exe") and upstream's check_install.sh (extracts into the old
# GAME/ + CD_Files/ layout, not the MC2/ one config.json expects).
{
  lib,
  stdenv,
  fetchFromGitHub,
  cmake,
  ninja,
  pkg-config,
  shaderc,
  makeWrapper,
  icoutils,
  copyDesktopItems,
  makeDesktopItem,
  SDL2,
  SDL2_mixer,
  SDL2_ttf,
  SDL2_image,
  libpng,
  fmt,
  spdlog,
  nlohmann_json,
  vulkan-headers,
  vulkan-loader,
  vulkan-memory-allocator,
  vk-bootstrap,
  openxr-loader,
  wxwidgets_3_2,
}:

stdenv.mkDerivation (finalAttrs: {
  pname = "remc2";
  version = "0.9.23.0-alpha-stable-mc1-hw-mc2";

  # The regression tests (memory images, ~1 GB) need the game data and
  # aren't built; dropped to keep the source small.
  src = fetchFromGitHub {
    owner = "turican0";
    repo = "remc2";
    tag = finalAttrs.version;
    fetchSubmodules = true;
    postFetch = ''
      rm -rf "$out/remc2-regression-test"
    '';
    hash = "sha256-LB5xIRq1XaXRMQFN1Zhpf36f42H1clENWFahpeOI388=";
  };

  nativeBuildInputs = [
    cmake
    ninja
    pkg-config
    shaderc
    makeWrapper
    icoutils
    copyDesktopItems
  ];

  buildInputs = [
    SDL2
    SDL2_mixer
    SDL2_ttf
    SDL2_image
    libpng
    fmt
    spdlog
    nlohmann_json
    vulkan-headers
    vulkan-loader
    vulkan-memory-allocator
    vk-bootstrap
    openxr-loader
    wxwidgets_3_2
  ];

  cmakeFlags = [
    (lib.cmakeFeature "CMAKE_BUILD_TYPE" "Release")
    (lib.cmakeBool "UNIT_TESTS" false)
    (lib.cmakeBool "USE_SANITIZERS" false)
  ];

  # Upstream installs a portable folder into bin/ (executables, shaders,
  # fonts, HD graphics, music, default config.json); it finds them next to
  # the real executable (/proc/self/exe), so the folder moves as a whole.
  # The static libADLMIDI (lib/, include/, its docs) is linked in already.
  # Wrappers start in the data folder: the log (log.txt) is written to the
  # current directory.
  postInstall = ''
    mkdir -p "$out/libexec"
    mv "$out/bin" "$out/libexec/remc2"
    rm -r "$out/lib" "$out/include" "$out/share/doc"

    mkdir -p "$out/bin"
    for exe in remc2 remc2-editor; do
      makeWrapper "$out/libexec/remc2/$exe" "$out/bin/$exe" \
        --run 'dataDir="''${XDG_DATA_HOME:-$HOME/.local/share}/remc2"' \
        --run 'mkdir -p "$dataDir" && cd "$dataDir"'
    done

    icotool -x -o . ../remc2/icons/app.ico
    for size in 16 32 48 256; do
      install -Dm644 app_*_''${size}x''${size}x32.png \
        "$out/share/icons/hicolor/''${size}x$size/apps/remc2.png"
    done
  '';

  desktopItems = [
    (makeDesktopItem {
      name = "remc2";
      exec = "remc2";
      icon = "remc2";
      desktopName = "Magic Carpet 2 (remc2)";
      comment = "Magic Carpet 1 and 2 recoded, with HD graphics";
      categories = [
        "Game"
        "ActionGame"
      ];
      # remc2 starts Magic Carpet 2 unless told otherwise (--game)
      actions = {
        mc1 = {
          name = "Magic Carpet";
          exec = "remc2 --game mc1";
        };
        mc1hw = {
          name = "Magic Carpet: Hidden Worlds";
          exec = "remc2 --game mc1hw";
        };
      };
    })
  ];

  # Only releases with Magic Carpet 1: the "Magic Carpet 2 HD" ones (e.g.
  # 0.9.29.0-beta-cave-mini-map-fix) come from a branch without it, and the
  # 2021 release 0.99 sorts above every 0.9.x. Same filter in
  # scripts/check-updates.sh.
  passthru.versionRegex = "(.*-hw-mc2.*)";

  meta = {
    description = "Magic Carpet 1 and 2 recoded from the original binaries, with HD graphics and VR (needs the original game data)";
    homepage = "https://github.com/turican0/remc2";
    # The recoded game code is Bullfrog's; only the added code is MIT.
    license = with lib.licenses; [
      unfree
      mit
    ];
    platforms = [ "x86_64-linux" ];
    mainProgram = "remc2";
  };
})
