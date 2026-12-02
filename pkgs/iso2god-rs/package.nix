# iliazeus/iso2god-rs -- converts Xbox 360 ISOs to Games on Demand (GOD)
# format.
{
  lib,
  rustPlatform,
  fetchFromGitHub,
  pkg-config,
  openssl,
}:

rustPlatform.buildRustPackage (finalAttrs: {
  pname = "iso2god-rs";
  version = "1.8.1";

  src = fetchFromGitHub {
    owner = "iliazeus";
    repo = "iso2god-rs";
    tag = "v${finalAttrs.version}";
    hash = "sha256-Rp3ob6Ff41FiYYaDcxDYzo8/0q3Q65FWfAw7tTCWEKc=";
  };

  cargoHash = "sha256-1q2ruR2FFtIjBBR4E9Z/icbeVaec2QzWWXbHouJ2+do=";

  nativeBuildInputs = [
    pkg-config
  ];

  buildInputs = [
    openssl
  ];

  meta = {
    description = "Tool to convert Xbox 360 ISOs to GOD format";
    homepage = "https://github.com/iliazeus/iso2god-rs";
    license = lib.licenses.mit;
    platforms = lib.platforms.all;
    mainProgram = "iso2god";
  };
})
