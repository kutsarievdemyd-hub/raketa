"""Everything on four legs, two legs or eight that isn't a customer: cows, sheep, pigs, goats, horses, deer, hens,
geese, gulls, penguins, crabs. Out of the same kit as the people (folk_kit.py), but without bones: a herd is one
drawing (scripts/herds.gd), and the shader (shaders/beast.gdshader) moves the legs, the neck, the tail and the wings.

    ONLY=cow,sheep blender -b --python pivot-game/tools/make_beasts.py

Writes tools/folk_raw/beasts/<name>.beast; tools/beast_bake.gd makes godot/assets/beasts/<name>.res out of them.
Axes are the game's: it looks along -z, y is up, feet at 0. What moves what:
    Hips body · Head neck and head · ArmL/ArmR/LegL/LegR the legs, front and back · ForeL.. ShinR below the knee ·
    Tail · HandL/HandR wings, modelled spread out
"""
import json
import math
import os
import sys

import numpy as np

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import folk_kit as K  # noqa: E402
from folk_kit import *  # noqa: E402,F401,F403

OUT = os.path.join(os.path.dirname(os.path.abspath(__file__)), "folk_raw", "beasts")
ALL = {}
PART = {"Hips": 0, "Chest": 0, "Head": 1, "ArmL": 2, "ArmR": 3, "LegL": 4, "LegR": 5, "Tail": 6, "HandL": 7, "HandR": 8,
        "ForeL": 2, "ForeR": 3, "ShinL": 4, "ShinR": 5}
KNEES = ("ForeL", "ForeR", "ShinL", "ShinR")
V3 = lambda *a: np.array(a, float)


def beast(f):
    ALL[f.__name__] = f
    return f


class Beast:
    def __init__(self):
        self.F = Fig()
        self.at = {}
        self.knee = {}
        self.meta = {}
        self.nose = None        # (somebody who grazes: what has to come down to the grass)
        self.face = 80.0
        self.low = 65.0         # how steeply its neck points down then

    def add(self, part, colour, w="Hips", stuff=FUR, rough=0.9):
        return self.F.add(part, colour, stuff, w, rough)

    # ---- what most of them have

    def trunk(self, z0, z1, y, r, colour, n=20, k=11, prof=None, tall=1.0, bulge=None, sag=0.0):
        """From the rump (z0) to the breast (z1)."""
        t = np.linspace(0, 1, k)
        pr = np.interp(t, *(prof or ([0, 0.12, 0.45, 0.78, 1.0], [0.74, 0.96, 1.0, 1.0, 0.76])))
        path = [(0, y - sag * math.sin(math.pi * q), z0 + (z1 - z0) * q) for q in t]
        p = loft(path, r * pr, r * pr * tall, n, front=(0, 1, 0), bulge=bulge, cap0=0.7, cap1=0.6)
        return self.add(p, colour)

    def neck(self, a, b, r0, r1, colour, n=14, k=8, up=0.03, wide=0.82, bulge=None):
        a, b = V3(*a), V3(*b)
        path = bezier([a, (a + b) / 2 + (0, up, up * 0.6), b], k)
        s = np.linspace(0, 1, k)
        rr = r0 + (r1 - r0) * s ** 0.8
        d = b - a
        L = d.dot(d)
        self.at["Head"] = a + d * 0.12
        self.neck_a, self.neck_d = a, d
        p = loft(path, rr * wide, rr, n, front=(0, 0, -1), bulge=bulge, cap0=0.5, cap1=0.6)
        return self.add(p, colour, self.nw)

    def nw(self, v):
        """(what's on the neck goes along with it, the more the nearer it is to the head)"""
        a, d = self.neck_a, self.neck_d
        t = ss(0.0, 0.75, (v - a) @ d / d.dot(d))
        return [("Hips", 1 - t), ("Head", t)]

    def leg(self, name, x, z, top, r, colour, hoof, back=False, n=10, thin=0.42, foot=1.0, knee=0.52, sock=None, bend=0.03):
        low = {"ArmL": "ForeL", "ArmR": "ForeR", "LegL": "ShinL", "LegR": "ShinR"}[name]
        ky = top * knee
        b = bend * (1 if back else -0.4)
        self.at[name] = V3(x, top, z)
        self.knee[name] = V3(x, ky, z - b)
        path = bezier([(x, top + r * 0.4, z), (x, (top + ky) / 2, z - b * 1.4), (x, ky, z - b)], 5)
        path = np.concatenate([path, bezier([(x, ky, z - b), (x, ky * 0.5, z + b * (1.6 if back else 0.2)), (x, 0.055 * foot, z)], 6)[1:]])
        t = np.linspace(0, 1, len(path))
        rr = r * np.interp(t, [0, 0.18, 0.4, 0.5, 0.75, 1.0], [0.9, 1.0, thin * 1.35, thin * 1.12, thin * 0.85, thin])

        def w(v):
            k1 = ss(top + r * 0.5, top - r * 0.5, v[:, 1])
            k2 = ss(ky + 0.03, ky - 0.03, v[:, 1])
            return [("Hips", 1 - k1), (name, k1 * (1 - k2)), (low, k1 * k2)]
        p = loft(path, rr * 0.86, rr, n, cap0=0.8, cap1=False)
        c = np.tile(hexc(colour), (len(p.v), 1))
        if sock:
            q = ss(ky * 0.95, ky * 0.65, p.v[:, 1])[:, None]
            c = c * (1 - q) + hexc(sock) * q
        self.add(p, c, w)
        rh = r * thin * 1.25 * foot
        p = loft([(x, 0.0, z - rh * 0.25), (x, 0.035 * foot, z - rh * 0.12), (x, 0.075 * foot, z)], [rh * 1.12, rh * 1.05, rh * 0.86], [rh * 1.35, rh * 1.2, rh * 0.95], n, cap0=0.05, cap1=0.2)
        self.add(p, hoof, low, PLAIN, 0.55)

    def eye(self, skull, x, y, r, col="#1D120B", white=False, lid=None):
        for s in (-1, 1):
            q, nn = hit(skull, (s * 1.0, y, x[1]), (-s, 0, 0), 2.0) if isinstance(x, tuple) else hit(skull, (s * x, y, -4.0), (0, 0, 1), 6.0)
            c = q - nn * r * 0.35 if nn is not None else V3(s * 0.05, y, 0)
            if white:
                self.add(ball(c, r * 1.12, 12, 8), "#F7F4EA", "Head", EYE, 0.08)
                self.add(ball(c + (nn * 0.62 + (0, 0, -0.35)) * r, r * 0.62, 10, 7), col, "Head", EYE, 0.05)
            else:
                self.add(ball(c, r, 12, 8), col, "Head", EYE, 0.06)
            self.add(ball(c + (nn * 0.75 + (0, 0.55, -0.35)) * r * 0.95, r * 0.24, 7, 4), "#FFFFFF", "Head", EYE, 0.05)
            if lid:
                self.add(ball(c, r * 1.16, 12, 7, rot((1, 0, 0), 0.2), lo=0.25), lid, "Head")

    def ear(self, at, tip, wide, thick, colour, inner=None, droop=0.0):
        for s in (-1, 1):
            a, b = V3(at[0] * s, *at[1:]), V3(tip[0] * s, *tip[1:])
            m = (a + b) / 2 + (0, wide * 0.25 - droop, 0)
            self.add(strand([a, m, b], wide, thick, 7, 8, front=(0, 0, -1), tip=0.25, root=0.7), colour, "Head")
            if inner:
                f = (0, 0, -thick * 0.36)
                self.add(strand([a + f, m + f, b * 0.9 + a * 0.1 + f], wide * 0.6, thick * 0.6, 7, 6, front=(0, 0, -1), tip=0.2, root=0.6), inner, "Head")


def tuft(B, c, R, n, r, colour, seed, w="Hips", lo=-0.75, squash=1.0):
    """Woolly: a lot of round tufts over an egg."""
    rng = np.random.default_rng(seed)
    g = math.pi * (3 - 5 ** 0.5)
    R = np.asarray(R, float)
    for i in range(n):
        y = 1 - (i + 0.5) / n * (1 - lo)
        q = math.sqrt(max(0, 1 - y * y))
        d = V3(q * math.cos(i * g), y, q * math.sin(i * g))
        rr = r * rng.uniform(0.85, 1.2)
        B.add(ball(V3(*c) + d * R, (rr, rr * squash, rr), 8, 5), shade(colour, rng.uniform(-0.05, 0.04)), w)


# ------------------------------------------------------------------ the farm

@beast
def cow(B):
    white, pink, horn = "#F3EEE4", "#E9A79B", "#D8CDB4"
    B.meta = dict(spots=1, patch="#2A211D", r=0.55, h=1.45, l=1.25, kg=520, run=5.2, gait=1.25, voice="moo")
    B.trunk(0.86, -0.72, 1.02, 0.42, white, 24, 13, ([0, 0.08, 0.3, 0.62, 0.86, 1.0], [0.66, 0.90, 0.94, 1.06, 0.92, 0.66]), 1.06, sag=0.05)
    # hip bones, and the bag underneath
    for s in (-1, 1):
        B.add(ball((s * 0.24, 1.33, 0.62), (0.12, 0.09, 0.13), 10, 6), white)
    B.add(ball((0, 0.63, 0.42), (0.19, 0.16, 0.21), 14, 9), pink, "Hips", PLAIN, 0.6)
    for x, z in ((-0.08, 0.34), (0.08, 0.34), (-0.08, 0.50), (0.08, 0.50)):
        B.add(loft([(x, 0.53, z), (x, 0.44, z)], 0.027, 0.027, 8), shade(pink, -0.1), "Hips", PLAIN, 0.6)
    for n, x, z, b in (("ArmL", -0.25, -0.50, 0), ("ArmR", 0.25, -0.50, 0), ("LegL", -0.25, 0.62, 1), ("LegR", 0.25, 0.62, 1)):
        B.leg(n, x, z, 0.80, 0.17 if b else 0.15, white, "#3A322C", b, 12, bend=0.06)
    B.neck((0, 1.10, -0.55), (0, 1.32, -1.02), 0.30, 0.17, white, 16, up=0.02, wide=0.68)
    # the loose skin under it
    B.add(strand([(0, 0.98, -0.60), (0, 0.86, -0.82), (0, 1.12, -1.02)], 0.07, 0.22, 8, 8, front=(0, 1, 0)), white, B.nw)
    H = V3(0, 1.36, -1.16)
    sk = B.add(ball(H, (0.155, 0.18, 0.20), 20, 14), white, "Head")
    p = loft(bezier([H + (0, -0.02, -0.08), H + (0, -0.08, -0.26), H + (0, -0.12, -0.38)], 6), [0.13, 0.115, 0.105, 0.11, 0.125, 0.125], [0.14, 0.125, 0.112, 0.105, 0.105, 0.10], 18, front=(0, 1, 0), cap1=0.7)
    B.add(p, white, "Head")
    B.add(ball(H + (0, -0.125, -0.42), (0.135, 0.10, 0.085), 16, 10), pink, "Head", PLAIN, 0.42)
    for s in (-1, 1):
        B.add(ball(H + (s * 0.062, -0.095, -0.492), (0.026, 0.020, 0.018), 9, 6), "#7E4A44", "Head", PLAIN, 0.4)
        # a horn, and a yellow tag in one ear
        a = H + (s * 0.09, 0.13, 0.03)
        B.add(strand([a, a + (s * 0.13, 0.03, 0.0), a + (s * 0.15, 0.15, -0.03)], 0.055, 0.055, 7, 8, tip=0.2, root=1.0), horn, "Head", PLAIN, 0.45)
    B.add(loft(bezier([H + (-0.09, -0.185, -0.40), H + (0, -0.20, -0.50), H + (0.09, -0.185, -0.40)], 7), 0.008, 0.008, 6), "#8E4F49", "Head", PLAIN, 0.6)
    B.ear((0.13, H[1] + 0.05, H[2] + 0.03), (0.34, H[1] + 0.00, H[2] + 0.05), 0.12, 0.035, "#2A211D", pink)
    B.add(rbox((0.30, H[1] - 0.02, H[2] + 0.005), (0.055, 0.065, 0.008), 0.004), "#F2C230", "Head", PLAIN, 0.5)
    B.eye(sk, 0.10, H[1] + 0.055, 0.034, lid="#EADFD2")
    B.nose = H + (0, -0.125, -0.49)
    # hair between the horns
    for i in range(5):
        x = (i - 2) * 0.035
        B.add(strand([H + (x, 0.17, 0.02), H + (x * 1.2, 0.19, -0.08), H + (x * 1.5, 0.10, -0.17)], 0.05, 0.03, 6, 6), white, "Head", HAIR)
    # the collar and the bell
    B.add(ring((0, 1.22, -0.86), (0, 0.38, -0.92), 0.205, 0.014, 22, 7, 1.18), "#7A2F24", B.nw, PLAIN, 0.6)
    B.add(lathe([(0.0, 0.0), (0.028, 0.0), (0.045, -0.03), (0.052, -0.09), (0.062, -0.10), (0.0, -0.10)], (0, 0.985, -0.93), 14), "#D9A93E", B.nw, METAL, 0.3)
    # the tail
    B.at["Tail"] = V3(0, 1.30, 0.86)
    B.add(strand([(0, 1.28, 0.84), (0, 1.30, 1.02), (0, 0.95, 1.02), (0, 0.62, 0.98)], 0.05, 0.05, 10, 7, tip=0.5, root=1.0), white, "Tail")
    B.add(strand([(0, 0.66, 0.985), (0, 0.55, 1.0), (0, 0.38, 0.97)], 0.10, 0.08, 7, 8, tip=0.2, root=0.4), "#2A211D", "Tail", HAIR)


@beast
def sheep(B):
    wool, face = "#EFE8D8", "#2E2926"
    B.meta = dict(r=0.36, h=0.95, l=0.62, kg=70, run=5.6, gait=0.72, voice="baa")
    B.add(ball((0, 0.62, 0.02), (0.28, 0.26, 0.42), 18, 12), wool)
    tuft(B, (0, 0.62, 0.02), (0.25, 0.24, 0.42), 54, 0.115, wool, 3, lo=-0.8)
    for n, x, z, b in (("ArmL", -0.14, -0.24, 0), ("ArmR", 0.14, -0.24, 0), ("LegL", -0.14, 0.28, 1), ("LegR", 0.14, 0.28, 1)):
        B.leg(n, x, z, 0.42, 0.075, face, "#191614", b, 9, thin=0.5, bend=0.02)
    B.neck((0, 0.70, -0.30), (0, 0.86, -0.46), 0.16, 0.11, wool, 12)
    H = V3(0, 0.89, -0.53)
    sk = B.add(ball(H, (0.085, 0.10, 0.115), 18, 12), face, "Head")
    B.add(loft(bezier([H + (0, -0.01, -0.05), H + (0, -0.05, -0.15), H + (0, -0.075, -0.20)], 5), [0.075, 0.066, 0.058, 0.05, 0.045], [0.08, 0.068, 0.058, 0.052, 0.046], 14, front=(0, 1, 0), cap1=0.8), face, "Head")
    B.add(ball(H + (0, -0.055, -0.235), (0.026, 0.016, 0.012), 9, 6), "#6B4A47", "Head", PLAIN, 0.4)
    B.ear((0.07, H[1] + 0.03, H[2] + 0.02), (0.20, H[1] + 0.0, H[2] + 0.03), 0.065, 0.022, face, "#6B4A47")
    B.eye(sk, 0.052, H[1] + 0.028, 0.026, white=True)
    tuft(B, H + (0, 0.07, 0.04), (0.075, 0.045, 0.07), 14, 0.05, wool, 5, "Head", lo=-0.2)
    B.nose = H + (0, -0.06, -0.24)
    B.at["Tail"] = V3(0, 0.66, 0.44)
    for i in range(3):
        B.add(ball((0, 0.63 - i * 0.05, 0.47 + i * 0.012), 0.052 - i * 0.008, 8, 5), wool, "Tail")


@beast
def pig(B):
    pink, dark = "#EFB0A2", "#D98878"
    B.meta = dict(r=0.36, h=0.85, l=0.72, kg=140, run=4.4, gait=0.62, voice="oink")
    B.trunk(0.52, -0.42, 0.50, 0.27, pink, 20, 11, ([0, 0.1, 0.45, 0.8, 1.0], [0.70, 0.97, 1.05, 1.0, 0.78]), 1.02, sag=0.03)
    for n, x, z, b in (("ArmL", -0.15, -0.30, 0), ("ArmR", 0.15, -0.30, 0), ("LegL", -0.15, 0.36, 1), ("LegR", 0.15, 0.36, 1)):
        B.leg(n, x, z, 0.32, 0.105, pink, "#7A4A40", b, 10, thin=0.52, bend=0.015)
    B.neck((0, 0.54, -0.36), (0, 0.60, -0.52), 0.235, 0.19, pink, 16, up=0.0)
    H = V3(0, 0.61, -0.58)
    sk = B.add(ball(H, (0.18, 0.175, 0.17), 20, 13), pink, "Head")
    B.add(loft([H + (0, -0.03, -0.10), H + (0, -0.045, -0.20), H + (0, -0.045, -0.26)], [0.115, 0.085, 0.084], [0.11, 0.082, 0.078], 16, front=(0, 1, 0), cap1=0.12), pink, "Head")
    B.add(disc(H + (0, -0.045, -0.268), (0, 0.05, -1), 0.088, 0.03, 18), dark, "Head", PLAIN, 0.4)
    for s in (-1, 1):
        B.add(ball(H + (s * 0.032, -0.043, -0.285), (0.015, 0.024, 0.008), 8, 5), "#8B4A40", "Head", PLAIN, 0.5)
    B.ear((0.10, H[1] + 0.12, H[2] + 0.0), (0.17, H[1] + 0.12, H[2] - 0.17), 0.15, 0.025, pink, dark, droop=-0.06)
    B.eye(sk, 0.09, H[1] + 0.045, 0.022, lid=dark)
    B.add(loft(bezier([H + (-0.06, -0.125, -0.19), H + (0, -0.15, -0.24), H + (0.06, -0.125, -0.19)], 7), 0.006, 0.006, 6), "#9C5247", "Head", PLAIN, 0.6)
    B.at["Tail"] = V3(0, 0.56, 0.56)
    t = np.linspace(0, 1, 16)
    B.add(loft([(0.035 * math.sin(q * 10.5), 0.58 + 0.035 * math.cos(q * 10.5), 0.56 + q * 0.11) for q in t], 0.014 * (1.2 - t * 0.7), 0.014 * (1.2 - t * 0.7), 7), pink, "Tail")


@beast
def goat(B):
    coat, horn = "#E4DACB", "#6E5F4E"
    B.meta = dict(spots=1, patch="#7A5638", r=0.32, h=1.05, l=0.66, kg=60, run=6.4, gait=0.8, voice="goat")
    shag = lambda i, a: 0.012 * np.sin(a * 7 + i * 1.9) * (abs(a) > 1.6)
    B.trunk(0.40, -0.36, 0.66, 0.20, coat, 20, 11, None, 1.12, bulge=shag)
    for n, x, z, b in (("ArmL", -0.12, -0.27, 0), ("ArmR", 0.12, -0.27, 0), ("LegL", -0.12, 0.30, 1), ("LegR", 0.12, 0.30, 1)):
        B.leg(n, x, z, 0.52, 0.085, coat, "#2A2420", b, 9, thin=0.40, bend=0.035, sock="#4A3829")
    B.neck((0, 0.74, -0.30), (0, 0.98, -0.48), 0.135, 0.085, coat, 13)
    H = V3(0, 1.02, -0.53)
    sk = B.add(ball(H, (0.075, 0.085, 0.10), 18, 12), coat, "Head")
    B.add(loft(bezier([H + (0, -0.01, -0.05), H + (0, -0.05, -0.15), H + (0, -0.075, -0.20)], 5), [0.066, 0.056, 0.048, 0.042, 0.038], [0.07, 0.058, 0.050, 0.045, 0.040], 13, front=(0, 1, 0), cap1=0.8), coat, "Head")
    B.add(ball(H + (0, -0.062, -0.235), (0.022, 0.014, 0.010), 8, 5), "#4A3530", "Head", PLAIN, 0.4)
    for s in (-1, 1):
        a = H + (s * 0.035, 0.075, 0.02)
        B.add(strand([a, a + (s * 0.02, 0.15, 0.02), a + (s * 0.07, 0.20, 0.16), a + (s * 0.10, 0.12, 0.24)], 0.044, 0.050, 10, 8, tip=0.2, root=1.0), horn, "Head", PLAIN, 0.6)
    B.ear((0.065, H[1] + 0.03, H[2] + 0.03), (0.19, H[1] - 0.03, H[2] + 0.02), 0.06, 0.02, coat, "#C99A86")
    B.eye(sk, 0.048, H[1] + 0.03, 0.022, col="#8A6A1E")
    B.add(strand([H + (0, -0.10, -0.15), H + (0, -0.20, -0.16), H + (0, -0.28, -0.11)], 0.055, 0.045, 7, 8, tip=0.1, root=0.8), "#F4EFE4", "Head", HAIR)
    B.nose, B.low = H + (0, -0.065, -0.24), 54.0
    B.at["Tail"] = V3(0, 0.82, 0.42)
    B.add(strand([(0, 0.80, 0.41), (0, 0.89, 0.48), (0, 0.92, 0.55)], 0.07, 0.04, 6, 8, tip=0.2), coat, "Tail")


def horseish(B, coat, belly, mane, k, neck_up, head_long, legs, thin, r, tail):
    """A horse, or (with other numbers) a deer."""
    y = legs + r * 0.92
    B.trunk(0.62 * k, -0.52 * k, y, r, coat, 20, 12, ([0, 0.1, 0.42, 0.75, 0.92, 1.0], [0.72, 1.0, 0.90, 1.0, 0.88, 0.62]), 1.10)
    for n, x, z, b in (("ArmL", -0.62 * r, -0.38 * k, 0), ("ArmR", 0.62 * r, -0.38 * k, 0), ("LegL", -0.62 * r, 0.44 * k, 1), ("LegR", 0.62 * r, 0.44 * k, 1)):
        B.leg(n, x, z, legs * 1.02, r * (0.52 if b else 0.42), coat, "#26201B", b, 11, thin=thin, bend=0.07 * k, sock=belly)
    a = V3(0, y + r * 0.30, -0.42 * k)
    e = a + (0, neck_up, -neck_up * 0.62)
    B.neck(a, e, r * 0.72, r * 0.38, coat, 14, wide=0.66, up=0.04)
    H = e + (0, 0.05 * k, -0.06 * k)
    q = 0.115 * k
    sk = B.add(ball(H, (q * 0.86, q * 1.1, q * 1.25), 18, 12), coat, "Head")
    nose = H + (0, -head_long * 0.62, -head_long * 0.86)
    p = loft(bezier([H + (0, -0.01, -q * 0.5), (H + nose) / 2 + (0, 0.015, 0), nose], 7), q * np.linspace(0.80, 0.52, 7), q * np.linspace(1.05, 0.55, 7), 15, front=(0, 1, 0), cap1=0.8)
    B.add(p, coat, "Head")
    B.nose, B.low, B.face = nose, 50.0, 95.0
    return y, a, e, H, q, nose, sk


@beast
def horse(B):
    coat, mane = "#8A5230", "#2A1C14"
    B.meta = dict(r=0.45, h=1.9, l=1.15, kg=480, run=9.0, gait=1.7, voice="neigh")
    y, a, e, H, q, nose, sk = horseish(B, coat, "#F1EADF", mane, 1.18, 0.60, 0.36, 0.86, 0.40, 0.33, 1)
    B.add(ball(nose + (0, 0.005, -0.03), (q * 0.55, q * 0.52, q * 0.42), 13, 8), "#5A3626", "Head")
    for s in (-1, 1):
        B.add(ball(nose + (s * 0.036, 0.025, -0.072), (0.014, 0.018, 0.010), 7, 5), "#1D1310", "Head", PLAIN, 0.5)
        o = H + (s * 0.055, q * 0.95, 0.02)
        B.add(strand([o, o + (s * 0.01, 0.08, -0.01), o + (s * 0.02, 0.16, -0.015)], 0.065, 0.035, 7, 7, tip=0.1, root=0.9), coat, "Head")
    # a blaze down its face
    B.add(strand([H + (0, q * 0.85, -q * 0.85), (H + nose) / 2 + (0, q * 0.93, -q * 0.12), nose + (0, q * 0.62, -q * 0.10)], 0.06, 0.018, 8, 7, front=(0, 1, 0), tip=0.7), "#F4EFE6", "Head")
    B.eye(sk, (0, H[2] - q * 0.45), H[1] + q * 0.28, 0.030, lid="#6F4126")
    n = 13
    for i in range(n):
        t = i / (n - 1)
        o = a * (1 - t) + e * t + (0, 0.11 - 0.03 * t, 0.15 - 0.06 * t)
        s = 1 if i % 4 else -1
        B.add(strand([o + (0, 0.05, -0.02), o + (s * 0.09, 0.02, 0.02), o + (s * 0.12, -0.17, 0.03)], 0.10, 0.045, 7, 6, tip=0.15), shade(mane, 0.05 * (i % 3)), B.nw, HAIR)
    for x in (-0.03, 0.0, 0.03):
        B.add(strand([H + (x, q * 1.0, 0.03), H + (x * 1.6, q * 1.05, -q * 1.0), H + (x * 2.2, q * 0.2, -q * 1.35)], 0.055, 0.03, 7, 6), mane, "Head", HAIR)
    zt = 0.62 * 1.18
    B.at["Tail"] = V3(0, y + 0.22, zt)
    for i in range(5):
        x = (i - 2) * 0.03
        B.add(strand([(x * 0.4, y + 0.23, zt - 0.02), (x, y + 0.20, zt + 0.17), (x * 2.0, y - 0.35, zt + 0.17), (x * 2.2, y - 0.70 + 0.05 * (i % 2), zt + 0.10)], 0.095, 0.085, 9, 6, tip=0.15, root=0.6), shade(mane, 0.04 * i), "Tail", HAIR)


@beast
def deer(B):
    coat, belly, horn = "#A8713F", "#EADCC2", "#7B6248"
    B.meta = dict(r=0.36, h=1.6, l=0.85, kg=110, run=10.5, gait=1.5, dots=1, voice="", shy=26.0)
    y, a, e, H, q, nose, sk = horseish(B, coat, coat, coat, 0.86, 0.42, 0.20, 0.72, 0.30, 0.22, 0)
    B.add(ball(nose + (0, 0.012, -0.028), (0.026, 0.020, 0.016), 9, 6), "#1A1412", "Head", PLAIN, 0.3)
    B.add(ball((0, y - 0.09, 0.03), (0.15, 0.13, 0.34), 14, 9), belly)
    B.add(ball((0, y + 0.02, 0.54), (0.13, 0.15, 0.05), 12, 8), "#F6F1E6")
    B.ear((0.07, H[1] + 0.06, H[2] + 0.03), (0.23, H[1] + 0.11, H[2] + 0.05), 0.09, 0.025, coat, belly)
    B.eye(sk, (0, H[2] - q * 0.45), H[1] + q * 0.22, 0.030)
    for s in (-1, 1):
        o = H + (s * 0.035, q * 0.95, 0.02)
        m = [o, o + (s * 0.12, 0.16, 0.10), o + (s * 0.26, 0.30, 0.06), o + (s * 0.20, 0.50, -0.08)]
        path = bezier(m, 9)
        B.add(loft(path, np.linspace(0.020, 0.008, 9), np.linspace(0.020, 0.008, 9), 7), horn, "Head", PLAIN, 0.7)
        for i, d in ((2, (0, 0.10, -0.13)), (4, (s * 0.03, 0.15, -0.09)), (6, (s * 0.09, 0.13, 0.02))):
            b = path[i]
            B.add(strand([b, b + V3(*d) * 0.6 + (0, -0.01, 0), b + V3(*d)], 0.026, 0.026, 6, 6, tip=0.25, root=1.0), horn, "Head", PLAIN, 0.7)
    B.at["Tail"] = V3(0, y + 0.13, 0.54)
    B.add(strand([(0, y + 0.13, 0.52), (0, y + 0.12, 0.60), (0, y + 0.02, 0.62)], 0.08, 0.05, 6, 7, tip=0.3), coat, "Tail")


# ------------------------------------------------------------------ feathers

def bird_leg(B, name, x, z, top, r, colour, toe, web=False):
    low = {"LegL": "ShinL", "LegR": "ShinR"}[name]
    ky = top * 0.55
    B.at[name] = V3(x, top, z)
    B.knee[name] = V3(x, ky, z + 0.01)

    def w(v):
        k2 = ss(ky + 0.01, ky - 0.01, v[:, 1])
        return [(name, 1 - k2), (low, k2)]
    B.add(loft([(x, top + 0.02, z), (x, ky, z + 0.008), (x, 0.012, z)], r, r, 6), colour, w, PLAIN, 0.6)
    tips = []
    for a in (-32, 0, 32):
        t = V3(x + math.sin(math.radians(a)) * toe, 0.006, z - math.cos(math.radians(a)) * toe)
        tips.append(t)
        B.add(strand([(x, 0.012, z), (V3(x, 0.014, z) + t) / 2, t], r * 2.6, r * 1.8, 4, 6, front=(0, 1, 0), tip=0.4, root=1.0), colour, low, PLAIN, 0.6)
    B.add(strand([(x, 0.012, z), (x, 0.010, z + toe * 0.3), (x, 0.006, z + toe * 0.5)], r * 2.0, r * 1.4, 4, 5, front=(0, 1, 0), tip=0.4, root=1.0), colour, low, PLAIN, 0.6)
    if web:
        c = (tips[0] + tips[1] + tips[2]) / 3 * 0.75 + V3(x, 0.006, z) * 0.25
        B.add(ball(c, (toe * 0.48, 0.004, toe * 0.42), 10, 4), colour, low, PLAIN, 0.6)


def wings(B, at, span, chord, colour, tip, thick=0.02, rows=1):
    """Spread out; the shader folds them."""
    for s, n in ((-1, "HandL"), (1, "HandR")):
        a = V3(at[0] * s, at[1], at[2])
        B.at[n] = a
        xs = np.array([0.0, 0.30, 0.62, 0.86, 1.0]) * span
        path = [a + (s * x, 0.0, [0.0, -0.03, 0.02, 0.09, 0.16][i] * span * 0.9) for i, x in enumerate(xs)]
        ch = chord * np.array([0.42, 0.52, 0.42, 0.26, 0.08])
        p = loft(path, ch, np.array([1.0, 0.9, 0.7, 0.5, 0.4]) * thick, 12, power=1.5, front=(0, 1, 0), cap0=0.5, cap1=0.5)
        t = ss(0.62, 0.90, np.abs(p.v[:, 0] - a[0]) / span)[:, None]
        B.add(p, hexc(colour) * (1 - t) + hexc(tip) * t, n)


@beast
def hen(B):
    coat, red, yellow = "#C46A32", "#D2352C", "#E8A93A"
    B.meta = dict(r=0.16, h=0.45, l=0.20, kg=2.5, run=3.8, gait=0.26, voice="cluck", wings=1, dye=1)
    p = B.add(ball((0, 0.235, 0.0), (0.105, 0.115, 0.155), 18, 12, rot((1, 0, 0), 0.22)), coat)
    # feathers in rows over the back, a proud tail
    for i in range(7):
        x = (i - 3) / 3
        o = V3(x * 0.045, 0.285 - 0.012 * abs(x), 0.115)
        B.add(strand([o, o + (x * 0.02, 0.075, 0.06), o + (x * 0.045, 0.135 - 0.05 * abs(x), 0.115)], 0.045, 0.012, 7, 6, front=(0, 0.4, 1), tip=0.35), shade(coat, -0.35 + 0.08 * (i % 2)), "Tail", HAIR)
    B.at["Tail"] = V3(0, 0.27, 0.11)
    B.neck((0, 0.275, -0.085), (0, 0.375, -0.135), 0.072, 0.040, shade(coat, 0.10), 12, 7, up=0.01, wide=0.95)
    H = V3(0, 0.392, -0.145)
    sk = B.add(ball(H, (0.040, 0.042, 0.047), 14, 10), shade(coat, 0.10), "Head")
    B.add(strand([H + (0, 0.0, -0.035), H + (0, 0.002, -0.06), H + (0, -0.012, -0.078)], 0.026, 0.022, 6, 7, tip=0.15, root=1.0), yellow, "Head", PLAIN, 0.4)
    for i, (dz, h) in enumerate(((-0.03, 0.028), (-0.008, 0.036), (0.016, 0.030), (0.036, 0.020))):
        B.add(ball(H + (0, 0.036 + h * 0.35, dz), (0.007, h * 0.7, 0.014), 8, 6), red, "Head", PLAIN, 0.5)
    for s in (-1, 1):
        B.add(ball(H + (s * 0.010, -0.040, -0.040), (0.007, 0.020, 0.012), 7, 5), red, "Head", PLAIN, 0.5)
    B.eye(sk, (0, H[2] - 0.018), H[1] + 0.010, 0.0095, col="#1A0F08")
    B.nose, B.low = H + (0, -0.012, -0.078), 48.0
    wings(B, (0.088, 0.265, -0.03), 0.20, 0.19, shade(coat, -0.12), shade(coat, -0.4), 0.016)
    for n, x in (("LegL", -0.045), ("LegR", 0.045)):
        bird_leg(B, n, x, 0.005, 0.145, 0.0085, yellow, 0.055)


def waterfowl(B, k, coat, back, tip, beak, neck_h, body, legs, span, foot="#E88A2E"):
    p = B.add(ball((0, legs + body[1] * 0.92, 0.02 * k), body, 18, 12, rot((1, 0, 0), 0.10)), coat)
    top = p.v[:, 1] > legs + body[1] * 1.25
    B.F.c[-1][top] = np.sqrt(lin(hexc(back)))
    yb = legs + body[1]
    B.at["Tail"] = V3(0, yb + body[1] * 0.25, body[2] * 0.85)
    B.add(strand([(0, yb + body[1] * 0.25, body[2] * 0.72), (0, yb + body[1] * 0.42, body[2] * 1.05), (0, yb + body[1] * 0.40, body[2] * 1.38)], body[0] * 0.95, body[1] * 0.22, 6, 8, front=(0, 1, 0), tip=0.55), tip, "Tail")
    a = V3(0, yb + body[1] * 0.45, -body[2] * 0.70)
    e = a + (0, neck_h, -neck_h * 0.30)
    B.neck(a, e, body[0] * 0.55, body[0] * 0.27, coat, 12, 9, up=0.0, wide=0.95)
    H = e + (0, 0.012 * k, -0.012 * k)
    r = body[0] * 0.38
    sk = B.add(ball(H, (r * 0.92, r, r * 1.2), 14, 10), coat, "Head")
    B.add(strand([H + (0, -r * 0.12, -r * 0.9), H + (0, -r * 0.18, -r * 1.8), H + (0, -r * 0.42, -r * 2.5)], r * 0.95, r * 0.62, 6, 8, front=(0, 1, 0), tip=0.5, root=1.0), beak, "Head", PLAIN, 0.4)
    B.eye(sk, (0, H[2] - r * 0.55), H[1] + r * 0.28, r * 0.21, col="#15100C")
    B.nose, B.low = H + (0, -r * 0.42, -r * 2.5), 42.0
    wings(B, (body[0] * 0.80, yb + body[1] * 0.35, -body[2] * 0.28), span, body[2] * 1.0, back, tip, 0.016 * k)
    for n, x in (("LegL", -body[0] * 0.42), ("LegR", body[0] * 0.42)):
        bird_leg(B, n, x, 0.02 * k, legs + body[1] * 0.12, 0.010 * k, foot, 0.075 * k, True)


@beast
def gull(B):
    B.meta = dict(r=0.16, h=0.42, l=0.26, kg=1.0, run=1.6, gait=0.22, voice="gull", wings=1, flies=1, shy=5.5)
    waterfowl(B, 1.0, "#F6F6F2", "#A9B2BC", "#23262C", "#F0B32E", 0.10, (0.085, 0.085, 0.18), 0.12, 0.56)


@beast
def goose(B):
    B.meta = dict(r=0.24, h=0.85, l=0.36, kg=5.0, run=3.0, gait=0.36, voice="goose", wings=1, cross=1)
    waterfowl(B, 1.7, "#F7F4EC", "#EDE8DC", "#DAD3C4", "#EE8B2B", 0.34, (0.155, 0.15, 0.29), 0.17, 0.62)


@beast
def penguin(B):
    black, white, orange = "#1D222B", "#F5F3EC", "#F2A22C"
    B.meta = dict(r=0.22, h=0.78, l=0.22, kg=14.0, run=1.5, gait=0.20, voice="penguin", wings=1, waddles=1, slides=1)

    def suit(D, P):
        return P * (1 + 0.10 * ss(0.4, -0.6, D[:, 1]))[:, None]
    p = ball((0, 0.33, 0.0), (0.165, 0.30, 0.155), 24, 16, deform=suit)
    d = p.v - (0, 0.33, 0)
    front = ss(0.030, 0.050, -d[:, 2] - 0.55 * np.abs(d[:, 0]) ** 1.2 + 0.055 - 0.10 * ss(0.17, 0.27, d[:, 1]))[:, None]
    B.add(p, hexc(black) * (1 - front) + hexc(white) * front)
    B.at["Head"] = V3(0, 0.56, 0)
    B.neck_a, B.neck_d = V3(0, 0.53, 0), V3(0, 0.10, 0)
    H = V3(0, 0.655, -0.012)
    sk = B.add(ball(H, (0.105, 0.110, 0.110), 18, 12), black, "Head")
    for s in (-1, 1):
        q, nn = hit(sk, H + (s * 0.5, 0.0, -0.02), (-s, 0, 0), 1.0)
        B.add(ball(q - nn * 0.012 + (0, -0.012, -0.012), (0.024, 0.045, 0.038), 10, 7), "#F6C64A", "Head")
    B.add(ball(H + (0, -0.062, -0.062), (0.060, 0.045, 0.045), 12, 8), white, "Head")
    B.add(strand([H + (0, 0.0, -0.09), H + (0, 0.004, -0.145), H + (0, -0.018, -0.185)], 0.042, 0.034, 7, 8, tip=0.2, root=1.0), orange, "Head", PLAIN, 0.35)
    B.eye(sk, 0.048, H[1] + 0.030, 0.0165, white=True)
    for s, n in ((-1, "HandL"), (1, "HandR")):
        a = V3(s * 0.150, 0.50, 0.0)
        B.at[n] = a
        B.add(loft(bezier([a, a + (s * 0.12, 0.01, 0.01), a + (s * 0.29, 0.0, 0.03)], 7), [0.040, 0.055, 0.060, 0.058, 0.050, 0.038, 0.018], [0.016, 0.015, 0.014, 0.012, 0.010, 0.009, 0.007], 10, front=(0, 1, 0)), black, n)
    for n, x in (("LegL", -0.075), ("LegR", 0.075)):
        B.at[n] = V3(x, 0.10, 0.0)
        B.knee[n] = V3(x, 0.05, 0.0)
        B.add(ball((x, 0.022, -0.045), (0.052, 0.022, 0.085), 12, 7), orange, n, PLAIN, 0.5)
        for k in (-1, 0, 1):
            B.add(ball((x + k * 0.030, 0.018, -0.115), (0.017, 0.017, 0.030), 8, 5), orange, n, PLAIN, 0.5)
    B.at["Tail"] = V3(0, 0.10, 0.12)
    B.add(strand([(0, 0.12, 0.10), (0, 0.075, 0.17), (0, 0.045, 0.21)], 0.10, 0.035, 5, 7, front=(0, 1, 0), tip=0.3), black, "Tail")


@beast
def crab(B):
    red, pale = "#DB4A2E", "#F0B39A"
    B.meta = dict(r=0.20, h=0.22, l=0.16, kg=1.0, run=1.9, gait=0.16, voice="", sideways=1, shy=4.0)
    B.add(ball((0, 0.105, 0.0), (0.145, 0.062, 0.105), 20, 12), red, "Hips", PLAIN, 0.4)
    B.add(ball((0, 0.090, -0.004), (0.132, 0.052, 0.100), 18, 9, lo=-1, hi=0.0), pale, "Hips", PLAIN, 0.5)
    for i in range(6):
        a = i * 1.1 + 0.4
        B.add(ball((0.08 * math.cos(a), 0.155 - 0.018 * abs(math.cos(a)), 0.045 * math.sin(a)), 0.012, 7, 4), shade(red, -0.2), "Hips", PLAIN, 0.4)
    for s in (-1, 1):
        o = V3(s * 0.042, 0.145, -0.085)
        B.add(loft([o, o + (s * 0.006, 0.035, -0.008), o + (s * 0.010, 0.065, -0.012)], 0.008, 0.008, 7), red, "Hips", PLAIN, 0.4)
        B.add(ball(o + (s * 0.010, 0.080, -0.014), 0.023, 12, 8), "#FFFFFF", "Hips", EYE, 0.05)
        B.add(ball(o + (s * 0.010, 0.082, -0.031), 0.012, 9, 6), "#14100E", "Hips", EYE, 0.05)
        # the claws, up in the air
        n = "HandL" if s < 0 else "HandR"
        B.at[n] = V3(s * 0.12, 0.11, -0.07)
        b = V3(s * 0.20, 0.17, -0.12)
        B.add(loft(bezier([B.at[n], V3(s * 0.20, 0.10, -0.10), b], 6), 0.018, 0.018, 8), red, n, PLAIN, 0.4)
        big = 1.25 if s > 0 else 0.95
        B.add(ball(b + V3(0.0, 0.045, -0.02) * big, V3(0.030, 0.052, 0.038) * big, 12, 8), red, n, PLAIN, 0.4)
        for q in (-1, 1):
            c = b + V3(q * 0.016, 0.085, -0.025) * big
            B.add(strand([c, c + V3(q * 0.020, 0.030, 0.0) * big, c + V3(q * 0.004, 0.066, 0.0) * big], 0.024 * big, 0.026 * big, 6, 7, tip=0.2, root=1.0), pale if q < 0 else red, n, PLAIN, 0.4)
        for i, z in enumerate((-0.045, 0.0, 0.045)):
            nm = ("ArmL", "LegL", "ArmL")[i] if s < 0 else ("LegR", "ArmR", "LegR")[i]
            B.at.setdefault(nm, V3(s * 0.12, 0.10, 0.0))
            B.knee.setdefault(nm, V3(s * 0.2, 0.12, 0.0))
            B.add(loft([(s * 0.11, 0.095, z), (s * 0.20, 0.135, z * 1.5), (s * 0.255, 0.065, z * 1.9), (s * 0.275, 0.0, z * 2.0)], [0.015, 0.014, 0.010, 0.004], [0.015, 0.014, 0.010, 0.004], 7), red, nm, PLAIN, 0.4)


@beast
def rabbit(B):
    coat, belly = "#B59A7C", "#F3EBDD"
    B.meta = dict(r=0.15, h=0.40, l=0.20, kg=2.0, run=6.0, gait=0.55, voice="", hops=1, shy=9.0, dye=1)
    B.add(ball((0, 0.135, 0.05), (0.085, 0.10, 0.13), 16, 11, rot((1, 0, 0), -0.25)), coat)
    B.add(ball((0, 0.12, -0.05), (0.066, 0.075, 0.085), 14, 9), coat)
    B.neck((0, 0.15, -0.08), (0, 0.20, -0.12), 0.055, 0.045, coat, 11, 5, up=0.0)
    H = V3(0, 0.215, -0.14)
    sk = B.add(ball(H, (0.052, 0.050, 0.064), 16, 11), coat, "Head")
    B.add(ball(H + (0, -0.018, -0.040), (0.034, 0.026, 0.030), 11, 7), belly, "Head")
    B.add(ball(H + (0, -0.006, -0.069), (0.008, 0.006, 0.006), 7, 5), "#D9837E", "Head", PLAIN, 0.4)
    for s in (-1, 1):
        o = H + (s * 0.022, 0.036, 0.018)
        for dz, c, w in ((0.0, coat, 0.036), (-0.006, "#E9B7A8", 0.020)):
            B.add(strand([o + (0, 0, dz), o + (s * 0.012, 0.07, 0.01 + dz), o + (s * 0.030, 0.145, 0.03 + dz)], w, 0.014, 8, 7, tip=0.3, root=0.7), c, "Head")
    B.eye(sk, (0, H[2] - 0.018), H[1] + 0.010, 0.0125)
    B.at["Tail"] = V3(0, 0.14, 0.17)
    B.add(ball((0, 0.155, 0.180), 0.034, 10, 7), "#FFFFFF", "Tail")
    for n, x, z, b in (("ArmL", -0.035, -0.09, 0), ("ArmR", 0.035, -0.09, 0)):
        B.leg(n, x, z, 0.09, 0.022, coat, belly, b, 7, thin=0.8, bend=0.0, foot=0.4)
    for n, x in (("LegL", -0.065), ("LegR", 0.065)):
        B.at[n] = V3(x, 0.10, 0.09)
        B.knee[n] = V3(x, 0.04, 0.07)
        B.add(ball((x, 0.085, 0.075), (0.034, 0.062, 0.072), 11, 8), coat, n)
        B.add(ball((x, 0.018, 0.035), (0.022, 0.018, 0.075), 10, 6), belly, n)


# ------------------------------------------------------------------

def save(name, B):
    A = finish(B.F, 1.0, 28, 0.22 * max(0.25, B.meta["h"] / 1.7))
    k = len(A["v"])
    W = np.concatenate(B.F.w)
    part = np.zeros(k)
    much = np.zeros(k)
    bend = np.zeros(k)
    names = [b[0] for b in BONES]
    for n in PART:
        w = W[:, names.index(n)]
        q = PART[n]
        if q == 0:
            continue
        on = w > 0.002
        part[on] = q
        much[on] += w[on]
        if n in KNEES:
            bend[on] = w[on]
    limbs = ["Head", "ArmL", "ArmR", "LegL", "LegR", "Tail", "HandL", "HandR"]
    pivots = [[float(x) for x in B.at.get(n, (0, 0, 0))] for n in limbs]
    knees = [[float(x) for x in B.knee.get(n, (0, 0, 0))] for n in ("ArmL", "ArmR", "LegL", "LegR")]
    # to the grass: the neck goes down by so much, and gets as much longer as it has to
    B.meta["graze"] = [0.0, 0.0, 0.0]
    if B.nose is not None:
        # (how steeply the neck points down then, and the face)
        P, d = B.at["Head"], unit(B.neck_d)
        Q = B.neck_a + B.neck_d
        turn = lambda v, a: V3(v[0], v[1] * math.cos(a) - v[2] * math.sin(a), v[1] * math.sin(a) + v[2] * math.cos(a))
        lie = lambda v: math.atan2(v[1], -v[2])
        an = lie(d) + math.radians(B.low)
        h = lie(B.nose - Q) + math.radians(B.face)
        dd = turn(d, -an)
        y = P[1] + turn(Q - P, -an)[1] + turn(B.nose - Q, -h)[1]
        B.meta["graze"] = [an, float(max(0.0, (y - 0.03) / -dd[1])), h]
        B.meta["neck"] = [float(x) for x in d]
        B.meta["skull"] = [float(x) for x in Q]
        print("   grazing:", np.round(B.meta["graze"], 2), "of a neck", round(float(np.linalg.norm(B.neck_d)), 2))
    head = dict(verts=k, tris=len(A["t"]), pivots=pivots, knees=knees, meta=B.meta)
    os.makedirs(OUT, exist_ok=True)
    with open(os.path.join(OUT, name + ".beast"), "wb") as f:
        h = json.dumps(head).encode()
        f.write(len(h).to_bytes(4, "little"))
        f.write(h)
        for q in ("v", "n", "c", "uv", "uv2"):
            f.write(A[q].astype("<f4").tobytes())
        f.write(np.stack([part / 16.0, np.clip(much, 0, 1), np.clip(bend, 0, 1), np.zeros(k)], 1).astype("<f4").tobytes())
        f.write(A["t"][:, ::-1].astype("<i4").tobytes())
    print("BEAST %-8s %d corners, %d triangles, %.2f high" % (name, k, len(A["t"]), A["v"][:, 1].max()))


if __name__ == "__main__":
    only = [s for s in os.environ.get("ONLY", "").split(",") if s]
    for n, f in ALL.items():
        if not only or n in only:
            b = Beast()
            f(b)
            save(n, b)
