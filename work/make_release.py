"""make_release.py [out dir=work\\release] -- the 07.60 build as GitHub release assets, each under 2 GB.
The base game is NOT packed: each player builds game\\disc from their own copy of PAIN (Europe, BCES00548) with
InstallPain.cmd (installer\\install_pain.ps1, checked against installer\\disc_manifest.txt). The game then installs
its data from that disc on the first launch (game\\update760_install, a few minutes, once).

  REPAIN-760-1-programme.zip  PlayPain760.cmd, InstallPain.cmd + installer\\, port\\build760\\PainRecomp.exe + the VC++
                              runtime DLLs, game\\EBOOT_0760.ELF, game\\prx760_lifted\\ (level scripts), work\\mods\\
                              (logo / texture mods), work\\shadercache\\ (compiled shaders), README.txt
  REPAIN-760-2-update.zip     game\\update760\\ (the official 07.60 title-update data, DLC licences included)

Unzip both into ONE folder, run InstallPain.cmd once, then PlayPain760.cmd.
Saves (work\\gamedata), settings (work\\repain_settings.ini), the cache (work\\hdd1) and logs are not packed."""
import os, sys, zipfile

ROOT = os.path.normpath(os.path.join(os.path.dirname(os.path.abspath(__file__)), '..'))
OUT = sys.argv[1] if len(sys.argv) > 1 else os.path.join(ROOT, 'work', 'release')
os.makedirs(OUT, exist_ok=True)
LIMIT = 2_000_000_000

README = """REPAIN -- PAIN (PS3) recompiled for Windows x64, build 07.60
============================================================

You need your own copy of PAIN (Europe, BCES00548): a decrypted disc image (.iso), a .zip that
contains it, or a folder dump of the disc.

Installation
  1. Extract BOTH REPAIN-760-*.zip files into the SAME folder (for example C:\\Games\\REPAIN).
  2. Run InstallPain.cmd and select your PAIN disc image. It copies the game files and checks them.
  3. Run PlayPain760.cmd. The first launch installs the game data from the disc (a few minutes,
     only once): let it finish.

Requirements: Windows 10 or 11 64-bit, a DirectX 12 graphics card.
XInput (Xbox) controller or keyboard: arrows = d-pad, Z/X/A/S = cross/circle/square/triangle,
Q/W = L1/R1, 1/2 = L2/R2, Enter = START, Tab = SELECT.

In game, F1 opens the settings: internal resolution (x1 to x4), 60 FPS interpolation, vertical sync,
FPS counter, language. F2 opens the trophy list. Settings are saved in work\\repain_settings.ini, saves in
work\\gamedata (trophies in work\\gamedata\\trophies).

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
