# REPAIN launcher (`REPAIN.exe`)

A small native Win32 + GDI+ window that sits at the root of the game folder, next to `PlayPain760.cmd`.
**Players can simply run `REPAIN.exe`**: with only `REPAIN-760-1-programme.zip` extracted, the launcher downloads the
game data and installs the game from their disc image itself. `InstallPain.cmd` and `PlayPain760.cmd` still work
without it.

The main (big) pill shows the first step still to do, the others follow as smaller pills:
**DOWNLOAD GAME DATA** -> **INSTALL GAME** -> **UPDATE** (a newer release) -> **PLAY**.

- **DOWNLOAD GAME DATA** (while `game\update760\USRDIR` is missing) downloads `REPAIN-760-2-update.zip` of the
  latest release, with the progress bar, extracts it with `tar.exe` and records its size in
  `work\launcher_state.ini` (the same code path as UPDATE; if the start-up check failed, it asks GitHub again).
- **INSTALL GAME** (while `game\disc\PS3_GAME\USRDIR\EBOOT.BIN` is missing) opens a file dialog ("Select your PAIN
  (Europe, BCES00548) disc image", `*.iso;*.zip`), then runs
  `powershell -NoProfile -ExecutionPolicy Bypass -File installer\install_pain.ps1 -Source <file> -Root <folder> -NoPause`
  with no window. Its output comes through a pipe: the latest line is the status ("Extracting...", "Mounting...",
  "Copying...", "Checking the files..."), with a sweeping bar. Exit code 0 shows "Game installed"; otherwise the
  installer's `ERROR:` line is shown in red and the button stays. Every installer line is also in `work\launcher.log`.
- **PLAY** (once both are there) runs `PlayPain760.cmd` with no console window, minimises the launcher while the
  game runs and brings it back when the game exits.
- **Update check** when the launcher starts (on a worker thread, WinHTTP, User-Agent `REPAIN-Launcher`):
  `GET https://api.github.com/repos/<repo>/releases/latest`, then compares `tag_name` with `version.txt`.
  A 404 (private repo, no release yet) or no network shows "Could not check for updates (...)".
- **UPDATE** downloads `REPAIN-760-1-programme.zip`, plus `REPAIN-760-2-update.zip` only when its asset `size`
  differs from the one recorded in `work\launcher_state.ini` or `game\update760` is missing. The zips are saved
  in the game folder as `*.part`, then extracted over it with Windows' `tar.exe` (no console window, data zip
  first, programme zip last). The running `REPAIN.exe` is renamed to `REPAIN.exe.old` first, so the new one can
  be written; `*.old` and `*.part` leftovers are deleted at the next start. `work\gamedata`, `work\hdd1`,
  `work\repain_settings.ini` and `work\launcher_state.ini` are never written (the zips do not contain them, and
  tar gets `--exclude` for each). If anything fails, `version.txt` is put back, so the update is offered again.
- **MULTIPLAYER** (always shown: joining needs no game files) opens a small dialog, see *Multiplayer* below.
- **Open logs folder** opens `work\`; **Discord** opens the `discord=` link (hidden when empty);
  **Release notes** opens the release page; **Check again** repeats the check.

The launcher writes its own log to `work\launcher.log` (tar's messages to `work\launcher_tar.log`).
The look follows `mockup.png`; `mockup_vs_idle.png` puts the mockup above a real screenshot, and `shots\`
has the window in each state.

## Files

| File | |
|---|---|
| `src\main.cpp` | window, drawing, PLAY / INSTALL, update check and update |
| `src\http.cpp`, `src\http.h` | WinHTTP GET into memory / into a file with progress |
| `src\json.h` | a minimal JSON reader for the release answer |
| `src\netplay.cpp`, `src\netplay.h` | MULTIPLAYER: the dialog, the host (capture, sound, players) and the join window |
| `src\netshared.h` | the shared memory between the host and the controller proxy |
| `src\present.cpp`, `src\present.h` | the join window's Direct3D 11 picture and shader chain |
| `xinput_proxy\` | `xinput1_4.dll` for `port\build760`: the remote players' controllers |
| `shaders\` | packed as `shaders\`: `chain.txt`, an example pass, how to write one |
| `test\nettest.cpp` | `repain_nettest.exe`: automated MULTIPLAYER tests and several players on one PC |
| `test\fake_xinput.cpp` | TEST ONLY: scripted controllers for `repain_nettest pads` where there are none |
| `test\mingw-w64.cmake` | MinGW-w64 cross toolchain (CI / Linux builds) |
| `res\launcher.rc` | icon, `background.png` (embedded), manifest (per-monitor DPI), version info |
| `res\make_icon.ps1` | rebuilds `res\repain.ico` from `work\mods\repain_logo.png` |
| `launcher.ini` | packed next to `REPAIN.exe` in the programme zip |
| `test\` | screenshot, mockup comparison and fake-release helpers |

## Build

With the project's portable toolchain (Git Bash shown; nothing is installed):

    export PATH="/e/GAMES/PainRecomp/tools/cmake/bin:/e/GAMES/PainRecomp/tools/ninja:/e/GAMES/PainRecomp/tools/llvm/bin:$PATH"
    cmake -S launcher -B launcher/build -G Ninja -DCMAKE_BUILD_TYPE=Release \
          -DCMAKE_TOOLCHAIN_FILE=E:/GAMES/PainRecomp/port/toolchain-portable.cmake
    cmake --build launcher/build

The results are `launcher\build\REPAIN.exe`, `xinput1_4.dll` and `repain_nettest.exe` (and
`test\fake_xinput1_4.dll`, for tests only); `REPAIN.exe` (~3 MB, mostly the background image; static CRT, so it needs no VC++
runtime DLL). `work\make_release.py` packs it, with `launcher.ini` and `version.txt`, at the root of
`REPAIN-760-1-programme.zip`, the DLL as `port\build760\xinput1_4.dll`, `repain_nettest.exe` as
`tools\repain_nettest.exe` and `shaders\`:

    python work\make_release.py --tag v0.760-2026.12.01      (or: set REPAIN_TAG=v0.760-2026.12.01)

Use the same tag for `work\gh_release.py`: the launcher compares it with the release's `tag_name`.

Run from the source tree, `launcher\build\REPAIN.exe` finds the game folder by walking up to the first folder
holding `PlayPain760.cmd`.

## launcher.ini

Read from the exe's folder (`[launcher]` section):

| Key | Default | |
|---|---|---|
| `repo` | `MrChamiks/REPAIN` | GitHub `owner/name` whose latest release is checked (e.g. a public releases-only repo) |
| `discord` | empty | Discord invite (`https://...`); the button is hidden when empty |

Only `http(s)://` links are ever opened.

## Command line and test override

| | |
|---|---|
| `--root <dir>` | game folder (default: the exe's folder, or the first parent with `PlayPain760.cmd`) |
| `--auto-update` | after the check: DOWNLOAD GAME DATA if the data is missing, else UPDATE if there is one |
| `--install-from <image>` | INSTALL GAME with this .iso / .zip, without the file dialog |
| `--host` | MULTIPLAYER: host with the saved settings (port, picture, sound) |
| `--join <address[:port]>` | MULTIPLAYER: join this host (only the join window opens; the launcher quits with it) |
| `--port <n>` | MULTIPLAYER port for `--host` / `--join` |
| `--test-source` | host without the game: a numbered test picture and a 440 Hz tone (tests) |
| `--hide-host-pads` | host: the game sees only controller 1; 2-4 are for joined players (several players on one PC) |
| `--net-status <file>` | host: write the session state as JSON every 500 ms |
| `--pad <1..4>` | join: send this controller only (several join windows on one PC) |
| `--bot <n>` | join: send a scripted pad instead of a controller (tests) |
| `--report <file>` | join: write what arrived (pictures, sound, rumble, controller number...) as JSON every 500 ms |
| `--no-sound`, `--no-shaders`, `--shaders-dir <dir>` | join: no sound / GDI drawing / another shader folder |
| `--place x,y,w,h` | join: window position and size |
| `--exit-after <s>`, `--offline`, `--multi-instance` | tests: close after s seconds, no update check, next to another launcher |
| `--quit-when-done` | exit when the above finishes: 0 done, 1 failed, 2 up to date (nothing to do), 3 check failed |
| `REPAIN_UPDATE_URL` (environment) | replaces the GitHub API URL, e.g. a local fake `latest.json` |

Local end-to-end test of the update (what was run on 29 Nov 2026):

    python work\make_release.py --tag v0.760-2026.12.01-test worktest\launchserve
    python launcher\test\make_fake_release.py worktest\launchserve v0.760-2026.12.01-test
    python -m http.server 8765 --bind 127.0.0.1 --directory worktest\launchserve
    rem a scratch game folder (worktest\launchtest) with REPAIN.exe and an older version.txt, then:
    set REPAIN_UPDATE_URL=http://127.0.0.1:8765/latest.json
    worktest\launchtest\REPAIN.exe --auto-update --quit-when-done

First-time setup, tested the same way: extract only the programme zip into an empty folder, run
`REPAIN.exe --auto-update --quit-when-done` (downloads and extracts the game data), then
`REPAIN.exe --install-from "<your PAIN zip or iso>" --quit-when-done` (about 30 s from a zipped ISO).

`test\shot.ps1 -ProcessId <pid> -Out <png>` grabs the window (PrintWindow); `test\compare.ps1` stacks the mockup
above a screenshot.

## Multiplayer

PAIN's local multiplayer (Fortress and the other party modes) over the network, in the "remote play" way: the
game runs on the host only.

- **Host game**: the launcher listens on the TCP port (default 47400), then starts the game as PLAY does. For each
  player who joins it sends the game window's picture (PrintWindow, JPEG through WIC, 30 FPS; *Picture* Low 480p /
  Normal 540p / High 720p, about 4 / 6 / 10 Mbit/s per player) and the game's sound (WASAPI process loopback of
  PainRecomp.exe, 48 kHz PCM, about 1.5 Mbit/s; Windows 10 2004 or later). The status line shows the players and
  their controller numbers. When the game exits, the session ends.
- **Controllers**: `port\build760\xinput1_4.dll` (from `xinput_proxy\`) is loaded by `PainRecomp.exe` instead of
  the system one (Windows looks in the exe's folder first). It forwards everything to `System32\xinput1_4.dll`;
  while the launcher hosts, each joined player shows up as one more XInput controller on a free index from 1 to 3,
  so the game sees controllers 2 to 4. Index 0 is never taken, so the host keeps player 1 (controller or the
  keyboard fallback). Rumble the game sets on those controllers goes back to the player. Without a session the
  DLL only forwards, and the game itself needs no change.
- **Join**: a window with the host's picture and sound; this PC's first controller (or the keyboard, same keys as
  the game) is sent every 8 ms when it changes and at least every 100 ms. F11 or Alt+Enter: full screen; F1: hide
  the info line (controller number, players, ping, FPS, Mbit/s).
- A player who sends nothing for 6 s is dropped; so is a host that sends nothing for 6 s. Up to 3 players.
- Over the internet the host must forward the TCP port on the router (or everyone uses a VPN such as Tailscale or
  ZeroTier), and allow `REPAIN.exe` in the Windows firewall prompt the first time.
- Settings are kept in `work\launcher_state.ini`, section `[netplay]`. The log lines start with `netplay:`.
- The protocol is described at the top of `src\netplay.cpp` (version 2; host and players must run the same
  release).
- A player keeps their controller number for the whole session: when one leaves, the others are not renumbered;
  a newcomer takes the lowest free number.
- **Picture shaders** (join window, F2 on/off, *Picture shaders* in the dialog): Direct3D 11 runs the chain in
  `shaders\chain.txt` on the received picture -- built-in `fxaa` (anti-aliasing), `sharpen`, `light` (local
  contrast and colour), or the player's own `.hlsl` files (`shaders\README.txt`). Default without `chain.txt`:
  fxaa, sharpen. A pass that does not compile is left out (logged); without Direct3D 11 the window draws with
  GDI. Only the player's own picture changes. In the game itself, `res_scale` (F1 overlay) is the
  anti-aliasing (2x to 4x supersampling).

### Testing MULTIPLAYER on one PC

`repain_nettest.exe` (in `launcher\build`, or `tools\` in the release) runs each player as its own `REPAIN.exe`
process on this PC:

    repain_nettest auto                      no game needed: 31 checks, exit code 0 = all passed
    repain_nettest pads                      the controllers through join windows (needs controllers 1-4,
                                             or test\fake_xinput1_4.dll as the system XInput: CI / Wine)
    repain_nettest local --players 2         play: the real game with controller 1, a join window for each of
                                             controllers 2 and 3; in the game they are 2 and 3, via the network

`auto` starts a test host (`--test-source`) and three bot players, and plays the game's part itself: it loads
`xinput1_4.dll` and polls it like PainRecomp.exe. It checks the connection, the controller numbers, each bot's
pad as the game sees it, the input delay, the pictures (numbered test frames read back after JPEG), the sound,
the rumble, the picture shaders, a full game, a player who drops out (numbers stay) and comes back, the end of
the session, a slow player (the others keep 30 FPS), a host crash, and that without a session the proxy answers
exactly like the system XInput. Reports and logs stay in `%TEMP%\repain_nettest_<pid>` when a check fails.

Under Wine (Linux CI), the proxy must be loaded as a native DLL: `WINEDLLOVERRIDES="xinput1_4=n,b"`.

## Limitations

- MULTIPLAYER sends JPEG pictures, not video: it needs more bandwidth than a video stream, and the delay is the
  network's ping plus about one frame. The players hear the game, not each other (use Discord for voice).

- tar gives no progress figure: the installing step shows a sweeping bar.
- The first UPDATE on an install the launcher has never seen downloads the 1.3 GB data zip too (no recorded
  size). The launcher records it as soon as it finds the install up to date, so this happens at most once.
- Players who run `PlayPain760.cmd` directly while the launcher updates: the update stops with "close the game
  first" (the game's exe is checked before downloading).
