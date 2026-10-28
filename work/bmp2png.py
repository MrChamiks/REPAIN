"""bmp2png.py <in.bmp> <out.png> [scale] [x y w h] -- 24/32-bit BMP (RSX_CAP dumps) to PNG, downscaled by
`scale` (default 2), optionally cropped first (crop in source pixels). No PIL needed."""
import struct, sys, os
sys.path.insert(0, os.path.dirname(__file__))
from fi_dump import png  # noqa: E402

d = open(sys.argv[1], 'rb').read()
off, = struct.unpack_from('<I', d, 10)
w, h = struct.unpack_from('<ii', d, 18)
bpp, = struct.unpack_from('<H', d, 28)
bp = bpp // 8
pitch = (w * bp + 3) & ~3
flip = h > 0; h = abs(h)
sc = int(sys.argv[3]) if len(sys.argv) > 3 else 2
x0, y0, cw, ch = (int(v) for v in sys.argv[4:8]) if len(sys.argv) > 7 else (0, 0, w, h)
rows = []
for y in range(y0, min(y0 + ch, h), sc):
    sy = h - 1 - y if flip else y
    r = d[off + sy * pitch: off + sy * pitch + w * bp]
    row = bytearray()
    for x in range(x0, min(x0 + cw, w), sc):
        b, g, rr = r[x * bp], r[x * bp + 1], r[x * bp + 2]
        row += bytes((rr, g, b))
    rows.append(bytes(row))
png(sys.argv[2], len(rows[0]) // 3, len(rows), rows)
