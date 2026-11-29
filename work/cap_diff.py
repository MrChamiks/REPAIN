"""cap_diff.py <capA frame dir> <capB frame dir> -- draws of A (by fragment program + texture 0 + vertex shader) that
B does not have, with their op lines: e.g. what a frame with the aiming reticle draws that a frame without it lacks."""
import re, sys, collections

def load(d):
    ops, cur = [], None
    for line in open(d + '/manifest.txt', encoding='utf-8', errors='replace'):
        if line.startswith('op') and ' DRAW ' in line:
            cur = {'line': line.rstrip(), 'tex': []}
            ops.append(cur)
        elif cur is not None and line.startswith('      t'):
            cur['tex'].append(line.strip())
        elif line.startswith('op'):
            cur = None
    return ops

def key(op):
    l = op['line']
    fp = re.search(r'fp=(0x[0-9A-F]+)', l); vs = re.search(r'vs=(\d+)', l)
    t0 = op['tex'][0].split()[1] if op['tex'] else '-'
    return (fp.group(1) if fp else '?', vs.group(1) if vs else '?', t0)

A, B = load(sys.argv[1]), load(sys.argv[2])
kb = collections.Counter(key(o) for o in B)
ka = collections.Counter(key(o) for o in A)
print(f'A {len(A)} draws, B {len(B)} draws')
seen = set()
for o in A:
    k = key(o)
    if kb[k] == 0 and k not in seen:
        seen.add(k)
        print(f'only in A (x{ka[k]}): fp={k[0]} vs={k[1]} {k[2]}')
        print('   ', o['line'][:230])
        for t in o['tex'][:3]: print('     ', t)
