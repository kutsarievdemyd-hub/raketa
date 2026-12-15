"""Generates tileable textures for Fragile Movers (albedo, normal, roughness) with numpy + Pillow.

Run:  python3 pivot-game/tools/make_textures.py
Writes PNGs into pivot-game/godot/assets/textures/.
"""
import os

import numpy as np
from PIL import Image

OUT = os.path.join(os.path.dirname(__file__), "..", "godot", "assets", "textures")
N = 512
rng = np.random.default_rng(7)


def noise(scale, size=N, seed=None):
    """Tileable smooth noise in [0,1]: white noise blurred in frequency space."""
    r = np.random.default_rng(seed) if seed is not None else rng
    white = r.standard_normal((size, size))
    fx = np.fft.fftfreq(size)[:, None]
    fy = np.fft.fftfreq(size)[None, :]
    f2 = fx * fx + fy * fy
    sigma = 1.0 / max(scale, 1e-3)
    filt = np.exp(-f2 / (2 * sigma * sigma))
    out = np.real(np.fft.ifft2(np.fft.fft2(white) * filt))
    out -= out.min()
    out /= max(out.max(), 1e-9)
    return out


def fbm(octaves=((4, 0.5), (16, 0.3), (64, 0.2))):
    return sum(noise(s) * w for s, w in octaves)


def normal_from_height(h, strength=2.0):
    dx = (np.roll(h, -1, axis=1) - np.roll(h, 1, axis=1)) * strength
    dy = (np.roll(h, -1, axis=0) - np.roll(h, 1, axis=0)) * strength
    nz = np.ones_like(h)
    n = np.stack([-dx, dy, nz], axis=-1)
    n /= np.linalg.norm(n, axis=-1, keepdims=True)
    return ((n * 0.5 + 0.5) * 255).astype(np.uint8)


def save(name, albedo, height, rough, nstrength=2.0):
    os.makedirs(OUT, exist_ok=True)
    a = np.clip(albedo * 255, 0, 255).astype(np.uint8)
    Image.fromarray(a).save(os.path.join(OUT, f"{name}_albedo.png"))
    Image.fromarray(normal_from_height(height, nstrength)).save(os.path.join(OUT, f"{name}_normal.png"))
    r = np.clip(np.broadcast_to(rough, height.shape) * 255, 0, 255).astype(np.uint8)
    Image.fromarray(np.ascontiguousarray(r)).save(os.path.join(OUT, f"{name}_rough.png"))
    print("wrote", name)


def colorize(t, c0, c1):
    c0 = np.array(c0, dtype=float) / 255.0
    c1 = np.array(c1, dtype=float) / 255.0
    return c0 * (1 - t[..., None]) + c1 * t[..., None]


yy, xx = np.mgrid[0:N, 0:N] / N


def plaster():
    n = fbm()
    fine = noise(120)
    h = n * 0.6 + fine * 0.4
    albedo = colorize(n * 0.7 + fine * 0.3, (214, 205, 188), (236, 229, 214))
    save("plaster", albedo, h * 0.3, 0.75 + fine * 0.2, 1.5)


def wallpaper():
    # retro wallpaper: soft stripes with little diamonds
    stripe = (np.sin(xx * np.pi * 2 * 8) * 0.5 + 0.5)
    stripe = np.where(stripe > 0.85, 1.0, 0.0)
    cx = (xx * 8) % 1.0 - 0.5
    cy = (yy * 8) % 1.0 - 0.5
    diamond = (np.abs(cx) + np.abs(cy) < 0.12).astype(float)
    n = noise(8)
    base = colorize(n, (168, 186, 160), (180, 198, 170))
    albedo = base * (1 - stripe[..., None] * 0.12)
    albedo = albedo * (1 - diamond[..., None]) + np.array([0.86, 0.74, 0.5]) * diamond[..., None]
    h = noise(150) * 0.2 + diamond * 0.2
    save("wallpaper", albedo, h, 0.8 + noise(60) * 0.1, 1.0)


def wood_floor():
    planks = 6
    row = np.floor(yy * planks)
    offset = (row * 0.37) % 1.0
    u = (xx + offset) % 1.0
    plank_len = 0.5
    col = np.floor(u / plank_len)
    pid = row * 7 + col
    shade = (np.sin(pid * 12.9898) * 43758.5453) % 1.0
    grain = noise(6)[:, :]
    grain = np.sin((yy * planks * 40 + grain * 6) * np.pi) * 0.5 + 0.5
    edge_y = np.minimum((yy * planks) % 1.0, 1 - (yy * planks) % 1.0)
    edge_x = np.minimum((u / plank_len) % 1.0, 1 - (u / plank_len) % 1.0)
    seam = ((edge_y < 0.02) | (edge_x < 0.006)).astype(float)
    t = 0.35 + shade * 0.4 + grain * 0.2
    albedo = colorize(np.clip(t, 0, 1), (112, 70, 38), (186, 128, 78))
    albedo *= (1 - seam[..., None] * 0.55)
    h = grain * 0.15 - seam * 0.6
    rough = 0.5 + grain * 0.15 + seam * 0.3
    save("wood", albedo, h, rough, 3.0)


def tiles():
    # retro lobby tiles: cream / terracotta checker with grout
    n_t = 8
    tx = np.floor(xx * n_t)
    ty = np.floor(yy * n_t)
    checker = (tx + ty) % 2
    fx = (xx * n_t) % 1.0
    fy = (yy * n_t) % 1.0
    grout = ((fx < 0.03) | (fx > 0.97) | (fy < 0.03) | (fy > 0.97)).astype(float)
    dirt = noise(10)
    c_a = colorize(dirt, (226, 214, 190), (240, 232, 214))
    c_b = colorize(dirt, (156, 74, 50), (180, 92, 64))
    albedo = c_a * (1 - checker[..., None]) + c_b * checker[..., None]
    albedo = albedo * (1 - grout[..., None]) + np.array([0.45, 0.42, 0.38]) * grout[..., None]
    albedo *= (0.92 + noise(40)[..., None] * 0.08)
    h = -grout * 0.8 + noise(200) * 0.05
    rough = 0.25 + grout * 0.6 + dirt * 0.15
    save("tiles", albedo, h, rough, 3.0)


def brick():
    rows = 16
    ry = (yy * rows)
    row = np.floor(ry)
    off = (row % 2) * 0.5
    bx = (xx * 6 + off) % 1.0
    fy = ry % 1.0
    mortar = ((fy < 0.1) | (bx < 0.04)).astype(float)
    bid = row * 13 + np.floor(xx * 6 + off)
    shade = (np.sin(bid * 78.233) * 43758.5453) % 1.0
    n = noise(30)
    albedo = colorize(np.clip(shade * 0.6 + n * 0.4, 0, 1), (128, 52, 36), (178, 84, 58))
    albedo = albedo * (1 - mortar[..., None]) + np.array([0.7, 0.67, 0.62]) * mortar[..., None]
    h = -mortar * 0.8 + noise(120) * 0.15
    save("brick", albedo, h, 0.85 + n * 0.1, 3.0)


def carpet():
    n = noise(200)
    pattern = (np.sin(xx * np.pi * 2 * 2) * 0.5 + 0.5)
    border = ((xx < 0.08) | (xx > 0.92)).astype(float)
    albedo = colorize(n * 0.6 + pattern * 0.2, (120, 26, 34), (150, 38, 44))
    albedo = albedo * (1 - border[..., None]) + np.array([0.78, 0.6, 0.25]) * border[..., None]
    save("carpet", albedo, n * 0.4, 0.95 + n * 0.05, 2.0)


def fabric():
    weave = (np.sin(xx * np.pi * 2 * 96) * np.sin(yy * np.pi * 2 * 96)) * 0.5 + 0.5
    n = noise(12)
    albedo = colorize(n * 0.5 + weave * 0.15, (220, 220, 220), (250, 250, 250))
    save("fabric", albedo, weave * 0.3 + n * 0.1, 0.9 + weave * 0.08, 2.0)


def cardboard():
    flute = np.sin(yy * np.pi * 2 * 40) * 0.5 + 0.5
    n = fbm()
    albedo = colorize(n * 0.7 + flute * 0.1, (168, 122, 72), (196, 152, 98))
    tape = ((xx > 0.44) & (xx < 0.56)).astype(float)
    albedo = albedo * (1 - tape[..., None]) + np.array([0.82, 0.68, 0.42]) * tape[..., None]
    rough = 0.85 - tape * 0.5
    save("cardboard", albedo, flute * 0.1 + n * 0.1, rough, 1.5)


def asphalt():
    n = fbm(((8, 0.4), (60, 0.3), (220, 0.3)))
    speck = (noise(256) > 0.75).astype(float)
    albedo = colorize(n, (52, 54, 58), (78, 80, 86)) + speck[..., None] * 0.05
    save("asphalt", albedo, n * 0.5, 0.9, 2.0)


def concrete():
    n = fbm()
    albedo = colorize(n, (140, 138, 132), (176, 174, 166))
    save("concrete", albedo, n * 0.3, 0.85, 1.5)


def grass():
    n = fbm(((6, 0.5), (32, 0.3), (128, 0.2)))
    blades = noise(256)
    albedo = colorize(n * 0.6 + blades * 0.4, (70, 128, 52), (122, 178, 78))
    save("grass", albedo, blades * 0.5 + n * 0.2, 0.92, 2.5)


def roof():
    n = fbm()
    grit = noise(220)
    albedo = colorize(n * 0.5 + grit * 0.5, (70, 72, 78), (104, 106, 112))
    save("roof", albedo, grit * 0.4, 0.9, 1.5)


def paving():
    """Sidewalk slabs: square stones with thin seams."""
    n = fbm()
    seams = ((xx * 4) % 1 < 0.025) | ((yy * 4) % 1 < 0.025)
    albedo = colorize(n, (178, 172, 160), (206, 200, 188))
    albedo = albedo * (1 - seams[..., None] * 0.35)
    h = n * 0.2 - seams * 0.6
    save("paving", albedo, h, 0.85, 2.0)


if __name__ == "__main__":
    grass()
    roof()
    paving()
    plaster()
    wallpaper()
    wood_floor()
    tiles()
    brick()
    carpet()
    fabric()
    cardboard()
    asphalt()
    concrete()
