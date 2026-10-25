"""pngdiffshow.py a.png b.png out.ppm [x0 y0 x1 y1] -- side-by-side crop of a | b | diff mask (white
where they differ), 2x upscaled, as a PPM (viewable/convertible), plus a few differing pixel values."""
import sys
sys.path.insert(0, __import__('os').path.dirname(__file__))
from pngdiff import load
w, h, bpp, A = load(sys.argv[1]); _, _, _, B = load(sys.argv[2])
x0, y0, x1, y1 = (int(v) for v in sys.argv[4:8]) if len(sys.argv) > 7 else (0, 0, w, h)
cw, ch = x1 - x0, y1 - y0
S = 2
out = bytearray(3 * cw * S * 3 * ch * S)
ow = 3 * cw * S
samples = []
for y in range(ch):
    for x in range(cw):
        i = ((y0 + y) * w + (x0 + x)) * bpp
        a = A[i:i + 3]; b = B[i:i + 3]
        d = bytes([255, 255, 255]) if a != b else bytes([0, 0, 0])
        if a != b and len(samples) < 12: samples.append((x0 + x, y0 + y, tuple(a), tuple(b)))
        for k, px in enumerate((a, b, d)):
            for sy in range(S):
                for sx in range(S):
                    o = ((y * S + sy) * ow + (k * cw + x) * S + sx) * 3
                    out[o:o + 3] = px
open(sys.argv[3], 'wb').write(b'P6 %d %d 255\n' % (ow, ch * S) + bytes(out))
for s in samples: print(s)
