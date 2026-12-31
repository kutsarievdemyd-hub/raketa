"""The silent film at the drive-in, out of what film.gd photographed: cards between the scenes, the colour out, all
of it on one sheet (godot/assets/film/couch.webp, 8 across), and how long each picture stays (for cinema.gd).

    python3 make_film.py <folder with the pictures> <couch.webp> [look.jpg]
"""
import glob
import os
import sys

import numpy as np
from PIL import Image, ImageDraw, ImageFilter, ImageFont

W, H, COLS, ROWS = 384, 216, 8, 9
SERIF = "/usr/share/fonts/truetype/dejavu/DejaVuSerif-Bold.ttf"
SMALL = "/usr/share/fonts/truetype/dejavu/DejaVuSerif.ttf"
# (a card: big line, small line, seconds; a scene: its name, seconds a picture. Everything lasts a number of
# beats, 0.4 s each: score.py plays to it)
PLAN = [("BODGE BROS.", "PRESENT, AT GREAT EXPENSE", 2.4), ("THE COUCH", "A DRAMA IN ONE DOORWAY", 3.2), ("walk", 0.24),
        ("IT WAS SMALLER", "IN THE SHOP.", 2.4), ("bump", 0.2), ("PIVOT!", "", 1.6), ("try", 0.8),
        ("MEANWHILE,", "UPSTAIRS: HELP.", 2.4), ("drop", 2.4 / 11), ("SHE MEANT WELL.", "", 2.4), ("rest", 0.6), ("fall", 1.6 / 9), ("after", 0.48),
        ("IT FITS NOW.", "", 2.4), ("in", 0.4), ("THE END", "(OF THE HOUSE)", 3.2), ("NEXT WEEK:", "THE PIANO", 2.4), ("KINDLY DON'T PARK", "IN THE SCREEN.", 3.2)]


def card(big, small):
    k = 3
    im = Image.new("L", (W * k, H * k), 16)
    d = ImageDraw.Draw(im)
    for m, w in ((9, 2), (13, 1)):
        d.rectangle([m * k, m * k, (W - m) * k, (H - m) * k], outline=208, width=w * k)
    for x, y in ((13, 13), (W - 13, 13), (13, H - 13), (W - 13, H - 13)):
        for r, c in ((11, 16), (9, 208), (6, 16), (3, 208)):
            d.ellipse([(x - r) * k, (y - r) * k, (x + r) * k, (y + r) * k], fill=c)

    def line(text, y, size, font):
        while True:
            f = ImageFont.truetype(font, int(size * k))
            w = d.textlength(text, font=f)
            if w < (W - 62) * k:
                break
            size -= 1
        d.text(((W * k - w) / 2, y * k), text, font=f, fill=236, anchor="lm")

    if small:
        line(big, H * 0.42, 34, SERIF)
        line(small, H * 0.64, 19, SMALL)
        d.line([(W * 0.36 * k, H * 0.535 * k), (W * 0.64 * k, H * 0.535 * k)], fill=170, width=k)
    else:
        line(big, H * 0.5, 44, SERIF)
    return np.asarray(im.resize((W, H), Image.LANCZOS), np.float32) / 255


def shot(file):
    im = Image.open(file).convert("RGB").resize((W, H), Image.LANCZOS).filter(ImageFilter.UnsharpMask(1.2, 70, 2))
    a = np.asarray(im, np.float32) / 255
    g = a @ np.array([0.24, 0.62, 0.14], np.float32)
    g = np.clip((g - 0.06) / 0.86, 0, 1)
    return g * g * (3 - 2 * g) * 0.55 + g * 0.45


def main(raw, out, look=None):
    y, x = np.mgrid[0:H, 0:W].astype(np.float32)
    r = np.hypot((x / W - 0.5) * 1.15, y / H - 0.5)
    dim = 1.0 - np.clip((r - 0.36) / 0.42, 0, 1) ** 1.5 * 0.62
    sheet = np.zeros((H * ROWS, W * COLS, 3), np.float32)
    times = []
    for e in PLAN:
        if len(e) == 3:
            pics = [card(e[0], e[1])]
        else:
            pics = [shot(f) for f in sorted(glob.glob(os.path.join(raw, e[0] + "_*.png")))]
        for g in pics:
            i = len(times)
            g = g * dim
            c, q = i % COLS, i // COLS
            sheet[q * H:(q + 1) * H, c * W:(c + 1) * W] = np.stack([g * 1.0, g * 0.955, g * 0.86], -1)
            times.append(e[-1])
    im = Image.fromarray((np.clip(sheet, 0, 1) * 255 + 0.5).astype(np.uint8))
    im.save(out, quality=88, method=6)
    print(len(times), "of", COLS * ROWS, "pictures,", round(sum(times), 1), "s,", os.path.getsize(out) // 1024, "kB")
    print("const FILM := [" + ", ".join(("%.4g" % t) for t in times) + "]")
    if look:
        im.resize((W * COLS // 2, H * ROWS // 2), Image.LANCZOS).save(look, quality=88)


if __name__ == "__main__":
    main(*sys.argv[1:])
