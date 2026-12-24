#!/usr/bin/env python3
"""The font of the signs out in the world: Fredoka (SIL OFL) at the weight they use, as a plain font whose
letters are one outline each. (In the variable one a t is two strokes laid across each other, and a
distance field made of that has a nick at every crossing.) Then letters_bake.gd draws the sheet of letters.

  pip install fonttools skia-pathops
  python3 make_signfont.py && cd ../godot && godot --headless --import && godot --headless --script ../tools/letters_bake.gd
"""
import os

from fontTools.ttLib import TTFont
from fontTools.varLib import instancer

HERE = os.path.dirname(os.path.abspath(__file__))
FONTS = os.path.join(HERE, "..", "godot", "assets", "fonts")

f = TTFont(os.path.join(FONTS, "Fredoka-Variable.ttf"))
g = instancer.instantiateVariableFont(f, {"wght": 650, "wdth": 100}, overlap=instancer.OverlapMode.REMOVE)
for n in g["name"].names:
	if n.nameID in (1, 4, 16):
		n.string = "Fredoka Signs"
	elif n.nameID == 6:
		n.string = "Fredoka-Signs"
g.save(os.path.join(HERE, "arch_raw", "Fredoka-Signs.ttf"))
print("Fredoka-Signs.ttf: %d letters" % len(g.getGlyphOrder()))
