"""ft_heavy_sites.py <trace> [min_ms=36] -- frames = FLIP_REQ instants; for the frames >= min_ms, the main
thread's (who 1) mean blocked time per kind/site and its mean running time (works for any EBOOT: no
hard-coded site addresses)."""
import sys, collections
path = sys.argv[1]; lim = float(sys.argv[2]) if len(sys.argv) > 2 else 36
fl = []; w = []
for l in open(path):
    if l[0] in '#T': continue
    p = l.split()
    if len(p) != 6: continue
    k, who = int(p[0]), int(p[1]); t0, t1 = float(p[4]), float(p[5])
    if k == 9: fl.append(t0)
    elif k in (1, 2) and who == 1: w.append((t0, t1, ('usleep' if k == 2 else f'sc{int(p[2],16)}') + f'@{int(p[3],16):08X}'))
fl.sort(); w.sort()
heavy = 0; tot = collections.Counter(); run = 0.0; ft = 0.0
for i in range(len(fl) - 1):
    f0, f1 = fl[i], fl[i + 1]; d = (f1 - f0) / 1000.0
    if d < lim: continue
    heavy += 1; ft += d; b = 0.0
    for t0, t1, s in w:
        if t1 <= f0 or t0 >= f1: continue
        x = (min(t1, f1) - max(t0, f0)) / 1000.0; tot[s] += x; b += x
    run += d - b
print(f'{heavy} frames >= {lim} ms of {len(fl)-1}: frame {ft/max(heavy,1):.1f} ms, main running {run/max(heavy,1):.1f} ms')
for s, v in tot.most_common(8): print(f'  {v/max(heavy,1):5.1f} ms  {s}')
