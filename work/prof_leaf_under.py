"""prof_leaf_under.py <prof.txt> <map> <tid> <function substring> [top=25] -- leaf symbols of the chain samples that
have <function> anywhere on their stack (what a guest subtree spends its time in), and the same for ALL busy samples."""
import bisect, re, sys
from collections import Counter
path, mp, tid, fn = sys.argv[1:5]; top = int(sys.argv[5]) if len(sys.argv) > 5 else 25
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
sub = Counter(); allc = Counter(); ns = na = 0
for l in open(path):
    p = l.split()
    if p[0] != 'C' or p[1] != tid: continue
    ch = [res(int(x, 16)) for x in p[2].split(',')]; n = int(p[3])
    if ch[0].startswith(('sys_', 'lv2_')): continue
    na += n; allc[ch[0]] += n
    if fn in ch: ns += n; sub[ch[0]] += n
print(f'subtree {ns} of {na} busy samples ({100.0*ns/max(na,1):.1f}%)')
for s, n in sub.most_common(top): print(f'  {100.0*n/max(ns,1):5.1f}% of subtree  {s}   (all-busy {100.0*allc[s]/max(na,1):.1f}%)')
