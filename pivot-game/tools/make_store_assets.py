"""Steam store / library art from the logo and in-game screenshots.

    python3 tools/make_store_assets.py LOGO.png SHOTS_DIR OUT_DIR

Sizes follow Steamworks' current graphical-asset rules: capsules carry the logo,
the library hero carries no text, the library logo is a transparent PNG.
"""
import os
import sys
from PIL import Image, ImageEnhance, ImageFilter, ImageDraw

logo_path, shots, out = sys.argv[1], sys.argv[2], sys.argv[3]
os.makedirs(out, exist_ok=True)
logo = Image.open(logo_path).convert("RGBA")


def shot(name):
    for n in name.split("|"):
        p = os.path.join(shots, n)
        if os.path.exists(p):
            return Image.open(p).convert("RGB")
    raise SystemExit("missing shot " + name)


def cover(im, w, h, fx=0.5, fy=0.5):
    """Scale to fill w x h, crop around (fx, fy)."""
    s = max(w / im.width, h / im.height)
    r = im.resize((max(w, int(im.width * s + 0.5)), max(h, int(im.height * s + 0.5))), Image.LANCZOS)
    x = int((r.width - w) * fx)
    y = int((r.height - h) * fy)
    return r.crop((x, y, x + w, y + h))


def grade(im, dark=0.0, blur=0.0, sat=1.1):
    im = ImageEnhance.Color(im).enhance(sat)
    if blur > 0:
        im = im.filter(ImageFilter.GaussianBlur(blur))
    if dark > 0:
        im = ImageEnhance.Brightness(im).enhance(1.0 - dark)
    return im


def vignette(im, strength=0.45, side=None):
    """Darken the edges (or one side) so the logo pops."""
    w, h = im.size
    mask = Image.new("L", (w, h), 0)
    d = ImageDraw.Draw(mask)
    if side == "left":
        for x in range(w):
            v = int(255 * strength * max(0.0, 1.0 - x / (w * 0.62)) ** 1.4)
            d.line([(x, 0), (x, h)], fill=v)
    elif side == "right":
        for x in range(w):
            v = int(255 * strength * max(0.0, 1.0 - (w - x) / (w * 0.62)) ** 1.4)
            d.line([(x, 0), (x, h)], fill=v)
    elif side == "top":
        for y in range(h):
            v = int(255 * strength * max(0.0, 1.0 - y / (h * 0.55)) ** 1.4)
            d.line([(0, y), (w, y)], fill=v)
    else:
        m = min(w, h)
        d.ellipse((-w * 0.25, -h * 0.35, w * 1.25, h * 1.35), fill=0)
        mask = Image.new("L", (w, h), int(255 * strength))
        hole = Image.new("L", (w, h), 0)
        ImageDraw.Draw(hole).ellipse((-w * 0.2, -h * 0.3, w * 1.2, h * 1.3), fill=255)
        hole = hole.filter(ImageFilter.GaussianBlur(m * 0.18))
        mask = Image.fromarray(__import__("numpy").minimum(
            __import__("numpy").asarray(mask), 255 - __import__("numpy").asarray(hole)).astype("uint8"))
    ink = Image.new("RGB", (w, h), (18, 24, 44))
    return Image.composite(ink, im, mask)


def put_logo(im, box_w, cx, cy, max_h=None):
    lg = logo
    s = box_w / lg.width
    if max_h is not None and lg.height * s > max_h:
        s = max_h / lg.height
    lg = lg.resize((int(lg.width * s), int(lg.height * s)), Image.LANCZOS)
    im = im.convert("RGBA")
    im.alpha_composite(lg, (int(cx - lg.width / 2), int(cy - lg.height / 2)))
    return im.convert("RGB")


def save(im, name):
    p = os.path.join(out, name)
    im.save(p, optimize=True)
    print("ASSET", name, im.size)


hero_src = shot("S10_gnomes.png|02_drive.png")
chaos_src = shot("S02_tipped.png|06b_chaos.png")
stairs_src = shot("S08_piano.png|09_stairs.png")

# main capsule 1232x706 and header 920x430: logo over a lively street
for name, w, h in [("main_capsule_1232x706.png", 1232, 706), ("header_capsule_920x430.png", 920, 430)]:
    im = vignette(grade(cover(chaos_src, w, h, 0.0, 0.75), 0.05, 0.6), 0.55, "right")
    im = put_logo(im, w * 0.5, w * 0.71, h * 0.5, h * 0.9)
    save(im, name)

# small capsule 462x174: almost all logo, it must read at thumbnail size
im = vignette(grade(cover(hero_src, 462, 174, 0.5, 0.45), 0.25, 2.0), 0.4)
im = put_logo(im, 462 * 0.62, 231, 87, 166)
save(im, "small_capsule_462x174.png")

# vertical capsule 748x896 + library capsule 600x900: logo on top, the stairs chaos below
for name, w, h in [("vertical_capsule_748x896.png", 748, 896), ("library_capsule_600x900.png", 600, 900)]:
    im = vignette(grade(cover(stairs_src, w, h, 0.5, 0.5), 0.0, 0.5), 0.6, "top")
    im = put_logo(im, w * 0.9, w * 0.5, h * 0.27, h * 0.48)
    save(im, name)

# library hero 3840x1240: art only, no text or logo
save(grade(cover(hero_src, 3840, 1240, 0.5, 0.55), 0.0, 1.2, 1.12), "library_hero_3840x1240.png")

# library logo 1280x720: the logo alone on transparency
canvas = Image.new("RGBA", (1280, 720), (0, 0, 0, 0))
s = min(1240 / logo.width, 700 / logo.height)
lg = logo.resize((int(logo.width * s), int(logo.height * s)), Image.LANCZOS)
canvas.alpha_composite(lg, ((1280 - lg.width) // 2, (720 - lg.height) // 2))
canvas.save(os.path.join(out, "library_logo_1280x720.png"))
print("ASSET library_logo_1280x720.png")

# page background 1438x810: soft, dark, no logo
save(grade(cover(hero_src, 1438, 810), 0.45, 6.0, 0.9), "page_background_1438x810.png")

# community icon 184x184 and a big logo for the README / press kit
icon = Image.new("RGBA", (184, 184), (255, 122, 26, 255))
ImageDraw.Draw(icon).rounded_rectangle((0, 0, 183, 183), 36, fill=(255, 122, 26, 255))
crop = logo.crop((int(logo.width * 0.08), int(logo.height * 0.40), int(logo.width * 0.32), int(logo.height * 0.82)))
c = crop.resize((150, int(150 * crop.height / crop.width)), Image.LANCZOS)
icon.alpha_composite(c, ((184 - c.width) // 2, (184 - c.height) // 2))
save(icon.convert("RGB"), "community_icon_184x184.png")
logo.save(os.path.join(out, "logo.png"))
print("ASSET logo.png", logo.size)
