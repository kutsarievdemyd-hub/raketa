"""PIVOT! logo: chunky 3D letters with ink + cream sticker outlines, two movers carrying
the couch across the top, a packing-tape subtitle. Rendered with Cycles on a transparent
background.

    blender -b --python tools/make_logo.py -- OUT.png [WIDTH HEIGHT SAMPLES]
"""
import bpy, math, sys, os, mathutils

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
MODELS = os.path.join(ROOT, "godot", "assets", "models")
FONT = os.path.join(ROOT, "godot", "assets", "fonts", "LilitaOne-Regular.ttf")
argv = sys.argv[sys.argv.index("--") + 1:] if "--" in sys.argv else []
OUT = argv[0] if argv else "/tmp/logo.png"
W = int(argv[1]) if len(argv) > 1 else 2400
H = int(argv[2]) if len(argv) > 2 else 1200
SAMPLES = int(argv[3]) if len(argv) > 3 else 96

bpy.ops.wm.read_factory_settings(use_empty=True)
sc = bpy.context.scene


def hexcol(h, a=1.0):
    h = h.lstrip("#")
    c = [int(h[i:i + 2], 16) / 255.0 for i in (0, 2, 4)]
    return tuple(((x / 12.92) if x <= 0.04045 else ((x + 0.055) / 1.055) ** 2.4) for x in c) + (a,)


def mat_basic(name, col, rough=0.45, emit=0.0):
    m = bpy.data.materials.new(name)
    m.use_nodes = True
    b = m.node_tree.nodes["Principled BSDF"]
    b.inputs["Base Color"].default_value = hexcol(col)
    b.inputs["Roughness"].default_value = rough
    if emit > 0:
        b.inputs["Emission Color"].default_value = hexcol(col)
        b.inputs["Emission Strength"].default_value = emit
    return m


def mat_gradient(name, bottom, top, zmin, zmax):
    """Letter fill: warm vertical gradient (object Z) with a glossy top coat."""
    m = bpy.data.materials.new(name)
    m.use_nodes = True
    nt = m.node_tree
    b = nt.nodes["Principled BSDF"]
    b.inputs["Roughness"].default_value = 0.28
    b.inputs["Coat Weight"].default_value = 0.6
    b.inputs["Coat Roughness"].default_value = 0.12
    tc = nt.nodes.new("ShaderNodeTexCoord")
    sep = nt.nodes.new("ShaderNodeSeparateXYZ")
    mr = nt.nodes.new("ShaderNodeMapRange")
    mr.inputs["From Min"].default_value = zmin
    mr.inputs["From Max"].default_value = zmax
    ramp = nt.nodes.new("ShaderNodeValToRGB")
    ramp.color_ramp.elements[0].color = hexcol(bottom)
    ramp.color_ramp.elements[1].color = hexcol(top)
    ramp.color_ramp.elements[0].position = 0.1
    ramp.color_ramp.elements[1].position = 0.85
    nt.links.new(tc.outputs["Object"], sep.inputs[0])
    nt.links.new(sep.outputs["Y"], mr.inputs["Value"])
    nt.links.new(mr.outputs["Result"], ramp.inputs["Fac"])
    nt.links.new(ramp.outputs["Color"], b.inputs["Base Color"])
    return m


def mat_hull(name, col):
    """Inverted-hull outline: only the far side of the shell shows, as a flat colour."""
    m = bpy.data.materials.new(name)
    m.use_nodes = True
    nt = m.node_tree
    for n in list(nt.nodes):
        nt.nodes.remove(n)
    out = nt.nodes.new("ShaderNodeOutputMaterial")
    em = nt.nodes.new("ShaderNodeEmission")
    em.inputs["Color"].default_value = hexcol(col)
    em.inputs["Strength"].default_value = 1.0
    tr = nt.nodes.new("ShaderNodeBsdfTransparent")
    geo = nt.nodes.new("ShaderNodeNewGeometry")
    mix = nt.nodes.new("ShaderNodeMixShader")
    nt.links.new(geo.outputs["Backfacing"], mix.inputs["Fac"])
    nt.links.new(em.outputs[0], mix.inputs[1])
    nt.links.new(tr.outputs[0], mix.inputs[2])
    nt.links.new(mix.outputs[0], out.inputs["Surface"])
    return m


INK = mat_hull("ink", "#1E2A3A")
CREAM = mat_hull("cream", "#FFF6E4")
font = bpy.data.fonts.load(FONT)


def outline(obj, ink=0.055, cream=0.16):
    """Outlines are drawn by Freestyle (inner lines) and in post (sticker border)."""
    return
    base_mats = len(obj.data.materials)
    obj.data.materials.append(INK)
    obj.data.materials.append(CREAM)
    s1 = obj.modifiers.new("ink", "SOLIDIFY")
    s1.thickness = ink
    s1.offset = 1.0
    s1.use_flip_normals = True
    s1.use_rim = False
    s1.material_offset = base_mats
    s2 = obj.modifiers.new("cream", "SOLIDIFY")
    s2.thickness = cream
    s2.offset = 1.0
    s2.use_flip_normals = True
    s2.use_rim = False
    s2.material_offset = base_mats + 1


def letter(ch, x, y, rot, scale=1.0, fill=None):
    bpy.ops.object.text_add(location=(x, 0, y), rotation=(math.radians(90), 0, 0))
    t = bpy.context.object
    t.data.body = ch
    t.data.font = font
    t.data.size = 1.55 * scale
    t.data.extrude = 0.16
    t.data.bevel_depth = 0.035
    t.data.bevel_resolution = 3
    t.data.align_x = "CENTER"
    t.data.align_y = "BOTTOM"
    t.data.offset_x = 0
    t.data.materials.append(fill)
    t.rotation_euler[1] = math.radians(rot)
    bpy.ops.object.convert(target="MESH")
    m = bpy.context.object
    # pivot at the glyph's own centre, so spacing and tilts don't depend on side bearings
    bpy.ops.object.origin_set(type="ORIGIN_GEOMETRY", center="BOUNDS")
    m.location.z = y + m.dimensions.y * 0.5
    bpy.ops.object.shade_smooth()
    m.data.use_auto_smooth = True
    m.data.auto_smooth_angle = math.radians(40)
    outline(m)
    return m


def import_model(name, loc, rot=(0, 0, 0), scale=1.0):
    before = set(bpy.data.objects)
    bpy.ops.import_scene.gltf(filepath=os.path.join(MODELS, name + ".glb"))
    new = [o for o in bpy.data.objects if o not in before]
    root = bpy.data.objects.new(name + "_root", None)
    sc.collection.objects.link(root)
    for o in new:
        if o.parent is None:
            o.parent = root
    root.location = loc
    root.rotation_euler = [math.radians(a) for a in rot]
    root.scale = (scale, scale, scale)
    for o in []:
        if o.type == "MESH":
            o.data.materials.append(INK)
            mod = o.modifiers.new("ink", "SOLIDIFY")
            mod.thickness = 0.022 / scale
            mod.offset = 1.0
            mod.use_flip_normals = True
            mod.use_rim = False
            mod.material_offset = len(o.data.materials) - 1
    return root


# --- the word, letter by letter, each one bumped and tilted like it's being carried ---
fill = mat_gradient("fill", "#F24A12", "#FFB21A", 0.0, 1.4)
bang = mat_gradient("bang", "#E5484D", "#FF8A5B", 0.0, 1.5)
spec = [("P", 0.10, 6), ("I", 0.30, -5), ("V", 0.0, 3), ("O", 0.22, -6), ("T", 0.04, 5), ("!", 0.26, -10)]
objs = []
for ch, y, r in spec:
    objs.append(letter(ch, 0.0, y, 0.0, 1.25, bang if ch == "!" else fill))
bpy.context.view_layer.update()
widths = [o.dimensions.x for o in objs]
gap = 0.07
total = sum(widths) + gap * (len(objs) - 1)
x = -total / 2.0
LETTER_X = []
TOPS = []
for o, wd, (ch, y, r) in zip(objs, widths, spec):
    o.location.x = x + wd / 2.0
    o.rotation_euler[1] = math.radians(r)
    o.location.z = y + o.dimensions.y * 0.5
    LETTER_X.append(o.location.x)
    TOPS.append(y + o.dimensions.y)
    x += wd + gap
print("LETTERS", [round(v, 2) for v in LETTER_X], round(total, 2))
CAP = 1.25 * 1.55 * 0.72

# --- two movers hauling the couch over the top of the word ---
MS = 0.7
m1x, m2x = LETTER_X[1] - 0.05, LETTER_X[3] + 0.25
m1z, m2z = TOPS[1] - 0.03, TOPS[3] - 0.10
import_model("mover", (m1x, -0.1, m1z), (0, 0, 180 + 16), MS)
import_model("mover", (m2x, -0.1, m2z), (0, 0, 180 - 16), MS)
span = (m2x - m1x) + 0.25
cs = span / 2.0
head1, head2 = m1z + 1.64 * MS - 0.16, m2z + 1.64 * MS - 0.16
tilt = math.degrees(math.atan2(head2 - head1, m2x - m1x))
import_model("couch", ((m1x + m2x) / 2, 0.25, (head1 + head2) / 2 + 0.41 * cs), (0, -tilt, 0), cs)
import_model("vase", (LETTER_X[5] + 0.02, -0.1, TOPS[5] + 0.30 * 0.75 - 0.04), (0, -16, 0), 0.75)   # wobbling on the "!"
import_model("box", (LETTER_X[0] - 0.08, -0.05, TOPS[0] + 0.2), (0, 8, 14), 1.1)

# --- packing-tape subtitle ---
tape = mat_basic("tape", "#C98B4A", 0.35)
bpy.ops.mesh.primitive_plane_add(size=1, location=(0.05, 0.02, -0.62), rotation=(math.radians(90), math.radians(-1.5), 0))
strip = bpy.context.object
strip.scale = (6.4, 0.62, 1)
strip.data.materials.append(tape)
sol = strip.modifiers.new("thick", "SOLIDIFY")
sol.thickness = 0.03
outline(strip, 0.035, 0.09)
bpy.ops.object.text_add(location=(0.05, -0.02, -0.76), rotation=(math.radians(90), math.radians(-1.5), 0))
sub = bpy.context.object
sub.data.body = "A FRAGILE MOVERS GAME"
sub.data.font = font
sub.data.size = 0.36
sub.data.extrude = 0.01
sub.data.align_x = "CENTER"
sub.data.space_character = 1.12
sub.data.materials.append(mat_basic("subink", "#1E2A3A", 0.6))

# --- camera, light, render ---
cam_data = bpy.data.cameras.new("cam")
cam_data.lens = 58
cam = bpy.data.objects.new("cam", cam_data)
sc.collection.objects.link(cam)
cam.location = (0.0, -16.5, 0.95)
cam.rotation_euler = (math.radians(92.6), 0, 0)
sc.camera = cam

key = bpy.data.lights.new("key", "SUN")
key.energy = 2.6
key.angle = math.radians(8)
k = bpy.data.objects.new("key", key)
k.rotation_euler = (math.radians(40), math.radians(-28), math.radians(-20))
sc.collection.objects.link(k)
fillL = bpy.data.lights.new("fill", "AREA")
fillL.energy = 500
fillL.size = 10
fl = bpy.data.objects.new("fill", fillL)
fl.location = (6, -8, -2)
fl.rotation_euler = (math.radians(110), 0, math.radians(35))
sc.collection.objects.link(fl)

world = bpy.data.worlds.new("w")
world.use_nodes = True
world.node_tree.nodes["Background"].inputs["Color"].default_value = hexcol("#BFD8FF")
world.node_tree.nodes["Background"].inputs["Strength"].default_value = 0.75
sc.world = world

sc.render.use_freestyle = True
sc.render.line_thickness_mode = "ABSOLUTE"
sc.render.line_thickness = max(1.5, W / 700.0)
vl = sc.view_layers[0]
vl.use_freestyle = True
fs = vl.freestyle_settings
fs.crease_angle = math.radians(120)
ls = fs.linesets[0] if len(fs.linesets) else fs.linesets.new("lines")
ls.select_by_visibility = True
ls.select_by_edge_types = True
ls.visibility = "VISIBLE"
print("LINESETS", len(fs.linesets), fs.mode)
ls.select_silhouette = True
ls.select_border = True
ls.select_crease = True
if ls.linestyle is None:
    ls.linestyle = bpy.data.linestyles.new("ink")
ls.linestyle.color = hexcol("#1E2A3A")[:3]
ls.linestyle.thickness = 1.0

sc.render.engine = "CYCLES"
sc.cycles.device = "CPU"
sc.cycles.samples = SAMPLES
sc.cycles.use_denoising = False
sc.cycles.max_bounces = 4
sc.cycles.transparent_max_bounces = 16
sc.render.film_transparent = True
sc.render.resolution_x = W
sc.render.resolution_y = H
sc.render.image_settings.file_format = "PNG"
sc.render.image_settings.color_mode = "RGBA"
sc.view_settings.view_transform = "Standard"
sc.view_settings.look = "Medium High Contrast"
sc.render.filepath = OUT
bpy.ops.render.render(write_still=True)
print("LOGO", OUT)
