"""Grows everything that grows outside the towns: trees, bushes, ferns, crops, and the rocks between them.
Needs the sheet of leaves (make_leaves.py). Writes tools/plant_raw/plants.bin and plants.json (two meshes
of each: one to stand under, one for across the field) and far.raw (small pictures of every tree from ten
sides, for the ones further off); plant_bake.gd turns it all into godot/assets/isles/plants.res.

  python3 make_plants.py            PLANT_PREVIEW=file.png draws them all; PLANT_ONLY=oak_a,fir_a just those
"""
import ctypes
import json
import math
import os
import subprocess
import sys
from concurrent.futures import ProcessPoolExecutor

import numpy as np
from PIL import Image, ImageDraw

HERE = os.path.dirname(os.path.abspath(__file__))
RAW = os.path.join(HERE, "plant_raw")
TEX = os.path.join(HERE, "..", "godot", "assets", "textures")
CELLS = json.load(open(os.path.join(RAW, "leaves.json")))["cells"]

LEAF, BARK, BIRCH, WOOD, STONE = 1.0, 0.5, 0.4, 0.2, 0.0
TILE = 1.2                                  # a piece of bark (metres)
VIEW = 128                                  # a picture of a tree (dots)


def unit(v):
    v = np.asarray(v, float)
    return v / np.maximum(np.linalg.norm(v, axis=-1, keepdims=True), 1e-9)


def smooth(a, b, x):
    t = np.clip((x - a) / (b - a), 0.0, 1.0)
    return t * t * (3 - 2 * t)


def bend(points, n):
    """A smooth line of n points through the given ones."""
    p = np.asarray(points, float)
    m = len(p)
    t = np.linspace(0, m - 1, n)
    out = []
    for q in t:
        i = min(int(q), m - 2)
        f = q - i
        a, b, c, d = p[max(i - 1, 0)], p[i], p[i + 1], p[min(i + 2, m - 1)]
        out.append(0.5 * (2 * b + (c - a) * f + (2 * a - 5 * b + 4 * c - d) * f * f + (3 * b - a - 3 * c + d) * f ** 3))
    return np.array(out)


class Mesh:
    def __init__(self):
        self.v, self.i, self.n = [], [], 0

    def add(self, pos, nrm, uv, col, idx):
        pos = np.asarray(pos, float)
        k = len(pos)
        self.v.append(np.hstack([pos, unit(np.broadcast_to(nrm, (k, 3))), np.asarray(uv, float), np.broadcast_to(np.asarray(col, float), (k, 4))]))
        self.i.append(np.asarray(idx, int).reshape(-1, 3) + self.n)
        self.n += k

    def done(self):
        return np.ascontiguousarray(np.vstack(self.v), np.float32), np.ascontiguousarray(np.vstack(self.i), np.int32)

    # ------------------------------------------------ wood

    def tube(self, path, radii, sides=7, kind=BARK, open_=1.0, end=False, flare=0.0):
        path = np.asarray(path, float)
        m = len(path)
        radii = np.interp(np.linspace(0, 1, m), np.linspace(0, 1, len(radii)), radii)
        d = unit(np.gradient(path, axis=0))
        side = np.cross(d[0], [0.31, 0.05, 0.95])
        side = unit(side)
        s = np.concatenate([[0], np.cumsum(np.linalg.norm(np.diff(path, axis=0), axis=1))])
        around = max(1, round(2 * math.pi * radii[0] / TILE))
        pos, nrm, uv, col = [], [], [], []
        for j in range(m):
            side = unit(side - d[j] * (side @ d[j]))
            up = np.cross(d[j], side)
            for k in range(sides + 1):
                a = 2 * math.pi * k / sides
                r = radii[j]
                if flare and s[j] < 1.4:
                    r *= 1 + flare * (1 - s[j] / 1.4) ** 2 * (0.6 + 0.6 * math.cos(a * 5))
                o = side * math.cos(a) + up * math.sin(a)
                pos.append(path[j] + o * r)
                nrm.append(o)
                uv.append((around * k / sides, s[j] / TILE))
                q = open_[j] if hasattr(open_, "__len__") else open_
                col.append((0, 0, q, kind))
        idx = []
        w = sides + 1
        for j in range(m - 1):
            for k in range(sides):
                a, b, c, e = j * w + k, j * w + k + 1, (j + 1) * w + k, (j + 1) * w + k + 1
                idx += [(a, c, b), (b, c, e)]
        self.add(pos, nrm, uv, col, idx)
        if end:
            for j, sg in ((0, -1), (m - 1, 1)):
                ring = np.array(pos[j * w:(j + 1) * w])
                p = np.vstack([[path[j]], ring])
                ix = [(0, k + 2, k + 1) if sg > 0 else (0, k + 1, k + 2) for k in range(sides)]
                t = [(0.5, 0.5)] + [(0.5 + 0.5 * math.cos(2 * math.pi * k / sides), 0.5 + 0.5 * math.sin(2 * math.pi * k / sides)) for k in range(w)]
                self.add(p, d[j] * sg, t, (0, 0, 1, WOOD), ix)

    # ------------------------------------------------ leaves

    def card(self, c, out, size, cell, roll, phase, heart, soft, open_, hollow=0.22, up=None, round_=0.65):
        """A spray of leaves lying on the crown's outside, bent round it like a shallow umbrella."""
        x, y, w, h = CELLS[cell]
        out = unit(out)
        a = np.cross(out, [0, 1, 0] if abs(out[1]) < 0.95 else [1, 0, 0])
        a = unit(a)
        b = np.cross(a, out)
        ca, sa = math.cos(roll), math.sin(roll)
        a, b = a * ca + b * sa, b * ca - a * sa
        k = size * 0.5
        q = np.array([c - out * size * hollow - a * k - b * k, c - out * size * hollow + a * k - b * k, c - out * size * hollow + a * k + b * k, c - out * size * hollow - a * k + b * k, c])
        n = unit(q - heart) * round_ + out * (1 - round_)
        n = unit(n + np.array([0, soft, 0]))
        e = 0.002
        uv = [(x + e, y + h - e), (x + w - e, y + h - e), (x + w - e, y + e), (x + e, y + e), (x + w / 2, y + h / 2)]
        col = [(1, phase, open_, LEAF)] * 4 + [(0.35, phase, open_, LEAF)]
        self.add(q, n, uv, col, [(0, 1, 4), (1, 2, 4), (2, 3, 4), (3, 0, 4)])

    def strip(self, path, across, wide, cell, phase, n, open_=1.0, flip=False, along="x", edge=(0.0, 1.0), flutter=1.0):
        """A long leaf laid along a line: across[j] points from its lower to its upper edge (metres: wide[j])."""
        x, y, w, h = CELLS[cell]
        path = np.asarray(path, float)
        m = len(path)
        pos, uv, col = [], [], []
        e = 0.0015
        for j in range(m):
            t = j / (m - 1)
            for side in (0, 1):
                f = edge[0] + (edge[1] - edge[0]) * side
                pos.append(path[j] + across[j] * wide[j] * (side if edge == (0.0, 1.0) else side - 0.5))
                if along == "x":
                    uv.append((x + e + (w - 2 * e) * t, y + h - e - (h - 2 * e) * f))
                else:
                    uv.append((x + e + (w - 2 * e) * f, y + h - e - (h - 2 * e) * t))
                col.append((flutter * t, phase, open_ if np.isscalar(open_) else open_[j], LEAF))
        idx = []
        for j in range(m - 1):
            a = j * 2
            idx += [(a, a + 2, a + 1), (a + 1, a + 2, a + 3)]
        self.add(pos, n, uv, col, idx)

    def sheet(self, foot, face, w, h, cell, phase, open_=1.0, up=(0, 1, 0), n=None, lean=0.0, flutter=1.0):
        """An upright picture: stands on `foot`, looks towards `face`."""
        x, y, cw, ch = CELLS[cell]
        face = unit(face)
        a = unit(np.cross(up, face))
        u = np.asarray(up, float) + face * lean
        foot = np.asarray(foot, float)
        q = [foot - a * w / 2, foot + a * w / 2, foot + a * w / 2 + u * h, foot - a * w / 2 + u * h]
        e = 0.0015
        uv = [(x + e, y + ch - e / 2), (x + cw - e, y + ch - e / 2), (x + cw - e, y + e), (x + e, y + e)]
        col = [(0, phase, open_ * 0.62, LEAF)] * 2 + [(flutter, phase, open_, LEAF)] * 2
        self.add(q, face * 0.35 + np.array([0, 1.0, 0]) if n is None else n, uv, col, [(0, 1, 2), (0, 2, 3)])


def ball(n):
    """n directions, evenly all round."""
    k = np.arange(n) + 0.5
    y = 1 - 2 * k / n
    a = k * 2.399963
    r = np.sqrt(1 - y * y)
    return np.stack([np.cos(a) * r, y, np.sin(a) * r], 1)


# ---------------------------------------------------------------------------- broad crowns

def broad(seed, H, R, fork, r0, cell, ring=6, size=2.1, near=1.0, squash=0.82, kind=BARK, lean=0.0, low=0.0, flare=0.5, stems=1, top=0.56, hollow=0.22, wide=0.52):
    """A crown made of several round clumps, each on a bough of its own."""
    out = []
    for lod in (0, 1):
        r = np.random.default_rng(seed)
        g = Mesh()
        mid = np.array([lean * H * 0.4, fork + (H - fork) * 0.5, 0.0])
        clumps = [(np.array([lean * H * 0.5 + r.normal(0, 0.12) * R, H - R * top * squash, r.normal(0, 0.12) * R]), R * top)]
        a0 = r.uniform(0, 6.28)
        for k in range(ring):
            a = a0 + 2 * math.pi * k / ring + r.uniform(-0.25, 0.25)
            q = r.uniform(0.44, 0.58) * R
            s = R * wide * r.uniform(0.82, 1.12)
            y = fork + (H - fork) * r.uniform(0.30, 0.58)
            clumps.append((np.array([mid[0] + math.cos(a) * q, y, math.sin(a) * q]), s))
        for k in range(int(ring * low)):
            a = a0 + 2 * math.pi * (k + 0.5) / max(1, int(ring * low)) + r.uniform(-0.3, 0.3)
            q = r.uniform(0.4, 0.62) * R
            s = R * wide * 0.72 * r.uniform(0.85, 1.1)
            clumps.append((np.array([mid[0] + math.cos(a) * q, fork + (H - fork) * r.uniform(0.10, 0.24), math.sin(a) * q]), s))
        # the trunk, and a bough into each clump
        for st in range(stems):
            off = np.array([0, 0, 0]) if stems == 1 else np.array([math.cos(st * 2.6 + 0.4), 0, math.sin(st * 2.6 + 0.4)]) * r0 * 1.5
            topp = clumps[0][0] * [1, 1, 1] + off * 3
            path = bend([off + [0, -0.35, 0], off + [r.normal(0, 0.05), fork * 0.5, r.normal(0, 0.05)], off * 1.6 + [mid[0] * 0.35 + r.normal(0, 0.12), fork, r.normal(0, 0.12)],
                         (off * 1.6 + [mid[0] * 0.35, fork, 0] + topp) / 2 + [r.normal(0, 0.2), 0, r.normal(0, 0.2)], topp], 11 if lod == 0 else 5)
            q = np.interp(path[:, 1], [0, fork, H], [0.82, 0.72, 0.42])
            g.tube(path, [r0, r0 * 0.80, r0 * 0.66, r0 * 0.36, r0 * 0.08], 9 if lod == 0 else 5, kind, q, flare=flare if lod == 0 else 0)
        if lod == 0:
            for c, s in clumps[1:]:
                a = np.array([mid[0] * 0.35 + 0, fork * r.uniform(0.86, 1.12), 0])
                p = bend([a, a * 0.45 + c * 0.55 - [0, s * 0.35, 0], c], 6)
                g.tube(p, [r0 * 0.42, r0 * 0.26, r0 * 0.05], 5, kind, np.linspace(0.62, 0.38, 6))
        # leaves all over the outside of the clumps, none where one clump's inside another
        for ci, (c, s) in enumerate(clumps):
            n = int(round(4 * math.pi * s * s * squash / (size * size) * (2.7 if lod == 0 else 1.15) * near))
            n = max(n, 5)
            k = size if lod == 0 else size * 1.5
            for o in ball(n):
                o = unit(o + r.normal(0, 0.22, 3))
                p = c + o * s * [1, squash, 1] * (0.82 if lod == 0 else 0.76)
                inside = any(np.linalg.norm((p - c2) / [1, squash, 1]) < s2 * 0.62 for j, (c2, s2) in enumerate(clumps) if j != ci)
                if inside or (o[1] < -0.75):
                    continue
                far = np.linalg.norm((p - mid) / [R, (H - fork) * 0.5, R])
                op = float(np.clip(0.34 + 0.50 * smooth(0.35, 1.0, far) + 0.24 * o[1] + r.normal(0, 0.05), 0.2, 1.0))
                heart = c * 0.45 + mid * 0.55
                f = unit(o + r.normal(0, 0.28, 3))
                g.card(p, f, k * r.uniform(0.82, 1.16), cell, r.uniform(0, 6.28), r.random(), heart, 0.18, op, hollow)
        out.append(g)
    return out, dict(h=H, r=R, stem=r0 * 1.15, trunk=fork)


# ---------------------------------------------------------------------------- firs

def fir(seed, H, R, r0, cell, foot=0.9, gap=0.52, droop=(0.10, 0.62), arms=7, snow=False):
    out = []
    for lod in (0, 1):
        r = np.random.default_rng(seed)
        g = Mesh()
        g.tube(bend([[0, -0.35, 0], [r.normal(0, 0.03), H * 0.5, r.normal(0, 0.03)], [0, H * 0.985, 0]], 8 if lod == 0 else 3), [r0, r0 * 0.55, 0.012], 7 if lod == 0 else 4, BARK, np.linspace(0.75, 0.35, 8 if lod == 0 else 3), flare=0.4 if lod == 0 else 0)
        # branches all the way up, each a bit higher and further round than the last
        y, k = foot, 0
        a0 = r.uniform(0, 6.28)
        while y < H - 0.42:
            t = (y - foot) / (H - foot)
            L = R * (1 - t) ** 0.86 * r.uniform(0.88, 1.1) + 0.20
            n = (arms if lod == 0 else arms * 0.80) * (1 - 0.35 * t)
            a = a0 + k * 2.399963 + r.uniform(-0.2, 0.2)
            k += 1
            tip = droop[1] * (1 - t) - 0.45 * t
            l = L * (1.0 if lod == 0 else 1.06)
            d = np.array([math.cos(a), 0, math.sin(a)])
            s = np.array([-math.sin(a), 0, math.cos(a)])
            m = 3 if lod == 0 else 2
            f = np.linspace(0, 1, m)
            p = [np.array([0, y, 0]) + d * l * q - np.array([0, l * (droop[0] * q + (tip - droop[0]) * q * q), 0]) for q in f]
            wide = l * (0.62 if lod == 0 else 0.95)
            up = unit(d * 0.55 + np.array([0, 0.75, 0]))
            op = [float(np.clip(0.34 + 0.64 * q, 0, 1) * (0.72 + 0.28 * t)) for q in f]
            ph = r.random()
            x, yy, w, h = CELLS[cell]
            if lod == 0:
                # two halves, hanging a little: a branch, not a board
                sag = np.array([0, -0.62 + 0.35 * t, 0])
                for sg in (-1, 1):
                    ac = unit(s * sg + sag)
                    pos, uv, col, nr = [], [], [], []
                    for j in range(m):
                        for q in (0, 1):
                            pos.append(p[j] + ac * wide * 0.54 * q)
                            uv.append((x + 0.001 + (w - 0.002) * f[j], yy + h * 0.5 + sg * q * (h * 0.5 - 0.001)))
                            col.append((0.8 * f[j] + 0.2 * q, ph, op[j] * (1 - 0.12 * q), LEAF))
                            nr.append(unit(up + s * sg * 0.55 * q))
                    idx = []
                    for j in range(m - 1):
                        b = j * 2
                        idx += [(b, b + 2, b + 1), (b + 1, b + 2, b + 3)]
                    g.add(pos, nr, uv, col, idx)
            else:
                # (one board, tipped sideways: seen from anywhere there's something of it to see)
                q = unit(s + np.array([0, (0.55 if k % 2 else -0.55), 0]))
                pos = [p[0] - q * wide * 0.42, p[0] + q * wide * 0.42, p[1] + q * wide * 0.42, p[1] - q * wide * 0.42]
                uv = [(x + 0.001, yy + 0.001), (x + 0.001, yy + h - 0.001), (x + w - 0.001, yy + h - 0.001), (x + w - 0.001, yy + 0.001)]
                g.add(pos, [unit(up - s * 0.4), unit(up + s * 0.4), unit(up + s * 0.4), unit(up - s * 0.4)], uv, [(0, ph, op[0], LEAF)] * 2 + [(0.8, ph, op[1], LEAF)] * 2, [(0, 1, 2), (0, 2, 3)])
            y += (gap if lod == 0 else gap * 1.75) * (1 - 0.52 * t) / n
        # the very top: the end of a branch, upright
        tall = min(1.5, H * 0.13)
        for k in range(3 if lod == 0 else 2):
            a = k * (2.09 if lod == 0 else 1.57)
            x, yy, w, h = CELLS[cell]
            s = np.array([math.cos(a), 0, math.sin(a)])
            q = tall * 0.30
            pos = [np.array([0, H - tall, 0]) - s * q, np.array([0, H - tall, 0]) + s * q, np.array([0, H + 0.1, 0]) + s * q, np.array([0, H + 0.1, 0]) - s * q]
            uv = [(x + w * 0.5, yy + 0.002), (x + w * 0.5, yy + h - 0.002), (x + w - 0.002, yy + h - 0.002), (x + w - 0.002, yy + 0.002)]
            g.add(pos, [0, 1, 0], uv, [(0.2, 0.3, 0.9, LEAF)] * 4, [(0, 1, 2), (0, 2, 3)])
        out.append(g)
    return out, dict(h=H, r=R, stem=r0 * 1.1, trunk=foot)


def pine(seed, H, R, r0, bare, lean=0.0, layers=4, size=1.9):
    """A tall bare trunk, and flat clouds of needles on top."""
    out = []
    for lod in (0, 1):
        r = np.random.default_rng(seed)
        g = Mesh()
        top = np.array([lean * H, H - 0.7, 0.0])
        trunk = bend([[0, -0.35, 0], [lean * H * 0.12 + r.normal(0, 0.1), H * 0.33, r.normal(0, 0.1)], [lean * H * 0.5 + r.normal(0, 0.16), H * 0.68, r.normal(0, 0.16)], top], 11 if lod == 0 else 4)
        g.tube(trunk, [r0, r0 * 0.78, r0 * 0.55, r0 * 0.12], 8 if lod == 0 else 5, BARK, np.linspace(0.95, 0.5, 11 if lod == 0 else 4), flare=0.35 if lod == 0 else 0)
        clumps = [(top + [0, 0.1, 0], R * 0.50)]
        for k in range(layers * 2):
            t = (k + 0.5) / (layers * 2)
            y = bare + (H - bare) * (0.10 + 0.72 * t)
            a = k * 2.4 + r.uniform(-0.3, 0.3)
            q = R * (0.80 - 0.42 * t) * r.uniform(0.85, 1.1)
            foot = np.array([np.interp(y - q * 0.25, trunk[:, 1], trunk[:, c]) for c in range(3)])
            c = np.array([foot[0] + math.cos(a) * q, y, foot[2] + math.sin(a) * q])
            clumps.append((c, R * r.uniform(0.34, 0.44) * (1.08 - 0.25 * t)))
            if lod == 0:
                g.tube(bend([foot, foot * 0.4 + c * 0.6 - [0, 0.05, 0], c], 5), [r0 * 0.34, r0 * 0.2, r0 * 0.05], 5, BARK, 0.6)
        mid = np.array([top[0] * 0.8, (bare + H) / 2, 0])
        for c, s in clumps:
            n = max(4, int(round((17 if lod == 0 else 5) * (s / 1.3) ** 1.5)))
            for o in ball(n):
                o = unit(o * [1, 0.8, 1] + r.normal(0, 0.2, 3))
                if o[1] < -0.5:
                    continue
                p = c + o * s * [1, 0.42, 1] * 0.8
                op = float(np.clip(0.42 + 0.34 * o[1] + 0.26 * smooth(0.3, 1.0, np.hypot(p[0] - mid[0], p[2] - mid[2]) / R) + 0.1, 0.2, 1))
                g.card(p, unit(o * 0.6 + [0, 0.75, 0] + r.normal(0, 0.25, 3)), size * r.uniform(0.75, 1.1) * (1.0 if lod == 0 else 1.55), "pine", r.uniform(0, 6.28), r.random(), c - [0, s * 0.5, 0], 0.3, op, 0.10)
        out.append(g)
    return out, dict(h=H, r=R, stem=r0 * 1.1, trunk=bare)


def cypress(seed, H, R, r0, foot=0.35, step=0.44):
    """A slim dark column with a pointed top: branches that all grow upwards, close to it."""
    out = []
    for lod in (0, 1):
        r = np.random.default_rng(seed)
        g = Mesh()
        g.tube(bend([[0, -0.35, 0], [0, H * 0.4, 0], [0, H * 0.9, 0]], 4 if lod == 0 else 2), [r0, r0 * 0.6, 0.02], 7 if lod == 0 else 4, BARK, 0.5, flare=0.3 if lod == 0 else 0)
        wide = lambda t: R * (np.clip(t / 0.16, 0, 1) ** 0.5 * 0.35 + 0.65 * np.clip(t / 0.30, 0, 1) ** 0.7) * np.clip((1 - t) / 0.80, 0, 1) ** 0.62      # (t: how far up)
        x, yy, w, h = CELLS["fir"]
        y, k = foot, 0
        gap = step if lod == 0 else step * 1.9
        while y < H - 0.5:
            t = (y - foot) / (H - foot)
            q = float(wide(t + 0.05))
            n = max(5, int(round(2 * math.pi * q / (0.40 if lod == 0 else 0.74))))
            L = (1.30 if lod == 0 else 1.9) * (1 - 0.35 * t)
            for j in range(n):
                a = 2 * math.pi * (j + 0.5 * (k % 2)) / n + r.uniform(-0.22, 0.22)
                o = np.array([math.cos(a), 0, math.sin(a)])
                s = np.array([-math.sin(a), 0, math.cos(a)])
                foot_ = o * q * r.uniform(0.80, 0.98) + [0, y + r.uniform(-0.2, 0.2), 0]
                t2 = min(1.0, t + L / (H - foot))
                tip = o * (float(wide(t2)) + 0.05) * r.uniform(0.92, 1.12) + [0, foot_[1] + L * r.uniform(0.9, 1.1), 0]
                b = L * (0.27 if lod == 0 else 0.36)
                lean = s * r.uniform(-0.12, 0.12)
                pos = [foot_ - s * b, foot_ + s * b, tip + s * b * 0.8 + lean, tip - s * b * 0.8 + lean]
                e = 0.0015
                uv = [(x + e, yy + e), (x + e, yy + h - e), (x + w - e, yy + h - e), (x + w - e, yy + e)]
                op = float(np.clip(0.46 + 0.50 * t + r.normal(0, 0.10), 0.3, 1))
                ph = r.random()
                nr = [unit(o + [0, 0.22, 0] - s * 0.45), unit(o + [0, 0.22, 0] + s * 0.45), unit(o + [0, 0.4, 0] + s * 0.45), unit(o + [0, 0.4, 0] - s * 0.45)]
                g.add(pos, nr, uv, [(0.0, ph, op * 0.7, LEAF)] * 2 + [(0.5 + 0.5 * t, ph, op, LEAF)] * 2, [(0, 1, 2), (0, 2, 3)])
            y += gap
            k += 1
        for j in range(3 if lod == 0 else 2):
            a = j * (2.09 if lod == 0 else 1.57)
            s = np.array([math.cos(a), 0, math.sin(a)]) * 0.16
            uv = [(x + w * 0.4, yy + 0.002), (x + w * 0.4, yy + h - 0.002), (x + w - 0.002, yy + h - 0.002), (x + w - 0.002, yy + 0.002)]
            g.add([[0, H - 1.1, 0] - s, [0, H - 1.1, 0] + s, [0, H + 0.1, 0] + s, [0, H + 0.1, 0] - s], [0, 1, 0], uv, [(1.0, 0.3, 0.95, LEAF)] * 4, [(0, 1, 2), (0, 2, 3)])
        out.append(g)
    return out, dict(h=H, r=R, stem=r0 * 1.2, trunk=foot)


def stonepine(seed, H, R, r0, bare, size=1.75):
    """A pine like an umbrella: a tall trunk that parts high up, and one wide flat roof of needles."""
    out = []
    for lod in (0, 1):
        r = np.random.default_rng(seed)
        g = Mesh()
        lean = r.uniform(-0.05, 0.05, 2)
        fork = np.array([lean[0] * H, bare, lean[1] * H])
        g.tube(bend([[0, -0.35, 0], [r.normal(0, 0.12), bare * 0.45, r.normal(0, 0.12)], fork], 8 if lod == 0 else 3), [r0, r0 * 0.82, r0 * 0.66], 9 if lod == 0 else 5, BARK, np.linspace(1.0, 0.7, 8 if lod == 0 else 3), flare=0.35 if lod == 0 else 0)
        mid = fork * [1, 0, 1] + [0, H - 0.9, 0]
        clumps = [(mid + [0, 0.15, 0], R * 0.40)]
        for n, q, down, s in ((6, 0.44, 0.35, 0.36), (10, 0.80, 1.05, 0.30)):
            a0 = r.uniform(0, 6.28)
            for k in range(n):
                a = a0 + 2 * math.pi * k / n + r.uniform(-0.15, 0.15)
                f = q * r.uniform(0.92, 1.08) * R
                clumps.append((mid + [math.cos(a) * f, -down * R / 4.6 + r.uniform(-0.18, 0.18), math.sin(a) * f], R * s * r.uniform(0.9, 1.12)))
        for c, s in clumps[1:] if lod == 0 else clumps[7::2]:
            a = fork - [0, r.uniform(0.0, 0.9) if lod == 0 else 0.1, 0]
            path = [a, a * 0.62 + c * 0.38 + [0, -0.12 * np.hypot(*(c - a)[[0, 2]]), 0], c - [0, 0.15, 0]]
            m = 6 if lod == 0 else 3
            g.tube(bend(path, m), [r0 * (0.36 if lod == 0 else 0.46), r0 * 0.24, r0 * 0.05], 5 if lod == 0 else 3, BARK, np.linspace(0.6, 0.35, m))
        for c, s in clumps:
            n = max(5, int(round((22 if lod == 0 else 6) * (s / 1.4) ** 1.6)))
            for o in ball(n):
                o = unit(o * [1, 0.8, 1] + r.normal(0, 0.2, 3))
                if o[1] < -0.35:
                    continue
                p = c + o * s * [1, 0.46, 1] * 0.86
                op = float(np.clip(0.44 + 0.36 * o[1] + 0.22 * smooth(0.4, 1.0, np.hypot(p[0] - mid[0], p[2] - mid[2]) / R) + 0.1, 0.2, 1))
                g.card(p, unit(o * 0.55 + [0, 0.8, 0] + r.normal(0, 0.22, 3)), size * r.uniform(0.8, 1.12) * (1.0 if lod == 0 else 1.6), "pine", r.uniform(0, 6.28), r.random(), c - [0, s * 0.6, 0], 0.3, op, 0.10)
        out.append(g)
    return out, dict(h=H, r=R, stem=r0 * 1.1, trunk=bare)


def topiary(seed, H, R, shape, cell="bush", step=0.30, size=0.55):
    """Trimmed within an inch of its life: a ball on a stem, a cone, or balls one on top of another."""
    out = []
    for lod in (0, 1):
        r = np.random.default_rng(seed)
        g = Mesh()
        z = size if lod == 0 else size * 1.55
        lumps, stem = [], 0.0
        if shape == "ball":
            stem = H - 2 * R
            lumps = [(np.array([0, H - R, 0]), R)]
        elif shape == "tiers":
            y = 0.25
            for q in (R, R * 0.74, R * 0.5):
                lumps.append((np.array([0, y + q, 0]), q))
                y += 2 * q + 0.12
            stem = H * 0.8
        if stem > 0:
            g.tube([[0, -0.2, 0], [0, stem + 0.3, 0]], [0.055, 0.045], 6 if lod == 0 else 4, BARK, 0.6)
        for c, q in lumps:
            n = int(4 * math.pi * q * q / (step * step) * (0.95 if lod == 0 else 0.34))
            for o in ball(max(n, 12)):
                g.card(c + o * q * r.uniform(0.95, 1.03), unit(o + r.normal(0, 0.12, 3)), z * r.uniform(0.88, 1.12), cell, r.uniform(0, 6.28), r.random(), c, 0.16, float(np.clip(0.56 + 0.42 * o[1], 0.3, 1)), 0.08, round_=0.5)
            # (dark inside, not hollow)
            for o in ball(max(8, int(n * 0.42))):
                g.card(c + o * q * 0.70, o, z * 1.25, cell, r.uniform(0, 6.28), r.random(), c, 0.0, 0.26, 0.05, round_=0.3)
        if shape == "cone":
            y = 0.12
            while y < H - 0.1:
                q = R * (1 - y / H) + 0.05
                n = max(4, int(2 * math.pi * q / (step * (1.0 if lod == 0 else 1.65))))
                for k in range(n):
                    a = 2 * math.pi * (k + r.uniform(-0.2, 0.2)) / n + y
                    o = unit(np.array([math.cos(a), R / H, math.sin(a)]))
                    g.card(np.array([math.cos(a) * q, y, math.sin(a) * q]), unit(o + r.normal(0, 0.12, 3)), z * r.uniform(0.88, 1.12), cell, r.uniform(0, 6.28), r.random(), [0, y - 0.3, 0], 0.2, float(np.clip(0.48 + 0.5 * y / H, 0.3, 1)), 0.08, round_=0.4)
                    if k % 2 == 0 and q > 0.2:
                        g.card(np.array([math.cos(a) * q * 0.68, y, math.sin(a) * q * 0.68]), o, z * 1.3, cell, r.uniform(0, 6.28), r.random(), [0, y - 0.3, 0], 0.0, 0.26, 0.05, round_=0.3)
                y += step * (0.85 if lod == 0 else 1.5)
        out.append(g)
    return out, dict(h=H, r=R)


# ---------------------------------------------------------------------------- the south

def palm(seed, H, curve, fronds=17, length=3.5, r0=0.19, cell="frond", nuts=True, fat=False):
    out = []
    for lod in (0, 1):
        r = np.random.default_rng(seed)
        g = Mesh()
        n = 13 if lod == 0 else 5
        t = np.linspace(0, 1, n)
        path = np.stack([curve * t ** 1.7, -0.3 + (H + 0.3) * t, curve * 0.18 * np.sin(t * 3)], 1)
        rad = r0 * (1.0 - 0.38 * t + 0.75 * np.exp(-t * 11)) if not fat else r0 * (1.0 + 0.15 * np.sin(t * 3))
        g.tube(path, rad, 9 if lod == 0 else 5, BARK, np.interp(t, [0, 0.85, 1], [0.95, 0.9, 0.55]))
        head = path[-1]
        cnt = fronds if lod == 0 else int(fronds * 0.62)
        for k in range(cnt):
            a = 2 * math.pi * k * 0.381966 * (1 if lod == 0 else 1.0) + r.uniform(-0.15, 0.15)
            e = (k + 0.5) / cnt                          # the youngest stand up, the oldest hang down
            up = 1.15 - 1.55 * e
            L = length * r.uniform(0.88, 1.08) * (0.80 + 0.25 * math.sin(e * 3.1))
            m = 6 if lod == 0 else 3
            q = np.linspace(0, 1, m)
            # it rises, then falls over
            el = up - (1.25 + 0.35 * e) * q ** 1.3
            seg = L / (m - 1)
            pts = [head + [0, 0.04, 0]]
            d = np.array([math.cos(a), 0, math.sin(a)])
            for j in range(1, m):
                w = (el[j - 1] + el[j]) / 2
                pts.append(pts[-1] + (d * math.cos(w) + np.array([0, 1, 0]) * math.sin(w)) * seg)
            pts = np.array(pts)
            s = np.array([-math.sin(a), 0, math.cos(a)])
            ph = r.random()
            for sg in (-1, 1):
                ac, nr = [], []
                for j in range(m):
                    u = -d * math.sin(el[j]) + np.array([0, 1, 0]) * math.cos(el[j])
                    v = 0.52 - 1.05 * q[j]                  # (a V near the stalk, hanging near the tip)
                    ac.append(unit(s * sg + u * v))
                    nr += [unit(u * 0.8 + d * 0.25 + [0, 0.5, 0])] * 2
                wide = np.array([L * 0.355 * (0.92 + 0.08 * math.sin(3 * w)) for w in q]) * (1.0 if lod == 0 else 1.15)
                g.strip(pts, ac, wide, cell, ph, nr, [float(np.clip(0.55 + 0.5 * w, 0, 1) * (0.72 + 0.28 * (1 - e))) for w in q], flutter=0.8)
        if nuts and lod == 0:
            for k in range(6):
                a = k * 1.05
                c = head + np.array([math.cos(a) * 0.2, -0.16 - 0.05 * (k % 2), math.sin(a) * 0.2])
                lump(g, c, 0.115, WOOD, 0.75, 1)
        out.append(g)
    return out, dict(h=H + 1.2, r=length * 0.9, stem=r0 * 1.2, trunk=H - 1)


def lump(g, c, s, kind, open_=1.0, sub=1, seed=0, rough=0.0, flat=1.0, crease=None):
    v, f = ico(sub)
    r = np.random.default_rng(seed)
    p = v.copy()
    if rough:
        for k in range(crease or 9):
            # a few flat faces knocked off it
            n = unit(r.normal(0, 1, 3))
            d = r.uniform(0.52, 0.92)
            o = p @ n - d
            p = p - np.outer(np.maximum(o, 0), n) * 0.92
        p *= 1 + rough * 0.25 * np.sin(v * 7 + r.uniform(0, 6, 3)).sum(1, keepdims=True) * 0.33
    p = p * np.asarray(s) * [1, flat, 1]
    tri = p[f]
    fn = np.cross(tri[:, 1] - tri[:, 0], tri[:, 2] - tri[:, 0])
    n = np.zeros_like(p)
    for k in range(3):
        np.add.at(n, f[:, k], fn)
    n = unit(n)
    if rough:
        # edges stay sharp: every face its own corners
        q = p[f].reshape(-1, 3)
        nn = unit(unit(np.repeat(fn, 3, 0)) * 0.72 + n[f].reshape(-1, 3) * 0.5)
        op = np.clip(0.62 + 0.4 * smooth(-0.6, 0.5, q[:, 1] / (np.abs(p[:, 1]).max() + 1e-6)), 0, 1)
        col = np.stack([np.zeros(len(q)), np.zeros(len(q)), op * open_, np.full(len(q), kind)], 1)
        g.add(q + c, nn, np.zeros((len(q), 2)), col, np.arange(len(q)).reshape(-1, 3)[:, [0, 2, 1]])
    else:
        g.add(p + c, n, np.stack([np.arctan2(v[:, 2], v[:, 0]) / 6.28, v[:, 1] * 0.5], 1), (0, 0, open_, kind), f[:, [0, 2, 1]])


def ico(sub):
    t = (1 + 5 ** 0.5) / 2
    v = unit([(-1, t, 0), (1, t, 0), (-1, -t, 0), (1, -t, 0), (0, -1, t), (0, 1, t), (0, -1, -t), (0, 1, -t), (t, 0, -1), (t, 0, 1), (-t, 0, -1), (-t, 0, 1)])
    f = np.array([(0, 11, 5), (0, 5, 1), (0, 1, 7), (0, 7, 10), (0, 10, 11), (1, 5, 9), (5, 11, 4), (11, 10, 2), (10, 7, 6), (7, 1, 8), (3, 9, 4), (3, 4, 2), (3, 2, 6), (3, 6, 8), (3, 8, 9), (4, 9, 5), (2, 4, 11), (6, 2, 10), (8, 6, 7), (9, 8, 1)])
    v = [tuple(q) for q in v]
    for _ in range(sub):
        seen, g = {}, []

        def mid(a, b):
            k = (min(a, b), max(a, b))
            if k not in seen:
                seen[k] = len(v)
                v.append(tuple(unit((np.array(v[a]) + np.array(v[b])) / 2)))
            return seen[k]
        for a, b, c in f:
            x, y, z = mid(a, b), mid(b, c), mid(c, a)
            g += [(a, x, z), (b, y, x), (c, z, y), (x, y, z)]
        f = np.array(g)
    return np.array(v), f


def banana(seed, H, leaves=9):
    out = []
    for lod in (0, 1):
        r = np.random.default_rng(seed)
        g = Mesh()
        stem = H * 0.42
        g.tube(bend([[0, -0.2, 0], [0.04, stem * 0.6, 0], [0.02, stem, 0.03]], 5 if lod == 0 else 2), [0.15, 0.12, 0.07], 7 if lod == 0 else 4, BARK, 0.85)
        for k in range(leaves if lod == 0 else leaves - 3):
            a = k * 2.4 + r.uniform(-0.2, 0.2)
            e = k / leaves
            L = H * r.uniform(0.62, 0.8)
            m = 6 if lod == 0 else 3
            q = np.linspace(0, 1, m)
            el = (1.35 - 0.75 * e) - (1.5 + 0.5 * e) * q ** 1.4
            d = np.array([math.cos(a), 0, math.sin(a)])
            s = np.array([-math.sin(a), 0, math.cos(a)])
            pts = [np.array([0.02, stem - 0.05, 0.03])]
            for j in range(1, m):
                w = (el[j - 1] + el[j]) / 2
                pts.append(pts[-1] + (d * math.cos(w) + np.array([0, 1, 0]) * math.sin(w)) * L / (m - 1))
            x, y, w, h = CELLS["banana"]
            ph = r.random()
            for sg in (-1, 1):
                pos, uv, col, nr = [], [], [], []
                for j in range(m):
                    u = -d * math.sin(el[j]) + np.array([0, 1, 0]) * math.cos(el[j])
                    ac = unit(s * sg + u * 0.38)
                    for z in (0, 1):
                        pos.append(pts[j] + ac * z * L * 0.26)
                        uv.append((x + w * 0.5 + sg * z * (w * 0.5 - 0.001), y + h - 0.001 - (h - 0.002) * q[j]))
                        col.append((q[j], ph, 0.6 + 0.4 * q[j], LEAF))
                        nr.append(unit(u * 0.8 + [0, 0.5, 0] - s * sg * 0.25))
                g.add(pos, nr, uv, col, [t for j in range(m - 1) for t in ((j * 2, j * 2 + 2, j * 2 + 1), (j * 2 + 1, j * 2 + 2, j * 2 + 3))])
        out.append(g)
    return out, dict(h=H, r=H * 0.7, stem=0.2, trunk=stem)


# ---------------------------------------------------------------------------- small things

def bush(seed, H, R, cell, n=15, size=1.15):
    out = []
    for lod in (0, 1):
        r = np.random.default_rng(seed)
        g = Mesh()
        c = np.array([0, H * 0.34, 0])
        for o in ball(int(n * 1.7) if lod == 0 else max(5, int(n * 0.55))):
            o = unit(o + r.normal(0, 0.2, 3))
            if o[1] < -0.32:
                continue
            p = c + o * [R * 0.72, H * 0.52, R * 0.72] * r.uniform(0.86, 1.05)
            g.card(p, unit(o + r.normal(0, 0.25, 3)), size * r.uniform(0.85, 1.15) * (1 if lod == 0 else 1.45), cell, r.uniform(0, 6.28), r.random(), c - [0, 0.3, 0], 0.25, float(np.clip(0.50 + 0.5 * o[1] + 0.12, 0.3, 1)), 0.2)
        out.append(g)
    return out, dict(h=H, r=R)


def hedge(seed, L, H, W, cell, step=0.31, size=0.60):
    """A trimmed length of hedge, along x: sprays lying on the sides and the top of a block (city.gd stands a dark one inside)."""
    out = []
    for lod in (0, 1):
        r = np.random.default_rng(seed)
        g = Mesh()
        s = step if lod == 0 else step * 1.65
        z = size if lod == 0 else size * 1.6
        nx, ny, nz = max(2, round(L / s)), max(1, round(H / s)), max(1, round(W / s))
        at = [((i + 0.5) / nx - 0.5, (j + 0.5) / ny, sg * 0.5, (0, 0, sg)) for sg in (-1, 1) for i in range(nx) for j in range(ny)]
        at += [((i + 0.5) / nx - 0.5, 1.0, (k + 0.5) / nz - 0.5, (0, 1, 0)) for i in range(nx) for k in range(nz)]
        for x, y, w, o in at:
            o = np.array(o, float)
            p = np.array([x * L + r.uniform(-0.06, 0.06), y * H, w * W]) + o * r.uniform(-0.05, 0.035)
            if o[1] < 0.5:
                p[1] = min(p[1] + r.uniform(-0.05, 0.05), H - 0.1)
            g.card(p, unit(o + r.normal(0, 0.13, 3)), z * r.uniform(0.88, 1.12), cell, r.uniform(0, 6.28), r.random(), p - o * 1.6,
                   0.22, float(np.clip(0.42 + 0.58 * (y if o[1] < 0.5 else 1.0), 0.3, 1)), 0.08, round_=0.4)
        out.append(g)
    return out, dict(h=H, r=L / 2)


def fern(seed, R, n=9):
    out = []
    for lod in (0, 1):
        r = np.random.default_rng(seed)
        g = Mesh()
        for k in range(n if lod == 0 else 5):
            a = 2 * math.pi * k / (n if lod == 0 else 5) + r.uniform(-0.2, 0.2)
            m = 4 if lod == 0 else 2
            q = np.linspace(0, 1, m)
            L = R * r.uniform(0.85, 1.1)
            d = np.array([math.cos(a), 0, math.sin(a)])
            s = np.array([-math.sin(a), 0, math.cos(a)])
            p = [d * L * t + [0, L * (0.95 * t - 0.80 * t * t) + 0.02, 0] for t in q]
            g.strip(p, [s] * m, [L * 0.36] * m, "fern", r.random(), [unit(np.array([0, 1, 0]) + d * 0.3)] * (2 * m), [0.5 + 0.5 * t for t in q], edge=(0.0, 1.0001))
            # (its middle lies along the line)
            v = g.v[-1]
            v[:, :3] -= np.repeat(np.array([s] * m) * L * 0.18, 2, 0)
        out.append(g)
    return out, dict(h=R * 0.4, r=R)


def tuft(seed, cell, w, h, n=3, m=2, low=0.0):
    """Upright pictures through one another: reeds, flowers, corn."""
    out = []
    for lod in (0, 1):
        r = np.random.default_rng(seed)
        g = Mesh()
        k = n if lod == 0 else m
        for j in range(k):
            a = math.pi * j / k + r.uniform(-0.15, 0.15)
            f = np.array([math.cos(a), 0, math.sin(a)])
            o = f * r.uniform(-0.12, 0.12) * w
            g.sheet(o - [0, low, 0], f, w * r.uniform(0.92, 1.08), h * r.uniform(0.92, 1.05), cell, r.random(), 1.0)
        out.append(g)
    return out, dict(h=h, r=w / 2)


def sunflower(seed, h):
    out = []
    for lod in (0, 1):
        g = Mesh()
        g.sheet([0, 0, 0], [0.62, 0, 0.78], h * 0.5, h, "sunflower", 0.3, 1.0, n=[0.5, 0.6, 0.62])
        if lod == 0:
            x, y, w, q = CELLS["sunflower"]
            f = unit(np.array([0.78, 0, -0.62]))
            a = unit(np.cross([0, 1, 0], f))
            t = 0.62
            pos = [-a * h * 0.25, a * h * 0.25, a * h * 0.25 + [0, h * t, 0], -a * h * 0.25 + [0, h * t, 0]]
            uv = [(x, y + q - 0.001), (x + w, y + q - 0.001), (x + w, y + q * (1 - t)), (x, y + q * (1 - t))]
            g.add(pos, [0, 1, 0.2], uv, [(0, 0.6, 0.6, LEAF)] * 2 + [(0.6, 0.6, 1, LEAF)] * 2, [(0, 1, 2), (0, 2, 3)])
        out.append(g)
    return out, dict(h=h, r=h * 0.25)


def cabbage(seed, s):
    out = []
    for lod in (0, 1):
        r = np.random.default_rng(seed)
        g = Mesh()
        g.card(np.array([0, s * 0.42, 0]), [0, 1, 0], s, "cabbage", r.uniform(0, 6), 0.1, np.array([0, -0.2, 0]), 0.2, 1.0, 0.36)
        if lod == 0:
            g.card(np.array([0, s * 0.50, 0]), [0.1, 1, 0.1], s * 0.6, "cabbage", r.uniform(0, 6), 0.5, np.array([0, -0.2, 0]), 0.2, 1.0, 0.2)
        out.append(g)
    return out, dict(h=s * 0.6, r=s * 0.5)


def dead(seed, H, r0):
    out = []
    for lod in (0, 1):
        r = np.random.default_rng(seed)
        g = Mesh()
        top = np.array([0.3, H * 0.86, -0.2])
        p = bend([[0, -0.3, 0], [0.12, H * 0.3, 0.05], [0.05, H * 0.6, -0.1], top], 9 if lod == 0 else 4)
        g.tube(p, [r0, r0 * 0.75, r0 * 0.5, r0 * 0.14], 8 if lod == 0 else 4, BARK, 0.95, flare=0.6 if lod == 0 else 0)
        for k in range(7):
            t = 0.35 + 0.6 * k / 7
            foot = np.array([np.interp(t, np.linspace(0, 1, len(p)), p[:, c]) for c in range(3)])
            a = k * 2.4 + r.uniform(-0.3, 0.3)
            L = H * 0.34 * (1.2 - t) * r.uniform(0.8, 1.2)
            d = np.array([math.cos(a), 0.75, math.sin(a)])
            e = foot + d * L
            g.tube(bend([foot, foot + d * L * 0.5 + [0, 0.1, 0], e], 5 if lod == 0 else 2), [r0 * 0.36, r0 * 0.2, 0.012], 5 if lod == 0 else 3, BARK, 0.95)
            if lod == 0 or k % 2 == 0:
                g.sheet(e - [0, 0.25, 0], [math.sin(a), 0, -math.cos(a)], L * 1.4, L * 0.9, "dead", r.random(), n=unit(d))
        out.append(g)
    return out, dict(h=H, r=H * 0.4, stem=r0, trunk=H * 0.3)


def rock(seed, s, flat, crease=11, parts=1):
    out = []
    for lod in (0, 1):
        g = Mesh()
        r = np.random.default_rng(seed)
        for k in range(parts):
            c = np.zeros(3) if k == 0 else np.array([r.uniform(-1.6, 1.6) * s, -0.02, r.uniform(-1.6, 1.6) * s])
            q = s * (1 if k == 0 else r.uniform(0.35, 0.7))
            lump(g, c + [0, q * flat * 0.42, 0], np.array([q * r.uniform(0.85, 1.25), q, q * r.uniform(0.85, 1.25)]), STONE, 1.0, 2 if lod == 0 and s > 0.5 else 1, seed * 31 + k, 0.35, flat, crease)
        out.append(g)
    return out, dict(h=s * flat * 1.4, r=s * 1.1, stone=1)


def drywall(seed, L, H, W):
    """A length of field wall, along x: stones laid on one another without any mortar, and a row of them on edge on top."""
    out = []
    for lod in (0, 1):
        g = Mesh()
        r = np.random.default_rng(seed)
        if lod == 1:
            w = W * 0.5
            p = np.array([[x * L / 2, y * (H + 0.09), z * w * (1.0 - 0.22 * y)] for x in (-1, 1) for y in (-0.15, 1) for z in (-1, 1)])
            for n, q in (((0, 0.15, 1), (1, 5, 7, 3)), ((0, 0.15, -1), (0, 2, 6, 4)), ((0, 1, 0), (2, 3, 7, 6)), ((1, 0, 0), (4, 6, 7, 5)), ((-1, 0, 0), (0, 1, 3, 2))):
                t = p[list(q)]
                m = np.cross(t[1] - t[0], t[2] - t[0]) @ np.array(n, float)
                g.add(t, unit(np.array(n, float)), np.zeros((4, 2)), (0, 0, 0.78, STONE), [(0, 2, 1), (0, 3, 2)] if m > 0 else [(0, 1, 2), (0, 2, 3)])
        else:
            rows = 5
            for sg in (-1, 1):
                for j in range(rows):
                    y0, y1 = (j - 0.4) / rows * H, (j + 0.6) / rows * H
                    cuts = [0.0]
                    while cuts[-1] < 1:
                        cuts.append(cuts[-1] + r.uniform(0.10, 0.21))
                    cuts = np.array(cuts) / cuts[-1] * L - L / 2
                    for x0, x1 in zip(cuts[:-1], cuts[1:]):
                        z = sg * W * 0.5 * (1.0 - 0.22 * (y0 + y1) / 2 / H)
                        b = r.uniform(0.018, 0.045)
                        e = r.uniform(0.02, 0.05)
                        rim = np.array([[x0, y0, z - sg * 0.03], [x1, y0, z - sg * 0.03], [x1, y1, z - sg * 0.03], [x0, y1, z - sg * 0.03]])
                        top = np.array([[x0 + e, y0 + b, z], [x1 - e, y0 + b, z], [x1 - e, y1 - b, z], [x0 + e, y1 - b, z]]) + np.column_stack([r.uniform(-0.012, 0.012, (4, 2)), sg * r.uniform(0.0, 0.035, 4)])
                        shade = r.uniform(0.66, 1.0)
                        for q in [top] + [np.array([rim[k], rim[(k + 1) % 4], top[(k + 1) % 4], top[k]]) for k in range(4)]:
                            n = np.cross(q[1] - q[0], q[2] - q[0])
                            flip = n[2] * sg < 0
                            n = unit(n * (-1 if flip else 1))
                            g.add(q, unit(n * 0.8 + np.array([0, 0, sg * 0.3])), np.zeros((4, 2)), (0, 0, shade * (1.0 if q is top else 0.72), STONE), [(0, 1, 2), (0, 2, 3)] if flip else [(0, 2, 1), (0, 3, 2)])
            x = -L / 2 + 0.09
            k = 0
            while x < L / 2 - 0.05:
                t = r.uniform(0.07, 0.12)
                lump(g, np.array([x, H * 0.97 + r.uniform(0.0, 0.05), 0]), np.array([t, r.uniform(0.14, 0.19), W * r.uniform(0.40, 0.50)]), STONE, r.uniform(0.75, 1.0), 0, seed * 7 + k, 0.35, 1.0, 5)
                x += t * 1.75
                k += 1
        out.append(g)
    return out, dict(h=H + 0.2, r=L / 2)


def log(seed, L, r0):
    out = []
    for lod in (0, 1):
        g = Mesh()
        g.tube(bend([[-L / 2, r0 * 0.8, 0.05], [0, r0 * 0.75, -0.06], [L / 2, r0 * 0.7, 0.04]], 5 if lod == 0 else 2), [r0, r0 * 0.94, r0 * 0.84], 11 if lod == 0 else 6, BARK, 0.85, end=True)
        if lod == 0:
            g.tube(bend([[L * 0.1, r0 * 1.2, 0], [L * 0.13, r0 * 2.6, 0.1]], 3), [r0 * 0.3, r0 * 0.22], 6, BARK, 0.9, end=True)
        out.append(g)
    return out, dict(h=r0 * 2, r=L / 2)


def stump(seed, r0, h):
    out = []
    for lod in (0, 1):
        g = Mesh()
        g.tube([[0, -0.3, 0], [0, h * 0.5, 0], [0.01, h, 0]], [r0 * 1.12, r0, r0 * 0.95], 12 if lod == 0 else 6, BARK, 0.85, end=True, flare=0.5)
        out.append(g)
    return out, dict(h=h, r=r0)


# name: what makes it. Those with a trunk ("stem") get pictures for far away.
KINDS = {
    "oak_a": lambda: broad(11, 10.6, 4.6, 2.7, 0.36, "oak", 7, 2.2, low=0.5),
    "oak_b": lambda: broad(12, 8.6, 4.3, 2.0, 0.32, "oak", 6, 2.1, lean=0.06, low=0.6),
    "lime_a": lambda: broad(21, 12.2, 3.7, 3.0, 0.30, "oak2", 7, 2.0, squash=1.12, low=0.8),
    "lime_b": lambda: broad(22, 7.6, 2.7, 2.2, 0.20, "oak2", 6, 1.7, squash=1.0, low=0.5),
    "birch_a": lambda: broad(31, 12.4, 2.7, 3.4, 0.17, "birch", 6, 1.75, squash=1.45, kind=BIRCH, low=1.0, flare=0.2, near=1.15),
    "birch_b": lambda: broad(32, 10.2, 2.7, 2.6, 0.13, "birch", 6, 1.7, squash=1.35, kind=BIRCH, low=0.8, flare=0.2, stems=2, near=1.15),
    "maple_a": lambda: broad(41, 9.2, 3.8, 2.4, 0.28, "maple", 6, 2.0, squash=0.95, low=0.6),
    "fir_a": lambda: fir(51, 14.0, 2.9, 0.24, "fir"),
    "fir_b": lambda: fir(52, 9.0, 2.3, 0.17, "fir", 0.5, 0.48),
    "spruce_a": lambda: fir(53, 17.0, 3.0, 0.28, "fir2", 1.6, 0.6, (0.2, 0.85)),
    "pine_a": lambda: pine(61, 15.0, 3.3, 0.27, 8.0),
    "pine_b": lambda: pine(62, 9.4, 3.5, 0.25, 4.0, 0.16, 3),
    "snowfir_a": lambda: fir(71, 13.0, 2.8, 0.24, "firsnow", 0.9, 0.56, (0.22, 0.86)),
    "snowfir_b": lambda: fir(72, 8.4, 2.2, 0.17, "firsnow", 0.4, 0.52, (0.22, 0.86)),
    "snowfir_c": lambda: fir(73, 4.4, 1.5, 0.10, "firsnow", 0.15, 0.42, (0.2, 0.8), 6),
    "palm_a": lambda: palm(81, 8.2, 1.8),
    "palm_b": lambda: palm(82, 6.4, 2.8, 16, 3.3, cell="frond2"),
    "palm_c": lambda: palm(83, 10.4, 0.9, 18, 3.6),
    "datepalm": lambda: palm(84, 3.6, 0.15, 24, 3.4, 0.34, "frond2", False, True),
    "jungle_a": lambda: broad(91, 16.0, 5.6, 8.0, 0.42, "jungle", 7, 2.9, squash=0.60, low=0.3, flare=1.0),
    "jungle_b": lambda: broad(92, 10.0, 4.2, 4.0, 0.30, "jungle", 6, 2.5, squash=0.7, low=0.5, flare=0.8),
    "apple_a": lambda: broad(95, 5.2, 2.5, 1.5, 0.17, "apple", 6, 1.45, squash=0.85, low=0.3, flare=0.3),
    "dead_a": lambda: dead(97, 7.5, 0.24),
    "banana_a": lambda: banana(101, 3.9),
    "bush_a": lambda: bush(111, 1.6, 1.15, "bush"),
    "bush_b": lambda: bush(112, 2.3, 1.6, "oak2", 17, 1.35),
    "bloom_a": lambda: bush(113, 1.5, 1.1, "bloom"),
    "berry_a": lambda: bush(114, 1.5, 1.05, "berry"),
    "jungle_c": lambda: bush(115, 1.7, 1.4, "jungle", 11, 1.5),
    "fern_a": lambda: fern(121, 1.05),
    "hedge_a": lambda: hedge(116, 1.76, 0.94, 0.66, "bush"),
    "hedge_b": lambda: hedge(117, 1.76, 0.94, 0.66, "bush"),
    "reed_a": lambda: tuft(131, "reed", 0.85, 2.1, 4, 2, 0.15),
    "daisy_a": lambda: tuft(132, "daisy", 0.75, 0.72, 3, 2, 0.03),
    "poppy_a": lambda: tuft(133, "poppy", 0.75, 0.74, 3, 2, 0.03),
    "straw_a": lambda: tuft(134, "straw", 1.1, 0.95, 4, 2, 0.04),
    "corn_a": lambda: tuft(135, "corn", 1.25, 2.45, 2, 1, 0.05),
    "wheat_a": lambda: tuft(136, "wheat", 0.85, 1.05, 3, 2, 0.04),
    "sunflower_a": lambda: sunflower(137, 2.1),
    "cabbage_a": lambda: cabbage(138, 0.62),
    "rock_a": lambda: rock(141, 1.25, 0.78),
    "rock_b": lambda: rock(142, 1.7, 0.52, 13),
    "rock_c": lambda: rock(143, 1.1, 1.35, 12),
    "rock_d": lambda: rock(144, 0.34, 0.7, 8, 5),
    "wall_a": lambda: drywall(171, 2.0, 0.86, 0.52),
    "cypress_a": lambda: cypress(161, 10.5, 1.05, 0.17),
    "stonepine_a": lambda: stonepine(162, 11.5, 4.9, 0.30, 7.4),
    "ball_a": lambda: topiary(163, 1.95, 0.56, "ball"),
    "cone_a": lambda: topiary(164, 2.5, 0.72, "cone"),
    "tier_a": lambda: topiary(165, 2.9, 0.62, "tiers"),
    "log_a": lambda: log(151, 4.6, 0.27),
    "stump_a": lambda: stump(152, 0.30, 0.55),
}


# ---------------------------------------------------------------------------- pictures of them

_so, _c = os.path.join(RAW, "plants.so"), os.path.join(HERE, "plants.c")
if not os.path.exists(_so) or os.path.getmtime(_so) < os.path.getmtime(_c):
    subprocess.check_call(["gcc", "-O3", "-march=native", "-ffast-math", "-shared", "-fPIC", "-o", _so, _c, "-lm"])
_lib = ctypes.CDLL(_so)
_F = np.ctypeslib.ndpointer(np.float32, flags="C")
_I = np.ctypeslib.ndpointer(np.int32, flags="C")
_B = np.ctypeslib.ndpointer(np.uint8, flags="C")
_lib.shoot.argtypes = [_F, _I, ctypes.c_int, _B, ctypes.c_int, _B, ctypes.c_int, _B, ctypes.c_int, _F, ctypes.c_int, _F, _F]
_sheets = {}


def pictures():
    if not _sheets:
        n = json.load(open(os.path.join(RAW, "leaves.json")))["size"]
        with open(os.path.join(RAW, "leaves.raw"), "rb") as f:
            f.seek(n * n * 4)                         # (the second one: half as big)
            _sheets["leaf"] = np.frombuffer(f.read(n * n), np.uint8).reshape(n // 2, n // 2, 4).copy()
        for k in ("bark", "rock"):
            _sheets[k] = np.ascontiguousarray(np.asarray(Image.open(os.path.join(TEX, k + "_albedo.jpg")).convert("RGB").resize((512, 512), Image.BOX)))
    return _sheets["leaf"], _sheets["bark"], _sheets["rock"]


def shot(v, i, yaw, pitch, mid, half, n, over=4):
    """The mesh from outside, at `pitch` radians above level: n x n x 8 (colour, cover, which way, how open)."""
    leaf, bark, rock_ = pictures()
    b = np.array([math.sin(yaw) * math.cos(pitch), math.sin(pitch), math.cos(yaw) * math.cos(pitch)])
    r = np.array([math.cos(yaw), 0, -math.sin(yaw)])
    u = np.cross(b, r)
    cam = np.concatenate([r, u, b, [0, mid, 0], [half]]).astype(np.float32)
    W = n * over
    out = np.zeros((W, W, 8), np.float32)
    z = np.full((W, W), -1e9, np.float32)
    _lib.shoot(v, i, len(i), leaf, leaf.shape[0], bark, bark.shape[0], rock_, rock_.shape[0], cam, W, out, z)
    a = out[..., 3:4]
    lin = np.concatenate([out[..., :3] ** 2.2, out[..., 4:]], -1) * a
    f = lambda q: q.reshape(n, over, n, over, -1).mean((1, 3))
    a, lin = f(a), f(lin)
    lin = lin / np.maximum(a, 1e-4)
    return np.concatenate([np.clip(lin[..., :3], 0, 1) ** (1 / 2.2), a, lin[..., 3:]], -1)


VIEWS = [(0.06, 4), (0.66, 4), (1.18, 2)]             # how high above level, and from how many sides
SIDES = 10


def grow(name):
    """One kind: its two meshes, what's known about it, its pictures from all sides."""
    lods, note = KINDS[name]()
    its = {k: round(float(q), 3) for k, q in note.items()}
    made = [g.done() for g in lods]
    views = []
    if "stem" in its and its["h"] > 3.95 and not os.environ.get("PLANT_ONLY"):
        v, i = made[0]
        lo, hi = max(v[:, 1].min(), -0.1), v[:, 1].max()
        mid, half = (lo + hi) / 2, max((hi - lo) / 2, np.abs(v[:, [0, 2]]).max()) * 1.03
        its["far"] = [0, round(float(mid), 3), round(float(half), 3)]
        for pitch, sides in VIEWS:
            for s in range(sides):
                p = shot(v, i, s * math.pi / 2, pitch, mid, half, VIEW)
                p[:2] = p[-2:] = 0
                p[:, :2] = p[:, -2:] = 0
                views.append(p)
    pic = []
    if os.environ.get("PLANT_PREVIEW"):
        n = int(os.environ.get("PLANT_SIZE", "250"))
        for v, i in made:
            hi, side = v[:, 1].max(), np.abs(v[:, [0, 2]]).max()
            pic.append(shot(v, i, 0.5, 0.14, hi / 2, max(hi / 2, side) * 1.04, n))
    return name, made, its, views, pic


def main():
    only = os.environ.get("PLANT_ONLY", "").split(",") if os.environ.get("PLANT_ONLY") else None
    info, blob, at, made, pics = {}, [], 0, {}, {}
    far = np.zeros((2048, 2048, 8), np.float32)
    rows = 0
    pictures()
    with ProcessPoolExecutor(4) as ex:
        for name, m, its, views, pic in ex.map(grow, [k for k in KINDS if not only or k in only]):
            its["lods"] = []
            for v, i in m:
                its["lods"].append([at, len(v), at + v.size * 4, len(i) * 3])
                blob += [v.tobytes(), i.tobytes()]
                at += v.size * 4 + i.size * 4
            if views:
                its["far"][0] = rows
                for n, p in enumerate(views):
                    c = rows * SIDES + n
                    x, y = (c % 16) * VIEW, (c // 16) * VIEW
                    far[y:y + VIEW, x:x + VIEW] = p
                rows += 1
            made[name], info[name], pics[name] = m, its, pic
    if not only:
        save_far(far, rows * SIDES)
        with open(os.path.join(RAW, "plants.bin"), "wb") as f:
            for b in blob:
                f.write(b)
        json.dump(info, open(os.path.join(RAW, "plants.json"), "w"))
    out = os.environ.get("PLANT_PREVIEW")
    if out:
        n, per = int(os.environ.get("PLANT_SIZE", "250")), int(os.environ.get("PLANT_COLS", "8"))
        names = [(k, l) for k in made for l in (0, 1)]
        im = Image.new("RGB", (per * n, int(math.ceil(len(names) / per)) * (n + 14)), (190, 214, 236))
        dr = ImageDraw.Draw(im)
        sun = unit([-0.45, 0.72, 0.5])
        for q, (k, l) in enumerate(names):
            v, i = made[k][l]
            p = pics[k][l]
            g = np.maximum((p[..., 4:7] * (sun @ np.array([[math.cos(.5), 0, -math.sin(.5)], [0, 1, 0], [math.sin(.5), 0, math.cos(.5)]]).T)).sum(-1), 0)
            c = np.clip(p[..., :3] ** 2.2 * (1.9 * g + 0.55 * p[..., 7])[..., None] * (0.35 + 0.65 * p[..., 7:8]), 0, 1) ** (1 / 2.2)
            x, y = (q % per) * n, (q // per) * (n + 14)
            bg = np.asarray(im.crop((x, y, x + n, y + n)), np.float32) / 255
            im.paste(Image.fromarray(((c * p[..., 3:4] + bg * (1 - p[..., 3:4])) * 255).astype(np.uint8)), (x, y))
            dr.text((x + 4, y + n), "%s %d: %d" % (k, l, len(i)), fill=(20, 20, 20))
        im.save(out)
    print("PLANTS %d kinds, %d trees, %d triangles near, %d far, %.1f MB" % (len(info), rows, sum(len(m[0][1]) for m in made.values()), sum(len(m[1][1]) for m in made.values()), at / 1e6))


def save_far(far, cells):
    """Colour and cover, then which way and how open; every smaller copy as dense as the big one."""
    a = far[..., 3].copy()
    lin = far[..., :3] ** 2.2
    rest = far[..., 4:8].copy()
    n = far.shape[0]
    # (no dark rims: the empty dots take the colour of what's next to them)
    w = (a > 0.3).astype(np.float32)
    for r in (1, 2, 4, 8, 16):
        k = lambda q: _box(q, r)
        den = k(w)
        new = (w < 0.5) & (den > 1e-4)
        for arr in (lin, rest):
            for c in range(arr.shape[2]):
                f = k(arr[..., c] * w) / np.maximum(den, 1e-5)
                arr[..., c] = np.where(new, f, arr[..., c])
        w = np.maximum(w, new.astype(np.float32))
    kept = {}
    fa, fb = open(os.path.join(RAW, "far.raw"), "wb"), open(os.path.join(RAW, "farway.raw"), "wb")
    lv = 0
    q8 = lambda q: (np.clip(q, 0, 1) * 255 + 0.5).astype(np.uint8)
    while True:
        out = a.copy()
        for c in range(cells):
            s = VIEW >> lv
            if s < 2:
                break
            x, y = (c % 16) * s, (c // 16) * s
            p = out[y:y + s, x:x + s]
            if lv == 0:
                kept[c] = float((p > 0.5).mean())
                continue
            lo, hi = 0.02, 1.0
            for _ in range(10):
                m = (lo + hi) / 2
                if (p > m).mean() > kept[c]:
                    lo = m
                else:
                    hi = m
            p *= 0.5 / max(hi, 0.02)
        fa.write(q8(np.concatenate([np.clip(lin, 0, 1) ** (1 / 2.2), out[..., None]], -1)).tobytes())
        fb.write(q8(np.stack([rest[..., 0] * 0.5 + 0.5, rest[..., 1] * 0.5 + 0.5, rest[..., 3], np.ones(a.shape)], -1)).tobytes())
        if lv == 0 and os.environ.get("PLANT_PREVIEW"):
            Image.fromarray(q8(np.concatenate([np.clip(lin, 0, 1) ** (1 / 2.2) * out[..., None] + 0.8 * (1 - out[..., None])], -1))).save(os.environ["PLANT_PREVIEW"].replace(".png", "_far.png"))
        if n == 1:
            break
        f = lambda q: q.reshape((n // 2, 2, n // 2, 2) + q.shape[2:]).mean((1, 3))
        wt = a[..., None] + 0.02
        lin, rest = f(lin * wt) / f(wt), f(rest * wt) / f(wt)
        a = f(a)
        n //= 2
        lv += 1


def _box(a, r):
    p = np.pad(a, ((r + 1, r), (r + 1, r)), mode="constant").astype(np.float64)
    c = p.cumsum(0).cumsum(1)
    n = 2 * r + 1
    return ((c[n:, n:] - c[:-n, n:] - c[n:, :-n] + c[:-n, :-n]) / (n * n)).astype(np.float32)


if __name__ == "__main__":
    main()
