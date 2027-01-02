/* Takes pictures of the plants (make_plants.py): plain triangles with leaves cut out of a sheet, seen from
   straight ahead and far away. What comes out per dot: colour, how much of it's there, which way it faces
   (right, up, towards you) and how deep inside the crown it is. */
#include <math.h>
#include <stddef.h>
#include <stdint.h>

static void look_up(const uint8_t *p, int n, int ch, float u, float v, float *o)
{
	u = u * n - 0.5f;
	v = v * n - 0.5f;
	int i = (int)floorf(u), j = (int)floorf(v);
	float a = u - i, b = v - j;
	int i0 = ((i % n) + n) % n, j0 = ((j % n) + n) % n, i1 = (i0 + 1) % n, j1 = (j0 + 1) % n;
	const uint8_t *q00 = p + (size_t)(j0 * n + i0) * ch, *q10 = p + (size_t)(j0 * n + i1) * ch;
	const uint8_t *q01 = p + (size_t)(j1 * n + i0) * ch, *q11 = p + (size_t)(j1 * n + i1) * ch;
	for (int k = 0; k < ch; k++)
		o[k] = ((q00[k] * (1 - a) + q10[k] * a) * (1 - b) + (q01[k] * (1 - a) + q11[k] * a) * b) / 255.0f;
}

/* v: pos3 nrm3 uv2 col4 (flutter, phase, how open, what it is) per corner. cam: right3 up3 back3 middle3 half. */
void shoot(const float *v, const int *ix, int tris, const uint8_t *sheet, int sn, const uint8_t *bark, int bn,
	const uint8_t *rock, int rn, const float *cam, int W, float *out, float *depth)
{
	const float *R = cam, *U = cam + 3, *B = cam + 6, *C = cam + 9;
	float half = cam[12];
	for (int t = 0; t < tris; t++) {
		float p[3][3];
		const float *q[3];
		for (int k = 0; k < 3; k++) {
			q[k] = v + (size_t)ix[t * 3 + k] * 12;
			float d[3] = {q[k][0] - C[0], q[k][1] - C[1], q[k][2] - C[2]};
			p[k][0] = ((d[0] * R[0] + d[1] * R[1] + d[2] * R[2]) / half * 0.5f + 0.5f) * W;
			p[k][1] = (0.5f - (d[0] * U[0] + d[1] * U[1] + d[2] * U[2]) / half * 0.5f) * W;
			p[k][2] = d[0] * B[0] + d[1] * B[1] + d[2] * B[2];
		}
		float ar = (p[1][0] - p[0][0]) * (p[2][1] - p[0][1]) - (p[2][0] - p[0][0]) * (p[1][1] - p[0][1]);
		if (fabsf(ar) < 1e-6f)
			continue;
		float kind = q[0][11];
		if (kind < 0.9f && ar < 0)          /* (what's solid shows only its front) */
			continue;
		float lx = fminf(p[0][0], fminf(p[1][0], p[2][0])), hx = fmaxf(p[0][0], fmaxf(p[1][0], p[2][0]));
		float ly = fminf(p[0][1], fminf(p[1][1], p[2][1])), hy = fmaxf(p[0][1], fmaxf(p[1][1], p[2][1]));
		int x0 = lx < 0 ? 0 : (int)lx, x1 = hx >= W ? W - 1 : (int)hx, y0 = ly < 0 ? 0 : (int)ly, y1 = hy >= W ? W - 1 : (int)hy;
		for (int y = y0; y <= y1; y++)
			for (int x = x0; x <= x1; x++) {
				float px = x + 0.5f, py = y + 0.5f;
				float a = ((p[1][0] - px) * (p[2][1] - py) - (p[2][0] - px) * (p[1][1] - py)) / ar;
				float b = ((p[2][0] - px) * (p[0][1] - py) - (p[0][0] - px) * (p[2][1] - py)) / ar;
				float c = 1 - a - b;
				if (a < 0 || b < 0 || c < 0)
					continue;
				float z = a * p[0][2] + b * p[1][2] + c * p[2][2];
				size_t at = (size_t)y * W + x;
				if (z <= depth[at])
					continue;
				float f[12];
				for (int k = 0; k < 12; k++)
					f[k] = a * q[0][k] + b * q[1][k] + c * q[2][k];
				float col[4] = {0.6f, 0.5f, 0.4f, 1};
				if (kind > 0.9f) {
					look_up(sheet, sn, 4, f[6], f[7], col);
					if (col[3] < 0.5f)
						continue;
				} else if (kind > 0.3f) {
					look_up(bark, bn, 3, f[6], f[7], col);
					if (kind < 0.45f) {       /* a birch's */
						float g = col[0] * 0.5f + 0.62f;
						col[0] = g; col[1] = g * 0.98f; col[2] = g * 0.94f;
					}
				} else if (kind > 0.15f) {
					col[0] = 0.80f; col[1] = 0.64f; col[2] = 0.44f;
				} else {
					look_up(rock, rn, 3, (f[0] + f[2] * 0.7f) / 6, (f[1] + f[2] * 0.7f) / 6, col);
				}
				float n[3] = {f[3], f[4], f[5]};
				float l = sqrtf(n[0] * n[0] + n[1] * n[1] + n[2] * n[2]) + 1e-6f;
				depth[at] = z;
				float *o = out + at * 8;
				o[0] = col[0]; o[1] = col[1]; o[2] = col[2]; o[3] = 1;
				o[4] = (n[0] * R[0] + n[1] * R[1] + n[2] * R[2]) / l;
				o[5] = (n[0] * U[0] + n[1] * U[1] + n[2] * U[2]) / l;
				o[6] = (n[0] * B[0] + n[1] * B[1] + n[2] * B[2]) / l;
				o[7] = f[10];
			}
	}
}
