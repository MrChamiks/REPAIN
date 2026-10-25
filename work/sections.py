import struct,sys
d=open(sys.argv[1],'rb').read()
shoff,=struct.unpack('>Q',d[0x28:0x30]); shentsize,shnum,shstrndx=struct.unpack('>HHH',d[0x3A:0x40])
secs=[struct.unpack('>IIQQQQIIQQ',d[shoff+i*shentsize:shoff+(i+1)*shentsize]) for i in range(shnum)]
st=secs[shstrndx]; strtab=d[st[4]:st[4]+st[5]]
for s in secs:
    n=strtab[s[0]:strtab.index(b'\0',s[0])].decode()
    if s[2]&4: print(f"{n:20s} exec addr={s[3]:#x} end={s[3]+s[5]:#x}")
