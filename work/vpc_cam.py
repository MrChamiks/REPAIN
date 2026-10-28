"""vpc_cam.py <VPC_DUMP file> -- which camera do the scene draws really use?
For each frame: the scene programs' camera c0..c3 (first draw that is not vs=2), and for the world
geometry drawn through c100..c103 with an identity world matrix (vs=2), how far that MVP is from
this frame's c0..c3 and from the neighbouring frames' (a lagging or leading camera shows here)."""
import sys

def M(f, b): return [list(map(float, f.get('c%d' % (b + i), '0,0,0,0').split(','))) for i in range(4)]
def d(a, b): return max(abs(x - y) for ra, rb in zip(a, b) for x, y in zip(ra, rb))
I = [[1, 0, 0, 0], [0, 1, 0, 0], [0, 0, 1, 0], [0, 0, 0, 1]]

frames = []; cur = None
for l in open(sys.argv[1]):
    if l.startswith('F'): cur = []; frames.append(cur); continue
    if not l.startswith('D') or cur is None: continue
    f = dict(kv.split('=', 1) for kv in l.split()[2:])
    if f.get('z') == '1690000': cur.append(f)
vps = []
for fr in frames:
    vp = next((M(f, 0) for f in fr if f['vs'] != '2'), None)
    vps.append(vp)
for i, fr in enumerate(frames):
    w = [f for f in fr if f['vs'] == '2' and d(M(f, 104), I) < 1e-6][:3]
    for f in w:
        mvp = M(f, 100)
        cols = ['own c0 %.4f' % d(mvp, M(f, 0))]
        for j in range(max(0, i - 2), min(len(frames), i + 3)):
            if vps[j]: cols.append('F%+d %.4f' % (j - i, d(mvp, vps[j])))
        print('F%d' % (i + 1), f['rt'], ' | '.join(cols))
    if i: print('   camera step c0..c3 vs previous frame: %.4f' % d(vps[i], vps[i - 1]))
