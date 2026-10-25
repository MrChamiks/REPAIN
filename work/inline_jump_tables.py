"""Decode relative jump tables stored inline right after a `bctr`.

Pattern (GCC -Os style): the table base is the address after the bctr, each entry is
an int32 offset from that base, and the dispatch is `lwax r0,r9,r8; add r8,r0,r8;
mtctr r8; bctr`. The lifter does not recognise these when the base comes back from a
stack spill, so it emits an unresolved indirect call. This finds every bctr whose
following words decode to in-range code targets and prints the targets.
usage: python -I inline_jump_tables.py <EBOOT.ELF> <lo_hex> <hi_hex> [max_entries]"""
import struct, sys

elf, lo, hi = sys.argv[1], int(sys.argv[2], 16), int(sys.argv[3], 16)
max_n = int(sys.argv[4]) if len(sys.argv) > 4 else 64
d = open(elf, "rb").read()
phoff, = struct.unpack(">Q", d[0x20:0x28]); phnum, = struct.unpack(">H", d[0x38:0x3A])
for i in range(phnum):
    t, f, off, va, pa, fsz, msz, al = struct.unpack(">IIQQQQQQ", d[phoff + i * 56: phoff + (i + 1) * 56])
    if t == 1 and f & 1:
        seg_off, seg_va, seg_sz = off, va, fsz

def word(a):
    o = seg_off + a - seg_va
    return struct.unpack(">I", d[o:o + 4])[0]

BCTR = 0x4E800420
targets = set()
for a in range(lo, hi, 4):
    if word(a) != BCTR:
        continue
    base = a + 4
    entries = []
    for k in range(max_n):
        w = word(base + 4 * k)
        off = w - (1 << 32) if w & 0x80000000 else w
        t = base + off
        if off == 0 or t % 4 or not (lo <= t < hi):
            break
        entries.append(t)
    if len(entries) >= 3:
        print(f"# bctr 0x{a:X}: {len(entries)} entries", file=sys.stderr)
        targets.update(entries)
for t in sorted(targets):
    print(hex(t))
