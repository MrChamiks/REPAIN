"""fi_pairdiff.py <dir> <i> <x> <y> <w> <h> [zoom=2] -- PAIN_FI_SEQ present <i> (a mid) | present i+1 (the next real) | |diff| x4
of a region, into <dir>/pairdiff_<i>.png (BMP pixel coordinates)."""
import os, sys, glob, struct, zlib
def load_bmp(p):
    d = open(p, 'rb').read(); off = struct.unpack_from('<I', d, 10)[0]; w, h = struct.unpack_from('<ii', d, 18); bpp = struct.unpack_from('<H', d, 28)[0] // 8
    rb = (w * bpp + 3) & ~3
    return w, h, bpp, [d[off + (h - 1 - y) * rb: off + (h - 1 - y) * rb + w * bpp] for y in range(h)]
def png(path, w, h, rows):
    raw = b''.join(b'\0' + r for r in rows)
    def ck(t, b): return struct.pack('>I', len(b)) + t + b + struct.pack('>I', zlib.crc32(t + b) & 0xffffffff)
    open(path, 'wb').write(b'\x89PNG\r\n\x1a\n' + ck(b'IHDR', struct.pack('>IIBBBBB', w, h, 8, 2, 0, 0, 0)) + ck(b'IDAT', zlib.compress(raw, 6)) + ck(b'IEND', b''))
d = sys.argv[1]; i = int(sys.argv[2]); x0, y0, cw, ch = (int(v) for v in sys.argv[3:7]); z = int(sys.argv[7]) if len(sys.argv) > 7 else 2
fs = sorted(glob.glob(os.path.join(d, 'p*.bmp')))
_, _, bA, A = load_bmp(fs[i]); _, _, bB, B = load_bmp(fs[i + 1])
out = []; tot = 0
for y in range(y0, y0 + ch):
    pa = pb = pd = b''
    for x in range(x0, x0 + cw):
        a = (A[y][x * bA + 2], A[y][x * bA + 1], A[y][x * bA]); b = (B[y][x * bB + 2], B[y][x * bB + 1], B[y][x * bB])
        e = min(255, 4 * max(abs(a[k] - b[k]) for k in range(3))); tot += e > 0
        pa += bytes(a) * z; pb += bytes(b) * z; pd += bytes((e, e, e)) * z
    out.extend([pa + b'\xff\x00\xff' * 2 + pb + b'\xff\x00\xff' * 2 + pd] * z)
png(os.path.join(d, 'pairdiff_%d.png' % i), (cw * z) * 3 + 4, len(out), out)
print(fs[i], fs[i + 1], 'differing px in region:', tot)
