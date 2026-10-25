"""ft_wake_gap.py <trace> <who> <site hex> <job who,...> -- for each blocked span of <who> at <site>:
gap between the last end of a job span (any of the job whos) before the wake and the wake itself,
and how long the job threads were idle during the wait."""
import sys, bisect, statistics
path, me, site = sys.argv[1], int(sys.argv[2]), int(sys.argv[3], 16)
jobs = {int(x) for x in sys.argv[4].split(',')}
waits = []; spans = []
for l in open(path):
    if l[0] in '#T': continue
    p = l.split()
    if len(p) != 6: continue
    k, who, b, t0, t1 = int(p[0]), int(p[1]), int(p[3], 16), float(p[4]), float(p[5])
    if k in (1, 2) and who == me and b == site: waits.append((t0, t1))
    if k == 4 and who in jobs: spans.append((t1, t0))
spans.sort(); ends = [e for e, _ in spans]
gaps = []; idle = []
for w0, w1 in waits:
    i = bisect.bisect_right(ends, w1) - 1
    if i >= 0: gaps.append(w1 - ends[i])
    # busy time of job spans inside the wait (union approximated by sum / njobthreads)
    busy = 0
    j = bisect.bisect_left(ends, w0)
    while j < len(spans) and spans[j][1] < w1:
        e, s = spans[j]; busy += max(0, min(e, w1) - max(s, w0)); j += 1
    idle.append(1 - busy / (len(jobs) * max(w1 - w0, 1e-9)))
print(f'{len(waits)} waits; gap job-end -> wake: median {statistics.median(gaps):.1f} us, p90 {sorted(gaps)[int(.9*len(gaps))]:.1f} us')
print(f'job threads idle during waits: median {100*statistics.median(idle):.0f}%')
W = [w1 - w0 for w0, w1 in waits]; print(f'wait length median {statistics.median(W):.0f} us')
