# The controller pictures for the pause menu's CONTROLLER page, from pictures (photos\<kind>.png / .jpg,
# any size, on a white background): the background (and its shadow) is cut away, then the photo is scaled (the same
# both ways, never stretched) into the area the game's DualShock 3 photo takes (BasePackage.pix texture 23, 352x232).
# The DS3 photo is tilted and these are flat, so the game's callout lines (placed for the DS3) are moved to the new
# picture's buttons at draw time: PHOTOS gives each pad's button under each DS3 line end, written to the set's
# textures.txt as "callout" lines for the D3D12 backend. Used by pad_prompts.py; run alone to preview:
#   python pad_photos.py <outdir>
import os, sys, subprocess, numpy as np
from collections import deque
HERE = os.path.dirname(os.path.abspath(__file__))
W, H = 352, 232
BOX = (8, 6, 344, 200)   # x0, y0, x1, y1 on the picture: the DS3's body, shoulders to sticks (labels stay off the pad)
# Where the game's callout lines end on the DS3 photo (In Launcher, In Air, In Aerial View; picture pixels), by
# button: a line end is moved by its nearest point here to the same button on the pad's picture.
CALLOUT_DS3 = [(62, 124), (277, 124), (283, 96), (278, 152), (118, 179), (224, 181), (137, 110), (64, 26), (276, 26)]
#               d-pad      face       top face   bottom face left stick right stick Select     L shoulder R shoulder
PHOTOS = {
    #   the same buttons in the photo (pixels; Select = Share / Create / View / Back), background: neutral tolerance, min brightness
    'ps4':     ([(149, 149), (647, 146), (647, 90), (647, 208), (272, 259), (526, 259), (234, 67), (154, 15), (642, 15)], 10, 235),
    'ps5':     ([(363, 265), (799, 265), (799, 214), (799, 318), (470, 364), (692, 364), (414, 185), (363, 146), (801, 146)], 6, 240),
    'xbox':    ([(292, 280), (600, 152), (600, 98), (600, 203), (192, 152), (503, 269), (338, 149), (209, 7), (583, 7)], 10, 235),
    'xbox360': ([(337, 500), (743, 338), (743, 270), (743, 409), (213, 335), (610, 497), (389, 344), (239, 195), (714, 188)], 14, 175),
}

def load_raw(p):
    d = open(p, 'rb').read(); w, h = np.frombuffer(d[:8], '<u4')
    return np.frombuffer(d[8:], np.uint8).reshape(h, w, 4)[..., :3].astype(np.float32)

def decode(jpgs, tmp):
    """JPEG/PNG -> raw RGBA through Windows' own decoder (to_raw.ps1): this script needs numpy only."""
    os.makedirs(tmp, exist_ok=True)
    jobs = [(j, os.path.join(tmp, os.path.basename(j) + '.raw')) for j in jpgs]
    todo = [(j, r) for j, r in jobs if not os.path.exists(r) or os.path.getmtime(r) < os.path.getmtime(j)]
    if todo:
        jf = os.path.join(tmp, 'jobs.txt')
        open(jf, 'w').write('\n'.join('%s|%s' % (j.replace(os.sep, '/'), r.replace(os.sep, '/')) for j, r in todo))
        subprocess.check_call(['powershell', '-NoProfile', '-ExecutionPolicy', 'Bypass', '-File',
                               os.path.join(HERE, 'to_raw.ps1'), '-Jobs', jf])
    return [load_raw(r) for _, r in jobs]

def background(img, tol, lmin):
    """Neutral (grey / white) pixels joined to the border: the backdrop and its shadow. The pads are
    never exactly neutral (black plastic and the DualSense's white shell lean blue)."""
    h, w = img.shape[:2]
    cand = ((img.max(-1) - img.min(-1)) <= tol) & (img.mean(-1) >= lmin)
    bg = np.zeros((h, w), bool); q = deque()
    for x in range(w):
        for y in (0, h - 1):
            if cand[y, x] and not bg[y, x]: bg[y, x] = True; q.append((y, x))
    for y in range(h):
        for x in (0, w - 1):
            if cand[y, x] and not bg[y, x]: bg[y, x] = True; q.append((y, x))
    c = cand.ravel(); b = bg.ravel(); qi = deque(y * w + x for y, x in q)
    while qi:
        i = qi.popleft(); y, x = divmod(i, w)
        for j, ok in ((i - 1, x > 0), (i + 1, x < w - 1), (i - w, y > 0), (i + w, y < h - 1)):
            if ok and c[j] and not b[j]: b[j] = True; qi.append(j)
    return bg

def box3(m):
    p = np.pad(m, 1, mode='edge'); return sum(p[dy:dy + m.shape[0], dx:dx + m.shape[1]] for dy in range(3) for dx in range(3)) / 9

def resize(img, w, h):
    """Box-filter resize of a premultiplied RGBA float image."""
    H0, W0 = img.shape[:2]
    def axis(a, n, N, ax):
        e = np.linspace(0, N, n + 1); cs = np.concatenate([np.zeros_like(np.take(a, [0], ax)), np.cumsum(a, ax)], ax)
        def at(x):
            i = np.clip(np.floor(x).astype(int), 0, N - 1); f = x - i
            sh = (-1, 1, 1) if ax == 0 else (1, -1, 1)
            return np.take(cs, i, ax) + (np.take(cs, i + 1, ax) - np.take(cs, i, ax)) * f.reshape(sh)
        return (at(e[1:]) - at(e[:-1])) / (N / n)
    return axis(axis(img, h, H0, 0), w, W0, 1)

def picture(kind, photo):
    """-> (the CONTROLLER page picture, [(DS3 x, y, picture x, y) per callout point]). The photo is only scaled
    (the same both ways) and moved, never stretched, to fill BOX."""
    pts, tol, lmin = PHOTOS[kind]
    bg = background(photo, tol, lmin)
    body = ~bg
    er = body & np.roll(body, 1, 0) & np.roll(body, -1, 0) & np.roll(body, 1, 1) & np.roll(body, -1, 1)   # drop the white rim
    a = box3(er.astype(np.float32))
    ys, xs = np.where(a > 0.02)
    x0, x1, y0, y1 = xs.min(), xs.max() + 1, ys.min(), ys.max() + 1
    # the area the DualShock 3's body takes on the picture (its shoulders to the bottom of its sticks): the
    # labels under it (Aim, Power, Launch) stay off the pad; the game's lines are moved to the buttons at draw time
    s = min((BOX[2] - BOX[0]) / (x1 - x0), (BOX[3] - BOX[1]) / (y1 - y0))
    tx = (BOX[0] + BOX[2]) / 2 - (x0 + x1) / 2 * s
    ty = BOX[3] - y1 * s
    # render: box-filter the cut-out photo straight to its size on the picture, then place it (bilinear, 2x)
    k = 2
    rgba = np.concatenate([photo * a[..., None], a[..., None] * 255], -1)[y0:y1, x0:x1]   # premultiplied
    rw, rh = max(1, int(round((x1 - x0) * s * k))), max(1, int(round((y1 - y0) * s * k)))
    small = resize(rgba, rw, rh)
    ox = (np.arange(W * k) + 0.5) / k; oy = (np.arange(H * k) + 0.5) / k
    sx = ((ox - tx) / s - x0) / (x1 - x0) * rw - 0.5
    sy = ((oy - ty) / s - y0) / (y1 - y0) * rh - 0.5
    vx = (sx > -1) & (sx < rw); vy = (sy > -1) & (sy < rh)
    ix = np.clip(np.floor(sx).astype(int), 0, rw - 1); fx_ = np.clip(sx - ix, 0, 1); ix1 = np.minimum(ix + 1, rw - 1)
    iy = np.clip(np.floor(sy).astype(int), 0, rh - 1); fy_ = np.clip(sy - iy, 0, 1); iy1 = np.minimum(iy + 1, rh - 1)
    r0 = small[iy][:, ix] * (1 - fx_)[None, :, None] + small[iy][:, ix1] * fx_[None, :, None]
    r1 = small[iy1][:, ix] * (1 - fx_)[None, :, None] + small[iy1][:, ix1] * fx_[None, :, None]
    out2 = (r0 * (1 - fy_)[:, None, None] + r1 * fy_[:, None, None]) * (vy[:, None] & vx[None, :])[..., None]
    out = out2.reshape(H, k, W, k, 4).mean((1, 3))
    al = out[..., 3:] / 255
    out[..., :3] = np.where(al > 0, out[..., :3] / np.maximum(al, 1e-4), 0)
    callouts = [(float(qx), float(qy), float(px * s + tx), float(py * s + ty)) for (qx, qy), (px, py) in zip(CALLOUT_DS3, pts)]
    print('[pad_photos] %s: scale %.3f, %d callout points' % (kind, s, len(callouts)))
    return out, callouts

def pictures(tmp):
    kinds = list(PHOTOS)
    d = os.path.join(HERE, 'photos')
    files = {os.path.splitext(f)[0]: os.path.join(d, f) for f in os.listdir(d)}
    photos = decode([files[k] for k in kinds], tmp)
    return {k: picture(k, ph) for k, ph in zip(kinds, photos)}

if __name__ == '__main__':
    sys.path.insert(0, HERE); import pix
    out = sys.argv[1]; os.makedirs(out, exist_ok=True)
    for k, im in pictures(os.path.join(os.environ.get('TEMP', HERE), 'repain_pad_photos')).items():
        pix.png(os.path.join(out, k + '.png'), np.clip(np.round(im[0]), 0, 255).astype(np.uint8))
