"""ab_summary.py <name-prefix> [...] -- summarise ab760.ps1 runs (work\\auto760_ab_<name>_<n>_trace.txt + run.err):
per run: frames, mean frame ms, frames > 34 ms (missed 30 FPS), frames > 40 ms, verts; then per name: mean and median of
'missed'. e.g.  ab_summary.py a b   (reads ab_a_1, ab_a_2, ...)"""
import glob, os, re, statistics, subprocess, sys
root = os.path.dirname(os.path.abspath(__file__))

def frames(path):
    fl = []
    for l in open(path):
        if l[0] in '#T': continue
        p = l.split()
        if len(p) != 6: continue
        if int(p[0]) == 9: fl.append(float(p[4]))
    fl.sort()
    d = [(b - a) / 1000.0 for a, b in zip(fl, fl[1:]) if b - a < 300000]
    return d

for name in sys.argv[1:]:
    miss, means, over40 = [], [], []
    for tr in sorted(glob.glob(os.path.join(root, f'auto760_ab_{name}_[0-9]*_trace.txt'))):
        n = re.search(r'_(\d+)_trace', tr).group(1)
        d = frames(tr)
        if not d: print(f'{name}#{n}: no frames'); continue
        err = os.path.join(root, f'auto760_ab_{name}_{n}', 'run.err')
        v = []
        try: v = [int(m) for m in re.findall(r'(\d+)k verts', open(err, errors='replace').read())[-4:]]
        except OSError: pass
        m34 = sum(1 for x in d if x > 34); m40 = sum(1 for x in d if x > 40)
        miss.append(m34 / len(d)); means.append(statistics.mean(d)); over40.append(m40 / len(d))
        print(f'{name}#{n}: {len(d):3d} frames  mean {statistics.mean(d):5.1f} ms  >34ms {m34:3d} ({100*m34/len(d):4.1f}%)  >40ms {m40:3d}  verts {v}')
    if miss:
        print(f'  {name}: mean frame {statistics.mean(means):.1f} ms | missed(>34) mean {100*statistics.mean(miss):.1f}% median {100*statistics.median(miss):.1f}% | >40ms mean {100*statistics.mean(over40):.1f}%')
