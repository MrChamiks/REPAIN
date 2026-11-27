"""ft_presgap.py <trace> [min_ms=150] -- gaps between two host presents (PRESENT spans, rsx_d3d12_backend.c) longer
than min_ms: how many guest flip requests, render_frame passes (GPU_ENCODE) and RSX drains fell inside, and the
longest guest flip-request gap in it. A gap with regular flip requests is the host's; one without is the game's
(then run ft_gaps.py)."""
import sys
path = sys.argv[1]; lim = float(sys.argv[2]) if len(sys.argv) > 2 else 150
pr = []; enc = []; fl = []; dr = []
for l in open(path, encoding='utf-8', errors='replace'):
    if l[0] in '#T': continue
    p = l.split(); k = int(p[0]); t0, t1 = float(p[4]) / 1000, float(p[5]) / 1000
    if k == 10: pr.append((t0, t1, p[3]))
    elif k == 11: enc.append((t0, t1, p[2], p[3]))
    elif k == 9: fl.append(t0)
    elif k == 7: dr.append((t0, t1))
pr.sort(); fl.sort(); enc.sort()
print(f'{len(pr)} presents, {len(fl)} flip requests, {len(enc)} render_frames; window {fl[0]:.0f}-{fl[-1]:.0f} ms' if fl else 'no flips')
for a, b in zip(pr, pr[1:]):
    A, B = a[1], b[0]
    if B - A < lim: continue
    f = [t for t in fl if A < t < B]
    fg = max([y - x for x, y in zip([A] + f, f + [B])])
    e = [x for x in enc if A < x[0] < B]
    d = sum(max(0, min(t1, B) - max(t0, A)) for t0, t1 in dr)
    print(f'gap {B - A:.0f} ms at {A:.0f}: {len(f)} flip requests (longest flip gap {fg:.0f} ms), '
          f'{len(e)} render_frames ({sum(x[1] - x[0] for x in e):.0f} ms; draws/display {[(x[2], x[3]) for x in e][:5]}), '
          f'RSX drains {d:.0f} ms')
