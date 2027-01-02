"""The sea's pictures (godot/assets/textures/waves.png, foam.png), both tiling.

waves.png: a patch of wind-blown water from a wave spectrum (as if summed from thousands of sine
waves): R, G = its slope along x and z, B = its height, A = slope squared. The last one is what
keeps the glitter calm far away: where a pixel covers many waves the mean of the squares says how
rough they are together (shaders/water.gdshader).
foam.png: R = lace (the bubbles' walls when foam comes apart), G = the thin veins of it between.

    python3 make_waves.py [preview dir]
"""
import sys
import numpy as np
from PIL import Image

OUT = "../godot/assets/textures/"


def patch(n, tile, wind, lo, hi, spread, seed):
    """A tiling height field: `tile` metres wide, waves from `lo` to `hi` metres long."""
    rng = np.random.default_rng(seed)
    k1 = np.fft.fftfreq(n, d=tile / n) * 2 * np.pi
    kx, kz = np.meshgrid(k1, k1)
    k = np.hypot(kx, kz)
    k[0, 0] = 1.0
    lp = wind * wind / 9.81                      # the longest wave this wind raises
    p = np.exp(-1.0 / (k * lp) ** 2) / k ** 4
    a = np.arctan2(kz, kx)
    p *= (np.abs(np.cos(a)) ** spread) * 0.9 + 0.1
    p *= np.exp(-(k * lo / (2 * np.pi)) ** 2 * 0.6) * (1 - np.exp(-(k * hi / (2 * np.pi)) ** 4))
    p[0, 0] = 0.0
    amp = np.sqrt(p) * (rng.normal(size=k.shape) + 1j * rng.normal(size=k.shape))
    h = np.fft.ifft2(amp).real
    # crests are sharper than troughs: push the surface together towards them
    dx = np.fft.ifft2(np.fft.fft2(h) * -1j * kx / k).real
    dz = np.fft.ifft2(np.fft.fft2(h) * -1j * kz / k).real
    s = 0.55 * lo / max(np.abs(dx).max(), np.abs(dz).max()) * 3.0
    xs, zs = np.meshgrid(np.arange(n), np.arange(n))
    qx = (xs + dx * s * n / tile)
    qz = (zs + dz * s * n / tile)
    h = bilinear(h, qx, qz)
    h -= h.mean()
    gx = (np.roll(h, -1, 1) - np.roll(h, 1, 1)) * n / (2 * tile)
    gz = (np.roll(h, -1, 0) - np.roll(h, 1, 0)) * n / (2 * tile)
    r = np.sqrt((gx ** 2 + gz ** 2).mean())
    return h / h.std(), gx / r, gz / r


def bilinear(a, x, y):
    n = a.shape[0]
    x0 = np.floor(x).astype(int)
    y0 = np.floor(y).astype(int)
    fx, fy = x - x0, y - y0
    g = lambda i, j: a[j % n, i % n]
    return (g(x0, y0) * (1 - fx) + g(x0 + 1, y0) * fx) * (1 - fy) + (g(x0, y0 + 1) * (1 - fx) + g(x0 + 1, y0 + 1) * fx) * fy


def waves(n=1024):
    h, gx, gz = patch(n, 32.0, 7.0, 0.62, 14.0, 2.5, 5)
    clip = lambda v, m: np.clip(v / m * 0.5 + 0.5, 0, 1)
    sq = np.clip((gx ** 2 + gz ** 2) / 12.0, 0, 1)
    img = np.dstack([clip(gx, 3.5), clip(gz, 3.5), clip(h, 3.5), sq])
    Image.fromarray((img * 255 + 0.5).astype(np.uint8), "RGBA").save(OUT + "waves.png")
    return h, gx, gz


def cells(n, count, seed):
    """Distances to the nearest and the second nearest of `count` points, tiling."""
    rng = np.random.default_rng(seed)
    pts = rng.random((count, 2))
    g = max(4, int(np.sqrt(count) / 1.2))
    grid = {}
    for p in pts:
        grid.setdefault((int(p[0] * g), int(p[1] * g)), []).append(p)
    xs, ys = np.meshgrid((np.arange(n) + 0.5) / n, (np.arange(n) + 0.5) / n)
    f1 = np.full((n, n), 9.0)
    f2 = np.full((n, n), 9.0)
    cx = (xs * g).astype(int)
    cy = (ys * g).astype(int)
    for ci in range(g):
        for cj in range(g):
            near = []
            for di in range(-2, 3):
                for dj in range(-2, 3):
                    a, b = ci + di, cj + dj
                    for p in grid.get((a % g, b % g), []):
                        near.append((p[0] + a // g, p[1] + b // g))
            sel = (cx == ci) & (cy == cj)
            x, y = xs[sel], ys[sel]
            a = np.full(x.shape, 9.0)
            b = np.full(x.shape, 9.0)
            for px, py in near:
                d = np.hypot(x - px, y - py)
                b = np.where(d < a, a, np.minimum(b, d))
                a = np.minimum(a, d)
            f1[sel], f2[sel] = a, b
    return f1 * np.sqrt(count), f2 * np.sqrt(count)


def fbm(n, seed, lo, hi, slope):
    rng = np.random.default_rng(seed)
    k1 = np.fft.fftfreq(n) * n
    kx, ky = np.meshgrid(k1, k1)
    k = np.hypot(kx, ky)
    k[0, 0] = 1
    a = k ** (-slope) * (k >= lo) * (k <= hi)
    f = np.fft.ifft2(a * np.exp(2j * np.pi * rng.random((n, n)))).real
    return f / f.std()


def foam(n=1024):
    wx, wy = fbm(n, 1, 1, 24, 1.8), fbm(n, 2, 1, 24, 1.8)
    xs, ys = np.meshgrid(np.arange(n), np.arange(n))
    lace = np.zeros((n, n))
    for count, w in ((60, 0.55), (260, 0.8), (1100, 0.65)):
        f1, f2 = cells(n, count, 7 + count)
        edge = np.clip(1.0 - (f2 - f1) / 0.34, 0, 1)
        edge = bilinear(edge, xs + wx * n * 0.012, ys + wy * n * 0.012)
        lace = np.maximum(lace, edge ** 1.6 * w * np.clip(0.75 + 0.35 * fbm(n, 30 + count, 1, 10, 1.4), 0.15, 1.3))
    lace = np.clip(lace, 0, 1)
    f1, f2 = cells(n, 34, 99)
    vein = np.clip(1.0 - (f2 - f1) / 0.12, 0, 1)
    vein = bilinear(vein, xs + wx * n * 0.03 + fbm(n, 5, 4, 60, 1.2) * n * 0.004, ys + wy * n * 0.03 + fbm(n, 6, 4, 60, 1.2) * n * 0.004)
    big = np.clip(0.5 + 0.22 * fbm(n, 77, 1, 40, 1.5), 0, 1)
    img = np.dstack([lace, vein, big])
    Image.fromarray((img * 255 + 0.5).astype(np.uint8), "RGB").save(OUT + "foam.png")
    return img


if __name__ == "__main__":
    h, gx, gz = waves()
    f = foam()
    if len(sys.argv) > 1:
        n = np.dstack([-gx * 0.25, np.ones_like(gx), -gz * 0.25])
        n /= np.linalg.norm(n, axis=2, keepdims=True)
        l = np.array([0.5, 0.6, -0.6])
        l = l / np.linalg.norm(l)
        s = np.clip((n * l).sum(2), 0, 1)
        a = np.tile(s[::2, ::2], (2, 2))
        Image.fromarray((np.clip(a, 0, 1) * 255).astype(np.uint8)).save(sys.argv[1] + "/waves.jpg")
        Image.fromarray((np.tile(f[::2, ::2], (2, 2, 1)) * 255).astype(np.uint8)).save(sys.argv[1] + "/foam.jpg")
