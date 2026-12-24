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
OUT = os.path.join(HERE, "..", "godot", "assets", "textures")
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
    """Smooth exterior/interior plaster, tinted per building. Tile 3 m."""
    s = 100
    macro = fbm(3, 4, s)
    trowel = (noise(14, s + 10, 3.0, 0.4) + noise(14, s + 11, 3.0, 2.1) + noise(18, s + 12, 2.5, 2.9)) / np.sqrt(3)
    q = trowel * 1.4
    terr = (np.floor(q) + sstep(0.38, 0.62, q - np.floor(q))) / 1.4  # soft trowel steps
    sand = noise(700, s + 20)
    grain = noise(1100, s + 21)
    f1, f2, idx = worley(170, s + 30)
    pit = (1 - sstep(0.04, 0.12, f1)) * (hash01(idx, 3) < 0.12)
    cr = noise(9, s + 40)
    crack = (1 - sstep(0.0, 0.018, np.abs(cr))) * sstep(1.7, 2.0, noise(3, s + 41))
    h = terr * 0.35 + macro * 0.25 + sand * 0.03 + grain * 0.015 - pit * 0.35 - crack * 0.25
    t = 0.5 + macro * 0.07 + terr * 0.02 + sand * 0.03 + grain * 0.025
    alb = ramp(t, (0.0, (196, 188, 172)), (0.5, (227, 220, 205)), (1.0, (246, 242, 232)))
    alb *= (1 - pit * 0.12 - crack * 0.18)[..., None]
    rough = 0.84 + sand * 0.03 - terr * 0.02 + pit * 0.08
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
    brick_h = 0.0 + tilt + dent * 0.25 + sand * 0.06 - pore * 0.5 - chip * 2.5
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
    chisel = noise(260, s + 3, 4.0, 0.8) * 0.3 + noise(260, s + 4, 4.0, 2.3) * 0.2 + noise(700, s + 5) * 0.1
    f1, _, pidx = worley(300, s + 6)
    pit = (1 - sstep(0.04, 0.14, f1)) * (hash01(pidx, 1) < 0.35)
    bevel = -7.0 * (1 - sstep(-0.5, 9.0, e))  # chamfered arrises
    stone_h = pillow + chisel - pit * 0.6 + bevel
    mortar_h = -8.0 + noise(900, s + 7) * 0.3
    h = mortar_h * (1 - face) + stone_h * face
    tone = hash01(bid, 3)
    base = mix(rgb(206, 198, 178), rgb(224, 216, 198), tone)
    base = np.where((hash01(bid, 4) < 0.18)[..., None], base * rgb(240, 228, 214) * 1.0, base)
    weather = 1 + noise(24, s + 8, 6.0, np.pi / 2) * 0.018 + noise(5, s + 9) * 0.02
    alb = base * (weather * (1 - pit * 0.3) * (1 + chisel * 0.05))[..., None]
    alb *= (0.9 + 0.1 * sstep(0, 6, e))[..., None]
    mortar = rgb(196, 190, 176) * (0.95 + noise(900, s + 10) * 0.03)[..., None]
    alb = mix(mortar, alb, face)
    rough = (0.94) * (1 - face) + (0.82 + chisel * 0.04) * face
    save("stone", alb, h, rough, T, 1.0)


def siding():
    """Painted clapboard siding for houses (tinted per house). Tile 2.4 m: 16 boards."""
    s = 400
    T = 2.4
    rows = 16
    ry = V * rows
    row = np.floor(ry).astype(np.int32)
    b = ry - row  # 0 at the top of a board, 1 at its bottom edge
    bm = T * 1000 / rows  # 150 mm
    wedge = b * 9.0 - 2.0 * sstep(0.955, 1.0, b)
    lap = 1 - sstep(0.0, 0.11, b)  # in the shadow of the board above
    j = hash01(row, 1)
    joint = 1 - sstep(0.0, 1.0, wrap_dist(U - j) * T * 1000 - 0.8)
    grain = noise(500, s + 1, 14.0, 0.0)
    nails_u = np.mod(U * 6 + hash01(row, 2), 1.0)
    nd = np.hypot((nails_u - 0.5) * (T * 1000 / 6), (b - 0.82) * bm)
    nail = 1 - sstep(1.6, 2.6, nd)
    f1, _, cid = worley(70, s + 3)
    chip = (hash01(cid, 1) < 0.015) * sstep(0.3, 0.22, f1 + noise(300, s + 4) * 0.04) * (b > 0.15)
    macro = fbm(3, 3, s + 5)
    h = wedge + grain * 0.04 - joint * 1.2 + nail * 0.25 - chip * 0.35
    paint = rgb(240, 238, 232) * (0.97 + macro * 0.02 + grain * 0.01)[..., None]
    wood = rgb(150, 140, 124) * (0.95 + grain * 0.05)[..., None]
    alb = mix(paint, wood, chip)
    alb *= (1 - lap * 0.28 - joint * 0.35 - nail * 0.08)[..., None]
    alb *= (0.98 + 0.02 * (1 - b))[..., None]
    rough = 0.52 + macro * 0.04 + chip * 0.35 + lap * 0.05
    save("siding", alb, h, rough, T, 1.2)


def glass():
    """Office curtain wall: 1.5 m glass panels, an opaque spandrel band at every floor slab,
    aluminium mullions. Tile 6 m = 4 panels x 2 storeys, so floors line up with the 3 m
    storeys of the city (V = 0 is a floor line)."""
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
    # glass: deep blue-green with a baked sky gradient, every panel a bit different
    sky = np.clip(1 - (vv - vis0) / (vis1 - vis0), 0, 1)
    g = mix(rgb(30, 52, 68), rgb(70, 100, 126), np.clip(sky * 0.55 + hash01(pan, 1) * 0.4, 0, 1))
    g = g * (0.9 + 0.14 * hash01(pan, 2))[..., None]
    # two diagonal highlight streaks, the cartoon way of saying "glass"
    diag = fu * 0.9 + (vv - vis0) / (vis1 - vis0) * 0.6 + hash01(pan, 7) * 0.3
    streak = (1 - sstep(0.0, 0.05, np.abs(diag - 0.75))) + 0.7 * (1 - sstep(0.0, 0.018, np.abs(diag - 0.88)))
    g = mix(g, rgb(150, 184, 210), np.clip(streak, 0, 1) * 0.22)
    # blinds behind some panels, let down to different heights
    blind_to = vis0 + 0.05 + hash01(pan, 3) * 0.5
    slat = sstep(0.3, 0.6, np.abs(np.sin(V * mm / 25.0 * np.pi)))
    blind = (hash01(pan, 4) < 0.5) & (vv > vis0) & (vv < blind_to)
    g = mix(g, rgb(156, 160, 162) * (0.75 + 0.25 * slat)[..., None], blind * 0.5)
    # spandrel: dark enamel with a fine frit dot pattern
    dots = 1 - sstep(1.2, 1.8, np.hypot(np.mod(U * mm, 6.0) - 3.0, np.mod(V * mm, 6.0) - 3.0))
    sp = rgb(46, 56, 66) * (1 + dots * 0.25)[..., None]
    alu = rgb(182, 188, 194) * (0.95 + noise(600, s + 1, 20.0, np.pi / 2) * 0.03)[..., None]
    alb = np.where(spand[..., None], sp, g)
    alb = mix(alb, alu, frame)
    groove = (1 - sstep(1.0, 2.5, du)) * mull
    h = frame * 22.0 - groove * 3.0 + noise(3, s + 2) * 0.4 * (1 - frame)
    rough = np.where(spand, 0.35, 0.05 + 0.03 * hash01(pan, 6))
    rough = rough * (1 - frame) + 0.4 * frame
    save("glass", alb, h, rough, T, 1.0)


def metal():
    """Corrugated steel sheet with screw rows and the odd rust streak. Tile 2 m."""
    s = 600
    T = 2.0
    mm = T * 1000
    ribs = 26
    prof = 0.5 - 0.5 * np.cos(2 * np.pi * U * ribs)
    dent = noise(5, s + 1) * 0.6
    f1, _, cid = worley(90, s + 2)
    spangle = (hash01(cid, 1) - 0.5)
    # screws in every second valley, on purlin lines every metre
    rib_i = np.floor(U * ribs + 0.5).astype(np.int32)
    vx = (U * ribs + 0.5 - rib_i - 0.5) * (mm / ribs)
    line_d = np.minimum(np.abs(np.mod(V, 0.5) - 0.25), 1) * mm
    sd = np.hypot(vx, line_d)
    screw_on = (rib_i % 2 == 0)
    head = (1 - sstep(4.5, 5.5, sd)) * screw_on
    washer = (1 - sstep(7.5, 8.5, sd)) * screw_on
    seam = 1 - sstep(0.5, 1.5, np.minimum(wrap_dist(U - 0.25 / ribs), wrap_dist(U - 0.5 - 0.25 / ribs)) * mm)
    # rust running down from some screws
    sid = rib_i * 13 + np.floor(V * 2).astype(np.int32)
    below = np.mod(V, 0.5) - 0.25
    runs = (hash01(sid, 3) < 0.3) & (below > 0)
    streak_len = 0.05 + hash01(sid, 4) * 0.18
    streak = runs * (1 - sstep(3.0, 7.0, np.abs(vx) + noise(400, s + 3, 8.0, np.pi / 2) * 1.5)) * np.clip(1 - below / streak_len, 0, 1)
    h = prof * 18.0 + dent + washer * 1.5 + head * 2.5 - seam * 0.6
    macro = fbm(3, 4, s + 5)
    base = rgb(178, 182, 186) * (1 + spangle * 0.06 + macro * 0.025)[..., None]
    base *= (0.94 + 0.06 * prof)[..., None]  # the valleys collect a little dirt
    alb = mix(base, rgb(150, 154, 158), washer)
    alb = mix(alb, rgb(120, 124, 128), head)
    alb = mix(alb, rgb(146, 86, 46), streak * 0.55)
    alb = mix(alb, alb * 0.6, seam)
    rough = 0.4 + spangle * 0.08 + macro * 0.03 + streak * 0.35 + head * 0.1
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
    h = b * 3.0 - 1.2 * sstep(0.94, 1.0, b) + (1 - f1) * 0.35 + gran * 0.08 - slot * 2.0
    rough = 0.92 + gran * 0.02
    save("shingles", alb, h, rough, T, 1.2)


# ------------------------------------------------------------------ ground
def concrete():
    """Cast concrete: cloudy, with bug holes and fine aggregate. Tile 3 m."""
    s = 800
    macro = fbm(2, 5, s)
    mid = noise(40, s + 6)
    sand = noise(900, s + 7)
    f1, _, idx = worley(480, s + 8)
    rad = 0.08 + 0.16 * hash01(idx, 2)
    pit = (1 - sstep(rad * 0.6, rad, f1)) * (hash01(idx, 1) < 0.22)
    speck = noise(700, s + 9)
    light = sstep(2.0, 2.5, speck)
    dark = sstep(2.0, 2.5, -speck)
    cr = noise(6, s + 10)
    crack = (1 - sstep(0.0, 0.014, np.abs(cr))) * sstep(1.7, 2.0, noise(3, s + 11))
    streak = noise(30, s + 12, 10.0, np.pi / 2)
    h = macro * 0.6 + mid * 0.2 + sand * 0.04 - pit * 1.0 - crack * 0.4
    t = 0.5 + macro * 0.13 + mid * 0.04 + sand * 0.02 + streak * 0.02
    alb = ramp(t, (0.0, (130, 128, 122)), (0.5, (164, 162, 156)), (1.0, (192, 190, 184)))
    alb *= (1 - pit * 0.3 - crack * 0.14 - dark * 0.12 + light * 0.1)[..., None]
    rough = 0.88 + sand * 0.02 + pit * 0.05
    save("concrete", alb, h, rough, 3.0, 1.0)


def paving():
    """Sidewalk slabs, 4 x 4 per tile (60 cm at 2.4 m): bevels, stains, gum, a cracked slab."""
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
    wob = noise(120, s + 1) * 0.6
    e = -rounded_rect(px, py, slab / 2 - 3.5, slab / 2 - 3.5, 4.0) + wob
    face = sstep(-0.6, 0.6, e)
    f1, _, pid = worley(420, s + 2)
    peb = (1 - sstep(0.22, 0.34, f1))
    pcol = np.array([(150, 146, 138), (196, 190, 178), (122, 118, 112), (176, 160, 140)], f32) / 255
    pc = pcol[np.searchsorted(np.array([0.4, 0.7, 0.9], f32), hash01(pid, 1))]
    macro = fbm(3, 4, s + 3)
    sand = noise(900, s + 4)
    tilt = (hash01(sid, 1) - 0.5) * 2.0 * px / slab + (hash01(sid, 2) - 0.5) * 2.0 * py / slab
    stain = sstep(1.9, 2.6, noise(9, s + 5))
    g1, _, gid = worley(26, s + 6)
    gum = (1 - sstep(0.07, 0.085, g1)) * (hash01(gid, 1) < 0.02)
    crk_on = hash01(sid, 3) < 0.12
    cr = noise(5, s + 7)
    crack = (1 - sstep(0.0, 0.012, np.abs(cr))) * crk_on * sstep(4, 10, e)
    slab_h = tilt + macro * 0.3 + peb * 0.5 + sand * 0.05 - 4.0 * (1 - sstep(-0.5, 4.0, e)) - crack * 1.2 + gum * 0.6
    joint_h = -5.0 + noise(500, s + 8) * 0.4
    h = joint_h * (1 - face) + slab_h * face
    base = ramp(0.5 + macro * 0.15 + sand * 0.04, (0, (166, 160, 148)), (0.5, (194, 188, 176)), (1, (214, 208, 196)))
    base *= (0.94 + 0.1 * hash01(sid, 4))[..., None]
    base = mix(base, pc, peb * 0.35)
    base *= (1 - stain * 0.1)[..., None]
    base = mix(base, rgb(176, 176, 172), gum)
    base *= (1 - crack * 0.5)[..., None]
    base *= (0.88 + 0.12 * sstep(0, 4, e))[..., None]
    moss = sstep(0.6, 1.2, noise(30, s + 9))
    jc = mix(rgb(96, 92, 84), rgb(88, 106, 62), moss * 0.7) * (0.9 + 0.1 * noise(600, s + 10))[..., None]
    alb = mix(jc, base, face)
    rough = (0.95) * (1 - face) + (0.86 - stain * 0.1 - gum * 0.2 + sand * 0.02) * face
    save("paving", alb, h, rough, T, 1.0)


def asphalt():
    """Road asphalt: stone grit in dark binder, tar-sealed cracks, a patch, oil. Tile 6 m."""
    s = 1000
    T = 6.0
    mm = T * 1000
    r = np.random.default_rng(s)
    macro = fbm(3, 4, s + 1)
    wear = sstep(0.2, 1.4, noise(5, s + 2))
    f1, _, sid = worley(430, s + 3)
    stone = (1 - sstep(0.24, 0.36, f1))
    scol = np.array([(150, 150, 150), (186, 184, 180), (120, 116, 112), (168, 150, 134)], f32) / 255
    sc = scol[np.searchsorted(np.array([0.45, 0.72, 0.9], f32), hash01(sid, 1))]
    g1, _, _ = worley(1000, s + 4)
    grit = (1 - sstep(0.18, 0.3, g1))
    fine = noise(1000, s + 5)
    show = 0.45 + 0.55 * wear  # worn areas show more stone
    base = rgb(52, 53, 56) * (1 + macro * 0.06 + fine * 0.04)[..., None]
    alb = mix(base, sc, stone * show * 0.8)
    alb = mix(alb, rgb(120, 118, 114), grit * 0.35)
    h = stone * (1 - f1 / 0.36) * 1.6 + grit * 0.4 + fine * 0.15 - (1 - stone) * 0.3
    # a repair patch: smoother and darker, sealed edges
    pu, pv, pw, ph = 0.18, 0.62, 0.22, 0.13
    pd = rounded_rect((U - pu - pw / 2) * mm, (V - pv - ph / 2) * mm, pw * mm / 2, ph * mm / 2, 30.0)
    patch = sstep(2.0, -2.0, pd)
    alb = mix(alb, alb * 0.82, patch)
    h = h * (1 - patch * 0.3)
    edge = 1 - sstep(4.0, 9.0, np.abs(pd))
    # tar snakes: sealed cracks, a bit shiny
    paths = [(walk(r, (r.uniform(), r.uniform()), int(r.uniform(60, 160)), 0.004, 0.25), r.uniform(4, 7)) for _ in range(10)]
    tar = np.maximum(strokes(paths), edge)
    alb = mix(alb, rgb(22, 22, 24), tar * 0.92)
    h = h * (1 - tar) + tar * 0.6
    # oil drips
    oil = sstep(1.7, 2.4, noise(14, s + 6)) * sstep(0.5, 1.0, noise(4, s + 7))
    alb *= (1 - oil * 0.35)[..., None]
    alb *= rgb(266, 255, 243)  # a touch warm, the blue sky light evens it out
    rough = 0.9 - stone * 0.12 - tar * 0.45 - oil * 0.35 - patch * 0.04
    save("asphalt", alb, h, rough, T, 1.0)


def grass():
    """Lawn seen from above: blades in every direction, bare spots, clover and daisies. Tile 3 m."""
    s = 1100
    r = np.random.default_rng(s)
    top = np.full((N, N), -9.0, f32)
    which = np.zeros((N, N), f32)
    for k in range(8):
        ang = r.uniform(0, np.pi)
        b = noise(520, s + 10 + k, 9.0, ang)
        blade = 1 - sstep(0.0, 0.5, np.abs(b))
        lvl = blade * (0.55 + 0.45 * sstep(-1.5, 1.5, noise(160, s + 30 + k)))
        win = lvl > top
        which = np.where(win, (k + 0.5) / 8, which)
        top = np.maximum(top, lvl)
    top = np.clip(top, 0, 1)
    bare = sstep(1.2, 2.0, noise(10, s + 2)) * sstep(0.4, 0.0, top)
    dry = sstep(0.6, 1.6, noise(7, s + 3))
    f1, _, cid = worley(150, s + 4)
    clover_zone = sstep(1.0, 1.6, noise(6, s + 5))
    clover = clover_zone * (1 - sstep(0.35, 0.5, f1))
    d1, _, did = worley(40, s + 6)
    daisy = (hash01(did, 1) < 0.05) * (1 - sstep(0.07, 0.09, d1))
    eye = (hash01(did, 1) < 0.05) * (1 - sstep(0.025, 0.035, d1))
    soil = rgb(74, 58, 40) * (0.85 + 0.15 * noise(600, s + 7))[..., None]
    green = ramp(top * 0.75 + which * 0.25, (0.0, (38, 76, 28)), (0.45, (76, 136, 50)), (1.0, (138, 186, 76)))
    green = mix(green, ramp(top, (0, (96, 104, 44)), (1, (182, 178, 98))), dry * 0.5 * top)
    alb = mix(soil, green, sstep(0.02, 0.25, top))
    alb = mix(alb, soil * 1.1, bare * 0.85)
    alb = mix(alb, rgb(64, 124, 60) * (0.9 + 0.2 * (1 - f1))[..., None], clover * 0.9)
    alb = mix(alb, rgb(246, 244, 236), daisy)
    alb = mix(alb, rgb(244, 196, 40), eye)
    h = top * 6.0 + clover * 3.0 + daisy * 2.0 - bare * 1.0
    rough = 0.9 - top * 0.08 + bare * 0.06
    save("grass", alb, h, rough, 3.0, 0.6)


# ------------------------------------------------------------------ indoors
def wood_floor():
    """Varnished floorboards: rings, pores, knots, nail holes and scuffs. Tile 2 m (6 boards)."""
    s = 1200
    T = 2.0
    mm = T * 1000
    rows = 6
    ry = V * rows
    row = np.floor(ry).astype(np.int32)
    pv = ry - row  # across the board
    off = np.mod(row * 0.37, 1.0)
    uu = np.mod(U + off, 1.0)
    col = np.floor(uu * 2).astype(np.int32)
    pu = uu * 2 - col  # along the board
    pid = row * 7 + col
    bw, bl = mm / rows, mm / 2
    # growth rings: arches of a flat-sawn board, wobbling along the grain
    warp = noise(5, s + 1, 6.0, 0.0)
    cen = hash01(pid, 1)
    arch = (pu - cen) ** 2 * (3 + 6 * hash01(pid, 2))
    dens = 9 + 6 * hash01(pid, 3)
    ring = pv * dens + arch * dens * 0.35 + warp * 1.4 + hash01(pid, 4) * 40
    # a knot in some boards
    kx = 0.15 + 0.7 * hash01(pid, 5)
    ky = 0.25 + 0.5 * hash01(pid, 6)
    kd = np.hypot((pu - kx) * bl, (pv - ky) * bw * 1.6)
    has_knot = hash01(pid, 7) < 0.3
    ring = ring + has_knot * 2.5 * np.exp(-(kd / 28.0) ** 2) * dens * 0.2
    t = np.mod(ring, 1.0)
    late = t ** 3
    pores = noise(900, s + 8, 14.0, 0.0)
    pore = sstep(1.3, 2.2, -pores)
    knot = has_knot * (1 - sstep(6.0, 10.0, kd))
    tone = hash01(pid, 9)
    light = mix(rgb(190, 136, 84), rgb(150, 98, 56), tone)
    dark = mix(rgb(132, 84, 46), rgb(98, 60, 32), tone)
    alb = mix(light, dark, late * 0.75 + pore * 0.3)
    alb = mix(alb, rgb(70, 42, 24), knot * 0.85)
    alb *= (1 + noise(30, s + 10, 5.0, 0.0) * 0.03)[..., None]
    # seams and nail holes
    sx = (pu - 0.5) * bl
    sy = (pv - 0.5) * bw
    e = -rounded_rect(sx, sy, bl / 2 - 0.7, bw / 2 - 0.7, 1.0)
    seam = 1 - sstep(-0.4, 0.8, e)
    nails = []
    for nu in (22.0, bl - 22.0):
        for nv in (bw * 0.25, bw * 0.75):
            nails.append(np.hypot(pu * bl - nu, pv * bw - nv))
    nail = 1 - sstep(1.2, 1.8, np.minimum.reduce(nails))
    rr = np.random.default_rng(s + 11)
    paths = []
    for _ in range(160):
        x, y = rr.uniform(), rr.uniform()
        a = rr.uniform(0, np.pi)
        ln = rr.uniform(0.01, 0.06)
        paths.append(([(x, y), (x + np.cos(a) * ln, y + np.sin(a) * ln)], rr.uniform(0.8, 1.6)))
    scratch = strokes(paths) * 0.6
    alb = mix(alb, rgb(30, 18, 10), seam * 0.9)
    alb = mix(alb, rgb(40, 28, 20), nail * 0.8)
    alb *= (1 + scratch * 0.08)[..., None]
    cup = ((pv - 0.5) * 2) ** 2 * 0.3
    h = cup + late * 0.12 - pore * 0.12 - seam * 2.0 - nail * 0.6 - scratch * 0.05 - (1 - sstep(0, 1.5, e)) * 0.8
    rough = 0.3 + pore * 0.1 + scratch * 0.3 + seam * 0.5 + 0.04 * noise(12, s + 12)
    save("wood", alb, h, rough, T, 1.0)


def tiles():
    """Lobby floor: cream and terracotta checker with glaze, grout, crazing and chips. Tile 2.4 m."""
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
    e = -rounded_rect(px, py, ts / 2 - 3.0, ts / 2 - 3.0, 1.5)
    face = sstep(-0.5, 0.5, e)
    wav = noise(6, s + 1) * 0.03 + (hash01(tid, 1) - 0.5) * 0.6 * px / ts + (hash01(tid, 2) - 0.5) * 0.6 * py / ts
    cx = np.where(hash01(tid, 3) < 0.5, -1, 1)
    cy = np.where(hash01(tid, 4) < 0.5, -1, 1)
    dc = np.hypot(px - cx * ts / 2, py - cy * ts / 2)
    chip = (hash01(tid, 5) < 0.08) * (1 - sstep(9.0, 12.0, dc + noise(300, s + 2) * 2.0))
    f1, f2, _ = worley(110, s + 3)
    craze = (1 - sstep(0.0, 0.025, f2 - f1)) * (chk == 0) * (hash01(tid, 6) < 0.45)
    cream = rgb(234, 224, 200) * (0.96 + 0.06 * hash01(tid, 7))[..., None]
    terra = rgb(174, 88, 60) * (0.93 + 0.1 * hash01(tid, 8))[..., None]
    glaze = np.where((chk == 0)[..., None], cream, terra)
    glaze *= (1 + noise(40, s + 4) * 0.008 - craze * 0.06)[..., None]
    glaze = mix(glaze, rgb(200, 176, 146), chip)
    glaze *= (0.9 + 0.1 * sstep(0, 2.5, e))[..., None]
    dirt = sstep(-0.5, 1.5, noise(8, s + 5))
    grout = rgb(150, 144, 132) * (0.9 + 0.06 * noise(800, s + 6) - 0.12 * dirt)[..., None]
    alb = mix(grout, glaze, face)
    h = (wav - chip * 1.5 - 2.5 * (1 - sstep(-0.3, 2.5, e))) * face + (-2.5 + noise(800, s + 7) * 0.15) * (1 - face)
    smudge = noise(10, s + 8)
    rough = (0.14 + smudge * 0.04 + chip * 0.6 + craze * 0.05) * face + 0.9 * (1 - face)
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
    alb = mix(alb, rgb(196, 184, 156), np.clip(dot + stripe, 0, 1) * 0.7)
    alb *= (1 - seam * 0.12)[..., None]
    h = flower * 0.08 + eye * 0.05 + paper * 0.02 + seam * 0.06
    rough = 0.78 - flower * 0.12 + paper * 0.02
    save("wallpaper", alb, h, rough, T, 1.0)


def carpet():
    """Deep-pile carpet: tufts, a sunk lattice pattern and gold border bands. Tile 1.2 m."""
    s = 1500
    T = 1.2
    mm = T * 1000
    f1, _, cid = worley(420, s + 1)
    tuft = 1 - np.clip(f1 / 0.75, 0, 1)
    fib = noise(900, s + 2)
    da = (U + V) * 6  # diagonal lattice coordinates
    db = (U - V) * 6
    k = mm / (6 * np.sqrt(2))  # mm per lattice unit across a line
    lat = np.clip((1 - sstep(4.0, 6.0, wrap_dist(da) * k)) + (1 - sstep(4.0, 6.0, wrap_dist(db) * k)), 0, 1)
    medal = 1 - sstep(12.0, 15.0, np.hypot(wrap_dist(da - 0.5), wrap_dist(db - 0.5)) * k)
    border = ((U < 0.08) | (U > 0.92)).astype(f32)
    bline = (1 - sstep(2.0, 3.5, np.abs(U - 0.08) * mm)) + (1 - sstep(2.0, 3.5, np.abs(U - 0.92) * mm))
    base = rgb(140, 32, 40) * (0.9 + 0.12 * hash01(cid, 1) + fib * 0.03)[..., None]
    base *= (0.8 + 0.2 * tuft)[..., None]
    alb = mix(base, base * 0.72, lat)
    alb = mix(alb, rgb(196, 152, 72) * (0.85 + 0.15 * tuft)[..., None], medal * 0.8)
    gold = rgb(196, 154, 70) * (0.88 + 0.12 * tuft + fib * 0.03)[..., None]
    alb = mix(alb, gold, border)
    alb = mix(alb, rgb(60, 20, 20), np.clip(bline, 0, 1))
    h = tuft * 1.5 + fib * 0.1 - lat * 0.8 - np.clip(bline, 0, 1) * 0.8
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
    shade = np.clip(0.62 + 0.38 * (top + 0.4), 0.55, 1.0)
    base = np.where(is_warp[..., None], rgb(236, 236, 234), rgb(226, 226, 224))
    alb = base * (shade * (1 + fuzz * 0.03) * (1 + noise(8, s + 5) * 0.015))[..., None]
    h = top * 0.6 + fuzz * 0.03
    rough = 0.9 + fuzz * 0.03
    save("fabric", alb, h, rough, T, 1.0)


def cardboard():
    """Kraft cardboard with flutes showing through and a strip of packing tape. Tile 1.5 m."""
    s = 1700
    T = 1.5
    mm = T * 1000
    flute = 0.5 - 0.5 * np.cos(2 * np.pi * V * mm / 8.0)
    fib = np.zeros((N, N), f32)
    r = np.random.default_rng(s)
    for k in range(4):
        fib += noise(600, s + 1 + k, 8.0, r.uniform(0, np.pi))
    fib /= 2.0
    macro = fbm(3, 4, s + 6)
    stain = sstep(2.1, 2.7, noise(8, s + 7))
    tape = ((U > 0.44) & (U < 0.56)).astype(f32)
    tape_edge = 1 - sstep(0.3, 1.0, np.minimum(np.abs(U - 0.44), np.abs(U - 0.56)) * mm)
    alb = ramp(0.5 + macro * 0.15 + fib * 0.05, (0, (150, 106, 62)), (0.5, (184, 140, 90)), (1, (206, 166, 112)))
    alb *= (1 - flute * 0.025 - stain * 0.12)[..., None]
    alb = mix(alb, rgb(214, 178, 116) * (1 + noise(20, s + 8, 6.0, np.pi / 2) * 0.03)[..., None], tape * 0.9)
    h = flute * 0.25 + fib * 0.03 + tape * 0.1 + tape_edge * 0.1
    rough = 0.88 - tape * 0.55 + fib * 0.02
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
    """Polished marble slabs, 60 cm, each cut from another part of the block; brass strips between.
    Tile 2.4 m."""
    s = 2100
    T = 2.4
    mm = T * 1000
    n = 4
    tx = np.floor(U * n).astype(np.int32)
    ty = np.floor(V * n).astype(np.int32)
    tid = ty * n + tx
    ts = mm / n
    warp = noise(5, s + 1) * 0.5 + noise(13, s + 2) * 0.22 + noise(40, s + 3) * 0.06
    vein_a = 1 - np.abs(noise(4, s + 4, 2.4, 0.7) + warp * 0.8)
    vein_b = 1 - np.abs(noise(9, s + 5, 2.0, 0.9) + warp)
    cloud = fbm(4, 4, s + 6)
    # every slab from another place in it
    ox = (hash01(np.arange(n * n), 1) * N).astype(np.int32)[tid]
    oy = (hash01(np.arange(n * n), 2) * N).astype(np.int32)[tid]
    ii = (np.arange(N)[:, None] + oy) % N
    jj = (np.arange(N)[None, :] + ox) % N
    turn = hash01(tid, 3) < 0.5
    va = np.where(turn, vein_a[ii, jj], vein_a[jj, ii])
    vb = np.where(turn, vein_b[ii, jj], vein_b[jj, ii])
    cl = np.where(turn, cloud[ii, jj], cloud[jj, ii])
    big = sstep(0.93, 0.995, va)
    fine = sstep(0.95, 0.998, vb)
    halo = sstep(0.6, 1.0, va)
    base = ramp(0.55 + cl * 0.13, (0.0, (214, 210, 202)), (0.5, (236, 233, 226)), (1.0, (249, 247, 243)))
    alb = mix(base, rgb(188, 184, 178), halo * 0.35)
    alb = mix(alb, rgb(120, 116, 114), big * 0.62)
    alb = mix(alb, rgb(168, 150, 120), fine * 0.45)
    px = (U * n - tx - 0.5) * ts
    py = (V * n - ty - 0.5) * ts
    e = -rounded_rect(px, py, ts / 2 - 1.6, ts / 2 - 1.6, 0.6)
    brass = 1 - sstep(-0.3, 0.3, e)
    alb = mix(alb, rgb(196, 158, 84), brass)
    alb *= (0.98 + 0.03 * hash01(tid, 5))[..., None]
    h = -brass * 0.2 + big * -0.02
    rough = 0.07 + 0.02 * noise(8, s + 9) + big * 0.05 + brass * 0.22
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
    """A diner's floor: black and white linoleum squares, marbled, waxed and walked on. Tile 1.2 m."""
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
    st = np.where(hash01(tid, 1) < 0.5, noise(40, s + 1, 4.0, 0.0), noise(40, s + 2, 4.0, np.pi / 2))
    mar = np.clip(0.5 + st * 0.22 + noise(120, s + 3) * 0.08, 0, 1)
    white = mix(rgb(222, 216, 204), rgb(247, 244, 237), mar)
    black = mix(rgb(26, 26, 30), rgb(58, 58, 66), mar)
    alb = np.where((chk == 0)[..., None], white, black)
    rr = np.random.default_rng(s + 4)
    paths = []
    for _ in range(220):
        x, y, a, ln = rr.uniform(), rr.uniform(), rr.uniform(0, 2 * np.pi), rr.uniform(0.01, 0.05)
        paths.append((walk(rr, (x, y), 4, ln / 4, 0.2, a), rr.uniform(0.6, 2.2)))
    scuff = strokes(paths)
    alb = mix(alb, np.where((chk == 0)[..., None], rgb(150, 144, 136), rgb(92, 92, 98)), scuff * 0.35)
    alb = mix(alb, rgb(60, 56, 52), seam * 0.8)
    h = (hash01(tid, 6) - 0.5) * 0.12 - seam * 0.5 + noise(60, s + 6) * 0.015 - scuff * 0.02
    rough = 0.2 + 0.05 * noise(7, s + 7) + scuff * 0.25 + seam * 0.4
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
