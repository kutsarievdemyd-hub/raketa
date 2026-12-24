/* The hard sums for make_isles.py: noise, rain running down hills, distances.
   make_isles.py compiles it itself (gcc -O3 -march=native -fopenmp -shared). */
#include <math.h>
#include <stdlib.h>
#include <string.h>

static inline unsigned hash(int x, int y, unsigned s) {
	unsigned h = (unsigned)x * 374761393u + (unsigned)y * 668265263u + s * 2246822519u;
	h = (h ^ (h >> 13)) * 1274126177u;
	return h ^ (h >> 16);
}

static inline double grad(int x, int y, unsigned s, double dx, double dy) {
	double a = hash(x, y, s) * (6.283185307179586 / 4294967296.0);
	return cos(a) * dx + sin(a) * dy;
}

static double perlin(double x, double y, unsigned s) {
	double fx = floor(x), fy = floor(y);
	int ix = (int)fx, iy = (int)fy;
	double u = x - fx, v = y - fy;
	double a = u * u * u * (u * (u * 6 - 15) + 10), b = v * v * v * (v * (v * 6 - 15) + 10);
	double n00 = grad(ix, iy, s, u, v), n10 = grad(ix + 1, iy, s, u - 1, v);
	double n01 = grad(ix, iy + 1, s, u, v - 1), n11 = grad(ix + 1, iy + 1, s, u - 1, v - 1);
	return 1.5 * ((n00 + a * (n10 - n00)) * (1 - b) + (n01 + a * (n11 - n01)) * b);
}

/* mode 0: hills (-1..1), 1: ridges (0..1), 2: billows (0..1) */
void fbm(const double *x, const double *y, double *out, long n, int octaves, double gain, int seed, int mode) {
#pragma omp parallel for schedule(static, 4096)
	for (long i = 0; i < n; i++) {
		double sum = 0, amp = 1, all = 0, fx = x[i], fy = y[i], w = 1;
		for (int o = 0; o < octaves; o++) {
			double v = perlin(fx + 17.3 * o, fy - 9.1 * o, (unsigned)(seed * 131 + o));
			if (mode == 1) {
				v = 1 - fabs(v) * 1.35;
				if (v < 0) v = 0;
				v *= v * w;
				w = v * 1.9;
				if (w > 1) w = 1;
			} else if (mode == 2) {
				v = fabs(v) * 1.35;
			}
			sum += v * amp;
			all += amp;
			amp *= gain;
			double t = fx * 1.62 - fy * 1.21;      /* (each finer one turned: no lines along the axes) */
			fy = fx * 1.21 + fy * 1.62;
			fx = t;
		}
		out[i] = sum / all;
	}
}

/* Drops of rain: each runs downhill, takes earth along where it's quick and leaves it where it's slow.
   `soft` (0..1 per cell) says where the ground may be moved at all. */
void erode(float *h, const float *soft, int nx, int nz, long drops, int seed, int life, float take, float carry, int radius) {
	unsigned s = (unsigned)seed * 7919u + 1u;
	int R = radius;
	int span = 2 * R + 1;
	float *brush = malloc(sizeof(float) * span * span);
	float total = 0;
	for (int j = -R; j <= R; j++)
		for (int i = -R; i <= R; i++) {
			float w = (float)R - sqrtf((float)(i * i + j * j));
			if (w < 0) w = 0;
			brush[(j + R) * span + i + R] = w;
			total += w;
		}
	for (int k = 0; k < span * span; k++) brush[k] /= total;
	for (long d = 0; d < drops; d++) {
		s = s * 1664525u + 1013904223u;
		float px = (float)(s >> 8) / 16777216.0f * (nx - 3) + 1;
		s = s * 1664525u + 1013904223u;
		float pz = (float)(s >> 8) / 16777216.0f * (nz - 3) + 1;
		float dx = 0, dz = 0, speed = 1, water = 1, load = 0;
		for (int t = 0; t < life; t++) {
			int ix = (int)px, iz = (int)pz;
			float u = px - ix, v = pz - iz;
			float *c = h + (long)iz * nx + ix;
			float a = c[0], b = c[1], e = c[nx], f = c[nx + 1];
			float gx = (b - a) * (1 - v) + (f - e) * v, gz = (e - a) * (1 - u) + (f - b) * u;
			float here = a * (1 - u) * (1 - v) + b * u * (1 - v) + e * (1 - u) * v + f * u * v;
			dx = dx * 0.06f - gx * 0.94f;
			dz = dz * 0.06f - gz * 0.94f;
			float len = sqrtf(dx * dx + dz * dz);
			if (len < 1e-6f) break;
			dx /= len;
			dz /= len;
			px += dx;
			pz += dz;
			if (px < R + 1 || pz < R + 1 || px >= nx - R - 2 || pz >= nz - R - 2) break;
			int jx = (int)px, jz = (int)pz;
			float u2 = px - jx, v2 = pz - jz;
			float *c2 = h + (long)jz * nx + jx;
			float now = c2[0] * (1 - u2) * (1 - v2) + c2[1] * u2 * (1 - v2) + c2[nx] * (1 - u2) * v2 + c2[nx + 1] * u2 * v2;
			float dh = now - here;
			float can = fmaxf(-dh, 0.012f) * speed * water * carry;
			if (load > can || dh > 0) {
				float put = dh > 0 ? fminf(dh, load) : (load - can) * 0.28f;
				put *= soft[(long)iz * nx + ix];
				load -= put;
				c[0] += put * (1 - u) * (1 - v);
				c[1] += put * u * (1 - v);
				c[nx] += put * (1 - u) * v;
				c[nx + 1] += put * u * v;
			} else {
				float dig = fminf((can - load) * take, -dh);
				for (int j = -R; j <= R; j++)
					for (int i = -R; i <= R; i++) {
						long q = (long)(iz + j) * nx + ix + i;
						if (ix + i < 0 || iz + j < 0 || ix + i >= nx || iz + j >= nz) continue;
						float w = dig * brush[(j + R) * span + i + R] * soft[q];
						h[q] -= w;
						load += w;
					}
			}
			speed = sqrtf(fmaxf(speed * speed - dh * 4.0f, 0.01f));
			if (speed > 9) speed = 9;
			water *= 0.985f;
		}
	}
	free(brush);
}

/* Steep scree slides until nothing is steeper than `talus` (metres per cell). */
void slide(float *h, const float *soft, int nx, int nz, float talus, int rounds) {
	float *n = malloc(sizeof(float) * nx * nz);
	for (int r = 0; r < rounds; r++) {
		memcpy(n, h, sizeof(float) * nx * nz);
#pragma omp parallel for
		for (int z = 1; z < nz - 1; z++)
			for (int x = 1; x < nx - 1; x++) {
				long i = (long)z * nx + x;
				float a = h[i], d = 0;
				long q[4] = {i - 1, i + 1, i - nx, i + nx};
				for (int k = 0; k < 4; k++) {
					float g = h[q[k]] - a;
					if (g > talus) d += (g - talus) * 0.2f;
					else if (g < -talus) d += (g + talus) * 0.2f;
				}
				n[i] = a + d * soft[i];
			}
		memcpy(h, n, sizeof(float) * nx * nz);
	}
	free(n);
}

/* How far each cell is from the nearest one that's set, in cells (exact: Felzenszwalb & Huttenlocher). */
static void edt1(const float *f, float *d, int *v, float *z, int n) {
	int k = 0;
	v[0] = 0;
	z[0] = -1e20f;
	z[1] = 1e20f;
	for (int q = 1; q < n; q++) {
		float s;
		while (1) {
			s = ((f[q] + (float)q * q) - (f[v[k]] + (float)v[k] * v[k])) / (2.0f * q - 2.0f * v[k]);
			if (s <= z[k] && k > 0) k--;
			else break;
		}
		if (s <= z[k]) { v[0] = q; k = 0; z[0] = -1e20f; z[1] = 1e20f; continue; }
		k++;
		v[k] = q;
		z[k] = s;
		z[k + 1] = 1e20f;
	}
	k = 0;
	for (int q = 0; q < n; q++) {
		while (z[k + 1] < q) k++;
		d[q] = (float)(q - v[k]) * (q - v[k]) + f[v[k]];
	}
}

void edt(const unsigned char *set, float *out, int nx, int nz) {
	int m = nx > nz ? nx : nz;
#pragma omp parallel
	{
		float *f = malloc(sizeof(float) * m), *d = malloc(sizeof(float) * m), *z = malloc(sizeof(float) * (m + 1));
		int *v = malloc(sizeof(int) * m);
#pragma omp for
		for (int x = 0; x < nx; x++) {
			for (int j = 0; j < nz; j++) f[j] = set[(long)j * nx + x] ? 0.0f : 1e10f;
			edt1(f, d, v, z, nz);
			for (int j = 0; j < nz; j++) out[(long)j * nx + x] = d[j];
		}
#pragma omp for
		for (int j = 0; j < nz; j++) {
			memcpy(f, out + (long)j * nx, sizeof(float) * nx);
			edt1(f, d, v, z, nx);
			for (int x = 0; x < nx; x++) out[(long)j * nx + x] = sqrtf(d[x]);
		}
		free(f); free(d); free(z); free(v);
	}
}

/* For every cell: how far it is from the path, how far along the path that is, and on which side. */
void along(const double *px, const double *pz, const double *ps, long np, const double *x, const double *z, long n, float reach, float *dist, float *s, float *side) {
	/* (the path's pieces go into squares of 32 m, so each cell only looks at the ones near it) */
	double x0 = 1e18, z0 = 1e18, x1 = -1e18, z1 = -1e18;
	for (long i = 0; i < np; i++) {
		if (px[i] < x0) x0 = px[i];
		if (px[i] > x1) x1 = px[i];
		if (pz[i] < z0) z0 = pz[i];
		if (pz[i] > z1) z1 = pz[i];
	}
	x0 -= reach; z0 -= reach; x1 += reach; z1 += reach;
	const double C = 32;
	int gx = (int)((x1 - x0) / C) + 1, gz = (int)((z1 - z0) / C) + 1;
	int *head = malloc(sizeof(int) * gx * gz), cap = 1024, used = 0;
	int *next = malloc(sizeof(int) * cap), *seg = malloc(sizeof(int) * cap);
	for (int i = 0; i < gx * gz; i++) head[i] = -1;
	for (long i = 0; i + 1 < np; i++) {
		double ax = fmin(px[i], px[i + 1]) - reach, bx = fmax(px[i], px[i + 1]) + reach;
		double az = fmin(pz[i], pz[i + 1]) - reach, bz = fmax(pz[i], pz[i + 1]) + reach;
		for (int v = (int)((az - z0) / C); v <= (int)((bz - z0) / C) && v < gz; v++)
			for (int u = (int)((ax - x0) / C); u <= (int)((bx - x0) / C) && u < gx; u++) {
				if (u < 0 || v < 0) continue;
				if (used == cap) { cap *= 2; next = realloc(next, sizeof(int) * cap); seg = realloc(seg, sizeof(int) * cap); }
				seg[used] = (int)i;
				next[used] = head[v * gx + u];
				head[v * gx + u] = used++;
			}
	}
#pragma omp parallel for schedule(static, 2048)
	for (long i = 0; i < n; i++) {
		dist[i] = 1e9f;
		s[i] = 0;
		side[i] = 0;
		if (x[i] < x0 || z[i] < z0 || x[i] >= x1 || z[i] >= z1) continue;
		int c = (int)((z[i] - z0) / C) * gx + (int)((x[i] - x0) / C);
		double best = 1e18;
		for (int k = head[c]; k >= 0; k = next[k]) {
			long q = seg[k];
			double dx = px[q + 1] - px[q], dz = pz[q + 1] - pz[q];
			double l2 = dx * dx + dz * dz;
			double t = l2 > 0 ? ((x[i] - px[q]) * dx + (z[i] - pz[q]) * dz) / l2 : 0;
			if (t < 0) t = 0;
			if (t > 1) t = 1;
			double ex = x[i] - px[q] - dx * t, ez = z[i] - pz[q] - dz * t;
			double d2 = ex * ex + ez * ez;
			if (d2 < best) {
				best = d2;
				dist[i] = (float)sqrt(d2);
				s[i] = (float)(ps[q] + (ps[q + 1] - ps[q]) * t);
				side[i] = (dx * ez - dz * ex) > 0 ? 1.0f : -1.0f;
			}
		}
	}
	free(head); free(next); free(seg);
}
