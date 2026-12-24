"""Coarser versions of a baked mesh for looking at from further off (car_bake.gd calls this).

Godot's own levels of detail keep every seam and every hard edge, so a car of 40 000 triangles
never got below 20 000 however far away it was. Here each piece of each colour is taken by itself,
corners in the same spot are one, whatever nobody outside can see goes, and what's left is thinned to
a given number of metres off the real shape. Then the result is looked at from all round beside the
real one, with a pixel as big as it'll have when it's used: where the lining shows through the paint
or a lamp has gone missing, those pieces are done again, finer, until there's nothing to tell. The
triangles point at the corners the mesh has already: for each corner the one whose normal suits the
new triangle best.

  thin.py in.bin out.bin       (needs: pip install meshoptimizer numpy; a C compiler)
  thin.py folder               (every x.in in there, on all cores; what's been worked out before is taken from __pycache__)

A folder's meshes may get corners of their own: where a bevel has gone, what's left of the flat face it
rounded off must be shaded as flat as before, and no corner that was there has the normal for that.

in:  int32 how many levels; float32 metres off for each; float32 how big a pixel is to see what's hidden (0: nothing is)
     then a surface: int32 corners, int32 triangle corners, positions, normals (float32 x3), colour (float32 x3), int32 key a corner, int32 triangles
out: for each level: int32 how many triangle corners, then them
     of a folder's also: int32 how many corners more, then for each int32 which one it's like, float32 x3 its own normal
"""
import ctypes, hashlib, multiprocessing, os, shutil, subprocess, sys
import numpy as np
from meshoptimizer._loader import lib as mo

HERE = os.path.dirname(os.path.abspath(__file__))
SO = os.path.join(HERE, "__pycache__", "thin.so")
NO_LOCK, ABSOLUTE, PRUNE = 0, 4, 8


def _lib():
	src = os.path.join(HERE, "thin.c")
	if not os.path.exists(SO) or os.path.getmtime(SO) < os.path.getmtime(src):
		os.makedirs(os.path.dirname(SO), exist_ok=True)
		tmp = SO + ".%d" % os.getpid()
		subprocess.check_call(["gcc", "-O3", "-march=native", "-ffast-math", "-fopenmp", "-shared", "-fPIC", src, "-o", tmp, "-lm"])
		os.replace(tmp, SO)
	return ctypes.CDLL(SO)


def _p(a, t):
	return a.ctypes.data_as(ctypes.POINTER(t))


mo.meshopt_simplify.argtypes = [ctypes.POINTER(ctypes.c_uint), ctypes.POINTER(ctypes.c_uint), ctypes.c_size_t, ctypes.POINTER(ctypes.c_float),
	ctypes.c_size_t, ctypes.c_size_t, ctypes.c_size_t, ctypes.c_float, ctypes.c_uint, ctypes.POINTER(ctypes.c_float)]
mo.meshopt_simplify.restype = ctypes.c_size_t


def simplify(pos, ix, err, options=ABSOLUTE | PRUNE):
	"""At most `err` metres off."""
	if len(ix) == 0:
		return ix
	pos = np.ascontiguousarray(pos, np.float32)
	ix = np.ascontiguousarray(ix, np.uint32).reshape(-1)
	out = np.empty(len(ix), np.uint32)
	res = ctypes.c_float(0)
	n = mo.meshopt_simplify(_p(out, ctypes.c_uint), _p(ix, ctypes.c_uint), len(ix), _p(pos, ctypes.c_float), len(pos), 12, 0, err, options, ctypes.byref(res))
	return out[:n].astype(np.int64).reshape(-1, 3)


def sphere(n):
	"""Points all round, evenly."""
	i = np.arange(n) + 0.5
	y = 1.0 - 2.0 * i / n
	a = np.pi * (1.0 + 5.0 ** 0.5) * i
	r = np.sqrt(1.0 - y * y)
	return np.stack([np.cos(a) * r, y, np.sin(a) * r], 1).astype(np.float32)


def ways(n=130, low=-0.32):
	"""Where to look from: all round, but not from under the ground."""
	d = sphere(n)
	return np.ascontiguousarray(d[d[:, 1] > low])


def seen(pos, tri, px):
	"""How much of each triangle shows, in pictures from all round."""
	d = ways()
	out = np.zeros(len(tri), np.float32)
	p = np.ascontiguousarray(pos, np.float32)
	t = np.ascontiguousarray(tri, np.int32)
	_lib().seen(_p(p, ctypes.c_float), len(p), _p(t, ctypes.c_int), len(t), _p(d, ctypes.c_float), len(d), ctypes.c_float(px), _p(out, ctypes.c_float))
	return out


def compare(pos, nor, ta, pa, tb, pb, col, px, tell, n=64):
	"""For each piece: pixels it shows in the real one, those that are lost, those it's in the way, and those with nothing like it in them."""
	d = ways(n)
	k = len(col)
	res = [np.zeros(k, np.int64) for _ in range(4)]
	a = [np.ascontiguousarray(x, np.int32) for x in (ta, pa, tb, pb)]
	p, nr, c = (np.ascontiguousarray(x, np.float32) for x in (pos, nor, col))
	_lib().compare(_p(p, ctypes.c_float), _p(nr, ctypes.c_float), len(p), _p(a[0], ctypes.c_int), _p(a[1], ctypes.c_int), len(ta), _p(a[2], ctypes.c_int), _p(a[3], ctypes.c_int), len(tb),
		_p(c, ctypes.c_float), k, _p(d, ctypes.c_float), len(d), ctypes.c_float(px), ctypes.c_float(tell), *[_p(r, ctypes.c_long) for r in res])
	return res


def cover(pos, ta, pa, tb, pb, col, no, px, n=64):
	"""For the pieces with a number in `no` (-1: not this one): how many of their pixels each piece of the thin one has instead."""
	d = ways(n)
	k = len(col)
	nw = int(no.max()) + 1
	by = np.zeros((nw, k), np.int32)
	a = [np.ascontiguousarray(x, np.int32) for x in (ta, pa, tb, pb, no)]
	p, c = (np.ascontiguousarray(x, np.float32) for x in (pos, col))
	_lib().cover(_p(p, ctypes.c_float), len(p), _p(a[0], ctypes.c_int), _p(a[1], ctypes.c_int), len(ta), _p(a[2], ctypes.c_int), _p(a[3], ctypes.c_int), len(tb),
		_p(c, ctypes.c_float), k, _p(a[4], ctypes.c_int), nw, _p(d, ctypes.c_float), len(d), ctypes.c_float(px), _p(by, ctypes.c_int))
	return by


def weld(pos, grid=0.0004):
	"""Corners in the same spot: (which spot each is in, a corner of each spot)."""
	q = np.round(pos / grid).astype(np.int64)
	_, first, inv = np.unique(q, axis=0, return_index=True, return_inverse=True)
	return inv.reshape(-1), first


def pieces(tri, n):
	"""Which connected piece each triangle belongs to (tri: spots, n of them)."""
	root = np.arange(n)
	e = np.concatenate([tri[:, [0, 1]], tri[:, [1, 2]]])
	while True:
		a, b = root[e[:, 0]], root[e[:, 1]]
		lo, hi = np.minimum(a, b), np.maximum(a, b)
		if (lo == hi).all():
			break
		np.minimum.at(root, hi, lo)
		while True:
			r = root[root]
			if (r == root).all():
				break
			root = r
	return np.unique(root[tri[:, 0]], return_inverse=True)[1].reshape(-1)


class More:
	"""Corners the mesh hasn't got itself."""

	def __init__(self, n):
		self.n, self.had, self.like, self.nor = n, {}, [], []

	def corner(self, like, nor):
		k = (int(like),) + tuple(np.round(nor, 2) + 0.0)
		if k not in self.had:
			self.had[k] = self.n + len(self.like)
			self.like.append(int(like))
			self.nor.append(nor)
		return self.had[k]


class Piece:
	"""All of one colour that hangs together."""

	def __init__(self, pos, nor, spot, first, t, part, more=None):
		self.more = more
		self.flat = None
		if more is not None:
			a, b, c = pos[t[:, 0]], pos[t[:, 1]], pos[t[:, 2]]
			f = np.cross(c - a, b - a)
			big = np.linalg.norm(f, axis=1)
			f /= np.maximum(big[:, None], 1e-12)
			same = np.minimum.reduce([np.einsum("ij,ij->i", nor[t[:, j]], f) for j in range(3)]) > 0.9997
			if same.any():      # (the ways its flat faces look)
				w, to = np.unique(np.round(f[same], 2) + 0.0, axis=0, return_inverse=True)
				area = np.bincount(to.reshape(-1), big[same])
				w = w[area > 0.02 * big.sum()]
				if len(w):
					self.flat = w / np.linalg.norm(w, axis=1, keepdims=True)
		self.t = t
		self.part = part
		self.nor = nor
		self.done = {}
		s = spot[t]
		self.ok = (s[:, 0] != s[:, 1]) & (s[:, 1] != s[:, 2]) & (s[:, 0] != s[:, 2])
		self.used, s = np.unique(s, return_inverse=True)
		self.s = s.reshape(-1, 3)
		self.p = pos[first[self.used]]
		corners = np.unique(t)
		self.order = corners[np.argsort(spot[corners], kind="stable")]
		sp = spot[self.order]
		self.start = np.searchsorted(sp, self.used)
		self.stop = np.searchsorted(sp, self.used, side="right")

	def at(self, err, least):
		"""Its triangles, `err` metres off at most (0: as it is), without those of which less than `least` shows."""
		q = (round(err, 6), round(least, 6))
		if q not in self.done:
			self.done[q] = self._thin(err, least)
		return self.done[q]

	def _thin(self, err, least):
		if err <= 0.0:
			return self.t[self.part > 0.0] if least >= 0.0 else self.t
		s = self.s[self.ok & (self.part > least)]
		if len(s) == 0:
			return np.empty((0, 3), np.int64)
		_, one = np.unique(np.sort(s, 1), axis=0, return_index=True)      # (a sheet's back, in the same spot as its front)
		new = simplify(self.p, s[np.sort(one)], err)
		if len(new) == 0:
			return np.empty((0, 3), np.int64)
		# back to corners of the mesh: of those in that spot and of that colour, the one that faces most the same way
		a, b, c = self.p[new[:, 0]], self.p[new[:, 1]], self.p[new[:, 2]]
		f = np.cross(c - a, b - a)        # (front faces go round clockwise)
		f /= np.maximum(np.linalg.norm(f, axis=1, keepdims=True), 1e-12)
		ids = np.empty_like(new)
		for j in range(3):
			u = new[:, j]
			best = self.order[self.start[u]]
			score = np.einsum("ij,ij->i", self.nor[best], f)
			for i in range(1, int((self.stop - self.start)[u].max())):
				cand = self.order[np.minimum(self.start[u] + i, self.stop[u] - 1)]
				sc = np.einsum("ij,ij->i", self.nor[cand], f)
				better = sc > score + 1e-4
				best = np.where(better, cand, best)
				score = np.where(better, sc, score)
			ids[:, j] = best
			if self.flat is not None:
				way = f @ self.flat.T
				w = way.argmax(1)
				for i in np.nonzero((way[np.arange(len(f)), w] > 0.996) & (score < 0.996))[0]:
					ids[i, j] = self.more.corner(self.order[self.start[u[i]]], self.flat[w[i]])
		return ids if len(ids) < len(self.t) else self.t[self.part > 0.0]


def levels(pos, nor, col, key, tri, errs, px=0.0, say=False, more=None):
	"""A list of triangles (corner numbers of the mesh itself) for each of `errs` metres off."""
	tri = tri.reshape(-1, 3).astype(np.int64)
	fine = float(np.linalg.norm(pos.max(0) - pos.min(0))) / 1500.0     # (pictures no bigger than this many pixels: a liner is a lot of them)
	part = seen(pos, tri, max(px, fine)) if px > 0.0 else np.ones(len(tri), np.float32)
	spot, first = weld(pos)
	# (pieces: the same colour, joined at some corner)
	sort = np.unique(key[tri[:, 0]], return_inverse=True)[1].reshape(-1)
	_, joined = np.unique(sort[:, None] * (len(first) + 1) + spot[tri], return_inverse=True)
	joined = joined.reshape(-1, 3)
	no = pieces(joined, int(joined.max()) + 1)
	by = np.argsort(no, kind="stable")
	cut = np.searchsorted(no[by], np.arange(int(no.max()) + 2))
	all_ = [Piece(pos, nor, spot, first, tri[by[cut[i]:cut[i + 1]]], part[by[cut[i]:cut[i + 1]]], more) for i in range(len(cut) - 1)]
	tone = np.array([col[p.t[0, 0]] for p in all_], np.float32)
	real = np.concatenate([p.t for p in all_])
	real_no = np.concatenate([np.full(len(p.t), i) for i, p in enumerate(all_)])
	wide = np.array([(p.p.max(0) - p.p.min(0)).max() for p in all_])
	out = []
	for e in errs:
		off = np.full(len(all_), e)
		for turn in range(7):
			least = 0.09 * off / e if px > 0.0 else np.full(len(all_), -1.0)
			got = [p.at(off[i] if off[i] > e * 0.05 else 0.0, least[i]) for i, p in enumerate(all_)]
			ids = np.concatenate(got)
			ids_no = np.concatenate([np.full(len(g), i) for i, g in enumerate(got)])
			if px <= 0.0 or turn == 6:
				break
			dot = max(e * 0.8, 0.006, fine)
			few = min((e * 0.8 / dot) ** 2, 1.0) * (6 if e < 0.03 else 4)      # (a few pixels of each picture never matter: as big as they'll be in the game)
			vp, vn = pos, nor
			if more is not None and more.like:
				vp, vn = np.concatenate([pos, pos[more.like]]), np.concatenate([nor, np.array(more.nor, np.float32)])
			shown, lost, wrong, gone = compare(vp, vn, real, real_no, ids, ids_no, tone, dot, 0.8 if more is not None and e < 0.01 else 0.55, 64 if e < 0.03 else 110)
			bad = (lost + wrong > (0.03 if e < 0.03 else 0.012) * shown + few) & (off > 0.0)
			if more is not None and e < 0.01:
				bad |= (gone > 0.55 * shown) & (shown > 24) & (off > 0.0)      # (one letter of a word)
			elif more is None:
				# (writing on a wall: a letter that has gone comes back, and so does the wall if it has moved in front of it)
				left = (gone > 0.08 * shown) & (shown > 24) & (wide > 3.0 * e)
				if left.any():
					no = np.where(left, np.cumsum(left) - 1, -1)
					by = cover(vp, real, real_no, ids, ids_no, tone, no, dot, 64 if e < 0.03 else 110)
					bad |= (left & (gone > 0.4 * shown) | (by > 0.08 * shown[left][:, None]).any(0)) & (off > 0.0)
			if say:
				print("off %.3f turn %d: %d triangles, %d of %d pieces told apart, %.2f%% of the pixels" % (e, turn, len(ids), bad.sum(), len(all_), 100.0 * lost.sum() / max(shown.sum(), 1)))
			if not bad.any():
				break
			off[bad] = np.where(off[bad] > e * 0.1, off[bad] * 0.5, 0.0)
		out.append(ids)
	return out


def one(raw, extra=False):
	at = 0

	def take(kind, n):
		nonlocal at
		a = np.frombuffer(raw, kind, n, at)
		at += a.nbytes
		return a
	n = int(take("<i4", 1)[0])
	errs = [float(x) for x in take("<f4", n)]
	px = float(take("<f4", 1)[0])
	nv, ni = (int(x) for x in take("<i4", 2))
	pos = take("<f4", nv * 3).reshape(-1, 3)
	nor = take("<f4", nv * 3).reshape(-1, 3)
	col = take("<f4", nv * 3).reshape(-1, 3)
	key = take("<i4", nv)
	tri = take("<i4", ni)
	more = More(nv) if extra else None
	out = [np.int32(ids.size).tobytes() + ids.astype("<i4").reshape(-1).tobytes() for ids in levels(pos, nor, col, key, tri, errs, px, "SAY" in os.environ, more)]
	if extra:
		out.append(np.int32(len(more.like)).tobytes())
		out += [np.int32(a).tobytes() + np.asarray(b, "<f4").tobytes() for a, b in zip(more.like, more.nor)]
	return b"".join(out)


def cached(path):
	raw = open(path, "rb").read()
	h = hashlib.sha1(raw)
	for tool in ("thin.py", "thin.c"):
		h.update(open(os.path.join(HERE, tool), "rb").read())
	keep = os.path.join(HERE, "__pycache__", "thin", h.hexdigest())
	new = not os.path.exists(keep)
	if new:
		out = one(raw, True)
		os.makedirs(os.path.dirname(keep), exist_ok=True)
		open(keep + ".%d" % os.getpid(), "wb").write(out)
		os.replace(keep + ".%d" % os.getpid(), keep)
	shutil.copyfile(keep, path[:-3] + ".out")
	return new


def main():
	if os.path.isdir(sys.argv[1]):
		_lib()
		os.environ["OMP_NUM_THREADS"] = "1"
		all_ = sorted((os.path.join(sys.argv[1], f) for f in os.listdir(sys.argv[1]) if f.endswith(".in")), key=lambda f: -os.path.getsize(f))
		with multiprocessing.Pool(os.cpu_count()) as pool:
			new = sum(pool.imap_unordered(cached, all_, 1))
		print("thinned %d meshes, %d of them new" % (len(all_), new))
		return
	open(sys.argv[2], "wb").write(one(open(sys.argv[1], "rb").read()))


if __name__ == "__main__":
	main()
