import struct, zlib, sys, os, numpy as np
import segs
def png(path, rgba):
    h, w = rgba.shape[:2]
    raw = b''.join(b'\x00' + rgba[y].tobytes() for y in range(h))
    def ch(t, d): c = struct.pack('>I', len(d)) + t + d; return c + struct.pack('>I', zlib.crc32(t + d) & 0xffffffff)
    open(path, 'wb').write(b'\x89PNG\r\n\x1a\n' + ch(b'IHDR', struct.pack('>IIBBBBB', w, h, 8, 6, 0, 0, 0)) + ch(b'IDAT', zlib.compress(raw, 6)) + ch(b'IEND', b''))
def c565(c):
    r = ((c >> 11) & 31) * 255 // 31; g = ((c >> 5) & 63) * 255 // 63; b = (c & 31) * 255 // 31
    return np.stack([r, g, b], -1).astype(np.int32)
def dxt(data, w, h, kind):
    bw, bh = max(1, (w + 3) // 4), max(1, (h + 3) // 4)
    bs = 8 if kind == 1 else 16
    a = np.frombuffer(data[:bw * bh * bs], np.uint8).reshape(bh * bw, bs)
    cb = a[:, bs - 8:]
    c0 = cb[:, 0].astype(np.int32) | (cb[:, 1].astype(np.int32) << 8)
    c1 = cb[:, 2].astype(np.int32) | (cb[:, 3].astype(np.int32) << 8)
    p0, p1 = c565(c0), c565(c1)
    four = (c0 > c1) | (kind != 1)
    p2 = np.where(four[:, None], (2 * p0 + p1) // 3, (p0 + p1) // 2)
    p3 = np.where(four[:, None], (p0 + 2 * p1) // 3, 0)
    pal = np.stack([p0, p1, p2, p3], 1)
    idx = cb[:, 4:8].astype(np.uint32)
    bits = idx[:, 0] | (idx[:, 1] << 8) | (idx[:, 2] << 16) | (idx[:, 3] << 24)
    sel = np.stack([(bits >> (2 * i)) & 3 for i in range(16)], 1)
    rgb = np.take_along_axis(pal, sel[:, :, None].astype(np.int64).repeat(3, 2), 1)
    if kind == 1:
        alpha = np.where((~four[:, None]) & (sel == 3), 0, 255)
    elif kind == 3:
        ab = a[:, :8]; nib = np.stack([(ab[:, i // 2] >> (4 * (i % 2))) & 15 for i in range(16)], 1)
        alpha = nib * 17
    else:
        a0 = a[:, 0].astype(np.int32); a1 = a[:, 1].astype(np.int32)
        ap = [a0, a1]
        for i in range(1, 7): ap.append(np.where(a0 > a1, ((7 - i) * a0 + i * a1) // 7, ((5 - i) * a0 + i * a1) // 5 if i < 5 else 0))
        ap[6] = np.where(a0 > a1, ap[6], 0); ap[7] = np.where(a0 > a1, ap[7], 255) if len(ap) > 7 else None
        apal = np.stack([a0, a1] + [np.where(a0 > a1, ((7 - i) * a0 + i * a1) // 7,
                 np.where(i < 5, ((5 - i) * a0 + i * a1) // 5, 0 if i == 5 else 255)) for i in range(1, 7)], 1)
        ab = a[:, 2:8].astype(np.uint64)
        bits = np.zeros(len(a), np.uint64)
        for i in range(6): bits |= ab[:, i] << np.uint64(8 * i)
        asel = np.stack([(bits >> np.uint64(3 * i)) & np.uint64(7) for i in range(16)], 1).astype(np.int64)
        alpha = np.take_along_axis(apal, asel, 1)
    px = np.concatenate([rgb, alpha[:, :, None]], 2).astype(np.uint8).reshape(bh, bw, 4, 4, 4)
    img = px.transpose(0, 2, 1, 3, 4).reshape(bh * 4, bw * 4, 4)
    return img[:h, :w]
def morton(x, y, w, h):
    o = 0; sh = 0; xb = yb = 0
    mw, mh = w, h
    while mw > 1 or mh > 1:
        if mw > 1: o |= ((x >> xb) & 1) << sh; sh += 1; xb += 1; mw >>= 1
        if mh > 1: o |= ((y >> yb) & 1) << sh; sh += 1; yb += 1; mh >>= 1
    return o
def argb(data, w, h, pitch, swz):
    if swz:
        out = np.zeros((h, w, 4), np.uint8); a = np.frombuffer(data[:w * h * 4], np.uint8).reshape(-1, 4)
        for y in range(h):
            for x in range(w): out[y, x] = a[morton(x, y, w, h)]
        px = out
    else:
        px = np.frombuffer(data[:pitch * h], np.uint8).reshape(h, pitch)[:, :w * 4].reshape(h, w, 4)
    return px[:, :, [1, 2, 3, 0]].copy()   # A R G B -> R G B A
def textures(d):
    n = struct.unpack('>I', d[0x2C:0x30])[0]; es = struct.unpack('>I', d[0x14:0x18])[0]
    res = []
    for i in range(n):
        e = 0x30 + i * es
        off = struct.unpack('>I', d[e:e + 4])[0]; mip, fmt = d[e + 5], d[e + 6]
        w, h = struct.unpack('>HH', d[e + 0x18:e + 0x1C]); pitch = struct.unpack('>I', d[e + 0x20:e + 0x24])[0] & 0xFFFFF
        res.append((i, off, fmt, w, h, pitch, mip, e))
    return res
def decode(d, t):
    i, off, fmt, w, h, pitch, mip, e = t
    base = fmt & 0x9F
    if base == 0x86: return dxt(d[off:], w, h, 1)
    if base == 0x87: return dxt(d[off:], w, h, 3)
    if base == 0x88: return dxt(d[off:], w, h, 5)
    if base == 0x85: return argb(d[off:], w, h, pitch or w * 4, not (fmt & 0x20))
    return None
if __name__ == '__main__':
    src, outdir = sys.argv[1], sys.argv[2]; os.makedirs(outdir, exist_ok=True)
    d = segs.unsegs(open(src, 'rb').read()); nm = os.path.splitext(os.path.basename(src))[0]
    for t in textures(d):
        img = decode(d, t)
        if img is None: print('skip', nm, t[0], hex(t[2])); continue
        png(os.path.join(outdir, '%s_%02d_%dx%d_%02X.png' % (nm, t[0], t[3], t[4], t[2])), img)
