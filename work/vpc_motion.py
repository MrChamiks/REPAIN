"""vpc_motion.py <VPC_DUMP file> [zeta] -- which main-pass draws move on their own between frames?
Draws are matched across consecutive frames by (target, vertex program, fragment program) and
occurrence; a draw "moves" when its world matrix (c104..107) changes. Also checks whether the
per-object MVP (c100..103) equals VP (c0..3) x world, i.e. whether the world matrix is all there is."""
import sys
from collections import defaultdict

Z = sys.argv[2] if len(sys.argv) > 2 else '1690000'
frames = []; cur = None
for l in open(sys.argv[1]):
    if l.startswith('F'):
        cur = []; frames.append(cur); continue
    if not l.startswith('D') or cur is None: continue
    t = l.split()
    f = dict(kv.split('=', 1) for kv in t[2:])
    if f.get('z') != Z: continue
    c = {int(k[1:]): tuple(map(float, v.split(','))) for k, v in f.items() if k[0] == 'c' and k[1:].isdigit()}
    cur.append(((f['rt'], f['vs'], f['vpst'], f['fp'], f['vp']), c))

def keyed(fr):
    occ = defaultdict(int); out = {}
    for k, c in fr:
        out[k + (occ[k],)] = c; occ[k] += 1
    return out

def mat(c, b): return [list(c.get(b + i, (0, 0, 0, 0))) for i in range(4)]
def mul(a, b): return [[sum(a[i][k] * b[k][j] for k in range(4)) for j in range(4)] for i in range(4)]
def diff(a, b): return max(abs(a[i][j] - b[i][j]) for i in range(4) for j in range(4))

for i in range(1, min(len(frames), 12)):
    a, b = keyed(frames[i - 1]), keyed(frames[i])
    common = set(a) & set(b)
    mv = [k for k in common if diff(mat(a[k], 104), mat(b[k], 104)) > 1e-4]
    other = defaultdict(int)       # constants other than the camera's that changed
    for k in common:
        for r in set(a[k]) | set(b[k]):
            if r in (0, 1, 2, 3, 100, 101, 102, 103, 108, 109, 110, 111, 113): continue
            if 104 <= r <= 107: continue
            if max(abs(x - y) for x, y in zip(a[k].get(r, (0,) * 4), b[k].get(r, (0,) * 4))) > 1e-4: other[r] += 1
    bad = 0
    for k in list(common)[:400]:
        c = b[k]
        if diff(mul(mat(c, 0), mat(c, 104)), mat(c, 100)) > 1e-2 * max(1, max(abs(x) for r in mat(c, 100) for x in r)): bad += 1
    vss = defaultdict(int)
    for k in mv: vss[k[1]] += 1
    print(f'F{i}->F{i+1}: draws {len(frames[i-1])}/{len(frames[i])}, matched {len(common)}, world moved {len(mv)} '
          f'{dict(vss)}, MVP!=VP*W {bad}/400, other consts changed {dict(sorted(other.items())[:12])}')
