"""Find a string in the EBOOT, the TOC slots pointing at it, and the r2 offsets.
usage: python -I find_str_refs.py <EBOOT.ELF> <needle> <toc_hex>"""
import struct, sys

path, needle, toc = sys.argv[1], sys.argv[2].encode(), int(sys.argv[3], 16)
d = open(path, "rb").read()
phoff, = struct.unpack(">Q", d[0x20:0x28])
phnum, = struct.unpack(">H", d[0x38:0x3A])
segs = []
for i in range(phnum):
    p_type, flags, off, va, pa, fsz, msz, al = struct.unpack(">IIQQQQQQ", d[phoff + i * 56: phoff + (i + 1) * 56])
    if p_type == 1:
        segs.append((off, va, fsz))

def off2va(o):
    for off, va, fsz in segs:
        if off <= o < off + fsz:
            return va + (o - off)

pos = d.find(needle)
while pos >= 0:
    start = pos
    sva = off2va(start)
    print(f"string @va {sva:#x}: {d[start:d.find(b'\\0', pos)][:100].decode('ascii', 'replace')}")
    word = struct.pack(">I", sva)
    for off, va, fsz in segs:
        seg = d[off:off + fsz]
        j = seg.find(word)
        while j >= 0:
            if j % 4 == 0:
                slot = va + j
                print(f"  pointer slot @va {slot:#x}  r2 offset {slot - toc:+#x}")
            j = seg.find(word, j + 1)
    pos = d.find(needle, pos + 1)

