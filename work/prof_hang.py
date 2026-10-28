"""prof_hang.py <prof.txt> <map> [n chains=3] -- what every thread is doing in a PAIN_PROF profile (PAIN_PROF_DEPTH
chains): per thread its name, samples, the share spent outside the exe (a system call: a wait or a spin through the
OS) and its most frequent call chains (innermost first, lifted guest functions as func_XXXXXXXX). For lock-ups:
the threads that sit in one chain for the whole window are the ones waiting."""
import bisect, re, sys, collections
prof, mp = sys.argv[1:3]; N = int(sys.argv[3]) if len(sys.argv) > 3 else 3
pat = re.compile(r'^\s*[0-9a-fA-F]{4}:[0-9a-fA-F]{8}\s+(\S+)\s+([0-9a-fA-F]{16})\s')
syms = {}
for l in open(mp, encoding='utf-8', errors='replace'):
    m = pat.match(l)
    if m:
        n = m.group(1); g = re.match(r'^\?(func_[0-9A-Fa-f]+|[A-Za-z_]\w*)@', n)
        syms[int(m.group(2), 16)] = g.group(1) if g else n
a = sorted(syms)
def sym(rva):
    i = bisect.bisect_right(a, rva + 0x140000000) - 1
    return syms[a[i]] if i >= 0 else '?'
names = {}; tot = collections.Counter(); outside = collections.Counter(); chains = collections.defaultdict(collections.Counter)
for l in open(prof):
    p = l.split()
    if not p: continue
    if p[0] == 'C':
        if len(p) < 4: continue
        c = [int(x, 16) for x in p[2].split(',')]
        chains[p[1]][' < '.join(sym(x & 0x7FFFFFFFFFFFFFFF) for x in c[:8])] += int(p[3])
        continue
    if len(p) < 3: continue
    tid, rva, n = p[0], int(p[-2], 16), int(p[-1]); names[tid] = ' '.join(p[1:-2]) or '-'
    tot[tid] += n
    if rva >> 63: outside[tid] += n
for tid, t in sorted(tot.items(), key=lambda kv: -kv[1]):
    print(f'tid {tid} [{names.get(tid, "-")}] {t} samples, {100 * outside[tid] / t:.0f} % outside the exe')
    for c, n in chains[tid].most_common(N):
        print(f'    {100 * n / t:5.1f}%  {c}')
