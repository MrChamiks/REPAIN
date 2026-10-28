"""camlog.py <PAIN_FI_CAMLOG file> -- is the game's camera motion even from frame to frame?
Per moving stretch: the step length between consecutive frames relative to the local mean
(median of 5 around it). An even 30 FPS game gives ~1.0 everywhere; 0 / 2 pairs are frames the
game rendered without advancing its clock, then caught up."""
import math, sys

rows = [tuple(map(float, l.split())) for l in open(sys.argv[1]) if l.strip()]
t = [r[0] for r in rows]; p = [r[1:] for r in rows]
step = [math.dist(p[i], p[i - 1]) for i in range(1, len(p))]
gap = [t[i] - t[i - 1] for i in range(1, len(t))]
hist = {}; moving = 0; seq = []
for i in range(2, len(step) - 2):
    loc = sorted(step[i - 2:i + 3])[2]
    if loc < 0.05: continue           # camera (almost) still
    moving += 1
    r = step[i] / loc
    b = '0' if r < 0.25 else '0.5' if r < 0.75 else '1' if r < 1.25 else '1.5' if r < 1.75 else '2' if r < 2.5 else '>2.5'
    hist[b] = hist.get(b, 0) + 1
    if len(seq) < 60: seq.append(f'{r:.2f}')
print(f'{len(rows)} frames, {moving} while moving')
for k in ('0', '0.5', '1', '1.5', '2', '>2.5'): print(f'  step/local {k:>4}: {hist.get(k, 0)}')
print('first ratios:', ' '.join(seq))
print('arrival gaps (ms) over the same frames: <30 %d, 30-37 %d, >37 %d' % (
    sum(g < 30 for g in gap), sum(30 <= g < 37 for g in gap), sum(g >= 37 for g in gap)))
