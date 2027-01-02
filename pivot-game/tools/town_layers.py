"""The town's textures as layers of two big texture arrays (scripts/skins.gd, shaders/town.gdshaderinc).

Run:  python3 town_layers.py [name ...] && godot --headless --path ../godot --script ../tools/town_bake.gd

Reads assets/textures/<name>_albedo/_normal/_rough.jpg and writes, per layer, its whole chain of
smaller and smaller copies into tools/tex_raw/ (not in git): the colours averaged as light, the
bumps as directions, and where bumps get too small to see they make the surface rougher instead,
so nothing glitters in the distance. town_bake.gd compresses and stacks them.
"""
import os
import re
import sys
from concurrent.futures import ProcessPoolExecutor

import numpy as np
from PIL import Image

HERE = os.path.dirname(os.path.abspath(__file__))
TEX = os.path.join(HERE, "..", "godot", "assets", "textures")
RAW = os.path.join(HERE, "tex_raw")
N = 2048
f32 = np.float32
# The tarmac's stones are warm and so is the sun: together a road looked like a dirt track, and in
# the shade it was all but black. (Concrete in the sun looked like clay.) Any bluer, and the shade makes ink of it.
LIFT = {"asphalt": (1.51, 1.50, 1.53), "concrete": (1.0, 1.02, 1.05)}


def names():
    src = open(os.path.join(HERE, "..", "godot", "scripts", "skins.gd"), encoding="utf-8").read()
    return re.findall(r'"([a-z_0-9]+)"', re.search(r"const LAYERS := \[(.*?)\]", src, re.S).group(1))


def half(a):
    n = a.shape[0] // 2
    return a.reshape(n, 2, n, 2, a.shape[2]).mean(axis=(1, 3))


def load(name, kind):
    im = Image.open(os.path.join(TEX, f"{name}_{kind}.jpg"))
    if im.size != (N, N):
        im = im.resize((N, N), Image.LANCZOS)
    return np.asarray(im.convert("RGB"), f32) / 255.0


def u8(a):
    return np.clip(a * 255.0 + 0.5, 0, 255).astype(np.uint8).tobytes()


def chain(name):
    os.makedirs(RAW, exist_ok=True)
    out = [os.path.join(RAW, f"{name}_{k}.raw") for k in ("skin", "relief")]
    src = [os.path.join(TEX, f"{name}_{k}.jpg") for k in ("albedo", "normal", "rough")]
    if all(os.path.exists(o) and os.path.getmtime(o) > max(map(os.path.getmtime, src)) for o in out):
        return name + " (as it was)"
    a = np.minimum(load(name, "albedo") * np.array(LIFT.get(name, (1, 1, 1)), f32), 1.0)
    lin = np.where(a <= 0.04045, a / 12.92, ((a + 0.055) / 1.055) ** 2.4).astype(f32)
    with open(out[0], "wb") as f:
        while True:
            f.write(u8(np.where(lin <= 0.0031308, lin * 12.92, 1.055 * np.maximum(lin, 1e-9) ** (1 / 2.4) - 0.055)))
            if lin.shape[0] == 1:
                break
            lin = half(lin)
    n = load(name, "normal") * 2.0 - 1.0
    n /= np.linalg.norm(n, axis=2, keepdims=True) + 1e-9
    r = load(name, "rough")[..., :1]
    a2 = r ** 4                                  # (what the light sees of it: alpha squared)
    with open(out[1], "wb") as f:
        while True:
            ln = np.linalg.norm(n, axis=2, keepdims=True) + 1e-9
            u = n / ln
            spread = np.clip((1.0 - ln) / ln, 0.0, 0.5) * 0.8
            rr = np.clip(a2 + spread, 0.0, 1.0) ** 0.25
            f.write(u8(np.concatenate([u[..., :2] * 0.5 + 0.5, rr], axis=2)))
            if n.shape[0] == 1:
                break
            n = half(n)
            a2 = half(a2)
    return name


if __name__ == "__main__":
    todo = sys.argv[1:] or names()
    with ProcessPoolExecutor(4) as pool:
        for done in pool.map(chain, todo):
            print("layer", done, flush=True)
