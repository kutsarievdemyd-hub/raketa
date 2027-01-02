"""THE BACKBREAKER's way: up the side of the volcano, along it, down through the loop, round the helix and home.
make_isles.py keeps the trees off it, make_park.py builds it; the pictures and numbers below are for whoever changes it.

    python3 coaster.py [picture.png]
Everything here's in the game's axes: x east, y up, z south.
"""
import math
import sys

import numpy as np

G = 9.8
CHAIN = 5.0             # m/s up the hill
HOME = 1.9              # how high the rails are in the station
STATION = (800.0, 830.0, 662.0)          # from x to x at z
STEP = 0.5

# where it goes: x, y, z ("loop": a loop goes in between this point and the next)
WAY = [
    (800, HOME, 662), (815, HOME, 662), (830, HOME, 662), (845, 1.95, 665.5), (856, 2.1, 676), (860, 3.0, 691), (861, 7.0, 704),
    (862.5, 19.5, 736), (864.0, 32.0, 768), (865.5, 44.5, 800), (866.4, 52.0, 818), (865.0, 55.2, 829), (858.0, 55.9, 838), (847, 55.6, 842), (834, 54.6, 841),
    (820, 52.6, 836.5), (808, 49.0, 829), (799.5, 42.0, 818), (796.4, 30.5, 806), (796, 18.0, 794), (796, 8.2, 782), (796, 3.4, 770), (796, 3.0, 762), "loop",
    (793, 3.0, 746), (793.6, 4.4, 736), (797.5, 8.4, 725), (806.5, 12.6, 716), (819, 14.2, 711.5), (832, 13.0, 714.5), (841.5, 10.6, 724), (843.5, 8.6, 737), (836.5, 6.9, 748.5),
    (823.5, 5.6, 752.5), (811.5, 4.6, 746.5), (806.0, 3.8, 734.5), (805.6, 3.6, 722), (803.0, 4.6, 709), (796.0, 4.4, 697), (787.6, 3.0, 686.5), (783.0, 2.1, 676.5), (786.0, HOME, 667),
]
LOOP = (17.0, 7.6, -3.0)                 # the radius at the bottom, at the top, how far it steps aside (to x)


def _periodic(p):
    """A closed curve through the points, smooth in its bends (chord-length parameter)."""
    p = np.array(p, float)
    n = len(p)
    d = np.linalg.norm(np.roll(p, -1, 0) - p, axis=1)
    a = np.zeros((n, n))
    r = np.zeros((n, 3))
    for i in range(n):
        h0, h1 = d[i - 1], d[i]
        a[i, (i - 1) % n] = h1
        a[i, i] = 2 * (h0 + h1)
        a[i, (i + 1) % n] = h0
        r[i] = 3 * (h1 * (p[i] - p[i - 1]) / h0 + h0 * (p[(i + 1) % n] - p[i]) / h1)
    m = np.linalg.solve(a, r)
    out, mark = [], []
    for i in range(n):
        k = max(2, int(d[i] / 0.25))
        t = np.arange(k)[:, None] / k
        q = (2 * t**3 - 3 * t**2 + 1) * p[i] + (t**3 - 2 * t**2 + t) * d[i] * m[i] + (-2 * t**3 + 3 * t**2) * p[(i + 1) % n] + (t**3 - t**2) * d[i] * m[(i + 1) % n]
        mark.append(sum(len(o) for o in out))
        out.append(q)
    return np.concatenate(out), mark


def _loop(a, b):
    """The loop between two points on the level: in at a, out at b."""
    r0, r1, _ = LOOP
    f = np.linspace(0, 2 * math.pi, 500)
    r = r0 + (r1 - r0) * (1 - np.cos(f)) / 2
    df = f[1] - f[0]
    u = np.concatenate([[0], np.cumsum((np.cos(f) * r)[:-1] * df)])
    h = np.concatenate([[0], np.cumsum((np.sin(f) * r)[:-1] * df)])
    way = np.array([b[0] - a[0], 0, b[2] - a[2]], float)
    ahead = np.array([0, 0, np.sign(way[2])])
    room = abs(way[2]) - u[-1]                       # (what's left over is straight, half before and half after)
    k = f / (2 * math.pi)
    k = k * k * (3 - 2 * k)
    p = np.array(a, float) + ahead * (room / 2 + u)[:, None] + np.array([0, 1, 0]) * h[:, None] + np.array([way[0], b[1] - a[1], 0]) * k[:, None]
    return p


def way():
    """[points every half metre, which way's up for whoever sits there, how fast it goes there, when it's there, where the station begins and ends]."""
    pts, at = [], -1
    for w in WAY:
        if w == "loop":
            at = len(pts) - 1
        else:
            pts.append(w)
    line, mark = _periodic(pts)
    i, j = mark[at], mark[at + 1]
    l = _loop(line[i], line[j])
    line = np.concatenate([line[:i], l, line[j:]])
    # evenly, and the seams smoothed over
    def even(p, step):
        q = np.vstack([p, p[:1]])
        s = np.concatenate([[0], np.cumsum(np.linalg.norm(np.diff(q, axis=0), axis=1))])
        n = int(round(s[-1] / step))
        t = np.arange(n) * s[-1] / n
        return np.stack([np.interp(t, s, q[:, k]) for k in range(3)], 1)
    p = even(line, STEP)
    keep = (np.abs(p[:, 2] - STATION[2]) < 0.4) & (p[:, 0] > STATION[0] - 2) & (p[:, 0] < STATION[1] + 2)
    for _ in range(26):
        q = (np.roll(p, 1, 0) + 2 * p + np.roll(p, -1, 0)) / 4
        p = np.where(keep[:, None], p, q)
    p = even(p, STEP)
    n = len(p)
    ds = float(np.linalg.norm(np.roll(p, -1, 0) - p, axis=1).mean())
    t = np.roll(p, -1, 0) - np.roll(p, 1, 0)
    t /= np.linalg.norm(t, axis=1)[:, None]
    bend = (np.roll(t, -1, 0) - np.roll(t, 1, 0)) / (2 * ds)
    # how fast: the chain up the hill, then down it goes by itself (a little's lost all the way), brakes before the station
    s = np.arange(n) * ds
    i0 = int(np.argmin(np.linalg.norm(p - np.array([STATION[1] - 4, HOME, STATION[2]]), axis=1)))
    top = int(np.argmax(p[:, 1] * (p[:, 0] > 840)))
    v = np.zeros(n)
    e = 0.0
    vv = 0.4
    for k in range(n):
        q = (i0 + k) % n
        rise = p[q, 1] - p[q - 1, 1]
        up = (q - i0) % n <= (top - i0) % n
        if up:
            want = CHAIN if p[q, 1] > HOME + 0.4 else 3.2
            vv = min(want, math.sqrt(vv * vv + 2 * 0.9 * ds)) if vv < want else max(want, vv - 0.05)
        else:
            vv = math.sqrt(max(3.0 ** 2, vv * vv - 2 * G * rise - 2 * ds * (0.10 + 0.0011 * vv * vv)))
        v[q] = vv
    # the brakes: the last stretch, so that it rolls in and stops where it stood
    left = 0.0
    lim = 0.35
    for k in range(1, n):
        q = (i0 - k) % n
        hard = 5.0 if p[q, 0] < 800 and p[q, 2] < 700 else 1.1
        lim = math.sqrt(lim * lim + 2 * hard * ds)
        if (q - i0) % n <= (top - i0) % n or lim > v[q] and k > 20:
            break
        v[q] = min(v[q], lim)
    # which way's up: straight against what they feel, so that nobody's thrown sideways
    acc = bend * (v ** 2)[:, None] + np.array([0, G, 0])
    acc -= t * (acc * t).sum(1)[:, None]
    calm = np.array([0, 1, 0]) - t * t[:, 1:2]
    ln = np.linalg.norm(acc, axis=1)
    acc = np.where(ln[:, None] < 0.35 * G, calm * G, acc)
    # (over the top of a hill they'd leave their seats: the track doesn't turn over for that)
    inside = np.zeros(n, bool)
    lo = p[:, 1] < 40
    loop = (np.abs(p[:, 0] - 794.5) < 3.2) & (p[:, 2] > 736) & (p[:, 2] < 775) & (p[:, 1] < 40)
    inside |= loop
    flip = (acc[:, 1] < 0) & ~inside
    acc[flip] = calm[flip] * G
    up = acc / np.linalg.norm(acc, axis=1)[:, None]
    for _ in range(40):
        up = (np.roll(up, 1, 0) + 2 * up + np.roll(up, -1, 0)) / 4
        up -= t * (up * t).sum(1)[:, None]
        up /= np.linalg.norm(up, axis=1)[:, None]
    flat = keep_flat(p)
    up = up * (1 - flat[:, None]) + calm * flat[:, None]
    up /= np.linalg.norm(up, axis=1)[:, None]
    when = np.zeros(n)
    tt = 0.0
    for k in range(n):
        q = (i0 + k) % n
        when[q] = tt
        tt += ds / v[q]
    return {"p": p, "up": up, "v": v, "when": when, "secs": tt, "i0": i0, "ds": ds, "t": t, "bend": bend, "top": top}


def keep_flat(p):
    """1 in the station, 0 a few metres out of it."""
    d = np.maximum(np.maximum(STATION[0] - p[:, 0], p[:, 0] - STATION[1]), np.abs(p[:, 2] - STATION[2]) * 1.0)
    return np.clip(1 - d / 8.0, 0, 1)


if __name__ == "__main__":
    w = way()
    p, v = w["p"], w["v"]
    n = len(p)
    print("length %.0f m, round %.1f s, fastest %.1f m/s, slowest after the top %.1f" % (n * w["ds"], w["secs"], v.max(), min(v[(w["top"] + k) % n] for k in range(int(((w["i0"] - w["top"]) % n) * 0.86)))))
    import json
    import os
    D = os.path.join(os.path.dirname(os.path.abspath(__file__)), "isle_raw", "volcano")
    j = json.load(open(D + ".json"))
    h = np.fromfile(D + "_h.bin", np.float32).reshape(j["nz"], j["nx"])
    def at(x, z):
        u, q = (x - j["x0"]) / 2, (z - j["z0"]) / 2
        a, b = int(u), int(q)
        fu, fq = u - a, q - b
        return h[b, a] * (1 - fu) * (1 - fq) + h[b, a + 1] * fu * (1 - fq) + h[b + 1, a] * (1 - fu) * fq + h[b + 1, a + 1] * fu * fq
    gnd = np.array([at(x, z) for x, _, z in p])
    free = p[:, 1] - gnd
    print("least room over the ground %.1f m at %s" % (free.min(), np.round(p[free.argmin()], 1)))
    g = np.linalg.norm(w["bend"], axis=1) * v ** 2 / G
    print("most felt %.1f g at %s; tightest bend %.1f m at %s" % (g.max(), np.round(p[g.argmax()], 1), 1 / np.linalg.norm(w["bend"], axis=1).max(), np.round(p[np.linalg.norm(w["bend"], axis=1).argmax()], 1)))
    # where it passes itself
    close = []
    for i in range(0, n, 4):
        d = np.linalg.norm(p - p[i], axis=1)
        away = np.minimum(np.abs(np.arange(n) - i), n - np.abs(np.arange(n) - i)) * w["ds"]
        d[away < 9] = 99
        if d.min() < 3.4:
            close.append((round(float(d.min()), 1), [int(q) for q in p[i]]))
    print("too close to itself:", close[:12])
    if len(sys.argv) > 1:
        from PIL import Image, ImageDraw
        S = 5
        im = Image.new("RGB", (120 * S, 210 * S + 330), "white")
        dr = ImageDraw.Draw(im)
        for i in range(n):
            q, r = p[i], p[(i + 1) % n]
            c = int(np.clip(v[i] / 32, 0, 1) * 255)
            dr.line([((q[0] - 770) * S, (q[2] - 645) * S), ((r[0] - 770) * S, (r[2] - 645) * S)], fill=(c, 60, 255 - c), width=4)
            if i % 24 == 0:
                e = q + w["up"][i] * 5
                dr.line([((q[0] - 770) * S, (q[2] - 645) * S), ((e[0] - 770) * S, (e[2] - 645) * S)], fill=(0, 140, 0), width=1)
                dr.text(((q[0] - 770) * S + 4, (q[2] - 645) * S), "%.0f" % q[1], fill="black")
        for i in range(n):
            x = i * 120 * S / n
            dr.point((x, 210 * S + 310 - p[i][1] * 5), fill="black")
            dr.point((x, 210 * S + 310 - gnd[i] * 5), fill="green")
            dr.point((x, 210 * S + 310 - v[i] * 5), fill="red")
            dr.point((x, 210 * S + 160 - w["up"][i][1] * 60), fill="blue")
        im.save(sys.argv[1])
