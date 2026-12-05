"""make_release.py [--tag <tag>] [out dir=work\\release] -- the 07.60 build as GitHub release assets, each under 2 GB.
The base game is NOT packed: each player builds game\\disc from their own copy of PAIN (Europe, BCES00548) with
InstallPain.cmd (installer\\install_pain.ps1, checked against installer\\disc_manifest.txt). The game then installs
its data from that disc on the first launch (game\\update760_install, a few minutes, once).

  REPAIN-760-1-programme.zip  REPAIN.exe (the launcher, from launcher\\build) + launcher.ini, version.txt (the tag),
                              PlayPain760.cmd, InstallPain.cmd + installer\\, port\\build760\\PainRecomp.exe + the VC++
                              runtime DLLs, game\\EBOOT_0760.ELF, game\\prx760_lifted\\ (level scripts), work\\mods\\
                              (logo / texture mods), work\\shadercache\\ (compiled shaders), README.txt
  REPAIN-760-2-update.zip     game\\update760\\ (the official 07.60 title-update data, DLC licences included)

Players can simply extract the programme zip and run REPAIN.exe: it downloads the update zip and runs the installer
itself. (Or unzip both into ONE folder, run InstallPain.cmd once, then PlayPain760.cmd.)
The tag (--tag, or the REPAIN_TAG environment variable; the same tag as gh_release.py's) is written to version.txt in
the programme zip: the launcher compares it with the latest GitHub release. Without a tag no version.txt is packed
(the launcher then shows an unknown version and always offers the update).
Saves (work\\gamedata), settings (work\\repain_settings.ini), the cache (work\\hdd1) and logs are not packed."""
import os, sys, zipfile

ROOT = os.path.normpath(os.path.join(os.path.dirname(os.path.abspath(__file__)), '..'))
args = sys.argv[1:]
TAG = os.environ.get('REPAIN_TAG', '').strip()
if '--tag' in args:
    i = args.index('--tag')
    if i + 1 >= len(args): sys.exit('--tag needs a value, e.g. --tag v0.760-2026.11.29c')
    TAG = args[i + 1].strip(); del args[i:i + 2]
OUT = args[0] if args else os.path.join(ROOT, 'work', 'release')
# the launcher, packed at the root of the programme zip: build it first (launcher\README.md)
LAUNCHER_EXE = os.path.join(ROOT, 'launcher', 'build', 'REPAIN.exe')
LAUNCHER_INI = os.path.join(ROOT, 'launcher', 'launcher.ini')
# the MULTIPLAYER controller proxy, built with the launcher, packed next to PainRecomp.exe
XINPUT_PROXY = os.path.join(ROOT, 'launcher', 'build', 'xinput1_4.dll')
# MULTIPLAYER on one PC / tests (tools\repain_nettest.exe local|auto|pads) and the join window's picture shaders
NETTEST_EXE = os.path.join(ROOT, 'launcher', 'build', 'repain_nettest.exe')
# checks a player can run: a PS5 / PS4 controller (pspad_test --live), the join-code connection between two PCs
# (p2p_test --host / --join), this PC's H.264 encoder and decoder (video_test)
CHECK_EXES = [os.path.join(ROOT, 'launcher', 'build', n) for n in ('pspad_test.exe', 'p2p_test.exe', 'video_test.exe')]
SHADERS_DIR = os.path.join(ROOT, 'launcher', 'shaders')
for f in (LAUNCHER_EXE, LAUNCHER_INI, XINPUT_PROXY, NETTEST_EXE, *CHECK_EXES, os.path.join(SHADERS_DIR, 'chain.txt')):
    if not os.path.isfile(f):
        sys.exit(f'missing {os.path.relpath(f, ROOT)}: build the launcher first (launcher\\README.md)')
if not TAG:
    print('no --tag / REPAIN_TAG: version.txt is not packed', flush=True)
os.makedirs(OUT, exist_ok=True)
LIMIT = 2_000_000_000

README = """REPAIN -- PAIN (PS3) recompiled for Windows x64, build 07.60
============================================================

You need your own copy of PAIN (Europe, BCES00548): a decrypted disc image (.iso), a .zip that
contains it, or a folder dump of the disc.

Installation -- simply run REPAIN.exe
  1. Extract this zip into a folder (for example C:\\Games\\REPAIN; avoid Program Files and OneDrive).
  2. Run REPAIN.exe (the launcher) and follow its buttons:
       DOWNLOAD GAME DATA  downloads and installs REPAIN-760-2-update.zip (1.3 GB) for you;
       INSTALL GAME        asks for your PAIN disc image (.iso, or a .zip containing it), then copies the
                           game files and checks them (about a minute);
       PLAY                starts the game. The first launch installs the game data from the disc (a few
                           minutes, only once): let it finish.

Without the launcher: extract REPAIN-760-2-update.zip into the same folder, run InstallPain.cmd once,
then PlayPain760.cmd. Both still work.

The launcher checks GitHub for a new release when it starts: UPDATE downloads it and installs it over
the folder. Your saves, settings and replays are kept.

Requirements: Windows 10 or 11 64-bit, a DirectX 12 graphics card.
XInput (Xbox) controller or keyboard: arrows = d-pad, Z/X/A/S = cross/circle/square/triangle,
Q/W = L1/R1, 1/2 = L2/R2, Enter = START, Tab = SELECT.

In game, F1 opens the settings: internal resolution (x1 to x4), 60 FPS interpolation, vertical sync,
FPS counter, language. F2 opens the trophy list. Settings are saved in work\\repain_settings.ini, saves in
work\\gamedata (trophies in work\\gamedata\\trophies).

MULTIPLAYER (launcher): play the local multiplayer modes over the network. The host clicks MULTIPLAYER >
Host game and gets a join code (it is also put on the clipboard). Up to 3 friends open MULTIPLAYER, type the
code and click Join with code: no router setup is needed. The friends see the host's screen (H.264 video),
hear the game and play with their controller (or the keyboard) as controllers 2 to 4; they do not need the
game files. Allow REPAIN.exe in the Windows firewall prompt. Joining by address (same network, a VPN, or a
forwarded port 47400) still works. Several players on ONE PC (extra controllers): tools\\repain_nettest.exe
local --players 2. The join window can smooth and sharpen the picture: shaders\\README.txt (F2 in the window).

PS5 and PS4 controllers (DualSense, DualShock 4) work directly, over USB or Bluetooth, with rumble: no extra
program is needed. To check one: tools\\pspad_test.exe --live. If a controller acts twice (DS4Windows or Steam
Input also makes it an Xbox controller), close that program or turn on its "hide controller" option.

The 07.60 update and the DLC licences are included (characters, outfits, Museum, Speed Oocher...).
The game's log is written to work\\last_run760.log.
"""


def add_tree(z, rel, skip=lambda r: False):
    base = os.path.join(ROOT, rel)
    if os.path.isfile(base):
        z.write(base, rel.replace(os.sep, '/')); return
    for d, _, files in os.walk(base):
        for f in sorted(files):
            full = os.path.join(d, f)
            r = os.path.relpath(full, ROOT)
            if not skip(r.replace(os.sep, '/')):
                z.write(full, r.replace(os.sep, '/'))


def pack(name, parts, level=6):
    path = os.path.join(OUT, name)
    with zipfile.ZipFile(path, 'w', zipfile.ZIP_DEFLATED, compresslevel=level, allowZip64=True) as z:
        for rel, skip in parts:
            add_tree(z, rel, skip)
        if name.startswith('REPAIN-760-1'):
            z.writestr('README.txt', README.replace('\n', '\r\n'))
            z.write(LAUNCHER_EXE, 'REPAIN.exe')
            z.write(LAUNCHER_INI, 'launcher.ini')
            z.write(XINPUT_PROXY, 'port/build760/xinput1_4.dll')
            z.write(NETTEST_EXE, 'tools/repain_nettest.exe')
            for exe in CHECK_EXES:
                z.write(exe, 'tools/' + os.path.basename(exe))
            for name in sorted(os.listdir(SHADERS_DIR)):
                z.write(os.path.join(SHADERS_DIR, name), 'shaders/' + name)
            if TAG:
                z.writestr('version.txt', TAG + '\r\n')
    size = os.path.getsize(path)
    print(f'{name}: {size / 1e9:.2f} GB' + ('  -- OVER THE 2 GB ASSET LIMIT' if size >= LIMIT else ''), flush=True)


# the old base-game assets must not linger next to the new ones
for old in ('REPAIN-760-2-disque.zip', 'REPAIN-760-3-cachedata.zip', 'REPAIN-760-4-maj.zip', 'REPAIN-760-5-install.zip'):
    if os.path.exists(os.path.join(OUT, old)):
        os.remove(os.path.join(OUT, old))

none = lambda r: False
pack('REPAIN-760-1-programme.zip', [
    ('PlayPain760.cmd', none),
    ('InstallPain.cmd', none),
    ('installer', none),
    ('port/build760/PainRecomp.exe', none),
    ('port/build760/msvcp140.dll', none), ('port/build760/vcruntime140.dll', none),
    ('port/build760/vcruntime140_1.dll', none),
    ('game/EBOOT_0760.ELF', none),
    ('game/prx760_lifted', none),
    ('work/mods', none),
    # the compiled-shader cache (DXBC, hardware independent, keyed by the generated HLSL): a first play then
    # skips most first-time D3DCompile hitches (10-40 ms each) -- built by this machine's test runs
    ('work/shadercache', lambda r: r.endswith('.tmp'))])
pack('REPAIN-760-2-update.zip', [('game/update760', none)], level=1)
