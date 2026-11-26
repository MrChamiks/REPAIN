"""bmpflicker.py <a.bmp> <b.bmp> <out.png> [thr=32] [scale=2] -- two RSX_CAP frames of a still camera: the
first frame in grey with the pixels whose colour changed by more than `thr` (max channel) in red, downscaled by
`scale` (a block is red if any of its pixels changed). Prints the changed share and the bounding boxes of the
biggest changed regions (16x16 source-pixel cells). No PIL needed."""
import struct, sys, os
sys.path.insert(0, os.path.dirname(__file__))
from fi_dump import png  # noqa: E402


def load(p):
    d = open(p, 'rb').read()
    off, = struct.unpack_from('<I', d, 10)
    w, h = struct.unpack_from('<ii', d, 18)
    bp = struct.unpack_from('<H', d, 28)[0] // 8
    pitch = (w * bp + 3) & ~3
    flip = h > 0; h = abs(h)
    rows = []
    for y in range(h):
        sy = h - 1 - y if flip else y
        r = d[off + sy * pitch: off + sy * pitch + w * bp]
        rows.append(r if bp == 3 else bytes(b for i, b in enumerate(r) if i % 4 != 3))
    return w, h, rows


a, b, out = sys.argv[1:4]
thr = int(sys.argv[4]) if len(sys.argv) > 4 else 32
sc = int(sys.argv[5]) if len(sys.argv) > 5 else 2
w, h, A = load(a); w2, h2, B = load(b)
assert (w, h) == (w2, h2)
C = 16
cells = {}
nchg = 0
mask = [bytearray(w) for _ in range(h)]
for y in range(h):
    ra, rb, m = A[y], B[y], mask[y]
    for x in range(w):
        i = 3 * x
        if max(abs(ra[i] - rb[i]), abs(ra[i + 1] - rb[i + 1]), abs(ra[i + 2] - rb[i + 2])) > thr:
            m[x] = 1; nchg += 1
            k = (x // C, y // C); cells[k] = cells.get(k, 0) + 1
ow, oh = w // sc, h // sc
rows = []
for oy in range(oh):
    r = bytearray(3 * ow)
    for ox in range(ow):
        hit = any(mask[oy * sc + j][ox * sc + i] for j in range(sc) for i in range(sc))
        sx, sy = ox * sc, oy * sc
        px = A[sy][3 * sx: 3 * sx + 3]          # BMP is BGR
        g = (px[0] + px[1] + px[2]) // 3
        r[3 * ox: 3 * ox + 3] = bytes((255, 0, 0)) if hit else bytes((g // 2, g // 2, g // 2))
    rows.append(bytes(r))
png(out, ow, oh, rows)
print(f'{nchg} px changed ({100.0 * nchg / (w * h):.2f} %), thr {thr}')
# group changed cells into connected regions
seen = set(); regs = []
for k in cells:
    if k in seen: continue
    st = [k]; seen.add(k); tot = 0; x0 = x1 = k[0]; y0 = y1 = k[1]
    while st:
        c = st.pop(); tot += cells[c]
        x0, x1, y0, y1 = min(x0, c[0]), max(x1, c[0]), min(y0, c[1]), max(y1, c[1])
        for d in ((1, 0), (-1, 0), (0, 1), (0, -1)):
            n = (c[0] + d[0], c[1] + d[1])
            if n in cells and n not in seen: seen.add(n); st.append(n)
    regs.append((tot, x0 * C, y0 * C, (x1 + 1) * C, (y1 + 1) * C))
for t, *bb in sorted(regs, reverse=True)[:12]:
    print(f'  {t:7d} px  box {bb}')
