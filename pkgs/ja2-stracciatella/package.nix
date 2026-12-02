{
  lib,
  stdenv,
  fetchFromGitHub,
  fetchurl,
  cmake,
  ninja,
  python3,
  rustPlatform,
  cargo,
  rustc,
  makeWrapper,
  coreutils,
  SDL2,
  fltk_1_3,
  lua5_3,
  sol2,
  gtest,
}:

let
  stringTheory = fetchurl {
    name = "string-theory-3.9.tar.gz";
    url = "https://codeload.github.com/zrax/string_theory/tar.gz/refs/tags/3.9";
    hash = "sha256-m7CpaXMZlkR5+BPZxh48Wh9X9+ilvG2xTLp0ia3cP0k=";
  };
  magicEnum = fetchurl {
    name = "magic-enum-0.8.2.zip";
    url = "https://codeload.github.com/Neargye/magic_enum/zip/refs/tags/v0.8.2";
    hash = "sha256-oQ+mUDB8YJULcSploz+0bprJbqclhc+p/Pmsn1AsAes=";
  };
  miniaudio = fetchurl {
    name = "miniaudio-0.11.9.zip";
    url = "https://codeload.github.com/mackron/miniaudio/zip/4dfe7c4c31df46e78d9a1cc0d2d6f1aef5a5d58c";
    hash = "sha256-fefVktaxg8epwXYnWLNRJoIF9UZQkGJ5r0ChLKJspGY=";
  };
  # sol2 3.5.0 calls a missing iterator member when JA2 binds Lua maps.
  # https://github.com/ThePhD/sol2/pull/1676
  sol2ForJa2 = sol2.overrideAttrs (old: lib.optionalAttrs (old.version == "3.5.0") {
    postPatch = (old.postPatch or "") + ''
      substituteInPlace include/sol/usertype_container.hpp \
        --replace-fail 'auto& end = i.end();' 'auto& end = i.sen();'
    '';
  });

  # Run by both wrappers: create the user's game.patch.json from the
  # template once, never overwrite it. Never block the game on failure.
  createPatchTemplate = ''
    patchFile="''${HOME:-}/.ja2/data/game.patch.json"
    if [ -n "''${HOME:-}" ] && [ ! -e "$patchFile" ]; then
      ${coreutils}/bin/mkdir -p "$HOME/.ja2/data" 2>/dev/null &&
        ${coreutils}/bin/install -m644 ${placeholder "out"}/share/ja2/game.patch.json.template "$patchFile" ||
        true
    fi
  '';
in
stdenv.mkDerivation (finalAttrs: {
  pname = "ja2-stracciatella";
  version = "0.22.1";

  src = fetchFromGitHub {
    owner = "ja2-stracciatella";
    repo = "ja2-stracciatella";
    tag = "v${finalAttrs.version}";
    hash = "sha256-26fOolu6Ru/0Xs4qLJfGLW1H5nekidyL0KHzpwMW/Y0=";
  };

  # time 0.3.15 fails type inference with Rust 1.80 and newer.
  patches = [ ./cargo-lock.patch ];

  postPatch = ''
    # Cargo's rpath points ja2-resource-pack at rustc's rustlib, keeping
    # rustc (1.6 GiB) in the closure; the binary links no Rust dylibs.
    sed -i 's/^rpath = true$/rpath = false/' rust/Cargo.toml
    substituteInPlace CMakeLists.txt \
      --replace-fail '"''${BASE_SEMVER_VERSION}-git"' '"''${BASE_SEMVER_VERSION}"'
    substituteInPlace dependencies/lib-string_theory/builder/CMakeLists.txt.in \
      --replace-fail https://github.com/zrax/string_theory/archive/3.9.tar.gz file://${stringTheory}
    substituteInPlace dependencies/lib-magic_enum/getter/CMakeLists.txt.in \
      --replace-fail https://github.com/Neargye/magic_enum/archive/v0.8.2.zip file://${magicEnum}
    substituteInPlace dependencies/lib-miniaudio/getter/CMakeLists.txt.in \
      --replace-fail https://github.com/mackron/miniaudio/archive/4dfe7c4c31df46e78d9a1cc0d2d6f1aef5a5d58c.zip file://${miniaudio}
  '';

  strictDeps = true;

  nativeBuildInputs = [
    cmake
    ninja
    python3
    rustPlatform.cargoSetupHook
    cargo
    rustc
    makeWrapper
  ];

  buildInputs = [
    SDL2
    fltk_1_3
    lua5_3
    sol2ForJa2
    gtest
  ];

  cargoRoot = "rust";
  cargoDeps = rustPlatform.fetchCargoVendor {
    inherit (finalAttrs) pname version src patches cargoRoot;
    hash = "sha256-GbgDHfdYsYbM+z7KjG4E+MCoDcz0JovaW3oDEsMdSrk=";
  };
  env.CARGO_NET_OFFLINE = "true";

  cmakeFlags = [
    (lib.cmakeBool "FLTK_SKIP_FLUID" true)
    (lib.cmakeBool "FLTK_SKIP_OPENGL" true)
    (lib.cmakeBool "LOCAL_LUA_LIB" false)
    (lib.cmakeBool "LOCAL_SOL_LIB" false)
    (lib.cmakeBool "LOCAL_GTEST_LIB" false)
    (lib.cmakeFeature "EXTRA_DATA_DIR" "${placeholder "out"}/share/ja2")
  ];

  postInstall = ''
    install -Dm644 ${./game.patch.json} "$out/share/ja2/game.patch.json.template"
    # Wrap both alike: the launcher starts its own executable name minus
    # "-launcher", i.e. .ja2-launcher-wrapped starts .ja2-wrapped.
    for bin in ja2 ja2-launcher; do
      wrapProgram "$out/bin/$bin" --run ${lib.escapeShellArg createPatchTemplate}
    done
  '';

  doInstallCheck = true;
  installCheckPhase = ''
    runHook preInstallCheck
    test -x "$out/bin/ja2-launcher"
    # The tests read externalized/ relative to the working directory; run
    # them against the installed data, not the build tree's copy.
    export HOME="$(mktemp -d)"
    (cd "$out/share/ja2" && "$out/bin/ja2" -unittests)
    # The wrapper created the user's patch file from the template.
    cmp "$out/share/ja2/game.patch.json.template" "$HOME/.ja2/data/game.patch.json"
    runHook postInstallCheck
  '';

  meta = {
    description = "Jagged Alliance 2 engine with community fixes";
    homepage = "https://ja2-stracciatella.github.io/";
    changelog = "https://github.com/ja2-stracciatella/ja2-stracciatella/releases/tag/v${finalAttrs.version}";
    license = {
      fullName = "Strategy First Inc. Source Code License Agreement";
      url = "https://github.com/ja2-stracciatella/ja2-stracciatella/blob/v${finalAttrs.version}/SFI%20Source%20Code%20license%20agreement.txt";
      free = false;
    };
    platforms = [ "x86_64-linux" ];
    mainProgram = "ja2-launcher";
  };
})
