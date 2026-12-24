"""Pivot International, piece by piece: tower, terminal roof, jet bridges, hangars, masts... (see arch_kit.py)

    cd pivot-game/tools; ONLY=ap_tower blender -b --python make_airport.py
    cd ../godot; ONLY=ap_tower godot --headless --script ../tools/arch_bake.gd
"""
import math
import os
import sys

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from arch_kit import *  # noqa: E402,F401,F403

RENDER = T("plaster", 3.0, "#F2EFE6")
CONC = T("concrete", 3.0, "#D9D6CE")
CONC2 = T("concrete", 2.5, "#A9A7A2")
STEEL = F("#8E969E", 0.45, 0.6)
DARK = F("#2B2F36", 0.5, 0.4)
WHITE = F("#F1EFE8", 0.5)
TEAL = F("#1F8A8A", 0.45, 0.1)
RED = F("#D8433A", 0.45, 0.1)
YELLOW = F("#FFC21F", 0.5)
GREY = F("#6B7178", 0.6)
SHEET = T("metal", 2.0, "#C9D2D8")
WOOD = T("wood", 1.6, "#D8B48A")
CHECK = T("checker", 2.0, "#E8E4DA", grime=0.1)
CARPET = T("fabric", 1.6, "#7E92A6", grime=0.1)
RUB = F("#1C1D21", 0.9)
SCREEN = G("#58F0A0", 1.1)
SCREEN2 = G("#7CC8FF", 0.9)
LAMP = L("#FFF1D0", 2.2, "#E9E6DC")
BUTTONS = [G("#FF5A4A", 1.2), G("#FFD23F", 1.2), G("#58F0A0", 1.2), F("#F1EFE8", 0.4), F("#6B7178", 0.4)]


def console(a, r, z, wide, m=DARK, k=0):
    """A controller's desk with screens and buttons, its back to the window at angle `a`."""
    out = []
    spin_ = rad(a - 90.0)

    def put(o):
        o.data.transform(Matrix.Rotation(spin_, 4, "Z") @ Matrix.Translation((0, r, z)))
        out.append(o)

    def b(x0, x1, y0, y1, z0, z1, mm, tilt=0.0, bev=0.0):
        o = box((x1 - x0, y1 - y0, z1 - z0), (0, 0, 0), mm, bevel=bev, segments=1)
        for md in list(o.modifiers):
            pass
        o.data.transform(Matrix.Translation(((x0 + x1) / 2, (y0 + y1) / 2, (z0 + z1) / 2)) @ Matrix.Rotation(tilt, 4, "X"))
        o.location = (0, 0, 0)
        put(o)
    w = wide / 2
    b(-w, w, -0.60, 0.0, 0.70, 0.76, WHITE, bev=0.012)
    b(-w, w, -0.06, 0.0, 0.0, 0.70, m)
    b(-w, -w + 0.05, -0.55, 0.0, 0.0, 0.70, m)
    b(w - 0.05, w, -0.55, 0.0, 0.0, 0.70, m)
    n = max(1, int(wide / 0.78))
    for i in range(n):
        x = -w + wide * (i + 0.5) / n
        kind = (i + k) % 3
        b(x - 0.30, x + 0.30, -0.20, -0.13, 0.84, 1.20, m, tilt=rad(-12), bev=0.012)
        b(x - 0.265, x + 0.265, -0.212, -0.205, 0.87, 1.17, SCREEN if kind == 0 else SCREEN2 if kind == 1 else F("#0D1A16", 0.2), tilt=rad(-12))
        b(x - 0.04, x + 0.04, -0.17, -0.09, 0.76, 0.86, STEEL)
        if kind == 2:
            for q in range(5):
                b(x - 0.24 + q * 0.1, x - 0.17 + q * 0.1, -0.226, -0.218, 0.90 + (q % 3) * 0.07, 0.92 + (q % 3) * 0.07, SCREEN, tilt=rad(-12))
        b(x - 0.27, x + 0.27, -0.50, -0.28, 0.775, 0.795, GREY, tilt=rad(6), bev=0.006)
        for q in range(10):
            bx0 = x - 0.235 + (q % 5) * 0.1
            by0 = -0.46 + (q // 5) * 0.085
            b(bx0, bx0 + 0.055, by0, by0 + 0.045, 0.792, 0.815, BUTTONS[(q * 3 + i + k) % 5])
    return out


def ap_tower():
    a = Arch("ap_tower")
    H = 16.0                       # the cab's floor
    R, RI = 2.5, 2.2               # the shaft
    A0 = 35.0                      # where the stair starts, and where it arrives
    # --- the shaft, in three lengths
    for k, (z0, z1) in enumerate(((0.0, 5.4), (5.4, 10.8), (10.8, H - 0.3))):
        n = 24
        o = []
        v, f = [], []
        door = k == 0
        for i in range(n):
            am = 15.0 * i
            gap = door and i == 0
            zb = 2.25 if gap else z0
            p0, p1 = am - 7.5, am + 7.5
            q = [arcp(RI, p0), arcp(R, p0), arcp(R, p1), arcp(RI, p1)]
            base = len(v)
            for z in (zb, z1):
                v += [(p.x, p.y, z) for p in q]
            f += [(base + 1, base + 2, base + 6, base + 5), (base + 3, base, base + 4, base + 7)]
            f += [(base, base + 3, base + 2, base + 1), (base + 4, base + 5, base + 6, base + 7)]
            if door and i in (1, n - 1):
                f.append((base, base + 1, base + 5, base + 4) if i == 1 else (base + 2, base + 3, base + 7, base + 6))
        o.append(raw(v, f, CONC, "Shaft", out=False))
        # ribs and a band
        for i in range(8):
            am = 45.0 * i + 22.5
            p = arcp(R + 0.04, am)
            o.append(box((0.16, 0.34, z1 - z0), (p.x, p.y, (z0 + z1) / 2), RENDER, bevel=0.0, rot=(0, 0, rad(am))))
        o.append(ring(R - 0.02, R + 0.10, z1 - 0.22, z1, TEAL if k < 2 else RENDER, n=32))
        # slits with the light on behind them
        for i in range(4):
            am = 90.0 * i + 45.0 + 22.5 * k
            zc = z0 + (z1 - z0) * (0.35 + 0.1 * i) + (1.0 if k == 0 else 0.0)
            p = arcp(R + 0.02, am)
            o.append(box((0.08, 0.46, 1.15), (p.x, p.y, zc), DARK, bevel=0.0, rot=(0, 0, rad(am))))
            o.append(box((0.10, 0.34, 1.02), (p.x, p.y, zc), L("#FFE2A0", 1.4, "#2A3A48"), bevel=0.0, rot=(0, 0, rad(am))))
            p = arcp(RI - 0.01, am)
            o.append(box((0.04, 0.34, 1.02), (p.x, p.y, zc), L("#40506A", 0.4, "#CFE6F2"), bevel=0.0, rot=(0, 0, rad(am))))
        col = tier(RI, R, z0, z1, 12) if not door else tier(RI, R, 0.0, 2.25, 12, gaps=(0,)) + tier(RI, R, 2.25, z1, 12) + \
            [(2.35, s * 0.60, 1.12, 0.3, 0.22, 2.25) for s in (-1, 1)]
        a.part("Shaft%d" % (k + 1), o, col=col, made="stone", on=["Shaft%d" % k] if k else None,
               spec=["burst", 9.0 if k == 0 else 6.0, 5200, [2, 2, 2]])
    # --- the stair: 80 steps round a pole, in lengths like the shaft
    n = 80
    for k in range(3):
        o = []
        i0, i1 = [0, 27, 54][k], [27, 54, n][k]
        for i in range(i0, i1):
            am = A0 + 22.5 * i
            z = H * (i + 1) / n
            q = [arcp(0.12, am - 13), arcp(RI - 0.02, am - 1.0), arcp(RI - 0.02, am + 23.5), arcp(0.12, am + 36)]
            o.append(prism([(p.x, p.y) for p in q], "z", z - 0.05, z, STEEL if i % 2 else GREY, "Step"))
            e0, e1 = arcp(0.2, am), arcp(RI - 0.04, am)
            o.append(beam((e0.x, e0.y, z + 0.004), (e1.x, e1.y, z + 0.004), 0.03, YELLOW))
            if i % 2 == 0:
                p = arcp(RI - 0.10, am + 11)
                o.append(cyl(0.014, 0.95, (p.x, p.y, z + 0.475), DARK, verts=6))
        o.append(tube([arcp(RI - 0.10, A0 + 22.5 * (i0 + (i1 - i0) * j / 60.0) + 11, H * (i0 + (i1 - i0) * j / 60.0 + 1) / n + 0.95) for j in range(61)], 0.024, YELLOW, n=6))
        o.append(cyl(0.13, H * (i1 - i0) / n, (0, 0, H * (i0 + i1) / 2 / n), DARK, verts=12))
        w = helix(0.12, RI, A0 - (14 if k == 0 else 0) + 22.5 * i0, A0 + 22.5 * i1, max(H * i0 / n, 0.0), H * i1 / n, CUT, n=8)
        a.part("Stair%d" % (k + 1), o, col=[(0, 0, H * (i0 + i1) / 2 / n, 0.24, 0.24, H * (i1 - i0) / n)], walk=[w], made="metal", on=["Shaft%d" % (k + 1)],
               spec=["burst", 6.0, 700, [2, 3, 2]])
    # --- the neck
    o = [lathe_shell([(R, 13.4), (R + 0.35, 13.9), (4.7, 15.55), (4.75, 15.85), (4.1, 15.85), (R - 0.05, 14.2)], RENDER, steps=8 * 4, smooth=50),
         ring(4.72, 4.84, 15.60, 15.80, RED, n=32)]
    for i in range(8):
        p = arcp(3.2, 45.0 * i, 14.35)
        q = arcp(4.35, 45.0 * i, 15.38)
        o.append(beam(p + Vector((0, 0, -0.06)), q + Vector((0, 0, -0.06)), 0.16, CONC2))
    # the floor: a ring, and the piece of the middle where the stair arrives
    fl = ring(RI, 4.55, H - 0.2, H, CARPET, a0=0, a1=360, n=48)
    v = [arcp(0.0, 0, 0)] + [arcp(RI + 0.02, A0 + 110.0 * i / 10) for i in range(11)]
    fl2 = prism([(p.x, p.y) for p in v], "z", H - 0.2, H, CARPET)
    o += [fl, fl2, ring(RI - 0.03, RI + 0.03, H - 0.22, H + 0.02, STEEL, n=48)]
    a.part("Neck", o, walk=[copy(fl), copy(fl2), lathe_shell([(R, 13.4), (4.75, 15.85), (R, 15.7)], CUT, steps=24)], made="stone", on=["Shaft3"], spec=["burst", 6.0, 3600, [2, 1, 2]])
    # --- the cab: a parapet, desks, panes that lean out, one side with a door in it
    RC, RT = 4.6, 5.15             # corner radius at the desks and under the roof
    ZP, ZG = H + 0.86, H + 3.0
    DOOR = 4                       # which side has it (of eight, their middles at 22.5 + 45 i)
    cs = [45.0 * i for i in range(9)]
    o, col = [], []
    for i in range(8):
        am = cs[i] + 22.5
        ap = RC * math.cos(rad(22.5))
        half = RC * math.sin(rad(22.5))
        t = (-math.sin(rad(am)), math.cos(rad(am)))
        if i == DOOR:
            for s in (-1, 1):
                w0 = 0.55
                c = arcp(ap - 0.05, am) + Vector((t[0], t[1], 0)) * s * (half + w0) / 2
                o.append(box((0.12, half - w0, 0.86), (c.x, c.y, H + 0.43), RENDER, bevel=0.0, rot=(0, 0, rad(am))))
                col.append((c.x, c.y, H + 0.43, 0.14, half - w0, 0.86, (0, 0, rad(am))))
            continue
        c = arcp(ap - 0.05, am)
        o.append(box((0.12, half * 2, 0.86), (c.x, c.y, H + 0.43), RENDER, bevel=0.0, rot=(0, 0, rad(am))))
        o.append(box((0.03, half * 2 - 0.1, 0.22), (c.x + 0.07 * math.cos(rad(am)), c.y + 0.07 * math.sin(rad(am)), H + 0.55), TEAL, bevel=0.0, rot=(0, 0, rad(am))))
        col.append((c.x, c.y, H + 0.43, 0.14, half * 2, 0.86, (0, 0, rad(am))))
        d = arcp(ap - 0.36, am)
        col.append((d.x, d.y, H + 0.38, 0.6, half * 1.72, 0.76, (0, 0, rad(am))))
        o += console(am, ap - 0.11, H, half * 1.72, k=i)
    a.part("Parapet", o, col=col, made="metal", on=["Neck"], spec=["burst", 5.0, 900, [2, 1, 2]])
    o, col = [], []
    for i in range(8):
        p0, p1 = arcp(RC, cs[i], H), arcp(RT, cs[i], ZG)
        o.append(sweep([arcp(RC, cs[i], H + 0.0), arcp(RC, cs[i], ZP), p1], 0.13, 0.13, DARK, bev=0.15))
        for z, r in ((ZP, RC), (ZG - 0.05, RT)):
            o.append(beam(arcp(r, cs[i], z), arcp(r, cs[i + 1], z), 0.09, DARK) if not (i == DOOR and z == ZP) else None)
        m = (p0 + p1) / 2
        col.append((m.x, m.y, (H + ZG) / 2, 0.16, 0.16, ZG - H))
    a.part("Posts", [q for q in o if q], col=col, made="metal", on=["Neck"], spec=["burst", 5.0, 500, [2, 1, 2]])
    for i in range(8):
        lo = H + 0.02 if i == DOOR else ZP + 0.04
        rl = RC
        q = [arcp(rl, cs[i] + 1.0, lo), arcp(rl, cs[i + 1] - 1.0, lo), arcp(RT, cs[i + 1] - 1.0, ZG - 0.08), arcp(RT, cs[i] + 1.0, ZG - 0.08)]
        am = cs[i] + 22.5
        if i == DOOR:
            # a frame, a door that stands open, the glass beside and over it
            ap = RC * math.cos(rad(22.5))
            t = Vector((-math.sin(rad(am)), math.cos(rad(am)), 0))
            c = arcp(ap - 0.03, am, H)
            half = RC * math.sin(rad(22.5))
            o = [beam(c + t * s * 0.55, c + t * s * 0.55 + Vector((0, 0, 2.15)), 0.08, DARK) for s in (-1, 1)]
            o.append(beam(c - t * 0.55 + Vector((0, 0, 2.15)), c + t * 0.55 + Vector((0, 0, 2.15)), 0.08, DARK))
            out_ = arcp(1.0, am)
            h = c - t * 0.52 + out_ * 0.03
            leaf = [h, h + out_ * 0.98, h + out_ * 0.98 + Vector((0, 0, 2.08)), h + Vector((0, 0, 2.08))]
            o += [beam(leaf[j], leaf[(j + 1) % 4], 0.07, RED) for j in range(4)] + [quad(*leaf, W()), beam(leaf[0] + Vector((0, 0, 1.0)), leaf[1] + Vector((0, 0, 1.0)), 0.06, STEEL)]
            for s in (-1, 1):
                o.append(quad(c + t * s * 0.6 + Vector((0, 0, 0.88)), c + t * s * (half - 0.1) + Vector((0, 0, 0.88)), arcp(RT, am + s * 21.0, ZG - 0.08), arcp(RT, am + s * 7.0, ZG - 0.08), W()))
            a.part("CabDoor", o, col=[((leaf[0].x + leaf[1].x) / 2, (leaf[0].y + leaf[1].y) / 2, H + 1.04, 0.98, 0.07, 2.08, (0, 0, rad(am)))], made="glass", on=["Parapet", "Posts"])
            continue
        c = sum(q, Vector()) / 4
        lean = math.atan2(RT - RC, ZG - ZP) * math.cos(rad(22.5))
        a.part("Pane%d" % i, [quad(*q, W())], col=[(c.x, c.y, c.z, 0.05, 3.4, 2.1, (0, 0, rad(am)))], made="glass", on=["Parapet", "Posts"], at=c, spec=["burst", 2.0, 60, [2, 2, 2]])
    # --- the catwalk
    o = [ring(4.45, 6.05, H - 0.12, H - 0.02, STEEL, n=8, a0=0)]
    o[0].data.transform(Matrix.Identity(4))
    for i in range(8):
        for s in (0.0, 0.5):
            p, q = arcp(4.5, 45.0 * (i + s), H - 0.2), arcp(5.95 if s == 0 else 5.5, 45.0 * (i + s), H - 0.16)
            o.append(beam(p, q, 0.1, DARK))
        o.append(beam(arcp(4.75, 45.0 * i, 15.2), arcp(5.9, 45.0 * i, H - 0.18), 0.07, DARK))
    # (slats)
    for i in range(8):
        for j in range(1, 9):
            r = 4.55 + 0.165 * j
            o.append(beam(arcp(r, 45.0 * i, H - 0.015), arcp(r, 45.0 * i + 45.0, H - 0.015), 0.022, GREY))
    rail = [arcp(5.97, 45.0 * i, H) for i in range(8)]
    o += bars(rail, 0.022, 1.08, YELLOW, r=0.028, rails=(1.0, 0.55, 0.12), step=1.15, closed=True)
    col = []
    for i in range(8):
        am = 45.0 * i + 22.5
        c = arcp(5.97 * math.cos(rad(22.5)), am)
        col.append((c.x, c.y, H + 0.54, 0.08, 4.57, 1.08, (0, 0, rad(am))))
        o.append(box((0.18, 0.18, 0.10), tuple(arcp(5.97, 45.0 * i, H + 1.14)), LAMP, bevel=0.02, segments=1))
    a.part("Catwalk", o, col=col, walk=[ring(4.3, 6.05, H - 0.12, H - 0.01, CUT, n=8)], made="metal", on=["Neck"], spec=["burst", 4.0, 700, [2, 1, 2]])
    # --- the railing round the stairwell
    pts = [arcp(RI, A0 + 110.0 + (250.0 - 0.0) * i / 24, H) for i in range(25)]
    o = bars([arcp(0.2, A0 + 110.0, H)] + pts, 0.02, 1.0, YELLOW, r=0.024, rails=(1.0, 0.5), step=0.9)
    col = []
    for i in range(10):
        am = A0 + 110.0 + 250.0 * (i + 0.5) / 10
        c = arcp(RI, am)
        col.append((c.x, c.y, H + 0.5, 0.05, 2 * RI * math.sin(rad(12.5)), 1.0, (0, 0, rad(am))))
    c = arcp(RI / 2, A0 + 110.0)
    col.append((c.x, c.y, H + 0.5, RI, 0.05, 1.0, (0, 0, rad(A0 + 110.0))))
    a.part("Railing", o, col=col, made="metal", on=["Neck"], spec=["burst", 4.0, 120, [2, 1, 2]])
    # --- the roof with everything on it
    def octo(r, z0, z1, m):
        return prism([tuple(arcp(r, 45.0 * i).xy) for i in range(8)], "z", z0, z1, m)
    o = [octo(5.75, ZG, ZG + 0.16, WHITE), octo(5.85, ZG + 0.16, ZG + 0.46, RED), octo(5.5, ZG + 0.46, ZG + 0.54, CONC2), octo(2.2, ZG + 0.5, ZG + 1.1, RENDER)]
    for i in range(8):
        p = arcp(3.4, 45.0 * i + 22.5, ZG - 0.03)
        o.append(box((0.9, 0.9, 0.06), tuple(p), G("#FFF4DC", 0.9), bevel=0.0, rot=(0, 0, rad(45.0 * i + 22.5))))
    o.append(cyl(0.05, 3.6, (0.9, 1.0, ZG + 2.7), DARK, verts=8))
    o.append(cyl(0.03, 2.6, (-1.2, 0.8, ZG + 2.3), WHITE, verts=6))
    o.append(cyl(0.03, 2.0, (-1.4, -0.7, ZG + 2.0), WHITE, verts=6))
    for z in (0.5, 1.0, 1.5):
        o.append(cyl(0.012, 1.0 - z * 0.3, (0.9, 1.0, ZG + 3.0 + z), DARK, rot=(R90, 0, 0.6), verts=6))
    o.append(sphere(0.14, (0.9, 1.0, ZG + 4.55), B("#FF3020", 5.0, "blink"), segs=12, rings=8))
    o.append(cyl(0.34, 0.7, (-0.2, -1.2, ZG + 1.45), DARK, verts=16))
    o.append(sphere(0.36, (-0.2, -1.2, ZG + 1.85), B("#66FF9A", 4.0, "flash", 0.0), segs=16, rings=10))
    # a dish
    o.append(spin([(0.0, 0.0), (0.35, 0.05), (0.6, 0.18), (0.75, 0.34), (0.72, 0.36), (0.55, 0.2), (0.3, 0.08), (0.0, 0.03)], WHITE, axis="y", at=(3.3, 2.2, ZG + 1.3), steps=20))
    o.append(beam((3.3, 2.2, ZG + 1.3), (3.3, 2.0, ZG + 0.5), 0.08, DARK))
    o.append(box((1.3, 0.9, 0.7), (-3.2, 1.6, ZG + 0.88), STEEL, bevel=0.03, segments=1))
    o.append(cyl(0.3, 0.05, (-3.2, 1.6, ZG + 1.25), DARK, verts=16))
    a.part("Roof", o, col=[(0, 0, ZG + 0.27, 11.0, 5.0, 0.54), (0, 0, ZG + 0.27, 5.0, 11.0, 0.54), (0, 0, ZG + 0.27, 8.2, 8.2, 0.54)], made="metal", on=["Posts"], spec=["burst", 5.0, 2600, [3, 1, 3]])
    # the radar that turns
    o = [sweep([(-1.9, 0, 0.62), (-1.0, 0.06, 0.62), (0, 0.1, 0.62), (1.0, 0.06, 0.62), (1.9, 0, 0.62)], 0.10, 0.62, RED, bev=0.1),
         sweep([(-1.75, 0.09, 0.62), (0, 0.18, 0.62), (1.75, 0.09, 0.62)], 0.04, 0.42, WHITE, bev=0.1), cyl(0.10, 0.62, (0, 0, 0.31), DARK, verts=10),
         box((0.12, 0.7, 0.1), (0, -0.3, 0.55), DARK, bevel=0.0), box((0.2, 0.14, 0.2), (0, -0.66, 0.6), STEEL, bevel=0.0)]
    a.part("Radar", turned(o, 0, (0, 0, ZG + 1.1)), at=(0, 0, ZG + 1.1), turns=[0, 0, 1, 0.35], made="metal", on=["Roof"], spec=["fall", 2.0, 60])
    # --- the house at its foot
    X0, X1, Y0, Y1, HB = 1.7, 8.2, -3.5, 3.5, 3.3
    out_, in_ = T("brick", 2.0, "#F0DCC8"), T("plaster", 3.0, "#E9EEF0", grime=0.1)
    fr = WHITE
    for nm, args, holes in (
            ("HouseE", ("x", Y0 + 0.12, 0.24, X0, X1, 0.0, HB), [(3.3, 4.5, 0.0, 2.2), (5.6, 7.4, 0.95, 2.35)]),
            ("HouseW", ("x", Y1 - 0.12, 0.24, X0, X1, 0.0, HB), [(3.3, 4.5, 0.0, 2.2), (5.6, 7.4, 0.95, 2.35)]),
            ("HouseN", ("y", X1 - 0.12, 0.24, Y0 + 0.24, Y1 - 0.24, 0.0, HB), [(-2.4, -0.4, 0.95, 2.35), (0.4, 2.4, 0.95, 2.35)])):
        inner = (None, in_) if nm == "HouseE" else (in_, None)
        ob, cl = wall(*args, out_, holes=holes, inner=inner)
        for h in holes:
            if h[2] > 0.0:
                ob += frame(args[0], args[1], h[0], h[1], h[2], h[3], fr, bars_u=1, deep=0.2)
                cl.append(((h[0] + h[1]) / 2, args[1], (h[2] + h[3]) / 2, h[1] - h[0], 0.05, h[3] - h[2]) if args[0] == "x" else (args[1], (h[0] + h[1]) / 2, (h[2] + h[3]) / 2, 0.05, h[1] - h[0], h[3] - h[2]))
            else:
                ob += frame(args[0], args[1], h[0], h[1], -0.05, h[3], TEAL, glass=False, deep=0.28, w=0.08)
        a.part(nm, ob, col=cl, made="stone")
    ob, cl = wall("y", X0 + 0.08, 0.2, Y0 + 0.24, Y1 - 0.24, 0.0, HB, out_, holes=[(-1.95, 1.95, 0.0, HB)], inner=(None, in_))
    a.part("HouseS", ob, col=cl, made="stone")
    fl = bx(X0, X1, Y0, Y1, -0.06, 0.03, CHECK)
    fl2 = ring(0.05, RI + 0.35, -0.06, 0.026, CONC2, n=32)
    mat_ = bx(3.4, 4.4, Y0 + 0.5, Y0 + 1.2, 0.03, 0.045, F("#7A3B32", 0.95))
    a.part("HouseFloor", [fl, fl2, mat_], fixed=True)
    o = [bx(X0 - 0.3, X1 + 0.35, Y0 - 0.35, Y1 + 0.35, HB, HB + 0.22, CONC2), bx(X0 - 0.32, X1 + 0.4, Y0 - 0.4, Y0 - 0.3, HB - 0.1, HB + 0.42, TEAL),
         bx(X0 - 0.32, X1 + 0.4, Y1 + 0.3, Y1 + 0.4, HB - 0.1, HB + 0.42, TEAL), bx(X1 + 0.3, X1 + 0.4, Y0 - 0.3, Y1 + 0.3, HB - 0.1, HB + 0.42, TEAL),
         bx(X0 + 0.2, X1 - 0.3, Y0 + 0.3, Y1 - 0.3, HB - 0.02, HB, WHITE)]
    o.append(box((1.4, 0.9, 0.8), (6.6, 1.6, HB + 0.62), STEEL, bevel=0.03, segments=1))
    o.append(cyl(0.32, 0.06, (6.6, 1.6, HB + 1.05), DARK, verts=16))
    for x in (4.6, 6.8):
        o.append(box((1.3, 0.3, 0.05), (x, 0.0, HB - 0.05), G("#FFF4DC", 1.0), bevel=0.0))
    for s in (-1, 1):
        o.append(box((2.4, 0.9, 0.09), (3.9, s * 3.95, 2.62), TEAL, bevel=0.01, segments=1))
        o.append(box((0.5, 0.14, 0.05), (3.9, s * 3.75, 2.55), LAMP, bevel=0.0))
    # (the slab has a hole where the shaft goes through: what's in there would show inside the shaft)
    hole = cyl(R + 0.01, 3.0, (0, 0, HB), CUT, verts=48)
    slabs = []
    for q in o[:1] + o[4:5]:
        boolean(q, hole)
        repaint(q, CUT, CONC2)
    kill(hole)
    a.part("HouseRoof", o, col=[((X0 + X1) / 2 + 1.2, 0, HB + 0.11, X1 - X0 - 1.0, Y1 - Y0 + 0.7, 0.22), (2.3, 2.95, HB + 0.11, 1.6, 1.5, 0.22), (2.3, -2.95, HB + 0.11, 1.6, 1.5, 0.22)], made="stone",
           on=["HouseE", "HouseW", "HouseN"], spec=["burst", 5.0, 3000, [3, 1, 2]])
    # a counter, a board with the planes on it, hooks with jackets
    o = [bx(6.2, 7.0, -1.2, 1.6, 0.03, 1.02, WOOD), bx(6.1, 7.1, -1.3, 1.7, 1.02, 1.08, WHITE, bevel=0.01), bx(6.35, 6.65, 0.2, 0.7, 1.08, 1.46, DARK, bevel=0.01), bx(6.34, 6.36, 0.24, 0.66, 1.14, 1.42, SCREEN2),
         bx(7.90, 7.96, -0.38, 0.38, 1.3, 2.6, DARK)]
    a.part("Counter", o, col=[(6.6, 0.2, 0.55, 0.9, 2.9, 1.06)], made="wood")
    o = [letters("CONTROL TOWER", (3.9, Y0 - 0.41, HB + 0.17), 0.36, WHITE, face=(0, -1), extrude=0.012), letters("CONTROL TOWER", (3.9, Y1 + 0.41, HB + 0.17), 0.36, WHITE, face=(0, 1), extrude=0.012)]
    for i, ch in enumerate("PIVOT"):
        o.append(letters(ch, (0, R + 0.30, 12.4 - i * 1.55), 1.5, RED, face=(0, 1), extrude=0.05))
        o.append(letters(ch, (0, -R - 0.30, 12.4 - i * 1.55), 1.5, RED, face=(0, -1), extrude=0.05))
    for s in (-1, 1):
        o.append(bx(-0.75, 0.75, s * (R + 0.02) - 0.12, s * (R + 0.02) + 0.12, 5.3, 13.2, WHITE, bevel=0.03))
        for z in (6.0, 9.2, 12.4):
            pass
    a.part("Letters", o, on=["Shaft2"], ghost=True, spec=["burst", 4.0, 200, [1, 4, 1]])
    a.light(0, 0, H + 2.7, "#FFE9C8", 0.7, 6.0, night=True)
    a.light(5.0, 0, 2.8, "#FFF1DC", 0.8, 6.5, night=False)
    a.light(0, 0.6, 8.0, "#FFE9C8", 0.5, 9.0, night=True)
    a.light(3.9, -4.2, 2.4, "#FFE2B0", 0.9, 6.0, night=True)
    a.light(3.9, 4.2, 2.4, "#FFE2B0", 0.9, 6.0, night=True)
    for am in (112.5, 67.5, 247.5):
        p = arcp(3.05, am)
        a.spot("controller", p.x, p.y, H, face=(math.cos(rad(am)), math.sin(rad(am))))
    p = arcp(5.3, 100.0)
    a.spot("watcher", p.x, p.y, H, face=(math.cos(rad(100)), math.sin(rad(100))))
    a.spot("clerk", 7.4, 0.2, 0.03, face=(-1, 0))
    a.spot("bench", 5.0, -3.0, 0.03, face=(0, 1))
    a.spot("plant", 7.6, -2.9, 0.03)
    a.spot("vending", 7.55, 2.6, 0.03, face=(-1, 0))
    a.save()


# ------------------------------------------------------------------ the terminal

TL = 48.0                 # half its length (x: + is north when it stands), half its depth
TD = 11.0
ROOF = pchip([(-16.5, 7.35), (-11.0, 6.55), (-4.0, 6.75), (4.0, 7.95), (10.0, 8.95), (13.5, 9.35)])
THICK = pchip([(-16.5, 0.12), (-11.0, 0.42), (0.0, 0.62), (9.0, 0.5), (13.5, 0.12)])
ALUM = F("#C4CAD0", 0.35, 0.65)
PALE = T("plaster", 3.0, "#EEF0EE", grime=0.12)
MARBLE = T("marble", 3.6, "#F2EFE8", grime=0.12)
CEIL = T("wood", 2.4, "#F0D2A4", grime=0.0)
ROOFM = F("#E9ECEE", 0.4, 0.15)
SIGNY = F("#FFC21F", 0.5)
INKB = F("#1B1D22", 0.6)


def under(y):
    return ROOF(y) - THICK(y)


def seats_row(x, y, n, face=1, m=None, z=0.04):
    """A beam with n seats on it, backs to -face."""
    m = m or F("#23272E", 0.55)
    o = [bx(x - n * 0.29, x + n * 0.29, y - 0.05, y + 0.05, z + 0.34, z + 0.42, ALUM)]
    for i in range(n):
        cx = x + (i - (n - 1) / 2) * 0.58
        o.append(box((0.50, 0.46, 0.06), (cx, y + face * 0.05, z + 0.46), m, bevel=0.02, segments=1, rot=(rad(3 * face), 0, 0)))
        o.append(box((0.50, 0.06, 0.46), (cx, y - face * 0.22, z + 0.73), m, bevel=0.02, segments=1, rot=(rad(12 * face), 0, 0)))
    for i in range(n + 1):
        cx = x + (i - n / 2) * 0.58
        o.append(bx(cx - 0.02, cx + 0.02, y - 0.16, y + 0.24, z + 0.62, z + 0.66, ALUM))
        o.append(bx(cx - 0.015, cx + 0.015, y - 0.03, y + 0.03, z + 0.42, z + 0.62, ALUM))
    for sx in (-1, 1):
        cx = x + sx * (n * 0.29 - 0.35)
        o.append(bx(cx - 0.03, cx + 0.03, y - 0.03, y + 0.03, z, z + 0.36, ALUM))
        o.append(bx(cx - 0.03, cx + 0.03, y - 0.28, y + 0.28, z, z + 0.03, ALUM))
    return o, [(x, y, z + 0.32, n * 0.58, 0.55, 0.64)]


def hanging(s, x, y, z, w=3.2, h=0.62, face=(0, -1), m=None, ink=None, size=None, top=None):
    """A sign on two rods, written on from both sides (or `s`: one text for each)."""
    m, ink = m or SIGNY, ink or INKB
    a, b = s if isinstance(s, tuple) else (s, s)
    f = Vector((face[0], face[1], 0))
    t = Vector((-f.y, f.x, 0))
    c = Vector((x, y, z))
    along = abs(t.x) > 0.5
    o = [box((w if along else 0.12, 0.12 if along else w, h), (x, y, z), m, bevel=0.015, segments=1)]
    for sg, txt in ((1, a), (-1, b)):
        p = c + f * 0.066 * sg
        o.append(words(txt, tuple(p), size or h * 0.55, ink, face=(f.x * sg, f.y * sg)))
    up = top if top is not None else under(y)
    for sg in (-1, 1):
        p = c + t * sg * w * 0.38
        o.append(cyl(0.018, up - z - h / 2, (p.x, p.y, (up + z + h / 2) / 2), DARK, verts=5))
    return o


def ap_terminal():
    a = Arch("ap_terminal")
    # --- floor
    fl = bx(-TL, TL, -TD, TD, -0.06, 0.04, MARBLE)
    pave = bx(-TL - 1.0, TL + 1.0, -17.0, -TD, -0.06, 0.03, T("paving", 2.4, "#E6E2DA"))
    lounge = bx(-28.0, TL - 0.2, 1.2, TD - 0.6, 0.04, 0.047, CARPET)
    band = [bx(-TL + 0.2, TL - 0.2, y - 0.06, y + 0.06, 0.04, 0.044, F("#3A4148", 0.3)) for y in (-9.4, -2.2)]
    a.part("Floor", [fl, pave, lounge] + band, fixed=True, col=[(0, 0, -0.01, 2 * TL, 2 * TD, 0.1), (0, -14.0, -0.015, 2 * TL + 2, 6.0, 0.09)])
    # --- frames: a pair of columns each, the outer ones fork; a curved beam on top
    n = 8
    step = 2 * TL / n
    ys = [-16.0, -13.5, -11.0, -8.0, -5.0, -2.0, 1.0, 4.0, 7.0, 10.0, 13.0]
    for i in range(n + 1):
        x = -TL + step * i
        x = max(-TL + 0.35, min(TL - 0.35, x))
        o, col = [], []
        for y, r in ((-9.6, 0.17), (9.4, 0.17)):
            h = under(y) - 0.42
            o.append(spin([(0.0, 0.04), (r * 2.0, 0.04), (r * 2.0, 0.10), (r * 1.2, 0.34), (r, 0.6), (r, h * 0.62), (r * 0.8, h * 0.64), (0.0, h * 0.64)], WHITE, axis="z", at=(x, y, 0), steps=16))
            top = Vector((x, y, h * 0.6))
            for dx, dy in ((-1.9, 0.0), (1.9, 0.0), (0.0, -1.9), (0.0, 1.9)):
                q = Vector((x + dx, y + dy, under(y + dy) - (0.36 if dx == 0 else 0.1)))
                if abs(q.x) > TL:
                    continue
                o.append(tube([top, top + (q - top) * 0.5 + Vector((dx, dy, 0)) * -0.06, q], 0.075, WHITE, n=8))
            col.append((x, y, h / 2, r * 2.4, r * 2.4, h))
        o.append(sweep([(x, y, under(y) - 0.2) for y in ys], 0.18, 0.36, WHITE, bev=0.12))
        a.part("Frame%d" % i, o, col=col, made="metal", spec=["burst", 7.0, 1400, [1, 3, 3]])
    # --- the roof in bays
    prof = [(y, ROOF(y)) for y in [-16.5, -15.0, -13.0, -11.0, -9.0, -6.5, -4.0, -1.5, 1.0, 3.5, 6.0, 8.5, 11.0, 13.5]]
    th = [THICK(p[0]) for p in prof]
    for i in range(n):
        x0, x1 = -TL + step * i - (0.6 if i == 0 else 0.0), -TL + step * (i + 1) + (0.6 if i == n - 1 else 0.0)
        o = [underside(curved(prof, x0, x1, ROOFM, th, "Roof"), CEIL)]
        k = 6
        for j in range(k + 1):
            x = x0 + (x1 - x0) * j / k
            o.append(sweep([(x, y, z + 0.03) for y, z in prof], 0.05, 0.08, ROOFM, bev=0.0))
        # a skylight along the middle, lamps under it
        for y0, y1 in ((-6.4, -4.6),):
            za, zb = ROOF(y0), ROOF(y1)
            o.append(raw([(x0 + 1.2, y0, za + 0.24), (x1 - 1.2, y0, za + 0.24), (x1 - 1.2, y1, zb + 0.3), (x0 + 1.2, y1, zb + 0.3)], [(0, 1, 2, 3)], W("dark"), "Sky", out=False))
            for (p, q) in (((x0 + 1.2, y0), (x1 - 1.2, y0)), ((x0 + 1.2, y1), (x1 - 1.2, y1)), ((x0 + 1.2, y0), (x0 + 1.2, y1)), ((x1 - 1.2, y0), (x1 - 1.2, y1))):
                o.append(beam((p[0], p[1], ROOF(p[1]) + 0.14), (q[0], q[1], ROOF(q[1]) + 0.14), 0.26, WHITE))
            o.append(raw([(x0 + 1.4, y0 + 0.1, under(y0) - 0.012), (x0 + 1.4, y1 - 0.1, under(y1) - 0.012), (x1 - 1.4, y1 - 0.1, under(y1) - 0.012), (x1 - 1.4, y0 + 0.1, under(y0) - 0.012)],
                         [(0, 1, 2, 3)], L("#5A6B8C", 0.25, "#DDEFFA"), "SkyIn", out=False))
        for y in (-13.6, -8.6, -1.0, 3.0, 7.0):
            for j in range(3):
                x = x0 + (x1 - x0) * (j + 0.5) / 3
                o.append(cyl(0.2, 0.03, (x, y, under(y) - 0.02), L("#FFF1D6", 1.8, "#F4F1E8"), verts=14))
        for y, z in ((prof[0][0], prof[0][1]), (prof[-1][0], prof[-1][1])):
            o.append(bx(x0, x1, y - 0.05, y + 0.05, z - 0.26, z + 0.06, TEAL))
        c = [((x0 + x1) / 2, (p[0] + q[0]) / 2, (p[1] + q[1]) / 2 - 0.25, x1 - x0, q[0] - p[0] + 0.02, 0.45) for p, q in zip(prof[0:-1:2], prof[2::2])]
        a.part("Roof%d" % i, o, col=c, made="metal", on=["Frame%d" % i, "Frame%d" % (i + 1)], spec=["burst", 5.0, 3800, [3, 1, 4]])
    # --- the glass: four metres at a time; on the town's side with doors in it
    bays = 24
    w = 2 * TL / bays
    doors = {3, 4, 9, 10, 15, 16, 21}
    gates = {3: "3", 11: "2", 12: "2", 21: "1"}
    for side, yy, face in (("L", -TD, -1), ("A", TD, 1)):
        for i in range(bays):
            x0, x1 = -TL + w * i, -TL + w * (i + 1)
            h = under(yy) - 0.02
            o, col = [], []
            hole = side == "L" and i in doors
            gate = side == "A" and i in (3, 12, 21)
            zs = [0.04, 2.6, h - 1.4, h] if side == "L" else [0.04, 2.6, 5.0, h]
            o += [bx(x0, x0 + 0.06, yy - 0.08, yy + 0.08, 0.04, h, ALUM), bx(x1 - 0.06, x1, yy - 0.08, yy + 0.08, 0.04, h, ALUM)]
            for z in zs[1:]:
                o.append(bx(x0, x1, yy - 0.07, yy + 0.07, z - 0.04, z + 0.04, ALUM))
            for r, (z0, z1) in enumerate(zip(zs, zs[1:])):
                if r == 0 and (hole or gate):
                    continue
                o.append(quad((x0 + 0.06, yy, z0 + 0.04), (x1 - 0.06, yy, z0 + 0.04), (x1 - 0.06, yy, z1 - 0.04), (x0 + 0.06, yy, z1 - 0.04), W()))
                if r > 0:
                    o.append(bx((x0 + x1) / 2 - 0.025, (x0 + x1) / 2 + 0.025, yy - 0.05, yy + 0.05, z0 + 0.04, z1 - 0.04, ALUM))
            if not (hole or gate):
                o.append(bx(x0, x1, yy - 0.08, yy + 0.08, 0.04, 0.14, ALUM))
                col.append(((x0 + x1) / 2, yy, h / 2, w, 0.14, h))
            else:
                col.append(((x0 + x1) / 2, yy, (2.6 + h) / 2, w, 0.14, h - 2.6))
                # sliding leaves, open
                for sx in (-1, 1):
                    cx = (x0 + x1) / 2 + sx * (w / 2 - 0.5)
                    o += frame("x", yy + 0.1, cx - 0.48, cx + 0.48, 0.06, 2.56, TEAL if side == "L" else ALUM, w=0.05, deep=0.05)
                    col.append((cx, yy, 1.3, 0.96, 0.14, 2.6))
                if hole:
                    o.append(box((0.5, 0.12, 0.12), ((x0 + x1) / 2, yy - 0.13, 2.68), INKB, bevel=0.02, segments=1))
            a.part("%s%d" % (side, i), o, col=col, made="glass", spec=["burst", 2.5, 260, [3, 3, 1]])
    # --- the ends
    for sx, nm in ((-1, "South"), (1, "North")):
        x = sx * (TL - 0.12)
        k = 5
        for j in range(k):
            y0, y1 = -TD + 2 * TD * j / k, -TD + 2 * TD * (j + 1) / k
            pts = [(y0, 0.04), (y1, 0.04), (y1, under(y1) - 0.02), ((y0 + y1) / 2, under((y0 + y1) / 2) - 0.02), (y0, under(y0) - 0.02)]
            o = [prism(pts, "x", x - 0.12, x + 0.12, T("tiles", 1.6, "#2FA0A0") if j % 2 == 0 else T("plaster", 3.0, "#EDE9DF"))]
            o.append(prism(pts, "x", *sorted((x - sx * 0.12, x - sx * 0.15)), PALE))
            h = under((y0 + y1) / 2)
            a.part("%s%d" % (nm, j), o, col=[(x, (y0 + y1) / 2, h / 2, 0.26, y1 - y0, h)], made="stone")
    # --- the name, standing on the edge of the canopy; and over the apron
    o = [letters("PIVOT INTERNATIONAL", (0, -16.2, 8.55), 1.75, L("#FF5A44", 1.6, "#D8433A"), face=(0, -1), extrude=0.09, res=2)]
    for i in range(24):
        x = -13.0 + 26.0 * i / 23
        o.append(beam((x, -16.1, 7.4), (x, -16.1, 8.2), 0.05, DARK))
    o.append(bx(-13.4, 13.4, -16.2, -16.1, 7.98, 8.05, DARK))
    a.part("Name", o, on=["Roof2", "Roof3", "Roof4", "Roof5"], ghost=True, made="metal", spec=["burst", 4.0, 300, [4, 1, 1]])
    o = [letters("PIVOT INTERNATIONAL", (0, 13.62, 9.95), 1.1, L("#FFF1D0", 1.5, "#2B2F36"), face=(0, 1), extrude=0.06, res=2)]
    for i in range(12):
        x = -8.0 + 16.0 * i / 11
        o.append(beam((x, 13.4, 9.3), (x, 13.5, 9.6), 0.05, DARK))
    a.part("Name2", o, on=["Roof3", "Roof4"], ghost=True, made="metal", spec=["burst", 4.0, 200, [4, 1, 1]])
    # over each door, over each gate
    for i, txt in ((3.5, "ARRIVALS"), (9.5, "DEPARTURES"), (15.5, "DEPARTURES"), (21, "STAFF & MOVERS")):
        x = -TL + w * (i + 0.5)
        o = [bx(x - 2.6, x + 2.6, -TD - 0.9, -TD - 0.75, 2.75, 3.45, TEAL, bevel=0.02), words(txt, (x, -TD - 0.905, 3.1), 0.46, WHITE, face=(0, -1), res=2), bx(x - 2.7, x + 2.7, -TD - 0.85, -TD, 2.66, 2.74, ALUM)]
        a.part("Over" + str(int(i)), o, on=["L%d" % int(i)], ghost=True, made="metal")
    for i, g in ((3, "3"), (12, "2"), (21, "1")):
        x = -TL + w * (i + 0.5)
        o = [box((1.5, 0.16, 1.5), (x - 2.9, TD + 0.35, 4.3), SIGNY, bevel=0.03, segments=1), letters(g, (x - 2.9, TD + 0.44, 4.3), 1.25, INKB, face=(0, 1), extrude=0.005), beam((x - 2.9, TD, 4.3), (x - 2.9, TD + 0.3, 4.3), 0.1, DARK)]
        a.part("Gate" + g, o, on=["A%d" % (i - 1)], ghost=True, made="metal")
    for i in range(4):
        x = -36.0 + 24.0 * i
        a.light(x, -6.0, 5.4, "#FFEBCB", 1.3, 15.0, night=True)
        a.light(x, 5.0, 6.0, "#FFEBCB", 1.3, 15.0, night=True)
    a.save()


def checkin(x, y, n, name, colour, z=0.04):
    """A row of check-in counters, their backs to +y."""
    o, col = [], []
    pitch = 2.3
    logo = F(colour, 0.5)
    w = n * pitch
    for i in range(n):
        cx = x - w / 2 + pitch * (i + 0.5)
        # the desk and the scales beside it
        o.append(bx(cx - 1.02, cx + 0.12, y - 0.65, y - 0.05, z, z + 0.98, WHITE, bevel=0.02))
        o.append(bx(cx - 1.06, cx + 0.16, y - 0.72, y - 0.0, z + 0.98, z + 1.05, F("#3A4148", 0.35), bevel=0.012))
        o.append(bx(cx - 0.95, cx + 0.05, y - 0.665, y - 0.65, z + 0.22, z + 0.80, logo))
        o.append(bx(cx + 0.24, cx + 1.0, y - 0.70, y + 1.3, z, z + 0.24, ALUM))
        o.append(bx(cx + 0.29, cx + 0.95, y - 0.66, y + 1.3, z + 0.24, z + 0.27, RUB))
        for k in range(8):
            o.append(bx(cx + 0.29, cx + 0.95, y - 0.6 + k * 0.22, y - 0.585 + k * 0.22, z + 0.27, z + 0.274, GREY))
        o.append(box((0.42, 0.05, 0.30), (cx - 0.5, y - 0.30, z + 1.32), INKB, bevel=0.01, segments=1, rot=(rad(-10), 0, 0)))
        o.append(box((0.38, 0.01, 0.26), (cx - 0.5, y - 0.27, z + 1.325), SCREEN2, bevel=0.0, rot=(rad(-10), 0, 0)))
        o.append(cyl(0.025, 0.2, (cx - 0.5, y - 0.32, z + 1.12), INKB, verts=6))
        # the screen over it
        o.append(bx(cx - 0.75, cx + 0.75, y - 0.06, y + 0.04, 2.55, 3.25, INKB, bevel=0.015))
        o.append(quad((cx - 0.68, y - 0.066, 2.60), (cx + 0.68, y - 0.066, 2.60), (cx + 0.68, y - 0.066, 3.20), (cx - 0.68, y - 0.066, 3.20), G(colour, 0.8)))
        o.append(words(name, (cx, y - 0.072, 3.0), 0.2, G("#FFFFFF", 1.0), face=(0, -1)))
        o.append(words("%d" % (i + 1), (cx, y - 0.072, 2.75), 0.24, G("#FFFFFF", 1.0), face=(0, -1)))
        col += [(cx - 0.45, y - 0.36, z + 0.52, 1.2, 0.7, 1.04), (cx + 0.62, y + 0.3, z + 0.13, 0.78, 2.0, 0.27)]
    # the belt that takes it all away, the wall behind
    o.append(bx(x - w / 2, x + w / 2 + 0.2, y + 1.3, y + 2.1, z, z + 0.24, ALUM))
    o.append(bx(x - w / 2, x + w / 2 + 0.2, y + 1.36, y + 2.04, z + 0.24, z + 0.28, RUB))
    col.append((x, y + 1.7, z + 0.14, w, 0.8, 0.28))
    for k in (-1, 1):
        o.append(bx(x + k * w / 2 - 0.05, x + k * w / 2 + 0.05, y - 0.08, y + 0.06, z, 3.3, ALUM))
    o.append(bx(x - w / 2, x + w / 2, y - 0.05, y + 0.03, 3.25, 3.33, ALUM))
    return o, col


def ap_checkin():
    """The town's side: desks, the board, belts, arrivals with the carousel, security."""
    a = Arch("ap_checkin")
    z = 0.04
    # the wall between the two halves: glass over a solid foot, gaps for security and for arrivals
    MID = 0.6
    for i, (x0, x1) in enumerate(((-47.8, -41.0), (-37.0, -30.1), (-29.9, -20.0), (-20.0, -9.0), (9.0, 20.0), (20.0, 32.0), (32.0, 44.6))):
        o = [bx(x0, x1, MID - 0.1, MID + 0.1, z, 3.3, PALE), bx(x0, x1, MID - 0.13, MID + 0.13, 3.3, 3.42, ALUM), bx(x0, x1, MID - 0.12, MID + 0.12, z, 0.2, F("#3A4148", 0.4))]
        n = max(1, int((x1 - x0) / 3.0))
        for j in range(n):
            u0, u1 = x0 + (x1 - x0) * j / n, x0 + (x1 - x0) * (j + 1) / n
            h = under(MID) - 0.02
            o += [bx(u0, u0 + 0.05, MID - 0.05, MID + 0.05, 3.42, h, ALUM), bx(u1 - 0.05, u1, MID - 0.05, MID + 0.05, 3.42, h, ALUM), quad((u0, MID, 3.42), (u1, MID, 3.42), (u1, MID, h), (u0, MID, h), W())]
        a.part("Mid%d" % i, o, col=[((x0 + x1) / 2, MID, 3.6, x1 - x0, 0.22, 7.2)], made="stone", spec=["burst", 5.5, 1500, [4, 3, 1]])
    # the wall that keeps arrivals apart
    for i, (y0, y1) in enumerate(((-10.8, -7.0), (-3.6, 0.5), (0.7, 5.0), (8.6, 10.8))):
        ym = (y0 + y1) / 2
        o = [bx(-30.1, -29.9, y0, y1, z, 3.3, T("bathtile", 1.4, "#A9D3D0", grime=0.1)), bx(-30.13, -29.87, y0, y1, 3.3, 3.42, ALUM), quad((-30, y0, 3.42), (-30, y1, 3.42), (-30, y1, under(y1)), (-30, y0, under(y0)), W())]
        a.part("Side%d" % i, o, col=[(-30, ym, 3.3, 0.22, y1 - y0, 6.6)], made="stone")
    # check-in: three airlines
    for i, (x, n, nm, col_) in enumerate(((-20.5, 5, "PIVOT AIR", "#D8433A"), (18.0, 5, "SOFA JET", "#1F8A8A"), (32.5, 4, "AIR FRAGILE", "#2F6FB5"))):
        o, col = checkin(x, -3.0, n, nm, col_)
        a.part("Checkin%d" % i, o, col=col, made="metal", spec=["burst", 4.0, 900, [4, 1, 2]])
    for i, (x, nm) in enumerate(((-24.0, "SELF CHECK-IN"), (12.0, "SELF CHECK-IN"))):
        o, col = [], []
        for k in range(3):
            cx = x + (k - 1) * 1.1
            y = -7.2
            o += [bx(cx - 0.28, cx + 0.28, y - 0.2, y + 0.2, z, z + 0.05, ALUM), bx(cx - 0.22, cx + 0.22, y - 0.12, y + 0.12, z + 0.05, z + 1.0, WHITE, bevel=0.03),
                  box((0.5, 0.12, 0.72), (cx, y - 0.04, z + 1.32), TEAL, bevel=0.03, segments=1, rot=(rad(-14), 0, 0)),
                  box((0.40, 0.01, 0.5), (cx, y - 0.10, z + 1.36), SCREEN2, bevel=0.0, rot=(rad(-14), 0, 0))]
            col.append((cx, y, z + 0.85, 0.5, 0.36, 1.7))
        a.part("Kiosk%d" % i, o, col=col, made="metal")
    # information
    x, y = -2.0, -6.4
    o = [lathe_shell([(1.05, z), (1.35, z), (1.45, z + 1.02), (1.55, z + 1.02), (1.55, z + 1.08), (0.95, z + 1.08), (0.95, z + 0.9), (1.05, z + 0.9)], WHITE, steps=28, at=(x, y, 0)),
         ring(1.40, 1.47, z + 0.35, z + 0.75, TEAL, n=28)]
    o[-1].data.transform(Matrix.Translation((x, y, 0)))
    o += [cyl(0.05, 2.0, (x, y, z + 2.0), ALUM, verts=8), cyl(0.62, 0.16, (x, y, z + 3.05), SIGNY, rot=(R90, 0, 0), verts=28)]
    o[-1].data.transform(Matrix.Translation((0, 0, 0)))
    for s in (-1, 1):
        o.append(words("i", (x, y + s * 0.085, z + 3.05), 0.95, INKB, face=(0, s), res=2))
    a.part("Info", o, col=[(x, y, z + 0.54, 3.0, 3.0, 1.08)], made="wood")
    # the board
    rows = [("10:05", "SOFA ISLAND", "1", "BOARDING"), ("10:20", "PALM ISLE", "2", "SMELLS OK"), ("10:45", "CLAMSHELL COVE", "3", "LOST"), ("11:10", "CRATE ISLAND", "1", "UPSIDE DOWN"),
            ("11:30", "THIRD FLOOR", "2", "NO LIFT"), ("11:55", "NOWHERE", "-", "ON TIME")]
    x, y, zb = -2.0, -3.4, 4.35
    o = [bx(x - 3.6, x + 3.6, y - 0.12, y + 0.12, zb - 1.35, zb + 1.35, INKB, bevel=0.03)]
    for s, sg in ((-1, 1), (1, -1)):
        yy = y + s * 0.128
        o.append(words("DEPARTURES", (x - sg * 0.0, yy, zb + 1.08), 0.34, G("#FFFFFF", 1.0), face=(0, s), res=1))
        for k, r in enumerate(rows):
            zz = zb + 0.62 - k * 0.34
            for txt, at, m in ((r[0], -3.2, G("#FFD23F", 1.1)), (r[1], -2.1, G("#FFFFFF", 0.9)), (r[2], 0.95, G("#FFD23F", 1.1)), (r[3], 1.5, G("#58F0A0" if k in (0, 5) else "#FF7A5A", 1.1))):
                o.append(words(txt, (x + at * sg * (1 if s < 0 else 1), yy, zz), 0.23, m, face=(0, s), res=1, align="LEFT"))
    for s in (-1, 1):
        o.append(cyl(0.04, under(y) - zb - 1.3, (x + s * 2.6, y, (under(y) + zb + 1.3) / 2), DARK, verts=6))
    a.part("Board", o, col=[(x, y, zb, 7.2, 0.26, 2.7)], made="metal", spec=["fall", 3.0, 260])
    # --- security: two lanes between x -9 and 9
    for i, x in enumerate((-4.5, 4.5)):
        o, col = [], []
        # the gate you walk through
        for s in (-1, 1):
            o.append(bx(x + 1.6 + s * 0.52 - 0.07, x + 1.6 + s * 0.52 + 0.07, 0.25, 0.95, z, 2.25, F("#D9DEE2", 0.4), bevel=0.02))
            col.append((x + 1.6 + s * 0.52, 0.6, 1.1, 0.14, 0.7, 2.2))
        o.append(bx(x + 1.01, x + 2.19, 0.25, 0.95, 2.25, 2.5, F("#D9DEE2", 0.4), bevel=0.02))
        o.append(bx(x + 1.35, x + 1.85, 0.24, 0.245, 2.31, 2.44, G("#58F0A0", 1.6)))
        col.append((x + 1.6, 0.6, 2.36, 1.18, 0.7, 0.26))
        # the belt with the machine on it
        o += [bx(x - 1.6, x - 0.5, -3.2, 4.4, z + 0.5, z + 0.72, ALUM), bx(x - 1.5, x - 0.6, -3.2, 4.4, z + 0.72, z + 0.76, RUB)]
        for y in (-3.0, -1.4, 2.4, 4.1):
            for s in (-1.5, -0.6):
                o.append(bx(x + s - 0.03, x + s + 0.03, y - 0.03, y + 0.03, z, z + 0.5, DARK))
        o.append(bx(x - 1.75, x - 0.35, -0.5, 1.7, z + 0.3, z + 1.65, F("#3D6E8C", 0.45), bevel=0.05))
        for yy, sg in ((-0.505, -1), (1.705, 1)):
            o.append(bx(x - 1.5, x - 0.6, yy - 0.004, yy + 0.004, z + 0.76, z + 1.3, INKB))
            for q in range(6):
                o.append(bx(x - 1.5 + q * 0.15, x - 1.37 + q * 0.15, yy + sg * 0.02 - 0.006, yy + sg * 0.02 + 0.006, z + 0.78, z + 1.3, RUB))
        o.append(words("BAG-O-SCOPE", (x - 0.345, 0.6, z + 1.48), 0.2, WHITE, face=(1, 0)))
        o += [box((0.5, 0.06, 0.36), (x - 0.9, 1.2, z + 1.95), INKB, bevel=0.01, segments=1), cyl(0.03, 0.2, (x - 0.9, 1.2, z + 1.72), INKB, verts=6), bx(x - 1.12, x - 0.68, 1.235, 1.24, z + 1.8, z + 2.1, G("#FF9A3C", 0.8))]
        for y in (-2.7, -2.0, 2.6, 3.4):
            o.append(bx(x - 1.32, x - 0.78, y - 0.2, y + 0.2, z + 0.76, z + 0.86, F("#8F979E", 0.6)))
            o.append(bx(x - 1.29, x - 0.81, y - 0.17, y + 0.17, z + 0.78, z + 0.865, F("#6F777E", 0.7)))
        o.append(box((0.2, 0.12, 0.1), (x - 1.05, -2.7, z + 0.9), F("#7A3B32", 0.8), bevel=0.02, segments=1))
        o.append(box((0.26, 0.1, 0.09), (x - 1.0, 2.6, z + 0.9), INKB, bevel=0.03, segments=1))
        col += [(x - 1.05, 0.6, z + 0.38, 1.1, 7.6, 0.76), (x - 1.05, 0.6, z + 0.98, 1.4, 2.2, 1.35)]
        a.part("Lane%d" % i, o, col=col, made="metal", spec=["burst", 4.0, 800, [2, 1, 4]])
    for i, (x0, x1) in enumerate(((-9.0, -6.3), (-2.0, 2.7), (7.0, 9.0))):
        o = [bx(x0, x1, 0.55, 0.65, z, 2.3, F("#9FB4C0", 0.3, 0.1)), bx(x0, x1, 0.52, 0.68, 2.3, 2.38, ALUM)]
        a.part("Screen%d" % i, o, col=[((x0 + x1) / 2, 0.6, 1.2, x1 - x0, 0.14, 2.4)], made="metal")
    o = [bx(-9.0, 9.0, 0.45, 0.75, 3.05, 3.75, TEAL, bevel=0.02)]
    for s in (-1, 1):
        o.append(words("ALL GATES  -  SHOES OFF, PIANOS OUT OF THEIR CASES", (0, 0.6 + s * 0.156, 3.4), 0.36, WHITE, face=(0, s)))
    for x in (-8.9, 8.9):
        o.append(bx(x - 0.08, x + 0.08, 0.5, 0.7, z, 3.05, ALUM))
    a.part("Gantry", o, col=[(0, 0.6, 3.4, 18.0, 0.3, 0.7), (-8.9, 0.6, 1.5, 0.18, 0.2, 3.0), (8.9, 0.6, 1.5, 0.18, 0.2, 3.0)], made="metal", spec=["burst", 4.0, 600, [4, 1, 1]])
    # --- arrivals: the carousel
    x, y = -39.0, -5.2
    pts = []
    for i in range(48):
        t = 2 * math.pi * i / 48
        cx = 3.4 if math.cos(t) > 0 else -3.4
        pts.append(Vector((x + cx + 1.75 * math.cos(t), y + 1.75 * math.sin(t), 0)))
    o = [sweep([p + Vector((0, 0, z + 0.36)) for p in pts], 1.0, 0.06, RUB, closed=True, bev=0.0), sweep([p + (p - Vector((x, y, 0))).normalized() * 0.46 + Vector((0, 0, z + 0.2)) for p in pts], 0.06, 0.4, ALUM, closed=True, bev=0.1)]
    for i in range(48):
        p, q = pts[i], pts[(i + 1) % 48]
        d = (q - p).normalized()
        nrm = Vector((d.y, -d.x, 0))
        o.append(beam(p - nrm * 0.44 + Vector((0, 0, z + 0.395)), p + nrm * 0.44 + Vector((0, 0, z + 0.395)), 0.018, GREY))
    o += [bx(x - 3.4, x + 3.4, y - 1.2, y + 1.2, z, z + 0.62, ALUM), bx(x - 3.3, x + 3.3, y - 1.1, y + 1.1, z + 0.62, z + 0.66, F("#5B626A", 0.5)), bx(x - 1.2, x + 1.2, y - 0.7, y + 0.7, z + 0.66, z + 1.5, F("#3D6E8C", 0.45), bevel=0.05),
          bx(x - 0.9, x + 0.9, y - 0.71, y - 0.70, z + 0.72, z + 1.3, INKB), bx(x - 0.9, x + 0.9, y + 0.70, y + 0.71, z + 0.72, z + 1.3, INKB)]
    for q in range(8):
        for s in (-1, 1):
            o.append(bx(x - 0.9 + q * 0.225, x - 0.70 + q * 0.225, y + s * 0.72 - 0.005, y + s * 0.72 + 0.005, z + 0.74, z + 1.3, RUB))
    cs = ["#D8433A", "#2F6FB5", "#3E8E5A", "#E0A030", "#5A4A7A", "#C46A8C", "#40474E"]
    for i, (k, ln, hh) in enumerate(((2, 0.62, 0.42), (6, 0.5, 0.36), (11, 0.7, 0.3), (17, 0.55, 0.45), (24, 0.66, 0.4), (30, 0.48, 0.34), (37, 0.6, 0.38), (43, 0.7, 0.44))):
        p, q = pts[k], pts[(k + 1) % 48]
        d = (q - p).normalized()
        yaw = math.atan2(d.y, d.x) + 0.2 * ((i % 3) - 1)
        o.append(box((ln, 0.44, hh), (p.x, p.y, z + 0.4 + hh / 2), F(cs[i % 7], 0.6), bevel=0.05, segments=1, rot=(0, 0, yaw)))
        o.append(box((ln * 0.3, 0.05, 0.05), (p.x, p.y, z + 0.42 + hh), INKB, bevel=0.0, rot=(0, 0, yaw)))
        for e in (-0.26, 0.26):
            c = Vector((math.cos(yaw), math.sin(yaw), 0)) * ln * e
            o.append(box((0.035, 0.45, hh + 0.01), (p.x + c.x, p.y + c.y, z + 0.4 + hh / 2), INKB, bevel=0.0, rot=(0, 0, yaw)))
    a.part("Carousel", o, col=[(x, y, z + 0.2, 8.8, 4.4, 0.42), (x, y, z + 0.75, 2.4, 1.4, 1.5)], made="metal", spec=["burst", 4.5, 1500, [4, 1, 2]])
    a.part("Belt sign", hanging("BAGGAGE  (MOSTLY YOURS)", x, y, 3.6, w=5.2, h=0.66), on=["Side0", "Mid0", "Mid1"], ghost=True, made="metal")
    # lost and found and broken
    o = [bx(-47.4, -44.0, -9.6, -9.0, z, z + 1.0, WOOD), bx(-47.5, -43.9, -9.7, -8.9, z + 1.0, z + 1.07, WHITE), bx(-47.4, -44.0, -8.98, -8.96, z + 0.2, z + 0.85, TEAL), words("LOST & FOUND & BROKEN", (-45.7, -8.95, z + 0.55), 0.24, WHITE, face=(0, 1))]
    a.part("Lost", o, col=[(-45.7, -9.3, z + 0.53, 3.6, 0.8, 1.07)], made="wood")
    # --- signs, seats, barriers of tape
    for i, (s, x, y, w) in enumerate(((("GATES 1-3  >>", "<<  WAY OUT"), 10.5, -8.4, 3.4), (("<<  CHECK-IN  >>", "TOWN  &  TAXIS"), -13.0, -8.4, 4.2), (("ARRIVALS  >>", "CHECK-IN"), -28.0, -8.4, 3.2), (("COFFEE  >>", "TOILETS  >>"), 26.0, -8.4, 3.2))):
        a.part("Sign%d" % i, hanging(s, x, y, 3.5, w=w), on=["Mid2", "Mid4"], ghost=True, made="metal")
    for i, (x, y, n, f) in enumerate(((-11.0, -8.6, 4, 1), (-14.2, -8.6, 4, 1), (3.6, -8.6, 4, 1), (24.6, -9.6, 5, 1), (41.6, -6.0, 4, 1), (41.6, -7.4, 4, -1), (-33.8, -9.4, 4, 1), (-41.0, 9.6, 5, -1))):
        o, col = seats_row(x, y, n, f)
        a.part("Seats%d" % i, o, col=col, made="metal", spec=["shove", 2.6, 70])
    posts = []
    for x in (-24.0, -21.8, -19.6, -17.4, 14.0, 16.2, 18.4, 20.6, 30.0, 32.2, 34.4):
        posts.append((x, -5.0))
    o = []
    for i, (x, y) in enumerate(posts):
        o += [cyl(0.16, 0.03, (x, y, z + 0.015), INKB, verts=12), cyl(0.028, 0.95, (x, y, z + 0.49), ALUM, verts=8), cyl(0.04, 0.06, (x, y, z + 0.97), INKB, verts=8)]
        if i + 1 < len(posts) and posts[i + 1][0] - x < 3:
            o.append(bx(x, posts[i + 1][0], y - 0.004, y + 0.004, z + 0.88, z + 0.93, F("#1F6FB5", 0.7)))
    a.part("Tape", o, made="metal", fixed=True)
    # --- toilets, in the far corner
    x0, x1, y0, y1 = 40.0, 47.7, -4.0, 0.5
    o, col = [], []
    ob, cl = wall("x", y0, 0.16, x0, x1, z, 3.2, PALE, holes=[(41.0, 41.95, z, 2.2), (45.6, 46.55, z, 2.2)])
    o += ob
    col += cl
    ob, cl = wall("y", x0, 0.16, y0, y1, z, 3.2, PALE)
    o += ob
    col += cl
    ob, cl = wall("y", (x0 + x1) / 2, 0.12, y0, y1, z, 3.2, T("bathtile", 1.2, "#DDEBEE", grime=0.1))
    o += ob
    col += cl
    o.append(bx(x0, x1, y0, y1, 3.2, 3.3, PALE))
    col.append(((x0 + x1) / 2, (y0 + y1) / 2, 3.25, x1 - x0, y1 - y0, 0.1))
    o.append(bx(x0 + 0.1, x1, y0 + 0.1, y1, z, z + 0.01, T("bathtile", 1.2, "#C8D6DA", grime=0.1)))
    for s, cx in (("LADIES", 41.5), ("GENTS", 46.05)):
        o.append(bx(cx - 0.6, cx + 0.6, y0 - 0.1, y0 - 0.085, 2.35, 2.75, TEAL))
        o.append(words(s, (cx, y0 - 0.105, 2.55), 0.26, WHITE, face=(0, -1)))
        inx = cx + (0.95 if cx < 43 else -0.95)
        for k in range(2):     # stalls
            sx = (42.4 if cx < 43 else 44.3) + (k * 0.95) * (1 if cx < 43 else 1) - (0.0 if cx < 43 else 0.0)
            o += [bx(sx - 0.02, sx + 0.02, -1.1, 0.42, z + 0.15, 2.05, TEAL)]
            o += [bx(sx + 0.25, sx + 0.65, -0.35, 0.2, z, z + 0.40, WHITE, bevel=0.06), bx(sx + 0.22, sx + 0.68, 0.18, 0.40, z + 0.35, z + 0.85, WHITE, bevel=0.04)]
        sx = x0 + 0.1 if cx < 43 else x1 - 0.55
        o += [bx(sx, sx + 0.45, -3.2, -1.6, z + 0.78, z + 0.88, WHITE, bevel=0.02), bx(sx + (0.0 if cx < 43 else 0.43), sx + (0.02 if cx < 43 else 0.45), -3.2, -1.6, z + 1.15, z + 2.0, F("#C6D8E0", 0.03, 0.95))]
        o.append(bx(cx - 0.3 + (0.6 if cx < 43 else -0.6), cx + 0.3 + (0.6 if cx < 43 else -0.6), -2.4, -1.8, 3.17, 3.2, G("#FFF7E6", 1.2)))
    a.part("Toilets", o, col=col, made="stone", spec=["burst", 6.0, 3500, [4, 2, 3]])
    # --- where people are
    for i, (x, n) in enumerate(((-20.5, 5), (18.0, 5), (32.5, 4))):
        for k in range(n):
            cx = x - n * 2.3 / 2 + 2.3 * (k + 0.5) - 0.45
            if (k + i) % 2 == 0:
                a.spot("clerk", cx, -2.55, z, face=(0, -1))
                for q in range(3 if k == 0 else 2 if k == 2 else 1):
                    a.spot("queue", cx - 0.1 * q, -4.35 - 0.95 * q, z, face=(0, 1))
    a.spot("info", -2.0, -6.4, z, face=(0, -1))
    a.spot("asking", -2.0, -8.4, z, face=(0, 1))
    for x in (-4.5, 4.5):
        a.spot("guard", x + 1.6, 1.9, z, face=(0, -1))
        a.spot("screen", x - 0.05, 1.5, z, face=(-1, 0))
        a.spot("queue", x + 1.6, -1.2, z, face=(0, 1))
        a.spot("queue", x + 0.2, -3.4, z, face=(-0.6, 1))
    for p in ((-34.2, -5.0, 1, 0), (-36.0, -8.0, 0, 1), (-39.5, -8.2, 0, 1), (-42.5, -7.9, 0, 1), (-39.0, -2.3, 0, -1), (-43.9, -4.6, 1, 0)):
        a.spot("baggage", p[0], p[1], z, face=(p[2] if p[0] != -34.2 else -1, p[3]))
    a.spot("lost", -45.7, -10.1, z, face=(0, 1))
    a.spot("meeting", -27.0, -6.0, z, face=(-1, 0))
    a.spot("meeting", -26.4, -4.6, z, face=(-1, 0.1))
    for x, y in ((-29.0, -10.2), (-15.9, -10.2), (-6.6, -10.3), (6.4, -10.3), (29.0, -10.3), (39.0, -10.2), (-46.9, -1.0), (-30.9, -1.0)):
        a.spot("plant", x, y, z)
    for x, y in ((-8.6, -10.2), (27.9, -10.2), (-32.0, -10.2)):
        a.spot("bin", x, y, z)
    for x, y, f in ((-46.9, 3.0, (1, 0)), (38.6, -0.2, (0, -1)), (37.4, -0.2, (0, -1))):
        a.spot("vending", x, y, z, face=f)
    for x, y in ((-33.0, -2.4), (-31.8, -2.4), (-27.4, -9.8), (22.4, -8.6)):
        a.spot("cart", x, y, z, face=(0, 1))
    for i, (x, y, n, f) in enumerate(((-11.0, -8.6, 4, 1), (3.6, -8.6, 4, 1), (24.6, -9.6, 5, 1), (41.6, -6.0, 4, 1), (-33.8, -9.4, 4, 1))):
        a.spot("sitter", x + (0.29 if n % 2 == 0 else 0.0) + (0.58 if i % 2 else -0.58), y + f * 0.02, z + 0.44, face=(0, f))
    a.save()


def ap_lounge():
    """The planes' side: gates, seats, duty free, the bar."""
    a = Arch("ap_lounge")
    z = 0.04
    # gates: desk, big number, doors to the bridge behind it
    for g, x in (("1", 38.0), ("2", 2.0)):
        o = [bx(x - 2.1, x - 0.5, 7.4, 8.1, z, z + 1.05, WHITE, bevel=0.02), bx(x - 2.2, x - 0.4, 7.3, 8.2, z + 1.05, z + 1.12, F("#3A4148", 0.35), bevel=0.012), bx(x - 2.0, x - 0.6, 7.385, 7.4, z + 0.25, z + 0.85, F("#D8433A", 0.5)),
             words("GATE " + g, (x - 1.3, 7.38, z + 0.55), 0.3, WHITE, face=(0, -1)), box((0.42, 0.05, 0.3), (x - 1.6, 7.75, z + 1.34), INKB, bevel=0.01, segments=1, rot=(rad(-10), 0, 0))]
        a.part("Desk" + g, o, col=[(x - 1.3, 7.75, z + 0.56, 1.8, 0.9, 1.12)], made="wood")
        o = [box((1.3, 0.24, 1.3), (x, 7.6, 4.2), SIGNY, bevel=0.04, segments=1)]
        for s in (-1, 1):
            o.append(letters(g, (x, 7.6 + s * 0.125, 4.2), 1.1, INKB, face=(0, s), extrude=0.004))
        o.append(bx(x + 0.8, x + 4.2, 7.5, 7.7, 3.75, 4.65, INKB, bevel=0.02))
        for s in (-1, 1):
            o.append(words({"1": "SOFA ISLAND", "2": "PALM ISLE"}[g], (x + 2.5, 7.6 + s * 0.105, 4.36), 0.3, G("#FFFFFF", 1.0), face=(0, s)))
            o.append(words({"1": "10:05   BOARDING", "2": "10:20   SMELLS OK"}[g], (x + 2.5, 7.6 + s * 0.105, 3.98), 0.26, G("#FFD23F", 1.1), face=(0, s)))
        for dx in (-0.4, 0.4, 1.4, 3.6):
            o.append(cyl(0.02, under(7.6) - 4.7, (x + dx, 7.6, (under(7.6) + 4.7) / 2), DARK, verts=5))
        a.part("Number" + g, o, on=["Desk" + g], ghost=True, made="metal")
    # seats back to back, looking at the planes and away from them
    k = 0
    for x in (-24.0, -19.6, -8.5, -4.6, 13.0, 17.0, 27.0, 31.0, 44.0):
        for y, f in ((5.4, 1), (4.55, -1)):
            if x == 44.0 and f == -1:
                continue
            o, col = seats_row(x, y, 6 if x != 44.0 else 5, f, F("#1F4E5F", 0.55) if (k // 2) % 2 else None)
            a.part("Row%d" % k, o, col=col, made="metal", spec=["shove", 2.6, 100])
            a.spot("sitter", x + (0.87 if k % 3 == 0 else -0.29 if k % 3 == 1 else 1.45), y + f * 0.02, z + 0.44, face=(0, f))
            if k % 2 == 0:
                a.spot("sitter", x - 0.87, y + f * 0.02, z + 0.44, face=(0, f))
            k += 1
    # duty free: shelves full of bottles, boxes and very long chocolate
    o, col = [], []
    x0, x1 = 11.0, 21.5
    o.append(bx(x0, x1, 0.75, 3.2, 2.85, 3.0, INKB))
    o.append(bx(x0, x1, 3.12, 3.24, 2.5, 3.35, F("#7A1F2B", 0.4), bevel=0.02))
    o.append(words("DUTY  FREE - ISH", ((x0 + x1) / 2, 3.25, 2.93), 0.52, G("#FFE3A0", 1.6), face=(0, 1), res=2))
    for x in (x0 + 0.1, x1 - 0.1):
        o.append(bx(x - 0.1, x + 0.1, 0.75, 1.15, z, 2.85, INKB))
        col.append((x, 0.95, 1.4, 0.2, 0.4, 2.8))
    for x in (x0 + 0.1, x1 - 0.1):
        o.append(bx(x - 0.06, x + 0.06, 3.1, 3.22, z, 2.5, INKB))
    col.append(((x0 + x1) / 2, 1.95, 2.93, x1 - x0, 2.5, 0.2))
    a.part("Shop", o, col=col, made="metal")
    cs = ["#D8433A", "#E0A030", "#3E8E5A", "#2F6FB5", "#F1EFE8", "#C46A8C", "#1B1D22", "#8C5A2B", "#7A1F2B"]
    for q in range(3):
        o = []
        sx = x0 + 0.5 + q * 3.3
        o += [bx(sx, sx + 2.9, 0.75, 0.80, z, 2.4, WHITE)]
        for r in range(4):
            zz = z + 0.35 + r * 0.52
            o.append(bx(sx, sx + 2.9, 0.80, 1.18, zz, zz + 0.03, WHITE))
            o.append(bx(sx, sx + 2.9, 1.17, 1.185, zz - 0.03, zz + 0.03, G("#FFF1D0", 0.7)))
            for j in range(13):
                c = F(cs[(j // 2 + r * 2 + q) % 9], 0.35)
                xx = sx + 0.12 + j * 0.222
                if (r + q) % 3 == 0:
                    o.append(cyl(0.045, 0.24, (xx, 1.0, zz + 0.15), c, verts=7))
                    o.append(cyl(0.018, 0.1, (xx, 1.0, zz + 0.32), c, verts=6))
                elif (r + q) % 3 == 1:
                    o.append(box((0.17, 0.2, 0.22), (xx, 1.0, zz + 0.14), c, bevel=0.0))
                else:
                    o.append(prism([(xx - 0.09, zz + 0.03), (xx + 0.09, zz + 0.03), (xx, zz + 0.19)], "y", 0.86, 1.14, F("#E8C15A", 0.4), "Choc"))
        a.part("Shelf%d" % q, o, col=[(sx + 1.45, 0.97, 1.2, 2.9, 0.44, 2.4)], made="wood", spec=["burst", 3.0, 160, [3, 3, 1]])
    o = [bx(19.6, 21.2, 2.2, 2.9, z, z + 0.95, F("#7A1F2B", 0.4), bevel=0.02), bx(19.5, 21.3, 2.1, 3.0, z + 0.95, z + 1.01, WHITE, bevel=0.01), bx(20.6, 21.0, 2.3, 2.7, z + 1.01, z + 1.2, INKB, bevel=0.02), cyl(0.09, 0.5, (19.9, 2.55, z + 1.26), F("#E8C15A", 0.4), verts=3, rot=(R90, 0, 0))]
    a.part("Till", o, col=[(20.4, 2.55, z + 0.5, 1.8, 0.9, 1.0)], made="wood")
    # the bar
    o = [bx(-18.0, -11.0, 2.35, 2.95, z, z + 1.05, T("wood", 1.2, "#8C5A3A", grime=0.1)), bx(-18.1, -10.9, 2.2, 3.1, z + 1.05, z + 1.12, F("#2B2F36", 0.25), bevel=0.012), bx(-18.0, -11.0, 0.72, 0.8, z, 2.9, T("tiles", 0.9, "#2F6B6B", grime=0.1)),
         bx(-17.6, -11.4, 0.8, 1.35, z, z + 0.95, WHITE), bx(-17.6, -11.4, 0.8, 1.4, z + 0.95, z + 1.0, ALUM)]
    for r in (1.55, 1.95):
        o.append(bx(-14.2, -11.4, 0.8, 1.05, r, r + 0.03, WOOD))
        for j in range(12):
            xx = -14.05 + j * 0.23
            o.append(cyl(0.042, 0.22, (xx, 0.93, r + 0.14), F(cs[(j * 2 + int(r * 10)) % 9], 0.2), verts=7))
            o.append(cyl(0.016, 0.1, (xx, 0.93, r + 0.3), F(cs[(j * 2 + int(r * 10)) % 9], 0.2), verts=6))
    # espresso machine, cups, the till, a cake under glass
    o += [bx(-17.0, -16.1, 0.85, 1.3, z + 1.0, z + 1.5, F("#C9CED6", 0.2, 0.85), bevel=0.04), bx(-16.95, -16.15, 1.3, 1.36, z + 1.32, z + 1.46, INKB), bx(-15.6, -15.2, 0.9, 1.25, z + 1.0, z + 1.28, INKB, bevel=0.02)]
    for j in range(5):
        o.append(cyl(0.04, 0.08, (-17.0 + j * 0.16, 1.08, z + 1.54), WHITE, verts=8))
    o += [cyl(0.2, 0.02, (-12.0, 2.6, z + 1.13), WHITE, verts=16), cyl(0.15, 0.1, (-12.0, 2.6, z + 1.19), F("#C98A5A", 0.8), verts=12), cyl(0.155, 0.02, (-12.0, 2.6, z + 1.25), F("#F6D5DC", 0.6), verts=12)]
    o += [bx(-18.0, -11.0, 2.3, 2.42, 2.45, 3.15, INKB, bevel=0.02), words("THE  LAST  CALL", (-14.5, 2.425, 2.8), 0.46, G("#FF7A5A", 1.6), face=(0, 1), res=2)]
    for x in (-17.9, -11.1):
        o.append(bx(x - 0.05, x + 0.05, 2.3, 2.42, z + 1.1, 3.15, INKB))
    for j in range(5):
        x = -17.0 + j * 1.3
        o += [cyl(0.02, 0.5, (x, 2.65, 2.35), INKB, verts=5), spin([(0.03, 0.18), (0.16, 0.0), (0.15, 0.0), (0.02, 0.17)], F("#D8433A", 0.4), axis="z", at=(x, 2.65, 1.95), steps=14), cyl(0.05, 0.04, (x, 2.65, 1.99), G("#FFE3A0", 2.0), verts=8)]
    a.part("Bar", o, col=[(-14.5, 2.65, z + 0.56, 7.2, 0.9, 1.12), (-14.5, 1.05, z + 0.5, 6.6, 0.6, 1.0), (-14.5, 0.76, 1.5, 7.0, 0.1, 2.9)], made="wood", spec=["burst", 4.0, 900, [4, 2, 2]])
    for j in range(4):
        x = -17.2 + j * 1.6
        o = [cyl(0.2, 0.03, (x, 3.65, z + 0.015), ALUM, verts=14), cyl(0.03, 0.72, (x, 3.65, z + 0.38), ALUM, verts=8), cyl(0.18, 0.08, (x, 3.65, z + 0.77), F("#7A1F2B", 0.5), verts=16, bevel=0.02)]
        a.part("Stool%d" % j, o, col="box", made="metal", spec=["shove", 1.8, 9])
    # signs that hang, a paper plane as big as a real one
    for i, (s, x, w) in enumerate(((("GATE 1  >>", "<<  GATE 2"), 24.0, 3.2), (("<<  GATE 3   BAGGAGE", "GATE 2  >>"), -10.0, 4.2), (("GATES 1-2  >>", "<<  GATE 3"), -22.0, 3.4))):
        a.part("Hang%d" % i, hanging((s[1], s[0]), x, 6.6, 3.5, w=w, face=(0, 1)), on=["Shop", "Bar"], ghost=True, made="metal")
    # (the paper plane)
    c = Vector((24.0, 4.2, 5.4))
    nose, tail = c + Vector((-2.6, 1.0, -0.25)), c + Vector((1.9, -0.7, 0.2))
    paper = F("#F6F4EC", 0.8, thin=True)
    s_ = Vector((0.36, 0.93, 0)).normalized()
    keel = tail + Vector((0, 0, -0.75))
    o = [raw([nose, tail + s_ * 0.16, tail + s_ * 1.9 + Vector((0, 0, 0.25))], [(0, 1, 2)], paper, out=False), raw([nose, tail - s_ * 1.9 + Vector((0, 0, 0.25)), tail - s_ * 0.16], [(0, 1, 2)], paper, out=False),
         raw([nose, keel, tail + s_ * 0.16], [(0, 1, 2)], paper, out=False), raw([nose, tail - s_ * 0.16, keel], [(0, 1, 2)], paper, out=False)]
    for p in (c + Vector((-1.4, 0.6, -0.1)), c + Vector((1.2, -0.5, 0.1))):
        o.append(cyl(0.008, under(p.y) - p.z, (p.x, p.y, (under(p.y) + p.z) / 2), DARK, verts=4))
    a.part("Paper", o, made="wood", on=["Row8", "Row9"], ghost=True)
    # --- who's there
    a.spot("gate", 36.7, 8.6, z, face=(0, -1))
    a.spot("gate", 0.7, 8.6, z, face=(0, -1))
    for q in range(4):
        a.spot("board", 38.0 + 0.12 * q, 6.6 - 0.95 * q, z, face=(0, 1))
    a.spot("board", 2.4, 6.2, z, face=(0, 1))
    a.spot("till", 20.3, 1.7, z, face=(0, 1))
    a.spot("shopper", 15.0, 2.1, z, face=(0, -1))
    a.spot("shopper", 12.4, 2.0, z, face=(0, -1))
    a.spot("barista", -15.4, 1.75, z, face=(0, 1))
    a.spot("drinker", -17.2, 3.62, z + 0.79, face=(0, -1))
    a.spot("drinker", -14.0, 3.62, z + 0.79, face=(0, -1))
    a.spot("window", -26.0, 9.8, z, face=(0, 1))
    a.spot("window", 10.0, 9.7, z, face=(0, 1))
    a.spot("window", 10.9, 9.7, z, face=(0, 1))
    a.spot("window", 28.5, 9.8, z, face=(0, 1))
    a.spot("cleaner", -1.0, 3.6, z, face=(1, 0.3))
    for x, y in ((-28.9, 9.6), (-12.0, 9.9), (7.4, 9.9), (23.6, 9.9), (47.0, 9.9), (47.0, 1.6), (-10.2, 1.3), (22.4, 1.3)):
        a.spot("plant", x, y, z)
    for x, y in ((-22.0, 9.9), (8.6, 1.4), (34.0, 9.9)):
        a.spot("bin", x, y, z)
    for x, y in ((-27.5, 1.3), (-26.3, 1.3), (25.2, 1.35), (26.4, 1.35)):
        a.spot("vending", x, y, z, face=(0, 1))
    a.save()


def ap_bridge():
    """From a gate's doors up to an airliner's, whose nose is to the left (-x) of its end: it starts at the origin,
    goes out along +y and turns left."""
    a = Arch("ap_bridge")
    W2, HT = 1.25, 2.5
    TOP = 3.08
    Y1, Y2 = 11.6, 14.6            # where the slope ends, the end of the head
    XD = -2.45                     # the plane's skin
    body, dark = F("#EEF0EF", 0.45, 0.1), F("#4A5158", 0.5, 0.3)
    n = 4
    ys = [0.0 + Y1 * i / n for i in range(n + 1)]
    zf = lambda y: 0.05 + (TOP - 0.05) * min(max((y - 0.8) / (Y1 - 0.8), 0.0), 1.0)  # noqa: E731
    ang = math.atan2(TOP - 0.05, Y1 - 0.8)
    for i in range(n):
        y0, y1 = ys[i], ys[i + 1]
        k = 1.0 + 0.045 * (i % 2)          # (one telescopes into the next)
        o = []
        w, h = W2 * k, HT * k
        for s in (-1, 1):
            q = lambda y, z: (s * w, y, zf(y) + z)  # noqa: E731
            # the wall: a foot, windows, a head
            for z0, z1, m in ((-0.12, 0.85, body), (1.95, h, body)):
                o.append(slab([q(y0, z0), q(y1, z0), q(y1, z1), q(y0, z1)], 0.04, m))
            o.append(quad(q(y0, 0.85), q(y1, 0.85), q(y1, 1.95), q(y0, 1.95), W()))
            for j in range(4):
                y = y0 + (y1 - y0) * j / 3
                o.append(beam(q(y, 0.85), q(y, 1.95), 0.07, body))
            o.append(slab([(s * (w + 0.045), y0, zf(y0) + 0.25), (s * (w + 0.045), y1, zf(y1) + 0.25), (s * (w + 0.045), y1, zf(y1) + 0.6), (s * (w + 0.045), y0, zf(y0) + 0.6)], 0.006, F("#D8433A", 0.45)))
            o.append(tube([(s * (w - 0.09), y0, zf(y0) + 0.98), (s * (w - 0.09), y1, zf(y1) + 0.98)], 0.022, ALUM, n=6))
        o.append(slab([(-w, y0, zf(y0) + h), (w, y0, zf(y0) + h), (w, y1, zf(y1) + h), (-w, y1, zf(y1) + h)], 0.06, body))
        fl = slab([(-w, y0, zf(y0) - 0.06), (w, y0, zf(y0) - 0.06), (w, y1, zf(y1) - 0.06), (-w, y1, zf(y1) - 0.06)], 0.06, CARPET)
        o.append(fl)
        ym = (y0 + y1) / 2
        o.append(box((0.9, 0.24, 0.03), (0, ym, zf(ym) + h - 0.09), G("#FFF4DC", 1.0), bevel=0.0, rot=(ang, 0, 0)))
        if i % 2:
            o.append(slab([(-w - 0.05, y0, zf(y0) - 0.14), (w + 0.05, y0, zf(y0) - 0.14), (w + 0.05, y0 + 0.14, zf(y0) - 0.14), (-w - 0.05, y0 + 0.14, zf(y0) - 0.14)], 0.05, dark))
        ln = (y1 - y0) / math.cos(ang)
        col = [(s * w, ym, zf(ym) + h / 2, 0.1, ln, h, (ang, 0, 0)) for s in (-1, 1)] + [(0, ym, zf(ym) + h, 2 * w, ln, 0.12, (ang, 0, 0)), (0, ym, zf(ym) - 0.1, 2 * w, ln + 0.05, 0.2, (ang, 0, 0))]
        a.part("Tunnel%d" % i, o, col=col, made="metal", on={0: None, 1: ["Tunnel0", "Tunnel2"], 2: ["Column"], 3: ["Column"]}[i], spec=["burst", 5.0, 1500, [2, 2, 2]])
    # the head: a little room that turns to the plane
    o, col = [], []
    x0, x1 = -1.62, 1.35
    h = 2.55
    ob, cl = wall("y", x1, 0.08, Y1, Y2, TOP - 0.1, TOP + h, body, holes=[(Y1 + 0.7, Y2 - 0.7, TOP + 0.95, TOP + 1.95)])
    o += ob + frame("y", x1, Y1 + 0.7, Y2 - 0.7, TOP + 0.95, TOP + 1.95, dark)
    col += cl
    ob, cl = wall("x", Y2, 0.08, x0, x1, TOP - 0.1, TOP + h, body, holes=[(x0 + 0.6, x1 - 0.6, TOP + 0.95, TOP + 1.95)])
    o += ob + frame("x", Y2, x0 + 0.6, x1 - 0.6, TOP + 0.95, TOP + 1.95, dark)
    col += cl
    ob, cl = wall("x", Y1, 0.08, x0, -W2, TOP - 0.1, TOP + h, body)
    o += ob
    col += cl
    o += [bx(x0, x1, Y1, Y2, TOP - 0.16, TOP, CARPET), bx(x0 - 0.15, x1 + 0.1, Y1 - 0.1, Y2 + 0.1, TOP + h, TOP + h + 0.14, body), box((0.9, 0.24, 0.03), (0, (Y1 + Y2) / 2, TOP + h - 0.02), G("#FFF4DC", 1.0), bevel=0.0)]
    col += [((x0 + x1) / 2, (Y1 + Y2) / 2, TOP - 0.08, x1 - x0, Y2 - Y1, 0.16), ((x0 + x1) / 2, (Y1 + Y2) / 2, TOP + h + 0.07, x1 - x0, Y2 - Y1, 0.14)]
    # the bellows that hug the plane
    for j in range(5):
        x = x0 - 0.05 - j * 0.17
        g = 0.05 * (j % 2)
        yA, yB, zA, zB = Y1 + 0.55 - g, Y2 - 0.55 + g, TOP - 0.05 - g, TOP + 2.2 + g
        o.append(sweep([(x, yA, zA), (x, yA, zB), (x, yB, zB), (x, yB, zA)], 0.16, 0.10, RUB, closed=True, bev=0.0, up=Vector((1, 0, 0))))
    o.append(bx(XD + 0.02, x0, Y1 + 0.6, Y2 - 0.6, TOP - 0.1, TOP - 0.02, dark))
    col += [((XD + x0) / 2, (Y1 + Y2) / 2, TOP - 0.06, x0 - XD, Y2 - Y1 - 1.1, 0.12), ((XD + x0) / 2, Y1 + 0.5, TOP + 1.1, x0 - XD, 0.1, 2.2), ((XD + x0) / 2, Y2 - 0.5, TOP + 1.1, x0 - XD, 0.1, 2.2)]
    # the operator's corner: a lever, a light that turns
    o += [bx(x1 - 0.5, x1 - 0.06, Y2 - 0.55, Y2 - 0.06, TOP, TOP + 0.95, dark), box((0.34, 0.3, 0.05), (x1 - 0.28, Y2 - 0.3, TOP + 0.98), GREY, bevel=0.0), cyl(0.015, 0.18, (x1 - 0.28, Y2 - 0.3, TOP + 1.08), INKB, verts=6), sphere(0.035, (x1 - 0.28, Y2 - 0.3, TOP + 1.18), RED, segs=8, rings=6)]
    o.append(cyl(0.08, 0.14, (x1 - 0.3, Y2 - 0.3, TOP + h + 0.21), B("#FF9A20", 5.0, "blink", 0.3), verts=10))
    a.part("Head", o, col=col, made="metal", on=["Column"], spec=["burst", 5.0, 2200, [2, 2, 2]])
    # the leg it drives about on, a stair for the crew beside it
    yc = 9.9
    zc = zf(yc) - 0.25
    o = [bx(-1.55, -1.25, yc - 0.18, yc + 0.18, 0.55, zc + 0.4, dark), bx(1.25, 1.55, yc - 0.18, yc + 0.18, 0.55, zc + 0.4, dark), bx(-1.55, 1.55, yc - 0.22, yc + 0.22, 0.75, 1.05, SIGNY), bx(-1.5, 1.5, yc - 0.15, yc + 0.15, zc - 0.2, zc + 0.05, dark)]
    for x in (-1.05, 1.05):
        for dy in (-0.0,):
            o.append(spin([(0.0, -0.17), (0.44, -0.17), (0.52, -0.09), (0.52, 0.09), (0.44, 0.17), (0.0, 0.17)], RUB, axis="x", at=(x, yc, 0.52), steps=20))
            o.append(spin([(0.0, -0.18), (0.26, -0.18), (0.26, 0.18), (0.0, 0.18)], ALUM, axis="x", at=(x, yc, 0.52), steps=16))
    for j in range(6):
        o.append(bx(-1.5 + j * 0.5, -1.25 + j * 0.5, yc - 0.225, yc - 0.221, 0.76, 1.04, INKB))
    a.part("Column", o, col=[(0, yc, 1.2, 3.1, 0.6, 2.4)], made="metal", spec=["burst", 8.0, 2600, [3, 2, 1]])
    o, col = [], []
    for j in range(13):
        z = TOP * (j + 1) / 13
        x = x1 + 4.4 - 4.05 * (j + 1) / 13
        o.append(bx(x - 0.17, x + 0.17, Y2 - 0.95, Y2 - 0.15, z - 0.05, z, GREY))
    for y in (Y2 - 0.95, Y2 - 0.15):
        o.append(beam((x1 + 4.4, y, 0.05), (x1 + 0.15, y, TOP - 0.05), 0.09, dark))
        o.append(tube([(x1 + 4.35, y, 0.95), (x1 + 0.2, y, TOP + 0.95)], 0.022, SIGNY, n=6))
        for j in range(5):
            t = j / 4
            o.append(cyl(0.016, 0.92, (x1 + 4.3 - 4.05 * t, y, 0.05 + (TOP - 0.05) * t + 0.48), SIGNY, verts=5))
    a.part("Steps", o, col=[(x1 + 2.3, Y2 - 0.55, TOP / 2 - 0.06, 5.25, 0.8, 0.1, (0, math.atan2(TOP, 4.25), 0))], made="metal", on=["Head"], spec=["burst", 3.0, 260, [3, 1, 1]])
    a.light(0, 6.0, 3.4, "#FFEBCB", 0.6, 6.0, night=True)
    a.light(-0.3, 13.0, TOP + 2.2, "#FFEBCB", 0.6, 5.0, night=True)
    a.spot("steward", 0.6, 12.6, TOP, face=(0, -1))
    a.save()


ALL = {"ap_tower": ap_tower, "ap_terminal": ap_terminal, "ap_checkin": ap_checkin, "ap_lounge": ap_lounge, "ap_bridge": ap_bridge}

if __name__ == "__main__":
    main(ALL)
