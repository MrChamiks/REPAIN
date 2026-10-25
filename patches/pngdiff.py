"""pngdiff.py a.png b.png -- count differing pixels (8-bit RGB/RGBA PNGs, stdlib only)."""
import struct, sys, zlib
def load(p):
    d = open(p, 'rb').read(); i = 8; idat = b''; w = h = ct = 0
    while i < len(d):
        n, t = struct.unpack('>I4s', d[i:i + 8]); c = d[i + 8:i + 8 + n]; i += 12 + n
        if t == b'IHDR': w, h, bd, ct = struct.unpack('>IIBB', c[:10])
        elif t == b'IDAT': idat += c
    bpp = {2: 3, 6: 4}[ct]; raw = zlib.decompress(idat); st = w * bpp
    out = bytearray(h * st); prev = bytearray(st)
    for y in range(h):
        f = raw[y * (st + 1)]; line = bytearray(raw[y * (st + 1) + 1:(y + 1) * (st + 1)])
        for x in range(st):
            a = line[x - bpp] if x >= bpp else 0; b = prev[x]; c = prev[x - bpp] if x >= bpp else 0
            if f == 1: line[x] = (line[x] + a) & 255
            elif f == 2: line[x] = (line[x] + b) & 255
            elif f == 3: line[x] = (line[x] + (a + b) // 2) & 255
            elif f == 4:
                pa, pb, pc = abs(b - c), abs(a - c), abs(a + b - 2 * c)
                line[x] = (line[x] + (a if pa <= pb and pa <= pc else b if pb <= pc else c)) & 255
        out[y * st:(y + 1) * st] = line; prev = line
    return w, h, bpp, out
w, h, bpp, A = load(sys.argv[1]); _, _, _, B = load(sys.argv[2])
diff = [(i // bpp) for i in range(0, len(A), bpp) if A[i:i + 3] != B[i:i + 3]]
print(f'{len(diff)} differing pixels of {w * h}')
if diff:
    xs = [p % w for p in diff]; ys = [p // w for p in diff]
    print(f'bbox x {min(xs)}..{max(xs)} y {min(ys)}..{max(ys)}')
