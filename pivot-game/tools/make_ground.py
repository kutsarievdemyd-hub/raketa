"""More HD textures, for the land outside the towns: sand, rock, snow, the floor of a wood, dirt,
gravel, lava rock, cobbles, planks, ice, thatch, bark. Made the same way as make_textures.py's.

Run:  python3 make_ground.py [name ...]
"""
import sys
import time

import numpy as np

import make_textures as mt
from make_textures import N, U, V, f32, box_down, fbm, hash01, mix, noise, ramp, rgb, rounded_rect, save, sstep, strokes, walk, worley, wrap_dist


def warp(a, dx, dy):
    """`a` read at places shifted by dx, dy (in pixels), round the tile's edges."""
    j, i = np.indices((N, N), dtype=np.float32)
    x, y = i + dx, j + dy
    x0, y0 = np.floor(x).astype(np.int32), np.floor(y).astype(np.int32)
    fx, fy = x - x0, y - y0
    g = lambda q, p: a[np.mod(q, N), np.mod(p, N)]
    return (g(y0, x0) * (1 - fx) + g(y0, x0 + 1) * fx) * (1 - fy) + (g(y0 + 1, x0) * (1 - fx) + g(y0 + 1, x0 + 1) * fx) * fy


def cells(cx, seed, cy=None, jitter=0.9):
    """worley, plus where in its cell each point is, from the cell's own middle (in cells)."""
    cy = cy or cx
    r = np.random.default_rng(seed)
    px = (r.random((cy, cx)) * jitter + (1 - jitter) * 0.5).astype(f32)
    py = (r.random((cy, cx)) * jitter + (1 - jitter) * 0.5).astype(f32)
    gx, gy = U * cx, V * cy
    ix, iy = np.floor(gx).astype(np.int32), np.floor(gy).astype(np.int32)
    fx, fy = gx - ix, gy - iy
    f1 = np.full((N, N), 9.0, f32)
    f2 = np.full((N, N), 9.0, f32)
    ox = np.zeros((N, N), f32)
    oy = np.zeros((N, N), f32)
    idx = np.zeros((N, N), np.int32)
    for dy in (-1, 0, 1):
        ny = (iy + dy) % cy
        for dx in (-1, 0, 1):
            nx = (ix + dx) % cx
            ddx = fx - dx - px[ny, nx]
            ddy = fy - dy - py[ny, nx]
            d = np.sqrt(ddx * ddx + ddy * ddy)
            c = d < f1
            f2 = np.where(c, f1, np.minimum(f2, d))
            idx = np.where(c, ny * cx + nx, idx)
            ox, oy = np.where(c, ddx, ox), np.where(c, ddy, oy)
            f1 = np.where(c, d, f1)
    return f1, f2, idx, ox, oy


def scraps(count, seed, long, wide, share=1.0, tip=1.0):
    """Little leaf-shaped things lying about, one to a cell: (mask, id, height across it, where along it -1..1)."""
    f1, _, i, x, y = cells(count, seed, None, 0.95)
    a = hash01(i, 5) * np.pi * 2
    u = x * np.cos(a) + y * np.sin(a)
    v = -x * np.sin(a) + y * np.cos(a)
    k = u / long
    w = wide * np.clip(1 - np.abs(k) ** (1.6 * tip), 0, 1)
    m = (1 - sstep(0.75, 1.0, np.abs(v) / np.maximum(w, 1e-4))) * (np.abs(k) < 1) * (hash01(i, 6) < share)
    return m.astype(f32), i, (1 - np.abs(v) / np.maximum(w, 1e-3)).clip(0, 1) * m, k


def sand():
    """Dry beach sand: grains, wind ripples that wander, a shell or a pebble here and there. Tile 4 m."""
    s = 3000
    lump = fbm(5, 4, s + 1, 0.55)
    grain = noise(1000, s + 2)
    coarse, _, gid = worley(520, s + 3)
    speck = (1 - sstep(0.12, 0.3, coarse)) * (hash01(gid, 1) < 0.22)
    # ripples: lines across the wind, bent, fading out in places
    bend = noise(3, s + 4) * 0.42 + noise(9, s + 5) * 0.12
    ph = (V * 34 + bend * 2.4 + np.sin(U * 2 * np.pi) * 0.4) * 2 * np.pi
    ripple = (np.sin(ph) * 0.5 + 0.5) ** 1.4
    where = sstep(-0.7, 0.9, noise(4, s + 6)) * 0.85
    dents = sstep(1.0, 2.2, noise(26, s + 7))
    h = lump * 5.0 + ripple * where * 5.0 + grain * 0.28 + speck * 0.7 - dents * 5.0
    tone = 0.5 + 0.16 * lump + 0.10 * (ripple - 0.5) * where + 0.09 * grain
    alb = ramp(tone, (0.0, (196, 166, 118)), (0.5, (226, 201, 154)), (1.0, (243, 226, 188)))
    alb = mix(alb, ramp(hash01(gid, 2), (0, (150, 118, 84)), (0.5, (236, 226, 206)), (1, (120, 104, 92))), speck * 0.6)
    f1, _, sid, sx, sy = cells(22, s + 8)
    shell = (hash01(sid, 3) < 0.09) * (1 - sstep(0.075, 0.1, np.hypot(sx * 1.25, sy)))
    rib = 0.5 + 0.5 * np.cos(np.arctan2(sy + 0.08, sx) * 26)
    alb = mix(alb, ramp(hash01(sid, 4), (0, (246, 238, 224)), (0.5, (238, 206, 186)), (1, (214, 190, 170))) * (0.86 + 0.14 * rib)[..., None], shell)
    h += shell * (3.0 * (1 - (f1 / 0.1).clip(0, 1) ** 2) + rib * 0.5)
    save("sand", alb, h, 0.93 - speck * 0.2 - shell * 0.35, 4.0, 0.8)


def rock():
    """A cliff: beds of stone lying on each other, broken into blocks along cracks, lichen on top. Tile 6 m."""
    s = 3100
    wx = noise(4, s + 1) * 34 + noise(13, s + 2) * 11
    wy = noise(4, s + 3) * 30 + noise(13, s + 4) * 10
    h = np.zeros((N, N), f32)
    tone = np.zeros((N, N), f32)
    crack = np.zeros((N, N), f32)
    for k, (cx, cy, high, deep) in enumerate(((5, 9, 70, 26), (12, 22, 26, 12), (31, 52, 9, 5))):
        f1, f2, i, x, y = cells(cx, s + 10 + k, cy, 0.95)
        gx, gy = hash01(i, 1) - 0.5, hash01(i, 2) - 0.5
        face = (gx * x + gy * y) * 1.5 + hash01(i, 3) * 0.75
        f1, f2, face, t = (warp(q, wx, wy) for q in (f1, f2, face, hash01(i, 4)))
        edge = 1 - sstep(0.0, (0.07, 0.09, 0.13)[k], f2 - f1)
        broken = sstep(-0.9, 0.6, noise((6, 11, 24)[k], s + 20 + k))
        h += face * high - edge * deep * broken
        tone += (t - 0.5) * (0.5, 0.34, 0.24)[k]
        crack = np.maximum(crack, edge * broken * (1.0, 0.75, 0.5)[k])
    beds = noise(30, s + 30, 11.0, 0.05) * 0.6 + noise(90, s + 31, 14.0, 0.03) * 0.4
    grit = noise(420, s + 32) * 0.5 + noise(900, s + 33) * 0.5
    h += beds * 3.2 + grit * 0.9 + fbm(40, 4, s + 34, 0.6) * 2.4
    t = 0.5 + tone * 0.62 + beds * 0.09 + grit * 0.045
    alb = ramp(t, (0.0, (92, 86, 82)), (0.35, (128, 121, 113)), (0.65, (158, 150, 139)), (1.0, (190, 180, 164)))
    alb = mix(alb, alb * rgb(255, 232, 204) * 1.02, sstep(0.3, 1.5, noise(5, s + 35)) * 0.8)
    alb *= (1 - 0.62 * crack)[..., None]
    lich = sstep(0.75, 1.3, fbm(16, 5, s + 36, 0.7)) * (1 - crack)
    alb = mix(alb, ramp(sstep(-1, 1, noise(7, s + 37)), (0, (150, 152, 104)), (1, (196, 190, 160))), lich * 0.5)
    save("rock", alb, h, 0.86 + 0.06 * crack - 0.05 * grit.clip(-1, 1), 6.0, 0.95)


def snow():
    """Snow some wind has been at: soft lumps, little drifts, a crust that glitters. Tile 5 m."""
    s = 3200
    soft = fbm(4, 3, s + 1, 0.5)
    drift = noise(20, s + 2, 4.0, 0.35)
    drift2 = noise(52, s + 3, 3.0, 0.2)
    ridge = np.maximum(drift, 0) ** 1.2 * 0.8 + np.maximum(drift2, 0) * 0.3
    grain = noise(1000, s + 4)
    lumps = sstep(1.3, 2.4, noise(120, s + 5))
    h = soft * 9.0 + ridge * 6.0 + lumps * 4.0 + grain * 0.35 + noise(330, s + 6) * 0.5
    shade = 0.62 + soft * 0.08 + ridge * 0.13 + grain * 0.03 + lumps * 0.08
    alb = ramp(shade, (0.0, (212, 224, 240)), (0.4, (233, 240, 249)), (0.7, (245, 248, 252)), (1.0, (253, 253, 254)))
    f1, _, i = worley(420, s + 7)
    glint = (1 - sstep(0.1, 0.24, f1)) * (hash01(i, 1) < 0.10)
    save("snow", alb, h, 0.84 + grain * 0.03 - glint * 0.6, 5.0, 0.7)


def litter():
    """The floor of a wood: needles, last year's leaves, twigs, moss, a bit of earth. Tile 3 m."""
    s = 3300
    r = np.random.default_rng(s)
    lump = fbm(6, 4, s + 1, 0.55)
    earth = ramp(0.5 + lump * 0.16 + noise(500, s + 2) * 0.1, (0, (58, 44, 30)), (0.5, (86, 66, 45)), (1, (116, 92, 64)))
    alb = earth
    h = lump * 7.0 + noise(500, s + 3) * 0.5
    rough = np.full((N, N), 0.92, f32)
    # needles: thin strokes any way they like, in layers
    for k in range(7):
        b = noise(560, s + 10 + k, 15.0, r.uniform(0, np.pi))
        m = (1 - sstep(0.0, 0.42, np.abs(b))) * sstep(-0.6, 0.9, noise(30, s + 20 + k))
        c = ((128, 92, 52), (150, 112, 66), (104, 74, 44), (168, 134, 82), (122, 104, 58), (92, 70, 46), (140, 98, 54))[k]
        alb = mix(alb, rgb(*c) * (0.92 + 0.1 * noise(300, s + 30 + k).clip(-1, 1))[..., None], m * 0.8)
        h = np.maximum(h, h * 0.4 + m * 2.2 + lump * 4.2)
    # leaves, three sizes, curling up at the edges
    for k, (n, l, w, sh) in enumerate(((58, 0.42, 0.2, 0.5), (76, 0.4, 0.17, 0.5), (44, 0.4, 0.22, 0.38))):
        m, i, ac, al = scraps(n, s + 40 + k, l, w, sh)
        m = m * sstep(-0.9, 0.3, noise(9, s + 50 + k))
        c = ramp(hash01(i, 8), (0, (150, 96, 46)), (0.3, (184, 128, 62)), (0.55, (122, 88, 48)), (0.8, (166, 146, 78)), (1, (110, 116, 56)))
        vein = 1 - 0.18 * (1 - sstep(0.0, 0.16, np.abs(ac - 1)))
        alb = mix(alb, c * (0.8 + 0.26 * ac)[..., None] * vein[..., None], m)
        h = np.where(m > 0.5, lump * 7.0 + 2.6 + (1 - ac) * 2.2 + k * 0.8, h)
        rough = rough - m * 0.12
    # moss, in cushions
    f1, _, i = worley(64, s + 60)
    moss = sstep(0.35, 1.7, noise(5, s + 61) + noise(26, s + 62) * 0.45 + noise(120, s + 65) * 0.3) * 0.86
    alb = mix(alb, ramp(0.5 + 0.3 * (1 - f1) + noise(700, s + 63) * 0.12, (0, (60, 70, 32)), (0.5, (90, 104, 48)), (1, (126, 138, 70))), moss)
    h = mix(h[..., None], (lump * 7 + 5 * (1 - f1) + noise(700, s + 64) * 0.9)[..., None], moss)[..., 0]
    # twigs
    paths = []
    for _ in range(46):
        a = r.uniform(0, np.pi * 2)
        paths.append(walk(r, (r.random(), r.random()), int(r.integers(4, 9)), 0.014, 0.25, a))
    tw = _twigs(paths, r)
    alb = mix(alb, rgb(112, 88, 64) * (0.8 + 0.4 * tw)[..., None], sstep(0.2, 0.5, tw))
    h += tw * 9.0
    save("litter", alb, h, rough, 3.0, 0.75)


def _twigs(paths, r):
    from PIL import Image, ImageDraw, ImageFilter
    im = Image.new("L", (N, N), 0)
    d = ImageDraw.Draw(im)
    for p in paths:
        w = int(r.integers(4, 11))
        for ox in (-N, 0, N):
            for oy in (-N, 0, N):
                d.line([(x * N + ox, y * N + oy) for x, y in p], fill=255, width=w, joint="curve")
    return np.asarray(im.filter(ImageFilter.GaussianBlur(2.2)), f32) / 255.0


def dirt():
    """A dirt road: trodden earth, stones pressed into it, cracks where it dried. Tile 4 m."""
    s = 3400
    lump = fbm(5, 5, s + 1, 0.58)
    fine = noise(900, s + 2) * 0.6 + noise(300, s + 3) * 0.4
    f1, f2, i, x, y = cells(70, s + 4)
    size = 0.13 + 0.2 * hash01(i, 1) ** 2
    st = (1 - sstep(size * 0.8, size, f1 * (1 + 0.2 * np.sin(np.arctan2(y, x) * 3 + hash01(i, 2) * 6)))) * (hash01(i, 3) < 0.4)
    g1, _, j = worley(230, s + 5)
    gr = (1 - sstep(0.18, 0.32, g1)) * (hash01(j, 3) < 0.4)
    c1, c2, _ = worley(16, s + 6)
    c1, c2 = warp(c1, noise(20, s + 7) * 14, noise(20, s + 8) * 14), warp(c2, noise(20, s + 7) * 14, noise(20, s + 8) * 14)
    cr = (1 - sstep(0.0, 0.035, c2 - c1)) * sstep(0.2, 1.1, noise(4, s + 9))
    alb = ramp(0.5 + lump * 0.17 + fine * 0.07, (0, (106, 78, 52)), (0.5, (148, 114, 78)), (1, (184, 152, 110)))
    alb = mix(alb, ramp(hash01(i, 5), (0, (122, 114, 104)), (0.5, (158, 146, 128)), (1, (188, 178, 160))), st * 0.9)
    alb = mix(alb, ramp(hash01(j, 5), (0, (110, 92, 72)), (1, (190, 170, 138))), gr * 0.6)
    alb *= (1 - 0.45 * cr)[..., None]
    h = lump * 9 + fine * 0.8 + st * 7 * (1 - (f1 / size).clip(0, 1) ** 2) + gr * 1.6 - cr * 6
    save("dirt", alb, h, 0.94 - st * 0.12, 4.0, 0.75)


def gravel():
    """Loose stones of a stream bed or a yard, three sizes on top of each other. Tile 2.5 m."""
    s = 3500
    h = noise(8, s + 1) * 2.0 - 8.0
    alb = np.broadcast_to(rgb(84, 76, 66), (N, N, 3)).copy()
    rough = np.full((N, N), 0.92, f32)
    grit = noise(800, s + 2)
    for k, (n, big, sh) in enumerate(((150, 5.0, 1.0), (72, 12.0, 0.9), (36, 22.0, 0.5))):
        f1, f2, i, x, y = cells(n, s + 10 + k, None, 0.85)
        a = hash01(i, 1) * np.pi
        u, v = x * np.cos(a) + y * np.sin(a), (-x * np.sin(a) + y * np.cos(a)) * (1.0 + 0.6 * hash01(i, 2))
        an = np.arctan2(v, u)
        q = np.hypot(u, v) * (1 + 0.07 * np.sin(an * 3 + hash01(i, 3) * 6) + 0.05 * np.sin(an * 5 + hash01(i, 4) * 6))
        size = np.minimum(0.34 + 0.16 * hash01(i, 5), 0.5)
        dome = np.sqrt(np.clip(1 - (q / size) ** 2.6, 0, 1))
        on = (dome > 0) & (hash01(i, 6) < sh)
        hh = dome * big + (hash01(i, 7) - 0.4) * big * 0.7 + grit * 0.15
        win = on & (hh > h)
        c = ramp(hash01(i, 8), (0, (112, 108, 104)), (0.25, (150, 144, 136)), (0.5, (176, 160, 138)), (0.7, (196, 190, 180)), (0.85, (134, 116, 98)), (1, (98, 102, 110)))
        vein = 1 - 0.14 * sstep(0.8, 1.4, noise(60, s + 20 + k, 4.0, 0.7))
        c = c * (0.62 + 0.42 * dome + 0.03 * grit)[..., None] * vein[..., None]
        alb = np.where(win[..., None], c, alb * np.where(on & ~win, 0.98, 1.0)[..., None])
        rough = np.where(win, 0.72 + 0.12 * hash01(i, 9), rough)
        h = np.where(win, hh, h)
    save("gravel", alb, h, rough, 2.5, 0.85)


def basalt():
    """What a lava flow turns into: black clinker, folds like rope, holes where the gas was, rust. Tile 5 m."""
    s = 3600
    wx, wy = noise(5, s + 1) * 70 + noise(14, s + 2) * 18, noise(5, s + 3) * 70 + noise(14, s + 4) * 18
    rope = warp((np.sin(V * 2 * np.pi * 26) * 0.5 + 0.5) ** 0.7, wx, wy)
    where = sstep(0.0, 1.0, noise(4, s + 5))
    f1, f2, i, x, y = cells(26, s + 6)
    f1, f2 = warp(f1, wx * 0.5, wy * 0.5), warp(f2, wx * 0.5, wy * 0.5)
    clink = (1 - f1) * (0.6 + 0.6 * warp(hash01(i, 1), wx * 0.5, wy * 0.5))
    edge = 1 - sstep(0.0, 0.12, f2 - f1)
    lump = fbm(9, 6, s + 7, 0.66)
    g1, _, j = worley(170, s + 8)
    hole = (1 - sstep(0.14, 0.3, g1)) * (hash01(j, 1) < 0.5)
    h = lump * 13 + mix((clink * 26 - edge * 12)[..., None], (rope * 15)[..., None], where)[..., 0] - hole * 4 + noise(700, s + 9) * 0.8
    t = 0.42 + lump * 0.13 + 0.15 * (rope - 0.5) * where + 0.12 * (clink - 0.6) * (1 - where) - hole * 0.16
    alb = ramp(t, (0, (24, 23, 25)), (0.4, (48, 46, 49)), (0.75, (82, 78, 79)), (1, (118, 110, 106)))
    alb = mix(alb, rgb(116, 66, 44), sstep(1.0, 2.0, fbm(8, 4, s + 10, 0.6)) * 0.5)
    alb = mix(alb, rgb(150, 144, 132), sstep(1.5, 2.4, fbm(12, 4, s + 11, 0.7)) * 0.4)
    save("basalt", alb, h, 0.82 + 0.1 * hole - 0.16 * where * rope, 5.0, 0.9)


def cobble():
    """Cobblestones: rows of rounded setts a bit out of line, sand and moss between them. Tile 2.4 m."""
    s = 3700
    n = 22
    y = V * n + noise(5, s + 1) * 0.10
    row = np.floor(y).astype(np.int32)
    k = 19
    x = U * k + (row % 2) * 0.5 + (hash01(np.mod(row, n), 1) - 0.5) * 0.4 + noise(6, s + 2) * 0.08
    col = np.floor(x).astype(np.int32)
    i = np.mod(row, n) * 97 + np.mod(col, k)
    fx, fy = x - col - 0.5, y - row - 0.5
    fx = fx + (hash01(i, 2) - 0.5) * 0.08
    fy = fy + (hash01(i, 3) - 0.5) * 0.08
    hx, hy = 0.43 + 0.04 * hash01(i, 4), 0.425 + 0.04 * hash01(i, 5)
    e = -rounded_rect(fx, fy, hx, hy, 0.2) + noise(150, s + 3) * 0.008
    top = sstep(0.0, 0.035, e)
    dome = np.sqrt(np.clip(e / 0.3, 0, 1))
    grit = noise(700, s + 4) * 0.5 + noise(260, s + 5) * 0.5
    h = -9 + top * (6 + 11 * dome + 3.5 * hash01(i, 6)) + grit * 0.55 + (fx * (hash01(i, 7) - 0.5) + fy * (hash01(i, 8) - 0.5)) * 10 * top
    c = ramp(hash01(i, 9), (0, (106, 104, 106)), (0.3, (134, 130, 128)), (0.55, (152, 144, 134)), (0.8, (120, 122, 130)), (1, (166, 152, 136)))
    c = c * (0.76 + 0.26 * dome + 0.05 * grit)[..., None]
    gap = ramp(0.5 + noise(500, s + 6) * 0.2, (0, (70, 60, 48)), (1, (132, 116, 94)))
    moss = sstep(0.3, 1.2, noise(6, s + 7))
    gap = mix(gap, rgb(78, 100, 46) * (0.9 + 0.12 * noise(600, s + 8).clip(-1, 1))[..., None], moss)
    save("cobble", mix(gap, c, top), h, 0.94 - top * (0.22 + 0.1 * dome), 2.4, 0.95)


def planks():
    """Boards that have been out in the weather: silver-grey, cracked, nail heads, gaps. Tile 2.4 m (12 boards)."""
    s = 3800
    n = 12
    T = 2.4
    y = V * n
    b = np.floor(y).astype(np.int32)
    fy = y - b
    cut = hash01(b, 1)
    along = np.mod(U - cut, 1.0)
    half_ = (along > 0.5).astype(np.int32)
    i = b * 2 + half_
    al = np.mod(along, 0.5) * T * 1000
    ac = (np.abs(fy - 0.5) - 0.5) * -T * 1000 / n
    e = np.minimum(np.minimum(al, 0.5 * T * 1000 - al), ac) + noise(200, s + 1) * 0.5
    top = sstep(2.0, 3.4, e)
    # the grain: long lines that swerve round knots
    kx, ky = (hash01(i, 2) * 0.8 + 0.1) * 0.5 * T * 1000, (hash01(i, 3) * 0.7 + 0.15) * T * 1000 / n
    dx, dy = (al - kx) / 52.0, (fy * T * 1000 / n - ky) / 13.0
    q = np.hypot(dx, dy)
    knot = (hash01(i, 4) < 0.55)
    bend = np.where(knot, np.sign(dy) * 9.0 * np.exp(-q * 0.8), 0)
    ln = fy * T * 1000 / n + bend + noise(3, s + 2, 5.0) * 5 + noise(12, s + 3, 9.0) * 2
    g = np.sin(ln * (0.75 + 0.3 * hash01(i, 5)) * 1.7 + hash01(i, 6) * 40) * 0.5 + 0.5
    g2 = noise(640, s + 4, 26.0)
    ring = np.where(knot, (np.sin(q * 11) * 0.5 + 0.5) * np.exp(-(q * 1.1) ** 4), 0)
    core = np.where(knot, 1 - sstep(0.55, 0.8, q), 0)
    crack = sstep(1.5, 2.1, noise(110, s + 5, 22.0)) * top
    t = 0.5 + 0.16 * (g - 0.5) + 0.07 * g2 + 0.3 * (hash01(i, 7) - 0.5)
    alb = ramp(t, (0, (96, 86, 76)), (0.4, (140, 129, 116)), (0.7, (170, 159, 144)), (1, (198, 188, 172)))
    alb = mix(alb, ramp(t, (0, (110, 78, 52)), (1, (190, 150, 106))), hash01(i, 8) * 0.55 * sstep(-1, 1, noise(5, s + 6)))
    alb = mix(alb, rgb(78, 58, 44), core * 0.8 + ring * 0.2)
    nail = np.zeros((N, N), f32)
    for a in (34.0, 0.5 * T * 1000 - 34.0):
        for w in (0.24, 0.76):
            nail = np.maximum(nail, 1 - sstep(4.0, 5.2, np.hypot(al - a, (fy - w) * T * 1000 / n)))
    alb = mix(alb, rgb(84, 66, 58), nail * 0.9)
    alb *= (1 - 0.55 * crack)[..., None]
    alb = mix(np.broadcast_to(rgb(30, 26, 22), (N, N, 3)), alb, top)
    cup = -1.6 * (2 * (fy - 0.5)) ** 2 * np.where(hash01(i, 9) < 0.5, 1, -0.6)
    h = -13 * (1 - top) + top * ((g - 0.5) * 1.1 + g2 * 0.28 + cup + (hash01(i, 10) - 0.5) * 2.4) - crack * 2.4 - nail * 0.9
    save("planks", alb, h, 0.86 + 0.08 * (1 - top) - nail * 0.3, T, 0.9)


def ice():
    """A frozen lake: dark and clear in places, white cracks through it, bubbles, a dusting of snow. Tile 6 m."""
    s = 3900
    r = np.random.default_rng(s)
    deep = fbm(4, 4, s + 1, 0.5)
    alb = ramp(0.5 + deep * 0.17, (0, (92, 146, 178)), (0.5, (138, 188, 212)), (1, (188, 220, 234)))
    c = np.zeros((N, N), f32)
    for k, (n, w) in enumerate(((5, 0.012), (13, 0.016), (30, 0.02))):
        a, b, _ = worley(n, s + 10 + k)
        a, b = warp(a, noise(12, s + 20 + k) * 16, noise(12, s + 30 + k) * 16), warp(b, noise(12, s + 20 + k) * 16, noise(12, s + 30 + k) * 16)
        c = np.maximum(c, (1 - sstep(0, w * 2.2, b - a)) * (1.0, 0.7, 0.45)[k] * sstep(-1.0, 0.4, noise(6, s + 40 + k)))
    haze = sstep(0.3, 1.8, fbm(8, 5, s + 50, 0.6))
    f1, _, i = worley(120, s + 51)
    bub = (1 - sstep(0.12, 0.2, f1)) * (hash01(i, 1) < 0.2) * sstep(0.2, 1.0, noise(5, s + 52))
    alb = mix(alb, rgb(236, 246, 252), np.clip(c * 0.85 + haze * 0.35 + bub * 0.7, 0, 1))
    dust = sstep(0.7, 1.6, fbm(5, 6, s + 53, 0.62))
    alb = mix(alb, rgb(246, 250, 254), dust * 0.92)
    h = deep * 1.2 - c * 1.4 + dust * 3.0 + noise(500, s + 54) * 0.05
    save("ice", alb, h, 0.1 + 0.25 * c + 0.7 * dust + 0.08 * haze, 6.0, 0.6)


def thatch():
    """Straw, palm leaves or reeds laid in courses, frayed at the ends. Tile 2 m (6 courses)."""
    s = 4000
    n = 6
    fray = noise(260, s + 1) * 0.05 + noise(60, s + 2) * 0.05
    y = V * n + fray
    fy = np.mod(y, 1.0)
    c = np.mod(np.floor(y), n).astype(np.int32)
    straw = noise(620, s + 3, 24.0, np.pi / 2)
    straw2 = noise(300, s + 4, 16.0, np.pi / 2 + 0.06)
    straw3 = noise(430, s + 5, 20.0, np.pi / 2 - 0.05)
    t = 0.5 + 0.13 * straw + 0.1 * straw2 + 0.09 * straw3 + 0.10 * (hash01(c, 1) - 0.5)
    alb = ramp(t, (0, (92, 70, 40)), (0.35, (156, 124, 72)), (0.65, (200, 168, 104)), (1, (236, 212, 150)))
    shade = 0.5 + 0.5 * sstep(0.0, 0.34, fy)
    alb = alb * (0.55 + 0.45 * shade)[..., None]
    alb = mix(alb, alb * rgb(206, 214, 190), sstep(0.2, 1.4, noise(5, s + 6)) * 0.6)
    h = fy * 34 + straw * 1.8 + straw2 * 1.6 + straw3 * 1.4
    save("thatch", alb, h, np.full((N, N), 0.93, f32), 2.0, 0.6)


def bark():
    """Bark: long plates with deep furrows between them. Runs up the tree. Tile 1.2 m."""
    s = 4100
    wx, wy = noise(6, s + 1) * 24 + noise(18, s + 2) * 8, noise(5, s + 3) * 30
    f1, f2, i, x, y = cells(22, s + 4, 6, 0.95)
    f1, f2, a, b = (warp(q, wx, wy) for q in (f1, f2, hash01(i, 1), hash01(i, 2)))
    gap = 1 - sstep(0.02, 0.2, f2 - f1)
    fib = noise(420, s + 5, 9.0, np.pi / 2)
    fib2 = noise(130, s + 6, 6.0, np.pi / 2)
    lump = fbm(16, 4, s + 7, 0.6)
    h = (1 - gap) * (10 + 5 * a) + fib * 0.7 + fib2 * 1.2 + lump * 1.5
    t = 0.5 + 0.2 * (b - 0.5) + 0.08 * fib + 0.09 * fib2 + 0.06 * lump
    alb = ramp(t, (0, (70, 54, 42)), (0.4, (112, 90, 70)), (0.7, (142, 118, 94)), (1, (176, 152, 124)))
    alb *= (1 - 0.6 * gap)[..., None]
    alb = mix(alb, rgb(112, 124, 76), sstep(0.8, 1.7, fbm(7, 5, s + 8, 0.65)) * (1 - gap) * 0.45)
    save("bark", alb, h, 0.92 - 0.04 * fib.clip(-1, 1), 1.2, 0.8)


ALL = [sand, rock, snow, litter, dirt, gravel, basalt, cobble, planks, ice, thatch, bark]

if __name__ == "__main__":
    want = sys.argv[1:]
    for f in ALL:
        if not want or f.__name__ in want:
            t0 = time.time()
            f()
            print(f"{f.__name__}: {time.time() - t0:.1f} s", flush=True)
