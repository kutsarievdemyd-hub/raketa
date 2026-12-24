// Pictures of a mesh from all round, for thin.py: which triangles anybody outside can see at all,
// and where a thinned mesh looks different from the real one.
#include <stdlib.h>
#include <string.h>
#include <math.h>

typedef struct {
	float *depth, *w1, *w2;
	int *who;
} Pic;

static void cross3(const float *a, const float *b, float *o) {
	o[0] = a[1] * b[2] - a[2] * b[1];
	o[1] = a[2] * b[0] - a[0] * b[2];
	o[2] = a[0] * b[1] - a[1] * b[0];
}

static Pic pic(int size) {
	Pic p;
	p.depth = malloc(sizeof(float) * size * size);
	p.w1 = malloc(sizeof(float) * size * size);
	p.w2 = malloc(sizeof(float) * size * size);
	p.who = malloc(sizeof(int) * size * size);
	return p;
}

static void drop(Pic p) {
	free(p.depth);
	free(p.w1);
	free(p.w2);
	free(p.who);
}

// The middle of it, and how far its corners are from there.
static float around(const float *v, int nv, float *c) {
	float lo[3] = {1e9f, 1e9f, 1e9f}, hi[3] = {-1e9f, -1e9f, -1e9f}, r = 0.f;
	for (int i = 0; i < nv; i++)
		for (int k = 0; k < 3; k++) {
			lo[k] = fminf(lo[k], v[i * 3 + k]);
			hi[k] = fmaxf(hi[k], v[i * 3 + k]);
		}
	for (int k = 0; k < 3; k++) {
		c[k] = (lo[k] + hi[k]) * .5f;
		r += (hi[k] - lo[k]) * (hi[k] - lo[k]) * .25f;
	}
	return sqrtf(r);
}

// all: how many pixels each triangle covers, whether it shows or not (or null)
static void draw(const float *v, const int *ix, int m, const float *f, float px, float r, const float *c, int size, Pic *o, long *all) {
	float up[3] = {0.f, 1.f, 0.f}, sx[3], sy[3];
	if (fabsf(f[1]) > .95f) { up[1] = 0.f; up[0] = 1.f; }
	cross3(up, f, sx);
	float l = 1.f / sqrtf(sx[0] * sx[0] + sx[1] * sx[1] + sx[2] * sx[2]);
	for (int k = 0; k < 3; k++) sx[k] *= l;
	cross3(f, sx, sy);
	for (int i = 0; i < size * size; i++) { o->depth[i] = -1e9f; o->who[i] = -1; }
	for (int t = 0; t < m; t++) {
		float p[3][3];
		for (int j = 0; j < 3; j++) {
			const float *q = v + ix[t * 3 + j] * 3;
			float a[3] = {q[0] - c[0], q[1] - c[1], q[2] - c[2]};
			p[j][0] = (a[0] * sx[0] + a[1] * sx[1] + a[2] * sx[2] + r) / px;
			p[j][1] = (a[0] * sy[0] + a[1] * sy[1] + a[2] * sy[2] + r) / px;
			p[j][2] = a[0] * f[0] + a[1] * f[1] + a[2] * f[2];      // (the more, the nearer)
		}
		float ar = (p[1][0] - p[0][0]) * (p[2][1] - p[0][1]) - (p[1][1] - p[0][1]) * (p[2][0] - p[0][0]);
		if (fabsf(ar) < 1e-7f) continue;
		int x0 = (int)fmaxf(0.f, floorf(fminf(p[0][0], fminf(p[1][0], p[2][0])) - .5f));
		int x1 = (int)fminf(size - 1.f, ceilf(fmaxf(p[0][0], fmaxf(p[1][0], p[2][0]))));
		int y0 = (int)fmaxf(0.f, floorf(fminf(p[0][1], fminf(p[1][1], p[2][1])) - .5f));
		int y1 = (int)fminf(size - 1.f, ceilf(fmaxf(p[0][1], fmaxf(p[1][1], p[2][1]))));
		for (int y = y0; y <= y1; y++)
			for (int x = x0; x <= x1; x++) {
				float X = x + .5f, Y = y + .5f;
				float w1 = ((X - p[0][0]) * (p[2][1] - p[0][1]) - (Y - p[0][1]) * (p[2][0] - p[0][0])) / ar;
				float w2 = ((p[1][0] - p[0][0]) * (Y - p[0][1]) - (p[1][1] - p[0][1]) * (X - p[0][0])) / ar;
				if (w1 < 0.f || w2 < 0.f || w1 + w2 > 1.f) continue;
				float z = p[0][2] + w1 * (p[1][2] - p[0][2]) + w2 * (p[2][2] - p[0][2]);
				if (all) all[t]++;
				int at = y * size + x;
				if (z > o->depth[at]) { o->depth[at] = z; o->who[at] = t; o->w1[at] = w1; o->w2[at] = w2; }
			}
	}
}

// v: corners (x,y,z), ix: triangles, m: how many, dirs: where it's looked at from (unit vectors),
// px: how big a pixel is (metres). part[t]: how much of a triangle shows, over all the pictures.
void seen(const float *v, int nv, const int *ix, int m, const float *dirs, int nd, float px, float *part) {
	float c[3];
	float r = around(v, nv, c) + px * 2.f;
	int size = (int)(2.f * r / px) + 2;
	long *vis = calloc(m, sizeof(long)), *tot = calloc(m, sizeof(long));
#pragma omp parallel
	{
		Pic p = pic(size);
		long *a = calloc(m, sizeof(long)), *b = calloc(m, sizeof(long));
#pragma omp for schedule(dynamic, 1)
		for (int d = 0; d < nd; d++) {
			draw(v, ix, m, dirs + d * 3, px, r, c, size, &p, a);
			for (int i = 0; i < size * size; i++)
				if (p.who[i] >= 0) b[p.who[i]]++;
		}
#pragma omp critical
		for (int t = 0; t < m; t++) { tot[t] += a[t]; vis[t] += b[t]; }
		drop(p);
		free(a);
		free(b);
	}
	for (int t = 0; t < m; t++) part[t] = tot[t] > 0 ? (float)vis[t] / tot[t] : 0.f;
	free(vis);
	free(tot);
}

static void facing(const float *n, const int *t, float w1, float w2, float *o) {
	float l = 0.f;
	for (int k = 0; k < 3; k++) {
		o[k] = n[t[0] * 3 + k] * (1.f - w1 - w2) + n[t[1] * 3 + k] * w1 + n[t[2] * 3 + k] * w2;
		l += o[k] * o[k];
	}
	l = 1.f / sqrtf(fmaxf(l, 1e-12f));
	for (int k = 0; k < 3; k++) o[k] *= l;
}

// Two meshes with the same corners: a the real one, b the thin one. pa, pb: which piece each triangle
// belongs to; col: a piece's colour. For each piece: how many pixels of it show in the real one, how
// many of those look different in the thin one (by more than an edge that's a pixel out), how many
// pixels it covers in the thin one that something else ought to show in, and how many have another
// colour or nothing in them (however thin the strokes are: a letter that has gone).
void compare(const float *v, const float *nr, int nv, const int *ia, const int *pa, int ma, const int *ib, const int *pb, int mb,
		const float *col, int np, const float *dirs, int nd, float px, float tell, long *shown, long *lost, long *wrong, long *gone) {
	float c[3];
	float r = around(v, nv, c) + px * 2.f;
	int size = (int)(2.f * r / px) + 2;
#pragma omp parallel
	{
		Pic p = pic(size), q = pic(size);
		char *bad = malloc(size * size);
		long *s = calloc(np, sizeof(long)), *l = calloc(np, sizeof(long)), *w = calloc(np, sizeof(long)), *g = calloc(np, sizeof(long));
#pragma omp for schedule(dynamic, 1)
		for (int d = 0; d < nd; d++) {
			draw(v, ia, ma, dirs + d * 3, px, r, c, size, &p, 0);
			draw(v, ib, mb, dirs + d * 3, px, r, c, size, &q, 0);
			for (int i = 0; i < size * size; i++) {
				int a = p.who[i], b = q.who[i];
				bad[i] = 0;
				if (a >= 0) s[pa[a]]++;
				if (a < 0 && b < 0) continue;
				if (a < 0 || b < 0) { bad[i] = 1; if (a >= 0) g[pa[a]]++; continue; }
				const float *ca = col + pa[a] * 3, *cb = col + pb[b] * 3;
				float dc = fabsf(ca[0] - cb[0]) + fabsf(ca[1] - cb[1]) + fabsf(ca[2] - cb[2]);
				if (dc > .3f) { bad[i] = 1; g[pa[a]]++; continue; }
				float na[3], nb[3];
				facing(nr, ia + a * 3, p.w1[i], p.w2[i], na);
				facing(nr, ib + b * 3, q.w1[i], q.w2[i], nb);
				if (na[0] * nb[0] + na[1] * nb[1] + na[2] * nb[2] < tell) bad[i] = 1;
			}
			for (int y = 1; y < size - 1; y++)
				for (int x = 1; x < size - 1; x++) {
					int i = y * size + x;
					if (!bad[i] || !bad[i - 1] || !bad[i + 1] || !bad[i - size] || !bad[i + size]) continue;
					if (p.who[i] >= 0) l[pa[p.who[i]]]++;
					if (q.who[i] >= 0) w[pb[q.who[i]]]++;
				}
		}
#pragma omp critical
		for (int k = 0; k < np; k++) { shown[k] += s[k]; lost[k] += l[k]; wrong[k] += w[k]; gone[k] += g[k]; }
		drop(p);
		drop(q);
		free(bad);
		free(s);
		free(l);
		free(w);
		free(g);
	}
}

// Who is in the way of some pieces of the real one (`no`: a number from 0 to nw - 1 for those that are asked
// about, -1 for the rest): by[no * np + b] is how many of its pixels piece b of the thin one has instead.
void cover(const float *v, int nv, const int *ia, const int *pa, int ma, const int *ib, const int *pb, int mb, const float *col, int np, const int *no, int nw,
		const float *dirs, int nd, float px, int *by) {
	float c[3];
	float r = around(v, nv, c) + px * 2.f;
	int size = (int)(2.f * r / px) + 2;
#pragma omp parallel
	{
		Pic p = pic(size), q = pic(size);
#pragma omp for schedule(dynamic, 1)
		for (int d = 0; d < nd; d++) {
			draw(v, ia, ma, dirs + d * 3, px, r, c, size, &p, 0);
			draw(v, ib, mb, dirs + d * 3, px, r, c, size, &q, 0);
			for (int i = 0; i < size * size; i++) {
				int a = p.who[i], b = q.who[i];
				if (a < 0 || b < 0 || no[pa[a]] < 0 || q.depth[i] < p.depth[i] - 5e-4f) continue;      // (what's behind it isn't in its way)
				const float *ca = col + pa[a] * 3, *cb = col + pb[b] * 3;
				if (fabsf(ca[0] - cb[0]) + fabsf(ca[1] - cb[1]) + fabsf(ca[2] - cb[2]) <= .3f) continue;
#pragma omp atomic
				by[no[pa[a]] * np + pb[b]]++;
			}
		}
		drop(p);
		drop(q);
	}
}
