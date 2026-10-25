"""ft_who_runs.py <trace> <who> <site hex> -- during <who>'s blocked spans at <site>, the share of
time each other PPU thread is NOT blocked (in no syscall/usleep span), plus SPU/other busy spans."""
import sys, collections, bisect
path, me, site = sys.argv[1], int(sys.argv[2]), int(sys.argv[3], 16)
blk = collections.defaultdict(list); waits = []; busy = collections.defaultdict(list); names = {}
for l in open(path):
    if l.startswith('T '):
        p = l.split(None, 2); names[int(p[1])] = p[2].strip(); continue
    if l[0] == '#': continue
    p = l.split()
    if len(p) != 6: continue
    k, who, a, b, t0, t1 = int(p[0]), int(p[1]), int(p[2], 16), int(p[3], 16), float(p[4]), float(p[5])
    if k in (1, 2):
        blk[who].append((t0, t1))
        if who == me and b == site: waits.append((t0, t1))
    else:
        busy[(k, who)].append((t0, t1))
W = sum(b - a for a, b in waits)
print(f'{len(waits)} waits of {me} at {site:08X}, {W/1000:.1f} ms')
def overlap(spans, iv):
    spans.sort(); st = [s[0] for s in spans]; tot = 0
    for w0, w1 in iv:
        i = max(bisect.bisect_left(st, w0) - 1, 0)
        while i < len(spans) and spans[i][0] < w1:
            tot += max(0, min(spans[i][1], w1) - max(spans[i][0], w0)); i += 1
    return tot
for who in sorted(blk):
    if who == me: continue
    b = overlap(blk[who], waits)
    print(f'  ppu {who:3d} {names.get(who, "?")[:28]:28s} running {100 * (1 - b / W):5.1f}%')
for (k, who), s in sorted(busy.items()):
    o = overlap(s, waits)
    if o > 0.05 * W: print(f'  kind {k} who {who}: {100 * o / W:5.1f}%')
