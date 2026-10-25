"""ft_chain.py <trace> [tid=1] [top=6] -- who wakes whom, from the PS3_FT_SIGNAL instants (kind 16).
1) per PPU thread: blocked time per frame by kind (syscall / usleep / HLE import), top call sites;
2) for <tid>'s top wait sites: the signal that ended each wait (the last signal inside the wait,
   up to 50 us before its end), grouped by sender, with the median signal->wake latency;
3) for each SPU sender: what that SPU row was running just before the signal."""
import sys, collections, statistics, bisect
path = sys.argv[1]; me = int(sys.argv[2]) if len(sys.argv) > 2 else 1
top = int(sys.argv[3]) if len(sys.argv) > 3 else 6
names = {}; blk = collections.defaultdict(list); sig = []; busy = collections.defaultdict(list); flips = []
for l in open(path):
    if l.startswith('T '):
        p = l.split(None, 2); names[int(p[1])] = p[2].strip(); continue
    if l[0] == '#': continue
    p = l.split()
    if len(p) != 6: continue
    k, who, a, b, t0, t1 = int(p[0]), int(p[1]), int(p[2], 16), int(p[3], 16), float(p[4]), float(p[5])
    if k in (1, 2, 15): blk[who].append((k, a, b, t0, t1))
    elif k == 16: sig.append((t0, who, a, b))
    elif k == 9: flips.append(t0)
    elif k == 4: busy[who].append((t0, t1, a, b))
flips.sort(); sig.sort(); st = [s[0] for s in sig]
nf = max(len(flips) - 1, 1)
print(f'{nf} frames, median {statistics.median([flips[i+1]-flips[i] for i in range(nf)])/1000:.1f} ms' if len(flips) > 1 else 'no frames')
kn = {1: 'sc', 2: 'us', 15: 'hle'}
for who in sorted(blk):
    c = collections.Counter(); tot = 0
    for k, a, b, t0, t1 in blk[who]:
        d = (t1 - t0) / 1000; tot += d; c[f'{kn[k]}{a:x}@{b:08X}'] += d
    if tot / nf < 0.5: continue
    print(f'ppu {who:3d} {names.get(who, "?")[:24]:24s} blocked {tot/nf:6.1f} ms/frame: ' +
          ', '.join(f'{key} {v/nf:.1f}' for key, v in c.most_common(4)))
def who_name(w):
    return f'spu{w & 0xFFFF}' if w >= 0x10000 else f'ppu{w}:{names.get(w, "?")[:16]}'
c = collections.Counter()
for k, a, b, t0, t1 in blk[me]: c[(k, a, b)] += t1 - t0
print(f'\n--- waits of ppu {me}: ending signal ---')
for (k, a, b), tot in c.most_common(top):
    waits = [(t0, t1) for kk, aa, bb, t0, t1 in blk[me] if (kk, aa, bb) == (k, a, b)]
    by = collections.defaultdict(list); none = 0
    for t0, t1 in waits:
        i = bisect.bisect_right(st, t1) - 1
        while i >= 0 and sig[i][1] == me: i -= 1
        if i >= 0 and sig[i][0] >= t0 - 50:
            _, w, sa, sb = sig[i]; by[(w, sa, sb)].append(t1 - sig[i][0])
        else: none += 1
    print(f'{kn[k]}{a:x}@{b:08X}: {len(waits)} waits, {tot/nf/1000:.1f} ms/frame, no signal: {none}')
    for key, lat in sorted(by.items(), key=lambda x: -len(x[1]))[:4]:
        w, sa, sb = key
        print(f'   {len(lat):5d}x {who_name(w):26s} a={sa:x} b={sb:08X}  wake latency median {statistics.median(lat):.0f} us')
print('\n--- signal senders (all) ---')
cs = collections.Counter((w, a, b) for _, w, a, b in sig)
for (w, a, b), n in cs.most_common(15):
    print(f'  {n/nf:7.1f}/frame {who_name(w):26s} a={a:x} b={b:08X}')
