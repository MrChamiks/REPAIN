"""Read big-endian u32 values at guest virtual addresses from the EBOOT's file image.
usage: python -I read_u32.py <EBOOT.ELF> <hex va> [...]"""
import struct, sys

d = open(sys.argv[1], "rb").read()
phoff, = struct.unpack(">Q", d[0x20:0x28]); phnum, = struct.unpack(">H", d[0x38:0x3A])
segs = []
for i in range(phnum):
    t, f, off, va, pa, fsz, msz, al = struct.unpack(">IIQQQQQQ", d[phoff + i * 56: phoff + (i + 1) * 56])
    if t == 1:
        segs.append((off, va, fsz, msz))
for h in sys.argv[2:]:
    va = int(h, 16)
    for off, sva, fsz, msz in segs:
        if sva <= va < sva + msz:
            v = struct.unpack(">I", d[off + va - sva: off + va - sva + 4])[0] if va < sva + fsz else 0
            print(f"[0x{va:08X}] = 0x{v:08X}{'' if va < sva + fsz else ' (bss)'}")
            break
    else:
        print(f"[0x{va:08X}] not in a LOAD segment")
