"""pain_natives.py <recompiled dir> -- replace the bodies of a few hot -O0 guest helpers in the lifted PPU
sources with native C of the same effect (idempotent; re-run after regenerating work\\recompiled; a body
already carrying the marker is rewritten to the current version).

Each replacement keeps what a caller can observe: r3 (the result), the volatile registers the guest code
leaves (r0, r9, r11, cr7) and guest memory (these helpers only write their own frame and the caller's
parameter save area, which no caller reads back). Guest disassembly in NOTES.md (24 Oct, evening 2).

  func_0092A3F8(u16* a, u16* b) -> (*a < *b) ? *a : *b          (min; ties -> *b)
  func_004F2B04(obj, u16 v)     -> p = *(u32*)(obj+4); sync;
                                   m = min(p->u16[0x12], p->u16[0x14 .. 0x1E]); return v <= m
  func_0092A480(h)              -> obj = *(u32*)(h+4); assert(obj); return func_004F2B04(obj, *(u16*)h)
                                   (a handle validity check: ~345k calls per frame in the heavy view)

The guest `sync` in func_004F2B04 is a compiler barrier here, not a locked instruction: x86 never
reorders loads with loads, and the only earlier stores it could order are the caller's own stack
argument spills. It cost ~4 of the ~20 ns per call.
"""
import os, re, sys
d = sys.argv[1]
MARK = '/* PAIN native (work/pain_natives.py) */'
CHECK = r'''static inline uint32_t pain_handle_check(ppu_context* ctx, uint32_t obj, uint16_t v)
{
    const uint32_t p = vm_read32(obj + 0x4);
    uint16_t m = vm_read16(p + 0x12);
    std::atomic_signal_fence(std::memory_order_seq_cst);   /* guest sync: see work/pain_natives.py */
    for (uint32_t i = 0; i < 6; i++) { const uint16_t t = vm_read16(p + 0x14 + 2 * i); if (t < m) m = t; }
    const uint32_t r = v <= m;
    ctx->gpr[0] = ctx->gpr[3] = r;
    ctx->gpr[9] = m;
    ctx->gpr[11] = ctx->gpr[1];
    ctx->cr = (ctx->cr & ~0xFu) | (v < m ? 8u : v > m ? 4u : 2u) | ((ctx->xer >> 31) & 1u);
    if (r) ctx->cr |= 2u;   /* crnor 30,29,29: cr7.eq = !cr7.gt */
    else ctx->cr &= ~2u;
    return r;
}
'''
NATIVE = {
'func_0092A3F8': r'''void func_0092A3F8(ppu_context* ctx) {
    %MARK%
    const uint32_t a = (uint32_t)ctx->gpr[3], b = (uint32_t)ctx->gpr[4];
    const uint16_t x = vm_read16(a), y = vm_read16(b);
    const int lt = x < y;
    ctx->gpr[0] = ctx->gpr[3] = lt ? x : y;
    ctx->gpr[9] = lt ? a : b;
    ctx->gpr[11] = ctx->gpr[1];
    ctx->cr = (ctx->cr & ~0xFu) | (lt ? 8u : (x > y) ? 4u : 2u) | ((ctx->xer >> 31) & 1u);
}
''',
'func_004F2B04': CHECK + r'''void func_004F2B04(ppu_context* ctx) {
    %MARK%
    pain_handle_check(ctx, (uint32_t)ctx->gpr[3], (uint16_t)ctx->gpr[4]);
}
''',
'func_0092A480': CHECK.replace('pain_handle_check', 'pain_handle_check2') + r'''void func_0092A480(ppu_context* ctx) {
    %MARK%
    const uint32_t h = (uint32_t)ctx->gpr[3];
    const uint32_t obj = vm_read32(h + 0x4);
    if (__builtin_expect(obj == 0, 0)) { func_0092A480_lifted(ctx); return; }   /* the assert path */
    pain_handle_check2(ctx, obj, vm_read16(h));
}
''',
}
KEEP_ORIG = {'func_0092A480'}   # original body kept as <name>_lifted for the cold path
# `pain_natives.py <dir> 0760`: the same three helpers in the 07.60 EBOOT (identical masked bodies,
# work/match_funcs.py): 0x92A3F8 -> 0x5A8DE0, 0x4F2B04 -> 0x2282E4, 0x92A480 -> 0x5A8E68.
if len(sys.argv) > 2 and sys.argv[2] == '0760':
    REN = {'func_0092A3F8': 'func_005A8DE0', 'func_004F2B04': 'func_002282E4', 'func_0092A480': 'func_005A8E68'}
    def ren(t):
        for a, b in REN.items(): t = t.replace(a, b)
        return t
    NATIVE = {ren(k): ren(v) for k, v in NATIVE.items()}
    KEEP_ORIG = {ren(k) for k in KEEP_ORIG}
done = 0
for fn in sorted(os.listdir(d)):
    if not fn.endswith('.cpp'): continue
    p = os.path.join(d, fn)
    s = open(p, encoding='utf-8', errors='surrogateescape', newline='').read()
    nl = '\r\n' if '\r\n' in s else '\n'
    changed = False
    for name, body in NATIVE.items():
        m = re.search(r'^void ' + name + r'\(ppu_context\* ctx\) \{', s, re.M)
        if not m: continue
        end = s.index(nl + '}' + nl, m.start()) + len(nl + '}' + nl)
        start = m.start()
        new = body.replace('%MARK%', MARK).replace('\n', nl)
        old = s[start:end]
        if MARK in old:
            # an earlier version: also drop the helper it was preceded by
            for helper in ('static inline uint32_t pain_handle_check(', 'static inline uint32_t pain_handle_check2('):
                k = s.rfind(helper, 0, start)
                if k != -1 and s.find(nl + '}' + nl, k) < start and k > s.rfind(nl + '}' + nl, 0, k - 1) - 1:
                    start = k
            old = s[start:end]
            if old.replace(nl, '\n') == body.replace('%MARK%', MARK): done += 1; continue
        elif name in KEEP_ORIG:
            new = old.replace('void ' + name + '(', 'static void ' + name + '_lifted(', 1) + new
        s = s[:start] + new + s[end:]
        changed = True; done += 1
        print(f'{name}: replaced in {fn}')
    if changed:
        open(p, 'w', encoding='utf-8', errors='surrogateescape', newline='').write(s)
print(f'{done}/{len(NATIVE)} natives in place')
