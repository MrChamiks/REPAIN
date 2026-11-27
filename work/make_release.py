"""make_release.py [out dir=work\\release] -- the playable 07.60 build as GitHub release assets, each under 2 GB.
Unzip them all into ONE folder (they share the layout of this repository) and run PlayPain760.cmd.

  REPAIN-760-1-programme.zip  PlayPain760.cmd, port\\build760\\PainRecomp.exe + the VC++ runtime DLLs, game\\EBOOT_0760.ELF,
                              game\\prx760_lifted\\ (level scripts), work\\mods\\ (logo / texture mods),
                              work\\shadercache\\ (compiled shaders, warm from the test runs), LISEZMOI.txt
  REPAIN-760-2-disque.zip     game\\disc\\ without CacheData.pak and the PS3 firmware update (PS3_UPDATE)
  REPAIN-760-3-cachedata.zip  game\\disc\\PS3_GAME\\USRDIR\\CacheData.pak
  REPAIN-760-4-maj.zip        game\\update760\\ (the 07.60 update data, DLC licences included)
  REPAIN-760-5-install.zip    game\\update760_install\\ (what the game installs from CacheData.pak), minus the test
                              driver's autorun.txt

Saves (work\\gamedata), settings (work\\repain_settings.ini) and logs are not packed."""
import os, sys, zipfile

ROOT = os.path.normpath(os.path.join(os.path.dirname(os.path.abspath(__file__)), '..'))
OUT = sys.argv[1] if len(sys.argv) > 1 else os.path.join(ROOT, 'work', 'release')
os.makedirs(OUT, exist_ok=True)
LIMIT = 2_000_000_000

README = """REPAIN -- PAIN (PS3) recompile pour Windows x64, build 07.60
=============================================================

Installation
  1. Extraire les 5 fichiers REPAIN-760-*.zip dans le MEME dossier (ils se completent).
  2. Lancer PlayPain760.cmd.

Configuration requise : Windows 10 ou 11 64 bits, carte graphique DirectX 12.
Manette XInput (Xbox) ou clavier : fleches = croix directionnelle, Z/X/A/S = croix/rond/carre/triangle,
Q/W = L1/R1, 1/2 = L2/R2, Entree = START, Tab = SELECT.

En jeu, F1 ouvre les reglages : resolution interne (x1 a x4), interpolation 60 FPS, synchro verticale,
compteur d'images, langue. Ils sont enregistres dans work\\repain_settings.ini, les sauvegardes dans
work\\gamedata.

Les licences des DLC sont incluses (personnages, tenues, Musee, Speed Oocher...).
Le journal du jeu est ecrit dans work\\last_run760.log.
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
            z.writestr('LISEZMOI.txt', README.replace('\n', '\r\n'))
    size = os.path.getsize(path)
    print(f'{name}: {size / 1e9:.2f} GB' + ('  -- OVER THE 2 GB ASSET LIMIT' if size >= LIMIT else ''), flush=True)


none = lambda r: False
pack('REPAIN-760-1-programme.zip', [
    ('PlayPain760.cmd', none),
    ('port/build760/PainRecomp.exe', none),
    ('port/build760/msvcp140.dll', none), ('port/build760/vcruntime140.dll', none),
    ('port/build760/vcruntime140_1.dll', none),
    ('game/EBOOT_0760.ELF', none),
    ('game/prx760_lifted', none),
    ('work/mods', none),
    # the compiled-shader cache (DXBC, hardware independent, keyed by the generated HLSL): a first play then
    # skips most first-time D3DCompile hitches (10-40 ms each) -- built by this machine's test runs
    ('work/shadercache', lambda r: r.endswith('.tmp'))])
pack('REPAIN-760-2-disque.zip', [('game/disc', lambda r: r.startswith('game/disc/PS3_UPDATE/')
                                   or r.endswith('/CacheData.pak') or r.startswith('game/disc/cache/'))], level=1)
pack('REPAIN-760-3-cachedata.zip', [('game/disc/PS3_GAME/USRDIR/CacheData.pak', none)], level=1)
pack('REPAIN-760-4-maj.zip', [('game/update760', none)], level=1)
pack('REPAIN-760-5-install.zip', [('game/update760_install', lambda r: r.endswith('/autorun.txt'))], level=1)
