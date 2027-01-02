"""The map on M (godot/assets/ui/chart.webp), out of pictures the game takes of itself from straight above.

    PIVOT_LOOK=chart, headless with PIVOT_PART=ground   -> chart_ground.bin (what's highest, every 2 m)
    PIVOT_LOOK=chart, rendered, 720x720, PIVOT_TILE=240 -> chart_<x>_<z>.png
    python3 make_chart.py <chart_ground.bin> <folder of the pictures> <chart.webp> [preview.jpg]
"""
import glob
import os
import sys

import numpy as np
from PIL import Image, ImageEnhance, ImageFilter

X0, Z0, W, D = -1780, -1240, 3000, 2520        # chart.gd: WORLD
TILE = 240
K = 1.5                                        # pixels a metre
SHOAL = np.array([126, 205, 214], np.float32)
SHELF = np.array([78, 165, 194], np.float32)
DEEP = np.array([47, 127, 166], np.float32)     # chart.gd: SEA


def far(mask, reach):
    """How far each pixel is from the mask (in pixels, up to `reach`): worked out at a quarter of the size."""
    h, w = mask.shape
    small = Image.fromarray((mask * 255).astype(np.uint8)).resize((w // 4, h // 4), Image.BOX)
    # (bridges and piers are too thin to have a shoal round them)
    core = np.asarray(small.filter(ImageFilter.MinFilter(5)).filter(ImageFilter.MaxFilter(5))) > 127
    d = np.where(core, 0.0, 1e6).astype(np.float32)
    for _ in range(int(reach / 4 * 1.1) + 2):
        for dy, dx, c in ((0, 1, 1.0), (1, 0, 1.0), (1, 1, 1.4142), (1, -1, 1.4142)):
            for s in (1, -1):
                e = np.roll(d, (dy * s, dx * s), (0, 1)) + c
                e[0], e[-1], e[:, 0], e[:, -1] = 1e6, 1e6, 1e6, 1e6
                d = np.minimum(d, e)
    d = np.minimum(d * 4, reach)
    im = Image.fromarray((d / reach * 255).astype(np.uint8)).filter(ImageFilter.GaussianBlur(2)).resize((w, h), Image.BICUBIC)
    return np.asarray(im, np.float32) / 255 * reach


def main(ground, shots, out, look=None):
    w, h = int(W * K), int(D * K)
    pic = Image.new("RGB", (w, h), tuple(int(c) for c in DEEP))
    n = 0
    for f in glob.glob(os.path.join(shots, "chart_*.png")):
        x, z = (int(v) for v in os.path.basename(f)[6:-4].split("_"))
        t = int(TILE * K)
        im = Image.open(f).convert("RGB").resize((t, t), Image.LANCZOS)
        pic.paste(im, (int((x - X0) * K), int((z - Z0) * K)))
        n += 1
    g = np.fromfile(ground, np.float32).reshape(D // 2, W // 2)
    land = Image.fromarray(((g > -1.05) * 255).astype(np.uint8)).resize((w, h), Image.BICUBIC)
    soft = np.asarray(land.filter(ImageFilter.GaussianBlur(1.6)), np.float32) / 255.0
    solid = soft > 0.5
    a = np.asarray(ImageEnhance.Color(pic).enhance(1.12), np.float32)
    # the sea: painted, shallow round the land
    d = far(solid, 130)[..., None]
    sea = np.where(d < 45, SHOAL + (SHELF - SHOAL) * (d / 45.0), SHELF + (DEEP - SHELF) * np.clip((d - 45.0) / 85.0, 0, 1))
    m = np.clip((soft - 0.3) / 0.4, 0, 1)[..., None]
    a = a * m + sea * (1.0 - m)
    # a line along the coast
    edge = np.exp(-((soft - 0.5) / 0.16) ** 2)[..., None]
    a = a * (1 - 0.35 * edge) + np.array([30, 60, 80], np.float32) * 0.35 * edge
    im = Image.fromarray(np.clip(a, 0, 255).astype(np.uint8)).filter(ImageFilter.UnsharpMask(1.2, 60, 2))
    im.save(out, quality=90, method=6)
    if look:
        im.resize((w * 2 // 5, h * 2 // 5), Image.LANCZOS).save(look, quality=90)
    print("CHART %d pictures, %dx%d, %d KB" % (n, w, h, os.path.getsize(out) // 1024))


if __name__ == "__main__":
    main(*sys.argv[1:])
