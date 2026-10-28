"""prof_injob.py <prof.txt> <map> [job prefix=jobmod_3b6e4ed16a69] -- for the threads that run that job module
(PAIN_PROF_DEPTH chains): busy samples inside a job run (a jobmod_/j203_ frame of that module anywhere on the
stack) vs outside it (policy module, dispatch, kernel), and the top leaf symbols of each side."""
import bisect, re, sys, collections
prof, mp = sys.argv[1:3]; JOB = sys.argv[3] if len(sys.argv) > 3 else 'jobmod_3b6e4ed16a69'
pat = re.compile(r'^\s*[0-9a-fA-F]{4}:[0-9a-fA-F]{8}\s+(\S+)\s+([0-9a-fA-F]{16})\s')
syms = {}
for l in open(mp, encoding='utf-8', errors='replace'):
    m = pat.match(l)
    if m:
        n = m.group(1); g = re.match(r'^\?(func_[0-9A-Fa-f]+|[A-Za-z_]\w*)@', n)
        syms[int(m.group(2), 16)] = g.group(1) if g else n
a = sorted(syms)
def sym(x):
    i = bisect.bisect_right(a, x + 0x140000000) - 1
    return syms[a[i]] if i >= 0 else '?'
def injob(s): return s.startswith(JOB) or s.startswith('j203_')
lanes = set(); side = collections.defaultdict(collections.Counter); waits = collections.Counter()
for l in open(prof):
    p = l.split()
    if p[0] != 'C' or len(p) < 4: continue
    tid, chain, n = p[1], [int(x, 16) for x in p[2].split(',')], int(p[3])
    if chain[0] >> 63: waits[tid] += n; continue
    names = [sym(x & 0x7FFFFFFFFFFFFFFF) for x in chain]
    if any(injob(s) for s in names): lanes.add(tid); side[tid]['IN ' + names[0]] += n
    else: side[tid]['OUT ' + names[0]] += n
tin = collections.Counter(); tout = collections.Counter()
for t in lanes:
    for k, n in side[t].items():
        (tin if k.startswith('IN ') else tout)[k[3:] if k.startswith('IN ') else k[4:]] += n
I, O = sum(tin.values()), sum(tout.values())
print(f'{len(lanes)} lanes: busy samples in a job {I}, outside {O} ({100*O/(I+O):.0f}% outside)')
print('outside, top leaves:'); [print(f'  {100*n/(I+O):5.1f}%  {s}') for s, n in tout.most_common(18)]
print('inside, top leaves:'); [print(f'  {100*n/(I+O):5.1f}%  {s}') for s, n in tin.most_common(10)]
