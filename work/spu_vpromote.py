"""Promote SPU registers to __m128i locals in selected lifted functions.

usage: spu_vpromote.py <in spu_recomp.c> <out spu_recomp.c> <func suffix,...>

Same barrier rules as spu_regpromote.py (registers written back before and
reloaded after any statement that still needs ctx, LS accesses excepted), but
the locals are __m128i instead of the u128 union: spu_regpromote's u128 locals
made the hot loops SLOWER (the union defeats SROA, values bounce through stack
slots). Each helper still takes and returns u128; the conversions are inline
16-byte copies that clang folds away once the value lives in a vector register.
That lets LICM hoist loop-invariant work (shufb control preprocessing, masks)
out of a barrier-free loop.
"""
import re
import sys

src, dst, only = sys.argv[1], sys.argv[2], set(sys.argv[3].split(','))
lines = open(src, encoding='utf-8').read().split('\n')

GPR = re.compile(r'ctx->gpr\[(\d+)\]')
LS = re.compile(r'spu_ls_(?:read|write)128\(ctx,')
HDR = re.compile(r'^void (\w+)\(spu_context\* ctx\) \{\s*$')
ASSIGN = re.compile(r'^(\s*)ctx->gpr\[(\d+)\] = (.*);\s*$')
IFBLK = re.compile(r'^(\s*)if \((.*)\) \{ (.*) \}\s*$')

PRE = r'''
#ifndef SPU_VP_HELPERS
#define SPU_VP_HELPERS
static inline __attribute__((always_inline)) u128 spu_vp_u(__m128i v) { u128 r; memcpy(&r, &v, 16); return r; }
static inline __attribute__((always_inline)) __m128i spu_vp_m(u128 v) { __m128i r; memcpy(&r, &v, 16); return r; }
#endif
'''


def is_barrier(line):
    t = GPR.sub('R', line)
    t = LS.sub('LS(', t)
    return 'ctx' in t


def use(s):
    return GPR.sub(lambda g: f'spu_vp_u(r{g.group(1)})', s)


out = []
done = 0
i = 0
inserted = False
while i < len(lines):
    m = HDR.match(lines[i])
    if m and not inserted:
        out.append(PRE)
        inserted = True
    if not m or not any(m.group(1).endswith(f) for f in only):
        out.append(lines[i]); i += 1
        continue
    j = i + 1
    while lines[j] != '}':
        j += 1
    body = lines[i + 1:j]
    regs = sorted({int(n) for l in body for n in GPR.findall(l)})
    written = sorted({int(n) for l in body for n in re.findall(r'ctx->gpr\[(\d+)\]\s*=(?!=)', l)})
    wb = ' '.join(f'ctx->gpr[{r}] = spu_vp_u(r{r});' for r in written)
    rl = ' '.join(f'r{r} = spu_vp_m(ctx->gpr[{r}]);' for r in regs)
    new = [lines[i], '    __m128i ' + ', '.join(f'r{r} = spu_vp_m(ctx->gpr[{r}])' for r in regs) + ';']
    ok = True
    for l in body:
        if not is_barrier(l):
            a = ASSIGN.match(l)
            if a:
                new.append(f'{a.group(1)}r{a.group(2)} = spu_vp_m({use(a.group(3))});')
            elif re.search(r'ctx->gpr\[\d+\][^;]*?(?<![=!<>])=(?!=)', l) and not LS.search(l):
                ok = False; break          # a write form this pass does not handle
            else:
                new.append(use(l))
            continue
        b = IFBLK.match(l)
        if b and not is_barrier(b.group(2)):
            ind, cond, blk = b.groups()
            new.append(f'{ind}if ({use(cond)}) {{ {wb} {blk} {rl} }}')
        else:
            ind = re.match(r'^\s*', l).group(0)
            new.append(f'{ind}{{ {wb} }}')
            new.append(l)
            new.append(f'{ind}{{ {rl} }}')
    if ok:
        out.extend(new); done += 1
    else:
        out.extend(lines[i:j]); print('skipped', m.group(1))
    out.append(lines[j])
    i = j + 1

open(dst, 'w', encoding='utf-8').write('\n'.join(out))
print(done, 'functions promoted')
