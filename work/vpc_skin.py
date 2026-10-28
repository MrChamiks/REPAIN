"""vpc_skin.py <VPC_DUMP file> [zeta] -- for the main-pass draws matched across consecutive frames
(target, programs, viewport, occurrence): how many moved by their world matrix (c104..107), how many
came with other vertex bytes (h) or from another array (a0), and whether those keep their vertex count."""
import sys
from collections import defaultdict

Z = sys.argv[2] if len(sys.argv) > 2 else '1690000'
frames = []; cur = None
for l in open(sys.argv[1]):
    if l.startswith('F'):
        cur = []; frames.append(cur); continue
    if not l.startswith('D') or cur is None: continue
    f = dict(kv.split('=', 1) for kv in l.split()[2:])
    if f.get('z') != Z: continue
    cur.append(f)

def keyed(fr):
    occ = defaultdict(int); out = {}
    for f in fr:
        k = (f['rt'], f['vs'], f['vpst'], f['fp'], f['vp']); out[k + (occ[k],)] = f; occ[k] += 1
    return out

W = ('c104', 'c105', 'c106', 'c107')
for i in range(1, len(frames)):
    a, b = keyed(frames[i - 1]), keyed(frames[i])
    com = set(a) & set(b)
    world = [k for k in com if any(a[k].get(c) != b[k].get(c) for c in W)]
    moved_a0 = [k for k in com if a[k]['a0'] != b[k]['a0']]
    bytes_ = [k for k in com if a[k]['a0'] == b[k]['a0'] and a[k]['h'] != b[k]['h']]
    samen = sum(a[k]['n'] == b[k]['n'] for k in moved_a0 + bytes_)
    vs = defaultdict(int)
    for k in moved_a0 + bytes_: vs[k[1]] += 1
    print(f'F{i}->F{i+1}: {len(frames[i-1])}/{len(frames[i])} draws, matched {len(com)}; world moved {len(world)}; '
          f'other array {len(moved_a0)}, same array other bytes {len(bytes_)} (same counts {samen}) by vs {dict(vs)}')
    for k in (moved_a0 + bytes_)[:4]:
        print('   ', k[1], a[k]['a0'], '->', b[k]['a0'], a[k]['n'], '->', b[k]['n'], 'world moved' if k in world else '')
