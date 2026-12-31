#!/usr/bin/env python3
"""Levels of detail for what's built out of hundreds of separate boxes, pipes and boards (arch_bake.gd asks
for them; the engine's own way gets nowhere with that: every edge is a seam to it).

What's smaller than a level is allowed to be off goes altogether. The rest gets simpler piece by piece: thin
things keep to an error of their own, so that a mast, a coaster's rail or a fence stays there from afar, and a
sheet with only one side (a hull, a roof, a car park) keeps its rim.

  steps.py IN OUT SMALL e1 e2 …      (metres)
IN: int32 corners, indices; float32 places, normals; int64 what each corner's made of; int32 triangles.
OUT: for every level float32 how far off, int32 how many, int32 triangles; then a float32 of -1, int32 how many
corners to add, int32 which old one each is like, float32 their normals. (A wall whose rounded edges are gone
would be shaded as if it were bent.)
"""
import os
import sys

import meshoptimizer as mo
import numpy as np


WHY = os.environ.get("WHY")


def weld(v, key):
    q = np.round(v * 1000.0).astype(np.int64)
    rows = np.column_stack([q, key])
    _, first, one = np.unique(rows, axis=0, return_index=True, return_inverse=True)
    return first, one.reshape(-1)


def pieces(n, tri):
    """which piece every triangle belongs to"""
    root = np.arange(n)
    while True:
        low = np.minimum(np.minimum(root[tri[:, 0]], root[tri[:, 1]]), root[tri[:, 2]])
        was = root.copy()
        for j in range(3):
            np.minimum.at(root, tri[:, j], low)
        root = root[root]
        if (root == was).all():
            break
    return np.unique(root[tri[:, 0]], return_inverse=True)[1].reshape(-1)


def simpler(at, tri, err):
    if len(tri) < 8:
        return tri
    used, back = np.unique(tri, return_inverse=True)
    ix = back.reshape(-1).astype(np.uint32)
    out = np.empty(len(ix), np.uint32)
    k = mo.simplify(out, ix, np.ascontiguousarray(at[used], np.float32), target_index_count=0, target_error=float(err),
                    options=mo.SIMPLIFY_ERROR_ABSOLUTE)
    return used[out[:k]].reshape(-1, 3)


def main():
    raw = open(sys.argv[1], "rb").read()
    small = float(sys.argv[3])
    errs = [float(x) for x in sys.argv[4:]]
    nv, ni = np.frombuffer(raw, np.int32, 2)
    p = 8
    v = np.frombuffer(raw, np.float32, nv * 3, p).reshape(-1, 3); p += nv * 12
    n = np.frombuffer(raw, np.float32, nv * 3, p).reshape(-1, 3); p += nv * 12
    key = np.frombuffer(raw, np.int64, nv, p); p += nv * 8
    ix = np.frombuffer(raw, np.int32, ni, p).reshape(-1, 3)
    first, one = weld(v, key)
    at = v[first]
    order = np.argsort(one, kind="stable")          # which corners each of them once was
    start = np.searchsorted(one[order], np.arange(len(first) + 1))
    tri = one[ix]
    tri = tri[(tri[:, 0] != tri[:, 1]) & (tri[:, 1] != tri[:, 2]) & (tri[:, 2] != tri[:, 0])]
    # pieces go by place alone, whatever they're painted with
    _, spot = weld(at, np.zeros(len(at), np.int64))
    which = pieces(spot.max() + 1, spot[tri])
    np_ = which.max() + 1
    lo = np.full((np_, 3), np.inf)
    hi = np.full((np_, 3), -np.inf)
    for j in range(3):
        np.minimum.at(lo, which, at[tri[:, j]])
        np.maximum.at(hi, which, at[tri[:, j]])
    a, b, c = (at[tri[:, j]].astype(np.float64) - lo[which] for j in range(3))
    # how long, wide and high each is the way it lies (a pole that leans is no less thin for it)
    much = np.linalg.norm(np.cross(b - a, c - a), axis=1) + 1e-9
    weight = np.bincount(which, much, np_)
    mid = np.column_stack([np.bincount(which, much * (a + b + c)[:, k] / 3, np_) / weight for k in range(3)])
    cov = np.zeros((np_, 3, 3))
    for q in (a, b, c):
        d = q - mid[which]
        for k in range(3):
            for m in range(3):
                cov[:, k, m] += np.bincount(which, much * d[:, k] * d[:, m], np_) / weight
    axes = np.linalg.eigh(cov)[1]
    low, high = np.full((np_, 3), np.inf), np.full((np_, 3), -np.inf)
    for q in (a, b, c):
        along = np.einsum("ij,ijk->ik", q, axes[which])
        np.minimum.at(low, which, along)
        np.maximum.at(high, which, along)
    size = np.sort(high - low, axis=1)
    cross = np.cross(b - a, c - a)
    area = np.bincount(which, np.linalg.norm(cross, axis=1) / 2, np_)
    vol = np.abs(np.bincount(which, np.einsum("ij,ij->i", a, np.cross(b, c)) / 6, np_))
    # has it got an edge with nothing on the other side? (then it hasn't got a thickness)
    e = np.concatenate([spot[tri[:, [j, (j + 1) % 3]]] for j in range(3)])
    code = e[:, 0].astype(np.int64) * (spot.max() + 1) + e[:, 1]
    turned = e[:, 1].astype(np.int64) * (spot.max() + 1) + e[:, 0]
    rim = np.bincount(np.tile(which, 3), ~np.isin(code, turned), np_) > 0
    thick = np.where(rim, area / (4.0 * size.sum(axis=1)), 4.0 * vol / np.maximum(area, 1e-9))
    # (walls round a room, a plate, a hull may close up; only what's a thread in all that space mustn't)
    thick = np.where(area > size[:, 1] * size[:, 2] * 0.8, size[:, 2], thick)
    out = open(sys.argv[2], "wb")
    last = len(ix)
    more, more_n, had = [], [], {}
    for err in errs:
        e = err * small
        long, wide = size[:, 2] / e, size[:, 1] / e
        stay = (long >= 1.5) & ((wide >= 0.5) | (long >= 5.0) & (wide > 0.2) | (long >= 12.0) & (wide > 0.1))
        own = np.minimum(e, np.maximum(np.minimum(thick, size[:, 1]) * 0.3, 0.004))
        step = np.clip(np.ceil(np.log2(e / own)), 0, 9).astype(int)
        few = []
        for s in np.unique(step[stay]):
            t = tri[(stay & (step == s))[which]]
            few.append(simpler(at, t, e / 2.0 ** s))
        if "-v" in sys.argv[0:1] or WHY:
            from collections import Counter
            tot, num = Counter(), Counter()
            for q in np.nonzero(stay)[0]:
                t = tri[which == q]
                k = "%.2f %.2f %.1f thick %.2f rim %d" % (*np.round(size[q], 1), round(thick[q], 1), rim[q])
                tot[k] += len(simpler(at, t, e / 2.0 ** step[q])); num[k] += 1
            print("err", err, sum(tot.values()))
            for k, w in tot.most_common(9):
                print("  ", k, "x%d" % num[k], w)
        few = np.concatenate(few) if few else np.zeros((0, 3), np.int64)
        if len(few) > last * 0.82:
            continue
        # every corner takes the one of its old selves whose normal suits the face best
        f = np.cross(at[few[:, 2]] - at[few[:, 0]], at[few[:, 1]] - at[few[:, 0]])
        big = np.linalg.norm(f, axis=1, keepdims=True)
        f /= np.maximum(big, 1e-12)
        flat, face = few.reshape(-1), np.repeat(f, 3, axis=0)
        many = start[flat + 1] - start[flat]
        who = np.repeat(np.arange(len(flat)), many)
        nth = np.arange(many.sum()) - np.repeat(np.cumsum(many) - many, many)
        old = order[start[flat][who] + nth]
        suits = np.einsum("ij,ij->i", n[old], face[who])
        best = np.lexsort((-suits, who))
        pick = old[best[np.cumsum(many) - many]] if len(flat) else np.zeros(0, np.int64)
        bent = suits[best[np.cumsum(many) - many]] < 0.93 if len(flat) else np.zeros(0, bool)
        bent &= np.repeat(big[:, 0] > (e * 4.0) ** 2, 3)[:len(bent)]       # (on small ones nobody sees it)
        for i in np.nonzero(bent)[0]:
            k = (int(flat[i]), *np.round(face[i] * 24).astype(int).tolist())
            if k not in had:
                had[k] = nv + len(more)
                more.append(int(pick[i]))
                more_n.append(face[i])
            pick[i] = had[k]
        if len(pick) == 0:
            pick = np.array([ix[0, 0]] * 3)
        np.float32(err).tofile(out)
        np.int32(len(pick)).tofile(out)
        pick.astype(np.int32).tofile(out)
        last = max(len(few), 1)
    np.float32(-1).tofile(out)
    np.int32(len(more)).tofile(out)
    np.array(more, np.int32).tofile(out)
    np.array(more_n, np.float32).tofile(out)


main()
