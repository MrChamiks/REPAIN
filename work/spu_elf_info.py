"""Print program headers and sections of an SPU ELF embedded in the EBOOT.
usage: python -I spu_elf_info.py <EBOOT.ELF> <file_offset_hex>"""
import struct, sys

d = open(sys.argv[1], "rb").read()
base = int(sys.argv[2], 16)
e = d[base:]
assert e[:4] == b"\x7fELF", "no ELF at offset"
entry, phoff, shoff = struct.unpack(">III", e[0x18:0x24])
phentsz, phnum, shentsz, shnum, shstrndx = struct.unpack(">HHHHH", e[0x2A:0x34])
print(f"entry=0x{entry:X} phnum={phnum} shnum={shnum}")
for i in range(phnum):
    t, off, va, pa, fsz, msz, fl, al = struct.unpack(">IIIIIIII", e[phoff + i * phentsz: phoff + i * phentsz + 32])
    print(f"  ph{i}: type=0x{t:X} off=0x{off:X} va=0x{va:05X} filesz=0x{fsz:X} memsz=0x{msz:X} flags={fl}")
if shnum and shoff:
    secs = [struct.unpack(">IIIIIIIIII", e[shoff + i * shentsz: shoff + i * shentsz + 40]) for i in range(shnum)]
    st = secs[shstrndx]; strtab = e[st[4]:st[4] + st[5]]
    for s in secs:
        name = strtab[s[0]:strtab.index(b"\0", s[0])].decode(errors="replace")
        if s[5]:
            print(f"  {name:28s} addr=0x{s[3]:05X} size=0x{s[5]:X} flags=0x{s[2]:X}")
