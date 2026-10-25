"""match_funcs.py <old.elf> <old functions.json> <new.elf> <new functions.json> [0xaddr ...] -- map functions of
one PAIN build onto another (03.43 -> 07.60) by their code with addresses masked out: branch displacements,
TOC (r2) offsets and lis/addi immediates. Without addresses: overall statistics (how much code is unchanged).
With addresses: the new address of each old function (exact masked match, else best prefix match)."""
import json, struct, sys, hashlib
from collections import defaultdict

def load(elf, fj):
    d = open(elf, 'rb').read()
    phoff, = struct.unpack_from('>Q', d, 0x20); phnum, = struct.unpack_from('>H', d, 0x38)
    segs = [struct.unpack_from('>IIQQQQQ', d, phoff + i * 56) for i in range(phnum)]
    def word(va):
        for ty, fl, off, sva, pa, fs, ms in segs:
            if ty == 1 and sva <= va < sva + fs: return struct.unpack_from('>I', d, off + va - sva)[0]
        return 0
    fs = [(int(f['start'], 16), int(f['end'], 16)) for f in json.load(open(fj))]
    return {s: [mask(word(a)) for a in range(s, e, 4)] for s, e in fs}

def mask(w):
    op = w >> 26
    if op == 18: return w & 0xFC000003                       # b/bl
    if op == 16: return w & 0xFFFF0003                       # bc
    if op in (14, 15) : return w & 0xFFFF0000                # addi/addis (lis): addresses
    if op in (32, 34, 36, 38, 40, 44, 48, 50, 52, 54, 58, 62) and ((w >> 16) & 31) == 2:
        return w & 0xFFFF0000                                # loads/stores off the TOC
    if op in (24, 25): return w & 0xFFFF0000                 # ori/oris (address halves)
    return w

old, new = load(sys.argv[1], sys.argv[2]), load(sys.argv[3], sys.argv[4])
hnew = defaultdict(list)
for a, ws in new.items(): hnew[hashlib.sha1(struct.pack('>%dI' % len(ws), *ws)).digest()].append(a)
def h(ws): return hashlib.sha1(struct.pack('>%dI' % len(ws), *ws)).digest()
if len(sys.argv) == 5:
    same = sum(1 for ws in old.values() if h(ws) in hnew)
    bo = sum(len(w) for w in old.values()); bs = sum(len(w) for w in old.values() if h(w) in hnew)
    print(f'old {len(old)} funcs, new {len(new)} funcs; old funcs with an identical (masked) body in new: '
          f'{same} ({100*same/len(old):.1f}%), {100*bs/bo:.1f}% of the old code')
    sys.exit()
for x in sys.argv[5:]:
    a = int(x, 16); ws = old.get(a)
    if ws is None: print(x, 'not a function start'); continue
    ex = hnew.get(h(ws), [])
    if ex: print(f'{x} ({len(ws)} insns) -> exact {" ".join(hex(e) for e in ex)}'); continue
    best = max(new.items(), key=lambda kv: sum(1 for p, q in zip(ws, kv[1]) if p == q) - abs(len(kv[1]) - len(ws)))
    sc = sum(1 for p, q in zip(ws, best[1]) if p == q)
    print(f'{x} ({len(ws)} insns) -> best {hex(best[0])} ({len(best[1])} insns, {sc} equal)')
