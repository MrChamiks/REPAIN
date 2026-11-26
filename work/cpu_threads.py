"""cpu_threads.py <prof.txt> <map> <cpu.csv> -- per thread: measured CPU % (cpu.csv: tid,pct from the OS)
and what the PAIN_PROF samples say it runs: top symbols, wait sites ("wait<-X": the first exe caller under a
system call; a thread can be on CPU there -- spins through SwitchToThread / Sleep(0) count as waits)."""
import bisect, re, sys, collections
prof, mp, csv = sys.argv[1:4]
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
run = collections.defaultdict(collections.Counter); wt = collections.defaultdict(collections.Counter)
tot = collections.Counter()
for l in open(prof):
    p = l.split()
    if len(p) < 4 or p[0] == 'C': continue
    rva = int(p[-2], 16); n = int(p[-1]); tot[p[0]] += n
    if rva >> 63: wt[p[0]][sym(rva & 0x7FFFFFFFFFFFFFFF)] += n
    else: run[p[0]][sym(rva)] += n
cpu = {}
for l in open(csv):
    t, v = l.strip().split(',', 1); v = v.replace(',', '.')
    cpu[t] = float(v)
for t, pct in sorted(cpu.items(), key=lambda kv: -kv[1]):
    if pct < float(__import__("os").environ.get("CPU_MIN", "3")): continue
    T = tot[t] or 1
    r = ', '.join(f'{s} {100*n/T:.0f}%' for s, n in run[t].most_common(4))
    w = ', '.join(f'{s} {100*n/T:.0f}%' for s, n in wt[t].most_common(3))
    print(f'{t:>6} CPU {pct:5.1f}% | run: {r} | wait<-: {w}')
