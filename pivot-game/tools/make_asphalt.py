"""Tileable asphalt: stone grit, tar-sealed cracks, gentle wear. Writes albedo/normal/rough PNGs.
Usage: python3 make_asphalt.py <out_dir>"""
import sys
import numpy as np
from PIL import Image

N = 1024
rng = np.random.default_rng(11)


def blur_noise(scale):
    """Periodic (tileable) smooth noise: white noise low-passed in the Fourier domain."""
    f = np.fft.fft2(rng.standard_normal((N, N)))
    ky = np.fft.fftfreq(N)[:, None]
    kx = np.fft.fftfreq(N)[None, :]
    g = np.exp(-(kx * kx + ky * ky) * (scale * scale) * 40.0)
    out = np.real(np.fft.ifft2(f * g))
    return (out - out.mean()) / (out.std() + 1e-9)


def main():
    out = sys.argv[1]
    big = blur_noise(60.0)
    mid = blur_noise(14.0)
    fine = blur_noise(1.2)
    grit = blur_noise(0.6)
    base = 0.47 + big * 0.03 + mid * 0.02
    # light stones and dark pits
    stones = np.clip((grit - 1.3) * 0.5, 0, 1)
    pits = np.clip((-grit - 1.6) * 0.6, 0, 1)
    alb = base + stones * 0.22 - pits * 0.12 + fine * 0.015
    height = grit * 0.4 + stones * 1.5 - pits * 1.2
    rough = np.full((N, N), 0.86) - stones * 0.1
    # tar snakes: sealed cracks, a bit shiny
    tar = np.zeros((N, N))
    for k in range(9):
        y, x = rng.uniform(0, N, 2)
        ang = rng.uniform(0, 2 * np.pi)
        for step in range(int(rng.uniform(300, 900))):
            ang += rng.normal(0, 0.12)
            y = (y + np.sin(ang)) % N
            x = (x + np.cos(ang)) % N
            w = 2 + int(2 * abs(np.sin(step * 0.05)))
            iy, ix = int(y), int(x)
            for dy in range(-w, w + 1):
                for dx in range(-w, w + 1):
                    if dy * dy + dx * dx <= w * w:
                        tar[(iy + dy) % N, (ix + dx) % N] = 1.0
    alb = alb * (1 - tar) + tar * 0.16
    height = height * (1 - tar) + tar * 0.3
    rough = rough * (1 - tar) + tar * 0.45
    tint = np.array([1.04, 1.0, 0.95])  # a touch warm, so the blue sky light evens it out
    rgb = np.clip(alb[..., None] * tint, 0, 1)
    Image.fromarray((rgb ** (1 / 1.0) * 255).astype(np.uint8)).save(f"{out}/asphalt_albedo.png")
    gx = (np.roll(height, -1, 1) - np.roll(height, 1, 1)) * 0.5
    gy = (np.roll(height, -1, 0) - np.roll(height, 1, 0)) * 0.5
    nz = np.ones_like(gx)
    nrm = np.stack([-gx * 1.2, gy * 1.2, nz], -1)
    nrm /= np.linalg.norm(nrm, axis=-1, keepdims=True)
    Image.fromarray(((nrm * 0.5 + 0.5) * 255).astype(np.uint8)).save(f"{out}/asphalt_normal.png")
    Image.fromarray((np.clip(rough, 0, 1) * 255).astype(np.uint8)).save(f"{out}/asphalt_rough.png")


if __name__ == "__main__":
    main()
