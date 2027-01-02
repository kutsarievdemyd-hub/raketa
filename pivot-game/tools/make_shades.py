"""What the plants throw their shadows with (after make_plants.py, before plant_bake.gd): the simple mesh of each kind
with its leaves cut out of solid sheets. A card with a picture of leaves on it has to be looked up dot by dot, and a
wood is thirty of them deep, four times over; a solid piece as big as the leaves on it costs next to nothing.

    python3 make_shades.py            (reads and writes tools/plant_raw)
"""
import json
import os

import numpy as np

RAW = os.path.join(os.path.dirname(os.path.abspath(__file__)), "plant_raw")
SHEET = 4096
STEP = 4


def hull(p):
    p = p[np.lexsort((p[:, 1], p[:, 0]))]
    def half(q):
        out = []
        for a in q:
            while len(out) > 1 and (out[-1][0] - out[-2][0]) * (a[1] - out[-2][1]) - (out[-1][1] - out[-2][1]) * (a[0] - out[-2][0]) <= 0:
                out.pop()
            out.append(a)
        return out
    a, b = half(p), half(p[::-1])
    return np.array(a[:-1] + b[:-1], float)


def area(p):
    x, y = p[:, 0], p[:, 1]
    return 0.5 * abs(x @ np.roll(y, -1) - y @ np.roll(x, -1))


_cut = {}


def outline(mask, key):
    """Six corners round what there is in that piece of the sheet (0..1), as big as it is."""
    if key in _cut:
        return _cut[key]
    h, w = mask.shape
    y, x = np.nonzero(mask)
    if len(x) < 8:
        _cut[key] = None
        return None
    edge = np.unique(np.stack([x, y], -1)[::max(1, len(x) // 6000)], axis=0)
    p = hull(edge)
    while len(p) > 6:
        a, b = np.roll(p, 1, 0), np.roll(p, -1, 0)
        t = np.abs((p[:, 0] - a[:, 0]) * (b[:, 1] - a[:, 1]) - (p[:, 1] - a[:, 1]) * (b[:, 0] - a[:, 0]))
        p = np.delete(p, t.argmin(), 0)
    mid = np.array([x.mean(), y.mean()])
    p = mid + (p - mid) * min(1.0, (len(x) / area(p)) ** 0.5)
    _cut[key] = p / [w, h]
    return _cut[key]


def parts(n, tri):
    """Which corner belongs to which piece."""
    own = np.arange(n)
    while True:
        new = own.copy()
        low = own[tri].min(1)
        for k in range(3):
            np.minimum.at(new, tri[:, k], low)
        new = new[new]
        if (new == own).all():
            return own
        own = new


def shade(v, i, alpha):
    tri = i.reshape(-1, 3)
    own = parts(len(v), tri)
    pos, col, idx = [], [], []

    def put(p, c, t):
        k = sum(len(q) for q in pos)
        pos.append(np.asarray(p, float))
        col.append(np.broadcast_to(c, (len(p), 4)))
        idx.append(np.asarray(t, int).reshape(-1, 3) + k)

    for o in np.unique(own):
        m = np.nonzero(own == o)[0]
        t = tri[own[tri[:, 0]] == o]
        q = v[m]
        back = {int(a): k for k, a in enumerate(m)}
        t = np.array([[back[int(a)] for a in r] for r in t])
        if len(t) == 0:
            continue
        if q[0, 11] < 0.95:                # wood and stone: as it is
            put(q[:, :3], q[:, 8:12], t)
            continue
        uv = q[:, 6:8]
        lo, hi = uv.min(0), uv.max(0)
        box = (np.concatenate([lo, hi]) * SHEET / STEP).astype(int)
        mask = alpha[box[1]:max(box[3], box[1] + 1), box[0]:max(box[2], box[0] + 1)]
        one = np.array([q[0, 8], q[0, 9], 1.0, 1.0])
        if len(q) <= 5:
            # a card: its plane, as the corner of the sheet sees it
            p = outline(mask, tuple(box))
            if p is None:
                continue
            a = np.column_stack([(uv - lo) / (hi - lo), np.ones(len(q))])
            x, *_ = np.linalg.lstsq(a, q[:, :3], rcond=None)
            put(np.column_stack([p, np.ones(len(p))]) @ x, one, [(0, k, k + 1) for k in range(1, len(p) - 1)])
        else:
            # a long leaf: as wide at each place as there's leaf
            n = len(q) // 2
            a, b = q[0::2], q[1::2]
            along = 0 if abs(a[-1, 6] - a[0, 6]) > abs(a[-1, 7] - a[0, 7]) else 1
            s = mask if along == 0 else mask.T          # [across, along]
            out = []
            for j in range(n):
                f = (a[j, 6 + along] - lo[along]) / (hi[along] - lo[along])
                w = s.shape[1]
                c = int(f * (w - 1))
                band = s[:, max(0, c - w // (2 * n)):c + w // (2 * n) + 1]
                part = band.mean()
                y = np.nonzero(band.any(1))[0]
                mid = (np.nonzero(band)[0].mean() / max(1, s.shape[0] - 1)) if len(y) else 0.5
                fa = (a[j, 7 - along] - lo[1 - along]) / (hi[1 - along] - lo[1 - along])
                fb = (b[j, 7 - along] - lo[1 - along]) / (hi[1 - along] - lo[1 - along])
                for side in (-0.5, 0.5):
                    g = np.clip(mid + side * part * np.sign(fb - fa), 0.0, 1.0)
                    out.append(a[j, :3] + (b[j, :3] - a[j, :3]) * (g - fa) / (fb - fa))
            put(out, one, t)
    return np.vstack(pos).astype(np.float32), np.vstack(col).astype(np.float32), np.vstack(idx).astype(np.int32)


def main():
    info = json.load(open(os.path.join(RAW, "plants.json")))
    blob = open(os.path.join(RAW, "plants.bin"), "rb").read()
    with open(os.path.join(RAW, "leaves.raw"), "rb") as f:
        sheet = np.frombuffer(f.read(SHEET * SHEET * 4), np.uint8).reshape(SHEET, SHEET, 4)
    alpha = sheet[::STEP, ::STEP, 3] > 127
    out, at, blobs = {}, 0, []
    for name, its in info.items():
        a, n, b, m = its["lods"][1]
        v = np.frombuffer(blob, np.float32, n * 12, a).reshape(-1, 12)
        i = np.frombuffer(blob, np.int32, m, b)
        p, c, t = shade(v, i, alpha)
        out[name] = [at, len(p), len(t) * 3]
        for q in (p, c, t):
            blobs.append(q.tobytes())
            at += len(blobs[-1])
        print("%s %d -> %d" % (name, m // 3, len(t)), end="; ")
    open(os.path.join(RAW, "shades.bin"), "wb").write(b"".join(blobs))
    json.dump(out, open(os.path.join(RAW, "shades.json"), "w"))
    print("\nSHADES %d kinds, %.1f MB" % (len(out), at / 1e6))


if __name__ == "__main__":
    main()
