"""decrypt_update_prx.py <extracted update dir> <out dir> <klic hex> -- decrypt every LevelScript.sprx of a title
update (pkg_extract.py output) with RPCS3's --decrypt (tools\\rpcs3), feeding it the game's klicensee
(work\\find_klic.py) on stdin. Output: <out>\\<Theme>__<Mode>__<Level>.prx, the disc naming build_level_prx.py takes."""
import os, shutil, subprocess, sys
src, out, klic = sys.argv[1], sys.argv[2], sys.argv[3]
RPCS3 = os.path.join(os.path.dirname(os.path.abspath(__file__)), '..', 'tools', 'rpcs3', 'rpcs3.exe')
stage = os.path.join(out, '_sprx')
os.makedirs(stage, exist_ok=True)
paths = []
themes = os.path.join(src, 'USRDIR', 'Themes')
for root, _, files in os.walk(themes):
    if 'LevelScript.sprx' in files:
        rel = os.path.relpath(root, themes).split(os.sep)   # Theme, Levels, Mode, Level, Scripts, PS3_PPU_Release
        key = f'{rel[0]}__{rel[2]}__{rel[3]}'
        dst = os.path.join(stage, key + '.sprx')
        shutil.copyfile(os.path.join(root, 'LevelScript.sprx'), dst)
        paths.append(os.path.abspath(dst))
# one run per module: --decrypt takes a single path from the command line; it asks for the KLIC on stdin
for p in paths:
    subprocess.run([RPCS3, '--no-gui', '--decrypt', p], input=klic + '\n', text=True, timeout=120)
n = 0
for p in paths:
    prx = p[:-5] + '.prx'
    if os.path.exists(prx):
        shutil.move(prx, os.path.join(out, os.path.basename(prx))); n += 1
    else:
        print('FAILED', os.path.basename(p))
shutil.rmtree(stage)
print(f'{n}/{len(paths)} modules decrypted into {out}')
