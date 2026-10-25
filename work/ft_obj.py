"""ft_obj.py <trace> [tid=1] [site hex] -- object ids (PS3_FT_OBJ, kind 17) of <tid>'s waits at
<site>, and every thread that signals those objects: count per frame, call site, and where in the
frame (offset from FLIP_REQ) the posts land vs where the waits end."""
import sys, collections, statistics
path = sys.argv[1]; me = int(sys.argv[2]) if len(sys.argv) > 2 else 1
site = int(sys.argv[3], 16) if len(sys.argv) > 3 else None
names = {}; spans = []; obj = []; sig = []; flips = []
for l in open(path):
    if l.startswith('T '):
        p = l.split(None, 2); names[int(p[1])] = p[2].strip(); continue
    if l[0] == '#': continue
    p = l.split()
    k, who, a, b, t0, t1 = int(p[0]), int(p[1]), int(p[2], 16), int(p[3], 16), float(p[4]), float(p[5])
    if k == 1 and who == me: spans.append((t1, a, b, t0))
    elif k == 17: obj.append((t0, who, a, b))
    elif k == 16 and who < 0x10000: sig.append((t0, who, a, b))
    elif k == 9: flips.append(t0)
flips.sort(); nf = max(len(flips) - 1, 1)
def foff(t):
    import bisect
    i = bisect.bisect_right(flips, t) - 1
    return (t - flips[i]) / 1000 if i >= 0 else -1
ends = {(round(t0, 3), who, a): b for t0, who, a, b in obj}
ids = collections.Counter(); waits = collections.defaultdict(list)
for t1, a, b, t0 in spans:
    if site is not None and b != site: continue
    i = ends.get((round(t1, 3), me, a))
    if i is None: continue
    ids[(a, i)] += t1 - t0; waits[(a, i)].append((t0, t1))
lr = {(round(t, 3), w, a): b for t, w, a, b in sig}
for (num, oid), tot in ids.most_common(4):
    w = waits[(num, oid)]
    print(f'sc{num} object {oid:08X}: {len(w)} waits, {tot/nf/1000:.1f} ms/frame, '
          f'wait ends at frame offset median {statistics.median(foff(t1) for _, t1 in w):.1f} ms')
    by = collections.defaultdict(list)
    for t, who, a, b in obj:
        if b == oid and who != me and t0 == t0:
            pass
    for t, who, a, b in obj:
        if b == oid and a != num:
            by[(who, a, lr.get((round(t, 3), who, a), 0))].append(t)
    for (who, a, l), ts in sorted(by.items(), key=lambda x: -len(x[1])):
        print(f'   {len(ts)/nf:6.2f}/frame by ppu{who} {names.get(who, "?")[:22]:22s} sc{a} lr={l:08X}, '
              f'frame offset median {statistics.median(foff(t) for t in ts):.1f} ms')
