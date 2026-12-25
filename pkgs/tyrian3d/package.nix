# duke4e/Tyrian3D -- OpenTyrian2000 with a 3D view, HD art and two new
# episodes. Upstream documents only macOS and Windows builds; the renderer
# uses SDL_GPU with Vulkan here (a real GPU is required, it refuses software
# Vulkan).
#
# Built in upstream's portable mode: the program looks for everything beside
# itself, so lib/tyrian3d holds the binary and its resources, laid out as in
# tools/package_windows.py. The freeware Tyrian 2000 data and the Camanis 2
# level are included; episodes 6 and 7 are generated from them at build time.
{
  lib,
  stdenv,
  fetchFromGitHub,
  fetchurl,
  cmake,
  ninja,
  python3,
  sdl3-shadercross,
  unzip,
  icoutils,
  makeWrapper,
  copyDesktopItems,
  makeDesktopItem,
  sdl3,
  assimp,
  zlib,
  vulkan-loader,
}:

let
  dataUrl = "https://jkdf2.net/JKBot/JKArchive/JKDF2/JKDF2/Websites/Tyrian";

  tyrian2000 = fetchurl {
    url = "${dataUrl}/TyrianFull.zip";
    hash = "sha256-CX5mmojWRIV4QRh7wC6h8e5+mVcc4OyZ8Ghm3epnFOs=";
  };

  camanis2 = fetchurl {
    url = "${dataUrl}/KFH.zip";
    hash = "sha256-eAqFQ9ZgM3jMaEcjvyByWzAJLbOkI5pWrNPxwg1mp+M=";
  };
in
stdenv.mkDerivation (finalAttrs: {
  pname = "tyrian3d";
  version = "1.0.0";

  # Only the two submodules the build needs: a recursive fetch would add
  # SDL, assimp and the whole DirectX shader compiler with its LLVM.
  src = fetchFromGitHub {
    owner = "duke4e";
    repo = "Tyrian3D";
    tag = "v${finalAttrs.version}";
    leaveDotGit = true;
    postFetch = ''
      # fetchgit removes the index, which knows the submodules.
      git -C "$out" reset -q
      git -C "$out" submodule update --init --depth 1 external/btbh-renderer
      git -C "$out/external/btbh-renderer" submodule update --init --depth 1 external/raylib
      find "$out" -name .git -prune -exec rm -rf {} +
    '';
    hash = "sha256-/kFTzk1ejsulanw9ApNjhKv4OJsqDsQ92tHtbcAmmyI=";
  };

  strictDeps = true;

  nativeBuildInputs = [
    cmake
    ninja
    python3
    sdl3-shadercross
    unzip
    icoutils
    makeWrapper
    copyDesktopItems
  ];

  buildInputs = [
    sdl3
    assimp
    zlib
  ];

  cmakeFlags = [
    (lib.cmakeBool "TYR3D_PORTABLE" true)
  ];

  # - Own config directory: upstream shares OpenTyrian2000's.
  # - Debug mode's snapshots go there too, not to the current directory.
  # - The game data, as tools/fetch_data.sh unpacks and checks it.
  postPatch = ''
    substituteInPlace src/config.c \
      --replace-fail '/opentyrian2000"' '/tyrian3d"'
    substituteInPlace src/debugmode.c \
      --replace-fail 'snprintf(dir, sizeof(dir), "%s", TYR3D_FEEDBACK_DIR);' \
                     'snprintf(dir, sizeof(dir), "%s/%s", get_user_directory(), TYR3D_FEEDBACK_DIR);'

    unzip -q ${tyrian2000} -d ../tyrian2000
    unzip -q ${camanis2} -d ../camanis2
    dataDir=$(dirname "$(find ../tyrian2000 -type f -iname tyrian.hdt | head -n 1)")
    cut -c 67- tools/tyrian2000.sha256 | while IFS= read -r name; do
      file=$(find "$dataDir" -maxdepth 1 -type f -iname "$name" | head -n 1)
      if [ -n "$file" ]; then
        cp "$file" "data/tyrian2000/$name"
      fi
    done
    (cd data/tyrian2000 && sha256sum --quiet -c ../../tools/tyrian2000.sha256)
    install -Dm644 ../camanis2/LEVELS4.DAT data/custom/camanis2/levels4.dat
    install -Dm644 ../camanis2/TYRIAN4.LVL data/custom/camanis2/tyrian4.lvl
    echo "Camanis 2" > data/custom/camanis2/name.txt
  ''
  # The enum value is new in SDL 3.4.18.
  + lib.optionalString (lib.versionOlder sdl3.version "3.4.18") ''
    sed -i '/case SDL_GAMEPAD_TYPE_STEAM:/d' external/btbh-renderer/src/gpu/btbh_gpu_window.c
  '';

  desktopItems = [
    (makeDesktopItem {
      name = "tyrian3d";
      desktopName = "Tyrian3D";
      genericName = "Vertical shooter";
      comment = "Tyrian 2000 with a 3D view, HD art and two new episodes";
      exec = "tyrian3d";
      icon = "tyrian3d";
      startupWMClass = "tyrian3d";
      keywords = [
        "tyrian"
        "opentyrian"
        "shmup"
      ];
      categories = [
        "Game"
        "ArcadeGame"
      ];
    })
  ];

  # Upstream has no install rules.
  installPhase = ''
    runHook preInstall

    lib="$out/lib/tyrian3d"
    install -Dm755 tyrian3d "$lib/tyrian3d"
    cp -r shaders "$lib/shaders"
    cp -r ../assets/{models,sides,terrain,fonts,content} "$lib/"
    cp -r ../data/tyrian2000 "$lib/data"
    cp -r ../data/custom "$lib/custom"
    cp -r ../data/soundfonts "$lib/soundfonts"
    cp -r ../data/voices "$lib/voices"
    cp -r ../data/hd "$lib/upscale"

    makeWrapper "$lib/tyrian3d" "$out/bin/tyrian3d" \
      --set-default SDL_VULKAN_LIBRARY "${lib.getLib vulkan-loader}/lib/libvulkan.so.1" \
      --set-default SDL_APP_ID tyrian3d

    icotool -x --width=128 --bit-depth=32 -o tyrian3d.png ../visualc/tyrian.ico
    install -Dm644 tyrian3d.png "$out/share/icons/hicolor/128x128/apps/tyrian3d.png"
    install -Dm644 -t "$out/share/doc/tyrian3d" ../COPYING ../LICENSES.md

    runHook postInstall
  '';

  meta = {
    description = "Tyrian 2000 with a 3D view, HD art, voices and two new episodes (game data included)";
    homepage = "https://github.com/duke4e/Tyrian3D";
    changelog = "https://github.com/duke4e/Tyrian3D/releases/tag/v${finalAttrs.version}";
    license = with lib.licenses; [
      gpl2Only
      # Freeware Tyrian 2000 data; HD art upscaled with non-commercial models
      unfreeRedistributable
    ];
    platforms = lib.platforms.linux;
    mainProgram = "tyrian3d";
  };
})
