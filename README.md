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

1. Download `REPAIN-760-1-programme.zip` from the latest **[release](https://github.com/MrChamiks/REPAIN/releases)**
   and extract it into a folder (for example `C:\Games\REPAIN`; avoid `Program Files` and OneDrive).
2. Run **`REPAIN.exe`** (the launcher) and follow its buttons:
   **DOWNLOAD GAME DATA** fetches and installs `REPAIN-760-2-update.zip` (1.3 GB); **INSTALL GAME** asks for your
   PAIN disc image, copies the game files and checks every one of them against a clean PAIN (Europe) disc (about a
   minute).
3. Click **PLAY**. The **first launch** installs the game data from the disc, as the PS3 did. This takes a few
   minutes and happens only once: let it finish.

Without the launcher: extract both release zips into the same folder, run `InstallPain.cmd` once, then
`PlayPain760.cmd`.

Requirements: Windows 10 or 11 64-bit, a DirectX 12 GPU, about 5 GB of free space.

Controls: an Xbox pad, a PlayStation pad (DualSense, DualSense Edge or DualShock 4, over USB or Bluetooth; a
DualShock 3, see below), or the keyboard: arrows = d-pad, Z / X / A / S = cross / circle / square / triangle,
Q / W = L1 / R1, 1 / 2 = L2 / R2, Enter = START, Tab = SELECT.

PlayStation pads are read directly, with no Steam or DS4Windows needed, and rumble like Xbox pads (F1 Vibration).
Create / Share (or a touchpad click) is SELECT, Options is START. F1 "PlayStation pads": **Auto** (the default) reads
them only while no Xbox-style pad is connected, so a pad that Steam Input, DS4Windows or an XInput proxy already turns
into an Xbox pad is not seen twice; **Always** reads them next to Xbox pads (use HidHide or turn Steam Input off for that
pad); **Off**.

A DualShock 3 over USB is started by the game itself (it sends the pad the start-up requests Windows' own driver never
does), which may be enough with no driver at all. If it stays silent, or for Bluetooth, install
[DsHidMini](https://github.com/nefarius/DsHidMini) (official releases:
https://github.com/nefarius/DsHidMini/releases):
1. Run the DsHidMini installer (.msi, admin rights) and restart if asked.
2. Plug the DualShock 3 in with a USB cable.
3. In the DsHidMini configuration tool (Start menu), choose the **SXS** or **SDF** mode and apply it: those pass the
   pressure-sensitive buttons to the game (the DS4Windows and XInput modes work too, as an Xbox-style pad).
4. Start REPAIN: the log (`work\last_run760.log`) shows "[cellPad] DualShock 3 connected".
For Bluetooth DsHidMini also needs its BthPS3 driver (https://docs.nefarius.at/projects/DsHidMini/).

The game's own button prompts and the controller picture on the pause menu's CONTROLLER page follow the pad in
use:
- Xbox One / Series: A / B / X / Y for Cross / Circle / Square / Triangle, LB / RB, LT / RT, LS / RS, View / Menu, in
  the menus, the HUD and the tutorial tooltips, and an Xbox One pad on the CONTROLLER page.
- Xbox 360: the same with Back / Start, and a 360 pad. (360 or One is told from the pad's USB id.)
- DualShock 4: Share / Options instead of Select / Start, and a DualShock 4.
- DualSense: Create / Options, and a DualSense.
- DualShock 3 or keyboard: the game's own.

They are texture sets in `work\mods\xbox`, `xbox360`, `ps4` and `ps5`, made from the game's textures by
`work\pad_prompts\pad_prompts.py` (the controller pictures from the photos in `work\pad_prompts\photos`, cut out and
scaled by `pad_photos.py`, never stretched; the CONTROLLER page's callout lines are moved onto each picture's buttons).
`PAD_PROMPTS=xbox`, `xbox360`, `ps` (the PS3's), `ps4` or `ps5` keeps one set.

PlayStation Move modes (CrateShoot, MOVEDarts, Skeet, Bombshell, SuckMode, the ...MOVE challenges) use the mouse as
the Move: point with the cursor, left button = T, right button = MOVE, middle = cross, side buttons = circle / square.
On the Move calibration screen hold the left and right buttons together. The Move is connected only in Move levels
(F1 setting: Auto / Always / Off). If a Move mode asks you to connect the motion controller (PAINdemonium on the
Move, for one), set it to Always while you play it.

**F1** in game opens the settings: internal resolution (×1, ×1.5 = 1080p, ×2 to ×4, changes at once), 60 FPS frame interpolation, vertical sync,
borderless window (also **Alt+Enter**), FPS counter, FPS limit (10 to 25), game language (English, Français, Deutsch,
Español, Italiano), PlayStation Move (mouse), vibration (on by default), PlayStation pads (Auto). **F2** opens the trophy list. PAIN moves its world one step per frame, so
an FPS limit below 30 also slows the game down (15 FPS = half speed); the panel shows the resulting speed.

On an Xbox pad **View + Menu** opens the settings and **View + Y** the trophies; in the panel the d-pad moves, A changes
a setting, B closes, LB / RB change page. On a PlayStation pad: the **PS button** (or Select + Start), **Select +
Triangle**, Cross, Circle, L1 / R1. The panel's hints follow the controller you are using.

| What | Where |
|---|---|
| Settings | `work\repain_settings.ini` |
| Saves | `work\gamedata` |
| Trophies | `work\gamedata\trophies` |
| Replays (the game's cache) | `work\hdd1` |
| Log (attach it to bug reports) | `work\last_run760.log` |

To update REPAIN, click **UPDATE** in the launcher when it shows a new release (or extract the new release over
your folder): your game files, saves and settings are kept.

### What you get
- The last title update (07.60): every theme (Downtown, Amusement Park, Gym, Movie Lot, Area 51, Fortress,
  Playground, Hurt Falls, Ski Area, Museum…), mode and character.
- The DLC: Kato-San, Elvira, The Hoff, George Takei, Andy Dick, Flavor Flav, Fat Princess, the Mime, the Elf,
  Smooth Jarvis, the Museum and Ski Area themes, Speed Oocher…
- Every main-menu mode unlocked from the start (`PAIN_NO_UNLOCK=1` keeps the game's own rule).
- The game's own progression and saves, as on the console (autosave when a level ends), and replays.
- The 29 trophies, with a PS3-style notification and the **F2** list, in the game's language.
- Local multiplayer, 2 to 4 players, also over the internet: **MULTIPLAYER** in the launcher. The host gets a
  join code, friends type it: no port forwarding, and only someone with the code can join (the game traffic is
  encrypted with keys from the code). They see (H.264 video) and hear the host's game and play as controllers 2 to 4
  (`launcher\README.md`, *Multiplayer*). A friend who only joins needs one file: `REPAIN-Join.exe`. The host sees
  each friend's ping, picture rate and bandwidth in a small panel over the game (Ctrl+Shift+N hides it). Single
  player is unchanged: the controller proxy for the friends is used only while hosting.
- **30 FPS mode: solid.** **60 FPS mode** (frame interpolation): not perfect yet, but very playable.
- Texture replacements: `work\mods\textures.txt` (`<hash> <png>`; `PAIN_TEX_LIST=1` logs the hashes).

### Known issues
- Online play is closed (no PSN servers).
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

**Launcher.** `launcher\` holds `REPAIN.exe` (Win32 + GDI+, WinHTTP update check, tar.exe extraction); build it
with the same toolchain, see `launcher\README.md`:

    cmake -S launcher -B launcher/build -G Ninja -DCMAKE_BUILD_TYPE=Release -DCMAKE_TOOLCHAIN_FILE=<repo>/port/toolchain-portable.cmake
    cmake --build launcher/build

**Release.** Build the launcher first, then `work\make_release.py --tag <tag>` packs the two zips into
`work\release` (`REPAIN.exe`, `launcher.ini` and `version.txt` = the tag go into the programme zip);
`work\gh_release.py <tag> <title> work\release\notes.md work\release\*.zip` creates the GitHub release with the
same tag and uploads them.

## About

REPAIN is a fan preservation project, made with the help of AI. It is not affiliated with or endorsed by Sony
Interactive Entertainment or Idol Minds, the publisher and developer of PAIN. If the rights holders ask for this project to be taken down,
it will be.
