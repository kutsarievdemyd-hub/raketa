"""The railways to the islands: rails, sleepers and what carries them. Every line has a way of its own of getting
over the water: white bows to the palms, masonry arches to the snow, a slim concrete viaduct to the volcano, and
timber trestles with a couple of old trusses to the Cove. (The trains go by scripts/rail_lines.gd; both come out of
make_isles.py's "rails".) A line's made in pieces of some 130 metres, rl_<line>_<n>; scripts/rails.gd puts them up.

    cd pivot-game/tools; python3 make_isles.py rails; ONLY=rl_palm_0 blender -b --python make_rails.py

In a piece, x is east, y north, z up; everything's in the world's metres, from its middle.
"""
import bisect
import json
import math
import os
import sys

import bpy
import numpy as np
from mathutils import Matrix, Vector

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from arch_kit import *  # noqa: E402,F401,F403

HERE = os.path.dirname(os.path.abspath(__file__))
SEA, FLOOR = -1.2, -9.0
TOP = 0.32                 # the rails' top, over the line
DATA = json.load(open(os.path.join(HERE, "isle_raw", "rails.json")))

WHITE = T("plaster", 3.0, "#F4F3EE", grime=0.35)
WHITEB = T("concrete", 3.0, "#E9E8E2", grime=0.5)
AQUA = F("#2FB7B0", 0.35, 0.3)
STONE = T("stone", 1.8, "#B4AC9E")
VOUS = T("stone", 1.4, "#D3CABA")
CAPS = T("snow", 3.0, "#F6FAFF", rough=0.9)
CONC = T("concrete", 3.0, "#B9B7B2")
CONCD = T("concrete", 3.0, "#8E8C88")
BALLAST = T("gravel", 1.6, "#A79F96")
BALLASTD = T("basalt", 1.6, "#6E6864")
WOOD = T("wood", 1.4, "#7A5A3E")
WOODD = T("wood", 1.4, "#5B4330")
PLANK = T("planks", 2.4, "#9A7650")
TIE = T("wood", 1.4, "#54402F")
TIEC = T("concrete", 2.0, "#A8A5A0")
STEEL = F("#B9BEC4", 0.22, 0.9)
RUSTY = F("#6A4A38", 0.85, 0.2)
RED = F("#93342B", 0.55, 0.2)
NAVYB = F("#1F3558", 0.5)
REDD = F("#74271F", 0.6, 0.2)
EARTH = T("dirt", 3.0, "#8C7A5C")
GLOWR = L("#FF4326", 3.0, "#C7402B")
GLOWA = L("#8FF3EA", 2.0, "#DFF5F2")
LAMP = L("#FFE2AE", 3.0, "#F4E8CE")


# ------------------------------------------------------------------ the land

class Land:
    def __init__(s, k):
        d = os.path.join(HERE, "isle_raw", k)
        s.j = json.load(open(d + ".json"))
        s.x0, s.z0, s.nx, s.nz = (s.j[q] for q in ("x0", "z0", "nx", "nz"))
        s.h = np.fromfile(d + "_h.bin", np.float32).reshape(s.nz, s.nx)

    def at(s, x, z):
        u, v = (x - s.x0) / 2.0, (z - s.z0) / 2.0
        if not (0 <= u < s.nx - 1 and 0 <= v < s.nz - 1):
            return FLOOR
        i, k = int(u), int(v)
        a, b = u - i, v - k
        return float(s.h[k, i] * (1 - a) * (1 - b) + s.h[k, i + 1] * a * (1 - b) + s.h[k + 1, i] * (1 - a) * b + s.h[k + 1, i + 1] * a * b)


LANDS = [Land(k) for k in ("home", "snow", "volcano", "cove", "palm")]
ROADS = [(r["wide"], np.array(r["line"])) for l in LANDS for r in l.j["roads"] if r["sort"] != "piste"]


def ground(x, z):
    if 290 < x < 342 and 38 < z < 184:
        return 0.0                 # (the city's quay)
    return max(l.at(x, z) for l in LANDS)


def on_road(x, z, more=1.6):
    return any(np.hypot(q[:, 0] - x, q[:, 2] - z).min() < w + more for w, q in ROADS)


# ------------------------------------------------------------------ the line

class Line:
    def __init__(s, name):
        q = np.array(DATA[name], float)
        s.name, s.x, s.y, s.z, s.lean = name, q[:, 0], q[:, 1], q[:, 2], q[:, 3]
        s.s = np.concatenate([[0], np.cumsum(np.hypot(np.diff(s.x), np.diff(s.z)))])
        s.len = float(s.s[-1])

    def at(s, t):
        """x, height, z, lean at `t` metres."""
        return tuple(float(np.interp(t, s.s, v)) for v in (s.x, s.y, s.z, s.lean))

    def land(s, t):
        x, _, z, _ = s.at(t)
        return ground(x, z)


class Run:
    """A piece of a line, and what's built along it. Across the track: u to the right, v up from the line."""
    def __init__(s, line, name, a, b):
        s.l, s.a, s.b = line, a, b
        s.arch = Arch(name)
        x, _, z, _ = line.at((a + b) / 2)
        s.ox, s.oz = round(x), round(z)
        s.arch.info["at"] = [s.ox, s.oz]
        s.arch.spot("at", s.ox, -s.oz)     # (where it stands on the map: rails.gd)
        s.objs, s.cols = [], []
        s.cut = s.breaks(a, b)

    def frame(s, t):
        l = s.l
        t0, t1 = max(0.0, t - 0.8), min(l.len, t + 0.8)
        p, q, m = l.at(t0), l.at(t1), l.at(t)
        T_ = Vector((q[0] - p[0], p[2] - q[2], q[1] - p[1])).normalized()
        R = T_.cross(Vector((0, 0, 1))).normalized()
        U = R.cross(T_)
        c, w = math.cos(m[3]), math.sin(m[3])
        R, U = R * c - U * w, U * c + R * w
        return Vector((m[0] - s.ox, s.oz - m[2], m[1])), R, U, T_

    def breaks(s, a, b, far=16.0, off=0.012):
        """Where the strips along the line have their joints: seldom where it's straight, often where it bends."""
        out, t = [a], a
        while t < b - 1e-3:
            for d in (far, 12.0, 8.0, 6.0, 4.0, 3.0, 2.0):
                e = min(t + d, b)
                if b - e < 1.0:
                    e = b
                p, q = np.array(s.l.at(t)), np.array(s.l.at(e))
                bad = 0.0
                for k in (0.25, 0.5, 0.75):
                    m = np.array(s.l.at(t + (e - t) * k)) - (p + (q - p) * k)
                    bad = max(bad, abs(m[0]), abs(m[1]), abs(m[2]), abs(m[3]) * 2.0)
                if bad < off or d == 2.0:
                    break
            out.append(e)
            t = e
        return out

    def pt(s, t, u, v):
        P, R, U, _ = s.frame(t)
        return P + R * u + U * v

    def strip(s, prof, m, a=None, b=None, shut=True, caps=False, cut=None):
        """The outline `prof` [(u, v)…] (clockwise, seen the way the line goes; or a function of the metre that gives
        one) drawn along the line."""
        a, b = s.a if a is None else a, s.b if b is None else b
        ts = cut or [a] + [t for t in s.cut if a + 0.3 < t < b - 0.3] + [b]
        f = prof if callable(prof) else (lambda t: prof)
        n = len(f(ts[0]))
        vs, fs = [], []
        for t in ts:
            P, R, U, _ = s.frame(t)
            vs += [P + R * u + U * v for u, v in f(t)]
        for i in range(len(ts) - 1):
            for j in range(n if shut else n - 1):
                k = (j + 1) % n
                fs.append((i * n + j, i * n + k, (i + 1) * n + k, (i + 1) * n + j))
        if caps:
            fs += [tuple(range(n))[::-1], tuple((len(ts) - 1) * n + j for j in range(n))]
        s.objs.append(raw(vs, fs, m, "Strip", out=False))

    def bar(s, p, q, w, h, m, up=Vector((0, 0, 1)), cap=True):
        """A beam from p to q, w wide and h high."""
        p, q = Vector(p), Vector(q)
        d = (q - p).normalized()
        r = d.cross(up)
        r = r.normalized() if r.length > 1e-3 else Vector((1, 0, 0))
        v = r.cross(d)
        o = [r * (a * w / 2) + v * (b * h / 2) for a, b in ((-1, 1), (1, 1), (1, -1), (-1, -1))]
        vs = [p + k for k in o] + [q + k for k in o]
        fs = [(0, 1, 5, 4), (1, 2, 6, 5), (2, 3, 7, 6), (3, 0, 4, 7)] + ([(3, 2, 1, 0), (4, 5, 6, 7)] if cap else [])
        s.objs.append(raw(vs, fs, m, "Bar", out=False))

    def block(s, t, u0, u1, v0, v1, long, m, bottom=False):
        """A box across the line."""
        P, R, U, T_ = s.frame(t)
        vs = [P + R * u + U * v + T_ * w for w in (-long / 2, long / 2) for u, v in ((u0, v1), (u1, v1), (u1, v0), (u0, v0))]
        fs = [(0, 1, 5, 4), (1, 2, 6, 5), (3, 0, 4, 7), (3, 2, 1, 0), (4, 5, 6, 7)] + ([(2, 3, 7, 6)] if bottom else [])
        s.objs.append(raw(vs, fs, m, "Block", out=False))

    def solid(s, u0, u1, v0, v1, a=None, b=None, down=None, far=12.0):
        """What you can stand on or bump into along the line; `down`: to that height, whatever the line does."""
        a, b = s.a if a is None else a, s.b if b is None else b
        ts = [t for t in s.breaks(a, b, far, 0.07)]
        for t, e in zip(ts, ts[1:]):
            P0, P1 = s.pt(t, (u0 + u1) / 2, (v0 + v1) / 2), s.pt(e, (u0 + u1) / 2, (v0 + v1) / 2)
            _, R, U, _ = s.frame((t + e) / 2)
            d = (P1 - P0).normalized()
            R = (R - d * R.dot(d)).normalized()
            U = R.cross(d)
            c, high = (P0 + P1) / 2, v1 - v0
            if down is not None:
                top = c + U * (high / 2)
                high = max(top.z - down, 0.3)
                c = top - U * (high / 2)
            q = Matrix((R, d, U)).transposed().to_euler()
            s.cols.append((c.x, c.y, c.z, u1 - u0, (P1 - P0).length + 0.08, high, (q.x, q.y, q.z)))

    def post(s, p, w, d, z0, z1, yaw=0.0):
        s.cols.append((p[0], p[1], (z0 + z1) / 2, w, d, z1 - z0, (0.0, 0.0, yaw)))

    # ---- what every line has

    def rails(s, tie="wood", gap=0.65, long=1.25):
        for k in (-1, 1):
            q = [(-0.035, TOP), (0.035, TOP)]
            s.strip([(k * 0.7175 + u, v) for u, v in q], STEEL, shut=False)
            side = [(0.035, TOP), (0.035, 0.275), (0.011, 0.255), (0.011, 0.195), (0.07, 0.172)]
            s.strip([(k * 0.7175 + u, v) for u, v in side], RUSTY, shut=False)
            s.strip([(k * 0.7175 - u, v) for u, v in side[::-1]], RUSTY, shut=False)
        n = int(round((s.b - s.a) / gap))
        for i in range(n):
            t = s.a + (i + 0.5) * (s.b - s.a) / n
            if tie == "wood":
                s.block(t, -long, long, 0.02, 0.172, 0.24, TIE)
            elif tie == "stone":
                s.block(t, -long, long, 0.04, 0.172, 0.26, TIEC)
            else:
                for k in (-1, 1):
                    s.block(t, k * 0.7175 - 0.24, k * 0.7175 + 0.24, 0.1, 0.172, 0.3, TIEC)

    def bed(s, m, a=None, b=None, wide=2.15, deep=0.3):
        s.strip([(-wide, -deep), (-1.5, 0.115), (1.5, 0.115), (wide, -deep)], m, a, b, shut=False)

    def railing(s, u, v, high, m, a=None, b=None, gap=2.4, thick=0.06, rails=(1.0, 0.55)):
        a, b = s.a if a is None else a, s.b if b is None else b
        for k in rails:
            w = v + high * k
            s.strip([(u - thick / 2, w), (u + thick / 2, w), (u + thick / 2, w - thick), (u - thick / 2, w - thick)], m, a, b)
        n = max(1, int(round((b - a) / gap)))
        for i in range(n):
            t = a + (i + 0.5) * (b - a) / n
            s.bar(s.pt(t, u, v), s.pt(t, u, v + high - thick), thick, thick, m, up=s.frame(t)[3], cap=False)

    def save(s):
        s.arch.part("Line", s.objs, s.cols, "stone", fixed=True)
        s.arch.save()


def round_post(run, c, rx, ry, z0, z1, m, yaw=0.0, flare=None, n=10):
    """An upright: oval, `flare`: [(how far down from the top, rx, ry)…] for its head."""
    rows = [(z1 - d, a, b) for d, a, b in (flare or [])] or [(z1, rx, ry)]
    rows += [(rows[-1][0] - 0.01, rx, ry)] if flare else []
    rows.append((z0, rx, ry))
    vs, fs = [], []
    cy, sy = math.cos(yaw), math.sin(yaw)
    for z, a, b in rows:
        for i in range(n):
            w = 2 * math.pi * i / n
            x, y = a * math.cos(w), b * math.sin(w)
            vs.append((c[0] + x * cy - y * sy, c[1] + x * sy + y * cy, z))
    for r in range(len(rows) - 1):
        for i in range(n):
            j = (i + 1) % n
            fs.append(((r + 1) * n + i, (r + 1) * n + j, r * n + j, r * n + i))
    run.objs.append(raw(vs, fs, m, "Post", smooth=True, angle=40, out=False))


def yaw_at(run, t):
    d = run.frame(t)[3]
    return math.atan2(-d.x, d.y)          # (across the line is x, along it y)


def foot(run, t, u=0.0):
    """How deep an upright has to go there."""
    p = run.pt(t, u, 0.0)
    return max(ground(p.x + run.ox, run.oz - p.y) - 1.2, FLOOR + 0.1)


def pieces(line, start, pitch, bays):
    """The metres where the line's pieces begin: the first one holds the station at Pivot Central, the others so
    many bays each."""
    n = int(round((line.len - start) / pitch))
    step = (line.len - start) / n
    cuts = [0.0] + [start + step * k for k in range(bays, n - bays // 2, bays)] + [line.len]
    return cuts, step


# ------------------------------------------------------------------ to the palms: white bows

def palm(run, k):
    l = run.l
    run.rails("stone")
    run.bed(BALLAST)
    # on the ground at both ends; in between a white deck with a kerb and turquoise railings
    a, b = max(run.a, 38.0), min(run.b, l.len - 168.0)
    if b <= a:
        run.solid(-1.9, 1.9, -0.6, 0.115)
        return
    if run.a < a:
        run.solid(-1.9, 1.9, -0.6, 0.115, run.a, a)
    if run.b > b:
        run.solid(-1.9, 1.9, -0.6, 0.115, b, run.b)
    run.strip([(-2.6, 0.36), (-2.3, 0.36), (-2.3, -0.06), (2.3, -0.06), (2.3, 0.36), (2.6, 0.36), (2.6, -0.42), (1.7, -0.92), (-1.7, -0.92), (-2.6, -0.42)], WHITE, a, b, caps=True)
    for u in (-2.45, 2.45):
        run.railing(u, 0.36, 0.95, AQUA, a, b)
        run.solid(u - 0.15, u + 0.15, -0.3, 1.35, a, b)
    run.solid(-2.6, 2.6, -0.92, 0.115, a, b)
    bows = [s0 for s0 in PALM_BOWS if a <= s0 + 25 < b]
    t = 50.0
    ts = []
    while t < l.len - 172.0:
        ts.append(t)
        t += 25.0
    for s0 in PALM_BOWS:
        ts = [q for q in ts if not s0 - 8 < q < s0 + 58] + [s0, s0 + 50.0]
    for t in sorted(set(ts)):
        if not a <= t < b:
            continue
        P, R, U, _ = run.frame(t)
        big = any(abs(t - s0) < 0.1 or abs(t - s0 - 50) < 0.1 for s0 in PALM_BOWS)
        z0, z1 = foot(run, t), P.z - 0.9
        run.block(t, -2.5, 2.5, -1.35, -0.9, 1.5 if big else 1.1, WHITE, bottom=True)
        for u in (-1.55, 1.55):
            q = P + R * u
            r = 0.72 if big else 0.52
            round_post(run, q, r, r, z0, z1 - 0.4, WHITEB)
            run.post(q, r * 1.7, r * 1.7, z0, z1)
            if z0 < SEA - 1:
                round_post(run, q, r + 0.28, r + 0.28, SEA - 0.5, SEA + 0.35, WHITE, flare=[(0.0, 0.02, 0.02), (0.02, r + 0.28, r + 0.28)])
    for s0 in bows:
        high, n = 9.5, 14
        for k_ in (-1, 1):
            f = lambda i: (s0 + 50.0 * i / n, k_ * (3.0 - 0.75 * math.sin(math.pi * i / n)), -0.2 + high * (1 - (2.0 * i / n - 1) ** 2))
            pts = [run.pt(*f(i)) for i in range(n + 1)]
            for i in range(n):
                d = (pts[i + 1] - pts[i]).normalized() * 0.04
                run.bar(pts[i] - d, pts[i + 1] + d, 0.42, 0.62, WHITE, cap=i in (0, n - 1))
                c, e = (pts[i] + pts[i + 1]) / 2, pts[i + 1] - pts[i]
                r_ = e.normalized()
                x_ = r_.cross(Vector((0, 0, 1))).normalized()
                q = Matrix((x_, r_, x_.cross(r_))).transposed().to_euler()
                run.cols.append((c.x, c.y, c.z, 0.42, e.length, 0.62, (q.x, q.y, q.z)))
                if 0 < i:
                    p = pts[i]
                    run.bar(run.pt(s0 + 50.0 * i / n, k_ * 2.72, -0.3), p, 0.07, 0.07, AQUA, up=Vector((1, 0.2, 0)), cap=False)
            run.bar(run.pt(s0 - 0.6, k_ * 2.9, -0.55), run.pt(s0 + 50.6, k_ * 2.9, -0.55), 0.62, 0.72, WHITE)
        for i in (4, 5.5, 7, 8.5, 10):
            w = 3.0 - 0.75 * math.sin(math.pi * i / n)
            h = -0.2 + high * (1 - (2.0 * i / n - 1) ** 2)
            run.bar(run.pt(s0 + 50.0 * i / n, -w, h), run.pt(s0 + 50.0 * i / n, w, h), 0.3, 0.3, WHITE)
            run.block(s0 + 50.0 * i / n, -0.35, 0.35, h - 0.24, h - 0.14, 0.18, GLOWA, bottom=True)


PALM_BOWS = [278.0 + 51.0 * k for k in range(4)] + [776.0 + 51.0 * k for k in range(4)]


# ------------------------------------------------------------------ to the snow: masonry

def snow(run, k):
    l = run.l
    run.rails("wood")
    run.bed(BALLAST, wide=2.0, deep=0.12)
    a, b = max(run.a, 38.0), min(run.b, SNOW_END)
    if run.a < a:
        run.solid(-1.9, 1.9, -0.6, 0.115, run.a, a)
    if run.b > b:
        run.solid(-1.9, 1.9, -0.6, 0.115, max(b, run.a), run.b)
        run.bed(BALLAST, max(b, run.a), run.b)
    if b <= a:
        return
    run.solid(-2.6, 2.6, -1.0, 0.115, a, b)
    white = lambda t: l.at(t)[2] < -330.0
    for e in (-1, 1):
        q = [(2.18, -0.1), (2.18, 0.72), (2.52, 0.72), (2.52, 0.02), (2.66, 0.0), (2.66, -0.28), (2.52, -0.34)]
        q = [(e * u, v) for u, v in (q if e > 0 else q[::-1])]
        run.strip(q, STONE, a, b, shut=False)
        c = [(2.1, 0.72), (2.1, 0.88), (2.6, 0.88), (2.6, 0.72)]
        c = [(e * u, v) for u, v in (c if e > 0 else c[::-1])]
        run.strip(c, VOUS, a, b, shut=False)
        run.solid(e * 2.35 - 0.17, e * 2.35 + 0.17, -0.3, 0.88, a, b)
        if white((a + b) / 2):
            w = [(2.07, 0.86), (2.14, 1.0), (2.35, 1.05), (2.56, 1.0), (2.63, 0.86)]
            w = [(e * u, v) for u, v in (w if e > 0 else w[::-1])]
            run.strip(w, CAPS, a, b, shut=False)
    run.strip([(-2.2, -0.05), (2.2, -0.05)], STONE, a, b, shut=False)
    n = int(round((SNOW_END - 38.0) / SNOW_BAY))
    step = (SNOW_END - 38.0) / n
    pier = 1.9
    for i in range(n):
        s0, s1 = 38.0 + step * i, 38.0 + step * (i + 1)
        if not a - 0.1 <= (s0 + s1) / 2 < b + 0.1:
            continue
        w0, w1 = s0 + pier / 2, s1 - pier / 2
        half = (w1 - w0) / 2
        y = min(l.at(w0)[1], l.at(w1)[1])
        rise = min(half, max(y + 0.55, 0.45))
        m = 12 if rise > 2.0 else 6
        crown = -0.75
        # the bow: how deep its underside lies at each step across the bay
        us = [-math.cos(math.pi * j / m) for j in range(m + 1)] if rise > 2.0 else [-1 + 2.0 * j / m for j in range(m + 1)]
        bow = [(w0 + half * (1 + q), crown - rise * (1 - math.sqrt(max(0.0, 1 - q * q)))) for q in us]
        frames = [run.frame(t) for t, _ in bow]
        for e in (-1, 1):
            top = [P + R * (e * 2.52) + U * -0.3 for P, R, U, _ in frames]
            low = [P + R * (e * 2.52) + U * v for (P, R, U, _), (_, v) in zip(frames, bow)]
            vs = top + low
            fs = [(j, j + 1, m + 2 + j, m + 1 + j) if e < 0 else (j + 1, j, m + 1 + j, m + 2 + j) for j in range(m)]
            run.objs.append(raw(vs, fs, STONE, "Face", out=False))
            # the ring of dressed stones
            ring_ = [P + R * (e * 2.58) + U * v for (P, R, U, _), (_, v) in zip(frames, bow)]
            out = []
            for j in range(m + 1):
                g = (ring_[min(j + 1, m)] - ring_[max(j - 1, 0)]).normalized()
                up_ = frames[j][1].cross(g) if frames[j][1].cross(g).z > 0 else -frames[j][1].cross(g)
                if j in (0, m):
                    up_ = frames[j][3] * (-1 if j == 0 else 1)
                out.append(ring_[j] + up_ * 0.42)
            vs = out + ring_
            run.objs.append(raw(vs, fs, VOUS, "Ring", out=False))
        lo = [P + R * -2.58 + U * v for (P, R, U, _), (_, v) in zip(frames, bow)]
        hi = [P + R * 2.58 + U * v for (P, R, U, _), (_, v) in zip(frames, bow)]
        run.objs.append(raw(lo + hi, [(j + 1, j, m + 1 + j, m + 2 + j) for j in range(m)], STONE, "Under", out=False))
        # the pier between this bay and the next (and the first one's own)
        for t in ([s0, s1] if i == 0 else [s1]):
            P, R, U, D = run.frame(t)
            d = Vector((D.x, D.y, 0)).normalized()
            r = Vector((d.y, -d.x, 0))
            z0, zs = foot(run, t), P.z + crown - rise
            prev = min(l.at(max(t - step + pier / 2, 0))[1], l.at(t - pier / 2)[1]) if t > s0 else y
            zt = P.z - 0.3
            rows = [(zt, 2.52, pier / 2), (min(zs, P.z - 1.6), 2.52, pier / 2)]
            if zs > SEA + 1.0:
                rows += [(rows[-1][0], 2.72, pier / 2 + 0.16), (rows[-1][0] - 0.3, 2.72, pier / 2 + 0.16), (rows[-1][0] - 0.3, 2.56, pier / 2 + 0.02)]
            deep = rows[-1][0] - z0
            rows.append((z0, rows[-1][1] + deep * 0.03, rows[-1][2] + deep * 0.03))
            vs, fs = [], []
            for z, x_, y_ in rows:
                c = Vector((P.x, P.y, z))
                vs += [c - r * x_ - d * y_, c + r * x_ - d * y_, c + r * x_ + d * y_, c - r * x_ + d * y_]
            for g in range(len(rows) - 1):
                for j in range(4):
                    h = (j + 1) % 4
                    fs.append((g * 4 + 4 + j, g * 4 + 4 + h, g * 4 + h, g * 4 + j))
            run.objs.append(raw(vs, fs, STONE, "Pier", out=False))
            run.post((P.x, P.y), 5.2, pier + 0.3, z0, P.z - 0.9, math.atan2(-d.x, d.y))
        if rise < half:
            run.solid(-2.5, 2.5, -1.4, -0.9, w0, w1)


SNOW_BAY = 12.6
SNOW_END = 914.0 - 112.0


# ------------------------------------------------------------------ to the volcano: slim and grey, with a red line of light

def volcano(run, k):
    l = run.l
    run.rails("pads")
    a, b = max(run.a, 38.0), min(run.b, VOLC_END)
    slab_ = [(-1.35, -0.12), (-1.35, 0.1), (1.35, 0.1), (1.35, -0.12)]
    run.strip(slab_, CONC, shut=False)
    if run.a < a:
        run.solid(-1.9, 1.9, -0.6, 0.115, run.a, a)
        run.bed(BALLASTD, run.a, a, wide=2.3)
    if run.b > b:
        run.solid(-1.9, 1.9, -0.6, 0.115, max(b, run.a), run.b)
        run.bed(BALLASTD, max(b, run.a), run.b, wide=2.3)
    if b <= a:
        return
    deck = [(-2.55, 0.85), (-2.33, 0.85), (-2.33, -0.02), (2.33, -0.02), (2.33, 0.85), (2.55, 0.85), (2.55, -0.3), (1.35, -0.5), (0.95, -1.15), (-0.95, -1.15), (-1.35, -0.5), (-2.55, -0.3)]
    run.strip(deck, CONC, a, b, caps=True)
    for e in (-1, 1):
        q = [(e * 2.565, 0.02), (e * 2.565, -0.1)]
        run.strip(q if e > 0 else q[::-1], GLOWR, a, b, shut=False)
        run.solid(e * 2.44 - 0.11, e * 2.44 + 0.11, -0.3, 0.85, a, b)
        # masts for the wire, every other one on the other side
    run.solid(-2.5, 2.5, -1.1, 0.1, a, b)
    t = 50.0
    while t < VOLC_END - 6:
        if a <= t < b:
            x, y, z, _ = l.at(t)
            h = l.land(t)
            wide = VOLC_GAP[0] < t < VOLC_GAP[1]
            if not wide and not on_road(x, z, 2.4) and y - 1.2 - h > 0.4:
                P, R, U, D = run.frame(t)
                z0 = foot(run, t)
                w = yaw_at(run, t)
                round_post(run, P, 0.62, 1.05, z0, P.z - 1.08, CONCD if False else CONC, w, flare=[(0.0, 1.5, 1.05), (0.35, 1.45, 1.05), (1.6, 0.68, 1.05)], n=12)
                run.post(P, 1.3, 2.0, z0, P.z - 1.1, w)
                if z0 < SEA - 1:
                    round_post(run, P, 1.35, 1.75, SEA - 0.6, SEA + 0.5, CONCD, w, flare=[(0.0, 0.02, 0.02), (0.02, 1.35, 1.75)], n=12)
        t += VOLC_PITCH
    if a <= sum(VOLC_GAP) / 2 < b:
        board(run, sum(VOLC_GAP) / 2, 2.72, -0.1)
    # the last bit on the island comes down between two walls
    if b > VOLC_WALL > a or a >= VOLC_WALL:
        f = max(a, VOLC_WALL)
        run.strip(lambda t: [(-2.0, -0.4), (-2.0, -l.at(t)[1] - 0.6)][::-1], CONC, f, b, shut=False)
        run.strip(lambda t: [(2.0, -0.4), (2.0, -l.at(t)[1] - 0.6)], CONC, f, b, shut=False)
        run.solid(-2.0, 2.0, -1.0, -0.4, f, b, down=-0.6)
    # masts with a wire over it (the bullet train needs it)
    t = 46.0
    n = 0
    tops = []
    while t < VOLC_END + 2:
        if a <= t < b:
            e = 1 if n % 2 else -1
            p = run.pt(t, e * 2.44, 0.8)
            q = Vector((p.x, p.y, p.z + 5.6))
            run.bar(p, q, 0.16, 0.16, CONCD, up=Vector((1, 0.3, 0)))
            r = run.pt(t, 0.0, 5.75)
            run.bar((q.x, q.y, q.z - 0.35), r + Vector((0, 0, 0.35)), 0.08, 0.08, CONCD)
            run.bar((q.x, q.y, q.z - 1.5), r + Vector((0, 0, 0.35)), 0.05, 0.05, CONCD)
        n += 1
        t += 36.0
    run.strip([(-0.015, 5.75), (0.015, 5.75), (0.0, 5.72)], RUSTY, a, b)


VOLC_END = 880.0 - 82.0
VOLC_WALL = 736.0
VOLC_PITCH = 24.0
VOLC_GAP = (566.0, 612.0)          # (the ferry goes through there)


# ------------------------------------------------------------------ to the Cove: timber, and two old trusses

COVE_END = 1123.0 - 150.0
COVE_TRUSS = [(560.0, 604.0), (606.0, 650.0)]
COVE_BENT = 7.4


def cove(run, k):
    l = run.l
    run.rails("wood", long=1.55, gap=0.6)
    a, b = max(run.a, 38.0), min(run.b, COVE_END)
    if run.a < a:
        run.solid(-1.9, 1.9, -0.6, 0.115, run.a, a)
        run.bed(BALLASTD, run.a, a)
    if run.b > b:
        run.solid(-1.9, 1.9, -0.6, 0.115, max(b, run.a), run.b)
        run.bed(BALLASTD, max(b, run.a), run.b)
    if b <= a:
        return
    run.solid(-2.15, 2.15, -0.6, 0.12, a, b)
    # stringers under the rails, guard timbers, a way of planks on either side with a hand rail
    for u in (-0.72, 0.72):
        run.strip([(u - 0.2, 0.02), (u + 0.2, 0.02), (u + 0.2, -0.6), (u - 0.2, -0.6)], WOODD, a, b, caps=True)
    for e in (-1, 1):
        run.strip([(e * 1.18 - 0.08, 0.3), (e * 1.18 + 0.08, 0.3), (e * 1.18 + 0.08, 0.15), (e * 1.18 - 0.08, 0.15)], WOOD, a, b, caps=True)
        run.strip([(min(e * 1.32, e * 2.14), 0.18), (max(e * 1.32, e * 2.14), 0.18), (max(e * 1.32, e * 2.14), 0.1), (min(e * 1.32, e * 2.14), 0.1)], PLANK, a, b, caps=True)
        run.strip([(e * 1.95 - 0.1, 0.1), (e * 1.95 + 0.1, 0.1), (e * 1.95 + 0.1, -0.25), (e * 1.95 - 0.1, -0.25)], WOODD, a, b, caps=True)
        run.railing(e * 2.1, 0.15, 1.0, WOOD, a, b, gap=2.6, thick=0.09)
        run.solid(e * 2.1 - 0.08, e * 2.1 + 0.08, -0.2, 1.15, a, b)
    ts = []
    t = 41.0
    while t < COVE_END - 1.0:
        x, y, z, _ = l.at(t)
        if not any(p < t < q for p, q in COVE_TRUSS) and not on_road(x, z, 1.7) and y - 0.7 - l.land(t) > 0.5:
            ts.append(t)
        t += COVE_BENT
    ts = sorted(ts)
    for i, t in enumerate(ts):
        after = ts[i + 1] if i + 1 < len(ts) else COVE_END
        if a <= t < b:
            bent(run, t, after)
        # a long way to the next: steel girders
        lo, hi = max(a, t), min(b, after)
        over = any(lo < q and p < hi for p, q in COVE_TRUSS)
        if after - t > COVE_BENT * 1.4 and hi - lo > 0.5 and not over:
            for u in (-1.05, 1.05):
                run.strip([(u - 0.16, -0.6), (u + 0.16, -0.6), (u + 0.16, -0.66), (u + 0.03, -0.66), (u + 0.03, -1.44), (u + 0.16, -1.44), (u + 0.16, -1.5), (u - 0.16, -1.5),
                           (u - 0.16, -1.44), (u - 0.03, -1.44), (u - 0.03, -0.66), (u - 0.16, -0.66)], RED, lo, hi, caps=True)
            run.solid(-1.2, 1.2, -1.5, -0.6, lo, hi)
    for s0, s1 in COVE_TRUSS:
        if a <= (s0 + s1) / 2 < b:
            truss(run, s0, s1)


def board(run, t, out, top):
    """What it says over a gap that ships go through, on either side: they aren't good at guessing."""
    P, R, U, D = run.frame(t)
    d = Vector((D.x, D.y, 0)).normalized()
    r = Vector((d.y, -d.x, 0))
    for e in (-1, 1):
        c = Vector((P.x, P.y, P.z + top)) + r * (e * out)
        f = (r.x * e, r.y * e)
        run.bar(c - d * 5.0 + Vector((0, 0, -0.95)), c + d * 5.0 + Vector((0, 0, -0.95)), 0.08, 1.9, WHITEB)
        for z, h in ((-0.04, 0.14), (-1.86, 0.14)):
            run.bar(c - d * 5.06 + Vector((0, 0, z)), c + d * 5.06 + Vector((0, 0, z)), 0.14, h, NAVYB)
        o = c + r * (e * 0.05)
        run.objs.append(words("SHIPS UNDER, TRAINS OVER", (o.x, o.y, o.z - 0.66), 0.66, NAVYB, face=f))
        run.objs.append(words("PLEASE DON'T SWAP", (o.x, o.y, o.z - 1.38), 0.42, NAVYB, face=f))
        for q in (-1, 1):
            # (and an arrow at either end: down here)
            a = o + d * (q * 4.5)
            run.objs.append(raw([a + d * -0.34 + Vector((0, 0, -0.9)), a + d * 0.34 + Vector((0, 0, -0.9)), a + Vector((0, 0, -1.5))], [(0, 1, 2), (2, 1, 0)], NAVYB, "Arrow", out=False))
            run.bar(a + Vector((0, 0, -0.4)), a + Vector((0, 0, -0.95)), 0.24, 0.02, NAVYB, up=r)
        run.solid(e * out - 0.06, e * out + 0.06, top - 1.9, top, t - 5.0, t + 5.0)


def bent(run, t, after):
    """A row of posts under the line, leaning on each other, crossed with boards."""
    P, R, U, D = run.frame(t)
    d = Vector((D.x, D.y, 0)).normalized()
    r = Vector((d.y, -d.x, 0))
    top = P.z - 0.6
    c = Vector((P.x, P.y, 0))
    z0 = foot(run, t)
    run.bar(c - r * 2.0 + Vector((0, 0, top - 0.2)), c + r * 2.0 + Vector((0, 0, top - 0.2)), 0.4, 0.4, WOODD)
    legs = [(-1.6, -0.17), (-0.6, -0.03), (0.6, 0.03), (1.6, 0.17)]
    deep = top - 0.4 - z0
    for u, k in legs:
        run.bar(c + r * u + Vector((0, 0, top - 0.35)), c + r * (u + k * deep) + Vector((0, 0, z0)), 0.34, 0.34, WOOD, up=d, cap=False)
    run.post(c, 3.6 + 0.17 * deep, 0.4, z0, top - 0.4, math.atan2(-d.x, d.y))
    base = max(z0 + 1.0, SEA - 0.2)
    n = max(1, int(round((top - 0.5 - base) / 3.8)))
    lev = [top - 0.5 - (top - 0.5 - base) * i / n for i in range(n + 1)]
    w = lambda z: 1.6 + 0.17 * (top - z)
    for i, z in enumerate(lev):
        if i > 0 and top - base > 1.6:
            for q in (-1, 1):
                run.bar(c - r * (w(z) + 0.3) + d * (q * 0.21) + Vector((0, 0, z)), c + r * (w(z) + 0.3) + d * (q * 0.21) + Vector((0, 0, z)), 0.09, 0.28, WOODD)
        if i < n and top - base > 2.2:
            z2 = lev[i + 1]
            run.bar(c - r * w(z) + d * 0.28 + Vector((0, 0, z - 0.1)), c + r * w(z2) + d * 0.28 + Vector((0, 0, z2 + 0.1)), 0.07, 0.24, WOOD)
            run.bar(c + r * w(z) - d * 0.28 + Vector((0, 0, z - 0.1)), c - r * w(z2) - d * 0.28 + Vector((0, 0, z2 + 0.1)), 0.07, 0.24, WOOD)
        # boards along the line to the next row
        if 0 < i and after - t < COVE_BENT * 1.2 and top - base > 3.0:
            Q = run.frame(after)[0]
            nr = run.frame(after)[1]
            nr = Vector((nr.x, nr.y, 0)).normalized()
            for q in (-1, 1):
                p2 = Vector((Q.x, Q.y, z)) + nr * (q * w(z))
                run.bar(c + r * (q * w(z)) + Vector((0, 0, z + 0.3)), p2 + Vector((0, 0, 0.3)), 0.09, 0.26, WOODD)


def truss(run, s0, s1):
    """An iron bridge the trains go through."""
    n = 8
    high, w = 5.9, 2.75
    at = lambda i: s0 + 0.8 + (s1 - s0 - 1.6) * i / n
    up = lambda i: high if 0 < i < n else 0.0
    for e in (-1, 1):
        low = [run.pt(at(i), e * w, -0.45) for i in range(n + 1)]
        top = [run.pt(at(i), e * w, high) for i in range(n + 1)]
        run.bar(low[0], low[-1], 0.34, 0.5, RED)
        run.bar(top[1], top[-2], 0.36, 0.36, RED)
        run.bar(low[0], top[1], 0.36, 0.36, RED)
        run.bar(low[-1], top[-2], 0.36, 0.36, RED)
        for i in range(1, n):
            run.bar(low[i], top[i], 0.2, 0.2, RED, up=Vector((1, 0.1, 0)), cap=False)
        for i in range(1, n - 1):
            p, q = (low[i + 1], top[i]) if i < n / 2 else (low[i], top[i + 1])
            run.bar(p, q, 0.14, 0.14, RED, cap=False)
        run.solid(e * w - 0.18, e * w + 0.18, -0.7, 1.4, s0, s1)
        c = (top[1] + top[-2]) / 2
        yaw = yaw_at(run, (s0 + s1) / 2)
        run.cols.append((c.x, c.y, c.z, 0.4, (top[1] - top[-2]).length, 0.4, (0, 0, yaw)))
    for i in range(1, n):
        a, b = run.pt(at(i), -w, high), run.pt(at(i), w, high)
        run.bar(a, b, 0.2, 0.24, RED)
        if i < n - 1:
            c, d = run.pt(at(i + 1), -w, high), run.pt(at(i + 1), w, high)
            run.bar(a, d, 0.09, 0.09, REDD, cap=False)
            run.bar(b, c, 0.09, 0.09, REDD, cap=False)
    for i in range(n + 1):
        run.bar(run.pt(at(i), -w, -0.8), run.pt(at(i), w, -0.8), 0.26, 0.4, REDD)
    board(run, (s0 + s1) / 2, w + 0.3, -0.75)
    # what it stands on
    for t in (s0 + 0.2, s1 - 0.2):
        P, R, U, D = run.frame(t)
        z0, z1 = foot(run, t), P.z - 1.0
        yaw = yaw_at(run, t)
        for z_a, z_b, x_, y_ in ((z1 - 0.5, z1, 3.4, 1.0), (z0, z1 - 0.5, 3.1, 0.8)):
            o = bx(-x_, x_, -y_, y_, z_a, z_b, STONE)
            run.objs += turned([o], math.degrees(yaw), (P.x, P.y, 0))
        run.post(P, 6.4, 1.8, z0, z1, yaw)


# ------------------------------------------------------------------

BUILD = {"palm": (palm, 38.0, 25.5, 5), "snow": (snow, 38.0, (SNOW_END - 38.0) / round((SNOW_END - 38.0) / SNOW_BAY), 11), "volcano": (volcano, 50.0, VOLC_PITCH, 6), "cove": (cove, 41.0, COVE_BENT, 17)}
ALL = {}


def cuts(name):
    line = Line(name)
    if name == "snow":
        step = BUILD["snow"][2]
        c = [0.0] + [38.0 + step * k for k in range(11, 56, 11)] + [line.len]
    elif name == "palm":
        c = [0.0, 160.0, PALM_BOWS[0] - 0.5, PALM_BOWS[2] - 0.5, PALM_BOWS[3] + 50.5, 584.0, PALM_BOWS[4] - 0.5, PALM_BOWS[6] - 0.5, PALM_BOWS[7] + 50.5, 1110.0, 1218.0, line.len]
    elif name == "volcano":
        c = [0.0, 158.0, 278.0, 398.0, 518.0, 638.0, 736.0, line.len]
    else:
        c = [0.0, 150.0, 268.0, 386.0, 500.0, 605.0, 720.0, 840.0, 973.0, line.len]
    return line, c


def piece(name, k):
    def go():
        line, c = cuts(name)
        r = Run(line, "rl_%s_%d" % (name, k), c[k], c[k + 1])
        BUILD[name][0](r, k)
        r.save()
    return go


for _n in BUILD:
    for _k in range(len(cuts(_n)[1]) - 1):
        ALL["rl_%s_%d" % (_n, _k)] = piece(_n, _k)

if __name__ == "__main__":
    if os.environ.get("NAMES"):
        print("NAMES " + ",".join(ALL))
    else:
        main(ALL)
