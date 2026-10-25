"""Find WWS SPU job modules (0xC0DEC0DE header) in a file and extract them.

Header (from tools/extract_jobmods.py): `4 ila | entryOffset | imageSize | 0 | 0 | 0xC0DEC0DE`
-- the magic sits at +0x1C if the 4 ila words are 16 bytes (+0x10 entry, +0x14 size).
Writes <out>/jobmod_<sha1[:12]>_e<entry>.bin, the naming lift_jobmods.py expects.
usage: python -I find_jobmods.py <file> <out_dir>"""
import hashlib, os, struct, sys

path, out = sys.argv[1], sys.argv[2]
d = open(path, "rb").read()
os.makedirs(out, exist_ok=True)
MAGIC = b"\xC0\xDE\xC0\xDE"
seen = set()
pos = d.find(MAGIC)
while pos >= 0:
    # 4x ila | entry | size | x | y | C0DEC0DE (magic at +0x20) -- the toolkit's format.
    for hdr_off, n_ila in ((0x20, 4),):
        start = pos - hdr_off
        if start < 0 or start % 4:
            continue
        entry, size = struct.unpack(">II", d[start + 4 * n_ila: start + 4 * n_ila + 8])
        ila_ok = all((struct.unpack(">I", d[start + 4 * k: start + 4 * k + 4])[0] >> 25) == 0x21 for k in range(n_ila))
        if ila_ok and 0x30 <= size <= 0x40000 and entry < size and start + size <= len(d):
            blob = d[start:start + size]
            sha = hashlib.sha1(blob).hexdigest()[:12]
            if sha not in seen:
                seen.add(sha)
                name = f"jobmod_{sha}_e{entry:x}.bin"
                open(os.path.join(out, name), "wb").write(blob)
                print(f"0x{start:08X} size=0x{size:X} entry=0x{entry:X} -> {name}")
            break
    pos = d.find(MAGIC, pos + 1)
print(f"{len(seen)} module(s)", file=sys.stderr)

