"""Turn the raw logo render into a sticker: thick ink outline + cream border + soft drop
shadow, all grown from the render's alpha, so every letter and prop shares one outline.

    python3 tools/logo_post.py RAW.png OUT.png
"""
import sys
import numpy as np
from PIL import Image, ImageFilter

src, out = sys.argv[1], sys.argv[2]
im = Image.open(src).convert("RGBA")
w, h = im.size
k = w / 2400.0  # sizes below are for a 2400 px wide render


def grow(alpha: Image.Image, r: float) -> Image.Image:
    """Round dilation: blur, then a hard-ish threshold, then a tiny blur to anti-alias."""
    r = max(1, int(r * k))
    b = alpha.filter(ImageFilter.GaussianBlur(r * 0.55))
    a = np.asarray(b).astype(np.float32) / 255.0
    a = np.clip((a - 0.10) * 30.0, 0.0, 1.0)
    return Image.fromarray((a * 255).astype(np.uint8)).filter(ImageFilter.GaussianBlur(1.0 * k + 0.3))


pad = int(90 * k)
canvas = Image.new("RGBA", (w + pad * 2, h + pad * 2), (0, 0, 0, 0))
big = Image.new("RGBA", canvas.size, (0, 0, 0, 0))
big.paste(im, (pad, pad))
alpha = big.split()[3].point(lambda v: 255 if v > 20 else int(v * 12.7))

# fill the holes the shapes enclose (e.g. under the couch), so the sticker is one piece
from PIL import ImageDraw
solid = grow(alpha, 44)
m = solid.point(lambda v: 255 if v > 127 else 0)
ImageDraw.floodfill(m, (0, 0), 128)
holes = m.point(lambda v: 255 if v == 0 else 0).filter(ImageFilter.MaxFilter(7))
filled = Image.fromarray(np.maximum(np.asarray(solid), np.asarray(holes))).filter(ImageFilter.GaussianBlur(1.0 * k + 0.3))
ink = grow(alpha, 16)
cream = filled
outer = grow(filled, 16)

shadow = Image.new("RGBA", canvas.size, (20, 26, 40, 0))
sh_a = outer.filter(ImageFilter.GaussianBlur(14 * k)).point(lambda v: int(v * 0.45))
shadow.putalpha(sh_a)
canvas.alpha_composite(shadow, (int(10 * k), int(22 * k)))

layer = Image.new("RGBA", canvas.size, (30, 42, 58, 0))
layer.putalpha(outer)
canvas.alpha_composite(layer)
layer = Image.new("RGBA", canvas.size, (255, 246, 228, 0))
layer.putalpha(cream)
canvas.alpha_composite(layer)
layer = Image.new("RGBA", canvas.size, (30, 42, 58, 0))
layer.putalpha(ink)
canvas.alpha_composite(layer)
canvas.alpha_composite(big)

bbox = canvas.getbbox()
canvas = canvas.crop((max(0, bbox[0] - 8), max(0, bbox[1] - 8), min(canvas.width, bbox[2] + 8), min(canvas.height, bbox[3] + 8)))
canvas.save(out)
print("POST", out, canvas.size)
