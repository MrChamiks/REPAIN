"""install_dlc.py <dir> [...] -- install your own PAIN DLC for the 07.60 build: each <dir> holds a DLC .pkg and
the .rap licence exported from your PS3 (same content ID). The .pkg is copied to work\\dlc\\<content>.pkg and
extracted (pkg_extract.py), the .rap turned into a RIF key (rap2rifkey.py), and every EDAT token of the package
goes to game\\update760\\USRDIR\\edats with a <name>.EDAT.rifkey sidecar the runtime's EDAT reader uses.
A .rap whose content ID differs from the tokens' (e.g. a US licence for an EU package) is reported, not used.
Run with the project's .venv python (pycryptodome)."""
import glob, os, shutil, struct, subprocess, sys

ROOT = os.path.join(os.path.dirname(os.path.abspath(__file__)), '..')
DLC = os.path.join(ROOT, 'work', 'dlc')
EDATS = os.path.join(ROOT, 'game', 'update760', 'USRDIR', 'edats')
PY = sys.executable


def npd_cid(path):
    b = open(path, 'rb').read(0x40)
    return b[16:64].split(b'\0')[0].decode() if b[:4] == b'NPD\0' else None


for src in sys.argv[1:]:
    pkgs = glob.glob(os.path.join(src, '*.pkg')); raps = glob.glob(os.path.join(src, '*.rap'))
    if not pkgs or not raps:
        print(f'{src}: needs a .pkg and a .rap'); continue
    for rap in raps:
        cid = os.path.basename(rap)[:-4]                      # e.g. UP9000-NPUA80073_00-PAIN0ELVIRA00000
        short = cid.split('-')[-1]
        shutil.copyfile(rap, os.path.join(DLC, os.path.basename(rap)))
        key = os.path.join(DLC, cid + '.rifkey')
        subprocess.run([PY, '-I', os.path.join(ROOT, 'work', 'rap2rifkey.py'), rap, key], check=True,
                       stdout=subprocess.DEVNULL)
        for pkg in pkgs:
            dst = os.path.join(DLC, f'{short}_{os.path.getsize(pkg)}.pkg')
            shutil.copyfile(pkg, dst)
            out = dst[:-4]
            subprocess.run([PY, '-I', os.path.join(ROOT, 'work', 'pkg_extract.py'), dst, out], check=True,
                           stdout=subprocess.DEVNULL)
            for e in glob.glob(os.path.join(out, 'USRDIR', 'edats', '*.EDAT')):
                name = os.path.basename(e); ecid = npd_cid(e)
                if ecid != cid:
                    print(f'  {name}: token is {ecid}, licence is {cid} -- not installed (other region/package)')
                    continue
                shutil.copyfile(e, os.path.join(EDATS, name))
                shutil.copyfile(key, os.path.join(EDATS, name + '.rifkey'))
                dec = os.path.join(EDATS, name + '.dec')
                if os.path.exists(dec): os.remove(dec)        # stale plaintext from an earlier key
                print(f'  {name}: installed ({cid})')
