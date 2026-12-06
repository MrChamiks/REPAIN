import struct, zlib, sys
def unsegs(d):
    if d[:4] != b'segs': return d
    total = struct.unpack('>I', d[0x14:0x18])[0]
    out = bytearray(); p = 0x20
    while p < len(d) and len(out) < total:
        if d[p:p+4] != b'segs':
            q = d.find(b'segs', p)
            if q < 0: break
            p = q
        _, n, full, zs = struct.unpack('>HHII', d[p+4:p+16])
        for i in range(n):
            cz, sz, off = struct.unpack('>HHI', d[p+16+8*i:p+24+8*i])
            sz = sz or 0x10000; cz = cz or 0x10000
            o = p + off - 1
            if cz == sz: out += d[o:o+cz]
            else: out += zlib.decompressobj(-15).decompress(d[o:o+cz])
        p += zs
    return bytes(out)
if __name__ == '__main__':
    d = open(sys.argv[1], 'rb').read(); o = unsegs(d)
    print(len(d), '->', len(o), hex(len(o)), o[:16].hex())
