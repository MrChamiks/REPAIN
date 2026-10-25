"""update_merge.py <extracted update dir>... -- merge the USRDIR data of official title updates (extracted by
pkg_extract.py, oldest first) into game\\update760\\USRDIR, the disc overlay the 07.60 build mounts
(PS3_BDVD_OVERLAY, set by port/main.cpp under PAIN_0760). NOT usable with the disc EBOOT (03.43): the updates'
Configurations need the 07.60 EBOOT. Code is left out: EBOOT.BIN and every .sprx/.self/.elf/.prx -- the port runs
lifted code (game\\EBOOT_0760.ELF, game\\prx760 via work\\decrypt_update_prx.py). Later updates overwrite earlier ones."""
import os, shutil, sys
DST = os.path.join(os.path.dirname(os.path.abspath(__file__)), '..', 'game', 'update760', 'USRDIR')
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
