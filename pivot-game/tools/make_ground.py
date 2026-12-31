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
    """Beach sand the wind and many feet have been at: ripples with a steep side, dark grains gathered in the troughs,
    shells, pebbles, bits of weed, dents. Tile 4 m."""
    s = 3000
    lump = fbm(5, 4, s + 1, 0.55)
    grain = noise(1000, s + 2)
    coarse, _, gid = worley(520, s + 3)
    speck = (1 - sstep(0.12, 0.3, coarse)) * (hash01(gid, 1) < 0.22)
    # ripples across the wind, that split and run together: a wave whose phase wanders, sharper on one side
    bend = noise(3, s + 4) * 0.42 + noise(9, s + 5) * 0.16 + noise(22, s + 15) * 0.05
    ph = V * 38 + bend * 2.6 + np.sin(U * 2 * np.pi) * 0.4
    t = np.mod(ph, 1.0)
    ripple = np.where(t < 0.68, sstep(0.0, 0.68, t), 1 - sstep(0.68, 1.0, t))
    where = sstep(-1.1, 0.7, noise(4, s + 6)) * (0.35 + 0.65 * sstep(-0.8, 0.8, noise(13, s + 16)))
    # dents of feet long gone
    d1, _, di, dx, dy = cells(13, s + 17)
    da = hash01(di, 2) * np.pi * 2
    du, dv = dx * np.cos(da) + dy * np.sin(da), -dx * np.sin(da) + dy * np.cos(da)
    dr = np.hypot(du / 0.34, dv / 0.15) + noise(30, s + 18) * 0.09
    on = (hash01(di, 3) < 0.30)
    dent = on * (1 - sstep(0.35, 1.0, dr))
    lip = on * np.exp(-((dr - 1.12) / 0.16) ** 2)
    where = where * (1 - dent * 0.8)
    small = sstep(1.0, 2.2, noise(26, s + 7))
    h = lump * 5.0 + ripple * where * 7.0 + grain * 0.3 + speck * 0.8 - small * 4.0 - dent * 16.0 + lip * 5.0
    trough = (1 - ripple) * where
    tone = 0.52 + 0.085 * lump + 0.15 * (ripple - 0.5) * where + 0.09 * grain - dent * 0.10 + lip * 0.05
    alb = ramp(tone, (0.0, (190, 158, 110)), (0.5, (226, 201, 154)), (1.0, (246, 230, 194)))
    dark = (hash01(gid, 5) < 0.10 + 0.5 * trough) * (1 - sstep(0.16, 0.34, coarse))
    alb = mix(alb, rgb(146, 112, 76), dark * 0.38)
    alb = mix(alb, ramp(hash01(gid, 2), (0, (150, 118, 84)), (0.5, (240, 230, 210)), (1, (120, 104, 92))), speck * 0.6)
    f1, _, sid, sx, sy = cells(26, s + 8)
    kind = hash01(sid, 3)
    a = hash01(sid, 6) * np.pi * 2
    u, v = sx * np.cos(a) + sy * np.sin(a), -sx * np.sin(a) + sy * np.cos(a)
    big = 0.7 + 0.6 * hash01(sid, 7)
    fan = np.arctan2(u, v + 0.075 * big)
    rad = np.hypot(u, v + 0.075 * big) / big
    shell = (kind < 0.11) * (1 - sstep(0.125, 0.14, rad + 0.006 * np.cos(fan * 22))) * (1 - sstep(0.95, 1.1, np.abs(fan)))
    rib = 0.5 + 0.5 * np.cos(fan * 22)
    band = 0.5 + 0.5 * np.cos(rad * 150)
    alb = mix(alb, ramp(hash01(sid, 4), (0, (248, 240, 228)), (0.5, (240, 200, 178)), (1, (206, 172, 158))) * (0.80 + 0.16 * rib + 0.06 * band)[..., None], shell)
    pr = 0.045 + 0.05 * hash01(sid, 8)
    peb = (kind > 0.90) * (1 - sstep(pr * 0.85, pr, np.hypot(u, v * 1.35)))
    alb = mix(alb, ramp(hash01(sid, 9), (0, (126, 120, 118)), (0.5, (176, 160, 142)), (1, (218, 210, 200))), peb)
    weed_m, wi, weed_h, _ = scraps(17, s + 9, 0.30, 0.035, 0.045)
    alb = mix(alb, ramp(hash01(wi, 7), (0, (92, 80, 48)), (1, (134, 116, 66))), weed_m * 0.75)
    h += shell * (4.0 + rib * 0.7) + peb * 9.0 * np.sqrt(np.clip(1 - (np.hypot(u, v * 1.35) / pr) ** 2, 0, 1)) + weed_h * 2.5
    save("sand", alb, h, 0.93 - speck * 0.2 - shell * 0.4 - peb * 0.3, 4.0, 0.8)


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
    """Snow some wind has been at: drifts with a sharp edge on one side, soft lumps, a crust that glitters. Tile 5 m."""
    s = 3200
    soft = fbm(4, 3, s + 1, 0.5)
    ph = V * 13 + U * 3 + noise(4, s + 2, 2.0, 0.25) * 0.55 + noise(12, s + 3, 2.0, 0.25) * 0.20
    t = np.mod(ph, 1.0)
    drift = np.where(t < 0.8, (t / 0.8) ** 1.6, 1 - sstep(0.8, 1.0, t)) * sstep(-0.5, 1.1, noise(6, s + 8, 2.0, 0.25))
    small = np.maximum(noise(52, s + 9, 3.5, 0.2), 0)
    grain = noise(1000, s + 4)
    lumps = sstep(1.5, 2.5, noise(120, s + 5))
    h = soft * 9.0 + drift * 11.0 + small * 1.6 + lumps * 3.0 + grain * 0.4 + noise(330, s + 6) * 0.5
    shade = 0.60 + soft * 0.06 + (drift - 0.35) * 0.22 + small * 0.03 + grain * 0.035 + lumps * 0.07
    alb = ramp(shade, (0.0, (204, 219, 239)), (0.4, (231, 239, 249)), (0.7, (245, 248, 252)), (1.0, (253, 253, 254)))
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
    """A dirt road: trodden earth, clods, stones pressed into it, plates where a puddle dried, straw, a tuft of green. Tile 4 m."""
    s = 3400
    lump = fbm(6, 5, s + 1, 0.6)
    fine = noise(900, s + 2) * 0.6 + noise(300, s + 3) * 0.4
    f1, f2, i, x, y = cells(70, s + 4)
    size = 0.13 + 0.2 * hash01(i, 1) ** 2
    an = np.arctan2(y, x)
    q = f1 * (1 + 0.13 * np.sin(an * 2 + hash01(i, 2) * 6) + 0.07 * np.sin(an * 3 + hash01(i, 7) * 6) + 0.05 * np.sin(an * 5 + hash01(i, 8) * 6))
    st = (1 - sstep(size * 0.8, size, q)) * (hash01(i, 3) < 0.5)
    halo = (1 - sstep(size, size * 1.7, q)) * (hash01(i, 3) < 0.5) - st  # earth pushed up round a stone, in its shade
    b1, _, bi, bx, by = cells(21, s + 12)
    bs = 0.10 + 0.13 * hash01(bi, 1)
    bq = b1 * (1 + 0.16 * np.sin(np.arctan2(by, bx) * 3 + hash01(bi, 2) * 6) + 0.07 * np.sin(np.arctan2(by, bx) * 7 + hash01(bi, 5) * 6))
    big = (1 - sstep(bs * 0.86, bs, bq)) * (hash01(bi, 3) < 0.30)
    g1, _, j = worley(230, s + 5)
    gr = (1 - sstep(0.18, 0.32, g1)) * (hash01(j, 3) < 0.5)
    clod = sstep(0.6, 1.5, noise(90, s + 13)) * sstep(-0.4, 0.9, noise(7, s + 14))
    dry = sstep(0.35, 1.0, noise(4, s + 9))
    c1, c2, ci = worley(24, s + 6)
    wx, wy = noise(24, s + 7) * 12, noise(24, s + 8) * 12
    c1, c2, plate = warp(c1, wx, wy), warp(c2, wx, wy), warp(hash01(ci, 4), wx, wy)
    cr = (1 - sstep(0.0, 0.07, c2 - c1)) * dry
    curl = sstep(0.32, 0.06, c2 - c1) * dry
    tone = 0.5 + lump * 0.10 + fine * 0.075 + clod * 0.05 + dry * (0.12 + 0.10 * (plate - 0.5)) + curl * 0.05
    alb = ramp(tone, (0, (102, 74, 49)), (0.5, (148, 114, 78)), (1, (194, 164, 122)))
    alb = mix(alb, ramp(hash01(j, 5), (0, (106, 88, 68)), (1, (196, 176, 144))), gr * 0.65)
    alb *= (1 - 0.18 * halo.clip(0, 1))[..., None]
    alb = mix(alb, ramp(hash01(i, 5), (0, (118, 110, 102)), (0.5, (158, 146, 128)), (1, (194, 184, 166))) * (0.94 + fine * 0.05)[..., None], st * 0.95)
    alb = mix(alb, ramp(hash01(bi, 6), (0, (128, 122, 116)), (0.6, (160, 148, 132)), (1, (186, 176, 160))) * (0.95 + 0.06 * noise(220, s + 15))[..., None], big)
    alb *= (1 - 0.5 * cr)[..., None]
    sm, si, sh, _ = scraps(40, s + 16, 0.42, 0.022, 0.16)
    alb = mix(alb, ramp(hash01(si, 7), (0, (190, 164, 104)), (1, (222, 200, 144))), sm * 0.9)
    tuft = sstep(2.15, 2.5, noise(9, s + 17) + 0.35 * noise(70, s + 18))
    blade = 0.5 + 0.5 * noise(420, s + 19, 4.0, 1.1).clip(-1.6, 1.6) / 1.6
    alb = mix(alb, ramp(blade, (0, (62, 78, 36)), (1, (128, 150, 74))), tuft * 0.85)
    dome = lambda d, r: np.sqrt(np.clip(1 - (d / r) ** 2, 0, 1))
    h = lump * 7 + fine * 0.9 + clod * 3.5 + st * 7 * dome(q, size) + halo.clip(0, 1) * 1.2 + big * 22 * dome(bq, bs) + gr * 1.7 - cr * 6 + curl * 1.6 + sh * 2.0 + tuft * (2 + 6 * blade)
    save("dirt", alb, h, 0.94 - st * 0.14 - big * 0.16, 4.0, 0.75)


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
    """Boards that have been out in the weather for years: silver-grey over brown, the soft wood worn away between the
    rings, knots with rings of their own, splits from the ends, nails and the rust below them, gaps. Tile 2.4 m (12 boards)."""
    s = 3800
    n = 12
    T = 2.4
    mm = T * 1000
    bw = mm / n
    y = V * n
    b = np.floor(y).astype(np.int32)
    fy = y - b
    along = np.mod(U - hash01(b, 1), 1.0)
    half_ = (along > 0.5).astype(np.int32)
    i = b * 2 + half_
    al = np.mod(along, 0.5) * mm  # mm from the board's left end
    ln = 0.5 * mm
    sy = (fy - 0.5) * bw
    out = noise(160, s + 1, 4.0) * 0.8 + noise(28, s + 11, 4.0) * 0.9
    e = -rounded_rect(al - ln / 2, sy, ln / 2, bw / 2, 5.0) + out
    top = sstep(2.0, 3.6, e)
    # the rings of a board sawn from a trunk: long arches, pushed aside by knots
    u, v = al / 1000.0, sy / bw
    cen = hash01(i, 21) * 1.6 - 0.2
    ring = (u - cen) ** 2 * (1.2 + 2.6 * hash01(i, 22)) + v * (2.6 + 4.0 * hash01(i, 23)) * np.where(hash01(i, 24) < 0.5, 1, -1) + hash01(i, 6) * 40
    ring += noise(4, s + 2, 5.0) * 0.30 + noise(16, s + 3, 9.0) * 0.10
    core = np.zeros((N, N), f32)
    eye = np.zeros((N, N), f32)
    for k, share in ((0, 0.5), (1, 0.28)):
        kx, ky = (hash01(i, 30 + k) * 0.84 + 0.08) * ln, (hash01(i, 32 + k) - 0.5) * 0.66 * bw
        size = 9.0 + 12.0 * hash01(i, 34 + k)
        q = np.hypot((al - kx) / 1.5, sy - ky) / size + noise(90, s + 40 + k) * 0.05
        on = hash01(i, 36 + k) < share
        w = np.exp(-(np.hypot((al - kx) / 4.5, sy - ky) / size / 1.35) ** 2) * on
        ring = ring * (1 - w) + (q * 1.15) * w
        core = np.maximum(core, on * (1 - sstep(0.75, 0.95, q)))
        eye = np.maximum(eye, on * (1 - sstep(0.12, 0.34, q + noise(200, s + 42 + k) * 0.05)))
    t = np.mod(ring * 2.4, 1.0)
    late = sstep(0.45, 0.93, t) * (1 - sstep(0.93, 1.0, t))
    fib = noise(700, s + 4, 26.0)
    fib2 = noise(240, s + 5, 30.0)
    # splits: from the ends inwards, along the grain
    lean = noise(9, s + 6, 6.0) * 0.05
    near = np.minimum(al, ln - al)
    split = np.zeros((N, N), f32)
    for k in range(3):
        at = (hash01(i * 2 + (al > ln / 2), 50 + k) - 0.5) * 0.8
        deep = 60 + 330 * hash01(i * 2 + (al > ln / 2), 53 + k) ** 2
        w = 1.9 * np.clip(1 - near / deep, 0, 1)
        split = np.maximum(split, (1 - sstep(w * 0.55, w + 0.01, np.abs(v - at - lean) * bw)) * (w > 0.05) * (hash01(i * 2 + (al > ln / 2), 56 + k) < 0.55))
    check = sstep(1.7, 2.3, noise(150, s + 7, 26.0)) * sstep(-0.2, 1.2, noise(7, s + 8, 2.0))
    crack = np.maximum(split, check * 0.75) * top
    tone = 0.5 + 0.10 * (0.5 - late) + 0.06 * fib + 0.05 * fib2 + 0.30 * (hash01(i, 7) - 0.5) + 0.05 * noise(12, s + 9, 3.0)
    grey = ramp(tone, (0, (104, 98, 92)), (0.4, (146, 139, 130)), (0.7, (176, 169, 158)), (1, (204, 198, 186)))
    brown = ramp(tone, (0, (98, 70, 46)), (0.5, (152, 114, 76)), (1, (196, 158, 114)))
    warm = (0.10 + 0.55 * hash01(i, 8) ** 2) * sstep(-1.2, 1.0, noise(5, s + 10, 3.0)) + 0.10 * late
    alb = mix(grey, brown, warm.clip(0, 1))
    alb = mix(alb, alb * rgb(150, 128, 108), late * 0.55)
    alb = mix(alb, rgb(112, 80, 54) * (0.86 + 0.26 * (np.sin(ring * 2.4 * np.pi * 4) * 0.5 + 0.5))[..., None], core * 0.72)
    alb = mix(alb, rgb(54, 38, 28), eye * 0.85)
    nail = np.zeros((N, N), f32)
    rust = np.zeros((N, N), f32)
    for a in (34.0, ln - 34.0):
        for k, w in enumerate((-0.26, 0.26)):
            d = np.hypot(al - a, sy - w * bw)
            nail = np.maximum(nail, 1 - sstep(3.6, 4.8, d))
            rust = np.maximum(rust, np.exp(-(np.hypot((al - a) / 3.2, sy - w * bw) / 9.0) ** 2) * (0.35 + 0.65 * hash01(i, 60 + k)))
    alb = mix(alb, alb * rgb(150, 104, 78), rust * 0.75)
    alb = mix(alb, rgb(74, 62, 58), nail * 0.9)
    alb *= (1 - 0.62 * crack)[..., None]
    alb *= (0.84 + 0.16 * sstep(2.0, 9.0, e))[..., None]
    green = sstep(12.0, 1.0, e + noise(110, s + 12) * 3.0) * sstep(0.2, 1.3, noise(7, s + 13))
    alb = mix(alb, rgb(112, 122, 82), green * 0.35)
    alb = mix(np.broadcast_to(rgb(30, 26, 22), (N, N, 3)), alb, top)
    cup = -1.6 * (2 * v) ** 2 * np.where(hash01(i, 9) < 0.5, 1, -0.6)
    h = -13 * (1 - top) + top * (late * 0.9 + fib * 0.22 + fib2 * 0.12 + core * 1.1 + cup + (hash01(i, 10) - 0.5) * 2.4 - 2.2 * (1 - sstep(2.0, 8.0, e))) - crack * 2.6 - nail * 0.9
    save("planks", alb, h, 0.86 + 0.08 * (1 - top) - nail * 0.3 - late * 0.05, T, 0.9)


def ice():
    """A frozen lake: clear and deep, sheets of cracks that go down into it, strings of bubbles, the lines of skates,
    a breath of snow the wind left in the scratches. Tile 6 m."""
    s = 3900
    r = np.random.default_rng(s)
    deep = fbm(4, 4, s + 1, 0.5)
    alb = ramp(0.5 + deep * 0.10, (0, (92, 146, 178)), (0.5, (134, 186, 210)), (1, (178, 214, 230)))
    c = np.zeros((N, N), f32)
    wall = np.zeros((N, N), f32)  # a crack seen down through the ice: a pale curtain on one side of it
    for k, (n, w) in enumerate(((4, 0.007), (9, 0.010), (24, 0.014))):
        wx, wy = noise(12, s + 20 + k) * 16 + noise(60, s + 60 + k) * 2, noise(12, s + 30 + k) * 16 + noise(60, s + 70 + k) * 2
        a, b, i = worley(n, s + 10 + k)
        a, b, own = warp(a, wx, wy), warp(b, wx, wy), warp(hash01(i, 1), wx, wy)
        here = sstep(-1.0, 0.4, noise(6, s + 40 + k))
        c = np.maximum(c, (1 - sstep(0, w * 2.0, b - a)) * (1.0, 0.75, 0.4)[k] * here)
        if k < 2:
            wall = np.maximum(wall, np.exp(-(b - a) / (0.10, 0.12)[k]) * (own > 0.5) * here * (0.55, 0.4)[k])
    curtain = 0.55 + 0.45 * noise(160, s + 45, 7.0, 0.7).clip(-1, 1)
    f1, _, i, x, y = cells(74, s + 51)
    rad = 0.06 + 0.22 * hash01(i, 2) ** 2
    zone = sstep(0.4, 1.2, noise(5, s + 52))
    bub = (1 - sstep(rad * 0.85, rad, f1)) * (hash01(i, 1) < 0.5) * zone
    rim = bub * sstep(rad * 0.45, rad * 0.95, f1)
    skates = []
    for _ in range(70):
        x0, y0, a = r.uniform(), r.uniform(), r.uniform(0, 2 * np.pi)
        bend, m = r.uniform(-1, 1) * 0.06, int(r.integers(14, 40))
        pts = []
        for _ in range(m):
            pts.append((x0, y0))
            a += bend
            x0, y0 = x0 + np.cos(a) * 0.012, y0 + np.sin(a) * 0.012
        skates.append((pts, r.uniform(0.7, 1.7)))
    sk = strokes(skates)
    haze = sstep(0.6, 2.2, fbm(8, 5, s + 50, 0.6))
    streak = noise(90, s + 53, 9.0, 0.35)
    dust = sstep(0.9, 2.4, noise(5, s + 54, 2.2, 0.35) + 0.45 * streak + 0.35 * noise(300, s + 55, 3.0, 0.35)) * 0.8
    dust = np.maximum(dust, sk * 0.35 * sstep(-0.6, 0.8, noise(24, s + 56)))
    alb = mix(alb, rgb(206, 232, 242), np.clip(wall * curtain, 0, 1) * 0.8)
    alb = mix(alb, rgb(236, 246, 252), np.clip(c * 0.8 + haze * 0.18 + rim * 0.65 + bub * 0.22 + sk * 0.34, 0, 1))
    alb = mix(alb, rgb(244, 249, 253), dust * 0.8)
    h = deep * 1.0 - c * 1.2 + dust * 1.6 - sk * 0.7 + noise(500, s + 57) * 0.04
    save("ice", alb, h, 0.09 + 0.25 * c + 0.6 * dust + 0.08 * haze + 0.25 * sk, 6.0, 0.6)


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
    """Bark: long plates that break across, each in layers, deep furrows between them, moss on one side, lichen. Runs up
    the tree. Tile 1.2 m."""
    s = 4100
    wx, wy = noise(6, s + 1) * 24 + noise(18, s + 2) * 8 + noise(70, s + 9) * 2, noise(5, s + 3) * 30 + noise(40, s + 10) * 5
    f1, f2, i, x, y = cells(20, s + 4, 6, 0.95)
    f1, f2, a, b, xx = (warp(q, wx, wy) for q in (f1, f2, hash01(i, 1), hash01(i, 2), x))
    e = f2 - f1
    # each plate: two or three layers, the upper ones smaller, with ragged edges
    rag = noise(60, s + 11, 3.0, np.pi / 2) * 0.03 + noise(200, s + 12, 3.0, np.pi / 2) * 0.012
    l1, l2, l3 = sstep(0.05, 0.11, e + rag), sstep(0.24, 0.28, e + rag * 1.6), sstep(0.46, 0.50, e + rag * 2.0)
    fib = noise(420, s + 5, 9.0, np.pi / 2)
    fib2 = noise(130, s + 6, 6.0, np.pi / 2)
    lump = fbm(16, 4, s + 7, 0.6)
    c1, c2, _ = worley(34, s + 13, 26)
    c1, c2 = warp(c1, wx * 0.5, wy), warp(c2, wx * 0.5, wy)
    crossw = (1 - sstep(0.0, 0.05, c2 - c1)) * sstep(0.1, 0.9, noise(12, s + 14)) * l1  # breaks across a plate
    h = l1 * (6 + 3 * a) + l2 * 2.6 + l3 * 2.0 + fib * 0.6 + fib2 * 1.0 + lump * 1.2 - crossw * 2.6 + xx * 3.0 * l1
    t = 0.40 + 0.2 * (b - 0.5) + 0.09 * fib + 0.09 * fib2 + 0.05 * lump + 0.09 * l2 + 0.08 * l3
    alb = ramp(t, (0, (66, 50, 39)), (0.4, (110, 88, 68)), (0.7, (148, 123, 98)), (1, (184, 160, 132)))
    lip = (sstep(0.02, 0.08, e + rag) - sstep(0.08, 0.2, e + rag)) + 0.6 * (sstep(0.21, 0.26, e + rag * 1.6) - sstep(0.26, 0.34, e + rag * 1.6))
    alb = mix(alb, rgb(150, 104, 72), lip.clip(0, 1) * 0.35)  # fresh, redder wood where a layer came off
    alb *= (0.30 + 0.70 * l1)[..., None]
    alb *= (1 - 0.40 * crossw)[..., None]
    moss = sstep(1.0, 2.0, fbm(7, 5, s + 8, 0.65) + 0.3 * (1 - l2))
    alb = mix(alb, ramp(0.5 + 0.2 * noise(500, s + 15), (0, (74, 92, 44)), (1, (138, 150, 84))), moss * 0.42)
    g1, _, j = worley(26, s + 16)
    spot = (hash01(j, 1) < 0.16) * (1 - sstep(0.16, 0.24, g1 + noise(120, s + 17) * 0.05)) * l1
    alb = mix(alb, rgb(178, 186, 164) * (0.92 + 0.1 * noise(420, s + 18))[..., None], spot * 0.6)
    save("bark", alb, h + spot * 0.7 + moss * 1.2, 0.92 - 0.04 * fib.clip(-1, 1), 1.2, 0.8)


ALL = [sand, rock, snow, litter, dirt, gravel, basalt, cobble, planks, ice, thatch, bark]

if __name__ == "__main__":
    want = sys.argv[1:]
    for f in ALL:
        if not want or f.__name__ in want:
            t0 = time.time()
            f()
            print(f"{f.__name__}: {time.time() - t0:.1f} s", flush=True)
