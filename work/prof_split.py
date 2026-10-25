"""prof_split.py <prof.txt> <map> -- per busy thread: share of samples by category
(wait / job code per module / policy module / dispatch runtime / other)."""
import bisect, re, sys, collections
prof, mp = sys.argv[1:3]
pat = re.compile(r'^\s*[0-9a-fA-F]{4}:[0-9a-fA-F]{8}\s+(\S+)\s+([0-9a-fA-F]{16})\s')
syms = {}
for l in open(mp, encoding='utf-8', errors='replace'):
    m = pat.match(l)
    if m:
        n = m.group(1); g = re.match(r'^\?(func_[0-9A-Fa-f]+|[A-Za-z_]\w*)@', n)
        syms[int(m.group(2), 16)] = g.group(1) if g else n
a = sorted(syms)
per = collections.defaultdict(collections.Counter)
for l in open(prof):
    p = l.split()
    if len(p) < 4 or p[0] == 'C': continue
    rva = int(p[-2], 16); n = int(p[-1])
    if rva >> 63: per[p[0]]['wait'] += n; continue
    i = bisect.bisect_right(a, rva + 0x140000000) - 1
    s = syms[a[i]] if i >= 0 else '?'
    if s.startswith('jobmod_'): k = 'job ' + s[7:19]
    elif s.startswith('pain_pm_'): k = 'policy module'
    elif s.startswith('func_') or s.startswith('prx_'): k = 'PPU code'
    elif s.startswith('spu_') or s.startswith('yz_') or s.startswith('mfc_'): k = 'SPU runtime/dispatch'
    else: k = 'other'
    per[p[0]][k] += n
for t, c in sorted(per.items(), key=lambda kv: -(sum(kv[1].values()) - kv[1]['wait'])):
    tot = sum(c.values()); busy = tot - c['wait']
    if busy < 0.15 * tot: continue
    print(f'thread {t}: busy {100*busy/tot:.0f}%  ' + '  '.join(f'{k} {100*v/tot:.1f}%' for k, v in c.most_common() if k != 'wait'))
