"""Tileable HD textures for Fragile Movers: albedo, normal and roughness maps.

Run:  python3 pivot-game/tools/make_textures.py [name ...]      (no names = all of them)

Writes 2048x2048 JPEGs into pivot-game/godot/assets/textures/ and a 1024x1024 copy of
each into assets/textures/lo/ (the Low graphics setting uses those). Every map tiles
seamlessly: all noise is periodic (made in Fourier space) and every pattern repeats a
whole number of times per tile. Heights are in millimetres and each texture knows how
many metres one tile covers in the game (art.gd), so the bumps come out the right size.
"""
import os
import sys
import time

import numpy as np
from PIL import Image, ImageDraw

HERE = os.path.dirname(os.path.abspath(__file__))
OUT = os.environ.get("TEX_OUT", os.path.join(HERE, "..", "godot", "assets", "textures"))
PREVIEW = os.environ.get("TEX_PREVIEW", "")  # a folder: also write lit previews there
N = 2048
LO = 1024
f32 = np.float32

_c = (np.arange(N, dtype=f32) + 0.5) / N
U = np.ascontiguousarray(np.broadcast_to(_c[None, :], (N, N)))  # 0..1 across the tile
V = np.ascontiguousarray(np.broadcast_to(_c[:, None], (N, N)))  # 0..1 down the tile (up the wall)
_KY = (np.fft.fftfreq(N) * N).astype(f32)[:, None]  # frequency in cycles per tile
_KX = (np.fft.rfftfreq(N) * N).astype(f32)[None, :]


# ------------------------------------------------------------------ building blocks
def noise(cycles, seed, stretch=1.0, angle=0.0):
    """Smooth periodic noise with mean 0 and std 1. About `cycles` blobs fit across the tile.
    stretch > 1 makes the blobs that many times longer along `angle` (0 = across, pi/2 = down)."""
    spec = np.fft.rfft2(np.random.default_rng(seed).standard_normal((N, N), dtype=f32))
    if stretch == 1.0:
        k2 = (_KX * _KX + _KY * _KY) / (cycles * cycles)
    else:
        ca, sa = np.cos(angle), np.sin(angle)
        a = _KX * ca + _KY * sa
        b = -_KX * sa + _KY * ca
        k2 = (a * stretch / cycles) ** 2 + (b / cycles) ** 2
    out = np.fft.irfft2(spec * np.exp(-0.5 * k2).astype(f32), s=(N, N)).astype(f32)
    out -= out.mean()
    out /= out.std() + 1e-9
    return out


def fbm(cycles, octaves, seed, gain=0.5):
    out = np.zeros((N, N), f32)
    amp, tot = 1.0, 0.0
    for o in range(octaves):
        out += noise(cycles * 2 ** o, seed + o) * amp
        tot += amp * amp
        amp *= gain
    return out / np.sqrt(tot)


def worley(cx, seed, cy=None, jitter=0.9):
    """Cellular noise on a cx * cy grid of jittered points.
    Returns F1, F2 (distances to the nearest and second nearest point, in cells) and the
    nearest point's id, so every cell can get its own colour."""
    cy = cy or cx
    r = np.random.default_rng(seed)
    px = (r.random((cy, cx)) * jitter + (1 - jitter) * 0.5).astype(f32)
    py = (r.random((cy, cx)) * jitter + (1 - jitter) * 0.5).astype(f32)
    gx = U * cx
    gy = V * cy
    ix = np.floor(gx).astype(np.int32)
    iy = np.floor(gy).astype(np.int32)
    fx = gx - ix
    fy = gy - iy
    f1 = np.full((N, N), 9.0, f32)
    f2 = np.full((N, N), 9.0, f32)
    idx = np.zeros((N, N), np.int32)
    for dy in (-1, 0, 1):
        ny = (iy + dy) % cy
        for dx in (-1, 0, 1):
            nx = (ix + dx) % cx
            ddx = dx + px[ny, nx] - fx
            ddy = dy + py[ny, nx] - fy
            d = np.sqrt(ddx * ddx + ddy * ddy)
            closer = d < f1
            f2 = np.where(closer, f1, np.minimum(f2, d))
            idx = np.where(closer, ny * cx + nx, idx)
            f1 = np.where(closer, d, f1)
    return f1, f2, idx


def hash01(i, salt=0):
    """A repeatable pseudo-random number in [0, 1) for every integer id."""
    x = (np.asarray(i, np.int64) * 374761393 + salt * 668265263 + 1442695041) & 0xFFFFFFFF
    x = ((x ^ (x >> 13)) * 1274126177) & 0xFFFFFFFF
    x = x ^ (x >> 16)
    return ((x & 0xFFFFFF).astype(f32) / f32(16777216.0))


def sstep(e0, e1, x):
    t = np.clip((x - e0) / (e1 - e0), 0, 1)
    return t * t * (3 - 2 * t)


def rgb(*c):
    return np.array(c, f32) / 255.0


def ramp(t, *stops):
    """Colour ramp: stops are (position, (r, g, b)) with 0..255 colours."""
    t = np.clip(t, 0, 1)
    pos = np.array([s[0] for s in stops], f32)
    cols = np.array([s[1] for s in stops], f32) / 255.0
    out = np.empty(t.shape + (3,), f32)
    for ch in range(3):
        out[..., ch] = np.interp(t, pos, cols[:, ch])
    return out


def mix(a, b, t):
    t = np.asarray(t, f32)
    if t.ndim == 2:
        t = t[..., None]
    return a * (1 - t) + b * t


def rounded_rect(px, py, hx, hy, r):
    """Signed distance (negative inside) to a box with half sizes hx, hy and corner radius r."""
    qx = np.abs(px) - (hx - r)
    qy = np.abs(py) - (hy - r)
    return np.hypot(np.maximum(qx, 0), np.maximum(qy, 0)) + np.minimum(np.maximum(qx, qy), 0) - r


def wrap_dist(a):
    """Distance on a ring of length 1 (for things that wrap around the tile)."""
    a = np.mod(a, 1.0)
    return np.minimum(a, 1.0 - a)


def strokes(paths):
    """Draws polylines (lists of (x, y) in tile units, may run off the edges) into a mask,
    wrapped around so the result still tiles. Drawn at twice the size for smooth edges."""
    S = 2 * N
    img = Image.new("L", (S, S), 0)
    d = ImageDraw.Draw(img)
    for path, w in paths:
        pts = [(x * S, y * S) for x, y in path]
        for ox in (-S, 0, S):
            for oy in (-S, 0, S):
                d.line([(x + ox, y + oy) for x, y in pts], fill=255, width=max(1, int(round(w * 2))), joint="curve")
    m = np.asarray(img, f32).reshape(N, 2, N, 2).mean(axis=(1, 3)) / 255.0
    return m


def walk(rng, start, steps, step_len, turn, ang=None):
    """A wandering line (cracks, tar snakes, scratches) in tile units."""
    x, y = start
    a = rng.uniform(0, 2 * np.pi) if ang is None else ang
    pts = [(x, y)]
    for _ in range(steps):
        a += rng.normal(0, turn)
        x += np.cos(a) * step_len
        y += np.sin(a) * step_len
        pts.append((x, y))
    return pts


def stamps(count, seed, long, wide, bend=0.0, angles=None, soft=0.25, ragged=0.0):
    """Strokes of a trowel (or a brush, or a float) laid over each other, the last on top: each `long` x `wide` (in
    tiles), bent a little. Returns, for the stroke that shows at a pixel: a random number of its own, how high it
    lies there (0..1, pressed in on one side and left proud on the other), and the ridge along its edge."""
    r = np.random.default_rng(seed)
    tone = np.full((N, N), 0.5, f32)
    lie = np.full((N, N), 0.5, f32)
    ridge = np.zeros((N, N), f32)
    rag = noise(1.0 / wide * 4, seed + 1) * ragged if ragged else None
    for _ in range(count):
        cx, cy = r.uniform(0, N, 2)
        a = r.uniform(0, 2 * np.pi) if angles is None else r.choice(angles) + r.normal(0, 0.16)
        el, w = long * N * r.uniform(0.7, 1.3) / 2, wide * N * r.uniform(0.75, 1.25) / 2
        k = r.uniform(-1, 1) * bend / el
        reach = int(np.hypot(el, w + abs(k) * el * el)) + 2
        j = np.arange(int(cy) - reach, int(cy) + reach + 1)
        i = np.arange(int(cx) - reach, int(cx) + reach + 1)
        x, y = (i - cx).astype(f32)[None, :], (j - cy).astype(f32)[:, None]
        u = x * f32(np.cos(a)) + y * f32(np.sin(a))
        v = -x * f32(np.sin(a)) + y * f32(np.cos(a)) + f32(k) * u * u
        at = np.ix_(j % N, i % N)
        e = 1 - np.sqrt((np.abs(u) / el) ** 4 + (np.abs(v) / w) ** 4) ** 0.5  # (a long, rounded shape)
        if rag is not None:
            e = e + rag[at]
        m = sstep(0.0, soft, e)
        t = f32(r.uniform())
        tone[at] = tone[at] * (1 - m) + t * m
        lie[at] = lie[at] * (1 - m) + (0.5 + 0.5 * v / w).clip(0, 1) * m
        rim = sstep(-0.02, 0.03, e) * (1 - sstep(0.03, 0.16, e)) * (v > 0)
        ridge[at] = np.maximum(ridge[at] * (1 - m), rim)
    return tone, lie, ridge


def cracks(count, seed, wide_px, long):
    """Hairlines that wander, fork, and get thinner to the end: `count` of them, each about `long` tiles."""
    r = np.random.default_rng(seed)
    out = []
    def go(at, ang, ln, w, depth):
        step = 0.004
        n = max(4, int(ln / step))
        x, y = at
        lean = ang
        for q in range(0, n, 4):
            pts = [(x, y)]
            for _ in range(4):
                lean += r.normal(0, 0.55) - (lean - ang) * 0.35
                x += np.cos(lean) * step * r.uniform(0.5, 1.5)
                y += np.sin(lean) * step * r.uniform(0.5, 1.5)
                pts.append((x, y))
            out.append((pts, w * (1 - 0.7 * q / n)))
            if depth and r.uniform() < 5.0 / n:
                go((x, y), ang + r.choice((-1, 1)) * r.uniform(0.6, 1.3), ln * r.uniform(0.25, 0.55), w * 0.7, depth - 1)
    for _ in range(count):
        go(r.uniform(0, 1, 2), r.uniform(0, 2 * np.pi), long * r.uniform(0.6, 1.4), wide_px, 2)
    return strokes(out)


def box_down(a, n):
    k = a.shape[0] // n
    if a.ndim == 2:
        return a.reshape(n, k, n, k).mean(axis=(1, 3))
    return a.reshape(n, k, n, k, a.shape[2]).mean(axis=(1, 3))


def normal_rgb(h_mm, tile_m, bump):
    """Tangent-space normal map (OpenGL style, green = up the image) from a height in mm."""
    n = h_mm.shape[0]
    px_mm = tile_m * 1000.0 / n
    k = bump / (2.0 * px_mm)
    dx = (np.roll(h_mm, -1, 1) - np.roll(h_mm, 1, 1)) * k
    dy = (np.roll(h_mm, -1, 0) - np.roll(h_mm, 1, 0)) * k
    inv = 1.0 / np.sqrt(dx * dx + dy * dy + 1.0)
    nrm = np.stack([-dx * inv, dy * inv, inv], axis=-1)
    return nrm


def _u8(a):
    return np.clip(a * 255.0 + 0.5, 0, 255).astype(np.uint8)


def _jpg(arr, path, q):
    img = Image.fromarray(_u8(arr))
    try:
        img.save(path, quality=q, subsampling=0, optimize=True)
    except OSError:  # a very busy image can overflow the optimizer's buffer
        img.save(path, quality=q, subsampling=0)


def save(name, albedo, height_mm, rough, tile_m, bump=1.0):
    """albedo: N x N x 3 in 0..1 (sRGB), height in mm, rough 0..1. Writes HD + lo maps."""
    t0 = time.time()
    os.makedirs(os.path.join(OUT, "lo"), exist_ok=True)
    albedo = np.clip(albedo, 0, 1).astype(f32)
    rough = np.clip(np.broadcast_to(rough, (N, N)), 0.02, 1).astype(f32)
    height_mm = height_mm.astype(f32)
    nrm = normal_rgb(height_mm, tile_m, bump)
    _jpg(albedo, os.path.join(OUT, f"{name}_albedo.jpg"), 90)
    _jpg(nrm * 0.5 + 0.5, os.path.join(OUT, f"{name}_normal.jpg"), 90)
    _jpg(rough, os.path.join(OUT, f"{name}_rough.jpg"), 88)
    lo_alb = box_down(albedo, LO)
    lo_h = box_down(height_mm, LO)
    lo_n = normal_rgb(lo_h, tile_m, bump)
    _jpg(lo_alb, os.path.join(OUT, "lo", f"{name}_albedo.jpg"), 90)
    _jpg(lo_n * 0.5 + 0.5, os.path.join(OUT, "lo", f"{name}_normal.jpg"), 90)
    _jpg(box_down(rough, LO), os.path.join(OUT, "lo", f"{name}_rough.jpg"), 88)
    if PREVIEW:
        _preview(name, albedo, nrm, rough)
    print(f"wrote {name} ({time.time() - t0:.1f}s to save)", flush=True)


def _preview(name, albedo, nrm, rough):
    """A lit view: the whole tile scaled to 768 next to a 768 crop at full size."""
    os.makedirs(PREVIEW, exist_ok=True)
    L = np.array([-0.45, 0.55, 0.70], f32)
    L /= np.linalg.norm(L)
    H = L + np.array([0, 0, 1], f32)
    H /= np.linalg.norm(H)
    ndl = np.clip(nrm @ L, 0, 1)
    ndh = np.clip(nrm @ H, 0, 1)
    shin = 2.0 / np.maximum(rough ** 4, 1e-3)
    spec = ndh ** np.minimum(shin, 4000) * (1 - rough) ** 2 * 0.6
    lin = albedo ** 2.2
    lit = lin * (0.25 + 0.95 * ndl[..., None]) + spec[..., None]
    img = np.clip(lit, 0, 1) ** (1 / 2.2)
    full = Image.fromarray(_u8(img)).resize((768, 768), Image.LANCZOS)
    crop = Image.fromarray(_u8(img[:768, :768]))
    sheet = Image.new("RGB", (1536, 768))
    sheet.paste(full, (0, 0))
    sheet.paste(crop, (768, 0))
    sheet.save(os.path.join(PREVIEW, f"{name}.png"))


# ------------------------------------------------------------------ walls
def plaster():
    """Plaster put on by hand: strokes of the trowel over each other, each with a tone and a slope of its own, hairlines,
    pinholes, sand. Tinted per building and per room. Tile 3 m."""
    s = 100
    macro = fbm(3, 4, s)
    t1, l1, r1 = stamps(1500, s + 10, 0.13, 0.045, 0.012, None, 0.35)
    t2, l2, r2 = stamps(900, s + 11, 0.07, 0.022, 0.006, None, 0.4)
    sand = noise(700, s + 20)
    grain = noise(1100, s + 21)
    f1, f2, idx = worley(170, s + 30)
    pit = (1 - sstep(0.04, 0.12, f1)) * (hash01(idx, 3) < 0.10)
    crack = cracks(3, s + 40, 1.3, 0.16)
    drag = noise(420, s + 44, 12.0, 0.5) * sstep(0.55, 0.9, t2)  # grit dragged along under the trowel
    h = (l1 - 0.5) * 0.9 + (l2 - 0.5) * 0.35 + r1 * 0.55 + r2 * 0.25 + macro * 0.3 + sand * 0.03 + grain * 0.02 + drag * 0.03 - pit * 0.4 - crack * 0.4
    t = 0.5 + macro * 0.06 + (t1 - 0.5) * 0.2 + (t2 - 0.5) * 0.1 + (l1 - 0.5) * 0.07 + sand * 0.02 + grain * 0.02 + r1 * 0.09 + r2 * 0.05
    alb = ramp(t, (0.0, (193, 184, 167)), (0.5, (227, 220, 205)), (1.0, (249, 245, 236)))
    alb = mix(alb, alb * rgb(255, 246, 230), sstep(0.2, 1.6, noise(5, s + 45)) * 0.35)
    alb *= (1 - pit * 0.14 - crack * 0.24)[..., None]
    rough = 0.86 - (t1 - 0.5) * 0.10 - r1 * 0.05 + sand * 0.03 + pit * 0.08
    save("plaster", alb, h, rough, 3.0, 1.0)


def stucco():
    """Knock-down stucco for houses: flattened splats on a sandy base. Tile 2 m."""
    s = 150
    knock = noise(50, s) + 0.55 * noise(130, s + 1) + 0.3 * noise(320, s + 2)
    splat = sstep(0.15, 0.45, knock)
    top = np.minimum(knock, 1.1)  # flattened tops
    sand = noise(800, s + 3)
    macro = fbm(3, 3, s + 5)
    h = splat * 1.4 + top * splat * 0.2 + sand * 0.06 + macro * 0.2
    t = 0.5 + macro * 0.1 + splat * 0.1 + sand * 0.04
    alb = ramp(t, (0.0, (204, 196, 182)), (0.5, (229, 222, 208)), (1.0, (246, 241, 230)))
    alb *= (0.94 + 0.06 * splat)[..., None]
    rough = 0.9 - splat * 0.04 + sand * 0.02
    save("stucco", alb, h, rough, 2.0, 1.2)


def brick():
    """Red brick in running bond, every brick a little different. Tile 2 m: 16 courses x 6 bricks."""
    s = 200
    T = 2.0
    rows, cols = 16, 6
    course, length = T * 1000 / rows, T * 1000 / cols  # 125 mm x 333 mm including the joints
    ry = V * rows
    row = np.floor(ry).astype(np.int32)
    fy = ry - row
    off = (row % 2) * 0.5 + (hash01(row, 1) - 0.5) * 0.08
    gx = U * cols + off
    col = np.floor(gx).astype(np.int32)
    fx = gx - col
    bid = row * 97 + np.mod(col, cols)
    px = (fx - 0.5) * length
    py = (fy - 0.5) * course
    wob = noise(80, s + 1) * 0.5 + noise(260, s + 2) * 0.25
    e = -rounded_rect(px, py, length / 2 - 5.0, course / 2 - 5.5, 3.0) + wob  # mm inside the brick
    face = sstep(-0.6, 0.6, e)
    # chips knocked off a corner of some bricks
    corner = hash01(bid, 4)
    cxs = np.where(corner < 0.5, -1.0, 1.0)
    cys = np.where(hash01(bid, 5) < 0.5, -1.0, 1.0)
    dc = np.hypot(px - cxs * (length / 2 - 5), py - cys * (course / 2 - 5.5))
    chip = (hash01(bid, 6) < 0.16) * (1 - sstep(10.0, 15.0, dc + noise(200, s + 3) * 3.0))
    f1, _, pidx = worley(420, s + 4)
    pore = (1 - sstep(0.06, 0.17, f1)) * (hash01(pidx, 2) < 0.45)
    sand = noise(800, s + 6)
    dent = noise(60, s + 7)
    tilt = (hash01(bid, 8) - 0.5) * 1.2 * (fx - 0.5) + (hash01(bid, 9) - 0.5) * 0.6 * (fy - 0.5)
    fold = noise(90, s + 24, 7.0, 0.0)  # creases of the clay as it went into the mould
    brick_h = 0.0 + tilt + dent * 0.3 + sand * 0.07 + fold * 0.16 - pore * 0.6 - chip * 2.5 - 1.4 * sstep(5.0, 1.0, e) * sstep(1.3, 1.9, noise(140, s + 20))
    mortar_h = -6.5 + noise(900, s + 10) * 0.25 + noise(200, s + 11) * 0.35 + sstep(0, 1, -e / 5.0) * -0.8
    h = mortar_h * (1 - face) + (brick_h - 6.5 * (1 - sstep(-0.5, 3.5, e))) * face
    # colours
    pal = np.array([(166, 74, 50), (146, 62, 45), (178, 94, 62), (132, 68, 52), (186, 112, 86), (108, 52, 46)], f32) / 255
    cut = np.array([0.32, 0.54, 0.72, 0.84, 0.93], f32)
    pick = np.searchsorted(cut, hash01(bid, 10))
    base = pal[pick] * (0.92 + 0.16 * hash01(bid, 11))[..., None]
    mott = 1 + noise(40, s + 12) * 0.045 + noise(160, s + 13) * 0.035
    end = np.where(hash01(bid, 14) < 0.5, fx, 1 - fx)
    flash = 1 - 0.2 * sstep(0.55, 1.0, end) * (hash01(bid, 15) < 0.35)
    speck = sstep(2.0, 2.6, noise(900, s + 16)) * 0.16 - sstep(2.1, 2.7, noise(900, s + 17)) * 0.12
    brick_c = base * (mott * flash * (1 - pore * 0.35) * (0.86 + 0.14 * sstep(0, 3, e)))[..., None] + speck[..., None]
    brick_c = mix(brick_c, rgb(196, 158, 128), chip * 0.6)
    nick = sstep(5.0, 1.0, e) * sstep(1.3, 1.9, noise(140, s + 20))
    brick_c = mix(brick_c, rgb(200, 142, 108), nick * 0.55)
    bloom = sstep(0.4, 1.7, fbm(6, 5, s + 21, 0.64)) * (0.35 + 0.65 * hash01(bid, 16)) * (0.6 + 0.4 * sstep(-1, 1, noise(300, s + 22)))
    brick_c = mix(brick_c, rgb(222, 204, 190), bloom * 0.24)
    fire = noise(22, s + 23, 2.5, 0.0) * (hash01(bid, 17) < 0.4)
    brick_c *= (1 - 0.13 * fire.clip(0, 1.6))[..., None]
    grit = noise(900, s + 18)
    dirt = noise(6, s + 19)
    mortar_c = rgb(180, 174, 163) * (0.93 + grit * 0.04 + dirt * 0.03)[..., None]
    alb = mix(mortar_c, brick_c, face)
    rough = (0.95 + grit * 0.02) * (1 - face) + (0.86 + sand * 0.03 + pore * 0.06) * face
    save("brick", alb, h, rough, T, 1.0)


def stone():
    """Ashlar: big cut stone blocks in courses of different heights. Tile 2.4 m."""
    s = 300
    T = 2.4
    r = np.random.default_rng(s)
    hs = r.uniform(0.75, 1.25, 6)
    bounds = np.concatenate([[0.0], np.cumsum(hs / hs.sum())])
    ci = np.clip(np.searchsorted(bounds, V[:, 0], side="right") - 1, 0, 5)  # course per pixel row
    y0 = bounds[ci][:, None]
    y1 = bounds[ci + 1][:, None]
    fy = np.broadcast_to((V[:, :1] - y0) / (y1 - y0), (N, N))
    ch = np.broadcast_to((y1 - y0) * T * 1000, (N, N))  # course height in mm
    dl = np.zeros((N, N), f32)  # tile units from the block's left end
    dr = np.zeros((N, N), f32)  # ... and from its right end
    bid = np.zeros((N, N), np.int32)
    for c in range(6):
        lens = []
        while sum(lens) < 1.0:
            lens.append(r.uniform(0.2, 0.42))
        lens = np.array(lens) / sum(lens)
        cuts = np.concatenate([[0.0], np.cumsum(lens)])
        sh = r.uniform(0, 1)
        rows_c = ci == c
        u = np.mod(U[rows_c] - sh, 1.0)
        k = np.clip(np.searchsorted(cuts, u, side="right") - 1, 0, len(lens) - 1)
        dl[rows_c] = u - cuts[k]
        dr[rows_c] = cuts[k + 1] - u
        bid[rows_c] = c * 31 + k
    lx = dl + dr  # block length
    px = (dl - lx * 0.5) * T * 1000  # mm from the block centre
    py = (fy - 0.5) * ch
    hx = lx * T * 1000 * 0.5 - 5.0
    hy = ch * 0.5 - 5.0
    wob = noise(120, s + 1) * 1.0 + noise(400, s + 2) * 0.5
    e = -rounded_rect(px, py, hx, hy, 4.0) + wob
    face = sstep(-0.6, 0.6, e)
    pillow = 1.6 * (1 - (np.abs(px) / np.maximum(hx, 1)) ** 4) * (1 - (np.abs(py) / np.maximum(hy, 1)) ** 4)
    way = hash01(bid, 9)
    tooled = np.where(hash01(bid, 10) < 0.5, noise(150, s + 3, 5.0, 0.8), noise(150, s + 4, 5.0, 2.3)) * 0.34
    pecked = -sstep(0.9, 1.8, noise(170, s + 13)) * 0.9 + noise(60, s + 14) * 0.25
    rubbed = noise(24, s + 15) * 0.3
    chisel = np.where(way < 0.3, tooled, np.where(way < 0.62, pecked, rubbed)) + noise(700, s + 5) * 0.1
    chisel = np.where((e < 24.0) & (way < 0.62), noise(330, s + 16, 3.0, 0.8) * 0.12, chisel)  # a smooth margin round it
    f1, _, pidx = worley(300, s + 6)
    pit = (1 - sstep(0.04, 0.14, f1)) * (hash01(pidx, 1) < 0.35)
    bevel = -7.0 * (1 - sstep(-0.5, 9.0, e))  # chamfered arrises
    knock = sstep(11.0, 2.0, e) * sstep(1.1, 1.8, noise(44, s + 17) + 0.3 * noise(180, s + 18))  # arrises knocked off
    g1, _, gi = worley(120, s + 19)
    fossil = (hash01(gi, 1) < 0.10) * (1 - sstep(0.05, 0.09, np.abs(g1 - 0.26))) * sstep(-0.2, 1.0, noise(6, s + 20))
    stone_h = pillow + chisel - pit * 0.6 + bevel - knock * 3.0 + fossil * 0.4
    mortar_h = -8.0 + noise(900, s + 7) * 0.3
    h = mortar_h * (1 - face) + stone_h * face
    tone = hash01(bid, 3)
    base = mix(rgb(206, 198, 178), rgb(224, 216, 198), tone)
    base = np.where((hash01(bid, 4) < 0.18)[..., None], base * rgb(240, 228, 214) * 1.0, base)
    weather = 1 + noise(24, s + 8, 6.0, np.pi / 2) * 0.018 + noise(5, s + 9) * 0.02
    alb = base * (weather * (1 - pit * 0.3) * (1 + chisel * 0.05))[..., None]
    cloud = fbm(9, 4, s + 21, 0.6)
    alb = mix(alb, alb * rgb(250, 232, 204), sstep(0.0, 2.2, cloud) * (0.2 + 0.5 * hash01(bid, 11)))
    alb = mix(alb, rgb(242, 236, 222), knock * 0.5 + fossil * 0.35)
    run = sstep(0.7, 2.2, noise(70, s + 22, 10.0, np.pi / 2)) * np.clip(1.1 - fy * 1.1, 0, 1)
    alb *= (1 - run * 0.10)[..., None]
    alb *= (0.86 + 0.14 * sstep(0, 7, e))[..., None]
    moss = sstep(0.7, 1.6, noise(9, s + 23)) * sstep(12.0, 0.0, e + noise(130, s + 24) * 4.0)
    alb = mix(alb, rgb(128, 138, 92), moss * 0.45)
    mortar = rgb(196, 190, 176) * (0.95 + noise(900, s + 10) * 0.03)[..., None]
    mortar = mix(mortar, rgb(118, 126, 84), sstep(0.7, 1.6, noise(9, s + 23)) * 0.6)
    alb = mix(mortar, alb, face)
    rough = (0.94) * (1 - face) + (0.82 + chisel * 0.04) * face
    save("stone", alb, h, rough, T, 1.0)


def siding():
    """Painted clapboard for houses (tinted per house): brush marks along the boards, grain that shows through, every
    board a shade of its own, paint that cracks and flakes along the lower edges and round the nails. Tile 2.4 m: 16 boards."""
    s = 400
    T = 2.4
    mm = T * 1000
    rows = 16
    ry = V * rows
    row = np.floor(ry).astype(np.int32)
    b = ry - row  # 0 at the top of a board, 1 at its bottom edge
    bm = mm / rows  # 150 mm
    j = hash01(row, 1)
    j2 = np.mod(j + 0.38 + 0.24 * hash01(row, 7), 1.0)
    first = np.mod(U - j, 1.0) < np.mod(j2 - j, 1.0)
    bid = row * 2 + first
    edge = 0.955 + noise(90, s + 9, 5.0, 0.0) * 0.004
    wedge = b * 9.0 - 2.2 * sstep(edge, 1.0, b)
    lap = 1 - sstep(0.0, 0.11, b)  # in the shadow of the board above
    jd = np.minimum(wrap_dist(U - j), wrap_dist(U - j2)) * mm
    joint = 1 - sstep(0.0, 1.0, jd - 0.8)
    grain = noise(330, s + 1, 22.0, 0.0)
    ring = noise(26, s + 2, 7.0, 0.0) * 2.2 + hash01(bid, 5) * 9 + b * 5.0
    late = sstep(0.72, 0.98, np.abs(np.mod(ring, 1.0) * 2 - 1))  # the hard lines of the wood, through the paint
    brush = noise(760, s + 3, 30.0, 0.0)
    nu = np.mod(U * 6 + hash01(row, 2), 1.0)
    nd = np.hypot((nu - 0.5) * (mm / 6), (b - 0.82) * bm)
    nail = 1 - sstep(1.8, 2.8, nd)
    # flaking: along the lower edge and at the boards' ends, longer than high, only on some boards
    worn = (hash01(bid, 3) < 0.13) * 1.0
    low = sstep(0.72, 0.98, b) + sstep(70.0, 6.0, jd) * 0.8
    fl = noise(150, s + 4, 5.0, 0.0) + 0.5 * noise(420, s + 6, 3.0, 0.0)
    flake = sstep(1.55, 1.75, fl * 0.85 + low * 1.15) * worn * (b > 0.14)
    lift = (sstep(1.3, 1.55, fl * 0.85 + low * 1.15) * worn * (b > 0.14) - flake).clip(0, 1)  # paint curling round it
    split = (1 - sstep(0.0, 0.05, np.abs(noise(46, s + 8, 16.0, 0.0)))) * sstep(1.0, 1.5, noise(9, s + 10, 3.0, 0.0)) * worn
    macro = fbm(3, 3, s + 5)
    h = wedge + grain * 0.05 + late * 0.16 + brush * 0.03 - joint * 1.4 + nail * 0.25 - flake * 0.5 + lift * 0.25 - split * 0.35
    paint = rgb(241, 239, 233) * (0.965 + 0.05 * (hash01(bid, 6) - 0.5) + macro * 0.018 + brush * 0.010 + late * 0.012)[..., None]
    wood = rgb(158, 144, 122) * (0.95 + grain * 0.07 - late * 0.12)[..., None]
    alb = mix(paint, wood, flake * 0.85)
    alb *= (1 - lift * 0.03 - split * 0.22)[..., None]
    alb = mix(alb, alb * rgb(228, 214, 192), sstep(26.0, 4.0, nd) * sstep(0.80, 0.86, b) * (hash01(row, 8) < 0.4) * 0.5)  # rust below a nail
    alb *= (1 - lap * 0.30 - joint * 0.40 - nail * 0.10)[..., None]
    alb *= (0.98 + 0.03 * sstep(0.8, 0.95, b) - 0.02 * b)[..., None]
    rough = 0.50 + macro * 0.04 + brush * 0.02 + flake * 0.38 + lap * 0.05
    save("siding", alb, h, rough, T, 1.2)


def glass():
    """Office curtain wall: 1.5 m glass panels, an opaque spandrel band at every floor slab, aluminium mullions; behind
    the glass blinds, somebody's plant, a lamp, a chair pushed against the window. Tile 6 m = 4 panels x 2 storeys, so
    floors line up with the 3 m storeys of the city (V = 0 is a floor line)."""
    s = 500
    T = 6.0
    mm = T * 1000
    pu = U * 4
    pv = V * 2
    pan = np.floor(pu).astype(np.int32) + 4 * np.floor(pv).astype(np.int32)
    fu = pu - np.floor(pu)
    vv = pv - np.floor(pv)  # 0 = just under the ceiling, 1 = the floor
    du = wrap_dist(fu) * (mm / 4)  # mm from a mullion's centre line
    vis0, vis1 = 0.1, 0.72
    spand = (vv < vis0) | (vv > vis1)
    dt = np.minimum(np.abs(vv - vis0), np.abs(vv - vis1)) * (mm / 2)
    mull = 1 - sstep(28.0, 31.0, du)
    tran = 1 - sstep(24.0, 27.0, dt)
    frame = np.maximum(mull, tran)
    x, y = (fu - 0.5) * mm / 4, (vis1 - vv) * mm / 2  # mm from a panel's middle, and up from its lower edge
    high = np.clip(1 - (vv - vis0) / (vis1 - vis0), 0, 1)
    # the room: dark, a pale ceiling with its lamps, a floor
    room = ramp(high, (0.0, (24, 36, 44)), (0.45, (30, 46, 58)), (0.86, (42, 62, 76)), (0.88, (92, 112, 124)), (1.0, (112, 134, 146)))
    room = room * (0.82 + 0.36 * hash01(pan, 2))[..., None]
    tube = (np.abs(np.mod(x + 200, 620) - 310) < 190) * (np.abs(high - 0.945) < 0.013)
    room = mix(room, rgb(226, 236, 236), tube * 0.8 * (hash01(pan, 11) < 0.7))
    ink = rgb(16, 24, 30)
    kind = np.array([1, 0, 2, 0, 3, 0, 1, 4])[pan]
    shape = np.zeros((N, N), f32)
    blob = lambda d: sstep(6.0, -6.0, d)
    # a plant in a pot
    leaves = np.minimum.reduce([np.hypot((x - 380 - 62 * np.sin(a) * k) / 1.0, (y - 430 - 190 * k * np.cos(a * 0.7)) / 1.7) - 52 for a in np.linspace(-1.9, 1.9, 7) for k in (0.55, 1.0)])
    shape = np.where(kind == 1, np.maximum(blob(leaves), blob(rounded_rect(x - 380, y - 130, 90, 140, 20))), shape)
    # the back of a chair, and a screen
    shape = np.where(kind == 2, np.maximum.reduce([blob(rounded_rect(x + 300, y - 420, 190, 260, 60)), blob(np.maximum(np.abs(x + 300) - 26, y - 200)), blob(rounded_rect(x - 330, y - 520, 270, 165, 14)), blob(np.maximum(np.abs(x - 330) - 30, np.abs(y - 180) - 190))]), shape)
    # binders on the sill
    bi = np.floor((x + 700) / 84).astype(np.int32)
    tall = 230 + 90 * hash01(bi + pan * 40, 1)
    shape = np.where((kind == 3) & (x > -560) & (x < 120), blob(np.maximum(np.abs(np.mod(x + 700, 84) - 42) - 36, y - tall)) * 0.9, shape)
    # somebody who stands there with a cup and looks down at the movers
    shape = np.where(kind == 4, np.maximum.reduce([blob(np.hypot(x + 60, (y - 1290) / 1.12) - 104), blob(rounded_rect(x + 60, y - 740, 215, 440, 130)), blob(rounded_rect(x - 150, y - 960, 60, 60, 12))]), shape)
    room = mix(room, ink, shape * 0.62)
    # blinds, let down to different heights
    blind_to = vis0 + 0.05 + hash01(pan, 3) * 0.5
    slat = np.mod(V * mm, 50.0) / 50.0
    blind = ((hash01(pan, 4) < 0.55) & (vv > vis0) & (vv < blind_to)).astype(f32)
    rail = blind * (blind_to - vv < 0.012)
    cord = (hash01(pan, 4) < 0.55) * (1 - sstep(4.0, 8.0, np.abs(x - 560))) * (vv < vis1 - 0.12) * (vv > vis0)
    bc = ramp(slat, (0.0, (120, 130, 134)), (0.25, (186, 194, 196)), (0.8, (206, 212, 212)), (1.0, (96, 106, 112)))
    room = mix(room, bc, blind * 0.72)
    room = mix(room, rgb(206, 212, 212), rail * 0.8)
    room = mix(room, rgb(196, 204, 204), cord * 0.5)
    # the glass in front: tinted, with the sky in it, every pane set a little differently
    lean = hash01(pan, 1) - 0.5
    g = mix(room, ramp(np.clip(high * 0.75 + lean * 0.5 + 0.12 + noise(7, s + 3) * 0.03, 0, 1), (0, (34, 62, 80)), (1, (92, 132, 162))), 0.55)
    # two diagonal highlight streaks, the cartoon way of saying "glass"
    diag = fu * 0.9 + (vv - vis0) / (vis1 - vis0) * 0.6 + hash01(pan, 7) * 0.3
    streak = (1 - sstep(0.0, 0.05, np.abs(diag - 0.75))) + 0.7 * (1 - sstep(0.0, 0.018, np.abs(diag - 0.88)))
    g = mix(g, rgb(160, 196, 222), np.clip(streak, 0, 1) * 0.20)
    run = sstep(0.8, 2.4, noise(150, s + 4, 14.0, np.pi / 2)) * sstep(0.35, 0.0, high)
    g = mix(g, rgb(120, 132, 136), run * 0.16)
    # spandrel: dark enamel with a fine frit dot pattern, streaked by the rain
    dots = 1 - sstep(4.0, 6.0, np.hypot(np.mod(U * mm, 46.875) - 23.4, np.mod(V * mm, 46.875) - 23.4))
    sp = rgb(46, 57, 68) * (1 + dots * 0.30 + (hash01(pan, 9) - 0.5) * 0.10)[..., None]
    sp = mix(sp, rgb(92, 100, 104), sstep(0.6, 2.4, noise(120, s + 5, 12.0, np.pi / 2)) * 0.22)
    alu = rgb(184, 190, 196) * (0.95 + noise(600, s + 1, 20.0, np.pi / 2) * 0.03)[..., None]
    alb = np.where(spand[..., None], sp, g)
    shade = np.exp(-np.maximum(np.minimum(du - 31.0, dt - 27.0), 0) / 30.0) * (1 - frame)
    alb = alb * (1 - 0.35 * shade)[..., None]
    alb = mix(alb, alu, frame)
    gasket = np.maximum((1 - sstep(1.5, 4.0, np.abs(du - 29.5))) * (dt > 26), (1 - sstep(1.5, 4.0, np.abs(dt - 25.5))) * (du > 30))
    alb = mix(alb, rgb(24, 26, 28), gasket * 0.7)
    groove = (1 - sstep(1.0, 2.5, du)) * mull
    bolt = (1 - sstep(7.0, 9.0, np.hypot(du, dt - 0.0))) * frame
    alb = mix(alb, rgb(120, 126, 132), np.clip(groove + bolt, 0, 1) * 0.6)
    h = frame * 22.0 - groove * 3.0 + bolt * 2.0 + (lean * x / 750.0 * 1.2 + noise(3, s + 2) * 0.4) * (1 - frame)
    rough = np.where(spand, 0.35, 0.05 + 0.03 * hash01(pan, 6) + run * 0.1)
    rough = rough * (1 - frame) + 0.4 * frame
    save("glass", alb, h, rough, T, 1.0)


def metal():
    """Corrugated, galvanised steel: crystals of zinc, screws with rubber washers, sheets that overlap, a dent here and
    there, rust that starts at a screw and runs. Tile 2 m."""
    s = 600
    T = 2.0
    mm = T * 1000
    ribs = 26
    prof = 0.5 - 0.5 * np.cos(2 * np.pi * U * ribs)
    dent = noise(5, s + 1) * 0.5
    d1, _, di = worley(9, s + 11)
    dr = 0.10 + 0.14 * hash01(di, 2)
    ding = (hash01(di, 1) < 0.22) * np.clip(1 - (d1 / dr) ** 2, 0, 1) ** 2
    # zinc: big crystals, each split into feathers of its own direction
    wob = noise(260, s + 12) * 0.05
    f1, f2, cid = worley(62, s + 2)
    ca = hash01(cid, 3) * np.pi
    feather = np.sin((U * np.cos(ca) + V * np.sin(ca)) * N * 0.55 + wob * 40) * 0.5 + 0.5
    spangle = (hash01(cid, 1) - 0.5) + (feather - 0.5) * 0.35 * (hash01(cid, 4) > 0.35)
    rim = 1 - sstep(0.0, 0.05, f2 - f1)
    # screws in every second valley, on purlin lines every metre
    rib_i = np.floor(U * ribs + 0.5).astype(np.int32)
    vx = (U * ribs + 0.5 - rib_i - 0.5) * (mm / ribs)
    line_d = np.abs(np.mod(V, 0.5) - 0.25) * mm
    sd = np.hypot(vx, line_d)
    on = (rib_i % 2 == 0)
    head = (1 - sstep(4.5, 5.5, sd)) * on
    slot = (1 - sstep(0.7, 1.2, np.abs(vx * 0.8 + (np.mod(V, 0.5) - 0.25) * mm * 0.6))) * head
    washer = (1 - sstep(8.5, 9.5, sd)) * on
    seam = 1 - sstep(0.5, 1.5, np.minimum(wrap_dist(U - 0.25 / ribs), wrap_dist(U - 0.5 - 0.25 / ribs)) * mm)
    lap = np.clip(1 - np.mod(V - 0.27, 0.5) * mm / 14.0, 0, 1)  # the next sheet begins just below the screws
    # rust running down from some screws
    sid = np.mod(rib_i, ribs) * 13 + np.floor(V * 2).astype(np.int32)
    below = np.mod(V, 0.5) - 0.25
    sick = (hash01(sid, 3) < 0.34) * on
    ln = 0.05 + hash01(sid, 4) * 0.17
    wander = noise(24, s + 3, 5.0, np.pi / 2) * 1.6
    wide = 3.2 + 3.5 * np.clip(below / ln, 0, 1)
    run = sick * (below > 0) * np.exp(-((vx + wander) / wide) ** 2) * np.clip(1 - below / ln, 0, 1) ** 0.8
    run *= 0.75 + 0.25 * noise(300, s + 13, 16.0, np.pi / 2).clip(-1.5, 1.5)
    ringr = sick * np.exp(-((sd - 9.0) / 5.0) ** 2) * (0.8 + 0.2 * noise(500, s + 14))
    rust = np.clip(run * 0.9 + ringr, 0, 1)
    macro = fbm(3, 4, s + 5)
    drip = noise(70, s + 15, 12.0, np.pi / 2)
    h = prof * 18.0 + dent - ding * 9.0 + washer * 1.2 + head * 2.6 - slot * 1.2 - seam * 0.8 + lap * 1.0 + spangle * 0.05
    base = rgb(181, 186, 191) * (1 + spangle * 0.10 + rim * 0.03 + macro * 0.03 + drip * 0.012)[..., None]
    base *= (0.91 + 0.09 * prof)[..., None]  # the valleys collect a little dirt
    alb = mix(base, rgb(70, 72, 74), washer * 0.75)
    alb = mix(alb, rgb(150, 154, 158), head)
    alb = mix(alb, rgb(70, 72, 76), slot)
    alb = mix(alb, ramp(rust, (0, (196, 140, 92)), (0.5, (164, 96, 50)), (1, (118, 62, 32))), sstep(0.03, 0.55, rust) * 0.8)
    alb = mix(alb, alb * 0.55, np.clip(seam, 0, 1))
    alb *= (1 - 0.22 * sstep(0.0, 0.7, lap) * (np.mod(V - 0.27, 0.5) * mm < 3.0))[..., None]
    rough = 0.38 + spangle * 0.12 + macro * 0.03 + rust * 0.4 + head * 0.1 + washer * 0.3
    save("metal", alb, h, rough, T, 1.0)


def shingles():
    """Asphalt roof shingles (3-tab), neutral so roofs can be tinted. Tile 2 m: 14 courses."""
    s = 700
    T = 2.0
    mm = T * 1000
    rows = 14
    ry = V * rows
    row = np.floor(ry).astype(np.int32)
    b = ry - row
    tabs = 6
    tx = U * tabs + hash01(row, 1)
    tab = np.floor(tx).astype(np.int32)
    a = tx - tab
    tid = row * 17 + np.mod(tab, tabs)
    slot = (1 - sstep(2.5, 4.0, wrap_dist(a) * (mm / tabs))) * sstep(0.02, 0.1, b)
    lap = 1 - sstep(0.0, 0.14, b)
    gran = noise(1100, s + 2)
    f1, _, gid = worley(650, s + 3)
    pal = np.array([(66, 64, 62), (104, 98, 92), (132, 126, 118), (156, 150, 142), (118, 92, 74)], f32) / 255
    gpick = np.searchsorted(np.array([0.3, 0.62, 0.86, 0.95], f32), hash01(gid, 1))
    gcol = pal[gpick]
    tone = (0.9 + 0.2 * hash01(tid, 2))[..., None]
    alb = gcol * tone * (1 + gran * 0.05)[..., None]
    alb = alb * (1 - lap * 0.45)[..., None] * (1 - slot * 0.55)[..., None]
    bare = sstep(0.86, 1.0, b + noise(60, s + 5) * 0.03) * sstep(0.2, 1.4, noise(30, s + 6)) + sstep(1.9, 2.5, noise(50, s + 7)) * 0.7
    alb = mix(alb, rgb(58, 55, 52), bare.clip(0, 1) * 0.55)
    alga = sstep(0.4, 1.8, noise(16, s + 8, 7.0, np.pi / 2))
    alb = mix(alb, alb * rgb(196, 208, 190), alga * 0.45)
    lifted = (hash01(tid, 5) < 0.07) * sstep(0.35, 1.0, b)
    h = b * 3.0 + lifted * 2.5 - 1.2 * sstep(0.94, 1.0, b) - bare.clip(0, 1) * 0.4 + (1 - f1) * 0.35 + gran * 0.08 - slot * 2.0
    rough = 0.92 + gran * 0.02
    save("shingles", alb, h, rough, T, 1.2)


# ------------------------------------------------------------------ ground
def concrete():
    """Cast concrete: the sweeps of the float, lime in clouds, bug holes, stones just under the skin, hairlines. Tile 3 m."""
    s = 800
    macro = fbm(5, 5, s, 0.62)
    t1, l1, r1 = stamps(420, s + 20, 0.30, 0.085, 0.05, None, 0.5)
    sand = noise(900, s + 7)
    f1, _, idx = worley(420, s + 8)
    rad = 0.08 + 0.18 * hash01(idx, 2)
    pit = (1 - sstep(rad * 0.6, rad, f1)) * (hash01(idx, 1) < 0.16)
    b1, _, bi = worley(74, s + 18)
    big = 0.05 + 0.09 * hash01(bi, 2) ** 2
    hole = (1 - sstep(big * 0.7, big, b1)) * (hash01(bi, 1) < 0.13)
    f2, _, gid = worley(620, s + 9)
    grain = (1 - sstep(0.2, 0.34, f2)) * (hash01(gid, 3) < 0.5)
    g1, _, gi = worley(190, s + 19)
    gr = 0.16 + 0.22 * hash01(gi, 2)
    peb = (1 - sstep(gr * 0.75, gr, g1 + noise(420, s + 21) * 0.03)) * (hash01(gi, 1) < 0.30) * sstep(-0.3, 1.2, noise(6, s + 22))
    pcol = np.array([(150, 148, 143), (192, 188, 178), (128, 127, 126), (176, 160, 140), (158, 164, 168)], f32) / 255
    gc = pcol[np.searchsorted(np.array([0.3, 0.55, 0.75, 0.9], f32), hash01(gid, 1))]
    pc = pcol[np.searchsorted(np.array([0.3, 0.55, 0.75, 0.9], f32), hash01(gi, 4))]
    lime = sstep(0.5, 1.7, fbm(7, 4, s + 23, 0.62))
    crack = cracks(4, s + 24, 1.6, 0.30)
    fine = noise(240, s + 25, 14.0, 0.6) * sstep(0.5, 0.8, t1)
    h = macro * 0.4 + (l1 - 0.5) * 0.55 + r1 * 0.28 + sand * 0.05 + fine * 0.03 - pit * 1.1 - hole * 2.6 + grain * 0.12 + peb * 0.28 - crack * 1.0
    t = 0.5 + macro * 0.085 + (t1 - 0.5) * 0.17 + (l1 - 0.5) * 0.06 + r1 * 0.09 + sand * 0.03 + fine * 0.02
    alb = ramp(t, (0.0, (133, 132, 130)), (0.5, (168, 167, 164)), (1.0, (202, 201, 196)))
    alb = mix(alb, rgb(206, 205, 200), lime * 0.28)
    alb = mix(alb, gc, grain * 0.3)
    alb = mix(alb, pc, peb * 0.5)
    alb *= (1 - pit * 0.36 - hole * 0.45)[..., None]
    alb *= (1 - crack * 0.42)[..., None]
    rough = 0.88 + sand * 0.02 + pit * 0.05 - (t1 - 0.5) * 0.10 - peb * 0.08
    save("concrete", alb, h, rough, 3.0, 1.0)


def paving():
    """Sidewalk slabs, 4 x 4 per tile (60 cm at 2.4 m): stones washed out of the cement, edges worn round and pale, moss
    in the joints, a cracked slab, a broken corner, gum. Tile 2.4 m."""
    s = 900
    T = 2.4
    mm = T * 1000
    n = 4
    sx = U * n
    sy = V * n
    ix = np.floor(sx).astype(np.int32)
    iy = np.floor(sy).astype(np.int32)
    sid = iy * n + ix
    slab = mm / n
    px = (sx - ix - 0.5) * slab
    py = (sy - iy - 0.5) * slab
    wob = noise(120, s + 1) * 0.8 + noise(30, s + 11) * 0.7
    e = -rounded_rect(px, py, slab / 2 - 3.5, slab / 2 - 3.5, 7.0) + wob
    cx, cy = np.where(hash01(sid, 11) < 0.5, -1, 1), np.where(hash01(sid, 12) < 0.5, -1, 1)
    corner = (px * cx + py * cy) / np.sqrt(2) - slab * 0.5 * np.sqrt(2) + 34 + 40 * hash01(sid, 13) + noise(40, s + 12) * 4
    broke = (hash01(sid, 14) < 0.16)
    e = np.where(broke, np.minimum(e, np.abs(corner) - 1.6), e)
    chip_t = broke * (corner > 0)
    face = sstep(-0.6, 0.6, e)
    f1, _, pid = worley(300, s + 2)
    size = 0.22 + 0.2 * hash01(pid, 2)
    peb = (1 - sstep(size * 0.7, size, f1 + noise(500, s + 13) * 0.03)) * (hash01(pid, 3) < 0.75)
    pcol = np.array([(142, 138, 131), (208, 202, 190), (116, 113, 109), (184, 160, 134), (160, 164, 166)], f32) / 255
    pc = pcol[np.searchsorted(np.array([0.34, 0.62, 0.78, 0.92], f32), hash01(pid, 1))]
    washed = sstep(-0.9, 1.0, noise(7, s + 14) + (hash01(sid, 7) - 0.5) * 2.0)
    macro = fbm(3, 4, s + 3)
    mid = fbm(22, 3, s + 15)
    sand = noise(900, s + 4)
    tilt = (hash01(sid, 1) - 0.5) * 2.4 * px / slab + (hash01(sid, 2) - 0.5) * 2.4 * py / slab
    g1, _, gid = worley(26, s + 6)
    gum = (1 - sstep(0.07, 0.085, g1 + noise(150, s + 16) * 0.006)) * (hash01(gid, 1) < 0.018)
    crk_on = hash01(sid, 3) < 0.15
    cr = noise(5, s + 7) + noise(40, s + 17) * 0.03
    crack = (1 - sstep(0.0, 0.014, np.abs(cr))) * crk_on * sstep(2, 8, e)
    slab_h = tilt + macro * 0.3 + mid * 0.12 + peb * (0.25 + 0.55 * washed) + sand * 0.06 - 4.5 * (1 - sstep(-0.5, 7.0, e)) - crack * 1.8 + gum * 0.6 - chip_t * 1.4
    moss = sstep(0.1, 1.1, noise(26, s + 9))
    joint_h = -5.0 + noise(500, s + 8) * 0.5 + moss * 1.6
    h = joint_h * (1 - face) + slab_h * face
    base = ramp(0.5 + macro * 0.12 + mid * 0.06 + sand * 0.05, (0, (164, 158, 146)), (0.5, (194, 188, 176)), (1, (218, 212, 200)))
    warm = (hash01(sid, 5) - 0.5)[..., None]
    base = base * (0.90 + 0.17 * hash01(sid, 4))[..., None] * (1 + warm * rgb(12, 0, -16) * 1.3)
    base = mix(base, pc, peb * (0.18 + 0.42 * washed))
    base = mix(base, rgb(176, 176, 172), gum)
    base *= (1 - crack * 0.55 - chip_t * 0.10)[..., None]
    pale = sstep(1.0, 6.0, e) * (1 - sstep(6.0, 17.0, e + noise(60, s + 18) * 2.5))
    base = mix(base, rgb(222, 216, 204), pale * 0.24)
    base *= (0.80 + 0.20 * sstep(0, 3.5, e))[..., None]
    creep = sstep(13.0, 0.0, e + noise(130, s + 19) * 5.0 + 6.0 * (1 - moss)) * moss
    green = rgb(98, 118, 58) * (0.9 + 0.16 * noise(600, s + 20))[..., None]
    base = mix(base, green, creep * 0.55)
    jc = mix(rgb(92, 87, 78), rgb(84, 104, 52), moss * 0.85) * (0.9 + 0.12 * noise(600, s + 10))[..., None]
    alb = mix(jc, base, face)
    rough = 0.95 * (1 - face) + (0.86 - gum * 0.2 + sand * 0.02 - peb * washed * 0.12) * face
    save("paving", alb, h, rough, T, 1.0)


def asphalt():
    """Road asphalt: grit of all sizes in a dark binder, the same all over. What the wheels, the frost
    and the road crew have done to a street gets laid on it one by one (scripts/tarmac.gd): in here
    it would come back every six metres. Tile 6 m."""
    s = 1000
    T = 6.0
    macro = fbm(9, 4, s + 1, 0.6)
    f1, _, sid = worley(430, s + 3)
    size = 0.2 + 0.16 * hash01(sid, 3)
    stone = (1 - sstep(size * 0.7, size * 1.12, f1)) * (hash01(sid, 4) < 0.78)
    scol = np.array([(142, 143, 146), (176, 175, 172), (112, 111, 112), (158, 148, 138), (128, 134, 146)], f32) / 255
    sc = scol[np.searchsorted(np.array([0.4, 0.62, 0.8, 0.92], f32), hash01(sid, 1))]
    f2, _, gid = worley(900, s + 4)
    grit = (1 - sstep(0.2, 0.36, f2)) * (hash01(gid, 2) < 0.7)
    fine = noise(1000, s + 5)
    lump = noise(190, s + 8)
    base = rgb(56, 57, 61) * (1 + macro * 0.035 + fine * 0.05 + lump * 0.025)[..., None]
    alb = mix(base, sc, stone * (0.5 + 0.12 * lump.clip(-1, 1)) * 0.92)
    alb = mix(alb, rgb(118, 117, 115), grit * 0.34)
    pit = sstep(1.5, 2.3, noise(330, s + 9))
    alb = mix(alb, rgb(26, 26, 28), pit * 0.7)
    h = stone * (1 - f1 / size.clip(0.05)).clip(0, 1) * 1.5 + grit * 0.45 + fine * 0.16 + lump * 0.16 - pit * 0.9
    rough = 0.9 - stone * 0.13 + pit * 0.05
    save("asphalt", alb, h, rough, T, 1.0)


def grass():
    """Lawn from above: every blade drawn, the ones at the bottom first and in the dark, clover, daisies, straw. Tile 3 m."""
    s = 1100
    r = np.random.default_rng(s)
    S = 2 * N
    cimg = Image.new("L", (S, S), 0)  # how light a blade is
    himg = Image.new("L", (S, S), 0)  # how high
    wimg = Image.new("L", (S, S), 128)  # which one (for its colour)
    cd, hd, wd = ImageDraw.Draw(cimg), ImageDraw.Draw(himg), ImageDraw.Draw(wimg)
    flow = box_down(noise(5, s + 1), 64)  # the way they lie, from patch to patch
    count = 78000
    for q in range(count):
        z = q / count
        x, y = r.uniform(0, S, 2)
        a = flow[int(y) * 64 // S, int(x) * 64 // S] * 0.9 + r.normal(0, 1.0) + (np.pi if r.uniform() < 0.3 else 0.0)
        ln = r.uniform(34, 78) * (1.12 - 0.25 * z)
        w = r.uniform(4.0, 7.5)
        turn = r.normal(0, 0.45)
        x1, y1 = x + np.cos(a) * ln * 0.55, y + np.sin(a) * ln * 0.55
        x2, y2 = x1 + np.cos(a + turn) * ln * 0.45, y1 + np.sin(a + turn) * ln * 0.45
        px, py = -np.sin(a) * w / 2, np.cos(a) * w / 2
        mx, my = -np.sin(a + turn) * w * 0.42, np.cos(a + turn) * w * 0.42
        lo = [(x - px, y - py), (x + px, y + py), (x1 + mx, y1 + my), (x1 - mx, y1 - my)]
        hi = [(x1 + mx, y1 + my), (x2, y2), (x1 - mx, y1 - my)]
        shade = 40 + 150 * z ** 0.8 + r.normal(0, 14)
        c0, c1 = int(np.clip(shade * 0.80, 5, 255)), int(np.clip(shade * 1.12 + 10, 5, 255))
        h0, h1 = int(30 + 150 * z), int(60 + 180 * z)
        who = int(r.integers(0, 256))
        for ox in ((0,) if 90 < x < S - 90 else (-S, 0, S)):
            for oy in ((0,) if 90 < y < S - 90 else (-S, 0, S)):
                A = [(u + ox, v + oy) for u, v in lo]
                B = [(u + ox, v + oy) for u, v in hi]
                cd.polygon(A, fill=c0); cd.polygon(B, fill=c1)
                hd.polygon(A, fill=h0); hd.polygon(B, fill=h1)
                wd.polygon(A, fill=who); wd.polygon(B, fill=who)
    small = lambda im: np.asarray(im, f32).reshape(N, 2, N, 2).mean(axis=(1, 3)) / 255.0
    lt, hi, who = small(cimg), small(himg), small(wimg)
    dry = sstep(0.9, 2.0, noise(7, s + 3)) * 0.7
    lush = sstep(0.2, 1.8, noise(5, s + 8))
    f1, _, cid = worley(120, s + 4)
    zone = sstep(1.1, 1.7, noise(6, s + 5) + noise(30, s + 9) * 0.25)
    clover = zone * (1 - sstep(0.40, 0.52, f1)) * (hash01(cid, 2) < 0.8)
    d1, _, did = worley(40, s + 6)
    here = hash01(did, 1) < 0.045
    daisy = here * (1 - sstep(0.085, 0.10, d1))
    eye = here * (1 - sstep(0.028, 0.038, d1))
    green = ramp(lt, (0.0, (46, 84, 32)), (0.2, (78, 128, 50)), (0.6, (120, 176, 74)), (1.0, (186, 224, 118)))
    green = mix(green, green * rgb(255, 238, 170) * 1.06, sstep(0.6, 1.0, who) * 0.55)
    green = mix(green, green * rgb(196, 246, 206), sstep(0.35, 0.0, who) * 0.5)
    green = mix(green, green * rgb(206, 240, 196) * 0.98, lush * 0.5)
    straw = ramp(lt, (0, (100, 92, 48)), (0.5, (178, 166, 94)), (1, (226, 216, 146)))
    green = mix(green, straw, np.maximum(dry * 0.45, (who > 0.955) * 0.7))
    leaf = rgb(80, 146, 74) * (0.72 + 0.5 * (1 - f1 / 0.5).clip(0, 1) + 0.2 * (hash01(cid, 3) - 0.5))[..., None]
    alb = mix(green, leaf, clover * 0.9)
    alb = mix(alb, rgb(248, 246, 240), daisy)
    alb = mix(alb, rgb(246, 200, 44), eye)
    h = hi * 9.0 + clover * 3.0 + daisy * 2.5
    rough = 0.88 - hi * 0.10
    save("grass", alb, h, rough, 3.0, 0.6)


# ------------------------------------------------------------------ indoors
def wood_floor():
    """Varnished pine boards: rings, pores, knots, nail holes, scuffs, worn paler where people walk. Tile 2 m (10 boards)."""
    s = 1200
    T = 2.0
    mm = T * 1000
    rows = 10
    ry = V * rows
    row = np.floor(ry).astype(np.int32)
    pv = ry - row  # across the board
    off = np.mod(row * 0.37 + 0.11 * hash01(row, 12), 1.0)
    uu = np.mod(U + off, 1.0)
    split = 0.36 + 0.28 * hash01(row, 13)  # where the board ends and the next one begins
    col = (uu > split).astype(np.int32)
    bl = np.where(col == 0, split, 1 - split) * mm
    pu = np.where(col == 0, uu / split, (uu - split) / (1 - split))  # along the board
    pid = row * 7 + col
    bw = mm / rows
    # growth rings: arches of a flat-sawn board, wobbling along the grain
    wob = noise(5, s + 1, 6.0, 0.0) * 0.7 + noise(22, s + 2, 8.0, 0.0) * 0.16
    al = pu * bl / 1000.0
    cen = (hash01(pid, 1) * 1.4 - 0.2) * bl / 1000.0
    arch = (al - cen) ** 2 * (3.0 + 7.0 * hash01(pid, 2)) * np.where(hash01(pid, 14) < 0.65, 1.0, 0.15)
    dens = 4.0 + 5.0 * hash01(pid, 3)
    ring = pv * dens * np.where(hash01(pid, 15) < 0.5, 1, -1) + arch * dens * 0.35 + wob * 1.1 + hash01(pid, 4) * 40
    knot = np.zeros((N, N), f32)
    eye = np.zeros((N, N), f32)
    for k, share in ((0, 0.42), (1, 0.2)):
        kx, ky = (0.08 + 0.84 * hash01(pid, 20 + k)) * bl, (0.2 + 0.6 * hash01(pid, 22 + k)) * bw
        size = 7.0 + 9.0 * hash01(pid, 24 + k)
        on = hash01(pid, 26 + k) < share
        q = np.hypot((pu * bl - kx) / 1.35, pv * bw - ky) / size + noise(90, s + 30 + k) * 0.05
        w = np.exp(-(np.hypot((pu * bl - kx) / 4.0, pv * bw - ky) / size / 1.3) ** 2) * on
        ring = ring * (1 - w) + q * 1.3 * w
        knot = np.maximum(knot, on * (1 - sstep(0.75, 1.0, q)))
        eye = np.maximum(eye, on * (1 - sstep(0.1, 0.35, q)))
    t = np.mod(ring, 1.0)
    late = sstep(0.25, 0.92, t) * (1 - sstep(0.93, 1.0, t))
    pores = noise(900, s + 8, 16.0, 0.0)
    pore = sstep(1.3, 2.2, -pores)
    fib = noise(520, s + 9, 24.0, 0.0)
    fig = noise(60, s + 10, 0.35, 0.0) * 0.5 + noise(26, s + 11, 4.0, 0.0) * 0.5  # the shimmer across the grain
    tone = np.clip(hash01(pid, 9) + fig * 0.07, 0, 1)
    light = mix(rgb(200, 146, 92), rgb(156, 102, 60), tone)
    dark = mix(rgb(142, 90, 50), rgb(98, 60, 32), tone)
    alb = mix(light, dark, late * 0.72 + pore * 0.3)
    alb *= (1 + fib * 0.035)[..., None]
    alb = mix(alb, rgb(112, 64, 34), knot * 0.6)
    alb = mix(alb, rgb(58, 34, 20), eye * 0.85)
    e = -rounded_rect((pu - 0.5) * bl, (pv - 0.5) * bw, bl / 2 - 0.7, bw / 2 - 0.7, 1.0)
    seam = 1 - sstep(-0.4, 0.8, e)
    nails = [np.hypot(np.abs((pu - 0.5) * bl) - (bl / 2 - 22.0), pv * bw - nv) for nv in (bw * 0.25, bw * 0.75)]
    nail = 1 - sstep(1.2, 1.9, np.minimum.reduce(nails))
    rr = np.random.default_rng(s + 11)
    paths = [(walk(rr, (rr.uniform(), rr.uniform()), 4, rr.uniform(0.002, 0.014), 0.12), rr.uniform(0.6, 1.5)) for _ in range(240)]
    scratch = strokes(paths) * 0.6
    trod = sstep(-0.2, 1.6, noise(4, s + 13, 2.0, 0.0) + 0.25 * noise(40, s + 14, 5.0, 0.0))
    alb = mix(alb, alb * rgb(272, 262, 250), trod * 0.35)
    alb = mix(alb, rgb(30, 18, 10), seam * 0.9)
    alb = mix(alb, rgb(40, 28, 20), nail * 0.8)
    alb *= (1 + scratch * 0.10)[..., None]
    alb *= (0.90 + 0.10 * sstep(0.0, 4.0, e))[..., None]
    cup = ((pv - 0.5) * 2) ** 2 * 0.3
    h = cup + late * 0.14 - pore * 0.12 + knot * 0.12 + (hash01(pid, 16) - 0.5) * 0.5 - seam * 2.0 - nail * 0.6 - scratch * 0.05 - (1 - sstep(0, 1.8, e)) * 0.8
    rough = 0.28 + pore * 0.1 + scratch * 0.3 + seam * 0.5 + 0.04 * noise(12, s + 12) + trod * 0.16
    save("wood", alb, h, rough, T, 1.0)


def tiles():
    """Lobby floor: cream and terracotta tiles by hand, clouds in the glaze, speckles, edges burnt darker in the kiln,
    crazing, chips, a scratch or two. Tile 2.4 m."""
    s = 1300
    T = 2.4
    mm = T * 1000
    n = 8
    tx = np.floor(U * n).astype(np.int32)
    ty = np.floor(V * n).astype(np.int32)
    tid = ty * n + tx
    chk = (tx + ty) % 2
    ts = mm / n
    px = (U * n - tx - 0.5) * ts
    py = (V * n - ty - 0.5) * ts
    out = noise(60, s + 9) * 0.7
    e = -rounded_rect(px, py, ts / 2 - 3.0, ts / 2 - 3.0, 4.0) + out
    face = sstep(-0.5, 0.5, e)
    wav = noise(14, s + 1) * 0.10 + (hash01(tid, 1) - 0.5) * 0.8 * px / ts + (hash01(tid, 2) - 0.5) * 0.8 * py / ts
    cx = np.where(hash01(tid, 3) < 0.5, -1, 1)
    cy = np.where(hash01(tid, 4) < 0.5, -1, 1)
    dc = np.hypot(px - cx * ts / 2, py - cy * ts / 2)
    chip = (hash01(tid, 5) < 0.10) * (1 - sstep(8.0, 11.0, dc + noise(200, s + 2) * 3.0))
    f1, f2, _ = worley(110, s + 3)
    craze = (1 - sstep(0.0, 0.03, f2 - f1)) * (chk == 0) * (hash01(tid, 6) < 0.6) * sstep(-0.6, 0.8, noise(9, s + 10))
    cloud = noise(22, s + 4) * 0.6 + noise(60, s + 11) * 0.4
    p1, _, pi = worley(300, s + 12)
    fleck = (1 - sstep(0.12, 0.26, p1)) * (hash01(pi, 1) < 0.16)
    kiln = np.exp(-(e / 14.0).clip(0, 9)) * 0.9
    cream = ramp(0.5 + cloud * 0.14 + (hash01(tid, 7) - 0.5) * 0.5, (0, (216, 200, 168)), (0.5, (234, 224, 200)), (1, (244, 238, 222)))
    terra = ramp(0.5 + cloud * 0.17 + (hash01(tid, 8) - 0.5) * 0.7, (0, (144, 66, 44)), (0.5, (174, 88, 60)), (1, (200, 114, 80)))
    glaze = np.where((chk == 0)[..., None], cream * (1 - kiln * 0.09)[..., None], terra * (1 - kiln * 0.20)[..., None])
    glaze = mix(glaze, np.where((chk == 0)[..., None], rgb(168, 140, 104), rgb(112, 50, 34)), fleck * 0.55)
    glaze *= (1 - craze * 0.13)[..., None]
    glaze = mix(glaze, rgb(196, 150, 118) * (0.95 + noise(500, s + 13) * 0.05)[..., None], chip)
    rr = np.random.default_rng(s + 14)
    scr = strokes([(walk(rr, (rr.uniform(), rr.uniform()), 5, rr.uniform(0.004, 0.02), 0.12), rr.uniform(0.5, 1.1)) for _ in range(90)])
    glaze = mix(glaze, glaze * 1.12, scr * 0.5)
    dirt = sstep(-0.5, 1.5, noise(8, s + 5))
    grout = rgb(150, 144, 132) * (0.9 + 0.06 * noise(800, s + 6) - 0.14 * dirt)[..., None]
    alb = mix(grout, glaze, face)
    h = (wav - chip * 1.8 - fleck * 0.05 - scr * 0.08 - 2.5 * (1 - sstep(-0.3, 3.0, e))) * face + (-2.5 + noise(800, s + 7) * 0.2) * (1 - face)
    rough = (0.16 + noise(10, s + 8) * 0.04 + chip * 0.6 + craze * 0.08 + scr * 0.2) * face + 0.9 * (1 - face)
    save("tiles", alb, h, rough, T, 1.0)


def wallpaper():
    """Retro wallpaper: tone-on-tone flowers in a half-drop, thin stripes, paper grain and roll
    seams. Neutral, tinted per flat. Tile 1.6 m = 3 rolls, 6 x 6 motifs."""
    s = 1400
    T = 1.6
    mm = T * 1000
    n = 6
    gx = U * n
    col = np.floor(gx).astype(np.int32)
    gy = V * n + (col % 2) * 0.5
    fx = gx - col - 0.5
    fy = gy - np.floor(gy) - 0.5
    cell = mm / n  # 267 mm
    x = fx * cell
    y = fy * cell
    rr = np.hypot(x, y)
    ang = np.arctan2(y, x)
    petal_r = 34 + 22 * np.abs(np.cos(2 * ang))  # four petals
    flower = sstep(1.0, -1.0, rr - petal_r)
    inner = sstep(1.0, -1.0, rr - (petal_r - 9))
    eye = sstep(1.0, -1.0, rr - 9)
    vein = (1 - sstep(0.6, 1.4, np.abs(np.sin(2 * ang)) * rr)) * (rr > 12) * (rr < 44)
    side = 26.0 * np.sin(np.pi * 2 * y / cell)  # a stem that winds from flower to flower down the paper
    stem = (1 - sstep(1.2, 2.2, np.abs(x - side) * 0.8)) * (1 - flower)
    leaf = np.zeros((N, N), f32)
    for ly, sg in ((-0.31, 1), (-0.19, -1), (0.19, 1), (0.31, -1)):
        yy = np.mod(y / cell - ly + 0.5, 1.0) * cell - 0.5 * cell
        xx = x - 26.0 * np.sin(np.pi * 2 * ly)
        lu = (xx * sg * 0.80 - yy * 0.60) / 34.0
        lv = (xx * sg * 0.60 + yy * 0.80)
        w = 9.5 * np.clip(1 - (2 * lu - 1) ** 2, 0, 1) ** 0.8
        leaf = np.maximum(leaf, sstep(0.8, -0.8, np.abs(lv) - w) * (lu > 0) * (lu < 1) - 0.5 * (1 - sstep(0.4, 1.2, np.abs(lv))) * (lu > 0.05) * (lu < 0.9))
    leaf = leaf.clip(0, 1) * (1 - flower)
    # little dots between the flowers, on a thin double line along every column edge
    edge_d = (0.5 - np.abs(fx)) * cell
    dot = sstep(1.0, -1.0, np.hypot(edge_d, (np.abs(fy) - 0.25) * cell) - 5.0)
    stripe = 1 - sstep(0.5, 1.1, np.abs(edge_d - 11.0))
    paper = noise(1200, s + 1) * 0.6 + noise(300, s + 2, 4.0, np.pi / 2) * 0.4
    fade = noise(3, s + 3)
    seam = 1 - sstep(0.3, 0.9, np.minimum.reduce([wrap_dist(U - k / 3.0) for k in range(3)]) * mm)
    base = rgb(228, 224, 210) * (0.985 + paper * 0.012 + fade * 0.01)[..., None]
    motif = rgb(186, 172, 140)
    alb = mix(base, motif, flower * 0.85)
    alb = mix(alb, rgb(236, 230, 214), inner * 0.55)
    alb = mix(alb, rgb(160, 132, 92), eye * 0.9)
    alb = mix(alb, motif, vein * inner * 0.55)
    alb = mix(alb, rgb(190, 182, 152), np.maximum(leaf, stem) * 0.62)
    alb = mix(alb, rgb(196, 184, 156), np.clip(dot + stripe, 0, 1) * 0.7)
    alb *= (1 - seam * 0.12)[..., None]
    h = flower * 0.08 + leaf * 0.05 + eye * 0.05 + paper * 0.02 + seam * 0.06
    rough = 0.78 - flower * 0.12 + paper * 0.02
    save("wallpaper", alb, h, rough, T, 1.0)


def carpet():
    """Deep-pile carpet: tufts, a sunk lattice with a flower where the lines cross, gold bands with a wave in them, and
    the paths people have trodden. Tile 1.2 m."""
    s = 1500
    T = 1.2
    mm = T * 1000
    f1, _, cid = worley(420, s + 1)
    tuft = 1 - np.clip(f1 / 0.75, 0, 1)
    fib = noise(900, s + 2)
    border = ((U < 0.08) | (U > 0.92)).astype(f32)
    da = (U + V) * 6  # diagonal lattice coordinates
    db = (U - V) * 6
    k = mm / (6 * np.sqrt(2))  # mm per lattice unit across a line
    qa, qb = wrap_dist(da), wrap_dist(db)
    lat = np.clip((1 - sstep(4.0, 6.0, qa * k)) + (1 - sstep(4.0, 6.0, qb * k)), 0, 1) * (1 - border)
    x, y = (np.mod(da - 0.5, 1.0) - 0.5) * k, (np.mod(db - 0.5, 1.0) - 0.5) * k
    rr, an = np.hypot(x, y), np.arctan2(y, x)
    star = 1 - sstep(-1.5, 1.5, rr - (15 + 9 * np.cos(an * 4)))
    core = 1 - sstep(-1.0, 1.0, rr - 6.0)
    small = (1 - sstep(-1.0, 1.0, np.hypot(qa, qb) * k - 11.0)) * (1 - border)
    bline = (1 - sstep(2.0, 3.5, np.abs(U - 0.08) * mm)) + (1 - sstep(2.0, 3.5, np.abs(U - 0.92) * mm))
    trod = noise(4, s + 3, 1.5, np.pi / 2) * 0.5 + noise(14, s + 4) * 0.35
    nap = noise(40, s + 5, 2.0, 0.8)  # which way the pile lies
    base = ramp(0.5 + 0.55 * (hash01(cid, 1) - 0.5) + fib * 0.07 + trod * 0.09 + nap * 0.07, (0, (108, 20, 30)), (0.5, (142, 32, 41)), (1, (178, 52, 56)))
    base = base * (0.76 + 0.26 * tuft)[..., None]
    alb = mix(base, base * 0.66, lat)
    yellow = rgb(204, 160, 78) * (0.80 + 0.22 * tuft + 0.12 * (hash01(cid, 2) - 0.5))[..., None]
    alb = mix(alb, yellow, np.maximum(star, small) * (1 - border) * 0.9)
    alb = mix(alb, rgb(120, 26, 34) * (0.8 + 0.2 * tuft)[..., None], core * (1 - border))
    gold = rgb(200, 156, 72) * (0.84 + 0.17 * tuft + fib * 0.03 + 0.12 * (hash01(cid, 2) - 0.5) + trod * 0.03)[..., None]
    bu = (np.minimum(U, 1 - U)) * mm - 48.0  # across a band, from its middle
    wave = 1 - sstep(3.5, 5.5, np.abs(bu - 15.0 * np.sin(V * 2 * np.pi * 9)))
    dots = 1 - sstep(5.0, 7.0, np.hypot(bu + 15.0 * np.sin(V * 2 * np.pi * 9), (np.mod(V * 18 + 0.5, 1.0) - 0.5) * mm / 18))
    alb = mix(alb, gold, border)
    alb = mix(alb, rgb(126, 28, 36) * (0.78 + 0.24 * tuft)[..., None], np.clip(wave + dots, 0, 1) * border)
    alb = mix(alb, rgb(60, 20, 20), np.clip(bline, 0, 1))
    h = tuft * 1.5 + fib * 0.1 - lat * 0.8 - np.clip(bline, 0, 1) * 0.8 + trod * 0.15
    rough = 0.95 + fib * 0.02
    save("carpet", alb, h, rough, T, 1.0)


def fabric():
    """Plain-weave upholstery: round threads going over and under, slubs and fuzz.
    White so sofas and blankets can be tinted. Tile 0.6 m."""
    s = 1600
    T = 0.6
    n = 120
    gx = U * n
    gy = V * n
    i = np.floor(gx).astype(np.int32)
    j = np.floor(gy).astype(np.int32)
    a = gx - i - 0.5
    b = gy - j - 0.5
    tw_w = 0.47 + 0.05 * (hash01(i, 1) - 0.5) + 0.05 * noise(60, s + 1, 12.0, np.pi / 2)
    tw_f = 0.47 + 0.05 * (hash01(j, 2) - 0.5) + 0.05 * noise(60, s + 2, 12.0, 0.0)
    z_warp = 0.35 * np.cos(np.pi * (gy - 0.5 + i))
    z_weft = -0.35 * np.cos(np.pi * (gx - 0.5 + j))
    pw = np.sqrt(np.clip(1 - (a / tw_w) ** 2, 0, 1))
    pf = np.sqrt(np.clip(1 - (b / tw_f) ** 2, 0, 1))
    hw = np.where(pw > 0, z_warp + pw * 0.6, -2.0)
    hf = np.where(pf > 0, z_weft + pf * 0.6, -2.0)
    top = np.maximum(hw, hf)
    is_warp = hw >= hf
    gap = (pw <= 0) & (pf <= 0)
    top = np.where(gap, -1.0, top)
    fuzz = np.where(is_warp, noise(1000, s + 3, 10.0, np.pi / 2), noise(1000, s + 4, 10.0, 0.0))
    shade = np.clip(0.66 + 0.36 * (top + 0.4), 0.62, 1.0)
    base = np.where(is_warp[..., None], rgb(236, 236, 234), rgb(226, 226, 224))
    alb = base * (shade * (1 + fuzz * 0.03) * (1 + noise(260, s + 5, 30.0, 0.0) * 0.022 + noise(260, s + 6, 30.0, np.pi / 2) * 0.022))[..., None]
    h = top * 0.6 + fuzz * 0.03
    rough = 0.9 + fuzz * 0.03
    save("fabric", alb, h, rough, T, 1.0)


def cardboard():
    """Kraft cardboard: the flutes showing through, fibres, creases, scuffs, and a strip of packing tape with a wrinkle
    or two. Tile 1.5 m."""
    s = 1700
    T = 1.5
    mm = T * 1000
    pitch = 1.0 / 188  # 8 mm, a whole number to a tile
    flute = 0.5 - 0.5 * np.cos(2 * np.pi * V / pitch)
    crushed = sstep(0.3, 1.5, noise(12, s + 9))
    r = np.random.default_rng(s)
    fib = sum(noise(600, s + 1 + k, 8.0, r.uniform(0, np.pi)) for k in range(4)) / 2.0
    macro = fbm(4, 4, s + 6)
    f1, _, i = worley(500, s + 10)
    fleck = (1 - sstep(0.12, 0.3, f1)) * (hash01(i, 1) < 0.14)
    rr = np.random.default_rng(s + 11)
    crease = strokes([(walk(rr, (rr.uniform(), rr.uniform()), 9, rr.uniform(0.01, 0.03), 0.10), rr.uniform(5.0, 8.0)) for _ in range(9)])
    crease = crease * noise(30, s + 17).clip(0, 1)
    scuff = strokes([(walk(rr, (rr.uniform(), rr.uniform()), 4, rr.uniform(0.006, 0.03), 0.10), rr.uniform(1.0, 5.0)) for _ in range(130)]) * sstep(-0.5, 0.8, noise(200, s + 12))
    side = 0.0005 * noise(20, s + 13, 1.0)
    tape = ((U > 0.44 + side) & (U < 0.56 + side)).astype(f32)
    edge = np.minimum(np.abs(U - 0.44 - side), np.abs(U - 0.56 - side)) * mm
    tape_edge = 1 - sstep(0.3, 1.4, edge)
    wr = noise(22, s + 14, 5.0, 0.25)
    wrinkle = (1 - sstep(0.0, 0.10, np.abs(wr))) * sstep(0.5, 1.4, noise(8, s + 15)) * tape
    bubble = sstep(0.8, 1.6, noise(60, s + 16, 3.0, 0.0)) * tape
    alb = ramp(0.5 + macro * 0.07 + fib * 0.06, (0, (150, 106, 62)), (0.5, (184, 140, 90)), (1, (208, 168, 116)))
    alb *= (1 - flute * 0.05 * (1 - 0.6 * crushed))[..., None]
    alb = mix(alb, ramp(hash01(i, 2), (0, (112, 74, 42)), (0.6, (142, 100, 62)), (1, (226, 196, 152))), fleck * 0.6)
    alb = mix(alb, rgb(222, 186, 138), scuff * 0.45)
    alb *= (1 - crease * 0.06)[..., None]
    tp = rgb(206, 164, 98) * (1 + macro * 0.02 + bubble * 0.07 + wr * 0.012 - flute * 0.035)[..., None]
    alb = mix(alb, tp, tape * 0.86)
    alb = mix(alb, rgb(238, 208, 150), wrinkle * 0.55)
    alb *= (1 - tape_edge * 0.16)[..., None]
    h = flute * 0.42 * (1 - 0.6 * crushed) + fib * 0.04 + macro * 0.5 - crease * 0.35 - scuff * 0.05 + tape * 0.15 + wrinkle * 0.35 + bubble * 0.12
    rough = 0.90 - tape * 0.60 + fib * 0.02 + wrinkle * 0.1
    save("cardboard", alb, h, rough, T, 1.0)


def rug():
    """A thick woven rug, white so that it can be any colour: loops of yarn, a kilim of zigzags
    and diamonds a shade darker, the odd pulled thread. Tile 1.2 m."""
    s = 1800
    T = 1.2
    n = 150
    gx = U * n
    gy = V * n
    row = np.floor(gy).astype(np.int32)
    gx = gx + (row % 2) * 0.5
    col = np.floor(gx).astype(np.int32)
    a = gx - col - 0.5
    b = gy - row - 0.5
    lid = row * 997 + col % n
    loop = np.clip(1 - (np.hypot(a * 1.05, b * 1.25) / 0.56) ** 2, 0, 1)
    fib = noise(1000, s + 2)
    # the pattern, snapped to the loops: bands of zigzag with diamonds between
    pu = (col % n + 0.5) / n
    pv = (row % n + 0.5) / n
    band = np.mod(pv * 3, 1.0)
    zig = np.abs(np.mod(pu * 6, 1.0) - 0.5) * 2
    z1 = np.abs(band - 0.18 - zig * 0.14) < 0.035
    z2 = np.abs(band - 0.27 - zig * 0.14) < 0.022
    dx = np.abs(np.mod(pu * 6 + 0.5, 1.0) - 0.5)
    dy = np.abs(band - 0.68)
    dia = (dx * 0.62 + dy) < 0.17
    eye = (dx * 0.62 + dy) < 0.06
    line = (np.abs(band - 0.45) < 0.012) | (np.abs(band - 0.93) < 0.012)
    dark = np.where(z1 | (dia & ~eye), 0.74, np.where(z2 | line, 0.86, 1.0)).astype(f32)
    pull = (hash01(lid, 5) < 0.004)
    base = rgb(238, 234, 226) * (0.94 + 0.08 * hash01(lid, 1) + fib * 0.025)[..., None]
    alb = base * (dark * (0.8 + 0.22 * loop))[..., None]
    h = loop * 2.2 + fib * 0.08 + pull * 0.8 - (dark < 0.99) * 0.25
    rough = 0.95 + fib * 0.02
    save("rug", alb, h, rough, T, 0.9)


def bathtile():
    """White glazed wall tiles, 15 cm: pillowed edges, a wavy glaze, grey grout, and here and there
    one with a flower somebody's aunt picked. Tinted per bathroom. Tile 1.2 m."""
    s = 1900
    T = 1.2
    mm = T * 1000
    n = 8
    tx = np.floor(U * n).astype(np.int32)
    ty = np.floor(V * n).astype(np.int32)
    tid = ty * n + tx
    ts = mm / n
    px = (U * n - tx - 0.5) * ts
    py = (V * n - ty - 0.5) * ts
    e = -rounded_rect(px, py, ts / 2 - 1.6, ts / 2 - 1.6, 3.0)
    face = sstep(-0.4, 0.5, e)
    pillow = -2.2 * (1 - sstep(0.0, 7.0, e)) ** 2
    wave = noise(26, s + 1) * 0.05 + (hash01(tid, 1) - 0.5) * 0.9 * px / ts + (hash01(tid, 2) - 0.5) * 0.9 * py / ts
    glaze = rgb(246, 246, 243) * (0.965 + 0.045 * hash01(tid, 3))[..., None]
    glaze = glaze * (1 + noise(12, s + 2) * 0.006)[..., None]
    # the flowers
    deco = np.isin(tid, [10, 29, 45, 56])
    r = np.hypot(px, py)
    ang = np.arctan2(py, px)
    pet = sstep(1.0, -1.0, r - (22 + 15 * np.abs(np.cos(2.5 * ang)))) * deco
    mid = sstep(1.0, -1.0, r - 10) * deco
    ring = (1 - sstep(1.2, 2.4, np.abs(r - 55))) * deco
    glaze = mix(glaze, rgb(120, 160, 196), np.clip(pet + ring, 0, 1) * 0.85)
    glaze = mix(glaze, rgb(236, 190, 84), mid * 0.9)
    f1, f2, _ = worley(90, s + 3)
    craze = (1 - sstep(0.0, 0.03, f2 - f1)) * (hash01(tid, 6) < 0.2)
    glaze = glaze * (1 - craze * 0.05)[..., None]
    glaze = glaze * (0.93 + 0.07 * sstep(0, 5.0, e))[..., None]
    grout = rgb(188, 188, 184) * (0.95 + 0.05 * noise(900, s + 4) - 0.1 * sstep(0.2, 1.8, noise(5, s + 5)))[..., None]
    alb = mix(grout, glaze, face)
    h = (wave + pillow) * face + (-2.0 + noise(900, s + 6) * 0.12) * (1 - face)
    rough = (0.09 + craze * 0.06 + 0.02 * noise(9, s + 7)) * face + 0.88 * (1 - face)
    save("bathtile", alb, h, rough, T, 1.0)


def parquet():
    """Oak herringbone, waxed: every block its own piece of wood. Tile 1.44 m (16 blocks across)."""
    s = 2000
    T = 1.44
    mm = T * 1000
    cells = 16
    n = 4
    gx = U * cells
    gy = V * cells
    i = np.floor(gx).astype(np.int32)
    j = np.floor(gy).astype(np.int32)
    fx = gx - i
    fy = gy - j
    k = np.mod(i - j, 2 * n)
    flat = k < n
    along = np.where(flat, k + fx, (2 * n - 1 - k) + fy) / n       # 0..1 along the block
    across = np.where(flat, fy, fx)
    bx = np.where(flat, np.mod(i - k, cells), i)
    by = np.where(flat, j, np.mod(j - (2 * n - 1 - k), cells))
    pid = (by * cells + bx) * 2 + flat
    W = mm / cells
    L = W * n
    # grain: near parallel lines, some of them arched
    wob = noise(8, s + 1)
    cen = hash01(pid, 1)
    arch = (along - cen) ** 2 * (2 + 5 * hash01(pid, 2))
    dens = 6 + 7 * hash01(pid, 3)
    ring = across * dens + arch * dens * 0.3 * (hash01(pid, 5) < 0.6) + wob * 0.6 + hash01(pid, 4) * 40
    late = np.mod(ring, 1.0) ** 3
    pores = np.where(flat, noise(1000, s + 8, 12.0, 0.0), noise(1000, s + 9, 12.0, np.pi / 2))
    pore = sstep(1.2, 2.2, -pores)
    tone = hash01(pid, 9)
    light = mix(rgb(206, 158, 104), rgb(166, 114, 68), tone)
    dark = mix(rgb(156, 108, 62), rgb(116, 74, 40), tone)
    alb = mix(light, dark, late * 0.7 + pore * 0.35)
    e = -rounded_rect((along - 0.5) * L, (across - 0.5) * W, L / 2 - 0.35, W / 2 - 0.35, 0.6)
    seam = 1 - sstep(-0.3, 0.7, e)
    alb = mix(alb, rgb(48, 28, 14), seam * 0.85)
    alb *= (1 + noise(5, s + 10) * 0.02)[..., None]
    h = late * 0.06 - pore * 0.08 - seam * 0.9 + (hash01(pid, 7) - 0.5) * 0.25 + (hash01(pid, 8) - 0.5) * 0.5 * (across - 0.5)
    rough = 0.24 + pore * 0.12 + seam * 0.5 + 0.03 * noise(14, s + 12) + 0.06 * tone
    save("parquet", alb, h, rough, T, 1.0)


def marble():
    """Polished marble slabs, 60 cm, each cut from another part of the block: veins that run one way, split and thin
    out, with grey in the stone beside them; brass strips between. Tile 2.4 m."""
    s = 2100
    T = 2.4
    mm = T * 1000
    n = 4
    tx = np.floor(U * n).astype(np.int32)
    ty = np.floor(V * n).astype(np.int32)
    tid = ty * n + tx
    ts = mm / n
    r = np.random.default_rng(s)
    bold, thin, gold = [], [], []
    def vein(at, ang, ln, w, depth, out):
        x, y = at
        lean = ang
        m = int(ln / 0.006)
        for q in range(0, m, 3):
            pts = [(x, y)]
            for _ in range(3):
                lean += r.normal(0, 0.30) - (lean - ang) * 0.22
                x += np.cos(lean) * 0.006
                y += np.sin(lean) * 0.006
                pts.append((x, y))
            out.append((pts, max(0.7, w * (1 - 0.75 * q / m) * r.uniform(0.55, 1.35))))
            if depth and r.uniform() < 3.2 / m * 3:
                vein((x, y), ang + r.choice((-1, 1)) * r.uniform(0.35, 0.9), ln * r.uniform(0.25, 0.6), w * 0.55, depth - 1, out if r.uniform() < 0.5 else thin)
    for _ in range(9):
        vein(r.uniform(0, 1, 2), 0.75 + r.normal(0, 0.18), r.uniform(0.5, 1.0), r.uniform(5, 11), 2, bold)
    for _ in range(26):
        vein(r.uniform(0, 1, 2), 0.75 + r.normal(0, 0.5), r.uniform(0.15, 0.5), r.uniform(1.2, 2.4), 1, thin)
    for _ in range(12):
        vein(r.uniform(0, 1, 2), 2.2 + r.normal(0, 0.4), r.uniform(0.15, 0.4), r.uniform(1.0, 2.2), 1, gold)
    bold, thin, gold = strokes(bold), strokes(thin), strokes(gold)
    soft = lambda a, c: np.fft.irfft2(np.fft.rfft2(a) * np.exp(-0.5 * (_KX * _KX + _KY * _KY) / (c * c)), s=(N, N)).astype(f32)
    halo = np.clip(soft(bold, 26) * 2.2 + soft(thin, 60) * 0.8, 0, 1)
    cloud = noise(4, s + 6, 2.2, 0.75) * 0.6 + noise(11, s + 7, 2.6, 0.75) * 0.45 + noise(34, s + 8, 2.0, 0.75) * 0.25
    # every slab from another place in it
    ox = (hash01(np.arange(n * n), 1) * N).astype(np.int32)[tid]
    oy = (hash01(np.arange(n * n), 2) * N).astype(np.int32)[tid]
    ii = (np.arange(N)[:, None] + oy) % N
    jj = (np.arange(N)[None, :] + ox) % N
    turn = hash01(tid, 3) < 0.5
    cut = lambda a: np.where(turn, a[ii, jj], a[jj, ii])
    bold, thin, gold, halo, cl = cut(bold), cut(thin), cut(gold), cut(halo), cut(cloud)
    base = ramp(0.56 + cl * 0.15 + (hash01(tid, 5) - 0.5) * 0.08, (0.0, (206, 203, 198)), (0.5, (236, 233, 227)), (1.0, (251, 249, 245)))
    alb = mix(base, rgb(172, 171, 172), halo * 0.55)
    alb = mix(alb, rgb(112, 110, 113), bold * 0.72)
    alb = mix(alb, rgb(148, 146, 146), thin * 0.5)
    alb = mix(alb, rgb(190, 160, 112), gold * 0.55)
    px = (U * n - tx - 0.5) * ts
    py = (V * n - ty - 0.5) * ts
    e = -rounded_rect(px, py, ts / 2 - 1.6, ts / 2 - 1.6, 0.6)
    brass = 1 - sstep(-0.3, 0.3, e)
    alb = mix(alb, rgb(196, 158, 84), brass)
    alb *= (0.96 + 0.04 * sstep(0.3, 5.0, e))[..., None]
    h = -brass * 0.2 - bold * 0.03 + (hash01(tid, 7) - 0.5) * 0.3 * px / ts
    rough = 0.07 + 0.02 * noise(8, s + 9) + bold * 0.06 + brass * 0.22
    save("marble", alb, h, rough, T, 1.0)


def grunge():
    """Not a surface: what the shader breaks all of them up with (shaders/town_body.gdshaderinc).
    Red: broad blotches, green: runs of dirty water down a wall, blue: smaller patches, alpha:
    slow changes from one stretch to the next."""
    s = 9000
    unit = lambda a, k: np.clip(0.5 + a * k, 0, 1)
    blot = fbm(4, 5, s, 0.62)
    run = noise(60, s + 20, 14.0, np.pi / 2) + 0.7 * noise(130, s + 21, 18.0, np.pi / 2)
    where = sstep(-0.2, 1.4, noise(5, s + 22, 2.5, np.pi / 2))
    runs = sstep(0.6, 2.6, run) * where
    patch = fbm(17, 4, s + 30, 0.6)
    slow = fbm(3, 3, s + 40, 0.5)
    img = np.stack([unit(blot, 0.17), runs, unit(patch, 0.17), unit(slow, 0.2)], axis=-1)
    small = _u8(img.reshape(1024, 2, 1024, 2, 4).mean(axis=(1, 3)))
    Image.fromarray(small, "RGBA").save(os.path.join(OUT, "grunge.png"), optimize=True)
    print("wrote grunge", flush=True)


def checker():
    """A diner's floor: black and white linoleum squares, marbled like old bowling balls, waxed, walked on, with the
    marks of heels and chairs. Tile 1.2 m."""
    s = 2200
    T = 1.2
    mm = T * 1000
    n = 4
    tx = np.floor(U * n).astype(np.int32)
    ty = np.floor(V * n).astype(np.int32)
    tid = ty * n + tx
    chk = (tx + ty) % 2
    ts = mm / n
    px = (U * n - tx - 0.5) * ts
    py = (V * n - ty - 0.5) * ts
    e = -rounded_rect(px, py, ts / 2 - 0.4, ts / 2 - 0.4, 0.5)
    seam = 1 - sstep(-0.3, 0.6, e)
    # streaks of other colours rolled into the sheet: threads of a noise that was pulled out one way
    def pulled(k, ang):
        w = noise(16, s + 20 + k, 2.0, ang) * 0.8 + noise(44, s + 30 + k, 2.0, ang) * 0.35
        a = noise(30, s + 40 + k, 6.0, ang) * 0.9 + w
        thread = 1 - sstep(0.0, 0.16, np.abs(a - np.round(a)))
        return a, thread * sstep(-0.7, 0.9, noise(24, s + 50 + k, 3.0, ang))
    (a1, t1), (a2, t2) = pulled(0, 0.0), pulled(1, np.pi / 2)
    side = hash01(tid, 1) < 0.5
    body, thread = np.where(side, a1, a2), np.where(side, t1, t2)
    fleck, _, fi = worley(210, s + 3)
    fleck = (1 - sstep(0.10, 0.26, fleck)) * (hash01(fi, 1) < 0.22)
    mar = np.clip(0.5 + body * 0.16, 0, 1)
    white = mix(mix(rgb(226, 220, 207), rgb(248, 245, 238), mar), rgb(182, 174, 160), thread * 0.55)
    white = mix(white, np.where((hash01(fi, 2) < 0.5)[..., None], rgb(150, 142, 130), rgb(206, 178, 140)), fleck * 0.6)
    black = mix(mix(rgb(24, 24, 28), rgb(50, 50, 58), mar), rgb(118, 118, 126), thread * 0.5)
    black = mix(black, np.where((hash01(fi, 2) < 0.5)[..., None], rgb(150, 150, 156), rgb(108, 74, 60)), fleck * 0.55)
    alb = np.where((chk == 0)[..., None], white, black)
    alb *= (0.965 + 0.07 * hash01(tid, 7))[..., None]
    rr = np.random.default_rng(s + 4)
    fine, heel = [], []
    for _ in range(420):
        fine.append((walk(rr, (rr.uniform(), rr.uniform()), 4, rr.uniform(0.002, 0.014), 0.2), rr.uniform(0.5, 1.3)))
    for _ in range(26):
        heel.append((walk(rr, (rr.uniform(), rr.uniform()), 5, rr.uniform(0.003, 0.008), 0.35), rr.uniform(3.0, 7.0)))
    fine = strokes(fine)
    heel = strokes(heel) * sstep(-0.6, 0.9, noise(160, s + 5))
    alb = mix(alb, np.where((chk == 0)[..., None], rgb(168, 160, 150), rgb(96, 96, 104)), fine * 0.4)
    alb = mix(alb, rgb(58, 54, 52), heel * np.where(chk == 0, 0.5, 0.2))
    grime = sstep(10.0, 0.0, e) * (0.5 + 0.5 * sstep(-1, 1, noise(30, s + 8)))
    alb = mix(alb, rgb(96, 88, 76), grime * 0.22)
    alb = mix(alb, rgb(52, 48, 45), seam * 0.85)
    h = (hash01(tid, 6) - 0.5) * 0.14 + (hash01(tid, 9) - 0.5) * 0.25 * px / ts - seam * 0.5 + noise(60, s + 6) * 0.015 - fine * 0.02
    rough = 0.18 + 0.05 * noise(7, s + 7) + fine * 0.22 + heel * 0.2 + seam * 0.4 + grime * 0.15
    save("checker", alb, h, rough, T, 1.0)


ALL = {
    "rug": rug, "bathtile": bathtile, "parquet": parquet, "marble": marble, "checker": checker,
    "plaster": plaster, "stucco": stucco, "brick": brick, "stone": stone, "siding": siding,
    "glass": glass, "metal": metal, "shingles": shingles, "concrete": concrete, "paving": paving,
    "asphalt": asphalt, "grass": grass, "wood": wood_floor, "tiles": tiles, "wallpaper": wallpaper,
    "carpet": carpet, "fabric": fabric, "cardboard": cardboard, "grunge": grunge,
}

if __name__ == "__main__":
    names = sys.argv[1:] or list(ALL)
    for nm in names:
        t0 = time.time()
        ALL[nm]()
        print(f"  {nm}: {time.time() - t0:.1f}s", flush=True)
