<p align="center"><img src="work/mods/repain_logo.png" width="720" alt="REPAIN"></p>

<p align="center"><b>PAIN (PS3) statically recompiled to native Windows x64</b><br>
07.60 title update · DirectX 12 · locked 30 FPS · 60 FPS frame interpolation · up to 4× internal resolution · DLC included</p>

# REPAIN

REPAIN is a static recompilation of **PAIN** (PS3) with [ps3recomp](https://github.com/sp00nznet/ps3recomp): the
game's PowerPC and SPU code is translated to C++ ahead of time and runs as a regular Windows program, with a
Direct3D 12 renderer in place of the RSX. It is not an emulator.

**REPAIN does not include the game.** You need your own copy of **PAIN (Europe, BCES00548)**: a decrypted disc image
(`.iso`), a `.zip` that contains one, or a folder dump of the disc.

## Play

1. Download both assets of the latest **[release](https://github.com/MrChamiks/REPAIN/releases)**:
   `REPAIN-760-1-programme.zip` and `REPAIN-760-2-update.zip`.
2. Extract them **into the same folder** (for example `C:\Games\REPAIN`; avoid `Program Files` and OneDrive).
3. Run **`InstallPain.cmd`** and select your PAIN disc image. The installer copies the game files and checks every
   one of them against a clean PAIN (Europe) disc. It takes about a minute.
4. Run **`PlayPain760.cmd`**. The **first launch** installs the game data from the disc, as the PS3 did. This takes
   a few minutes and happens only once: let it finish.

Requirements: Windows 10 or 11 64-bit, a DirectX 12 GPU, about 5 GB of free space.

Controls: an XInput (Xbox) pad, or the keyboard: arrows = d-pad, Z / X / A / S = cross / circle / square / triangle,
Q / W = L1 / R1, 1 / 2 = L2 / R2, Enter = START, Tab = SELECT.

**F1** in game opens the settings: internal resolution (×1 to ×4), 60 FPS frame interpolation, vertical sync,
borderless window (also **Alt+Enter**), FPS counter, game language (English, Français, Deutsch, Español, Italiano). **F2** opens the trophy list.

| What | Where |
|---|---|
| Settings | `work\repain_settings.ini` |
| Saves | `work\gamedata` |
| Trophies | `work\gamedata\trophies` |
| Replays (the game's cache) | `work\hdd1` |
| Log (attach it to bug reports) | `work\last_run760.log` |

To update REPAIN, extract the new release over your folder: your game files, saves and settings are kept.

### What you get
- The last title update (07.60): every theme (Downtown, Amusement Park, Gym, Movie Lot, Area 51, Fortress,
  Playground, Hurt Falls, Ski Area, Museum…), mode and character.
- The DLC: Kato-San, Elvira, The Hoff, George Takei, Andy Dick, Flavor Flav, Fat Princess, the Mime, the Elf,
  Smooth Jarvis, the Museum and Ski Area themes, Speed Oocher…
- Every main-menu mode unlocked from the start (`PAIN_NO_UNLOCK=1` keeps the game's own rule).
- The game's own progression and saves, as on the console (autosave when a level ends), and replays.
- The 29 trophies, with a PS3-style notification and the **F2** list, in the game's language.
- Local multiplayer, 2 to 4 players.
- **30 FPS mode: solid.** **60 FPS mode** (frame interpolation): not perfect yet, but very playable.
- Texture replacements: `work\mods\textures.txt` (`<hash> <png>`; `PAIN_TEX_LIST=1` logs the hashes).

### Known issues
- PlayStation Move modes need a Move controller: not playable.
- Online play is closed (no PSN servers).
- F1 and F2 work from the keyboard only.
- PAINball stops for ~0.4 s at each turn change, and Museum FreePlay3 has heavier frames: both come from the game's
  own code (Havok physics), not from the renderer.

## Repository

This repository holds the port's sources and scripts, the installer (`InstallPain.cmd`, `installer/`), the ps3recomp
patch, the code lifted from the 07.60 title update (the EBOOT in `work/recompiled760/`, the 159 level-script modules
in `port/prx760/` with their images in `game/prx760_lifted/`, the SPU jobs in `port/spu_jobs760/`), the DLC licences
(`game/update760/USRDIR/edats`, `work/dlc`) and the mods (`work/mods/`). `NOTES.md` is the full technical log.

Not in the repository:
- the base game: `game/disc` is built by the installer from your own copy;
- the 07.60 update data, `game/update760` (rebuilt from Sony's update packages by `work/update_merge.py`; it is the
  `REPAIN-760-2-update.zip` release asset);
- `tools/`: the portable toolchain (cmake, ninja, llvm, python, MSVC SDK);
- `ps3recomp/`: upstream https://github.com/sp00nznet/ps3recomp at commit
  `a6d76c895f77eb30b90a806c830544e61821b77f`, with `patches/ps3recomp-pain.patch` applied
  (`git apply ../patches/ps3recomp-pain.patch` from inside the checkout).

## Building

With `tools\cmake\bin`, `tools\ninja` and `tools\llvm\bin` in the PATH (the defaults of `port\CMakeLists.txt` cover
the rest: 07.60, `work\recompiled760`, `game\EBOOT_0760.ELF`, `..\ps3recomp`):

    cmake -S port -B port/build760 -G Ninja -DCMAKE_BUILD_TYPE=Release -DCMAKE_TOOLCHAIN_FILE=<repo>/port/toolchain-portable.cmake
    cmake --build port/build760 -j 8

A full build takes ~10-12 min (ThinLTO). Run the game with `PlayPain760.cmd`.

**PGO.** The build uses `port\pgo\pain760.profdata` automatically (`-DPAIN_PGO=OFF` to build without it). Redo it
after any new lift: build with `-DPAIN_PGO=GEN` in a separate folder, run `work\pgo_train.ps1 -Exe <instrumented exe>`
(Museum + Downtown, ~5 min), copy `merged.profdata` over `port\pgo\pain760.profdata`, then rebuild.

**ps3recomp changes** live in `patches/ps3recomp-pain.patch`. Regenerate it before each commit with
`git -C ps3recomp diff`, then append the untracked files (`tools/ppu_regcache.py`, `libs/network/sceAd.[ch]`,
`libs/system/cellSearch.[ch]`) with `git diff --no-index /dev/null <file>`.

**Release.** `work\make_release.py` packs the two zips into `work\release`; `work\gh_release.py <tag> <title>
work\release\notes.md work\release\*.zip` creates the GitHub release and uploads them.

## About

REPAIN is a fan preservation project, made with the help of AI. It is not affiliated with or endorsed by Sony
Interactive Entertainment or Idol Minds, the publisher and developer of PAIN. If the rights holders ask for this project to be taken down,
it will be.
