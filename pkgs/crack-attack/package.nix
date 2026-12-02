# aluminumangel.org/attack -- 2002-era OpenGL/GLUT falling-blocks game. Not
# actually SDL-based despite some older descriptions floating around; needs
# libGL/libGLU/freeglut/X11 only.
{
  lib,
  stdenv,
  fetchurl,
  imagemagick,
  copyDesktopItems,
  makeDesktopItem,
  libGL,
  libGLU,
  libglut,
  libX11,
  libXi,
  libXmu,
  libXext,
}:

stdenv.mkDerivation (finalAttrs: {
  pname = "crack-attack";
  version = "1.1.10";

  src = fetchurl {
    url = "https://aluminumangel.org/attack/crack-attack-${finalAttrs.version}.tar.gz";
    hash = "sha256-pKe2eiKqPcMCKbiilaNePOhowHNWn1BC911CnhJwt8E=";
  };

  nativeBuildInputs = [
    imagemagick
    copyDesktopItems
  ];

  buildInputs = [
    libGL
    libGLU
    libglut
    libX11
    libXi
    libXmu
    libXext
  ];

  # This 2006-era `configure` script's own compiler-sanity test uses bare
  # K&R-style `main(){return(0);}`, which GCC 14+ rejects by default
  # (-Wimplicit-int is now an error). Unrelated to the game's own source.
  env.NIX_CFLAGS_COMPILE = "-Wno-implicit-function-declaration -Wno-implicit-int -Wno-int-conversion";

  postPatch = ''
    # Game.h's `max(a,b)` macro (guarded by a now-pointless `#ifndef max`)
    # leaks into libstdc++'s own internal use of the identifier "max" in
    # <sstream>'s template bodies once anything transitively includes it,
    # breaking the build under modern libstdc++. Rename rather than drop it
    # (its one call site in obj_sign.cxx uses it as an array bound) to keep
    # this a pure rename with no semantic change.
    sed -i \
      -e '/^#ifndef max$/,/^#endif$/{/^#ifndef max$/d; /^#endif$/d; s/define max(a, b)/define ATTACK_MAX(a, b)/}' \
      src/Game.h
    sed -i 's/\bmax(DC_NUMBER_SMALL_SIGN_SUBTEXTURES, DC_NUMBER_LARGE_SIGN_SUBTEXTURES)/ATTACK_MAX(DC_NUMBER_SMALL_SIGN_SUBTEXTURES, DC_NUMBER_LARGE_SIGN_SUBTEXTURES)/' \
      src/obj_sign.cxx

    # Modern libstdc++ headers no longer transitively pull in <cstring>;
    # TextureLoader.h uses strncpy() without including it directly.
    sed -i '/#include <GL\/glut.h>/a #include <cstring>' src/TextureLoader.h

    # Redundant self-qualification ("class ClassName { ... ClassName::method()
    # {} }") was tolerated pre-C++11; ISO C++ forbids it and modern GCC
    # treats it as a hard error.
    sed -i 's/static inline void ScoreRecordManager::timeStep/static inline void timeStep/; s/static inline GLubyte \*ScoreRecordManager::chooseTexture/static inline GLubyte *chooseTexture/' src/ScoreRecordManager.h
    sed -i 's/static inline bool Score::topRank/static inline bool topRank/' src/Score.h
  '';

  desktopItems = [
    (makeDesktopItem {
      name = "crack-attack";
      desktopName = "Crack Attack!";
      comment = "Falling-blocks puzzle game";
      exec = "crack-attack --solo";
      icon = "crack-attack";
      categories = [
        "Game"
        "ArcadeGame"
      ];
    })
  ];

  postInstall = ''
    mkdir -p "$out/share/icons/hicolor/256x256/apps"
    magick data/logo.tga "$out/share/icons/hicolor/256x256/apps/crack-attack.png"
  '';

  meta = {
    description = "Simple OpenGL-based falling-blocks action game";
    homepage = "https://aluminumangel.org/attack/";
    license = lib.licenses.gpl2Plus;
    platforms = lib.platforms.linux;
    mainProgram = "crack-attack";
  };
})
