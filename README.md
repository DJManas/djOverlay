# djOverlay

Additional and updated Nix packages for games, console tools and a few
other things I use on NixOS.

**Best effort, no guarantees.** Packages are pinned and updated when I get
to it. Any of them may lag behind upstream, break against a newer nixpkgs, or
be dropped. Only built and tested on `x86_64-linux`.

## Packages

### Games

Complete games, playable without any original game files.

| Package | What it is |
|---|---|
| `crack-attack` | [Crack Attack!](https://aluminumangel.org/attack/), 2002-era OpenGL falling-blocks puzzle game, patched to build with modern GCC |
| `openz` | [OpenZ](https://github.com/playopenz/OpenZ), fan-made 3D remake of Z (prebuilt experimental Linux build, ~5.5 GB download; **unfree**: non-commercial assets) |
| `rapx` | [Red Alert: Project X](https://github.com/heshamhabib/rapx), standalone HD real-time strategy game on a patched OpenRA engine, needs no original game files (pilot version, main snapshot; command `openra-rapx`; ~2.4 GB; **unfree**: a few non-commercial assets) |
| `tyrian3d` | [Tyrian3D](https://github.com/duke4e/Tyrian3D), the vertical shooter Tyrian 2000 on the OpenTyrian2000 engine with a 3D view, HD art, remastered sound, voiced texts and two new episodes; the freeware game data and the Camanis 2 level are included (~650 MB; **unfree**: the HD art is non-commercial). Needs a real Vulkan GPU, software rendering is refused. Settings and saves in `~/.config/tyrian3d` (upstream shares OpenTyrian2000's folder) |
| `ufo-alien-atak` | [UFO Alien Atak](https://github.com/KarelMazanek/UFO-Alien-Atak-OpenSource), Czech UFO defense strategy game (C++/SDL2 port of the original HTML game) with the UAA Mapeditor (development version: tactical combat, mission evaluation and Graphs are unfinished upstream; **unfree**: the music is all rights reserved). Commands `ufo-alien-atak` and `uaa-mapeditor`; saves in `~/.local/share/UFOAlienAtak/NativeDev`, editor maps in `~/.local/share/ufo-alien-atak/maps` |

### Game engines and remakes

Open-source engines for classic games. They need the original game data unless noted.

| Package | What it is |
|---|---|
| `croftengine` | [CroftEngine](https://github.com/stohrendorf/CroftEngine), open-source Tomb Raider 1 engine remake with controller support, Glidos texture packs, better water and lighting, and ghosts of your previous runs (master snapshot of the 3.0 beta). On first start its setup wizard imports the TR1 data (e.g. from the GOG or Steam game) into `~/.local/share/croftengine`, where settings and saves go too. The engine won't start without the soundtrack (`data/tr1/Music/TrackNN.flac` or `data/tr1/AUDIO/NNN.ogg`); the wizard's soundtrack download currently fails (expired certificate upstream), so rip the CD audio tracks from your own game, e.g. GOG's `GAME.GOG`/`GAME.DAT` with `bchunk` |
| `dunecity` | [DuneCity](https://github.com/dunecity-project/dunecity), Dune Legacy (Dune II remake) combined with a Micropolis-style city simulation; upstream bundles the original Dune II files, this package removes them (copy your own Dune II .PAK files into `~/.config/DuneCity/data`) |
| `dunedynasty` | [Dune Dynasty](https://github.com/gameflorist/dunedynasty), remaster of Dune II on the OpenDUNE engine (needs the original Dune II 1.07eu data in `~/.local/share/dunedynasty/data`) |
| `freeserf` | [Freeserf](https://github.com/freeserf/freeserf), open-source remake of The Settlers 1 / Serf City (master snapshot, many fixes since the v0.5 release; needs the DOS `SPAE.PA` (or SPAD/SPAF/SPAU) or the Amiga data files in `~/.local/share/freeserf`, where settings and saves go too) |
| `freesynd` | [Revolt](https://github.com/bni/revolt) (FreeSynd fork by bni, renamed 2026-12-26; command `revolt`, `freesynd` still works), reimplementation of Bullfrog's Syndicate with quality-of-life improvements: fullscreen at the original aspect ratio, integer scaling, zoomed-out view, WASD/mouse panning, high frame rate, better enemy AI. Copy the game's `DATA` directory to `~/.revolt/data` (settings in `~/.revolt/user.conf`, saves next to it; if you used it before the rename, move `~/.freesynd` to `~/.revolt`). GOG Syndicate Plus works too: copy `SYNDICAT/DATA` from the extracted GOG setup, the game detects the version itself |
| `ja2-stracciatella` | [JA2 Stracciatella](https://ja2-stracciatella.github.io/), Jagged Alliance 2 engine with community fixes (**unfree** engine license, requires the original game data); replaces nixpkgs' 0.21.0, which is marked broken there |
| `openapoc` | [OpenApoc](https://github.com/OpenApoc/OpenApoc), open-source reimplementation of X-COM: Apocalypse (needs the original game data) |
| `opend2k` | [OpenD2K](https://github.com/OpenD2K/opend2k), open-source rebuild of Dune 2000 (needs the original game data) |
| `openfodder` | [Open Fodder](https://github.com/OpenFodder/openfodder), open-source engine for Cannon Fodder 1 and 2 (bundled magazine demos, **unfree**; full games need the original data) |
| `openfodder-editor` | [Open Fodder Editor](https://github.com/OpenFodder/editor), campaign and map editor for Open Fodder (master snapshot; needs the retail Cannon Fodder data, the demos are not enough) |
| `openjazz` | [OpenJazz](https://github.com/AlisterT/openjazz), open-source engine for Jazz Jackrabbit 1 (all releases: shareware, CD, Holiday Hare). Two menu entries and commands: **Jazz Jackrabbit** (`OpenJazz`) plays from `~/.local/share/openjazz`, **Holiday Hare** (`openjazz-hh`) from `~/.local/share/openjazz-hh`. Copy the original game files there (create the folder yourself); `OpenJazz <dir>` plays from any other folder |
| `openra-playtest` | [OpenRA](https://www.openra.net/) playtest builds (nixpkgs has only the last stable release); commands `openra-ra-playtest`, `openra-cnc-playtest`, `openra-d2k-playtest`, installable next to nixpkgs' `openra`; downloads the freeware game data itself on first start |
| `opensc2k` | [OpenSC2K](https://github.com/OpenSC2K/OpenSC2K), open-source remake of SimCity 2000 in Rust and Godot, with larger maps, HD graphics packs and mods (on first start choose **Import Assets** and pick your SimCity 2000 folder, e.g. the installed GOG game; data, settings and cities are in `~/.local/share/godot/app_userdata/OpenSC2K`) |
| `reg2` | [reG2](https://github.com/reG2-project/reG2), GTA2 rebuilt natively from its decompiled source, with widescreen, smooth frame rates, a new options menu, gamepad support and new online multiplayer (**unfree**: the reconstructed game code is not licensed; on first start it copies the data from your GTA2 folder, disc image or the free 2004 Rockstar Classics installer into `~/.local/share/reG2`) |
| `relive` | [R.E.L.I.V.E.](https://aliveteam.github.io/), open-source engine for Oddworld: Abe's Oddysee and Abe's Exoddus, reverse-engineered from the originals (**unfree**: no license yet). Menu entries / commands `relive-ao` and `relive-ae`; copy the GOG or Steam game folders to `~/.local/share/relive/ao` and `~/.local/share/relive/ae` (otherwise the Steam install is used, or you are asked once for the folder with the .lvl files); settings, saves and logs are written into that folder |
| `remc2` | [remc2](https://github.com/turican0/remc2), Magic Carpet 2 recoded from the original binaries to C++, with HD graphics (Vulkan), VR and Magic Carpet 1 / Hidden Worlds support (alpha releases; **unfree**: the recoded code is Bullfrog's). Menu entry with actions for each game, or `remc2 [--game mc1\|mc1hw]`. Game data goes to `~/.local/share/remc2`: for the GOG Magic Carpet 2, copy its `GAME/NETHERW` folder to `MC2/NETHERW` and extract the CD image into `MC2/CD_Files` (`bchunk game.gog game.ins cd && 7z x cd01.iso`); Magic Carpet 1 goes to `MC1/CARPET.CD` and `MC1/CD_Files`. Both folders are needed: remc2 checks only the game folder, and without the CD files it crashes on start (segmentation fault). Config in `~/.config/remc2/config.json` (copy the default from the package's `libexec/remc2/config.json` to change it); saves and `log.txt` in the data folder |
| `s25rttr` | [Return To The Roots](https://www.siedler25.org), open-source remake of The Settlers II (master snapshot like the official builds; binaries `s25client` and the map editor `s25edit`; needs the original game data in `~/.s25rttr/S2`) |
| `strike-hd` | [Strike Remastered Collection HD](https://github.com/Icedomega13/StrikeHDCollection), Desert Strike, Jungle Strike and Urban Strike recompiled from the Sega Genesis games, with widescreen, HD graphics packs, minimap, rewind and save states (**unfree**: the result contains the games). **Needs your own ROMs to build**, see below |
| `trx-tombraider` | [TRX](https://github.com/LostArtefacts/TRX), open-source engine for Tomb Raider I, II and III with their expansions (Unfinished Business, The Golden Mask, The Lost Artifact), many fixes and enhancements; the free TR1 PC demo and TR2 Golden Mask levels are included (**unfree** shipped assets). Command `TRX`, menu entry with one action per game; copy the original game files into `~/.local/share/trx/games/<tr1\|tr2\|tr3\|...>/`, which already holds links to the shipped files; settings in `~/.config/trx`. Named so because nixpkgs' `trx` is an unrelated audio tool |

**openjazz game data:** the CD and "Complete" editions already contain Holiday Hare as episode X, so everything goes into `~/.local/share/openjazz`. A standalone Holiday Hare ('94/'95) uses the same file names as Jazz Jackrabbit (`MENU.000`, `PANEL.000`, `SOUNDS.000`, ...), so keep it separate in `~/.local/share/openjazz-hh` and start it with the Holiday Hare entry. Settings are shared in `~/.config/openjazz`.

**strike-hd ROMs:** the game is generated from the ROMs at build time, so they have to be in the Nix store first. Use unzipped raw dumps (USA/Europe) with exactly these names:

| File | SHA-1 |
|---|---|
| `desert_strike.bin` | `d7e7d8c358eb845b84fb08f904cc0b95d0a4053d` |
| `jungle_strike.bin` | `7a7568e39341b1bb218280ee05c2b37c273317b5` |
| `urban_strike.bin` | `897a8f6a08d6d7d6e5316f8047532b3e4603e705` |

```sh
nix-store --add-fixed sha1 desert_strike.bin jungle_strike.bin urban_strike.bin
```

Leave out a game you don't have with `strike-hd.override { withUrban = false; }` (also `withDesert`, `withJungle`). The installed package refers to the ROMs, so garbage collection keeps them as long as it is installed; keep your own copies anyway. Don't push the result to a public binary cache. Settings and saves are in `~/.local/share/DesertStrikeHD/DesertStrikeHD`.

**reg2 crashes:** this build differs from upstream's (Nix compiler hardening, a source patch in `pkgs/reg2/`), so a crash may come from the packaging rather than from reG2 itself. Report it in [this repository's issues](https://github.com/DJManas/djOverlay/issues) first, not upstream. Attach the crash report and the terminal output of `reg2`:

```sh
coredumpctl -1 info --no-pager .reg2-wrapped > reg2-crash.txt
```

The report contains your hostname, user name and paths: check it before posting.

### Xbox 360 tools

| Package | What it is |
|---|---|
| `iso2god-rs` | [iso2god-rs](https://github.com/iliazeus/iso2god-rs), converts Xbox 360 ISOs to Games on Demand (GOD) format |
| `velocity-next` | [Velocity-Next](https://github.com/Mordaur/Velocity-Next), Qt GUI to browse and edit Xbox 360 files (STFS/GOD packages, FATX drives, ...) |

### Other

| Package | What it is |
|---|---|
| `colibri` | [colibri](https://github.com/JustVugg/colibri), inference engine for large MoE models (Vulkan build, `x86-64-v3` CPUs; `colibri.override { arch = "native"; }` for your own CPU) |
| `future-cursors` | [Future cursors](https://github.com/yeyushengfan258/Future-cursors), macOS-inspired X cursor theme |
| `simulide2` | [SimulIDE 2](https://simulide.com/p/download200/), electronic circuit simulator, 2.0.0 development builds (nixpkgs' `simulide` is the stable 1.1.0); binary is `simulide2` |
| `steamcleaner` | [SteamCleaner](https://github.com/Solganis/SteamCleaner), GUI that reclaims disk space left by Steam, Epic, EA App, GOG Galaxy and Ubisoft Connect (prebuilt release) |
| `zed-platformio` | [zed-platformio](https://github.com/igor-mauricio/zed-platformio), PlatformIO helper CLI for the Zed editor (needs `pio` on PATH) |

## Usage

Try one without installing:

```sh
nix run github:<owner>/djOverlay#opend2k
```

Or add the overlay to a flake-based NixOS / Home Manager config, so the
packages are built against your own nixpkgs:

```nix
{
  inputs.djOverlay.url = "github:<owner>/djOverlay";
  inputs.djOverlay.inputs.nixpkgs.follows = "nixpkgs";

  # ...then in a NixOS module:
  nixpkgs.overlays = [ inputs.djOverlay.overlays.default ];
  environment.systemPackages = [ pkgs.opend2k ];
}
```

Some packages are unfree (marked in the table). Through the overlay they need
`nixpkgs.config.allowUnfree = true` in your config, like any unfree package;
`nix run`/`nix build` on this flake's own `packages` output builds them
directly (naming the package is the opt-in).

SimulIDE 2 stores its settings under `$XDG_DATA_HOME/simulide2` (by default
`~/.local/share/simulide2`). Earlier builds used the `simulide` directory,
which is also where stable SimulIDE stores its settings.

JA2 Stracciatella's launcher shows the bundled `externalized/game.json`,
which is read-only in the Nix store. Change game rules in
`~/.ja2/data/game.patch.json` instead: `ja2` and `ja2-launcher` create it on
first start from a commented template (never overwritten; delete it to get
the template back). It is a [JSON Patch](https://jsonpatch.com/) applied on
top of the bundled file, so updates still bring new defaults. Launcher
settings (game directory, resolution, ...) are in `~/.ja2/ja2.json`.

## Layout

Every `pkgs/<name>/package.nix` is a standard `callPackage` file and becomes
the package `<name>`; nothing else needs registering, except an entry in
`scripts/check-updates.sh` (the update check flags packages without one).

## Checking for updates

```sh
nix run .#check-updates
```

lists every package with its pinned version and whether upstream has a
newer release. For packages pinned to a commit, it reports when the
upstream branch tip differs from the pin.
Set `GITHUB_TOKEN` if you hit GitHub's anonymous rate limit (60 requests/hour).

## Updating a package

From the repository root:

```sh
nix run .#update -- colibri                    # newest upstream release, prereleases skipped
nix run .#update -- openapoc --nightly         # prereleases included (OpenApoc has nothing else)
nix run .#update -- colibri --version 2.3.0    # a specific version
nix run .#update -- colibri --version=skip     # version already edited, fix hashes only
nix run .#update -- zed-platformio --version=branch   # packages pinned to a commit
nix run .#update -- freesynd --version=branch --no-build   # keep the new pin even if it doesn't build
```

It runs [nix-update](https://github.com/Mic92/nix-update), which edits
`pkgs/<name>/package.nix` in place: the version, the source hash and the
dependency hashes (cargo, npm, ...). Then it builds the package; if the update
or the build fails, `pkgs/<name>` is put back as it was before, so the last
working pin stays (`--no-build` skips this). Review with `git diff`.
Any other nix-update option can be passed.
`--nightly` and `--version` are mutually exclusive.
GitHub versions come from the releases API (60 anonymous requests/hour; set
`GITHUB_TOKEN` if you hit the limit), which marks prereleases reliably.

Further sources that follow the package version (trx-tombraider's release zip)
are updated too if the package lists them in `passthru.versionedSources`.
A package can limit which upstream tags are taken with `passthru.versionRegex`
(remc2: only the releases with Magic Carpet 1); an explicit `--version` isn't
filtered.

Not covered: `simulide2` (edit `passthru.build`, then use `--version=skip`),
`crack-attack` (no upstream releases), and extra sources that don't follow
the package version (ja2-stracciatella's bundled libraries, simulide2's
resources): update those by hand. `strike-hd` updates normally, but only with
the ROMs in the store.

## License

The Nix expressions in this repository are MIT-licensed (see `LICENSE`), like
nixpkgs. That covers only the packaging, not the packaged software: each
package's own license is in its `meta.license`.

## CI

`.github/workflows/build.yml` checks the flake and builds the update checker
in a separate job. The build matrix uses the pinned nixpkgs on pushes, pull
requests, and manual runs. Weekly runs apply the overlay to the newest
`nixos-26.05`.
