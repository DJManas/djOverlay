# SimulIDE 2 (the 2.0.0 development line, https://simulide.com/p/downloads/)
# -- real-time electronic circuit simulator. nixpkgs' `simulide` is the
# 1.1.0 stable line; this is a separate package so it doesn't replace it.
#
# There is no tagged 2.0.0 release upstream yet, and the commit this source
# export was built from isn't publicly pushed to GitHub (only the versioned
# release archives are), so this tracks the source zip linked from
# https://simulide.com/p/download200/ directly. Re-check that page for a
# newer "Sources" link when bumping this. Upstream also re-uploads changed
# archives under an existing name (R260501's zip changed in 2026-11), so a
# hash mismatch on an unchanged version means: re-check the page and bump.
#
# Build steps follow nixpkgs' simulide package.nix (qmake in build_XX/).
{
  lib,
  stdenv,
  fetchurl,
  fetchFromGitHub,
  unzip,
  libsForQt5,
}:

let
  # The "Sources" export's resources/ is incomplete: no simulide.desktop, no
  # examples/, and only part of data/ (the first R260501 export had no
  # resources/ at all). Fill the gaps from the 1.2.0 git checkout (the same
  # one nixpkgs' simulide uses for versionNum = "1.2.0"), without
  # overwriting anything 2.0 ships itself.
  resourcesSrc = fetchFromGitHub {
    owner = "Arcachofo";
    repo = "SimulIDE-dev";
    rev = "da3a925491fab9fa2a8633d18e45f8e1b576c9d2";
    hash = "sha256-6Gh0efBizDK1rUNkyU+/ysj7QwkAs3kTA1mQZYFb/pI=";
  };
in
stdenv.mkDerivation (finalAttrs: {
  pname = "simulide2";
  version = "2.0.0-${finalAttrs.passthru.build}";

  passthru.build = "R261223";

  src = fetchurl {
    url = "https://simulide.com/p/fls/SimulIDE_2-${finalAttrs.passthru.build}_Sources.zip";
    hash = "sha256-d3Ijx4rxm+/jP24VP6UZfbx2JQdNK0Rjgi0DBHTmrwY=";
  };

  # Raw zip containing "SimulIDE_2-<build>_Sources/{qemu_simulide,simulide_2}/"
  # -- only the simulide_2 subtree is wanted.
  sourceRoot = "SimulIDE_2-${finalAttrs.passthru.build}_Sources/simulide_2";

  postPatch = ''
    cp -rn --no-preserve=mode ${resourcesSrc}/resources/. resources/

    sed -i resources/simulide.desktop \
      -e "s|^Name=.*$|Name=SimulIDE 2|" \
      -e "s|^Exec=.*$|Exec=simulide2|" \
      -e "s|^Icon=.*$|Icon=simulide2|"
  '';

  preConfigure = ''
    cd build_XX
  '';

  nativeBuildInputs = [
    unzip
    libsForQt5.qmake
    libsForQt5.wrapQtAppsHook
  ];

  buildInputs = [
    libsForQt5.qtserialport
    libsForQt5.qtmultimedia
    libsForQt5.qttools
  ];

  # 2.0.0's build_XX/SimulIDE_Build.pro dropped the $(COPY_DIR) step that
  # 1.1.0/1.2.0's SimulIDE.pro used to place resources/{data,examples}
  # next to the built binary (nothing else in the qmake project replaces
  # it), so copy them directly from the source tree instead.
  installPhase = ''
    runHook preInstall

    install -Dm644 ../resources/simulide.desktop "$out/share/applications/simulide2.desktop"
    install -Dm644 ../resources/icons/simulide.png "$out/share/icons/hicolor/256x256/apps/simulide2.png"

    pushd executables/SimulIDE_*
    # Keep the relative bin/ and share/simulide/ layout in a private prefix.
    simulideDir="$out/libexec/simulide2"
    install -Dm755 simulide "$simulideDir/bin/simulide"
    mkdir -p "$simulideDir/share/simulide" "$out/bin"
    cp -r ../../../resources/data ../../../resources/examples "$simulideDir/share/simulide/"
    ln -s "$simulideDir/bin/simulide" "$out/bin/simulide2"
    popd

    runHook postInstall
  '';

  dontWrapQtApps = true;
  postFixup = ''
    simulideDir="$out/libexec/simulide2"
    # Subcircuits start applicationDirPath()/simulide, so the wrapper has to
    # keep that name. --argv0 sets the Qt application name, which puts the
    # settings in $XDG_DATA_HOME/simulide2 for both entry points.
    wrapQtApp "$simulideDir/bin/simulide" \
      --argv0 simulide2
  '';

  meta = {
    description = "Real-time electronic circuit simulator, SimulIDE 2 development line";
    homepage = "https://simulide.com/";
    license = lib.licenses.agpl3Only;
    platforms = [ "x86_64-linux" ];
    mainProgram = "simulide2";
  };
})
