"""prof_incl.py <prof.txt> <map> <tid> [top=40] -- INCLUSIVE share per symbol on the chains (PAIN_PROF_DEPTH) of one
thread, non-wait samples only (a chain whose leaf is a lv2 wait syscall is dropped). A function counts once per sample."""
import bisect, re, sys
from collections import Counter
path, mp, tid = sys.argv[1:4]; top = int(sys.argv[4]) if len(sys.argv) > 4 else 40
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
inc = Counter(); tot = 0; wait = 0
for l in open(path):
    p = l.split()
    if p[0] != 'C' or p[1] != tid: continue
    ch = [res(int(x, 16)) for x in p[2].split(',')]; n = int(p[3])
    if ch[0].startswith(('sys_', 'lv2_')) or ch[0] in ('NtWaitForSingleObject',): wait += n; continue
    tot += n
    for s in set(ch): inc[s] += n
print(f'{tot} busy samples ({wait} waiting)')
for s, n in inc.most_common(top): print(f'{100.0*n/max(tot,1):5.1f}%  {s}')
