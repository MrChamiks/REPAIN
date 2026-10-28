"""fi_dump.py <dir> [scale] -- PAIN_FI_DUMP raw frames -> PNGs.

For every dump dNN: dNN_mid.png (the synthesised midpoint), dNN_truth.png (the real
N-1 it should match), dNN_err.png (|mid - truth| x4, red where the interpolation is
wrong) and dNN_errrep.png (|cur - truth| x4: what showing N instead would cost),
downscaled by `scale` (default 2). Prints the mean errors per dump. No PIL needed.
"""
import os, struct, sys, zlib

def load(path):
    with open(path, 'rb') as f:
        w, h, pitch = struct.unpack('<3I', f.read(12))
        data = f.read()
    return w, h, pitch, data

def png(path, w, h, rows):
    raw = b''.join(b'\x00' + r for r in rows)
    def chunk(t, d):
        c = struct.pack('>I', len(d)) + t + d
        return c + struct.pack('>I', zlib.crc32(t + d) & 0xFFFFFFFF)
    with open(path, 'wb') as f:
        f.write(b'\x89PNG\r\n\x1a\n' + chunk(b'IHDR', struct.pack('>IIBBBBB', w, h, 8, 2, 0, 0, 0))
                + chunk(b'IDAT', zlib.compress(raw, 6)) + chunk(b'IEND', b''))

def rgb_rows(w, h, pitch, data, sc):
    out = []
    for y in range(0, h - h % sc, sc):
        r = data[y * pitch: y * pitch + w * 4]
        row = bytearray()
        for x in range(0, w - w % sc, sc):
            row += r[x * 4: x * 4 + 3]
        out.append(bytes(row))
    return out

def err_rows(w, h, pitch, a, b, sc):
    out = []; tot = 0; n = 0
    for y in range(0, h - h % sc, sc):
        ra = a[y * pitch: y * pitch + w * 4]; rb = b[y * pitch: y * pitch + w * 4]
        row = bytearray()
        for x in range(0, w - w % sc, sc):
            i = x * 4
            e = abs(ra[i] - rb[i]) + abs(ra[i + 1] - rb[i + 1]) + abs(ra[i + 2] - rb[i + 2])
            tot += e; n += 1
            v = min(255, e * 4 // 3)
            row += bytes((v, v // 4, v // 4))
        out.append(bytes(row))
    return out, tot / max(n, 1) / 3

def main():
    d = sys.argv[1]; sc = int(sys.argv[2]) if len(sys.argv) > 2 else 2
    ids = sorted({f.split('_')[0] for f in os.listdir(d) if f.endswith('.raw')})
    for i in ids:
        fr = {k: load(os.path.join(d, f'{i}_{k}.raw')) for k in ('mid', 'truth', 'prev', 'cur')}
        w, h, pitch, _ = fr['mid']
        ow, oh = (w - w % sc) // sc, (h - h % sc) // sc
        png(os.path.join(d, f'{i}_mid.png'), ow, oh, rgb_rows(w, h, pitch, fr['mid'][3], sc))
        png(os.path.join(d, f'{i}_truth.png'), ow, oh, rgb_rows(w, h, pitch, fr['truth'][3], sc))
        rows, em = err_rows(w, h, pitch, fr['mid'][3], fr['truth'][3], sc)
        png(os.path.join(d, f'{i}_err.png'), ow, oh, rows)
        rows, er = err_rows(w, h, pitch, fr['cur'][3], fr['truth'][3], sc)
        png(os.path.join(d, f'{i}_errrep.png'), ow, oh, rows)
        print(f'{i}: interp err {em:.2f} /255, repeat {er:.2f}')

if __name__ == "__main__":
    main()
