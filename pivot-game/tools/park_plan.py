"""LAVALAND's ground plan, in the game's axes (x east, z south): where the paths run and what stands where.
make_isles.py keeps the grass and the trees off the paths, make_park.py paves them and hands the places on
to the game (as the spots of vp_ground); coaster.py has the big one's way.

    python3 park_plan.py picture.png
"""
import math

import numpy as np

HUB = (752.0, 716.0)                    # what the big flat models are measured from
EDGE = (626.0, 654.0, 871.0, 788.0)     # the fence: x0, z0, x1, z1

# the road round the island: past the gates, up over the volcano's foot, along the coast and back
RING = [(740, 646), (690, 645.5), (650, 646), (624, 653), (611, 673), (608, 712), (612, 772), (630, 836), (640, 930), (668, 1020), (740, 1090), (850, 1124), (950, 1114),
        (1030, 1086), (1092, 1036), (1128, 960), (1122, 870), (1076, 780), (1000, 716), (944, 684), (902, 660), (868, 648), (820, 646)]

# paved: ways (their points, half their width) …
WAYS = [
    ([(740, 650.4), (740, 704)], 5.6),                                                                       # Main Street
    ([(728, 714), (708, 708), (688, 709), (674, 718), (670, 734), (672, 752), (682, 764), (700, 768), (718, 762), (732, 752), (739, 727)], 2.7),
    ([(752, 716), (770, 710), (788, 704.5), (804, 698), (813, 687), (815, 672)], 2.5),                      # to the coaster
    ([(742, 727), (746, 746), (744, 762), (752, 773), (770, 775), (784, 768), (786, 752), (780, 736), (768, 726), (752, 722)], 2.3),
    ([(700, 768), (690, 778), (676, 780), (658, 777), (648, 771)], 2.2),                                     # to the stage
    ([(744, 762), (730, 760)], 2.4),                                                                         # to the haunted house
    ([(662, 690), (674, 700), (688, 709)], 2.2),                                                             # from the car park
    ([(660, 656.2), (700, 656.2), (736, 656.2)], 1.7),                                                       # along the fence to the gate
]
# … squares (x, z, radius) …
ROUND = [(740, 716, 15.5), (694, 704, 7.0), (697, 748, 8.4), (712, 724, 9.6), (664, 742, 8.6), (768, 690, 8.0), (648, 772, 9.0), (764, 733, 5.0), (786, 758, 5.0), (724, 741, 6.0), (674, 779, 6.5)]
# … and corners (x0, z0, x1, z1)
RECTS = [(716, 757, 741, 764), (750, 737, 778, 742), (804, 667.5, 830, 675), (728, 648, 752, 656)]
# where the cars stand, and the way in from the road
LOT = [(630, 660, 664, 714), (642, 646, 650, 662)]

# what stands where: x, z, which way its front looks (degrees: 0 north, 90 west, 180 south, 270 east)
PLACES = {
    "gate": (740, 655, 0), "wheel": (694, 688, 180), "tower": (697, 748, 270), "carousel": (712, 724, 270), "swings": (768, 687, 180), "ship": (661, 742, 270),
    "dodgem": (764, 750, 0), "haunt": (729, 773, 0), "fountain": (740, 716, 0), "stage": (640, 774, 270),
    "stall1": (728.4, 667, 270), "stall2": (728.4, 678, 270), "stall3": (728.4, 689, 270), "stall4": (751.6, 667, 90), "stall5": (751.6, 678, 90), "stall6": (751.6, 689, 90),
    "striker": (722, 736, 315), "smash": (757.5, 703.5, 180), "hook": (726, 746, 315), "map": (731.5, 703, 180), "photo": (752.5, 731, 45), "wc": (690, 660.5, 0),
}
# (what keeps clear of other things: the room it needs to its right and left, to its front and back)
SIZE = {"gate": (12, 2.5), "wheel": (20.5, 5.5), "tower": (6.0, 6.0), "carousel": (7.4, 7.4), "swings": (10.5, 10.5), "ship": (13.5, 4.0), "dodgem": (12.4, 8.4), "haunt": (11, 9),
        "fountain": (6.0, 6.0), "stage": (7, 5), "striker": (1.2, 1.2), "smash": (3, 2), "hook": (3.5, 2.5), "map": (1.6, 0.4), "photo": (2, 0.5), "wc": (4, 2.6)}


def smooth_line(pts, step=1.0):
    """An even line through the points, round in its bends."""
    p = np.array(pts, float)
    if len(p) == 2:
        n = max(2, int(np.hypot(*(p[1] - p[0])) / 6))
        return p[0] + (p[1] - p[0]) * np.linspace(0, 1, n)[:, None]
    q = np.vstack([2 * p[0] - p[1], p, 2 * p[-1] - p[-2]])
    out = []
    for i in range(1, len(q) - 2):
        a, b, c, d = q[i - 1:i + 3]
        ta, tb, tc = (max(np.linalg.norm(v), 1e-6) ** 0.5 for v in (b - a, c - b, d - c))
        m1 = tb * ((b - a) / ta - (c - a) / (ta + tb)) + (c - b)
        m2 = tb * ((d - c) / tc - (d - b) / (tb + tc)) + (c - b)
        k = max(2, int(np.linalg.norm(c - b) / step))
        t = np.linspace(0, 1, k, endpoint=False)[:, None]
        out.append((2 * t**3 - 3 * t**2 + 1) * b + (t**3 - 2 * t**2 + t) * m1 + (-2 * t**3 + 3 * t**2) * c + (t**3 - t**2) * m2)
    return np.vstack(out + [p[-1:]])


def strip(pts, half):
    """The outline of a way: down one side and back up the other."""
    p = smooth_line(pts, 1.6)
    t = np.gradient(p, axis=0)
    t /= np.linalg.norm(t, axis=1)[:, None]
    n = np.stack([-t[:, 1], t[:, 0]], 1)
    return np.vstack([p + n * half, (p - n * half)[::-1]])


def disc(x, z, r, n=0):
    n = n or max(20, int(r * 4))
    a = np.arange(n) * 2 * math.pi / n
    return np.stack([x + np.cos(a) * r, z + np.sin(a) * r], 1)


def rect(r):
    return np.array([(r[0], r[1]), (r[2], r[1]), (r[2], r[3]), (r[0], r[3])], float)


def paved():
    return [strip(*w) for w in WAYS] + [disc(*d) for d in ROUND] + [rect(r) for r in RECTS]


def off(x, z, lot=False):
    """How far it is from there to the nearest path (minus: on it)."""
    x, z = np.asarray(x, float), np.asarray(z, float)
    d = np.full(x.shape, 1e9)
    for pts, h in WAYS:
        p = smooth_line(pts, 2.0)
        for a, b in zip(p[:-1], p[1:]):
            v = b - a
            t = np.clip(((x - a[0]) * v[0] + (z - a[1]) * v[1]) / max(v @ v, 1e-9), 0, 1)
            d = np.minimum(d, np.hypot(x - a[0] - v[0] * t, z - a[1] - v[1] * t) - h)
    for cx, cz, r in ROUND:
        d = np.minimum(d, np.hypot(x - cx, z - cz) - r)
    for r in RECTS + (LOT if lot else []):
        ex, ez = np.maximum(r[0] - x, x - r[2]), np.maximum(r[1] - z, z - r[3])
        d = np.minimum(d, np.where((ex > 0) & (ez > 0), np.hypot(ex, ez), np.maximum(ex, ez)))
    return d


def taken(x, z):
    """How far it is from there to the nearest thing that stands in the park (minus: inside it)."""
    x, z = np.asarray(x, float), np.asarray(z, float)
    d = np.full(x.shape, 1e9)
    for k, (cx, cz, f) in PLACES.items():
        w, h = SIZE.get(k, (3.0, 2.4))
        a = math.radians(f)
        # (its right is the way it looks turned to the right)
        fx, fz = -math.sin(a), -math.cos(a)
        u, v = (x - cx) * -fz + (z - cz) * fx, (x - cx) * fx + (z - cz) * fz
        ex, ez = np.abs(u) - w, np.abs(v) - h
        d = np.minimum(d, np.where((ex > 0) & (ez > 0), np.hypot(ex, ez), np.maximum(ex, ez)))
    return d


if __name__ == "__main__":
    import sys

    from PIL import Image, ImageDraw

    import coaster
    S = 6
    x0, z0, x1, z1 = 600, 596, 890, 850
    im = Image.new("RGB", ((x1 - x0) * S, (z1 - z0) * S), "#cfe3c4")
    d = ImageDraw.Draw(im)
    q = lambda p: [((a - x0) * S, (b - z0) * S) for a, b in p]
    for r in LOT:
        d.polygon(q(rect(r)), fill="#888")
    for p in paved():
        d.polygon(q(p), fill="#e6d3ae")
    d.line(q(smooth_line(RING + RING[:1], 3)), fill="#555", width=int(7.6 * S))
    d.rectangle([((EDGE[0] - x0) * S, (EDGE[1] - z0) * S), ((EDGE[2] - x0) * S, (EDGE[3] - z0) * S)], outline="#a33", width=2)
    d.line(q([(600, 618), (772, 618)]), fill="#222", width=8)
    for k, (x, z, f) in PLACES.items():
        w, h = SIZE.get(k, (3.0, 2.4))
        a = math.radians(f)
        fx, fz = -math.sin(a), -math.cos(a)
        rx, rz = -fz, fx
        d.polygon(q([(x + rx * s * w + fx * t * h, z + rz * s * w + fz * t * h) for s, t in ((-1, -1), (1, -1), (1, 1), (-1, 1))]), outline="#1b4f9c", width=2)
        d.line(q([(x, z), (x + fx * h, z + fz * h)]), fill="#1b4f9c", width=2)
        d.text(((x - x0) * S - 12, (z - z0) * S - 6), k, fill="black")
    w = coaster.way()
    for i in range(0, len(w["p"]), 2):
        a = w["p"][i]
        c = int(min(255, a[1] * 6))
        d.ellipse([((a[0] - x0) * S - 4, (a[2] - z0) * S - 4), ((a[0] - x0) * S + 4, (a[2] - z0) * S + 4)], fill=(200, c, 40))
    im.save(sys.argv[1])
