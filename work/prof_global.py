"""prof_global.py <prof.txt> <map> <cpu.csv> [n=40] -- top symbols over ALL threads, each thread's samples weighted by
its measured CPU (cores = pct/100): the share is of the process's CPU, wait samples excluded.  Also groups SPU-runtime
symbols (spu_*, mfc_*) vs lifted SPU code (jobmod_*/spu_<hash>_*/j203_*) vs PPU guest (func_*) vs RSX/D3D vs other."""
import bisect, re, sys, collections
prof, mp, csv = sys.argv[1:4]; N = int(sys.argv[4]) if len(sys.argv) > 4 else 40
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
run = collections.defaultdict(collections.Counter); tot = collections.Counter()
for l in open(prof):
    p = l.split()
    if len(p) < 4 or p[0] == 'C': continue
    rva = int(p[-2], 16); n = int(p[-1]); tot[p[0]] += n
    if not (rva >> 63): run[p[0]][sym(rva)] += n
cpu = {}
for l in open(csv):
    t, v = l.strip().split(',', 1); cpu[t] = float(v.replace(',', '.')) / 100.0
agg = collections.Counter(); total = 0.0
for t, c in run.items():
    T = tot[t]
    if not T: continue
    for k, v in c.items():
        w = cpu.get(t, 0) * v / T
        agg[k] += w; total += w
def grp(s):
    if s.startswith(('jobmod_', 'j203_', 'pain_pm_spu')) or re.match(r'^spu_[0-9a-f]{16,}_', s): return 'lifted SPU code'
    if s.startswith(('spu_', 'mfc_')): return 'SPU runtime'
    if s.startswith('func_'): return 'PPU guest'
    if re.match(r'^(rsx_|gcm_|d3d12|vp_|vf_|vfc_|upload_|render_|dr_|tex_|mv_|srv_|off_|process_|rp_)', s): return 'RSX/D3D'
    return 'other'
g = collections.Counter()
for k, w in agg.items(): g[grp(k)] += w
print(f'total running CPU {total:.2f} cores')
for k, w in g.most_common(): print(f'  {k:18s} {w:5.2f} cores ({100*w/total:4.1f}%)')
for k, w in agg.most_common(N): print(f'{100*w/total:5.1f}%  {w:5.3f}  {grp(k):16s} {k}')
