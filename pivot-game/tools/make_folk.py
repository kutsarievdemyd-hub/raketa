"""The people of Fragile Movers: everybody who walks about, serves, drives and gets hit by sofas.

    ONLY=ped_business,karen blender -b --python pivot-game/tools/make_folk.py

Writes tools/folk_raw/<name>.folk; `godot --headless --script tools/folk_bake.gd` makes the
meshes the game loads out of them (assets/folk/*.res).
"""
import math
import os
import sys
import time

import numpy as np

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import folk_kit as K  # noqa: E402
from folk_kit import *  # noqa: E402,F401,F403
from folk_wear import *  # noqa: E402,F401,F403

OUT = os.path.join(os.path.dirname(os.path.abspath(__file__)), "folk_raw")
FOLK = {}

PALE, FAIR, WARM, OLIVE, TAN, BROWN, DARK = "#F6D3BC", "#EFC0A0", "#E3AC85", "#CF9A6E", "#B57F55", "#8A5A3B", "#5E3C29"


def folk(name, scale=1.0, big_head=1.0, **meta):
    def deco(fn):
        FOLK[name] = (fn, scale, big_head, meta)
        return fn
    return deco


def face(F, L, hat_=None, hat_c=None, hat_2=None, specs=None):
    h = head(F, L)
    hair(F, L, h, under=hat_ is not None and hat_ not in ("headband", "headphones"))
    if hat_:
        hat(F, L, hat_, hat_c, hat_2)
    if specs:
        glasses(F, h, *specs)
    return h


# ------------------------------------------------------------------ the ones there always were

@folk("ped_business", hold="phone", stride=1.0)
def business(F):
    bd = Build(broad=0.6)
    stance(bd)
    L = Look(skin=FAIR, hair="side", hair_c="#3A2618", nose="long", mood=-0.25, smile=0.2, jaw=0.18, chin=0.8, eyes="#4A6B8A")
    face(F, L)
    shirt(F, bd, "#FFFFFF", slot=0, buttons=None)
    tie(F, bd, "#B3263A", STRIPES, "#F2D9A0")
    jacket(F, bd, "#2F4468", TOP, hanky="#FFFFFF", pattern=PINS, second="#5B7299")
    trousers(F, bd, "#2C405F", TOP, crease=0.004, pattern=PINS, second="#5B7299")
    hands(F, L.skin)
    watch(F, -1, "#3A2A1E")
    phone(F, 1)
    briefcase(F, -1)
    shoes(F, "dress", "#1A1512", sole="#15110F")


@folk("ped_jogger", hold="run", stride=1.5)
def jogger(F):
    bd = Build(fem=1.0, chest=0.6)
    stance(bd)
    L = Look(skin=TAN, hair="pony", hair_c="#241712", nose="button", smile=0.8, lashes=True, lips="#B5564A", eyes="#3B2415")
    face(F, L, "headband", "#F25C7A")
    tee(F, bd, "#35C28A", TOP, STRIPES, "#2BA976", b=0.05, skin=L.skin, r1=0.06, stuff=KNIT)
    trousers(F, bd, "#262B38", 0, KNIT, r0=0.080, r1=0.044, y1=0.12, folds=0.0012, fly=False, stripe="#35C28A")
    for s in (-1, 1):     # earphones
        p, _ = hit(ball(HEAD_C, 0.16), (s * 0.5, 1.485, -0.004), (-s, 0, 0))
        F.add(ball(p + (s * 0.004, 0, 0), 0.011, 10, 7), "#FFFFFF", PLAIN, "Head", 0.25)
    hands(F, L.skin, curl=0.8)
    watch(F, -1, "#F25C7A", "#1C1E24")
    for s in (-1, 1):
        n = "Fore" + ("R" if s > 0 else "L")
        path, _ = arm_path(s, ARM_U + ARM_F - 0.075, ARM_U + ARM_F - 0.035)
        if s > 0:
            F.add(loft(path, 0.0395, 0.0395, 18, cap0=0.15, cap1=0.15), "#F25C7A", KNIT, n, 0.98)
    socks(F, "#FFFFFF", 0.16)
    shoes(F, "sneaker", "#F25C7A", second="#FFFFFF", sole="#F4F1EA")


@folk("ped_granny", 0.93, hold="bag", stride=0.6, stoop=0.22)
def granny(F):
    bd = Build(fat=0.75, fem=0.5, chest=0.9)
    stance(bd)
    L = Look(skin=PALE, hair="granny", hair_c="#D8D6DA", nose="button", age=0.75, brow="#B9B4B4", smile=0.8, blush=0.7, jaw=0.16, cheek=0.8, lips="#C4625F", eyes="#5C7FA3")
    h = face(F, L, "bucket", "#8A5AA8", "#F2C14E", ("round", "#C9A24A"))
    F.add(ball((0.155, 1.60, -0.115), (0.022, 0.022, 0.012), 10, 7), "#F2C14E", CLOTH, "Head", 0.8)
    for k in range(6):
        a = k * math.pi / 3
        F.add(ball((0.155 + 0.021 * math.cos(a), 1.60 + 0.024 * math.sin(a), -0.115 - 0.004), (0.015, 0.015, 0.007), 9, 6), "#F6E9F2", CLOTH, "Head", 0.8)
    earrings(F, h, "#FBF5EA", 0.0)
    jacket(F, bd, "#B8505A", TOP, v=1.17, y0=0.50, buttons=5, lapel=0.04, long_=True, flare=0.16, btn="#F2D9A0", pockets=False, stuff=CLOTH)
    scarf(F, "#F2E3C4", DOTS, "#B8505A", bd, tails=False)
    tights(F, bd, "#C9A58A", r1=0.039)
    socks(F, "#E9DCC2", 0.15)
    hands(F, L.skin, big=0.95)
    handbag(F, -1, "#5A3A63", 1.05)
    cane(F, 1)
    shoes(F, "slipper", "#6B3A50", sole="#2A2024")


@folk("ped_kid", 0.70, 1.26, hold="balloon", stride=1.25)
def kid(F):
    bd = Build(fat=0.15)
    stance(bd)
    L = Look(skin=BROWN, hair="short", hair_c="#1E1512", nose="button", smile=1.0, eye=1.12, jaw=0.14, cheek=0.8, freckles=False, mood=0.4, blush=0.5)
    face(F, L, "capback", "#D93A3A", "#B32A2A")
    jumper(F, bd, "#F7C531", TOP, STRIPES, "#F2703A")
    shorts(F, bd, "#3B5F8A", BOTTOM, DENIM, skin=L.skin, y1=0.49)
    socks(F, "#FFFFFF", 0.22, "#D93A3A")
    hands(F, L.skin, big=1.05)
    shoes(F, "sneaker", "#D93A3A", second="#FFFFFF")
    H, M = in_hand(1)
    # the balloon hangs in the sky over the hand once the arm is up (see folk.gd: it's a prop)


@folk("ped_dog", hold="leash", stride=0.95)
def dog_walker(F):
    bd = Build(fem=1.0, chest=0.5)
    stance(bd)
    L = Look(skin=FAIR, hair="bob", hair_c="#A8492A", nose="small", smile=0.9, lashes=True, lips="#C95A52", freckles=True, eyes="#4C8A5A")
    face(F, L)
    hoodie(F, bd, "#4E7FB5", TOP)
    jeans(F, bd, "#4A5568", r0=0.082, r1=0.05)
    crossbag(F, bd, "#E3B24A", -1)
    hands(F, L.skin)
    shoes(F, "sneaker", "#F4F1EA", second="#4E7FB5")


@folk("ped_worker", 1.03, hold="plank", stride=0.95)
def worker(F):
    bd = Build(fat=0.75, broad=1.0)
    stance(bd)
    L = Look(skin=WARM, hair="short", hair_c="#5A3420", nose="wide", beard="moustache", mood=-0.1, smile=0.4, jaw=0.12, cheek=0.7, blush=0.6, eyes="#4A6B8A", brow_t=1.3)
    face(F, L, "hardhat", "#F7C531")
    shirt(F, bd, "#C2503E", TOP, PLAID, "#33364A", sleeves="rolled", skin=L.skin)
    hivis(F, bd, "#F58220")
    jeans(F, bd, "#4A6076", r0=0.094, r1=0.064, cuff="#7E93A8")
    belt(F, torso(bd, 0.86, 0.012), "#6B4423", "#C9CED4", h=0.045, thick=0.008)
    for (x, y, w, h, c) in ((0.13, 0.86, 0.075, 0.11, "#7A4F2A"), (-0.135, 0.865, 0.06, 0.09, "#7A4F2A")):
        a = ang(bd, y, x, 0.02)
        p = surf(bd, y, a, 0.03)
        F.add(rbox(p, (w, h, 0.05), 0.014, rot((0, 1, 0), -a)), c, PLAIN, "Hips", 0.7)
    p = surf(bd, 0.93, ang(bd, 0.93, 0.13, 0.02), 0.032)
    F.add(loft([p, p + (0.0, 0.11, 0.0)], 0.009, 0.009, 9), "#C98A45", PLAIN, "Hips", 0.6)
    F.add(rbox(p + (0, 0.115, 0), (0.09, 0.026, 0.026), 0.006), "#9AA3AB", METAL, "Hips", 0.35)
    hands(F, L.skin, "#E8D9B0", big=1.12)
    plank(F)
    shoes(F, "boot", "#A8743C", sole="#2A2420", lace="#E9DCC2")


@folk("ped_tourist", hold="map", stride=0.75)
def tourist(F):
    bd = Build(fat=1.0, broad=0.2)
    stance(bd)
    L = Look(skin="#F0B79A", hair="sides", hair_c="#B9B2A8", nose="wide", beard=None, smile=0.9, blush=1.0, age=0.35, jaw=0.08, cheek=1.0, eyes="#6FA3C7")
    face(F, L, "straw", "#E8CF94", "#C2503E", ("sun", "#2A2420", True))
    shirt(F, bd, "#2FA39A", TOP, FLOWERS, "#F7D65A", sleeves="short", skin=L.skin, tucked=False)
    camera(F, bd)
    map_(F)
    shorts(F, bd, "#D9C49A", BOTTOM, skin=L.skin, y1=0.47, cargo=False)
    socks(F, "#FFFFFF", 0.27, "#8FB8D9")
    shoes(F, "sandal", "#7A4F2A", sole="#7A4F2A")
    for s in (-1, 1):
        n = "Foot" + ("R" if s > 0 else "L")
        x = AT[n][0] + s * 0.004
        F.add(loft([(x, 0.035, 0.05), (x, 0.055, 0.0), (x, 0.052, -0.06), (x, 0.045, -0.12), (x, 0.034, -0.165)], [0.034, 0.041, 0.044, 0.043, 0.03], [0.03, 0.036, 0.03, 0.024, 0.014], 16, front=(0, 1, 0)), "#FFFFFF", KNIT, n, 0.95)
        for z in (-0.10, 0.02):
            F.add(ring((x, 0.045, z), (0, 0.15, 1), 0.049, 0.0075, 22, 6, 0.86), "#7A4F2A", PLAIN, n, 0.6)
    hands(F, L.skin)
    crossbag(F, bd, "#8A6B45", 1)


@folk("ped_skater", 0.97, hold="none", stride=1.1)
def skater(F):
    bd = Build(fat=-0.2)
    stance(bd)
    L = Look(skin=FAIR, hair="long", hair_c="#C9A060", nose="small", smile=0.7, beard="stubble", eyes="#5A8A6B", mood=0.2)
    face(F, L, "beanie", "#D94F3D", "#A83428")
    t = tee(F, bd, "#2A2D36", TOP, b=0.2, skin=L.skin, loose=0.10, r1=0.076, y0=0.80, out=0.012)
    F.add(patch(t, [(-0.07, 1.16), (0.07, 1.16), (0.07, 1.05), (-0.07, 1.05)], 6, 5, 0.002), "#F2C14E", CLOTH, body_w, 0.8, 0, ZIGZAG, "#D94F3D")
    trousers(F, bd, "#8A7A55", BOTTOM, r0=0.094, r1=0.076, folds=0.006, cargo=True)
    hands(F, L.skin)
    for s in (1,):
        path, _ = arm_path(s, ARM_U + ARM_F - 0.04, ARM_U + ARM_F - 0.012)
        F.add(loft(path, 0.0365, 0.0365, 16, cap0=0.1, cap1=0.1), "#1C1E24", PLAIN, "ForeR", 0.6)
    tattoo(F, -1)
    shoes(F, "sneaker", "#1F2127", second="#FFFFFF", sole="#FFFFFF")


@folk("ped_courier", hold="none", stride=1.3)
def courier(F):
    bd = Build(broad=0.3)
    stance(bd)
    L = Look(skin=BROWN, hair="buzz", hair_c="#17110E", nose="wide", beard="goatee", smile=0.7, eyes="#2F1D12")
    face(F, L, "helmet", "#2FB5A0")
    jacket(F, bd, "#2FB5A0", TOP, v=1.235, y0=0.835, buttons=0, lapel=0, neck=False, btn=None, pockets=False, flare=0.0, cuffs="#1E7F71")
    collar(F, "#1E7F71", "stand", size=1.1)
    F.add(on_body(bd, [(0.0, 1.25), (0.0, 0.85)], 0.009, 0.0185, 0.004, 20), "#E9EEF0", METAL, body_w, 0.35)
    F.add(on_body(bd, [(-0.16, 1.07), (0.16, 1.07)], 0.035, 0.0155, 0.003, 20), "#E9EEF0", METAL, body_w, 0.35)
    shorts(F, bd, "#262B38", 0, y1=0.44, r1=0.072, skin=L.skin)
    socks(F, "#262B38", 0.21, "#2FB5A0")
    z = surf(bd, 1.08, math.pi)[2]
    F.add(rbox((0, 1.10, z + 0.19), (0.40, 0.42, 0.34), 0.03), "#2FB5A0", CLOTH, "Chest", 0.6, TOP)     # the food box
    F.add(rbox((0, 1.315, z + 0.19), (0.406, 0.03, 0.346), 0.01), "#1E7F71", CLOTH, "Chest", 0.6)
    F.add(rbox((0, 1.10, z + 0.362), (0.30, 0.16, 0.004), 0.002), "#FFFFFF", CLOTH, "Chest", 0.6)
    for k, (x, y, w) in enumerate(((-0.02, 1.135, 0.2), (0.01, 1.105, 0.24), (-0.03, 1.075, 0.16))):
        F.add(rbox((x, y, z + 0.365), (w, 0.014, 0.003), 0.001), "#1E7F71" if k else "#D94F3D", CLOTH, "Chest", 0.6)
    for s in (-1, 1):
        pts, ns = strap_over(bd, s * 0.125, 0.99, s * 0.09, 1.15, s * 0.108, 0.018)
        F.add(ribbon(pts, ns, 0.045, 0.01), "#1E7F71", CLOTH, body_w, 0.85)
    hands(F, L.skin, "#22242A")
    shoes(F, "sneaker", "#22242A", second="#2FB5A0")


@folk("ped_parent", hold="pram", stride=0.8)
def parent(F):
    bd = Build(fat=0.25, fem=1.0, chest=0.9)
    stance(bd)
    L = Look(skin=OLIVE, hair="bun", hair_c="#3A2618", nose="button", smile=0.5, age=0.25, lashes=True, lips="#B5564A", eyes="#5A3A22", mood=0.1)
    h = face(F, L)
    earrings(F, h)
    shirt(F, bd, "#F4EFE4", 0, STRIPES, "#3E5C8A", buttons=None, placket=False, neck="rib", tucked=False)
    jacket(F, bd, "#C98A9A", TOP, v=0.99, y0=0.76, buttons=0, lapel=0.0, open_=0.045, stuff=KNIT, btn=None, neck=False, flare=0.1)
    jeans(F, bd, "#4E6E96", r0=0.086, r1=0.05)
    hands(F, L.skin)
    pram(F)
    shoes(F, "sneaker", "#F4F1EA", second="#C98A9A")


@folk("ped_chef", 1.02, hold="none", stride=1.0)
def chef(F):
    bd = Build(fat=0.95, broad=0.5)
    stance(bd)
    L = Look(skin=WARM, hair="short", hair_c="#241712", nose="long", beard="handlebar", smile=0.8, blush=0.9, cheek=0.9, jaw=0.1, eyes="#5A3A22", brow_t=1.3)
    face(F, L, "toque", "#FFFFFF")
    cook_jacket(F, bd, "#FFFFFF")
    trousers(F, bd, "#33364A", 0, pattern=CHECKS, second="#FFFFFF", r1=0.064)
    apron(F, bd, "#F4F1EA", bib=False, pock=False, out=0.02)
    hands(F, L.skin)
    shoes(F, "dress", "#15161A", sole="#15161A")


def cook_jacket(F, bd, c, slot=0, scarf_="#D93A3A", btn="#26282D"):
    t = torso(bd, 0.80, 0.012, flare=0.06)
    F.add(t, c, CLOTH, body_w, 0.9, slot)
    for s in (-1, 1):
        sleeve(F, s, bd, ARM_U + ARM_F - 0.02, 0.074, 0.05, c, CLOTH, slot, seed=s)
        path, _ = arm_path(s, ARM_U + ARM_F - 0.07, ARM_U + ARM_F - 0.004)
        F.add(loft(path, 0.052, 0.052, 20, cap0=0.2, cap1=0.15), c, CLOTH, arm_w(s), 0.85, slot)
        for y in (1.18, 1.115, 1.05, 0.985):
            button(F, bd, s * 0.05, y, btn, 0.014, 0.0085)
    F.add(on_body(bd, [(0.072, 1.245), (0.076, 1.1), (0.08, 0.82)], 0.004, 0.012, 0.003, 18, 0.06), shade(c, -0.14), CLOTH, body_w, 0.9, slot)
    collar(F, c, "stand", slot=slot)
    if scarf_:
        F.add(ring((0, 1.268, 0.0), (0, 1, -0.12), 0.086, 0.017, 30, 9), scarf_, CLOTH, "Chest", 0.85)
        p = np.array([0, 1.252, -0.10])
        F.add(ball(p, (0.02, 0.018, 0.015), 12, 8), scarf_, CLOTH, "Chest", 0.85)
        for s in (-1, 1):
            F.add(strand([p, p + (s * 0.02, -0.03, -0.012), p + (s * 0.034, -0.075, -0.006)], 0.04, 0.012, 7, 7, tip=0.5), scarf_, CLOTH, "Chest", 0.85)


@folk("ped_mime", hold="none", stride=0.9)
def mime(F):
    bd = Build(fat=-0.2)
    stance(bd)
    L = Look(skin="#FBFAF7", hair="bob", hair_c="#15161A", nose="small", smile=-0.1, lips="#C2263A", brow="#15161A", mood=0.9, blush=0.0, lashes=True, eyes="#26282D")
    h = face(F, L, "beret", "#15161A")
    for s in (-1, 1):       # the tears painted on
        for (dy, w) in ((-0.052, 0.006), (0.05, 0.005)):
            p, n = front_of(h, s * 0.0585, 1.512 + dy, out=0.0)
            F.add(ball(p, (w * 0.7, w * 2.6, 0.0025), 8, 6), "#15161A", CLOTH, "Head", 0.7)
    shirt(F, bd, "#FFFFFF", 0, STRIPES, "#22242A", placket=False, buttons=None, neck="rib", out=0.006)
    for s in (-1, 1):
        pts, ns = strap_over(bd, s * 0.082, 0.93, s * 0.03, 0.93, s * 0.092, 0.010)
        F.add(ribbon(pts, ns, 0.024, 0.005), "#C2263A", CLOTH, body_w, 0.8)
        button(F, bd, s * 0.082, 0.935, "#F2D9A0", 0.018, 0.008, METAL)
    trousers(F, bd, "#1D1F26", 0, r0=0.085, r1=0.058, y1=0.13)
    F.add(ring((0, 1.268, 0.0), (0, 1, -0.12), 0.084, 0.015, 30, 9), "#C2263A", CLOTH, "Chest", 0.85)
    hands(F, L.skin, "#FFFFFF")
    socks(F, "#FFFFFF", 0.16)
    shoes(F, "dress", "#15161A", sole="#15161A")


@folk("client", 0.92, hold="cane", stride=0.6, stoop=0.18)
def client(F):
    bd = Build(fat=0.45, fem=0.6, chest=0.8)
    stance(bd)
    L = Look(skin=PALE, hair="bun", hair_c="#ECEAEE", nose="button", age=0.6, brow="#C9C4C4", smile=0.9, blush=0.8, lips="#C4625F", eyes="#6B8FB5", cheek=0.8, jaw=0.18)
    h = face(F, L, specs=("small", "#C9A24A"))
    shirt(F, bd, "#F6E9DC", 0, buttons=None, placket=False, neck="round")
    pearls(F, bd)
    earrings(F, h, "#FBF5EA", 0.0)
    jacket(F, bd, "#8E7CC3", TOP, v=1.0, y0=0.80, buttons=4, lapel=0.0, stuff=KNIT, neck=False, btn="#F2E3C4", flare=0.08)
    skirt(F, bd, "#5B4E8A", BOTTOM, y1=0.36, flare=0.17, waves=5, pattern=PLAID, second="#8E7CC3")
    tights(F, bd, "#C9A58A", r1=0.039)
    hands(F, L.skin, big=0.94)
    cane(F, 1)
    shoes(F, "slipper", "#C98A9A", sole="#6B3A50")


@folk("karen", hold="phone2", stride=1.0)
def karen(F):
    bd = Build(fat=0.3, fem=1.0, chest=0.9)
    stance(bd)
    L = Look(skin=FAIR, hair="karen", hair_c="#E0B764", nose="long", mood=-1.0, smile=-0.8, age=0.3, lashes=True, lips="#C2263A", brow="#8A6A35", brow_t=1.2, eyes="#4A7FA8", blush=0.7)
    h = face(F, L)
    earrings(F, h, "#E0BC62", 0.022)
    # sunglasses pushed up into the hair
    for s in (-1, 1):
        F.add(ball((s * 0.054, 1.690, -0.146), (0.046, 0.036, 0.010), 16, 9, rot((1, 0, 0), -0.80)), "#1A1C22", EYE, "Head", 0.08)
        F.add(ring((s * 0.054, 1.690, -0.147), (0, 0.72, -0.70), 0.045, 0.0055, 22, 7, 0.82), "#2A2420", PLAIN, "Head", 0.3)
        F.add(loft([(s * 0.10, 1.692, -0.142), (s * 0.165, 1.665, -0.09), (s * 0.18, 1.60, 0.02)], 0.004, 0.005, 7), "#2A2420", PLAIN, "Head", 0.3)
    shirt(F, bd, "#FFFFFF", 0, buttons=None, placket=False, neck="rib")
    jacket(F, bd, "#C2417A", TOP, v=1.02, hanky=None, btn="#E0BC62", buttons=2, flare=0.16)
    trousers(F, bd, "#F4F1EA", 0, r0=0.084, r1=0.046, y1=0.14, folds=0.002)
    hands(F, L.skin, big=0.94)
    phone(F, 1, "#E0BC62")
    handbag(F, -1, "#C98A45", 1.15)
    shoes(F, "heel", "#C2417A", sole="#15110F")


# ------------------------------------------------------------------ and the new ones in town

@folk("ped_girl", 0.68, 1.27, hold="none", stride=1.3)
def girl(F):
    bd = Build(fat=0.1)
    stance(bd)
    L = Look(skin=FAIR, hair="pigtails", hair_c="#B5612E", nose="button", smile=1.0, eye=1.14, jaw=0.14, cheek=0.8, freckles=True, mood=0.4, blush=0.7, eyes="#4C8A5A", lashes=True)
    face(F, L)
    shirt(F, bd, "#FFFFFF", 0, sleeves="short", skin=L.skin, neck="round", buttons=None)
    skirt(F, bd, "#D94F5C", TOP, y1=0.50, flare=0.42, waves=7, waist=1.0, pattern=DOTS, second="#FFFFFF")
    for s in (-1, 1):
        pts, ns = strap_over(bd, s * 0.07, 0.99, s * 0.05, 0.99, s * 0.088, 0.010)
        F.add(ribbon(pts, ns, 0.03, 0.005), "#D94F5C", CLOTH, body_w, 0.9, TOP)
    backpack(F, bd, "#4E9BC9", second="#F2C14E", big=0.95)
    for s in (-1, 1):
        bare_leg(F, s, 0.62, L.skin)
    socks(F, "#FFFFFF", 0.28, "#D94F5C")
    hands(F, L.skin, big=1.05)
    shoes(F, "dress", "#B3263A", sole="#2A2420")


@folk("ped_student", hold="none", stride=1.1)
def student(F):
    bd = Build(fat=-0.1)
    stance(bd)
    L = Look(skin=OLIVE, hair="curly", hair_c="#2A1A12", nose="long", smile=0.4, eyes="#4A3018", mood=0.2)
    face(F, L, "headphones", "#D94F3D", specs=("square", "#22242A"))
    hoodie(F, bd, "#8A9AA8", TOP)
    backpack(F, bd, "#33475E", second="#C98A45")
    jeans(F, bd, "#2F3F57", r0=0.084, r1=0.054)
    hands(F, L.skin)
    shoes(F, "sneaker", "#F4F1EA", second="#33475E")


@folk("ped_punk", hold="none", stride=1.0)
def punk(F):
    bd = Build(fem=0.6, chest=0.3)
    stance(bd)
    L = Look(skin=PALE, hair="mohawk", hair_c="#2FB56B", nose="small", smile=-0.1, mood=-0.6, lashes=True, lips="#5A2A3A", brow="#241712", eyes="#6B8F6B")
    h = face(F, L)
    earrings(F, h, "#C9CED4", 0.016)
    p, _ = front_of(h, 0.016, 1.444, out=0.002)
    F.add(ring(p, (1, 0.2, 0.3), 0.007, 0.0016, 12, 5), "#C9CED4", METAL, "Head", 0.2)
    t = tee(F, bd, "#F4F1EA", 0, ZIGZAG, "#22242A", b=0.1)
    jacket(F, bd, "#22242A", 0, v=1.0, y0=0.90, buttons=0, lapel=0.062, open_=0.035, stuff=PLAIN, btn=None, flare=0.0, rough=0.36)
    for s in (-1, 1):
        for k in range(4):
            y = 1.232 - 0.004 * k
            a = ang(bd, y, s * (0.10 + 0.017 * k), 0.014)
            F.add(ball(surf(bd, y, a, 0.024), 0.0062, 8, 5), "#C9CED4", METAL, "Chest", 0.25)
    jeans(F, bd, "#7A2E3A", 0, r0=0.078, r1=0.046)
    belt(F, torso(bd, 0.86, 0.012), "#15161A", "#C9CED4")
    F.add(loft(bezier([(0.10, 0.89, -0.115), (0.15, 0.78, -0.10), (0.17, 0.87, 0.02)], 14), 0.0045, 0.0045, 7), "#C9CED4", METAL, "Hips", 0.25)
    hands(F, L.skin)
    shoes(F, "boot", "#1C1D22", sole="#111215", lace="#D94F3D")


@folk("ped_grandpa", 0.96, hold="cane", stride=0.6, stoop=0.24)
def grandpa(F):
    bd = Build(fat=0.5)
    stance(bd)
    L = Look(skin=FAIR, hair="sides", hair_c="#D8D6DA", nose="hook", beard="moustache", age=0.7, brow="#C9C6CA", brow_t=1.6, smile=0.5, eyes="#5C7FA3", blush=0.7, ear=1.25)
    face(F, L, "boater" if False else "fedora", "#6B6148", "#3A3226", ("small", "#C9A24A"))
    shirt(F, bd, "#EDE3CD", 0, PLAID, "#B98554")
    bowtie(F, "#8A3A3A")
    jacket(F, bd, "#7A8A5A", TOP, v=1.06, y0=0.81, buttons=4, lapel=0.0, stuff=KNIT, neck=False, btn="#5A3B26", flare=0.05)
    trousers(F, bd, "#7D6B52", BOTTOM, r0=0.09, r1=0.062, waist=0.96)
    hands(F, L.skin)
    cane(F, 1)
    shoes(F, "dress", "#5A3420", sole="#2A2420")


@folk("ped_lady", hold="bag", stride=0.85)
def lady(F):
    bd = Build(fem=1.0, chest=1.0)
    stance(bd)
    L = Look(skin=DARK, hair="long", hair_c="#1A1210", nose="button", smile=0.8, lashes=True, lips="#C2263A", eyes="#3B2415", brow="#150E0C")
    h = face(F, L, "sunhat", "#F2E3C4", "#D94F5C")
    earrings(F, h, "#E0BC62", 0.024)
    tee(F, bd, "#F2B63D", TOP, FLOWERS, "#FFFFFF", b=0.055, skin=L.skin, neck=None, y0=0.9)
    skirt(F, bd, "#F2B63D", TOP, y1=0.40, flare=0.38, waves=7, pattern=FLOWERS, second="#FFFFFF")
    belt(F, torso(bd, 0.9, 0.012, folds=0), "#FFFFFF", "#E0BC62", y=0.955, h=0.03, bone="body")
    for s in (-1, 1):
        bare_leg(F, s, 0.6, L.skin, r1=0.034)
    hands(F, L.skin, big=0.93)
    handbag(F, -1, "#FFFFFF", 1.0)
    shoes(F, "heel", "#D94F5C")


@folk("ped_office", hold="coffee", stride=1.05)
def office(F):
    bd = Build(fem=1.0, chest=0.7)
    stance(bd)
    L = Look(skin=WARM, hair="bob", hair_c="#241712", nose="small", smile=0.4, lashes=True, lips="#B5564A", eyes="#3B2415")
    face(F, L, specs=("square", "#7A2E3A"))
    shirt(F, bd, "#F6E9DC", 0, buttons=None)
    jacket(F, bd, "#5A6472", TOP, v=1.03, btn="#26282D", flare=0.14)
    skirt(F, bd, "#4A5361", TOP, y1=0.47, flare=0.03, waves=0, out=0.012)
    tights(F, bd, "#33302F", r1=0.036)
    lanyard(F, bd, "#2F9BB5", out=0.018)
    hands(F, L.skin, big=0.93)
    cup(F, 1)
    crossbag(F, bd, "#7A4F2A", -1)
    shoes(F, "heel", "#22242A")


def officer(F, bd, L, hat="peaked"):
    stance(bd)
    face(F, L, hat, "#26334F", "#15161A")
    shirt(F, bd, "#A9C3DE", 0, sleeves="short", skin=L.skin, pock=True, buttons="#F2D9A0")
    pocket(F, bd, 0.075, 1.15, 0.07, 0.078, "#A9C3DE", 0.004)
    tie(F, bd, "#26334F", NONE)
    a = ang(bd, 1.165, 0.075)
    F.add(disc(surf(bd, 1.165, a, 0.012), nrm(bd, 1.165, a), 0.022, 0.007, 6), "#E8C24A", METAL, "Chest", 0.25)
    for s in (-1, 1):      # epaulettes
        F.add(rbox((s * 0.135, 1.256, 0.0), (0.075, 0.010, 0.045), 0.004, rot((0, 0, 1), -s * 0.35)), "#26334F", CLOTH, "Chest", 0.7)
    trousers(F, bd, "#26334F", 0, crease=0.004, stripe="#15161A")
    belt(F, torso(bd, 0.86, 0.01), "#15161A", "#C9CED4", h=0.045)
    for (x, w, h, d, c) in ((0.13, 0.05, 0.10, 0.045, "#15161A"), (-0.125, 0.05, 0.075, 0.04, "#22242A"), (-0.07, 0.035, 0.06, 0.03, "#15161A")):
        a = ang(bd, 0.89, x, 0.02)
        F.add(rbox(surf(bd, 0.885, a, 0.032), (w, h, d), 0.01, rot((0, 1, 0), -a)), c, PLAIN, "Hips", 0.45)
    p = surf(bd, 0.93, ang(bd, 0.93, -0.125, 0.02), 0.032)
    F.add(loft([p, p + (0, 0.07, 0)], 0.0045, 0.0045, 7), "#15161A", PLAIN, "Hips", 0.5)
    hands(F, L.skin)
    watch(F, -1)
    shoes(F, "dress", "#15161A", sole="#15161A")


@folk("ped_police", 1.03, hold="none", stride=0.9)
def police(F):
    officer(F, Build(fat=0.35, broad=0.9), Look(skin=BROWN, hair="buzz", hair_c="#17110E", nose="wide", beard="moustache", mood=-0.2, smile=0.2, chin=0.7, eyes="#2F1D12", jaw=0.14))


@folk("ped_officer", 1.0, hold="none", stride=0.9)
def bare_officer(F):
    """One who has handed in her cap."""
    officer(F, Build(fat=-0.1, fem=0.8, chest=0.5), Look(skin=FAIR, hair="pony", hair_c="#A8502E", nose="button", smile=-0.5, mood=0.9, lashes=True, lips="#B8624E", freckles=True, eyes="#4C8A5A"), None)


@folk("ped_sarge", 1.02, hold="none", stride=0.8)
def sarge(F):
    """Sergeant Sprinkles. Nobody has seen him without one."""
    officer(F, Build(fat=1.35, broad=1.3), Look(skin=PALE, hair="sides", hair_c="#8A6A4A", nose="wide", beard="moustache", smile=-0.3, mood=0.8, cheek=1.0, blush=1.0, chin=0.7, eyes="#4A6B8A", jaw=0.03, wide=1.05, brow_t=1.4), None)


@folk("ped_fire", 1.04, hold="none", stride=0.95)
def firefighter(F):
    bd = Build(fat=0.3, broad=1.0)
    stance(bd)
    L = Look(skin=FAIR, hair="short", hair_c="#7A3A1E", nose="wide", beard="full", smile=0.6, eyes="#4C8A5A", chin=0.6, jaw=0.14)
    face(F, L, "firehat", "#C9302C")
    jacket(F, bd, "#C9A34A", 0, v=1.24, y0=0.70, buttons=0, lapel=0, neck=False, btn=None, pockets=False, long_=True, flare=0.10, cuffs="#26282D")
    collar(F, "#26282D", "stand", size=1.2)
    for y in (1.09, 0.78):
        pts = [surf(bd, y, a, 0.018, 0.10) for a in np.linspace(0, 2 * math.pi, 44)]
        ns = [nrm(bd, y, a, 0.10) for a in np.linspace(0, 2 * math.pi, 44)]
        for (dy, w, c) in ((0, 0.05, "#D8F25A"), (0, 0.022, "#E9EEF0")):
            F.add(ribbon([p + n * (0.001 if w < 0.03 else 0) for p, n in zip(pts, ns)], ns, w, 0.003), c, METAL if w < 0.03 else CLOTH, coat_w, 0.4)
    for y in (1.18, 1.03, 0.92, 0.82):
        F.add(rbox(surf(bd, y, 0, 0.022, 0.10), (0.055, 0.016, 0.010), 0.004), "#9AA3AB", METAL, coat_w, 0.3)
    trousers(F, bd, "#C9A34A", 0, r0=0.10, r1=0.078)
    for s in (-1, 1):
        n_ = "Shin" + ("R" if s > 0 else "L")
        F.add(loft([(s * 0.097, 0.24, 0.012), (s * 0.0965, 0.28, 0.012)], 0.0815, 0.085, 22, cap0=0.05, cap1=0.05), "#D8F25A", CLOTH, n_, 0.4)
    hands(F, L.skin, "#4A3A2A", big=1.1)
    shoes(F, "boot", "#1C1D22", sole="#C9302C")


@folk("ped_doctor", hold="clipboard", stride=1.0)
def doctor(F):
    bd = Build(fem=0.8, chest=0.6)
    stance(bd)
    L = Look(skin=TAN, hair="pony", hair_c="#1E1512", nose="button", smile=0.6, lashes=True, lips="#A8524A", eyes="#3B2415")
    face(F, L, specs=("round", "#22242A"))
    shirt(F, bd, "#5FB5B0", TOP, placket=False, buttons=None, neck="rib", tucked=False)
    trousers(F, bd, "#5FB5B0", TOP, r0=0.088, r1=0.066)
    jacket(F, bd, "#FFFFFF", 0, v=0.98, y0=0.52, buttons=0, lapel=0.045, open_=0.04, long_=True, btn="#FFFFFF", flare=0.09, badge="#2F9BB5")
    pts = bezier([(-0.07, 1.10, -0.15), (-0.10, 1.262, -0.06), (-0.085, 1.31, 0.05), (0, 1.32, 0.10), (0.085, 1.31, 0.05), (0.10, 1.262, -0.06), (0.06, 1.05, -0.155)], 26)
    F.add(loft(pts, 0.006, 0.006, 8), "#26282D", PLAIN, "Chest", 0.45)
    F.add(disc(pts[-1] + (0, -0.012, 0), (0, 0, -1), 0.017, 0.010, 16), "#C9CED4", METAL, "Chest", 0.25)
    hands(F, L.skin, big=0.95)
    clipboard(F, -1)
    shoes(F, "sneaker", "#FFFFFF", second="#5FB5B0")


@folk("ped_pilot", 1.02, hold="none", stride=1.0)
def pilot(F):
    bd = Build(broad=0.6)
    stance(bd)
    L = Look(skin=WARM, hair="side", hair_c="#6B6460", nose="long", smile=0.6, chin=0.9, jaw=0.16, eyes="#4A6B8A", age=0.2)
    face(F, L, "pilot", "#1D2740", "#E8C24A", ("sun", "#C9A24A", True))
    shirt(F, bd, "#FFFFFF", 0, buttons=None)
    tie(F, bd, "#15161A", NONE)
    jacket(F, bd, "#1D2740", 0, v=1.05, buttons=3, btn="#E8C24A")
    for s in (-1, 1):
        for k in range(4):
            path, _ = arm_path(s, ARM_U + ARM_F - 0.095 + 0.018 * k, ARM_U + ARM_F - 0.088 + 0.018 * k, 0.004)
            F.add(loft(path, 0.0565, 0.0565, 20, cap0=0.05, cap1=0.05), "#E8C24A", METAL, arm_w(s), 0.35)
    a = ang(bd, 1.16, 0.09, 0.014)
    p = surf(bd, 1.16, a, 0.02)
    for s in (-1, 1):
        F.add(strand([p, p + (s * 0.02, 0.006, 0.0), p + (s * 0.042, 0.010, 0.006)], 0.018, 0.006, 6, 7, root=1.0, tip=0.3), "#E8C24A", METAL, "Chest", 0.25)
    trousers(F, bd, "#1D2740", 0, crease=0.004)
    hands(F, L.skin)
    watch(F, -1, "#C9CED4", "#22242A")
    shoes(F, "dress", "#15161A", sole="#15161A")


@folk("ped_steward", hold="none", stride=1.0)
def steward(F):
    bd = Build(fem=1.0, chest=0.7)
    stance(bd)
    L = Look(skin=FAIR, hair="bun", hair_c="#C9954A", nose="small", smile=1.0, lashes=True, lips="#C2263A", eyes="#4A7FA8")
    h = face(F, L)
    earrings(F, h, "#FBF5EA", 0.0)
    F.add(tilted(rbox((0.03, 1.702, -0.03), (0.15, 0.055, 0.20), 0.02), rot((0, 0, 1), -0.2), HEAD_C), "#1F5C7A", CLOTH, "Head", 0.8)
    shirt(F, bd, "#FFFFFF", 0, buttons=None)
    jacket(F, bd, "#1F5C7A", 0, v=1.08, buttons=3, btn="#E8C24A", flare=0.16)
    F.add(ring((0, 1.27, 0.0), (0, 1, -0.1), 0.083, 0.014, 30, 9), "#F2C14E", CLOTH, "Chest", 0.6)
    p = np.array([0.04, 1.262, -0.088])
    for k in (-0.4, 0.25):
        F.add(strand([p, p + (0.03 + k * 0.02, -0.02, -0.014), p + (0.045 + k * 0.05, -0.07, -0.01)], 0.036, 0.009, 7, 7, tip=0.6), "#F2C14E", CLOTH, "Chest", 0.6)
    skirt(F, bd, "#1F5C7A", 0, y1=0.47, flare=0.03, waves=0, out=0.012)
    tights(F, bd, "#B98A6E", r1=0.036)
    hands(F, L.skin, big=0.93)
    shoes(F, "heel", "#1F5C7A")


@folk("ped_barista", hold="none", stride=1.0)
def barista(F):
    bd = Build(broad=0.2)
    stance(bd)
    L = Look(skin=FAIR, hair="topknot", hair_c="#7A4A28", nose="long", beard="full", smile=0.7, eyes="#5A8A6B")
    face(F, L)
    shirt(F, bd, "#C9D3DB", TOP, PLAID, "#5B7299", sleeves="rolled", skin=L.skin)
    apron(F, bd, "#4A3426", stripe="#C98A45")
    jeans(F, bd, "#2A3140", 0, r0=0.084, r1=0.056, cuff="#5B6B82")
    tattoo(F, 1, "#35506E")
    hands(F, L.skin)
    shoes(F, "boot", "#7A4F2A", sole="#2A2420")


@folk("ped_waiter", hold="none", stride=1.05)
def waiter(F):
    bd = Build()
    stance(bd)
    L = Look(skin=OLIVE, hair="quiff", hair_c="#1E1512", nose="hook", beard="stubble", smile=0.4, mood=0.3, eyes="#3B2415", chin=0.5)
    face(F, L)
    shirt(F, bd, "#FFFFFF", 0)
    bowtie(F, "#15161A")
    jacket(F, bd, "#22242A", 0, v=1.09, y0=0.87, buttons=3, lapel=0.0, sleeves=False, neck=False, btn="#C9CED4", flare=0.0, pockets=True)
    trousers(F, bd, "#1D1F26", 0, crease=0.004)
    apron(F, bd, "#FFFFFF", bib=False, pock=False, y1=0.46, out=0.02)
    hands(F, L.skin)
    path, _ = arm_path(-1, ARM_U + 0.09, ARM_U + 0.16)
    F.add(loft(path, 0.056, 0.05, 18, cap0=0.1, cap1=0.1), "#FFFFFF", CLOTH, "ForeL", 0.95)
    shoes(F, "dress", "#15161A", sole="#15161A")


@folk("ped_clerk", hold="none", stride=1.0)
def clerk(F):
    bd = Build(fat=0.6, fem=0.9, chest=0.9)
    stance(bd)
    L = Look(skin=BROWN, hair="afro", hair_c="#1A1210", nose="wide", smile=1.0, lashes=True, lips="#A8323A", eyes="#2F1D12", cheek=0.8, jaw=0.14)
    h = face(F, L)
    earrings(F, h, "#F2C14E", 0.022)
    tee(F, bd, "#F4EFE4", TOP, STRIPES, "#D94F5C", b=0.2, skin=L.skin)
    apron(F, bd, "#3E8A5A", 0.5)
    a = ang(bd, 1.13, 0.05)
    F.add(rbox(surf(bd, 1.13, a, 0.018), (0.055, 0.022, 0.005), 0.002), "#FFFFFF", PLAIN, "Chest", 0.4)
    jeans(F, bd, "#3B5F8A", r0=0.09, r1=0.058)
    hands(F, L.skin)
    shoes(F, "sneaker", "#D94F5C", second="#FFFFFF")


@folk("ped_hair", hold="none", stride=1.0)
def hairdresser(F):
    bd = Build(fat=-0.2, fem=0.3)
    stance(bd)
    L = Look(skin=FAIR, hair="quiff", hair_c="#E89AB5", nose="small", smile=0.7, beard="goatee", brow="#5A3A2E", mood=0.4, eyes="#4A7FA8")
    h = face(F, L)
    earrings(F, h, "#E0BC62", 0.0)
    shirt(F, bd, "#22242A", 0, DOTS, "#F4F1EA", sleeves="rolled", skin=L.skin)
    jeans(F, bd, "#22242A", 0, r0=0.078, r1=0.046)
    belt(F, torso(bd, 0.86, 0.012), "#7A4F2A", h=0.04)
    a = ang(bd, 0.86, 0.12, 0.02)
    p = surf(bd, 0.86, a, 0.026)
    F.add(rbox(p, (0.085, 0.10, 0.03), 0.01, rot((0, 1, 0), -a)), "#7A4F2A", PLAIN, "Hips", 0.6)
    for k in (-0.022, 0.0, 0.022):     # scissors and combs in it
        F.add(loft([p + (k, 0.03, 0), p + (k, 0.085, 0)], 0.005, 0.004, 7), "#C9CED4" if k else "#D94F5C", METAL if k else PLAIN, "Hips", 0.3)
    F.add(ring(p + (-0.022, 0.098, 0), (0, 0, 1), 0.013, 0.003, 14, 6), "#C9CED4", METAL, "Hips", 0.25)
    hands(F, L.skin)
    shoes(F, "dress", "#E89AB5", sole="#22242A")


@folk("ped_mechanic", 1.02, hold="none", stride=1.0)
def mechanic(F):
    bd = Build(fat=0.3, broad=0.8)
    stance(bd)
    L = Look(skin=OLIVE, hair="short", hair_c="#2A1C14", nose="wide", beard="stubble", smile=0.6, eyes="#4A3018", chin=0.5, brow_t=1.3)
    h = face(F, L, "cap", "#33475E", "#C9302C")
    t = torso(bd, 0.80, 0.012, folds=0.004)
    F.add(t, "#3E5C8A", CLOTH, body_w, 0.92, TOP)
    for s in (-1, 1):
        sleeve(F, s, bd, ARM_U + 0.03, 0.076, 0.062, "#3E5C8A", CLOTH, TOP, seed=s, folds=0.006)
        bare_arm(F, s, ARM_U, L.skin)
        pocket(F, bd, s * 0.078, 1.15, 0.078, 0.085, "#3E5C8A", 0.012, "#3E5C8A", CLOTH, TOP)
    collar(F, "#3E5C8A", "shirt", slot=TOP)
    F.add(on_body(bd, [(0.0, 1.25), (0.0, 0.80)], 0.010, 0.0145, 0.004, 22), "#C9CED4", METAL, body_w, 0.35)
    trousers(F, bd, "#3E5C8A", TOP, r0=0.094, r1=0.068, folds=0.006, fly=False, waist=0.95)
    a = ang(bd, 1.165, -0.078, 0.012)
    F.add(ball(surf(bd, 1.175, a, 0.021), (0.034, 0.014, 0.004), 16, 7), "#FFFFFF", CLOTH, "Chest", 0.8)
    # a rag, and honest dirt
    p = surf(bd, 0.86, math.pi - ang(bd, 0.86, 0.09), 0.02)
    F.add(strand([p + (0, 0.05, 0), p + (0.01, 0.0, 0.016), p + (0.0, -0.10, 0.014), p + (0.012, -0.16, 0.01)], 0.08, 0.014, 9, 8, front=(0, 0, 1), tip=0.8), "#C9302C", CLOTH, "Hips", 0.95)
    q, n = front_of(h, 0.085, 1.45, out=0.0)
    F.add(ball(q, (0.018, 0.007, 0.002), 10, 6, rot((0, 0, 1), 0.5)), "#4A3A30", SKIN, "Head", 0.8)
    hands(F, L.skin, "#4A4E55", big=1.08)
    shoes(F, "boot", "#33302F", sole="#111215")


@folk("ped_drill", 1.0, hold="none", stride=0.9)
def drill_guy(F):
    bd = Build(fat=0.95, broad=0.3)
    stance(bd)
    L = Look(skin=FAIR, hair="sides", hair_c="#6B4A2E", nose="wide", beard="stubble", smile=1.0, mood=0.5, eyes="#4A6B8A", cheek=0.8, jaw=0.1, brow_t=1.2, eye=1.08, blush=0.6)
    face(F, L, "headphones", "#F7C531", specs=("square", "#C9302C"))
    tee(F, bd, "#F1EBDD", TOP, STRIPES, "#C9504A", b=0.06, skin=L.skin, r1=0.072)
    dungarees(F, bd, "#4C6E8F")
    hands(F, L.skin, big=1.08)
    watch(F, -1, "#22242A", "#F4F1EA")
    shoes(F, "slipper", "#B0413E", sole="#2A2024")


@folk("ped_teacher", hold="none", stride=0.95)
def teacher(F):
    bd = Build(fat=0.2, fem=0.9, chest=0.7)
    stance(bd)
    L = Look(skin=PALE, hair="wavy", hair_c="#8A3A1E", nose="long", smile=0.6, lashes=True, lips="#B5564A", eyes="#4C8A5A", freckles=True)
    face(F, L, specs=("round", "#8A5A32"))
    jumper(F, bd, "#C9883A", TOP, ZIGZAG, "#F4EFE4", neck="roll")
    skirt(F, bd, "#3E6B5A", BOTTOM, y1=0.34, flare=0.24, waves=0, pleats=22, pattern=PLAID, second="#C9883A")
    tights(F, bd, "#5A2E2E", r1=0.038)
    hands(F, L.skin, big=0.95)
    shoes(F, "dress", "#5A3420", sole="#2A2420")


@folk("ped_guard", 1.05, hold="none", stride=0.85)
def guard(F):
    bd = Build(fat=0.6, broad=1.0)
    stance(bd)
    L = Look(skin=DARK, hair="bald", nose="wide", beard="goatee", hair_c="#15100E", mood=-0.4, smile=0.0, chin=0.8, jaw=0.1, eyes="#2A1A10")
    face(F, L)
    p = np.array([0.168, 1.49, 0.0])
    F.add(ball(p + (0.012, 0, 0), 0.011, 10, 7), "#22242A", PLAIN, "Head", 0.4)
    F.add(loft(bezier([p + (0.01, -0.01, 0.01), p + (0.0, -0.09, 0.04), p + (-0.04, -0.17, 0.05), p + (-0.06, -0.23, 0.06)], 18), 0.0032, 0.0032, 6, bulge=lambda k, a: 0.0012 * math.sin(k * 2.4)), "#E9EEF0", PLAIN, "Head", 0.4)
    shirt(F, bd, "#FFFFFF", 0, buttons=None)
    tie(F, bd, "#22242A", NONE)
    jacket(F, bd, "#2B2E37", 0, v=1.02, badge="#E8C24A")
    trousers(F, bd, "#2B2E37", 0, crease=0.004)
    hands(F, L.skin, big=1.1)
    shoes(F, "dress", "#15161A", sole="#15161A")


@folk("ped_farmer", 1.0, hold="none", stride=0.9)
def farmer(F):
    bd = Build(fat=0.6, broad=0.6)
    stance(bd)
    L = Look(skin="#D99A72", hair="short", hair_c="#B9843F", nose="wide", beard="long", smile=0.7, blush=0.9, eyes="#6FA3C7", brow_t=1.4)
    face(F, L, "straw", "#D9B870", "#7A4F2A")
    shirt(F, bd, "#B8433A", TOP, PLAID, "#F4EFE4", sleeves="rolled", skin=L.skin)
    dungarees(F, bd, "#3F5F86")
    hands(F, L.skin, big=1.08)
    shoes(F, "boot", "#4E7A3A", sole="#2A3A22")


@folk("ped_fisher", hold="none", stride=0.85)
def fisher(F):
    bd = Build(fat=0.55, broad=0.4)
    stance(bd)
    L = Look(skin="#D9A07A", hair="short", hair_c="#C9C6CA", nose="wide", beard="full", smile=0.5, age=0.4, blush=0.8, eyes="#5C8FA3", brow_t=1.5)
    face(F, L, "bucket", "#F2C230", "#D9A51E")
    jumper(F, bd, "#2F4468", 0, neck="roll")
    jacket(F, bd, "#F2C230", 0, v=1.02, y0=0.62, buttons=0, lapel=0, open_=0.03, long_=True, stuff=PLAIN, btn=None, neck=True, flare=0.10, rough=0.4, out=0.027)
    trousers(F, bd, "#33475E", 0, r0=0.09, r1=0.074)
    hands(F, L.skin)
    shoes(F, "boot", "#2F6B4F", sole="#E9DCC2")


@folk("ped_beach", hold="none", stride=0.8)
def beach(F):
    bd = Build(fat=-0.1, broad=0.9)
    stance(bd)
    L = Look(skin=TAN, hair="quiff", hair_c="#E0C27A", nose="small", smile=1.0, chin=0.7, brow="#8A6A35", eyes="#4A8AA8", jaw=0.16)
    face(F, L, specs=("sun", "#F4F1EA", True))
    shirt(F, bd, "#F25C5C", TOP, FLOWERS, "#FFE7A8", sleeves="short", skin=L.skin, tucked=False)
    shorts(F, bd, "#2F9BC9", BOTTOM, pattern=STRIPES, second="#FFFFFF", skin=L.skin, y1=0.52)
    # a towel round the neck
    pts = bezier([(-0.085, 0.98, -0.155), (-0.09, 1.2, -0.13), (-0.105, 1.31, -0.02), (0, 1.325, 0.10), (0.105, 1.31, -0.02), (0.09, 1.2, -0.13), (0.085, 0.94, -0.16)], 24)
    F.add(loft(pts, 0.042, 0.013, 12, front=(0, 0, -1)), "#FFFFFF", KNIT, "Chest", 1.0, 0, STRIPES, "#2F9BC9")
    hands(F, L.skin)
    shoes(F, "sandal", "#2F9BC9", sole="#2F9BC9")
    for s in (-1, 1):
        n = "Foot" + ("R" if s > 0 else "L")
        x = AT[n][0] + s * 0.004
        F.add(loft([(x, 0.035, 0.05), (x, 0.055, 0.0), (x, 0.048, -0.06), (x, 0.038, -0.12), (x, 0.03, -0.150)], [0.031, 0.036, 0.040, 0.041, 0.034], [0.03, 0.034, 0.026, 0.018, 0.012], 16, front=(0, 1, 0)), L.skin, SKIN, n, 0.6)
        for k in range(5):
            t = x + s * (-0.028 + 0.0145 * k)
            F.add(ball((t, 0.031, -0.158 + 0.009 * k), (0.0098 if k else 0.013, 0.009, 0.017), 9, 6), L.skin, SKIN, n, 0.6)
        F.add(loft(bezier([(x - 0.04, 0.03, -0.05), (x - 0.01, 0.068, -0.09), (x - 0.008, 0.045, -0.135)], 9), 0.005, 0.005, 7), "#F4F1EA", PLAIN, n, 0.6)
        F.add(loft(bezier([(x + 0.04, 0.03, -0.05), (x + 0.006, 0.068, -0.09), (x - 0.008, 0.045, -0.135)], 9), 0.005, 0.005, 7), "#F4F1EA", PLAIN, n, 0.6)


@folk("ped_biker", 1.05, hold="none", stride=0.95)
def biker(F):
    bd = Build(fat=0.9, broad=1.0)
    stance(bd)
    L = Look(skin=FAIR, hair="bald", hair_c="#7A5A3A", nose="wide", beard="long", mood=-0.5, smile=0.1, blush=0.8, jaw=0.08, eyes="#5C7FA3", brow_t=1.5)
    h = face(F, L)
    dome(L, 0.010, 0.34, F, "#C9302C", CLOTH, 0.9, pattern=DOTS, second="#FFFFFF")
    p = HEAD_C + (0, 0.07, 0.18)
    F.add(ball(p, (0.02, 0.016, 0.014), 10, 7), "#C9302C", CLOTH, "Head", 0.9)
    for s in (-1, 1):
        F.add(strand([p, p + (s * 0.02, -0.03, 0.02), p + (s * 0.03, -0.10, 0.02)], 0.04, 0.01, 7, 7, front=(0, 0, 1), tip=0.6), "#C9302C", CLOTH, "Head", 0.9, 0, DOTS, "#FFFFFF")
    tee(F, bd, "#26282D", 0, b=0.14, skin=L.skin, y0=0.83)
    jacket(F, bd, "#3A2A22", 0, v=1.0, y0=0.84, buttons=0, lapel=0.05, open_=0.07, stuff=PLAIN, btn=None, sleeves=False, flare=0.0, rough=0.42)
    tattoo(F, 1)
    tattoo(F, -1, "#5A2E2E")
    jeans(F, bd, "#2F3F57", 0, r0=0.098, r1=0.066)
    belt(F, torso(bd, 0.86, 0.012), "#15161A", "#C9CED4", h=0.042)
    hands(F, L.skin, "#22242A", big=1.12)
    shoes(F, "boot", "#1C1D22", sole="#111215")


@folk("ped_nun", 0.97, hold="none", stride=0.7)
def vicar(F):
    bd = Build(fat=0.7)
    stance(bd)
    L = Look(skin=FAIR, hair="sides", hair_c="#8A7A68", nose="button", smile=1.0, blush=1.0, cheek=1.0, jaw=0.1, age=0.3, eyes="#6B8FB5")
    face(F, L, specs=("small", "#C9A24A"))
    shirt(F, bd, "#1D1F26", 0, neck="stand", buttons="#1D1F26")
    F.add(rbox((0, 1.283, -0.079), (0.036, 0.026, 0.006), 0.002), "#FFFFFF", CLOTH, "Chest", 0.8)
    jacket(F, bd, "#2A2C34", 0, v=1.1, y0=0.22, buttons=6, lapel=0, long_=True, flare=0.12, btn="#2A2C34", pockets=False, neck=False)
    F.add(loft(bezier([(-0.075, 1.25, -0.08), (-0.05, 1.05, -0.2), (0, 1.0, -0.215), (0.05, 1.05, -0.2), (0.075, 1.25, -0.08)], 18), 0.003, 0.003, 6), "#E0BC62", METAL, "Chest", 0.3)
    F.add(rbox((0, 1.02, -0.232), (0.012, 0.07, 0.010), 0.003), "#E0BC62", METAL, "Chest", 0.3)
    F.add(rbox((0, 1.036, -0.232), (0.045, 0.012, 0.010), 0.003), "#E0BC62", METAL, "Chest", 0.3)
    tights(F, bd, "#1D1F26", r1=0.045)
    hands(F, L.skin)
    shoes(F, "dress", "#15161A", sole="#15161A")


@folk("ped_mayor", 1.0, hold="none", stride=0.85)
def mayor(F):
    bd = Build(fat=1.0, broad=0.4)
    stance(bd)
    L = Look(skin=FAIR, hair="sides", hair_c="#C9C6CA", nose="wide", beard="handlebar", smile=0.8, blush=1.0, cheek=1.0, jaw=0.05, eyes="#5C7FA3", brow="#8A8480", brow_t=1.4)
    face(F, L, "bowler", "#26282D", "#7A2E3A")
    shirt(F, bd, "#FFFFFF", 0, buttons=None)
    bowtie(F, "#B3263A", pattern=DOTS, second="#FFFFFF")
    jacket(F, bd, "#4A3A5A", 0, v=1.0, buttons=2, btn="#E8C24A", flare=0.16, hanky="#B3263A")
    pts = bezier([(-0.135, 1.235, -0.075), (-0.15, 1.0, -0.26), (0, 0.98, -0.30), (0.15, 1.0, -0.26), (0.135, 1.235, -0.075)], 26)
    F.add(loft(pts, 0.012, 0.007, 9, bulge=lambda k, a: 0.004 * (k % 2)), "#E8C24A", METAL, "Chest", 0.25)
    F.add(disc((0, 1.03, -0.268), (0, 0.15, -1), 0.036, 0.012, 24), "#E8C24A", METAL, "Chest", 0.25)
    F.add(ball((0, 1.031, -0.276), (0.018, 0.018, 0.006), 12, 7), "#B3263A", EYE, "Chest", 0.1)
    trousers(F, bd, "#5B5F6B", 0, pattern=PINS, second="#8A8F9A", r0=0.098, r1=0.064)
    hands(F, L.skin)
    cane(F, 1, "#15161A")
    shoes(F, "dress", "#15161A", sole="#15161A")


@folk("ped_driver", 1.0, hold="none", stride=0.95)
def bus_driver(F):
    bd = Build(fat=0.6, broad=0.3)
    stance(bd)
    L = Look(skin=OLIVE, hair="short", hair_c="#4A4240", nose="hook", beard="moustache", smile=0.3, mood=-0.3, eyes="#4A3018", brow_t=1.5)
    face(F, L, "conductor", "#2F4468", "#E8C24A")
    shirt(F, bd, "#DCE6EE", 0, sleeves="short", skin=L.skin, pock=True)
    tie(F, bd, "#2F4468", STRIPES, "#E8C24A")
    trousers(F, bd, "#2F4468", 0, crease=0.004)
    jacket(F, bd, "#3E5C8A", 0, v=1.0, y0=0.86, buttons=3, lapel=0.0, sleeves=False, neck=False, stuff=KNIT, btn="#E8C24A", flare=0.0, pockets=False)
    hands(F, L.skin)
    watch(F, -1)
    shoes(F, "dress", "#15161A", sole="#15161A")

# ------------------------------------------------------------------ up in the snow

def goggles(F, L, frame="#F4F1EA", lens="#F2A03A", up=False):
    """Ski goggles, on the eyes or pushed up on the helmet; the strap goes all round."""
    y = 1.612 if up else 1.509
    z = -0.205 if up else -0.176
    F.add(rbox((0, y, z), (0.215, 0.098, 0.05), 0.03, rot((1, 0, 0), 0.30 if up else 0.0), 4), frame, PLAIN, "Head", 0.45)
    F.add(rbox((0, y + (0.008 if up else 0), z - 0.0265), (0.186, 0.072, 0.022), 0.009, rot((1, 0, 0), 0.30 if up else 0.0), 3), lens, METAL, "Head", 0.12)
    r = (0.1965, 0.2155) if up else (0.2, 0.216)
    F.add(loft([(0, y - 0.012, 0.004), (0, y + 0.018, 0.004)], [r[0], r[0]], [r[1], r[1]], 40, cap0=False, cap1=False), "#22242A", CLOTH, "Head", 0.8)


def mittens(F, colour, cuff):
    hands(F, colour, colour, big=1.14, curl=0.55)
    for s in (-1, 1):
        path, _ = arm_path(s, ARM_U + ARM_F - 0.055, ARM_U + ARM_F + 0.005)
        F.add(loft(path, 0.052, 0.052, 18, cap0=0.2, cap1=0.2), cuff, KNIT, "Fore" + ("R" if s > 0 else "L"), 0.98)


def ski_suit(F, bd, c, c2, legs, zip_="#F4F1EA"):
    """A padded jacket with a high collar and a stripe across the chest, padded trousers."""
    jacket(F, bd, c, TOP, v=1.27, y0=0.74, buttons=0, lapel=0, open_=0.0, stuff=CLOTH, btn=None, pockets=True, flare=0.04, rough=0.62, out=0.030)
    collar(F, c2, "roll", slot=0, size=1.15, out=0.022)
    for s in (-1, 1):       # a reflecting stripe round each arm
        path, _ = arm_path(s, ARM_U - 0.075, ARM_U - 0.035)
        F.add(loft(path, 0.0735, 0.0735, 22, cap0=0.1, cap1=0.1), c2, CLOTH, "Arm" + ("R" if s > 0 else "L"), 0.5)
    trousers(F, bd, legs, 0, CLOTH, r0=0.104, r1=0.082, y1=0.13, folds=0.006, rough=0.65)


@folk("ped_skier", hold="none", stride=0.9)
def skier(F):
    bd = Build(fat=0.3, broad=0.6)
    stance(bd)
    L = Look(skin=FAIR, hair="short", hair_c="#5A3A22", nose="small", smile=0.9, beard="stubble", chin=0.6, blush=0.9, eyes="#4A6B8A")
    face(F, L, "helmet", "#F4F1EA")
    goggles(F, L, "#22242A", "#F2B53A")
    ski_suit(F, bd, "#2F7FC4", "#F2C230", "#2A3140")
    mittens(F, "#22242A", "#F2C230")
    shoes(F, "boot", "#D93A3A", sole="#22242A")


@folk("ped_skier2", 0.96, hold="none", stride=0.9)
def skier2(F):
    bd = Build(fem=1.0, chest=0.5, fat=0.2)
    stance(bd)
    L = Look(skin=PALE, hair="pony", hair_c="#C98A3A", nose="button", smile=1.0, lashes=True, lips="#C9504F", blush=1.0, eyes="#4C8A5A", freckles=True)
    face(F, L, "beanie", "#F4F1EA", "#D93A4A")
    goggles(F, L, "#F4F1EA", "#3A9AC4", up=True)
    ski_suit(F, bd, "#D93A4A", "#F4F1EA", "#3A4152")
    mittens(F, "#F4F1EA", "#D93A4A")
    shoes(F, "boot", "#F4F1EA", sole="#22242A")


@folk("ped_snowkid", 0.68, 1.26, hold="none", stride=1.2)
def snowkid(F):
    bd = Build(fat=0.6)
    stance(bd)
    L = Look(skin=FAIR, hair="short", hair_c="#8A4A22", nose="button", smile=1.0, eye=1.12, jaw=0.14, cheek=0.9, blush=1.0, freckles=True, mood=0.4, eyes="#4A8AA8")
    face(F, L, "beanie", "#2FA36B", "#F2C230")
    ski_suit(F, bd, "#F2A02A", "#2FA36B", "#2F5F8A")
    scarf(F, "#D93A3A", STRIPES, "#F4F1EA", bd)
    mittens(F, "#D93A3A", "#F4F1EA")
    shoes(F, "boot", "#2F5F8A", sole="#F4F1EA")


@folk("ped_woolly", hold="none", stride=0.85)
def woolly(F):
    bd = Build(fem=1.0, chest=0.4, fat=0.35)
    stance(bd)
    L = Look(skin=BROWN, hair="bob", hair_c="#1E1512", nose="small", smile=0.9, lashes=True, lips="#A8443F", blush=0.6, eyes="#3B2415")
    face(F, L, "beanie", "#3F6FA8", "#F4F1EA")
    jumper(F, bd, "#C8433A", TOP, STRIPES, "#F4F1EA", neck="roll", y0=0.80, loose=0.006)
    scarf(F, "#F2D9A0", STRIPES, "#C8433A", bd)
    jeans(F, bd, "#3A4A66", r0=0.086, r1=0.055)
    mittens(F, "#F2D9A0", "#C8433A")
    shoes(F, "boot", "#8A5A3B", sole="#E9DCC2")


@folk("ped_sherpa", 1.02, hold="none", stride=0.8, stoop=0.06)
def sherpa(F):
    bd = Build(fat=0.8, broad=0.8)
    stance(bd)
    L = Look(skin="#C98F66", hair="short", hair_c="#DAD6D2", nose="wide", beard="full", smile=0.7, age=0.7, blush=1.0, eyes="#4A3A2A", brow_t=1.6)
    hair(F, L, head(F, L), under=True)
    # a fur hat, its flaps down
    dome(L, 0.032, 0.20, F, "#6B4A2E", CLOTH, 0.95, tall=1.1)
    top = HEAD_C[1]
    F.add(loft([(0, top + 0.045, 0), (0, top + 0.075, 0), (0, top + 0.125, 0), (0, top + 0.145, 0)], [0.186, 0.205, 0.202, 0.182], [0.205, 0.224, 0.221, 0.2], 44, cap0=False, cap1=False, bulge=lambda k, a: 0.006 * math.sin(a * 23) + 0.004 * math.sin(a * 41)), "#C9A87E", KNIT, "Head", 1.0)
    for s in (-1, 1):
        F.add(loft([(s * 0.178, top + 0.06, 0.01), (s * 0.192, top - 0.03, 0.005), (s * 0.182, top - 0.12, -0.006), (s * 0.165, top - 0.165, -0.014)], [0.075, 0.072, 0.056, 0.02], [0.028, 0.03, 0.026, 0.014], 18, front=(s, 0, 0)), "#C9A87E", KNIT, "Head", 1.0)
    jumper(F, bd, "#E9DCC2", 0, neck="roll")
    jacket(F, bd, "#8A5A34", TOP, v=1.1, y0=0.66, buttons=4, lapel=0, open_=0.0, stuff=CLOTH, btn="#2A2024", flare=0.1, out=0.028, pockets=True)
    F.add(loft(bezier([(-0.075, 1.10, -0.195), (-0.125, 1.25, -0.135), (0, 1.335, 0.115), (0.125, 1.25, -0.135), (0.075, 1.10, -0.195)], 26), 0.044, 0.034, 12, front=(0, 0, -1), bulge=lambda k, a: 0.004 * math.sin(a * 7 + k)), "#C9A87E", KNIT, "Chest", 1.0)
    trousers(F, bd, "#3A4238", 0, r0=0.1, r1=0.08, y1=0.13)
    mittens(F, "#6B4A2E", "#C9A87E")
    shoes(F, "boot", "#4A3222", sole="#2A2024")



# ------------------------------------------------------------------ the crew

def crew(F, bd, L, hat_="cap", extra=None, under=None):
    """Whoever carries the sofas: the overalls take the player's colour."""
    stance(bd)
    h = head(F, L)
    hair(F, L, h, under=hat_ is not None if under is None else under)
    if hat_:
        hat(F, L, hat_, "#24324A", "#1A2436")
        p = HEAD_C + (0, 0.108, -0.2)
        # (whoever reads it stands in front: it runs from the right to the left)
        for (x, w, hh) in ((0.036, 0.008, 0.042), (-0.010, 0.007, 0.042), (-0.048, 0.007, 0.042)):
            F.add(rbox(p + (x, 0, 0.12 * abs(x)), (w, hh, 0.006), 0.002, rot((1, 0, 0), -0.25), 1), "#FFD23F", CLOTH, "Head", 0.6)
        for (x, y, w) in ((0.024, 0.017, 0.028), (0.028, 0.0, 0.018)):
            F.add(rbox(p + (x, y, 0.002), (w, 0.008, 0.006), 0.002, rot((1, 0, 0), -0.25), 1), "#FFD23F", CLOTH, "Head", 0.6)
        for s in (-1, 1):
            F.add(rbox(p + (-0.029 + s * 0.0088, 0.006, 0.002), (0.007, 0.034, 0.006), 0.002, rot((1, 0, 0), -0.25) @ rot((0, 0, 1), -s * 0.55), 1), "#FFD23F", CLOTH, "Head", 0.6)
    tee(F, bd, "#F4F1EA", 0, b=0.19, skin=None, out=0.005)
    t = torso(bd, 0.80, 0.012, folds=0.004)
    F.add(t, "#FF7A1A", CLOTH, body_w, 0.9, TOP)
    for s in (-1, 1):
        sleeve(F, s, bd, ARM_U + ARM_F - 0.03, 0.077, 0.056, "#FF7A1A", CLOTH, TOP, seed=s, folds=0.006)
    collar(F, "#FF7A1A", "shirt", slot=TOP)
    trousers(F, bd, "#FF7A1A", TOP, r0=0.095, r1=0.068, folds=0.006, fly=False, waist=0.95, cargo=True)
    hivis(F, bd, "#FFD23F")
    belt(F, torso(bd, 0.86, 0.016), "#6B4423", "#C9CED4", h=0.045, thick=0.008)
    a = ang(bd, 0.86, 0.13, 0.02)
    F.add(rbox(surf(bd, 0.855, a, 0.036), (0.085, 0.12, 0.05), 0.016, rot((0, 1, 0), -a)), "#7A4F2A", PLAIN, "Hips", 0.65)
    F.add(rbox(surf(bd, 0.90, a, 0.040), (0.09, 0.04, 0.055), 0.012, rot((0, 1, 0), -a)), "#5E3C1F", PLAIN, "Hips", 0.65)
    a = ang(bd, 0.88, -0.13, 0.02)
    F.add(disc(surf(bd, 0.87, a, 0.036), nrm(bd, 0.87, a), 0.036, 0.034, 20), "#FFC21A", PLAIN, "Hips", 0.4)
    F.add(disc(surf(bd, 0.87, a, 0.054), nrm(bd, 0.87, a), 0.022, 0.004, 18), "#22242A", PLAIN, "Hips", 0.4)
    # a roll of tape at the back, on a string, and a pencil in the pocket
    p = surf(bd, 0.85, math.pi - ang(bd, 0.85, 0.07), 0.03)
    F.add(ring(p, (0, 0.1, 1), 0.036, 0.017, 26, 9), "#C9A36B", PLAIN, "Hips", 0.35)
    pocket(F, bd, 0.085, 1.15, 0.07, 0.08, "#F2C019", 0.017)
    p = surf(bd, 1.17, ang(bd, 1.17, 0.095), 0.024)
    F.add(loft([p + (0, -0.05, 0), p + (0, 0.035, 0)], 0.0052, 0.0052, 8), "#F2B233", PLAIN, "Chest", 0.4)
    F.add(loft([p + (0, 0.035, 0), p + (0, 0.05, 0)], 0.0056, 0.0056, 8), "#F28AA0", PLAIN, "Chest", 0.6)
    # the back says who we are
    yb = 1.10
    for k, w in enumerate((0.15, 0.19, 0.12)):
        pts, ns = [], []
        for x in np.linspace(-w / 2, w / 2, 9):
            a = math.pi - ang(bd, yb - k * 0.034, x)
            pts.append(surf(bd, yb - k * 0.034, a, 0.017)); ns.append(nrm(bd, yb - k * 0.034, a))
        F.add(ribbon(pts, ns, 0.018, 0.002), "#24324A", CLOTH, body_w, 0.7)
    shoes(F, "boot", "#A8743C", sole="#2A2420", lace="#E9DCC2")
    for s in (-1, 1):
        hand(F, s, L.skin, "#EDE6D6", big=1.12)
        # the palms are rubber
        H, M = in_hand(s)
        F.add(ball(H + M @ np.array([0.012, 0.045, 0.0]), (0.012, 0.036, 0.034), 14, 9, rot((0, 0, 1), s * 0.33)), "#E8743A", PLAIN, "Hand" + ("R" if s > 0 else "L"), 0.7)
    if extra:
        extra(h)


@folk("mover", hold="none", stride=1.0)
def mover(F):
    crew(F, Build(fat=0.35, broad=0.7), Look(skin=FAIR, hair="short", hair_c="#4A2F1D", nose="wide", beard="moustache", smile=0.7, blush=0.6, eyes="#4A6B8A", brow_t=1.3, jaw=0.14, cheek=0.7))


@folk("mover2", hold="none", stride=1.0)
def mover2(F):
    crew(F, Build(broad=0.3, fem=0.8, chest=0.6), Look(skin=TAN, hair="pony", hair_c="#2A1912", nose="button", smile=0.8, lashes=True, lips="#A8524A", eyes="#3B2415"))


@folk("mover3", hold="none", stride=1.0)
def mover3(F):
    crew(F, Build(fat=0.8, broad=1.0), Look(skin=PALE, hair="short", hair_c="#C2622A", nose="wide", beard="full", smile=0.7, blush=0.9, eyes="#4C8A5A", brow_t=1.5, jaw=0.08))


@folk("mover4", hold="none", stride=1.0)
def mover4(F):
    L = Look(skin=DARK, hair="curly", hair_c="#17110E", nose="wide", smile=0.9, eyes="#2F1D12", mood=0.2)
    crew(F, Build(fat=-0.2), L, extra=lambda h: glasses(F, h, "square", "#22242A"))


# ------------------------------------------------------------------ the crew, standing in for everybody else (the logo, the operations)

CREW = {1: (Build(fat=0.35, broad=0.7), dict(skin=FAIR, hair="short", hair_c="#4A2F1D", nose="wide", beard="moustache", smile=0.7, blush=0.6, eyes="#4A6B8A", brow_t=1.3, jaw=0.14, cheek=0.7)),
        2: (Build(broad=0.3, fem=0.8, chest=0.6), dict(skin=TAN, hair="pony", hair_c="#2A1912", nose="button", smile=0.8, lashes=True, lips="#A8524A", eyes="#3B2415")),
        3: (Build(fat=0.8, broad=1.0), dict(skin=PALE, hair="short", hair_c="#C2622A", nose="wide", beard="full", smile=0.7, blush=0.9, eyes="#4C8A5A", brow_t=1.5, jaw=0.08)),
        4: (Build(fat=-0.2), dict(skin=DARK, hair="curly", hair_c="#17110E", nose="wide", smile=0.9, eyes="#2F1D12", mood=0.2))}


def stand_in(F, who, hat_, colour, second=None):
    """One of the crew with somebody else's hat on."""
    bd, look = CREW[who]
    L = Look(**look)
    crew(F, bd, L, hat_=None, extra=(lambda h: glasses(F, h, "square", "#22242A")) if who == 4 else None, under=hat_ != "headband")
    hat(F, L, hat_, colour, second)
    return L


@folk("mover_fire", hold="none", stride=1.0)
def mover_fire(F):
    stand_in(F, 1, "firehat", "#C9302C")


@folk("mover2_police", hold="none", stride=1.0)
def mover2_police(F):
    stand_in(F, 2, "peaked", "#26334F", "#15161A")


@folk("mover3_army", hold="none", stride=1.0)
def mover3_army(F):
    stand_in(F, 3, "helmet", "#5E7A3A")


@folk("mover4_doctor", hold="none", stride=1.0)
def mover4_doctor(F):
    L = stand_in(F, 4, "headband", "#F4F6F8")
    p = HEAD_C + (0, 0.098, -0.205)
    F.add(disc(p, unit((0, 0.12, -1)), 0.048, 0.010, 24), "#DDE6EE", METAL, "Head", 0.12)
    F.add(ring(p, unit((0, 0.12, -1)), 0.048, 0.006, 26, 7), "#B9C4CE", METAL, "Head", 0.25)


# ------------------------------------------------------------------ the story (STORY_CONCEPT.md)

def tape_on(F, p, n, w, h, turn=0.0, c="#C9CED4", bone="Head"):
    """A strip of sticky tape at `p`, flat against `n`."""
    n = unit(n)
    a = unit(np.cross((0, 1, 0), n))
    b = np.cross(n, a)
    R = np.stack([a, b, n], 1) @ rot((0, 0, 1), turn)
    F.add(rbox(np.asarray(p, float) + n * 0.002, (w, h, 0.004), 0.0015, R, 1), c, PLAIN, bone, 0.35)


@folk("ped_skimp", 1.05, hold="none", stride=0.9)
def skimpton(F):
    """Mayor Skimpton: a cheap suit, too short everywhere, and the price still on it."""
    bd = Build(fat=-0.45, broad=0.35)
    stance(bd)
    L = Look(skin=PALE, hair="side", hair_c="#1E1A18", nose="long", smile=1.0, mood=0.1, jaw=0.22, chin=1.0, long=1.07, wide=0.95, cheek=0.1, eyes="#4C8A5A", brow_t=0.7, lashes=False)
    h = face(F, L)
    # (half a moustache: the other half would have cost extra)
    p, _ = front_of(h, 0.018, 1.437)
    F.add(strand([p + (-0.012, 0.0, -0.004), p + (0.012, 0.003, -0.005), p + (0.036, -0.004, 0.006)], 0.007, 0.004, 9, 8), "#1E1A18", HAIR, "Head", 0.8)
    shirt(F, bd, "#F1EBDD", 0, buttons=None)
    tie(F, bd, "#2F7A4A", DOTS, "#E8C24A", long=1.03)
    jacket(F, bd, "#6F8F5A", 0, v=1.04, y0=0.83, buttons=1, lapel=0.042, pattern=PLAID, second="#8FAE74", flare=0.05, hanky="#F1EBDD")
    trousers(F, bd, "#6F8F5A", 0, pattern=PLAID, second="#8FAE74", r0=0.074, r1=0.046, y1=0.24, crease=0.003)
    socks(F, "#E8C24A", 0.27, stripe="#2F7A4A")
    # the sash
    ys = np.linspace(1.255, 0.875, 24)
    xs = np.linspace(0.115, -0.115, 24)
    an = [ang(bd, y, x) for y, x in zip(ys, xs)]
    F.add(ribbon([surf(bd, y, a, 0.024) for y, a in zip(ys, an)], [nrm(bd, y, a) for y, a in zip(ys, an)], 0.080, 0.005), "#C9302C", CLOTH, body_w, 0.7)
    a = ang(bd, 0.89, -0.10)
    F.add(disc(surf(bd, 0.89, a, 0.036), nrm(bd, 0.89, a), 0.036, 0.010, 20), "#E8C24A", METAL, "Hips", 0.25)
    # the price tag on his cuff
    hands(F, L.skin, big=1.05)
    path, _ = arm_path(1, ARM_U + ARM_F - 0.10, ARM_U + ARM_F - 0.05)
    q = np.asarray(path[0], float)
    F.add(loft(bezier([q + (0.045, 0.0, 0.0), q + (0.07, -0.02, 0.0), q + (0.075, -0.06, 0.0)], 8), 0.0015, 0.0015, 5), "#F4F1EA", CLOTH, "ForeR", 0.8)
    F.add(rbox(q + (0.077, -0.10, 0.0), (0.006, 0.085, 0.055), 0.002, rot((0, 0, 1), 0.1)), "#F4E9C8", PLAIN, "ForeR", 0.9)
    F.add(rbox(q + (0.0812, -0.105, 0.0), (0.002, 0.012, 0.038), 0.0008, rot((0, 0, 1), 0.1)), "#C9302C", PLAIN, "ForeR", 0.9)
    shoes(F, "dress", "#5A3420", sole="#2A2420")


@folk("ped_dot", 0.95, hold="none", stride=0.9)
def dot(F):
    """Dot, who answers the phones. All of them."""
    bd = Build(fat=0.35, fem=0.9, chest=0.8)
    stance(bd)
    L = Look(skin=BROWN, hair="bun", hair_c="#241712", nose="button", smile=0.15, mood=-0.35, lashes=True, lips="#A8524A", eyes="#3B2415", eye=1.05, cheek=0.8, age=0.3)
    h = face(F, L, "headphones", "#E8C24A", specs=("round", "#C9302C"))
    p = np.array([0.19, HEAD_C[1] - 0.03, -0.01])
    F.add(loft(bezier([p, p + (0.0, -0.05, -0.07), p + (-0.06, -0.085, -0.14), p + (-0.115, -0.08, -0.175)], 16), 0.0042, 0.0042, 7), "#22242A", PLAIN, "Head", 0.4)
    F.add(ball(p + (-0.118, -0.08, -0.177), (0.016, 0.012, 0.012), 12, 8), "#22242A", KNIT, "Head", 0.95)
    # a pencil in her hair
    F.add(loft([(-0.13, HEAD_C[1] + 0.17, 0.10), (0.11, HEAD_C[1] + 0.25, 0.10)], 0.006, 0.006, 6), "#F0B429", PLAIN, "Head", 0.5)
    shirt(F, bd, "#F4EFE4", 0, pattern=DOTS, second="#C9504A", buttons=None)
    jacket(F, bd, "#D9973A", TOP, v=1.06, y0=0.80, buttons=3, lapel=0.0, stuff=KNIT, btn="#8A5A32", flare=0.27)
    skirt(F, bd, "#3E5F7A", BOTTOM, y1=0.44, flare=0.20, waves=0, pleats=18)
    tights(F, bd, "#33415A", r1=0.039)
    lanyard(F, bd, "#C9302C")
    hands(F, L.skin, big=0.95)
    watch(F, -1, "#C9302C")
    shoes(F, "slipper", "#F2A7B5", sole="#F4F1EA")


@folk("ped_soldier", 1.03, hold="none", stride=1.0)
def soldier(F):
    bd = Build(fat=0.15, broad=1.0)
    stance(bd)
    L = Look(skin=TAN, hair="buzz", hair_c="#2A1912", nose="wide", beard="stubble", smile=0.1, mood=-0.3, chin=0.9, jaw=0.12, eyes="#3B2415", brow_t=1.3)
    face(F, L, "hardhat", "#5F7048")
    shirt(F, bd, "#7C8A5A", 0, pattern=CAMO, second="#5F6B42", sleeves="rolled", skin=L.skin, pock=True, buttons="#4A4A36")
    for s in (-1, 1):
        F.add(ribbon(*strap_over(bd, s * 0.095, 0.93, s * 0.07, 0.93, s * 0.098, out=0.012), 0.034, 0.005), "#4A4A36", CLOTH, body_w, 0.8)
    trousers(F, bd, "#6B7750", 0, r0=0.092, r1=0.064, folds=0.006)
    belt(F, torso(bd, 0.86, 0.01), "#4A4A36", "#8A8F7A", h=0.05)
    for x in (0.12, 0.045, -0.06, -0.13):
        a = ang(bd, 0.89, x, 0.02)
        F.add(rbox(surf(bd, 0.885, a, 0.034), (0.058, 0.075, 0.042), 0.010, rot((0, 1, 0), -a)), "#5A6142", CLOTH, "Hips", 0.9)
    backpack(F, bd, "#5A6142", 0, second="#4A4A36", big=1.1, roll="#8A8F6A")
    hands(F, L.skin, big=1.05)
    shoes(F, "boot", "#3A3024", sole="#22201C")


@folk("ped_nerd", 0.98, hold="none", stride=0.95)
def nerd(F):
    """All of I.T."""
    bd = Build(fat=-0.3, broad=-0.1)
    stance(bd)
    L = Look(skin=PALE, hair="curly", hair_c="#8A5A2E", nose="small", smile=0.3, mood=0.4, eyes="#4A6B8A", freckles=True, eye=1.06, jaw=0.2)
    face(F, L, None, specs=("square", "#22242A"))
    hoodie(F, bd, "#3B4A63", TOP, L=L)
    jeans(F, bd, "#2C4264")
    lanyard(F, bd, "#35C28A", out=0.02)
    hands(F, L.skin)
    watch(F, -1, "#22242A", "#35C28A")
    shoes(F, "sneaker", "#F4F1EA", sole="#35C28A")


@folk("ped_smith", 1.05, hold="none", stride=0.95)
def smith(F):
    """A perfectly ordinary man."""
    bd = Build(fat=0.4, broad=1.2)
    stance(bd)
    L = Look(skin=FAIR, hair="buzz", hair_c="#5A3A22", nose="wide", beard="handlebar", smile=0.5, mood=0.2, chin=0.9, jaw=0.1, eyes="#4A6B8A", brow_t=1.5)
    h = face(F, L, "fedora", "#A98F62", "#3A2A1E", specs=("sun", "#22242A", True))
    # the moustache comes with sticky tape
    for s, t in ((1, 0.35), (-1, -0.5)):
        p, n = front_of(h, s * 0.062, 1.437)
        tape_on(F, p + (0, 0, -0.016), (s * 0.5, 0.0, -1.0), 0.046, 0.017, t, "#E9EEF0")
    jacket(F, bd, "#C2A777", 0, v=1.15, y0=0.50, buttons=3, lapel=0.062, long_=True, flare=0.16, stuff=CLOTH, btn="#5A4226")
    shirt(F, bd, "#FFFFFF", 0, buttons=None)
    tie(F, bd, "#22242A", NONE)
    belt(F, torso(bd, 0.86, 0.026, flare=0.16), "#A98F62", "#5A4226", y=0.945, h=0.045)
    trousers(F, bd, "#3A3A40", 0)
    hands(F, L.skin, glove="#3A2A1E", big=1.1)
    shoes(F, "dress", "#15161A", sole="#15161A")


def smashed(F, bd, L, pot, padded="#B98554", shirt_c="#B8433A", trousers_c="#4A5A6B", second="#F4EFE4", pattern=STRIPES):
    """What a soldier of Smithereens goes to war in: whatever was left."""
    h = face(F, L)
    top = HEAD_C[1]
    n0 = len(F.v)
    if pot == "pot":              # a saucepan, its handle sticking out behind
        F.add(lathe([(0.184, top + 0.045), (0.19, top + 0.05), (0.19, top + 0.20), (0.184, top + 0.212), (0.0, top + 0.212)], n=40, oval=1.07), "#9AA3AB", METAL, "Head", 0.32)
        F.add(ring((0, top + 0.046, 0), (0, 1, 0), 0.196, 0.007, 40, 8), "#8A929A", METAL, "Head", 0.3)
        F.add(loft(bezier([(0.19, top + 0.17, 0.04), (0.27, top + 0.19, 0.06), (0.36, top + 0.185, 0.085)], 10), 0.016, 0.010, 10), "#22242A", PLAIN, "Head", 0.45)
    elif pot == "colander":
        F.add(lathe([(0.194, top + 0.04), (0.2, top + 0.046), (0.194, top + 0.10), (0.166, top + 0.18), (0.10, top + 0.236), (0.0, top + 0.25)], n=40, oval=1.07), "#C9302C", PLAIN, "Head", 0.3)
        for s in (-1, 1):
            F.add(ring((s * 0.212, top + 0.06, 0), (0, 1, 0.0), 0.028, 0.006, 18, 7), "#C9302C", PLAIN, "Head", 0.3)
        for k in range(14):
            a = 2 * math.pi * k / 14
            F.add(disc((math.sin(a) * 0.187, top + 0.125, -math.cos(a) * 0.2), (math.sin(a), 0.5, -math.cos(a)), 0.010, 0.006, 8), "#3A1512", PLAIN, "Head", 0.9)
    elif pot == "bucket":
        F.add(lathe([(0.212, top + 0.03), (0.216, top + 0.036), (0.19, top + 0.24), (0.182, top + 0.246), (0.0, top + 0.246)], n=40, oval=1.05), "#4FA3C7", PLAIN, "Head", 0.4)
        F.add(loft(bezier([(-0.215, top + 0.06, 0), (-0.20, top - 0.16, -0.05), (0, top - 0.27, -0.09), (0.20, top - 0.16, -0.05), (0.215, top + 0.06, 0)], 26), 0.0035, 0.0035, 7), "#C9CED4", METAL, "Head", 0.3)
    # a plaster over one eyebrow
    p, n = front_of(h, -0.06, 1.575)
    tape_on(F, p + (0, 0, -0.004), (-0.3, 0.2, -1), 0.062, 0.020, 0.4, "#E3B58A")
    shirt(F, bd, shirt_c, TOP, pattern, second, sleeves="rolled", skin=L.skin, buttons=None)
    trousers(F, bd, trousers_c, BOTTOM, r0=0.09, r1=0.062, folds=0.006)
    # cardboard, and a lot of tape
    for z in (-1, 1):
        ys = [1.19, 1.09, 0.99, 0.89]
        for (y0, y1) in zip(ys[:-1], ys[1:]):
            row = [surf(bd, (y0 + y1) / 2, a + (0 if z < 0 else math.pi), 0.030) for a in np.linspace(-0.72, 0.72, 15)]
            nn = [nrm(bd, (y0 + y1) / 2, a + (0 if z < 0 else math.pi)) for a in np.linspace(-0.72, 0.72, 15)]
            F.add(ribbon(row, nn, y0 - y1 + 0.002, 0.010), padded, CLOTH, body_w, 0.95)
    for y in (1.13, 0.95):
        pts = [surf(bd, y, a, 0.0385) for a in np.linspace(0, 2 * math.pi, 46)]
        nn = [nrm(bd, y, a) for a in np.linspace(0, 2 * math.pi, 46)]
        F.add(ribbon(pts, nn, 0.034, 0.004), "#C9CED4", PLAIN, body_w, 0.35)
    # a knee pad of another sort on either side, and odd shoes
    hands(F, L.skin, big=1.12)


@folk("ped_smash", 1.04, hold="none", stride=1.15)
def smash_a(F):
    bd = Build(fat=0.5, broad=1.2)
    stance(bd)
    smashed(F, bd, Look(skin=FAIR, hair="short", hair_c="#C2622A", nose="wide", beard="full", smile=1.0, mood=0.6, eyes="#4C8A5A", brow_t=1.6, blush=0.9, jaw=0.08), "pot", shirt_c="#4FA3A0", second="#F4EFE4")
    shoes(F, "boot", "#5A3420", sole="#22201C")


@folk("ped_smash2", 0.98, hold="none", stride=1.2)
def smash_b(F):
    bd = Build(fat=0.1, fem=0.8, chest=0.6)
    stance(bd)
    smashed(F, bd, Look(skin=DARK, hair="curly", hair_c="#17110E", nose="button", smile=1.0, mood=0.7, lashes=True, lips="#A8524A", eyes="#2F1D12", eye=1.06), "colander", shirt_c="#E8B23A", trousers_c="#3F6B52", second="#C9504A", pattern=ZIGZAG)
    shoes(F, "sneaker", "#F4F1EA", sole="#C9302C")


@folk("ped_smash3", 1.08, hold="none", stride=1.0)
def smash_c(F):
    bd = Build(fat=1.0, broad=1.4)
    stance(bd)
    smashed(F, bd, Look(skin=OLIVE, hair="sides", hair_c="#22201E", nose="wide", beard="handlebar", smile=0.8, mood=0.3, eyes="#3B2415", brow_t=1.8, cheek=1.0, jaw=0.04), "bucket", shirt_c="#F1EBDD", trousers_c="#6B4A3A", second="#3E6FA8", pattern=STRIPES)
    shoes(F, "slipper", "#4FA3C7", sole="#F4F1EA")


@folk("ped_breakage", 1.08, hold="none", stride=0.85)
def breakage(F):
    """General Breakage: medals made of plates, epaulettes made of brushes, one cracked monocle."""
    bd = Build(fat=1.3, broad=1.4)
    stance(bd)
    L = Look(skin=FAIR, hair="sides", hair_c="#D8D4CC", nose="wide", beard="handlebar", smile=0.5, mood=-0.7, chin=0.8, cheek=1.0, jaw=0.02, blush=1.0, eyes="#4A6B8A", brow="#C9C4BA", brow_t=2.0, wide=1.05)
    h = face(F, L)
    top = HEAD_C[1]
    # a hat that's half a teapot
    F.add(lathe([(0.18, top + 0.05), (0.205, top + 0.07), (0.235, top + 0.14), (0.225, top + 0.21), (0.16, top + 0.265), (0.07, top + 0.285), (0.06, top + 0.30), (0.0, top + 0.305)], n=44, oval=1.0), "#F4F1EA", PLAIN, "Head", 0.12)
    F.add(ball((0, top + 0.325, 0), 0.028, 14, 10), "#E8C24A", METAL, "Head", 0.2)
    F.add(loft(bezier([(0.20, top + 0.11, 0), (0.31, top + 0.12, 0), (0.33, top + 0.22, 0), (0.40, top + 0.27, 0)], 16), 0.022, 0.018, 12), "#F4F1EA", PLAIN, "Head", 0.12)
    F.add(loft(bezier([(-0.21, top + 0.21, 0), (-0.33, top + 0.24, 0), (-0.34, top + 0.10, 0), (-0.21, top + 0.09, 0)], 18), 0.013, 0.013, 10), "#F4F1EA", PLAIN, "Head", 0.12)
    F.add(loft([(0, top + 0.072, 0), (0, top + 0.10, 0)], [0.212, 0.222], [0.212, 0.222], 44, cap0=False, cap1=False), "#3E6FA8", PLAIN, "Head", 0.2)
    p, _ = front_of(h, 0.0585, 1.507)
    F.add(ring((0.0600, 1.507, p[2] - 0.036), unit((0.16, 0.02, -1)), 0.042, 0.005, 26, 8), "#E8C24A", METAL, "Head", 0.2)
    F.add(loft([(0.035, 1.53, p[2] - 0.040), (0.062, 1.505, p[2] - 0.040), (0.058, 1.49, p[2] - 0.040), (0.085, 1.478, p[2] - 0.038)], 0.0016, 0.0016, 5), "#FFFFFF", PLAIN, "Head", 0.2)
    jacket(F, bd, "#B3263A", 0, v=1.20, y0=0.74, buttons=4, lapel=0.0, neck=False, btn="#E8C24A", pockets=False, flare=0.16, cuffs="#E8C24A")
    collar(F, "#E8C24A", "stand", size=1.1)
    for s in (-1, 1):             # two nail brushes
        F.add(rbox((s * 0.175, 1.272, 0.0), (0.12, 0.022, 0.085), 0.008, rot((0, 0, 1), -s * 0.30)), "#8A5A32", PLAIN, "Chest", 0.6)
        for i in range(6):
            for j in range(4):
                q = np.array([s * (0.135 + i * 0.019), 1.266 - i * 0.0055, -0.030 + j * 0.02])
                F.add(loft([q, q + (s * 0.006, -0.030, 0)], 0.006, 0.006, 5), "#F0DFA8", CLOTH, "Chest", 0.95)
    k = 0
    for (x, y, r, c) in ((0.085, 1.13, 0.040, "#FFFFFF"), (0.165, 1.11, 0.030, "#BFD9E8"), (0.10, 1.045, 0.030, "#F2D9A0"), (0.175, 1.035, 0.036, "#FFFFFF")):
        a = ang(bd, y, x)
        n = nrm(bd, y, a)
        q = surf(bd, y, a, 0.030)
        F.add(disc(q, n, r, 0.008, 22), c, PLAIN, "Chest", 0.12)
        F.add(disc(q + n * 0.005, n, r * 0.62, 0.006, 18), shade(c, -0.10), PLAIN, "Chest", 0.12)
        F.add(loft([q + n * 0.009 + (-r * 0.2, r * 0.9, 0), q + n * 0.0095 + (r * 0.1, r * 0.2, 0), q + n * 0.0095 + (-r * 0.15, -r * 0.3, 0)], 0.0013, 0.0013, 5), "#4A4640", PLAIN, "Chest", 0.6)
        k += 1
    belt(F, torso(bd, 0.86, 0.022, flare=0.16), "#22242A", "#E8C24A", y=0.93, h=0.055)
    trousers(F, bd, "#F1EBDD", 0, r0=0.10, r1=0.07, stripe="#B3263A")
    hands(F, L.skin, glove="#FFFFFF", big=1.1)
    shoes(F, "boot", "#15161A", sole="#15161A")


import folk_pets  # noqa: E402

for _n, _f in folk_pets.PETS.items():
    FOLK[_n] = (_f, 1.0, 1.0, {"pet": True})
# (for folk_all.sh, which looks for the names in here)
# @folk("dog_gold" @folk("dog_corgi" @folk("dog_sausage" @folk("dog_poodle" @folk("cat_grey"


REST = {k: v.copy() for k, v in AT.items()}


def big_heads(F, k):
    """Children: the head a size up, about the neck."""
    if k == 1.0:
        return
    piv = AT["Head"]
    names = [B[n] for n in ("Head", "Lids", "Look", "Mouth")]
    for i in range(len(F.v)):
        w = F.w[i][:, names].sum(1)[:, None]
        F.v[i] = F.v[i] + (F.v[i] - piv) * (k - 1.0) * w


def build(name):
    fn, scale, bh, meta = FOLK[name]
    t = time.time()
    AT.update({k: v.copy() for k, v in REST.items()})
    F = Fig()
    fn(F)
    big_heads(F, bh)
    if bh != 1.0:
        for n in ("Lids", "Look", "Mouth"):
            AT[n] = AT["Head"] + (AT[n] - AT["Head"]) * bh
    A = finish(F, scale)
    os.makedirs(OUT, exist_ok=True)
    meta = dict(meta, scale=scale, head=bh, base=F.base, girth=float(abs(AT["HandR"][0]) - abs(REST["HandR"][0])))
    write(os.path.join(OUT, name + ".folk"), A, scale, meta)
    print("FOLK %-14s %6d verts %6d tris  %.1f s  h %.2f" % (name, len(A["v"]), len(A["t"]), time.time() - t, A["v"][:, 1].max()), flush=True)


if __name__ == "__main__":
    only = [n for n in os.environ.get("ONLY", "").split(",") if n]
    for n in FOLK:
        if not only or n in only:
            build(n)
