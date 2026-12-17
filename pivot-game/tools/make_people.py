"""City folk for Fragile Movers: pedestrians on the sidewalks (same bean style as the movers).

Run (Blender 4.x):
    blender -b --python pivot-game/tools/make_people.py
Model front is Blender +Y (Godot -Z). Origin at the feet.
"""
import math
import os
import sys

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from make_models import INK, METAL, WHITE, bean, box, cyl, export, eyes, mat, reset, sphere, torus  # noqa: E402

R90 = math.radians(90)
SKIN = mat("PedSkin", "#F2C9A8", 0.6)
SKIN2 = mat("PedSkin2", "#B57A55", 0.6)


def limbs(radius, height, skin, shoe="#2B2F36", right=None, left=None, hands=True):
    """Little shoes peeking out under the bean, and mitten hands at its sides; `right` and
    `left` put a hand where it holds something (a briefcase, a leash, a coffee)."""
    import bpy
    sm = mat("Shoe" + shoe.lstrip("#"), shoe, 0.5)
    parts = []
    for sx in (-1, 1):
        parts.append(box((radius * 0.42, radius * 0.72, 0.11), (sx * radius * 0.42, radius * 0.8, 0.055), sm, bevel=0.045))
        parts.append(box((radius * 0.43, radius * 0.2, 0.025), (sx * radius * 0.42, radius * 1.05, 0.013), mat("Sole", "#F4F1EA", 0.7), bevel=0.01))
    if hands:
        for sx, at in ((1, right), (-1, left)):
            p = at if at is not None else (sx * (radius * 1.06 + 0.035), 0.05, height * 0.4)
            parts.append(sphere(0.072, p, skin, scale=(0.85, 1.0, 1.1), segs=16, rings=10))
    bpy.ops.object.select_all(action="DESELECT")
    for o in parts:
        o.select_set(True)
    bpy.context.view_layer.objects.active = parts[0]
    bpy.ops.object.join()
    bpy.context.object.name = "Limbs"


def businessman():
    reset()
    suit = mat("Suit", "#3D5A80", 0.6)
    bean("Body", suit, height=1.6, radius=0.4)
    sphere(0.3, (0, 0.03, 1.3), SKIN, scale=(1, 0.95, 0.95), name="Face")
    sphere(0.31, (0, -0.04, 1.47), mat("HairDark", "#3B2A1E", 0.7), scale=(1.02, 1, 0.5), name="Hair")
    eyes(1.33, 0.27, 0.1, 0.07, 0.03)
    # tie
    box((0.1, 0.03, 0.4), (0, 0.39, 0.85), mat("Tie", "#E63946", 0.5), bevel=0.01, name="Tie")
    # briefcase
    box((0.42, 0.12, 0.32), (0.5, 0.05, 0.45), mat("Briefcase", "#6B4A2F", 0.5), bevel=0.03, name="Briefcase")
    torus(0.06, 0.012, (0.5, 0.05, 0.64), METAL, rot=(R90, 0, 0), name="Handle")
    # phone glued to the ear
    box((0.06, 0.12, 0.02), (-0.3, 0.05, 1.3), INK, bevel=0.01, rot=(0, R90, 0), name="Phone")
    limbs(0.4, 1.6, SKIN, "#1B1F3B", right=(0.5, 0.05, 0.69), left=(-0.36, 0.07, 1.22))
    export("ped_business.glb")


def jogger():
    reset()
    shirt = mat("Jogger", "#3DDC84", 0.6)
    bean("Body", shirt, height=1.5, radius=0.38)
    sphere(0.28, (0, 0.03, 1.22), SKIN2, scale=(1, 0.95, 0.95), name="Face")
    torus(0.27, 0.035, (0, 0.0, 1.34), mat("Headband", "#FF6B9A", 0.5), name="Headband")
    sphere(0.29, (0, -0.05, 1.38), mat("HairBlack", "#1B1F3B", 0.7), scale=(1, 1, 0.5), name="Hair")
    eyes(1.26, 0.26, 0.1, 0.065, 0.03)
    # earbuds and a very determined water bottle
    for sx in (-1, 1):
        sphere(0.03, (sx * 0.28, 0.05, 1.24), WHITE, name="Earbud")
    cyl(0.05, 0.22, (0.45, 0.1, 0.65), mat("Bottle", "#4D96FF", 0.2), name="Bottle")
    limbs(0.38, 1.5, SKIN2, "#FF6B9A", right=(0.45, 0.1, 0.66))
    export("ped_jogger.glb")


def granny():
    reset()
    coat = mat("Coat", "#C1666B", 0.8)
    bean("Body", coat, height=1.35, radius=0.4)
    sphere(0.28, (0, 0.03, 1.12), SKIN, scale=(1, 0.95, 0.9), name="Face")
    sphere(0.3, (0, -0.04, 1.27), mat("Grey", "#D9D9D9", 0.9), scale=(1.05, 1, 0.65), name="Hair")
    eyes(1.15, 0.25, 0.1, 0.065, 0.028)
    # hat with a flower
    cyl(0.33, 0.04, (0, -0.02, 1.4), mat("HatBrim", "#7E5BEF", 0.6), name="Brim")
    cyl(0.2, 0.16, (0, -0.02, 1.48), mat("HatBrim", "#7E5BEF", 0.6), name="Crown")
    sphere(0.06, (0.17, 0.1, 1.5), mat("Flower", "#FFD23F", 0.5), name="Flower")
    # shopping trolley bag
    box((0.32, 0.26, 0.5), (0.48, -0.1, 0.32), mat("Tartan", "#2E7D32", 0.8), bevel=0.05, name="Trolley")
    cyl(0.07, 0.04, (0.48, -0.1, 0.05), INK, rot=(0, R90, 0), name="TrolleyWheel")
    cyl(0.015, 0.5, (0.48, -0.22, 0.75), METAL, name="TrolleyHandle")
    limbs(0.4, 1.35, SKIN, "#7A2E3A", right=(0.48, -0.22, 0.98))
    export("ped_granny.glb")


def kid():
    reset()
    tee = mat("KidTee", "#FFD23F", 0.6)
    bean("Body", tee, height=1.05, radius=0.33)
    sphere(0.25, (0, 0.03, 0.86), SKIN2, scale=(1, 0.95, 0.95), name="Face")
    cyl(0.27, 0.1, (0, -0.02, 1.05), mat("CapRed", "#E63946", 0.6), name="Cap")
    box((0.3, 0.2, 0.03), (0, -0.25, 1.02), mat("CapRed", "#E63946", 0.6), bevel=0.01, name="VisorBack")
    eyes(0.9, 0.23, 0.09, 0.065, 0.03)
    # balloon on a string
    cyl(0.006, 1.0, (0.35, 0, 1.3), WHITE, name="String")
    sphere(0.22, (0.35, 0, 1.95), mat("Balloon", "#FF6B9A", 0.2), scale=(1, 1, 1.15), name="Balloon")
    limbs(0.33, 1.05, SKIN2, "#E63946", right=(0.35, 0.0, 0.8))
    export("ped_kid.glb")


def dog_walker():
    reset()
    hoodie = mat("Hoodie", "#8E6BFF", 0.8)
    bean("Body", hoodie, height=1.55, radius=0.4)
    sphere(0.29, (0, 0.03, 1.27), SKIN, scale=(1, 0.95, 0.95), name="Face")
    sphere(0.32, (0, -0.08, 1.35), hoodie, scale=(1.05, 1, 0.9), name="Hood")
    eyes(1.3, 0.27, 0.1, 0.07, 0.03)
    # the dog (small, round, very excited) walking ahead
    fur = mat("DogFur", "#F2D2A9", 0.9)
    sphere(0.16, (0.35, 0.65, 0.2), fur, scale=(1, 1.5, 0.9), name="Dog")
    sphere(0.12, (0.35, 0.9, 0.3), fur, name="DogHead")
    for sx in (-1, 1):
        sphere(0.05, (0.35 + sx * 0.09, 0.88, 0.4), mat("DogEar", "#8C5A3C", 0.8), scale=(0.7, 0.6, 1.4), name="DogEar")
    sphere(0.025, (0.35, 1.01, 0.31), INK, name="DogNose")
    cyl(0.006, 0.8, (0.35, 0.45, 0.5), mat("Leash", "#E63946", 0.5), rot=(math.radians(60), 0, 0), name="Leash")
    limbs(0.4, 1.55, SKIN, "#F4F1EA", right=(0.35, 0.11, 0.7))
    export("ped_dog.glb")


def worker():
    """Builder from the Oops Construction site: hi-vis, hard hat, a plank on the shoulder."""
    reset()
    shirt = mat("WorkShirt", "#3D6FB6", 0.7)
    bean("Body", shirt, height=1.6, radius=0.44)
    vest = mat("HiVis", "#FFB81C", 0.45)
    bean("Vest", vest, height=0.62, radius=0.455)
    import bpy
    bpy.data.objects["Vest"].location.z = 0.55
    for z in (0.75, 0.95):
        torus(0.43, 0.018, (0, 0, z), mat("Reflect", "#E8EEF2", 0.2, 0.6), name="Stripe")
    sphere(0.3, (0, 0.03, 1.32), SKIN, scale=(1, 0.95, 0.95), name="Face")
    sphere(0.33, (0, -0.02, 1.5), mat("HardHat", "#FFD23F", 0.35), scale=(1, 1, 0.62), name="HardHat")
    cyl(0.38, 0.03, (0, 0.0, 1.47), mat("HardHat", "#FFD23F", 0.35), name="HatBrim")
    box((0.22, 0.04, 0.05), (0, 0.3, 1.22), mat("Moustache", "#5A3420", 0.8), bevel=0.02, name="Moustache")
    eyes(1.36, 0.27, 0.1, 0.07, 0.03)
    box((0.14, 2.2, 0.06), (0.36, 0.0, 1.62), mat("Plank", "#C49A6C", 0.8), bevel=0.01, name="Plank")
    limbs(0.44, 1.6, SKIN, "#6B4A2F", right=(0.43, 0.28, 1.52))
    export("ped_worker.glb")


def tourist():
    """Flowery shirt, a camera, a map the wrong way up."""
    reset()
    shirt = mat("Aloha", "#21A88F", 0.6)
    bean("Body", shirt, height=1.55, radius=0.43)
    flowers = [mat("AlohaA", "#FFD23F", 0.6), mat("AlohaB", "#FF6B9A", 0.6), mat("AlohaC", "#FFFFFF", 0.6)]
    for k in range(14):
        a = k * 2.4
        z = 0.35 + (k % 5) * 0.16
        sphere(0.05, (math.cos(a) * 0.43, math.sin(a) * 0.4, z), flowers[k % 3], scale=(1, 1, 0.6), name="Flower")
    sphere(0.3, (0, 0.03, 1.27), SKIN, scale=(1, 0.95, 0.95), name="Face")
    cyl(0.42, 0.02, (0, 0, 1.47), mat("Straw", "#E9C46A", 0.8), name="SunHat")
    cyl(0.22, 0.14, (0, 0, 1.55), mat("Straw", "#E9C46A", 0.8), name="SunHatTop")
    torus(0.22, 0.02, (0, 0, 1.5), mat("HatBand", "#E63946", 0.6), name="HatBand")
    for sx in (-1, 1):
        sphere(0.075, (sx * 0.1, 0.27, 1.32), mat("Shades", "#1B1F3B", 0.1, 0.4), scale=(1, 0.4, 0.8), name="Shades")
    box((0.18, 0.1, 0.12), (0, 0.42, 0.95), INK, bevel=0.02, name="Camera")
    cyl(0.04, 0.06, (0, 0.49, 0.95), mat("LensRing", "#59606A", 0.2, 0.8), rot=(R90, 0, 0), name="Lens")
    box((0.5, 0.02, 0.36), (0.45, 0.25, 0.85), mat("Map", "#F6EAD2", 0.9), rot=(0, 0, 0.4), bevel=0.0, name="Map")
    limbs(0.43, 1.55, SKIN, "#C49A6C", right=(0.47, 0.2, 0.76), left=(-0.15, 0.45, 0.9))
    export("ped_tourist.glb")


def skater():
    """Beanie, hoodie, a skateboard under one arm. Has never landed a trick."""
    reset()
    hood = mat("SkaterHoodie", "#2B2D42", 0.8)
    bean("Body", hood, height=1.5, radius=0.39)
    sphere(0.28, (0, 0.03, 1.22), SKIN2, scale=(1, 0.95, 0.95), name="Face")
    sphere(0.29, (0, -0.02, 1.36), mat("Beanie", "#E63946", 0.9), scale=(1, 1, 0.75), name="Beanie")
    sphere(0.07, (0, -0.02, 1.58), mat("Pompom", "#FFFFFF", 0.95), name="Pompom")
    eyes(1.25, 0.26, 0.1, 0.065, 0.03)
    deck = mat("Deck", "#FF7A1A", 0.5)
    box((0.22, 0.8, 0.03), (0.42, 0.05, 0.75), deck, rot=(0, math.radians(-75), 0), bevel=0.012, name="Deck")
    for dy in (-0.28, 0.28):
        for dx in (-0.07, 0.07):
            cyl(0.035, 0.03, (0.47 + dx * 0.25, 0.05 + dy, 0.75 + dx), mat("SkateWheel", "#FFE680", 0.4), rot=(R90, 0, R90), name="Wheel")
    limbs(0.39, 1.5, SKIN2, "#1B1F3B", right=(0.5, 0.06, 0.5))
    export("ped_skater.glb")


def courier():
    """Food courier with a huge insulated backpack. Your order is in there. Somewhere."""
    reset()
    jacket = mat("CourierJacket", "#2E86AB", 0.6)
    bean("Body", jacket, height=1.55, radius=0.4)
    sphere(0.29, (0, 0.03, 1.27), SKIN, scale=(1, 0.95, 0.95), name="Face")
    sphere(0.3, (0, -0.01, 1.42), mat("Helmet", "#F4F1EA", 0.3), scale=(1.02, 1.05, 0.7), name="Helmet")
    eyes(1.3, 0.27, 0.1, 0.07, 0.03)
    bag = mat("ThermoBag", "#3DDC84", 0.5)
    box((0.62, 0.48, 0.6), (0, -0.55, 1.0), bag, bevel=0.04, name="Bag")
    box((0.5, 0.02, 0.18), (0, -0.8, 1.05), mat("BagLabel", "#FFFFFF", 0.6), bevel=0.0, name="BagLabel")
    for sx in (-1, 1):
        box((0.06, 0.4, 0.04), (sx * 0.22, -0.2, 1.15), mat("Strap", "#1B1F3B", 0.6), bevel=0.01, name="Strap")
    limbs(0.4, 1.55, SKIN, "#2B2F36", right=(0.24, 0.33, 0.98), left=(-0.24, 0.33, 0.98))
    export("ped_courier.glb")


def parent():
    """Pushing a stroller, holding a coffee, running on four hours of sleep."""
    reset()
    cardigan = mat("Cardigan", "#E8A0A0", 0.9)
    bean("Body", cardigan, height=1.55, radius=0.41)
    sphere(0.29, (0, 0.03, 1.27), SKIN2, scale=(1, 0.95, 0.95), name="Face")
    sphere(0.31, (0, -0.06, 1.38), mat("Bun", "#3B2A1E", 0.7), scale=(1.03, 1, 0.6), name="Hair")
    sphere(0.12, (0, -0.2, 1.62), mat("Bun", "#3B2A1E", 0.7), name="HairBun")
    eyes(1.3, 0.27, 0.1, 0.07, 0.03)
    for sx in (-1, 1):  # the tired eye bags
        sphere(0.04, (sx * 0.1, 0.29, 1.25), mat("EyeBag", "#C99A8A", 0.8), scale=(1.4, 0.4, 0.5), name="EyeBag")
    cyl(0.04, 0.12, (-0.42, 0.25, 0.9), mat("Coffee", "#FFFFFF", 0.6), name="Coffee")
    cyl(0.042, 0.03, (-0.42, 0.25, 0.97), mat("CoffeeLid", "#6B4A2F", 0.6), name="CoffeeLid")
    # the stroller in front
    fab = mat("PramBlue", "#7FB3E8", 0.85)
    sphere(0.3, (0, 0.95, 0.55), fab, scale=(0.75, 1.1, 0.7), name="Pram")
    sphere(0.28, (0, 0.78, 0.68), mat("PramHood", "#3D5A80", 0.8), scale=(0.78, 0.7, 0.75), name="PramHood")
    sphere(0.1, (0, 1.05, 0.78), SKIN, name="Baby")
    sphere(0.03, (0.06, 1.13, 0.86), WHITE, name="BabyEye")
    cyl(0.015, 0.55, (0, 0.45, 0.85), METAL, rot=(math.radians(-60), 0, 0), name="PramHandle")
    for (x, y) in ((-0.22, 0.75), (0.22, 0.75), (-0.22, 1.18), (0.22, 1.18)):
        cyl(0.09, 0.04, (x, y, 0.09), INK, rot=(0, R90, 0), name="PramWheel")
    limbs(0.41, 1.55, SKIN2, "#C9B79C", right=(0.13, 0.45, 0.85), left=(-0.42, 0.25, 0.86))
    export("ped_parent.glb")


def chef():
    """Tall hat, white jacket, a baguette that has seen battle."""
    reset()
    whites = mat("ChefWhite", "#FBF7EE", 0.7)
    bean("Body", whites, height=1.6, radius=0.45)
    for k in range(3):
        sphere(0.03, (0.12, 0.4, 0.6 + k * 0.2), mat("ChefButton", "#1B1F3B", 0.5), name="Button")
    sphere(0.3, (0, 0.03, 1.32), SKIN, scale=(1, 0.95, 0.95), name="Face")
    cyl(0.24, 0.32, (0, -0.02, 1.68), whites, name="Toque")
    sphere(0.3, (0, -0.02, 1.88), whites, scale=(1, 1, 0.6), name="ToquePuff")
    box((0.26, 0.04, 0.05), (0, 0.3, 1.23), mat("ChefMoustache", "#1B1F3B", 0.8), bevel=0.02, name="Moustache")
    torus(0.38, 0.04, (0, 0, 1.1), mat("Neckerchief", "#E63946", 0.6), name="Neckerchief")
    eyes(1.36, 0.27, 0.1, 0.07, 0.03)
    cyl(0.06, 0.75, (0.46, 0.2, 0.9), mat("Baguette", "#D9A05B", 0.7), rot=(math.radians(30), math.radians(15), 0), name="Baguette")
    limbs(0.45, 1.6, SKIN, "#1B1F3B", right=(0.46, 0.2, 0.8))
    export("ped_chef.glb")


def mime():
    """Stripes, white face, beret. Says nothing. Ever. Even when you run him over."""
    reset()
    import bpy
    shirt_w = mat("MimeWhite", "#FBF7EE", 0.7)
    bean("Body", shirt_w, height=1.55, radius=0.4)
    for k in range(5):
        torus(0.41, 0.035, (0, 0, 0.35 + k * 0.17), mat("MimeStripe", "#1B1F3B", 0.6), name="Stripe")
    sphere(0.3, (0, 0.03, 1.27), mat("MimeFace", "#FFFFFF", 0.4), scale=(1, 0.95, 0.95), name="Face")
    cyl(0.28, 0.07, (0.05, -0.02, 1.47), mat("Beret", "#1B1F3B", 0.8), rot=(0, 0.25, 0), name="Beret")
    sphere(0.025, (0.08, -0.02, 1.52), mat("Beret", "#1B1F3B", 0.8), name="BeretNub")
    box((0.12, 0.02, 0.03), (0, 0.3, 1.16), mat("MimeLips", "#D62828", 0.4), bevel=0.012, name="Lips")
    for sx in (-1, 1):
        box((0.012, 0.02, 0.09), (sx * 0.1, 0.29, 1.4), INK, bevel=0.0, name="Tear" if sx > 0 else "Brow")
    eyes(1.3, 0.27, 0.1, 0.07, 0.03)
    for sx in (-1, 1):  # white gloves up, against the invisible wall
        sphere(0.09, (sx * 0.32, 0.38, 1.05), mat("Glove", "#FFFFFF", 0.6), scale=(1, 0.5, 1.2), name="Glove")
    limbs(0.4, 1.55, SKIN, "#1B1F3B", hands=False)
    export("ped_mime.glb")


if __name__ == "__main__":
    for f in [businessman, jogger, granny, kid, dog_walker, worker, tourist, skater, courier, parent, chef, mime]:
        f()
    print("ALL PEOPLE DONE")
