"""ft_stalls.py <trace> [ms=10] -- the main thread's long GCM-ref spins (PS3_FT_REF_WAIT, kind 19): count,
total, and how busy the RSX drain and the job-203 rows were inside them (a stall with everybody idle is a
wake-up/latency problem, not throughput)."""
import sys
path = sys.argv[1]; lim = float(sys.argv[2]) * 1000 if len(sys.argv) > 2 else 10000
rw = []; dr = []; j203 = []
for l in open(path):
    if l[0] in '#T': continue
    p = l.split(); k, who = int(p[0]), int(p[1]); a = int(p[2], 16); t0, t1 = float(p[4]), float(p[5])
    if k == 19 and who == 1: rw.append((t0, t1))
    elif k == 7: dr.append((t0, t1))
    elif k == 4 and who >= 1000 and a == 0xcb: j203.append((t0, t1))
L = [x for x in rw if x[1] - x[0] >= lim]
T = sum(b - a for a, b in L)
def occ(sp):
    return sum(max(0, min(t1, b) - max(t0, a)) for a, b in L for t0, t1 in sp if t1 > a and t0 < b)
if L:
    print(f'{len(L)} ref spins >= {lim/1000:.0f} ms, {T/1000:.0f} ms total, longest {max(b-a for a,b in L)/1000:.0f} ms; '
          f'RSX drain busy {100*occ(dr)/T:.0f}%, job-203 lanes busy {100*occ(j203)/T/2:.0f}% (of 2 lanes)')
else:
    print(f'no ref spin >= {lim/1000:.0f} ms')
