"""Register promotion for a lifted SPU image (spu_recomp.c), as a post-pass.

usage: spu_regpromote.py <in spu_recomp.c> <out spu_recomp.c> [func suffix,...]

With a function list (e.g. 00010900,00010660) only those functions are
promoted: worth it for a hot loop with no barrier inside, a loss for a function
that calls out often (every barrier writes back and reloads its registers).

The lifter writes every SPU register as ctx->gpr[N]. Local-store stores go
through a byte pointer, which may alias anything, so the compiler must keep
every ctx->gpr[] value in memory and reload it after each LS store: the hot
job loops ran ~10 host instructions per SPU instruction. Here each function
keeps the registers it touches in locals (r<N>), which nothing can alias:

  - all of them are loaded from ctx at entry, and the ones it assigns are the
    ones written back;
  - a statement that still needs ctx after the rewrite (a call into another
    lifted function, a channel op, a trampoline exit, SPU_RET, stop...) is a
    barrier: the locals are written back before it and reloaded after it, and
    the statement itself keeps its ctx->gpr[] forms so it sees memory;
  - for `if (COND) { BODY }` with a barrier BODY, COND uses the locals and the
    write-back goes inside the braces, so a loop's conditional exits cost
    nothing on the path that stays in the loop.
spu_ls_read128/spu_ls_write128 take ctx only for ctx->ls (build the image with
SPU_LS_NO_HOOKS=1), so they are not barriers.
"""
import re
import sys

src, dst = sys.argv[1], sys.argv[2]
only = set(sys.argv[3].split(',')) if len(sys.argv) > 3 else None
text = open(src, encoding='utf-8').read()
lines = text.split('\n')

GPR = re.compile(r'ctx->gpr\[(\d+)\]')
LS = re.compile(r'spu_ls_(?:read|write)128\(ctx,')
HDR = re.compile(r'^void (\w+)\(spu_context\* ctx\) \{\s*$')
IFBLK = re.compile(r'^(\s*)if \((.*)\) \{ (.*) \}\s*$')


def is_barrier(line):
    t = GPR.sub('R', line)
    t = LS.sub('LS(', t)
    return 'ctx' in t


out = []
i = 0
nfunc = 0
while i < len(lines):
    m = HDR.match(lines[i])
    if m and only is not None and not any(m.group(1).endswith(f) for f in only):
        m = None
    if not m:
        out.append(lines[i]); i += 1
        continue
    j = i + 1
    while j < len(lines) and lines[j] != '}':
        j += 1
    body = lines[i + 1:j]
    regs = sorted({int(n) for l in body for n in GPR.findall(l)})
    if not regs:
        out.extend(lines[i:j + 1]); i = j + 1
        continue
    nfunc += 1
    # only registers the function assigns can differ from memory
    written = sorted({int(n) for l in body for n in re.findall(r'ctx->gpr\[(\d+)\] = (?!=)', l)})
    wb = ' '.join(f'ctx->gpr[{r}] = r{r};' for r in written)
    rl = ' '.join(f'r{r} = ctx->gpr[{r}];' for r in regs)
    out.append(lines[i])
    out.append('    u128 ' + ', '.join(f'r{r} = ctx->gpr[{r}]' for r in regs) + ';')
    for l in body:
        if not is_barrier(l):
            out.append(GPR.sub(lambda g: 'r' + g.group(1), l))
            continue
        b = IFBLK.match(l)
        if b and not is_barrier(b.group(2)):
            ind, cond, blk = b.groups()
            cond = GPR.sub(lambda g: 'r' + g.group(1), cond)
            out.append(f'{ind}if ({cond}) {{ {wb} {blk} {rl} }}')
        else:
            ind = re.match(r'^\s*', l).group(0)
            out.append(f'{ind}{{ {wb} }}')
            out.append(l)
            out.append(f'{ind}{{ {rl} }}')
    out.append(lines[j])
    i = j + 1

open(dst, 'w', encoding='utf-8', newline='\n').write('\n'.join(out))
print(f'{nfunc} functions promoted')
