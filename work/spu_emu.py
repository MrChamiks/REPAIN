"""spu_emu.py -- a small SPU interpreter for analysis (not for speed): registers are 16-byte big-endian
bytearrays in SPU byte order, integer / shuffle / mask ops are exact, float ops use IEEE float32 with
round-to-nearest (NOT the SPU's truncation: good enough to follow data, never to check bits).
A register byte may also be a symbolic label (any non-int) for lane-mapping studies: shuffles and
rotations move labels, every other op on a labelled word yields a labelled op node.

Use: from spu_emu import SPU; s = SPU(ls_image_bytes, base); s.run_disasm(lines, start, stop)."""
import re, struct

def be32(b, i): return (b[i] << 24) | (b[i + 1] << 16) | (b[i + 2] << 8) | b[i + 3]

class Sym:
    def __init__(self, s): self.s = s
    def __repr__(self): return self.s

def isnum(r): return all(isinstance(x, int) for x in r)

class SPU:
    def __init__(self, ls, base=0x4000):
        self.ls = bytearray(256 * 1024)
        self.ls[base:base + len(ls)] = ls
        self.r = [[0] * 16 for _ in range(128)]
        self.trace = []
    # ---- helpers
    def words(self, r): return [be32(r, 4 * i) for i in range(4)]
    def fromwords(self, w): return [b for x in w for b in ((x >> 24) & 255, (x >> 16) & 255, (x >> 8) & 255, x & 255)]
    def setw(self, d, w): self.r[d] = self.fromwords([x & 0xFFFFFFFF for x in w])
    def f(self, x): return struct.unpack('>f', struct.pack('>I', x))[0]
    def fi(self, v):
        try: return struct.unpack('>I', struct.pack('>f', v))[0]
        except OverflowError: return 0x7F7FFFFF if v > 0 else 0xFF7FFFFF
    def wordop(self, d, srcs, fn, name):
        regs = [self.r[s] for s in srcs]
        out = []
        for i in range(4):
            ws = [r[4 * i:4 * i + 4] for r in regs]
            if all(isinstance(x, int) for w in ws for x in w):
                out += self.fromwords([fn(*[be32(w, 0) for w in ws]) & 0xFFFFFFFF])
            else:
                lab = Sym(f'{name}({",".join(self.lab(w) for w in ws)})')
                out += [lab] * 4
        self.r[d] = out
    def lab(self, w):
        if all(isinstance(x, int) for x in w): return '%08X' % be32(w, 0)
        if all(x is w[0] for x in w): return w[0].s
        return '[' + ' '.join(x.s if isinstance(x, Sym) else '%02X' % x for x in w) + ']'
    # ---- execution
    def step(self, a, mn, ops):
        R = lambda o: int(o.lstrip('$r'))
        def imm(o): return int(o, 0)
        if mn in ('nop', 'lnop') or mn.startswith('hbr'): return
        r = self.r
        if mn == 'il': self.setw(R(ops[0]), [imm(ops[1]) & 0xFFFFFFFF] * 4); return
        if mn == 'ilh': v = imm(ops[1]) & 0xFFFF; self.setw(R(ops[0]), [(v << 16) | v] * 4); return
        if mn == 'ilhu': self.setw(R(ops[0]), [(imm(ops[1]) & 0xFFFF) << 16] * 4); return
        if mn == 'ila': self.setw(R(ops[0]), [imm(ops[1]) & 0x3FFFF] * 4); return
        if mn == 'iohl': w = self.words(r[R(ops[0])]); self.setw(R(ops[0]), [x | (imm(ops[1]) & 0xFFFF) for x in w]); return
        if mn == 'fsmbi':
            v = imm(ops[1]); r[R(ops[0])] = [0xFF if (v >> (15 - i)) & 1 else 0 for i in range(16)]; return
        if mn == 'lqr':
            ad = (imm(ops[1]) - 0x4000 + self.k_base) & 0x3FFF0
            r[R(ops[0])] = list(self.ls[ad:ad + 16]); return
        if mn in ('lqd',):
            m = re.match(r'(-?0x[0-9A-Fa-f]+|-?\d+)\(\$r(\d+)\)', ops[1])
            base = r[int(m.group(2))]
            if not isnum(base[:4]): r[R(ops[0])] = [Sym(f'LS[{self.lab(base[:4])}+{m.group(1)}]')] * 16; return
            ad = (be32(base, 0) + int(m.group(1), 0)) & 0x3FFF0
            r[R(ops[0])] = list(self.ls[ad:ad + 16]); return
        if mn == 'lqx':
            a1, b1 = r[R(ops[1])], r[R(ops[2])]
            if not (isnum(a1[:4]) and isnum(b1[:4])):
                r[R(ops[0])] = [Sym(f'LS[{self.lab(a1[:4])}+{self.lab(b1[:4])}]#{i}') for i in range(16)]; return
            ad = (be32(a1, 0) + be32(b1, 0)) & 0x3FFF0
            r[R(ops[0])] = list(self.ls[ad:ad + 16]); return
        if mn in ('stqd', 'stqx'):
            self.trace.append((a, mn, ops, [x for x in r[R(ops[0])]])); return
        if mn == 'shufb':
            A, B, C = r[R(ops[1])], r[R(ops[2])], r[R(ops[3])]
            cat = A + B
            if not isnum(C): r[R(ops[0])] = [Sym(f'shufb?({self.lab(C[:4])})')] * 16; return
            out = []
            for c in C:
                if c & 0x80:
                    out.append(0x00 if (c & 0xC0) == 0x80 else (0xFF if (c & 0xE0) == 0xC0 else 0x80))
                else: out.append(cat[c & 0x1F])
            r[R(ops[0])] = out; return
        if mn in ('rotqbyi', 'rotqby', 'shlqbyi', 'shlqby', 'rotqmbyi', 'rotqmby'):
            src = r[R(ops[1])]
            if mn.endswith('i'): n = imm(ops[2])
            else:
                s = r[R(ops[2])]
                if not isnum(s[:4]): r[R(ops[0])] = [Sym(f'{mn}({self.lab(src[:4])}..,{self.lab(s[:4])})')] * 16; return
                n = be32(s, 0)
            if mn.startswith('rotqby'): n &= 15; r[R(ops[0])] = src[n:] + src[:n]
            elif mn.startswith('shlqby'): n &= 31; r[R(ops[0])] = (src[n:] + [0] * 16)[:16] if n < 16 else [0] * 16
            else: n = (-n) & 31; r[R(ops[0])] = ([0] * n + src)[:16] if n < 16 else [0] * 16
            return
        if mn == 'selb':
            A, B, C = r[R(ops[1])], r[R(ops[2])], r[R(ops[3])]
            if isnum(C):
                out = []
                for x, y, c in zip(A, B, C):
                    if c == 0: out.append(x)
                    elif c == 0xFF: out.append(y)
                    elif isinstance(x, int) and isinstance(y, int): out.append((x & ~c | y & c) & 255)
                    else: out.append(Sym(f'selbits'))
                r[R(ops[0])] = out; return
            self.wordop(R(ops[0]), [R(ops[1]), R(ops[2]), R(ops[3])], lambda x, y, c: (x & ~c) | (y & c), 'selb'); return
        if mn == 'fsmb':
            s = r[R(ops[1])]
            if not isnum(s[:4]): r[R(ops[0])] = [Sym('fsmb')] * 16; return
            v = (s[2] << 8) | s[3]; r[R(ops[0])] = [0xFF if (v >> (15 - i)) & 1 else 0 for i in range(16)]; return
        if mn == 'fsm':
            s = r[R(ops[1])]
            if not isnum(s[:4]): r[R(ops[0])] = [Sym('fsm')] * 16; return
            v = s[3] & 15; self.setw(R(ops[0]), [0xFFFFFFFF if (v >> (3 - i)) & 1 else 0 for i in range(4)]); return
        if mn == 'gbb':
            s = r[R(ops[1])]
            if not isnum(s): r[R(ops[0])] = [Sym('gbb')] * 16; return
            v = 0
            for i in range(16): v = (v << 1) | (s[i] & 1)
            self.setw(R(ops[0]), [v, 0, 0, 0]); return
        # byte ops
        if mn in ('ceqbi', 'clgtbi', 'cgtbi', 'andbi', 'orbi', 'xorbi'):
            s = r[R(ops[1])]; v = imm(ops[2]) & 255
            fn = {'ceqbi': lambda x: 0xFF if x == v else 0, 'clgtbi': lambda x: 0xFF if x > v else 0,
                  'cgtbi': lambda x: 0xFF if (x - 256 if x > 127 else x) > (v - 256 if v > 127 else v) else 0,
                  'andbi': lambda x: x & v, 'orbi': lambda x: x | v, 'xorbi': lambda x: x ^ v}[mn]
            r[R(ops[0])] = [fn(x) if isinstance(x, int) else Sym(f'{mn}') for x in s]; return
        # word ops
        S = lambda x: x - (1 << 32) if x & 0x80000000 else x
        simple = {
            'a': lambda x, y: x + y, 'sf': lambda x, y: y - x, 'and': lambda x, y: x & y, 'or': lambda x, y: x | y,
            'xor': lambda x, y: x ^ y, 'andc': lambda x, y: x & ~y, 'orc': lambda x, y: x | ~y,
            'nand': lambda x, y: ~(x & y), 'nor': lambda x, y: ~(x | y),
            'ceq': lambda x, y: 0xFFFFFFFF if x == y else 0, 'cgt': lambda x, y: 0xFFFFFFFF if S(x) > S(y) else 0,
            'clgt': lambda x, y: 0xFFFFFFFF if x > y else 0,
            'shl': lambda x, y: x << (y & 63) if (y & 63) < 32 else 0,
            'fa': lambda x, y: self.fi(self.f(x) + self.f(y)), 'fs': lambda x, y: self.fi(self.f(x) - self.f(y)),
            'fm': lambda x, y: self.fi(self.f(x) * self.f(y)),
            'fcgt': lambda x, y: 0xFFFFFFFF if self.f(x) > self.f(y) else 0,
            'fceq': lambda x, y: 0xFFFFFFFF if self.f(x) == self.f(y) else 0,
        }
        if mn in simple: self.wordop(R(ops[0]), [R(ops[1]), R(ops[2])], simple[mn], mn); return
        three = {'fma': lambda x, y, z: self.fi(self.f(x) * self.f(y) + self.f(z)),
                 'fms': lambda x, y, z: self.fi(self.f(x) * self.f(y) - self.f(z)),
                 'fnms': lambda x, y, z: self.fi(self.f(z) - self.f(x) * self.f(y))}
        if mn in three: self.wordop(R(ops[0]), [R(ops[1]), R(ops[2]), R(ops[3])], three[mn], mn); return
        immops = {
            'ai': lambda x, v: x + v, 'sfi': lambda x, v: v - x, 'andi': lambda x, v: x & (v & 0xFFFFFFFF),
            'ori': lambda x, v: x | (v & 0xFFFFFFFF), 'xori': lambda x, v: x ^ (v & 0xFFFFFFFF),
            'ceqi': lambda x, v: 0xFFFFFFFF if S(x) == v else 0, 'cgti': lambda x, v: 0xFFFFFFFF if S(x) > v else 0,
            'clgti': lambda x, v: 0xFFFFFFFF if x > (v & 0xFFFFFFFF) else 0,
            'shli': lambda x, v: x << v if v < 32 else 0, 'rotmi': lambda x, v: x >> ((-v) & 63) if ((-v) & 63) < 32 else 0,
            'rotmai': lambda x, v: (S(x) >> min((-v) & 63, 31)), 'roti': lambda x, v: ((x << (v & 31)) | (x >> (32 - (v & 31)))) if v & 31 else x,
        }
        if mn in immops:
            v = imm(ops[2]); self.wordop(R(ops[0]), [R(ops[1])], lambda x: immops[mn](x, v), f'{mn}{v}'); return
        if mn in ('shlhi', 'rotmhi'):
            s = r[R(ops[1])]; v = imm(ops[2])
            if not isnum(s): r[R(ops[0])] = [Sym(f'{mn}')] * 16; return
            hs = [(s[2 * i] << 8) | s[2 * i + 1] for i in range(8)]
            hs = [(h << v) & 0xFFFF for h in hs] if mn == 'shlhi' else [(h >> ((-v) & 31)) if ((-v) & 31) < 16 else 0 for h in hs]
            r[R(ops[0])] = [b for h in hs for b in (h >> 8, h & 255)]; return
        if mn in ('shlqbii', 'shlqbi'):
            s = r[R(ops[1])]; n = imm(ops[2]) & 7
            if not isnum(s): r[R(ops[0])] = [Sym(f'{mn}')] * 16; return
            v = int.from_bytes(bytes(s), 'big'); v = (v << n) & ((1 << 128) - 1)
            r[R(ops[0])] = list(v.to_bytes(16, 'big')); return
        if mn in ('cwd', 'cbd', 'chd', 'cdd'):
            m = re.match(r'(-?0x[0-9A-Fa-f]+|-?\d+)\(\$r(\d+)\)', ops[1]); base = r[int(m.group(2))]
            t = ((be32(base, 0) if isnum(base[:4]) else 0) + int(m.group(1), 0)) & 15
            out = list(range(0x10, 0x20))
            if mn == 'cwd': t &= 12; out[t:t + 4] = [0, 1, 2, 3]
            r[R(ops[0])] = out; return
        if mn in ('csflt', 'cflts', 'cuflt', 'cfltu', 'frest', 'fi', 'fsm', 'fsmh', 'cntb', 'clz', 'xshw', 'xswd'):
            self.wordop(R(ops[0]), [R(o) for o in ops[1:2 if mn in ('frest', 'csflt', 'cflts', 'cuflt', 'cfltu', 'cntb', 'clz') else 3]],
                        lambda *x: 0, mn); return
        raise NotImplementedError(f'{a:05X} {mn} {ops}')
    def run_disasm(self, lines, start, stop, k_base=0x10440, skip=()):
        self.k_base = k_base
        for l in lines:
            a, rest = l.split(None, 1); a = int(a, 16)
            if a < start or a > stop or a in skip: continue
            p = rest.split(None, 1); mn = p[0]
            ops = [o.strip() for o in p[1].split(',')] if len(p) > 1 else []
            if mn.startswith('b'): continue
            self.step(a, mn, ops)
