"""The average colour of every texture, for bits of rubble (scripts/tones.gd). Run it after make_textures.py."""
import glob
import os
import re

import numpy as np
from PIL import Image

HERE = os.path.dirname(os.path.abspath(__file__))
GAME = os.path.join(HERE, "..", "godot")
LIFT = eval(re.search(r"^LIFT = (.*)$", open(os.path.join(HERE, "town_layers.py")).read(), re.M).group(1))
out = ['## The average colour of every texture (written by tools/make_tones.py).', 'extends RefCounted', '', 'const OF := {']
for p in sorted(glob.glob(os.path.join(GAME, "assets/textures/*_albedo.jpg"))):
    name = os.path.basename(p)[:-len("_albedo.jpg")]
    a = np.asarray(Image.open(p).convert("RGB").resize((64, 64), Image.BOX), dtype=np.float64) / 255.0
    a = np.minimum(a * np.array(LIFT.get(name, (1, 1, 1))), 1.0)
    lin = np.where(a <= 0.04045, a / 12.92, ((a + 0.055) / 1.055) ** 2.4).mean(axis=(0, 1))
    c = np.where(lin <= 0.0031308, lin * 12.92, 1.055 * lin ** (1 / 2.4) - 0.055)
    out.append('\t"%s": Color(%.3f, %.3f, %.3f),' % (name, *c))
out += ["}", ""]
open(os.path.join(GAME, "scripts/tones.gd"), "w").write("\n".join(out))
