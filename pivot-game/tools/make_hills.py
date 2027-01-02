"""Upper Crust, the hills east of town where the clients with the expensive furniture live: villas one can walk
through, upstairs too (see arch_kit.py). Front = +y; the ground's level 13 m to each side and 12.5 m back and front.

    cd pivot-game/tools; ONLY=hv_casa blender -b --python make_hills.py

What stands in them is told by the names of their spots (sites.gd fill()):
    p:couch   something loose     fix:model   something that stays     car:car_sport   parked there
    who:ped_a|ped_b:pose|pose     sit:kinds:poses:seat's height        t:cone_a        a plant
"""
import os
import sys

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from arch_kit import *  # noqa: E402,F401,F403
from make_country import (CHROME, CONC, DARK, INK, STEEL, STONE, WHITE, YEL, gable, roof_y)  # noqa: E402,F401
from make_park import place, slope, steps  # noqa: E402
from make_police import PAPER, flat  # noqa: E402
from make_depot import free, plate  # noqa: E402

PLAS = T("plaster", 3.0, "#F3EEE2", grime=0.15)
OAK = T("parquet", 2.4, "#D8B486", rough=0.55, grime=0.25)
MARB = T("marble", 2.4, "#F1EEE8", rough=0.25, grime=0.1)
TILE = T("bathtile", 1.4, "#D5E6EA", rough=0.4, grime=0.2)
PAVE = T("paving", 3.0, "#E2D6C0", grime=0.5)
WATER = F("#2FB4D6", 0.04, 0.1)
DEEP = T("bathtile", 1.2, "#4CC3DE", rough=0.3, grime=0.1)
STEELW = F("#EDEFF0", 0.4, 0.2)
BLACK = F("#1D1F23", 0.4, 0.3)
WARM = L("#FFE2A8", 2.0, "#F3E6C4")
TERRA = "#C9694A"


def pieces(u0, u1, holes, most):
    """A long wall in lengths that can fall one by one, never cut through a hole."""
    n = max(1, int(round((u1 - u0) / most)))
    cuts = [u0]
    for i in range(1, n):
        u = u0 + (u1 - u0) * i / n
        for a, b in holes:
            if a - 0.25 < u < b + 0.25:
                u = a - 0.25 if u - a < b - u else b + 0.25
        if cuts[-1] + 1.0 < u < u1 - 1.0:
            cuts.append(u)
    return list(zip(cuts, cuts[1:] + [u1]))


def along(axis, a, b, t0, t1, lo, hi, m, **kw):
    """A box in a wall's own measures: along it, across it, up."""
    t0, t1 = sorted((t0, t1))
    return bx(a, b, t0, t1, lo, hi, m, **kw) if axis == "x" else bx(t0, t1, a, b, lo, hi, m, **kw)


def spandrels(axis, at, t, u0, u1, top, m, k=1.0, n=10):
    """What makes a round arch of a square hole: its two upper corners (`k`: how round)."""
    mid, r = (u0 + u1) / 2, (u1 - u0) / 2
    out = []
    for s in (-1, 1):
        p = [(mid + s * r, top)] + [(mid + s * r * math.cos(i / n * R90), top - r * k + r * k * math.sin(i / n * R90)) for i in range(n + 1)]
        p = [(p[0][0], p[0][1])] + p[1:]
        if axis == "x":
            out.append(prism(p if s < 0 else p[::-1], "y", at - t / 2, at + t / 2, m, "Arch"))
        else:
            out.append(prism(p if s < 0 else p[::-1], "x", at - t / 2, at + t / 2, m, "Arch"))
    return out


class Villa:
    def __init__(s, name, skin, trim=WHITE, inner=PLAS, thick=0.3):
        s.a, s.skin, s.trim, s.inner, s.thick, s.no = Arch(name), skin, trim, inner, thick, {}
        s.spot, s.light, s.save, s.part = s.a.spot, s.a.light, s.a.save, s.a.part

    def new(s, n):
        s.no[n] = s.no.get(n, -1) + 1
        return "%s%d" % (n, s.no[n])

    def walls(s, n, r, z0, h, holes=(), sides="fblr", on=None, skin=None, inner=None, trim=None, split=5.5, made="stone", mass=170.0, extra=None):
        """Four walls round r = (x0, x1, y0, y1). A hole: (side, from, to, foot, head, how[, bars across, bars up]),
        measured from the floor; how: w a window, g a sheet of glass, d a doorway, a an arch, o just a hole.
        Returns the parts' names."""
        x0, x1, y0, y1 = r
        t = s.thick
        skin, inner, trim = skin or s.skin, inner or s.inner, trim or s.trim
        names = []
        for side in sides:
            if side in "fb":
                axis, at, u0, u1, out = "x", (y1 - t / 2 if side == "f" else y0 + t / 2), x0, x1, 1 if side == "f" else -1
            else:
                axis, at, u0, u1, out = "y", (x1 - t / 2 if side == "r" else x0 + t / 2), y0 + t, y1 - t, 1 if side == "r" else -1
            mine = [q for q in holes if q[0] == side]
            for a, b in pieces(u0, u1, [(q[1], q[2]) for q in mine], split):
                hs = [q for q in mine if q[1] > a - 0.01 and q[2] < b + 0.01]
                o, c = wall(axis, at, t, a, b, z0, z0 + h, skin, [(q[1], q[2], z0 + q[3], z0 + q[4]) for q in hs], inner=(inner, None) if out > 0 else (None, inner))
                panes = []
                for q in hs:
                    k, e = s.opening(axis, at, out, q, z0, skin, trim)
                    o += k
                    panes += e
                if extra:
                    o += extra(axis, at + out * t / 2, out, a, b, z0, z0 + h, hs)
                w = s.new(n + side.upper())
                s.part(w, o, col=c, made=made, on=on, spec=["burst", 5.0 if made == "stone" else 4.0, mass * (b - a) * h / 3.0, [max(1, int((b - a) / 1.6)) if axis == "x" else 1, max(1, int((b - a) / 1.6)) if axis == "y" else 1, 3]])
                names.append(w)
                for ob, box_ in panes:
                    s.part(s.new("Pane"), ob, col=[box_], made="glass", on=[w], spec=["burst", 1.6, 25, [3, 1, 3] if axis == "x" else [1, 3, 3]])
        return names

    def opening(s, axis, at, out, q, z0, skin, trim):
        """What goes into a hole: (objects, [[objects, solid box] for sheets of glass])."""
        side, u0, u1, lo, hi, how = q[:6]
        bu, bz = (q[6] if len(q) > 6 else 1), (q[7] if len(q) > 7 else 0)
        lo, hi, t = lo + z0, hi + z0, s.thick
        face = at + out * t / 2
        o, e = [], []
        if how in "wd":
            for a, b, c, d in ((u0 - 0.1, u1 + 0.1, hi, hi + 0.12), (u0 - 0.1, u0, lo if how == "d" else lo - 0.02, hi), (u1, u1 + 0.1, lo if how == "d" else lo - 0.02, hi)):
                o.append(along(axis, a, b, face - out * 0.02, face + out * 0.05, c, d, trim))
        if how == "w":
            o += frame(axis, at + out * 0.05, u0, u1, lo, hi, trim, w=0.06, deep=0.12, bars_u=bu, bars_z=bz)
            o.append(along(axis, u0 - 0.16, u1 + 0.16, face - out * 0.02, face + out * 0.13, lo - 0.09, lo, trim))
        elif how == "g":
            k = frame(axis, at, u0, u1, lo, hi, trim, w=0.05, deep=0.09, bars_u=bu, bars_z=bz, thin=0.05)
            c = ((u0 + u1) / 2, at, (lo + hi) / 2, u1 - u0, 0.08, hi - lo)
            e.append([k, c if axis == "x" else (c[1], c[0], c[2], c[4], c[3], c[5])])
        elif how == "a":
            o += spandrels(axis, at, t, u0, u1, hi, skin)
        return o, e

    def slab(s, n, r, z0, z1, m, under=None, holes=(), on=None, made="stone", fixed=False, edge=None, split=7.0, mass=200.0):
        """A floor or a flat roof, in lengths."""
        names = []
        for a, b in pieces(r[0], r[1], [(q[0], q[1]) for q in holes], split):
            o, c = plate(a, b, r[2], r[3], z0, z1, m, [q for q in holes if q[0] > a - 0.01 and q[1] < b + 0.01], under=under)
            if edge:
                for v0, v1 in ((r[2] - 0.03, r[2] + 0.02), (r[3] - 0.02, r[3] + 0.03)):
                    o.append(bx(a, b, v0, v1, z0 - 0.02, z1 + 0.02, edge))
                for u, d in ((a, -1), (b, 1)):
                    if (d < 0 and a == r[0]) or (d > 0 and b == r[1]):
                        o.append(bx(u - (0.03 if d < 0 else 0.02), u + (0.02 if d < 0 else 0.03), r[2], r[3], z0 - 0.02, z1 + 0.02, edge))
            w = s.new(n)
            s.part(w, o, col=c, made=made, on=on, fixed=fixed, spec=None if fixed else ["burst", 5.5, mass * (b - a) * (r[3] - r[2]) * 0.12, [3, 3, 1]])
            names.append(w)
        return names

    def hip(s, n, r, z, rise, over, m, on, trim=None, ridge=None, spec=None):
        """A roof that slopes to all four sides; from below (indoors) it's a white ceiling."""
        x0, x1, y0, y1 = r[0] - over, r[1] + over, r[2] - over, r[3] + over
        w, d, e = x1 - x0, y1 - y0, z + 0.16
        c = min(w, d) / 2 * 0.98
        p, q = ((x0 + c, (y0 + y1) / 2), (x1 - c, (y0 + y1) / 2)) if w >= d else (((x0 + x1) / 2, y0 + c), ((x0 + x1) / 2, y1 - c))
        v = [(x0, y0, e), (x1, y0, e), (x1, y1, e), (x0, y1, e), (p[0], p[1], e + rise), (q[0], q[1], e + rise)]
        f = [(0, 3, 2, 1)] + ([(0, 1, 5, 4), (1, 2, 5), (2, 3, 4, 5), (3, 0, 4)] if w >= d else [(0, 1, 4), (1, 2, 5, 4), (2, 3, 5), (3, 0, 4, 5)])
        o = [bx(x0 + 0.04, x1 - 0.04, y0 + 0.04, y1 - 0.04, z, e + 0.01, trim or s.trim), raw(v, f, m, "Hip")]
        o.append(bx(r[0] + 0.2, r[1] - 0.2, r[2] + 0.2, r[3] - 0.2, z - 0.03, z + 0.01, s.inner))
        if ridge:
            top = [v[4], v[5]]
            o.append(beam(tuple(top[0]), tuple(top[1]), 0.16, ridge) if (Vector(top[0]) - Vector(top[1])).length > 0.3 else sphere(0.12, tuple(top[0]), ridge, segs=8, rings=5))
            for i, k in enumerate((4, 5, 5, 4) if w >= d else (4, 4, 5, 5)):
                o.append(beam(v[i], v[k], 0.13, ridge))
        w2 = s.new(n)
        s.part(w2, o, col=[((x0 + x1) / 2, (y0 + y1) / 2, z + 0.12, w, d, 0.24), ((x0 + x1) / 2, (y0 + y1) / 2, z + 0.16 + rise * 0.33, w * 0.62, d * 0.62, rise * 0.66)], made="wood", on=on, spec=spec or ["burst", 5.0, 130.0 * w * d * 0.1, [4, 4, 1]])
        return w2

    def stairs(s, axis, a, b, v0, v1, z0, z1, m, on=None, rail=None, side=0):
        """Straight stairs that rise from `a` to `b` along x or y; `rail`: on its `side` (−1, 1, or 0 for both)."""
        n = max(3, int(round((z1 - z0) / 0.2)))
        d = 1 if b > a else -1
        run = abs(b - a)
        o = []
        for i in range(n):
            u0, u1 = a + d * run * i / n, a + d * run * (i + 1.1) / n
            z = z0 + (z1 - z0) * (i + 1) / n
            o.append(along(axis, min(u0, u1), max(u0, u1), v0 + 0.03, v1 - 0.03, max(z0, z - 0.26), z, m))

        def pt(u, v, z):
            return (u, v, z) if axis == "x" else (v, u, z)
        c = []
        ang, long, mid = math.atan2(z1 - z0, run), math.hypot(run, z1 - z0), (a + b) / 2
        turn = (0, -ang * d, 0) if axis == "x" else (ang * d, 0, 0)
        c.append(pt(mid, (v0 + v1) / 2, (z0 + z1) / 2 - 0.13) + ((long - 0.1, v1 - v0, 0.1) if axis == "x" else (v1 - v0, long - 0.1, 0.1)) + (turn,))
        if rail:
            for v in ([v0 + 0.05, v1 - 0.05] if side == 0 else [v0 + 0.05 if side < 0 else v1 - 0.05]):
                o += bars([pt(a, v, z0 + 0.12), pt(b, v, z1)], 0.02, 0.95, rail, r=0.024, rails=(1.0,), step=0.45)
                c.append(pt(mid, v, (z0 + z1) / 2 + 0.5) + ((long - 0.3, 0.05, 0.8) if axis == "x" else (0.05, long - 0.3, 0.8)) + (turn,))
        up = raw([pt(a - d * 0.22, v0, z0 - 0.02), pt(a - d * 0.22, v1, z0 - 0.02), pt(b, v1, z1), pt(b, v0, z1)], [(0, 1, 2, 3)], CONC, "Slope", out=False)
        if up.data.polygons[0].normal.z < 0:
            up.data.flip_normals()
        s.part(s.new("Stairs"), o, col=c, made="wood", walk=[up], on=on, spec=["burst", 4.0, 220, [4, 1, 2] if axis == "x" else [1, 4, 2]])

    def rail(s, path, z, m, on, h=1.0, glass=False, step=1.3, close=0.0):
        """A railing along [(x, y), ...]."""
        o, c = [], []
        for p, q in zip(path, path[1:]):
            axis = "x" if abs(p[0] - q[0]) > abs(p[1] - q[1]) else "y"
            u0, u1 = sorted((p[0], q[0])) if axis == "x" else sorted((p[1], q[1]))
            v = p[1] if axis == "x" else p[0]
            if glass:
                o += [along(axis, u0, u1, v - 0.03, v + 0.03, z + h - 0.05, z + h, m), along(axis, u0, u1, v - 0.03, v + 0.03, z, z + 0.05, m)]
                g = [(u0, z + 0.05), (u1, z + 0.05), (u1, z + h - 0.05), (u0, z + h - 0.05)]
                o.append(quad(*[(a, v, b) if axis == "x" else (v, a, b) for a, b in g], W()))
                o += [along(axis, u - 0.02, u + 0.02, v - 0.02, v + 0.02, z, z + h, m) for u in (u0 + 0.02, u1 - 0.02)]
            else:
                o += bars([(p[0], p[1], z), (q[0], q[1], z)], 0.025, h, m, r=0.026, rails=(1.0, 0.12), step=close or step)
            c.append(((p[0] + q[0]) / 2, (p[1] + q[1]) / 2, z + h / 2, abs(p[0] - q[0]) + 0.06, abs(p[1] - q[1]) + 0.06, h))
        s.part(s.new("Rail"), o, col=c, made="glass" if glass else "metal", on=on, spec=["burst", 2.5, 30, [3, 3, 1]])

    def pool(s, deck, hole, z, m=PAVE, rim=WHITE, stairs=()):
        """A pool in a terrace: `deck`, `hole` = (x0, x1, y0, y1); the water's to the knees. Steps down at
        `stairs`: [(x0, x1, y or None...)] = (x0, x1, y, d)."""
        o, c = plate(deck[0], deck[1], deck[2], deck[3], 0.0 - 0.15, z, m, [hole])
        x0, x1, y0, y1 = hole
        o += [bx(x0 - 0.28, x1 + 0.28, y0 - 0.28, y0, z, z + 0.05, rim), bx(x0 - 0.28, x1 + 0.28, y1, y1 + 0.28, z, z + 0.05, rim), bx(x0 - 0.28, x0, y0, y1, z, z + 0.05, rim), bx(x1, x1 + 0.28, y0, y1, z, z + 0.05, rim)]
        o += [bx(x0, x1, y0, y1, -0.12, -0.05, DEEP)]
        o += [bx(x0, x0 + 0.02, y0, y1, -0.05, z, DEEP), bx(x1 - 0.02, x1, y0, y1, -0.05, z, DEEP), bx(x0, x1, y0, y0 + 0.02, -0.05, z, DEEP), bx(x0, x1, y1 - 0.02, y1, -0.05, z, DEEP)]
        o.append(quad((x0, y0, z - 0.12), (x1, y0, z - 0.12), (x1, y1, z - 0.12), (x0, y1, z - 0.12), W()))
        # a ladder to get out by
        o += [tube([(x1 + 0.35, (y0 + y1) / 2 + d, z), (x1 + 0.3, (y0 + y1) / 2 + d, z + 0.75), (x1 - 0.1, (y0 + y1) / 2 + d, z + 0.75), (x1 - 0.14, (y0 + y1) / 2 + d, 0.0)], 0.022, CHROME, n=8) for d in (-0.25, 0.25)]
        c.append(((x0 + x1) / 2, (y0 + y1) / 2, -0.1, x1 - x0, y1 - y0, 0.1))
        w = []
        for q in stairs:
            k, e = steps(q[0], q[1], q[2], z, q[3], rim)
            o += k
            w.append(slope(q[0], q[1], q[2], z, q[3], 0.32 * 3, CONC))
        s.part("Pool", o, col=c, fixed=True, walk=w or None)

    def base(s, r, z, m, front=(), extra=()):
        """What the house stands on; `front`: steps [(x0, x1, y, d)]."""
        o = [bx(r[0], r[1], r[2], r[3], -0.4, z - 0.02, STONE), bx(r[0] + 0.02, r[1] - 0.02, r[2] + 0.02, r[3] - 0.02, z - 0.02, z, m)]
        c = [((r[0] + r[1]) / 2, (r[2] + r[3]) / 2, z / 2 - 0.2, r[1] - r[0], r[3] - r[2], z + 0.4)]
        w = []
        for q in front:
            k, e = steps(q[0], q[1], q[2], z, q[3], STONE)
            o += k
            w.append(slope(q[0], q[1], q[2], z, q[3], 0.32 * 3, CONC))
        s.part(s.new("Base"), o + list(extra), col=c, fixed=True, walk=w or None)

    def paths(s, rects, m=PAVE):
        s.part("Paths", [bx(x0, x1, y0, y1, -0.1, 0.03, m) for x0, x1, y0, y1 in rects], fixed=True)

    def garden_wall(s, pts, h, m, cap, thick=0.28, gaps=()):
        """A low wall along [(x, y), ...] straight along x or y."""
        for p, q in zip(pts, pts[1:]):
            axis = "x" if abs(p[0] - q[0]) > abs(p[1] - q[1]) else "y"
            u0, u1 = sorted((p[0], q[0])) if axis == "x" else sorted((p[1], q[1]))
            v = p[1] if axis == "x" else p[0]
            for g in gaps:
                # (the game lays a way from here to the road, whatever the ground does in between)
                s.put("way:%.2f" % ((g[2] - g[1]) / 2 - 0.25), (g[1] + g[2]) / 2, v, 0.0)
            for a, b in free(u0, u1, [g[1:] for g in gaps if g[0] == axis]):
                for a, b in pieces(a, b, [], 4.0):
                    o = [along(axis, a, b, v - thick / 2, v + thick / 2, -0.25, h, m), along(axis, a, b, v - thick / 2 - 0.05, v + thick / 2 + 0.05, h, h + 0.08, cap)]
                    c = ((a + b) / 2, v, h / 2, b - a, thick, h + 0.16)
                    s.part(s.new("Fence"), o, col=[c if axis == "x" else (c[1], c[0], c[2], c[4], c[3], c[5])], made="stone", spec=["burst", 4.0, 260, [2, 1, 2] if axis == "x" else [1, 2, 2]])

    def gate_post(s, x, y, h, m, cap, w=0.5, lamp=True):
        o = [bx(x - w / 2, x + w / 2, y - w / 2, y + w / 2, -0.25, h, m), bx(x - w / 2 - 0.07, x + w / 2 + 0.07, y - w / 2 - 0.07, y + w / 2 + 0.07, h, h + 0.12, cap)]
        if lamp:
            o += [cyl(0.05, 0.12, (x, y, h + 0.18), BLACK, verts=8), sphere(0.17, (x, y, h + 0.38), WARM, segs=12, rings=8)]
            s.light(x, y, h + 0.5, "#FFE2B0", 0.7, 5.0, night=True)
        s.part(s.new("Post"), o, col=[(x, y, h / 2, w, w, h + 0.2)], made="stone", spec=["topple", 5.0, 300])

    def leaf(s, x, y, z, w, h, turn, m, on):
        """A front door that's stood open since the party; its hinge at (x, y)."""
        o = [bx(0.0, w, -0.03, 0.03, 0.0, h, m), bx(0.12, w - 0.12, -0.04, 0.04, 0.2, h * 0.42, m, bevel=0.02), bx(0.12, w - 0.12, -0.04, 0.04, h * 0.5, h - 0.2, m, bevel=0.02), sphere(0.045, (w - 0.1, 0.07, h * 0.46), CHROME, segs=8, rings=5), sphere(0.045, (w - 0.1, -0.07, h * 0.46), CHROME, segs=8, rings=5)]
        mx = Matrix.Translation((x, y, z)) @ Matrix.Rotation(rad(turn), 4, "Z")
        place(o, mx)
        q = mx @ Vector((w / 2, 0, h / 2))
        s.part(s.new("Leaf"), o, col=[(q.x, q.y, q.z, w, 0.07, h, (0, 0, rad(turn)))], made="wood", on=on, spec=["burst", 2.5, 35, [2, 1, 3]])

    def lamp(s, x, y, z, drop, on, r=0.2, energy=1.1, reach=8.0):
        """One that hangs from a ceiling at z."""
        s.part(s.new("Lamp"), [cyl(0.012, drop, (x, y, z - drop / 2), DARK, verts=5), cyl(r, 0.2, (x, y, z - drop - 0.08), F("#EFE6D2", 0.7), r2=r * 0.55, verts=18), sphere(0.07, (x, y, z - drop - 0.12), WARM, segs=8, rings=5)], made="metal", on=on, ghost=True)
        s.light(x, y, z - drop - 0.35, "#FFDFAE", energy, reach)

    def put(s, name, x, y, z, face=(0, 1)):
        s.spot(name, x, y, z, face=face)


def rug(v, x, y, z, w, d, m1, m2):
    v.part(v.new("Rug"), [bx(x - w / 2, x + w / 2, y - d / 2, y + d / 2, z, z + 0.012, m1), bx(x - w / 2 + 0.16, x + w / 2 - 0.16, y - d / 2 + 0.16, y + d / 2 - 0.16, z + 0.012, z + 0.016, m2)], fixed=True)


def hv_casa(name="hv_casa", skin="#F6EFE0", roof=TERRA, title="CASA NOVA", sub="PLEASE RING TWICE. THE FIRST TIME WE HIDE", wood="#4F6E62"):
    """Arches, red tiles, a tower for looking down on people from."""
    v = Villa(name, T("stucco", 3.0, skin, grime=0.35), F(wood, 0.6))
    a = v.a
    TIL = T("shingles", 1.4, roof, grime=0.5)
    RID = F("#B4553A", 0.75)
    Z, H1, H2 = 0.45, 3.0, 2.7
    Z2 = Z + H1 + 0.2
    COT = T("paving", 2.0, "#DE9C78", rough=0.7, grime=0.3)
    main = (-8.0, 4.0, -4.5, 3.5)
    v.base((-8.1, 4.1, -4.6, 6.1), Z, COT, front=[(-3.4, -0.6, 6.1, 1)])
    v.base((4.0, 7.7, -1.1, 2.7), Z, COT)
    g = v.walls("G", main, Z, H1, [("f", -2.75, -1.25, 0.0, 2.35, "d"), ("f", -6.9, -5.1, 0.75, 2.25, "w", 1, 1), ("f", 0.9, 2.7, 0.75, 2.25, "w", 1, 1), ("b", -5.6, -2.4, 0.0, 2.45, "a"), ("b", -0.9, 0.7, 0.9, 2.25, "w", 1, 1), ("l", -3.0, -1.4, 0.75, 2.25, "w", 1, 1), ("r", 0.2, 1.4, 0.0, 2.25, "o")])
    # the arcade in front, a terrace on top of it
    t = 0.36
    y = 6.0 - t / 2
    hs = [(-7.55, -5.05), (-4.55, -2.05), (-1.55, 0.75), (1.25, 3.55)]
    ar = []
    for i, (u0, u1) in enumerate(hs):
        e0 = -8.0 if i == 0 else (hs[i - 1][1] + u0) / 2
        e1 = 4.0 if i == 3 else (u1 + hs[i + 1][0]) / 2
        o, c = wall("x", y, t, e0, e1, Z, Z + H1, v.skin, [(u0, u1, Z, Z + 2.75)])
        o += spandrels("x", y, t, u0, u1, Z + 2.75, v.skin)
        o += [bx(u - 0.06, u + 0.06, y - t / 2 - 0.03, y + t / 2 + 0.03, Z + 1.5, Z + 1.62, STONE) for u in (u0, u1)]
        w = v.new("Arcade")
        v.part(w, o, col=c, made="stone", spec=["burst", 4.5, 700, [2, 1, 3]])
        ar.append(w)
    for n, x in (("ArcL", -8.0 + t / 2), ("ArcR", 4.0 - t / 2)):
        o, c = wall("y", x, t, 3.5, 6.0 - t, Z, Z + H1, v.skin, [(3.8, 5.3, Z, Z + 2.6)])
        o += spandrels("y", x, t, 3.8, 5.3, Z + 2.6, v.skin)
        v.part(n, o, col=c, made="stone", spec=["burst", 4.5, 420, [1, 2, 3]])
        ar.append(n)
    v.slab("Terrace", (-8.0, 4.0, 3.5, 6.0), Z2 - 0.2, Z2, COT, under=PLAS, on=ar + g[:3], edge=STONE)
    st = (-7.68, -6.55, -2.2, 2.1)
    fl = v.slab("Upper", (-8.0, 4.0, -4.5, 3.5), Z2 - 0.2, Z2, OAK, under=PLAS, holes=[st], on=g, edge=STONE)
    v.stairs("y", 2.6, -2.2, -7.68, -6.6, Z, Z2, T("wood", 1.4, "#B07A4C", grime=0.3), rail=BLACK, side=1)
    v.rail([(-6.5, -2.2), (-6.5, 2.1), (-7.68, 2.1)], Z2, BLACK, [fl[0]], h=0.95, close=0.4)
    u = v.walls("U", main, Z2, H2, [("f", -3.2, -0.8, 0.0, 2.2, "a"), ("f", -6.6, -5.2, 0.8, 2.1, "w", 1, 1), ("f", 1.2, 2.6, 0.8, 2.1, "w", 1, 1), ("b", -6.0, -4.6, 0.8, 2.1, "w", 1, 1), ("b", -2.6, -1.2, 0.8, 2.1, "w", 1, 1), ("b", 1.4, 2.4, 1.1, 2.1, "w", 1, 0), ("l", -2.6, -1.2, 0.8, 2.1, "w", 1, 1), ("r", -3.4, -2.2, 0.8, 2.1, "w", 1, 1)], on=fl, mass=140)
    r1 = v.hip("Roof", main, Z2 + H2, 2.0, 0.65, TIL, u, trim=F("#7A5138", 0.8), ridge=RID)
    v.rail([(-7.9, 5.85), (3.9, 5.85)], Z2, STONE, ["Terrace0", "Terrace1"], h=0.9, close=0.3)
    v.rail([(-7.85, 3.7), (-7.85, 5.85)], Z2, STONE, ["Terrace0"], h=0.9, close=0.3)
    # the tower
    tw = (4.0, 7.6, -1.0, 2.6)
    ta = v.walls("T", tw, Z, 6.0, [("f", 5.1, 6.5, 0.8, 2.3, "w", 1, 1), ("r", 0.1, 1.5, 0.8, 2.3, "w", 1, 1), ("f", 5.3, 6.3, 3.9, 5.2, "w", 0, 1)], sides="fbr", mass=200)
    tf = v.slab("Look", (3.7, 7.9, -1.3, 2.9), Z + 6.0, Z + 6.2, COT, under=PLAS, on=ta, edge=STONE)
    tb = v.walls("L", (4.0, 7.6, -1.0, 2.6), Z + 6.2, 2.7, [(q, u0, u0 + 2.2, 0.0, 2.2, "a") for q, u0 in (("f", 4.7), ("b", 4.7), ("l", -0.3), ("r", -0.3))], on=tf, mass=110, split=9.0)
    v.hip("Hat", tw, Z + 8.9, 1.7, 0.45, TIL, tb, trim=F("#7A5138", 0.8), ridge=RID)
    BRASS = F("#C9A24A", 0.3, 0.8)
    v.part("Bell", [lathe_shell([(0.06, 0.62), (0.2, 0.55), (0.26, 0.2), (0.42, 0.0), (0.38, 0.0), (0.22, 0.2), (0.17, 0.5), (0.06, 0.56)], BRASS, steps=20, at=(5.8, 0.8, Z + 7.75)), sphere(0.07, (5.8, 0.8, Z + 7.72), DARK, segs=8, rings=5), beam((4.2, 0.8, Z + 8.45), (7.4, 0.8, Z + 8.45), 0.1, F("#7A5138", 0.8))], col=[(5.8, 0.8, Z + 8.05, 0.8, 0.8, 0.7)], made="metal", on=["Hat0"], spec=["shove", 2.0, 90])
    # the garage: the car lives better than most of our crew
    gr = (8.7, 12.8, -3.6, 2.6)
    v.base((8.6, 12.9, -3.7, 2.7), 0.08, CONC)
    q = v.walls("P", gr, 0.08, 2.9, [("f", 9.2, 12.3, 0.0, 2.45, "a"), ("r", -1.6, -0.2, 1.0, 2.1, "w", 1, 1), ("b", 10.0, 11.4, 1.0, 2.1, "w", 1, 1)])
    v.hip("Cap", gr, 2.98, 1.3, 0.5, TIL, q, trim=F("#7A5138", 0.8), ridge=RID)
    v.put("car:car_sport|car_muscle:#C8302C", 10.75, -0.6, 0.12)
    v.lamp(10.75, -0.6, 2.95, 0.3, ["Cap0"], reach=6.0)
    # behind the house: the pool
    v.pool((-9.5, 6.5, -12.4, -4.6), (-7.2, 2.0, -11.2, -7.2), Z, stairs=[(4.0, 6.0, -12.4, -1), (3.6, 5.2, -4.6, 1)])
    v.garden_wall([(-9.4, -12.3), (3.8, -12.3)], Z + 0.55, v.skin, STONE)
    for x in (-5.4, -2.9):
        v.put("sit:ped_beach|ped_lady|ped_business:sleep|slouch:0.40", x, -5.9, Z, (0, -1))
        v.part(v.new("Lounger"), [bx(x - 0.36, x + 0.36, -7.0, -5.55, Z + 0.26, Z + 0.34, WHITE, bevel=0.02), bx(x - 0.33, x + 0.33, -6.95, -5.6, Z + 0.34, Z + 0.4, F("#E9B44C", 0.9), bevel=0.03)] + [bx(x + p - 0.03, x + p + 0.03, k - 0.03, k + 0.03, Z, Z + 0.26, WHITE) for p in (-0.3, 0.3) for k in (-6.9, -5.7)], col=[(x, -6.27, Z + 0.2, 0.72, 1.45, 0.36)], made="wood", spec=["shove", 2.0, 14])
    # inside
    v.part("Wall", *_inner(v, "y", -0.4, -4.2, 3.2, Z2, H2, [(-0.9, 0.2)]), made="wood", on=fl, spec=["burst", 3.5, 300, [1, 4, 2]])
    rug(v, -4.2, -0.9, Z, 2.9, 2.0, F("#8E3A34", 0.95), F("#C98A5A", 0.95))
    v.lamp(-4.2, -0.4, Z + H1, 0.55, [fl[0]], r=0.34, energy=1.3)
    v.lamp(1.7, -0.8, Z + H1, 0.55, [fl[-1]], energy=1.1)
    v.lamp(-3.4, -0.6, Z2 + H2, 0.4, [r1], energy=1.0)
    v.lamp(1.8, -0.6, Z2 + H2, 0.4, [r1], energy=0.9)
    v.light(-2.0, 4.8, Z + 2.4, "#FFDFAE", 1.0, 7.0, night=True)
    v.light(5.8, 0.8, Z + 7.2, "#FFDFAE", 1.0, 6.0, night=True)
    v.put("p:couch", -4.2, -2.5, Z, (0, 1))
    v.put("p:tv_stand", -4.6, 2.9, Z, (0, -1))
    v.put("p:armchair", -2.2, -1.2, Z, (-1, 0.5))
    v.put("p:piano", 3.2, -3.0, Z, (-1, 0))
    v.put("p:dining_table", 1.6, -0.4, Z)
    for x, y, f in ((0.6, -0.4, (1, 0)), (2.6, -0.4, (-1, 0)), (1.6, 0.6, (0, -1)), (1.6, -1.4, (0, 1))):
        v.put("p:dining_chair", x, y, Z, f)
    v.put("p:plant", -7.4, -3.9, Z)
    v.put("p:kitchenette", 3.35, 2.4, Z, (-1, 0))
    v.put("p:bookshelf", 5.8, -0.45, Z, (0, 1))
    v.put("p:globe", 7.0, 2.0, Z, (-1, -1))
    v.put("p:writing_desk", 6.9, 0.8, Z, (-1, 0))
    v.put("p:bed", -4.4, -3.1, Z2, (0, 1))
    v.put("p:wardrobe", -1.2, -3.8, Z2, (0, 1))
    v.put("p:dresser", -5.0, 2.85, Z2, (0, -1))
    v.put("p:bathtub", 1.2, -3.7, Z2, (0, 1))
    v.put("p:basin", 3.3, 0.2, Z2, (-1, 0))
    v.put("p:toilet", 3.3, -1.4, Z2, (-1, 0))
    v.put("p:laundry_basket", 0.3, 2.6, Z2)
    v.put("who:ped_lady|ped_business:coffee|phone", -5.6, 4.9, Z, (0, 1))
    v.put("who:ped_chef:cook", 2.6, 2.4, Z, (1, 0))
    v.put("p:bench", 2.4, 4.4, Z, (0, 1))
    # in front: a fountain that spits, and what the neighbours are to read
    BAS = T("stone", 1.8, "#E9E1D0", grime=0.4)
    o = [lathe_shell([(1.7, 0.0), (1.75, 0.42), (1.62, 0.5), (1.5, 0.44), (1.48, 0.1), (0.3, 0.1), (0.22, 0.9), (0.62, 1.12), (0.7, 1.22), (0.6, 1.22), (0.16, 1.0), (0.12, 1.5), (0.0, 1.5), (0.0, 0.0)], BAS, steps=32, at=(-2.0, 10.6, 0)), cyl(1.49, 0.02, (-2.0, 10.6, 0.36), WATER, verts=32), cyl(0.6, 0.02, (-2.0, 10.6, 1.19), WATER, verts=24)]
    # (a mover with a vase: it still leaks)
    o += [cyl(0.13, 0.5, (-2.0, 10.6, 1.72), BAS, r2=0.17, verts=12), sphere(0.17, (-2.0, 10.6, 2.16), BAS, segs=12, rings=8), cyl(0.2, 0.06, (-2.0, 10.6, 2.26), BAS, verts=14), sphere(0.2, (-2.0, 10.92, 1.9), BAS, scale=(1, 1, 1.25), segs=12, rings=8), cyl(0.09, 0.12, (-2.0, 10.92, 2.16), BAS, verts=10)] + [beam((-2.0 + d * 0.16, 10.6, 1.9), (-2.0 + d * 0.14, 10.88, 1.84), 0.08, BAS) for d in (-1, 1)]
    v.part("Fountain", o, col=[(-2.0, 10.6, 0.24, 3.0, 3.0, 0.48), (-2.0, 10.6, 1.2, 0.8, 0.8, 1.6)], made="stone", spec=["burst", 4.0, 700, [3, 3, 2]])
    v.paths([(-3.3, -0.7, 7.0, 8.7), (-4.6, 0.6, 8.6, 12.5), (9.0, 12.5, 2.6, 12.5)])
    v.garden_wall([(-12.8, 12.2), (13.0, 12.2)], 0.85, v.skin, STONE, gaps=[("x", -3.6, -0.4), ("x", 8.6, 12.9)])
    for x in (-3.8, -0.2, 8.4):
        v.gate_post(x, 12.2, 1.5, v.skin, STONE)
    v.part("Name", [letters(title, (-8.3, 12.37, 0.52), 0.52, BLACK, extrude=0.02), words(sub, (-8.3, 12.36, 0.17), 0.17, BLACK)], made="metal", on=["Fence0", "Fence1"], ghost=True)
    for x, y in ((-6.0, 7.0), (2.0, 7.0), (-9.4, 6.4)):
        v.put("t:cypress_a", x, y + 0.8, 0.0)
    for x in (-4.5, 0.5):
        v.put("t:ball_a", x, 7.3, 0.0)
    a.light(-2.0, 9.4, 1.0, "#BFE4FF", 0.7, 6.0, night=True)
    v.save()


def _inner(v, axis, at, u0, u1, z0, h, doors, thick=0.14, m=None):
    """A wall between two rooms, with doorways [(from, to)]."""
    m = m or v.inner
    o, c = wall(axis, at, thick, u0, u1, z0, z0 + h, m, [(p, q, z0, z0 + 2.15) for p, q in doors])
    for p, q in doors:
        for e0, e1, lo, hi in ((p - 0.08, p, z0, z0 + 2.23), (q, q + 0.08, z0, z0 + 2.23), (p, q, z0 + 2.15, z0 + 2.23)):
            o.append(along(axis, e0, e1, at - thick / 2 - 0.02, at + thick / 2 + 0.02, lo, hi, WHITE))
    return o, c


def hv_casa2():
    hv_casa("hv_casa2", "#EBC9A0", "#A8584A", "CASA PRONTO", "SOLD AS SEEN. PLEASE DON'T LOOK", "#3F5F7A")


def hv_glass(name="hv_glass", title="THE GLASS HOUSE", sub="NO STONES, PLEASE", wood="#A8713F"):
    """Two long boxes, one across the other, and hardly a wall in them."""
    v = Villa(name, T("plaster", 3.0, "#F7F7F4", grime=0.12), BLACK, thick=0.26)
    WOODC = T("planks", 2.4, wood, grime=0.3)
    GREYT = T("concrete", 4.0, "#CFD0CC", grime=0.3)
    Z, H1, H2 = 0.45, 3.1, 2.9
    Z2 = Z + H1 + 0.3
    low = (-10.0, 4.0, -4.0, 3.2)
    up = (-3.0, 11.0, -5.2, 2.2)
    v.base((-10.4, 4.4, -4.4, 5.2), Z, GREYT, front=[(-3.6, -1.0, 5.2, 1)])
    g = v.walls("G", low, Z, H1, [("f", -5.4, -3.9, 0.0, 2.9, "o"), ("f", -3.7, 0.0, 0.0, 2.95, "g", 1, 0), ("f", 0.4, 3.7, 0.0, 2.95, "g", 1, 0), ("b", -9.6, -6.4, 0.0, 2.95, "g", 1, 0), ("b", -5.9, -4.2, 0.0, 2.9, "o"), ("b", -3.8, -0.2, 0.0, 2.95, "g", 2, 0), ("b", 0.2, 3.7, 0.0, 2.95, "g", 1, 0)], split=9.0, trim=BLACK, mass=110)
    # (wood where there's no glass)
    o = [bx(-9.98, -5.5, 3.2, 3.24, Z, Z + H1, WOODC)]
    v.part("Clad", o, made="wood", on=[g[0]], ghost=True)
    st = (-9.6, -4.9, 1.75, 2.85)
    r0 = v.slab("Deck", (-10.6, 4.6, -4.7, 4.4), Z2 - 0.3, Z2, v.skin, under=PLAS, holes=[st], on=g, edge=v.skin, split=16.0)
    # upstairs, across it; its far end stands on two thin legs over the car
    for y in (-4.7, 1.7):
        v.part(v.new("Leg"), [cyl(0.09, Z2 - 0.3, (10.4, y, (Z2 - 0.3) / 2), STEELW, verts=14), cyl(0.2, 0.04, (10.4, y, 0.03), STEELW, verts=16)], col=[(10.4, y, (Z2 - 0.3) / 2, 0.2, 0.2, Z2 - 0.3)], made="metal", spec=["topple", 6.0, 160])
    v.part("Beam", [bx(4.4, 10.9, y - 0.1, y + 0.1, Z2 - 0.5, Z2 - 0.28, STEELW) for y in (-4.7, 1.7)], col=[(7.6, y, Z2 - 0.4, 6.5, 0.2, 0.22) for y in (-4.7, 1.7)], made="metal", on=["Leg0", "Leg1"], spec=["fall", 5.0, 400])
    f1 = v.slab("Over", (4.6, 11.3, -5.5, 2.5), Z2 - 0.3, Z2, v.skin, under=PLAS, on=["Beam", "Leg0", "Leg1"], edge=v.skin, split=9.0)
    fl = v.slab("Oak", (-2.74, 10.74, -4.94, 1.94), Z2, Z2 + 0.02, OAK, on=r0 + f1, split=20.0)
    u = v.walls("U", up, Z2, H2, [("f", -2.6, 0.9, 0.0, 2.75, "g", 2, 0), ("f", 1.3, 5.6, 0.0, 2.75, "g", 2, 0), ("f", 6.0, 10.7, 0.0, 2.75, "g", 2, 0), ("b", -1.4, 1.2, 0.9, 2.3, "w", 1, 0), ("b", 4.2, 10.7, 0.0, 2.75, "g", 3, 0), ("r", -4.6, 1.6, 0.0, 2.75, "g", 2, 0), ("l", -1.8, -0.7, 0.0, 2.3, "d")], on=r0 + f1, split=9.0, trim=BLACK, mass=90)
    top = v.slab("Lid", (-3.6, 11.6, -5.8, 2.8), Z2 + H2, Z2 + H2 + 0.3, v.skin, under=PLAS, on=u, edge=v.skin, split=8.0)
    v.part("Solar", [box((1.7, 1.05, 0.05), (4.6 + i * 1.9, -2.6 + j * 1.9, Z2 + H2 + 0.62), F("#1B2C4C", 0.15, 0.4), bevel=0.0, rot=(0.35, 0, 0)) for i in range(3) for j in range(2)] + [bx(4.0 + i * 1.9 - 0.02, 4.0 + i * 1.9 + 0.02, -2.8 + j * 1.9, -2.2 + j * 1.9, Z2 + H2 + 0.3, Z2 + H2 + 0.55, STEEL) for i in range(4) for j in range(2)], col=[(6.5, -1.65, Z2 + H2 + 0.5, 5.6, 3.0, 0.4)], made="glass", on=top, spec=["burst", 2.0, 90, [3, 2, 1]])
    v.stairs("x", -5.2, -9.6, 1.75, 2.85, Z, Z2, OAK, rail=BLACK, side=-1)
    v.rail([(-9.6, 1.65), (-5.0, 1.65)], Z2, STEELW, [r0[0]], glass=True)
    for p in ([(-10.5, -4.6), (-10.5, 4.3)], [(-10.5, 4.3), (4.4, 4.3)], [(-10.5, -4.6), (-3.1, -4.6)]):
        v.rail(p, Z2, STEELW, [r0[0]], glass=True)
    # the pool: the water ends where the view begins
    v.pool((-10.4, 4.4, -12.4, -4.4), (-9.0, 3.0, -12.1, -7.4), Z, m=GREYT)
    v.stairs("x", 5.4, 4.4, -6.6, -5.2, 0.0, Z, STONE)
    for x in (-7.6, -5.2, 1.4):
        v.part(v.new("Lounger"), [bx(x - 0.36, x + 0.36, -6.95, -5.45, Z + 0.24, Z + 0.32, STEELW, bevel=0.02), bx(x - 0.33, x + 0.33, -6.9, -5.5, Z + 0.32, Z + 0.4, F("#F4F2EC", 0.9), bevel=0.03)] + [bx(x + p - 0.03, x + p + 0.03, q - 0.03, q + 0.03, Z, Z + 0.24, STEELW) for p in (-0.3, 0.3) for q in (-6.8, -5.6)], col=[(x, -6.2, Z + 0.2, 0.72, 1.5, 0.36)], made="wood", spec=["shove", 2.0, 14])
    v.put("sit:ped_beach|ped_mayor:sleep|slouch:0.40", -7.6, -5.8, Z, (0, -1))
    # downstairs: one big room with nothing in it that isn't for looking at
    rug(v, -1.6, -0.6, Z, 3.4, 2.6, F("#3E4A57", 0.95), F("#8E9AA3", 0.95))
    v.put("p:couch", -1.6, -2.4, Z, (0, 1))
    v.put("p:armchair", -3.4, -0.6, Z, (1, 0))
    v.put("p:coffee_table", -1.6, -0.6, Z)
    v.put("p:piano", 2.6, 2.2, Z, (0, -1))
    v.put("p:bust", -9.2, -3.2, Z, (1, 1))
    v.put("p:vase", 3.4, -3.4, Z)
    v.put("p:easel", 0.8, 2.2, Z, (-1, -1))
    v.put("p:dining_table", -7.4, -1.4, Z)
    for x, f in ((-8.4, (1, 0)), (-6.4, (-1, 0))):
        v.put("p:dining_chair", x, -1.4, Z, f)
    v.put("p:kitchenette", -9.35, 0.4, Z, (1, 0))
    v.put("p:fridge", -9.45, -0.95, Z, (1, 0))
    v.put("p:aquarium", 3.3, -0.8, Z, (-1, 0))
    v.put("p:bed", 8.6, -3.6, Z2 + 0.02, (0, 1))
    v.put("p:nightstand", 7.1, -4.4, Z2 + 0.02, (0, 1))
    v.put("p:treadmill", 3.2, 0.6, Z2 + 0.02, (0, 1))
    v.put("p:dumbbell_rack", 1.2, -4.4, Z2 + 0.02, (0, 1))
    v.put("p:bathtub", 4.6, -3.0, Z2 + 0.02, (1, 0))
    v.put("p:clothes_rack", -2.0, -4.3, Z2 + 0.02, (0, 1))
    v.put("p:plant", 10.2, 1.3, Z2 + 0.02)
    v.put("p:bbq", -9.4, -3.6, Z2, (1, 0))
    v.put("p:cafe_table", -6.4, -2.2, Z2)
    v.put("p:cafe_chair", -7.3, -2.2, Z2, (1, 0))
    v.put("p:cafe_chair", -5.5, -2.2, Z2, (-1, 0))
    v.put("who:ped_business|ped_lady:wave|phone", -4.4, 3.4, Z2, (0, 1))
    v.put("who:ped_lady|ped_hair:coffee", 0.3, -1.0, Z, (0, -1))
    v.lamp(-1.6, -0.6, Z + H1, 0.8, [r0[0]], r=0.4, energy=1.2)
    v.lamp(-7.4, -1.4, Z + H1, 0.9, [r0[0]], r=0.3, energy=1.0)
    v.lamp(8.4, -1.4, Z2 + H2, 0.4, top, energy=1.0)
    v.lamp(1.4, -1.4, Z2 + H2, 0.4, top, energy=1.0)
    v.light(7.6, -1.0, Z2 - 0.6, "#FFE7C0", 0.9, 7.0, night=True)
    v.light(-3.0, -8.6, Z + 0.7, "#7FD8F0", 0.8, 8.0, night=True)
    v.put("car:car_sport|car_suv:#22262C", 7.8, -1.2, 0.06)
    v.paths([(-3.8, -0.8, 6.1, 12.6), (5.6, 10.0, -5.0, 12.6)], GREYT)
    v.garden_wall([(-12.8, 12.2), (13.0, 12.2)], 0.7, v.skin, BLACK, gaps=[("x", -4.1, -0.5), ("x", 5.3, 10.3)])
    v.part("Name", [letters(title, (-8.6, 12.37, 0.36), 0.42, BLACK, extrude=0.02), words(sub, (-8.6, 12.36, 0.1), 0.15, BLACK)], made="metal", on=["Fence0", "Fence1"], ghost=True)
    # art: nobody's dared to ask which way up it goes
    RD = F("#D7263D", 0.3)
    o = [bx(-0.7, 0.7, -0.7, 0.7, 0.0, 0.5, GREYT), torus(0.95, 0.16, (0, 0, 1.62), RD, rot=(R90, 0.5, 0.3)), sphere(0.34, (0.55, 0.0, 2.75), CHROME, segs=16, rings=10), beam((-0.4, 0, 0.5), (0.5, 0, 2.6), 0.12, RD)]
    place(o, Matrix.Translation((-8.4, 9.2, 0)))
    v.part("Art", o, col=[(-8.4, 9.2, 0.25, 1.4, 1.4, 0.5), (-8.4, 9.2, 1.7, 1.2, 0.6, 2.4)], made="metal", spec=["topple", 4.0, 420])
    for x in (-5.4, 1.4, 3.4):
        v.put("t:cone_a", x, 7.4, 0.0)
    v.save()


def hv_glass2():
    hv_glass("hv_glass2", "OPEN PLAN", "WE CAN SEE YOU TOO", "#6B5444")


def hv_glass3():
    hv_glass("hv_glass3", "FULL DISCLOSURE", "CURTAINS ARE FOR COWARDS", "#8C8F92")


def tower(v, n, x, y, r, h, m, z0=0.0, lean=0.0, on=None, flag=None, cap="teeth", roof=None):
    """A round tower: solid, with slits; `lean`: degrees it's off (the builders say it's the ground)."""
    o = [spin([(r + 0.25, 0.0), (r + 0.05, 1.2), (r, 1.5), (r, h - 0.9), (r + 0.28, h - 0.35), (r + 0.28, h), (0.0, h)], m, axis="z", steps=26)]
    if cap == "teeth":
        for i in range(8):
            o += [ring(r + 0.0, r + 0.28, h, h + 0.75, m, i * 45.0, i * 45.0 + 25.0, n=3)]
    else:
        o += [spin([(r + 0.55, h - 0.05), (0.0, h + r * 2.1)], roof, axis="z", steps=22), cyl(r + 0.5, 0.1, (0, 0, h), F("#6E5138", 0.8), verts=22), sphere(0.12, (0, 0, h + r * 2.1), YEL, segs=8, rings=5)]
    for i, (a, z) in enumerate(((90, h * 0.4), (200, h * 0.62), (330, h * 0.5), (90, h * 0.74), (150, h * 0.3))):
        q = [box((0.24, 0.08, 1.0), (0, r - 0.01, 0), INK, bevel=0.0), box((0.44, 0.05, 1.2), (0, r - 0.02, 0), STONE, bevel=0.0)]
        o += place(q, Matrix.Translation((0, 0, z)) @ Matrix.Rotation(rad(a - 90), 4, "Z"))
    if flag:
        z = h + (0.0 if cap == "teeth" else r * 2.1)
        o += [cyl(0.05, 2.6, (0, 0, z + 1.3), STEELW, verts=8), flat([(0.05, 1.75), (1.5, 1.95), (1.05, 2.15), (1.5, 2.45), (0.05, 2.55)], flag, 0.0)]
        place(o[-1:], Matrix.Translation((0, 0, z)))
    mx = Matrix.Translation((x, y, z0)) @ Matrix.Rotation(rad(lean), 4, "Y")
    place(o, mx)
    c = mx @ Vector((0, 0, h / 2))
    v.part(n, o, col=[(c.x, c.y, c.z, r * 2, r * 1.3, h, (0, rad(lean), 0)), (c.x, c.y, c.z, r * 1.3, r * 2, h, (0, rad(lean), 0)), (c.x, c.y, c.z, r * 1.7, r * 1.7, h, (0, rad(lean), 0))], made="stone", on=on, spec=["burst", 6.0, 5200, [2, 2, 5]])


def hv_castle():
    """FAULTY TOWERS: an Englishman's home, ordered from a catalogue. One tower came from another shop."""
    ST = T("stone", 1.8, "#C9C2B2", grime=0.5)
    v = Villa("hv_castle", ST, F("#6E5138", 0.8), thick=0.45, inner=T("stone", 2.4, "#E6DFD0", grime=0.3))
    FLG = T("cobble", 2.4, "#CFC6B4", grime=0.4)
    PL = T("planks", 2.4, "#9A6E48", grime=0.4)
    Z, H1, H2 = 0.8, 3.4, 2.9
    Z2 = Z + H1 + 0.25
    keep = (-5.6, 5.6, -5.2, 3.2)
    v.base((-7.6, 7.6, -7.0, 5.0), Z, FLG)
    # the moat: deep enough for the ducks, wide enough for the postman
    M0, M1 = (-9.6, 9.6, -9.0, 7.0), 0.5
    o = [quad((-9.6, -9.0, 0.34), (9.6, -9.0, 0.34), (9.6, 7.0, 0.34), (-9.6, 7.0, 0.34), WATER)]
    c = []
    for r in ((-10.0, 10.0, 7.0, 7.4), (-10.0, 10.0, -9.4, -9.0), (-10.0, -9.6, -9.0, 7.0), (9.6, 10.0, -9.0, 7.0)):
        o.append(bx(r[0], r[1], r[2], r[3], -0.3, M1, ST, bevel=0.03))
        c.append(((r[0] + r[1]) / 2, (r[2] + r[3]) / 2, M1 / 2 - 0.1, r[1] - r[0], r[3] - r[2], M1 + 0.2))
    v.part("Moat", o, col=c, fixed=True)
    # a crocodile, for the insurance. It's rubber
    CR = F("#4E8A3E", 0.45)
    q = [sphere(0.5, (0, 0, 0), CR, scale=(2.4, 0.7, 0.42), segs=16, rings=8), box((1.0, 0.42, 0.16), (1.55, 0, 0.1), CR, bevel=0.05, segments=2), box((1.0, 0.4, 0.1), (1.55, 0, -0.03), CR, bevel=0.04, segments=2)] + [sphere(0.11, (1.0, d * 0.16, 0.24), WHITE, segs=8, rings=5) for d in (-1, 1)] + [sphere(0.05, (1.07, d * 0.18, 0.28), INK, segs=6, rings=4) for d in (-1, 1)] + [cyl(0.07, 0.16, (-0.9 + i * 0.36, 0, 0.24), CR, r2=0.0, verts=5) for i in range(6)] + [cyl(0.09, 0.05, (-0.5, 0.3, 0.12), YEL, verts=10, rot=(0.9, 0, 0))]
    place(q, Matrix.Translation((5.0, 6.0, 0.38)) @ Matrix.Rotation(rad(158), 4, "Z"))
    v.part("Croc", q, col=[(5.0, 6.0, 0.45, 2.6, 0.8, 0.35)], made="wood", spec=["shove", 1.2, 6])
    # the bridge: it's down. The winch is on order
    o = [bx(-1.5, 1.5, 4.9, 8.6, Z - 0.16, Z, PL)] + [bx(-1.5, 1.5, 5.0 + i * 0.6, 5.04 + i * 0.6, Z, Z + 0.02, DARK) for i in range(6)] + [tube([(d * 1.4, 7.9, Z), (d * 1.35, 5.5, Z + 1.9), (d * 1.3, 3.3, Z + 3.0)], 0.035, DARK, n=6) for d in (-1, 1)]
    up = raw([(-1.5, 8.6, Z), (1.5, 8.6, Z), (1.5, 10.6, 0.0), (-1.5, 10.6, 0.0)], [(0, 1, 2, 3)], CONC, "Slope", out=False)
    if up.data.polygons[0].normal.z < 0:
        up.data.flip_normals()
    ramp = prism([(8.6, -0.2), (8.6, Z), (10.6, 0.02), (10.6, -0.2)], "x", -1.5, 1.5, FLG, "Ramp")
    v.part("Bridge", o + [ramp], col=[(0, 6.75, Z - 0.1, 3.0, 3.7, 0.2)], walk=[up], fixed=True)
    g = v.walls("G", keep, Z, H1, [("f", -1.1, 1.1, 0.0, 2.9, "a"), ("f", -4.3, -3.0, 1.0, 2.5, "w", 1, 1), ("f", 3.0, 4.3, 1.0, 2.5, "w", 1, 1), ("b", -3.6, -2.0, 0.9, 2.5, "w", 1, 1), ("b", 1.6, 2.8, 0.0, 2.3, "d"), ("l", -2.2, -0.8, 1.0, 2.5, "w", 1, 1), ("r", -2.2, -0.8, 1.0, 2.5, "w", 1, 1)], mass=260)
    # the portcullis, stuck half way since it was fitted
    v.part("Portcullis", [bx(-1.0 + i * 0.33 - 0.03, -1.0 + i * 0.33 + 0.03, 3.28, 3.34, Z + 2.05 + (0.1 if i % 2 else 0.0), Z + 3.2, BLACK) for i in range(7)] + [bx(-1.15, 1.15, 3.27, 3.35, Z + z, Z + z + 0.06, BLACK) for z in (2.4, 2.75, 3.1)], made="metal", on=["GF0"], ghost=True)
    st = (4.0, 5.1, -4.7, -0.2)
    fl = v.slab("Upper", keep, Z2 - 0.25, Z2, PL, under=T("planks", 2.4, "#8A6242", grime=0.3), holes=[st], on=g, edge=ST)
    v.stairs("y", 0.4, -4.4, 4.02, 5.1, Z, Z2, PL, rail=BLACK, side=-1)
    v.rail([(3.95, -4.7), (3.95, -0.2), (5.1, -0.2)], Z2, BLACK, [fl[-1]], h=0.95, close=0.35)
    u = v.walls("U", keep, Z2, H2, [("f", -3.9, -2.7, 0.8, 2.2, "w", 1, 1), ("f", -0.8, 0.8, 0.8, 2.3, "w", 1, 1), ("f", 2.7, 3.9, 0.8, 2.2, "w", 1, 1), ("b", -3.4, -2.2, 0.8, 2.2, "w", 1, 1), ("b", 0.4, 1.6, 0.8, 2.2, "w", 1, 1)], on=fl, mass=230)
    top = v.slab("Lead", (-5.8, 5.8, -5.4, 3.4), Z2 + H2, Z2 + H2 + 0.25, T("concrete", 4.0, "#B9B6AC"), under=v.inner, on=u, edge=ST)
    for ax, at, a0, a1 in (("x", 3.2, -5.8, 5.8), ("x", -5.2, -5.8, 5.8), ("y", 5.6, -5.0, 3.0), ("y", -5.6, -5.0, 3.0)):
        z = Z2 + H2 + 0.25
        o = [along(ax, a0, a1, at - 0.2, at + 0.2, z, z + 0.5, ST)]
        n = int((a1 - a0) / 1.3)
        o += [along(ax, a0 + (a1 - a0) * (i + 0.22) / n, a0 + (a1 - a0) * (i + 0.78) / n, at - 0.2, at + 0.2, z + 0.5, z + 1.1, ST) for i in range(n)]
        cc = ((a0 + a1) / 2, at, z + 0.5, a1 - a0, 0.4, 1.0)
        v.part(v.new("Teeth"), o, col=[cc if ax == "x" else (cc[1], cc[0], cc[2], cc[4], cc[3], cc[5])], made="stone", on=top, spec=["burst", 5.0, 900, [5, 1, 1] if ax == "x" else [1, 5, 1]])
    RD, BL = F("#C2303A", 0.8), F("#2E5FB8", 0.8)
    tower(v, "TowerA", -5.9, 3.4, 1.55, 9.4, ST, 0.2, flag=RD)
    tower(v, "TowerB", 5.9, 3.4, 1.55, 8.4, ST, 0.2, cap="hat", roof=T("shingles", 1.4, "#4C6E8A", grime=0.4))
    tower(v, "TowerC", -5.9, -5.4, 1.4, 7.6, ST, 0.2, cap="hat", roof=T("shingles", 1.4, "#4C6E8A", grime=0.4))
    # (this one)
    tower(v, "TowerD", 6.3, -5.6, 1.6, 12.6, T("brick", 2.0, "#D8A48C"), 0.2, lean=7.5, flag=BL)
    v.part("Prop", [beam((9.8, -5.6, 0.5), (8.4, -5.6, 6.4), 0.24, PL)], made="wood", on=["TowerD"], ghost=True)
    # the hall
    rug(v, 0.0, -0.9, Z, 1.9, 7.2, F("#7A1E2A", 0.95), F("#B8303C", 0.95))
    v.put("p:armchair", 0.0, -4.3, Z, (0, 1))
    v.part("Dais", [bx(-1.3, 1.3, -4.75, -3.6, Z, Z + 0.02, STONE)], fixed=True)
    v.put("who:ped_grandpa:cane", 0.0, -3.0, Z, (0, 1))
    v.put("p:armor", -1.7, 2.3, Z, (0, -1))
    v.put("p:armor", 1.7, 2.3, Z, (0, -1))
    v.put("p:dining_table", -3.6, -0.6, Z)
    for x, y, f in ((-4.6, -0.6, (1, 0)), (-2.6, -0.6, (-1, 0)), (-3.6, 0.4, (0, -1)), (-3.6, -1.6, (0, 1))):
        v.put("p:dining_chair", x, y, Z, f)
    v.put("p:grandfather_clock", -4.9, 2.3, Z, (1, 0))
    v.put("p:harp", 2.6, -3.9, Z, (0, 1))
    v.put("p:tv_stand", 3.0, 2.2, Z, (0, -1))
    v.put("p:bed", -3.6, -3.6, Z2, (0, 1))
    v.put("p:suitcase", -1.4, -4.2, Z2, (0, 1))
    v.put("p:wardrobe", -4.7, 0.2, Z2, (1, 0))
    v.put("p:bathtub", 1.0, 1.8, Z2, (0, -1))
    v.put("p:rocking_chair", -0.4, -2.8, Z2, (0, 1))
    v.put("p:globe", 2.4, -4.0, Z2)
    v.put("who:ped_tourist:map", -2.6, 9.8, 0.0, (0.3, -1))
    for x in (-3.4, 3.0):
        v.lamp(x, -0.8, Z + H1, 0.8, fl, r=0.3, energy=1.2)
        v.lamp(x, -0.8, Z2 + H2, 0.4, top, energy=1.0)
    for d in (-1, 1):
        o = [beam((d * 1.6, 3.25, Z + 2.2), (d * 1.6, 3.6, Z + 2.5), 0.05, BLACK), cyl(0.09, 0.3, (d * 1.6, 3.6, Z + 2.6), BLACK, verts=10, r2=0.06), sphere(0.13, (d * 1.6, 3.6, Z + 2.85), L("#FFB050", 2.6, "#FFD9A0"), scale=(1, 1, 1.7), segs=10, rings=6)]
        v.part(v.new("Torch"), o, made="metal", on=["GF0"], ghost=True)
        v.light(d * 1.6, 3.9, Z + 2.9, "#FFB060", 1.0, 6.0, night=True)
    v.paths([(-1.6, 1.6, 10.6, 12.6), (8.0, 12.4, 8.6, 12.6)], FLG)
    v.put("car:car_wagon:#4C5B3A", 11.75, 5.0, 0.06, (0, 1))
    v.garden_wall([(-12.8, 12.2), (13.0, 12.2)], 0.8, ST, STONE, gaps=[("x", -1.9, 1.9), ("x", 9.6, 12.7)])
    for x in (-2.15, 2.15):
        v.gate_post(x, 12.2, 1.7, ST, STONE)
    o = [box((4.2, 0.12, 1.25), (-7.4, 12.52, 1.3), PL, bevel=0.03), letters("FAULTY TOWERS", (-7.4, 12.59, 1.5), 0.46, YEL, extrude=0.02), words("A 3-STAR CASTLE. THE STARS ARE OURS", (-7.4, 12.585, 1.1), 0.165, WHITE)] + [bx(x - 0.07, x + 0.07, 12.4, 12.54, -0.2, 1.95, PL) for x in (-9.2, -5.6)]
    v.part("Sign", o, col=[(-7.4, 12.5, 1.2, 4.2, 0.2, 1.5)], made="wood", spec=["burst", 2.5, 60, [3, 1, 2]])
    for x, y, k in ((-4.4, 9.4, "ball_a"), (4.4, 9.4, "ball_a"), (-11.4, -3.0, "tier_a"), (-11.4, 3.0, "tier_a")):
        v.put("t:" + k, x, y, 0.0)
    v.save()


def gabled(v, n, r, z, rise, over, m, on, wallm, axis="y", trim=None, win=None, thick=0.16):
    """A steep roof whose ridge runs along `axis`, its gables closed."""
    x0, x1, y0, y1 = r
    e = v.new(n)
    if axis == "y":
        w = (x1 - x0) / 2
        k = rise / w
        prof = [(x0 - over, z - over * k), ((x0 + x1) / 2, z + rise), (x1 + over, z - over * k)]
        o = [roof_y(prof, y0 - over, y1 + over, m, thick)]
        for y, d in ((y0 + 0.1, -1), (y1 - 0.1, 1)):
            o += gable([(x0, z), ((x0 + x1) / 2, z + rise - 0.1), (x1, z)], y, wallm, 0.2)
            if trim:
                o += [beam((q[0], y + d * (over + 0.12), q[1] - 0.12), (prof[1][0], y + d * (over + 0.12), prof[1][1] - 0.1), 0.16, trim) for q in (prof[0], prof[2])]
                o += [beam(((x0 + x1) / 2, y + d * 0.12, z), ((x0 + x1) / 2, y + d * 0.12, z + rise * 0.86), 0.14, trim)] + [beam(((x0 + x1) / 2 + q * w * 0.62, y + d * 0.12, z), ((x0 + x1) / 2 + q * w * 0.1, y + d * 0.12, z + rise * 0.62), 0.12, trim) for q in (-1, 1)] + [bx(x0, x1, y + d * 0.1 - 0.05, y + d * 0.1 + 0.05, z - 0.02, z + 0.16, trim)]
            if win:
                o += frame("x", y + d * 0.12, (x0 + x1) / 2 - win / 2, (x0 + x1) / 2 + win / 2, z + 0.3, z + 0.3 + win, trim or v.trim, w=0.07, deep=0.1, glass=W("dark"), bars_u=1, bars_z=1)
        lon, a = math.hypot(w + over, rise + over * k), math.atan2(rise, w)
        c = [((x0 + x1) / 2 + q * (w + over) / 2, (y0 + y1) / 2, z + (rise - over * k) / 2 - 0.05, lon, y1 - y0 + 2 * over, 0.2, (0, q * a, 0)) for q in (-1, 1)]
    else:
        w = (y1 - y0) / 2
        k = rise / w
        prof = [(y0 - over, z - over * k), ((y0 + y1) / 2, z + rise), (y1 + over, z - over * k)]
        o = [prism(prof + [(y * 0.985, q - thick) for y, q in prof][::-1], "x", x0 - over, x1 + over, m, "Roof")]
        for x, d in ((x0 + 0.1, -1), (x1 - 0.1, 1)):
            o.append(prism([(y0, z), ((y0 + y1) / 2, z + rise - 0.1), (y1, z)], "x", x - 0.1, x + 0.1, wallm, "Gable"))
            if trim:
                o += [beam((x + d * (over + 0.12), q[0], q[1] - 0.12), (x + d * (over + 0.12), prof[1][0], prof[1][1] - 0.1), 0.16, trim) for q in (prof[0], prof[2])]
            if win:
                o += frame("y", x + d * 0.12, (y0 + y1) / 2 - win / 2, (y0 + y1) / 2 + win / 2, z + 0.3, z + 0.3 + win, trim or v.trim, w=0.07, deep=0.1, glass=W("dark"), bars_u=1, bars_z=1)
        lon, a = math.hypot(w + over, rise + over * k), math.atan2(rise, w)
        c = [((x0 + x1) / 2, (y0 + y1) / 2 + q * (w + over) / 2, z + (rise - over * k) / 2 - 0.05, x1 - x0 + 2 * over, lon, 0.2, (-q * a, 0, 0)) for q in (-1, 1)]
    o.append(bx(x0 + 0.2, x1 - 0.2, y0 + 0.2, y1 - 0.2, z - 0.03, z + 0.01, v.inner))
    v.part(e, o, col=c, made="wood", on=on, spec=["burst", 5.0, 120.0 * (x1 - x0) * (y1 - y0) * 0.1, [4, 4, 2]])
    return e


def hv_tudor(name="hv_tudor", title="WONKY MANOR", sub="EST. 1590 (MONDAY)", cream="#F1E4C4", brick="#C98468", thatch=True):
    """Half-timbered. The other half's still on order."""
    BR = T("brick", 2.0, brick, grime=0.5)
    CR = T("plaster", 3.0, cream, grime=0.35)
    BM = T("wood", 1.4, "#4E3828", grime=0.4)
    ROOF = T("thatch", 2.0, "#D9BE86", grime=0.4) if thatch else T("shingles", 1.4, "#7A4A3C", grime=0.5)
    v = Villa(name, BR, BM, thick=0.3)
    Z, H1, H2 = 0.4, 2.75, 2.5
    Z2 = Z + H1 + 0.25
    lo = (-7.6, 4.4, -4.2, 3.4)
    up = (-7.95, 4.75, -4.55, 3.75)
    v.base((-7.8, 4.6, -4.4, 3.6), Z, T("stone", 2.0, "#D8CCB4", grime=0.4), front=[(-2.4, -0.6, 3.6, 1)])
    g = v.walls("G", lo, Z, H1, [("f", -2.15, -0.85, 0.0, 2.2, "d"), ("f", -6.6, -3.6, 0.8, 2.1, "w", 3, 1), ("f", 0.6, 3.4, 0.8, 2.1, "w", 3, 1), ("b", -5.6, -3.8, 0.8, 2.1, "w", 2, 1), ("b", 1.0, 2.2, 0.0, 2.2, "d"), ("l", -1.6, 0.6, 0.8, 2.1, "w", 2, 1), ("r", -1.6, 0.6, 0.8, 2.1, "w", 2, 1)])
    v.leaf(-2.15, 3.1, Z, 1.28, 2.18, -112, F("#3E5C43", 0.5), [g[0]])
    st = (3.0, 4.05, -3.7, 0.6)
    fl = v.slab("Upper", up, Z2 - 0.25, Z2, T("parquet", 2.4, "#B98A5C", rough=0.6, grime=0.3), under=CR, holes=[st], on=g, edge=BM)
    # (the beams' ends look out from under the jetty)
    v.part("Joists", [bx(-7.6 + i * 0.75 - 0.09, -7.6 + i * 0.75 + 0.09, d * 3.95 - 0.4 - (0.45 if d < 0 else 0.0) + 0.0, d * 3.95 - 0.4 - (0.45 if d < 0 else 0.0) + 0.42, Z2 - 0.42, Z2 - 0.24, BM) for i in range(17) for d in (-1, 1)], made="wood", on=fl, ghost=True)
    v.stairs("y", 1.0, -3.4, 3.02, 4.05, Z, Z2, BM, rail=BM, side=-1)
    v.rail([(2.95, -3.7), (2.95, 0.6), (4.05, 0.6)], Z2, BM, [fl[-1]], h=0.9, close=0.3)

    def timber(axis, at, out, a, b, z0, z1, hs):
        """Posts, rails and braces; none of them quite straight."""
        rnd = _rnd(a * 7.1 + at)
        q = []
        t0, t1 = at - out * 0.03, at + out * 0.05
        q += [along(axis, a, b, t0, t1, z, z + 0.17, BM) for z in (z0, z1 - 0.17)]
        n = max(2, int((b - a) / 0.95))
        for i in range(n + 1):
            u = a + 0.08 + (b - a - 0.16) * i / n
            w = rnd.uniform(-0.05, 0.05)
            zs = free(z0 + 0.17, z1 - 0.17, [(h[3] + z0 - 0.02, h[4] + z0 + 0.1) for h in hs if h[1] - 0.12 < u < h[2] + 0.12])
            for p0, p1 in zs:
                c0, c1 = (u - w, at + out * 0.01, p0), (u + w, at + out * 0.01, p1)
                q.append(beam(c0 if axis == "x" else (c0[1], c0[0], c0[2]), c1 if axis == "x" else (c1[1], c1[0], c1[2]), 0.13, BM))
            if i < n:
                u1 = a + 0.08 + (b - a - 0.16) * (i + 1) / n
                if not any(h[1] - 0.12 < u1 and h[2] + 0.12 > u for h in hs) and rnd.random() < 0.7:
                    f = rnd.random() < 0.5
                    c0, c1 = (u, at + out * 0.0, z0 + 0.1 if f else z1 - 0.1), (u1, at + out * 0.0, z1 - 0.1 if f else z0 + 0.1)
                    q.append(beam(c0 if axis == "x" else (c0[1], c0[0], c0[2]), c1 if axis == "x" else (c1[1], c1[0], c1[2]), 0.1, BM))
        return q
    u = v.walls("U", up, Z2, H2, [("f", -6.4, -4.6, 0.75, 1.95, "w", 2, 1), ("f", -2.2, -0.8, 0.75, 1.95, "w", 1, 1), ("f", 1.6, 3.4, 0.75, 1.95, "w", 2, 1), ("b", -5.8, -4.4, 0.75, 1.95, "w", 1, 1), ("b", -0.6, 0.8, 0.75, 1.95, "w", 1, 1), ("l", -1.2, 0.4, 0.75, 1.95, "w", 1, 1), ("r", 1.4, 2.6, 0.75, 1.95, "w", 1, 1)], on=fl, skin=CR, made="wood", mass=110, extra=timber)
    z = Z2 + H2
    r = gabled(v, "Roof", up, z, 3.5, 0.55, ROOF, u, CR, axis="x", trim=BM, win=0.9)
    # two gables look out at the road, not quite at the same bit of it
    for x, w in ((-5.5, 2.1), (2.6, 1.8)):
        gabled(v, "Dormer", (x - w, x + w, 0.4, 4.35), z - 0.05, w * 1.35, 0.3, ROOF, [u[1], r], CR, axis="y", trim=BM, win=0.95)
    for i, (x, y, h, lean) in enumerate(((-7.0, -1.2, 8.8, -3.5), (1.0, -3.6, 9.4, 4.0))):
        h -= 3.0
        q = [bx(-0.5, 0.5, -0.45, 0.45, 0.0, h, BR), bx(-0.62, 0.62, -0.57, 0.57, h - 0.5, h - 0.32, BR), bx(-0.6, 0.6, -0.55, 0.55, h, h + 0.12, STONE)] + [lathe_shell([(0.2, 0.0), (0.16, 0.62), (0.2, 0.7), (0.14, 0.7), (0.12, 0.0)], T("brick", 2.0, "#C0604A", grime=0.3), steps=12, at=(d * 0.27, 0, h + 0.12)) for d in (-1, 1)]
        place(q, Matrix.Translation((x, y, z)) @ Matrix.Rotation(rad(lean), 4, "Y"))
        v.part("Chimney%d" % i, q, col=[(x + math.sin(rad(lean)) * h / 2, y, z + h / 2, 1.0, 0.9, h, (0, rad(lean), 0))], made="stone", on=[r], spec=["burst", 4.0, 700, [1, 1, 4]])
    # inside: low, warm, and nothing's level
    v.lamp(-4.4, -0.4, Z + H1, 0.45, [fl[0]], r=0.3, energy=1.1)
    v.lamp(1.2, 1.2, Z + H1, 0.45, [fl[-1]], energy=1.0)
    v.lamp(-4.4, -0.4, z, 0.35, [r], energy=0.9)
    v.lamp(1.0, 0.6, z, 0.35, [r], energy=0.9)
    v.light(-1.5, 4.6, Z + 2.2, "#FFD9A0", 0.8, 5.0, night=True)
    rug(v, -4.4, -0.9, Z, 3.0, 2.0, F("#5C2E2A", 0.95), F("#8C4A3A", 0.95))
    v.put("p:fireplace", -7.05, -2.7, Z, (1, 0))
    v.put("p:armchair", -5.4, -1.9, Z, (-1, -0.4))
    v.put("p:rocking_chair", -5.2, 1.6, Z, (0.3, -1))
    v.put("p:couch", -3.4, -3.4, Z, (0, 1))
    v.put("p:grandfather_clock", -2.7, 2.75, Z, (0, -1))
    v.put("p:organ", -7.0, 1.9, Z, (1, 0)) if name == "hv_tudor" else v.put("p:piano", -6.9, 1.9, Z, (1, 0))
    v.put("p:dining_table", 1.0, -1.2, Z)
    for x, f in ((0.0, (1, 0)), (2.0, (-1, 0))):
        v.put("p:dining_chair", x, -1.2, Z, f)
    v.put("p:stove", -0.4, -3.6, Z, (0, 1))
    v.put("p:sideboard", 1.8, 2.7, Z, (0, -1))
    v.put("p:bed", -6.0, -3.0, Z2, (0, 1))
    v.put("p:dresser", -3.0, -4.0, Z2, (0, 1))
    v.put("p:wardrobe", -7.3, 1.9, Z2, (1, 0))
    v.put("p:cat_tree", -2.2, 2.9, Z2, (0, -1))
    v.put("p:bathtub", 0.6, 2.7, Z2, (0, -1))
    v.put("p:toilet", 1.2, -3.8, Z2, (0, 1))
    v.put("p:suitcase", -0.4, -3.6, Z2)
    v.put("who:ped_granny|ped_grandpa:cook|lean", 0.4, -2.9, Z, (0, -1))
    v.put("who:ped_grandpa|ped_granny:cane", 2.4, 7.4, 0.0, (-0.4, 1))
    # a garden that's been argued about
    v.paths([(-2.3, -0.7, 4.5, 12.6), (7.4, 10.6, 1.6, 12.6)], T("cobble", 2.4, "#D8CCB4", grime=0.4))
    v.base((6.6, 11.6, -4.4, 1.6), 0.1, CONC)
    sh = v.walls("S", (6.7, 11.5, -4.3, 1.5), 0.1, 2.5, [("f", 7.4, 10.8, 0.0, 2.2, "o"), ("l", -2.4, -1.2, 0.9, 1.8, "w", 1, 1)], skin=T("planks", 2.4, "#6E5138", grime=0.5), made="wood", inner=T("planks", 2.4, "#A98258", grime=0.5), mass=90)
    gabled(v, "ShedRoof", (6.7, 11.5, -4.3, 1.5), 2.6, 1.9, 0.4, ROOF, sh, T("planks", 2.4, "#6E5138", grime=0.5), axis="y", trim=BM)
    v.put("car:car_wagon|car_muscle:#3F6B4A", 9.1, -1.6, 0.14)
    v.garden_wall([(-12.8, 12.2), (13.0, 12.2)], 0.75, T("stone", 1.8, "#C9BEA8", grime=0.5), STONE, gaps=[("x", -2.6, -0.4), ("x", 7.1, 10.9)])
    v.part("Name", [letters(title, (-8.0, 12.37, 0.44), 0.42, BLACK, extrude=0.02), words(sub, (-8.0, 12.36, 0.16), 0.15, BLACK)], made="metal", on=["Fence0", "Fence1"], ghost=True)
    for x, y, k in ((-3.4, 6.0, "ball_a"), (0.4, 6.0, "ball_a"), (-3.4, 9.6, "tier_a"), (0.4, 9.6, "cone_a"), (-10.6, -6.0, "oak_b"), (-9.8, 8.4, "apple_a")):
        v.put("t:" + k, x, y, 0.0)
    for x, y in ((-7.6, 6.6), (-6.2, 7.6), (-5.6, 6.2)):
        v.put("p:gnome", x, y, 0.0, (0.2, 1))
    v.save()


def _rnd(k):
    import random
    return random.Random(int(k * 1000))


def hv_tudor2():
    hv_tudor("hv_tudor2", "CROOKED ACRE", "THE HOUSE IS STRAIGHT. YOU ARE NOT", "#F4F0E4", "#A8A29A", False)


def hv_deco(name="hv_deco", skin="#F7B8C4", title="MIAMI ADVICE", sub="FREE, AND WORTH IT", line="#35C4C0"):
    """Pink, round at one corner, with portholes. There are flamingos."""
    v = Villa(name, T("stucco", 3.0, skin, grime=0.2), WHITE, thick=0.28)
    LN, WHT = F(line, 0.5), T("plaster", 3.0, "#FFFDF6", grime=0.1)
    CH = T("checker", 1.8, "#F6F2F0", rough=0.35, grime=0.15)
    Z, H1, H2 = 0.4, 3.0, 2.8
    Z2 = Z + H1 + 0.25
    lo = (-7.0, 4.0, -4.2, 3.4)
    R = 3.8
    v.base((-7.4, 4.0, -4.4, 5.0), Z, CH, front=[(-2.6, -0.2, 5.0, 1)])
    v.part("Round", [cyl(R + 0.2, Z + 0.4, (4.0, -0.4, Z / 2 - 0.2), CH, verts=36)], col=[(5.6, -0.4, Z / 2 - 0.1, 4.4, 5.4, Z + 0.2), (5.0, -0.4, Z / 2 - 0.1, 3.0, 7.4, Z + 0.2)], fixed=True)
    g = v.walls("G", lo, Z, H1, [("f", -2.2, -0.6, 0.0, 2.3, "d"), ("f", -6.2, -3.2, 0.9, 2.2, "w", 2, 0), ("f", 0.6, 3.2, 0.9, 2.2, "w", 2, 0), ("b", -6.0, -2.4, 0.0, 2.5, "g", 2, 0), ("b", -1.8, -0.4, 0.0, 2.4, "o"), ("l", -1.4, 0.4, 0.9, 2.2, "w", 1, 0)], sides="fbl")
    st = (-6.65, -5.6, -0.6, 3.0)

    def drum(n, z0, h, on, mat_, holes):
        """The round end: ten flat pieces, glass in some."""
        names = []
        k = 10
        for i in range(k):
            a0, a1 = -90 + 180.0 * i / k, -90 + 180.0 * (i + 1) / k
            m0 = rad((a0 + a1) / 2)
            wd = 2 * R * math.sin(rad(90.0 / k)) + 0.05
            if i in holes:
                q = [box((0.28, wd, holes[i]), (0, 0, holes[i] / 2), mat_, bevel=0.0), box((0.28, wd, h - 2.3), (0, 0, h - (h - 2.3) / 2), mat_, bevel=0.0)]
                q += frame("y", 0.02, -wd / 2, wd / 2, holes[i], 2.3, WHITE, w=0.05, deep=0.12, bars_u=0, bars_z=2)
            else:
                q = [box((0.28, wd, h), (0, 0, h / 2), mat_, bevel=0.0)]
            q += [box((0.03, wd, h), (-0.15, 0, h / 2), v.inner, bevel=0.0)] if i not in holes else []
            place(q, Matrix.Translation((4.0 + (R - 0.14) * math.cos(m0), -0.4 + (R - 0.14) * math.sin(m0), z0)) @ Matrix.Rotation(m0, 4, "Z"))
            c = (4.0 + (R - 0.14) * math.cos(m0), -0.4 + (R - 0.14) * math.sin(m0), z0 + h / 2, 0.28, wd, h, (0, 0, m0))
            w = v.new(n)
            v.part(w, q, col=[c], made="stone", on=on, spec=["burst", 4.5, 260, [1, 1, 3]])
            names.append(w)
        return names
    d1 = drum("D", Z, H1, None, v.skin, {3: 0.9, 4: 0.9, 5: 0.9, 6: 0.9})
    fl = v.slab("Upper", (-7.2, 4.0, -4.4, 3.6), Z2 - 0.25, Z2, OAK, under=WHT, holes=[st], on=g, edge=LN)
    fd = v.new("Disc")
    v.part(fd, [spin([(0.0, Z2 - 0.25), (R + 0.2, Z2 - 0.25), (R + 0.2, Z2), (0.0, Z2)], WHT, axis="z", at=(4.0, -0.4, 0.0), steps=40)], col=[(5.6, -0.4, Z2 - 0.12, 4.2, 5.4, 0.25), (5.0, -0.4, Z2 - 0.12, 2.8, 7.2, 0.25)], made="stone", on=d1, spec=["burst", 5.0, 1100, [3, 3, 1]])
    v.stairs("y", 3.0, -0.9, -6.65, -5.6, Z, Z2, T("marble", 2.4, "#F1EEE8", rough=0.3, grime=0.1), rail=CHROME, side=1)
    v.rail([(-5.55, -0.6), (-5.55, 3.0), (-6.65, 3.0)], Z2, CHROME, [fl[0]], h=0.95)
    u = v.walls("U", lo, Z2, H2, [("f", -6.0, -4.6, 0.8, 2.2, "w", 1, 0), ("f", -1.9, -0.9, 0.9, 1.9, "w", 0, 0), ("f", 0.8, 2.4, 0.8, 2.2, "w", 1, 0), ("b", -4.8, -3.4, 0.8, 2.2, "w", 1, 0), ("b", 0.6, 2.0, 0.8, 2.2, "w", 1, 0), ("l", -2.0, -0.6, 0.8, 2.2, "w", 1, 0)], sides="fbl", on=fl, mass=140)
    d2 = drum("E", Z2, H2, [fd], v.skin, {2: 0.8, 3: 0.8, 4: 0.8, 5: 0.8, 6: 0.8, 7: 0.8})
    tp = v.slab("Lid", (-7.3, 4.0, -4.5, 3.7), Z2 + H2, Z2 + H2 + 0.25, WHT, under=WHT, on=u, edge=LN)
    td = v.new("Disc")
    v.part(td, [spin([(0.0, 0.0), (R + 0.3, 0.0), (R + 0.3, 0.25), (0.0, 0.25)], WHT, axis="z", at=(4.0, -0.4, Z2 + H2), steps=40), spin([(R - 0.3, 0.25), (R + 0.02, 0.25), (R + 0.02, 0.75), (R - 0.3, 0.75), (R - 0.3, 0.25)], v.skin, axis="z", at=(4.0, -0.4, Z2 + H2), steps=40)], col=[(5.6, -0.4, Z2 + H2 + 0.12, 4.2, 5.4, 0.25), (5.0, -0.4, Z2 + H2 + 0.12, 2.8, 7.2, 0.25)], made="stone", on=d2, spec=["burst", 5.0, 900, [3, 3, 1]])
    v.part("Parapet", [bx(-7.0, 4.0, 3.12, 3.4, Z2 + H2 + 0.25, Z2 + H2 + 0.75, v.skin), bx(-7.0, 4.0, -4.2, -3.92, Z2 + H2 + 0.25, Z2 + H2 + 0.75, v.skin), bx(-7.0, -6.72, -3.92, 3.12, Z2 + H2 + 0.25, Z2 + H2 + 0.75, v.skin)], col=[(-1.5, 3.26, Z2 + H2 + 0.5, 11.0, 0.28, 0.5), (-1.5, -4.06, Z2 + H2 + 0.5, 11.0, 0.28, 0.5), (-6.86, -0.4, Z2 + H2 + 0.5, 0.28, 7.0, 0.5)], made="stone", on=tp, spec=["burst", 4.0, 700, [5, 3, 1]])
    # eyebrows over the windows, three lines round the lot, and the fin with its name on
    o = []
    for z in (Z + 2.42, Z2 + 2.42):
        o += [bx(-6.6, 3.9, 3.4, 3.95, z, z + 0.1, WHT), ring(R, R + 0.55, z, z + 0.1, WHT, -90, 90, n=30)]
        place(o[-1:], Matrix.Translation((4.0, -0.4, 0)))
    for k in range(3):
        z = Z2 + H2 - 0.12 - k * 0.14
        o += [bx(-7.03, 4.0, 3.4, 3.43, z - 0.05, z, LN), ring(R, R + 0.035, z - 0.05, z, LN, -90, 90, n=30)]
        place(o[-1:], Matrix.Translation((4.0, -0.4, 0)))
    v.part("Brows", o, made="stone", on=g + d1, ghost=True)
    o = [bx(-3.0, -2.7, 3.2, 4.6, Z, Z2 + H2 + 2.6, v.skin), bx(-3.06, -2.64, 3.14, 4.66, Z2 + H2 + 2.6, Z2 + H2 + 2.72, WHT)] + [bx(-3.02, -2.68, 4.6, 4.66, Z + 0.4, Z2 + H2 + 2.4, L(line, 1.8, line))]
    n = title.split()[0]
    for s_ in (-1, 1):
        for i, ch in enumerate(n):
            o.append(letters(ch, (-2.85 + s_ * 0.16, 3.9, Z2 + H2 + 2.05 - i * 0.78), 0.72, L("#FF6FA0", 2.0, "#FF7FA8"), face=(s_, 0), extrude=0.02))
    v.part("Fin", o, col=[(-2.85, 3.9, (Z + Z2 + H2 + 2.6) / 2, 0.32, 1.4, Z2 + H2 + 2.6 - Z)], made="stone", on=["GF0", "GF1"], spec=["topple", 5.0, 900])
    v.light(-1.4, 5.6, Z + 2.6, "#FF9AC0", 1.0, 7.0, night=True)
    v.light(6.4, 5.0, Z + 2.6, "#7FE8E4", 0.9, 7.0, night=True)
    v.part("Canopy", [bx(-3.0, 0.4, 3.4, 5.0, Z + 2.5, Z + 2.64, WHT), cyl(0.05, 2.5, (0.2, 4.8, Z + 1.25), CHROME, verts=10), bx(-3.0, 0.42, 4.98, 5.03, Z + 2.48, Z + 2.66, LN)], col=[(-1.3, 4.2, Z + 2.57, 3.4, 1.6, 0.16)], made="metal", on=["GF0", "GF1"], spec=["fall", 3.0, 200])
    # the pool's a kidney; well, a rounded box
    v.pool((-7.4, 7.0, -12.4, -4.4), (-5.6, 3.6, -11.6, -6.8), Z, m=WHT, rim=LN, stairs=[(4.6, 6.4, -4.4, 1)])
    F1 = F("#FF7FA8", 0.35)
    q = [torus(0.62, 0.2, (0, 0, 0.08), F1), tube([(0.6, 0, 0.1), (0.95, 0, 0.5), (0.72, 0, 1.0), (0.98, 0, 1.28), (1.18, 0, 1.1)], 0.1, F1, n=10), sphere(0.15, (1.12, 0, 1.18), F1, segs=10, rings=6), cyl(0.07, 0.24, (1.32, 0, 1.08), INK, rot=(0, 2.1, 0), r2=0.02, verts=8)]
    place(q, Matrix.Translation((-2.4, -9.2, Z - 0.06)) @ Matrix.Rotation(rad(40), 4, "Z"))
    v.part("Float", q, col=[(-2.4, -9.2, Z + 0.1, 1.5, 1.5, 0.4)], made="wood", spec=["shove", 1.0, 3])
    for x in (-4.6, -1.8):
        v.part(v.new("Lounger"), [bx(x - 0.36, x + 0.36, -6.35, -4.85, Z + 0.24, Z + 0.32, WHITE, bevel=0.02), bx(x - 0.33, x + 0.33, -6.3, -4.9, Z + 0.32, Z + 0.4, LN, bevel=0.03)] + [bx(x + p - 0.03, x + p + 0.03, k - 0.03, k + 0.03, Z, Z + 0.24, WHITE) for p in (-0.3, 0.3) for k in (-6.2, -5.0)], col=[(x, -5.6, Z + 0.2, 0.72, 1.5, 0.36)], made="wood", spec=["shove", 2.0, 14])
    v.put("sit:ped_beach|ped_tourist:sleep|slouch:0.40", -1.8, -5.2, Z, (0, -1))
    for x, y, f in ((-6.4, 7.6, (1, 0.4)), (-4.8, 8.6, (-0.4, 1)), (-5.6, 9.8, (1, 1)), (3.8, 8.0, (-1, 0.6)), (5.2, 9.0, (0.2, 1))):
        v.put("p:flamingo", x, y, 0.0, f)
    rug(v, 4.4, -0.4, Z, 3.0, 3.0, F(line, 0.95), F("#FFF6EA", 0.95))
    v.put("p:couch", 5.6, -0.4, Z, (-1, 0))
    v.put("p:tv_stand", 1.0, -0.4, Z, (1, 0))
    v.put("p:jukebox", 3.2, -3.4, Z, (0, 1))
    v.put("p:arcade", 2.8, 2.7, Z, (0, -1))
    v.put("p:cafe_table", -3.4, 0.0, Z)
    v.put("p:cafe_chair", -4.4, 0.0, Z, (1, 0))
    v.put("p:cafe_chair", -2.4, 0.0, Z, (-1, 0))
    v.put("p:drinks_fridge", -6.3, -3.2, Z, (1, 0))
    v.put("p:bed", 5.4, -0.4, Z2, (-1, 0))
    v.put("p:lava_lamp", 6.6, 1.2, Z2)
    v.put("p:mirror", 1.0, -3.7, Z2, (0, 1))
    v.put("p:bathtub", -2.6, -3.3, Z2, (0, 1))
    v.put("p:basin", -0.6, -3.7, Z2, (0, 1))
    v.put("p:drum_kit", -2.4, 1.6, Z2, (0, -1))
    v.put("p:amp", -0.8, 2.4, Z2, (0, -1))
    v.put("who:ped_beach|ped_steward:tray|wave", -0.6, 1.2, Z, (0, 1))
    v.lamp(-3.4, 0.0, Z + H1, 0.6, [fl[0]], energy=1.1)
    v.lamp(4.4, -0.4, Z + H1, 0.5, [fd], energy=1.1)
    v.lamp(-2.4, 0.0, Z2 + H2, 0.4, [tp[0]], energy=1.0)
    v.lamp(4.4, -0.4, Z2 + H2, 0.4, [td], energy=1.0)
    v.paths([(-2.8, 0.0, 5.9, 12.6), (8.6, 12.0, -3.0, 12.6)], WHT)
    v.put("car:car_sport|car_muscle:" + line, 10.3, 0.4, 0.06)
    v.garden_wall([(-12.8, 12.2), (13.0, 12.2)], 0.7, v.skin, WHT, gaps=[("x", -3.1, 0.3), ("x", 8.2, 12.3)])
    v.part("Name", [letters(title, (-8.4, 12.37, 0.38), 0.44, LN, extrude=0.02), words(sub, (-8.4, 12.36, 0.11), 0.15, INK)], made="metal", on=["Fence0", "Fence1"], ghost=True)
    for x, y in ((-10.6, 5.4), (7.4, 7.6), (-9.8, -8.6)):
        v.put("t:palm_b", x, y, 0.0)
    v.save()


def hv_deco2():
    hv_deco("hv_deco2", "#BFE6DC", "OCEAN'S ELEVENISH", "TWELVE, IF BARRY COMES", "#F06A8A")


def hv_haul():
    """THE HOUSE THAT ASKED FOR DOOR TO DOOR. It's been on the trailer for eleven years; they've stopped asking."""
    v = Villa("hv_haul", T("siding", 2.4, "#F2D98A", grime=0.35), WHITE, thick=0.2)
    RD, STL = F("#C8302C", 0.45), F("#3E4550", 0.5, 0.4)
    PL = T("planks", 2.4, "#B08A60", grime=0.4)
    Z = 1.55
    H1 = 2.7
    hs = (-5.6, 3.4, -3.4, 2.6)
    # the trailer: two beams, thirty-two wheels, one of them on
    o = [bx(-7.2, 7.4, y - 0.18, y + 0.18, 1.0, 1.38, STL) for y in (-2.2, 1.4)] + [bx(-6.6 + i * 1.55, -6.36 + i * 1.55, -3.3, 2.5, 1.38, 1.54, STL) for i in range(7)] + [bx(-7.25, -7.0, -2.7, 1.9, 0.75, 1.4, RD), box((0.03, 2.6, 0.42), (-7.27, -0.4, 1.08), YEL, bevel=0.0), words("OVERSIZE LOAD (OVERDUE, TOO)", (-7.29, -0.4, 1.08), 0.15, INK, face=(-1, 0))]
    tyr, hub = F("#24262A", 0.85), F("#C9CDD0", 0.4, 0.5)
    c = [(0.1, -0.4, 1.25, 14.6, 5.8, 0.55)]
    for x in (-5.6, -4.3, -3.0, -1.7):
        for y in (-3.1, -2.6, 1.8, 2.3):
            o += [spin([(0.3, -0.2), (0.5, -0.2), (0.56, -0.12), (0.56, 0.12), (0.5, 0.2), (0.3, 0.2)], tyr, axis="y", at=(x, y, 0.56), steps=20), cyl(0.31, 0.3, (x, y, 0.56), hub, rot=(R90, 0, 0), verts=16)]
            c.append((x, y, 0.5, 0.9, 0.42, 1.0))
    o += [box((0.6, 0.6, 1.0), (x, y, 0.45), PL, bevel=0.0) for x in (3.2, 5.8) for y in (-2.2, 1.4)]
    c += [(x, y, 0.45, 0.6, 0.6, 1.0) for x in (3.2, 5.8) for y in (-2.2, 1.4)]
    o += [beam((7.3, -2.2, 1.18), (9.4, -0.4, 0.95), 0.26, STL), beam((7.3, 1.4, 1.18), (9.4, -0.4, 0.95), 0.26, STL), cyl(0.14, 0.95, (9.0, -0.4, 0.45), STL, verts=10)]
    v.part("Trailer", o, col=c, fixed=True)
    v.slab("Floor", (-5.7, 3.5, -3.5, 2.7), Z - 0.02, Z + 0.1, T("parquet", 2.4, "#C99A66", rough=0.6, grime=0.3), fixed=True, split=20.0)
    Z += 0.1
    g = v.walls("G", hs, Z, H1, [("f", -1.7, -0.7, 0.0, 2.15, "d"), ("f", -4.8, -3.2, 0.8, 2.0, "w", 1, 1), ("f", 0.6, 2.2, 0.8, 2.0, "w", 1, 1), ("b", -4.4, -3.0, 0.8, 2.0, "w", 1, 1), ("b", 0.2, 1.6, 0.8, 2.0, "w", 1, 1), ("l", -1.2, 0.2, 0.8, 2.0, "w", 1, 1), ("r", -1.8, -0.6, 0.0, 2.1, "o")], made="wood", mass=95, split=5.0)
    r = gabled(v, "Roof", hs, Z + H1, 2.6, 0.5, T("shingles", 1.4, "#6E8A5C", grime=0.5), g, v.skin, axis="x", trim=WHITE, win=0.9)
    # straps over the lot. FRAGILE
    for x in (-4.0, 1.9):
        q = [(-3.55, Z - 0.4), (-3.98, Z + H1 - 0.52), (-0.4, Z + H1 + 2.7), (3.18, Z + H1 - 0.52), (2.75, Z - 0.4)]
        v.part(v.new("Strap"), [raw([(x - 0.14, a, b), (x + 0.14, a, b), (x + 0.14, a2, b2), (x - 0.14, a2, b2)], [(0, 1, 2, 3)], F("#E23B44", 0.6, thin=True), "Strap", out=False) for (a, b), (a2, b2) in zip(q, q[1:])], made="wood", on=[r], ghost=True)
    v.part("Tag", [box((0.9, 0.03, 0.6), (2.95, 2.62, Z + 1.3), PAPER, bevel=0.0), words("FRAGILE", (2.95, 2.64, Z + 1.42), 0.17, RD), words("THIS WAY HOME", (2.95, 2.64, Z + 1.2), 0.09, INK)], made="wood", on=["GF1"], ghost=True)
    # the other half
    v.slab("Bit", (4.4, 7.2, -3.4, 2.6), Z - 0.1, Z, T("parquet", 2.4, "#C99A66", rough=0.6, grime=0.3), fixed=True, split=20.0)
    q = v.walls("H", (4.4, 7.2, -3.4, 2.6), Z, H1, [("f", 5.2, 6.4, 0.8, 2.0, "w", 1, 1), ("r", -1.2, 0.2, 0.8, 2.0, "w", 1, 1)], sides="fbr", made="wood", mass=95)
    v.part("Tarp", [raw([(4.3, -3.6, Z + H1), (7.4, -3.6, Z + H1), (7.4, -0.4, Z + H1 + 0.9), (4.3, -0.4, Z + H1 + 1.2), (7.4, 2.8, Z + H1), (4.3, 2.8, Z + H1)], [(0, 1, 2, 3), (3, 2, 4, 5)], F("#2E6FD8", 0.5, thin=True), "Tarp", out=False)], col=[(5.8, -0.4, Z + H1 + 0.4, 3.0, 6.2, 0.7)], made="wood", on=q, spec=["burst", 3.0, 40, [2, 2, 1]])
    # up to the front door: a movers' ramp
    v.part("Steps", [bx(-1.9 + 0.0, -0.5, 2.7 + i * 0.36, 2.7 + (i + 1.15) * 0.36, Z - (i + 1) * Z / 7.0 - 0.06, Z - (i + 1) * Z / 7.0, PL) for i in range(6)] + [beam((x, 2.7, Z - 0.2), (x, 5.1, 0.0), 0.12, PL) for x in (-1.85, -0.55)], col=[(-1.2, 3.95, Z / 2 - 0.12, 1.4, 2.9, 0.1, (-math.atan2(Z, 2.5), 0, 0))], made="wood", walk=[_slope_y(-1.9, -0.5, 2.7, Z, 5.35)], spec=["burst", 3.0, 80, [2, 4, 1]])
    # home, for eleven years
    v.lamp(-2.4, -0.4, Z + H1, 0.5, [r], energy=1.2)
    v.lamp(1.6, -0.4, Z + H1, 0.5, [r], energy=1.1)
    v.light(-1.2, 3.6, Z + 2.2, "#FFD9A0", 0.9, 6.0, night=True)
    rug(v, -2.6, -0.8, Z, 2.4, 1.8, F("#3F6B8A", 0.95), F("#D8C08A", 0.95))
    v.put("p:couch", -2.6, -2.5, Z, (0, 1))
    v.put("p:tv_stand", -2.8, 2.05, Z, (0, -1))
    v.put("p:bed", 2.4, -2.2, Z, (0, 1))
    v.put("p:kitchenette", 2.95, 1.6, Z, (-1, 0))
    v.put("p:dining_table", -4.4, 0.6, Z)
    v.put("p:bathtub", 6.4, -2.4, Z, (-1, 0))
    v.put("p:toilet", 5.2, -2.9, Z, (0, 1))
    v.put("p:box", 5.4, 1.6, Z)
    v.put("p:box", 6.1, 1.8, Z)
    v.put("who:ped_hair|ped_parent:wave", -1.2, 1.2, Z, (0, 1))
    v.put("who:ped_kid:cheer", 0.4, 6.2, 0.0, (0, 1))
    v.put("p:gnome", -3.4, 4.6, 0.0, (0, 1))
    v.put("p:mailbox_farm", -4.4, 11.4, 0.0, (0, 1))
    v.put("p:bbq", -6.4, 5.4, 0.0, (0, 1))
    v.put("p:armchair", -8.0, 6.0, 0.0, (1, 0.6))
    v.put("p:cone", 9.9, 1.2, 0.0)
    v.put("p:cone", 9.9, -2.0, 0.0)
    v.put("p:cone", -7.9, 3.4, 0.0)
    o = [bx(x - 0.06, x + 0.06, 11.9, 12.02, -0.3, 2.1, PL) for x in (-10.4, -6.0)] + [box((5.0, 0.08, 1.5), (-8.2, 12.05, 1.45), F("#2E6FD8", 0.5), bevel=0.02), words("MOVED BY FRAGILE MOVERS INC.", (-8.2, 12.1, 1.92), 0.22, WHITE), letters("ALMOST THERE", (-8.2, 12.1, 1.46), 0.5, YEL, extrude=0.015), words("EXPECTED ARRIVAL: TUESDAY", (-8.2, 12.1, 0.95), 0.21, WHITE)]
    v.part("Sign", o, col=[(-8.2, 12.05, 1.3, 5.0, 0.16, 1.8)], made="wood", spec=["burst", 2.5, 70, [3, 1, 2]])
    v.paths([(-2.0, -0.4, 5.4, 12.6)], T("gravel", 2.5, "#D8D0C0", grime=0.3))
    v.put("t:oak_b", 9.6, -8.6, 0.0)
    v.put("t:apple_a", -10.2, -5.0, 0.0)
    v.save()


def _slope_y(x0, x1, y0, z0, y1):
    q = raw([(x0, y0, z0), (x1, y0, z0), (x1, y1, 0.0), (x0, y1, 0.0)], [(0, 1, 2, 3)], CONC, "Slope", out=False)
    if q.data.polygons[0].normal.z < 0:
        q.data.flip_normals()
    return q


def hv_frame():
    """COMING SOON. It said so in 1987."""
    v = Villa("hv_frame", T("concrete", 4.0, "#CFCBC0"), F("#D8B07A", 0.8), thick=0.2)
    TM = T("wood", 1.4, "#D8B07A", grime=0.3)
    BLK = T("concrete", 2.4, "#BDB9AE", grime=0.5)
    Z, H1 = 0.35, 2.9
    v.base((-7.0, 5.0, -4.6, 4.0), Z, CONC, front=[(-1.8, -0.4, 4.0, 1)])
    g = v.walls("G", (-6.8, 4.8, -4.4, 3.8), Z, 1.7, [("f", -1.7, -0.5, 0.0, 1.7, "o"), ("f", 1.2, 3.4, 0.9, 1.7, "o"), ("l", -1.8, 0.6, 0.9, 1.7, "o"), ("b", -4.6, -2.2, 0.0, 1.7, "o")], skin=BLK, inner=BLK, mass=140)
    # studs, a floor that's mostly joists, half a roof
    Zt = Z + H1
    for i, (p, q, on) in enumerate((((-6.7, 3.7), (4.7, 3.7), g[:2]), ((-6.7, -4.3), (4.7, -4.3), g[2:4]), ((-6.7, -4.3), (-6.7, 3.7), g[4:5]), ((4.7, -4.3), (4.7, 3.7), g[5:6]))):
        axis = "x" if p[1] == q[1] else "y"
        a, b, at = (p[0], q[0], p[1]) if axis == "x" else (p[1], q[1], p[0])
        n = int((b - a) / 0.62)
        o = [along(axis, a + (b - a) * k / n - 0.045, a + (b - a) * k / n + 0.045, at - 0.07, at + 0.07, Z + 1.7, Zt, TM) for k in range(n + 1) if (k * 7 + i) % 5] + [along(axis, a, b, at - 0.07, at + 0.07, z, z + 0.09, TM) for z in (Z + 1.7, Zt)]
        c = ((a + b) / 2, at, Z + 2.35, b - a, 0.14, 1.3)
        v.part("Studs%d" % i, o, col=[c if axis == "x" else (c[1], c[0], c[2], c[4], c[3], c[5])], made="wood", on=on or g, spec=["burst", 3.0, 160, [6, 1, 2] if axis == "x" else [1, 6, 2]])
    st = ["Studs%d" % i for i in range(4)]
    v.part("Joists", [bx(-6.7, 4.7, -4.3 + k * 0.62 - 0.045, -4.3 + k * 0.62 + 0.045, Zt + 0.09, Zt + 0.32, TM) for k in range(14)] + [bx(-6.6, -2.2, -4.2, 1.4, Zt + 0.32, Zt + 0.35, T("planks", 2.4, "#C9A070", grime=0.4))], col=[(-4.4, -1.4, Zt + 0.22, 4.4, 5.6, 0.26), (1.2, 0, Zt + 0.2, 7.0, 8.0, 0.1)], made="wood", on=st, spec=["burst", 3.5, 420, [5, 5, 1]])
    o = []
    for k in range(5):
        x = -6.4 + k * 1.1
        o += [beam((x, -4.6, Zt + 0.3), (x, -0.3, Zt + 3.0), 0.1, TM), beam((x, 4.0, Zt + 0.3), (x, -0.3, Zt + 3.0), 0.1, TM), beam((x, -2.4, Zt + 1.6), (x, 1.8, Zt + 1.6), 0.08, TM)]
    o += [beam((-6.6, -0.3, Zt + 3.0), (-1.4, -0.3, Zt + 3.0), 0.12, TM)]
    v.part("Rafters", o, col=[(-4.2, d * 2.2 - 0.3, Zt + 1.65, 4.8, 5.0, 0.12, (-d * math.atan2(2.7, 4.3), 0, 0)) for d in (-1, 1)], made="wood", on=["Joists"], spec=["burst", 3.0, 260, [4, 4, 2]])
    # a door, hung first, for morale
    v.part("Door", [bx(-1.75, -1.65, 3.6, 3.86, Z, Z + 2.2, F("#C8302C", 0.4)), bx(-0.55, -0.45, 3.6, 3.86, Z, Z + 2.2, F("#C8302C", 0.4)), bx(-1.75, -0.45, 3.6, 3.86, Z + 2.2, Z + 2.32, F("#C8302C", 0.4)), words("MIND THE HOUSE", (-1.1, 3.87, Z + 2.26), 0.1, WHITE)], made="wood", on=g[:2], ghost=True)
    v.stairs("x", 1.0, -2.6, -3.9, -2.8, Z, Zt + 0.35, TM)
    for x, y in ((-3.2, 0.4), (2.4, -1.0)):
        v.put("who:ped_worker:coffee|clipboard", x, y, Z, (0.4, 1))
    v.put("sit:ped_worker:eat:0.45", 2.6, 6.2, 0.0, (0, 1))
    v.put("p:box", 2.6, 6.2, 0.0)
    v.put("fix:cement_mixer", 7.6, 5.4, 0.0, (0, 1))
    v.put("fix:plank_pile", 8.8, -1.0, 0.0, (1, 0))
    v.put("p:pallet_boxes", 8.2, 2.2, 0.0)
    v.put("p:wheelbarrow", 5.8, 7.4, 0.0, (0.4, 1))
    v.put("p:porta_potty", -10.8, 5.4, 0.0, (1, 0.4))
    v.put("p:step_ladder", -4.6, 1.8, Z, (0, 1))
    v.put("p:tool_chest", -5.8, 2.9, Z, (0, -1))
    v.put("p:mop_bucket", 3.4, 2.6, Z)
    for x in (-3.4, -1.0, 1.4):
        v.put("p:barrier", x, 11.6, 0.0, (0, 1))
    v.put("car:car_pickup:#E8E4DA", 10.6, 4.6, 0.06, (0, 1))
    o = [bx(x - 0.07, x + 0.07, 11.9, 12.04, -0.3, 3.3, TM) for x in (-11.4, -6.4)] + [box((5.8, 0.08, 2.4), (-8.9, 12.08, 2.0), WHITE, bevel=0.02), letters("COMING SOON", (-8.9, 12.13, 2.72), 0.62, F("#2E7D4F", 0.5), extrude=0.015), words("LUXURY RESIDENCE, 14 BATHROOMS", (-8.9, 12.13, 2.2), 0.24, INK), words("READY SPRING 1987", (-8.9, 12.13, 1.72), 0.32, F("#C8302C", 0.5)), bx(-10.5, -7.3, 12.12, 12.14, 1.69, 1.75, INK), words("(SPRING. WE DIDN'T SAY WHICH)", (-8.9, 12.13, 1.2), 0.2, INK)]
    v.part("Sign", o, col=[(-8.9, 12.05, 1.7, 5.8, 0.16, 3.0)], made="wood", spec=["burst", 2.5, 90, [4, 1, 3]])
    v.save()


ALL = {"hv_tudor": hv_tudor, "hv_tudor2": hv_tudor2, "hv_deco": hv_deco, "hv_deco2": hv_deco2, "hv_haul": hv_haul, "hv_frame": hv_frame, "hv_casa": hv_casa, "hv_casa2": hv_casa2, "hv_glass": hv_glass, "hv_glass2": hv_glass2, "hv_glass3": hv_glass3, "hv_castle": hv_castle}

if __name__ == "__main__":
    main(ALL)
