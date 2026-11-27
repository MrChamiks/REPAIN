"""pngdiff_excl.py a.png b.png -- differing pixels outside the FPS counter box (x<170, y<52 at 720p), by 64 px cell."""
import sys, collections, types
src = open(__import__('os').path.join(__import__('os').path.dirname(__file__), 'pngdiff.py')).read()
m = types.ModuleType('pd'); exec(src.split('w, h, bpp, A = load')[0], m.__dict__)
w, h, bpp, A = m.load(sys.argv[1]); _, _, _, B = m.load(sys.argv[2])
c = collections.Counter(); n = 0
for y in range(h):
    for x in range(w):
        i = (y * w + x) * bpp
        if A[i:i+3] != B[i:i+3]:
            if x < 170 and y < 52: continue
            n += 1; c[(x // 64 * 64, y // 64 * 64)] += 1
print(n, 'differing pixels outside the FPS box'); print(c.most_common(12))
hist = collections.Counter(); mx = 0
for y in range(h):
    for x in range(w):
        if x < 170 and y < 52: continue
        i = (y * w + x) * bpp
        d = max(abs(A[i+k] - B[i+k]) for k in range(3))
        if d: hist[min(d, 64) // 4 * 4] += 1; mx = max(mx, d)
print('max diff', mx, 'hist (bucket of 4):', sorted(hist.items()))
