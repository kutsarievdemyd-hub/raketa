// Clouds over the town, marched through once and for all (make_sky.py builds and runs this).
//
// Writes the upper half of the sky as a square picture (half an octahedron: straight up is in the
// middle, the horizon runs along the edges) of four floats:
//   sun light scattered to us | light of the sky and the ground | how much it hides | how clear the air is
// Lengths are in kilometres. The observer stands at the origin, on the ground, y up.
#include <math.h>
#include <stdio.h>
#include <stdlib.h>
#include <string.h>
#include <omp.h>

typedef struct { float x, y, z; } V;
static inline V v3(float x, float y, float z) { V r = {x, y, z}; return r; }
static inline V add(V a, V b) { return v3(a.x + b.x, a.y + b.y, a.z + b.z); }
static inline V mul(V a, float s) { return v3(a.x * s, a.y * s, a.z * s); }
static inline float dot(V a, V b) { return a.x * b.x + a.y * b.y + a.z * b.z; }
static inline float clampf(float x, float a, float b) { return x < a ? a : x > b ? b : x; }
static inline float mix(float a, float b, float t) { return a + (b - a) * t; }
static inline float smooth(float a, float b, float x) { float t = clampf((x - a) / (b - a), 0, 1); return t * t * (3 - 2 * t); }

static unsigned rs = 1;
static float rnd(void) { rs = rs * 1664525u + 1013904223u; unsigned x = rs; x ^= x >> 15; x *= 0x2c1b3c6du; x ^= x >> 12; return (x & 0xffffff) / 16777216.0f; }
static inline unsigned h3(int x, int y, int z, unsigned s) {
	unsigned h = (unsigned)x * 73856093u ^ (unsigned)y * 19349663u ^ (unsigned)z * 83492791u ^ s * 2654435761u;
	h ^= h >> 13; h *= 0x5bd1e995u; h ^= h >> 15; h *= 0x2c1b3c6du; h ^= h >> 13; return h;
}

// ---- round lumps: 1 in the middle of a lump, 0 where three meet; repeats every 1
#define NW 128
#define CELLS 8
static float *W;
static void lumps(unsigned seed) {
	W = malloc(sizeof(float) * NW * NW * NW);
	#pragma omp parallel for collapse(2)
	for (int z = 0; z < NW; z++) for (int y = 0; y < NW; y++) for (int x = 0; x < NW; x++) {
		float px = (x + 0.5f) / NW * CELLS, py = (y + 0.5f) / NW * CELLS, pz = (z + 0.5f) / NW * CELLS;
		int ix = floorf(px), iy = floorf(py), iz = floorf(pz);
		float best = 9, acc = 0;
		for (int c = -1; c <= 1; c++) for (int b = -1; b <= 1; b++) for (int a = -1; a <= 1; a++) {
			int cx = ix + a, cy = iy + b, cz = iz + c;
			unsigned h = h3((cx + CELLS) % CELLS, (cy + CELLS) % CELLS, (cz + CELLS) % CELLS, seed);
			float qx = cx + (h & 1023) / 1024.0f, qy = cy + ((h >> 10) & 1023) / 1024.0f, qz = cz + ((h >> 20) & 1023) / 1024.0f;
			float d2 = (px - qx) * (px - qx) + (py - qy) * (py - qy) + (pz - qz) * (pz - qz);
			if (d2 < best) best = d2;
			acc += expf(-9.0f * d2);
		}
		// (a soft nearest: lumps run into each other instead of meeting in a knife edge)
		float soft = -logf(acc + 1e-9f) / 9.0f;
		W[(z * NW + y) * NW + x] = clampf(1.0f - (0.75f * soft + 0.25f * best) * 1.35f, 0, 1);
	}
}
static inline float lump(float x, float y, float z) {
	x = x * NW - 0.5f; y = y * NW - 0.5f; z = z * NW - 0.5f;
	float fx = floorf(x), fy = floorf(y), fz = floorf(z);
	int ix = (int)fx & (NW - 1), iy = (int)fy & (NW - 1), iz = (int)fz & (NW - 1);
	int jx = (ix + 1) & (NW - 1), jy = (iy + 1) & (NW - 1), jz = (iz + 1) & (NW - 1);
	x -= fx; y -= fy; z -= fz;
	#define AT(a, b, c) W[((c) * NW + (b)) * NW + (a)]
	float a = mix(mix(AT(ix, iy, iz), AT(jx, iy, iz), x), mix(AT(ix, jy, iz), AT(jx, jy, iz), x), y);
	float b = mix(mix(AT(ix, iy, jz), AT(jx, iy, jz), x), mix(AT(ix, jy, jz), AT(jx, jy, jz), x), y);
	return mix(a, b, z);
}

// ---- plain smooth 2D noise
static float n2(float x, float y, unsigned s) {
	int ix = floorf(x), iy = floorf(y);
	float fx = x - ix, fy = y - iy;
	fx = fx * fx * fx * (fx * (fx * 6 - 15) + 10); fy = fy * fy * fy * (fy * (fy * 6 - 15) + 10);
	#define H(a, b) ((h3(a, b, 7, s) & 0xffff) / 65535.0f)
	return mix(mix(H(ix, iy), H(ix + 1, iy), fx), mix(H(ix, iy + 1), H(ix + 1, iy + 1), fx), fy);
}
static float fbm2(float x, float y, int oct, unsigned s) {
	float v = 0, a = 0.5f, t = 0;
	for (int i = 0; i < oct; i++) { v += a * n2(x, y, s + i); t += a; a *= 0.5f; float X = 0.8f * x - 0.6f * y, Y = 0.6f * x + 0.8f * y; x = X * 2.03f + 11.3f; y = Y * 2.03f + 5.1f; }
	return v / t;
}

// ---- where the clouds are: how high each one stands, over a square of the land (one map of it
// all, and a finer one of what's near)
#define NM 4096
typedef struct { float half, *T, *S; } Map;     // the height; how big the cloud is that it belongs to
static Map far_ = {125.0f}, near_ = {17.0f};
static float half = 125.0f;        // km to each side
static float base = 1.15f, ceilh = 5.2f, earth = 6371.0f;

static void dome_on(Map *m, float cx, float cz, float r, float h, float size) {
	float hf = m->half;
	int x0 = (int)((cx - r + hf) / (2 * hf) * NM), x1 = (int)((cx + r + hf) / (2 * hf) * NM) + 1;
	int y0 = (int)((cz - r + hf) / (2 * hf) * NM), y1 = (int)((cz + r + hf) / (2 * hf) * NM) + 1;
	if (x0 < 0) x0 = 0; if (y0 < 0) y0 = 0; if (x1 > NM - 1) x1 = NM - 1; if (y1 > NM - 1) y1 = NM - 1;
	for (int y = y0; y <= y1; y++) for (int x = x0; x <= x1; x++) {
		float dx = (x + 0.5f) / NM * 2 * hf - hf - cx, dz = (y + 0.5f) / NM * 2 * hf - hf - cz;
		float d2 = (dx * dx + dz * dz) / (r * r);
		if (d2 >= 1) continue;
		float t = h * powf(1 - d2, 0.62f);
		float *p = &m->T[y * NM + x], *q = &m->S[y * NM + x];
		// (two domes that overlap run together softly)
		float was = *p, hi = fmaxf(was, t), k = 0.18f * size + 0.02f, u = clampf(1 - fabsf(was - t) / k, 0, 1);
		if (was > 0) hi += u * u * k * 0.25f;
		*q = fmaxf(*q, size);
		*p = hi;
	}
}
static void dome(float cx, float cz, float r, float h, float size) {
	dome_on(&far_, cx, cz, r, h, size);
	if (fabsf(cx) - r < near_.half && fabsf(cz) - r < near_.half) dome_on(&near_, cx, cz, r, h, size);
}

// The size changes gently from one cloud to the next, and there are no cliffs in the heights
static void soften(float *a, float *w, float km, float hf, int times) {
	int R = (int)(km / (2 * hf) * NM);
	if (R < 1) return;
	float *b = malloc(sizeof(float) * NM * NM), *wb = w ? malloc(sizeof(float) * NM * NM) : 0;
	for (int k = 0; k < times * 2; k++) {
		#pragma omp parallel for
		for (int j = 0; j < NM; j++) {
			double s = 0, sw = 0;
			#define P(i) (k & 1 ? (size_t)(i) * NM + j : (size_t)j * NM + (i))
			for (int i = -R; i < NM; i++) {
				if (i + R < NM) { s += a[P(i + R)]; if (w) sw += w[P(i + R)]; }
				if (i - R - 1 >= 0) { s -= a[P(i - R - 1)]; if (w) sw -= w[P(i - R - 1)]; }
				if (i >= 0) { b[P(i)] = s / (2 * R + 1); if (w) wb[P(i)] = sw / (2 * R + 1); }
			}
		}
		memcpy(a, b, sizeof(float) * NM * NM);
		if (w) memcpy(w, wb, sizeof(float) * NM * NM);
	}
	free(b); if (wb) free(wb);
}

// a heap of cumulus: a broad low foot, towers in the middle, smaller heaps round it
static void heap(float cx, float cz, float r, float h) {
	float ang = rnd() * 6.283f, sx = 1.0f + rnd() * 0.55f, sz = 1.0f / sx;
	int n = 5 + (int)(rnd() * 5) + (int)(r * 3);
	float ca = cosf(ang), sa = sinf(ang);
	for (int i = 0; i < n; i++) {
		float a = rnd() * 6.283f, q = powf(rnd(), 0.7f) * r * 0.85f;
		float x = cosf(a) * q * sx, z = sinf(a) * q * sz;
		float k = 1.0f - q / r;               // tall in the middle, low at the rim
		float rr = r * (0.26f + 0.34f * rnd()) * (0.65f + 0.5f * k);
		float hh = h * (0.28f + 0.72f * k * (0.55f + 0.45f * rnd()));
		dome(cx + x * ca - z * sa, cz + x * sa + z * ca, rr, hh, r);
	}
	int m = 3 + (int)(rnd() * 6);
	for (int i = 0; i < m; i++) {
		float a = rnd() * 6.283f, q = r * (0.95f + 0.5f * rnd());
		float x = cosf(a) * q * sx, z = sinf(a) * q * sz, rr = r * (0.10f + 0.16f * rnd());
		dome(cx + x * ca - z * sa, cz + x * sa + z * ca, rr, rr * (0.5f + 0.5f * rnd()), rr * 1.4f);
	}
}

static inline void land(float x, float z, float *t, float *s) {
	const Map *m = fabsf(x) < near_.half * 0.88f && fabsf(z) < near_.half * 0.88f ? &near_ : &far_;
	float hf = m->half;
	float u = (x + hf) / (2 * hf) * NM - 0.5f, w = (z + hf) / (2 * hf) * NM - 0.5f;
	if (u < 0 || w < 0 || u >= NM - 1 || w >= NM - 1) { *t = 0; *s = 1; return; }
	int i = (int)u, j = (int)w; float a = u - i, b = w - j;
	const float *p = &m->T[j * NM + i], *q = &m->S[j * NM + i];
	*t = mix(mix(p[0], p[1], a), mix(p[NM], p[NM + 1], a), b);
	*s = mix(mix(q[0], q[1], a), mix(q[NM], q[NM + 1], a), b);
}

// Lumps upon lumps, like cauliflower: each lot 2.2 times finer than the last, always in the same
// place; how much there is of each goes by how big the cloud is.
static const float ENV[8] = {1.15f, 0.50f, 0.24f, 0.115f, 0.055f, 0.0f, 0.0f, 0.0f};
static const float LEFT[8] = {1.03f, 0.46f, 0.21f, 0.085f, 0.03f, 0.0f, 0.0f, 0.0f};   // half of all that's to come

// How deep inside a cloud (km, negative outside: how far it is at least, roughly)
static inline float inside(V p, float alt, int fine) {
	float h = alt - base;
	if (h < -0.4f || h > ceilh) return -fmaxf(0.05f, h < 0 ? -h : h - ceilh);
	float t, s;
	land(p.x, p.z, &t, &s);
	float k = clampf(s * 0.5f, 0.12f, 0.85f);          // how big its lumps are
	float top = t - h;
	if (t < 0.25f * k) top -= (0.25f * k - fmaxf(t, 0)) * 3.5f;     // (nothing grows out of nowhere)
	float d = fminf(top * 0.8f, h * 1.6f + 0.02f);
	if (d < -k * 0.9f) return d + k * 0.6f;
	float up = smooth(-0.02f, 0.35f * k + 0.05f, h);    // (none at the flat foot)
	float l = logf(k / 0.85f) * 1.26830f;               // (log to the base of 2.2)
	float f = 0.194f, last = fine == 0 ? 1.01f : fine == 1 ? 2.01f : 4.01f;
	for (int j = 0; j < 9; j++, f *= 2.2f) {
		float u = j + l;
		if (u <= -1) continue;
		if (u > last) break;
		int i = u < 0 ? 0 : (int)u;
		float amp = u < 0 ? ENV[0] * (u + 1) : mix(ENV[i], ENV[i + 1], u - i);
		float left = u < 0 ? LEFT[0] : mix(LEFT[i], LEFT[i + 1], u - i);
		if (d < -k * left || d > k * left * 1.6f) return d;
		float keep = 0.24f + 0.10f * i;
		d += k * amp * (lump(p.x * f + 0.37f * j, alt * f + 0.21f * j, p.z * f + 0.59f * j) - 0.52f) * (keep + (1 - keep) * up);
	}
	return d;
}

static float sigma = 34.0f;
static inline float altitude(V p) { return p.y + (p.x * p.x + p.z * p.z) / (2 * earth); }
static inline float thick(V p, int fine) {
	float d = inside(p, altitude(p), fine);
	return d <= 0 ? 0 : sigma * clampf(d / 0.06f, 0, 1);
}

static inline float hg(float c, float g) { float g2 = g * g; return (1 - g2) / (12.566f * powf(1 + g2 - 2 * g * c, 1.5f)); }

int main(int argc, char **argv) {
	const char *out = argv[1];
	int N = atoi(argv[2]);
	float el = atof(argv[3]) * 0.0174533f, az = atof(argv[4]) * 0.0174533f;
	rs = atoi(argv[5]);
	float much = atof(argv[6]), big = atof(argv[7]), wisps = atof(argv[8]);
	int spp = argc > 9 ? atoi(argv[9]) : 1;
	// (as Godot turns a light: azimuth from +z towards +x, the light comes from there)
	V sun = v3(sinf(az) * cosf(el), sinf(el), cosf(az) * cosf(el));
	lumps(rs * 7 + 3);
	Map *maps[2] = {&far_, &near_};
	for (int i = 0; i < 2; i++) { maps[i]->T = calloc(NM * NM, sizeof(float)); maps[i]->S = calloc(NM * NM, sizeof(float)); }
	unsigned fs = rs * 31 + 5;
	// small ones everywhere the weather lets them, a few big ones
	int tries = (int)(5200 * much);
	for (int i = 0; i < tries; i++) {
		float x = (rnd() * 2 - 1) * half, z = (rnd() * 2 - 1) * half;
		float w = fbm2(x / 34 + 40, z / 34 + 40, 3, fs);
		if (w < 0.50f - 0.04f * much) continue;
		float g = powf(rnd(), 2.6f);
		float r = 0.35f + 1.5f * g + 1.2f * smooth(0.55f, 0.75f, w) * rnd();
		if (x * x + z * z < 6.0f) continue;       // (not right overhead: the town wants its sun)
		heap(x, z, r, r * (0.55f + 0.55f * rnd()));
	}
	// a dozen or so well up in the sky, where one looks between the houses
	int highs = (int)(10 * much);
	for (int i = 0; i < highs; i++) {
		float a = (i + 0.8f * rnd()) / highs * 6.283f, q = 2.6f + powf(rnd(), 1.3f) * 4.6f;
		float da = fabsf(remainderf(a - az, 6.2831853f));
		float r = 0.34f + 0.13f * q * (0.5f + rnd());
		if (da < 0.30f + r / q) continue;
		heap(sinf(a) * q, cosf(a) * q, r, r * (0.45f + 0.35f * rnd()));
	}
	int bigs = (int)(74 * big);
	for (int i = 0; i < bigs; i++) {
		float a = rnd() * 6.283f, q = 7.5f + powf(rnd(), 0.75f) * 95;
		// (none in front of the sun)
		float da = fabsf(remainderf(a - az, 6.2831853f));
		if (da < 0.42f && q < 14) continue;
		float r = 1.6f + 2.4f * rnd() * (0.6f + 0.4f * big);
		heap(sinf(a) * q, cosf(a) * q, r, r * (0.72f + 0.5f * rnd()));
	}
	// ragged outlines
	for (int k = 0; k < 2; k++) {
		Map *m = maps[k];
		float *w = malloc(sizeof(float) * NM * NM);
		#pragma omp parallel for
		for (int i = 0; i < NM * NM; i++) w[i] = m->T[i] > 0 ? 1 : 0;
		soften(m->S, w, 0.45f, m->half, 2);
		soften(m->T, 0, k ? 0.03f : 0.07f, m->half, 2);
		#pragma omp parallel for
		for (int y = 0; y < NM; y++) for (int x = 0; x < NM; x++) {
			float *p = &m->T[y * NM + x], *q = &m->S[y * NM + x], ww = w[y * NM + x];
			*q = ww > 0.001f ? *q / ww : 1.0f;
			if (*p <= 0) continue;
			float s = clampf(*q, 0.5f, 3.0f), X = (x + 0.5f) / NM * 2 * m->half - m->half, Z = (y + 0.5f) / NM * 2 * m->half - m->half;
			float n = fbm2(X * 1.1f / s + 50, Z * 1.1f / s + 50, 2, fs + 9) - 0.5f;
			*p = fmaxf(0.0f, *p * (1.0f + 1.1f * n) - 0.02f);
		}
		free(w);
	}
	float *im = calloc((size_t)N * N * 4, sizeof(float));
	#pragma omp parallel for schedule(dynamic, 8)
	for (int py = 0; py < N; py++) for (int px = 0; px < N; px++) {
		float acc[4] = {0, 0, 0, 0};
		for (int sp = 0; sp < spp; sp++) {
			unsigned h = h3(px, py, sp, 99);
			float jx = spp > 1 ? ((h & 1023) / 1024.0f) : 0.5f, jy = spp > 1 ? (((h >> 10) & 1023) / 1024.0f) : 0.5f, jt = ((h >> 20) & 1023) / 1024.0f;
			float u = (px + jx) / N * 2 - 1, v = (py + jy) / N * 2 - 1;
			// half an octahedron, turned by 45 degrees so that it fills the square
			float ox = (u + v) * 0.5f, oz = (u - v) * 0.5f, oy = 1 - fabsf(ox) - fabsf(oz);
			float l = 1 / sqrtf(ox * ox + oy * oy + oz * oz);
			V d = v3(ox * l, fmaxf(oy, 0.0005f) * l, oz * l);
			float cs = dot(d, sun);
			// the phase function, octave by octave (light that has been scattered again and again
			// comes from everywhere)
			float ph[5];
			{ float g = 1; for (int i = 0; i < 5; i++) { ph[i] = 12.566f * (0.62f * hg(cs, 0.72f * g) + 0.38f * hg(cs, -0.22f * g)); g *= 0.5f; } }
			// along the ray: into the layer, and out of it
			float b = d.y * earth;
			float t0 = -b + sqrtf(b * b + 2 * earth * (base - 0.25f));
			float t1 = -b + sqrtf(b * b + 2 * earth * (base + ceilh));
			t1 = fminf(t1, half * 1.35f);
			float T = 1, sunl = 0, amb = 0, clear = 0;
			float t = t0 + jt * 0.02f, was = t;
			int out_ = 1;
			while (t < t1 && T > 0.006f) {
				V p = mul(d, t);
				int fine = t < 40 ? 2 : 1;
				float dn = inside(p, altitude(p), fine);
				float least = 0.012f + t * 0.0006f;
				if (dn <= 0) { was = t; out_ = 1; t += fmaxf(least, -dn * 0.5f); continue; }
				if (out_) {
					// (just in: go back to where its surface is, or the steps would show as contour lines)
					float lo = was, hi = t;
					for (int i = 0; i < 6; i++) {
						float m = (lo + hi) * 0.5f;
						V q = mul(d, m);
						if (inside(q, altitude(q), fine) > 0) hi = m; else lo = m;
					}
					out_ = 0;
					t = hi + jt * least;
					p = mul(d, t);
					dn = fmaxf(0.002f, inside(p, altitude(p), fine));
				}
				float st = least * (0.8f + 0.4f * jt) + 0.07f * dn;
				float sg = sigma * clampf(dn / 0.06f, 0, 1);
				// towards the sun
				float tau = 0, a = 0.02f, step = 0.035f;
				for (int i = 0; i < 9; i++) {
					V q = add(p, mul(sun, a + step * (0.3f + 0.4f * jt)));
					tau += thick(q, i < 3 ? fine : 0) * step;
					a += step; step *= 1.62f;
					if (tau > 60) break;
				}
				float L = 0, A = 1, B = 1;
				for (int i = 0; i < 5; i++) { L += A * ph[i] * expf(-tau * B); A *= 0.55f; B *= 0.40f; }
				// (thin edges facing the sun are darker than they'd be: the powder effect)
				L *= 1 - 0.45f * expf(-tau * 2.2f - sg * 0.02f) * (0.5f - 0.5f * cs);
				// the open sky above, the ground below
				float tu = 0;
				tu += thick(add(p, v3(0, 0.07f, 0)), 1) * 0.12f;
				tu += thick(add(p, v3(0, 0.25f, 0)), 0) * 0.28f;
				tu += thick(add(p, v3(0, 0.7f, 0)), 0) * 0.6f;
				float alt = altitude(p) - base;
				float up = 0.6f * expf(-tu * 0.20f) + 0.4f * expf(-tu * 0.05f);
				float am = 0.20f + 0.80f * up + 0.10f * expf(-alt * 2.2f);
				float tr = expf(-sg * st), w = T * (1 - tr);
				sunl += w * L; amb += w * am; clear += w * expf(-t / 62.0f);
				T *= tr; t += st;
			}
			float al = 1 - T;
			if (al > 0.0005f) clear /= al; else clear = 1;
			// wisps far above it all
			if (wisps > 0 && T > 0.01f) {
				float hh = 8.6f, tt = -b + sqrtf(b * b + 2 * earth * hh);
				float x = d.x * tt, z = d.z * tt;
				float wx = fbm2(x / 19 + 7, z / 19 + 3, 4, fs + 21) - 0.5f, wz = fbm2(x / 19 + 47, z / 19 + 13, 4, fs + 22) - 0.5f;
				float gx = x + wx * 9, gz = z + wz * 9;
				float r1 = gx * 0.82f + gz * 0.57f, r2 = -gx * 0.57f + gz * 0.82f;
				float str = fbm2(r1 / 30, r2 / 4.2f, 6, fs + 33);
				float fine = fbm2(r1 / 5, r2 / 0.45f, 4, fs + 35);
				float where = smooth(0.47f, 0.68f, fbm2(x / 48 + 3, z / 48 + 9, 3, fs + 41));
				float c = wisps * where * smooth(0.42f, 0.86f, str * 0.72f + fine * 0.28f);
				c *= smooth(0.0f, 0.10f, d.y);
				float LL = 0.62f + 0.9f * ph[1] * 0.35f;
				sunl += T * c * LL * 0.8f; amb += T * c * 0.7f;
				float a2 = al + T * c;
				if (a2 > 0.0005f) clear = (clear * al + T * c * expf(-tt / 90.0f)) / a2;
				al = a2;
			}
			acc[0] += sunl; acc[1] += amb; acc[2] += al; acc[3] += clear;
		}
		for (int k = 0; k < 4; k++) im[((size_t)py * N + px) * 4 + k] = acc[k] / spp;
	}
	FILE *f = fopen(out, "wb");
	fwrite(im, sizeof(float), (size_t)N * N * 4, f);
	fclose(f);
	return 0;
}
