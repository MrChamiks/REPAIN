"""ppu_fpfast.py <dir> -- frame-pointer variant of ppu_stackfast.py. The game's -O0-style functions
copy r1 into r31 (`_g31 = _g1 | _g1;`) and address their frame through r31; rewrite those
vm_readN/vm_writeN(_g31 ...) to the unchecked vm_stk_* accessors.

Per lifted function, only when it is provably the frame pointer:
  - exactly one `_g31 = _g1 | _g1;`;
  - every other write to _g31 is a context reload (`_g31 = ctx->gpr[31];`, r31 is callee-saved so a
    call leaves it as it was) or an epilogue restore (`_g31 = _cs_31;`, `_g31 = vm_read64(..)` /
    `vm_stk_r64(..)`); any other write -> the function is left alone;
  - accesses are rewritten only after the setup line, and not between a restore and the next label.
Idempotent; prints counts. Run after ppu_stackfast.py."""
import os, re, sys
d = sys.argv[1]
FN = re.compile(r'^void (func_\w+)\(ppu_context\* ctx\) \{', re.M)
ACC = re.compile(r'\bvm_(read|write)(8|16|32|64)\(_g31(?=[ ),])')
W31 = re.compile(r'\b_g31\s*(?:[-+*/%&|^]|<<|>>)?=(?!=)\s*([^;]*);')
SETUP = '_g31 = _g1 | _g1;'
def ok_write(rhs):
    rhs = rhs.strip()
    return (rhs == '_g1 | _g1' or rhs == 'ctx->gpr[31]' or rhs == '_cs_31' or
            rhs.startswith('vm_read64(') or rhs.startswith('vm_stk_r64('))
def is_restore(rhs):
    rhs = rhs.strip()
    return rhs == '_cs_31' or rhs.startswith('vm_read64(') or rhs.startswith('vm_stk_r64(')
tot = nfn = 0
for fn in sorted(os.listdir(d)):
    if not fn.endswith('.cpp'): continue
    p = os.path.join(d, fn)
    s = open(p, encoding='utf-8', errors='surrogateescape', newline='').read()
    starts = [m.start() for m in FN.finditer(s)] + [len(s)]
    out = [s[:starts[0]]]; changed = 0
    for a, b in zip(starts, starts[1:]):
        body = s[a:b]
        if body.count(SETUP) != 1 or not ACC.search(body):
            out.append(body); continue
        lines = body.split('\n')
        # the first line holds the entry loads `uint64_t ... _g31 = ctx->gpr[31]` (declaration): skip it
        if not all(ok_write(m.group(1)) for ln in lines[1:] for m in W31.finditer(ln)):
            out.append(body); continue
        si = next(i for i, ln in enumerate(lines) if SETUP in ln)
        before = set(re.findall(r'goto\s+(loc_\w+)\s*;', '\n'.join(lines[:si])))
        after_labels = {ln.strip()[:-1] for ln in lines[si:] if ln.lstrip().startswith('loc_') and ln.rstrip().endswith(':')}
        if before & after_labels:   # entered past the setup without it: not provably the frame
            out.append(body); continue
        live = False; seen_setup = False; n = 0
        for i in range(1, len(lines)):
            ln = lines[i]
            # a label is reachable from elsewhere: the frame is set up again (restores end in a return)
            if seen_setup and ln.lstrip().startswith('loc_') and ln.rstrip().endswith(':'):
                live = True
            if live:
                ln2, k = ACC.subn(lambda m: f'vm_stk_{m.group(1)[0]}{m.group(2)}(_g31', ln)
                if k: lines[i] = ln = ln2; n += k
            if SETUP in ln: seen_setup = True; live = True
            for m in W31.finditer(ln):
                if is_restore(m.group(1)): live = False
        if n:
            nfn += 1; changed += n
            out.append('\n'.join(lines))
        else:
            out.append(body)
    if changed:
        open(p, 'w', encoding='utf-8', errors='surrogateescape', newline='').write(''.join(out))
    tot += changed
print(f'{tot} r31 frame-pointer accesses rewritten in {nfn} functions')
