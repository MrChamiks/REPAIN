"""ft_refwait.py <trace> -- per frame (sem-2 acquires) the main thread's spin on the GCM ref register
(PS3_FT_REF_WAIT, kind 19: waiting for the RSX), split light (work < 31 ms) / heavy, plus where in the
frame it happens. 'work' here excludes blocked spans but INCLUDES the ref spin (as a profile would)."""
import sys, statistics
path = sys.argv[1]
acq = []; w = []; rw = []
for l in open(path):
    if l[0] in '#T': continue
    p = l.split(); k, who = int(p[0]), int(p[1]); a, b = int(p[2], 16), int(p[3], 16); t0, t1 = float(p[4]), float(p[5])
    if k == 17 and b == 2 and (a >> 24) == 92 and who == 1: acq.append(t0)
    elif k in (1, 2, 15) and who == 1: w.append((t0, t1))
    elif k == 19 and who == 1: rw.append((t0, t1))
acq.sort()
def ov(sp, f0, f1): return sum(max(0, min(t1, f1) - max(t0, f0)) for t0, t1 in sp if t1 > f0 and t0 < f1) / 1000
rows = []
for i in range(len(acq) - 1):
    f0, f1 = acq[i], acq[i + 1]
    if f1 - f0 > 300000: continue
    work = (f1 - f0) / 1000 - ov(w, f0, f1)
    r = ov(rw, f0, f1)
    first = min([t0 for t0, t1 in rw if f0 <= t0 < f1] or [f1])
    rows.append(((f1 - f0) / 1000, work, r, (first - f0) / 1000))
for name, sel in (('light', [x for x in rows if x[1] < 31]), ('heavy', [x for x in rows if x[1] >= 31])):
    if sel:
        print(f'{name}: {len(sel)} frames, len {statistics.mean(x[0] for x in sel):.1f} ms, work {statistics.mean(x[1] for x in sel):.1f} '
              f'of which ref spin {statistics.mean(x[2] for x in sel):.1f} ms (first spin at +{statistics.median(x[3] for x in sel):.1f} ms)')
print(f'all: {len(rows)} frames, ref spin {sum(x[2] for x in rows)/max(len(rows),1):.1f} ms/frame')
