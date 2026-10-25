"""ft_frames.py <trace> [min_ms=36] -- per-frame main-thread split (run / q4 / sem 2 / other) and the
mean over the frames longer than <min_ms> (the heavy ones), so traces with different windows compare.
Frames = the main thread's semaphore-2 acquires (the game's own frame start: its vblank limiter, see
NOTES 24 Oct) when the trace has PS3_FT_OBJ records, else FLIP_REQ instants. FLIP_REQ-based frames
mix a light frame's limiter wait into its heavy neighbour."""
import sys, collections
path = sys.argv[1]; lim = float(sys.argv[2]) if len(sys.argv) > 2 else 36
fl = []; acq = []; w = []
for l in open(path):
    if l[0] in '#T': continue
    p = l.split(); k, who = int(p[0]), int(p[1]); t0, t1 = float(p[4]), float(p[5])
    if k == 9: fl.append(t0)
    elif k in (1, 2, 15) and who == 1: w.append((t0, t1, int(p[3], 16)))
    elif k == 17 and who == 1 and int(p[3], 16) == 2 and (int(p[2], 16) >> 24) == 92: acq.append(t0)
bounds = sorted(acq) if len(acq) > 10 else sorted(fl)
w.sort(); rows = []; j = 0
for i in range(len(bounds) - 1):
    f0, f1 = bounds[i], bounds[i + 1]; c = collections.Counter()
    while j < len(w) and w[j][1] <= f0: j += 1
    for t0, t1, b in w[j:]:
        if t0 >= f1: break
        c['q4' if b == 0x89AF60 else 'sem' if b == 0x191BDC else 'oth'] += min(t1, f1) - max(t0, f0)
    L = (f1 - f0) / 1000
    if L < 300: rows.append((L, (f1 - f0 - sum(c.values())) / 1000, c['q4'] / 1000, c['sem'] / 1000, c['oth'] / 1000))
h = [r for r in rows if r[0] >= lim]
print(f'{len(rows)} frames ({"sem2 acquires" if bounds is not fl and len(acq) > 10 else "FLIP_REQ"}), {len(h)} >= {lim} ms')
if h:
    m = [sum(r[k] for r in h) / len(h) for k in range(5)]
    print(f'heavy mean: frame {m[0]:.1f} ms | main run {m[1]:.1f} | q4 {m[2]:.1f} | sem2 {m[3]:.1f} | other {m[4]:.1f}')
m = [sum(r[k] for r in rows) / len(rows) for k in range(5)]
print(f'all   mean: frame {m[0]:.1f} ms | main run {m[1]:.1f} | q4 {m[2]:.1f} | sem2 {m[3]:.1f} | other {m[4]:.1f}')
print(f'frames > 34 ms (missed 30 FPS): {sum(1 for r in rows if r[0] > 34)} / {len(rows)}')
