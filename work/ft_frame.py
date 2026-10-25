"""ft_frame.py <trace> [frames=3] [tid=1] -- the heaviest frames, one line per <tid> wait >= 100 us:
offset in the frame, length, kind@site, and the job rows' activity during it (busy % of each
SPU/job row). Shows whether a wait sits behind saturated job lanes (throughput) or idle ones (latency)."""
import sys, collections, bisect
path = sys.argv[1]; nfr = int(sys.argv[2]) if len(sys.argv) > 2 else 3; me = int(sys.argv[3]) if len(sys.argv) > 3 else 1
flips = []; waits = []; busy = collections.defaultdict(list)
for l in open(path):
    if l[0] in '#T': continue
    p = l.split()
    if len(p) != 6: continue
    k, who, a, b, t0, t1 = int(p[0]), int(p[1]), int(p[2], 16), int(p[3], 16), float(p[4]), float(p[5])
    if k == 9: flips.append(t0)
    elif k in (1, 2, 15) and who == me: waits.append((t0, t1, k, a, b))
    elif k == 4: busy[who].append((t0, t1))
flips.sort(); waits.sort()
for s in busy.values(): s.sort()
rows = sorted(w for w in busy if len(busy[w]) > 20)
def occ(w, a, b):
    s = busy[w]; i = max(bisect.bisect_left(s, (a,)) - 1, 0); t = 0
    while i < len(s) and s[i][0] < b:
        t += max(0, min(s[i][1], b) - max(s[i][0], a)); i += 1
    return 100 * t / max(b - a, 1e-9)
fr = sorted(range(len(flips) - 1), key=lambda i: flips[i] - flips[i + 1])[:nfr]
kn = {1: 'sc', 2: 'us', 15: 'hle'}
print('rows: ' + ' '.join(map(str, rows)))
for i in sorted(fr):
    f0, f1 = flips[i], flips[i + 1]
    tot = sum(min(t1, f1) - max(t0, f0) for t0, t1, *_ in waits if t1 > f0 and t0 < f1)
    print(f'\nframe {i}: {(f1-f0)/1000:.1f} ms, tid {me} blocked {tot/1000:.1f} ms; rows busy over frame: ' +
          ' '.join(f'{occ(w, f0, f1):3.0f}' for w in rows))
    run0 = f0
    for t0, t1, k, a, b in waits:
        if t1 <= f0 or t0 >= f1: continue
        if t1 - t0 < 100: continue
        print(f'  +{(max(t0,f0)-f0)/1000:5.1f} ms run {(max(t0,f0)-run0)/1000:5.2f} | wait {(t1-t0)/1000:5.2f} ms {kn[k]}{a:x}@{b:08X} | ' +
              ' '.join(f'{occ(w, t0, t1):3.0f}' for w in rows))
        run0 = t1
