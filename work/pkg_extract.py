"""pkg_extract.py <file.pkg> <out dir> -- list and extract a retail PS3 .pkg (PSN content).
Data region = AES-128-CTR with the public PS3 package key, counter = pkg_data_riv (header +0x70).
Item table at the start of the data: name_off u32, name_size u32, data_off u64, data_size u64, flags u32, pad u32
(offsets relative to the data region). Needs pycryptodome (the project's .venv has it)."""
import os, struct, sys
from Crypto.Cipher import AES
from Crypto.Util import Counter
PS3_PKG_KEY = bytes.fromhex('2E7B71D7C9C9A14EA3221F188828B8F8')
src, out = sys.argv[1], sys.argv[2]
d = open(src, 'rb').read()
assert d[:4] == b'\x7fPKG', 'not a pkg'
rev, typ = struct.unpack('>HH', d[4:8])
item_count = struct.unpack('>I', d[0x14:0x18])[0]
data_off, data_size = struct.unpack('>QQ', d[0x20:0x30])
cid = d[0x30:0x60].split(b'\0')[0].decode()
riv = int.from_bytes(d[0x70:0x80], 'big')
print(f'content id {cid}, revision {rev:#x}, type {typ}, {item_count} items, data {data_size:#x} @ {data_off:#x}')
assert rev & 0x8000, 'debug package (not handled)'
aes = AES.new(PS3_PKG_KEY, AES.MODE_CTR, counter=Counter.new(128, initial_value=riv))
data = aes.decrypt(d[data_off:data_off + data_size])
os.makedirs(out, exist_ok=True)
for i in range(item_count):
    no, ns, do, ds, fl, _ = struct.unpack('>IIQQII', data[i * 32:(i + 1) * 32])
    name = data[no:no + ns].decode('utf-8', 'replace')
    kind = fl & 0xFF
    print(f'  {name:60s} {ds:10d} bytes flags {fl:#010x}')
    path = os.path.join(out, name.replace('/', os.sep))
    if kind == 4 or ds == 0 and name.endswith('/'):          # directory
        os.makedirs(path, exist_ok=True); continue
    os.makedirs(os.path.dirname(path) or out, exist_ok=True)
    open(path, 'wb').write(data[do:do + ds])
