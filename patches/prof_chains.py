"""Symbolized call chains from a PAIN_PROF run with PAIN_PROF_DEPTH.

usage: prof_chains.py <prof.txt> <map> <tid> [filter substring] [top]
"""
import bisect, re, sys
from collections import Counter
path, mp, tid = sys.argv[1:4]
flt = sys.argv[4] if len(sys.argv) > 4 else ''
top = int(sys.argv[5]) if len(sys.argv) > 5 else 20
pat = re.compile(r'^\s*[0-9a-fA-F]{4}:[0-9a-fA-F]{8}\s+(\S+)\s+([0-9a-fA-F]{16})\s')
syms = {}
for l in open(mp, encoding='utf-8', errors='replace'):
    m = pat.match(l)
    if m:
        va, n = int(m.group(2), 16), m.group(1)
        g = re.match(r'^\?(func_[0-9A-Fa-f]+|[A-Za-z_]\w*)@', n)
        syms[va] = g.group(1) if g else n
addrs = sorted(syms); base = 0x140000000
def res(rva):
    i = bisect.bisect_right(addrs, rva + base) - 1
    return syms[addrs[i]] if i >= 0 else '?'
c = Counter(); tot = 0
for l in open(path):
    p = l.split()
    if p[0] == 'C' and p[1] == tid:
        ch = ' <- '.join(res(int(x, 16)) for x in p[2].split(','))
        n = int(p[3]); tot += n
        if flt in ch: c[ch] += n
for ch, n in c.most_common(top):
    print(f'{100.0*n/max(tot,1):5.1f}%  {ch}')
