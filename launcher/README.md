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

The result is `launcher\build\REPAIN.exe` (~3 MB, mostly the background image; static CRT, so it needs no VC++
runtime DLL). `work\make_release.py` packs it, with `launcher.ini` and `version.txt`, at the root of
`REPAIN-760-1-programme.zip`:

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

## Limitations

- tar gives no progress figure: the installing step shows a sweeping bar.
- The first UPDATE on an install the launcher has never seen downloads the 1.3 GB data zip too (no recorded
  size). The launcher records it as soon as it finds the install up to date, so this happens at most once.
- Players who run `PlayPain760.cmd` directly while the launcher updates: the update stops with "close the game
  first" (the game's exe is checked before downloading).
