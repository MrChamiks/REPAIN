"""fi_crop.py <dir> <dNN> <x> <y> <w> <h> [zoom] -- full-resolution crops of a PAIN_FI_DUMP dump:
<dNN>_crop.png = mid | truth | |mid - truth| x4 side by side, each pixel repeated `zoom` times."""
import os, sys
sys.path.insert(0, os.path.dirname(__file__))
from fi_dump import load, png  # noqa: E402

d, i = sys.argv[1], sys.argv[2]
x0, y0, cw, ch = (int(v) for v in sys.argv[3:7]); z = int(sys.argv[7]) if len(sys.argv) > 7 else 2
A, B = (sys.argv[8].split(',') if len(sys.argv) > 8 else ('mid', 'truth'))
m = load(os.path.join(d, f'{i}_{A}.raw')); t = load(os.path.join(d, f'{i}_{B}.raw'))
w, h, pitch = m[0], m[1], m[2]
rows = []
for y in range(y0, min(y0 + ch, h)):
    a = m[3][y * pitch:]; b = t[3][y * pitch:]
    row = bytearray()
    for src in (a, b, None):
        for x in range(x0, min(x0 + cw, w)):
            k = x * 4
            if src is None:
                e = min(255, (abs(a[k] - b[k]) + abs(a[k + 1] - b[k + 1]) + abs(a[k + 2] - b[k + 2])) * 4 // 3)
                px = bytes((e, e // 4, e // 4))
            else:
                px = bytes(src[k:k + 3])
            row += px * z
        row += b'\xff\xff\xff' * 4
    for _ in range(z): rows.append(bytes(row))
png(os.path.join(d, f'{i}_crop.png'), len(rows[0]) // 3, len(rows), rows)
