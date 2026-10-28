"""ppu_vecfast.py <dir> -- the lifter's per-byte loops for vaddubm/vadduhm/vadduwm/vsububm/vsubuhm/
vsubuwm (big-endian element composition, one byte at a time) -> calls to the x86 forms in ppu_vmx.h
(vmx_vadduhm...: pshufb + one SSE add). PAIN's main thread re-numbers a sorted u16 index array with
vcmpgtuh + vadduhm (func_0053CBA4 / func_0053CC68), ~9 % of the thread in those loops.
Idempotent; prints the count. The lifter (ppu_lifter.py) now emits the calls itself."""
import os, re, sys

d = sys.argv[1]
LOOP = re.compile(
    r'\{ const uint8_t\* a=\(const uint8_t\*\)&ctx->vr\[(\d+)\]; const uint8_t\* b=\(const uint8_t\*\)&ctx->vr\[(\d+)\]; '
    r'uint8_t d\[16\]; for\(int i=0;i<(\d+);i\+\+\)\{ (uint8_t|uint16_t|uint32_t) x=0,y=0; '
    r'for\(int k=0;k<(\d);k\+\+\)\{ x=\(\4\)\(\(x<<8\)\|a\[i\*\5\+k\]\); y=\(\4\)\(\(y<<8\)\|b\[i\*\5\+k\]\); \} '
    r'\4 r=\(\4\)\(x([+-])y\); for\(int k=0;k<\5;k\+\+\) d\[i\*\5\+k\]=\(uint8_t\)\(r>>\(8\*\(\5-1-k\)\)\); \} '
    r'memcpy\(&ctx->vr\[(\d+)\], d, 16\); \}')
NAME = {('uint8_t', '+'): 'vaddubm', ('uint8_t', '-'): 'vsububm', ('uint16_t', '+'): 'vadduhm',
        ('uint16_t', '-'): 'vsubuhm', ('uint32_t', '+'): 'vadduwm', ('uint32_t', '-'): 'vsubuwm'}
tot = 0
for fn in sorted(os.listdir(d)):
    if not fn.endswith('.cpp'): continue
    p = os.path.join(d, fn)
    s = open(p, encoding='utf-8', errors='surrogateescape', newline='').read()
    n = 0
    def sub(m):
        global n
        va, vb, ty, op, vd = m.group(1), m.group(2), m.group(4), m.group(6), m.group(7)
        n += 1
        return f'vmx_{NAME[(ty, op)]}(&ctx->vr[{vd}], &ctx->vr[{va}], &ctx->vr[{vb}]);'
    s2 = LOOP.sub(sub, s)
    if n:
        open(p, 'w', encoding='utf-8', errors='surrogateescape', newline='').write(s2)
        tot += n
print(f'ppu_vecfast: {tot} vector add/sub loops replaced')
