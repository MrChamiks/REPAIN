"""find_klic.py <decrypted EBOOT.elf> <npdrm .sprx> -- find the klicensee a game passes to sceNpDrmIsAvailable
for its own free-license (type 3) NPDRM modules, the way RPCS3 picks it up at run time: scan the decrypted
executable for a 16-byte value that checks out against the module's NPD header hash
(dev_hash = AES-CMAC(klic ^ NP_OMAC_KEY_2, npd[0:0x60])). Prints the klic as hex. Needs pycryptodome."""
import sys
from Crypto.Hash import CMAC
from Crypto.Cipher import AES
NP_OMAC_KEY_2 = bytes.fromhex('6BA52976EFDA16EF3C339FB2971E256B')
NP_OMAC_KEY_3 = bytes.fromhex('9B515FEACF75064981AA604D91A54E97')

def cmac(k, m):
    c = CMAC.new(k, ciphermod=AES); c.update(m); return c.digest()

elf, sprx = open(sys.argv[1], 'rb').read(), open(sys.argv[2], 'rb').read(0x1000)
i = sprx.find(b'NPD\0')
npd = sprx[i:i + 0x80]
cid, title_hash, dev_hash = npd[0x10:0x40], npd[0x50:0x60], npd[0x60:0x70]
print('content id', cid.split(b'\0')[0].decode(), ' license', int.from_bytes(npd[8:12], 'big'))
for name in (b'LevelScript.sprx', b'EBOOT.BIN'):
    if cmac(NP_OMAC_KEY_3, cid + name) == title_hash:
        print('title hash ok for', name.decode())
head = npd[:0x60]
seen = set()
for off in range(0, len(elf) - 16, 4):
    k = elf[off:off + 16]
    if k in seen or k.count(0) > 8: continue
    seen.add(k)
    if cmac(bytes(a ^ b for a, b in zip(k, NP_OMAC_KEY_2)), head) == dev_hash:
        print('klic', k.hex().upper(), 'at file offset', hex(off)); break
else:
    print('no klic found')
