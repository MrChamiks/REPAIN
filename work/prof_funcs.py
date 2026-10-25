"""prof_funcs.py <prof> <map> <symbol prefix> -- samples per function of one image over ALL threads,
with cumulative share (how concentrated the image's time is)."""
import bisect, re, sys, collections
prof, mp, prefix = sys.argv[1:4]
pat = re.compile(r'^\s*[0-9a-fA-F]{4}:[0-9a-fA-F]{8}\s+(\S+)\s+([0-9a-fA-F]{16})\s')
syms = sorted((int(m.group(2), 16), m.group(1)) for l in open(mp, encoding='utf-8', errors='replace') for m in [pat.match(l)] if m)
addrs = [a for a, _ in syms]
c = collections.Counter()
for l in open(prof):
    p = l.split()
    if len(p) < 4 or p[0] == 'C': continue
    rva = int(p[-2], 16)
    if rva >> 63: continue
    i = bisect.bisect_right(addrs, rva + 0x140000000) - 1
    if i >= 0 and syms[i][1].startswith(prefix): c[syms[i][1][len(prefix):]] += int(p[-1])
tot = sum(c.values()); acc = 0
print(f'{tot} samples, {len(c)} functions hit')
for k, v in c.most_common(40):
    acc += v; print(f'{100*v/tot:6.2f}% {100*acc/tot:6.1f}%  {k}')
