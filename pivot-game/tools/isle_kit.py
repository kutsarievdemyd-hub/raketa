"""The tools make_isles.py shapes land with: noise, coasts, hills, rain, roads and rails.

Everything is in the game's own metres: x east, z south, y up; the sea's surface is at -1.2 and the
streets are at 0. A piece of land is a grid of heights every STEP metres (Isle.H), and a grid of
weights saying what it's covered with (Isle.sorts).
"""
import ctypes
import math
import os
import subprocess

import numpy as np

HERE = os.path.dirname(os.path.abspath(__file__))
RAW = os.path.join(HERE, "isle_raw")
STEP = 2.0
SEA = -1.2
FLOOR = -9.0

os.makedirs(RAW, exist_ok=True)
_so = os.path.join(RAW, "terra.so")
_c = os.path.join(HERE, "terra.c")
if not os.path.exists(_so) or os.path.getmtime(_so) < os.path.getmtime(_c):
    subprocess.check_call(["gcc", "-O3", "-march=native", "-fopenmp", "-shared", "-fPIC", "-o", _so, _c, "-lm"])
_lib = ctypes.CDLL(_so)
_D = np.ctypeslib.ndpointer(np.float64, flags="C")
_F = np.ctypeslib.ndpointer(np.float32, flags="C")
_B = np.ctypeslib.ndpointer(np.uint8, flags="C")
_lib.fbm.argtypes = [_D, _D, _D, ctypes.c_long, ctypes.c_int, ctypes.c_double, ctypes.c_int, ctypes.c_int]
_lib.erode.argtypes = [_F, _F, ctypes.c_int, ctypes.c_int, ctypes.c_long, ctypes.c_int, ctypes.c_int, ctypes.c_float, ctypes.c_float, ctypes.c_int]
_lib.slide.argtypes = [_F, _F, ctypes.c_int, ctypes.c_int, ctypes.c_float, ctypes.c_int]
_lib.edt.argtypes = [_B, _F, ctypes.c_int, ctypes.c_int]
_lib.along.argtypes = [_D, _D, _D, ctypes.c_long, _D, _D, ctypes.c_long, ctypes.c_float, _F, _F, _F]


def smooth(a, b, x):
    t = np.clip((x - a) / (b - a), 0.0, 1.0)
    return t * t * (3 - 2 * t)


def mix(a, b, k):
    return a + (b - a) * k


def noise(x, z, size, octaves=5, gain=0.5, seed=1, mode=0):
    """Hills about `size` metres across: -1..1 (mode 1: ridges, 2: billows, 0..1)."""
    x = np.ascontiguousarray(np.asarray(x, np.float64) / size)
    z = np.ascontiguousarray(np.asarray(z, np.float64) / size)
    out = np.empty_like(x)
    _lib.fbm(x, z, out, x.size, octaves, gain, seed, mode)
    return out


def distance(mask):
    """Metres from each cell to the nearest one that's set."""
    m = np.ascontiguousarray(mask.astype(np.uint8))
    out = np.empty(m.shape, np.float32)
    _lib.edt(m, out, m.shape[1], m.shape[0])
    return out * STEP


def blur(a, metres, times=2):
    """A soft average over about `metres` (boxes, so it's quick at any size)."""
    r = max(1, int(round(metres / STEP / 2)))
    a = np.asarray(a, np.float64)
    for _ in range(times):
        for ax in (0, 1):
            p = np.pad(a, [(r + 1, r) if i == ax else (0, 0) for i in (0, 1)], mode="edge")
            c = np.cumsum(p, axis=ax)
            n = a.shape[ax]
            a = (np.take(c, range(2 * r + 1, 2 * r + 1 + n), axis=ax) - np.take(c, range(0, n), axis=ax)) / (2 * r + 1)
    return a


def spline(points, closed=False, step=4.0):
    """A smooth line through all the points."""
    p = np.asarray(points, float)
    n = len(p)
    out = []
    for i in range(n if closed else n - 1):
        if closed:
            a, b, c, d = p[i - 1], p[i], p[(i + 1) % n], p[(i + 2) % n]
        else:
            b, c = p[i], p[i + 1]
            a = p[i - 1] if i > 0 else 2 * b - c
            d = p[i + 2] if i + 2 < n else 2 * c - b
        # (centripetal: no loops where the points are uneven)
        t0 = 0.0
        t1 = t0 + max(1e-6, np.linalg.norm(b[:2] - a[:2])) ** 0.5
        t2 = t1 + max(1e-6, np.linalg.norm(c[:2] - b[:2])) ** 0.5
        t3 = t2 + max(1e-6, np.linalg.norm(d[:2] - c[:2])) ** 0.5
        m = max(2, int(np.linalg.norm(c[:2] - b[:2]) / step))
        for k in range(m):
            t = t1 + (t2 - t1) * k / m
            a1 = (t1 - t) / (t1 - t0) * a + (t - t0) / (t1 - t0) * b
            a2 = (t2 - t) / (t2 - t1) * b + (t - t1) / (t2 - t1) * c
            a3 = (t3 - t) / (t3 - t2) * c + (t - t2) / (t3 - t2) * d
            b1 = (t2 - t) / (t2 - t0) * a1 + (t - t0) / (t2 - t0) * a2
            b2 = (t3 - t) / (t3 - t1) * a2 + (t - t1) / (t3 - t1) * a3
            out.append((t2 - t) / (t2 - t1) * b1 + (t - t1) / (t2 - t1) * b2)
    if not closed:
        out.append(p[-1])
    return np.array(out)


def fillet(points, radii, step=2.0):
    """Straight lines between the points with a round bend of so many metres at each corner in between."""
    p = [np.asarray(q, float)[:2] for q in points]
    out = [p[0]]
    if not isinstance(radii, (list, tuple)):
        radii = [radii] * (len(p) - 2)
    for i in range(1, len(p) - 1):
        a, b, c = p[i - 1], p[i], p[i + 1]
        u, v = (a - b) / np.linalg.norm(a - b), (c - b) / np.linalg.norm(c - b)
        ang = math.acos(max(-1, min(1, float(u @ v))))
        if ang > math.pi - 1e-3:
            out.append(b)
            continue
        r = radii[i - 1]
        t = r / math.tan(ang / 2)
        room = min(np.linalg.norm(a - b), np.linalg.norm(c - b)) * (0.98 if len(p) == 3 else 0.5 if 1 < i < len(p) - 2 else 0.62)
        if t > room:
            t = room
            r = t * math.tan(ang / 2)
        s, e = b + u * t, b + v * t
        mid = (u + v) / np.linalg.norm(u + v)
        o = b + mid * (r / math.sin(ang / 2))
        a0, a1 = math.atan2(*(s - o)[::-1]), math.atan2(*(e - o)[::-1])
        d = (a1 - a0 + math.pi) % (2 * math.pi) - math.pi
        n = max(3, int(abs(d) * r / step))
        for k in range(n + 1):
            q = a0 + d * k / n
            out.append(o + r * np.array([math.cos(q), math.sin(q)]))
    out.append(p[-1])
    return even(np.array(out), step)


def even(p, step=2.0):
    """The same line with a point every `step` metres."""
    p = np.asarray(p, float)
    d = np.concatenate([[0], np.cumsum(np.linalg.norm(np.diff(p[:, :2], axis=0), axis=1))])
    keep = np.concatenate([[True], np.diff(d) > 1e-6])
    p, d = p[keep], d[keep]
    n = max(2, int(round(d[-1] / step)) + 1)
    s = np.linspace(0, d[-1], n)
    return np.stack([np.interp(s, d, p[:, k]) for k in range(p.shape[1])], axis=1)


def lengths(p):
    return np.concatenate([[0], np.cumsum(np.linalg.norm(np.diff(p[:, :2], axis=0), axis=1))])


def ease(y, s, grade, soft):
    """A road's height: as near `y` as it can be without being steeper than `grade`, or bumpy."""
    y = np.array(y, float)
    ds = np.gradient(s)
    r = max(1, int(soft / max(ds.mean(), 1e-3)))
    k = np.hanning(2 * r + 3)[1:-1]
    k /= k.sum()

    def soften(v):
        e0, e1 = v[0], v[-1]
        p = np.concatenate([2 * e0 - v[1:r + 1][::-1] if len(v) > r else np.full(r, e0), v, 2 * e1 - v[-r - 1:-1][::-1] if len(v) > r else np.full(r, e1)])
        return np.convolve(p, k, "valid")
    y = soften(y)
    for _ in range(3):
        for i in range(1, len(y)):
            m = grade * (s[i] - s[i - 1])
            y[i] = min(max(y[i], y[i - 1] - m), y[i - 1] + m)
        for i in range(len(y) - 2, -1, -1):
            m = grade * (s[i + 1] - s[i])
            y[i] = min(max(y[i], y[i + 1] - m), y[i + 1] + m)
        y = soften(y)
    return y


class Isle:
    def __init__(self, name, x0, z0, x1, z1, seed):
        self.name, self.x0, self.z0, self.seed = name, float(x0), float(z0), seed
        # (128 m squares, a sample to spare at the end: the chunks share their edges)
        self.nx = int(math.ceil((x1 - x0) / 128.0)) * int(128 / STEP) + 1
        self.nz = int(math.ceil((z1 - z0) / 128.0)) * int(128 / STEP) + 1
        self.X, self.Z = np.meshgrid(x0 + np.arange(self.nx) * STEP, z0 + np.arange(self.nz) * STEP)
        self.H = np.full(self.X.shape, FLOOR)
        self.roads, self.rails, self.spots, self.things = [], [], {}, {}
        self.keep = np.zeros(self.X.shape)      # where nothing may grow (0..1)
        self.plants = {}                        # kind: [[x, y, z, turn, size, r, g, b, its own time, leaning x, z] …]
        self.soft = np.ones(self.X.shape, np.float32)
        self.town = np.zeros(self.X.shape)

    # ------------------------------------------------ the coast

    def coast(self, points, rough=14.0, size=120.0, calm=(), bold=2.2, firm=(), rocky=None):
        """`points`: round the island, clockwise (or a list of such lines: several of them). `rough`: how far the coast
        wanders off the line; `calm`: rectangles near which it doesn't (a harbour's edge); `firm`: rectangles that are
        land whatever happens; `rocky`: where it's cliffs (0..1), which are ragged: the sea draws sand out into long
        curves. Leaves self.d: metres inland."""
        from PIL import Image, ImageDraw
        im = Image.new("L", (self.nx, self.nz), 0)
        for line in (points if isinstance(points[0], list) else [points]):
            c = spline(line, True, 6.0)
            ImageDraw.Draw(im).polygon([((p[0] - self.x0) / STEP, (p[1] - self.z0) / STEP) for p in c], fill=1)
        m = np.array(im) > 0
        for r in firm:
            m |= (self.X > r[0]) & (self.X < r[2]) & (self.Z > r[1]) & (self.Z < r[3])
        d = distance(~m) - distance(m)
        w = np.ones(self.X.shape)
        for r in calm:
            w *= smooth(2.0, 46.0, self.off(r))
        nx = noise(self.X, self.Z, size, 5, 0.55, self.seed + 1) * rough * 1.9 + noise(self.X, self.Z, size * 2.6, 2, 0.5, self.seed + 6) * rough * bold
        nz = noise(self.X + 999, self.Z, size, 5, 0.55, self.seed + 2) * rough * 1.9 + noise(self.X, self.Z + 777, size * 2.6, 2, 0.5, self.seed + 7) * rough * bold
        d = self.at(d, self.X + nx * w, self.Z + nz * w)
        d = d + noise(self.X, self.Z, size * 0.28, 4, 0.5, self.seed + 3) * rough * 0.45 * w
        if rocky is not None:
            d = mix(blur(d, 38.0), d, np.clip(np.clip(rocky * 1.6, 0, 1) * w + (1 - w), 0, 1))
        m = d > 0
        for r in firm:
            m |= (self.X > r[0]) & (self.X < r[2]) & (self.Z > r[1]) & (self.Z < r[3])
        # (no puddles, no crumbs: only the big piece of land, and islets worth the name)
        self.d = np.asarray(distance(~m) - distance(m), float)
        return self.d

    def off(self, r):
        """Metres from the rectangle (x0, z0, x1, z1); 0 inside it."""
        dx = np.maximum(np.maximum(r[0] - self.X, self.X - r[2]), 0)
        dz = np.maximum(np.maximum(r[1] - self.Z, self.Z - r[3]), 0)
        return np.hypot(dx, dz)

    def blob(self, x, z, r, power=2.0, wx=1.0, turn=0.0):
        """1 in the middle, 0 from `r` metres out."""
        a, b = self.X - x, self.Z - z
        c, s = math.cos(turn), math.sin(turn)
        q = np.hypot((a * c + b * s) / wx, -a * s + b * c) / r
        return np.clip(1 - q, 0, 1) ** power

    def at(self, a, x, z):
        """The grid `a` read between its cells."""
        u = np.clip((np.asarray(x, float) - self.x0) / STEP, 0, self.nx - 1.001)
        v = np.clip((np.asarray(z, float) - self.z0) / STEP, 0, self.nz - 1.001)
        i, j = u.astype(int), v.astype(int)
        u, v = u - i, v - j
        return (a[j, i] * (1 - u) + a[j, i + 1] * u) * (1 - v) + (a[j + 1, i] * (1 - u) + a[j + 1, i + 1] * u) * v

    def shores(self, rocky, high=7.0, shelf=24.0):
        """The land's edge: beaches where `rocky` is 0, cliffs `high` metres up where it's 1. d = 0 is where
        the water stands."""
        d = self.d
        out = np.minimum(d, 0)
        beach = np.where(d > 0, SEA + 1.75 * (1 - np.exp(-np.maximum(d, 0) / 13.0)), SEA + np.maximum(np.where(out > -shelf, out * 0.105, -shelf * 0.105 + (out + shelf) * 0.27), -8.6))
        n = noise(self.X, self.Z, 34.0, 4, 0.5, self.seed + 4)
        top = high * (0.72 + 0.45 * noise(self.X, self.Z, 160.0, 3, 0.5, self.seed + 5))
        steps = smooth(-1.0, 5.5 + 2.0 * n, d) * 0.62 + smooth(5.0, 17.0 + 5 * n, d) * 0.38
        cliff = np.where(d > -4.0, SEA - 2.6 + (top + 3.8) * steps, SEA - 2.6 + np.maximum((out + 4.0) * 0.34, -6.4))
        self.H = mix(beach, cliff, rocky)
        self.rocky = rocky
        # (the rain cuts no gullies into the sand)
        self.soft = np.minimum(self.soft, np.clip(rocky * 1.5 + smooth(14, 40, d), 0, 1)).astype(np.float32)
        return self.H

    # ------------------------------------------------ shaping

    def pad(self, r, y, margin=40.0, exact=False):
        """Level ground: the rectangle at height `y`, easing into what's round it over `margin` metres."""
        q = self.off(r)
        k = 1 - smooth(0.0, margin, q)
        self.H = mix(self.H, y, k)
        self.soft = np.minimum(self.soft, smooth(0.0, margin * 0.8, q)).astype(np.float32)
        self.town = np.maximum(self.town, 1 - smooth(0.0, 14.0, q))
        return k

    def plot(self, x, z, w, deep, yaw, y=None, margin=12.0):
        """Level ground for a house: `w` metres along its front, `deep` behind it, turned by `yaw` (as in the game:
        at 0 the front looks to -z). Leaves the hill round it. Returns the height it has."""
        c, s = math.cos(yaw), math.sin(yaw)
        a, b = self.X - x, self.Z - z
        u, v = a * c - b * s, a * s + b * c           # (across the front; from the front to the back)
        q = np.hypot(np.maximum(np.abs(u) - w * 0.5, 0), np.maximum(np.abs(v) - deep * 0.5, 0))
        if y is None:
            y = float(np.mean(self.H[q < 0.5]))
        k = 1 - smooth(0.0, margin, q)
        self.H = mix(self.H, y, k)
        self.soft = np.minimum(self.soft, smooth(0.0, margin * 0.8, q)).astype(np.float32)
        self.town = np.maximum(self.town, 1 - smooth(0.0, 5.0, q))
        return y

    def slab(self, r):
        """What's under a town built on its own flat ground: just out of sight below it."""
        q = np.minimum(np.minimum(self.X - r[0], r[2] - self.X), np.minimum(self.Z - r[1], r[3] - self.Z))
        self.H = np.where(q > 0.5, -0.45, np.where(q > -0.5, -0.03, self.H))
        self.keep = np.maximum(self.keep, (q > -4).astype(float))

    def lawn(self, r, lots=(), quay="", bare=()):
        """A town's level ground as part of the land: grass, and what's planted there (self.garden), between its
        streets and `lots`. On the sides named in `quay` (n, e, s, w) a wall stands, and the land keeps back from it.
        `bare`: more rectangles where nothing's planted."""
        inside = np.minimum(np.minimum(self.X - r[0], r[2] - self.X), np.minimum(self.Z - r[1], r[3] - self.Z))
        gone = np.zeros(self.X.shape, bool)
        for k, v, u0, u1, U in (("n", self.Z - r[1], r[0], r[2], self.X), ("s", r[3] - self.Z, r[0], r[2], self.X), ("w", self.X - r[0], r[1], r[3], self.Z), ("e", r[2] - self.X, r[1], r[3], self.Z)):
            if k in quay:
                gone |= (v < 3.0) & (inside > -0.5)
                # (and ships come right up to it: the sea's floor is dredged there)
                near = (v < 1.0) * smooth(-90, -60, v) * smooth(4, 14, np.minimum(U - u0, u1 - U))
                self.H = mix(self.H, np.minimum(self.H, -7.5), near)
        self.H = np.where(gone, -7.5, np.where(inside > -0.5, 0.0, self.H))
        self.garden = np.maximum(getattr(self, "garden", np.zeros(self.X.shape)), ((inside > 0) & ~gone).astype(float))
        for q in lots:
            self.streets(q)
            self.garden *= smooth(2.0, 4.0, self.off(q))
        for q in bare:
            self.garden *= smooth(2.0, 4.0, self.off(q))

    def streets(self, r):
        """Where a town's blocks and streets lie: no grass comes up there."""
        k = smooth(1.2, 0.0, self.off(r))
        self.lots = np.maximum(getattr(self, "lots", np.zeros(self.X.shape)), k)
        self.keep = np.maximum(self.keep, k)

    def yard(self, r, sort="dirt", worn=3.0, patchy=0.0):
        """A yard: the ground's trodden bare there, ragged at its edge (`patchy`: and here and there inside)."""
        out = np.maximum(np.maximum(r[0] - self.X, self.X - r[2]), np.maximum(r[1] - self.Z, self.Z - r[3]))      # (minus: inside)
        k = smooth(1.0, -worn, out + 2.6 * noise(self.X, self.Z, 14, 3, 0.5, self.seed + 71))
        if patchy > 0:
            k = k * (1 - patchy * smooth(0.18, 0.42, noise(self.X, self.Z, 17, 3, 0.55, self.seed + 77)))
        self.yards = getattr(self, "yards", {})
        self.yards[sort] = np.maximum(self.yards.get(sort, np.zeros(self.X.shape)), k)

    def rain(self, drops, seed=1, life=64, take=0.32, carry=5.0, radius=3):
        h = np.ascontiguousarray(self.H, np.float32)
        s = np.ascontiguousarray(self.soft * smooth(SEA - 0.5, SEA + 2.5, self.H).astype(np.float32), np.float32)
        _lib.erode(h, s, self.nx, self.nz, drops, seed, life, take, carry, radius)
        self.H = h.astype(float)

    def scree(self, steep=1.5, rounds=30, where=None):
        h = np.ascontiguousarray(self.H, np.float32)
        s = np.ascontiguousarray(self.soft if where is None else where, np.float32)
        _lib.slide(h, s, self.nx, self.nz, steep * STEP, rounds)
        self.H = h.astype(float)

    def near(self, p, reach):
        """Each cell's distance from the line p, how far along it, and its side."""
        s = lengths(p)
        d = np.empty(self.X.size, np.float32)
        t = np.empty(self.X.size, np.float32)
        o = np.empty(self.X.size, np.float32)
        x, z = np.ascontiguousarray(p[:, 0], np.float64), np.ascontiguousarray(p[:, 1], np.float64)
        _lib.along(x, z, np.ascontiguousarray(s), len(p), np.ascontiguousarray(self.X.ravel()), np.ascontiguousarray(self.Z.ravel()), self.X.size, reach, d, t, o)
        return d.reshape(self.X.shape), t.reshape(self.X.shape), o.reshape(self.X.shape)

    def road(self, points, name="", wide=3.6, grade=0.11, sort="road", closed=False, ends=(None, None), soft=26.0, bank=9.0, sink=0.28, line=None, high=None, over=False):
        """A road through the points: its own slope, cuttings and banks. `wide`: half of it. `ends`: heights it has
        to have where it starts and stops. `high`: heights at each point (None: the ground's). `over`: where the
        ground lies far below it, it stays there (that's a bridge, isle_bake.gd)."""
        p = line if line is not None else even(spline(points, closed, 3.0), 3.0)
        if closed:
            p = np.vstack([p, p[:1]])
        s = lengths(p)
        # (where it joins another road it's as high as that one)
        ends = list(ends)
        for k in (0, -1):
            if ends[k] is None and not closed:
                ends[k] = self.level(p[k, 0], p[k, 1])
        low = self.at(self.H, p[:, 0], p[:, 1])
        y = np.maximum(low, 0.35)
        if high is not None:
            q = [(s[int(np.argmin(np.hypot(p[:, 0] - x, p[:, 1] - z)))], h) for (x, z), h in zip(points, high) if h is not None]
            y = np.interp(s, [e[0] for e in q], [e[1] for e in q])
        for k in (0, -1):
            if ends[k] is not None:
                w = 1 - smooth(0.0, 70.0, s if k == 0 else s[-1] - s)
                y = mix(y, ends[k], w)
        y = ease(y, s, grade, soft)
        for k in (0, -1):
            if ends[k] is not None:
                y = y + (ends[k] - y[k]) * (1 - smooth(0.0, 60.0, s if k == 0 else s[-1] - s))
        if closed:
            f = np.linspace(0, 1, len(y))
            y = y + (y[0] - y[-1]) * (f - 0.5) * smooth(0.6, 1.0, np.abs(f - 0.5) * 2)
            y[-1] = y[0]
        off = (low < y - 2.2) if over else None
        self.lay(p, y, wide, bank, sink, off=off)
        self.roads.append({"name": name, "sort": sort, "wide": wide, "closed": closed, "line": np.column_stack([p[:, 0], y, p[:, 1]]), "off": off})
        return np.column_stack([p[:, 0], y, p[:, 1]])

    def level(self, x, z):
        """How high the road is that leads past there (None: there isn't one)."""
        best, high = None, None
        for r in self.roads:
            q = r["line"]
            if r["sort"] == "piste":
                continue
            a, b = q[:-1], q[1:]
            v = b - a
            t = np.clip(((x - a[:, 0]) * v[:, 0] + (z - a[:, 2]) * v[:, 2]) / np.maximum(v[:, 0] ** 2 + v[:, 2] ** 2, 1e-9), 0, 1)
            c = a + v * t[:, None]
            d = np.hypot(c[:, 0] - x, c[:, 2] - z)
            i = int(np.argmin(d))
            if d[i] < r["wide"] + 3.0 and (best is None or d[i] < best):
                best, high = d[i], float(c[i, 1])
        return high

    def lay(self, p, y, wide, bank=9.0, sink=0.28, grow=2.5, off=None):
        """The ground follows the line's height, flat for `wide` metres each way, then eases back into the hill."""
        s = lengths(p)
        reach = wide + 3.0 + bank * 4.0
        d, t, _ = self.near(p, reach)
        at = np.interp(t, s, y)
        gap = np.abs(self.H - at)
        ease_ = np.clip(bank * 0.6 + gap * 1.5, 4.0, bank * 4.0)
        k = 1 - smooth(wide + 1.4, wide + 1.4 + ease_, d)
        on = d < wide + 0.3
        if off is not None:
            air = np.interp(t, s, off.astype(float)) > 0.5
            k, on = np.where(air, 0.0, k), on & ~air
        self.H = mix(self.H, at, k)
        self.H = np.where(on, at - sink, self.H)
        self.keep = np.maximum(self.keep, 1 - smooth(wide + grow * 0.6, wide + grow + 0.8, d))
        self.paved = np.maximum(getattr(self, "paved", np.zeros(self.X.shape)), 1 - smooth(wide - 0.5, wide + 2.6, d))

    def mend(self):
        """Where something laid later (a plot, a path) has put its hill on a road, the road's dug out again; the ones
        laid first win. Says what it's had to do."""
        for r in reversed(self.roads):
            if r["sort"] == "piste" or r.get("off") is not None:
                continue
            p, y, wide = r["line"][:, [0, 2]], r["line"][:, 1], r["wide"]
            s = lengths(p)
            d, t, _ = self.near(p, wide + 5.0)
            at = np.interp(t, s, y)
            on = d < wide
            wrong = np.zeros(len(s))
            np.maximum.at(wrong, np.clip(np.searchsorted(s, t[on]), 0, len(s) - 1), np.abs(self.H[on] + 0.28 - at[on]))
            if wrong.max() < 0.5:
                continue
            print("  mended: %s %s, %.1f m off near (%.0f, %.0f)" % (self.name, r["name"], wrong.max(), *p[int(np.argmax(wrong))]))
            for _ in range(3):
                wrong = np.maximum(wrong, np.maximum(np.append(wrong[1:], 0), np.append(0, wrong[:-1])))
            how = np.interp(t, s, smooth(0.3, 0.6, wrong)) * (d < wide + 5.0)
            self.H = mix(self.H, at, how * (1 - smooth(wide + 0.8, wide + 3.6, d)))
            self.H = np.where((d < wide + 0.3) & (how > 0.5), at - 0.28, self.H)

    # ------------------------------------------------ what it's like

    def slopes(self, a=None):
        """How steep it is (metres up per metre)."""
        a = self.H if a is None else a
        gz, gx = np.gradient(a, STEP)
        return np.hypot(gx, gz)

    def normals(self):
        gz, gx = np.gradient(self.H, STEP)
        n = np.stack([-gx, np.ones_like(gx), -gz], -1)
        return n / np.linalg.norm(n, axis=-1, keepdims=True)

    def scatter(self, dense, gap, seed=0, edge=6.0, tries=1.0):
        """Spots at least `gap` metres apart, as many as `dense` (0..1 per cell) says: [[x, z], …]."""
        rng = np.random.default_rng(self.seed * 1000 + seed)
        x0, z0 = self.x0 + edge, self.z0 + edge
        w, h = (self.nx - 1) * STEP - 2 * edge, (self.nz - 1) * STEP - 2 * edge
        # one try per square, shaken; then whatever's too near a neighbour goes
        cell = gap * 1.02
        nx, nz = int(w / cell), int(h / cell)
        i, j = np.meshgrid(np.arange(nx), np.arange(nz))
        jx, jz = rng.random((nz, nx)), rng.random((nz, nx))
        x = x0 + (i + 0.08 + 0.84 * jx) * cell
        z = z0 + (j + 0.08 + 0.84 * jz) * cell
        ok = rng.random((nz, nx)) < self.at(dense, x, z)
        luck = rng.random((nz, nx))
        for a, b in ((0, 1), (1, 0), (1, 1), (1, -1)):
            xa, za = np.roll(x, (a, b), (0, 1)), np.roll(z, (a, b), (0, 1))
            oa, la = np.roll(ok, (a, b), (0, 1)), np.roll(luck, (a, b), (0, 1))
            close = np.hypot(x - xa, z - za) < gap * 0.72
            ok &= ~(close & oa & (la > luck))
        return np.stack([x[ok], z[ok]], 1)

    # ------------------------------------------------ what grows there

    def plant(self, kinds, dense, gap, size=(0.85, 1.18), tint=0.10, sink=0.0, clump=1.5, wide=80.0, tilt=0.0, spots=None, yaw=None, edge=6.0):
        """Puts plants down where `dense` (0..1) says, at least `gap` metres apart. `kinds`: {name: how many of
        it} (a share, or a grid of shares); the same kinds stand together, in clumps `wide` metres across."""
        self.sown = getattr(self, "sown", 0) + 1
        rng = np.random.default_rng(self.seed * 7919 + self.sown)
        p = self.scatter(dense, gap, self.sown * 17, edge) if spots is None else np.asarray(spots, float)
        if len(p) == 0:
            return
        x, z = p[:, 0], p[:, 1]
        n = len(x)
        score = []
        for i, (k, w) in enumerate(kinds.items()):
            w = np.full(n, float(w)) if np.isscalar(w) else self.at(w, x, z)
            score.append(np.log(np.maximum(w, 1e-6)) + clump * 2.2 * noise(x, z, wide, 2, 0.5, self.seed * 31 + self.sown * 7 + i) + 0.45 * rng.gumbel(size=n))
        which = np.argmax(np.array(score), 0)
        y = self.at(self.H, x, z)
        s = rng.uniform(size[0], size[1], n)
        turn = rng.uniform(0, 2 * np.pi, n) if yaw is None else np.broadcast_to(np.asarray(yaw, float), (n,))
        t = 1 + rng.normal(0, tint, n) + 0.8 * tint * noise(x, z, 46, 2, 0.5, self.seed + 77)
        warm = rng.normal(0, tint * 0.7, n) + tint * 1.2 * noise(x, z, 130, 2, 0.5, self.seed + 78)
        col = np.clip(np.stack([t * (1 + warm), t, t * (1 - 0.6 * warm)], 1), 0.55, 1.4)
        lean = rng.normal(0, tilt, (n, 2)) if tilt else np.zeros((n, 2))
        for i, k in enumerate(kinds):
            m = which == i
            if m.any():
                self.plants.setdefault(k, []).append(np.column_stack([x[m], y[m] - sink * s[m], z[m], turn[m], s[m], col[m], rng.random(m.sum()) * 0.98, lean[m]]))

    def rows(self, r, across, along, turn=False, shake=0.12):
        """Spots in rows over the rectangle r (a field)."""
        rng = np.random.default_rng(int(abs(r[0] * 13 + r[1] * 7)) + 5)
        a = np.arange(r[0] + across / 2, r[2], across) if not turn else np.arange(r[0] + along / 2, r[2], along)
        b = np.arange(r[1] + along / 2, r[3], along) if not turn else np.arange(r[1] + across / 2, r[3], across)
        X, Z = np.meshgrid(a, b)
        X, Z = X.ravel(), Z.ravel()
        return np.stack([X + rng.normal(0, shake, len(X)), Z + rng.normal(0, shake, len(Z))], 1)

    def beside(self, road, off, gap, frm=0.0, to=1e9, shake=0.8):
        """Spots along both sides of a road, `off` metres from its middle."""
        rng = np.random.default_rng(int(off * 100) + self.seed)
        p = np.asarray(road)[:, [0, 2]]
        s = lengths(p)
        q = np.arange(max(frm, 0) + gap / 2, min(to, s[-1]), gap)
        x, z = np.interp(q, s, p[:, 0]), np.interp(q, s, p[:, 1])
        dx, dz = np.interp(q + 1, s, p[:, 0]) - np.interp(q - 1, s, p[:, 0]), np.interp(q + 1, s, p[:, 1]) - np.interp(q - 1, s, p[:, 1])
        m = np.maximum(np.hypot(dx, dz), 1e-6)
        out = []
        for sg in (-1, 1):
            out.append(np.stack([x - dz / m * off * sg, z + dx / m * off * sg], 1) + rng.normal(0, shake, (len(q), 2)))
        out = np.vstack(out)
        ok = (self.at(self.keep, out[:, 0], out[:, 1]) < 0.2) & (self.at(self.town, out[:, 0], out[:, 1]) < 0.5) & (self.at(self.H, out[:, 0], out[:, 1]) > SEA + 1.2)
        return out[ok]

    def dry(self):
        """Takes out what would stand in the water: only rocks may, and reeds where it's shallow. (Last of all: the
        beds of lakes and rivers are dug after a lot of it has been planted.)"""
        for k, parts in self.plants.items():
            if k.startswith("rock"):
                continue
            q = np.vstack(parts)
            g = self.at(self.H, q[:, 0], q[:, 2])
            if k.startswith("reed"):
                ok = g > SEA - 0.32
            else:
                ok = g > SEA + 0.35
                for dx, dz in ((1.6, 0), (-1.6, 0), (0, 1.6), (0, -1.6)):
                    ok &= self.at(self.H, q[:, 0] + dx, q[:, 2] + dz) > SEA + 0.1
            if not ok.all():
                print("DRY %s: %d of %d %s stood in the water" % (self.name, (~ok).sum(), len(q), k))
                self.plants[k] = [q[ok]]

    def canopy(self, sizes):
        """How much of the sky the trees hide (0..1), seen from the ground."""
        out = np.zeros(self.X.size)
        for k, parts in self.plants.items():
            if k not in sizes:
                continue
            r0 = sizes[k]
            q = np.vstack(parts)
            m = int(math.ceil(r0 * 1.3 / STEP)) + 1
            for i in range(-m, m + 1):
                for j in range(-m, m + 1):
                    u = np.round((q[:, 0] - self.x0) / STEP).astype(int) + i
                    v = np.round((q[:, 2] - self.z0) / STEP).astype(int) + j
                    ok = (u >= 0) & (v >= 0) & (u < self.nx) & (v < self.nz)
                    d = np.hypot(self.x0 + u * STEP - q[:, 0], self.z0 + v * STEP - q[:, 2]) / (r0 * q[:, 4] * 1.2)
                    w = np.clip(1 - d, 0, 1) ** 0.7
                    np.add.at(out, (v[ok] * self.nx + u[ok]), w[ok])
        return 1 - np.exp(-0.9 * out.reshape(self.X.shape))

    def write_plants(self, path, trees, tile=64.0, big=256.0):
        """All the plants as the rows a MultiMesh is filled with (a 3x4 placing, then: which row of the pictures
        and its own time, its colour), tile by tile; each big tile's trees come first, so that one piece of the
        file is all of them. Gives what's where: [middle, first row, how many are trees, [[x, z of the small
        tile, [[kind, first, count] …]] …]]."""
        parts, kinds = [], sorted(self.plants, key=lambda k: (k not in trees, k))
        for i, k in enumerate(kinds):
            q = np.vstack(self.plants[k])
            parts.append(np.column_stack([q, np.full(len(q), i)]))
        q = np.vstack(parts)
        bx, bz = np.floor((q[:, 0] - self.x0) / big), np.floor((q[:, 2] - self.z0) / big)
        tx, tz = np.floor((q[:, 0] - self.x0) / tile), np.floor((q[:, 2] - self.z0) / tile)
        k = q[:, -1].astype(int)
        small = np.array([0 if n in trees else 1 for n in kinds])[k]
        order = np.lexsort((k, tx, tz, small, bx, bz))
        q, bx, bz, tx, tz, k, small = q[order], bx[order], bz[order], tx[order], tz[order], k[order], small[order]
        n = len(q)
        cx, cz = self.x0 + (bx + 0.5) * big, self.z0 + (bz + 0.5) * big
        key = bz * 1000 + bx
        cuts = np.concatenate([[0], np.nonzero(np.diff(key))[0] + 1, [n]])
        cy = np.zeros(n)
        out = []
        for a, b in zip(cuts[:-1], cuts[1:]):
            y = float(np.round((q[a:b, 1].min() + q[a:b, 1].max()) / 2, 2))
            cy[a:b] = y
            own = small[a:b] * 1e9 + tz[a:b] * 1e6 + tx[a:b] * 1e3 + k[a:b]
            c = np.concatenate([[0], np.nonzero(np.diff(own))[0] + 1, [b - a]]) + a
            tiles = {}
            for i, j in zip(c[:-1], c[1:]):
                tiles.setdefault((float(self.x0 + tx[i] * tile), float(self.z0 + tz[i] * tile)), []).append([kinds[k[i]], int(i), int(j - i)])
            out.append([[float(cx[a]), y, float(cz[a])], int(a), int((small[a:b] == 0).sum()), [[t_[0], t_[1], g] for t_, g in tiles.items()]])
        s, t = q[:, 4], q[:, 3]
        lx, lz = q[:, 9], q[:, 10]
        co, si = np.cos(t), np.sin(t)
        # (turned about its own axis, then leaning a little)
        m = np.zeros((n, 3, 4))
        m[:, 0, 0], m[:, 0, 1], m[:, 0, 2] = co, lx, si
        m[:, 1, 0], m[:, 1, 1], m[:, 1, 2] = -(lx * co - lz * si), 1, -(lx * si + lz * co)
        m[:, 2, 0], m[:, 2, 1], m[:, 2, 2] = -si, lz, co
        m[:, :, :3] *= s[:, None, None]
        m[:, 0, 3], m[:, 1, 3], m[:, 2, 3] = q[:, 0] - cx, q[:, 1] - cy, q[:, 2] - cz
        row = np.array([trees.get(n_, 0) for n_ in kinds])[k]
        np.concatenate([m.reshape(n, 12), np.column_stack([row + q[:, 8], q[:, 5:8]])], 1).astype(np.float32).tofile(path)
        return out

    def picture(self, path, scale=1, shade=True, colours=None):
        """A map of it, to look at."""
        from PIL import Image, ImageDraw
        n = self.normals()
        sun = np.array([-0.5, 0.62, -0.6])
        sun = sun / np.linalg.norm(sun)
        lit = np.clip((n @ sun), 0, 1) * 0.95 + 0.25
        if colours is None:
            colours = {"grass": (104, 158, 66), "litter": (96, 104, 52), "sand": (232, 212, 160), "rock": (128, 122, 114), "snow": (242, 247, 252), "dirt": (150, 116, 80), "gravel": (165, 158, 146), "ash": (62, 58, 58), "black": (52, 50, 54), "lava": (255, 110, 30), "ice": (190, 226, 240)}
        rgb = np.zeros(self.X.shape + (3,))
        tot = np.zeros(self.X.shape)
        for k, w in self.sorts.items():
            rgb += w[..., None] * np.array(colours.get(k, (255, 0, 255)))
            tot += w
        rgb /= np.maximum(tot, 1e-4)[..., None]
        rgb *= lit[..., None]
        wet = self.H < SEA
        deep = np.clip((SEA - self.H) / 7.0, 0, 1)[..., None]
        rgb = np.where(wet[..., None], mix(np.array([90, 190, 190.0]), np.array([24, 74, 110.0]), deep), rgb)
        im = Image.fromarray(np.clip(rgb, 0, 255).astype(np.uint8))
        dr = ImageDraw.Draw(im)
        q = lambda a, b: ((a - self.x0) / STEP, (b - self.z0) / STEP)
        for r in self.roads:
            dr.line([q(a[0], a[2]) for a in r["line"]], fill=(60, 60, 66) if r["sort"] == "road" else (190, 150, 100) if r["sort"] != "piste" else (220, 60, 60), width=3 if r["sort"] == "road" else 2)
        for r in self.rails:
            dr.line([q(a[0], a[2]) for a in r], fill=(200, 30, 30), width=3)
        dark = {"fir": (24, 66, 40), "spr": (40, 76, 36), "pin": (40, 84, 48), "sno": (214, 228, 240), "pal": (110, 150, 40), "map": (214, 110, 30), "bir": (130, 170, 60), "cor": (90, 140, 40), "whe": (226, 190, 90),
                "sun": (246, 200, 40), "roc": (120, 116, 110), "ree": (150, 150, 80), "dai": (240, 236, 200), "pop": (220, 60, 40), "dea": (130, 110, 90)}
        for k, v in self.plants.items():
            for a in np.vstack(v):
                x, y = q(a[0], a[2])
                dr.point((x, y), fill=dark.get(k[:3], (52, 104, 36)))
        for k, v in self.spots.items():
            x, y = q(v[0], v[2])
            dr.ellipse((x - 3, y - 3, x + 3, y + 3), outline=(255, 0, 0))
            dr.text((x + 5, y - 5), k, fill=(255, 255, 255))
        if scale != 1:
            im = im.resize((int(im.width * scale), int(im.height * scale)), Image.LANCZOS)
        im.save(path)
