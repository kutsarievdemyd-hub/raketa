"""Where the ship puts in at the two islands that had no harbour: a landing in the snow, and the way in to LAVALAND
(see arch_kit.py, and make_hills.py for how the spots' names are read). Both: ashore at y = 0, the boat's side at y = 50.

    cd pivot-game/tools; ONLY=hp_snow blender -b --python make_piers.py
"""
import math
import os
import sys

import bpy

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from arch_kit import *  # noqa: E402,F401,F403
from make_models import finish  # noqa: E402
from make_country import (CHROME, CONC, DARK, DARKWOOD, INK, STEEL, STONE, WHITE, YEL)  # noqa: E402,F401
from make_hills import BLACK, WARM, Villa  # noqa: E402,F401
from make_shore import BLUE, DECKB, GREYB, PINK, RED, SUN, TEAL  # noqa: E402,F401


def cone(r1, r2, h, at, m, rot=(0, 0, 0), verts=8):
    return cyl(r1, h, at, m, rot=rot, verts=verts, r2=r2)


LONG, HEAD, HALF, WIDE = 50.0, 36.0, 4.0, 19.0
SNOW = T("snow", 3.0, "#F6FAFF", rough=0.9)
ICE = F("#D3ECFA", 0.12)
BASALT = T("basalt", 2.4, "#8D8580", grime=0.4)
BAMBOO = F("#D9B45A", 0.5)
THATCH = T("thatch", 1.6, "#D8B36A")
FLAME = L("#FFB347", 5.0, "#FFB347")
LAVA = L("#FF5A1F", 3.0, "#F0502A")
RUST = F("#8A5238", 0.85, 0.2)


def tyre(R, r, at, m, rot=(0, 0, 0)):
    """A ring of few corners (the kit's own has a thousand)."""
    bpy.ops.mesh.primitive_torus_add(major_radius=R, minor_radius=r, major_segments=14, minor_segments=7, location=at, rotation=rot)
    return finish(bpy.context.object, m, name="Ring")


def deck(v, top, side, pile, line, stone=False):
    """The way out and the landing at its end, on piles; what's painted for the cargo."""
    o = [bx(-HALF, HALF, -2.0, HEAD, -0.42, 0.0, top), bx(-WIDE, WIDE, HEAD, LONG, -0.42, 0.0, top)]
    for x0, x1, y0, y1 in ((-HALF - 0.12, -HALF, -2.0, HEAD), (HALF, HALF + 0.12, -2.0, HEAD), (-WIDE - 0.12, -WIDE, HEAD, LONG), (WIDE, WIDE + 0.12, HEAD, LONG),
                           (-WIDE - 0.12, WIDE + 0.12, LONG, LONG + 0.12), (-WIDE - 0.12, -HALF - 0.12, HEAD - 0.12, HEAD), (HALF + 0.12, WIDE + 0.12, HEAD - 0.12, HEAD)):
        o.append(bx(x0, x1, y0, y1, -0.62, 0.02, side))
    c = [(0, HEAD / 2 - 1.0, -0.21, HALF * 2, HEAD + 2.0, 0.42), (0, (HEAD + LONG) / 2, -0.21, WIDE * 2, LONG - HEAD, 0.42)]
    n = 0
    for y in [6.0 + k * 7.5 for k in range(4)] + [HEAD + 1.6, LONG - 6.8, LONG - 1.4]:
        w = HALF if y < HEAD else WIDE
        xs = (-1, 1) if y < HEAD else (-1, -0.5, 0, 0.5, 1)
        for x in xs:
            px = x * (w - 0.7)
            if stone:
                o.append(cyl(0.62, 9.4, (px, y, -5.1), pile, verts=6))
            else:
                o.append(cyl(0.24, 9.4, (px, y, -5.1), pile, verts=9))
                o.append(cyl(0.27, 0.5, (px, y, -1.1), ICE, verts=9))
            c.append((px, y, -5.1, 0.6, 0.6, 9.4))
            n += 1
        o.append(bx(-w + 0.2, w - 0.2, y - 0.2, y + 0.2, -0.8, -0.42, side))
        if not stone:
            o += [beam((-w + 0.7, y, -0.8), (-w + 3.6, y, -3.2), 0.16, side), beam((w - 0.7, y, -0.8), (w - 3.6, y, -3.2), 0.16, side)]
    v.part("Deck", o, col=c, fixed=True)
    # the bay: what's to go, and what's come
    b = [(-7.0, 7.0, 38.6, 38.75), (-7.0, 7.0, 47.35, 47.5), (-7.0, -6.85, 38.6, 47.5), (6.85, 7.0, 38.6, 47.5)]
    v.part("Lines", [bx(q[0], q[1], q[2], q[3], -0.01, 0.008, line) for q in b], fixed=True)
    # tyres over the side, bollards to tie up to
    for x in (-15.0, -9.0, -3.0, 3.0, 9.0, 15.0):
        t = tyre(0.42, 0.16, (x, LONG + 0.3, -0.62), BLACK, rot=(math.pi / 2, 0, 0))
        v.part(v.new("Tyre"), [t], col=[(x, LONG + 0.3, -0.62, 1.1, 0.34, 1.1)], made="wood", spec=["burst", 4.0, 14])
    for x in (-16.5, -7.6, 7.6, 16.5):
        v.part(v.new("Bollard"), [cyl(0.17, 0.5, (x, LONG - 0.6, 0.25), BLACK, verts=12), cyl(0.27, 0.12, (x, LONG - 0.6, 0.55), BLACK, verts=12), beam((x - 0.42, LONG - 0.6, 0.42), (x + 0.42, LONG - 0.6, 0.42), 0.12, BLACK)],
               col=[(x, LONG - 0.6, 0.3, 0.8, 0.5, 0.62)], made="metal", spec=["topple", 8.0, 220])


def hp_snow():
    """NUMB TOE LANDING. The boat comes when the ice lets it."""
    v = Villa("hp_snow", T("planks", 2.4, "#8E3B34", grime=0.5), WHITE, thick=0.16)
    deck(v, GREYB, DARKWOOD, DARKWOOD, F("#E9C46A", 0.7))
    # snow that nobody has swept off the edges
    o = []
    for i, (x, y, r, s) in enumerate(((-3.4, 3.0, 0.9, 2.2), (3.5, 9.5, 0.8, 3.0), (-3.5, 17.0, 0.7, 2.6), (3.4, 24.0, 0.8, 2.4), (-3.5, 31.0, 0.7, 2.8), (-18.0, 41.0, 1.3, 2.2), (17.9, 38.0, 1.4, 1.5), (13.0, 36.8, 2.4, 0.9), (-13.5, 36.9, 2.2, 0.9))):
        o.append(sphere(1.0, (x, y, -0.02), SNOW, scale=(r, s, 0.24 + 0.05 * (i % 3)), segs=14, rings=8))
    v.part("Drifts", o, fixed=True)
    # the hut: who's here, when it goes, tea
    x0, x1, y0, y1, H = -17.6, -12.2, 36.9, 41.3, 2.6
    g = v.walls("G", (x0, x1, y0, y1), 0.0, H, [("f", -15.7, -14.7, 0.0, 2.1, "d"), ("f", -14.1, -12.8, 0.9, 2.0, "w", 2, 1), ("l", 37.9, 40.2, 0.9, 2.0, "w", 2, 1)])
    v.part("Floor", [bx(x0, x1, y0, y1, 0.0, 0.03, DECKB)], fixed=True)
    prof = [(y0 - 0.5, H - 0.1), ((y0 + y1) / 2, H + 1.7), (y1 + 0.7, H - 0.1)]
    v.part("Roof", [prism(prof + [(a, b - 0.12) for a, b in prof][::-1], "x", x0 - 0.4, x1 + 0.4, DARKWOOD, "R"), prism([(a, b + 0.24) for a, b in prof] + [(a, b + 0.01) for a, b in prof][::-1], "x", x0 - 0.5, x1 + 0.5, SNOW, "S")]
           + [prism([(y0 + 0.1, H), ((y0 + y1) / 2, H + 1.55), (y1 - 0.1, H)], "x", q - 0.06, q + 0.06, v.skin, "E") for q in (x0 + 0.08, x1 - 0.08)]
           + [cone(0.05, 0.0, 0.3 + 0.12 * (k % 3), (x0 + 0.1 + k * 0.42, y1 + 0.62, H - 0.36), ICE, rot=(math.pi, 0, 0)) for k in range(13)],
           col=[((x0 + x1) / 2, (y0 + y1) / 2, H + 0.7, x1 - x0 + 0.8, 3.0, 1.4)], made="wood", on=g, spec=["burst", 4.0, 420, [4, 2, 1]])
    v.part("Sign", [bx(x0 + 0.5, x1 - 0.5, y1 + 0.32, y1 + 0.4, 2.22, 2.86, F("#24456B", 0.5)), words("NUMB TOE LANDING", ((x0 + x1) / 2, y1 + 0.415, 2.6), 0.3, WHITE), words("POPULATION: SHIVERING", ((x0 + x1) / 2, y1 + 0.415, 2.34), 0.15, YEL)], on=g, made="wood")
    v.part("Bench", [bx(-17.2, -15.2, 37.1, 37.6, 0.42, 0.5, DECKB), bx(-17.1, -17.0, 37.1, 37.6, 0, 0.42, DARKWOOD), bx(-15.4, -15.3, 37.1, 37.6, 0, 0.42, DARKWOOD)], col=[(-16.2, 37.35, 0.25, 2.0, 0.5, 0.5)], made="wood")
    v.part("Stove", [cyl(0.28, 0.8, (-13.0, 37.6, 0.42), BLACK, verts=14), cyl(0.08, 3.9, (-13.0, 37.6, 2.7), BLACK, verts=9), bx(-13.16, -12.84, 37.86, 37.9, 0.3, 0.55, LAVA)], col=[(-13.0, 37.6, 0.45, 0.6, 0.6, 0.9)], made="metal", spec=["topple", 4.0, 60])
    v.light(-14.6, 39.2, 2.1, "#FFD9A0", 1.1, 7.0)
    # a hand crane, older than the ice
    cx, cy = 13.6, 44.0
    v.part("Mast", [cyl(0.9, 0.3, (cx, cy, 0.15), DARKWOOD, verts=16), bx(cx - 0.18, cx + 0.18, cy - 0.18, cy + 0.18, 0.3, 5.2, DARKWOOD), cyl(0.26, 0.2, (cx, cy, 3.6), RUST, verts=12), cyl(0.26, 0.2, (cx, cy, 1.0), RUST, verts=12)], col=[(cx, cy, 0.15, 1.7, 1.7, 0.3), (cx, cy, 2.7, 0.4, 0.4, 5.0)], made="wood", spec=["topple", 6.0, 320])
    v.part("Jib", [beam((cx, cy, 1.4), (cx - 1.0, cy + 4.4, 5.6), 0.24, DARKWOOD), beam((cx, cy, 5.1), (cx - 1.0, cy + 4.4, 5.6), 0.05, STEEL), beam((cx - 1.0, cy + 4.4, 5.6), (cx - 1.0, cy + 4.4, 2.4), 0.03, BLACK), cyl(0.18, 0.12, (cx - 1.0, cy + 4.4, 5.6), RUST, verts=12, rot=(math.pi / 2, 0, 0)), tyre(0.13, 0.035, (cx - 1.0, cy + 4.4, 2.25), RUST, rot=(math.pi / 2, 0, 0)),
                  cyl(0.24, 0.5, (cx + 0.1, cy - 0.45, 1.3), RUST, verts=14, rot=(0, math.pi / 2, 0)), beam((cx + 0.4, cy - 0.45, 1.3), (cx + 0.4, cy - 0.85, 1.55), 0.05, RUST)],
           col=[(cx - 0.5, cy + 2.2, 3.5, 0.6, 2.0, 2.4)], made="wood", on=["Mast"], spec=["burst", 4.0, 120, [1, 3, 1]])
    # fish, in the one place that needs no fridge
    for i, (x, y, k) in enumerate(((9.6, 38.6, 3), (10.9, 38.5, 2), (9.9, 40.0, 1), (17.4, 42.4, 2))):
        for j in range(k):
            z = 0.36 * j
            q = [bx(x - 0.5, x + 0.5, y - 0.34, y + 0.34, z, z + 0.05, DECKB)]
            q += [bx(x - 0.5, x + 0.5, y + s * 0.32 - 0.02, y + s * 0.32 + 0.02, z + a, z + a + 0.12, DECKB) for s in (-1, 1) for a in (0.04, 0.2)] + [bx(x + s * 0.48 - 0.02, x + s * 0.48 + 0.02, y - 0.34, y + 0.34, z + 0.04, z + 0.32, DECKB) for s in (-1, 1)]
            if j == k - 1:
                for f in range(5):
                    q.append(sphere(0.1, (x - 0.34 + f * 0.17, y, z + 0.27), F(["#9FB8C8", "#7E9BB0", "#C7D3DA"][f % 3], 0.25, 0.3), scale=(0.7, 2.6, 0.7), rot=(0, 0, 0.3 * (f - 2)), segs=9, rings=6))
            v.part("Crate%d_%d" % (i, j), q, col=[(x, y, z + 0.17, 1.0, 0.68, 0.34)], made="wood", on=["Crate%d_%d" % (i, j - 1)] if j else None, spec=["burst", 2.5, 14])
    # lamps along the way out, a rope between them
    for i, y in enumerate((2.0, 13.0, 24.0, 35.0)):
        for s in (-1, 1):
            x = s * 3.7
            v.part("Lamp%d%s" % (i, "ab"[s > 0]), [bx(x - 0.07, x + 0.07, y - 0.07, y + 0.07, 0, 2.6, DARKWOOD), bx(x - 0.05 - 0.4 * (s > 0), x + 0.05 + 0.4 * (s < 0), y - 0.05, y + 0.05, 2.45, 2.55, DARKWOOD), cyl(0.12, 0.26, (x - s * 0.38, y, 2.24), WARM, verts=10), cone(0.2, 0.02, 0.14, (x - s * 0.38, y, 2.44), RED, verts=12)],
                   col=[(x, y, 1.3, 0.16, 0.16, 2.6)], made="wood", spec=["topple", 3.0, 26])
            if i % 2 == 0:
                v.light(x - s * 0.38, y, 2.1, "#FFD9A0", 1.0, 8.0, night=True)
            if i < 3:
                pts = [(x, y + 11.0 * k / 6, 1.1 - 0.35 * math.sin(math.pi * k / 6)) for k in range(7)]
                v.part("Rope%d%s" % (i, "ab"[s > 0]), [beam(a, b, 0.045, F("#C8B07A", 0.9)) for a, b in zip(pts, pts[1:])], on=["Lamp%d%s" % (i, "ab"[s > 0]), "Lamp%d%s" % (i + 1, "ab"[s > 0])], col=[(x, y + 5.5, 0.9, 0.06, 10.6, 0.25)], made="wood", spec=["burst", 1.0, 5])
    # for those who arrive (they read it coming off the boat)
    v.part("Board", [bx(-8.1, -7.9, 36.6, 36.75, 0, 2.6, DARKWOOD), bx(-11.1, -10.9, 36.6, 36.75, 0, 2.6, DARKWOOD), bx(-11.4, -7.6, 36.72, 36.8, 1.2, 2.7, DECKB), words("WELCOME", (-9.5, 36.82, 2.4), 0.3, RED), words("YOU ARE NOW AS COLD", (-9.5, 36.82, 2.08), 0.17, INK), words("AS YOU LOOK", (-9.5, 36.82, 1.84), 0.17, INK), words("last boat: probably", (-9.5, 36.82, 1.48), 0.14, BLUE), bx(-11.5, -7.5, 36.58, 36.86, 2.7, 2.82, SNOW)],
           col=[(-9.5, 36.76, 1.4, 3.8, 0.16, 2.8)], made="wood", spec=["topple", 3.0, 60])
    # a snowman, waiting for the boat since November
    v.part("Snowman", [sphere(0.52, (5.6, 37.6, 0.45), SNOW, segs=16, rings=10), sphere(0.38, (5.6, 37.6, 1.15), SNOW, segs=14, rings=9), sphere(0.26, (5.6, 37.6, 1.68), SNOW, segs=14, rings=9), cone(0.05, 0.0, 0.32, (5.6, 37.98, 1.68), F("#F08A24", 0.6), rot=(-math.pi / 2, 0, 0), verts=8), cyl(0.3, 0.03, (5.6, 37.6, 1.9), BLUE, verts=14), cyl(0.2, 0.26, (5.6, 37.6, 2.03), BLUE, verts=14)]
           + [sphere(0.035, (5.6 + d * 0.09, 37.83, 1.76), BLACK, segs=7, rings=5) for d in (-1, 1)] + [beam((5.6 + d * 0.3, 37.6, 1.2), (5.6 + d * 0.95, 37.75, 1.55), 0.04, DARKWOOD) for d in (-1, 1)] + [box((0.5, 0.3, 0.36), (6.5, 37.9, 0.18), RED, bevel=0.03)], col=[(5.6, 37.6, 1.0, 0.9, 0.9, 2.0), (6.5, 37.9, 0.18, 0.5, 0.3, 0.36)], made="wood", spec=["burst", 2.5, 60, [2, 2, 3]])
    v.put("who:ped_woolly|ped_fisher:cross|phone", -15.2, 42.6, 0.0, (0, 1))
    v.put("who:ped_fisher:cross", 12.3, 41.6, 0.0, (0, 1))
    v.save()


def torch(v, x, y, h=2.6, n="Torch", light=False):
    v.part(v.new(n), [cyl(0.07, h, (x, y, h / 2), BAMBOO, verts=8)] + [cyl(0.085, 0.04, (x, y, z), F("#9C7A2E", 0.6), verts=8) for z in (0.6, 1.2, 1.8)] + [cone(0.09, 0.2, 0.34, (x, y, h + 0.12), DARKWOOD, verts=9), cone(0.14, 0.0, 0.5, (x, y, h + 0.5), FLAME, verts=8), cone(0.08, 0.0, 0.3, (x + 0.07, y + 0.04, h + 0.42), LAVA, verts=6)],
           col=[(x, y, h / 2, 0.16, 0.16, h)], made="wood", spec=["topple", 3.0, 22])
    if light:
        v.light(x, y, h + 0.7, "#FF9A3D", 1.4, 9.0, night=True)


def hp_lava():
    """LAVALAND by sea. What it says on the arch is what the lawyers left of it."""
    v = Villa("hp_lava", BAMBOO, thick=0.12)
    deck(v, BASALT, F("#4A4440", 0.8), T("basalt", 2.0, "#6A625E", grime=0.5), F("#F2C230", 0.7), stone=True)
    # cracks that glow: painted, says the park
    o = []
    for k, (x, y, a, n) in enumerate(((-2.2, 6.0, 0.5, 5), (1.6, 15.0, 2.2, 6), (-1.4, 26.0, 0.9, 5), (11.0, 41.0, 0.3, 7), (-12.0, 45.0, 2.8, 7), (15.4, 47.0, 1.8, 4))):
        for i in range(n):
            b = a + 0.7 * math.sin(i * 2.1 + k)
            q = (x + 0.75 * math.cos(b), y + 0.75 * math.sin(b))
            if abs(q[0]) < (HALF - 0.3 if y < HEAD else WIDE - 0.4) and q[1] < LONG - 0.4:
                nx, ny, w = -math.sin(b) * 0.05, math.cos(b) * 0.05, 1.0 - i / (n + 1)
                o.append(raw([(x - nx * w, y - ny * w, 0.012), (q[0] - nx * w, q[1] - ny * w, 0.012), (q[0] + nx * w, q[1] + ny * w, 0.012), (x + nx * w, y + ny * w, 0.012)], [(0, 1, 2, 3)], LAVA, "Crack", out=False))
                if o[-1].data.polygons[0].normal.z < 0:
                    o[-1].data.flip_normals()
            x, y = q
    v.part("Cracks", o, fixed=True)
    # the way in: two heads of stone with a sign between their teeth
    for s, n in ((-1, "HeadL"), (1, "HeadR")):
        x, y = s * 4.9, 37.0
        v.part(n, [bx(x - 1.0, x + 1.0, y - 0.9, y + 0.9, -0.4, 4.6, BASALT, bevel=0.14), bx(x - 1.15, x + 1.15, y + 0.6, y + 1.25, 3.1, 3.6, BASALT, bevel=0.1), bx(x - 0.24, x + 0.24, y + 0.7, y + 1.5, 1.95, 3.1, BASALT, bevel=0.08), bx(x - 1.25, x + 1.25, y - 1.1, y + 1.1, 4.5, 4.9, BASALT, bevel=0.1), bx(x - 0.8, x + 0.8, y + 0.88, y + 0.96, 0.75, 1.45, LAVA)]
               + [bx(x + d * 0.6 - 0.24, x + d * 0.6 + 0.24, y + 0.88, y + 0.97, 2.55, 2.95, LAVA) for d in (-1, 1)] + [bx(x - 0.8 + k * 0.4, x - 0.8 + k * 0.4 + 0.24, y + 0.9, y + 1.02, 0.75 + 0.42 * (k % 2), 1.03 + 0.42 * (k % 2), F("#E9DEC6", 0.6)) for k in range(4)],
               col=[(x, y, 2.3, 2.1, 2.0, 5.0)], made="stone", spec=["burst", 7.0, 5200, [1, 1, 3]])
        torch(v, s * 7.6, 37.6, light=True)
    v.part("Arch", [bx(-5.6, 5.6, 36.8, 37.2, 5.0, 6.7, F("#5A2A1C", 0.6), bevel=0.08), bx(-5.75, 5.75, 36.75, 37.25, 4.86, 5.0, SUN), bx(-5.75, 5.75, 36.75, 37.25, 6.7, 6.84, SUN), letters("LAVALAND", (0, 37.22, 6.02), 1.0, FLAME, extrude=0.06), words("NOW WITH 30% LESS LAVA", (0, 37.225, 5.24), 0.34, YEL),
                    letters("GOODBYE!", (0, 36.78, 6.02), 1.0, FLAME, face=(0, -1), extrude=0.06), words("WE'LL MELT WITHOUT YOU", (0, 36.775, 5.24), 0.34, YEL, face=(0, -1))]
           + [cone(0.32, 0.0, 0.9 + 0.35 * math.sin(k * 1.7), (-5.0 + k * 1.25, 37.0, 7.2), [LAVA, FLAME][k % 2], verts=7) for k in range(9)], col=[(0, 37.0, 5.85, 11.4, 0.5, 2.0)], made="wood", on=["HeadL", "HeadR"], spec=["burst", 4.0, 380, [5, 1, 1]])
    v.light(0.0, 38.5, 5.6, "#FF9A3D", 2.0, 12.0, night=True)
    # tickets: a hut under palm leaves
    x0, x1, y0, y1, H = 11.6, 15.6, 37.2, 40.4, 2.5
    v.part("Booth", [bx(x0, x1, y1 - 0.1, y1, 0, 1.0, BAMBOO), bx(x0, x0 + 0.1, y0, y1, 0, 1.0, BAMBOO), bx(x1 - 0.1, x1, y0, y1, 0, 1.0, BAMBOO), bx(x0 - 0.1, x1 + 0.1, y1 - 0.25, y1 + 0.35, 1.0, 1.08, DARKWOOD)]
           + [cyl(0.05, 1.0, (x0 + 0.1 + k * 0.2, y1 + 0.04, 0.5), F(["#D9B45A", "#C99F42"][k % 2], 0.5), verts=6) for k in range(20)] + [bx(x - 0.07, x + 0.07, y - 0.07, y + 0.07, 0, H, DARKWOOD) for x in (x0, x1) for y in (y0, y1)],
           col=[((x0 + x1) / 2, y1 - 0.05, 0.54, x1 - x0, 0.3, 1.08), (x0, (y0 + y1) / 2, 0.5, 0.12, y1 - y0, 1.0), (x1, (y0 + y1) / 2, 0.5, 0.12, y1 - y0, 1.0)], made="wood", spec=["burst", 3.0, 120, [3, 2, 1]])
    mx, my = (x0 + x1) / 2, (y0 + y1) / 2
    r = [(x0 - 0.7, y0 - 0.7), (x1 + 0.7, y0 - 0.7), (x1 + 0.7, y1 + 0.8), (x0 - 0.7, y1 + 0.8)]
    v.part("Thatch", [raw([(a, b, H - 0.12) for a, b in r] + [(mx, my, H + 1.7)], [(3, 2, 1, 0), (0, 1, 4), (1, 2, 4), (2, 3, 4), (3, 0, 4)], THATCH, "Hat"), sphere(0.16, (mx, my, H + 1.72), FLAME, segs=9, rings=6)], col=[(mx, my, H + 0.45, 4.2, 3.6, 1.0)], made="wood", on=["Booth"], spec=["burst", 3.0, 90, [2, 2, 1]])
    v.part("Tickets", [bx(x0 + 0.3, x1 - 0.3, y1 + 0.05, y1 + 0.12, 2.0, 2.5, F("#FFF3D6", 0.7)), words("TICKETS", (mx, y1 + 0.135, 2.28), 0.26, RED), words("REFUNDS: SEE VOLCANO", (mx, y1 + 0.135, 2.08), 0.13, INK)], on=["Thatch"], made="wood")
    # how tall, how brave
    v.part("Ruler", [bx(-9.9, -9.1, 37.2, 37.3, 0, 2.5, F("#FFF3D6", 0.7)), bx(-9.95, -9.05, 37.15, 37.32, 2.5, 2.6, RED), words("YOU MUST BE", (-9.5, 37.315, 2.26), 0.13, INK), words("THIS BRAVE", (-9.5, 37.315, 2.06), 0.14, RED), beam((-9.1, 37.3, 1.4), (-8.6, 37.3, 1.4), 0.07, RED)] + [bx(-9.9, -9.7 + 0.1 * (k % 2), 37.3, 37.315, 0.2 + 0.2 * k, 0.225 + 0.2 * k, INK) for k in range(8)], col=[(-9.5, 37.25, 1.3, 0.85, 0.14, 2.6)], made="wood", spec=["topple", 3.0, 30])
    # a crane in the shape of a dinosaur (the budget stretched to one)
    cx, cy = -14.6, 43.6
    GRN, BEL = F("#4E9A4B", 0.6), F("#D8E2A0", 0.6)
    v.part("Dino", [sphere(1.25, (cx, cy, 1.55), GRN, segs=18, rings=11)] + [cyl(0.3, 1.1, (cx + a * 0.7, cy + b * 0.6, 0.5), GRN, verts=10) for a in (-1, 1) for b in (-1, 1)] + [beam((cx, cy + 0.7, 2.0), (cx + 0.1, cy + 2.2, 4.4), 0.62, GRN), beam((cx + 0.1, cy + 2.2, 4.4), (cx + 0.2, cy + 4.4, 5.2), 0.5, GRN), sphere(0.5, (cx + 0.2, cy + 4.7, 5.25), GRN, segs=12, rings=8), box((0.6, 0.9, 0.3), (cx + 0.2, cy + 5.2, 5.1), GRN, bevel=0.1), beam((cx, cy - 0.9, 1.5), (cx - 0.3, cy - 2.6, 0.6), 0.4, GRN), beam((cx + 0.2, cy + 5.3, 5.0), (cx + 0.2, cy + 5.3, 2.6), 0.035, BLACK), tyre(0.13, 0.035, (cx + 0.2, cy + 5.3, 2.45), STEEL, rot=(math.pi / 2, 0, 0))]
           + [sphere(0.11, (cx + 0.2 + d * 0.4, cy + 4.95, 5.45), WHITE, segs=9, rings=6) for d in (-1, 1)] + [sphere(0.055, (cx + 0.2 + d * 0.47, cy + 5.02, 5.47), BLACK, segs=7, rings=5) for d in (-1, 1)] + [cone(0.2, 0.0, 0.42, (cx, cy - 0.9 + 0.42 * k, 2.72 - 0.12 * abs(k - 2)), SUN, verts=6) for k in range(5)],
           col=[(cx, cy, 1.3, 2.2, 2.4, 2.6), (cx + 0.05, cy + 1.5, 3.2, 0.7, 1.5, 2.4), (cx + 0.2, cy + 3.6, 5.0, 0.8, 3.2, 0.8)], made="wood", spec=["topple", 6.0, 640])
    v.part("DinoSign", [bx(cx - 1.0, cx + 1.0, cy + 1.36, cy + 1.42, 0.95, 1.55, F("#FFF3D6", 0.7)), words("CRANEOSAURUS", (cx, cy + 1.435, 1.32), 0.2, RED), words("lifts 2 tons. sulks.", (cx, cy + 1.435, 1.08), 0.13, INK)], on=["Dino"], made="wood")
    # torches and rails of bamboo on the way out
    for i, y in enumerate((3.0, 13.0, 23.0)):
        for s in (-1, 1):
            torch(v, s * 3.65, y, 2.2, light=i % 2 == 0 and s > 0)
            for a, b in ((y + 0.5, y + 9.5),):
                q = [beam((s * 3.65, a, z), (s * 3.65, b, z), 0.075, BAMBOO) for z in (0.5, 0.95)] + [cyl(0.05, 1.0, (s * 3.65, a + (b - a) * k / 5, 0.5), BAMBOO, verts=7) for k in range(6)]
                v.part("Rail%d%s" % (i, "ab"[s > 0]), q, col=[(s * 3.65, (a + b) / 2, 0.5, 0.1, b - a, 1.0)], made="wood", spec=["burst", 2.5, 30, [1, 5, 1]])
    v.put("who:ped_steward|ped_student:wave", 0.0 + 13.6, 38.6, 0.0, (0, 1))
    v.put("who:ped_tourist:film|phone", -10.8, 40.0, 0.0, (0.4, -1))
    v.put("who:ped_kid|ped_girl:point", -11.4, 41.6, 0.0, (-1, 0.5))
    v.save()


ALL = {"hp_snow": hp_snow, "hp_lava": hp_lava}

if __name__ == "__main__":
    main(ALL)
