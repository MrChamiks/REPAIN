"""ft_main.py <trace> [tid=1] -- per-frame mean blocked time of one PPU thread by kind/call site,
plus frame count and median (frames = PRESENT spans). Usage: compare the SPU-wait of the main thread."""
import sys, collections, statistics
path = sys.argv[1]; tid = int(sys.argv[2]) if len(sys.argv) > 2 else 1
spans = []; pres = []
for l in open(path):
    if l.startswith('#') or l.startswith('T '): continue
    p = l.split()
    if len(p) != 6: continue
    k, who = int(p[0]), int(p[1]); a, b = int(p[2], 16), int(p[3], 16); t0, t1 = float(p[4]), float(p[5])
    if k == 9: pres.append(t0)   # FLIP_REQ: one per guest frame
    if who == tid and k in (1, 2): spans.append((k, a, b, t0, t1))
pres.sort(); n = max(len(pres) - 1, 1)
lo, hi = (pres[0], pres[-1]) if len(pres) > 1 else (0, 1e18)
c = collections.Counter()
for k, a, b, t0, t1 in spans:
    t0, t1 = max(t0, lo), min(t1, hi)
    if t1 > t0: c[('usleep' if k == 2 else f'sc{a}') + f'@{b:08X}'] += (t1 - t0) / 1000.0
d = [(pres[i + 1] - pres[i]) / 1000.0 for i in range(len(pres) - 1)]
print(f'{n} frames, median {statistics.median(d) if d else 0:.1f} ms; tid {tid} blocked per frame:')
for key, v in c.most_common(8): print(f'  {v / n:6.1f} ms  {key}')
