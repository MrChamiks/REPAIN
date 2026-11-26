"""fiab.py <run name>... -- the paired A/B of a fieval760.ps1 run (PAIN_FI_EVAL_AB / PAIN_FI_PB):
over the windows with motion (blend error > 3), the whole-frame interp error of A and B, and on the
moving objects' pixels (FI_OV set, eval only), weighted by their share of the frame."""
import re, sys

for name in sys.argv[1:]:
    L = [l for l in open(rf'E:\GAMES\PainRecomp\work\auto760_{name}\run.err', errors='ignore') if 'FI-EVAL' in l]
    v = [tuple(map(float, m.groups())) for l in L for m in
         [re.search(r'interp ([\d.]+) \| blend ([\d.]+) \| repeat [\d.]+ \| interp/blend [\d.]+ \| B interp ([\d.]+)', l)] if m]
    v = [x for x in v if x[1] > 3]
    o = [tuple(map(float, m.groups())) for l in L for m in
         [re.search(r'moving objects \(([\d.]+)% of the pixels\): interp ([\d.]+) \| B interp ([\d.]+)', l)] if m]
    o = [x for x in o if x[0] > 0.3]
    if not v: print(name, 'no moving window'); continue
    a = sum(x[0] for x in v) / len(v); b = sum(x[2] for x in v) / len(v)
    line = f'{name}: {len(v)} moving windows, whole frame A {a:.3f} B {b:.3f} ({100 * (a - b) / b:+.1f} %)'
    if o:
        w = sum(x[0] for x in o); oa = sum(x[0] * x[1] for x in o) / w; ob = sum(x[0] * x[2] for x in o) / w
        line += f'; moving objects A {oa:.2f} B {ob:.2f} ({100 * (oa - ob) / ob:+.1f} %)'
    print(line)
