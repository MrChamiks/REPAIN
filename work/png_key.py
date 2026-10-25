"""png_key.py <in.png> <out.png> [threshold=24] [feather=24] [protect x0,y0,x1,y1 | -] [grow R]
Makes the dark background of an RGB(A) PNG transparent: flood fill from the image border over pixels
whose brightest channel is below threshold+feather; alpha ramps from 0 (<= threshold) to 255 across the
feather band, so outlines that touch the background keep a soft edge. Pure Python (zlib only)."""
import struct, sys, zlib
from collections import deque
src, dst = sys.argv[1], sys.argv[2]
T = int(sys.argv[3]) if len(sys.argv) > 3 else 24
F = int(sys.argv[4]) if len(sys.argv) > 4 else 24
d = open(src, 'rb').read()
w, h, bd, ct = struct.unpack('>IIBB', d[16:26])
assert bd == 8 and ct in (2, 6), (bd, ct)
bpp = 3 if ct == 2 else 4
idat = b''; o = 8
while o < len(d):
    n, t = struct.unpack('>I4s', d[o:o + 8])
    if t == b'IDAT': idat += d[o + 8:o + 8 + n]
    o += 12 + n
raw = zlib.decompress(idat)
stride = w * bpp
img = bytearray(h * stride); prev = bytearray(stride)
for y in range(h):
    f = raw[y * (stride + 1)]; line = bytearray(raw[y * (stride + 1) + 1:(y + 1) * (stride + 1)])
    for i in range(stride):
        a = line[i - bpp] if i >= bpp else 0; b = prev[i]; c = prev[i - bpp] if i >= bpp else 0
        if f == 1: line[i] = (line[i] + a) & 255
        elif f == 2: line[i] = (line[i] + b) & 255
        elif f == 3: line[i] = (line[i] + ((a + b) >> 1)) & 255
        elif f == 4:
            p = a + b - c; pa, pb, pc = abs(p - a), abs(p - b), abs(p - c)
            line[i] = (line[i] + (a if pa <= pb and pa <= pc else b if pb <= pc else c)) & 255
    img[y * stride:(y + 1) * stride] = line; prev = line
mx = bytearray(w * h)
for i in range(w * h):
    p = i * bpp; mx[i] = max(img[p], img[p + 1], img[p + 2])
alpha = bytearray([255]) * (w * h)
seen = bytearray(w * h); q = deque()
for x in range(w):
    q.append(x); q.append((h - 1) * w + x)
for y in range(h):
    q.append(y * w); q.append(y * w + w - 1)
lim = T + F
# protect="x0,y0,x1,y1": a box the fill never enters (e.g. a caption on the dark background)
prot = sys.argv[5] if len(sys.argv) > 5 and sys.argv[5] != '-' else None
if prot:
    px0, py0, px1, py1 = map(int, prot.split(','))
    for y in range(max(0, py0), min(h, py1 + 1)):
        for x in range(max(0, px0), min(w, px1 + 1)): seen[y * w + x] = 1
while q:
    i = q.popleft()
    if seen[i] or mx[i] >= lim: continue
    seen[i] = 1
    alpha[i] = 0 if mx[i] <= T else int(255 * (mx[i] - T) / F)
    x, y = i % w, i // w
    if x > 0: q.append(i - 1)
    if x < w - 1: q.append(i + 1)
    if y > 0: q.append(i - w)
    if y < h - 1: q.append(i + w)
# grow=R: give back a dark rim of R pixels around the opaque art (the outline the fill ate),
# fading out over 2 more pixels. Chamfer distance (3-4) in two passes.
R = int(sys.argv[6]) if len(sys.argv) > 6 else 0
if R > 0:
    INF = 1 << 20
    dist = [0 if alpha[i] == 255 else INF for i in range(w * h)]
    for y in range(h):
        for x in range(w):
            i = y * w + x; v = dist[i]
            if v == 0: continue
            if x > 0: v = min(v, dist[i - 1] + 3)
            if y > 0:
                v = min(v, dist[i - w] + 3)
                if x > 0: v = min(v, dist[i - w - 1] + 4)
                if x < w - 1: v = min(v, dist[i - w + 1] + 4)
            dist[i] = v
    for y in range(h - 1, -1, -1):
        for x in range(w - 1, -1, -1):
            i = y * w + x; v = dist[i]
            if v == 0: continue
            if x < w - 1: v = min(v, dist[i + 1] + 3)
            if y < h - 1:
                v = min(v, dist[i + w] + 3)
                if x < w - 1: v = min(v, dist[i + w + 1] + 4)
                if x > 0: v = min(v, dist[i + w - 1] + 4)
            dist[i] = v
    for i in range(w * h):
        dd = dist[i] / 3.0
        if dd <= R: g = 255
        elif dd <= R + 2: g = int(255 * (R + 2 - dd) / 2)
        else: g = 0
        if g > alpha[i]: alpha[i] = g
out = bytearray()
for y in range(h):
    out.append(0)
    for x in range(w):
        p = (y * w + x) * bpp; out += img[p:p + 3]; out.append(alpha[y * w + x] if ct == 2 else min(alpha[y * w + x], img[p + 3]))
def ch(t, b): return struct.pack('>I', len(b)) + t + b + struct.pack('>I', zlib.crc32(t + b) & 0xffffffff)
open(dst, 'wb').write(b'\x89PNG\r\n\x1a\n' + ch(b'IHDR', struct.pack('>IIBBBBB', w, h, 8, 6, 0, 0, 0)) +
                      ch(b'IDAT', zlib.compress(bytes(out), 6)) + ch(b'IEND', b''))
print(f'{w}x{h}: {sum(1 for a in alpha if a == 0)} transparent, {sum(1 for a in alpha if 0 < a < 255)} feathered')
