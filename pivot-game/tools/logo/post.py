"""The raw pictures of logo.gd -> the logo (a sticker: ink line, cream edge, shadow, a strip with the motto) and the icon.

    python3 tools/logo/post.py RAW_LOGO.png RAW_ICON.png OUT_DIR
"""
import math
import os
import sys

import numpy as np
from PIL import Image, ImageChops, ImageDraw, ImageFilter, ImageFont

HERE = os.path.dirname(os.path.abspath(__file__))
FONT = os.path.join(HERE, "..", "..", "godot", "assets", "fonts", "LilitaOne-Regular.ttf")
INK, CREAM, TEAL = (24, 30, 44), (255, 246, 228), (43, 179, 163)
MOTTO = "THE WORST PEOPLE FOR THE JOB"


def grow(alpha, r):
    """Round dilation: blur, a hard-ish threshold, a tiny blur against the steps."""
    b = np.asarray(alpha.filter(ImageFilter.GaussianBlur(r * 0.55))).astype(np.float32) / 255.0
    return Image.fromarray((np.clip((b - 0.10) * 30.0, 0, 1) * 255).astype(np.uint8)).filter(ImageFilter.GaussianBlur(1.1))


def lay(on, colour, alpha, at=(0, 0)):
    im = Image.new("RGBA", on.size, colour + (0,))
    im.putalpha(alpha)
    on.alpha_composite(im, at)


def filled(mask):
    """The holes inside closed."""
    m = mask.point(lambda v: 255 if v > 127 else 0)
    ImageDraw.floodfill(m, (0, 0), 128)
    return ImageChops.lighter(mask, m.point(lambda v: 255 if v == 0 else 0).filter(ImageFilter.MaxFilter(25)))


def strip(w, h):
    """The motto, white on dark, on a torn-off piece of tape."""
    im = Image.new("RGBA", (w, h), (0, 0, 0, 0))
    d = ImageDraw.Draw(im)
    rng = np.random.default_rng(4)
    left = [(rng.integers(0, 16), y) for y in np.linspace(0, h, 9)]
    right = [(w - rng.integers(0, 16), y) for y in np.linspace(h, 0, 9)]
    d.polygon([tuple(map(float, p)) for p in left + right], fill=(33, 74, 128, 255))
    f = ImageFont.truetype(FONT, int(h * 0.62))
    b = d.textbbox((0, 0), MOTTO, font=f)
    d.text(((w - b[2] - b[0]) / 2, (h - b[3] - b[1]) / 2), MOTTO, font=f, fill=CREAM + (255,))
    return im.rotate(1.4, Image.BICUBIC, expand=True)


def logo(raw):
    im = Image.open(raw).convert("RGBA")
    pad = 110
    big = Image.new("RGBA", (im.width + 2 * pad, im.height + 2 * pad), (0, 0, 0, 0))
    big.paste(im, (pad, pad))
    box = big.getbbox()
    s = strip(1560, 118)
    big.alpha_composite(s, ((box[0] + box[2] - s.width) // 2, box[3] + 6))
    a = big.split()[3].point(lambda v: 255 if v > 20 else int(v * 12.7))
    ink = grow(a, 15)
    cream = filled(grow(a, 46))
    outer = grow(cream, 16)
    out = Image.new("RGBA", big.size, (0, 0, 0, 0))
    lay(out, (10, 14, 24), outer.filter(ImageFilter.GaussianBlur(14)).point(lambda v: int(v * 0.45)), (8, 22))
    lay(out, INK, outer)
    lay(out, CREAM, cream)
    lay(out, INK, ink)
    out.alpha_composite(big)
    b = out.getbbox()
    return out.crop((max(0, b[0] - 8), max(0, b[1] - 8), min(out.width, b[2] + 8), min(out.height, b[3] + 8)))


def icon(raw, size, zoom=1.0, at=(0.5, 0.5)):
    """The face on a teal tile with rays; `zoom` in for the small sizes (round `at`)."""
    n = 1024
    im = Image.open(raw).convert("RGBA")
    w = im.width / zoom
    x, y = im.width * at[0] - w / 2, im.height * at[1] - w / 2
    im = im.transform((n, n), Image.EXTENT, (x, y, x + w, y + w), Image.BICUBIC)
    yy, xx = np.mgrid[0:n, 0:n].astype(np.float32)
    dx, dy = xx - n * 0.5, yy - n * 0.52
    ray = (np.sin(np.arctan2(dy, dx) * 14) > 0).astype(np.float32)
    r = np.hypot(dx, dy) / n
    base = np.array(TEAL, np.float32)
    col = base * (1.12 - 0.42 * r)[..., None] + ray[..., None] * np.array([26, 34, 32], np.float32)
    tile = Image.fromarray(np.clip(col, 0, 255).astype(np.uint8)).convert("RGBA").resize((n, n))
    a = im.split()[3].point(lambda v: 255 if v > 20 else int(v * 12.7))
    lay(tile, CREAM, grow(a, 44 if zoom < 1.3 else 52))
    lay(tile, INK, grow(a, 18 if zoom < 1.3 else 26))
    tile.alpha_composite(im)
    d = ImageDraw.Draw(tile)
    edge = 30 if zoom < 1.3 else 44
    d.rounded_rectangle((0, 0, n - 1, n - 1), 212, outline=INK + (255,), width=edge)
    m = Image.new("L", (n, n), 0)
    ImageDraw.Draw(m).rounded_rectangle((0, 0, n - 1, n - 1), 212, fill=255)
    tile.putalpha(m)
    return tile.resize((size, size), Image.LANCZOS)


if __name__ == "__main__":
    raw_logo, raw_icon, out = sys.argv[1:4]
    lg = logo(raw_logo)
    lg.save(os.path.join(out, "logo.png"))
    print("LOGO", lg.size)
    BUST, FACE = (0.5, 0.615), (0.5, 0.60)
    big = [icon(raw_icon, k, 1.29, BUST) for k in (256, 128)]
    small = [icon(raw_icon, k, 1.95, FACE) for k in (64, 48, 32, 24, 16)]
    icon(raw_icon, 1024, 1.29, BUST).save(os.path.join(out, "icon_1024.png"))
    big[0].save(os.path.join(out, "icon.png"))
    big[0].save(os.path.join(out, "icon.ico"), format="ICO", append_images=[big[1]] + small, sizes=[(k, k) for k in (256, 128, 64, 48, 32, 24, 16)])
    sheet = Image.new("RGBA", (760, 270), (60, 74, 90, 255))
    x = 7
    for i in big + small:
        sheet.alpha_composite(i, (x, 7))
        x += i.width + 10
    sheet.save(os.path.join(out, "icon_sheet.png"))
