"""Steam achievement icons (256x256): a colourful sticker badge per trophy, plus the grey
'locked' version Steam asks for. Usage: python3 make_achievement_icons.py OUTDIR"""
import os
import sys

from PIL import Image, ImageDraw, ImageFilter, ImageFont, ImageOps

HERE = os.path.dirname(os.path.abspath(__file__))
FONT = os.path.join(HERE, "../godot/assets/fonts/LilitaOne-Regular.ttf")
DEJAVU = os.path.join(HERE, "../godot/assets/fonts/DejaVuSans-Bold.ttf")
INK = (35, 42, 51)
CREAM = (251, 247, 239)
# id: (two short lines, colour, symbol)
ICONS = {
    "hired": (("YOU'RE", "HIRED!"), (43, 179, 163), "✔"),
    "banana": (("BANANA", "VICTIM"), (245, 183, 0), "✱"),
    "flip": (("INSURANCE", "FRAUD"), (229, 72, 77), "↻"),
    "modern_art": (("MODERN", "ART"), (238, 108, 150), "✂"),
    "public_enemy": (("PUBLIC", "ENEMY"), (229, 72, 77), "$"),
    "fired": (("FIRED.", ""), (90, 98, 112), "✘"),
    "five_star": (("GRANDMA'S", "FAVOURITE"), (245, 183, 0), "★"),
    "not_a_scratch": (("NOT A", "SCRATCH"), (43, 179, 163), "♥"),
    "speed": (("SPEED", "DEMON"), (229, 72, 77), "»"),
    "night_owl": (("NIGHT", "OWL"), (59, 82, 160), "☾"),
    "regular": (("REGULAR", "CUSTOMER"), (59, 167, 255), "10"),
    "higgins_out": (("SHE MOVED", "OUT!"), (126, 217, 87), "9"),
    "star_collector": (("STAR", "COLLECTOR"), (245, 183, 0), "100"),
    "small_business": (("SMALL", "BUSINESS"), (43, 179, 163), "$$"),
    "career_mover": (("CAREER", "MOVER"), (245, 183, 0), "♛"),
    "sea_legs": (("SEA", "LEGS"), (46, 134, 171), "⚓"),
    "all_aboard": (("ALL", "ABOARD"), (59, 104, 192), "≡"),
    "frequent_flyer": (("FREQUENT", "FLYER"), (59, 167, 255), "✈"),
    "glug": (("GLUG", "GLUG"), (43, 179, 163), "~"),
    "post_round": (("THE", "KNACK"), (43, 179, 163), "3"),
    "ghosts": (("WHO YOU GONNA", "CALL? MOVERS."), (59, 82, 160), "☁"),
    "swan": (("SWAN", "LAKE"), (59, 167, 255), "❄"),
    "hot_stuff": (("FINDERS,", "KEEPERS"), (229, 72, 77), "☺"),
    "world_tour": (("SEEN THE", "WORLD"), (46, 134, 171), "⚑"),
    "window_shopping": (("WINDOW", "SHOPPING"), (245, 183, 0), "◫"),
    "grand_theft": (("GRAND THEFT", "MOVING"), (90, 98, 112), "⚡"),
    "busted": (("BUSTED", ""), (59, 104, 192), "☹"),
    "getaway": (("MOVED", "ON"), (126, 217, 87), "➜"),
    "holy_cow": (("HOLY", "COW"), (126, 217, 87), "♉"),
    "goose_chase": (("WILD GOOSE", "CHASE"), (59, 167, 255), "✌"),
    "extra_seating": (("EXTRA", "SEATING"), (43, 179, 163), "⚒"),
    "overqualified": (("OVER-", "QUALIFIED"), (245, 183, 0), "10"),
    "sorry_granny": (("SORRY,", "GRANNY"), (238, 108, 150), "⚑"),
    "drive_through": (("DRIVE-THROUGH", "CINEMA"), (90, 98, 112), "►"),
    "deep_end": (("OFF THE", "DEEP END"), (46, 134, 171), "≈"),
    "granny_claps": (("EVEN GRANNY", "CLAPPED"), (126, 217, 87), "5"),
}


def badge(lines, col, sym):
    S = 512
    im = Image.new("RGBA", (S, S), (0, 0, 0, 0))
    d = ImageDraw.Draw(im)
    d.rounded_rectangle((16, 16, S - 16, S - 16), 96, fill=INK)
    d.rounded_rectangle((34, 34, S - 34, S - 34), 80, fill=col)
    # glossy top half
    hl = Image.new("RGBA", (S, S), (0, 0, 0, 0))
    ImageDraw.Draw(hl).rounded_rectangle((34, 34, S - 34, S // 2), 80, fill=(255, 255, 255, 40))
    im = Image.alpha_composite(im, hl)
    d = ImageDraw.Draw(im)
    f = ImageFont.truetype(DEJAVU if len(sym) == 1 and not sym.isalnum() and sym != "$" else FONT, 230 if len(sym) == 1 else 170)
    d.text((S / 2, 205), sym, font=f, anchor="mm", fill=CREAM, stroke_width=14, stroke_fill=INK)
    ft = ImageFont.truetype(FONT, 62)
    y = 375 if lines[1] else 400
    for ln in lines:
        if not ln:
            continue
        size = 62
        while ft.getlength(ln) > S - 110 and size > 30:
            size -= 4
            ft = ImageFont.truetype(FONT, size)
        d.text((S / 2, y), ln, font=ft, anchor="mm", fill=CREAM, stroke_width=8, stroke_fill=INK)
        y += 62
        ft = ImageFont.truetype(FONT, 62)
    return im.resize((256, 256), Image.LANCZOS)


def main():
    out = sys.argv[1]
    os.makedirs(out, exist_ok=True)
    sheet = Image.new("RGBA", (256 * 6, 256 * 7), (240, 236, 228, 255))
    for i, (k, (lines, col, sym)) in enumerate(ICONS.items()):
        im = badge(lines, col, sym)
        im.save(os.path.join(out, f"{k}.png"))
        g = ImageOps.grayscale(im.convert("RGB"))
        g = Image.merge("RGBA", (g, g, g, im.split()[3]))
        g = Image.blend(Image.new("RGBA", g.size, (40, 40, 40, 0)), g, 0.75)
        g.putalpha(im.split()[3])
        g.save(os.path.join(out, f"{k}_locked.png"))
        sheet.alpha_composite(im, ((i % 6) * 256, (i // 6) * 256))
        if i < 6:
            sheet.alpha_composite(g, (i * 256, 6 * 256))
    sheet.save(os.path.join(out, "_sheet.png"))


if __name__ == "__main__":
    main()
