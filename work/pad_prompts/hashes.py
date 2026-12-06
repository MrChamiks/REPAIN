import sys, os, struct
import segs, pix
def fnv(b):
    h = 2166136261
    for x in b: h = ((h ^ x) * 16777619) & 0xffffffff
    return h
def nbytes(fmt, w, h):
    b = fmt & 0x9F
    if b in (0x86,): return ((w + 3) // 4) * ((h + 3) // 4) * 8
    if b in (0x87, 0x88): return ((w + 3) // 4) * ((h + 3) // 4) * 16
    if b == 0x85: return w * h * 4
    if b == 0x81: return w * h
    return None
def tex_hashes(path):
    d = segs.unsegs(open(path, 'rb').read())
    for t in pix.textures(d):
        i, off, fmt, w, h, pitch, mip, e = t
        n = nbytes(fmt, w, h)
        if n: yield i, fmt, w, h, '%08X' % fnv(d[off:off + n])
if __name__ == '__main__':
    for i, fmt, w, h, hh in tex_hashes(sys.argv[1]):
        if len(sys.argv) < 3 or str(i) in sys.argv[2].split(','): print(i, hex(fmt), w, h, hh)
