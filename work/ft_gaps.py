"""ft_gaps.py <trace> [min_ms=150] -- every gap between two guest flip requests (FLIP_REQ) longer than min_ms, and
what the threads did inside it: each PPU thread's blocked time per wait site (syscall / usleep / HLE import, by
guest lr), so a game-side stall (main thread running or waiting on a worker) is told apart from a render one."""
import sys, collections
path = sys.argv[1]; lim = float(sys.argv[2]) if len(sys.argv) > 2 else 150
names = {}; fl = []; waits = []; spu = []
KN = {1: 'sc', 2: 'usleep', 15: 'hle', 19: 'refwait'}
for l in open(path, encoding='utf-8', errors='replace'):
    if l[0] == '#': continue
    if l[0] == 'T':
        p = l.split(None, 2); names[int(p[1])] = p[2].strip() if len(p) > 2 else '?'; continue
    p = l.split(); k = int(p[0]); t0, t1 = float(p[4]), float(p[5])
    if k == 9: fl.append(t0)
    elif k in KN: waits.append((t0, t1, int(p[1]), k, p[2], p[3]))
    elif k == 4: spu.append((t0, t1, int(p[1])))
fl.sort(); waits.sort()
for a, b in zip(fl, fl[1:]):
    if (b - a) / 1000 < lim: continue
    L = b - a
    print(f'== gap {L/1000:.1f} ms at {a/1000:.1f} ms')
    blk = collections.Counter(); per = collections.Counter()
    for t0, t1, who, k, x, y in waits:
        if t0 >= b: break
        o = min(t1, b) - max(t0, a)
        if o > 0:
            per[who] += o; blk[(who, KN[k], x, y)] += o
    sb = collections.Counter()
    for t0, t1, who in spu:
        o = min(t1, b) - max(t0, a)
        if o > 0: sb[who] += o
    for who in sorted(set(w for w, *_ in blk) | {1}):
        print(f'   tid {who:3d} {names.get(who, "?")[:28]:28s} blocked {per[who]/L*100:5.1f}%  ' +
              '  '.join([f'{v/1000:.0f}ms {kk[1]}:{kk[2]}@{kk[3]}' for kk, v in blk.most_common() if kk[0] == who][:3]))
    print('   SPU busy: ' + ' '.join(f'{w}:{v/L*100:.0f}%' for w, v in sb.most_common(6)))
