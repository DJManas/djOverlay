# igor-mauricio/zed-platformio -- PlatformIO helper CLI for the Zed editor
# (build/upload/monitor, and `lsp` writes the clangd config for a project).
# Needs the PlatformIO CLI (`pio`) on PATH at run time.
#
# Pinned to the latest master commit: the only tag (v0.1.0) is two commits
# behind it (it lacks the LICENSE.md commit and "fix: incomplete install
# command").
{
  lib,
  buildGoModule,
  fetchFromGitHub,
}:

buildGoModule {
  pname = "zed-platformio";
  version = "0.1.0-unstable-2024-12-22";

  src = fetchFromGitHub {
    owner = "igor-mauricio";
    repo = "zed-platformio";
    rev = "5501510f50775d7d8f1d8e6d1ea81f0250b2923e";
    hash = "sha256-0or//tcp91RNJvXbeTYWMYdSBLWWhqCH+Huu2Zw5HM4=";
  };

  vendorHash = "sha256-hocnLCzWN8srQcO3BMNkd2lt0m54Qe7sqAhUxVZlz1k=";

  subPackages = [
    "."
  ];

  buildFlags = [
    "-mod=readonly"
  ];

  meta = {
    description = "PlatformIO helper CLI for the Zed editor";
    homepage = "https://github.com/igor-mauricio/zed-platformio";
    license = lib.licenses.mit;
    platforms = lib.platforms.linux;
    mainProgram = "zed-platformio";
  };
}
