"""update_merge.py <extracted update dir>... -- merge the USRDIR data of official title updates (extracted by
pkg_extract.py, oldest first) into game\\update\\USRDIR, the disc overlay (opt-in: PS3_BDVD_OVERLAY=../game/update/USRDIR).
NOT usable with the disc EBOOT (03.43): the updates' Configurations need the 07.60 EBOOT (see port/main.cpp).
Code is left out on purpose: EBOOT.BIN and every .sprx/.self/.elf/.prx -- the port runs the disc's (03.43) lifted
executable and level scripts, and a newer module would not match them. Later updates overwrite earlier ones."""
import os, shutil, sys
DST = os.path.join(os.path.dirname(os.path.abspath(__file__)), '..', 'game', 'update', 'USRDIR')
SKIP_EXT = ('.sprx', '.self', '.elf', '.prx')
n = skipped = 0
for src in sys.argv[1:]:
    usr = os.path.join(src, 'USRDIR')
    for root, _, files in os.walk(usr):
        for f in files:
            rel = os.path.relpath(os.path.join(root, f), usr)
            if f.upper() == 'EBOOT.BIN' or f.lower().endswith(SKIP_EXT):
                skipped += 1; continue
            out = os.path.join(DST, rel)
            os.makedirs(os.path.dirname(out), exist_ok=True)
            shutil.copyfile(os.path.join(root, f), out); n += 1
    print(f'{src}: merged')
print(f'{n} data files merged into {os.path.normpath(DST)}, {skipped} code files left out')
