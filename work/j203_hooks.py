"""j203_hooks.py <in spu_recomp.c> <out spu_recomp.c> <loop suffix,...> [kernel suffix,...]
Insert `j203_ff_<suffix>(ctx);` at the top of each named lifted function of job 203
(before its loop label), plus the prototypes. See port/spu_jobs2/j203_native.c."""
import re, sys
src, dst, names = sys.argv[1], sys.argv[2], sys.argv[3].split(',')
kern = sys.argv[4].split(',') if len(sys.argv) > 4 else []
lines = open(src, encoding='utf-8').read().split('\n')
out, done = [], set()
for i, l in enumerate(lines):
    out.append(l)
    if l.startswith('#include "spu_helpers.h"'):
        out += [f'void j203_ff_{n}(spu_context* ctx);' for n in names]
        out += [f'int j203_k{n}(spu_context* ctx);' for n in kern]
    m = re.match(r'^void jobmod_3b6e4ed16a69_e11b00_spu_func_([0-9A-F]+)\(spu_context\* ctx\) \{', l)
    if m and m.group(1)[-4:] in names:
        out.append(f'        j203_ff_{m.group(1)[-4:]}(ctx);'); done.add(m.group(1)[-4:])
    if m and m.group(1).lstrip('0') in kern:
        out.append(f'        if (j203_k{m.group(1).lstrip("0")}(ctx)) {{ SPU_RET(ctx); }}'); done.add(m.group(1).lstrip('0'))
# kernel 0x10440 loops: native transform (0x10660, skips to just after its loop; the cull setup
# that follows in the same lifted function still runs) and native cull loop A (0x10900, leaves
# the way the lifted loop does, to 0x10E20).
PFX = 'jobmod_3b6e4ed16a69_e11b00_spu_func_'
i = next(i for i, l in enumerate(out) if l.startswith(f'void {PFX}00010660('))
out.insert(i + 1, '        if (j203_l10660(ctx)) goto l10660_done;')
e = next(k for k in range(i, len(out)) if 'goto loc_00010660;' in out[k])
out.insert(e + 1, 'l10660_done:;')
i = next(i for i, l in enumerate(out) if l.startswith(f'void {PFX}00010900('))
out.insert(i + 1, f'        if (j203_l10900(ctx)) {{ ctx->pc = 0x10E20; SPU_XFER(ctx, {PFX}00010E20); }}')
inc = next(k for k, l in enumerate(out) if l.startswith('#include "spu_helpers.h"'))
out[inc + 1:inc + 1] = ['int j203_l10660(spu_context* ctx);', 'int j203_l10900(spu_context* ctx);',
                        f'void {PFX}00010E20(spu_context* ctx);']
# interpreter operand fetch: wrap 0x5758's lines up to the handler call
i = next(i for i, l in enumerate(out) if l.startswith('void jobmod_3b6e4ed16a69_e11b00_spu_func_00005758('))
e = next(k for k in range(i, len(out)) if 'spu_link(0x58D0)' in out[k])
out[i + 2:e] = ['        if (!j203_d5758(ctx)) {'] + out[i + 2:e] + ['        }']
out.insert(next(k for k, l in enumerate(out) if l.startswith('#include "spu_helpers.h"')) + 1, 'int j203_d5758(spu_context* ctx);')
assert done == set(names) | set(kern), done
open(dst, 'w', encoding='utf-8').write('\n'.join(out))
print('hooked', sorted(done))
