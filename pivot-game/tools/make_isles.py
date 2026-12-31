"""Shapes the land the game's towns stand on: coasts, mountains, a lake, roads and railways, what
grows where. Writes tools/isle_raw/<name>*.bin and .json, which isle_bake.gd turns into
godot/assets/isles/<name>.res; and the sea's chart of all the shores ("coast", last of all).

  python3 make_isles.py [name,name…]        ISLE_PREVIEW=dir also draws a map of each
"""
import json
import math
import os
import sys

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import numpy as np

import coaster
import park_plan
from isle_kit import *
import fields

PREVIEW = os.environ.get("ISLE_PREVIEW")

# What the ground's made of (isle.gd knows which texture and colour each is); eight to an island.
SORTS = ["grass", "litter", "sand", "rock", "snow", "dirt", "gravel", "ash"]

# ---------------------------------------------------------------------------- the railways
# Five lines from Pivot Central, none crossing another: the corners, the radii of the bends, and how high the rails'
# bed lies: [metres along it (less than nothing: from the far end), how high], level between two that are the same.
# (Over the roads there has to be room for a truck, and somewhere over the water for the ferry's mast. make_rails.py
# builds them, scripts/rail_lines.gd is written from this.)
RAILS = {
    "palm": {"pts": [(304, 91.0), (492, 91.0), (492, -430), (-85, -430), (-85, -704)], "r": [120, 160, 130],
             "high": [(80, 0), (330, 8.6), (880, 8.6), (-190, 0)]},
    "snow": {"pts": [(304, 100.3), (512, 100.3), (512, -512), (716, -512)], "r": [140, 130],
             "high": [(80, 0), (340, 9.2), (520, 9.2), (-118, 0)]},
    "crate": {"pts": [(304, 105.3), (655, 105.3)], "r": [], "high": []},
    "volcano": {"pts": [(304, 114.6), (505.5, 114.6), (505.5, 618), (792, 618)], "r": [120, 140],
                "high": [(74, 0), (304, 10.4), (450, 14.4), (478, 14.4), (-82, 0)]},
    "cove": {"pts": [(304, 118.8), (497, 118.8), (497, 880), (212, 880)], "r": [140, 150],
             "high": [(54, 0), (278, 10.6), (430, 13.7), (462, 13.7), (690, 9.4), (-150, 0)]},
}


def rail(name):
    """[x, y, z] every 2 m, from the buffers at Pivot Central to the ones at the other end."""
    r = RAILS[name]
    p = fillet(r["pts"], r["r"], 2.0) if len(r["pts"]) > 2 else even(np.array(r["pts"], float), 2.0)
    s = lengths(p)
    # (it doesn't go into a bend all at once)
    n = int(14 / (s[1] - s[0]))
    w = np.hanning(2 * n + 3)[1:-1]
    k = np.arange(n, 0, -1)[:, None]
    q = np.vstack([p[0] - (p[1] - p[0]) * k, p, p[-1] + (p[-1] - p[-2]) * k[::-1]])
    p = np.column_stack([np.convolve(q[:, i], w / w.sum(), "valid") for i in (0, 1)])
    s = lengths(p)
    y = np.zeros(len(p))
    if r["high"]:
        k = np.array([[q[0] if q[0] >= 0 else s[-1] + q[0], q[1]] for q in r["high"]], float)
        y = np.interp(s, k[:, 0], k[:, 1])
        n = int(24 / (s[1] - s[0]))              # (no kinks: it rounds off over some 50 m)
        w = np.hanning(2 * n + 3)[1:-1]
        y = np.convolve(np.pad(y, n, "edge"), w / w.sum(), "valid")
    return np.column_stack([p[:, 0], y, p[:, 1]])


def lean(p):
    """How far the track leans into its bends (radians, to the right), at each point of the line."""
    d = np.gradient(p[:, [0, 2]], axis=0)
    a = np.unwrap(np.arctan2(d[:, 1], d[:, 0]))
    k = np.gradient(a) / np.maximum(np.hypot(d[:, 0], d[:, 1]), 1e-6)       # (to the right: more than nothing)
    w = np.hanning(17)[1:-1]
    return np.convolve(np.pad(k, 7, "edge"), w / w.sum(), "valid") * 120 * 0.06


def tracks():
    """What make_rails.py builds along, and scripts/rail_lines.gd, which the trains go by."""
    out = {}
    t = ["## Where the railways run: written by tools/make_isles.py (\"rails\"), don't change it by hand.", "## A line is [x, how high its bed is, z, how far it leans] every 4 metres.", "extends RefCounted", "", "const STEP := 4.0", "const LINES := {"]
    for name in RAILS:
        p = rail(name)
        c = lean(p)
        out[name] = [[round(float(v), 4) for v in q] + [round(float(l), 5)] for q, l in zip(p, c)]
        s = lengths(p[:, [0, 2]])
        n = int(s[-1] // 4) + 1
        at = np.append(np.arange(n) * 4.0, s[-1])
        rows = np.column_stack([np.interp(at, s, v) for v in (p[:, 0], p[:, 1], p[:, 2], c)])
        t.append('\t"%s": [%.3f, [%s]],' % (name, s[-1], ", ".join("%.3f,%.3f,%.3f,%.4f" % tuple(r) for r in rows)))
        print("RAILS %s %.0f m, steepest %.3f" % (name, s[-1], np.abs(np.gradient(p[:, 1], s)).max()))
    json.dump(out, open(os.path.join(RAW, "rails.json"), "w"))
    open(os.path.join(HERE, "..", "godot", "scripts", "rail_lines.gd"), "w").write("\n".join(t + ["}"]) + "\n")


# ---------------------------------------------------------------------------- the country

def country():
    """West of the airport: farms, a lake, a village, woods, hills with an observatory, a coast road."""
    a = Isle("country", -1762, -800, -226, 1120, 11)
    X, Z = a.X, a.Z
    # cliffs in the west and north-west, sand in the east and in a few bays
    rocky = smooth(-1180, -1420, X) * 0.95 + smooth(-430, -560, Z) * smooth(-820, -940, X) + 0.85 * smooth(840, 900, Z) * smooth(-900, -1050, X)
    bays = a.blob(-1600, 95, 120, 0.7) + a.blob(-1500, 700, 120, 0.7) + a.blob(-1080, -600, 90, 0.7)
    south = a.blob(-300, 400, 130, 0.6)            # (the rocks at the port's end)
    rocky = np.clip(rocky * (1 - np.clip(bays * 1.6, 0, 1)) + south, 0, 1)
    airport = (-420, -120, -226, 330)
    d = a.coast([(-150, -193), (-226, -192.5), (-330, -200), (-440, -224), (-560, -268), (-680, -330), (-800, -424), (-930, -520), (-1080, -600), (-1240, -640),
                 (-1400, -612), (-1530, -520), (-1610, -390), (-1652, -230), (-1636, -60), (-1596, 90), (-1636, 240), (-1662, 400), (-1610, 560),
                 (-1510, 690), (-1380, 800), (-1220, 890), (-1050, 950), (-880, 960), (-730, 900), (-640, 812), (-560, 690), (-500, 570), (-452, 474),
                 (-400, 424), (-330, 404), (-226, 393), (-150, 392)], 22, 150, [(-300, -205, -150, -150), (-300, 340, -150, 400)], rocky=rocky)
    a.shores(rocky, 13.0)
    inland = smooth(6, 90, d)
    # gentle ground everywhere, more of it the further from the airport
    west = smooth(-520, -980, X)
    roll = noise(X, Z, 330, 4, 0.45, 21) * 0.5 + 0.5
    a.H += inland * (0.6 + (3.0 + 15.0 * west) * roll ** 1.4)
    # the mountain, its shoulders and the ridge along the north-west
    n = noise(X, Z, 260, 6, 0.5, 31, 1)
    w = 60 * noise(X, Z, 300, 3, 0.5, 32)
    m1 = np.clip(1 - np.hypot(X + 1292 + w, (Z + 402 - w) * 1.08) / 385, 0, 1)
    a.H += inland * (104 * m1 ** 1.55 * (0.62 + 0.62 * n))
    m2 = np.clip(1 - np.hypot(X + 1492 - w, (Z + 300) * 0.8) / 240, 0, 1)
    a.H += inland * (52 * m2 ** 1.4 * (0.6 + 0.6 * n))
    m3 = np.clip(1 - np.hypot((X + 950 + w) * 0.8, Z + 470) / 210, 0, 1)
    a.H += inland * (34 * m3 ** 1.4 * (0.6 + 0.6 * n))
    # hills in the south-west, the windy ridge in the south
    m4 = np.clip(1 - np.hypot(X + 1370 - w, (Z - 560 + w)) / 260, 0, 1)
    a.H += inland * (46 * m4 ** 1.4 * (0.7 + 0.45 * n))
    m5 = np.clip(1 - np.hypot((X + 880) * 0.62, (Z - 838 + w * 0.3)) / 118, 0, 1)
    a.H += inland * (25 * m5 ** 1.2)
    # the lake lies low, and so does its valley down to the sea
    lake = spline([(-1200, 172), (-1150, 118), (-1060, 104), (-985, 128), (-940, 190), (-962, 250), (-1035, 282), (-1110, 268), (-1160, 240)], True, 5)
    river = even(spline([(-990, 240), (-930, 278), (-872, 340), (-812, 402), (-760, 470), (-722, 548), (-688, 622), (-640, 690), (-585, 742), (-520, 780)], False, 4), 4)
    ld = area(a, lake) + 16.0 * noise(X, Z, 90, 4, 0.5, 41) + 26 * a.blob(-1082, 196, 26, 0.7, 1.3, 0.4)      # (with an island in it)
    dr, sr, _ = a.near(river, 200)
    low = np.maximum(smooth(120, 0, ld), smooth(110, 4, dr) * 0.9)
    a.H = mix(a.H, np.minimum(a.H, 1.6 + 0.02 * np.maximum(np.minimum(ld, dr), 0)), low)
    a.rain(420000, 3)
    a.scree(1.35, 24)
    # level ground: the airport and the edge of town, the village, the farms
    a.pad((-226 - 1, -178.7, -150, 389.3), 0.0, 56)
    a.pad(airport, 0.0, 46)
    # (and the aeroplanes come in low over the south coast)
    way = smooth(300, 330, Z) * smooth(105, 45, np.abs(X + 330))
    a.H = mix(a.H, np.minimum(a.H, 2.0 + 0.4 * noise(X, Z, 50, 3, 0.5, 61)), way)
    a.pad((-676, 0, -508, 232), 0.0, 64)
    for r, y, m in ((FARM1, None, 40), (FARM2, None, 40), (FARM3, None, 34), (DINER, 0.6, 30), (SAWMILL, None, 34), (CAMP, None, 26), (YARD, None, 30), (WATCH, None, 34), (COUCH, None, 30)):
        if y is None:
            y = float(np.mean(a.at(a.H, np.linspace(r[0], r[2], 9)[:, None], np.linspace(r[1], r[3], 9)[None, :])))
            y = max(y, 1.0)
        a.pad(r, y, m)
        a.spots[NAMES[r]] = [(r[0] + r[2]) / 2, y, (r[1] + r[3]) / 2]
    # the quarry: steps cut into the hill
    q = np.clip(np.hypot((X + 1342) * 0.9, Z - 30) / 80 + 0.12 * noise(X, Z, 60, 3, 0.5, 51), 0, 2)
    rim = blur(a.H, 60)
    step_ = np.floor(np.clip((1 - q) * 4.4, 0, 4)) / 4.0
    edge = smooth(1.06, 0.98, q)
    a.H = mix(a.H, np.maximum(rim - 22 * step_, 2.0), edge)
    a.quarry = edge
    # roads
    ring = a.road([(-172, -118.7), (-200, -119.6), (-226, -131), (-262, -148), (-330, -153), (-410, -153), (-500, -172), (-590, -205), (-680, -236), (-780, -262),
                   (-870, -318), (-965, -372), (-1075, -352), (-1165, -282), (-1262, -205), (-1352, -132), (-1440, -52), (-1500, 48), (-1530, 150), (-1506, 262), (-1440, 360), (-1420, 470), (-1352, 580), (-1230, 640), (-1100, 700), (-960, 742), (-830, 722), (-730, 655),
                   (-640, 560), (-560, 470), (-480, 394), (-420, 364), (-340, 354), (-262, 350), (-222, 334), (-196, 329.6), (-172, 329.3)], "Route 66 and a half", 4.2, 0.075, ends=(0.02, 0.02))
    a.road([(-590, -205), (-592, -140), (-592, -70), (-592, 16.5)], "Lower Backache Rd", 3.6, 0.08, ends=(None, 0.02))
    a.road([(-592, 215.5), (-592, 300), (-586, 390), (-560, 470)], "Lower Backache Rd", 3.6, 0.08, ends=(0.02, None))
    a.road([(-659.5, 84), (-740, 82), (-850, 62), (-930, 44), (-1050, 26), (-1180, 46), (-1258, 122), (-1340, 182), (-1430, 190), (-1530, 172)], "Lakeside Dr", 3.6, 0.08, ends=(0.02, None))
    a.road([(-1165, -282), (-1190, -350), (-1262, -318), (-1340, -318), (-1392, -372), (-1378, -446), (-1310, -470), (-1262, -436), (-1277, -414)], "Stargazer Track", 2.6, 0.15, "dirt", ends=(None, a.spots["observatory"][1]), soft=16)
    a.road([(-1180, 40), (-1168, -40), (-1100, -112), (-1010, -140), (-920, -120), (-868, -50), (-850, 62)], "Splinter Track", 2.6, 0.12, "dirt", soft=16)
    a.road([(-960, 742), (-968, 800), (-900, 838), (-800, 832), (-742, 770), (-730, 655)], "Windy Lane", 2.6, 0.13, "dirt", soft=16)
    a.road([(-740, 82), (-752, 20), (-756, -30)], "", 2.6, 0.12, "dirt", soft=14)
    a.road([(-830, 722), (-850, 640), (-842, 560), (-850, 500)], "", 2.6, 0.12, "dirt", soft=14)
    a.road([(-1050, 26), (-1066, 56), (-1072, 74)], "", 2.6, 0.12, "dirt", soft=12)
    a.road([(-1470, 0), (-1430, 14), (-1396, 26), (-1360, 34)], "", 3.2, 0.14, "dirt", soft=10)
    a.road([(-586, 390), (-640, 392), (-676, 396)], "", 2.6, 0.12, "dirt", soft=12)
    a.road([(-870, -318), (-905, -290), (-925, -262)], "", 2.6, 0.13, "dirt", soft=10)
    a.road([(-496, -171), (-503, -156), (-505, -140)], "", 2.8, 0.14, "dirt", soft=10)
    a.road([(-441, 373), (-452, 352), (-464, 326)], "", 3.2, 0.12, "dirt", soft=10)
    for r in ((-772, -60, -742, -18), (-862, 458, -838, 508), (-688, 380, -664, 412), (-1050, -172, -990, -150), (-537, -147, -473, -99), (-1082, 66, -1044, 90)):
        a.yard(r)
    a.yard((-496, 296, -446, 334), "gravel", 1.5)
    # the lake and the river: their beds, last, so that the roads cross them on bridges
    bed = np.where(ld < 0, SEA - 0.2 + np.maximum(ld * 0.16, -4.4), SEA + 1.5 * (1 - np.exp(-np.maximum(ld, 0) / 9)))
    a.H = np.where(ld < 26, np.minimum(a.H, mix(bed, a.H, smooth(2, 26, ld))), a.H)
    half = 8.0 + 3.0 * noise(X, Z, 90, 3, 0.5, 43) + 7 * smooth(500, 640, sr)
    e = dr - half
    bed = np.where(e < 0, SEA + np.maximum(e * 0.35, -2.6), SEA + 1.4 * (1 - np.exp(-np.maximum(e, 0) / 5)) + np.maximum(e - 6, 0) * 0.45)
    a.H = np.where(e < 40, np.minimum(a.H, bed), a.H)
    a.wet = np.maximum(smooth(10, 0, ld), smooth(8, 0, e))
    a.shore = np.minimum(ld, e)
    # (where there'll be fields it's smoother)
    open_ = smooth(-1010, -960, X) * smooth(-320, -290, Z) * smooth(780, 740, Z) * smooth(8, 34, a.d)      # (on land, that is)
    a.H = mix(a.H, np.maximum(blur(a.H, 14), 0.4), open_ * smooth(14, 26, a.shore) * smooth(3, 14, a.off((-676, 0, -508, 232))) * smooth(0.05, 0.0, a.keep))
    a.slab((airport[0], airport[1], -224.0, airport[3]))
    a.streets((-662, 14, -522, 218))
    a.spots.update({"observatory": [-1290, 0, -400], "village": [-592, 0, 116]})
    # (nothing tall where the aeroplanes come in)
    a.low = np.maximum(smooth(70, 45, np.abs(X + 330)) * smooth(-620, -420, Z), 0) * (np.minimum(Z + 100, 400 - Z) < 90)

    def farms():
        t = fields.taken(a)
        for r in ((-836, -76, -800, -18), (-714, -68, -662, -16), (-902, 388, -836, 448), (-766, -16, -748, 74), ORCHARD):
            t = np.maximum(t, a.off(r) < 4)
        for r in (FARM1, FARM2, FARM3, DINER, YARD, COUCH, SAWMILL, CAMP):
            t = np.maximum(t, a.off(r) < 2)
        for r in a.roads:
            dd, _, _ = a.near(r["line"][:, [0, 2]], 16)
            t = np.maximum(t, dd < r["wide"] + (4.2 if r["sort"] == "road" else 2.6))
        ok = (a.forest < 0.2) & (t < 0.5) & (a.keep < 0.5) & (a.town < 0.05) & (a.shore > 16) & (a.steep < 0.34) & (a.H > 0.35) & (X < -446 + 14 * noise(X, Z, 60, 2, 0.5, 311)) & (a.off((-676, 0, -508, 232)) > 11 + 7 * noise(X, Z, 50, 2, 0.5, 312))
        fields.fields(a, ok.astype(float), 92.0, {"pasture": 2.6, "mown": 1.2, "hay": 1.6, "wheat": 1.9, "barley": 1.0, "corn": 1.0, "sunflower": 0.8, "cabbage": 0.5, "ploughed": 0.6, "wild": 1.0}, 77, 0.31, 0.86, trees=True)
    cover(a, woods=lambda: np.clip(smooth(-820, -1000, X) * 0.9 + smooth(-150, -300, Z) * 0.8 + smooth(20, 45, a.H) * 0.5 - a.blob(-780, 300, 420, 0.6) * 1.4, 0, 1), farms=farms)
    # ---- what grows there
    F, H, s = a.forest, a.H, a.steep
    free = (1 - a.keep) * (1 - a.town) * (1 - a.field) * (1 - 0.96 * a.tame) * smooth(SEA + 1.6, SEA + 2.6, H) * smooth(1.1, 0.8, s)
    tall = free * (1 - np.clip(a.low, 0, 1))
    up = smooth(14, 44, H + 12 * noise(X, Z, 120, 3, 0.5, 301))
    a.plant({"oak_a": 1.0 * (1 - up), "oak_b": 0.7 * (1 - up), "lime_a": 0.9 * (1 - up), "birch_a": 0.7, "birch_b": 0.5, "maple_a": 0.25 * (1 - up), "fir_a": 0.25 + 2.0 * up, "fir_b": 0.2 + 1.0 * up, "spruce_a": 0.2 + 1.6 * up, "pine_a": 0.5 + 0.4 * up},
            F * tall * smooth(108, 84, H) * 0.92, 5.4, (0.78, 1.25), sink=0.05)
    # out in the open: single ones, and copses
    lone = smooth(0.30, 0.52, noise(X, Z, 70, 3, 0.5, 302)) * 0.75 + smooth(0.55, 0.75, noise(X, Z, 34, 2, 0.5, 303)) * 0.5 + 0.02
    a.plant({"oak_a": 1.0, "oak_b": 0.8, "lime_a": 0.6, "lime_b": 0.8, "birch_a": 0.7, "birch_b": 0.7, "maple_a": 0.35, "apple_a": 0.15}, (1 - F) * tall * lone * smooth(9, 26, a.shore) * smooth(0.6, 0.35, s), 7.5, (0.8, 1.22), wide=60)
    # along the roads
    for r_, off, gap, k in ((a.roads[0], 9.4, 15.0, "lime_a"), (a.roads[1], 7.6, 11.0, "lime_b"), (a.roads[2], 7.6, 11.0, "maple_a"), (a.roads[3], 8.2, 14.0, "birch_a")):
        p = a.beside(r_["line"], off, gap)
        on = (noise(p[:, 0], p[:, 1], 170, 2, 0.5, 304) > -0.05) & (a.at(a.field, p[:, 0], p[:, 1]) < 0.1) & (a.at(np.clip(a.low, 0, 1), p[:, 0], p[:, 1]) < 0.1) & (a.at(a.shore, p[:, 0], p[:, 1]) > 14)
        a.plant({k: 1.0, "oak_b": 0.12}, None, gap, (0.85, 1.1), spots=p[on])
    a.plant({"apple_a": 1.0}, None, 6, (0.85, 1.1), spots=a.rows(ORCHARD, 7.0, 7.0, shake=0.3))
    # underneath, and at the edge of the woods
    rim = np.clip(blur((F > 0.4).astype(float), 26) * (1 - blur((F > 0.4).astype(float), 26)) * 4, 0, 1)
    a.plant({"bush_a": 1.0, "bush_b": 0.8, "berry_a": 0.35, "bloom_a": 0.35}, free * np.clip(rim * 0.55 + F * 0.10 + 0.025, 0, 1), 3.6, (0.7, 1.3), wide=40)
    a.plant({"fern_a": 1.0, "bush_a": 0.12}, free * F * smooth(0.0, 0.5, noise(X, Z, 38, 3, 0.5, 305) + 0.25) * 0.8, 2.6, (0.7, 1.35), wide=40)
    a.plant({"log_a": 1.0, "stump_a": 1.4, "dead_a": 0.5}, free * F * 0.16, 13, (0.8, 1.25))
    a.plant({"dead_a": 1.0}, free * smooth(92, 104, H) * 0.3 + free * a.blob(-1342, 30, 130, 0.5) * 0.12, 9, (0.6, 1.0))
    # flowers and tall grass in the meadows
    mead = (1 - F) * free * smooth(0.45, 0.25, s) * smooth(5, 12, a.d)
    a.plant({"daisy_a": 1.0, "poppy_a": 0.8}, mead * smooth(0.18, 0.45, noise(X, Z, 52, 3, 0.5, 306)) * 0.9, 1.9, (0.8, 1.35), wide=30)
    a.plant({"straw_a": 1.0}, mead * smooth(0.05, 0.4, noise(X, Z, 44, 3, 0.5, 307)) * 0.7 + smooth(30, 60, H) * free * (1 - F) * 0.4, 2.4, (0.8, 1.4))
    a.plant({"reed_a": 1.0}, (1 - a.keep) * smooth(-1.6, -0.2, a.shore) * smooth(5.0, 2.0, a.shore) * smooth(-0.1, 0.25, noise(X, Z, 40, 3, 0.5, 308)) * (X < -590), 1.3, (0.75, 1.25), sink=0.1)
    # stones
    stony = smooth(0.5, 0.9, s) * 0.5 + smooth(40, 90, H) * 0.3 + a.rocky * smooth(16, 5, a.d) * smooth(-14, -4, a.d) * 0.8 + 0.012
    a.plant({"rock_a": 1.0, "rock_b": 0.9, "rock_c": 0.45, "rock_d": 1.2}, (1 - a.keep) * (1 - a.town) * (1 - a.field) * smooth(-3.6, -2.0, H) * stony * (a.shore > 3), 6.0, (0.6, 1.7), sink=0.18, tilt=0.12, tint=0.05)
    # the crops, the hedges and what's grown out of them
    fields.sow(a, {"oak_a": 1.0, "oak_b": 1.0, "lime_a": 0.5, "lime_b": 0.6, "birch_a": 0.5, "maple_a": 0.3, "apple_a": 0.4}, a.low)
    return a


# [x0, z0, x1, z1], what's on it, do its rows run from west to east
ORCHARD = (-890, 362, -814, 440)


FARM1 = (-800, -66, -716, -14)
FARM2 = (-892, 452, -806, 512)
FARM3 = (-712, 372, -648, 420)
DINER = (-500, 268, -444, 334)
SAWMILL = (-1064, -196, -984, -150)
CAMP = (-1112, 62, -1036, 96)
YARD = (-540, -150, -470, -96)
WATCH = (-1306, -416, -1274, -384)
COUCH = (-940, -268, -908, -236)
NAMES = {FARM1: "farm1", FARM2: "farm2", FARM3: "farm3", DINER: "diner", SAWMILL: "sawmill", CAMP: "camp", YARD: "junkyard", WATCH: "observatory", COUCH: "couch"}


def area(a, line):
    """Metres outside the closed line (negative: inside it)."""
    from PIL import Image, ImageDraw
    im = Image.new("L", (a.nx, a.nz), 0)
    ImageDraw.Draw(im).polygon([((p[0] - a.x0) / STEP, (p[1] - a.z0) / STEP) for p in line], fill=1)
    m = np.array(im) > 0
    return np.asarray(distance(m) - distance(~m), float)


# ---------------------------------------------------------------------------- the snowy one

LIFT = ((790.0, -655.0), (872.0, -936.0))           # (the middles of its two stations: alps.gd has the same)


def along(X, Z, line):
    """How far along the line from the first point to the second, and how far to its right."""
    (x0, z0), (x1, z1) = line
    l = math.hypot(x1 - x0, z1 - z0)
    dx, dz = (x1 - x0) / l, (z1 - z0) / l
    return (X - x0) * dx + (Z - z0) * dz, -(X - x0) * dz + (Z - z0) * dx


def snow():
    a = Isle("snow", 416, -1228, 1184, -332, 12)
    X, Z = a.X, a.Z
    rocky = np.clip(smooth(-660, -780, Z) + smooth(930, 1010, X), 0, 1)
    a.coast([(590, -570), (640, -508), (720, -484), (800, -480), (900, -500), (1000, -550), (1078, -640), (1106, -760), (1108, -880), (1080, -1000), (1010, -1096),
             (900, -1150), (780, -1146), (670, -1090), (590, -990), (546, -860), (536, -730), (556, -630)], 22, 130, [(640, -520, 800, -484)], rocky=rocky)
    d = a.d
    a.shores(rocky, 12.0)
    inland = smooth(6, 80, d)
    a.H += inland * (3.0 + 9.0 * (noise(X, Z, 190, 4, 0.5, 61) * 0.5 + 0.5))
    w = 46 * noise(X, Z, 210, 3, 0.5, 62)
    n = noise(X, Z, 200, 6, 0.52, 63, 1)
    r = np.hypot(X - 872 + w, Z + 934 - w)
    m = np.clip(1 - r / 345, 0, 1)
    a.H += inland * 168 * m ** 1.65 * (0.66 + 0.52 * n)
    m = np.clip(1 - np.hypot(X - 712 - w, Z + 960 + w) / 190, 0, 1)
    a.H += inland * 62 * m ** 1.5 * (0.6 + 0.6 * n)
    m = np.clip(1 - np.hypot(X - 1010 + w, Z + 830) / 150, 0, 1)
    a.H += inland * 40 * m ** 1.5 * (0.6 + 0.6 * n)
    a.rain(200000, 5)
    a.scree(1.6, 16)
    a.pad((630, -646, 858, -492), 0.0, 62)
    # under the lift: a trough where the hill comes too close to the lower station
    u, v = along(X, Z, LIFT)
    low = np.maximum(u - 14.0, 0) * 0.42
    a.H = mix(a.H, np.minimum(a.H, low), smooth(17, 8, np.abs(v)) * smooth(170, 90, u) * smooth(-30, -10, u) * smooth(630, 640, -Z))
    a.pad((828, -964, 892, -926), 128.0, 34)
    a.pad((926, -700, 1010, -626), 4.0, 34)                 # the frozen lake
    a.ice = 1 - smooth(-2, 0, a.off((946, -682, 1002, -634)) - 14)
    a.road([(840, -579.6), (900, -588), (962, -600), (1024, -648), (1050, -730), (1052, -830), (1030, -930), (978, -1020), (890, -1076), (790, -1074), (700, -1024), (640, -944),
            (604, -850), (592, -750), (598, -688), (614, -652), (636, -640)], "Black Ice Rd", 3.8, 0.085, ends=(0.02, 0.02))
    # the way down on skis (the ground's rounded off along it, but it stays as steep as it is)
    a.piste = np.zeros(X.shape)
    for i, line in enumerate(([(852, -926), (812, -900), (786, -856), (806, -806), (790, -756), (744, -726), (736, -684), (749, -651)], [(880, -926), (918, -890), (922, -838), (884, -800), (872, -750), (890, -706), (858, -668), (836, -652)])):
        p = even(spline(line, False, 3), 3)
        s = lengths(p)
        y = a.at(blur(a.H, 14), p[:, 0], p[:, 1])
        y = ease(y, s, 0.6, 26.0)
        y = y + (0.0 - y[-1]) * smooth(0.75, 1.0, s / s[-1])
        a.lay(p, y, 7.0, 7.0, 0.0)
        dd, _, _ = a.near(p, 30)
        a.piste = np.maximum(a.piste, 1 - smooth(8, 12, dd))
        a.roads.append({"name": ["Regret Run", "The Granny Slope"][i], "sort": "piste", "wide": 7.0, "closed": False, "line": np.column_stack([p[:, 0], y, p[:, 1]])})
    a.pad((700, -647, 846, -600), 0.0, 15)                  # (they end at the street, not on it)
    a.spots.update({"village": [744, 0, -572], "summit": [866, 128, -942], "lake": [974, 4, -658]})
    a.yard((688, -567, 784, -525), "ash", 2.0, 0.85)       # the square, swept (on this isle "ash" is cobbles)
    a.yard((777, -650, 803, -644), "ash", 1.6, 0.4)
    cover(a, woods=lambda: np.clip(smooth(110, 60, a.H) * (0.35 + 0.65 * smooth(4, 16, a.H)), 0, 1), cold=True)
    H, s, F = a.H, a.steep, a.forest
    line = rail("snow")[:, [0, 2]]
    dd, _, _ = a.near(line, 40)
    a.keep = np.maximum(a.keep, smooth(9, 6, dd))
    # an aisle through the wood for the lift; the ski jump, the igloos
    L = math.hypot(LIFT[1][0] - LIFT[0][0], LIFT[1][1] - LIFT[0][1])
    a.keep = np.maximum(a.keep, smooth(9.5, 7.0, np.abs(v)) * smooth(-22, -14, u) * smooth(L + 22, L + 14, u))
    for r in ((872, -664, 950, -646), (926, -702, 950, -672)):
        a.keep = np.maximum(a.keep, smooth(3, 0, a.off(r)))
    free = (1 - a.keep) * (1 - a.town) * (1 - a.piste) * smooth(SEA + 2.0, SEA + 3.2, H) * smooth(1.25, 0.9, s)
    ice = smooth(6, 0, a.off((946, -682, 1002, -634)))
    a.plant({"snowfir_a": 1.0, "snowfir_b": 0.9, "snowfir_c": 0.5}, free * F * (1 - ice) * 0.9, 4.9, (0.75, 1.25), sink=0.1, tint=0.04)
    a.plant({"snowfir_b": 0.7, "snowfir_c": 1.0}, free * (1 - F) * (1 - ice) * smooth(130, 100, H) * (smooth(0.25, 0.5, noise(X, Z, 60, 3, 0.5, 311)) * 0.5 + 0.03), 6.0, (0.7, 1.2), sink=0.1, tint=0.04)
    a.plant({"dead_a": 1.0}, free * smooth(60, 100, H) * 0.05, 9, (0.5, 0.9))
    a.plant({"rock_a": 1.0, "rock_b": 0.8, "rock_c": 0.8, "rock_d": 0.6}, (1 - a.keep) * (1 - a.town) * (1 - a.piste) * smooth(-3.6, -2.0, H) * (smooth(0.6, 1.1, s) * 0.45 + a.rocky * smooth(14, 4, d) * smooth(-14, -4, d) * 0.8 + 0.01), 6.0, (0.6, 1.8), sink=0.15, tilt=0.12, tint=0.05)
    return a


# ---------------------------------------------------------------------------- the volcano

def volcano():
    a = Isle("volcano", 480, 480, 1248, 1248, 13)
    X, Z = a.X, a.Z
    east = smooth(1040, 1120, X)
    rocky = np.clip(east + smooth(1080, 1130, Z) * 0.9 + a.blob(580, 610, 60, 0.6), 0, 1)
    a.coast([(590, 600), (690, 574), (800, 570), (900, 566), (1010, 592), (1100, 660), (1160, 760), (1182, 880), (1152, 1000), (1080, 1100), (970, 1164), (850, 1180),
             (730, 1150), (640, 1080), (580, 980), (560, 860), (570, 740), (578, 660)], 26, 130, [(640, 590, 800, 640)], rocky=rocky)
    d = a.d
    a.shores(rocky, 9.0)
    inland = smooth(6, 80, d)
    a.H += inland * (2.5 + 8.0 * (noise(X, Z, 170, 4, 0.5, 71) * 0.5 + 0.5))
    vx, vz = 948.0, 946.0
    r = np.hypot(X - vx, Z - vz)
    th = np.arctan2(Z - vz, X - vx)
    # ribs down its sides, more of them the further down
    ribs = noise(np.cos(th) * 260 + X * 0.05, np.sin(th) * 260 + Z * 0.05, 95, 4, 0.55, 72, 1)
    cone = np.clip(1 - r / 318, 0, 1)
    h = 176 * cone ** 1.72
    h = h * (0.83 + 0.30 * ribs * smooth(0.0, 0.35, cone) * smooth(1.0, 0.75, cone) + 0.1 * noise(X, Z, 60, 4, 0.5, 73) * smooth(0, 0.3, cone))
    # the crater: broken open to the east, a lake of lava at the bottom
    rim = 40 + 5 * noise(np.cos(th) * 60, np.sin(th) * 60, 40, 3, 0.5, 74)
    top = 118 + 7 * noise(np.cos(th) * 80 + 300, np.sin(th) * 80, 60, 3, 0.5, 75)
    gap = np.exp(-((th - 0.25) / 0.33) ** 2)
    top = top - 26 * gap
    bowl = top - 40 * np.clip(1 - r / rim, 0, 1) ** 0.62
    a.H += inland * np.where(r < rim, np.minimum(h, 1e9), h)
    a.H = np.where(r < rim * 1.6, np.minimum(a.H, mix(bowl, top + (a.H - top) * 0.25, smooth(rim * 0.98, rim * 1.6, r))), a.H)
    a.rain(130000, 7, 48, 0.22)
    a.scree(1.25, 14, (a.soft * smooth(rim * 0.9, rim * 1.3, r)).astype(np.float32))
    # lava: out through the gap and down to the sea, a second one to the south
    a.lava = np.where(r < 27, 1.0, 0.0)
    for line, w0 in (([(958, 948), (990, 958), (1030, 962), (1066, 984), (1100, 990), (1140, 1020), (1200, 1046)], 6.5), ([(1030, 962), (1040, 1000), (1030, 1044), (1050, 1090)], 4.0)):
        p = even(spline(line, False, 3), 3)
        dd, ss, _ = a.near(p, 60)
        wob = 2.4 * noise(X, Z, 26, 3, 0.5, 76)
        ch = smooth(w0 + 9, w0, dd + wob)
        a.H -= 3.2 * ch * smooth(0, 30, ss + 20)
        a.lava = np.maximum(a.lava, smooth(w0 + 0.8, w0 - 1.0, dd + wob))
    a.pad((620, 596, 884, 792), 0.0, 60)
    a.road(park_plan.RING, "Hot Foot Rd", 3.8, 0.085, closed=True, ends=(0.02, 0.02))
    # LAVALAND: nothing grows on its paths, under its rides or its roller coaster's legs
    trod = smooth(1.3, -0.4, park_plan.off(X, Z, True))
    # (and no grass comes up through a floor)
    under = [np.maximum(np.maximum(r[0] - X, X - r[2]), np.maximum(r[1] - Z, Z - r[3])) for r in ((718.6, 764.4, 739.4, 780.4), (685.6, 657.6, 694.4, 663.4))]
    a.yards = {"gravel": trod, "dirt": smooth(1.6, 0.4, np.minimum(*under))}
    a.keep = np.maximum(a.keep, smooth(2.6, 0.9, np.minimum(park_plan.off(X, Z, True), park_plan.taken(X, Z))))
    way = coaster.way()["p"]
    dd, ss, _ = a.near(way[:, [0, 2]], 12)
    a.keep = np.maximum(a.keep, smooth(6.5, 4.0, dd) * smooth(14.0, 10.0, np.interp(ss, np.arange(len(way)) * 0.5, way[:, 1]) - a.H))
    a.lay(np.array([(1060, 742), (1078, 730)], float), np.array([a.at(a.H, 1070, 736)] * 2), 12, 10, 0.0)
    a.spots.update({"park": [752, 0, 694], "crater": [vx, 78, vz], "temple": [1070, float(a.at(a.H, 1070, 736)), 736]})

    def farms():
        t = np.maximum(fields.taken(a), a.off((612, 640, 896, 800)) < 1)
        for r in ((722, 606, 804, 646), (588, 660, 616, 712), (1040, 712, 1100, 760)):
            t = np.maximum(t, a.off(r) < 3)
        for r in a.roads:
            dd, _, _ = a.near(r["line"][:, [0, 2]], 16)
            t = np.maximum(t, dd < r["wide"] + 4.2)
        dd, _, _ = a.near(rail("volcano")[:, [0, 2]], 40)
        ok = (a.forest < 0.25) & (t < 0.5) & (dd > 10) & (d > 20) & (a.steep < 0.34) & (a.H > -0.3) & (r_hot > 30) & (np.hypot(X - vx, Z - vz) > 190)
        fields.fields(a, ok.astype(float), 62.0, {"pines": 1.6, "bananas": 1.5, "corn": 0.9, "pasture": 1.4, "palms": 0.8, "wild": 0.8}, 95, 0.18, 0.6, least=900.0)
    r_hot = np.asarray(distance(a.lava > 0.3), float)
    cover(a, woods=lambda: np.clip(smooth(74, 40, a.H) * smooth(20, 70, d), 0, 1) * (1 - a.lava), hot=True, farms=farms)
    H, s, F = a.H, a.steep, a.forest
    dd, _, _ = a.near(rail("volcano")[:, [0, 2]], 40)
    a.keep = np.maximum(a.keep, smooth(9, 6, dd))
    hot = smooth(20, 7, distance(a.lava > 0.3))
    free = (1 - a.keep) * (1 - a.town) * (1 - 0.97 * a.tame) * (1 - hot) * smooth(SEA + 1.7, SEA + 2.7, H) * smooth(1.2, 0.85, s)
    fields.sow(a)
    ash = a.sorts["ash"]
    a.plant({"jungle_a": 1.0, "jungle_b": 1.1, "palm_a": 0.35, "palm_c": 0.35}, free * F * np.clip(1 - ash * 1.4, 0, 1) * 0.92, 5.2, (0.75, 1.2), sink=0.05)
    sandy = smooth(34, 14, d)
    a.plant({"palm_a": 1.0, "palm_b": 0.8, "palm_c": 0.8}, free * sandy * smooth(-0.1, 0.35, noise(X, Z, 60, 3, 0.5, 321)) * 0.8, 6.0, (0.8, 1.2))
    a.plant({"palm_a": 0.5, "jungle_b": 1.0}, free * (1 - F) * np.clip(1 - ash * 1.6, 0, 1) * 0.10, 8.0, (0.7, 1.1))
    a.plant({"jungle_c": 1.0, "banana_a": 0.8, "fern_a": 1.1, "bloom_a": 0.4}, free * np.clip(1 - ash * 1.3, 0, 1) * (F * 0.5 + 0.10), 2.9, (0.7, 1.35), wide=36)
    a.plant({"dead_a": 1.0, "stump_a": 0.4}, free * smooth(0.25, 0.7, ash) * smooth(96, 60, H) * 0.30, 7.5, (0.55, 1.0), tint=0.05)
    # the park's lawns: palms, bananas and flowers, thickest inside the roller coaster's bends and along the fence
    e = park_plan.EDGE
    inside = np.minimum(np.minimum(X - e[0], e[2] - X), np.minimum(Z - e[1], e[3] - Z))
    g = smooth(1.0, 2.5, inside) * (1 - a.keep) * smooth(-3.5, -1.0, 40 - H)
    wild = np.clip(smooth(806, 822, X) * smooth(676, 690, Z) + smooth(8, 3, inside) * 0.7 + 0.25, 0, 1)
    a.plant({"palm_a": 1.0, "palm_b": 0.9, "palm_c": 0.7}, g * (0.16 + 0.5 * wild), 5.4, (0.7, 1.1), sink=0.03)
    a.plant({"jungle_b": 1.0}, g * wild * 0.35 * smooth(6, 9, inside), 8.0, (0.55, 0.8), sink=0.05)
    a.plant({"banana_a": 0.8, "fern_a": 1.0, "bloom_a": 1.3}, g * (0.22 + 0.5 * wild), 2.6, (0.7, 1.2), wide=20)
    a.plant({"bloom_a": 1.0, "daisy_a": 1.6, "poppy_a": 1.2}, g * smooth(0.0, 0.3, noise(X, Z, 22, 3, 0.5, 341)) * 0.8, 1.6, (0.8, 1.2), wide=30)
    a.plant({"rock_a": 1.0, "rock_b": 0.8, "rock_c": 0.9, "rock_d": 1.0}, (1 - a.keep) * (1 - a.town) * (1 - a.lava) * smooth(-3.6, -2.0, H) * (ash * 0.16 + smooth(0.6, 1.1, s) * 0.3 + a.rocky * smooth(14, 4, d) * smooth(-14, -4, d) * 0.8 + 0.012), 5.4, (0.6, 1.7), sink=0.15, tilt=0.14, tint=0.05)
    return a


# ---------------------------------------------------------------------------- the fishing village

# where the cottages stand (x, z, which way their front looks, how high): headland.gd has the same list
COVE_LOTS = [(-70.5, 934.5, 0.16, 1.4), (-67.3, 806.0, -0.338, 2.3), (-90.5, 797.0, -0.446, 5.45), (-112.3, 784.5, -0.513, 8.45), (-162.7, 793.7, 0.82, 17.0),
             (265.8, 838.8, 0.561, 6.6), (252.2, 817.2, -2.58, 7.2), (301.6, 800.1, 0.981, 10.35), (280.4, 785.9, -2.16, 10.6)]


def cove():
    a = Isle("cove", -316, 600, 452, 1240, 14)
    town = (-60, 770, 200, 940)
    X, Z = a.X, a.Z
    rocky = np.clip(1.15 - a.blob(-10, 1100, 150, 0.5) * 1.8 - a.blob(392, 900, 70, 0.6) * 1.5, 0, 1)
    a.coast([(-60, 768), (-96, 746), (-140, 706), (-200, 704), (-252, 760), (-268, 850), (-240, 950), (-160, 1040), (-40, 1092), (80, 1112), (200, 1092), (300, 1044), (366, 966),
             (392, 880), (386, 780), (356, 700), (300, 664), (250, 690), (222, 736), (204, 768), (150, 769.5), (60, 769.5), (0, 769.5)], 17, 95, [(-66, 764, 206, 780), (205, 860, 400, 900)], rocky=rocky)
    d = a.d
    a.shores(rocky, 7.5)
    inland = smooth(5, 60, d)
    a.H += inland * (1.0 + 6.0 * (noise(X, Z, 120, 4, 0.5, 81) * 0.5 + 0.5))
    n = noise(X, Z, 130, 5, 0.5, 82, 1)
    for x, z, r_, h in ((70, 1030, 150, 34), (-170, 850, 130, 26), (315, 740, 90, 15), (250, 985, 120, 24), (-90, 1000, 120, 20)):
        a.H += inland * h * np.clip(1 - np.hypot(X - x, Z - z) / r_, 0, 1) ** 1.3 * (0.65 + 0.55 * n)
    a.rain(90000, 9)
    a.pad((-60, 772, 200, 940), 0.0, 44)
    a.pad((196, 862, 352, 902), 0.0, 26)
    a.pad((306, 706, 336, 736), float(a.at(a.H, 321, 721)), 18)
    a.road([(158, 850), (212, 846), (262, 826), (296, 786), (312, 744)], "Lighthouse Rd", 3.2, 0.10, ends=(0.02, None), soft=14)
    a.road([(-46, 914), (-100, 926), (-150, 900), (-186, 850), (-176, 790), (-128, 766), (-84, 786), (-46, 800)], "Gull Loop", 3.0, 0.12, "dirt", ends=(0.02, 0.02), soft=14)
    # (the foghorn's lawn, and somewhere to leave a truck at the end of the path)
    a.plot(120, 1047, 18, 16, 0.0, 17.7, 8.0)
    a.plot(139, 1055, 16, 21, math.pi, 17.7, 9.0)
    up = a.road([(88, 920), (90, 960), (60, 1000), (76, 1040), (108, 1048)], "Foghorn Path", 2.4, 0.15, "dirt", ends=(0.02, 17.7), soft=12)
    a.road([tuple(up[-1, [0, 2]]), (118, 1049.6), (130, 1052)], "", 2.4, 0.15, "dirt", ends=(17.7, 17.7), high=None, soft=2)
    # what stands along them (godot/scripts/headland.gd): cottages, Stoolhenge, the foghorn, the wreck on its beach
    a.plot(22, 1099, 38, 21, 0.0, 0.7, 14.0)
    a.road([(-92, 926.1), (-88, 950), (-66, 982), (-36, 1010), (-10, 1042), (4, 1068), (12, 1088)], "Wreckers' Way", 2.4, 0.14, "dirt", ends=(None, 0.7), soft=12)
    for x, z, yaw, y in COVE_LOTS:
        a.plot(x, z, 16, 17, yaw, y, 8.0)
        a.keep = np.maximum(a.keep, _box(a, x, z, 16, 17, yaw, 2.0))
    a.plot(-155, 836, 25, 27, 0.0, 26.0, 17.0)
    a.road([(-184.4, 817), (-176, 826), (-172.5, 841), (-167, 855), (-157.5, 857.5), (-155, 850.5)], "Stool Trail", 1.7, 0.24, "dirt", ends=(None, 26.0), soft=7)
    a.mend()
    for r in ((-168, 822, -142, 851), (110, 1038, 148, 1072), (126, 1066, 152, 1130), (0, 1087, 46, 1116)):
        a.keep = np.maximum(a.keep, (a.off(r) < 0.5).astype(float))
    a.lawn(town, [(-46, 780, 158, 920), (-60, 770, 200, 781)], "n", [(180, 770, 200, 796), (196, 862, 210, 902)])
    a.spots.update({"light": [321, float(a.at(a.H, 321, 721)), 721], "bench": [130, 0, 1052]})

    def farms():
        t = np.maximum(fields.taken(a), a.off((-46, 780, 158, 920)) < 9)
        for r in ((-62, 768, 206, 786), (190, 852, 262, 884), (300, 700, 342, 742), (156, 860, 200, 880), (-168, 822, -142, 851), (130, 1043, 148, 1072), (0, 1087, 46, 1116)) + tuple((x - 10, z - 10, x + 10, z + 10) for x, z, _, _ in COVE_LOTS):
            t = np.maximum(t, a.off(r) < 3)
        for r in a.roads:
            dd, _, _ = a.near(r["line"][:, [0, 2]], 16)
            t = np.maximum(t, dd < r["wide"] + (4.2 if r["sort"] == "road" else 2.8))
        dd, _, _ = a.near(rail("cove")[:, [0, 2]], 40)
        ok = (a.forest < 0.3) & (t < 0.5) & (dd > 10) & (d > 11) & (a.steep < 0.46) & (a.H > -0.3)
        fields.fields(a, ok.astype(float), 58.0, {"pasture": 3.0, "hay": 1.0, "cabbage": 0.7, "barley": 0.9, "mown": 0.4}, 91, 0.12, 0.92, squeeze=0.8, least=700.0, fence="wall_a")
    cover(a, woods=lambda: np.clip(smooth(3, 9, a.H) * smooth(10, 40, d), 0, 1) * 0.8, heath=True, farms=farms)
    H, s, F = a.H, a.steep, a.forest
    a.garden = a.garden * (1 - a.tame)
    dd, _, _ = a.near(rail("cove")[:, [0, 2]], 40)
    a.keep = np.maximum(a.keep, smooth(9, 6, dd))
    free = (1 - a.keep) * (1 - a.town) * (1 - 0.97 * a.tame) * smooth(SEA + 2.2, SEA + 3.4, H) * smooth(1.15, 0.85, s)
    fields.sow(a)
    wind = smooth(8, 30, d)
    a.plant({"pine_a": 0.4 + 0.8 * wind, "pine_b": 1.2, "fir_b": 0.9 * wind, "fir_a": 0.6 * wind, "birch_b": 0.4 * wind}, free * F * 0.85, 5.2, (0.72, 1.12), sink=0.05)
    a.plant({"pine_b": 1.0, "birch_b": 0.3}, free * (1 - F) * (smooth(0.25, 0.5, noise(X, Z, 50, 3, 0.5, 331)) * 0.5 + 0.03), 7.0, (0.65, 1.05))
    a.plant({"bush_a": 1.0, "berry_a": 0.7, "bloom_a": 0.4}, free * (F * 0.12 + 0.06 + 0.3 * smooth(0.2, 0.5, noise(X, Z, 40, 3, 0.5, 332))), 3.4, (0.6, 1.15), wide=36)
    a.plant({"straw_a": 1.0}, free * (1 - F) * smooth(-0.1, 0.3, noise(X, Z, 40, 3, 0.5, 333)) * 0.75, 2.2, (0.8, 1.4))
    a.plant({"daisy_a": 1.0, "poppy_a": 0.3}, free * (1 - F) * smooth(0.2, 0.5, noise(X, Z, 36, 3, 0.5, 334)) * 0.6, 2.2, (0.8, 1.2))
    a.plant({"fern_a": 1.0}, free * F * 0.35, 2.8, (0.7, 1.2))
    # round the town: birches, pines, heather
    g = a.garden * (1 - a.keep)
    a.plant({"pine_b": 1.0, "birch_b": 0.9, "lime_b": 0.6}, g * (smooth(0.05, 0.4, noise(X, Z, 34, 3, 0.5, 335)) * 0.8 + 0.05), 6.0, (0.7, 1.0))
    a.plant({"bush_a": 0.8, "berry_a": 0.7, "bloom_a": 0.7}, g * (smooth(0.05, 0.4, noise(X, Z, 22, 3, 0.5, 336)) * 0.6 + 0.04), 3.0, (0.6, 1.0), wide=30)
    a.plant({"straw_a": 0.8, "daisy_a": 1.0, "poppy_a": 0.4}, a.garden * smooth(-0.05, 0.35, noise(X, Z, 26, 3, 0.5, 337)) * 0.55, 2.0, (0.7, 1.2))
    a.plant({"rock_a": 1.0, "rock_b": 1.0, "rock_c": 0.7, "rock_d": 1.0}, (1 - a.keep) * (1 - a.town) * smooth(-4.2, -2.4, H) * (np.abs(X - 60) > 46) * (smooth(0.6, 1.1, s) * 0.4 + a.rocky * smooth(16, 5, d) * smooth(-18, -4, d) * 0.9 + 0.03), 4.8, (0.6, 1.9), sink=0.15, tilt=0.12, tint=0.05)
    return a


# ---------------------------------------------------------------------------- the one with the palms

def palm():
    a = Isle("palm", -700, -1150, 196, -382, 15)
    town = (-430, -900, -110, -520)
    X, Z = a.X, a.Z
    a.coast([(-452, -936), (-380, -962), (-300, -966), (-220, -952), (-130, -944), (-62, -896), (-34, -810), (-30, -700), (-40, -600), (-66, -520), (-130, -470), (-240, -462),
             (-350, -470), (-440, -458), (-524, -484), (-592, -560), (-622, -660), (-614, -770), (-572, -868), (-516, -922)], 18, 130, [(-380, -970, -280, -900)], rocky=np.clip(a.blob(-620, -690, 110, 0.8) * 1.2, 0, 1))
    d = a.d
    a.shores(a.blob(-620, -690, 110, 0.8) * 1.2 * (d > -60), 8.0, 60.0)
    inland = smooth(8, 70, d)
    a.H += inland * (0.4 + 2.2 * (noise(X, Z, 90, 4, 0.5, 91) * 0.5 + 0.5))
    n = noise(X, Z, 120, 5, 0.5, 92, 1)
    a.H += inland * 27 * np.clip(1 - np.hypot(X + 535, (Z + 700) * 0.72) / 92, 0, 1) ** 1.2 * (0.6 + 0.6 * n)
    a.rain(60000, 11)
    # the reef: a ring of sandbanks round a shallow lagoon in the east, open where the boats go
    r = np.hypot(X + 84, Z + 706) + 9 * noise(X, Z, 60, 3, 0.5, 93)
    th = np.arctan2(Z + 706, X + 84)
    arc = smooth(1.42, 1.2, np.abs(th))
    bar = np.clip(0.55 + 0.9 * noise(th * 190, r * 0, 62, 3, 0.5, 94) - 1.4 * np.exp(-((th - 0.08) / 0.1) ** 2), 0, 1)
    inside = smooth(205, 185, r) * arc
    a.H = np.where(d < 0, mix(a.H, np.maximum(a.H, -3.0 + 0.8 * noise(X, Z, 26, 3, 0.5, 95)), inside), a.H)
    ring = np.exp(-((r - 206) / (13 + 9 * bar)) ** 2) * arc
    a.H = np.maximum(a.H, mix(-9.0, -1.9 + 3.3 * smooth(0.3, 0.75, bar), smooth(0.0, 0.8, ring)))
    a.reef = ring * smooth(0.3, 0.75, bar)
    a.pad(town, 0.0, 34)
    a.pad((-105, -724, -58, -560), 0.0, 22)                  # the station
    a.H = np.where(a.off((-356, -1100, -304, -890)) < 1, np.minimum(a.H, 0.25), a.H)       # nothing under the aeroplanes
    a.road([(-274, -600), (-300, -510), (-400, -498), (-486, -520), (-560, -600), (-580, -700), (-560, -800), (-500, -880), (-420, -924), (-330, -936),
            (-263, -918), (-268, -866)], "Sunburn Blvd", 3.4, 0.10, ends=(0.02, 0.02), soft=16)
    a.lawn(town, [(-274, -866, -134, -598)], "", [(-352, -900, -276, -520), (-134, -740, -110, -560)])
    a.spots.update({"lagoon": [10, 0, -700], "hill": [-535, 0, -700]})
    # the resort on the east beach (godot/scripts/resort.gd): level where the castles stand, and nothing growing in the way
    resort = [(-134, -804, -50, -796), (-98, -816, -80, -800), (-78, -866, -53, -839), (-74, -762, -54, -743), (-69, -798, -65, -714), (-64, -842, -53, -814), (-64, -787, -53, -760), (-72, -720, -52, -694), (-106, -810, -98, -803)]
    a.pad((-75, -860, -59, -844), 0.2, 9)
    a.pad((-73, -758, -61, -746), 0.4, 8)
    a.pad((-97, -815, -83, -804), 0.75, 8)

    def farms():
        t = np.maximum(fields.taken(a), a.off((-274, -866, -134, -598)) < 10)
        for r in ((-352, -900, -308, -520), (-320, -710, -262, -650), (-134, -716, -84, -672)) + tuple(resort):
            t = np.maximum(t, a.off(r) < 5)
        for r in a.roads:
            dd, _, _ = a.near(r["line"][:, [0, 2]], 16)
            t = np.maximum(t, dd < r["wide"] + 4.2)
        dd, _, _ = a.near(rail("palm")[:, [0, 2]], 40)
        ok = (a.forest < 0.25) & (t < 0.5) & (dd > 10) & (d > 24) & (a.steep < 0.34) & (a.H > -0.3)
        fields.fields(a, ok.astype(float), 74.0, {"pines": 1.6, "bananas": 1.3, "palms": 2.0, "corn": 0.9, "pasture": 1.0, "wild": 1.6}, 93, -0.22, 0.45, least=1200.0, low=(np.abs(X + 330) < 52).astype(float))
    cover(a, woods=lambda: np.clip(smooth(14, 40, d), 0, 1) * 0.8, hot=True, farms=farms)
    H, s, F = a.H, a.steep, a.forest
    a.garden = a.garden * (1 - a.tame)
    dd, _, _ = a.near(rail("palm")[:, [0, 2]], 40)
    a.keep = np.maximum(a.keep, smooth(9, 6, dd))
    for r in resort:
        a.keep = np.maximum(a.keep, a.off(r) < 1.5)
    a.keep = np.maximum(a.keep, np.hypot(X - 45, Z + 865) < 12)          # (somebody lives on that one)
    free = (1 - a.keep) * (1 - a.town) * (1 - 0.97 * a.tame) * smooth(SEA + 1.6, SEA + 2.4, H) * smooth(1.15, 0.85, s) * (a.off((-360, -1100, -300, -890)) > 6)
    fields.sow(a)
    hill = smooth(4, 10, H)
    a.plant({"jungle_a": 0.2 + hill, "jungle_b": 0.5 + hill, "palm_a": 1.0, "palm_c": 0.9, "palm_b": 0.5}, free * F * (0.45 + 0.45 * hill), 5.4, (0.78, 1.2))
    a.plant({"palm_a": 1.0, "palm_b": 1.1, "palm_c": 0.7}, free * smooth(46, 12, d) * (smooth(-0.15, 0.3, noise(X, Z, 50, 3, 0.5, 341)) * 0.75 + 0.06), 6.0, (0.8, 1.2))
    a.plant({"palm_b": 1.0}, (H > 0.1) * (1 - a.keep) * smooth(0.2, 0.5, a.reef) * 0.5, 6.5, (0.75, 1.0))
    a.plant({"jungle_c": 1.0, "banana_a": 0.9, "bloom_a": 0.7, "fern_a": 0.7, "bush_a": 0.4}, free * smooth(10, 24, d) * (F * 0.42 + 0.08), 3.0, (0.7, 1.3), wide=36)
    a.plant({"datepalm": 1.0}, free * smooth(20, 60, d) * 0.05, 10, (0.8, 1.15))
    # the town's gardens: palms in clumps, hibiscus, bananas; only low things by the runway
    g = a.garden * (1 - a.keep)
    far = smooth(38, 48, np.abs(X + 330))
    a.plant({"palm_a": 1.0, "palm_b": 1.2, "palm_c": 0.6, "datepalm": 0.7}, g * far * (smooth(0.0, 0.4, noise(X, Z, 36, 3, 0.5, 351)) * 0.8 + 0.05), 6.0, (0.75, 1.1))
    a.plant({"bloom_a": 1.0, "jungle_c": 0.7, "banana_a": 0.6, "bush_b": 0.4}, g * far * (smooth(0.05, 0.4, noise(X, Z, 24, 3, 0.5, 352)) * 0.6 + 0.04), 3.0, (0.7, 1.2), wide=30)
    a.plant({"straw_a": 0.7, "daisy_a": 1.0, "poppy_a": 0.8}, a.garden * smooth(-0.05, 0.35, noise(X, Z, 26, 3, 0.5, 353)) * 0.5, 2.2, (0.7, 1.2))
    a.plant({"rock_a": 1.0, "rock_b": 1.0, "rock_c": 0.5, "rock_d": 1.0}, (1 - a.keep) * (1 - a.town) * smooth(-3.6, -2.0, H) * (smooth(0.6, 1.1, s) * 0.4 + a.rocky * smooth(14, 4, d) * smooth(-14, -4, d) * 0.7 + 0.008), 5.4, (0.6, 1.5), sink=0.15, tilt=0.12, tint=0.05)
    return a


# ---------------------------------------------------------------------------- round the city

def home():
    """What the city stands on: the beach and the headland in the north, the yacht harbour, the hills with the villas
    in the east, and all of Crate Island that isn't concrete."""
    a = Isle("home", -226, -434.7, 1054, 589.3, 16)
    X, Z = a.X, a.Z
    d = a.coast([
        # the city's: from the country's coast along the beach, round the Sore Thumb, the harbour, the hills, the port
        [(-300, -206), (-226, -205.5), (-178, -212), (-130, -236), (-86, -250), (-46, -234), (-10, -206), (34, -193), (74, -204), (104, -230), (128, -238), (152, -224), (178, -228), (210, -256), (238, -298), (282, -334),
         (336, -350), (390, -338), (428, -298), (442, -244), (426, -192), (438, -140), (464, -90), (458, -36), (424, -2), (384, 20), (354, 30), (338, 38), (334, 110),
         (338, 184), (362, 190), (404, 172), (450, 164), (494, 180), (526, 214), (552, 254), (588, 288), (640, 302), (696, 294), (752, 290), (802, 310), (832, 352),
         (828, 404), (796, 448), (748, 478), (690, 496), (628, 502), (566, 488), (508, 478), (454, 468), (406, 442), (368, 414), (346, 398), (300, 384), (-140, 384), (-300, 384)],
        # Crate Island's
        [(588, 40), (590, -14), (612, -46), (660, -70), (716, -82), (772, -76), (826, -98), (884, -106), (938, -78), (966, -26), (960, 38), (980, 96), (968, 160), (932, 208), (888, 244),
         (838, 256), (800, 226), (700, 224), (596, 224), (590, 120)]],
        15, 115, [(-240, -216, -210, -196), (330, 44, 356, 182), (572, -14, 594, 226), (596, 218, 800, 236), (-230, 380, 340, 396)], 1.6, [TOWN, CRATE])
    b = lambda *q: a.blob(*q)
    # the city's beach: sand all the way up to the promenade, dunes behind it (not on the rocks of the Elbow)
    bay = smooth(236, 190, X + 0.35 * (Z + 200)) * (Z < -130) * (1 - np.clip(b(-88, -262, 104, 0.55) * 2.2, 0, 1))
    rocky = np.clip(b(-88, -250, 78, 0.6) * 1.5 + smooth(-268, -316, Z) * smooth(232, 282, X) * 1.1 + b(440, -244, 70, 0.6) * 1.3 + b(462, -64, 60, 0.6) * 1.1
                    + b(452, 168, 72, 0.6) * 1.2 + b(536, 236, 56, 0.6) + smooth(752, 800, X) * smooth(262, 300, Z) * 1.1 + b(690, 500, 74, 0.6) * 1.2 + b(452, 470, 60, 0.6)
                    + b(890, -100, 90, 0.6) * 1.4 + b(972, -20, 80, 0.6) * 1.2 + b(975, 110, 60, 0.5) + b(700, -80, 60, 0.6), 0, 1)
    # (sand lies in long smooth curves; only rock is ragged)
    d = a.d = mix(blur(d, 22), d, np.clip(rocky * 1.6, 0, 1))
    a.shores(rocky, 8.5)
    inland = smooth(5, 70, d) * (1 - bay)
    a.beachy = 70 * bay
    # (no gullies in the sand)
    a.soft = np.minimum(a.soft, np.clip(rocky * 1.5 + smooth(14, 40, d) * (1 - bay), 0, 1)).astype(np.float32)
    n = noise(X, Z, 150, 5, 0.5, 92, 1)
    w = 26 * noise(X, Z, 170, 3, 0.5, 93)
    a.H += inland * (0.7 + 3.2 * (noise(X, Z, 120, 4, 0.5, 91) * 0.5 + 0.5))
    for x, z, r_, h, k in ((340, -236, 128, 30, 1.0), (402, -112, 92, 17, 1.0), (432, 292, 118, 33, 1.0), (690, 392, 172, 50, 0.86), (606, 436, 96, 14, 1.0), (772, 356, 84, 18, 1.0),
                           (906, 44, 98, 38, 1.0), (904, 176, 74, 14, 1.0)):
        a.H += smooth(3, 52, d) * h * np.clip(1 - np.hypot((X - x + w) * k, Z - z - w * 0.6) / r_, 0, 1) ** 1.25 * (0.72 + 0.44 * n)
    # the valley between the hills
    v = np.abs(X - 520 - 22 * noise(Z, Z * 0, 150, 2, 0.5, 94))
    a.H = mix(a.H, np.minimum(a.H, 1.5 + 0.10 * np.maximum(v - 10, 0)), smooth(72, 24, v) * smooth(140, 180, Z) * smooth(4, 20, d))
    a.rain(150000, 16, 56, 0.26)
    a.scree(1.3, 16)
    strip = bay * smooth(-196, -176, Z)
    a.H = mix(a.H, 0.14 + 0.10 * noise(X, Z, 19, 2, 0.5, 97), strip)
    # (dunes behind it, with a way through wherever the railing of the promenade has a gap)
    way = np.abs((X + 213.8 + 11.22) % 22.44 - 11.22)
    dune = smooth(5, 9, np.abs(X - 154)) * bay * smooth(-140.5, -146, Z) * smooth(-167, -159, Z + 5 * noise(X, Z, 40, 2, 0.5, 98)) * smooth(1.6, 5.0, way)
    a.dune = dune * smooth(-0.25, 0.5, noise(X, Z, 21, 3, 0.5, 95) + 0.25)
    a.H += a.dune * 1.15
    a.pad(TOWN, 0.0, 9)
    a.pad(CRATE, 0.0, 26)
    streets(a)
    # the city and the island's concrete stand on ground of their own
    for r in (TOWN, CRATE):
        q = np.minimum(np.minimum(X - r[0], r[2] - X), np.minimum(Z - r[1], r[3] - Z))
        a.slab(r)
        a.H = np.where(q > 7.0, FLOOR - 1, a.H)
    a.H = np.where((np.abs(Z - TOWN[1]) < 0.5) & (X > TOWN[0] - 1) & (X < TOWN[2] + 1), 0.004, a.H)      # (the sand comes right up to the boards)
    # quays: the port, the yacht harbour's and Crate Island's in the west and the south
    for u, v0, v1, V in ((Z - TOWN[3], TOWN[0], 346, X), (X - TOWN[2], 36, 186, Z), (CRATE[0] - X, CRATE[1], CRATE[3], Z), (Z - CRATE[3], CRATE[0], 806, X)):
        # (behind the wall the ground drops away too, where nobody sees it)
        a.H = mix(a.H, np.minimum(a.H, -7.5), (u > -3.5) * smooth(60, 34, u) * smooth(-2, 12, np.minimum(V - v0, v1 - V)))
    # over the strait to the docks: off the hill, across the water, and between two bollards to the first corner
    a.road([(546, 305), (554, 290), (559, 270), (560, 248), (560, 226), (565, 207), (576, 196.5), (588, 194.5), (610, 194.5), (640, 191), (664, 186)], "Long Haul Rd", 3.6, 0.11,
           ends=(None, 0.03), soft=9, high=(None, 4.0, 5.0, 6.0, 5.6, 3.9, 1.7, 0.03, 0.03, 0.03, 0.03), over=True)
    seam(a)
    links(a)
    lots(a)
    a.shore = np.minimum(d, a.pond)
    a.litter = 0.55
    thumb = smooth(-60, -150, Z) * smooth(200, 250, X)
    crate = smooth(700, 760, X) * smooth(250, 200, Z) + smooth(560, 600, X) * smooth(20, -10, Z)

    def farms():
        # (Crate Island's green side, and vineyards on the slopes over the harbour)
        t = fields.taken(a)
        for r in (TOWN, CRATE):
            t = np.maximum(t, a.off(r) < 5)
        for r in a.roads:
            dd, _, _ = a.near(r["line"][:, [0, 2]], 16)
            t = np.maximum(t, dd < r["wide"] + 4.2)
        for r in ("palm", "snow", "crate", "volcano", "cove"):
            dd, _, _ = a.near(rail(r)[:, [0, 2]], 40)
            t = np.maximum(t, dd < 10)
        for q in a.things["villas"]:
            t = np.maximum(t, np.hypot(X - q[0], Z - q[2]) < 24)
        ok = (a.forest < 0.2) & (t < 0.5) & (a.keep < 0.4) & (d > 16) & (a.steep < 0.40) & (a.H > -0.2) & ((X > 590) & (Z < 262) | (X > 344) & (X < 460) & (Z > -140) & (Z < 10))
        fields.fields(a, ok.astype(float), 64.0, {"vines": 2.0, "pasture": 1.5, "olives": 0.9, "hay": 0.8, "sunflower": 0.7, "wheat": 0.8, "wild": 0.3}, 97, 0.2, 0.8, least=900.0)
    cover(a, woods=lambda: np.clip(smooth(2.4, 9, a.H) * smooth(10, 32, d) * (0.92 + 0.35 * thumb) - 0.2 * (1 - thumb) * smooth(1.0, 0.0, np.abs(noise(X, Z, 90, 2, 0.5, 96)) * 4), 0, 1), farms=farms)
    # ---- what grows there
    F, H, s = a.forest, a.H, a.steep
    fields.sow(a)
    free = (1 - a.keep) * (1 - a.town) * (1 - 0.97 * a.tame) * smooth(SEA + 1.6, SEA + 2.6, H) * smooth(1.15, 0.85, s)
    sand = a.sorts["sand"] / np.maximum(sum(a.sorts.values()), 1e-4)
    green = free * (1 - sand)
    hills = smooth(330, 350, X) * smooth(150, 190, Z) * smooth(600, 560, Z)
    # woods: pines like umbrellas, dark cypresses between them, broad trees lower down
    a.plant({"stonepine_a": 1.5 + 0.5 * thumb, "pine_a": 0.9 * thumb + 0.35, "pine_b": 0.6 * thumb + 0.2, "cypress_a": 0.9 * hills + 0.12, "oak_b": 0.35 * (1 - thumb), "birch_b": 0.7 * crate, "birch_a": 0.6 * crate},
            F * green * 0.95, 5.8, (0.70, 1.12), wide=46, sink=0.06)
    # and a few out in the open, in twos and threes
    lone = smooth(0.34, 0.56, noise(X, Z, 54, 3, 0.5, 402)) * 0.8 + 0.03
    a.plant({"stonepine_a": 1.0, "cypress_a": 1.1 * hills + 0.05, "lime_b": 0.35 * (1 - crate), "palm_b": 0.5 * smooth(8, 3, H) * (1 - crate), "oak_a": 0.3, "birch_b": 0.8 * crate}, (1 - F) * green * lone * smooth(9, 22, a.shore) * smooth(0.7, 0.4, s), 7.5, (0.7, 1.1), wide=40, sink=0.05)
    # an avenue of cypresses up the hill, palms along the shore
    for name, off, gap, k in (("Upper Crust Dr", 6.4, 8.5, "cypress_a"), ("Sourdough Ln", 5.4, 12.0, "cypress_a"), ("Hitchhiker Rd", 7.0, 17.0, "stonepine_a")):
        for r_ in [r for r in a.roads if r["name"] == name]:
            p = a.beside(r_["line"], off, gap, shake=0.25)
            near = np.min([np.where(q is r_, 99.0, np.hypot(q["line"][:, 0][:, None] - p[:, 0], q["line"][:, 2][:, None] - p[:, 1]).min(0)) for q in a.roads], 0)
            on = (noise(p[:, 0], p[:, 1], 130, 2, 0.5, 404) > -0.18) & (near > 6.5) & (a.at(a.shore, p[:, 0], p[:, 1]) > 6) & (a.at(a.steep, p[:, 0], p[:, 1]) < 0.9)
            a.plant({k: 1.0}, None, gap, (0.82, 1.08), spots=p[on])
    p = np.array([[x, 296 + 7 * math.sin(x * 0.045)] for x in np.arange(604, 740, 9.0)] + [[x + 4 * math.sin(x * 1.7), -171.5 - 3.5 * math.sin(x)] for x in np.arange(-214, 214, 15.0)])
    a.plant({"palm_a": 1.0, "palm_b": 0.8, "datepalm": 0.6}, None, 8, (0.85, 1.12), spots=p[(a.at(a.keep, p[:, 0], p[:, 1]) < 0.2) & (a.at(a.H, p[:, 0], p[:, 1]) > SEA + 0.9)])
    # bushes, flowers, tall dry grass
    rim = np.clip(blur((F > 0.4).astype(float), 22) * (1 - blur((F > 0.4).astype(float), 22)) * 4, 0, 1)
    a.plant({"bush_a": 1.0, "bush_b": 0.8, "bloom_a": 0.9, "berry_a": 0.25}, green * np.clip(rim * 0.6 + F * 0.14 + 0.045, 0, 1), 3.4, (0.65, 1.25), wide=30)
    mead = (1 - F) * green * smooth(0.6, 0.3, s)
    a.plant({"daisy_a": 1.0, "poppy_a": 1.2}, mead * smooth(0.14, 0.42, noise(X, Z, 44, 3, 0.5, 406)) * 0.85, 1.9, (0.8, 1.3), wide=26)
    a.plant({"straw_a": 1.0}, np.maximum(mead * smooth(0.1, 0.45, noise(X, Z, 38, 3, 0.5, 407)) * 0.75, (1 - a.keep) * smooth(0.25, 0.6, a.dune) * 0.95), 1.6, (0.75, 1.3))
    a.plant({"log_a": 1.0, "stump_a": 1.0}, green * F * 0.10 * (thumb + crate), 13, (0.8, 1.2))
    # stones
    stony = smooth(0.55, 0.95, s) * 0.45 + a.rocky * smooth(16, 5, a.d) * smooth(-14, -4, a.d) * 0.8 + 0.006
    a.plant({"rock_a": 1.0, "rock_b": 0.9, "rock_c": 0.45, "rock_d": 1.2}, (1 - a.keep) * (1 - a.town) * smooth(-3.6, -2.0, H) * stony * (a.shore > 3), 6.0, (0.6, 1.6), sink=0.18, tilt=0.12, tint=0.05)
    return a


def seam(a):
    """Along x = -226 the country goes on: the two have to meet at the same height."""
    b = json.load(open(os.path.join(RAW, "country.json")))
    h = np.fromfile(os.path.join(RAW, "country_h.bin"), np.float32).reshape(b["nz"], b["nx"])
    y = np.interp(a.Z[:, 0], b["z0"] + np.arange(b["nz"]) * STEP, h[:, -1])
    k = smooth(30, 0, a.X - a.x0)
    out = (a.Z < TOWN[1] - 0.5) | (a.Z > TOWN[3] + 0.5)
    a.H = np.where(out, mix(a.H, y[:, None], k), a.H)


TOWN = (-226.0, -136.9, 342.0, 389.3)       # (in the north the boards of the promenade end there, and the sand begins)
CLUB = (523, 317, 30, 20, 0.0)              # the golf club's house: x, z, how wide, how deep, which way it looks (north)


def lots(a):
    """Where the villas stand: along the roads over the hills, their fronts to the road, on level ground of their own.
    a.things["villas"] = [[x, y, z, yaw, how high above the sea it looks out]…]"""
    W, D = 29.0, 27.0                       # a plot's front, and how deep it is
    lines = [r for r in a.roads if r["name"] in ("Upper Crust Dr", "Sourdough Ln", "Rolling Dough Rd")]
    every = [np.vstack([r["line"][:, [0, 2]]]) for r in a.roads]
    lines_ = [rail("cove"), rail("volcano")]
    u, v = np.meshgrid(np.linspace(-0.5, 0.5, 8), np.linspace(-0.5, 0.5, 8))
    found = []
    for k, r in enumerate(lines):
        p = r["line"]
        s = lengths(p[:, [0, 2]])
        for at in np.arange(34.0, s[-1] - 34.0, 3.0):
            i = int(np.searchsorted(s, at))
            t = p[min(i + 3, len(p) - 1), [0, 2]] - p[max(i - 3, 0), [0, 2]]
            t = t / np.linalg.norm(t)
            for side in (-1.0, 1.0):
                out = np.array([-t[1], t[0]]) * side                 # (away from the road)
                mid = p[i, [0, 2]] + out * (r["wide"] + 2.6 + D * 0.5)
                yaw = math.atan2(out[0], out[1])                      # (its front looks back at the road)
                c, q = math.cos(yaw), math.sin(yaw)
                x = mid[0] + (u * W) * c + (v * D) * q
                z = mid[1] - (u * W) * q + (v * D) * c
                h = a.at(a.H, x, z)
                if a.at(a.d, x, z).min() < 13 or x.min() < 352 or a.at(np.maximum(np.maximum(a.mown, a.bunker), smooth(4, 0, a.pond)), x, z).max() > 0.02:
                    continue
                if min(np.hypot(q_[:, 0][:, None] - x.ravel(), q_[:, 2][:, None] - z.ravel()).min() for q_ in lines_) < 7 or np.hypot(x - CLUB[0], z - CLUB[1]).min() < 19:
                    continue          # (the railway comes through there; and there's the club)
                near = min(np.hypot(q_[:, 0][:, None] - x.ravel(), q_[:, 1][:, None] - z.ravel()).min() for q_ in every)
                if near < r["wide"] + 1.6:
                    continue
                y = p[i, 1]
                cut = max(h.max() - y, 0) + max(y - h.min(), 0) * 1.2
                if cut > 15:
                    continue
                found.append((cut * 0.6 - 0.10 * y, mid, yaw, y, out))
    found.sort(key=lambda e: e[0])
    kept = []
    for e in found:
        if all(np.hypot(*(e[1] - o[1])) > 33.0 for o in kept):
            kept.append(e)
    a.things["villas"] = []
    for _, mid, yaw, y, out in sorted(kept, key=lambda e: (e[1][0] > 520, e[1][0] + e[1][1])):
        # (a little above the road, or below it where the hill falls away)
        h = float(np.clip(a.at(a.H, mid[0], mid[1]) - y, -0.5, 0.9)) + y
        h = a.plot(mid[0], mid[1], W - 3, D - 2, yaw, h, 11.0)
        a.things["villas"].append([round(float(mid[0]), 2), round(h, 3), round(float(mid[1]), 2), round(yaw, 4)])
        a.keep = np.maximum(a.keep, _box(a, mid[0], mid[1], W - 1, D + 5, yaw, 2.0))
    x, z, w, deep, yaw = CLUB
    y = a.plot(x, z, w, deep, yaw, None, 9.0)
    a.things["club"] = [x, round(y, 3), z, yaw]
    a.keep = np.maximum(a.keep, _box(a, x, z, w, deep, yaw, 2.0))
    # what else stands there (make_shore.py, make_harbour.py; scripts/shore.gd puts it up): on level ground, or only
    # without trees in front of it
    end = [r for r in a.roads if r["name"] == "Hitchhiker Rd"][0]["line"][-1]
    for name, x, z, w, deep, yaw, y, margin in (("letters", 357, 306, 50, 7, 1.745, 9.1, 5.0), ("fort", 326, -238, 25, 23, -math.pi / 2, float(end[1]), 6.0), ("bar", -94, -222, 15, 12, 0.0, None, 7.0)):
        y = a.plot(x, z, w, deep, yaw, y, margin)
        a.things[name] = [x, round(y, 3), z, yaw]
        a.keep = np.maximum(a.keep, _box(a, x, z, w + 3, deep + 3, yaw, 2.0))
    for x, z, w, deep, yaw in ((347, 304.4, 50, 14, 1.745), (337, -238, 12, 14, 0.0), (706, 300, 30, 22, 0.0), (854, 45, 50, 30, math.pi / 2), (-90, -176, 5, 80, 0.0)):
        a.keep = np.maximum(a.keep, _box(a, x, z, w, deep, yaw, 3.0))
    # nothing tall under the railways
    for p in lines_:
        dd, _, _ = a.near(p[:, [0, 2]], 40)
        a.keep = np.maximum(a.keep, smooth(7.5, 5.0, dd))
    # (what was levelled mustn't bury the roads)
    for r in a.roads:
        a.lay(r["line"][:, [0, 2]], r["line"][:, 1], r["wide"], 1.2, off=r.get("off"))


def _box(a, x, z, w, deep, yaw, soft):
    """1 on the turned rectangle, 0 from `soft` metres outside it on."""
    c, s = math.cos(yaw), math.sin(yaw)
    p, q = a.X - x, a.Z - z
    return smooth(soft, 0.0, np.hypot(np.maximum(np.abs(p * c - q * s) - w * 0.5, 0), np.maximum(np.abs(p * s + q * c) - deep * 0.5, 0)))

# The golf course (it's a short one): [tee, bends…, hole], how wide the fairway is, and its bunkers [x, z, r].
HOLES = [
    ([(500, 318), (506, 356), (522, 392)], 9.0, [(512, 398, 4.5), (532, 384, 4.0)]),
    ([(546, 404), (552, 372), (546, 338)], 9.0, [(536, 334, 4.0), (556, 346, 3.6), (560, 384, 4.2)]),
    ([(566, 350), (584, 384), (582, 420), (560, 432)], 8.5, [(572, 408, 4.0), (550, 424, 3.6)]),
]
POND = (524, 358, 13.0)


def links(a):
    """Greens, fairways and bunkers: a.mown (0..1), a.stripes (which way the mower went), a.bunker."""
    X, Z = a.X, a.Z
    a.mown = np.zeros(X.shape)
    a.stripes = np.zeros(X.shape)
    a.bunker = np.zeros(X.shape)
    flat = blur(a.H, 9)
    for k, (line, wide, traps) in enumerate(HOLES):
        p = even(spline(line, False, 2.0), 2.0)
        dd, ss, _ = a.near(p, 40)
        w = wide + 2.2 * noise(X, Z, 24, 2, 0.5, 520 + k)
        q = smooth(w + 1.2, w - 1.2, dd)
        x, z = line[-1]
        g = np.hypot(X - x, Z - z) + 1.4 * noise(X, Z, 12, 2, 0.5, 530 + k)
        q = np.maximum(q, smooth(9.6, 7.6, g))
        t = np.hypot(X - line[0][0], Z - line[0][1])
        q = np.maximum(q, smooth(6.0, 4.4, t))
        a.H = mix(a.H, flat, q * 0.8)
        a.stripes = np.where(q > 0.05, np.where(g < 8.4, 0.92, 0.5 + 0.34 * np.sign(np.sin(ss * math.pi / 5.0))), a.stripes)
        a.mown = np.maximum(a.mown, q)
        # (level where the ball has to go in, and where they start)
        for cx, cz, r in ((x, z, 8.0), (line[0][0], line[0][1], 4.5)):
            y = float(a.at(flat, cx, cz))
            a.H = mix(a.H, y + 0.15, smooth(r + 5, r - 1, np.hypot(X - cx, Z - cz)))
        a.spots["hole%d" % (k + 1)] = [x, float(a.at(a.H, x, z)), z]
        a.spots["tee%d" % (k + 1)] = [line[0][0], float(a.at(a.H, line[0][0], line[0][1])), line[0][1]]
    for _, _, traps in HOLES:
        for x, z, r in traps:
            q = smooth(r + 1.0, r - 1.2, np.hypot(X - x, Z - z) + 1.3 * noise(X, Z, 7, 2, 0.5, 541))
            a.H -= 0.75 * q
            a.bunker = np.maximum(a.bunker, q)
            a.mown = a.mown * (1 - q)
    x, z, r = POND
    e = np.hypot(X - x, (Z - z) * 1.25) - r + 3.0 * noise(X, Z, 20, 2, 0.5, 542)
    a.H = np.where(e < 14, np.minimum(a.H, np.where(e < 0, SEA + np.maximum(e * 0.4, -2.2), SEA + 0.34 * e)), a.H)
    a.mown *= smooth(1.5, 4.0, e)
    a.wet = smooth(3.0, 0.5, e)
    a.pond = e
    a.keep = np.maximum(a.keep, np.clip(np.maximum(a.mown, a.bunker) * 1.6, 0, 1))


def streets(a):
    a.road([(288, 201.3), (318, 201.3), (346, 204), (376, 214), (404, 226), (440, 226), (474, 240), (500, 270), (532, 296), (566, 318), (604, 330), (644, 336), (690, 326), (736, 328), (778, 350),
            (784, 392), (756, 428), (712, 444), (664, 452), (618, 462), (570, 452), (520, 432), (478, 424), (440, 412), (408, 386), (380, 358), (352, 338), (322, 329.3), (288, 329.3)],
           "Upper Crust Dr", 3.8, 0.10, ends=(0.02, 0.02), soft=20)
    a.road([(474, 240), (470, 272), (446, 288), (418, 284), (404, 304), (424, 324), (452, 326), (472, 346), (466, 378), (440, 412)], "Sourdough Ln", 3.2, 0.155, soft=12)
    a.road([(566, 318), (590, 356), (626, 372), (664, 366), (700, 366), (724, 388), (706, 412), (676, 410), (650, 392)], "Rolling Dough Rd", 3.2, 0.14, soft=14)
    a.road([(288, -118.7), (320, -120), (352, -134), (384, -160), (398, -200), (388, -246), (354, -272), (318, -262), (302, -226), (322, -196), (346, -212), (342, -238)], "Hitchhiker Rd", 3.6, 0.11, ends=(0.02, None), soft=18)
    a.road([(384, -160), (412, -130), (428, -90), (420, -48), (386, -16), (346, 4), (316, 9.3), (288, 9.3)], "Hitchhiker Rd", 3.6, 0.10, ends=(None, 0.02), soft=18)


# ---------------------------------------------------------------------------- what covers it all

def cover(a, woods, cold=False, hot=False, heath=False, farms=None):
    """The ground's sorts, out of its height, its slope and what was said about it."""
    X, Z, d, H = a.X, a.Z, a.d, a.H
    s = a.slopes(blur(H, 5, 1))
    n1 = noise(X, Z, 60, 4, 0.5, a.seed + 101)
    n2 = noise(X, Z, 18, 3, 0.5, a.seed + 102)
    n3 = noise(X, Z, 210, 3, 0.5, a.seed + 103)
    paved = getattr(a, "paved", np.zeros(X.shape))
    w = {k: np.zeros(X.shape) for k in SORTS}
    clearing = smooth(0.34, 0.60, noise(X, Z, 105, 3, 0.5, a.seed + 104))
    forest = np.clip(woods() * 1.5 - 0.42 + n3 * 0.85 + n1 * 0.45 - clearing * 1.1, 0, 1)
    forest = smooth(0.12, 0.6, forest) * (1 - a.town) * smooth(1.3, 3.0, H) * (1 - np.clip(paved * 1.2, 0, 1)) * (1 - getattr(a, "field", np.zeros(X.shape)))
    a.forest = forest
    a.steep = s
    if farms:
        farms()
        forest = a.forest = forest * (1 - np.clip(a.tame * 1.2, 0, 1))
    left = np.ones(X.shape)

    def put(name, k):
        nonlocal left
        k = np.clip(k, 0, 1) * left
        w[name] += k
        left -= k
    if hasattr(a, "lots"):
        put("gravel", a.lots)
    for k, v in getattr(a, "yards", {}).items():
        put(k, v * 0.94)
    if hasattr(a, "lava"):
        put("snow", a.lava)             # (the fifth sort: lava on this one)
    if hasattr(a, "mown"):
        put("sand", a.bunker)
        put("snow", a.mown)             # (and mown lawn on that one)
    if hasattr(a, "field"):
        put("dirt", a.field * 0.9)
    for r in a.roads:
        if r["sort"] == "dirt":
            dd, _, _ = a.near(r["line"][:, [0, 2]], 16)
            put("dirt", smooth(r["wide"] + 1.6 + n2, r["wide"] - 0.6, dd))
        elif r["sort"] == "road":
            dd, _, _ = a.near(r["line"][:, [0, 2]], 16)
            put("gravel", smooth(r["wide"] + 1.7 + 0.7 * n2, r["wide"] + 0.2, dd))
    if hasattr(a, "quarry"):
        q = blur(a.quarry, 4, 1)
        put("rock", q * smooth(0.5, 1.0, s))
        put("gravel", q)
    steep = smooth(0.62 + 0.1 * n2, 0.95 + 0.1 * n2, s)
    if cold:
        put("snow", a.ice * 0.0)
        put("rock", smooth(0.95 + 0.2 * n2, 1.35 + 0.2 * n2, s) * smooth(-0.5, 1.5, H))
        shore = np.maximum(smooth(9 + 5 * n1 + 2 * n2, 4 + 4 * n1, d) * smooth(2.6, 1.2, H), smooth(-0.3, -0.7, H))
        put("gravel", shore * (1 - 0.5 * a.rocky))
        put("rock", shore)
        put("snow", np.ones(X.shape))
    else:
        put("rock", steep * smooth(-6.0, -1.0, H))
        wide = 15 + 9 * n1 + 3 * n2 + getattr(a, "beachy", 0.0)
        beach = np.maximum(smooth(wide + 5, wide - 3, d) * smooth(2.4, 1.2, H + 0.5 * n2), smooth(-0.35, -0.75, H))
        beach = np.maximum(beach, getattr(a, "wet", np.zeros(X.shape)) * 0.8)
        beach = np.maximum(beach, smooth(0.1, 0.3, getattr(a, "reef", np.zeros(X.shape))) * smooth(1.1, 0.5, H + 0.4 * n2))
        put("gravel", beach * np.clip(a.rocky * 1.3 - 0.35 + 0.5 * n2, 0, 1))
        put("sand", beach)
        if hot and hasattr(a, "lava"):
            r = np.hypot(X - 948, Z - 946)
            put("ash", smooth(34, 62, H + 14 * n1) + smooth(16, 3, distance(a.lava > 0.4)))
            put("ash", smooth(230, 160, r + 40 * n1) * 0.55)
        put("rock", smooth(0.42, 0.62, s + 0.18 * n1) * smooth(30, 80, H) * 0.6)
        put("litter", forest * getattr(a, "litter", 0.92))
        put("dirt", smooth(0.56, 0.85, n1 * 0.5 + 0.5 + 0.12 * n2) * (0.24 if not heath else 0.2) * (1 - a.town))
        put("grass", np.ones(X.shape))
    a.sorts = w
    a.steep = s


# ---------------------------------------------------------------------------- out

def finish(a):
    n = a.normals()
    # what lies in a hollow gets less light, what sticks out a bit more
    hollow = np.clip(0.5 + (blur(a.H, 14) - a.H) * -0.05 + (blur(a.H, 50) - a.H) * -0.012, 0, 1)
    known = json.load(open(os.path.join(HERE, "plant_raw", "plants.json")))
    trees = {k: v["far"][0] for k, v in known.items() if "far" in v}
    a.dry()
    under = a.canopy({k: known[k]["r"] for k in trees})
    hollow = np.clip(hollow * (1 - 0.42 * under), 0, 1)
    dry = np.clip(0.5 + 0.5 * noise(a.X, a.Z, 140, 4, 0.55, a.seed + 201), 0, 1)
    if hasattr(a, "stripes"):
        dry = mix(dry, a.stripes, np.clip(a.mown * 2, 0, 1))         # (mown lawn: which way the mower went)
    lie = np.stack([n[..., 0] * 0.5 + 0.5, n[..., 2] * 0.5 + 0.5, hollow, dry], -1)
    s = np.stack([a.sorts[k] for k in SORTS], -1)
    s = s / np.maximum(s.sum(-1, keepdims=True), 1e-4)
    q = lambda v: np.clip(np.round(v * 255), 0, 255).astype(np.uint8)
    base = os.path.join(RAW, a.name)
    groves = a.write_plants(base + "_p.bin", trees)
    a.H.astype(np.float32).tofile(base + "_h.bin")
    q(lie).tofile(base + "_lie.bin")
    q(s[..., :4]).tofile(base + "_a.bin")
    q(s[..., 4:]).tofile(base + "_b.bin")
    if hasattr(a, "parcel"):
        a.parcel.astype(np.uint8).tofile(base + "_f.bin")
    elif os.path.exists(base + "_f.bin"):
        os.remove(base + "_f.bin")
    info = {"groves": groves, "name": a.name, "x0": a.x0, "z0": a.z0, "nx": a.nx, "nz": a.nz, "step": STEP, "sorts": SORTS, "spots": {k: [round(float(x), 2) for x in v] for k, v in a.spots.items()},
            "things": a.things, "roads": [{"name": r["name"], "sort": r["sort"], "wide": r["wide"], "closed": r["closed"], "line": [[round(float(x), 3) for x in p] for p in r["line"]]} for r in a.roads]}
    json.dump(info, open(base + ".json", "w"))
    if PREVIEW:
        a.picture(os.path.join(PREVIEW, a.name + ".png"), float(os.environ.get("ISLE_SCALE", "1")))
    count = {k: sum(len(q) for q in v) for k, v in a.plants.items()}
    print("GROWS %s: %d trees, %d others, %d groups: %s" % (a.name, sum(n for k, n in count.items() if k in trees), sum(n for k, n in count.items() if k not in trees), sum(len(t[2]) for g in groves for t in g[3]), count))
    print("ISLE %s %dx%d high %.1f land %.2f km2 roads %d m" % (a.name, a.nx, a.nz, a.H.max(), (a.H > SEA).sum() * STEP * STEP / 1e6, sum(lengths(r["line"][:, [0, 2]])[-1] for r in a.roads)))


# ---------------------------------------------------------------------------- the sea's chart

MAIN = (-226.0, -136.9, 342.0, 389.3)
AIRPORT = (-420.0, -120.0, -226.0, 330.0)
CRATE = (583.0, -20.0, 833.0, 230.0)


def coast():
    """What the sea has to know about the shore, all round the map: how far it is to the waterline (negative on
    land), how much of a beach the nearest shore is, how deep the water is, and whether it's a lake."""
    books = [json.load(open(os.path.join(RAW, k + ".json"))) for k in ISLES]
    m = 104.0
    x0 = min([b["x0"] for b in books] + [MAIN[0]]) - m
    z0 = min([b["z0"] for b in books] + [MAIN[1]]) - m
    x1 = max([b["x0"] + (b["nx"] - 1) * STEP for b in books] + [CRATE[2]]) + m
    z1 = max([b["z0"] + (b["nz"] - 1) * STEP for b in books] + [MAIN[3]]) + m
    x0, z0 = math.floor(x0 / STEP) * STEP, math.floor(z0 / STEP) * STEP
    nx, nz = int(math.ceil((x1 - x0) / STEP)), int(math.ceil((z1 - z0) / STEP))
    X, Z = np.meshgrid(x0 + (np.arange(nx) + 0.5) * STEP, z0 + (np.arange(nz) + 0.5) * STEP)
    H = np.full(X.shape, FLOOR)
    beach = np.zeros(X.shape)
    for b in books:
        h = np.fromfile(os.path.join(RAW, b["name"] + "_h.bin"), np.float32).reshape(b["nz"], b["nx"]).astype(float)
        u, v = (X - b["x0"]) / STEP, (Z - b["z0"]) / STEP
        ok = (u >= 0) & (v >= 0) & (u <= b["nx"] - 1) & (v <= b["nz"] - 1)
        i, j = np.clip(u.astype(int), 0, b["nx"] - 2), np.clip(v.astype(int), 0, b["nz"] - 2)
        u, v = u - i, v - j
        y = (h[j, i] * (1 - u) + h[j, i + 1] * u) * (1 - v) + (h[j + 1, i] * (1 - u) + h[j + 1, i + 1] * u) * v
        gz, gx = np.gradient(h, STEP)
        flat = smooth(0.30, 0.12, blur(np.hypot(gx, gz), 10))[np.clip(np.round((Z - b["z0"]) / STEP).astype(int), 0, b["nz"] - 1), np.clip(np.round((X - b["x0"]) / STEP).astype(int), 0, b["nx"] - 1)]
        H = np.where(ok, np.maximum(H, y), H)
        beach = np.where(ok, flat, beach)
    for r in (MAIN, AIRPORT, CRATE):
        q = (X > r[0]) & (X < r[2]) & (Z > r[1]) & (Z < r[3])
        H = np.where(q, 0.0, H)
        beach = np.where((np.maximum(np.maximum(r[0] - X, X - r[2]), np.maximum(r[1] - Z, Z - r[3])) < 5) & (H <= 0.05) & (np.abs(X - r[0]) > 5), 0.0, beach) if r is not AIRPORT else beach
    dry = H > SEA
    d = np.asarray(distance(dry) - distance(~dry), float)
    d += np.where(d > 0, -1.0, 1.0)                 # (from the edge between two cells, not from the middle of one)
    # how shallow the shore is goes for the water in front of it too
    near = (np.abs(d) < 7).astype(float)
    b = np.zeros(X.shape)
    left = np.ones(X.shape)
    for r in (10, 30, 80, 200):
        k = blur(near, r)
        w = np.clip(k * 40, 0, 1) * left
        b += w * blur(near * beach, r) / np.maximum(k, 1e-6)
        left -= w
    b = np.clip(b, 0, 1)
    real = SEA - H
    far = mix(5.0 + np.maximum(d, 0) * 0.12, np.maximum(d, 0) * 0.16, b)
    deep = mix(np.minimum(real, 7.8), np.maximum(far, np.minimum(real, 7.8)), smooth(6.0, 7.8, real))
    # quays go straight down
    deep = np.where((b < 0.3) & (H <= FLOOR + 0.01), np.maximum(deep, 5.0 + np.maximum(d, 0) * 0.12), deep)
    # lakes and rivers: not where the swell gets to
    lake = np.zeros(X.shape)
    for cx, cz, r, w in ((-1070, 195, 190, 1.0), (-870, 380, 120, 1.0), (-780, 480, 110, 1.0), (-700, 600, 90, 1.0), (POND[0], POND[1], 30, 1.0)):
        lake = np.maximum(lake, smooth(r, r * 0.75, np.hypot(X - cx, Z - cz)) * w)
    img = np.stack([np.clip(d, -16, 96), b, np.clip(deep, 0, 30), lake], -1).astype(np.float16)
    img.tofile(os.path.join(RAW, "coast.bin"))
    json.dump({"box": [x0, z0, nx * STEP, nz * STEP], "size": [nx, nz]}, open(os.path.join(RAW, "coast.txt"), "w"))
    if PREVIEW:
        from PIL import Image
        q = np.stack([np.clip(d / 96, 0, 1), b, np.clip(deep / 30, 0, 1)], -1)
        Image.fromarray((np.clip(q, 0, 1) * 255).astype(np.uint8)).save(os.path.join(PREVIEW, "coast.png"))
        water = np.clip(deep / 12, 0, 1)[..., None]
        c = np.where((d < 0)[..., None], np.array([120, 150, 90]), mix(np.array([150, 215, 205.0]), np.array([20, 70, 110.0]), water))
        Image.fromarray(c.astype(np.uint8)).save(os.path.join(PREVIEW, "world.png"))
    print("COAST %dx%d from %.0f %.0f" % (nx, nz, x0, z0))


ISLES = {"country": country, "snow": snow, "volcano": volcano, "cove": cove, "palm": palm, "home": home}

if __name__ == "__main__":
    for k in (sys.argv[1].split(",") if len(sys.argv) > 1 else ["rails"] + list(ISLES) + ["coast"]):
        if k == "coast":
            coast()
            continue
        if k == "rails":
            tracks()
            continue
        a = ISLES[k]()
        for r in RAILS:
            a.rails.append(rail(r))
        finish(a)
