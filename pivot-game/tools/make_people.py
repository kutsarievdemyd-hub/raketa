"""City folk for PIVOT!: pedestrians on the sidewalks (same bean style as the movers).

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
    export("ped_dog.glb")


if __name__ == "__main__":
    for f in [businessman, jogger, granny, kid, dog_walker]:
        f()
    print("ALL PEOPLE DONE")
