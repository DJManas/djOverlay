# colibri -- C inference engine for large MoE models (experts hot on GPU,
# warm in RAM, cold streamed from NVMe).
#
# Based on upstream's own flake.nix, with three differences:
#  - VK=1: Vulkan backend for AMD/Intel iGPUs (upstream's flake is CPU-only).
#    The engines dlopen libvulkan.so.1 at runtime instead of linking it, so
#    vulkan-loader is added to their RUNPATH by hand; the loader then finds the
#    driver's ICD through /run/opengl-driver as usual on NixOS.
#  - Slim Python: only what `coli` (setup/download/chat/serve) imports. The
#    offline converters (`coli convert`) additionally need torch/safetensors,
#    use upstream's devShell for those.
#  - profiles/, shaders/*.spv and every tools/ file are installed: coli and
#    the engines read them relative to their own directory, and `make install`
#    copies only tools/*.py.
#
# Models are NOT part of the package: `coli setup` downloads them at runtime
# into ~/colibri-models (override with --dir). State goes to ~/.local/share
# and ~/.config/colibri.
{
  lib,
  stdenv,
  buildNpmPackage,
  fetchFromGitHub,
  makeWrapper,
  patchelf,
  python3,
  shaderc,
  vulkan-headers,
  vulkan-loader,
  # Upstream's portable default. "native"/"znver5" is faster on the build
  # machine but ties the binary to that CPU.
  arch ? "x86-64-v3",
}:
let
  version = "2.1.0";
  src = fetchFromGitHub {
    owner = "JustVugg";
    repo = "colibri";
    tag = "v${version}";
    hash = "sha256-tprKSVSem+Jt/2wl54hh1qAQ9hmWxsY+ZQiVQCT9+tI=";
  };
  # The web dashboard (web/, React + Vite). `make install` skips it when
  # web/dist is missing, and `coli setup` then tries to fetch a prebuilt one
  # from the GitHub release and copy it next to coli -- into the read-only
  # store. Built here instead, and installed where coli looks for it.
  web = buildNpmPackage {
    pname = "colibri-web";
    inherit version src;
    sourceRoot = "${src.name}/web";
    npmDepsHash = "sha256-dSBj0ugEctPY18JWe5ajsVQFy2kWvgLYLzuwIs39HLs=";
    installPhase = ''
      runHook preInstall
      cp -r dist $out
      runHook postInstall
    '';
  };
  pythonEnv = python3.withPackages (ps: with ps; [
    huggingface-hub
    numpy
    pypdf
  ]);
  # Every engine `make install` builds; deepseek_v4 is optional (see below).
  engines = [
    "colibri"
    "deepseek_v41"
    "gliner_decide"
    "glm53"
    "inkling"
    "kimi_k3"
    "laya"
    "mimo"
    "olmoe"
    "qwen36"
    "qwen38"
    "qwenimage"
  ];
in
stdenv.mkDerivation {
  pname = "colibri";
  inherit version src;

  passthru = { inherit web; };

  nativeBuildInputs = [
    makeWrapper
    patchelf
    shaderc # glslc, compiles the SPIR-V shaders
  ];
  buildInputs = [
    stdenv.cc.cc.lib # libgomp
    vulkan-headers
  ];

  enableParallelBuilding = true;

  buildPhase = ''
    runHook preBuild
    make -C c -j$NIX_BUILD_CORES install ARCH=${arch} VK=1 \
      DESTDIR=$out PREFIX= BINDIR=/bin LIBEXECDIR=/lib/colibri
    runHook postBuild
  '';

  installPhase = ''
    runHook preInstall
    cp -r c/profiles $out/lib/colibri/
    cp -rn c/tools/. $out/lib/colibri/tools/
    # The compiled Vulkan shaders: the engines load them from shaders/ beside
    # themselves, and coli setup only picks Vulkan when shaders/qmatmul.spv is
    # there -- but `make install` doesn't copy them.
    install -Dm644 -t $out/lib/colibri/shaders c/shaders/*.spv
    mkdir -p $out/lib/colibri/web
    cp -r ${web} $out/lib/colibri/web/dist

    # coli resolves engines relative to its own dir, so it lives beside them;
    # $out/bin/coli is the Python wrapper. COLI_VULKAN=1 makes the VK=1
    # engines actually use the GPU (overridable: COLI_VULKAN=0 coli ...).
    # LD_LIBRARY_PATH: coli's own hardware probe (setup_hw.py) ctypes-loads
    # libvulkan.so.1 too, and the engines' RUNPATH doesn't help Python.
    mv $out/bin/coli $out/lib/colibri/coli
    makeWrapper ${pythonEnv}/bin/python $out/bin/coli \
      --add-flags $out/lib/colibri/coli \
      --set PYTHONPATH $out/lib/colibri \
      --prefix LD_LIBRARY_PATH : ${lib.makeLibraryPath [ vulkan-loader ]} \
      --set-default COLI_VULKAN 1
    runHook postInstall
  '';

  # After fixupPhase, whose RPATH shrinking would drop vulkan-loader again
  # (nothing NEEDs it, the engines only dlopen it).
  postFixup = ''
    for e in ${lib.concatStringsSep " " engines} deepseek_v4; do
      [ -e $out/lib/colibri/$e ] || continue
      patchelf --add-rpath ${lib.makeLibraryPath [ vulkan-loader ]} $out/lib/colibri/$e
    done
  '';

  # `make test-c` isn't sandbox-safe (SSD probe timing, io_uring); check the
  # install layout instead, like upstream's flake does.
  doInstallCheck = true;
  installCheckPhase = ''
    runHook preInstallCheck
    export PYTHONDONTWRITEBYTECODE=1
    for e in ${lib.concatStringsSep " " engines}; do
      test -x $out/lib/colibri/$e
      patchelf --print-rpath $out/lib/colibri/$e | grep -q ${vulkan-loader}
    done
    test -d $out/lib/colibri/profiles
    test -f $out/lib/colibri/shaders/qmatmul.spv
    test -f $out/lib/colibri/web/dist/index.html
    $out/bin/coli --version
    PYTHONPATH=$out/lib/colibri ${pythonEnv}/bin/python -c 'import openai_server, setup_flow'
    runHook postInstallCheck
  '';

  meta = {
    description = "Run large MoE models on consumer hardware, experts streamed from disk";
    homepage = "https://github.com/JustVugg/colibri";
    license = lib.licenses.asl20;
    platforms = [ "x86_64-linux" ];
    mainProgram = "coli";
  };
}
