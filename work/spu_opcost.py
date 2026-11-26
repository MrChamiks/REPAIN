"""Profile cost per SPU operation for one lifted SPU image.

usage: spu_opcost.py <prof.txt> <PainRecomp.map> <lines.obj> <spu_recomp.c> <func prefix> [tid]

<lines.obj> is the image's spu_recomp.c compiled again with the build's exact
flags plus `-gdwarf -gline-tables-only` (debug info does not change codegen;
the function sizes are checked against the map). Each profile sample inside
one of the image's functions is mapped to a function offset, then to the C
line of the instruction there, then to the SPU operation on that line (the
spu_* helper it calls, or a structural kind: branch, register write-back /
reload of spu_regpromote.py, label). Prints the share of samples per
operation, and per operation the samples divided by its static count in the
sampled functions (a rough "weight per occurrence").
"""
import bisect
import re
import subprocess
import sys
from collections import Counter, defaultdict

prof, mp, obj, csrc, prefix = sys.argv[1:6]
want_tid = sys.argv[6] if len(sys.argv) > 6 else None
objdump = r'E:\GAMES\PainRecomp\tools\llvm\bin\llvm-objdump.exe'
base = 0x140000000

# exe symbols
pat = re.compile(r'^\s*[0-9a-fA-F]{4}:[0-9a-fA-F]{8}\s+(\S+)\s+([0-9a-fA-F]{16})\s')
syms = []
for l in open(mp, encoding='utf-8', errors='replace'):
    m = pat.match(l)
    if m:
        syms.append((int(m.group(2), 16), m.group(1)))
syms.sort()
addrs = [a for a, _ in syms]

# obj: per function, sorted (offset, line)
out = subprocess.run([objdump, '-d', '-l', '--no-show-raw-insn', obj], capture_output=True, text=True).stdout
fl = defaultdict(list)
cur = None; line = 0; last_off = {}
for l in out.splitlines():
    m = re.match(r'^[0-9a-f]+ <(\w+)>:', l)
    if m:
        cur = m.group(1); line = 0; continue
    m = re.match(r'^; .*spu_recomp\.c:(\d+)', l)
    if m:
        line = int(m.group(1)); continue
    m = re.match(r'^\s+([0-9a-f]+):', l)
    if m and cur:
        off = int(m.group(1), 16)
        fl[cur].append((off, line)); last_off[cur] = off

src = open(csrc, encoding='utf-8').read().split('\n')


def kind(n):
    t = src[n - 1] if 0 < n <= len(src) else ''
    s = t.strip()
    if not s: return '?'
    if re.match(r'^\{ ctx->gpr\[\d+\] = r\d+;', s): return '(regpromote write-back)'
    if re.match(r'^\{ r\d+ = ctx->gpr\[\d+\];', s): return '(regpromote reload)'
    if s.startswith('u128 r'): return '(regpromote entry load)'
    if re.match(r'^loc_\w+:$', s): return '(label)'
    if s.startswith('if (') and 'goto' in s: return '(cond branch)'
    if s.startswith('goto'): return '(goto)'
    if 'g_spu_trampoline_fn' in s or 'SPU_RET' in s: return '(exit/transfer)'
    if 'spu_drain_call' in s: return '(brsl call)'
    m = re.search(r'\b(spu_\w+)\(', s)
    if m: return m.group(1)
    if s.startswith('void '): return '(prologue)'
    return '(other) ' + s[:40]


hits = Counter(); funcs = Counter(); tot = 0; miss = 0
for l in open(prof):
    p = l.split()
    if len(p) < 4 or p[0] == 'C' or (want_tid and p[0] != want_tid):
        continue
    rva = int(p[-2], 16)
    if rva >> 63:
        continue
    va = rva + base
    i = bisect.bisect_right(addrs, va) - 1
    if i < 0 or not syms[i][1].startswith(prefix):
        continue
    name = syms[i][1]; n = int(p[-1]); tot += n
    lst = fl.get(name)
    if not lst:
        miss += n; continue
    off = va - syms[i][0]
    j = bisect.bisect_right([o for o, _ in lst], off) - 1
    k = kind(lst[j][1]) if j >= 0 else '?'
    hits[k] += n; funcs[name] += n

# size check on the hottest functions
for name, _ in funcs.most_common(5):
    i = next(k for k, (a, s) in enumerate(syms) if s == name)
    exe_size = syms[i + 1][0] - syms[i][0]
    print(f'size check {name[-14:]}: exe {exe_size} obj last insn @{last_off.get(name, -1)}')
print(f'{tot} samples in {prefix}* ({miss} unmapped)\n')

# static counts of each kind in the sampled functions
static = Counter()
fn_line = {}
for i, t in enumerate(src, 1):
    m = re.match(r'^void (\w+)\(spu_context', t)
    if m: cur = m.group(1)
    fn_line[i] = cur if 'cur' in dir() else None
for i in range(1, len(src) + 1):
    if fn_line.get(i) in funcs:
        static[kind(i)] += 1
print('  share  samples  static  samp/static  op')
for k, n in hits.most_common(45):
    st = static.get(k, 0)
    print(f'{100.0 * n / max(tot, 1):6.1f}% {n:7d} {st:7d} {n / st if st else 0:10.2f}   {k}')
