"""ppu_stackfast.py <dir> -- rewrite the lifted PPU sources' r1-relative loads/stores
(vm_readN(_g1 ...) / vm_writeN(_g1 ...)) to vm_stk_rN / vm_stk_wN (ppu_recomp.h): the guest
stack is thread-private and never SPU-reserved, so those accesses skip the inline range test and,
for stores, the SPU coherency bitmap. r1 is the stack pointer at every instruction in PPU ABI code.
Idempotent; prints the counts. Run on work\\recompiled (regcache version kept in recompiled_rc)."""
import os, re, sys
d = sys.argv[1]
pat = re.compile(r'\bvm_(read|write)(8|16|32|64)\(_g1(?=[ ),])')
tot = 0
for fn in sorted(os.listdir(d)):
    if not fn.endswith('.cpp'): continue
    p = os.path.join(d, fn)
    s = open(p, encoding='utf-8', errors='surrogateescape', newline='').read()
    s2, n = pat.subn(lambda m: f'vm_stk_{m.group(1)[0]}{m.group(2)}(_g1', s)
    if n:
        open(p, 'w', encoding='utf-8', errors='surrogateescape', newline='').write(s2)
    tot += n
print(f'{tot} r1-relative accesses rewritten')
