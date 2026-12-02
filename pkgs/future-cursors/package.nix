# yeyushengfan258/Future-cursors -- macOS-inspired X cursor theme. The repo
# has no tags/releases (never versioned), so this pins the latest commit --
# the repo's been inactive since 2021-07-16.
{
  lib,
  stdenvNoCC,
  fetchFromGitHub,
}:

stdenvNoCC.mkDerivation {
  pname = "future-cursors";
  version = "0-unstable-2021-07-16";

  src = fetchFromGitHub {
    owner = "yeyushengfan258";
    repo = "Future-cursors";
    rev = "587c14d2f5bd2dc34095a4efbb1a729eb72a1d36";
    hash = "sha256-ziEgMasNVhfzqeURjYJK1l5BeIHk8GK6C4ONHQR7FyY=";
  };

  # Mirrors the repo's own install.sh: copy dist/ verbatim to
  # <icons>/Future-cursors (dist/index.theme declares Name=Future Cursors).
  installPhase = ''
    runHook preInstall
    mkdir -p $out/share/icons/Future-cursors
    cp -r dist/* $out/share/icons/Future-cursors/
    runHook postInstall
  '';

  meta = {
    description = "Future cursor theme for Linux desktops";
    homepage = "https://github.com/yeyushengfan258/Future-cursors";
    license = lib.licenses.gpl3Only;
    platforms = lib.platforms.linux;
  };
}
