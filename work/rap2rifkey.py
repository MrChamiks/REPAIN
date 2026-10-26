"""rap2rifkey.py <file.rap> <out.rifkey> -- turn your own PSN licence (.rap, 16 bytes) into the RIF key the
runtime's EDAT reader takes as a <edat>.rifkey sidecar (libs/filesystem/edat.c keeps this conversion out of the
runtime on purpose). Same transform RPCS3 applies to .rap files. Needs pycryptodome (the project's .venv)."""
import sys
from Crypto.Cipher import AES
RAP_KEY  = bytes([0x86,0x9F,0x77,0x45,0xC1,0x3F,0xD8,0x90,0xCC,0xF2,0x91,0x88,0xE3,0xCC,0x3E,0xDF])
RAP_PBOX = [0x0C,0x03,0x06,0x04,0x01,0x0B,0x0F,0x08,0x02,0x07,0x00,0x05,0x0A,0x0E,0x0D,0x09]
RAP_E1   = [0xA9,0x3E,0x1F,0xD6,0x7C,0x55,0xA3,0x29,0xB7,0x5F,0xDD,0xA6,0x2A,0x95,0xC7,0xA5]
RAP_E2   = [0x67,0xD4,0x5D,0xA3,0x29,0x6D,0x00,0x6A,0x4E,0x7C,0x53,0x7B,0xF5,0x53,0x8C,0x74]
rap = open(sys.argv[1], 'rb').read()[:16]
k = bytearray(AES.new(RAP_KEY, AES.MODE_CBC, iv=bytes(16)).decrypt(rap))
for _ in range(5):
    for i in range(16):
        p = RAP_PBOX[i]; k[p] ^= RAP_E1[p]
    for i in range(15, 0, -1):
        p, pp = RAP_PBOX[i], RAP_PBOX[i - 1]; k[p] ^= k[pp]
    o = 0
    for i in range(16):
        p = RAP_PBOX[i]; kc = (k[p] - o) & 0xFF; ec2 = RAP_E2[p]
        if o != 1 or kc != 0xFF:
            o = 1 if kc < ec2 else 0; k[p] = (kc - ec2) & 0xFF
        else:   # borrow pending on 0xFF: RPCS3 still subtracts (its "else if (kc == 0xFF)" branch)
            k[p] = (kc - ec2) & 0xFF
open(sys.argv[2], 'wb').write(bytes(k))
print('rif key written:', sys.argv[2])
