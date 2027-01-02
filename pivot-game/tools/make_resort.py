"""PALM ISLE'S RESORT, the All-Exclusive (everything's extra): bungalows on stilts over the lagoon, one of them rather
closer to it than planned; a bar at the end of the jetty; the war of the towels; a sand castle with an estate agent; a
bouncy castle that takes pianos; the tortoise derby; and somebody on the islet across who'd like to be left alone, but
with better reception. See arch_kit.py. Where all of it stands: godot/scripts/resort.gd.

    cd pivot-game/tools; ONLY=rs_bar blender -b --python make_resort.py
"""
import math
import os
import random
import sys

from mathutils import Matrix, Quaternion, Vector  # noqa: E402

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from arch_kit import *  # noqa: E402,F401,F403
from make_country import (CHROME, DARK, INK, STEEL, WHITE, YEL)  # noqa: E402,F401
from make_hills import WARM, Villa  # noqa: E402,F401
from make_market import CREAM, GOLD, ball, cone, moved  # noqa: E402,F401
from make_shore import BLUE, PINK, RED, SUN, TEAL  # noqa: E402,F401

THATCH = T("thatch", 1.7, "#F0E2BE", grime=0.3)
BAM = T("siding", 0.5, "#D9BE84", grime=0.25)
TEAK = T("planks", 2.4, "#E8CDA2", grime=0.3)
GREY = T("planks", 2.4, "#C9C2B4", grime=0.6)
MAT = T("siding", 0.8, "#EFE0BC", grime=0.2)
ROPE = F("#D9C39A", 0.9)
NET = F("#EADFC6", 0.9, thin=True)
LINEN = F("#F6F1E6", 0.85)
SAND, SAND2 = T("sand", 2.0, "#EBCB92", grime=0.15), T("sand", 1.6, "#DDB97E", grime=0.2)
NUT = F("#5E4028", 0.9)
SEE = W("clear")
LAMP = L("#FFCB85", 2.4, "#FFF0D2")
FLAME = L("#FFA040", 4.0, "#FFD9A0")
STRIPES = [RED, BLUE, SUN, TEAL, PINK, F("#4B8B54", 0.7)]
DEEP = 4.4                                   # how far down the piles go under the boards


def pile(x, y, top=0.0, r=0.13):
    return cyl(r, DEEP + top, (x, y, (top - DEEP) / 2), GREY, verts=9)


def rope(p, q, sag=0.16, r=0.018, n=6):
    pts = []
    for i in range(n + 1):
        t = i / n
        pts.append(tuple(p[k] + (q[k] - p[k]) * t for k in (0, 1)) + (p[2] + (q[2] - p[2]) * t - sag * 4 * t * (1 - t),))
    return tube(pts, r, ROPE, n=5)


def board(a, name, x, y, lines, wide, high, z=0.55, m=CREAM, on=None, face=1, spec=None):
    """A sign on two posts, its writing towards +y (or, with face = -1, -y). lines: (text, size, colour)."""
    o = [bx(x + s * (wide / 2 - 0.12) - 0.04, x + s * (wide / 2 - 0.12) + 0.04, y - 0.04, y + 0.04, -0.3, z + high, BAM) for s in (-1, 1)]
    f = y + face * 0.04
    o.append(bx(x - wide / 2, x + wide / 2, min(f, f + face * 0.05), max(f, f + face * 0.05), z, z + high, m, bevel=0.012))
    k = z + high - 0.06
    for s, size, col in lines:
        k -= size * 0.86
        o.append(words(s, (x, f + face * 0.054, k), size, col, face=(0, face)))
        k -= size * 0.36
    a.part(name, o, col=[(x, y + face * 0.05, z + high / 2, wide, 0.12, high), (x, y, z / 2, wide - 0.2, 0.08, z)], made="wood", on=on, spec=spec or ["topple", 2.0, 18])


def sunbed(a, name, x, y, z, towel, deg=0.0, on=None, note=None, up=0.0):
    """Head at -y (before it's turned), feet to the sea at +y."""
    o = [bx(-0.34, 0.34, -0.35, 1.0, 0.3, 0.36, LINEN, bevel=0.02), bx(-0.38, 0.38, -0.95, 1.02, 0.24, 0.3, BAM)]
    t = rad(28 + up)
    head = [bx(-0.34, 0.34, -0.66, 0.0, 0.0, 0.06, LINEN, bevel=0.02), bx(-0.3, 0.3, -0.62, 0.0, 0.06, 0.075, towel)]
    o += moved(head, Matrix.Translation((0, -0.34, 0.3)) @ Matrix.Rotation(-t, 4, "X"))
    o += [bx(-0.3, 0.3, -0.34, 0.86, 0.36, 0.374, towel), bx(-0.3, 0.3, 0.5, 0.6, 0.374, 0.378, LINEN), bx(-0.3, 0.3, 0.68, 0.72, 0.374, 0.378, LINEN)]
    o += [cyl(0.035, 0.26, (sx * 0.3, sy, 0.13), BAM, verts=6) for sx in (-1, 1) for sy in (-0.8, 0.85)]
    if note:
        o += [box((0.36, 0.015, 0.2), (0, 0.28, 0.47), CREAM, bevel=0.0, rot=(-0.5, 0, 0)), words(note, (0, 0.297, 0.455), 0.075, RED)]
    M = Matrix.Translation((x, y, z)) @ Matrix.Rotation(rad(deg), 4, "Z")
    c = M @ Vector((0, 0.02, 0.2))
    a.part(name, moved(o, M), col=[(c.x, c.y, c.z, 0.74, 1.9, 0.36, (0, 0, rad(deg)))], made="wood", on=on, spec=["shove", 1.5, 9])


def shade(a, name, x, y, z, m, on=None, r=1.35, h=2.25):
    """A parasol of palm leaves, with a coloured rim."""
    a.part(name, [cyl(0.045, h + 0.25, (x, y, z + (h - 0.25) / 2), BAM, verts=8), cone(r, 0.05, 0.62, (x, y, z + h + 0.14), THATCH, verts=14), moved([ring(r - 0.05, r + 0.02, z + h - 0.24, z + h - 0.14, m, n=14)], Matrix.Translation((x, y, 0)))[0]],
           col=[(x, y, z + h / 2, 0.12, 0.12, h), (x, y, z + h + 0.1, r * 1.5, r * 1.5, 0.4)], made="wood", on=on, spec=["topple", 2.0, 22])


def torch(a, name, x, y, z=0.0, on=None):
    a.part(name, [cyl(0.035, 1.9, (x, y, z + 0.8), BAM, verts=7), cone(0.05, 0.11, 0.2, (x, y, z + 1.82), DARK, verts=9), ball(0.09, (x, y, z + 2.0), FLAME, sz=1.7, seg=8, rings=6)], col=[(x, y, z + 0.95, 0.12, 0.12, 1.9)], made="wood", on=on, spec=["topple", 1.6, 6])
    a.light(x, y, z + 2.15, "#FFA850", 0.9, 6.0, night=True)


# ------------------------------------------------------------------ over the water

def rs_walk():
    """Twelve metres of jetty, from y = 0 out along +y. The boards are at z = 0."""
    a = Arch("rs_walk")
    for i in range(2):
        y0, y1 = i * 6.0, i * 6.0 + 6.0
        a.part("Deck%d" % i, [bx(-1.25, 1.25, y0, y1 - 0.02, -0.1, 0.0, TEAK), bx(-1.3, -1.15, y0, y1, -0.3, 0.02, GREY), bx(1.15, 1.3, y0, y1, -0.3, 0.02, GREY)] + [pile(s * 1.3, y0 + 0.4) for s in (-1, 1)],
               col=[(0, (y0 + y1) / 2, -0.13, 2.6, 6.0, 0.26)], made="wood", spec=["burst", 5.0, 700, [2, 4, 1]])
        for s in (-1, 1):
            o, c = [], []
            for k in (0, 1):
                y = y0 + 0.4 + 3.0 * k
                o += [cyl(0.055, 1.0, (s * 1.24, y, 0.5), BAM, verts=8), ball(0.07, (s * 1.24, y, 1.02), LINEN, seg=8, rings=5), rope((s * 1.24, y, 0.88), (s * 1.24, y + 3.0, 0.88))]
                c += [(s * 1.24, y, 0.5, 0.12, 0.12, 1.0)]
            c.append((s * 1.24, y0 + 3.2, 0.74, 0.05, 5.7, 0.14))
            a.part("Rope%d%s" % (i, "lr"[s > 0]), o, col=c, made="wood", on=["Deck%d" % i], spec=["burst", 2.0, 14, [1, 3, 1]])
    a.part("Lamp", [cyl(0.045, 1.9, (1.24, 6.4, 0.95), BAM, verts=8), beam((1.24, 6.4, 1.85), (0.95, 6.4, 1.85), 0.05, BAM), cyl(0.09, 0.24, (0.95, 6.4, 1.66), LAMP, verts=8), cone(0.13, 0.03, 0.1, (0.95, 6.4, 1.83), THATCH, verts=8)], col=[(1.24, 6.4, 1.0, 0.12, 0.12, 1.9)], made="wood", on=["Deck1"], spec=["topple", 2.0, 10])
    a.light(0.95, 6.4, 1.6, "#FFC98A", 1.0, 7.0, night=True)
    a.save()


def rs_side():
    """The six metres from the jetty to a bungalow's door."""
    a = Arch("rs_side")
    a.part("Deck", [bx(-0.95, 0.95, 0.0, 6.0, -0.1, 0.0, TEAK), bx(-1.0, -0.86, 0.0, 6.0, -0.3, 0.02, GREY), bx(0.86, 1.0, 0.0, 6.0, -0.3, 0.02, GREY), pile(-1.0, 3.0), pile(1.0, 3.0)], col=[(0, 3.0, -0.13, 2.0, 6.0, 0.26)], made="wood", spec=["burst", 5.0, 500, [2, 4, 1]])
    for s in (-1, 1):
        o = []
        for k in range(3):
            o += [cyl(0.05, 1.0, (s * 0.94, 0.2 + 2.8 * k, 0.5), BAM, verts=8), ball(0.065, (s * 0.94, 0.2 + 2.8 * k, 1.02), LINEN, seg=8, rings=5)]
            if k < 2:
                o.append(rope((s * 0.94, 0.2 + 2.8 * k, 0.88), (s * 0.94, 3.0 + 2.8 * k, 0.88)))
        a.part("Rope" + "lr"[s > 0], o, col=[(s * 0.94, 3.0, 0.74, 0.05, 5.7, 0.14)] + [(s * 0.94, 0.2 + 2.8 * k, 0.5, 0.12, 0.12, 1.0) for k in range(3)], made="wood", on=["Deck"], spec=["burst", 2.0, 14, [1, 3, 1]])
    a.save()


def rs_cross():
    """Where they turn off: 3.6 m of boards from y = 0, open on both sides."""
    a = Arch("rs_cross")
    a.part("Deck", [bx(-1.3, 1.3, 0.0, 3.6, -0.1, 0.0, TEAK), bx(-1.32, 1.32, 0.0, 0.16, -0.32, -0.1, GREY), bx(-1.32, 1.32, 3.44, 3.6, -0.32, -0.1, GREY)] + [pile(sx * 1.3, y, 0.0, 0.15) for sx in (-1, 1) for y in (0.3, 3.3)], col=[(0, 1.8, -0.13, 2.6, 3.6, 0.26)], made="wood", spec=["burst", 5.0, 500, [2, 3, 1]])
    a.save()


def rs_torch():
    a = Arch("rs_torch")
    torch(a, "Torch", 0.0, 0.0)
    a.save()


def rs_arch():
    """The way in. The boards of the jetty start at y = 0, z = 0; there's a slope up to them from the beach."""
    a = Arch("rs_arch")
    o = raw([(-1.25, -3.2, -0.42), (1.25, -3.2, -0.42), (1.25, 0.0, 0.0), (-1.25, 0.0, 0.0), (-1.25, -3.2, -0.6), (1.25, -3.2, -0.6), (1.25, 0.0, -0.5), (-1.25, 0.0, -0.5)], [(0, 1, 2, 3), (7, 6, 5, 4), (0, 4, 5, 1), (1, 5, 6, 2), (2, 6, 7, 3), (3, 7, 4, 0)], TEAK, "Slope")
    a.part("Slope", [o], col=[(0, -1.6, -0.28, 2.5, 3.24, 0.14, (math.atan2(0.42, 3.2), 0, 0))], fixed=True)
    for s, n in ((-1, "PostL"), (1, "PostR")):
        a.part(n, [cyl(0.14, 4.9, (s * 2.0, -2.6, 1.85), BAM, verts=12)] + [torus(0.145, 0.03, (s * 2.0, -2.6, z), ROPE) for z in (0.4, 1.5, 2.6)], col=[(s * 2.0, -2.6, 1.85, 0.28, 0.28, 4.9)], made="wood", spec=["burst", 3.5, 70, [1, 1, 4]])
        torch(a, "Torch" + n[-1], s * 2.7, -3.2, -0.45)
    a.part("Sign", [bx(-3.3, 3.3, -2.87, -2.76, 3.0, 4.15, TEAK, bevel=0.02), bx(-3.3, 3.3, -2.44, -2.33, 3.0, 4.15, TEAK, bevel=0.02), letters("THE ALL-EXCLUSIVE", (0, -2.91, 3.6), 0.56, CREAM, face=(0, -1), extrude=0.02), words("EVERYTHING'S EXTRA", (0, -2.875, 3.2), 0.24, SUN, face=(0, -1)),
                    letters("LEAVING ALREADY?", (0, -2.29, 3.62), 0.5, CREAM, extrude=0.02), words("THAT'S $15", (0, -2.325, 3.2), 0.26, SUN),
                    raw([(-3.7, -3.2, 4.1), (3.7, -3.2, 4.1), (3.7, -1.96, 4.1), (-3.7, -1.96, 4.1), (-3.4, -2.58, 4.75), (3.4, -2.58, 4.75)], [(0, 3, 2, 1), (0, 1, 5, 4), (1, 2, 5), (2, 3, 4, 5), (3, 0, 4)], THATCH, "Cap")],
           col=[(0, -2.58, 3.7, 7.0, 0.5, 1.5)], made="wood", on=["PostL", "PostR"], spec=["fall", 3.0, 120])
    a.save()


def sunk(a, deg, down, roll=0.0):
    """Everything of it, leaning to its far end (and a little to the side) and gone down that much."""
    R = Matrix.Rotation(rad(roll), 4, "Y") @ Matrix.Rotation(rad(deg), 4, "X")
    M = Matrix.Translation((0, 0, -down)) @ R
    G = Matrix(((1, 0, 0), (0, 0, 1), (0, -1, 0)))                 # (the kit's axes to the game's)
    Rg = G @ R.to_3x3() @ G.transposed()
    qr = Rg.to_quaternion()
    for o in a.parts:
        o.data.transform(M)
    for e in a.info["parts"].values():
        for b in e["boxes"]:
            c = Rg @ Vector(b[:3]) + Vector((0, -down, 0))
            q = qr @ Quaternion((b[6], b[3], b[4], b[5]))
            b[:7] = [round(c.x, 4), round(c.y, 4), round(c.z, 4), round(q.x, 5), round(q.y, 5), round(q.z, 5), round(q.w, 5)]
    for e in a.info["lights"]:
        c = Rg @ Vector(e["at"]) + Vector((0, -down, 0))
        e["at"] = [round(k, 4) for k in c]


def villa(name, no, lines, sort, skin=None, trim=LINEN, net=None):
    """A bungalow on stilts: its door at y = 2.6 (that's where the boards to it end), the lagoon behind it."""
    skin = skin or BAM
    v = Villa(name, skin, trim, inner=MAT, thick=0.14)
    a = v.a
    H = 2.6
    hole = (-1.0, 1.0, -1.7, -0.1)
    ds = v.slab("Deck", (-4.6, 4.6, -7.0, 2.6), -0.16, 0.0, TEAK, holes=[] if sort == "sunk" else [hole], made="wood", mass=90.0)
    a.part("Piles", [pile(x, y) for x in (-4.3, 0.0, 4.3) for y in (-6.7, -3.2, 2.3)] + [beam((-4.5, y, -0.27), (4.5, y, -0.27), 0.2, GREY) for y in (-6.7, -3.2, 2.3)], col=[(x, y, -DEEP / 2 - 0.2, 0.26, 0.26, DEEP - 0.4) for x in (-4.3, 0.0, 4.3) for y in (-6.7, -3.2, 2.3)], fixed=True)
    if sort != "sunk":
        a.part("Glass", [bx(hole[0], hole[0] + 0.07, hole[2], hole[3], -0.12, 0.012, CHROME), bx(hole[1] - 0.07, hole[1], hole[2], hole[3], -0.12, 0.012, CHROME), bx(hole[0], hole[1], hole[2], hole[2] + 0.07, -0.12, 0.012, CHROME), bx(hole[0], hole[1], hole[3] - 0.07, hole[3], -0.12, 0.012, CHROME),
                         quad((hole[0], hole[2], -0.015), (hole[1], hole[2], -0.015), (hole[1], hole[3], -0.015), (hole[0], hole[3], -0.015), SEE)], col=[(0, (hole[2] + hole[3]) / 2, -0.06, 2.0, 1.6, 0.1)], made="glass", on=ds, spec=["burst", 2.6, 60, [3, 3, 1]])
    r = (-3.5, 3.5, -3.6, 1.6)
    w = v.walls("W", r, 0.0, H, [("f", -0.65, 0.65, 0.0, 2.15, "d"), ("f", -2.8, -1.4, 0.9, 2.0, "w", 2, 0), ("f", 1.4, 2.8, 0.9, 2.0, "w", 2, 0), ("b", -2.4, 2.4, 0.0, 2.3, "o"), ("l", -2.4, -0.6, 0.9, 2.1, "o"), ("r", -2.4, -0.6, 0.9, 2.1, "o")], made="wood", mass=45.0, on=ds)
    rf = v.hip("Roof", r, H, 2.7 if sort != "tall" else 3.3, 1.15, THATCH, w, trim=BAM, ridge=BAM)
    a.part("Corners", [cyl(0.11, H, (sx * 3.5, y, H / 2), BAM, verts=9) for sx in (-1, 1) for y in (-3.6, 1.6)], on=w, ghost=True, made="wood")
    # curtains the sea wind has its way with
    for s in (-1, 1):
        o = []
        for i in range(5):
            x = s * (2.36 - i * 0.13)
            o.append(bx(x - 0.07, x + 0.07, -3.72 - 0.05 * (i % 2), -3.68 - 0.05 * (i % 2), 0.05, 2.26, LINEN))
        a.part("Curtain" + "lr"[s > 0], o, on=[w[0]], ghost=True, made="wood")
    # the net one lies in over the water
    s = net or (-1 if sort == "tall" else 1)
    x0, x1 = sorted((s * 4.6, s * 6.7))
    o = [beam((x0, -6.6, -0.06), (x1, -6.6, -0.06), 0.12, BAM), beam((x0, -3.9, -0.06), (x1, -3.9, -0.06), 0.12, BAM), beam((s * 6.7, -6.6, -0.06), (s * 6.7, -3.9, -0.06), 0.12, BAM)]
    o += [bx(x0 + (x1 - x0) * i / 9 - 0.012, x0 + (x1 - x0) * i / 9 + 0.012, -6.6, -3.9, -0.1, -0.085, NET) for i in range(1, 9)] + [bx(x0, x1, -6.6 + 0.27 * i - 0.012, -6.6 + 0.27 * i + 0.012, -0.1, -0.085, NET) for i in range(1, 10)]
    a.part("Net", o, col=[((x0 + x1) / 2, -5.25, -0.08, 2.1, 2.7, 0.08)], made="wood", on=ds, spec=["burst", 4.0, 40, [2, 2, 1]])
    if sort != "sunk":
        v.stairs("y", -8.6, -7.0, -0.7, 0.7, -1.75, 0.0, TEAK, on=ds, rail=BAM)
        v.rail([(-4.5, -6.9), (-0.8, -6.9)], 0.0, BAM, ds, h=0.85, step=0.9)
        v.rail([(0.8, -6.9), (4.5, -6.9)], 0.0, BAM, ds, h=0.85, step=0.9)
        v.rail([(-s * 4.5, -6.9), (-s * 4.5, 2.5)], 0.0, BAM, ds, h=0.85, step=0.9)
        v.rail([(s * 4.5, -3.8), (s * 4.5, 2.5)], 0.0, BAM, ds, h=0.85, step=0.9)
        v.rail([(-4.5, 2.5), (-1.4, 2.5)], 0.0, BAM, ds, h=0.85, step=0.9)
        v.rail([(1.4, 2.5), (4.5, 2.5)], 0.0, BAM, ds, h=0.85, step=0.9)
    # which one it is, and what's special about it
    board(a, "Label", -3.0, 2.44, [("No. %d" % no, 0.24, RED)] + [(t, 0.16, INK) for t in lines], 2.3, 0.86, 1.0, on=ds, spec=["fall", 2.0, 8])
    a.part("Lantern", [cyl(0.02, 0.4, (0, -1.0, 2.42), DARK, verts=5), ball(0.24, (0, -1.0, 2.12), LAMP, sz=0.8, seg=12, rings=8)], on=[rf], ghost=True, made="glass")
    a.light(0, -1.0, 2.0, "#FFD9A0", 1.2, 6.5, night=True)
    a.light(0, 2.9, 2.2, "#FFC98A", 0.8, 5.0, night=True)
    if sort == "glass":
        sunbed(a, "Bed0", -3.0, -5.6, 0.0, RED, 180.0, ds)
        sunbed(a, "Bed1", -1.8, -5.6, 0.0, BLUE, 180.0, ds)
        a.spot("p:bed", -2.2, -2.3, 0.0, (1, 0))
        a.spot("p:nightstand", -3.1, -0.75, 0.0, (1, 0))
        a.spot("p:lamp", 3.0, 1.1, 0.0, (0, -1))
        a.spot("p:armchair", 2.5, -0.6, 0.0, (-1, 0))
        a.spot("p:suitcase", 1.7, 1.0, 0.0, (0, 1))
        a.spot("p:plant", -3.0, 1.0, 0.0, (0, 1))
        a.spot("p:bathtub", 3.4, -5.2, 0.0, (1, 0))
        a.spot("who:ped_tourist|ped_beach|ped_lady:film|scared", 0.0, 0.4, 0.0, (0, -1))
    elif sort == "tall":
        sunbed(a, "Bed0", 3.4, -5.4, 0.0, TEAL, 180.0, ds)
        a.spot("p:bed_single", -2.4, -2.5, 0.0, (1, 0))
        a.spot("p:bed_single", 2.4, 0.4, 0.0, (-1, 0))
        a.spot("p:grandfather_clock", 3.0, -3.1, 0.0, (-1, 0))
        a.spot("p:flamingo", -4.0, -2.0, 0.0, (0, 1))
        a.spot("p:wardrobe", -3.0, 0.6, 0.0, (1, 0))
        a.spot("p:cafe_table", 1.2, -5.0, 0.0, (0, 1))
        a.spot("p:cafe_chair", 0.4, -5.0, 0.0, (1, 0))
        a.spot("p:cafe_chair", 2.0, -5.0, 0.0, (-1, 0))
        a.spot("sit:ped_business|ped_grandpa:phone2|eat:0.46", 0.4, -5.0, 0.0, (1, 0))
        a.spot("who:ped_lady|ped_granny:cross|akimbo", -3.9, -6.2, 0.0, (0, -1))
    if sort == "sunk":
        sunk(a, 13.0, 0.5, -4.0)
    a.save()


def rs_villa_a():
    """Its floor's got a window. Whoever carries a piano in finds out what that's for."""
    villa("rs_villa_a", 1, ["SEA VIEW", "(LOOK DOWN)"], "glass")


def rs_villa_b():
    villa("rs_villa_b", 2, ["HONEYMOON SUITE", "(SEPARATE BEDS)"], "tall", T("siding", 1.6, "#F2EEE4", grime=0.25), TEAL)


def rs_villa_c():
    """Its far end has gone under."""
    villa("rs_villa_c", 3, ["NOW WITH", "INDOOR POOL"], "sunk", GREY)


def rs_villa_d():
    villa("rs_villa_d", 4, ["QUIET ROOM", "(UNDER THE RUNWAY)"], "glass", T("siding", 1.6, "#BFE0DA", grime=0.25), net=-1)


def rs_villa_e():
    villa("rs_villa_e", 5, ["ALL MOD CONS", "(MOSTLY CONS)"], "tall", T("siding", 1.6, "#F6CFC0", grime=0.25), net=1)


def rs_bar():
    """WATER UNDER THE FRIDGE: round, thatched, at the end of the jetty (which comes in at y = 6)."""
    a = Arch("rs_bar")
    R_ = 6.5
    ap = R_ * math.cos(rad(22.5))
    o = [cyl(R_, 0.14, (0, 0, -0.07), TEAK, verts=8, rot=(0, 0, rad(22.5)))]
    a.part("Deck", o, col=[(0, 0, -0.08, 2 * ap, 2 * R_ * math.sin(rad(22.5)), 0.16, (0, 0, rad(45 * k))) for k in range(4)], fixed=True)
    a.part("Piles", [pile(*arcp(R_ - 0.5, 22.5 + 45 * k)[:2]) for k in range(8)] + [pile(*arcp(2.2, 45 * k)[:2]) for k in range(0, 8, 2)], col=[tuple(arcp(R_ - 0.5, 22.5 + 45 * k, -DEEP / 2 - 0.2)) + (0.26, 0.26, DEEP - 0.4) for k in range(8)], fixed=True)
    ps = []
    for k in range(8):
        p = arcp(5.35, 22.5 + 45 * k)
        a.part("Pole%d" % k, [cyl(0.12, 2.9, (p.x, p.y, 1.45), BAM, verts=10)] + [torus(0.125, 0.022, (p.x, p.y, z), ROPE) for z in (0.5, 1.5, 2.4)], col=[(p.x, p.y, 1.45, 0.24, 0.24, 2.9)], made="wood", spec=["burst", 3.5, 55, [1, 1, 4]])
        ps.append("Pole%d" % k)
    a.part("Roof", [cone(6.5, 1.5, 2.3, (0, 0, 2.9 + 1.15), THATCH, verts=20), cone(2.2, 0.12, 1.9, (0, 0, 5.0 + 0.95), THATCH, verts=16), ball(0.2, (0, 0, 7.0), RED, seg=10, rings=7), cyl(5.9, 0.08, (0, 0, 2.88), BAM, verts=20)], col=[(0, 0, 3.1, 9.6, 9.6, 0.5), (0, 0, 4.2, 6.0, 6.0, 1.9), (0, 0, 5.8, 2.0, 2.0, 1.8)], made="wood", on=ps, spec=["burst", 5.0, 900, [4, 4, 2]])
    # the counter, open at the back
    a.part("Bar", [ring(2.15, 2.6, 0.0, 1.0, BAM, -60, 240, n=30), ring(2.02, 2.86, 1.0, 1.08, TEAK, -60, 240, n=30)], col=[b for b in tier(2.05, 2.8, 0.0, 1.08, n=12, gaps=(8, 9), a0=0.0)], made="wood", spec=["burst", 3.0, 320, [4, 4, 2]])
    a.part("Bottles", [cyl(0.55, 1.0, (0, -0.1, 0.5), BAM, verts=14)] + [cyl(0.6 - 0.14 * k, 0.05, (0, -0.1, 1.02 + 0.42 * k), TEAK, verts=14) for k in range(3)] + [cyl(0.05, 1.0, (0, -0.1, 1.5), BAM, verts=8)]
           + [cyl(0.042, 0.28, (0.5 * math.cos(t), -0.1 + 0.5 * math.sin(t), 1.19), F(["#3E7A4A", "#A8632E", "#D7263D", "#2E6FD8", "#FFC93C"][i % 5], 0.15), verts=7) for i in range(11) for t in [i * 2 * math.pi / 11]]
           + [cyl(0.042, 0.28, (0.36 * math.cos(t), -0.1 + 0.36 * math.sin(t), 1.61), F(["#2AA79B", "#F6F1E6", "#A8632E", "#D7263D"][i % 4], 0.15), verts=7) for i in range(8) for t in [i * 2 * math.pi / 8]],
           col=[(0, -0.1, 0.9, 1.0, 1.0, 1.8)], made="wood", spec=["burst", 2.6, 110, [2, 2, 3]])
    # coconuts, one a head
    q = []
    for i, d in enumerate((20, 55, 90, 125, 160)):
        p = arcp(2.45, d)
        q += [ball(0.115, (p.x, p.y, 1.19), NUT, seg=9, rings=7), cyl(0.01, 0.26, (p.x + 0.03, p.y, 1.36), STRIPES[i], rot=(0.25, 0.2, 0), verts=5)]
    a.part("Coconuts", q, on=["Bar"], ghost=True, made="wood")
    # what the fridge has done
    a.part("Puddle", [cyl(1.0, 0.012, (0.3, -1.3, 0.007), F("#9FD3DA", 0.05), verts=18), cyl(0.5, 0.012, (1.1, -1.0, 0.007), F("#9FD3DA", 0.05), verts=14)], ghost=True, on=["Bar"], made="glass")
    a.part("Sign", [bx(-3.1, 3.1, 5.6, 5.72, 3.42, 4.62, TEAK, bevel=0.02), letters("WATER UNDER", (0, 5.76, 4.24), 0.5, CREAM, extrude=0.02), letters("THE FRIDGE", (0, 5.76, 3.74), 0.44, SUN, extrude=0.02)] + [beam((x, 5.62, 4.5), (x * 0.8, 3.6, 4.1), 0.06, BAM) for x in (-2.4, 2.4)], col=[(0, 5.66, 4.0, 6.2, 0.16, 1.2)], made="wood", on=["Roof"], spec=["fall", 3.0, 60])
    BULBS = [L(c, 2.0, c) for c in ("#FF5A4A", "#FFD23F", "#4AD0A0", "#4AA8FF")]
    a.part("Bulbs", [ball(0.06, arcp(6.0, i * 11.25, 2.72 - 0.16 * abs(math.sin(rad(i * 45)))), BULBS[i % 4], seg=7, rings=4) for i in range(32)] + [tube([tuple(arcp(6.0, i * 11.25, 2.78 - 0.16 * abs(math.sin(rad(i * 45))))) for i in range(33)], 0.01, DARK, n=4)], on=["Roof"], ghost=True, made="metal")
    o, w = [], []
    for i in range(7):
        o.append(bx(-1.0, 1.0, -ap - 0.24 * (i + 1), -ap - 0.24 * i, -0.06 - 0.25 * (i + 1), -0.25 * (i + 1) + 0.0, TEAK))
    s = raw([(-1.0, -ap - 1.75, -1.76), (1.0, -ap - 1.75, -1.76), (1.0, -ap, 0.0), (-1.0, -ap, 0.0)], [(0, 1, 2, 3)], TEAK, "Slope", out=False)
    if s.data.polygons[0].normal.z < 0:
        s.data.flip_normals()
    a.part("Steps", o, walk=[s], made="wood", col=[(0, -ap - 0.9, -1.3, 1.9, 1.5, 0.1)], fixed=True)
    a.spot("who:ped_barista|ped_waiter:sip|phone2|clasp", 0.0, 1.25, 0.0, (0, 1))
    a.spot("p:drinks_fridge", 0.0, -1.15, 0.0, (0, -1))
    for i, d in enumerate((12, 38, 64, 90, 116, 142, 168)):
        p = arcp(3.3, d)
        a.spot("p:stool", p.x, p.y, 0.0, (-p.x, -p.y))
        if i in (0, 2, 3, 5):
            a.spot("sit:%s:%s:0.73" % (("ped_tourist|ped_punk", "", "ped_beach", "ped_fisher|ped_worker", "", "ped_business|ped_lady")[i], ("eat", "", "coffee|sip", "sit", "", "phone")[i]), p.x, p.y, 0.0, (-p.x, -p.y))
    a.spot("p:jukebox", -4.3, -2.6, 0.0, (1, 0.6))
    a.spot("p:cafe_table", 4.0, -2.4, 0.0, (0, 1))
    a.spot("p:cafe_chair", 4.8, -2.4, 0.0, (-1, 0))
    a.spot("who:ped_punk|ped_student:cheer|film", 3.0, 4.2, 0.0, (1, 0.2))
    for d in (30, 150, 270):
        p = arcp(3.4, d)
        a.light(p.x, p.y, 2.5, "#FFC98A", 1.1, 7.5)
    a.save()


def rs_flamingo():
    """A size too large for the pool; it's out here now. Floats at z = 0."""
    a = Arch("rs_flamingo")
    P2 = F("#F58DAF", 0.35)
    o = [ball(1.0, (0, 0, 0.18), P2, sx=1.25, sy=1.5, sz=0.42, seg=22, rings=12), cyl(0.62, 0.1, (0, -0.1, 0.56), F("#E06C94", 0.4), verts=20)]
    neck = [(0.0, 1.32 + 0.26 * math.sin(k * 0.62 + 0.1), 0.25 + 0.27 * k) for k in range(11)]
    o += [ball(0.21 - 0.004 * k, p, P2, sz=1.1, seg=12, rings=8) for k, p in enumerate(neck)] + [cyl(0.2 - 0.004 * k, (Vector(neck[k + 1]) - Vector(neck[k])).length, tuple((Vector(neck[k + 1]) + Vector(neck[k])) / 2), P2, verts=12, rot=(-math.atan2(neck[k + 1][1] - neck[k][1], 0.27), 0, 0)) for k in range(10)]
    o += [ ball(0.3, (0, 1.42, 2.92), P2, sy=1.25, seg=12, rings=8), cone(0.15, 0.05, 0.34, (0, 1.84, 2.8), WHITE, rot=(rad(-115), 0, 0), verts=10), cone(0.08, 0.02, 0.2, (0, 2.02, 2.66), DARK, rot=(rad(-150), 0, 0), verts=8)]
    o += [ball(0.05, (s * 0.24, 1.55, 3.02), DARK, seg=7, rings=5) for s in (-1, 1)] + [ball(0.75, (s * 1.0, -0.3, 0.42), P2, sx=0.4, sy=1.2, sz=0.6, seg=14, rings=8) for s in (-1, 1)] + [ball(0.4, (0, -1.5, 0.5), P2, sx=0.7, sy=1.0, sz=0.8, seg=10, rings=7)]
    a.part("Flamingo", o, col=[(0, 0, 0.25, 2.3, 2.9, 0.7), (0, 1.25, 1.7, 0.4, 0.7, 2.6)], made="wood", spec=["shove", 1.5, 25])
    a.save()


def rs_donut():
    a = Arch("rs_donut")
    rng = random.Random(5)
    o = [torus(0.95, 0.36, (0, 0, 0.1), F("#E2B071", 0.5)), torus(0.95, 0.365, (0, 0, 0.14), F("#F28FB1", 0.35))]
    for i in range(44):
        t, u = rng.random() * 2 * math.pi, rng.uniform(0.5, 2.6)
        r = 0.95 + 0.37 * math.cos(u)
        o.append(box((0.1, 0.028, 0.028), (r * math.cos(t), r * math.sin(t), 0.14 + 0.37 * math.sin(u)), STRIPES[i % 5], bevel=0.0, rot=(0, 0, rng.random() * 3)))
    a.part("Donut", o, col=[(0, 0, 0.14, 2.3, 2.3, 0.5)], made="wood", spec=["shove", 1.5, 12])
    a.save()


# ------------------------------------------------------------------ on the beach

def rs_beds():
    """The war of the towels. It's five in the morning, whatever the clock says. The sea's at +y."""
    a = Arch("rs_beds")
    notes = [None, "TAKEN", None, "MINE", "TAKEN"]
    for i in range(5):
        sunbed(a, "Bed%d" % i, -4.4 + i * 2.2, 0.0, 0.0, STRIPES[i], 0.0, note=notes[i], up=(0, 14, 0, 30, 0)[i])
    for i in range(3):
        shade(a, "Shade%d" % i, -3.3 + i * 3.3, -1.35, 0.0, STRIPES[(i + 3) % 6])
    a.save()


def rs_rules():
    """What a day costs."""
    a = Arch("rs_rules")
    board(a, "Prices", 0.0, 0.0, [("THE ALL-EXCLUSIVE", 0.3, RED), ("BREAKFAST  $40", 0.2, INK), ("SAND  $12", 0.2, INK), ("SEA  $15 AN HOUR", 0.2, INK), ("SUN  ASK AT RECEPTION", 0.2, INK), ("READING THIS  $5", 0.2, RED)], 3.6, 2.15, 0.6, spec=["topple", 2.0, 45])
    board(a, "Towels", 3.7, 0.3, [("TOWELS LAID OUT", 0.17, INK), ("BEFORE 5 AM", 0.17, INK), ("WILL BE SALUTED", 0.17, RED)], 1.8, 0.95, 0.7)
    a.save()


def rs_hammock():
    """Between two posts, since the palms had complained. Whoever's in it lies along x."""
    a = Arch("rs_hammock")
    for s, n in ((-1, "PostL"), (1, "PostR")):
        a.part(n, [cyl(0.08, 2.1, (s * 1.75, 0, 0.75), BAM, verts=9, rot=(0, rad(8 * s), 0))], col=[(s * 1.75, 0, 0.8, 0.2, 0.2, 1.7)], made="wood", spec=["burst", 3.0, 30, [1, 1, 3]])
    n = 10
    v, f = [], []
    for i in range(n + 1):
        t = i / n * 2 - 1
        z, w = 0.42 + 0.62 * t * t, 0.42 * (1 - 0.75 * t ** 4)
        for y, dz in ((-w, 0.12), (0.0, 0.0), (w, 0.12)):
            v.append((t * 1.45, y, z + dz * (1 - t * t)))
        for y, dz in ((-w, 0.12), (0.0, 0.0), (w, 0.12)):
            v.append((t * 1.45, y, z + dz * (1 - t * t) - 0.02))
        if i < n:
            b = i * 6
            for k in (0, 1):
                f += [(b + k, b + k + 1, b + 6 + k + 1, b + 6 + k), (b + 3 + k + 1, b + 3 + k, b + 9 + k, b + 9 + k + 1)]
    cloth = raw(v, f, F("#E9E2CF", 0.9, thin=True), "Cloth", out=False)
    o = [cloth] + [tube([(s * 1.45, y, 1.03), (s * 1.8, 0, 1.45)], 0.012, ROPE, n=4) for s in (-1, 1) for y in (-0.1, 0.1)]
    a.part("Hammock", o, col=[(0, 0, 0.45, 1.8, 0.7, 0.1)], made="wood", on=["PostL", "PostR"], spec=["fall", 2.0, 6])
    a.save()


def rs_desk():
    """RECEPTION. There's a bell. (There's nobody the bell is for.)"""
    v = Villa("rs_desk", BAM, LINEN, inner=MAT, thick=0.14)
    a = v.a
    a.part("Floor", [bx(-5.2, 5.2, -3.6, 3.2, 0.0, 0.22, TEAK), bx(-1.6, 1.6, 3.2, 3.6, 0.0, 0.11, TEAK)], col=[(0, -0.2, 0.11, 10.4, 6.8, 0.22), (0, 3.4, 0.055, 3.2, 0.4, 0.11)], fixed=True)
    Z = 0.22
    ps = []
    for i, (x, y) in enumerate(((-4.8, -3.2), (0.0, -3.2), (4.8, -3.2), (-4.8, 2.8), (4.8, 2.8))):
        a.part("Pole%d" % i, [cyl(0.13, 2.9, (x, y, Z + 1.45), BAM, verts=12)] + [torus(0.135, 0.022, (x, y, Z + z), ROPE) for z in (0.6, 1.5, 2.4)], col=[(x, y, Z + 1.45, 0.26, 0.26, 2.9)], made="wood", spec=["burst", 3.5, 60, [1, 1, 4]])
        ps.append("Pole%d" % i)
    rf = v.hip("Thatch", (-5.0, 5.0, -3.4, 3.0), Z + 2.9, 3.0, 0.9, THATCH, ps, trim=BAM, ridge=BAM)
    a.part("Desk", [bx(-2.2, 1.6, -0.6, 0.0, Z, Z + 1.0, MAT), bx(-2.35, 1.75, -0.72, 0.12, Z + 1.0, Z + 1.08, TEAK), ball(0.07, (0.4, -0.2, Z + 1.09), GOLD, sz=0.6, seg=10, rings=6)], col=[(-0.3, -0.3, Z + 0.54, 4.0, 0.8, 1.08)], made="wood", spec=["burst", 3.0, 200, [4, 1, 2]])
    # where the keys would be
    k = [bx(-2.2, 1.6, -3.1, -3.0, Z + 0.9, Z + 2.5, TEAK), words("KEYS (LOST)", (-0.3, -2.99, Z + 2.28), 0.18, CREAM)]
    for i in range(12):
        x, z = -1.95 + (i % 6) * 0.66, Z + 1.75 - (i // 6) * 0.55
        k += [cyl(0.014, 0.08, (x, -2.96, z), GOLD, rot=(R90, 0, 0), verts=6), words(str(101 + i), (x, -2.99, z + 0.12), 0.09, CREAM)]
    k += [bx(-0.72, -0.62, -2.96, -2.94, Z + 1.0, Z + 1.15, GOLD)]
    a.part("Keys", k, col=[(-0.3, -3.05, Z + 1.7, 3.8, 0.12, 1.6)], made="wood", on=["Pole1"], spec=["fall", 2.5, 40])
    a.part("Sign", [bx(-2.6, 2.6, 3.5, 3.62, Z + 1.98, Z + 2.83, TEAK, bevel=0.02), letters("RECEPTION", (0, 3.66, Z + 2.37), 0.42, CREAM, extrude=0.02), words("RING THE BELL. IT'S A NICE BELL.", (0, 3.625, Z + 2.09), 0.17, SUN)], col=[(0, 3.56, Z + 2.41, 5.2, 0.16, 0.85)], made="wood", on=[rf], spec=["fall", 3.0, 40])
    board(a, "Back", -3.6, 0.9, [("BACK IN", 0.16, INK), ("5 MINUTES", 0.2, RED), ("(SINCE 2019)", 0.1, INK)], 1.2, 0.8, Z + 0.5)
    a.spot("p:bench", 3.4, -2.4, Z, (0, 1))
    a.spot("p:plant", 4.4, -2.5, Z, (0, 1))
    a.spot("p:plant", -4.4, -2.5, Z, (0, 1))
    a.spot("p:globe", 1.3, -2.4, Z, (0, 1))
    for i, (x, y) in enumerate(((-0.4, 0.75), (-0.2, 1.9), (0.1, 3.0), (0.0, 4.4), (0.3, 5.5))):
        a.spot("who:%s:%s" % (("ped_tourist", "ped_lady", "ped_business", "ped_grandpa|ped_granny", "ped_parent")[i], ("reach", "akimbo", "phone", "cross", "clipboard|phone")[i]), x, y, Z if y < 3.2 else 0.0, (0, -1))
        a.spot("p:suitcase", x + 0.75, y + 0.1, Z if y < 3.2 else 0.0, (0, 1))
    a.light(-0.3, 0.4, Z + 2.5, "#FFD9A0", 1.1, 7.0, night=True)
    a.save()


def rs_castle():
    """SAND CASTLE ESTATES. Four bedrooms, sea views, must go before the tide does. The gate's at +y."""
    a = Arch("rs_castle")
    rng = random.Random(11)
    W2, H, TH = 4.6, 2.7, 1.0

    def merlons(x0, x1, y0, y1, z, along_x=True):
        q = []
        n = max(2, int((x1 - x0 if along_x else y1 - y0) / 0.9))
        for i in range(n):
            if along_x:
                u = x0 + (x1 - x0) * (i + 0.25) / n
                q.append(bx(u, u + 0.46, y0 + 0.06, y1 - 0.06, z - 0.05, z + 0.42, SAND2, bevel=0.07, segments=2))
            else:
                u = y0 + (y1 - y0) * (i + 0.25) / n
                q.append(bx(x0 + 0.06, x1 - 0.06, u, u + 0.46, z - 0.05, z + 0.42, SAND2, bevel=0.07, segments=2))
        return q
    S_ = dict(made="stone")
    a.part("WallB", [bx(-W2, W2, -W2, -W2 + TH, -0.7, H, SAND, bevel=0.12, segments=2)] + merlons(-W2 + 1.0, W2 - 1.0, -W2, -W2 + TH, H), col=[(0, -W2 + TH / 2, H / 2, 2 * W2, TH, H)], spec=["burst", 2.5, 1500, [5, 1, 2]], **S_)
    for s, n in ((-1, "WallL"), (1, "WallR")):
        x0, x1 = sorted((s * W2, s * (W2 - TH)))
        a.part(n, [bx(x0, x1, -W2, W2, -0.7, H, SAND, bevel=0.12, segments=2)] + merlons(x0, x1, -W2 + 1.0, W2 - 1.0, H, False), col=[((x0 + x1) / 2, 0, H / 2, TH, 2 * W2, H)], spec=["burst", 2.5, 1500, [1, 5, 2]], **S_)
        x0, x1 = sorted((s * 1.3, s * W2))
        a.part("Front" + n[-1], [bx(x0, x1, W2 - TH, W2, -0.7, H, SAND, bevel=0.12, segments=2)] + merlons(x0 + (0 if s > 0 else 1.0), x1 - (1.0 if s > 0 else 0), W2 - TH, W2, H), col=[((x0 + x1) / 2, W2 - TH / 2, H / 2, x1 - x0, TH, H)], spec=["burst", 2.5, 700, [3, 1, 2]], **S_)
    # the gate: an arch of bucket shapes
    pts = [(-1.45, 2.0)] + [(1.45 * math.cos(rad(t)) * 0.92, 2.0 + 0.62 * math.sin(rad(t))) for t in range(165, 0, -15)] + [(1.45, 2.0)]
    v = []
    for y in (W2 - TH + 0.05, W2 - 0.05 + 0.12):
        v += [(x, y, z) for x, z in pts] + [(1.45, y, 3.4), (-1.45, y, 3.4)]
    k = len(pts) + 2
    a.part("Gate", [raw(v, [tuple(range(k)), tuple(range(2 * k - 1, k - 1, -1))] + [(i, k + i, k + (i + 1) % k, (i + 1) % k) for i in range(k)], SAND2, "Arch")] + merlons(-1.4, 1.4, W2 - TH, W2, 3.4), col=[(0, W2 - TH / 2, 3.0, 2.9, TH, 0.8)], on=["FrontL", "FrontR"], spec=["burst", 2.5, 500, [3, 1, 1]], **S_)
    for i, (sx, sy) in enumerate(((-1, -1), (1, -1), (-1, 1), (1, 1))):
        x, y, h = sx * W2, sy * W2, 4.3 + 0.25 * (i % 2)
        a.part("Tower%d" % i, [cone(1.54, 1.22, h + 0.7, (x, y, h / 2 - 0.35), SAND, verts=22), cyl(1.38, 0.3, (x, y, h + 0.1), SAND2, verts=22), cone(1.3, 0.06, 1.7, (x, y, h + 1.08), SAND2, verts=20)] + [cone(0.22, 0.16, 0.34, (x + 1.28 * math.cos(t), y + 1.28 * math.sin(t), h + 0.36), SAND2, verts=8) for t in [q * math.pi / 4 for q in range(8)]] + [bx(x + sx * 0.0 - 0.18, x + 0.18, y + sy * 1.02, y + sy * 1.4, 2.5, 3.1, DARK, bevel=0.08)]
               + [cyl(0.02, 1.0, (x, y, h + 2.3), BAM, verts=5), raw([(x, y, h + 2.75), (x, y, h + 2.35), (x + 0.6, y, h + 2.55), (x, y + 0.015, h + 2.75), (x, y + 0.015, h + 2.35), (x + 0.6, y + 0.015, h + 2.55)], [(0, 1, 2), (5, 4, 3), (0, 3, 4, 1), (1, 4, 5, 2), (2, 5, 3, 0)], STRIPES[i], "Flag")], col=[(x, y, h / 2, 2.4, 2.4, h), (x, y, h + 0.7, 1.4, 1.4, 1.2)], spec=["burst", 2.5, 1400, [2, 2, 4]], **S_)
    # the keep in the corner at the back: you can see that its architect was seven
    a.part("Keep", [cone(1.78, 1.35, 6.1, (0.3, -2.2, 2.45), SAND2, verts=24), cyl(1.6, 0.35, (0.3, -2.2, 5.6), SAND, verts=24), cone(1.1, 0.95, 1.6, (0.45, -2.25, 6.5), SAND, verts=20), cone(1.15, 0.05, 1.5, (0.45, -2.25, 8.0), SAND2, verts=18)] + [bx(-0.15, 0.75, -0.75, -0.4, 0.0, 1.9, DARK, bevel=0.1), bx(-0.05, 0.25, -0.98, -0.6, 3.2, 3.9, DARK, bevel=0.08), bx(0.55, 0.85, -0.98, -0.6, 3.5, 4.2, DARK, bevel=0.08)]
           + [ball(0.12, (0.3 + 1.62 * math.cos(t), -2.2 + 1.62 * math.sin(t), 1.2 + 0.4 * (q % 2)), LINEN, sz=0.6, seg=8, rings=5) for q in range(14) for t in [q * math.pi / 7]], col=[(0.3, -2.2, 2.9, 2.8, 2.8, 5.8), (0.45, -2.25, 7.0, 1.7, 1.7, 2.4)], spec=["burst", 2.5, 2600, [2, 2, 5]], **S_)
    # tools of the trade
    a.part("Bucket", [cone(0.72, 0.95, 1.35, (7.2, 2.6, 0.66), RED, verts=22), moved([ring(0.88, 1.02, 1.28, 1.4, WHITE, n=22)], Matrix.Translation((7.2, 2.6, 0)))[0], cyl(0.86, 0.03, (7.2, 2.6, 1.33), SAND2, verts=20), tube([(7.2 + 0.98 * math.cos(rad(t)), 2.6 - 0.25 * math.sin(rad(t)), 1.34 + 1.05 * math.sin(rad(t))) for t in range(0, 181, 15)], 0.03, WHITE, n=6)], col=[(7.2, 2.6, 0.68, 1.7, 1.7, 1.36)], made="metal", spec=["topple", 2.0, 60])
    a.part("Spade", moved([cyl(0.05, 2.0, (0, 0, 1.6), YEL, verts=9), bx(-0.3, 0.3, -0.045, 0.045, 2.55, 2.66, YEL), raw([(-0.36, -0.03, 0.75), (0.36, -0.03, 0.75), (0.3, -0.03, -0.1), (0.0, -0.03, -0.35), (-0.3, -0.03, -0.1), (-0.36, 0.03, 0.75), (0.36, 0.03, 0.75), (0.3, 0.03, -0.1), (0.0, 0.03, -0.35), (-0.3, 0.03, -0.1)], [(0, 1, 2, 3, 4), (9, 8, 7, 6, 5), (0, 5, 6, 1), (1, 6, 7, 2), (2, 7, 8, 3), (3, 8, 9, 4), (4, 9, 5, 0)], BLUE, "Blade")], Matrix.Translation((8.4, 1.2, 0.1)) @ Matrix.Rotation(rad(-14), 4, "Y") @ Matrix.Rotation(rad(30), 4, "Z")), col=[(8.1, 1.2, 1.3, 0.6, 0.3, 2.6)], made="wood", spec=["topple", 2.0, 12])
    board(a, "Agent", -4.4, 7.4, [("SAND CASTLE ESTATES", 0.25, RED), ("4 BEDROOMS, SEA VIEWS", 0.17, INK), ("OPEN PLAN, OPEN ROOF", 0.17, INK), ("MUST GO BEFORE", 0.17, INK), ("THE TIDE DOES", 0.2, RED)], 3.2, 1.6, 0.7, spec=["topple", 2.0, 30])
    a.spot("p:couch", -2.2, -1.9, 0.0, (0.4, 1))
    a.spot("p:lamp", -3.1, 0.2, 0.0, (1, 0))
    a.spot("p:crt_tv", -2.0, 1.6, 0.0, (0, -1))
    a.spot("p:coffee_table", -2.1, -0.3, 0.0, (0, 1))
    a.spot("p:wardrobe", 3.0, -0.2, 0.0, (-1, 0))
    a.spot("who:ped_business:point|clipboard", -2.0, 8.4, 0.0, (0.6, -1))
    a.spot("who:ped_parent|ped_lady:akimbo|clasp", -0.6, 9.2, 0.0, (0, -1))
    a.spot("who:ped_grandpa|ped_office:cross|reach", 0.4, 9.4, 0.0, (-0.1, -1))
    a.spot("who:ped_kid|ped_girl:cheer", 6.2, 3.8, 0.0, (1, -0.6))
    a.save()


def puff(x0, x1, y0, y1, z0, z1, m, b=0.2):
    return bx(x0, x1, y0, y1, z0, z1, m, bevel=b, segments=3)


def rs_bounce():
    """A bouncy castle. You get on it at +y; how it bounces: resort.gd."""
    a = Arch("rs_bounce")
    R2, Y2, B2, K2 = F("#D8433B", 0.32), F("#F7C948", 0.32), F("#2F7FC4", 0.32), F("#3FA66B", 0.32)
    o = [puff(-4.2, 4.2, -3.6, 3.6, 0.0, 0.62, B2, 0.22)] + [puff(-3.45 + i * 0.99, -2.5 + i * 0.99, -3.2, 3.5, 0.5, 0.7, (Y2, R2)[i % 2], 0.09) for i in range(7)]
    a.part("Floor", o, col=[(0, 0, 0.32, 8.4, 7.2, 0.64)], made="wood", spec=["burst", 6.0, 160, [4, 4, 1]])
    a.part("Step", [puff(-3.0, 3.0, 3.6, 4.9, 0.0, 0.36, R2, 0.16)], col=[(0, 4.2, 0.17, 6.0, 1.3, 0.34)], made="wood", spec=["burst", 5.0, 30, [3, 1, 1]])
    for s, n in ((-1, "SideL"), (1, "SideR")):
        a.part(n, [puff(min(s * 3.6, s * 4.15), max(s * 3.6, s * 4.15), -3.0 + i * 0.95, -2.02 + i * 0.95, 0.5, 2.1 - 0.1 * (i % 2), (R2, Y2)[i % 2]) for i in range(6)], col=[(s * 3.9, 0, 1.3, 0.55, 5.9, 1.6)], made="wood", on=["Floor"], spec=["burst", 5.0, 40, [1, 4, 1]])
    a.part("Back", [puff(-3.3 + i * 0.95, -2.32 + i * 0.95, -3.6, -3.05, 0.5, 2.5 + 0.25 * (1 - abs(i - 3) / 3.0), (Y2, B2)[i % 2]) for i in range(7)], col=[(0, -3.33, 1.55, 6.7, 0.55, 2.1)], made="wood", on=["Floor"], spec=["burst", 5.0, 50, [4, 1, 1]])
    for i, (sx, sy) in enumerate(((-1, -1), (1, -1), (-1, 1), (1, 1))):
        x, y = sx * 3.85, sy * 3.3
        a.part("Tower%d" % i, [cyl(0.55, 1.0, (x, y, 0.5 + 0.92 * k + 0.4), (R2, Y2, B2)[(k + i) % 3], verts=18, bevel=0.16) for k in range(3)] + [cone(0.68, 0.05, 1.3, (x, y, 3.95), (B2, R2)[i % 2], verts=18), ball(0.12, (x, y, 4.62), Y2, seg=9, rings=6)], col=[(x, y, 1.9, 0.95, 0.95, 3.0)], made="wood", on=["Floor"], spec=["burst", 5.0, 30, [1, 1, 3]])
    pts = [(3.85 * math.cos(rad(t)), 3.3, 3.0 + 1.35 * math.sin(rad(t))) for t in range(0, 181, 12)]
    a.part("Arch", [tube(pts, 0.34, Y2, n=12), bx(-2.1, 2.1, 3.58, 3.66, 3.3, 4.6, CREAM, bevel=0.03), words("BOUNCY CASTLE", (0, 3.667, 4.16), 0.42, RED), words("MAX. 3 CHILDREN", (0, 3.667, 3.82), 0.26, INK), words("OR 1 PIANO", (0, 3.667, 3.48), 0.26, INK)], col=[(0, 3.4, 4.0, 5.0, 0.6, 1.0)], made="wood", on=["Tower2", "Tower3"], spec=["burst", 4.0, 30, [3, 1, 1]])
    a.part("Fan", [box((0.7, 0.8, 0.7), (-2.4, -4.6, 0.37), STEEL, bevel=0.03), torus(0.26, 0.03, (-2.4, -4.99, 0.4), DARK, rot=(R90, 0, 0)), tube([(-2.4, -4.2, 0.4), (-2.4, -3.5, 0.35)], 0.2, YEL, n=10)], col=[(-2.4, -4.6, 0.36, 0.7, 0.8, 0.72)], made="metal", spec=["shove", 2.0, 35])
    a.spot("who:ped_parent|ped_punk:akimbo|phone", 5.2, 4.6, 0.0, (-1, -0.7))
    a.spot("who:ped_steward:clipboard", -5.0, 4.4, 0.0, (1, -0.4))
    a.light(0, 0, 3.2, "#FFE2B0", 1.0, 8.0, night=True)
    a.save()


def rs_derby():
    """THE TORTOISE DERBY: four lanes, twelve metres, all day. They run along +x. (The runners: rs_tortoise.)"""
    a = Arch("rs_derby")
    L_ = 6.0
    o = [bx(-L_, L_, -0.04 + y, 0.04 + y, 0.0, 0.05, LINEN) for y in (-2.0, -1.0, 0.0, 1.0, 2.0)]
    for i in range(16):
        o.append(bx(L_ - 0.5 + 0.25 * (i % 2), L_ - 0.25 + 0.25 * (i % 2), -2.0 + 0.25 * i, -1.75 + 0.25 * i, 0.0, 0.045, DARK))
        o.append(bx(L_ - 0.25 - 0.25 * (i % 2), L_ - 0.25 * (i % 2), -2.0 + 0.25 * i, -1.75 + 0.25 * i, 0.0, 0.045, LINEN))
    a.part("Lanes", o, fixed=True)
    for s, n in ((-1, "RailB"), (1, "RailF")):
        q, c = [], []
        for i in range(6):
            x = -L_ + i * 2.4
            q += [cyl(0.04, 0.8, (x, s * 2.5, 0.35), BAM, verts=7)]
            if i < 5:
                q += [rope((x, s * 2.5, 0.68), (x + 2.4, s * 2.5, 0.68), 0.1)]
        c.append((0, s * 2.5, 0.4, 2 * L_, 0.08, 0.8))
        a.part(n, q, col=c, made="wood", spec=["burst", 2.0, 20, [5, 1, 1]])
    a.part("Finish", [cyl(0.06, 2.9, (L_ - 0.25, s * 2.35, 1.35), BAM, verts=8) for s in (-1, 1)] + [bx(L_ - 0.32, L_ - 0.18, -2.4, 2.4, 2.2, 2.85, CREAM, bevel=0.02)] + [words("FINISH", (L_ - 0.17, 0, 2.42), 0.4, RED, face=(1, 0)), words("FINISH", (L_ - 0.33, 0, 2.42), 0.4, RED, face=(-1, 0))], col=[(L_ - 0.25, s * 2.35, 1.3, 0.14, 0.14, 2.6) for s in (-1, 1)] + [(L_ - 0.25, 0, 2.52, 0.16, 4.8, 0.66)], made="wood", spec=["topple", 2.0, 35])
    a.part("Start", [cyl(0.05, 1.5, (-L_ + 0.1, s * 2.35, 0.7), BAM, verts=8) for s in (-1, 1)] + [bx(-L_ + 0.04, -L_ + 0.16, -2.3, 2.3, 1.15, 1.45, RED, bevel=0.02), words("START (NO RUSH)", (-L_ + 0.17, 0, 1.22), 0.2, CREAM, face=(1, 0)), words("START (NO RUSH)", (-L_ + 0.03, 0, 1.22), 0.2, CREAM, face=(-1, 0))], col=[(-L_ + 0.1, 0, 1.3, 0.14, 4.7, 0.3)], made="wood", spec=["topple", 2.0, 20])
    board(a, "Board", -2.0, -3.6, [("TORTOISE DERBY", 0.36, RED), ("1  EXPRESS DELIVERY", 0.2, INK), ("2  SAME DAY (NOT TODAY)", 0.2, INK), ("3  HANDLE WITH CARE", 0.2, INK), ("4  LOST IN TRANSIT", 0.2, INK), ("RECORD: 2 MIN 40. HE FELL.", 0.16, RED)], 4.0, 2.2, 0.8, spec=["topple", 2.0, 50])
    pod = [bx(8.0, 8.8, -0.45, 0.45, 0.0, 0.62, CREAM, bevel=0.02), bx(8.0, 8.8, 0.45, 1.35, 0.0, 0.42, CREAM, bevel=0.02), bx(8.0, 8.8, -1.35, -0.45, 0.0, 0.26, CREAM, bevel=0.02), words("1", (7.99, 0, 0.18), 0.36, RED, face=(-1, 0)), words("2", (7.99, 0.9, 0.1), 0.28, INK, face=(-1, 0)), words("3", (7.99, -0.9, 0.05), 0.2, INK, face=(-1, 0))]
    a.part("Podium", pod, col=[(8.4, 0, 0.31, 0.8, 0.9, 0.62), (8.4, 0.9, 0.21, 0.8, 0.9, 0.42), (8.4, -0.9, 0.13, 0.8, 0.9, 0.26)], made="wood", spec=["burst", 3.0, 60, [1, 3, 1]])
    for i, (x, k, p) in enumerate(((-4.6, "ped_grandpa", "sleep:0.47"), (-1.4, "ped_granny|ped_grandpa", "slouch|coffee:0.47"), (2.2, "ped_tourist|ped_lady", "phone|sit:0.47"))):
        a.spot("p:bench", x, 4.0, 0.0, (0, -1))
        a.spot("sit:%s:%s" % (k, p), x + 0.4, 4.0, 0.0, (0, -1))
    a.spot("who:ped_kid|ped_girl:cheer", 3.9, 3.2, 0.0, (0.2, -1))
    a.spot("who:ped_punk|ped_student:cheer|wave", 4.8, 3.3, 0.0, (0.1, -1))
    a.spot("who:ped_business:phone|clipboard", 6.9, 3.4, 0.0, (-0.6, -1))
    a.spot("who:ped_steward|ped_teacher:wave", -6.9, 1.6, 0.0, (1, -0.5))
    a.save()


def rs_tortoise():
    """One of the athletes: it looks along +y. Its number isn't on it: it slept through that."""
    a = Arch("rs_tortoise")
    SH, SH2, SK = F("#6B5A34", 0.6), F("#8A7743", 0.6), F("#9C9A6A", 0.8)
    o = [ball(0.36, (0, 0, 0.2), SH, sx=0.86, sy=1.12, sz=0.86, seg=16, rings=10), ring(0.27, 0.36, 0.14, 0.2, SH2, n=16)]
    for i in range(6):
        t = i * math.pi / 3
        o.append(ball(0.12, (0.19 * math.cos(t), 0.25 * math.sin(t), 0.39), SH2, sz=0.35, seg=6, rings=4))
    o += [ball(0.13, (0, 0, 0.48), SH2, sz=0.35, seg=6, rings=4), tube([(0, 0.3, 0.16), (0, 0.48, 0.24)], 0.055, SK, n=7), ball(0.085, (0, 0.55, 0.27), SK, sy=1.25, seg=9, rings=6), ball(0.05, (0, -0.42, 0.13), SK, sy=1.8, seg=6, rings=4)]
    o += [ball(0.016, (s * 0.06, 0.6, 0.3), DARK, seg=6, rings=4) for s in (-1, 1)] + [ball(0.08, (sx * 0.25, sy, 0.08), SK, sz=1.1, seg=7, rings=5) for sx in (-1, 1) for sy in (-0.24, 0.24)]
    a.part("Tortoise", o, col=[(0, 0, 0.25, 0.6, 0.8, 0.5)], made="wood", spec=["shove", 1.5, 40])
    a.save()


def rs_low():
    """Under the way in to the runway."""
    a = Arch("rs_low")
    board(a, "Low", 0.0, 0.0, [("CAUTION: LOW PLANES", 0.3, RED), ("HOLD ON TO YOUR TOWEL", 0.2, INK), ("HAIR DRYING: FREE", 0.2, INK)], 3.4, 1.15, 0.8, m=F("#FFD54A", 0.6), spec=["topple", 2.0, 30])
    a.save()


def rs_help():
    """HELP, in coconuts, for whoever flies over; and what it's about. The writing's read from -y (its feet)."""
    a = Arch("rs_help")
    GL = {"H": [((0, 0), (0, 2)), ((1, 0), (1, 2)), ((0, 1), (1, 1))], "E": [((0, 0), (0, 2)), ((0, 2), (1, 2)), ((0, 1), (0.8, 1)), ((0, 0), (1, 0))], "L": [((0, 0), (0, 2)), ((0, 0), (1, 0))], "P": [((0, 0), (0, 2)), ((0, 2), (0.9, 2)), ((0.9, 2), (1, 1.5)), ((1, 1.5), (0.9, 1)), ((0.9, 1), (0, 1))]}
    o = []
    for i, ch in enumerate("HELP"):
        seen = set()
        for (x0, y0), (x1, y1) in GL[ch]:
            n = max(1, int(round(math.hypot(x1 - x0, y1 - y0) * 1.5 / 0.3)))
            for k in range(n + 1):
                x, y = x0 + (x1 - x0) * k / n, y0 + (y1 - y0) * k / n
                q = (round(x, 1), round(y, 1))
                if q in seen:
                    continue
                seen.add(q)
                o.append(ball(0.14, ((-3.6 + i * 2.0 + x * 1.3), y * 1.5, 0.09), NUT, seg=8, rings=6))
    a.part("Help", o, ghost=True, fixed=True)
    S2 = [beam((3.2, 5.2, 0.0), (3.2, 5.2, 2.1), 0.1, GREY), beam((6.4, 5.4, 0.0), (6.4, 5.4, 2.2), 0.1, GREY), beam((3.3, 7.6, 0.0), (3.3, 7.6, 1.4), 0.1, GREY), beam((6.3, 7.6, 0.0), (6.3, 7.6, 1.5), 0.1, GREY), beam((3.0, 5.2, 2.1), (6.6, 5.4, 2.2), 0.1, GREY), beam((3.0, 7.6, 1.4), (6.6, 7.6, 1.5), 0.1, GREY)]
    slab = raw([(2.8, 4.8, 2.3), (6.8, 5.0, 2.4), (6.8, 8.0, 1.5), (2.8, 8.0, 1.4), (2.8, 4.8, 2.1), (6.8, 5.0, 2.2), (6.8, 8.0, 1.3), (2.8, 8.0, 1.2)], [(0, 1, 2, 3), (7, 6, 5, 4), (0, 4, 5, 1), (1, 5, 6, 2), (2, 6, 7, 3), (3, 7, 4, 0)], THATCH, "Lid")
    a.part("Hut", S2 + [slab], col=[(3.2, 5.2, 1.05, 0.14, 0.14, 2.1), (6.4, 5.4, 1.1, 0.14, 0.14, 2.2), (3.3, 7.6, 0.7, 0.14, 0.14, 1.4), (6.3, 7.6, 0.7, 0.14, 0.14, 1.4), (4.8, 6.4, 1.85, 4.0, 3.2, 0.2, (rad(-16), 0, 0))], made="wood", spec=["burst", 3.0, 140, [3, 2, 2]])
    # reception is what it's about
    a.part("Dish", [cyl(0.05, 2.6, (7.6, 5.6, 1.3), STEEL, verts=8)] + moved([lathe_shell([(0.0, 0.0), (0.35, 0.05), (0.7, 0.2), (0.72, 0.23), (0.35, 0.08), (0.0, 0.03)], WHITE, steps=20), cyl(0.015, 0.6, (0, 0, 0.3), DARK, verts=5), ball(0.05, (0, 0, 0.6), RED, seg=7, rings=5)], Matrix.Translation((7.6, 5.6, 2.6)) @ Matrix.Rotation(rad(48), 4, "X")), col=[(7.6, 5.6, 1.3, 0.12, 0.12, 2.6), (7.6, 5.4, 2.8, 1.2, 0.7, 1.0)], made="metal", spec=["topple", 2.0, 20])
    board(a, "Wifi", 0.2, 5.0, [("SEND WIFI", 0.4, RED), ("DAY 4,312", 0.2, INK), ("(FOOD'S FINE, THANKS)", 0.14, INK)], 2.5, 1.0, 0.6, m=CREAM, face=-1)
    a.spot("p:armchair", 4.8, 6.4, 0.0, (0, -1))
    a.spot("sit:ped_grandpa:phone|slouch:0.46", 4.8, 6.3, 0.0, (0, -1))
    a.spot("p:drinks_fridge", 3.7, 7.0, 0.0, (0.3, -1))
    a.spot("p:suitcase", 6.0, 5.8, 0.0, (0, -1))
    a.save()


ALL = {f.__name__: f for f in (rs_walk, rs_arch, rs_side, rs_cross, rs_torch, rs_villa_a, rs_villa_b, rs_villa_c, rs_villa_d, rs_villa_e, rs_bar, rs_flamingo, rs_donut, rs_beds, rs_rules, rs_hammock, rs_desk, rs_castle, rs_bounce, rs_derby, rs_tortoise, rs_low, rs_help)}

if __name__ == "__main__":
    main(ALL)
