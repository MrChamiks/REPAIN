"""prof_top.py <prof.txt> <map> <tid> [n=40] -- top symbols of one thread (non-wait samples)."""
import bisect, re, sys, collections
prof, mp, tid = sys.argv[1:4]; N = int(sys.argv[4]) if len(sys.argv) > 4 else 40
pat = re.compile(r'^\s*[0-9a-fA-F]{4}:[0-9a-fA-F]{8}\s+(\S+)\s+([0-9a-fA-F]{16})\s')
syms = sorted((int(m.group(2), 16), m.group(1)) for l in open(mp, encoding='utf-8', errors='replace') for m in [pat.match(l)] if m)
addrs = [a for a, _ in syms]
c = collections.Counter(); tot = 0
for l in open(prof):
    p = l.split()
    if len(p) < 4 or p[0] != tid: continue
    n = int(p[-1]); tot += n; rva = int(p[-2], 16)
    if rva >> 63: c['(wait)'] += n; continue
    i = bisect.bisect_right(addrs, rva + 0x140000000) - 1
    c[syms[i][1] if i >= 0 else '?'] += n
print(f'{tot} samples')
for k, v in c.most_common(N): print(f'{100.0 * v / tot:6.2f}%  {k}')
