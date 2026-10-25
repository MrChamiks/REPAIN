"""Direct same-image transfers for a lifted SPU image (spu_recomp.c), as a post-pass.

usage: spu_directxfer.py <in spu_recomp.c> <out spu_recomp.c>

A branch from one lifted function into another lowers to
    { ctx->pc = 0xN; g_spu_trampoline_fn = F; return; }
which unwinds to the SPU_DRAIN loop, which then calls F after its per-step
checks (depth guard, lockstep tick, task-launch check, interrupt check, pc
history). For a target that is not LS 0 (LS 0 is the job-end check) this
musttail-calls F directly -- same host stack depth, no bounce -- unless an
SPU interrupt is pending, in which case it takes the trampoline as before so
the drain delivers it. Run it after spu_regpromote.py (or on the plain lift).
"""
import re
import sys

src, dst = sys.argv[1], sys.argv[2]
s = open(src, encoding='utf-8').read()
pat = re.compile(r'\{ ctx->pc = (0x[0-9A-Fa-f]+); g_spu_trampoline_fn = (\w+); return; \}')
n = 0


def rep(m):
    global n
    if int(m.group(1), 16) == 0 or m.group(2) == 'spu_indirect_branch':
        return m.group(0)
    n += 1
    return f'{{ ctx->pc = {m.group(1)}; SPU_XFER(ctx, {m.group(2)}); }}'


s = pat.sub(rep, s)
macro = '''
/* Direct transfer to another lifted function of this image (work/spu_directxfer.py):
 * a musttail call instead of the trampoline bounce, unless an SPU interrupt is
 * pending -- the drain loop is where it is delivered. */
#define SPU_XFER(c, F) do { \\
        if (__builtin_expect((c)->int_enable && ((c)->event_status & (c)->event_mask), 0)) { \\
            g_spu_trampoline_fn = F; return; } \\
        __attribute__((musttail)) return F(c); } while (0)
'''
i = s.index('\nvoid ')
s = s[:i] + macro + s[i:]
open(dst, 'w', encoding='utf-8', newline='\n').write(s)
print(f'{n} transfers made direct')
