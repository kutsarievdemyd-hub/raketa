"""What the people of make_folk.py wear and carry. Cut to the body in folk_kit.Build."""
import math

import numpy as np

from folk_kit import *  # noqa: F401,F403
from folk_kit import _side, _signpow

POW = 2.25


def ang(bd, y, x, out=0.0, flare=0.0):
    """The angle round the body (0 in front, + to the right) where it is x to the side."""
    w = bd.at(y)[0] + out + flare * max(0.0, 0.92 - y)
    return math.copysign(math.asin(min(0.999, (abs(x) / w)) ** (POW / 2)), x)


def surf(bd, y, a, out=0.0, flare=0.0):
    w, f, b = bd.at(y)
    k = out + flare * max(0.0, 0.92 - y)
    s, c = _signpow(np.array([math.sin(a), math.cos(a)]), 2.0 / POW)
    return np.array([s * (w + k), y, (b - f) * 0.5 - c * ((f + b) * 0.5 + k)])


def nrm(bd, y, a, flare=0.0):
    e = 0.01
    t = surf(bd, y, a + e, 0, flare) - surf(bd, y, a - e, 0, flare)
    u = surf(bd, y + e, a, 0, flare) - surf(bd, y - e, a, 0, flare)
    n = unit(np.cross(u, t))
    return n if n.dot(np.array([math.sin(a), 0, -math.cos(a)])) > 0 else -n


def coat_w(v):
    """Chest, hips, and what hangs below them goes along with the legs (all the way: whoever sits
    down has it on their knees)."""
    x, y = v[:, 0], v[:, 1]
    t = ss(0.93, 1.08, y)
    d = ss(0.885, 0.755, y)
    r = ss(-0.07, 0.07, x)
    k = ss(0.505, 0.405, y)
    a = (1 - t) * d
    return [("Chest", t), ("Hips", (1 - t) * (1 - d)), ("LegL", a * (1 - r) * (1 - k)), ("LegR", a * r * (1 - k)),
            ("ShinL", a * (1 - r) * k), ("ShinR", a * r * k)]


def ribbon(pts, normals, w, t=0.004):
    """A strap along pts, its flat side facing `normals`."""
    pts = np.asarray(pts, float)
    K = len(pts)
    w = np.broadcast_to(np.asarray(w, float), (K,))
    T = np.gradient(pts, axis=0)
    V, U, F = [], [], []
    run = 0.0
    for i in range(K):
        n = unit(normals[i])
        s = unit(np.cross(unit(T[i]), n))
        if i:
            run += np.linalg.norm(pts[i] - pts[i - 1])
        h = w[i] / 2
        for (a, b) in ((-h, 0), (-h, t * 0.7), (-h * 0.8, t), (h * 0.8, t), (h, t * 0.7), (h, 0)):
            V.append(pts[i] + s * a + n * b)
            U.append((a, run))
    for i in range(K - 1):
        for j in range(5):
            q = i * 6 + j
            F.append((q, q + 6, q + 7, q + 1))
    V = np.array(V)
    q = F[2]
    if np.cross(V[q[1]] - V[q[0]], V[q[2]] - V[q[0]]).dot(normals[0]) < 0:
        F = [tuple(reversed(k)) for k in F]
    F.append(tuple(range(6)) if True else ())
    F.append(tuple(range((K - 1) * 6, K * 6))[::-1])
    return Part(V, F, np.array(U))


def on_body(bd, line, w, out=0.004, t=0.004, n=16, flare=0.0):
    """A strip lying on the body along [(x, y), ...] (its front; back=third value True)."""
    P = bezier([(a[0], a[1], 0) for a in line], n) if len(line) > 2 else np.array([np.array([line[0][0], line[0][1], 0]) * (1 - k) + np.array([line[1][0], line[1][1], 0]) * k for k in np.linspace(0, 1, n)])
    back = len(line[0]) > 2 and line[0][2]
    pts, ns = [], []
    for p in P:
        a = ang(bd, p[1], p[0], 0, flare)
        a = math.pi - a if back else a
        pts.append(surf(bd, p[1], a, out, flare))
        ns.append(nrm(bd, p[1], a, flare))
    return ribbon(pts, ns, w, t)


def strap_over(bd, x_front, y_front, x_back, y_back, x_top=0.098, out=0.005):
    """Points and normals of a strap that goes up the front, over the shoulder, down the back."""
    pts, ns = [], []
    s = 1 if x_top > 0 else -1
    for k in np.linspace(0, 1, 9):
        y = y_front + (1.235 - y_front) * k
        x = x_front + (x_top - x_front) * k
        a = ang(bd, y, x)
        pts.append(surf(bd, y, a, out)); ns.append(nrm(bd, y, a))
    f, b = pts[-1], surf(bd, 1.235, math.pi - ang(bd, 1.235, x_top), out)
    for k in (0.25, 0.5, 0.75):
        p = f * (1 - k) + b * k
        p[1] = 1.235 + 0.036 * math.sin(k * math.pi)
        pts.append(p); ns.append(unit((0.3 * s, 1.0, (k - 0.5) * 1.6)))
    for k in np.linspace(0, 1, 9):
        y = 1.235 + (y_back - 1.235) * k
        x = x_top + (x_back - x_top) * k
        a = math.pi - ang(bd, y, x)
        pts.append(surf(bd, y, a, out)); ns.append(nrm(bd, y, a))
    return pts, ns


def wrap(bd, y0, out, gap, top=1.278, n=44, step=0.02, flare=0.0, folds=0.0022, seed=0.0, lap=0.0):
    """A jacket's body: open in front, gap(y) = half the opening in metres (0 = shut)."""
    ys = np.append(np.arange(y0, top, step), top)
    V, U, F = [], [], []
    cols = n + 5
    for i, y in enumerate([ys[0]] + list(ys)):
        inner = i == 0
        g = gap(y)
        a0 = abs(ang(bd, y, max(g, 0.0), out, flare))
        b0 = -0.0
        w1 = math.exp(-((y - 0.97) / 0.06) ** 2)
        w2 = math.exp(-((y - 1.15) / 0.05) ** 2)
        span = np.linspace(a0, 2 * math.pi - a0, n + 1)
        row = []
        for j, a in enumerate(span):
            f = folds * (w1 * math.sin(y * 150 + 2.2 * math.sin(a * 2 + seed)) + 0.8 * w2 * abs(math.sin(a)) ** 3 * math.sin(y * 170 + a * 3 + seed))
            o = out + f + (lap * ss(0.5, 0.1, a - a0) if g <= 0.0 else 0.0)
            row.append(surf(bd, y, a, o - (0.007 if inner else 0.0), flare))
        # folded in along the edge
        lead = [surf(bd, y, a0 + 0.16, out - 0.008, flare), surf(bd, y, a0, out - 0.006, flare)]
        tail = [surf(bd, y, -a0, out - 0.006, flare), surf(bd, y, -a0 - 0.16, out - 0.008, flare)]
        row = lead + row + tail
        V.extend(row)
        U.extend([(k / cols * 1.0, y) for k in range(len(row))])
    m = n + 5
    R = len(ys) + 1
    for i in range(R - 1):
        for j in range(m - 1):
            q = i * m + j
            F.append((q, q + m, q + m + 1, q + 1))
    V = np.array(V)
    q = F[(R // 2) * (m - 1) + m // 2]
    c = V[q[0]] * (0, 1, 0)
    if np.cross(V[q[1]] - V[q[0]], V[q[2]] - V[q[0]]).dot(V[q[0]] - c) < 0:
        F = [tuple(reversed(k)) for k in F]
    return Part(V, F, np.array(U))


def collar(F, colour, kind="shirt", gap=0.014, stuff=CLOTH, second="#FFFFFF", pattern=NONE, slot=0, size=1.0, out=0.0, rough=0.88):
    """Round the neck. shirt: stands, folds over, two points. rib: a T-shirt's. roll: a turtleneck.
    coat: lies wide. round: a girl's. stand: a cook's, a track suit's."""
    y = 1.262
    if kind == "rib":
        F.add(loft([(0, y - 0.002, 0.004), (0, y + 0.004, 0.003), (0, y + 0.016, 0.002), (0, y + 0.02, 0.002)], [0.088, 0.0925, 0.083, 0.078], [0.078, 0.0825, 0.076, 0.071], 30, cap0=False, cap1=False), colour, KNIT, "Chest", 0.95, slot)
        return
    if kind == "roll":
        F.add(loft([(0, y - 0.004, 0.004), (0, y + 0.01, 0.003), (0, y + 0.04, 0.002), (0, y + 0.06, 0.001), (0, y + 0.066, 0.001)], [0.09, 0.094, 0.082, 0.078, 0.068], [0.08, 0.084, 0.078, 0.075, 0.066], 34, cap0=False, cap1=False,
                   bulge=lambda k, a: 0.002 * math.sin(a * 24)), colour, KNIT, "Chest", 0.95, slot)
        return
    n = 40
    V, U, faces = [], [], []
    end = {"shirt": 0.16, "coat": 0.62, "round": 0.10, "stand": 0.12}[kind]
    for i in range(n + 1):
        t = -1 + 2 * i / n
        a = math.pi + t * (math.pi - end)
        d = np.array([math.sin(a), 0, -math.cos(a)])
        back = 0.5 - 0.5 * math.cos(a)            # 1 behind
        rise = 0.012 * back
        f = ss(0.72, 1.0, abs(t))
        def at(r, yy):
            return np.array([d[0] * r * 1.04 * (1 + out * 8), yy, d[2] * r + 0.006])
        if kind == "stand":
            ring_ = [at(0.079, y - 0.008), at(0.078, y + 0.012 + rise), at(0.0735, y + 0.034 + rise), at(0.071, y + 0.037 + rise), at(0.068, y + 0.034 + rise), at(0.067, y + 0.01)]
        else:
            L = {"shirt": 0.03 + 0.030 * f, "coat": 0.05 - 0.004 * f, "round": 0.034}[kind] * size
            wide = {"shirt": 0.018 + 0.020 * f, "coat": 0.045, "round": 0.034}[kind] * size
            dn = {"shirt": 0.026 + 0.034 * f, "coat": 0.036, "round": 0.030 + 0.012 * (1 - abs(t))}[kind] * size
            top = y + (0.036 if kind != "round" else 0.02) + rise
            ring_ = [at(0.071, y + 0.004), at(0.070, top - 0.006), at(0.0735, top), at(0.0785, top - 0.004), at(0.080 + wide * 0.5, top - 0.004 - dn * 0.5),
                     at(0.080 + wide, top - 0.006 - dn), at(0.077 + wide, top - 0.011 - dn), at(0.076 + wide * 0.4, top - 0.012 - dn * 0.45)]
        V.extend(ring_)
        U.extend([(a * 0.08, k * 0.012) for k in range(len(ring_))])
    m = len(ring_)
    for i in range(n):
        for j in range(m - 1):
            q = i * (m) + j
            faces.append((q, q + m, q + m + 1, q + 1))
    V = np.array(V)
    q = faces[(n // 2) * (m - 1) + (3 if kind != "stand" else 1)]
    if np.cross(V[q[1]] - V[q[0]], V[q[2]] - V[q[0]])[2] < 0:
        faces = [tuple(reversed(k)) for k in faces]
    faces.append(tuple(range(m)))
    faces.append(tuple(range(n * m, n * m + m))[::-1])
    F.add(Part(V, faces, np.array(U)), colour, stuff, "Chest", rough, slot, pattern, second)


def button(F, bd, x, y, colour="#F4F1EA", out=0.006, r=0.0062, stuff=PLAIN, bone=None):
    a = ang(bd, y, x)
    p, n = surf(bd, y, a, out), nrm(bd, y, a)
    F.add(disc(p, n, r, 0.004, 10), colour, stuff, bone or body_w, 0.35)


def pocket(F, bd, x, y, w, h, colour, out=0.004, flap=None, stuff=CLOTH, slot=0, round_=0.12, weight=body_w):
    """A patch pocket, its top middle at (x, y)."""
    V, U, faces = [], [], []
    nu, nv = 6, 6
    for L, o in ((0, out + 0.004), (1, out - 0.006)):
        for j in range(nv + 1):
            for i in range(nu + 1):
                u, v = i / nu * 2 - 1, j / nv
                xx = x + u * w / 2
                yy = y - v * h + round_ * h * abs(u) ** 4 * v
                a = ang(bd, yy, xx)
                V.append(surf(bd, yy, a, o + (0.003 * (1 - u * u) * (1 - v) if L == 0 else 0)))
                U.append((xx, yy))
    k = (nu + 1) * (nv + 1)
    for j in range(nv):
        for i in range(nu):
            q = j * (nu + 1) + i
            faces.append((q, q + 1, q + nu + 2, q + nu + 1))
    edge = list(range(nu + 1)) + [(j + 1) * (nu + 1) - 1 for j in range(1, nv + 1)] + [nv * (nu + 1) + i for i in range(nu - 1, -1, -1)] + [j * (nu + 1) for j in range(nv - 1, 0, -1)]
    for e in range(len(edge)):
        a, b = edge[e], edge[(e + 1) % len(edge)]
        faces.append((a, a + k, b + k, b))
    V = np.array(V)
    q = faces[0]
    n0 = np.cross(V[q[1]] - V[q[0]], V[q[2]] - V[q[0]])
    if n0.dot(nrm(bd, y - h / 2, ang(bd, y - h / 2, x))) < 0:
        faces = [tuple(reversed(f)) for f in faces]
    F.add(Part(V, faces, np.array(U)), colour, stuff, weight, 0.88, slot)
    if flap:
        pocket(F, bd, x, y + 0.004, w * 1.06, h * 0.32, flap, out + 0.0055, None, stuff, slot, 0.5, weight)


def belt(F, body, colour="#3A2A1E", buckle="#D9B15C", y=0.905, h=0.034, thick=0.006, bone="Hips"):
    F.add(band(body, y, h, thick), colour, PLAIN, bone if bone != "body" else body_w, 0.45)
    if buckle:
        p, _ = front_of(body, 0, y)
        z = p[2] - thick - 0.002
        for (dx, dy, w, hh) in ((0, 0.019, 0.046, 0.006), (0, -0.019, 0.046, 0.006), (-0.022, 0, 0.006, 0.044), (0.022, 0, 0.006, 0.044), (0.004, 0, 0.034, 0.004)):
            F.add(rbox((dx, y + dy, z), (w, hh, 0.006), 0.002, None, 1), buckle, METAL, bone if bone != "body" else body_w, 0.3)


# ------------------------------------------------------------------ whole garments

def tee(F, bd, c, slot=TOP, pattern=NONE, second="#FFFFFF", b=0.17, loose=0.0, stuff=CLOTH, skin=None, r1=0.066, neck=None, y0=0.845, out=0.006, seed=0.0):
    t = torso(bd, y0, out, flare=0.05 + loose, seed=seed)
    F.add(t, c, stuff, body_w, 0.9, slot, pattern, second)
    for s in (-1, 1):
        sleeve(F, s, bd, b, 0.071, r1, c, stuff, slot, pattern, second, seed=seed + s)
        if skin:
            bare_arm(F, s, b - 0.03, skin)
    collar(F, neck or c, "rib", slot=slot if neck is None else 0)
    return t


def jumper(F, bd, c, slot=TOP, pattern=NONE, second="#FFFFFF", neck="rib", cuffs=None, y0=0.835, loose=0.004, seed=0.0, stuff=KNIT):
    t = torso(bd, y0, 0.011 + loose, hem=0.006, folds=0.0034, seed=seed)
    F.add(t, c, stuff, body_w, 0.95, slot, pattern, second)
    cc = cuffs or c
    F.add(band(t, y0 + 0.02, 0.045, 0.004), cc, KNIT, "Hips", 0.95, slot if cuffs is None else 0)
    for s in (-1, 1):
        p, d, r = sleeve(F, s, bd, ARM_U + ARM_F - 0.03, 0.074, 0.05, c, stuff, slot, pattern, second, folds=0.005, seed=seed + s, rough=0.95)
        path, _ = arm_path(s, ARM_U + ARM_F - 0.045, ARM_U + ARM_F + 0.008)
        F.add(loft(path, 0.044, 0.044, 18, bulge=lambda k, a: 0.0015 * math.sin(a * 18), cap0=0.3, cap1=0.2), cc, KNIT, arm_w(s), 0.95, slot if cuffs is None else 0)
    if neck:
        collar(F, cc if neck == "rib" else c, neck, slot=slot if cuffs is None or neck != "rib" else 0)
    return t


def shirt(F, bd, c, slot=TOP, pattern=NONE, second="#FFFFFF", sleeves="long", skin=None, buttons="#F4F1EA", tucked=True, pock=False, neck="shirt", placket=True, seed=0.0, out=0.004, neck_c=None):
    t = torso(bd, 0.86 if tucked else 0.80, out, flare=0.0 if tucked else 0.10, seed=seed)
    F.add(t, c, CLOTH, body_w, 0.88, slot, pattern, second)
    for s in (-1, 1):
        if sleeves == "long":
            p, d, r = sleeve(F, s, bd, ARM_U + ARM_F - 0.02, 0.070, 0.045, c, CLOTH, slot, pattern, second, seed=seed + s)
            path, _ = arm_path(s, ARM_U + ARM_F - 0.045, ARM_U + ARM_F + 0.006)
            F.add(loft(path, 0.0405, 0.0405, 18, cap0=0.3, cap1=0.15), c, CLOTH, arm_w(s), 0.85, slot, pattern, second)
        elif sleeves == "rolled":
            b = ARM_U + 0.02
            sleeve(F, s, bd, b, 0.070, 0.057, c, CLOTH, slot, pattern, second, seed=seed + s)
            path, _ = arm_path(s, b - 0.045, b + 0.012)
            F.add(loft(path, 0.060, 0.060, 20, cap0=0.3, cap1=0.2, bulge=lambda k, a: 0.002 * math.sin(a * 3 + k)), shade(c, 0.08), CLOTH, arm_w(s), 0.85, slot)
            if skin:
                bare_arm(F, s, b - 0.02, skin)
        else:
            sleeve(F, s, bd, 0.18, 0.072, 0.070, c, CLOTH, slot, pattern, second, seed=seed + s, flare=0.004)
            if skin:
                bare_arm(F, s, 0.14, skin)
    if placket:
        lo = 0.87 if tucked else 0.79
        F.add(on_body(bd, [(0.0, 1.262), (0.0, lo)], 0.030, out + 0.0005, 0.003, 18, 0.0 if tucked else 0.10), c, CLOTH, body_w, 0.85, slot)
        if buttons:
            for y in np.arange(1.225, lo + 0.03, -0.062):
                button(F, bd, 0.0, y, buttons, out + 0.004)
    if pock:
        pocket(F, bd, -0.075, 1.15, 0.07, 0.078, c, out, None, CLOTH, slot)
    collar(F, neck_c or c, neck, slot=slot if neck_c is None else 0, pattern=pattern if neck_c is None else NONE, second=second)
    return t


def tie(F, bd, c, pattern=STRIPES, second="#FFFFFF", out=0.0062, long=0.945):
    F.add(rbox((0, 1.262, surf(bd, 1.262, 0)[2] - 0.022), (0.036, 0.034, 0.024), 0.009, rot((1, 0, 0), -0.25), taper=lambda q: q * np.array([1 + q[1] * 12, 1, 1])), c, CLOTH, "Chest", 0.6, 0, pattern, second)
    ys = np.linspace(1.246, long, 14)
    pts = [surf(bd, y, 0, out) for k, y in enumerate(ys)]
    F.add(ribbon(pts, [nrm(bd, y, 0) for y in ys], np.interp(np.arange(14), [0, 11, 12.4, 13], [0.026, 0.062, 0.045, 0.004]), 0.004), c, CLOTH, body_w, 0.6, 0, pattern, second)


def bowtie(F, c, y=1.27, z=-0.088, pattern=NONE, second="#FFFFFF"):
    for s in (-1, 1):
        F.add(loft([(0, y, z), (s * 0.018, y, z - 0.004), (s * 0.042, y, z), (s * 0.05, y, z + 0.004)], [0.008, 0.012, 0.025, 0.022], [0.007, 0.008, 0.008, 0.005], 12, front=(0, 0, -1)), c, CLOTH, "Chest", 0.6, 0, pattern, second)
    F.add(rbox((0, y, z - 0.006), (0.018, 0.022, 0.016), 0.006), c, CLOTH, "Chest", 0.6, 0, pattern, second)


def jacket(F, bd, c, slot=TOP, v=1.03, y0=0.785, buttons=2, lapel=0.05, open_=0.0, pattern=NONE, second="#FFFFFF", stuff=CLOTH, btn="#22211F", pockets=True, hanky=None, seed=0.0, flare=0.12, cuffs=None, long_=False, sleeves=True, neck=True, out=0.014, rough=0.88, badge=None, lap_c=None):
    """Over a shirt. v: where it closes; open_: how far it hangs open below that (m)."""
    def gap(y):
        if y > v:
            return max(open_, 0.0) + 0.0005 + (0.074 - open_) * ((y - v) / (1.262 - v)) ** 0.85 if y < 1.262 else 0.074
        return open_ + 0.05 * max(0.0, (0.9 - y)) * (1.0 if not long_ else 0.25) if (open_ > 0 or y < 0.9) else 0.0005
    j = wrap(bd, y0, out, gap, flare=flare, seed=seed, lap=0.003)
    F.add(j, c, stuff, coat_w if long_ else body_w, rough, slot, pattern, second)
    lc = lap_c or c
    for s in (-1, 1):
        if lapel:      # the lapels, folded back
            ys = np.linspace(v + 0.004, 1.236, 11)
            V, U, faces = [], [], []
            for k, y in enumerate(ys):
                t = k / 10
                g = gap(y)
                w = lapel * (0.12 + 1.0 * t ** 0.8) if t < 0.78 else lapel * (0.95 - 1.2 * (t - 0.78))
                for (xx, o) in ((g - 0.002, 0.003), (g + 0.001, 0.0065), (g + w * 0.5, 0.0085), (g + w, 0.0065), (g + w + 0.0015, 0.0)):
                    a = ang(bd, y, xx, out)
                    p = surf(bd, y, a, out + o)
                    p[0] *= s
                    V.append(p); U.append((xx, y))
            for k in range(10):
                for i in range(4):
                    q = k * 5 + i
                    faces.append((q, q + 5, q + 6, q + 1))
            V = np.array(V)
            q = faces[21]
            if np.cross(V[q[1]] - V[q[0]], V[q[2]] - V[q[0]])[2] > 0:
                faces = [tuple(reversed(f)) for f in faces]
            F.add(Part(V, faces, np.array(U)), lc, stuff, "Chest", rough, slot if lap_c is None else 0, pattern, second)
        if sleeves:
            p, d, r = sleeve(F, s, bd, ARM_U + ARM_F - 0.012, 0.076, 0.053, c, stuff, slot, pattern, second, seed=seed + s, rough=rough)
            if btn and not cuffs:
                n0 = unit(np.cross(d, (0, 0, 1))) * (1 if s > 0 else -1)
                for k in range(3):
                    q = p - d * (0.016 + 0.014 * k) + np.array([s * 0.028, 0, 0.045])
                    F.add(ball(q, 0.0048, 8, 5), btn, PLAIN, arm_w(s), 0.35)
            if cuffs:
                path, _ = arm_path(s, ARM_U + ARM_F - 0.05, ARM_U + ARM_F - 0.006)
                F.add(loft(path, 0.056, 0.056, 20, cap0=0.2, cap1=0.15), cuffs, stuff, arm_w(s), rough)
    if neck:
        collar(F, lc, "coat", stuff=stuff, slot=slot if lap_c is None else 0, size=0.92, out=0.004, pattern=pattern, second=second, rough=rough)
    if btn and buttons and open_ <= 0.004:
        for k in range(buttons):
            button(F, bd, 0.0, v - 0.012 - k * 0.075, btn, out + 0.006, 0.0085, bone=coat_w if long_ else None)
    if pockets:
        for s in (-1, 1):
            pocket(F, bd, s * 0.098, 0.905, 0.095, 0.045, c, out, None, stuff, slot, 0.2, weight=coat_w if long_ else body_w)
    if hanky:
        a = ang(bd, 1.152, -0.088, out)
        p = surf(bd, 1.152, a, out + 0.004)
        for k, dx in enumerate((-0.012, 0.0, 0.012)):
            F.add(rbox(p + (dx, 0.004 * (1 - abs(k - 1)), 0), (0.016, 0.03, 0.006), 0.002, rot((0, 0, 1), 0.5 * (1 - k)), 1), hanky, CLOTH, "Chest", 0.7)
    if badge:
        p = surf(bd, 1.14, ang(bd, 1.14, 0.085, out), out + 0.004)
        F.add(rbox(p, (0.056, 0.02, 0.006), 0.003, rot((0, 1, 0), 0.35)), badge, METAL, "Chest", 0.35)
    return j


def hoodie(F, bd, c, slot=TOP, up=False, L=None, seed=0.0, logo=None, zip_=False):
    t = jumper(F, bd, c, slot, neck=None, loose=0.008, seed=seed, stuff=CLOTH)
    pocket(F, bd, 0.0, 0.985, 0.19, 0.105, c, 0.021, None, CLOTH, slot, 0.0)
    if not up:      # lying on the back
        F.add(ball((0, 1.262, 0.075), (0.125, 0.058, 0.075), 28, 14, rot((1, 0, 0), 0.5), deform=lambda D, P: P * (1 + 0.05 * np.sin(D[:, 0] * 9 + D[:, 1] * 7))[:, None]), c, CLOTH, "Chest", 0.92, slot)
        F.add(loft(bezier([(-0.062, 1.232, -0.088), (-0.11, 1.285, -0.04), (-0.11, 1.32, 0.05), (0, 1.335, 0.095), (0.11, 1.32, 0.05), (0.11, 1.285, -0.04), (0.062, 1.232, -0.088)], 26), 0.022, 0.020, 12), c, CLOTH, "Chest", 0.92, slot)
    else:
        shape = head_shape(L)
        D, U, faces = grid_dirs(48, 30)
        x, y, f = D[:, 0], D[:, 1], -D[:, 2]
        open_ = np.sqrt((x / 0.92) ** 2 + ((y - 0.02) / 0.96) ** 2)
        k = np.where(f > 0, ss(0.80, 0.90, open_), 1.0)
        P = shape(D) + D * (-0.02 + 0.062 * k)[:, None]
        P[:, 1] += 0.012 * k * np.clip(y, 0, 1)
        P[:, 2] += 0.015 * k * np.clip(-f, 0, 1)
        F.add(Part(P + HEAD_C, faces if False else _out(P, faces), U * 0.2), c, CLOTH, "Head", 0.92, slot)
        F.add(loft([(0, 1.24, 0.01), (0, 1.29, 0.006), (0, 1.34, 0.004)], [0.12, 0.112, 0.128], [0.112, 0.104, 0.122], 32, cap0=False, cap1=False), c, CLOTH, "Chest", 0.92, slot)
    for s in (-1, 1):
        p0 = surf(bd, 1.24, ang(bd, 1.24, s * 0.032), 0.022)
        p1 = surf(bd, 1.12 + 0.012 * s, ang(bd, 1.12, s * 0.036), 0.026)
        F.add(loft(bezier([p0, (p0 + p1) / 2 + (s * 0.004, 0, -0.004), p1], 8), 0.0034, 0.0034, 6), "#F4F1EA", CLOTH, "Chest", 0.9)
        F.add(ball(p1, (0.0052, 0.009, 0.0052), 8, 5), "#F4F1EA", CLOTH, "Chest", 0.8)
    if zip_:
        F.add(on_body(bd, [(0.0, 1.245), (0.0, 0.85)], 0.008, 0.0235, 0.004, 20), "#C9CED4", METAL, body_w, 0.35)
    if logo:
        logo(F, bd, 0.021)
    return t


def _out(V, F):
    from folk_kit import _outward
    return _outward(V, F)


def trousers(F, bd, c, slot=BOTTOM, stuff=CLOTH, y1=0.10, r0=0.087, r1=0.056, crease=0.0, cuff=None, pattern=NONE, second="#FFFFFF", folds=0.004, flare=0.0, seed=0.0, waist=0.925, rough=0.88, fly=True, stripe=None, cargo=False):
    hips = torso(bd, 0.775, 0.005, step=0.02, folds=0.0, top=waist)
    # the seat: it closes between the legs
    F.add(loft([(0, 0.772, 0.004), (0, 0.80, 0.004), (0, 0.85, 0.004), (0, 0.89, 0.0), (0, waist, 0.0)],
               [bd.at(0.80)[0] * 0.86, bd.at(0.80)[0] + 0.004, bd.at(0.86)[0] + 0.006, bd.at(0.89)[0] + 0.006, bd.at(waist)[0] + 0.006],
               [0.085 + 0.03 * bd.fat, (bd.at(0.8)[1] + bd.at(0.8)[2]) / 2, (bd.at(0.86)[1] + bd.at(0.86)[2]) / 2 + 0.004, (bd.at(0.89)[1] + bd.at(0.89)[2]) / 2 + 0.004, (bd.at(waist)[1] + bd.at(waist)[2]) / 2 + 0.004], 36, power=2.25, cap0=0.35, cap1=False),
          c, stuff, "Hips", rough, slot, pattern, second)
    for s in (-1, 1):
        leg(F, s, bd, y1, r0, r1, c, stuff, slot, pattern, second, rough, folds, crease, flare, seed + s, cuff=cuff)
        if stripe:
            n_ = _side(s)
            ys = np.linspace(0.86, y1 + 0.01, 22)
            xs = np.interp(-ys, [-0.82, -0.455, -0.085], [s * 0.09, s * 0.095, s * 0.097])
            k = (0.845 - ys) / (0.845 - y1)
            r = np.interp(k, [0, 0.12, 0.5, 0.62, 1.0], [r0 * 0.92, r0, r0 * 0.40 + r1 * 0.60, r1 * 1.03 + 0.1 * (r0 - r1), r1])
            for dz in ((-0.012, 0.012) if stripe != "#double" else (0,)):
                F.add(ribbon([(xs[i] + s * (r[i] + 0.003), ys[i], 0.006 + dz) for i in range(22)], [(s, 0, 0)] * 22, 0.012, 0.003), stripe, CLOTH, leg_w(s), 0.8)
        if cargo:
            y = 0.60
            F.add(rbox((s * 0.166, y, 0.004), (0.022, 0.13, 0.11), 0.009), c, stuff, leg_w(s), rough, slot)
            F.add(rbox((s * 0.172, y + 0.05, 0.004), (0.022, 0.038, 0.116), 0.008), shade(c, -0.08), stuff, leg_w(s), rough, slot)
    if fly:
        F.add(on_body(bd, [(0.0, waist - 0.02), (0.0, 0.83)], 0.026, 0.005, 0.003, 8), shade(c, -0.06), stuff, "Hips", rough, slot)
    return hips


def jeans(F, bd, c="#3B5F8A", slot=BOTTOM, **k):
    h = trousers(F, bd, c, slot, DENIM, **k)
    st = "#D79A4A"
    F.add(band(h, 0.918, 0.03, 0.004), shade(c, -0.05), DENIM, "Hips", 0.9, slot)
    for s in (-1, 1):
        F.add(on_body(bd, [(s * 0.06, 0.905), (s * 0.075, 0.86), (s * 0.128, 0.852)], 0.0045, 0.0085, 0.0015, 10), st, CLOTH, "Hips", 0.9)
        # back pockets
        pocket_back(F, bd, s * 0.07, 0.885, 0.078, 0.085, c, DENIM, slot, st)
        F.add(rbox((s * 0.055, 0.918, surf(bd, 0.918, ang(bd, 0.918, s * 0.055))[2] - 0.013), (0.011, 0.042, 0.006), 0.002, None, 1), shade(c, -0.1), DENIM, "Hips", 0.9, slot)
    button(F, bd, 0.0, 0.918, "#C9903F", 0.013, 0.008, METAL, "Hips")
    return h


def pocket_back(F, bd, x, y, w, h, c, stuff, slot, stitch=None):
    line = [(x, y), (x, y - h)]
    pts, ns = [], []
    for k in np.linspace(0, 1, 6):
        yy = y - h * k
        a = math.pi - ang(bd, yy, x)
        pts.append(surf(bd, yy, a, 0.008)); ns.append(nrm(bd, yy, a))
    F.add(ribbon(pts, ns, [w, w, w, w * 0.98, w * 0.9, w * 0.5], 0.006), shade(c, 0.03), stuff, "Hips", 0.9, slot)
    if stitch:
        p2 = [p + n * 0.007 for p, n in zip(pts, ns)]
        F.add(ribbon([p2[0], p2[0] * 0.8 + p2[1] * 0.2], ns[:2], w * 0.92, 0.0015), stitch, CLOTH, "Hips", 0.9)


def shorts(F, bd, c, slot=BOTTOM, stuff=CLOTH, y1=0.50, r1=0.088, skin=None, pattern=NONE, second="#FFFFFF", **k):
    h = trousers(F, bd, c, slot, stuff, y1=y1, r0=0.092, r1=r1, pattern=pattern, second=second, **k)
    if skin:
        for s in (-1, 1):
            bare_leg(F, s, y1 + 0.06, skin)
    return h


def skirt(F, bd, c, slot=BOTTOM, y1=0.48, flare=0.32, stuff=CLOTH, pattern=NONE, second="#FFFFFF", pleats=0, waves=6, waist=0.945, trim=None, seed=0.0, out=0.008):
    ys = np.append(np.arange(y1, waist, 0.026), waist)
    def r(y):
        d = max(0.0, waist - y)
        w, f, b = bd.at(max(y, 0.86))
        g = flare * d ** 1.15
        return w + out + g, (f + b) / 2 + out + g, (b - f) / 2
    path = [(0, y, r(y)[2]) for y in ys]
    amp = lambda y: 0.022 * min(1.0, max(0.0, (waist - y) / 0.4)) * (1 if waves else 0)
    def bulge(k, a):
        y = ys[k]
        if pleats:
            return 0.010 * min(1.0, (waist - y) * 8) * (((a / (2 * math.pi) * pleats) % 1.0) - 0.5) * 2
        return amp(y) * math.sin(a * waves + seed)
    p = loft(path, [r(y)[0] for y in ys], [r(y)[1] for y in ys], 64 if pleats or waves else 40, power=2.1, bulge=bulge, cap0=False, cap1=0.1)
    F.add(p, c, stuff, coat_w, 0.9, slot, pattern, second)
    # its inside, so it isn't hollow from below
    q = loft([(0, y1 + 0.012, r(y1)[2]), (0, y1 + 0.05, r(y1)[2])], [r(y1)[0] * 0.93] * 2, [r(y1)[1] * 0.93] * 2, 28, cap0=0.02, cap1=False)
    F.add(q, shade(c, -0.6), stuff, coat_w, 0.95)
    if trim:
        k = loft([(0, y1 - 0.002, r(y1)[2]), (0, y1 + 0.016, r(y1)[2])], [r(y1)[0] + 0.004, r(y1 + 0.016)[0] + 0.004], [r(y1)[1] + 0.004, r(y1 + 0.016)[1] + 0.004], 64, power=2.1, bulge=lambda i, a: amp(y1) * math.sin(a * waves + seed), cap0=False, cap1=False)
        F.add(k, trim, stuff, coat_w, 0.9)
    return p


def tights(F, bd, c, r0=0.074, r1=0.037, stuff=CLOTH, slot=0, pattern=NONE, second="#FFFFFF"):
    for s in (-1, 1):
        leg(F, s, bd, 0.085, r0, r1, c, stuff, slot, pattern, second, 0.8, 0.0008)


def socks(F, c, y=0.2, stripe=None):
    for s in (-1, 1):
        x = AT["Foot" + _side(s)][0]
        F.add(loft([(x, 0.08, 0.012), (x, (y + 0.08) / 2, 0.013), (x, y - 0.012, 0.013), (x, y, 0.013)], [0.041, 0.043, 0.0465, 0.045], [0.041, 0.043, 0.0465, 0.045], 16, cap0=False, cap1=0.1), c, KNIT, "Shin" + _side(s), 0.95)
        if stripe:
            for k in (0, 0.02):
                F.add(loft([(x, y - 0.034 - k, 0.013), (x, y - 0.025 - k, 0.013)], 0.0475, 0.0475, 16, cap0=0.05, cap1=0.05), stripe, KNIT, "Shin" + _side(s), 0.95)


def shoes(F, kind, colour, **k):
    for s in (-1, 1):
        shoe(F, s, kind, colour, **k)


def hands(F, skin, glove=None, **k):
    for s in (-1, 1):
        hand(F, s, skin, glove, **k)


def apron(F, bd, c, y1=0.52, bib=True, slot=0, pattern=NONE, second="#FFFFFF", pock=True, text=None, out=0.012, stripe=None):
    """In front, tied at the back."""
    V, U, faces = [], [], []
    ys = list(np.arange(y1, 0.95, 0.03)) + [0.95] + (list(np.arange(0.98, 1.185, 0.03)) + [1.185] if bib else [])
    nu = 14
    for y in ys:
        half = np.interp(y, [y1, 0.92, 0.96, 1.05, 1.19], [0.20, 0.185, 0.150, 0.110, 0.085])
        for i in range(nu + 1):
            u = i / nu * 2 - 1
            f = 0.28
            w = bd.at(max(y, .8))[0] + out + f * max(0, 0.92 - y) * 0.5
            x = u * min(half, w * 0.985)
            a = ang(bd, y, x, out, f * 0.5)
            p = surf(bd, y, a, out + 0.0025 * math.sin(u * 7 + 1) * ss(0.95, 0.7, y), f * 0.5)
            V.append(p); U.append((x, y))
    k = len(V)
    V2 = [p + (0, 0, 0.006) for p in V]
    for j in range(len(ys) - 1):
        for i in range(nu):
            q = j * (nu + 1) + i
            faces.append((q, q + nu + 1, q + nu + 2, q + 1))
            faces.append((q + k, q + 1 + k, q + nu + 2 + k, q + nu + 1 + k))
    V = np.array(V + V2)
    q = faces[0]
    if np.cross(V[q[1]] - V[q[0]], V[q[2]] - V[q[0]])[2] > 0:
        faces = [tuple(reversed(f)) for f in faces]
    F.add(Part(V, faces, np.array(U + U)), c, CLOTH, coat_w, 0.92, slot, pattern, second)
    body = torso(bd, 0.86, out + 0.001, folds=0.0)
    F.add(band(body, 0.945, 0.022, 0.003), shade(c, -0.08), CLOTH, "Hips", 0.9, slot)
    p = surf(bd, 0.945, math.pi, out + 0.008)
    for s in (-1, 1):   # the bow behind
        F.add(strand([p, p + (s * 0.04, 0.03, 0.016), p + (s * 0.075, 0.0, 0.012), p + (s * 0.03, -0.012, 0.006), p], 0.022, 0.008, 9, 7, front=(0, 0, 1), tip=0.7), shade(c, -0.05), CLOTH, "Hips", 0.9, slot)
        F.add(strand([p, p + (s * 0.02, -0.05, 0.014), p + (s * 0.034, -0.15, 0.012)], 0.02, 0.006, 6, 6, front=(0, 0, 1), tip=0.8), shade(c, -0.05), CLOTH, "Hips", 0.9, slot)
        if bib:
            q0 = surf(bd, 1.18, ang(bd, 1.18, s * 0.082), out + 0.003)
            pts = bezier([q0, (s * 0.092, 1.25, -0.075), (s * 0.086, 1.292, 0.0), (s * 0.05, 1.295, 0.075), (0, 1.29, 0.088)], 12)
            F.add(loft(pts, 0.009, 0.0035, 8, front=(0, 0, -1)), shade(c, -0.08), CLOTH, "Chest", 0.9, slot)
    if pock:
        w = lambda v: coat_w(v)
        pocket(F, bd, 0.0, 0.885, 0.18, 0.10, shade(c, -0.05), out + 0.018, None, CLOTH, slot, 0.1, weight=coat_w)
        F.add(on_body(bd, [(0.0, 0.883), (0.0, 0.787)], 0.005, out + 0.026, 0.0015, 6), shade(c, -0.25), CLOTH, coat_w, 0.9)
    if stripe:
        for y in (1.10, 1.125):
            F.add(on_body(bd, [(-0.095, y), (0.095, y)], 0.012, out + 0.003, 0.002, 12), stripe, CLOTH, "Chest", 0.9)


def hivis(F, bd, c="#F7D417", tape="#E9EEF0", out=0.0215, slot=0, open_=0.018):
    j = wrap(bd, 0.825, out, lambda y: open_ if y < 1.12 else open_ + (0.074 - open_) * min(1.0, (y - 1.12) / 0.14), folds=0.0015, flare=0.05)
    F.add(j, c, CLOTH, body_w, 0.75, slot)
    for y in (0.958, 1.055):
        pts, ns = [], []
        for a in np.linspace(ang(bd, y, open_ + 0.004, out) , 2 * math.pi - ang(bd, y, open_ + 0.004, out), 40):
            pts.append(surf(bd, y, a, out + 0.002)); ns.append(nrm(bd, y, a))
        F.add(ribbon(pts, ns, 0.042, 0.003), tape, METAL, body_w, 0.35)
    for s in (-1, 1):
        pts, ns = strap_over(bd, s * 0.098, 1.07, s * 0.098, 1.07, s * 0.102, out + 0.003)
        F.add(ribbon(pts, ns, 0.036, 0.003), tape, METAL, body_w, 0.35)
        # the armholes, piped
        A_ = AT["Arm" + _side(s)]
        F.add(ring(A_ + (-s * 0.018, -0.012, 0.0), unit((1.0, s * 0.30, 0)), 0.082, 0.006, 26, 7, 0.96), shade(c, -0.25), CLOTH, "Chest", 0.8, slot)
    return j


def dungarees(F, bd, c, stuff=DENIM, slot=BOTTOM, y1=0.10, r1=0.066, **k):
    h = trousers(F, bd, c, slot, stuff, y1=y1, r0=0.092, r1=r1, waist=0.98, fly=False, **k)
    # the bib and the straps
    V, U, faces = [], [], []
    ys = np.linspace(0.955, 1.17, 9)
    nu = 12
    for lay in (0.012, 0.004):
        for y in ys:
            half = np.interp(y, [0.955, 1.03, 1.17], [0.142, 0.115, 0.098])
            for i in range(nu + 1):
                x = (i / nu * 2 - 1) * half
                V.append(surf(bd, y, ang(bd, y, x), lay)); U.append((x, y))
    m = 9 * (nu + 1)
    for j in range(8):
        for i in range(nu):
            q = j * (nu + 1) + i
            faces.append((q, q + nu + 1, q + nu + 2, q + 1))
    edge = [8 * (nu + 1) + i for i in range(nu + 1)] + [j * (nu + 1) + nu for j in range(7, -1, -1)] 
    edge = [j * (nu + 1) for j in range(9)] + edge
    for a, b in zip(edge[:-1], edge[1:]):
        faces.append((a, a + m, b + m, b))
    V = np.array(V)
    q = faces[0]
    if np.cross(V[q[1]] - V[q[0]], V[q[2]] - V[q[0]])[2] > 0:
        faces = [tuple(reversed(f)) for f in faces]
    F.add(Part(V, faces, np.array(U)), c, stuff, body_w, 0.9, slot)
    pocket(F, bd, 0.0, 1.12, 0.11, 0.085, c, 0.012, None, stuff, slot)
    for s in (-1, 1):
        pts, ns = strap_over(bd, s * 0.082, 1.135, s * 0.03, 0.97, s * 0.092, 0.013)
        F.add(ribbon(pts, ns, 0.03, 0.005), shade(c, -0.05), stuff, body_w, 0.9, slot)
        p = surf(bd, 1.15, ang(bd, 1.15, s * 0.082), 0.02)
        F.add(disc(p, nrm(bd, 1.15, ang(bd, 1.15, s * 0.082)), 0.011, 0.005, 14), "#D9B15C", METAL, "Chest", 0.3)
    return h


def scarf(F, c, pattern=STRIPES, second="#FFFFFF", bd=None, tails=True):
    F.add(loft([(0, 1.255, 0.002), (0, 1.268, 0.0), (0, 1.30, -0.002), (0, 1.325, -0.002), (0, 1.332, -0.002)], [0.092, 0.112, 0.116, 0.105, 0.085], [0.084, 0.106, 0.112, 0.102, 0.084], 34, cap0=False, cap1=False,
               bulge=lambda k, a: 0.004 * math.sin(a * 5 + k * 2)), c, KNIT, "Chest", 0.98, 0, pattern, second)
    if tails and bd is not None:
        for s, L in ((-1, 1.0), (1, 1.06)):
            ys = np.linspace(1.262, L, 10)
            pts = [surf(bd, y, ang(bd, y, s * 0.045 - 0.01), 0.022) for y in ys]
            F.add(ribbon(pts, [nrm(bd, y, ang(bd, y, s * 0.045)) for y in ys], 0.066, 0.012), c, KNIT, body_w, 0.98, 0, pattern, second)
            for k in range(6):
                p = pts[-1] + (-0.028 + k * 0.0112, 0, -0.006)
                F.add(loft([p, p - (0, 0.025, 0)], 0.003, 0.003, 5), second if k % 2 else c, KNIT, body_w, 0.98)


# ------------------------------------------------------------------ things they carry

def in_hand(s):
    """The hand's own axes: (towards the body, down along the fingers, forwards)."""
    H = AT["Hand" + _side(s)]
    down = unit(H - AT["Fore" + _side(s)])
    fwd = np.array([0, 0, -1.0])
    inw = unit(np.cross(fwd, down))
    inw = inw if inw[0] * s < 0 else -inw
    M = np.stack([inw, down, fwd], 1)
    return H, M


def held(F, s, part, colour, stuff=PLAIN, rough=0.5, **k):
    """A part made round the origin of the hand's axes, put in the hand."""
    H, M = in_hand(s)
    part.v = part.v @ M.T + H
    v0 = part.v
    q = part.f[0]
    if np.linalg.det(M) < 0:
        part.f = [tuple(reversed(f)) for f in part.f]
    F.add(part, colour, stuff, "Hand" + _side(s), rough, **k)


def briefcase(F, s, c="#6B4426"):
    held(F, s, rbox((0.004, 0.30, 0.0), (0.095, 0.27, 0.40), 0.022), c, PLAIN, 0.4)
    held(F, s, rbox((0.004, 0.30, 0.0), (0.099, 0.012, 0.402), 0.004), shade(c, -0.4), PLAIN, 0.5)
    for z in (-0.11, 0.11):
        held(F, s, rbox((-0.047, 0.25, z), (0.008, 0.03, 0.04), 0.003), "#E0BC62", METAL, 0.3)
        held(F, s, rbox((0.004, 0.162, z * 0.55), (0.018, 0.018, 0.018), 0.004), "#E0BC62", METAL, 0.3)
    held(F, s, loft(bezier([(0.004, 0.165, -0.065), (0.004, 0.09, -0.066), (0.004, 0.072, 0), (0.004, 0.09, 0.066), (0.004, 0.165, 0.065)], 12), 0.011, 0.009, 10, front=(1, 0, 0)), shade(c, -0.25), PLAIN, 0.5)


def phone(F, s, c="#1B1D22", screen="#8FD3F2"):
    held(F, s, rbox((0.030, 0.062, 0.012), (0.011, 0.155, 0.078), 0.005), c, PLAIN, 0.25)
    held(F, s, rbox((0.0362, 0.062, 0.012), (0.002, 0.14, 0.068), 0.0008, None, 1), screen, EYE, 0.12)


def cup(F, s, c="#F3EEE4", lid="#5A3B26", sleeve_="#B98554"):
    """A paper cup, held upright once the forearm is up."""
    R = rot((0, 0, 1), math.pi / 2)
    c0 = np.array([0.036, 0.05, 0.0])
    ax = np.array([0, 0, 1.0])
    held(F, s, loft([c0 - ax * 0.075, c0 - ax * 0.07, c0 + ax * 0.055], [0.030, 0.031, 0.041], [0.030, 0.031, 0.041], 20, front=(1, 0, 0), cap0=0.05, cap1=0.05), c, PLAIN, 0.6)
    held(F, s, loft([c0 - ax * 0.035, c0 + ax * 0.025], [0.0355, 0.0395], [0.0355, 0.0395], 20, front=(1, 0, 0), cap0=0.03, cap1=0.03), sleeve_, CLOTH, 0.9)
    held(F, s, loft([c0 + ax * 0.054, c0 + ax * 0.064, c0 + ax * 0.072], [0.0445, 0.0445, 0.037], [0.0445, 0.0445, 0.037], 20, front=(1, 0, 0), cap0=0.05, cap1=0.05), lid, PLAIN, 0.35)


def handbag(F, s, c="#8A2F3C", big=1.0, gold="#E0BC62"):
    k = big
    held(F, s, rbox((0.0, 0.215 * k, 0.0), (0.10 * k, 0.17 * k, 0.24 * k), 0.028 * k, taper=lambda q: q * np.array([1 + q[1] * 2.2, 1, 1 + q[1] * 0.9])), c, PLAIN, 0.42)
    held(F, s, rbox((-0.03 * k, 0.165 * k, 0.0), (0.075 * k, 0.07 * k, 0.205 * k), 0.02 * k), shade(c, -0.12), PLAIN, 0.42)
    held(F, s, ball((-0.07 * k, 0.195 * k, 0), 0.011 * k, 10, 7), gold, METAL, 0.25)
    for x in (-0.03, 0.03):
        held(F, s, loft(bezier([(x * k, 0.14 * k, -0.07 * k), (x * 0.4 * k, 0.05, -0.06 * k), (0.002, 0.052, 0), (x * 0.4 * k, 0.05, 0.06 * k), (x * k, 0.14 * k, 0.07 * k)], 12), 0.006, 0.006, 8), shade(c, -0.2), PLAIN, 0.45)


def tote(F, s, c="#EDE3CD", goods=True, mark="#2F6B4F"):
    held(F, s, rbox((0.0, 0.29, 0.0), (0.12, 0.30, 0.30), 0.03, taper=lambda q: q * np.array([1 + q[1] * 1.4, 1, 1])), c, CLOTH, 0.95)
    held(F, s, rbox((-0.066, 0.30, 0.0), (0.006, 0.09, 0.13), 0.002), mark, CLOTH, 0.9)
    held(F, s, loft(bezier([(0, 0.15, -0.09), (0, 0.055, -0.05), (0, 0.055, 0.05), (0, 0.15, 0.09)], 10), 0.012, 0.004, 8, front=(1, 0, 0)), shade(c, -0.1), CLOTH, 0.95)
    if goods:
        for (x, z, r, L, col) in ((0.02, 0.07, 0.026, 0.2, "#D9A05B"), (-0.02, 0.10, 0.026, 0.17, "#C98A45")):
            held(F, s, loft([(x, 0.18, z), (x - 0.01, 0.18 - L * 0.5, z + 0.012), (x - 0.02, 0.18 - L, z + 0.03)], [r, r, r * 0.8], [r, r, r * 0.8], 12), col, SKIN, 0.7)
        for k in range(6):
            a = k * 1.05
            held(F, s, strand([(0.0, 0.16, -0.08), (0.03 * math.cos(a), 0.10, -0.08 + 0.03 * math.sin(a)), (0.06 * math.cos(a), 0.06, -0.09 + 0.06 * math.sin(a))], 0.04, 0.008, 6, 6), ("#4E9B47", "#6DB859")[k % 2], CLOTH, 0.8)


def cane(F, s, c="#6B4426"):
    held(F, s, loft([(0.03, 0.05, 0.03), (0.03, 0.35, 0.03), (0.03, 0.74, 0.03)], [0.0125, 0.0115, 0.010], [0.0125, 0.0115, 0.010], 12), c, PLAIN, 0.35)
    held(F, s, loft(bezier([(0.03, 0.06, 0.03), (0.03, 0.02, 0.03), (0.03, 0.02, -0.03), (0.03, 0.055, -0.045)], 10), 0.0135, 0.0135, 12), c, PLAIN, 0.35)
    held(F, s, loft([(0.03, 0.725, 0.03), (0.03, 0.752, 0.03)], 0.0155, 0.0155, 12), "#22211F", PLAIN, 0.8)


def clipboard(F, s):
    held(F, s, rbox((0.045, 0.06, 0.05), (0.008, 0.30, 0.22), 0.004), "#8A5A32", PLAIN, 0.6)
    held(F, s, rbox((0.051, 0.065, 0.05), (0.004, 0.27, 0.195), 0.001, None, 1), "#FBFAF5", CLOTH, 0.9)
    held(F, s, rbox((0.055, -0.075, 0.05), (0.012, 0.025, 0.08), 0.004), "#C9CED4", METAL, 0.3)
    for k in range(7):
        held(F, s, rbox((0.0535, -0.02 + k * 0.026, 0.045), (0.001, 0.004, 0.14 - 0.03 * (k % 3)), 0.0004, None, 1), "#59616B", CLOTH, 0.9)


def crossbag(F, bd, c, side=1, slot=0, strap=None, y=0.86):
    """On a strap across the chest, at the hip."""
    strap = strap or shade(c, -0.25)
    pts, ns = [], []
    N = 26
    for k in np.linspace(0, 1, N):       # up the front from the hip to the other shoulder
        yy = 0.90 + (1.235 - 0.90) * k
        x = side * (0.14 - 0.24 * k)
        a = ang(bd, yy, np.clip(x, -0.13, 0.13))
        pts.append(surf(bd, yy, a, 0.018)); ns.append(nrm(bd, yy, a))
    xt = -side * 0.10
    f, b = pts[-1], surf(bd, 1.235, math.pi - ang(bd, 1.235, xt), 0.018)
    for k in (0.25, 0.5, 0.75):
        p = f * (1 - k) + b * k
        p[1] = 1.24 + 0.036 * math.sin(k * math.pi)
        pts.append(p); ns.append(unit((0.2 * -side, 1.0, (k - 0.5) * 1.6)))
    for k in np.linspace(0, 1, N):
        yy = 1.235 + (0.90 - 1.235) * k
        x = side * (-0.10 + 0.24 * k)
        a = math.pi - ang(bd, yy, np.clip(x, -0.13, 0.13))
        pts.append(surf(bd, yy, a, 0.018)); ns.append(nrm(bd, yy, a))
    F.add(ribbon(pts, ns, 0.032, 0.006), strap, CLOTH, body_w, 0.85)
    w = bd.at(y)[0]
    c0 = np.array([side * (w + 0.062), y - 0.03, 0.01])
    F.add(rbox(c0, (0.085, 0.20, 0.26), 0.022), c, CLOTH, "Hips", 0.8, slot)
    F.add(rbox(c0 + (side * 0.012, 0.045, 0), (0.085, 0.12, 0.266), 0.02), shade(c, -0.1), CLOTH, "Hips", 0.8, slot)
    F.add(rbox(c0 + (side * 0.055, 0.0, 0), (0.01, 0.022, 0.035), 0.004), "#D9B15C", METAL, "Hips", 0.3)


def backpack(F, bd, c, slot=0, second=None, big=1.0, roll=None):
    second = second or shade(c, -0.25)
    z = surf(bd, 1.08, math.pi, 0.0)[2]
    k = big
    F.add(rbox((0, 1.06, z + 0.085 * k), (0.27 * k, 0.36 * k, 0.16 * k), 0.055 * k), c, CLOTH, "Chest", 0.85, slot)
    F.add(rbox((0, 0.99, z + 0.17 * k), (0.21 * k, 0.17 * k, 0.05 * k), 0.022 * k), shade(c, -0.08), CLOTH, "Chest", 0.85, slot)
    F.add(rbox((0, 1.19, z + 0.085 * k), (0.276 * k, 0.12 * k, 0.17 * k), 0.05 * k), second, CLOTH, "Chest", 0.85)
    for s in (-1, 1):
        F.add(rbox((s * 0.06, 1.085, z + 0.186 * k), (0.014, 0.12, 0.012), 0.004), "#D9B15C", METAL, "Chest", 0.35)
        pts, ns = strap_over(bd, s * 0.125, 0.99, s * 0.09, 1.15, s * 0.108, 0.016)
        F.add(ribbon(pts, ns, 0.04, 0.01), second, CLOTH, body_w, 0.85)
        F.add(loft([(s * 0.15 * k, 0.98, z + 0.09 * k), (s * 0.15 * k, 1.10, z + 0.09 * k)], [0.034, 0.034], [0.034, 0.034], 14), "#4D96C9" if s > 0 else c, PLAIN, "Chest", 0.35)
    F.add(loft(bezier([(-0.03, 1.25, z + 0.05), (0, 1.30, z + 0.05), (0.03, 1.25, z + 0.05)], 8), 0.006, 0.006, 8), second, CLOTH, "Chest", 0.85)
    if roll:
        F.add(loft([(-0.17, 0.865, z + 0.085), (0.17, 0.865, z + 0.085)], 0.055, 0.055, 20, bulge=lambda i, a: 0.0015 * math.sin(a * 14), cap0=0.1, cap1=0.1), roll, CLOTH, "Chest", 0.95)


def camera(F, bd):
    y = 1.06
    p = surf(bd, y, 0, 0.0)
    z = p[2] - 0.045
    F.add(rbox((0, y, z), (0.135, 0.085, 0.055), 0.012), "#26282D", PLAIN, "Chest", 0.5)
    F.add(rbox((0, y + 0.018, z - 0.0285), (0.134, 0.036, 0.003), 0.001, None, 1), "#B9BEC4", METAL, "Chest", 0.35)
    F.add(loft([(0, y - 0.004, z - 0.025), (0, y - 0.004, z - 0.06), (0, y - 0.004, z - 0.085)], [0.034, 0.034, 0.031], [0.034, 0.034, 0.031], 22, front=(0, 1, 0), cap0=0.05, cap1=0.05), "#17181B", PLAIN, "Chest", 0.35)
    F.add(ball((0, y - 0.004, z - 0.084), (0.024, 0.024, 0.008), 16, 8), "#35506E", EYE, "Chest", 0.05)
    F.add(rbox((0.045, y + 0.047, z), (0.02, 0.012, 0.02), 0.004), "#D94F3D", PLAIN, "Chest", 0.4)
    for s in (-1, 1):
        pts = bezier([(s * 0.066, y + 0.03, z), surf(bd, 1.17, ang(bd, 1.17, s * 0.085), 0.018), (s * 0.095, 1.262, -0.055), (s * 0.085, 1.30, 0.02), (0, 1.30, 0.092)], 16)
        F.add(loft(pts, 0.010, 0.003, 8, front=(0, 0, -1)), "#7A2E2E", CLOTH, "Chest", 0.8)


def lanyard(F, bd, c="#2F6FB6", card="#FFFFFF", out=0.012):
    for s in (-1, 1):
        ys = np.linspace(1.25, 1.075, 9)
        pts = [surf(bd, y, ang(bd, y, s * np.interp(y, [1.075, 1.25], [0.006, 0.072])), out) for y in ys]
        F.add(ribbon(pts, [nrm(bd, y, 0) for y in ys], 0.011, 0.002), c, CLOTH, "Chest", 0.8)
    p = surf(bd, 1.03, 0, out + 0.003)
    F.add(rbox(p, (0.062, 0.085, 0.004), 0.002), card, PLAIN, "Chest", 0.35)
    F.add(rbox(p + (-0.012, 0.006, -0.0025), (0.024, 0.032, 0.001), 0.0004, None, 1), "#E3B493", CLOTH, "Chest", 0.6)
    F.add(rbox(p + (0.0, 0.034, -0.0025), (0.062, 0.014, 0.001), 0.0004, None, 1), c, CLOTH, "Chest", 0.6)


def pearls(F, bd, c="#FBF5EA"):
    for k in range(17):
        a = math.radians(-64 + 8 * k)
        p = surf(bd, 1.245 - 0.032 * math.cos(a) ** 2, 0, 0.0)
        q = np.array([math.sin(a) * 0.098, 1.262 - 0.044 * math.cos(a) ** 3, 0])
        aa = ang(bd, q[1], q[0])
        F.add(ball(surf(bd, q[1], aa, 0.013), 0.0088, 10, 7), c, EYE, "Chest", 0.18)


def earrings(F, part, c="#E0BC62", drop=0.02):
    for s in (-1, 1):
        p, _ = hit(part, (s * 0.5, 1.462, 0.008), (-s, 0, 0))
        if p is None:
            continue
        F.add(ball(p + (s * 0.014, -0.004, -0.002), 0.0062, 9, 6), c, METAL, "Head", 0.25)
        if drop:
            F.add(ball(p + (s * 0.014, -0.004 - drop, -0.002), (0.0068, 0.010, 0.0068), 9, 6), c, METAL, "Head", 0.25)


def watch(F, s, c="#22242A", face="#F4F1EA"):
    path, _ = arm_path(s, ARM_U + ARM_F - 0.026, ARM_U + ARM_F - 0.006)
    F.add(loft(path, 0.0365, 0.0365, 16, cap0=0.1, cap1=0.1), c, PLAIN, "Fore" + _side(s), 0.5)
    m = path.mean(0) + (s * 0.036, 0, 0.0)
    F.add(disc(m, (s, -0.28, 0), 0.016, 0.009, 14), "#D9B15C", METAL, "Fore" + _side(s), 0.25)
    F.add(disc(m + (s * 0.0045, 0, 0), (s, -0.28, 0), 0.0125, 0.003, 14), face, EYE, "Fore" + _side(s), 0.2)


def tattoo(F, s, c="#35506E"):
    for k in range(5):
        path, _ = arm_path(s, ARM_U + 0.05 + 0.022 * k, ARM_U + 0.056 + 0.022 * k, 0.003)
        r = np.interp(ARM_U + 0.05 + 0.022 * k, [ARM_U, ARM_U + 0.07, ARM_U + ARM_F], [0.0382, 0.0425, 0.0322])
        F.add(loft(path, r, r, 18, cap0=False, cap1=False, bulge=lambda i, a: 0.0006 * math.sin(a * 6 + k)), c, SKIN, "Fore" + _side(s), 0.65)


def pram(F, c="#3E6FA8", inside="#F4EFE4"):
    """Pushed ahead: its handle where the hands are, its wheels on the ground."""
    z = -0.86
    F.add(loft([(0, 0.56, z + 0.36), (0, 0.55, z + 0.26), (0, 0.545, z), (0, 0.55, z - 0.26), (0, 0.57, z - 0.36)], [0.15, 0.19, 0.20, 0.19, 0.15], [0.115, 0.15, 0.155, 0.15, 0.115], 28, power=3.0, front=(0, 1, 0), cap0=0.2, cap1=0.2), c, CLOTH, "Root", 0.85, TOP)
    F.add(loft([(0, 0.698, z + 0.33), (0, 0.70, z), (0, 0.698, z - 0.33)], [0.145, 0.188, 0.145], [0.014, 0.018, 0.014], 24, front=(0, 1, 0)), inside, CLOTH, "Root", 0.95)
    # the hood: a quarter of a ball in folds
    V, U, faces = [], [], []
    n, m = 14, 18
    for i in range(n + 1):
        e = math.radians(8 + 108 * i / n)
        r = 0.27 + 0.007 * (1 if i % 3 == 0 else 0)
        for j in range(m + 1):
            a = math.pi * j / m
            V.append((math.cos(a) * 0.205, 0.68 + math.sin(a) * math.sin(e) * r, z - 0.10 - math.sin(a) * math.cos(e) * r * 1.0))
            U.append((a * 0.2, e * 0.27))
    for i in range(n):
        for j in range(m):
            q = i * (m + 1) + j
            faces.append((q, q + 1, q + m + 2, q + m + 1))
    V = np.array(V)
    inner = (V - (0, 0.68, z - 0.10)) * 0.94 + (0, 0.68, z - 0.10)
    k = len(V)
    q = faces[(n // 2) * m + m // 2]
    out_ = np.cross(V[q[1]] - V[q[0]], V[q[2]] - V[q[0]]).dot(V[q[0]] - (0, 0.68, z - 0.10)) > 0
    f1 = faces if out_ else [tuple(reversed(f)) for f in faces]
    F.add(Part(V, f1, np.array(U)), c, CLOTH, "Root", 0.85, TOP)
    F.add(Part(inner, [tuple(reversed(f)) for f in f1], np.array(U)), inside, CLOTH, "Root", 0.95)
    # the baby, or at least its bonnet
    F.add(ball((0, 0.755, z - 0.14), (0.066, 0.066, 0.062), 18, 12), "#F2C4A6", SKIN, "Root", 0.6)
    F.add(ball((0, 0.768, z - 0.157), (0.072, 0.07, 0.062), 18, 12), "#FFFFFF", KNIT, "Root", 0.95)
    for s in (-1, 1):
        F.add(ball((s * 0.024, 0.772, z - 0.082), 0.0085, 8, 6), "#1B1512", EYE, "Root", 0.1)
    F.add(ball((0, 0.745, z - 0.078), (0.012, 0.012, 0.009), 8, 6), "#F2C14E", PLAIN, "Root", 0.4)
    F.add(loft([(0, 0.73, z - 0.02), (0, 0.745, z + 0.10), (0, 0.725, z + 0.30)], [0.15, 0.17, 0.14], [0.03, 0.04, 0.03], 20, front=(0, 1, 0)), "#F2E3C4", KNIT, "Root", 0.95, 0, DOTS, c)
    # the frame, the handle, the wheels
    steel = "#C9CED4"
    for s in (-1, 1):
        F.add(loft(bezier([(s * 0.175, 0.50, z + 0.30), (s * 0.18, 0.72, z + 0.42), (s * 0.18, 0.93, z + 0.46), (s * 0.18, 0.955, z + 0.50)], 12), 0.011, 0.011, 9), steel, METAL, "Root", 0.25)
        F.add(loft([(s * 0.175, 0.47, z + 0.22), (s * 0.185, 0.135, z - 0.27)], 0.011, 0.011, 9), steel, METAL, "Root", 0.25)
        F.add(loft([(s * 0.175, 0.47, z - 0.22), (s * 0.185, 0.135, z + 0.27)], 0.011, 0.011, 9), steel, METAL, "Root", 0.25)
        for dz in (-0.27, 0.27):
            w = np.array([s * 0.205, 0.135, z + dz])
            F.add(ring(w, (1, 0, 0), 0.118, 0.016, 26, 8), "#26282D", PLAIN, "Root", 0.8)
            F.add(ring(w, (1, 0, 0), 0.10, 0.006, 26, 6), steel, METAL, "Root", 0.25)
            F.add(ball(w, (0.024, 0.02, 0.02), 10, 7), steel, METAL, "Root", 0.3)
            for k in range(6):
                a = k * math.pi / 3
                F.add(loft([w, w + (0, 0.10 * math.cos(a), 0.10 * math.sin(a))], 0.0032, 0.0032, 5), steel, METAL, "Root", 0.25)
    F.add(loft([(-0.185, 0.955, z + 0.50), (0.185, 0.955, z + 0.50)], 0.015, 0.015, 12), "#5A3B26", PLAIN, "Root", 0.6)
    F.add(rbox((0, 0.30, z), (0.30, 0.10, 0.44), 0.03), shade(c, -0.3), CLOTH, "Root", 0.9)


def plank(F):
    """On the right shoulder, end to end across the whole pavement."""
    F.add(rbox((0.205, 1.345, 0.05), (0.17, 0.042, 2.3), 0.006), "#D9AE74", WOOD, "Chest", 0.8)
    for z in (-1.02, 1.12):
        F.add(rbox((0.205, 1.345, z), (0.174, 0.046, 0.05), 0.004), "#D94F3D", CLOTH, "Chest", 0.8)


def map_(F, c="#F4EBD2"):
    """Unfolded, the wrong way up."""
    V, U, faces = [], [], []
    n, m = 16, 8
    for i in range(n + 1):
        x = -0.20 + 0.40 * i / n
        z = 0.012 * abs(((i / n * 4) % 2) - 1)
        for j in range(m + 1):
            y = -0.12 + 0.24 * j / m
            V.append((x, y, z + 0.02 * (y / 0.12) ** 2)); U.append((x, y))
    for i in range(n):
        for j in range(m):
            q = i * (m + 1) + j
            faces.append((q, q + 1, q + m + 2, q + m + 1))
    V = np.array(V) @ rot((1, 0, 0), -0.75).T + (0, 1.175, -0.40)
    F.add(Part(V, faces, np.array(U)), c, CLOTH, "Chest", 0.9)
    F.add(Part(V + (0, 0.0012, 0.0012), [tuple(reversed(f)) for f in faces], np.array(U)), "#BFD9C4", CLOTH, "Chest", 0.9, 0, PLAID, "#F2C14E")
