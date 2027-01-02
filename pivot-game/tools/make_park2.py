"""LAVALAND's ground and what stands about on it: the paths and the car park, fence, gate, the lava fountain, lamps,
the map, the cut-out board, the stage, the toilets (see arch_kit.py; park_plan.py says where everything is)

    cd pivot-game/tools; ONLY=vp_gate blender -b --python make_park2.py
"""
import os
import sys

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import numpy as np  # noqa: E402
from mathutils.geometry import delaunay_2d_cdt  # noqa: E402

import coaster  # noqa: E402
import park_plan as plan  # noqa: E402
from make_park import *  # noqa: E402,F401,F403

EDGING = T("paving", 1.6, "#9C7F6C", grime=0.5)
STAR = T("paving", 3.0, "#C4574A", grime=0.4)
STAR2 = T("paving", 3.0, "#F0E6D2", grime=0.4)
TAR = T("asphalt", 5.0, "#8A8C92", grime=0.8)
LINE = T("asphalt", 5.0, "#F2F0E8", grime=0.5)
ROCK = T("basalt", 3.0, "#5C5052", grime=0.6)
ROCK2 = T("basalt", 2.2, "#7A6660", grime=0.6)
PLASTER = T("plaster", 2.0, "#F2E8D2", grime=0.4)
HX, HZ = plan.HUB


def joined(shapes):
    """Flat shapes laid over one another, as triangles that don't overlap: [(polygon, what), ...], the last one wins.
    Gives (points, [(a, b, c, what), ...], [the outline's edges])."""
    vs, fs, kind = [], [], []
    for poly, k in shapes:
        b = len(vs)
        vs += [Vector((float(p[0]), float(p[1]))) for p in poly]
        fs.append(tuple(range(b, len(vs))))
        kind.append(k)
    v, _, f, _, _, whose = delaunay_2d_cdt(vs, [], fs, 1, 1e-4)
    tris, count = [], {}
    for t, w in zip(f, whose):
        if not w:
            # (a hair's breadth between two pieces: whatever's round its middle)
            w = [0]
        tris.append((t[0], t[1], t[2], kind[max(w)]))
        for i in range(3):
            e = (t[i], t[(i + 1) % 3])
            count[e] = count.get(e, 0) + 1
    rim = [e for e in count if (e[1], e[0]) not in count]
    return v, tris, rim


def chains(rim):
    """The outline's edges, one after the other: [[point numbers], ...], closed ones with their first point again."""
    nxt = {}
    for a, b in rim:
        nxt.setdefault(a, []).append(b)
    out = []
    while nxt:
        a = next(iter(nxt))
        line = [a]
        while a in nxt:
            b = nxt[a].pop()
            if not nxt[a]:
                del nxt[a]
            line.append(b)
            a = b
            if a == line[0]:
                break
        out.append(line)
    return out


def ways(shrink=0.0):
    """Every way as a row of four-sided pieces, every square and corner as a shape."""
    out = []
    for pts, h in plan.WAYS:
        p = plan.smooth_line(pts, 2.2)
        t = np.gradient(p, axis=0)
        t /= np.linalg.norm(t, axis=1)[:, None]
        n = np.stack([-t[:, 1], t[:, 0]], 1) * (h - shrink)
        for i in range(len(p) - 1):
            out.append([p[i] - n[i], p[i + 1] - n[i + 1], p[i + 1] + n[i + 1], p[i] + n[i]])
    out += [plan.disc(x, z, r - shrink) for x, z, r in plan.ROUND]
    out += [plan.rect((x0 + shrink, z0 + shrink, x1 - shrink, z1 - shrink)) for x0, z0, x1, z1 in plan.RECTS]
    return out


def parked():
    """Where cars stand in the car park: (x, z, faces east?), and the lines between them."""
    x0, z0, x1, z1 = plan.LOT[0]
    cars, lines = [], []
    pitch = 2.75
    n = int((z1 - z0 - 1.0) / pitch)
    for c0, c1, east in ((x0 + 0.3, x0 + 5.3, False), (x0 + 11.6, x0 + 16.6, True), (x0 + 16.8, x0 + 21.8, False), (x1 - 5.3, x1 - 0.3, True)):
        for i in range(n + 1):
            z = z0 + 0.6 + i * pitch
            if c0 > x0 + 8 and c1 < x1 - 8 and z > z1 - 5.0:
                continue
            lines.append((c0, z - 0.06, c1, z + 0.06))
            if i < n:
                cars.append(((c0 + c1) / 2, z + pitch / 2, east))
    return cars, lines


def flat(v, tris, mats, z, name, at=None, mirror=False):
    """Triangles in the game's axes, laid flat (or as they are, for a drawing on a board)."""
    out = []
    for k, m in mats.items():
        its = [t for t in tris if t[3] == k]
        if not its:
            continue
        used = sorted({i for t in its for i in t[:3]})
        no = {i: j for j, i in enumerate(used)}
        o = raw([(v[i][0] - HX, -(v[i][1] - HZ), z) for i in used], [tuple(no[i] for i in t[:3]) for t in its], m, name, out=False)
        if sum(p.normal.z * p.area for p in o.data.polygons) < 0:
            o.data.flip_normals()
        out.append(o)
    return out


def vp_ground():
    a = Arch("vp_ground")
    cars, lines = parked()
    shapes = [(p, 0) for p in ways()] + [(p, 1) for p in ways(0.42)]
    px, pz, pr = plan.ROUND[0]
    shapes += [(plan.disc(px, pz, 13.6), 0), (plan.disc(px, pz, 13.1), 2)]
    for i in range(16):
        f = math.radians(i * 22.5)
        g = math.radians(11.25)
        r = 12.6 if i % 2 == 0 else 9.6
        shapes.append(([(px + math.cos(f) * r, pz + math.sin(f) * r), (px + math.cos(f + g) * 6.9, pz + math.sin(f + g) * 6.9), (px + math.cos(f - g) * 6.9, pz + math.sin(f - g) * 6.9)], 3))
    shapes += [(plan.disc(px, pz, 6.9), 0), (plan.disc(px, pz, 6.5), 1)]
    shapes += [(plan.rect(r), 4) for r in plan.LOT] + [(plan.rect(r), 5) for r in lines]
    v, tris, rim = joined(shapes)
    objs = flat(v, tris, {0: EDGING, 1: PAVE, 2: STAR2, 3: STAR, 4: TAR, 5: LINE}, 0.025, "Paths")
    # kerbs, but for where the paths meet the road and the car park
    n = 0
    for line in chains(rim):
        pts = [v[i] for i in line]
        bit = []
        for p in pts + [None]:
            open_ = p is not None and not (p[1] < 650.9 or (plan.LOT[1][0] - 1 < p[0] < plan.LOT[1][2] + 1 and p[1] < 660.5) or (abs(p[0] - plan.LOT[0][2]) < 0.6 and 684 < p[1] < 696))
            if open_:
                bit.append(Vector((p[0] - HX, -(p[1] - HZ), 0.03)))
            if not open_ or p is pts[-1]:
                if len(bit) > 1:
                    shut = (bit[0] - bit[-1]).length < 1e-3 and len(bit) > 3
                    objs.append(sweep(bit[:-1] if shut else bit, 0.17, 0.13, CONC, bev=0.0, closed=shut, cap=not shut))
                    n += 1
                bit = []
    print("PATHS", len(tris), "triangles", n, "kerbs")
    a.part("Paths", objs, col=None, fixed=True)
    s = a.info["spots"]

    def spot(name, x, z, yaw=0.0, y=0.0):
        s.setdefault(name, []).append([round(x - HX, 3), y, round(z - HZ, 3), round(yaw, 4)])
    for k, (x, z, f) in plan.PLACES.items():
        spot(k, x, z, math.radians(f))
    for x, z, east in cars:
        spot("car", x, z, -math.pi / 2 if east else math.pi / 2)
    # lamps down both sides of the ways, benches and bins between them
    rng = np.random.default_rng(5)
    put = []

    def clear(x, z, r):
        way = float(plan.off(x, z, True))
        return way > r and float(plan.taken(x, z)) > r + 0.4 and all(math.hypot(x - q[0], z - q[1]) > 2.0 + r for q in put) and plan.EDGE[0] + 1 < x < plan.EDGE[2] - 1 and plan.EDGE[1] + 1.2 < z < plan.EDGE[3] - 1
    kind = 0
    for w, (pts, h) in enumerate(plan.WAYS):
        p = plan.smooth_line(pts, 0.5)
        d = np.concatenate([[0], np.cumsum(np.linalg.norm(np.diff(p, axis=0), axis=1))])
        gap = 11.0 if w else 9.0
        side = 1
        q = gap * 0.45
        while q < d[-1]:
            i = int(np.searchsorted(d, q))
            i = min(max(i, 1), len(p) - 2)
            t = (p[i + 1] - p[i - 1]) / max(np.linalg.norm(p[i + 1] - p[i - 1]), 1e-6)
            nn = np.array([-t[1], t[0]])
            for sd in ((side, -side) if w == 0 else (side,)):
                x, z = p[i] + nn * sd * (h + 0.62)
                if clear(x, z, 0.35):
                    put.append((x, z))
                    spot("lamp", x, z, math.atan2(nn[0] * sd, nn[1] * sd))
            # a bench across from it, looking at the way
            x, z = p[i] - nn * side * (h + 0.75)
            if w and clear(x, z, 0.5):
                put.append((x, z))
                kind += 1
                spot("bench" if kind % 3 else "bin", x, z, math.atan2(-nn[0] * side, -nn[1] * side))
            q += gap * (0.9 + 0.2 * rng.random())
            side = -side
    # the plaza: benches round the lava, their backs to the lawns, and lamps between
    for i in range(12):
        f = math.radians(15 + i * 30)
        x, z = px + math.cos(f) * 14.2, pz + math.sin(f) * 14.2
        if abs(math.cos(f)) < 0.32 and math.sin(f) < 0:
            continue
        spot("lamp" if i % 3 == 0 else "bench", x, z, math.atan2(x - px, z - pz))
    # tables by the stage and next to the wheel
    for x, z in ((672, 776.5), (677, 778), (674, 782), (669.5, 780.5), (679.5, 782), (646, 768), (652, 776), (651, 768.5)):
        spot("table", x, z, float(rng.random()) * 3.0)
    # whoever strolls about: round the west side, round the east side, up and down Main Street
    for k, path in enumerate(([(738, 712), *[tuple(q) for q in plan.WAYS[1][0]], (738, 726)], [(746, 712), (752, 722), (768, 726), (780, 736), (786, 752), (784, 768), (770, 775), (752, 773), (744, 762), (746, 746), (742, 727)],
                              [(737, 652), (737, 706), (731, 716), (740, 725), (749, 716), (743, 706), (743, 652)], [(752, 714), (770, 710), (788, 704.5), (804, 698), (812, 687), (812, 670), (817, 670), (816, 688), (806, 700), (789, 706.5), (771, 712), (754, 718)])):
        for q in plan.smooth_line(list(path) + [path[0]], 2.5)[:-1]:
            spot("walk%d" % k, float(q[0]), float(q[1]))
    a.save()


def vp_fence():
    a = Arch("vp_fence")
    x0, z0, x1, z1 = plan.EDGE
    gates = [(641.2, 650.8), (plan.PLACES["gate"][0] - 12.2, plan.PLACES["gate"][0] + 12.2)]
    iron = F("#2B2D33", 0.5, 0.3)

    def run(p, q):
        p, q = Vector((p[0] - HX, -(p[1] - HZ), 0)), Vector((q[0] - HX, -(q[1] - HZ), 0))
        d = q - p
        n = max(1, int(math.ceil(d.length / 4.05)))
        for i in range(n):
            u, w = p + d * (i / n), p + d * ((i + 1) / n)
            t = (w - u).normalized()
            m = Matrix((t, Vector((-t.y, t.x, 0)), Vector((0, 0, 1)))).transposed().to_4x4()
            L_ = (w - u).length
            o = [bx(-0.07, 0.07, -0.07, 0.07, 0, 2.02, RED), sphere(0.12, (0, 0, 2.1), GOLD, segs=8, rings=5), bx(0, L_, -0.025, 0.025, 0.28, 0.36, iron), bx(0, L_, -0.025, 0.025, 1.36, 1.44, iron)]
            k = 9
            for j in range(k):
                x = L_ * (j + 0.7) / (k + 0.4)
                h = 1.95 if j % 2 else 1.72
                o.append(prism([(x - 0.045, 0.12), (x + 0.045, 0.12), (x + 0.045, h - 0.42), (x + 0.10, h - 0.22), (x + 0.0, h), (x - 0.06, h - 0.24), (x - 0.045, h - 0.42)], "y", -0.012, 0.012, iron))
            place(o, Matrix.Translation(u) @ m)
            c = (u + w) / 2
            a.part("F%d" % len(a.parts), o, col=[(c.x, c.y, 1.0, max(abs(t.x) * L_, 0.12), max(abs(t.y) * L_, 0.12), 2.0)], made="metal", at=tuple(u))
    # (its north-west corner is cut off: the road goes round there)
    run((x0 + 4.4, z0), (gates[0][0], z0))
    run((gates[0][1], z0), (gates[1][0], z0))
    run((gates[1][1], z0), (x1, z0))
    run((x1, z0), (x1, z1))
    run((x1, z1), (x0, z1))
    run((x0, z1), (x0, z0 + 5.2))
    run((x0, z0 + 5.2), (x0 + 4.4, z0))
    a.save()


def crag(r0, r1, h, m, seed, n=22, k=9, rough=0.16, at=(0, 0, 0), top=0.0):
    """A cone of rock with ribs down its sides."""
    rng = rnd_(seed)
    ph = [rng.uniform(0, TAU_) for _ in range(6)]
    vs, fs = [], []
    for i in range(k + 1):
        t = i / k
        r = r0 + (r1 - r0) * t ** 0.75
        for j in range(n):
            f = TAU_ * j / n
            w = 1 + rough * (0.6 * math.sin(3 * f + ph[0] + t * 2) + 0.5 * math.sin(5 * f + ph[1] - t * 3) + 0.4 * math.sin(9 * f + ph[2] + t * 5)) * (1 - 0.35 * t) + rng.uniform(-0.3, 0.3) * rough
            vs.append((at[0] + math.cos(f) * r * w, at[1] + math.sin(f) * r * w, at[2] + h * t + (rng.uniform(-0.12, 0.12) * h / k if 0 < i < k else 0)))
    for i in range(k):
        for j in range(n):
            q = (j + 1) % n
            fs.append((i * n + j, i * n + q, (i + 1) * n + q, (i + 1) * n + j))
    fs.append(tuple(k * n + j for j in range(n)))
    return raw(vs, fs, m, "Crag", smooth=True, angle=28)


def stream(pts, w, m, at=(0, 0, 0)):
    """Lava running down: a flat, wobbling ribbon through the points, bulging a little."""
    pts = [Vector(p) + Vector(at) for p in pts]
    vs, fs = [], []
    for i, p in enumerate(pts):
        a_, b_ = pts[max(i - 1, 0)], pts[min(i + 1, len(pts) - 1)]
        t = (b_ - a_).normalized()
        out = Vector((p.x - at[0], p.y - at[1], 0)).normalized()
        s = t.cross(out).normalized()
        nn = s.cross(t)
        ww = w * (1 + 0.35 * math.sin(i * 2.1)) * (1 + 0.5 * i / len(pts))
        vs += [tuple(p - s * ww), tuple(p + nn * ww * 0.45 + out * 0.02), tuple(p + s * ww)]
    for i in range(len(pts) - 1):
        q = i * 3
        fs += [(q, q + 1, q + 4, q + 3), (q + 1, q + 2, q + 5, q + 4)]
    o = raw(vs, fs, m, "Lava", smooth=True, angle=80, out=False)
    c = o.data.polygons[len(fs) // 2]
    if c.normal.dot(Vector((c.center.x - at[0], c.center.y - at[1], 0.3))) < 0:
        o.data.flip_normals()
    return o


def runs(r0, r1, h, f, seed, off=0.04, n=8, at=(0, 0, 0)):
    """Where a stream runs down a crag of that shape, at the angle f."""
    rng = rnd_(seed)
    out = []
    for i in range(n):
        t = 1 - i / (n - 1)
        r = (r0 + (r1 - r0) * t ** 0.75) * (1.04 + 0.05 * rng.random()) + off
        g = f + 0.16 * math.sin(i * 1.3 + seed)
        out.append((math.cos(g) * r, math.sin(g) * r, h * t + 0.02))
    return out


def vp_gate():
    a = Arch("vp_gate")
    # two volcanoes, smoking
    for s in (-1, 1):
        x = s * 9.0
        o = [crag(2.9, 1.05, 7.6, ROCK, 31 + s, 24, 10, 0.12, at=(x, 0, -0.1)), cyl(0.95, 0.08, (x, 0, 7.46), LAVA2, verts=16)]
        for i, f in enumerate((0.6, 2.0, 3.6, 5.2)):
            o.append(stream(runs(2.9, 1.05, 7.6, f + s * 0.3, 5 + i, 0.05), 0.17, LAVA, at=(x, 0, -0.1)))
        # flames
        for i in range(7):
            f = i * TAU_ / 7
            h = 0.9 + 0.5 * ((i * 37) % 10) / 10
            q = lathe([(0.02, 0.0), (0.26, h * 0.25), (0.17, h * 0.6), (0.0, h)], LAVA if i % 2 else LAVA2, "Flame", (x + math.cos(f) * 0.42, math.sin(f) * 0.42, 7.45), 7)
            o.append(q)
        a.part("Volcano%d" % (s + 1), o, col=[(x, 0, 1.9, 4.4, 4.4, 3.8), (x, 0, 5.6, 2.6, 2.6, 3.8)], made="stone")
        a.light(x, 1.5, 7.9, "#FF8A3A", 3.0, 16.0, True)
        a.spot("smoke", x, 0, 8.0)
    # the board between them: a bow, letters a man high
    o = []
    R, C = 26.0, -18.6
    top = lambda x: C + math.sqrt(R * R - x * x)
    pts = [(-8.6 + 17.2 * i / 20) for i in range(21)]
    poly = [(x, 6.0 + (top(x) - 7.4) * 0.55) for x in pts] + [(x, top(x) + 1.9) for x in reversed(pts)]
    o.append(prism(poly, "y", -0.22, 0.22, RED))
    inner = [(x * 0.975, 6.0 + (top(x) - 7.4) * 0.55 + 0.16) for x in pts] + [(x * 0.975, top(x) + 1.74) for x in reversed(pts)]
    o.append(prism(inner, "y", -0.25, 0.25, F("#7A1E1A", 0.5)))
    word = "LAVALAND"
    for s in (1, -1):
        for i, ch in enumerate(word):
            x = (i - 3.5) * 1.92
            z = 6.0 + (top(x) - 7.4) * 0.55 + 1.55
            m = (L("#FFB23A", 2.4, "#FFC04A"), L("#FF6A2A", 2.4, "#FF7A3A"))[i % 2]
            q = letters(ch, (0, 0, 0), 2.25, m, face=(0, s), extrude=0.07)
            place([q], Matrix.Translation((-s * x, s * 0.29, z)) @ Matrix.Rotation(-math.asin(x / R) * -1.0 * (1 if s > 0 else 1) * (-s), 4, "Y"))
            o.append(q)
        o.append(words("THE FLOOR IS LAVA. SO ARE THE PRICES.", (0, s * 0.27, 6.28), 0.44, WHITE, face=(0, s)))
    ed = [(x, 6.0 + (top(x) - 7.4) * 0.55 + 0.08) for x in pts] + [(x, top(x) + 1.82) for x in reversed(pts)]
    o += bulbs([(x, s * 0.25, z) for s in (-1, 1) for x, z in ed], 0.075, 2)
    a.part("Board", o, col=[(0, 0, 8.6, 17.2, 0.5, 4.6)], made="metal", on=["Volcano0", "Volcano2"], spec=["fall", 6.0, 900, [6, 2, 1]])
    # two kiosks, the ropes that sort out who's next
    for s in (-1, 1):
        x = s * 4.85
        o = [bx(x - 1.0, x + 1.0, -0.9, 0.9, 0, 1.0, BLUE, bevel=0.03), bx(x - 1.06, x + 1.06, -1.0, 1.0, 1.0, 1.08, STEEL), bx(x - 1.0, x + 1.0, -0.9, 0.9, 0, 0.14, DARK)]
        for u in (-0.94, 0.94):
            for v in (-0.84, 0.84):
                o.append(bx(x + u - 0.05, x + u + 0.05, v - 0.05, v + 0.05, 1.08, 2.4, WHITE))
        k = 12
        for i in range(k):
            f0, f1 = TAU_ * i / k, TAU_ * (i + 1) / k
            o.append(raw([(x, 0, 3.35), (x + math.cos(f0) * 1.62, math.sin(f0) * 1.5, 2.38), (x + math.cos(f1) * 1.62, math.sin(f1) * 1.5, 2.38), (x, 0, 3.27), (x + math.cos(f0) * 1.62, math.sin(f0) * 1.5, 2.30), (x + math.cos(f1) * 1.62, math.sin(f1) * 1.5, 2.30)],
                         [(0, 1, 2), (5, 4, 3), (1, 4, 5, 2)], RED if i % 2 else WHITE, "Canvas"))
        o += [sphere(0.13, (x, 0, 3.42), GOLD, segs=10, rings=7)]
        o += [quad((x - 0.88, v * 0.86, 1.1), (x + 0.88, v * 0.86, 1.1), (x + 0.88, v * 0.86, 2.36), (x - 0.88, v * 0.86, 2.36), W()) for v in (1,)]
        o.append(words("TICKETS", (x, 0.915, 0.62), 0.36, YEL, face=(0, 1)))
        o.append(words("1 SPINE EACH", (x, 0.915, 0.28), 0.17, WHITE, face=(0, 1)))
        a.part("Kiosk%d" % (s + 1), o, col=[(x, 0, 0.55, 2.0, 1.8, 1.1), (x, 0, 2.9, 2.6, 2.4, 0.8)], made="wood")
        a.spot("seller", x, -0.35, 0.0, face=(0, 1))
        a.light(x, 0, 2.3, "#FFE2B0", 1.6, 5.0, True)
        a.spot("visitor", x * 0.8, 1.9 + (0.2 if s > 0 else 0), 0.0, face=(0.2 * s, -1))
        a.spot("visitor", x * 0.8 - s * 0.5, 3.0, 0.0, face=(0.2 * s, -1))
    a.save()


def vp_fountain():
    a = Arch("vp_fountain")
    # a basin of rocks round a lake of lava
    o = [ring(4.7, 5.5, 0.0, 0.5, ROCK2, n=40), ring(4.62, 5.6, 0.5, 0.6, STONE, n=40), cyl(4.75, 0.1, (0, 0, 0.29), LAVA, verts=40)]
    rng = rnd_(8)
    for i in range(22):
        f = rng.uniform(0, TAU_)
        r = rng.uniform(1.9, 4.4)
        s = rng.uniform(0.12, 0.42)
        q = sphere(s, (math.cos(f) * r, math.sin(f) * r, 0.33), ROCK, scale=(1.3, 0.9, 0.35), segs=8, rings=5, rot=(0, 0, rng.uniform(0, 3)))
        o.append(q)
    a.part("Basin", o, col=tier(4.7, 5.5, 0.0, 0.6, 14) + [(0, 0, 0.15, 6.6, 6.6, 0.3)], made="stone", fixed=True)
    o = [crag(2.1, 0.62, 3.3, ROCK, 77, 20, 8, 0.15, at=(0, 0, 0.2)), cyl(0.56, 0.1, (0, 0, 3.46), LAVA2, verts=14)]
    for i, f in enumerate((0.2, 1.5, 2.7, 3.9, 5.2)):
        o.append(stream(runs(2.1, 0.62, 3.3, f, 21 + i, 0.03), 0.15 + 0.05 * (i % 2), LAVA, at=(0, 0, 0.2)))
    a.part("Cone", o, col=[(0, 0, 1.0, 3.0, 3.0, 2.0), (0, 0, 2.6, 1.6, 1.6, 1.6)], made="stone")
    a.part("Note", [tube([(4.2, 4.6, 0), (4.2, 4.6, 1.3)], 0.035, STEEL, n=6), *turned([box((1.5, 0.05, 0.62), (0, 0, 0), YEL, bevel=0.01), words("COINS WILL MELT", (0, 0.03, 0.13), 0.17, BLACK), words("SO WILL ARMS", (0, 0.03, -0.13), 0.17, BLACK), words("COINS WILL MELT", (0, -0.03, 0.13), 0.17, BLACK, face=(0, -1)),
             words("SO WILL ARMS", (0, -0.03, -0.13), 0.17, BLACK, face=(0, -1))], -42, (4.2, 4.6, 1.45))], col=[(4.2, 4.6, 0.9, 0.9, 0.9, 1.8)], made="metal")
    a.light(0, 0, 4.2, "#FF7A2A", 4.0, 15.0, True)
    a.light(2.9, 2.9, 1.1, "#FF7A2A", 1.6, 8.0, True)
    a.spot("spout", 0, 0, 3.5)
    for i, f in enumerate((20, 48, 95, 160, 205, 250, 290, 335)):
        p = arcp(5.15, f, 0.6)
        a.spot("rim", p.x, p.y, 0.6, face=(p.x, p.y))
    a.save()


def _lamp(name, col, day, lit):
    a = Arch(name)
    glow = L(col, 2.6, day)
    o = [cyl(0.24, 0.16, (0, 0, 0.08), BLACK, verts=14, bevel=0.02), lathe_shell([(0.0, 0.16), (0.14, 0.16), (0.075, 0.5), (0.06, 3.0), (0.0, 3.0)], BLACK, steps=10), torus(0.09, 0.025, (0, 0, 1.0), GOLD)]
    # a lava lamp for a lantern
    o += [lathe([(0.0, 2.98), (0.23, 2.98), (0.12, 3.22), (0.21, 3.36), (0.0, 3.36)], GOLD, "Foot", (0, 0, 0), 16), lathe([(0.19, 3.36), (0.25, 3.56), (0.22, 3.86), (0.13, 4.22), (0.0, 4.22)], glow, "Glow", (0, 0, 0), 16), lathe([(0.0, 4.22), (0.14, 4.22), (0.09, 4.44), (0.0, 4.46)], GOLD, "Cap", (0, 0, 0), 14)]
    blob = G("#FFE08A", 2.4)
    for x, y, z, r in ((0.13, 0.10, 3.58, 0.13), (-0.10, 0.12, 3.86, 0.10), (0.02, -0.15, 3.72, 0.11), (-0.14, -0.08, 3.5, 0.10), (0.06, 0.06, 4.06, 0.08)):
        o.append(sphere(r, (x, y, z), blob, scale=(1, 1, 1.25), segs=9, rings=7))
    a.part("Lamp", o, col=[(0, 0, 1.6, 0.18, 0.18, 3.2), (0, 0, 3.7, 0.4, 0.4, 1.4)], made="metal", spec=["topple", 2.5, 90, [1, 1, 3]])
    if lit:
        a.light(0, 0, 3.9, col, 2.2, 11.0, True)
    a.save()


def vp_lamp1():
    _lamp("vp_lamp1", "#FF7A2E", "#E8602E", True)


def vp_lamp2():
    _lamp("vp_lamp2", "#35C6B8", "#2FA79C", False)


def vp_lamp3():
    _lamp("vp_lamp3", "#FF5C8E", "#D8476F", False)


def vp_bunting():
    """Little flags from one side of the street to the other (12.6 m), sagging; its middle's at the origin."""
    a = Arch("vp_bunting")
    o, pts = [], []
    n = 21
    sag = lambda x: 5.0 - 0.9 * (1 - (x / 6.3) ** 2)
    pts = [(-6.3 + 12.6 * i / n, 0, sag(-6.3 + 12.6 * i / n)) for i in range(n + 1)]
    o.append(tube(pts, 0.014, BLACK, n=4))
    cols = (RED, YEL, TEAL, WHITE, BLUE)
    for i in range(n):
        x = (pts[i][0] + pts[i + 1][0]) / 2
        z = sag(x) - 0.01
        o.append(prism([(x - 0.2, z), (x + 0.2, z), (x, z - 0.46)], "y", -0.006, 0.006, cols[i % 5]))
    for s in (-1, 1):
        a.part("Pole%d" % (s + 1), [tube([(s * 6.3, 0, 0), (s * 6.3, 0, 5.1)], 0.045, WHITE, n=8), sphere(0.09, (s * 6.3, 0, 5.15), GOLD, segs=8, rings=6)], col=[(s * 6.3, 0, 2.5, 0.12, 0.12, 5.0)], made="metal", spec=["topple", 2.5, 60, [1, 1, 3]])
    a.part("Flags", o, ghost=True, on=["Pole0", "Pole2"], made="metal")
    a.save()


def vp_map():
    a = Arch("vp_map")
    W_, H_ = 4.4, 2.7
    o = [box((W_ + 0.3, 0.12, H_ + 0.3), (0, 0, 1.0 + H_ / 2), RED, bevel=0.03), box((W_, 0.14, H_), (0, 0, 1.0 + H_ / 2), GREEN)]
    for x in (-W_ / 2 + 0.25, W_ / 2 - 0.25):
        o.append(tube([(x, 0, 0), (x, 0, 1.0)], 0.06, BLACK, n=8))
    x0, z0, x1, z1 = 604, 640, 880, 800
    k = min((W_ - 0.1) / (x1 - x0), (H_ - 0.35) / (z1 - z0))
    mx, mz = (x0 + x1) / 2, (z0 + z1) / 2
    cz = 1.0 + H_ / 2 - 0.08
    # (north is up; whoever reads it has the west on their left)
    at = lambda x, z: (-(x - mx) * k, cz - (z - mz) * k)
    shapes = []
    p = plan.smooth_line([q for q in plan.RING if q[1] < 845][-3:] + plan.RING[:7], 6.0)
    p = p[p[:, 1] < 800]
    for i in range(len(p) - 1):
        t = p[i + 1] - p[i]
        n = np.array([-t[1], t[0]]) / max(np.linalg.norm(t), 1e-6) * 4.0
        if np.linalg.norm(t) < 14:
            shapes.append(([p[i] - n, p[i + 1] - n, p[i + 1] + n, p[i] + n], 4))
    shapes += [(q, 1) for q in ways()] + [(plan.rect(r), 4) for r in plan.LOT] + [(plan.disc(740, 716, 5.2), 6)]
    for nm, (x, z, f) in plan.PLACES.items():
        if nm in plan.SIZE and nm not in ("fountain", "map", "gate"):
            w, h = plan.SIZE[nm]
            if f in (90, 270):
                w, h = h, w
            shapes.append((plan.disc(x, z, 7.0, 20) if nm in ("carousel", "tower", "swings") else plan.rect((x - max(w, 2.5), z - max(h, 2.5), x + max(w, 2.5), z + max(h, 2.5))), 7 if nm in ("wheel", "tower", "dodgem", "stage") else 8))
    v, tris, _ = joined(shapes)
    for kind, m in {1: F("#E8D8B0", 0.6), 4: F("#8A8C92", 0.6), 6: F("#F0641E", 0.6), 7: RED, 8: BLUE}.items():
        its = [t for t in tris if t[3] == kind]
        if its:
            q = raw([(at(p_[0], p_[1])[0], 0.078, at(p_[0], p_[1])[1]) for p_ in v], [t[:3] for t in its], m, "Drawn", out=False)
            if q.data.polygons[0].normal.y < 0:
                q.data.flip_normals()
            o.append(q)
    w = coaster.way()["p"][::5]
    o.append(tube([(at(q[0], q[2])[0], 0.082, max(at(q[0], q[2])[1], 1.12)) for q in w], 0.012, YEL, n=4, closed=True, up=Vector((0, 1, 0))))
    gx, gz = at(plan.PLACES["map"][0], plan.PLACES["map"][1])
    o += [cyl(0.055, 0.03, (gx, 0.085, gz), RED, rot=(R90, 0, 0), verts=14), words("YOU ARE HERE", (gx, 0.1, gz + 0.11), 0.09, WHITE), words("(SORRY)", (gx, 0.1, gz - 0.12), 0.075, WHITE)]
    o.append(words("LAVALAND · ALL WAYS LEAD TO THE GIFT SHOP. THERE IS NO GIFT SHOP.", (0, 0.078, 1.0 + H_ - 0.11), 0.115, WHITE))
    o += [prism([(-W_ / 2 - 0.4, 3.85), (W_ / 2 + 0.4, 3.85), (W_ / 2 + 0.4, 3.93), (0, 4.35), (-W_ / 2 - 0.4, 3.93)], "y", -0.45, 0.45, PLANK)]
    a.part("Map", o, col=[(0, 0, 2.2, W_ + 0.3, 0.2, 3.6)], made="wood")
    a.light(0, 0.7, 3.6, "#FFE8C0", 1.2, 5.0, True)
    a.save()


def vp_photo():
    """Somebody else's bodies to put your head on."""
    a = Arch("vp_photo")
    SKIN = F("#E8B890", 0.6)
    board = [box((3.4, 0.06, 2.3), (0, 0, 1.2), SKY), box((3.4, 0.07, 0.62), (0, 0, 0.36), LIME)]
    base = join(board, "Board")
    holes = [(-0.85, 1.66), (0.85, 1.66)]
    for x, z in holes:
        c = cyl(0.17, 0.4, (x, 0, z), CUT, rot=(R90, 0, 0), verts=20)
        boolean(base, c)
        kill(c)
    repaint(base, CUT, CARD)
    for q in base.data.polygons:
        q.use_smooth = False
    o = [base]
    for x, z in holes:
        s = -1 if x < 0 else 1
        o += [prism([(x - 0.27, 0.95), (x + 0.27, 0.95), (x + 0.30, 1.43), (x + 0.1, 1.49), (x - 0.1, 1.49), (x - 0.30, 1.43)], "y", 0.035, 0.055, TEAL), prism([(x - 0.25, 0.42), (x - 0.02, 0.42), (x, 0.95), (x + 0.02, 0.42), (x + 0.25, 0.42), (x + 0.27, 0.96), (x - 0.27, 0.96)], "y", 0.035, 0.05, BLUE),
              prism([(x - s * 0.24, 1.40), (x - s * 0.62, 1.12), (x - s * 0.62, 1.02), (x - s * 0.22, 1.22)], "y", 0.055, 0.07, SKIN), ring_flat(x, z, 0.17, 0.215, BLACK), prism([(x - 0.24, z + 0.16), (x + 0.24, z + 0.16), (x + 0.2, z + 0.33), (x - 0.2, z + 0.33)], "y", 0.035, 0.06, RED), bx(x - 0.3, x + 0.3, 0.035, 0.065, z + 0.13, z + 0.17, RED)]
        o += [bx(x - 0.24, x - 0.04, 0.035, 0.065, 0.36, 0.43, BLACK), bx(x + 0.04, x + 0.24, 0.035, 0.065, 0.36, 0.43, BLACK)]
    # the piano between them
    o += [bx(-0.42, 0.42, 0.05, 0.08, 0.72, 1.3, BLACK), bx(-0.38, 0.38, 0.08, 0.1, 0.95, 1.03, WHITE)] + [bx(-0.33 + i * 0.09, -0.30 + i * 0.09, 0.1, 0.105, 0.985, 1.03, BLACK) for i in range(8)]
    o += [words("MY BACK! MY BACK!", (0, 0.04, 2.18), 0.26, WHITE), words("PHOTO 5 · THERAPY 500", (0, 0.045, 0.2), 0.15, WHITE)]
    o += [beam((x, -0.05, 1.7), (x, -0.95, 0.03), 0.07, PLANK) for x in (-1.3, 1.3)] + [bx(x - 0.04, x + 0.04, -1.0, 0.0, 0.0, 0.06, PLANK) for x in (-1.3, 1.3)]
    a.part("Board", o, col=[(0, 0, 1.2, 3.4, 0.12, 2.3)], made="wood")
    for x, z in holes:
        a.spot("head", x, -0.28, 0.0, face=(0, 1))
    a.spot("snapper", 0.2, 3.0, 0.0, face=(0, -1))
    a.save()


def ring_flat(x, z, r0, r1, m, n=20):
    vs, fs = [], []
    for i in range(n):
        f = TAU_ * i / n
        vs += [(x + math.cos(f) * r0, 0.036, z + math.sin(f) * r0), (x + math.cos(f) * r1, 0.036, z + math.sin(f) * r1)]
    for i in range(n):
        q, w = i * 2, ((i + 1) % n) * 2
        fs.append((q, q + 1, w + 1, w))
    o = raw(vs, fs, m, "Ring", out=False)
    if o.data.polygons[0].normal.y < 0:
        o.data.flip_normals()
    return o


def vp_stage():
    a = Arch("vp_stage")
    H = 1.0
    o = [bx(-6, 6, -4.0, 3.2, H - 0.14, H, PLANK), bx(-5.9, 5.9, -3.9, 3.1, 0, H - 0.14, BLACK), bx(-6.05, 6.05, 3.14, 3.24, H - 0.3, H + 0.02, RED)]
    st, sc = steps(4.2, 5.8, 3.2, H, 1, PLANK, 3, 0.34)
    o += st
    o += bulbs([(-5.9 + 11.8 * i / 26, 3.27, H - 0.14) for i in range(27)], 0.06, 2)
    a.part("Floor", o, col=[(0, -0.4, H / 2, 12, 7.2, H)], made="wood", fixed=True, walk=[slope(4.2, 5.8, 3.2, H, 1, 4 * 0.34, PLANK)])
    # the wall behind: a sun going down over a couch
    o = [bx(-5.8, 5.8, -3.95, -3.75, H, 5.6, F("#7A1E1A", 0.6))]
    for i in range(18):
        f0, f1 = math.pi * i / 18, math.pi * (i + 0.5) / 18
        r = 8.0
        c = Vector((0, -3.735, 1.9))
        cl = lambda f: Vector((max(-5.75, min(5.75, math.cos(f) * r)), 0, max(0.0, min(3.65, math.sin(f) * r))))
        p, q = cl(f0), cl(f1)
        o.append(raw([tuple(c), tuple(c + q), tuple(c + p)], [(0, 1, 2)], YEL if i % 2 else RED, "Ray", out=False))
        if o[-1].data.polygons[0].normal.y < 0:
            o[-1].data.flip_normals()
    o += [cyl(1.15, 0.06, (0, -3.71, 1.95), L("#FFC23A", 1.6, "#FFC94E"), rot=(R90, 0, 0), verts=30)]
    o += [bx(-4.75, 4.75, -3.73, -3.68, 3.72, 5.28, YEL), bx(-4.66, 4.66, -3.7, -3.66, 3.81, 5.19, F("#2A1210", 0.6))]
    o.append(letters("THE HEAVY LIFTERS", (0, -3.65, 4.7), 0.95, WHITE, extrude=0.03))
    o.append(words("LIVE (BARELY)", (0, -3.645, 4.04), 0.46, YEL))
    a.part("Back", o, col=[(0, -3.85, 3.3, 11.6, 0.2, 4.6)], made="wood")
    posts = []
    for x in (-5.7, 5.7):
        for y in (-3.6, 2.9):
            nm = "P%d%d" % (x > 0, y > 0)
            posts.append(nm)
            a.part(nm, [tube([(x + sx * 0.14, y + sy * 0.14, H), (x + sx * 0.14, y + sy * 0.14, 6.3)], 0.03, STEEL, n=6) for sx in (-1, 1) for sy in (-1, 1)] + [tube([(x - 0.14 * (1 if i % 2 else -1), y + 0.14, H + 0.3 + i * 0.5), (x + 0.14 * (1 if i % 2 else -1), y + 0.14, H + 0.8 + i * 0.5)], 0.018, STEEL, n=4) for i in range(9)],
                   col=[(x, y, (H + 6.3) / 2, 0.34, 0.34, 6.3 - H)], made="metal")
    o = [curved([(-4.4, 6.25), (-3.0, 6.7), (-0.4, 7.05), (2.2, 6.85), (3.7, 6.4)], -6.4, 6.4, RED, 0.1), bx(-6.4, 6.4, 3.62, 3.76, 5.95, 6.5, YEL)]
    o += bulbs([(-6.2 + 12.4 * i / 30, 3.8, 6.22) for i in range(31)], 0.07, 4)
    cols = ("#FF5A4A", "#5AC8FF", "#FFD24A", "#7AE08A", "#FF5AA0")
    for i, c in enumerate(cols):
        x = -4.4 + i * 2.2
        o += [cyl(0.16, 0.34, (x, 2.9, 6.0), BLACK, rot=(math.radians(-38), 0, 0), verts=12), place(cyl(0.13, 0.03, (0, 0, 0), L(c, 4.0, c), verts=12), Matrix.Translation((x, 2.79, 5.86)) @ Matrix.Rotation(math.radians(-38), 4, "X"))]
    a.part("Roof", o, col=[(0, -0.3, 6.65, 12.8, 8.0, 0.5)], made="metal", on=posts)
    a.light(-2.4, 1.6, 5.4, "#FF7A6A", 2.6, 10, True)
    a.light(2.4, 1.6, 5.4, "#6AC0FF", 2.6, 10, True)
    for nm, x, y in (("drums", 0, -2.3), ("guitar", -2.6, 0.6), ("piano", 3.6, -0.9), ("singer", 0.4, 1.6), ("amp", -4.6, -1.6), ("amp", 1.9, -2.8), ("bass", -4.0, -0.4)):
        a.spot(nm, x, y, H)
    for i in range(14):
        a.spot("fan", -5.0 + (i % 7) * 1.65 + (0.6 if i > 6 else 0), 6.0 + (i // 7) * 1.5, 0.0, face=(0, -1))
    a.save()


def vp_wc():
    a = Arch("vp_wc")
    HOLE = 2.1
    cols, o = [], []
    for args in (("x", -2.5, 0.16, -4, 4, 0, 2.9, PLASTER, (), BLUE), ("y", -3.92, 0.16, -2.5, 2.5, 0, 2.9, PLASTER, (), BLUE), ("y", 3.92, 0.16, -2.5, 2.5, 0, 2.9, PLASTER, (), BLUE), ("y", 0, 0.14, -2.42, 2.42, 0, 2.9, PLASTER, (), None),
                 ("x", 2.42, 0.16, -4, 4, 0, 2.9, PLASTER, [(-2.7, -1.6, 0, HOLE), (1.6, 2.7, 0, HOLE)], None)):
        ob, cb = wall(*args[:9], inner=args[9])
        o += ob
        cols += cb
    o += [bx(-3.84, 3.84, -2.42, 2.42, 0.0, 0.03, T("tiles", 1.2, "#D8E6E8", grime=0.5))]
    a.part("Walls", o, col=cols, made="stone")
    o = [curved([(-3.1, 2.75), (-1.4, 3.35), (0.4, 3.5), (2.0, 3.3), (3.3, 2.85)], -4.5, 4.5, RED, 0.12)]
    a.part("Roof", o, col=[(0, 0, 3.1, 9, 6.4, 0.5)], made="wood", on="Walls")
    # the throne
    w = F("#F6F8FA", 0.15)
    o = [lathe([(0.0, 3.4), (0.62, 3.4), (0.42, 3.9), (0.5, 4.2), (0.95, 4.75), (1.0, 4.9), (0.72, 4.9), (0.5, 4.5), (0.0, 4.4)], w, "Bowl", (0, 0.5, 0), 26), torus(0.86, 0.13, (0, 0.5, 4.95), GOLD), box((1.7, 0.6, 1.5), (0, -0.85, 5.1), w, bevel=0.12, segments=3), box((1.8, 0.7, 0.14), (0, -0.85, 5.92), w, bevel=0.05, segments=2), tube([(0.6, -0.5, 5.6), (0.85, -0.45, 5.6)], 0.05, GOLD, n=8)]
    for i in range(5):
        f = math.radians(-60 + i * 30)
        o.append(prism([(math.sin(f) * 0.6 - 0.16, 5.99), (math.sin(f) * 0.6 + 0.16, 5.99), (math.sin(f) * 0.75, 6.5)], "y", -0.95, -0.85, GOLD))
    a.part("Throne", o, col=[(0, 0, 4.6, 1.9, 2.4, 2.4)], made="stone", on="Roof")
    a.part("Signs", [box((4.6, 0.12, 0.72), (0, 3.36, 3.14), BLUE, bevel=0.03), box((4.46, 0.13, 0.58), (0, 3.362, 3.14), F("#F4F8FC", 0.4), bevel=0.02), words("THE THRONE ROOM", (0, 3.435, 3.14), 0.46, BLUE), box((0.1, 0.5, 0.1), (-1.9, 3.1, 3.02), STEEL), box((0.1, 0.5, 0.1), (1.9, 3.1, 3.02), STEEL), words("KINGS", (-2.15, 2.52, 2.24), 0.2, BLUE), words("QUEENS", (2.15, 2.52, 2.24), 0.2, BLUE)], on="Walls", ghost=True, made="wood")
    for s in (-1, 1):
        for i in range(2):
            a.spot("toilet", s * (1.0 + i * 1.3), -2.0, 0.03, face=(0, 1))
        a.spot("sink", s * 3.62, 0.9, 0.03, face=(-s, 0))
        a.light(s * 2.0, 0, 2.6, "#EAF4FF", 1.0, 5.0, False)
    a.save()


ALL = {f.__name__: f for f in (vp_ground, vp_fence, vp_gate, vp_fountain, vp_lamp1, vp_lamp2, vp_lamp3, vp_bunting, vp_map, vp_photo, vp_stage, vp_wc)}

if __name__ == "__main__":
    main(ALL)
