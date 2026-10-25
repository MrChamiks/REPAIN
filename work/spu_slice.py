"""spu_slice.py <disasm> <loop start hex> <loop end hex> <reg@addr> [...] -- expression tree of a register as
read at <addr> inside a software-pipelined SPU loop body. Registers written later in the body come from
the previous iteration (shown as name@-1, @-2 ...); registers never written in the body are loop
invariants (shown bare). Depth-limited; repeated subtrees are named."""
import re, sys
path, a0, a1 = sys.argv[1], int(sys.argv[2], 16), int(sys.argv[3], 16)
body = []
for l in open(path):
    if not l.strip(): continue
    a, rest = l.split(None, 1)
    a = int(a, 16)
    if not (a0 <= a <= a1): continue
    p = rest.split(None, 1); mn = p[0]
    ops = [o.strip() for o in p[1].split(',')] if len(p) > 1 else []
    if mn in ('nop', 'lnop') or mn.startswith('hbr') or mn.startswith('br') or mn.startswith('st'):
        body.append((a, mn, ops, None, [])); continue
    m = re.match(r'\$r(\d+)', ops[0]) if ops else None
    dst = int(m.group(1)) if m else None
    srcs = []
    for o in ops[1:]:
        mm = re.match(r'^\$r(\d+)$', o)
        if mm: srcs.append(('r', int(mm.group(1))))
        else: srcs.append(('i', o))
    if mn in ('frest', 'frsqest', 'fsmb', 'fsm', 'gbb', 'cntb', 'clz', 'xsbh', 'xshw', 'xswd'): srcs = srcs[:1]
    body.append((a, mn, ops, dst, srcs))
written = {d for _, _, _, d, _ in body if d is not None}
def writer(reg, idx, it):
    """the instruction writing reg last before body position idx (same iteration), else previous iteration"""
    for j in range(idx - 1, -1, -1):
        if body[j][3] == reg: return j, it
    if reg not in written: return None, it
    for j in range(len(body) - 1, -1, -1):
        if body[j][3] == reg: return j, it - 1
    return None, it
MAXD = int(next((x[2:] for x in sys.argv if x.startswith('-d')), 7))
def expr(reg, idx, it, d):
    j, jt = writer(reg, idx, it)
    if j is None: return f'r{reg}'
    if d >= MAXD or jt < -3: return f'r{reg}{"@%d" % jt if jt else ""}<{body[j][0]:05X}>'
    a, mn, ops, dst, srcs = body[j]
    args = [expr(s[1], j, jt, d + 1) if s[0] == 'r' else s[1] for s in srcs]
    tag = f'@{jt}' if jt else ''
    return f'{mn}{tag}({", ".join(args)})'
for q in [x for x in sys.argv[4:] if not x.startswith('-d')]:
    r, at = q.split('@')
    reg = int(r.lstrip('r')); at = int(at, 16)
    idx = next(i for i, b in enumerate(body) if b[0] == at)
    print(f'{q} =', expr(reg, idx, 0, 0)); print()
