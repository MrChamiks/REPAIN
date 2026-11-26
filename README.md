<p align="center"><img src="work/mods/repain_logo.png" width="720" alt="REPAIN"></p>

<p align="center"><b>PAIN (PS3) statically recompiled to native Windows x64</b><br>
07.60 title update · DirectX 12 · 60 FPS frame interpolation · up to 4x internal resolution · DLC included</p>

# REPAIN

REPAIN is a static recompilation of PAIN (PS3, BCES00548 / NPUA80073) with [ps3recomp](https://github.com/sp00nznet/ps3recomp):
the game's PowerPC and SPU code is translated to C++ ahead of time and runs as a regular Windows program, with
a Direct3D 12 renderer in place of the RSX.

## Play

Grab the latest **[release](https://github.com/MrChamiks/REPAIN/releases)**:

1. Download every `REPAIN-760-*.zip` asset and extract them **into the same folder** (they complete each other).
2. Run `PlayPain760.cmd`.

Requirements: Windows 10 or 11 64-bit, a DirectX 12 GPU. An XInput (Xbox) pad, or the keyboard:
arrows = d-pad, Z / X / A / S = cross / circle / square / triangle, Q / W = L1 / R1, 1 / 2 = L2 / R2,
Enter = START, Tab = SELECT.

**F1** in game opens the settings overlay: internal resolution (x1 to x4), 60 FPS frame interpolation, vertical
sync, FPS counter, game language (English, Français, Deutsch, Español, Italiano). Settings are saved in
`work\repain_settings.ini`, saves in `work\gamedata`, the log in `work\last_run760.log`.

### What you get
- The last title update (07.60): every theme (Downtown, Amusement Park, Gym, Movie Lot, Area 51, Fortress,
  Playground, Hurt Falls, Ski Area, Museum, Sore Spots...), modes and characters.
- DLC licences installed: Kato-San, Elvira, The Hoff, George Takei, Andy Dick, Flavor Flav, Mae Ryder, Jay, Fat
  Princess, Fluffer, Fannie, Squadder, Chile, Maxine, Hilde, Creepie, the Cowboy, Souxie, Ivan Tojakov, Ao no Kutsu,
  the Mime, the Elf, Smooth Jarvis, the Museum and Ski Area themes, Speed Oocher...
- Every main-menu mode unlocked from the start (`PAIN_NO_UNLOCK=1` keeps the game's own rule).
- 60 FPS by frame interpolation, with per-object motion vectors (characters, the catapult, debris).
- Texture replacements: `work\mods\textures.txt` (`<hash> <png>`; `PAIN_TEX_LIST=1` logs the hashes).

### Known issues
- PlayStation Move modes need a Move controller: not playable.
- A rare renderer stall (the image freezes while the game runs on). If it happens, wait 30 s before closing:
  the game writes a diagnostic to `work\` (`stall_prof_*.txt` and the log) that helps fix it.

## Repository

This private repository holds the port's sources and scripts, the game's disc files (`game/`, large files in Git
LFS), the 07.60 EBOOT (`game/EBOOT_0760.ELF`) and its lifted code: the EBOOT (`work/recompiled760/`), the 159
level-script modules (`port/prx760/`, their images in `game/prx760_lifted/`) and the SPU jobs (`port/spu_jobs760/`),
the DLC licences (`game/update760/USRDIR/edats`, `work/dlc`) and the mods (`work/mods/`). The playable build itself
is in the releases (`work/make_release.py` packs it).

Not in the repository:
- `tools/` -- the portable toolchain (cmake, ninja, llvm, python, MSVC SDK);
- `ps3recomp/` -- upstream https://github.com/sp00nznet/ps3recomp at commit
  `a6d76c895f77eb30b90a806c830544e61821b77f`, with `patches/ps3recomp-pain.patch` applied
  (`git apply ../patches/ps3recomp-pain.patch` from inside the checkout);
- the 07.60 update data, `game/update760` and `game/update760_install` (rebuilt from Sony's update packages by
  `work/update_merge.py`, see `NOTES.md`, sections "07.60 ..."; also in the release assets).

To build from source, start with `HANDOFF.md` (state, build, measurement), then `NOTES.md` (the full log).
Only the 07.60 title update is built: the original 03.43 disc build was removed on 26 Nov 2026 (it is in the git
history before that date).
