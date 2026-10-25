"""List PPU function prologues that sit inside another function's [start,end) range.

A prologue is `mflr r0` immediately followed or preceded by `stdu r1,-N(r1)`; the
entry is the first of the two. Prints the hidden entries (hex), one per line.
usage: python -I find_hidden_entries.py <EBOOT.ELF> <functions.json> <code_end_hex>"""
import bisect, json, struct, sys

elf, fj, code_end = sys.argv[1], sys.argv[2], int(sys.argv[3], 16)
d = open(elf, "rb").read()
phoff, = struct.unpack(">Q", d[0x20:0x28]); phnum, = struct.unpack(">H", d[0x38:0x3A])
seg = None
for i in range(phnum):
    t, f, off, va, pa, fsz, msz, al = struct.unpack(">IIQQQQQQ", d[phoff + i * 56: phoff + (i + 1) * 56])
    if t == 1 and f & 1:          # executable LOAD
        seg = (off, va, fsz)
off, base, fsz = seg
funcs = sorted((int(f["start"], 16), int(f["end"], 16)) for f in json.load(open(fj)))
starts = [s for s, _ in funcs]

MFLR_R0 = 0x7C0802A6
def is_stdu_r1(w):            # stdu r1,-N(r1): opcode 62, rS=1, rA=1, DS form low bits 01, negative
    return (w & 0xFFFF0003) == 0xF8210001 and (w & 0x8000)

hidden = []
end = min(base + fsz, code_end)
for a in range(base, end - 4, 4):
    w0 = struct.unpack(">I", d[off + a - base: off + a - base + 4])[0]
    w1 = struct.unpack(">I", d[off + a - base + 4: off + a - base + 8])[0]
    if not ((w0 == MFLR_R0 and is_stdu_r1(w1)) or (is_stdu_r1(w0) and w1 == MFLR_R0)):
        continue
    # skip if the previous word is also part of a prologue pair (we want the first)
    i = bisect.bisect_right(starts, a) - 1
    if i < 0 or starts[i] == a:
        continue
    s, e = funcs[i]
    if a < e:
        hidden.append(a)
for a in hidden:
    print(hex(a))
print(f"# {len(hidden)} hidden entries", file=sys.stderr)
