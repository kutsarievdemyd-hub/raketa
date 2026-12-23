"""The lumps in smoke and fire (shaders/puff.gdshader): R how thick it is there, G and B which way
the lump leans, A a finer grain. Repeats without a seam.
  cd pivot-game/tools; python3 make_puff.py"""
import numpy as np
from PIL import Image

N = 256
rng = np.random.default_rng(11)
yy, xx = np.mgrid[0:N, 0:N] / N


def cells(k):
    """Distance to the nearest of k*k points strewn about, 0 (on one) .. 1."""
    pts = (np.stack(np.meshgrid(np.arange(k), np.arange(k), indexing='ij'), -1) + rng.random((k, k, 2)) * 0.9 + 0.05) / k
    best = np.full((N, N), 9.0)
    for p in pts.reshape(-1, 2):
        dy = np.abs(yy - p[0]); dy = np.minimum(dy, 1 - dy)
        dx = np.abs(xx - p[1]); dx = np.minimum(dx, 1 - dx)
        best = np.minimum(best, dx * dx + dy * dy)
    return np.clip(np.sqrt(best) * k, 0, 1)


def ball(k):
    d = cells(k)
    return np.sqrt(np.clip(1 - (d / 0.92) ** 2, 0, 1))      # a round lump on each


def fbm(beta, lo):
    f = np.fft.fftfreq(N) * N
    fx, fy = np.meshgrid(f, f)
    r = np.hypot(fx, fy); r[0, 0] = 1
    a = np.where(r < lo, 0, r ** -beta)
    s = np.fft.ifft2(np.fft.fft2(rng.standard_normal((N, N))) * a).real
    return (s - s.min()) / (s.max() - s.min())


h = 0.55 * ball(5) + 0.28 * ball(11) + 0.12 * ball(23) + 0.35 * fbm(1.9, 1)
h = np.clip((h - h.mean()) / (h.std() * 4.6) + 0.5, 0, 1)
gx = (np.roll(h, -1, 1) - np.roll(h, 1, 1)) * N / 2
gy = (np.roll(h, -1, 0) - np.roll(h, 1, 0)) * N / 2
s = np.percentile(np.hypot(gx, gy), 97)
fine = fbm(1.35, 6)
fine = np.clip((fine - fine.mean()) / (fine.std() * 4.6) + 0.5, 0, 1)
out = np.stack([h, 0.5 + 0.5 * np.clip(gx / s, -1, 1), 0.5 + 0.5 * np.clip(gy / s, -1, 1), fine], -1)
Image.fromarray((out * 255 + 0.5).astype(np.uint8), 'RGBA').save('../godot/assets/textures/puff.png')
print('puff', h.mean(), h.std(), fine.mean(), fine.std())


# ---------------------------------------------------------------- the black star an explosion leaves

def scorch(n=512):
    r = np.random.default_rng(21)
    y, x = (np.mgrid[0:n, 0:n] + 0.5) / n * 2 - 1
    rad = np.hypot(x, y)
    ang = np.arctan2(y, x)

    def noise(freq, seed):
        g = np.random.default_rng(seed)
        f = np.fft.fftfreq(n)[:, None] ** 2 + np.fft.fftfreq(n)[None, :] ** 2
        k = np.exp(-f * (n / freq) ** 2 * 0.9)
        v = np.fft.ifft2(np.fft.fft2(g.standard_normal((n, n))) * k).real
        return (v - v.mean()) / v.std()

    # rays: how far the soot was thrown, by direction (a few strong ones, many little ones)
    a = np.linspace(-np.pi, np.pi, 4096, endpoint=False)
    reach = np.full_like(a, 0.56)
    for _ in range(26):
        c, w, h = r.uniform(-np.pi, np.pi), r.uniform(0.02, 0.09), r.uniform(0.1, 0.42)
        d = np.abs((a - c + np.pi) % (2 * np.pi) - np.pi)
        reach = np.maximum(reach, 0.5 + h * np.exp(-(d / w) ** 2))
    for _ in range(130):
        c, w, h = r.uniform(-np.pi, np.pi), r.uniform(0.004, 0.016), r.uniform(0.05, 0.3)
        d = np.abs((a - c + np.pi) % (2 * np.pi) - np.pi)
        reach = np.maximum(reach, 0.52 + h * np.exp(-(d / w) ** 2))
    lim = np.interp(ang, a, reach) + 0.045 * noise(9, 3)
    k = 1.0 - np.clip((rad - lim * 0.55) / (lim * 0.45 + 1e-3), 0, 1)
    k = k * k * (3 - 2 * k)
    k *= np.clip(0.9 + 0.12 * noise(22, 4) + 0.08 * noise(80, 5), 0, 1)
    # specks beyond it
    for _ in range(420):
        t, q = r.uniform(0, 2 * np.pi), 0.4 + 0.55 * r.random() ** 0.6
        cx, cy, s = np.cos(t) * q, np.sin(t) * q, r.uniform(0.002, 0.009)
        i0, i1 = int((cy - 0.03 + 1) * n / 2), int((cy + 0.03 + 1) * n / 2)
        j0, j1 = int((cx - 0.03 + 1) * n / 2), int((cx + 0.03 + 1) * n / 2)
        i0, j0 = max(i0, 0), max(j0, 0)
        d = np.hypot(x[i0:i1, j0:j1] - cx, y[i0:i1, j0:j1] - cy)
        k[i0:i1, j0:j1] = np.maximum(k[i0:i1, j0:j1], 0.85 * np.clip(1.5 - d / s, 0, 1))
    k *= 1.0 - np.clip((rad - 0.93) / 0.07, 0, 1)
    # black in the middle, brown and ashen towards the edge
    ash = np.clip(0.5 + 0.35 * noise(14, 6) + 0.2 * noise(60, 7), 0, 1) * np.clip((rad - 0.12) / 0.5, 0, 1)
    c = np.stack([0.045 + 0.13 * ash, 0.042 + 0.118 * ash, 0.04 + 0.1 * ash], -1)
    im = np.dstack([c, np.clip(k, 0, 0.97)])
    Image.fromarray((np.clip(im, 0, 1) * 255 + 0.5).astype(np.uint8), "RGBA").save("../godot/assets/textures/scorch.png")
    print("scorch", k.mean())


scorch()
