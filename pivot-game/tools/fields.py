"""Divides open country into fields with hedges between them: which ground belongs to which field, what's grown
there and in rows running which way (make_isles.py; isle.gd paints them, herds.gd puts animals in the pastures)."""
import math
import os

import numpy as np

from isle_kit import *

HERE = os.path.dirname(os.path.abspath(__file__))
HEDGE = 1               # (the first number of the picture is what's under the hedges)

# what a field can be: what stands in it (a plant; metres between the rows, and in them), how big it is, how much its
# colour varies. Without a plant the grass stays; "ploughed" is bare earth.
SORTS_OF = {
    "pasture": None, "mown": None, "hay": None, "wild": None,
    "ploughed": (),
    "wheat": ("wheat_a", 0.86, 0.70, (0.9, 1.15)),
    "barley": ("wheat_a", 0.86, 0.70, (0.78, 0.98)),
    "corn": ("corn_a", 1.25, 0.80, (0.86, 1.12)),
    "sunflower": ("sunflower_a", 1.4, 1.0, (0.85, 1.12)),
    "cabbage": ("cabbage_a", 1.3, 0.95, (0.8, 1.2)),
    "vines": ("berry_a", 2.6, 1.25, (0.62, 0.80)),
    "olives": ("apple_a", 6.5, 6.0, (0.62, 0.86)),
    "bananas": ("banana_a", 3.4, 2.8, (0.85, 1.15)),
    "palms": ("palm_b", 9.0, 8.0, (0.8, 1.08)),
    "pines": ("cabbage_a", 1.25, 0.85, (0.9, 1.3)),          # (pineapples)
}
TINT = {"barley": (0.86, 1.10, 0.72), "olives": (0.92, 0.95, 1.12), "pines": (1.0, 0.92, 0.70), "vines": (0.94, 1.0, 0.72)}


def taken(a):
    """1 where something's been put up by hand (tools/isle_taken: measured in the game), a few metres round it too."""
    path = os.path.join(HERE, "isle_taken", a.name + ".png")
    if not os.path.exists(path):
        return np.zeros(a.X.shape)
    from PIL import Image
    m = np.array(Image.open(path).convert("L")) > 100
    d = distance(m)
    return (np.asarray(d, float) < 6.0).astype(float)


def outline(a, m, soft=2.5):
    """The lines round what `m` (0/1) covers, a point every half metre or so, smoothed."""
    q = blur(m.astype(float), soft, 2) - 0.5
    j, i = np.nonzero((np.minimum(np.minimum(q[:-1, :-1], q[1:, :-1]), np.minimum(q[:-1, 1:], q[1:, 1:])) < 0) & (np.maximum(np.maximum(q[:-1, :-1], q[1:, :-1]), np.maximum(q[:-1, 1:], q[1:, 1:])) >= 0))
    links, where = {}, {}
    for y, x in zip(j, i):
        # (each side of the square that the line crosses, and where)
        c = [((x, y), (x + 1, y)), ((x + 1, y), (x + 1, y + 1)), ((x, y + 1), (x + 1, y + 1)), ((x, y), (x, y + 1))]
        hit = []
        for (ax, ay), (bx, by) in c:
            u, v = q[ay, ax], q[by, bx]
            if (u < 0) != (v < 0):
                k = (ax, ay, bx, by)
                t = u / (u - v)
                where[k] = (a.x0 + (ax + (bx - ax) * t) * STEP, a.z0 + (ay + (by - ay) * t) * STEP)
                hit.append(k)
        for u, v in ([hit] if len(hit) == 2 else [hit[:2], hit[2:]]):
            links.setdefault(u, []).append(v)
            links.setdefault(v, []).append(u)
    out, seen = [], set()
    for start in sorted(links, key=lambda k: len(links[k])):
        if start in seen:
            continue
        line, k = [start], start
        seen.add(k)
        while True:
            n = [o for o in links[k] if o not in seen]
            if not n:
                break
            k = n[0]
            seen.add(k)
            line.append(k)
        if len(line) > 5:
            p = np.array([where[k] for k in line])
            for _ in range(3):
                p[1:-1] = (p[:-2] + 2 * p[1:-1] + p[2:]) / 4
            out.append(p)
    return out


def fields(a, free, gap, sorts, seed, turn=0.3, hedge=0.8, trees=None, shake=0.24, squeeze=0.72, least=1500.0, low=None, fence="hedge_a"):
    """`free`: where there may be any (0/1). `gap`: how far apart their middles are. `sorts`: {what: how much of it}.
    `turn`: how the whole pattern lies; `low`: where nothing tall may stand (1); `fence`: hedges, or walls. Leaves a.parcel (the number
    of the field each spot belongs to; 0: none), a.field (bare earth), a.tame (where nothing wild grows) and a.things
    ["fields"]: [what, number, x, z, turn, half as wide, half as deep]."""
    rng = np.random.default_rng(seed)
    X, Z = a.X, a.Z
    c, s = math.cos(turn), math.sin(turn)
    u, v = X * c + Z * s, (-X * s + Z * c) / squeeze
    # their middles: a lattice, shaken, every other row moved along by half
    p = []
    for j in range(int(v.min() / gap) - 1, int(v.max() / gap) + 2):
        for i in range(int(u.min() / gap) - 1, int(u.max() / gap) + 2):
            p.append([(i + 0.5 * (j % 2)) * gap, j * gap])
    p = np.array(p) + rng.normal(0, shake * gap, (len(p), 2)).clip(-0.42 * gap, 0.42 * gap)
    px, pz = p[:, 0] * c - p[:, 1] * squeeze * s, p[:, 0] * s + p[:, 1] * squeeze * c
    near = a.at(free, np.clip(px, X.min(), X.max()), np.clip(pz, Z.min(), Z.max()))
    wide = blur(free.astype(float), gap * 0.6)
    ok = (px > X.min() - gap) & (px < X.max() + gap) & (pz > Z.min() - gap) & (pz < Z.max() + gap)
    ok &= (near > 0.5) | (a.at(wide, np.clip(px, X.min(), X.max()), np.clip(pz, Z.min(), Z.max())) > 0.12)
    p = p[ok]
    at = np.argwhere(free > 0.5)
    fu, fv = u[free > 0.5], v[free > 0.5]
    first = np.zeros(len(fu), int)
    d1, d2 = np.full(len(fu), 1e18), np.full(len(fu), 1e18)
    second = np.zeros(len(fu), int)
    for k in range(len(p)):
        d = (fu - p[k, 0]) ** 2 + (fv - p[k, 1]) ** 2
        n1 = d < d1
        n2 = ~n1 & (d < d2)
        d2 = np.where(n1, d1, np.where(n2, d, d2))
        second = np.where(n1, first, np.where(n2, k, second))
        first = np.where(n1, k, first)
        d1 = np.where(n1, d, d1)
    # (metres to the line between the two, near enough)
    sep = np.hypot(p[first, 0] - p[second, 0], (p[first, 1] - p[second, 1]) * squeeze)
    edge = (d2 - d1) / (2 * np.maximum(np.hypot(p[first, 0] - p[second, 0], p[first, 1] - p[second, 1]), 1e-6))
    own = np.full(X.shape, -1)
    own[at[:, 0], at[:, 1]] = first
    e = np.zeros(X.shape)
    e[at[:, 0], at[:, 1]] = edge
    rim = np.asarray(distance(free < 0.5), float)
    e = np.minimum(e, rim)
    # what's grown where: not the same as next door
    area = np.bincount(first, minlength=len(p)) * STEP * STEP
    size = {k: e[own == k].max() if area[k] else 0.0 for k in range(len(p))}
    good = [k for k in range(len(p)) if area[k] > least and size[k] > 11.0]
    slope = np.bincount(first, a.steep[free > 0.5], minlength=len(p)) / np.maximum(area / STEP / STEP, 1)
    squat = np.bincount(first, (low if low is not None else np.zeros(X.shape))[free > 0.5], minlength=len(p)) / np.maximum(area / STEP / STEP, 1)
    what = {}
    names = list(sorts)
    share = np.array([sorts[n] for n in names], float)
    had = np.zeros(len(names))
    q = np.column_stack([p[:, 0], p[:, 1] * squeeze])
    for k in sorted(good, key=lambda k: -area[k]):
        next_to = {what[j] for j in good if j in what and np.hypot(*(q[j] - q[k])) < gap * 1.15}
        want = share / share.sum() - had / max(1.0, had.sum()) + rng.uniform(0, 0.05, len(names))
        for i, n in enumerate(names):
            if n in next_to and n != "wild":
                want[i] -= 0.25
            if SORTS_OF[n] and slope[k] > 0.16:
                want[i] -= 0.5
            if squat[k] > 0.02 and n in ("palms", "bananas", "olives", "corn"):
                want[i] -= 9.0
        i = int(np.argmax(want))
        what[k] = names[i]
        had[i] += area[k]
    a.parcel = np.zeros(X.shape, np.uint8)
    a.field = getattr(a, "field", np.zeros(X.shape))
    a.tame = np.zeros(X.shape)
    out, num, no = [["hedge", HEDGE, 0, 0, 0, 0, 0]], {}, HEDGE

    def lies(k, m):
        """Which way its rows run: along the longer side."""
        x, z = X[m], Z[m]
        w = np.cov(np.stack([x, z]))
        ev, vec = np.linalg.eigh(w)
        d = vec[:, 1]
        t = math.atan2(d[1], d[0])
        # (along the pattern, one way or the other, if it's as good as square)
        base = turn if abs(math.sin(t - turn)) < 0.71 else turn + math.pi / 2
        return base + 0.35 * math.sin(2 * (t - base)) + rng.normal(0, 0.04)

    for k in good:
        m = (own == k)
        if what[k] == "wild":
            continue
        no += 1
        num[k] = no
        t = lies(k, m)
        a.parcel[m & (e > 0.2)] = no
        inner = smooth(1.0, 3.0, e) * m
        a.tame = np.maximum(a.tame, inner)
        sort = SORTS_OF[what[k]]
        if sort is not None and what[k] not in ("palms", "olives"):
            a.field = np.maximum(a.field, smooth(0.8, 2.4, e) * m)
        # the biggest rectangle in the middle of it: for whoever lives there
        i = np.argmax(np.where(m, e, -1))
        cx, cz = X.ravel()[i], Z.ravel()[i]
        dx, dz = np.array([math.cos(t), math.sin(t)]), np.array([-math.sin(t), math.cos(t)])
        best = (0, 0, 0)
        for hx in np.arange(6, 70, 2.0):
            for hz in np.arange(6, 60, 2.0):
                if hx * hz <= best[0]:
                    continue
                g = np.array([[f * hx, sg * hz] for f in (-1, -0.5, 0, 0.5, 1) for sg in (-1, 1)] + [[sg * hx, f * hz] for f in (-0.5, 0, 0.5) for sg in (-1, 1)])
                x, z = cx + g[:, 0] * dx[0] + g[:, 1] * dz[0], cz + g[:, 0] * dx[1] + g[:, 1] * dz[1]
                if (a.at(e * m, x, z) > 2.0).all():
                    best = (hx * hz, hx, hz)
        out.append([what[k], no, round(float(cx), 1), round(float(cz), 1), round(float(t), 4), float(best[1]), float(best[2])])
        if sort:
            kind, across, along, big = sort
            r = 90.0
            g1, g2 = np.meshgrid(np.arange(-r, r, along), np.arange(-r, r, across))
            g1, g2 = g1.ravel() + rng.normal(0, 0.10, g1.size), g2.ravel() + rng.normal(0, 0.06, g2.size)
            x, z = cx + g1 * dx[0] + g2 * dz[0], cz + g1 * dx[1] + g2 * dz[1]
            jx, jz = np.round((x - a.x0) / STEP).astype(int), np.round((z - a.z0) / STEP).astype(int)
            on = (jx > 0) & (jz > 0) & (jx < a.nx - 1) & (jz < a.nz - 1)
            on[on] &= (own[jz[on], jx[on]] == k)
            on[on] &= a.at(e, x[on], z[on]) > (2.6 if kind not in ("apple_a", "palm_b") else 4.5)
            # (where the tractor goes)
            if across < 1.5:
                on &= np.abs((g2 + 6.0) % 12.0 - 6.0 - 0.0) > 0.55
            a.wanted = getattr(a, "wanted", []) + [(kind, np.column_stack([x[on], z[on]]), along, big, TINT.get(what[k]), t)]
    # ---- the hedges
    lines, posts = [], []
    done = [k for k in good]
    for i_, i in enumerate(done):
        for j in done[i_ + 1:]:
            if np.hypot(*(p[i] - p[j])) > gap * 2.0 or (what[i] == "wild" and what[j] == "wild"):
                continue
            mid, d = (p[i] + p[j]) / 2, p[j] - p[i]
            along = np.array([-d[1], d[0]]) / np.hypot(*d)
            n = int(gap * 1.4 / 0.5)
            k = np.arange(-n, n + 1) * 0.5
            w = mid + along * k[:, None]
            di = np.hypot(w[:, 0] - p[i, 0], w[:, 1] - p[i, 1])
            clear = np.ones(len(w), bool)
            for o in done + [x for x in range(len(p)) if x not in done]:
                if o != i and o != j and np.hypot(*(p[o] - mid)) < gap * 3:
                    clear &= np.hypot(w[:, 0] - p[o, 0], w[:, 1] - p[o, 1]) > di + 0.01
            x, z = w[:, 0] * c - w[:, 1] * squeeze * s, w[:, 0] * s + w[:, 1] * squeeze * c
            inside = (x > a.x0 + 2) & (z > a.z0 + 2) & (x < X.max() - 2) & (z < Z.max() - 2)
            clear &= inside
            clear[clear] &= a.at(rim, x[clear], z[clear]) > 1.2
            if clear.sum() < 12:
                continue
            lines.append((np.column_stack([x[clear], z[clear]]), rng.random() < hedge))
    # along the roads
    for r in a.roads:
        if r["sort"] != "road":
            continue
        q = r["line"][:, [0, 2]]
        o = r["wide"] + 5.2
        t = np.gradient(q, axis=0)
        t /= np.maximum(np.hypot(t[:, 0], t[:, 1]), 1e-6)[:, None]
        for sg in (-1, 1):
            w = np.column_stack([q[:, 0] - t[:, 1] * o * sg, q[:, 1] + t[:, 0] * o * sg])
            f = np.column_stack([q[:, 0] - t[:, 1] * (o + 6) * sg, q[:, 1] + t[:, 0] * (o + 6) * sg])
            on = (a.at(a.parcel.astype(float), f[:, 0], f[:, 1]) > 1.5) & (a.at(taken(a), w[:, 0], w[:, 1]) < 0.1) & (a.at(a.town, w[:, 0], w[:, 1]) < 0.1)
            for u_ in (-6, 6):          # (not over the mouth of a lane)
                v_ = w + t * u_
                on &= a.at(a.keep, v_[:, 0], v_[:, 1]) < 0.5
            cut = np.nonzero(np.diff(on.astype(int)))[0] + 1
            for part in np.split(np.arange(len(q)), cut):
                if len(part) > 6 and on[part[0]]:
                    lines.append((w[part], True))
    # and round the outside of it all, where there isn't one yet
    have = np.zeros(X.shape, bool)
    for w, thick in lines:
        jx, jz = np.round((w[:, 0] - a.x0) / STEP).astype(int), np.round((w[:, 1] - a.z0) / STEP).astype(int)
        have[jz.clip(0, a.nz - 1), jx.clip(0, a.nx - 1)] = True
    off_ = np.asarray(distance(have), float) if have.any() else np.full(X.shape, 99.0)
    for w in outline(a, a.parcel > 0):
        w = even(w, 0.5) if np.hypot(*(w[-1] - w[0])) > 4 else even(np.vstack([w, w[:1]]), 0.5)
        on = (a.at(off_, w[:, 0], w[:, 1]) > 3.4) & (a.at(taken(a), w[:, 0], w[:, 1]) < 0.3) & (a.at(a.keep, w[:, 0], w[:, 1]) < 0.5)
        cut = np.nonzero(np.diff(on.astype(int)))[0] + 1
        for part in np.split(np.arange(len(w)), cut):
            if len(part) > 20 and on[part[0]]:
                lines.append((w[part], True))
    grows, big_ones, length = [], [], 0.0
    under = np.zeros(X.shape)
    for w, thick in lines:
        w = even(w, 0.5)
        if len(w) < 14:
            continue
        s_ = np.arange(len(w)) * 0.5
        long = s_[-1]
        # a gate in it somewhere
        n = max(1, round(long / 70)) if long > 24 else 0
        gates = (np.arange(n) + rng.uniform(0.25, 0.75, n)) * long / max(n, 1)
        off = lambda x: np.abs(np.asarray(x)[:, None] - gates).min(1) if n else np.full(len(x), 99.0)
        if thick:
            x = np.arange(1.0, long - 0.9, 2.15 if fence == "hedge_a" else 1.92)
            x = x[off(x) > 3.4]
            i = np.clip((x / 0.5).astype(int), 1, len(w) - 2)
            d = w[i + 1] - w[i - 1]
            grows.append(np.column_stack([w[i], np.arctan2(-d[:, 1], d[:, 0])]))
            length += long
            jx, jz = np.round((w[:, 0] - a.x0) / STEP).astype(int), np.round((w[:, 1] - a.z0) / STEP).astype(int)
            keep = off(s_) > 3.0
            under[jz[keep], jx[keep]] = 1
        if trees:
            x = np.cumsum(rng.uniform(11, 46, int(long / 11) + 1))
            x = x[(x < long - 3) & (off(x) > 5)]
            big_ones.append(w[np.clip((x / 0.5).astype(int), 0, len(w) - 1)])
    a.parcel[under > 0] = HEDGE
    a.tame = np.maximum(a.tame, under)
    a.hedges = np.vstack(grows) if grows else np.zeros((0, 3))
    a.hedge_trees = np.vstack(big_ones) if big_ones else np.zeros((0, 2))
    a.fence = fence
    a.things["fields"] = out
    print("FIELDS %s: %d (%s), hedges or walls %.1f km, %d trees in them" % (a.name, len(out) - 1, ", ".join("%d %s" % (sum(1 for q in out if q[0] == n), n) for n in names if n != "wild"), length / 1000, len(a.hedge_trees)))


def sow(a, trees=None, low=None):
    """What stands in them."""
    for kind, spots, gap, size, tint, t in getattr(a, "wanted", []):
        n0 = len(a.plants.get(kind, []))
        a.plant({kind: 1.0}, None, gap, size, spots=spots, tint=0.05, yaw=None if kind not in ("sunflower_a",) else 0.0)
        if tint and len(a.plants.get(kind, [])) > n0:
            q = a.plants[kind][-1]
            q[:, 5:8] = np.clip(q[:, 5:8] * np.array(tint), 0.5, 1.4)
    if len(a.hedges):
        if a.fence == "hedge_a":
            a.plant({"hedge_a": 1.0}, None, 2, (1.34, 1.52), spots=a.hedges[:, :2], yaw=a.hedges[:, 2], tint=0.09, sink=0.06)
        else:
            # (either way round: they're not all the same wall)
            a.plant({a.fence: 1.0}, None, 2, (0.98, 1.10), spots=a.hedges[:, :2], yaw=a.hedges[:, 2] + np.pi * (np.arange(len(a.hedges)) % 2), tint=0.05, sink=0.05)
    if trees and len(a.hedge_trees):
        p = a.hedge_trees
        if low is not None:
            p = p[a.at(np.clip(low, 0, 1), p[:, 0], p[:, 1]) < 0.1]
        a.plant(trees, None, 9, (0.62, 1.0), spots=p, wide=90)
