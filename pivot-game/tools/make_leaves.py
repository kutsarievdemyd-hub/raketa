"""Paints the leaves: one 4096x4096 sheet with sprays of leaves, fir branches, palm leaves, ferns, corn …
that the plants (make_plants.py) are put together from. Writes tools/plant_raw/leaves.raw (all its smaller
copies too, each as dense as the big one) and leaves.json; plant_bake.gd squeezes it into the game.

Run:  python3 make_leaves.py          LEAF_PREVIEW=file.png saves a picture of it
"""
import json
import math
import os
from concurrent.futures import ProcessPoolExecutor

import numpy as np
from PIL import Image, ImageDraw, ImageFilter

HERE = os.path.dirname(os.path.abspath(__file__))
RAW = os.path.join(HERE, "plant_raw")
SHEET = 4096
OVER = 2                 # drawn this many times bigger


def mixc(a, b, t):
    return tuple(a[i] + (b[i] - a[i]) * t for i in range(3))


def ic(c, k=1.0):
    return tuple(int(max(0, min(255, v * k))) for v in c)


class Cell:
    """A piece of the sheet, drawn in units of its own width (x 0..1, y 0..h/w, y down)."""

    def __init__(self, w, h, seed):
        self.w, self.h, self.s = w * OVER, h * OVER, w * OVER
        self.rgb = Image.new("RGB", (self.w, self.h), (0, 0, 0))
        self.a = Image.new("L", (self.w, self.h), 0)
        self.dr, self.da = ImageDraw.Draw(self.rgb), ImageDraw.Draw(self.a)
        self.r = np.random.default_rng(seed)

    def poly(self, pts, c):
        p = [(x * self.s, y * self.s) for x, y in pts]
        self.dr.polygon(p, fill=ic(c))
        self.da.polygon(p, fill=255)

    def line(self, pts, w, c):
        p = [(x * self.s, y * self.s) for x, y in pts]
        k = max(1, int(round(w * self.s)))
        self.dr.line(p, fill=ic(c), width=k, joint="curve")
        self.da.line(p, fill=255, width=k, joint="curve")

    def taper(self, pts, w0, w1, c):
        """A twig: thick where it starts, thin where it ends."""
        pts = np.asarray(pts, float)
        n = len(pts)
        d = np.gradient(pts, axis=0)
        nrm = np.stack([-d[:, 1], d[:, 0]], 1) / np.maximum(np.linalg.norm(d, axis=1, keepdims=True), 1e-9)
        w = np.linspace(w0, w1, n)[:, None] * 0.5
        l, r = pts + nrm * w, pts - nrm * w
        self.poly(np.vstack([l, r[::-1]]), c)

    def leaf(self, x, y, ang, length, wide, c, dark=0.80, lite=1.16, shape="oval", bend=0.0, rib=True):
        """One leaf from its stalk at (x, y) out along `ang`: a lighter half, a darker half, a rib."""
        n = 11
        t = np.linspace(0, 1, n)
        if shape == "oval":
            w = np.sin(np.pi * t ** 0.85) ** 0.8
        elif shape == "drop":
            w = np.sin(np.pi * t ** 0.55) ** 1.1
        elif shape == "blade":
            w = (np.minimum(t * 5, 1) * (1 - t) ** 0.65)
        elif shape == "lobed":
            w = np.sin(np.pi * t ** 0.9) ** 0.7 * (0.80 + 0.28 * np.cos(t * 26))
        elif shape == "petal":
            w = np.sin(np.pi * np.clip(t, 0, 1) ** 1.55) ** 0.5
        elif shape == "heart":
            w = np.sin(np.pi * np.clip(t, 0, 1) ** 0.5) ** 0.9
        else:
            w = np.sin(np.pi * t)
        ca, sa = math.cos(ang), math.sin(ang)
        cx = t * length
        cy = bend * length * t ** 2
        up = np.stack([cx, cy - w * wide * 0.5], 1)
        dn = np.stack([cx, cy + w * wide * 0.5], 1)
        mid = np.stack([cx, cy], 1)
        rot = lambda p: np.stack([x + p[:, 0] * ca - p[:, 1] * sa, y + p[:, 0] * sa + p[:, 1] * ca], 1)
        # (the light comes from the upper left)
        k = 0.5 + 0.5 * math.sin(ang - 0.6)
        self.poly(np.vstack([rot(up), rot(mid)[::-1]]), ic(c, lite - (lite - dark) * k))
        self.poly(np.vstack([rot(dn), rot(mid)[::-1]]), ic(c, dark + (lite - dark) * k))
        if rib:
            self.line(rot(mid), max(0.0018, wide * 0.045), ic(c, lite * 1.10))

    def bend_path(self, x, y, ang, length, curl, n=14):
        p = [(x, y)]
        for k in range(n):
            ang += curl / n + self.r.normal(0, 0.03)
            p.append((p[-1][0] + math.cos(ang) * length / n, p[-1][1] + math.sin(ang) * length / n))
        return np.array(p)

    def out(self):
        im = np.asarray(self.rgb.resize((self.w // OVER, self.h // OVER), Image.BOX), np.float32)
        a = np.asarray(self.a.resize((self.w // OVER, self.h // OVER), Image.BOX), np.float32) / 255.0
        im = np.where(a[..., None] > 0.004, im / np.maximum(a[..., None], 0.004), 0)
        return np.clip(im, 0, 255), a


def spray(c, cols, n, size, wide, shape, twig=(104, 82, 60), tips=9, spread=2.7, lob=0.0, berries=None, hang=0.0, fill=1.0):
    """Leaves all round a few twigs that fan out from the middle: seen from outside the tree."""
    r = c.r
    twigs = []
    for k in range(tips):
        a = 2 * math.pi * k / tips + r.uniform(-0.3, 0.3)
        p = c.bend_path(0.5, 0.5, a, r.uniform(0.30, 0.42), r.uniform(-0.7, 0.7))
        twigs.append(p)
        c.taper(p, 0.012, 0.003, twig)
    spots = []
    for k in range(n):
        p = twigs[r.integers(len(twigs))]
        t = r.uniform(0.12, 1.0) ** 0.75
        i = min(int(t * (len(p) - 1)), len(p) - 2)
        q = p[i] + (p[i + 1] - p[i]) * (t * (len(p) - 1) - i)
        d = math.atan2(*(p[i + 1] - p[i])[::-1])
        a = d + r.choice([-1, 1]) * r.uniform(0.25, 1.15) * (1.2 - t * 0.7)
        a = a + (math.pi / 2 - a) * hang if hang else a
        spots.append((t, q, a))
    # (the ones at the back first: they're darker)
    order = r.permutation(len(spots))
    for j, i in enumerate(order):
        t, q, a = spots[i]
        front = j / len(spots)
        col = mixc(cols[0], cols[1], front * 0.75 + r.uniform(0, 0.25))
        if r.random() < 0.14:
            col = mixc(col, cols[2], r.uniform(0.3, 0.9))
        s = size * r.uniform(0.72, 1.18) * (0.86 + 0.2 * front)
        x, y = q
        ex, ey = x + math.cos(a) * s, y + math.sin(a) * s
        if not (0.02 < ex < 0.98 and 0.02 < ey < 0.98 and 0.02 < x < 0.98 and 0.02 < y < 0.98):
            continue
        c.leaf(x, y, a, s, s * wide * r.uniform(0.8, 1.1), col, shape=shape, bend=r.uniform(-0.18, 0.18))
    if berries:
        for k in range(berries[0]):
            a, d = r.uniform(0, 6.28), r.uniform(0.05, 0.40)
            x, y = 0.5 + math.cos(a) * d, 0.5 + math.sin(a) * d
            blossom(c, x, y, berries[1] * r.uniform(0.8, 1.15), berries[2], berries[3])


def blossom(c, x, y, s, col, heart):
    if heart is None:
        for k, f in ((1.0, 0.62), (0.82, 0.92), (0.4, 1.3)):
            p = [(x - s * (1 - k) * 0.4 + math.cos(a) * s * k, y - s * (1 - k) * 0.5 + math.sin(a) * s * k) for a in np.linspace(0, 6.283, 18)[:-1]]
            c.poly(p, ic(col, f))
        return
    a0 = c.r.uniform(0, 6.28)
    n = 9 if min(col) > 200 and s > 0.04 else 5          # (a daisy has more of them)
    for k in range(n):
        a = a0 + k * 2 * math.pi / n
        c.leaf(x, y, a, s * 1.25, s * (1.0 if n == 5 else 0.52), col, 0.88, 1.06, "petal", 0, False)
    p = [(x + math.cos(a) * s * 0.34, y + math.sin(a) * s * 0.34) for a in np.linspace(0, 6.283, 12)[:-1]]
    c.poly(p, heart)


def fir(c, cols, snow=False, sparse=1.0):
    """A fir's branch seen from above, growing to the right from the left edge: x 0..1, its middle at half its height."""
    r = c.r
    m = c.h / c.s * 0.5
    main = np.array([(x, m + 0.012 * math.sin(x * 5)) for x in np.linspace(0.0, 0.97, 20)])
    twigs = [(main, 0.016, 1.0)]
    n = 15
    for k in range(n):
        t = 0.05 + 0.88 * k / (n - 1)
        for s in (-1, 1):
            tt = min(t + r.uniform(-0.02, 0.02), 0.95)
            i = int(tt * 19)
            q = main[i]
            length = (m * 1.12) * (1 - (abs(t - 0.32) / 0.75) ** 1.7) * r.uniform(0.82, 1.08)
            length = max(length, 0.05)
            p = c.bend_path(q[0], q[1], s * r.uniform(0.72, 0.95), length, -s * 0.35, 9)
            twigs.append((p, 0.008, 0.85))
            for j in (3, 5, 7):
                if r.random() < 0.9 and length > 0.1:
                    e = p[j]
                    d = math.atan2(*(p[j + 1] - p[j])[::-1])
                    for s2 in (-1, 1):
                        twigs.append((c.bend_path(e[0], e[1], d + s2 * 0.62, length * 0.34 * (1.1 - j / 12), -s2 * 0.2, 5), 0.005, 0.7))
    for p, w, _ in twigs:
        c.taper(p, w, w * 0.3, (92, 70, 48))
    # needles along every twig
    for rnd in range(2):
        for ti, (p, w, k) in enumerate(twigs):
            seg = np.linalg.norm(np.diff(p, axis=0), axis=1).sum()
            for j in range(int(seg * 330 * sparse)):
                t = r.random()
                i = min(int(t * (len(p) - 1)), len(p) - 2)
                q = p[i] + (p[i + 1] - p[i]) * (t * (len(p) - 1) - i)
                d = math.atan2(*(p[i + 1] - p[i])[::-1])
                a = d + r.choice([-1, 1]) * r.uniform(0.35, 0.95)
                s = 0.036 * k * r.uniform(0.75, 1.15)
                col = mixc(cols[0], cols[1], (rnd * 0.55 + r.uniform(0, 0.45)))
                e = (q[0] + math.cos(a) * s, q[1] + math.sin(a) * s)
                if 0 <= e[0] <= 0.995 and 0.004 < e[1] < 2 * m - 0.004:
                    c.line([tuple(q), e], 0.0042, col)
    if snow:
        # it lies along the middle of every twig, in lumps
        for ti, (p, w, k) in enumerate(twigs):
            for j in range(int(len(p) * 5)):
                t = r.random() ** 0.9 * 0.94
                i = min(int(t * (len(p) - 1)), len(p) - 2)
                q = p[i] + (p[i + 1] - p[i]) * (t * (len(p) - 1) - i)
                s = r.uniform(0.010, 0.021) * (1.3 if ti == 0 else 1.0) * (1.05 - 0.45 * t)
                x, y = q[0] + r.normal(0, 0.004), q[1] + r.normal(0, 0.006)
                if x + s > 0.99 or y - s < 0.004 or y + s > 2 * m - 0.004:
                    continue
                v = r.uniform(0.9, 1.0)
                pts = [(x + math.cos(a) * s * 1.3, y + math.sin(a) * s) for a in np.linspace(0, 6.283, 12)[:-1]]
                c.poly(pts, ic((226, 236, 250), v))
        for ti, (p, w, k) in enumerate(twigs):
            for j in range(int(len(p) * 2)):
                t = r.random() * 0.9
                i = min(int(t * (len(p) - 1)), len(p) - 2)
                q = p[i] + (p[i + 1] - p[i]) * (t * (len(p) - 1) - i)
                s = r.uniform(0.006, 0.012)
                pts = [(q[0] + math.cos(a) * s * 1.3, q[1] - 0.003 + math.sin(a) * s) for a in np.linspace(0, 6.283, 10)[:-1]]
                c.poly(pts, (250, 252, 255))


def tuft(c, cols, n=520, length=0.44):
    """A pine's bunch of long needles, sticking out all round."""
    r = c.r
    for k in range(7):
        a = r.uniform(0, 6.28)
        c.taper(c.bend_path(0.5, 0.5, a, 0.2, 0.3, 6), 0.014, 0.005, (120, 86, 58))
    for k in range(n):
        a = r.uniform(0, 6.283)
        d0 = r.uniform(0.0, 0.17)
        x, y = 0.5 + math.cos(a + r.normal(0, 0.5)) * d0, 0.5 + math.sin(a + r.normal(0, 0.5)) * d0
        s = length * r.uniform(0.55, 1.0)
        col = mixc(cols[0], cols[1], k / n * 0.7 + r.uniform(0, 0.3))
        p = c.bend_path(x, y, a, min(s, 0.485 - d0 * 0.6), r.uniform(-0.4, 0.4), 5)
        if p.min() < 0.01 or p.max() > 0.99:
            continue
        c.line([tuple(q) for q in p], 0.0056, col)


def frond(c, cols, n=46):
    """Half a palm leaf: the rib along the bottom edge from left to right, the leaflets hanging up from it."""
    r = c.r
    h = c.h / c.s
    for rnd in range(2):
        for k in range(n):
            t = (k + r.uniform(0, 0.8)) / n
            length = h * 0.97 * (1 - abs(t - 0.36) ** 2.0 * 2.05) * r.uniform(0.86, 1.0)
            if length < 0.03:
                continue
            a = -(1.28 - 0.66 * t) + r.normal(0, 0.04)
            col = mixc(cols[0], cols[1], rnd * 0.55 + r.uniform(0, 0.45))
            if r.random() < 0.08:
                col = mixc(col, cols[2], 0.8)
            c.leaf(t * 0.93, h - 0.006, a, length, 0.030 * (1.15 - 0.5 * t), col, 0.78, 1.12, "blade", r.uniform(-0.02, 0.10), True)
    c.taper([(0, h - 0.008), (0.5, h - 0.006), (0.96, h - 0.004)], 0.016, 0.004, (166, 158, 84))


def fern(c, cols):
    r = c.r
    m = c.h / c.s * 0.5
    c.taper([(0, m), (0.5, m), (0.97, m)], 0.012, 0.003, (110, 120, 60))
    n = 24
    for k in range(n):
        t = 0.04 + 0.9 * k / (n - 1)
        length = m * 0.95 * (1 - (abs(t - 0.3) / 0.74) ** 1.6)
        for s in (-1, 1):
            a = s * (1.18 - 0.3 * t)
            for j in range(7):
                q = (j + 0.6) / 7
                x, y = t + math.cos(a) * length * q, m + math.sin(a) * length * q
                w = length * 0.19 * (1.05 - q * 0.8)
                col = mixc(cols[0], cols[1], r.uniform(0.2, 1))
                c.leaf(x, y, a - 0.85, w * 1.1, w * 0.62, col, 0.86, 1.1, "oval", 0, False)
                c.leaf(x, y, a + 0.85, w * 1.1, w * 0.62, col, 0.80, 1.05, "oval", 0, False)
            c.line([(t, m), (t + math.cos(a) * length, m + math.sin(a) * length)], 0.004, cols[1])


def bigleaf(c, cols, torn=True):
    """A banana's leaf, up from the bottom edge."""
    r = c.r
    h = c.h / c.s
    n = 40
    for s in (-1, 1):
        cut = np.sort(r.uniform(0.12, 0.95, 9)) if torn else []
        for k in range(n):
            t0, t1 = k / n, (k + 1) / n
            w = lambda t: 0.45 * math.sin(math.pi * min(max(t, 0.0), 1.0) ** 0.72) ** 0.75
            y0, y1 = h * (0.985 - 0.95 * t0), h * (0.985 - 0.95 * t1)
            gap = any(t0 <= q < t1 for q in cut)
            sl = 0.06 * h
            col = mixc(cols[0], cols[1], 0.35 + 0.3 * math.sin(k * 1.7) * 0.5 + r.uniform(0, 0.25))
            f = 1.0 if s < 0 else 0.86
            f *= 0.94 + 0.1 * (k % 2)
            q = 0.12 if gap else 1.0
            c.poly([(0.5, y0), (0.5 + s * w(t0), y0 - sl), (0.5 + s * (w(t1) if not gap else w(t0) * 0.9), (y1 if not gap else y0 - (y0 - y1) * 0.25) - sl), (0.5, y1)], ic(col, f))
    c.taper([(0.5, h), (0.5, h * 0.5), (0.5, h * 0.05)], 0.034, 0.008, mixc(cols[1], (220, 226, 130), 0.6))


def corn(c, cols):
    """A stalk of corn, two cobs on it: from the bottom edge to the top."""
    r = c.r
    h = c.h / c.s
    c.taper([(0.5, h), (0.505, h * 0.5), (0.5, h * 0.12)], 0.05, 0.02, mixc(cols[0], (170, 180, 90), 0.4))
    for k in range(10):
        y = h * (0.90 - 0.074 * k)
        s = -1 if k % 2 else 1
        a = -math.pi / 2 + s * r.uniform(0.7, 1.0)
        L = 0.47 * r.uniform(0.85, 1.05)
        n = 9
        ang = a
        p = [(0.5, y)]
        for j in range(n):
            ang += s * 0.18
            p.append((p[-1][0] + math.cos(ang) * L / n * 1.35, p[-1][1] + math.sin(ang) * L / n * 1.35))
        p = np.clip(np.array(p), 0.01, None)
        p[:, 0] = np.clip(p[:, 0], 0.01, 0.99)
        col = mixc(cols[0], cols[1], r.uniform(0.2, 1))
        c.taper(p[:6], 0.066, 0.058, ic(col, 1.0))
        c.taper(p[5:], 0.058, 0.006, ic(col, 0.92))
        c.line([tuple(q) for q in p[:-1]], 0.008, ic(col, 1.25))
    for x, y, s in ((0.55, h * 0.52, 1), (0.45, h * 0.62, -1)):
        c.leaf(x, y + 0.10, -math.pi / 2 + s * 0.22, 0.27, 0.10, (150, 176, 84), 0.8, 1.1, "oval")
        c.leaf(x + s * 0.008, y + 0.04, -math.pi / 2 + s * 0.22, 0.17, 0.066, (240, 200, 70), 0.85, 1.12, "oval", 0, False)
    for k in range(13):
        a = -math.pi / 2 + r.uniform(-0.75, 0.75)
        c.line([(0.5, h * 0.13), (0.5 + math.cos(a) * 0.16, h * 0.13 + math.sin(a) * 0.17)], 0.011, (206, 178, 104))


def blades(c, cols, n=46, lean=0.55, wide=0.030, tops=None, high=(0.5, 0.97)):
    """A tuft of grass (or wheat, or reeds) out of the bottom edge."""
    r = c.r
    h = c.h / c.s
    for k in range(n):
        x = 0.5 + r.normal(0, 0.13)
        L = h * r.uniform(*high)
        a = r.normal(0, lean * 0.5) + (x - 0.5) * 1.3
        m = 9
        p = [(x, h)]
        ang = -math.pi / 2 + a * 0.35
        for j in range(m):
            ang += a * 0.16
            p.append((p[-1][0] + math.cos(ang) * L / m, p[-1][1] + math.sin(ang) * L / m))
        p = np.array(p)
        if p[:, 0].min() < 0.01 or p[:, 0].max() > 0.99 or p[:, 1].min() < 0.01:
            continue
        col = mixc(cols[0], cols[1], k / n * 0.6 + r.uniform(0, 0.4))
        c.taper(p, wide * r.uniform(0.7, 1.1), wide * 0.12, col)
        c.line([tuple(q) for q in p[:-2]], wide * 0.16, ic(col, 1.18))
        if tops and r.random() < tops[0]:
            tops[1](c, p[-1], math.atan2(*(p[-1] - p[-2])[::-1]))


def ear(c, q, a):
    for j in range(9):
        x, y = q[0] - math.cos(a) * 0.017 * (8 - j), q[1] - math.sin(a) * 0.017 * (8 - j)
        for s in (-1, 1):
            c.leaf(x, y, a + s * 0.5, 0.042, 0.018, (226, 186, 96), 0.82, 1.1, "oval", 0, False)
            c.line([(x, y), (x + math.cos(a + s * 0.22) * 0.085, y + math.sin(a + s * 0.22) * 0.085)], 0.003, (232, 204, 130))


def cattail(c, q, a):
    c.line([(q[0] - math.cos(a) * 0.17, q[1] - math.sin(a) * 0.17), (q[0] - math.cos(a) * 0.03, q[1] - math.sin(a) * 0.03)], 0.034, (112, 72, 44))
    c.line([(q[0] - math.cos(a) * 0.165, q[1] - math.sin(a) * 0.17), (q[0] - math.cos(a) * 0.05, q[1] - math.sin(a) * 0.05)], 0.012, (142, 98, 62))


def flowers(c, cols, petals):
    """Wild flowers in a bit of grass."""
    r = c.r
    h = c.h / c.s
    blades(c, cols, 26, 0.6, 0.020, None, (0.3, 0.7))
    for k in range(13):
        x = 0.5 + r.normal(0, 0.17)
        L = h * r.uniform(0.45, 0.9)
        a = (x - 0.5) * 1.1 + r.normal(0, 0.12)
        p = np.array([(x + a * 0.35 * t ** 2, h - L * t) for t in np.linspace(0, 1, 8)])
        if p[-1, 0] < 0.09 or p[-1, 0] > 0.91:
            continue
        c.taper(p, 0.012, 0.007, mixc(cols[0], cols[1], 0.6))
        col, heart, s = petals[r.integers(len(petals))]
        blossom(c, p[-1, 0], max(p[-1, 1], 0.09), s * r.uniform(0.85, 1.15), col, heart)


def sunflower(c, cols):
    r = c.r
    h = c.h / c.s
    c.taper([(0.5, h), (0.49, h * 0.6), (0.5, h * 0.24)], 0.034, 0.024, (112, 142, 62))
    for k, y in enumerate((0.86, 0.72, 0.60, 0.48)):
        for s in (-1, 1):
            c.leaf(0.5, h * (y + 0.02 * s), -math.pi / 2 + s * 1.25, 0.34, 0.24, mixc(cols[0], cols[1], r.uniform(0.2, 1)), 0.8, 1.12, "heart", 0.10 * s)
    x, y = 0.5, h * 0.19
    for rnd in range(2):
        for k in range(20):
            a = 2 * math.pi * (k + 0.5 * rnd) / 20
            c.leaf(x, y, a, 0.265 - 0.025 * rnd, 0.075, ((232, 160, 28), (252, 200, 46))[rnd], 0.88, 1.08, "oval", 0, False)
    for s, col in ((0.115, (78, 48, 28)), (0.085, (102, 64, 34)), (0.045, (72, 58, 30))):
        c.poly([(x + math.cos(a) * s, y + math.sin(a) * s) for a in np.linspace(0, 6.283, 30)[:-1]], col)
    for k in range(120):
        a, d = k * 2.39996, 0.11 * math.sqrt(k / 120)
        c.poly([(x + math.cos(a) * d + math.cos(b) * 0.005, y + math.sin(a) * d + math.sin(b) * 0.005) for b in np.linspace(0, 6.283, 7)[:-1]], (146, 100, 50))


def cabbage(c, cols):
    r = c.r
    for ring, (n, s, k) in enumerate(((9, 0.47, 0.0), (8, 0.38, 0.35), (6, 0.27, 0.7), (5, 0.17, 1.0))):
        for j in range(n):
            a = 2 * math.pi * j / n + ring * 0.4 + r.uniform(-0.1, 0.1)
            c.leaf(0.5 + math.cos(a) * 0.02, 0.5 + math.sin(a) * 0.02, a, s, s * 0.92, mixc(cols[0], cols[1], k * 0.8 + r.uniform(0, 0.2)), 0.86, 1.1, "heart")


GREEN = ((58, 92, 34), (112, 152, 58), (156, 176, 78))

# name: (x, y, width, height on the 4096 sheet, what draws it)
CELLS = {
    "oak": (0, 0, 1024, 1024, lambda c: spray(c, ((56, 90, 36), (112, 150, 60), (164, 176, 84)), 185, 0.155, 0.50, "lobed")),
    "oak2": (1024, 0, 1024, 1024, lambda c: spray(c, ((50, 86, 40), (100, 144, 62), (150, 172, 82)), 210, 0.135, 0.52, "oval", tips=11)),
    "birch": (2048, 0, 1024, 1024, lambda c: spray(c, ((84, 118, 40), (150, 178, 70), (200, 196, 84)), 270, 0.092, 0.62, "drop", twig=(96, 74, 62), tips=12, hang=0.35)),
    "maple": (3072, 0, 1024, 1024, lambda c: spray(c, ((156, 62, 30), (222, 128, 46), (240, 186, 72)), 185, 0.145, 0.68, "lobed", twig=(92, 72, 58))),
    "fir": (0, 1024, 1024, 512, lambda c: fir(c, ((34, 62, 40), (74, 112, 66)))),
    "fir2": (0, 1536, 1024, 512, lambda c: fir(c, ((40, 66, 36), (88, 120, 60)), sparse=0.9)),
    "firsnow": (0, 2048, 1024, 512, lambda c: fir(c, ((36, 62, 52), (76, 106, 84)), True)),
    "frond": (0, 2560, 1024, 384, lambda c: frond(c, ((62, 96, 34), (126, 158, 62), (178, 160, 82)))),
    "frond2": (0, 2944, 1024, 384, lambda c: frond(c, ((70, 104, 38), (140, 168, 70), (186, 150, 78)), 40)),
    "pine": (1024, 1024, 1024, 1024, lambda c: tuft(c, ((44, 74, 42), (104, 136, 74)))),
    "jungle": (2048, 1024, 1024, 1024, lambda c: spray(c, ((30, 76, 34), (84, 140, 52), (140, 170, 70)), 74, 0.27, 0.46, "oval", twig=(84, 92, 50), tips=8)),
    "bush": (3072, 1024, 1024, 1024, lambda c: spray(c, ((52, 88, 38), (104, 146, 62), (152, 172, 82)), 330, 0.078, 0.56, "oval", tips=14)),
    "bloom": (1024, 2048, 1024, 1024, lambda c: spray(c, ((48, 86, 40), (98, 142, 62), (150, 170, 82)), 260, 0.084, 0.56, "oval", tips=13, berries=(34, 0.034, (246, 238, 240), (240, 200, 70)))),
    "berry": (2048, 2048, 1024, 1024, lambda c: spray(c, ((54, 88, 42), (100, 140, 64), (150, 166, 80)), 240, 0.09, 0.54, "oval", tips=12, berries=(42, 0.017, (206, 38, 40), None))),
    "apple": (3072, 2048, 1024, 1024, lambda c: spray(c, ((60, 94, 38), (118, 154, 64), (160, 178, 84)), 190, 0.115, 0.52, "oval", tips=10, berries=(9, 0.040, (212, 52, 40), None))),
    "fern": (0, 3328, 1024, 384, lambda c: fern(c, ((58, 104, 40), (120, 164, 68)))),
    "cabbage": (0, 3712, 384, 384, lambda c: cabbage(c, ((70, 118, 78), (172, 204, 140)))),
    "dead": (384, 3712, 640, 384, lambda c: _dead(c)),
    "corn": (1024, 3072, 512, 1024, lambda c: corn(c, ((72, 112, 40), (138, 168, 70)))),
    "sunflower": (1536, 3072, 512, 1024, lambda c: sunflower(c, ((70, 112, 44), (126, 160, 66)))),
    "banana": (2048, 3072, 512, 1024, lambda c: bigleaf(c, ((64, 122, 48), (142, 188, 78)))),
    "wheat": (2560, 3072, 512, 1024, lambda c: blades(c, ((176, 146, 70), (224, 192, 108)), 44, 0.36, 0.020, (0.95, ear), (0.62, 0.94))),
    "grass": (3072, 3072, 512, 512, lambda c: blades(c, ((74, 110, 42), (150, 180, 78)), 58, 0.75, 0.034)),
    "straw": (3584, 3072, 512, 512, lambda c: blades(c, ((140, 130, 66), (208, 188, 112)), 52, 0.8, 0.028)),
    "reed": (3072, 3584, 256, 512, lambda c: blades(c, ((96, 116, 58), (168, 172, 98)), 26, 0.5, 0.045, (0.32, cattail), (0.7, 0.96))),
    "daisy": (3328, 3584, 384, 512, lambda c: flowers(c, ((78, 114, 44), (146, 178, 76)), [((250, 248, 240), (244, 196, 50), 0.050), ((250, 248, 240), (244, 196, 50), 0.044), ((250, 206, 60), (214, 140, 30), 0.040)])),
    "poppy": (3712, 3584, 384, 512, lambda c: flowers(c, ((78, 114, 44), (146, 178, 76)), [((224, 48, 34), (40, 30, 30), 0.058), ((74, 110, 208), (240, 230, 240), 0.040), ((224, 56, 38), (40, 30, 30), 0.050)])),
}


def _dead(c):
    r = c.r
    h = c.h / c.s
    for k in range(9):
        p = c.bend_path(0.5 + r.normal(0, 0.05), h, -math.pi / 2 + r.uniform(-1.0, 1.0), h * r.uniform(0.7, 0.95), r.uniform(-0.8, 0.8), 12)
        c.taper(p, 0.016, 0.003, mixc((112, 92, 70), (166, 146, 118), r.random()))
        for j in (4, 6, 8, 10):
            q = p[j]
            d = math.atan2(*(p[j + 1] - p[j])[::-1])
            for s in (-1, 1):
                e = c.bend_path(q[0], q[1], d + s * r.uniform(0.4, 0.8), h * r.uniform(0.14, 0.3), s * 0.3, 6)
                c.taper(e, 0.007, 0.002, mixc((112, 92, 70), (176, 156, 126), r.random()))


def make(name):
    x, y, w, h, f = CELLS[name]
    c = Cell(w, h, sum(map(ord, name)) * 7 + 13)
    f(c)
    # (whatever ran past an edge would show in the neighbour's corner)
    rgb, a = c.out()
    m = np.ones((h, w), np.float32)
    m[:3] = m[-1:] = 0
    m[:, :3] = 0
    m[:, -3:] = 0
    if name in ("fir", "fir2", "firsnow", "fern", "frond", "frond2"):
        m[:, :3] = 1
    if name not in ("frond", "frond2"):
        pass
    else:
        m[-1:] = 1
    a = a * m
    # round every leaf its own colour goes on: no dark edges where it's half see-through
    for r in (2, 4, 8, 16, 32, 64):
        wgt = (a > 0.35).astype(np.float32) if r == 2 else done
        num = np.stack([_box(rgb[..., k] * wgt, r) for k in range(3)], -1)
        den = _box(wgt, r)
        fill = num / np.maximum(den, 1e-5)[..., None]
        new = (wgt < 0.5) & (den > 1e-4)
        rgb = np.where(new[..., None], fill, rgb)
        done = np.maximum(wgt, new.astype(np.float32))
    return name, rgb.astype(np.float32), a.astype(np.float32)


def _box(a, r):
    p = np.pad(a, ((r + 1, r), (r + 1, r)), mode="constant")
    c = p.cumsum(0).cumsum(1)
    n = 2 * r + 1
    return (c[n:, n:] - c[:-n, n:] - c[n:, :-n] + c[:-n, :-n]) / (n * n)


def main():
    os.makedirs(RAW, exist_ok=True)
    rgb = np.zeros((SHEET, SHEET, 3), np.float32)
    rgb[:] = (90, 120, 60)
    a = np.zeros((SHEET, SHEET), np.float32)
    with ProcessPoolExecutor(4) as ex:
        for name, c, al in ex.map(make, list(CELLS)):
            x, y, w, h, _ = CELLS[name]
            rgb[y:y + h, x:x + w] = c
            a[y:y + h, x:x + w] = al
    lin = (rgb / 255.0) ** 2.2
    kept = {k: float((a[v[1]:v[1] + v[3], v[0]:v[0] + v[2]] > 0.5).mean()) for k, v in CELLS.items()}
    with open(os.path.join(RAW, "leaves.raw"), "wb") as f:
        n, lv = SHEET, 0
        while True:
            out_a = a.copy()
            if lv > 0:
                # smaller copies lose the thin bits: as much of each has to be there as in the big one
                for k, (x, y, w, h, _) in CELLS.items():
                    s = 1 << lv
                    if w // s < 2 or h // s < 2:
                        continue
                    p = out_a[y // s:(y + h) // s, x // s:(x + w) // s]
                    lo, hi = 0.02, 1.0
                    for _ in range(12):
                        mid = (lo + hi) / 2
                        if (p > mid).mean() > kept[k]:
                            lo = mid
                        else:
                            hi = mid
                    p *= 0.5 / max(hi, 0.02)
            im = np.concatenate([np.clip(lin, 0, 1) ** (1 / 2.2), np.clip(out_a, 0, 1)[..., None]], -1)
            u = (im * 255 + 0.5).astype(np.uint8)
            f.write(u.tobytes())
            if lv == 0 and os.environ.get("LEAF_PREVIEW"):
                bg = np.where(((np.indices((SHEET, SHEET)).sum(0) // 64) % 2)[..., None] > 0, 214, 200)
                pv = u[..., :3] * (u[..., 3:] / 255.0) + bg * (1 - u[..., 3:] / 255.0)
                Image.fromarray(pv.astype(np.uint8)).resize((1600, 1600), Image.LANCZOS).save(os.environ["LEAF_PREVIEW"])
            if n == 1:
                break
            w4 = lambda q: q.reshape((n // 2, 2, n // 2, 2) + q.shape[2:]).mean((1, 3))
            wt = a[..., None] + 0.02
            lin = w4(lin * wt) / w4(wt)
            a = w4(a)
            n //= 2
            lv += 1
    json.dump({"size": SHEET, "cells": {k: [v[0] / SHEET, v[1] / SHEET, v[2] / SHEET, v[3] / SHEET] for k, v in CELLS.items()}}, open(os.path.join(RAW, "leaves.json"), "w"))
    print("LEAVES", {k: round(v, 2) for k, v in kept.items()})


if __name__ == "__main__":
    main()
