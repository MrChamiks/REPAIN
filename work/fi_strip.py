"""fi_strip.py <dir> <x> <y> <w> <h> [zoom=1] [first=0] [n=6] -- crops of the same region of consecutive PAIN_FI_SEQ presents (the .bmp files of <dir>,
display order, pNNN_kind), stacked vertically into <dir>\strip.png. Region in the BMPs' own pixels."""
import os, sys, glob, struct, zlib
def load_bmp(p):
    d = open(p, 'rb').read(); off = struct.unpack_from('<I', d, 10)[0]; w, h = struct.unpack_from('<ii', d, 18); bpp = struct.unpack_from('<H', d, 28)[0] // 8
    rb = (w * bpp + 3) & ~3; top = h < 0; h = abs(h)
    rows = [d[off + (y if top else h - 1 - y) * rb: off + (y if top else h - 1 - y) * rb + w * bpp] for y in range(h)]
    return w, h, bpp, rows
def png(path, w, h, rows):
    raw = b''.join(b'\0' + r for r in rows)
    def ck(t, b): return struct.pack('>I', len(b)) + t + b + struct.pack('>I', zlib.crc32(t + b) & 0xffffffff)
    open(path, 'wb').write(b'\x89PNG\r\n\x1a\n' + ck(b'IHDR', struct.pack('>IIBBBBB', w, h, 8, 2, 0, 0, 0)) + ck(b'IDAT', zlib.compress(raw, 6)) + ck(b'IEND', b''))
d = sys.argv[1]; x0, y0, cw, ch = (int(v) for v in sys.argv[2:6]); z = int(sys.argv[6]) if len(sys.argv) > 6 else 1
first = int(sys.argv[7]) if len(sys.argv) > 7 else 0; n = int(sys.argv[8]) if len(sys.argv) > 8 else 6
files = sorted(glob.glob(os.path.join(d, 'p*.bmp')))[first:first + n]
out = []
for f in files:
    w, h, bpp, rows = load_bmp(f)
    for y in range(y0, y0 + ch):
        r = rows[y]; px = b''
        for x in range(x0, x0 + cw):
            b, g, rr = r[x * bpp], r[x * bpp + 1], r[x * bpp + 2]; px += bytes((rr, g, b)) * z
        out.extend([px] * z)
    out.extend([b'\xff\x00\xff' * (cw * z)] * 2)
png(os.path.join(d, 'strip.png'), cw * z, len(out), out)
print(files)
