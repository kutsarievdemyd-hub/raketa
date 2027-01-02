"""THE BACKBREAKER, LAVALAND's roller coaster: track, legs, station, the stairs up the hill and its cars (see arch_kit.py;
coaster.py has its way, scripts/park.gd makes it go)

    cd pivot-game/tools; ONLY=vp_track blender -b --python make_coaster.py
vp_track is measured from park_plan.HUB; the cars' origin is the middle of the track at the rails' height.
"""
import json
import os
import sys

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import numpy as np  # noqa: E402

import coaster  # noqa: E402
import park_plan as plan  # noqa: E402
from make_park import *  # noqa: E402,F401,F403

HERE = os.path.dirname(os.path.abspath(__file__))
TRACK = F("#F2B21E", 0.35)
TIES = F("#D8362E", 0.45)
LEGS = F("#F4F1E8", 0.45)
FEET = F("#D8362E", 0.5)
CHAIN = F("#2A2C30", 0.6, 0.5)
PLASTIC = F("#1F5FA8", 0.4)
SPINE = 0.56                      # how far below the rails the big pipe runs
GAUGE = 0.56


class Land:
    def __init__(s):
        d = os.path.join(HERE, "isle_raw", "volcano")
        j = json.load(open(d + ".json"))
        s.x0, s.z0 = j["x0"], j["z0"]
        s.h = np.fromfile(d + "_h.bin", np.float32).reshape(j["nz"], j["nx"])

    def at(s, x, z):
        u, v = (x - s.x0) / 2, (z - s.z0) / 2
        a, b = int(u), int(v)
        fu, fv = u - a, v - b
        h = s.h
        return float(h[b, a] * (1 - fu) * (1 - fv) + h[b, a + 1] * fu * (1 - fv) + h[b + 1, a] * (1 - fu) * fv + h[b + 1, a + 1] * fu * fv)


def B(v):
    """From the game's axes to the model's."""
    return Vector((float(v[0]) - plan.HUB[0], -(float(v[2]) - plan.HUB[1]), float(v[1])))


def D(v):
    return Vector((float(v[0]), -float(v[2]), float(v[1])))


def bar_box(a, b, w):
    """A solid box along a bar from a to b."""
    d = b - a
    q = d.to_track_quat("Z", "Y").to_euler()
    m = (a + b) / 2
    return (m.x, m.y, m.z, w, w, d.length, (q.x, q.y, q.z))


def frame_box(p, t, u, long, wide, high, dz):
    """A solid box lying along the track: `dz` above the rails."""
    s = t.cross(u).normalized()
    m = Matrix((s, t, u)).transposed()
    q = m.to_euler()
    c = p + u * dz
    return (c.x, c.y, c.z, wide, long, high, (q.x, q.y, q.z))


def vp_track():
    a = Arch("vp_track")
    w = coaster.way()
    land = Land()
    P, U, Tn, v = w["p"], w["up"], w["t"], w["v"]
    n, ds = len(P), w["ds"]
    S = np.cross(Tn, U)
    S /= np.linalg.norm(S, axis=1)[:, None]
    ring = plan.smooth_line(plan.RING + plan.RING[:1], 3.0)

    # ---------------- what holds it up
    mid = P + U * 0.75                                       # (the middle of whoever rides there)
    sx, sz = coaster.STATION[2], 0

    def free(p, q, i, r):
        """Whether a leg from p to q (game's axes) stays clear of the trains, the paths, the road."""
        k = max(3, int(np.linalg.norm(q - p) / 0.7))
        for f in np.linspace(0, 1, k):
            c = p + (q - p) * f
            d = np.linalg.norm(mid - c, axis=1)
            j = np.abs(np.arange(n) - i)
            j = np.minimum(j, n - j)
            d[j < 9] = 99
            if d.min() < 2.0 + r:
                return False
            hi = c[1] - max(0.0, land.at(c[0], c[2]))
            if hi < 4.5 and plan.off(c[0], c[2]) < 0.35 + r:
                return False
            if hi < 5.5 and np.hypot(ring[:, 0] - c[0], ring[:, 1] - c[2]).min() < 4.6 + r:
                return False
            if hi < 9 and plan.taken(c[0], c[2]) < 0.4 + r:
                return False
            # (the platform and its roof stand here)
            if coaster.STATION[0] - 3 < c[0] < coaster.STATION[1] + 3 and 658.0 < c[2] < 669.0 and hi < 7:
                return False
        return True

    legs = []                                                # [where along the track, its name]
    solid = {}

    def leg(name, objs, boxes, at):
        legs.append((at, name))
        a.part(name, objs, col=boxes, made="metal")

    def foot(p, r=0.42):
        g = land.at(p[0], p[2])
        q = B((p[0], g, p[2]))
        return [cyl(r, 1.1, (q.x, q.y, q.z - 0.35), CONC, verts=12), cyl(r * 0.62, 0.09, (q.x, q.y, q.z + 0.24), FEET, verts=12)]

    def pole(p, q, r):
        return tube([B(p), B(q)], r, LEGS, n=9 if r > 0.13 else 6, cap=False)

    loop = [i for i in range(n) if U[i][1] < 0.42 and 736 < P[i][2] < 775]
    first, last = min(loop), max(loop)
    skip = set(range(first - 10, last + 11))
    i, c = 6, 0
    tries = [0, 2, -2, 4, -4, 6, -6, 8, -8, 10, -10]
    while i < n - 4:
        gap = 9.0 if P[i][1] < 14 else 12.5 if P[i][1] - land.at(P[i][0], P[i][2]) > 14 else 10.5
        in_station = coaster.STATION[0] - 4 < P[i][0] < coaster.STATION[1] + 4 and abs(P[i][2] - coaster.STATION[2]) < 1.5
        if in_station or i in skip:
            i += 4
            continue
        done = False
        for t in tries:
            k = i + t
            if k < 2 or k > n - 3 or k in skip:
                continue
            top = P[k] - U[k] * (SPINE + 0.10)
            g = max(-3.0, land.at(top[0], top[2]))
            h = top[1] - g
            side = np.array([S[k][0], 0, S[k][2]])
            side /= max(np.linalg.norm(side), 1e-6)
            fwd = np.array([Tn[k][0], 0, Tn[k][2]])
            fwd /= max(np.linalg.norm(fwd), 1e-6)
            if h < 0.5:
                done = True
                break
            plans = []
            if h < 6.5:
                plans += [[(0, 0)]]
                plans += [[(s * e, 0)] for e in (0.22, 0.4) for s in (1, -1)]
            elif h < 15:
                plans += [[(e, 0), (-e, 0)] for e in (0.17, 0.12, 0.22)] + [[(0, 0)]] + [[(s * e, 0), (0, 0)] for e in (0.2, 0.3) for s in (1, -1)] + [[(s * 0.2, 0)] for s in (1, -1)]
            else:
                plans += [[(e, 0), (-e, 0)] for e in (0.15, 0.11, 0.19, 0.08)] + [[(e, 0.06), (-e, -0.06)] for e in (0.12,)] + [[(s * e, 0), (0, 0)] for e in (0.16, 0.24) for s in (1, -1)] + [[(0, 0)]]
            for pl in plans:
                feet = []
                for e, f in pl:
                    q = top + side * e * h + fwd * f * h
                    q[1] = land.at(q[0], q[2]) - 0.25
                    # (the slope: the leg goes on down until it meets the ground)
                    feet.append(q)
                r = 0.13 if h < 6.5 else 0.17 if h < 15 else 0.24
                if all(free(top - np.array([0, 0.5, 0]), q, k, r) and land.at(q[0], q[2]) > 0.0 - 0.2 for q in feet):
                    o, b = [], []
                    for q in feet:
                        o += [pole(top, q, r)] + foot(q, 0.42 if h < 15 else 0.62)
                        b.append(bar_box(B(top), B(q), r * 2))
                    if len(feet) == 2:
                        # rungs and braces between the two
                        m = max(1, int(h / 7.5))
                        ps = [[top + (q - top) * (f / (m + 0.35)) for f in range(1, m + 1)] for q in feet]
                        for f in range(m):
                            o.append(pole(ps[0][f], ps[1][f], r * 0.55))
                            if f:
                                o.append(pole(ps[0][f - 1], ps[1][f], r * 0.42))
                                o.append(pole(ps[1][f - 1], ps[0][f], r * 0.42))
                    # the saddle it holds the pipe with
                    o.append(cyl(0.3, 0.16, tuple(B(top + U[k] * 0.02)), FEET, verts=12))
                    leg("Leg%d" % c, o, b, k)
                    c += 1
                    done = True
                    break
            if done:
                i = k
                break
        if not done:
            print("no room for a leg at", np.round(P[i], 1))
        i += max(4, int(gap / ds))

    # the loop: a frame each side of it, arms to the pipe where it stands upright and on top
    lp = [i for i in range(first - 8, last + 9)]
    tp = max(lp, key=lambda i: P[i][1])
    cx = P[tp][0]
    for s in (-1, 1):
        x = cx + s * 5.4
        ztop = P[tp][2]
        o, b = [], []
        crown = np.array([cx + s * 2.4, P[tp][1] + 1.3, ztop])
        for d in (-1, 1):
            q = np.array([x + s * 1.2, 0.0, ztop + d * 7.2])
            q[1] = land.at(q[0], q[2]) - 0.25
            o += [pole(crown, q, 0.24)] + foot(q, 0.62)
            b.append(bar_box(B(crown), B(q), 0.48))
        for f in (0.36, 0.7):
            e = [crown + (np.array([x + s * 1.2, -0.25, ztop + d * 7.2]) - crown) * f for d in (-1, 1)]
            o.append(pole(e[0], e[1], 0.13))
        legs.append((tp, "Loop%d" % (s + 1)))
        a.part("Loop%d" % (s + 1), o, col=b, made="metal")
    # (the arms: they go with the frames)
    o = [pole(np.array([cx - 2.4, P[tp][1] + 1.3, P[tp][2]]), np.array([cx + 2.4, P[tp][1] + 1.3, P[tp][2]]), 0.2)]
    for i in lp:
        pass
    for d in (-1, 1):
        # where it goes straight up, and straight down again
        k = max(lp, key=lambda i: d * P[i][2])
        at = P[k] - U[k] * SPINE
        s = -1 if at[0] < cx else 1
        frac = (P[tp][1] + 1.3 - at[1]) / (P[tp][1] + 1.55)
        leg_at = np.array([cx + s * (2.4 + (5.4 + 1.2 - 2.4) * frac), at[1], P[tp][2] + d * 7.2 * frac])
        o.append(pole(at, leg_at, 0.15))
        other = np.array([cx - s * (2.4 + (5.4 + 1.2 - 2.4) * frac), at[1], P[tp][2] + d * 7.2 * frac])
        o.append(pole(at, other, 0.12))
    k = tp
    o.append(pole(P[k] - U[k] * SPINE, np.array([cx, P[tp][1] + 1.3, P[tp][2]]), 0.18))
    a.part("LoopArms", o, col=None, on=["Loop0", "Loop2"], made="metal", ghost=True)

    # ---------------- the track, in pieces
    size = 24
    pieces = n // size
    for k in range(pieces):
        i0 = k * size
        i1 = (k + 1) * size if k < pieces - 1 else n
        idx = [i0]
        for i in range(i0 + 1, i1 + 1):
            j = idx[-1]
            turn = max(np.degrees(np.arccos(np.clip(Tn[i % n] @ Tn[j % n], -1, 1))), np.degrees(np.arccos(np.clip(U[i % n] @ U[j % n], -1, 1))))
            if i == i1 or turn > 7.0 or (i - j) * ds >= 3.9:
                idx.append(i)
        q = [i % n for i in idx]
        o = []
        for s in (-1, 1):
            o.append(ribbon([B(P[i] + S[i] * s * GAUGE) for i in q], [D(S[i]) for i in q], [D(U[i]) for i in q], 0.058, 6, TRACK))
        o.append(ribbon([B(P[i] - U[i] * SPINE) for i in q], [D(S[i]) for i in q], [D(U[i]) for i in q], 0.17, 9, TRACK))
        lift = P[q[0]][0] > 840 and v[q[0]] < 5.3 and P[q[-1]][1] > P[q[0]][1] + 1.0
        if lift:
            o.append(ribbon([B(P[i] - U[i] * 0.09) for i in q], [D(S[i]) for i in q], [D(U[i]) for i in q], 0.05, 4, CHAIN))
        # the ties: a plate each, from the pipe to both rails
        m = int(round((i1 - i0) * ds / 1.3))
        vs, fs = [], []
        for e in range(m):
            i = int(i0 + (e + 0.5) * (i1 - i0) / m) % n
            p, s_, u_, t_ = B(P[i]), D(S[i]), D(U[i]), D(Tn[i]) * 0.035
            tri = [p + s_ * -GAUGE + u_ * -0.02, p + s_ * GAUGE + u_ * -0.02, p + s_ * 0.12 + u_ * -(SPINE - 0.06), p + s_ * -0.12 + u_ * -(SPINE - 0.06)]
            b0 = len(vs)
            vs += [tuple(x - t_) for x in tri] + [tuple(x + t_) for x in tri]
            fs += [(b0, b0 + 1, b0 + 2, b0 + 3), (b0 + 7, b0 + 6, b0 + 5, b0 + 4), (b0, b0 + 4, b0 + 5, b0 + 1), (b0 + 1, b0 + 5, b0 + 6, b0 + 2), (b0 + 3, b0 + 7, b0 + 4, b0), (b0 + 2, b0 + 6, b0 + 7, b0 + 3)]
        o.append(raw(vs, fs, TIES, "Ties", out=True))
        col = []
        # what's solid about it: a box for every bit that's straight enough
        j = 0
        while j < len(idx) - 1:
            e = j + 1
            while e < len(idx) - 1 and (idx[e + 1] - idx[j]) * ds < 6.2 and np.degrees(np.arccos(np.clip(Tn[idx[e + 1] % n] @ Tn[idx[j] % n], -1, 1))) < 16:
                e += 1
            p, r = B(P[idx[j] % n]), B(P[idx[e] % n])
            mm = ((idx[j] + idx[e]) // 2) % n
            t = (r - p).normalized()
            u = D(U[mm])
            u = (u - t * u.dot(t)).normalized()
            col.append(frame_box((p + r) / 2, t, u, (r - p).length, 1.24, 0.62, -0.28))
            j = e
        walk = None
        if lift:
            # stairs beside it, for whoever has to walk down when the chain breaks
            lo, hi, rail, tread = [], [], [], []
            step_pts = []
            for i in q:
                h_ = np.array([S[i][0], 0, S[i][2]])
                h_ /= np.linalg.norm(h_)
                # (on the side away from the volcano)
                sd = h_ if h_[0] < 0 else -h_
                base = P[i] + np.array([0, -0.12, 0])
                step_pts.append((base + sd * 0.82, base + sd * 1.62, sd))
            f0 = [B(e[0]) for e in step_pts]
            f1 = [B(e[1]) for e in step_pts]
            for g in range(len(step_pts) - 1):
                d = (np.linalg.norm(step_pts[g + 1][0] - step_pts[g][0]))
                mm = max(1, int(d / 0.52))
                for e in range(mm):
                    f = (e + 0.5) / mm
                    pa, pb = f0[g].lerp(f0[g + 1], f), f1[g].lerp(f1[g + 1], f)
                    c_ = (pa + pb) / 2
                    tread.append(beamish(pa, pb, 0.30, 0.035, PLANK))
            o += [joined_boxes(tread, PLANK)]
            for pts, dz in ((f1, 1.0), (f1, 0.55), (f1, -0.06), (f0, -0.06)):
                o.append(tube([p + Vector((0, 0, dz)) for p in pts], 0.028 if dz > 0 else 0.05, LEGS, n=5))
            for g in range(len(f1)):
                o.append(tube([f1[g] + Vector((0, 0, -0.06)), f1[g] + Vector((0, 0, 1.0))], 0.024, LEGS, n=5))
                # and what it hangs on
                pipe = B(P[q[g]] - U[q[g]] * SPINE)
                o.append(tube([pipe, f1[g] + Vector((0, 0, -0.08))], 0.05, LEGS, n=5))
            wv = [tuple(p + Vector((0, 0, 0.02))) for p in f0] + [tuple(p + Vector((0, 0, 0.02))) for p in f1]
            m_ = len(f0)
            wq = raw(wv, [(g, g + 1, m_ + g + 1, m_ + g) for g in range(m_ - 1)], PLANK, "Stairs", out=False)
            if sum(p.normal.z for p in wq.data.polygons) < 0:
                wq.data.flip_normals()
            walk = [wq]
        near = [nm for at, nm in legs if i0 - 14 <= at <= i1 + 14]
        a.part("Track%d" % k, o, col=col, made="metal", on=near or None, walk=walk)
    print("TRACK", pieces, "pieces,", c, "legs")
    # the way itself, for the game: every metre, where and which way's up, and when it's there
    for i in range(0, n, 2):
        g = P[i]
        a.info["spots"].setdefault("track", []).append([round(float(x), 3) for x in (g[0] - plan.HUB[0], g[1], g[2] - plan.HUB[1])] + [0.0])
        a.info["spots"].setdefault("up", []).append([round(float(x), 4) for x in U[i]] + [round(float(v[i]), 3)])
    a.info["spots"]["start"] = [[w["i0"] / 2.0, round(ds * 2, 5), round(w["secs"], 3), 0.0]]
    station(a, w)
    a.save()


def ribbon(pts, side, up, r, m, material):
    """A pipe along a line that comes with its own sides and ups: it doesn't twist over the loop's top."""
    vs, fs = [], []
    k = len(pts)
    for p, s, u in zip(pts, side, up):
        for j in range(m):
            f = 2 * math.pi * (j + 0.5) / m
            vs.append(tuple(p + s * (math.cos(f) * r) + u * (math.sin(f) * r)))
    for i in range(k - 1):
        for j in range(m):
            q = (j + 1) % m
            fs.append((i * m + j, i * m + q, (i + 1) * m + q, (i + 1) * m + j))
    o = raw(vs, fs, material, "Pipe", smooth=True, angle=70.0, out=False)
    # (its skin looks outwards)
    p = o.data.polygons[0]
    c = sum((Vector(vs[j]) for j in range(m)), Vector()) / m
    if (p.center - c).dot(p.normal) < 0:
        o.data.flip_normals()
    return o


def beamish(a, b, wide, high, m):
    """The corners of a tread from a to b (they're made into one mesh later)."""
    d = b - a
    t = Vector((-d.y, d.x, 0)).normalized() * wide / 2
    z = Vector((0, 0, high / 2))
    return [a - t - z, b - t - z, b + t - z, a + t - z, a - t + z, b - t + z, b + t + z, a + t + z]


def joined_boxes(boxes, m):
    vs, fs = [], []
    for c in boxes:
        k = len(vs)
        vs += [tuple(p) for p in c]
        fs += [(k + 3, k + 2, k + 1, k), (k + 4, k + 5, k + 6, k + 7), (k, k + 1, k + 5, k + 4), (k + 1, k + 2, k + 6, k + 5), (k + 2, k + 3, k + 7, k + 6), (k + 3, k, k + 4, k + 7)]
    return raw(vs, fs, m, "Treads", out=True)


def station(a, w):
    """Where one gets in: a platform each side of the track, a roof, the sign, the man with the lever."""
    X0, X1, Z = coaster.STATION
    x0, x1 = X0 - plan.HUB[0] + 3.0, X1 - plan.HUB[0] - 0.0
    y = -(Z - plan.HUB[1])                                  # the track's middle
    H = coaster.HOME + 0.34                                 # the platform: level with the cars' floor
    IN = 0.92                                               # its edge
    o, col = [], []
    for s, d in ((-1, 4.2), (1, 2.4)):                      # south (where they come from), north (where they get out)
        a0, a1 = sorted((y + s * IN, y + s * (IN + d)))
        o += [bx(x0, x1, a0, a1, H - 0.16, H, PLANK), bx(x0, x1, a0 + 0.1, a1 - 0.1, 0.0, H - 0.16, BLUE), bx(x0 - 0.05, x1 + 0.05, a0 - 0.02, a1 + 0.02, H - 0.24, H - 0.14, WHITE)]
        col.append(((x0 + x1) / 2, (a0 + a1) / 2, H / 2, x1 - x0, a1 - a0, H))
        edge = y + s * IN
        o.append(bx(x0, x1, min(edge, edge + s * 0.14), max(edge, edge + s * 0.14), H, H + 0.012, YEL))
        # zigzag on its front
        k = int((x1 - x0) / 1.2)
        for i in range(k):
            u = x0 + (i + 0.5) * (x1 - x0) / k
            f = y + s * (IN + d - 0.095)
            o.append(place(cone4(0.42, 0.9), Matrix.Translation((u, f, H * 0.5 - 0.1)) @ Matrix.Diagonal((1, 0.05, 1, 1))))
    # the pit under the track
    o.append(bx(x0, x1, y - IN, y + IN, 0.02, 0.05, DARK))
    # stairs up on the south side, down on the north; rails round it
    sy = y - IN - 4.2
    st, sc = steps(9.2 - 3.0, 9.2 + 3.0, sy, H, -1, WHITE, 6, 0.36)
    o += st
    walk = [slope(6.2, 12.2, sy, H, -1, 7 * 0.36, PLANK)]
    ny = y + IN + 2.4
    st, _ = steps(x1 - 6.0, x1 - 3.0, ny, H, 1, WHITE, 6, 0.36)
    o += st
    walk.append(slope(x1 - 6.0, x1 - 3.0, ny, H, 1, 7 * 0.36, PLANK))
    a.part("Platform", o, col=col, made="wood", fixed=True, walk=walk)
    o, col = [], []
    for path in ([(x0 + 0.1, sy + 0.1, H), (6.2, sy + 0.1, H)], [(12.2, sy + 0.1, H), (x1 - 0.1, sy + 0.1, H), (x1 - 0.1, y - IN - 0.2, H)], [(x0 + 0.1, sy + 0.1, H), (x0 + 0.1, y - IN - 0.2, H)],
                 [(x0 + 0.1, y + IN + 0.2, H), (x0 + 0.1, ny - 0.1, H), (x1 - 6.0, ny - 0.1, H)], [(x1 - 3.0, ny - 0.1, H), (x1 - 0.1, ny - 0.1, H), (x1 - 0.1, y + IN + 0.2, H)]):
        o += bars(path, 0.035, 1.0, RED, 0.03, (1.0, 0.55), 1.3)
        for p, q in zip(path, path[1:]):
            col.append(((p[0] + q[0]) / 2, (p[1] + q[1]) / 2, H + 0.5, max(abs(p[0] - q[0]), 0.08), max(abs(p[1] - q[1]), 0.08), 1.0))
    a.part("Rails", o, col=col, made="metal")
    # queueing: ropes in a zigzag before the stairs' top
    # the roof, on posts in the shape of hand trucks' handles
    R = 6.1
    posts = []
    for i in range(5):
        u = x0 + 1.2 + i * (x1 - x0 - 2.4) / 4
        for k, v in enumerate((y - IN - 2.9, y + IN + 1.6)):
            nm = "Post%d%s" % (i, "ab"[k])
            posts.append(nm)
            a.part(nm, [tube([(u, v, H), (u, v, R - 0.9), (u, v + (0.8 if k == 0 else -0.8), R - 0.15)], 0.09, WHITE, n=8), cyl(0.2, 0.1, (u, v, H + 0.05), RED, verts=12)], col=[(u, v, (H + R) / 2, 0.2, 0.2, R - H)], made="metal")
    # striped canvas, sagging a little between the ridges: red and white in turn, scalloped at the edge
    vs = []
    k = 14
    y0, y1 = y - IN - 4.7, y + IN + 3.2
    ridge = y - 0.6
    o = []
    for i in range(k):
        u0, u1 = x0 - 0.8 + i * (x1 - x0 + 1.6) / k, x0 - 0.8 + (i + 1) * (x1 - x0 + 1.6) / k
        m = RED if i % 2 == 0 else WHITE
        prof = [(y0, R - 0.45), (y0 + (ridge - y0) * 0.5, R + 0.42), (ridge, R + 1.7), (y1 + (ridge - y1) * 0.5, R + 0.42), (y1, R - 0.45)]
        q = []
        for (pa, za), (pb, zb) in zip(prof, prof[1:]):
            q.append([(u0, pa, za), (u1, pa, za), (u1, pb, zb), (u0, pb, zb)])
        for e in q:
            o.append(raw([p for p in e] + [(p[0], p[1], p[2] - 0.07) for p in e], [(0, 1, 2, 3), (7, 6, 5, 4), (0, 4, 5, 1), (1, 5, 6, 2), (2, 6, 7, 3), (3, 7, 4, 0)], m, "Canvas", out=True))
        for yy in (y0, y1):
            um = (u0 + u1) / 2
            hw = (u1 - u0) / 2
            pts = [(u0, R - 0.45), (u1, R - 0.45)] + [(um + hw * math.cos(math.radians(f)), R - 0.5 - 0.42 * math.sin(math.radians(f))) for f in range(0, 181, 30)]
            o.append(prism([(p[0], p[1]) for p in pts], "y", yy - 0.03, yy + 0.03, WHITE if i % 2 == 0 else RED))
    o += bulbs([(x0 - 0.8 + i * (x1 - x0 + 1.6) / 40, yy + s * 0.08, R - 0.38) for i in range(41) for yy, s in ((y0, -1), (y1, 1))], 0.07)
    a.part("Roof", o, col=[((x0 + x1) / 2, (y0 + ridge) / 2, R + 0.6, x1 - x0 + 1.6, abs(ridge - y0) + 0.3, 0.2, (math.atan2(2.15, ridge - y0), 0, 0)), ((x0 + x1) / 2, (y1 + ridge) / 2, R + 0.6, x1 - x0 + 1.6, abs(y1 - ridge) + 0.3, 0.2, (-math.atan2(2.15, y1 - ridge), 0, 0))], made="wood", on=posts)
    for s, yy in ((-1, y0 + 0.9), (1, y1 - 0.9)):
        sign_box(a, "Sign%d" % (s + 1), "THE BACKBREAKER", ((x0 + x1) / 2, yy, R + 2.3), 15.5, 1.9, 1.35, RED, face=(0, s), on="Roof", double=False, sub="YOU MUST BE THIS TALL TO HURT")
    # the man with the lever
    a.part("Desk", [bx(x0 + 1.0, x0 + 1.9, y - IN - 1.5, y - IN - 0.6, H, H + 0.95, BLUE, bevel=0.03), bx(x0 + 0.95, x0 + 1.95, y - IN - 1.55, y - IN - 0.55, H + 0.95, H + 1.0, STEEL), tube([(x0 + 1.45, y - IN - 1.0, H + 1.0), (x0 + 1.6, y - IN - 1.0, H + 1.42)], 0.025, STEEL, n=6),
                    sphere(0.07, (x0 + 1.6, y - IN - 1.0, H + 1.45), RED, segs=12, rings=8), cyl(0.09, 0.05, (x0 + 1.2, y - IN - 0.8, H + 1.02), G("#E2453C", 1.2), verts=14), cyl(0.09, 0.05, (x0 + 1.2, y - IN - 1.2, H + 1.02), G("#5DBE72", 1.2), verts=14)],
           col=[(x0 + 1.45, y - IN - 1.05, H + 0.5, 1.0, 1.0, 1.0)], made="wood")
    a.spot("driver", x0 + 0.55, y - IN - 1.05, H, face=(1, 0))
    for i in range(9):
        a.spot("queue", 9.2 + (i % 5) * 0.95 - 1.9, sy + 0.9 + (i // 5) * 1.0, H, face=(0, 1))
    a.spot("sheriff", x1 - 1.0, y - IN - 1.6, H, face=(0, 1))
    for i in range(3):
        a.light(x0 + 4 + i * (x1 - x0 - 8) / 2, y - 1.5, R - 0.4, "#FFE2B0", 2.4, 11.0, True)


def cone4(r, h):
    """A flat triangle standing up (as a thin wedge)."""
    return prism([(-r, -h / 2), (r, -h / 2), (0, h / 2)], "y", -0.5, 0.5, YEL)


def _cart(name, m, m2, nose=False, tail=False):
    a = Arch(name)
    o = []
    # what it runs on: a frame, and wheels that hold the rail from above, beside and below
    o += [bx(-0.62, 0.62, -0.9, 0.9, 0.14, 0.24, BLACK, bevel=0.03), bx(-0.52, 0.52, -0.96, 0.96, 0.06, 0.14, STEEL), beam((0, 0.9, 0.12), (0, 1.12, 0.12), 0.09, STEEL), beam((0, -0.9, 0.12), (0, -1.12, 0.12), 0.09, STEEL)]
    for sx in (-1, 1):
        for sy in (-1, 1):
            y = sy * 0.66
            o += [cyl(0.105, 0.07, (sx * GAUGE, y, 0.165), RED, rot=(0, R90, 0), verts=12), cyl(0.07, 0.05, (sx * (GAUGE + 0.12), y, -0.0), BLACK, verts=10), cyl(0.07, 0.07, (sx * GAUGE, y, -0.13), BLACK, rot=(0, R90, 0), verts=10), bx(sx * 0.56 + sx * 0.10 - 0.02, sx * 0.56 + sx * 0.10 + 0.02, y - 0.13, y + 0.13, -0.18, 0.16, STEEL)]
    # the floor, with sides to the knee
    o += [bx(-0.68, 0.68, -0.92, 0.94, 0.24, 0.32, m2, bevel=0.02)]
    for sx in (-1, 1):
        o.append(prism([(-0.92, 0.3), (0.94, 0.3), (0.94, 0.62), (0.5, 0.60), (0.1, 0.72), (-0.92, 0.72)], "x", *sorted((sx * 0.68, sx * 0.63)), m2))
    # the couch: somebody's best one
    seat_y = -0.34
    o += [bx(-0.60, 0.60, -0.68, 0.06, 0.32, 0.60, m, bevel=0.05, segments=2)]
    for x in (-0.29, 0.29):
        o.append(bx(x - 0.285, x + 0.285, -0.60, 0.10, 0.56, 0.74, m, bevel=0.06, segments=3))
        o.append(place(box((0.56, 0.2, 0.74), (0, 0, 0), m, bevel=0.07, segments=3), Matrix.Translation((x, -0.70, 1.06)) @ Matrix.Rotation(0.12, 4, "X")))
    for sx in (-1, 1):
        o += [bx(*sorted((sx * 0.60, sx * 0.80)), -0.84, 0.06, 0.32, 0.92, m, bevel=0.07, segments=3), cyl(0.115, 0.92, (sx * 0.70, -0.38, 0.94), m, rot=(R90, 0, 0), verts=14, bevel=0.03)]
    o.append(place(box((1.42, 0.16, 0.5), (0, 0, 0), m, bevel=0.06, segments=3), Matrix.Translation((0, -0.84, 1.22)) @ Matrix.Rotation(0.12, 4, "X")))
    # the bar over their laps
    o.append(tube(rounded3([(-0.66, -0.1, 0.62), (-0.66, 0.16, 1.02), (0.66, 0.16, 1.02), (0.66, -0.1, 0.62)], 0.12, 4), 0.032, GOLD, n=7))
    o += [bx(x - 0.12, x + 0.12, 0.10, 0.20, 0.94, 1.08, BLACK, bevel=0.04, segments=2) for x in (-0.3, 0.3)]
    if nose:
        # the box in front has seen this ride before
        o += [bx(-0.62, 0.62, 0.86, 1.62, 0.24, 1.0, CARD, bevel=0.02), bx(-0.07, 0.07, 0.85, 1.63, 0.99, 1.012, TAPE), bx(-0.07, 0.07, 1.615, 1.632, 0.62, 1.0, TAPE)]
        o += [place(box((0.6, 0.5, 0.02), (0, 0, 0), CARD2, bevel=0.0), Matrix.Translation((sx * 0.84, 1.24, 1.12)) @ Matrix.Rotation(-sx * 0.5, 4, "Y")) for sx in (-1, 1)]
        for sx in (-1, 1):
            o += [cyl(0.15, 0.05, (sx * 0.33, 1.64, 0.74), WHITE, rot=(R90, 0, 0), verts=18), cyl(0.075, 0.03, (sx * 0.30, 1.675, 0.72), BLACK, rot=(R90, 0, 0), verts=12), cyl(0.10, 0.06, (sx * 0.5, 1.63, 0.34), L("#FFF2C8", 4.0, "#F6F0DC"), rot=(R90, 0, 0), verts=14)]
            o.append(place(box((0.34, 0.03, 0.05), (0, 0, 0), BLACK), Matrix.Translation((sx * 0.33, 1.65, 0.93)) @ Matrix.Rotation(sx * 0.4, 4, "Y")))
        o.append(prism([(-0.34, 0.5), (0.34, 0.5), (0.26, 0.38), (-0.26, 0.38)], "y", 1.62, 1.645, BLACK))
        for i in range(6):
            x = -0.29 + i * 0.116
            o.append(prism([(x - 0.05, 0.5), (x + 0.05, 0.5), (x, 0.43)], "y", 1.63, 1.66, WHITE))
        o.append(words("FRAGILE", (0.632, 1.24, 0.62), 0.155, RED, face=(1, 0)))
        o.append(words("FRAGILE", (-0.632, 1.24, 0.62), 0.155, RED, face=(-1, 0)))
    else:
        o += [bx(-0.66, 0.66, 0.86, 0.94, 0.3, 0.72, m2, bevel=0.02), tube([(-0.6, 0.93, 0.78), (0.6, 0.93, 0.78)], 0.028, GOLD, n=6)]
    if tail:
        # and what fell off the last one is tied on behind
        o += [bx(-0.36, 0.30, -1.42, -0.98, 0.24, 0.72, CARD, bevel=0.01), bx(-0.05, 0.02, -1.43, -0.97, 0.235, 0.725, TAPE), cyl(0.10, 0.05, (0.52, -0.95, 0.5), L("#FF4A3A", 3.0, "#C8322A"), rot=(R90, 0, 0), verts=12), cyl(0.10, 0.05, (-0.52, -0.95, 0.5), L("#FF4A3A", 3.0, "#C8322A"), rot=(R90, 0, 0), verts=12)]
    a.spot("seat", -0.31, -0.24, 0.74)
    a.spot("seat", 0.31, -0.24, 0.74)
    a.part("Cart", o, col=[(0, -0.1, 0.36, 1.36, 1.9, 0.6), (0, -0.78, 0.95, 1.5, 0.3, 0.8)] + ([(0, 1.24, 0.62, 1.24, 0.76, 0.76)] if nose else []), made="metal")
    a.save()


def rounded3(pts, r, n):
    """A line in space with its corners rounded."""
    out = [Vector(pts[0])]
    for p, q, s in zip(pts, pts[1:], pts[2:]):
        p, q, s = Vector(p), Vector(q), Vector(s)
        a, b = q + (p - q).normalized() * r, q + (s - q).normalized() * r
        out += [(a * (1 - t) ** 2 + q * 2 * t * (1 - t) + b * t * t) for t in [i / n for i in range(n + 1)]]
    return out + [Vector(pts[-1])]


COUCH = [T("fabric", 1.2, "#C2473B", grime=0.2), T("fabric", 1.2, "#2E8C86", grime=0.2), T("fabric", 1.2, "#D8A02E", grime=0.2), T("fabric", 1.2, "#4F6FB8", grime=0.2)]


def vp_cart1():
    _cart("vp_cart1", COUCH[0], BLUE, nose=True)


def vp_cart2():
    _cart("vp_cart2", COUCH[1], RED)


def vp_cart3():
    _cart("vp_cart3", COUCH[2], BLUE)


def vp_cart4():
    _cart("vp_cart4", COUCH[3], RED, tail=True)


ALL = {f.__name__: f for f in (vp_track, vp_cart1, vp_cart2, vp_cart3, vp_cart4)}

if __name__ == "__main__":
    main(ALL)
