"""Symbolize a PAIN_PROF sample file against the lld-link map.

usage: prof_report.py <samples.txt> <PainRecomp.map> [top per thread]
"""
import bisect
import re
import sys
from collections import Counter, defaultdict

samples_path, map_path = sys.argv[1], sys.argv[2]
top = int(sys.argv[3]) if len(sys.argv) > 3 else 15

# MSVC-style map lines: " 0001:000005f0  ?func_0001095C@@YAXPEAUppu_context@@@Z  00000001400015f0  obj"
syms = {}
pat = re.compile(r'^\s*[0-9a-fA-F]{4}:[0-9a-fA-F]{8}\s+(\S+)\s+([0-9a-fA-F]{16})\s')
for line in open(map_path, encoding='utf-8', errors='replace'):
    m = pat.match(line)
    if not m:
        continue
    va, name = int(m.group(2), 16), m.group(1)
    g = re.match(r'^\?(func_[0-9A-Fa-f]+|[A-Za-z_]\w*)@', name)
    if g:
        name = g.group(1)
    if va not in syms or name.startswith('func_'):
        syms[va] = name
syms = sorted((a, 0, n) for a, n in syms.items())
addrs = [s[0] for s in syms]
base = 0x140000000

def resolve(rva):
    va = rva + base
    i = bisect.bisect_right(addrs, va) - 1
    if i < 0:
        return '?'
    a, sz, n = syms[i]
    return n

per_thread = defaultdict(Counter)
names = {}
for line in open(samples_path):
    parts = line.split()
    if len(parts) < 4 or parts[0] == 'C':
        continue
    tid, name, rva, n = parts[0], ' '.join(parts[1:-2]), int(parts[-2], 16), int(parts[-1])
    names[tid] = name
    ext = rva >> 63
    rva &= (1 << 63) - 1
    sym = 'wait<-?' if rva == 0xFFFFFFF else (('wait<-' if ext else '') + resolve(rva))
    per_thread[tid][sym] += n

order = sorted(per_thread, key=lambda t: -sum(per_thread[t].values()))
for tid in order:
    c = per_thread[tid]
    tot = sum(c.values())
    top_items = c.most_common(top)
    # skip idle threads (dominated by wait functions)
    print(f'== thread {tid} {names[tid]}: {tot} samples')
    for sym, n in top_items:
        print(f'   {100.0 * n / tot:5.1f}%  {sym}')

# Call chains (PAIN_PROF_DEPTH): "C <tid> rva,rva,... <count>", leaf first.
chains = defaultdict(Counter)
for line in open(samples_path):
    if not line.startswith('C '):
        continue
    _, tid, chain, n = line.split()
    syms_ = [resolve(int(x, 16)) for x in chain.split(',')]
    chains[tid][' < '.join(syms_)] += int(n)
for tid in sorted(chains, key=lambda t: -sum(chains[t].values())):
    c = chains[tid]; tot = sum(c.values())
    print(f'== chains thread {tid}: {tot} samples')
    for ch, n in c.most_common(top):
        print(f'   {100.0 * n / tot:5.1f}%  {ch}')
