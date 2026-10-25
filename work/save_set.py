"""save_set.py <SYS-DATA> [KEY=value ...] -- list or set entries of PAIN's save (SYS-DATA).
The file is a flat table of 20-byte entries: a NUL-padded 16-byte key, then a big-endian float32.
Without KEY=value, prints the entries. A new key is appended after the last entry. Back the file up first."""
import struct, sys
path = sys.argv[1]
d = bytearray(open(path, 'rb').read())
ent = []
for o in range(0, len(d) - 20, 20):
    k = bytes(d[o:o + 16]).split(b'\0')[0]
    if not k: break
    ent.append((o, k.decode('ascii', 'replace'), struct.unpack('>f', d[o + 16:o + 20])[0]))
if len(sys.argv) == 2:
    for o, k, v in ent: print(f'{o:#06x} {k:16s} {v:g}')
    sys.exit(0)
for kv in sys.argv[2:]:
    k, v = kv.split('='); v = float(v)
    hit = [o for o, kk, _ in ent if kk == k]
    o = hit[0] if hit else (ent[-1][0] + 20 if ent else 0)
    d[o:o + 16] = k.encode('ascii').ljust(16, b'\0')[:16]
    d[o + 16:o + 20] = struct.pack('>f', v)
    if not hit: ent.append((o, k, v))
    print(f'{k} = {v:g} at {o:#06x}')
open(path, 'wb').write(d)
