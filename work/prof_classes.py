"""prof_classes.py <prof.txt> <map> <cpu.csv> [n=25] -- aggregate PAIN_PROF samples by thread class.
Classes (from each thread's dominant symbols): j203 (3 job-203 lanes), mainspurs (jobmod_1bd28ed96cb8 lanes),
havok (spu_pool_worker threads), main (ppu), rsx, replay, other.  For each class: summed OS CPU (cores) and
the symbols that take the largest share of the class's NON-WAIT samples, with the SPU-runtime symbols grouped.
cpu.csv gives the OS CPU % per thread (tid,pct)."""
import bisect, re, sys, collections
prof, mp, csv = sys.argv[1:4]; N = int(sys.argv[4]) if len(sys.argv) > 4 else 25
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
run = collections.defaultdict(collections.Counter); wait = collections.Counter(); tot = collections.Counter()
for l in open(prof):
    p = l.split()
    if len(p) < 4 or p[0] == 'C': continue
    rva = int(p[-2], 16); n = int(p[-1]); tot[p[0]] += n
    if rva >> 63: wait[p[0]] += n
    else: run[p[0]][sym(rva)] += n
cpu = {}
for l in open(csv):
    t, v = l.strip().split(',', 1); cpu[t] = float(v.replace(',', '.'))
def cls(t):
    r = run[t]; w = wait[t]
    s = ' '.join(r)
    if 'j203_' in s: return 'j203'
    if 'jobmod_1bd28ed96cb8' in s: return 'mainspurs'
    if 'rsx_process_method' in s or 'gcm_rsx_process_fifo' in s: return 'rsx'
    if 'render_frame_replay' in s or 'tex_csum' in s: return 'replay'
    if 'vfc_lookup' in s or 'rsx_vf_exec' in s: return 'vf'
    if 'spu_pool_worker' in s or sum(v for k, v in r.items() if k.startswith(('spu_', 'mfc_'))) > 0.3 * sum(r.values()): return 'havok'
    if any(k.startswith('func_00') for k in r) and sum(v for k, v in r.items() if k.startswith('func_')) > 0.3 * sum(r.values()): return 'main'
    return 'other'
groups = collections.defaultdict(list)
for t in tot:
    if cpu.get(t, 0) >= 3: groups[cls(t)].append(t)
for g, ts in sorted(groups.items(), key=lambda kv: -sum(cpu.get(t, 0) for t in kv[1])):
    cores = sum(cpu.get(t, 0) for t in ts) / 100
    agg = collections.Counter(); T = 0
    for t in ts:
        for k, v in run[t].items(): agg[k] += v; T += v
    print(f'== {g}: {len(ts)} threads, {cores:.2f} cores, {T} running samples')
    for k, v in agg.most_common(N): print(f'   {100.0 * v / T:5.1f}%  {k}')
