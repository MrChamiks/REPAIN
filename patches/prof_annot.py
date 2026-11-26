"""Per-instruction annotation of one function from a PAIN_PROF sample file.

usage: prof_annot.py <samples.txt> <PainRecomp.map> <PainRecomp.exe> <func name> [tid]

Prints the function's disassembly with sample counts, then the hottest lines.
"""
import bisect
import re
import subprocess
import sys
from collections import Counter

samples_path, map_path, exe, fname = sys.argv[1:5]
want_tid = sys.argv[5] if len(sys.argv) > 5 else None
base = 0x140000000
objdump = r'E:\GAMES\PainRecomp\tools\llvm\bin\llvm-objdump.exe'

pat = re.compile(r'^\s*[0-9a-fA-F]{4}:[0-9a-fA-F]{8}\s+(\S+)\s+([0-9a-fA-F]{16})\s')
syms = []
for line in open(map_path, encoding='utf-8', errors='replace'):
    m = pat.match(line)
    if m:
        syms.append((int(m.group(2), 16), m.group(1)))
syms.sort()
addrs = [a for a, _ in syms]
start = next((a for a, n in syms if fname in n), None)
if start is None:
    sys.exit(f'{fname} not in map')
end = addrs[bisect.bisect_right(addrs, start)]

hits = Counter()
for line in open(samples_path):
    p = line.split()
    if len(p) < 4 or p[0] == 'C' or (want_tid and p[0] != want_tid):
        continue
    rva = int(p[-2], 16)
    if rva >> 63:
        continue
    va = rva + base
    if start <= va < end:
        hits[va] += int(p[-1])
tot = sum(hits.values())
print(f'{fname}: 0x{start:X}..0x{end:X} ({end - start} bytes), {tot} samples')

out = subprocess.run([objdump, '-d', '--no-show-raw-insn', f'--start-address=0x{start:X}',
                      f'--stop-address=0x{end:X}', exe], capture_output=True, text=True).stdout
lines = []
for l in out.splitlines():
    m = re.match(r'\s*([0-9a-f]+):\s+(.*)', l)
    if m:
        va = int(m.group(1), 16)
        lines.append((va, m.group(2)))
for va, txt in lines:
    n = hits.get(va, 0)
    print(f'{n:6d} {va:X}  {txt}' if n else f'       {va:X}  {txt}')
print('\n== hottest')
idx = {va: i for i, (va, _) in enumerate(lines)}
for va, n in hits.most_common(25):
    i = idx.get(va)
    ctx = ' | '.join(t for _, t in lines[max(0, i - 2):i + 1]) if i is not None else '?'
    print(f'{n:6d} {100.0 * n / max(tot, 1):5.1f}%  {va:X}  {ctx}')
