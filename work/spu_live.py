"""spu_live.py <disasm file> <addr hex> [...] -- registers live on entry to each given address (read
before written on some path to the kernel's return), by backward dataflow over the disassembly
(format: '<ADDR>  <mnemonic> <operands>' with real LS addresses, as written by the k10440.dis recipe).
Return (bi $r0 / biz/binz .. $r0) is live in r0, r1, r3, r80-r127. Branch targets in the listing are
base-relative (base 0x4000 at the first address) and are mapped back."""
import re, sys
lines = [l.rstrip('\n') for l in open(sys.argv[1]) if l.strip()]
ins = []
for l in lines:
    a, rest = l.split(None, 1)
    p = rest.split(None, 1)
    mn = p[0]; ops = [o.strip() for o in p[1].split(',')] if len(p) > 1 else []
    ins.append((int(a, 16), mn, ops))
base0 = ins[0][0]
addr2i = {a: i for i, (a, _, _) in enumerate(ins)}
def reg(o):
    m = re.match(r'^\$r(\d+)$', o); return int(m.group(1)) if m else None
def mem(o):
    m = re.match(r'^(-?0x[0-9A-Fa-f]+|-?\d+)\(\$r(\d+)\)$', o); return int(m.group(2)) if m else None
def tgt(o):
    try: v = int(o, 16)
    except ValueError: return None
    return v - 0x4000 + base0
RET = {0, 1, 3} | set(range(80, 128))
UNARY = {'frest', 'frsqest', 'fsmb', 'fsmh', 'fsm', 'gbb', 'gbh', 'gb', 'cntb', 'clz', 'xsbh', 'xshw', 'xswd',
         'fesd', 'frds', 'fscrrd', 'orx', 'fsmbi'}
IMM_ONLY = {'il', 'ilh', 'ilhu', 'ila', 'fsmbi'}
def defs_uses(mn, ops):
    if mn in ('nop', 'lnop', 'hbr', 'hbrr', 'hbra', 'sync', 'dsync', 'stop'): return set(), set()
    if mn.startswith('hbr'): return set(), set()
    if mn in ('stqd', 'stqx', 'stqa', 'stqr'):
        u = {reg(ops[0])}
        for o in ops[1:]:
            r = reg(o) or mem(o)
            if r is not None: u.add(r)
        return set(), u - {None}
    if mn in ('brnz', 'brz', 'brhnz', 'brhz'): return set(), {reg(ops[0])}
    if mn in ('br', 'bra'): return set(), set()
    if mn in ('bi',): return set(), {reg(ops[0])}
    if mn in ('biz', 'binz', 'bihz', 'bihnz'): return set(), {reg(ops[0]), reg(ops[1])}
    if mn in ('brsl', 'brasl'): return {reg(ops[0])}, set()
    if mn in IMM_ONLY: return {reg(ops[0])}, set()
    if mn == 'iohl': return {reg(ops[0])}, {reg(ops[0])}
    d = {reg(ops[0])}
    srcs = ops[1:2] if mn in UNARY else ops[1:]
    u = set()
    for o in srcs:
        r = reg(o) if reg(o) is not None else mem(o)
        if r is not None: u.add(r)
    if mn in ('fma', 'fms', 'fnms', 'selb', 'shufb', 'mpya', 'dfma', 'dfms', 'dfnms', 'dfnma') : pass
    return d - {None}, u
def succ(i):
    a, mn, ops = ins[i]
    nxt = [i + 1] if i + 1 < len(ins) else []
    if mn in ('br', 'bra'):
        t = tgt(ops[0]); return [addr2i[t]] if t in addr2i else []
    if mn in ('brnz', 'brz', 'brhnz', 'brhz'):
        t = tgt(ops[1]); return nxt + ([addr2i[t]] if t in addr2i else [])
    if mn == 'bi':
        if reg(ops[0]) == 0: return ['RET']
        if a in INDIRECT: return [addr2i[t] if t != 'RET' else 'RET' for t in INDIRECT[a]]
        return ['UNK']
    if mn in ('biz', 'binz'): return nxt + (['RET'] if reg(ops[1]) == 0 else ['UNK'])
    return nxt
# known indirect branch targets of kernel 0x10440: bi r58 (cull loop A/B), bi r13 (compaction or return)
INDIRECT = {0x108F4: [0x108F8, 0x10B48], 0x10F14: [0x10F18, 'RET']}
DU = [defs_uses(mn, ops) for _, mn, ops in ins]
live = [set() for _ in ins]
changed = True
while changed:
    changed = False
    for i in range(len(ins) - 1, -1, -1):
        out = set()
        for s in succ(i):
            if s == 'RET': out |= RET
            elif s == 'UNK': out |= set(range(128))
            else: out |= live[s]
        d, u = DU[i]
        new = (out - d) | u
        if new != live[i]: live[i] = new; changed = True
for h in sys.argv[2:]:
    a = int(h, 16)
    print(f'live at {a:05X}:', ' '.join(f'r{r}' for r in sorted(live[addr2i[a]])))
