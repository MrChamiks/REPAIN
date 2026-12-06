# Builds REPAIN's per-controller textures from PAIN's own PlayStation 3 ones:
#   xbox     Xbox One / Series: A B X Y, LB RB LT RT, LS RS, View / Menu (menus, HUD, tooltips) + controller picture
#   xbox360  Xbox 360: Back / Start instead of View / Menu + its controller picture (the rest comes from xbox)
#   ps4      DualShock 4: Share / Options instead of Select / Start + controller picture
#   ps5      DualSense: Create / Options instead of Select / Start + controller picture
# The DualShock 3 keeps the game's own textures.
#   python work/pad_prompts/pad_prompts.py [usrdir] [modsdir]
# usrdir: the 07.60 update data (default game/update760/USRDIR), modsdir: default work/mods (writes
# xbox\, xbox360\, ps4\, ps5\ in it). Each texture is decoded from its .pix, the PlayStation symbol or
# label is painted out and the new one drawn in (text by render_text.ps1, GDI+); the controller pictures
# for the pause menu's CONTROLLER page come from the photos in photos\ (pad_photos.py). Each set's textures.txt maps the
# original's hash (the D3D12 backend's FNV-1a of its first mip) to the new PNG. Needs numpy.
import os, sys, subprocess, numpy as np
import segs, pix, hashes
HERE = os.path.dirname(os.path.abspath(__file__)); ROOT = os.path.abspath(os.path.join(HERE, '..', '..'))
U = sys.argv[1] if len(sys.argv) > 1 else os.path.join(ROOT, 'game', 'update760', 'USRDIR')
MODS = sys.argv[2] if len(sys.argv) > 2 else os.path.join(ROOT, 'work', 'mods')
MK = os.path.join(os.environ.get('TEMP', HERE), 'repain_pad_masks'); os.makedirs(MK, exist_ok=True)
XB = {'A': (110, 205, 70), 'B': (235, 75, 60), 'X': (60, 140, 240), 'Y': (245, 200, 50)}
jobs = {}
def mask(text, w, h, stretch=False, font='Segoe UI'):
    w, h = max(1, int(round(w))), max(1, int(round(h)))
    key = '%s_%d_%d_%d_%s' % (''.join(c if c.isalnum() else '_' for c in text), w, h, int(stretch), font.replace(' ', ''))
    p = os.path.join(MK, key + '.raw')
    if os.path.exists(p):
        S = 4; a = np.frombuffer(open(p, 'rb').read(), np.uint8).reshape(h * S, w * S, 4)[..., 1].astype(np.float32)
        return a.reshape(h, S, w, S).mean((1, 3)) / 255
    jobs[key] = '%s|%s|%d|%d|%d' % (p.replace('/', '\\'), text, w, h, int(stretch)) + '|' + font
    return np.zeros((h, w), np.float32)
def lum(a): return a[..., :3].astype(np.float32).mean(-1)
def sat(a): return a[..., :3].max(-1).astype(np.float32) - a[..., :3].min(-1)
def dilate(m, r=1):
    o = m.copy()
    for dy in range(-r, r + 1):
        for dx in range(-r, r + 1):
            o |= np.roll(np.roll(m, dy, 0), dx, 1)
    return o
def inpaint_rows(img, m, ok):
    out = img.copy()
    H, W = m.shape
    for y in range(H):
        xs = np.where(m[y])[0]
        if not len(xs): continue
        good = np.where(ok[y] & ~m[y])[0]
        if len(good) == 0:
            for yy in list(range(y - 1, -1, -1)) + list(range(y + 1, H)):
                g2 = np.where(ok[yy] & ~m[yy])[0]
                if len(g2): good = g2; src = img[yy]; break
            else: continue
        else: src = img[y]
        for x in xs:  # nearest good pixel on each side, blended
            l = good[good < x]; r = good[good > x]
            if len(l) and len(r):
                t = (x - l[-1]) / (r[0] - l[-1]); c = src[l[-1], :3] * (1 - t) + src[r[0], :3] * t
            else: c = src[(l[-1] if len(l) else r[0]), :3]
            out[y, x, :3] = c
    return out
def largest(m):
    H, W = m.shape; lab = np.zeros((H, W), np.int32); best, bl = 0, 0; n = 0
    for y in range(H):
        for x in range(W):
            if m[y, x] and not lab[y, x]:
                n += 1; st = [(y, x)]; lab[y, x] = n; c = 0
                while st:
                    yy, xx = st.pop(); c += 1
                    for dy, dx in ((1, 0), (-1, 0), (0, 1), (0, -1)):
                        Y, X = yy + dy, xx + dx
                        if 0 <= Y < H and 0 <= X < W and m[Y, X] and not lab[Y, X]: lab[Y, X] = n; st.append((Y, X))
                if c > best: best, bl = c, n
    return lab == bl
def enclosed(m_solid):
    H, W = m_solid.shape; e = np.zeros_like(m_solid)
    rows = np.zeros_like(m_solid); cols = np.zeros_like(m_solid)
    for y in range(H):
        xs = np.where(m_solid[y])[0]
        if len(xs): rows[y, xs[0]:xs[-1] + 1] = True
    for x in range(W):
        ys = np.where(m_solid[:, x])[0]
        if len(ys): cols[ys[0]:ys[-1] + 1, x] = True
    return rows & cols
def put(img, msk, x0, y0, color, alpha_too=False):
    h, w = msk.shape; H, W = img.shape[:2]
    for y in range(h):
        for x in range(w):
            a = msk[y, x]
            if a <= 0: continue
            X, Y = x0 + x, y0 + y
            if 0 <= X < W and 0 <= Y < H:
                img[Y, X, :3] = img[Y, X, :3] * (1 - a) + np.array(color) * a
                if alpha_too: img[Y, X, 3] = max(img[Y, X, 3], a * 255)
def bbox(m):
    ys, xs = np.where(m)
    return (xs.min(), ys.min(), xs.max() + 1, ys.max() + 1) if len(xs) else None

def plate_relabel(img, text, color=(255, 255, 255), widen=1.0):
    """White label on a dark plate / disc: clear it and write `text` in the same place."""
    f = img.astype(np.float32); a = f[..., 3] > 160
    dark = largest(a & (lum(f) < 110))
    enc = enclosed(dark)
    txt = a & enc & (lum(f) > 140) & (sat(f) < 70)
    bb = bbox(txt)
    if bb is None: return img, False
    m = dilate(txt, 1) & enc
    out = inpaint_rows(f, m, a & ~m)
    x0, y0, x1, y1 = bb; cw, ch = (x1 - x0), (y1 - y0)
    pb = bbox(dark); maxw = (pb[2] - pb[0]) * 0.86
    nw = min(maxw, max(cw, ch * 1.25 * len(text) * 0.62) * widen)
    cx = (x0 + x1) / 2; cx = (pb[0] + pb[2]) / 2 if len(text) > 1 else cx
    mk = mask(text, nw, ch, True)
    put(out, mk, int(round(cx - mk.shape[1] / 2)), y0, color)
    return out, True

def face_buttons(imgs):
    """Four PS face-button discs -> one clean disc -> A, B, X, Y."""
    st = np.stack([i.astype(np.float32) for i in imgs])
    s = np.stack([sat(i) for i in st])
    pick = s.argmin(0)
    clean = np.take_along_axis(st, pick[None, :, :, None].repeat(4, 3), 0)[0]
    clean[..., 3] = st[..., 3].max(0)
    a = clean[..., 3] > 128
    res_c = a & (sat(clean) > 35)
    clean = inpaint_rows(clean, dilate(res_c, 1) & a, a & ~dilate(res_c, 1))
    bb = bbox(a)
    cx, cy = (bb[0] + bb[2]) / 2, (bb[1] + bb[3]) / 2; d = min(bb[2] - bb[0], bb[3] - bb[1])
    res = {}
    for L in 'ABXY':
        o = clean.copy(); mk = mask(L, d * 0.5, d * 0.52)
        sh = (np.pad(mk, 2)[:-2, 2:] if False else mk)
        put(o, mk * 0.6, int(cx - mk.shape[1] / 2) + 1, int(cy - mk.shape[0] / 2) + 2, (0, 0, 0))
        put(o, mk, int(cx - mk.shape[1] / 2), int(cy - mk.shape[0] / 2), XB[L])
        res[L] = o
    return res

def label_below(img, text):
    """Select / Start: the button shape on top, the white black-outlined label under it."""
    f = img.astype(np.float32); a = f[..., 3] > 128
    white = a & (lum(f) > 200) & (sat(f) < 50)
    H = f.shape[0]
    rows = white.any(1); y = int(np.where(rows)[0].max())
    while y > 0 and (rows[y - 1] or rows[max(0, y - 2)]): y -= 1
    top = y
    bb = bbox(white & (np.arange(H)[:, None] >= top))
    x0, y0, x1, y1 = bb
    out = f.copy(); out[top - 2:, :, 3] = 0; out[top - 2:, :, :3] = 0
    ch = y1 - y0; W = f.shape[1]
    nw = min(W - 8, ch * 0.62 * len(text) * 1.15)
    mk = mask(text, nw, ch, True, 'Impact')
    X0, Y0 = int(round(W / 2 - mk.shape[1] / 2)), y0
    ol = np.zeros((H, W), np.float32); ol[Y0:Y0 + mk.shape[0], X0:X0 + mk.shape[1]] = mk
    olm = ol.copy()
    for r in range(1, 4):
        for dy in range(-r, r + 1):
            for dx in range(-r, r + 1):
                if dx * dx + dy * dy <= r * r: olm = np.maximum(olm, np.roll(np.roll(ol, dy, 0), dx, 1))
    for yy in range(top - 2, H):
        for xx in range(W):
            if olm[yy, xx] > 0:
                out[yy, xx, :3] = out[yy, xx, :3] * 0  # black outline
                out[yy, xx, 3] = max(out[yy, xx, 3], olm[yy, xx] * 255)
    put(out, mk, X0, Y0, (255, 255, 255))
    return out

def tooltip_symbol(img, kind, letter):
    """Animated 3D button sheet (4x4 frames of 128): repaint the symbol on each frame."""
    f = img.astype(np.float32); out = f.copy(); F = f.shape[0] // 4
    for fy in range(4):
        for fx in range(4):
            t = f[fy * F:(fy + 1) * F, fx * F:(fx + 1) * F]; a = t[..., 3] > 150
            r, g, b = t[..., 0], t[..., 1], t[..., 2]
            if kind == 'blue': sym = a & (b > r + 35) & (b > g + 15)
            else: sym = a & (g > r + 35) & (g > b - 25)
            if sym.sum() < 6: continue
            bb = bbox(sym); m = dilate(sym, 1) & a
            o = inpaint_rows(t, m, a & ~m)
            x0, y0, x1, y1 = bb
            mk = mask(letter, (x1 - x0) * 0.62, (y1 - y0) * 0.85, True)
            cx, cy = (x0 + x1) / 2, (y0 + y1) / 2
            put(o, mk, int(round(cx - mk.shape[1] / 2)), int(round(cy - mk.shape[0] / 2)), XB[letter])
            out[fy * F:(fy + 1) * F, fx * F:(fx + 1) * F] = o
    return out

def tooltip_text(img, text):
    f = img.astype(np.float32); out = f.copy(); F = f.shape[0] // 4
    for fy in range(4):
        for fx in range(4):
            t = f[fy * F:(fy + 1) * F, fx * F:(fx + 1) * F]; a = t[..., 3] > 170
            enc = enclosed(a)
            txt = a & enc & (t[..., :3].min(-1) > 140) & (sat(t) < 90)
            # keep only the label area: drop thin specular rims near the silhouette edge
            core = a.copy()
            for _ in range(3): core = core & np.roll(core, 1, 0) & np.roll(core, -1, 0) & np.roll(core, 1, 1) & np.roll(core, -1, 1)
            txt &= core
            if txt.sum() < 8: continue
            bb = bbox(txt); m = dilate(txt, 1) & a
            o = inpaint_rows(t, m, a & ~m)
            x0, y0, x1, y1 = bb
            mk = mask(text, x1 - x0, y1 - y0, True)
            full = np.zeros(o.shape[:2], np.float32)
            hh, ww = mk.shape; full[y0:y0 + hh, x0:x0 + ww] = mk[:F - y0, :F - x0]
            ol = full.copy()
            for dy in (-1, 0, 1):
                for dx in (-1, 0, 1): ol = np.maximum(ol, np.roll(np.roll(full, dy, 0), dx, 1))
            o[..., :3] = o[..., :3] * (1 - ol[..., None] * 0.85) + 15 * ol[..., None] * 0.85
            o[..., :3] = o[..., :3] * (1 - full[..., None]) + 250 * full[..., None]
            out[fy * F:(fy + 1) * F, fx * F:(fx + 1) * F] = o
    return out

def rotate_mask(m, ang, W, H, cx, cy):
    """Place mask m (h x w), rotated by ang (radians), centred at (cx, cy) on a W x H canvas."""
    h, w = m.shape; out = np.zeros((H, W), np.float32)
    ca, sa = np.cos(ang), np.sin(ang)
    ys, xs = np.mgrid[0:H, 0:W].astype(np.float32)
    dx, dy = xs + 0.5 - cx, ys + 0.5 - cy
    u = ca * dx + sa * dy + w / 2 - 0.5; v = -sa * dx + ca * dy + h / 2 - 0.5
    u0 = np.floor(u).astype(int); v0 = np.floor(v).astype(int); fu = u - u0; fv = v - v0
    def g(yy, xx):
        ok = (yy >= 0) & (yy < h) & (xx >= 0) & (xx < w)
        r = np.zeros_like(u); r[ok] = m[yy[ok], xx[ok]]; return r
    return (g(v0, u0) * (1 - fu) * (1 - fv) + g(v0, u0 + 1) * fu * (1 - fv) + g(v0 + 1, u0) * (1 - fu) * fv + g(v0 + 1, u0 + 1) * fu * fv)

def tooltip_label(img, text):
    """START / SELECT sheets: a button with a tilted white, dark-outlined label under it."""
    f = img.astype(np.float32); out = f.copy(); F = f.shape[0] // 4
    for fy in range(4):
        for fx in range(4):
            t = f[fy * F:(fy + 1) * F, fx * F:(fx + 1) * F].copy(); a = t[..., 3] > 40
            shape = largest(t[..., 3] > 200)
            sb = bbox(shape)
            white = (t[..., 3] > 150) & (t[..., :3].min(-1) > 190) & ~dilate(shape, 2)
            white &= (np.arange(F)[:, None] > (sb[1] + sb[3]) / 2)
            if white.sum() < 10: continue
            ys, xs = np.where(white)
            k = np.polyfit(xs, ys, 1)[0]; ang = np.arctan(k)
            ca, sa = np.cos(ang), np.sin(ang)
            u = ca * xs + sa * ys; v = -sa * xs + ca * ys
            lw, lh = u.max() - u.min() + 1, v.max() - v.min() + 1
            cu, cv = (u.max() + u.min()) / 2, (v.max() + v.min()) / 2
            cx, cy = ca * cu - sa * cv + 0.5, sa * cu + ca * cv + 0.5
            lab = a & ~dilate(shape, 1)
            lab &= (np.arange(F)[:, None] > sb[1] + (sb[3] - sb[1]) * 0.55)
            t[lab] = 0
            mk = mask(text, lw * (len(text) / 5.0) ** 0.5 if False else lw, lh, True, 'Arial Black')
            m = rotate_mask(mk, ang, F, F, cx, cy)
            ol = m.copy()
            for r in (1, 2):
                for dy in range(-r, r + 1):
                    for dx in range(-r, r + 1):
                        if dx * dx + dy * dy <= r * r: ol = np.maximum(ol, np.roll(np.roll(m, dy, 0), dx, 1))
            t[..., :3] = t[..., :3] * (1 - ol[..., None]) + 10 * ol[..., None]
            t[..., 3] = np.maximum(t[..., 3], ol * 255)
            t[..., :3] = t[..., :3] * (1 - m[..., None]) + 245 * m[..., None]
            out[fy * F:(fy + 1) * F, fx * F:(fx + 1) * F] = t
    return out

def load(rel):
    d = segs.unsegs(open(os.path.join(U, rel), 'rb').read())
    return d, {t[0]: t for t in pix.textures(d)}
def tex(d, ts, i): return pix.decode(d, ts[i])
def hsh(d, ts, i):
    i_, off, fmt, w, h = ts[i][:5]
    return '%08X' % hashes.fnv(d[off:off + hashes.nbytes(fmt, w, h)])

def readpng(p):
    import zlib, struct
    d = open(p, 'rb').read(); i = 8; idat = b''; w = h = 0
    while i < len(d):
        n = struct.unpack('>I', d[i:i + 4])[0]; t = d[i + 4:i + 8]; c = d[i + 8:i + 8 + n]
        if t == b'IHDR': w, h = struct.unpack('>II', c[:8]); assert c[8] == 8 and c[9] == 6, 'RGBA8 only'
        if t == b'IDAT': idat += c
        i += 12 + n
    raw = zlib.decompress(idat); st = w * 4; out = np.zeros((h, st), np.int32); prev = np.zeros(st, np.int32); pos = 0
    for y in range(h):
        f = raw[pos]; ln = np.frombuffer(raw[pos + 1:pos + 1 + st], np.uint8).astype(np.int32); pos += 1 + st
        if f == 0: cur = ln
        elif f == 2: cur = (ln + prev) & 255
        else:
            cur = np.zeros(st, np.int32)
            for x in range(st):
                a = cur[x - 4] if x >= 4 else 0; b = prev[x]; c = prev[x - 4] if x >= 4 else 0
                if f == 1: pr = a
                elif f == 3: pr = (a + b) // 2
                else:
                    pa, pb, pc = abs(b - c), abs(a - c), abs(a + b - 2 * c); pr = a if pa <= pb and pa <= pc else (b if pb <= pc else c)
                cur[x] = (ln[x] + pr) & 255
        out[y] = cur; prev = cur
    return out.reshape(h, w, 4).astype(np.float32)
def resize(img, w, h):
    """Box-filter downscale of an RGBA image (premultiplied, so the transparent edges stay clean)."""
    H, W = img.shape[:2]; pm = img.copy(); pm[..., :3] *= pm[..., 3:] / 255
    def axis(a, n, N, ax):
        e = np.linspace(0, N, n + 1); cs = np.concatenate([np.zeros_like(np.take(a, [0], ax)), np.cumsum(a, ax)], ax)
        def at(x):
            i = np.clip(np.floor(x).astype(int), 0, N - 1); f = x - i
            return np.take(cs, i, ax) + (np.take(cs, i + 1, ax) - np.take(cs, i, ax)) * (f[:, None, None] if ax == 0 else f[None, :, None])
        return (at(e[1:]) - at(e[:-1])) / (N / n)
    o = axis(axis(pm, h, H, 0), w, W, 1)
    o[..., :3] /= np.maximum(o[..., 3:], 1e-3) / 255
    return o
import pad_photos
_pics = None
def pad_picture(kind):
    """The CONTROLLER page picture for that pad: its picture (photos/<kind>.png or .jpg) cut out and fitted (pad_photos.py)."""
    global _pics
    if _pics is None: _pics = pad_photos.pictures(os.path.join(MK, 'photos'))
    return _pics[kind]
def framed_icon(img, pad):
    """HUD's small controller icon: a DS3 on a translucent grey card in a yellow frame. The card's gradient
    is fitted from the uncovered pixels, the old pad painted out and the new picture scaled into its place."""
    f = img.astype(np.float32); a = f[..., 3]
    yel = (f[..., 0] > 200) & (f[..., 1] > 150) & (f[..., 2] < 140) & (a > 200)
    yb = bbox(yel); inside = np.zeros(a.shape, bool); inside[yb[1] + 3:yb[3] - 2, yb[0] + 3:yb[2] - 2] = True
    pad_m = inside & (a > 240) & ~dilate(yel, 1)
    paint = dilate(pad_m, 2) & inside & ~dilate(yel, 1)   # and its soft edge
    card = inside & (a > 150) & (a < 240) & ~dilate(pad_m, 2)
    ys, xs = np.where(card)
    X = lambda x, y: np.stack([np.ones_like(x), x, y, x * x, y * y, x * y, x ** 4, y ** 4, x * x * y * y], -1)
    cx, cy = (yb[0] + yb[2]) / 2, (yb[1] + yb[3]) / 2; sx, sy = (yb[2] - yb[0]) / 2, (yb[3] - yb[1]) / 2
    nx, ny = (xs - cx) / sx, (ys - cy) / sy
    coef = np.linalg.lstsq(X(nx, ny), lum(f[ys, xs]), rcond=None)[0]
    out = f.copy(); my, mx = np.where(paint)
    v = X((mx - cx) / sx, (my - cy) / sy) @ coef
    out[my, mx, :3] = np.clip(v, 0, 255)[:, None]; out[my, mx, 3] = np.median(a[card])
    pb = bbox(pad_m); bw, bh = pb[2] - pb[0], pb[3] - pb[1]
    q = bbox(pad[..., 3] > 8); pad = pad[q[1]:q[3], q[0]:q[2]]   # the drawing without its margin
    k = min(bw / pad.shape[1], bh / pad.shape[0]); nw, nh = int(round(pad.shape[1] * k)), int(round(pad.shape[0] * k))
    sm = resize(pad, nw, nh); x0 = int(round((pb[0] + pb[2]) / 2 - nw / 2)); y0 = int(round((pb[1] + pb[3]) / 2 - nh / 2))
    reg = out[y0:y0 + nh, x0:x0 + nw]; al = sm[..., 3:] / 255
    reg[..., :3] = sm[..., :3] * al + reg[..., :3] * (1 - al); reg[..., 3] = np.maximum(reg[..., 3], sm[..., 3])
    return out

SETS = {'xbox': [], 'xbox360': [], 'ps4': [], 'ps5': []}   # set -> [(hash, name, rgba)]
results = SETS['xbox']
bp, bpt = load('UI/PS3Data/BasePackage.pix')
fb = face_buttons([tex(bp, bpt, i) for i in (2, 3, 4, 5)])
for i, L in ((2, 'A'), (3, 'B'), (4, 'Y'), (5, 'X')):
    results.append((hsh(bp, bpt, i), 'menu_%s.png' % L, fb[L]))
for i, t in ((21, 'LB'), (30, 'LT'), (51, 'RT'), (66, 'RB'), (41, 'LS'), (54, 'RS')):
    o, ok = plate_relabel(tex(bp, bpt, i), t)
    if ok: results.append((hsh(bp, bpt, i), 'menu_%s.png' % t, o))
    else: print('no label found', i)
for st, sel, sta in (('xbox', 'View', 'Menu'), ('xbox360', 'Back', 'Start'), ('ps4', 'Share', 'Options'), ('ps5', 'Create', 'Options')):
    for i, t in ((56, sel), (78, sel), (61, sta)):
        SETS[st].append((hsh(bp, bpt, i), 'menu_%s_%d.png' % (t, i), label_below(tex(bp, bpt, i), t)))
hd, hdt = load('UI/PS3Data/HUD.pix')
for i, t in ((14, 'RT'), (16, 'LT'), (61, 'LT'), (80, 'LT')):
    o, ok = plate_relabel(tex(hd, hdt, i), t)
    if ok: results.append((hsh(hd, hdt, i), 'hud_%s_%d.png' % (t, i), o))
    else: print('no HUD label', i)
for nm, fn in (('launch', lambda im: tooltip_symbol(im, 'blue', 'A')), ('triangle', lambda im: tooltip_symbol(im, 'green', 'Y')),
               ('R2', lambda im: tooltip_text(im, 'RT')), ('return', lambda im: tooltip_text(im, 'RB')),
               ):
    d, ts = load('DL/ToolTips/%s.pix' % nm)
    results.append((hsh(d, ts, 0), 'tip_%s.png' % nm, fn(tex(d, ts, 0))))
dst, tst = load('DL/ToolTips/start.pix'); dse, tse = load('DL/ToolTips/resetScene.pix')
for st, sel, sta in (('xbox', 'VIEW', 'MENU'), ('xbox360', 'BACK', 'START'), ('ps4', 'SHARE', 'OPTIONS'), ('ps5', 'CREATE', 'OPTIONS')):
    SETS[st].append((hsh(dst, tst, 0), 'tip_start.png', tooltip_label(tex(dst, tst, 0), sta)))
    SETS[st].append((hsh(dse, tse, 0), 'tip_resetScene.png', tooltip_label(tex(dse, tse, 0), sel)))
# the pause menu's CONTROLLER page picture (BasePackage 23) and the HUD's small controller icon (HUD 48)
icon = tex(hd, hdt, 48)
CALLOUTS = {}
for st in SETS:
    pic, CALLOUTS[st] = pad_picture(st)
    SETS[st].append((hsh(bp, bpt, 23), 'controller.png', pic))
    SETS[st].append((hsh(hd, hdt, 48), 'controller_icon.png', framed_icon(icon, pic)))

if jobs:
    jf = os.path.join(MK, 'jobs.txt'); open(jf, 'w').write('\n'.join(jobs.values()))
    print('rendering', len(jobs), 'text masks')
    subprocess.check_call(['powershell', '-NoProfile', '-ExecutionPolicy', 'Bypass', '-File',
                           os.path.join(HERE, 'render_text.ps1'), '-Jobs', jf])
    sys.exit(subprocess.call([sys.executable] + sys.argv))   # second pass, with the masks
WHO = {'xbox': 'an Xbox One / Series pad', 'xbox360': 'an Xbox 360 pad (anything not here comes from ..\\xbox)',
       'ps4': 'a DualShock 4', 'ps5': 'a DualSense'}
for st, res in SETS.items():
    out = os.path.join(MODS, st); os.makedirs(out, exist_ok=True)
    lines = ['# Shown instead of the game\'s PlayStation 3 textures while %s is the controller in use (cellPad g_pad_model).' % WHO[st],
             '# Made by work/pad_prompts/pad_prompts.py from the game\'s own textures. <hash> <png>']
    for h, n, im in res:
        pix.png(os.path.join(out, n), np.clip(np.round(im), 0, 255).astype(np.uint8)); lines.append('%s %s' % (h, n))
    # the CONTROLLER page's callout lines: a line ending at (DS3 x, y) on the game's DualShock 3 photo is moved to
    # (x, y) on controller.png (picture pixels), by the D3D12 backend while this set is shown (pad_photos.py)
    lines.append('# callout <DS3 x> <DS3 y> <x> <y>')
    for c in CALLOUTS[st]: lines.append('callout %.1f %.1f %.1f %.1f' % c)
    open(os.path.join(out, 'textures.txt'), 'w', newline='\r\n').write('\n'.join(lines) + '\n')
    print(st, len(res), 'textures written')
