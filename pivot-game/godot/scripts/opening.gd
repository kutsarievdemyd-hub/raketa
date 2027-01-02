## How the story begins (STORY_CONCEPT.md): a new mayor, elected by one vote (his own, 412 times), stamps CUT on the fire
## brigade, the police, the hospital, the army and all of I.T., and then twenty telephones ring for somebody and there's
## nobody left to send. But for the movers.
##
## Played once, when somebody starts the story for the first time (never in free roam), in the real town with a few things
## put up for it (tools/make_opening.py), to music of its own (tools/make_opening_sounds.py). Everybody sees their own, and
## may skip it. What's in a shot only depends on how far into it we are, so it can be looked at from anywhere (`seek`).
extends Node3D

const Art = preload("res://scripts/art.gd")
const Arch = preload("res://scripts/arch.gd")
const Folk = preload("res://scripts/folk.gd")
const CarModel = preload("res://scripts/car_model.gd")
const Career = preload("res://scripts/career.gd")
const Cars = preload("res://scripts/cars.gd")
const Heaven = preload("res://scripts/heaven.gd")
const Police = preload("res://scripts/police.gd")
const UI = preload("res://scripts/ui.gd")

const INK := Color("#1B1F2A")
const CREAM := Color("#FFF8E7")
const RED := Color("#D3332C")
const GREEN := Color("#2E9E57")
const GOLD := Color("#FFC94A")
const WHO := Color("#FFD27A")          # whoever's talking: the little tab over their bubble
const SKIP := 0.7                      # s the key has to be held

## [what's shown, s]. (Up to "won" that's the length of the march; from "fire" to "statue" that of the tiptoeing, whose
## thumps are where the stamps come down: make_opening_sounds.py.)
const SHOTS := [["crowd", 5.0], ["old", 3.6], ["skimp", 4.6], ["score", 4.4], ["won", 4.0],
	["fire", 4.0], ["police", 4.0], ["hospital", 4.0], ["army", 4.0], ["it", 6.0], ["statue", 5.0],
	["phones", 5.6], ["board", 6.4], ["ohno", 2.2], ["asleep", 4.2], ["out", 6.2], ["title", 4.8]]
## What gets cut: [shot, what it says on the form, what it cost, s until the stamp]
const FORMS := {"fire": ["FIRE BRIGADE", "$ 412,000", 2.5], "police": ["POLICE", "$ 388,000", 2.5], "hospital": ["HOSPITAL", "$ 950,000", 2.5], "army": ["ARMY", "$ 2,300,000", 2.5],
	"it": ["I.T. DEPARTMENT", "$ 19.99", 4.5], "statue": ["GOLDEN STATUE OF ME", "$ 4,069,999", 2.5]}

const PARK := Vector3(-6.0, 0.0, 119.9)      # the stage
const STATION := Vector3(-184.6, 0.0, 147.4) # the crate for the caps, on the way to the police's door
const WARD := Vector3(1.6, 0.0, 92.4)        # all that's left of the hospital
const QUAY := Vector3(113.0, 0.0, 372.0)     # where the army's going
const PLINTH := Vector3(-6.0, 0.0, 89.5)
const ROOM := Vector3(-6.0, 62.0, 105.0)     # the two rooms hang in the air over the park (nobody sees them from outside)
const YARD := Vector3(64.0, 0.0, 373.0)      # the movers' truck

signal over

var world: Node3D
var t := 0.0
var held := 0.0                # how long the key to skip it's been down
var left := false              # it's over, or skipped: only fading out
var cam: Camera3D
var _shot := -1
var _u := 0.0                  # s into the shot
var _done := {}                # what has happened once in this shot
var _shake := 0.0
var _sheet: Control
var _layer: CanvasLayer
var _music: AudioStreamPlayer
var _sets := {}                # shot's set -> Node3D
var _cast := {}                # name -> Folk
var _bits := {}                # name -> Node3D
var _hid: Array = []           # people of the town who stood in the way
var _room_env: Environment
var _fade := 0.0
var _hour := ""
var _length := 0.0
var _logo: Texture2D
var _mute := false             # only trying it out, behind the loading card


## Is it time for it? (`job`: the story's, not a day off.)
static func due(world_: Node3D) -> bool:
	if Net.automated():
		return OS.get_environment("PIVOT_OPENING") != ""
	return not world_.free_roam and (Net.opening_again or not bool(Career.all().get("opening", false)))


func _ready() -> void:
	name = "Opening"
	for s in SHOTS:
		_length += float(s[1])
	_hour = world.hour
	if _hour != "day":
		world._time_of_day("day")
	cam = Camera3D.new()
	cam.far = Net.FAR
	cam.near = 0.05
	add_child(cam)
	_room_env = (world._env as Environment).duplicate()
	_room_env.background_mode = Environment.BG_COLOR
	_room_env.background_color = Color.BLACK
	_room_env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	_room_env.ambient_light_color = Color("#C9CFE0")
	_room_env.ambient_light_energy = 0.38
	_room_env.fog_enabled = false
	_music = AudioStreamPlayer.new()
	_music.volume_db = linear_to_db(maxf(0.0001, Net.music_volume)) - 3.0
	add_child(_music)
	_layer = CanvasLayer.new()
	_layer.layer = 0           # (under the HUD, which has the pause menu and the bubbles)
	add_child(_layer)
	_sheet = Sheet.new()
	_sheet.play = self
	_layer.add_child(_sheet)
	_stage()
	_cuts()
	_rooms()
	_truck()
	for k in _sets:
		_sets[k].visible = false
	_sheet.visible = false


# ------------------------------------------------------------------ what it's played on, and by whom

## One of the models (tools/make_opening.py), to look at only.
func _put(n: String, on: Node3D, pos := Vector3.ZERO, yaw := 0.0) -> Node3D:
	var b: Resource = Arch.book(n)
	var root := Node3D.new()
	root.transform = Transform3D(Basis(Vector3.UP, yaw), pos)
	on.add_child(root)
	var mi := MeshInstance3D.new()
	mi.mesh = b.whole
	root.add_child(mi)
	if b.fine != null:
		root.add_child(Arch.fine(b))
	if b.shadow != null:
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		var sh := MeshInstance3D.new()
		sh.mesh = b.shadow
		sh.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_SHADOWS_ONLY
		root.add_child(sh)
	return root


func _spot(n: String, what: String, i := 0) -> Array:
	return Arch.book(n).spots[what][i]


func _who(key: String, kind: String, on: Node3D, pos: Vector3, yaw := 0.0, pose := "stand", looks := 0) -> Node3D:
	var f: Node3D = Folk.make(kind, looks)
	on.add_child(f)
	f.position = pos
	f.rotation.y = yaw
	f.act(pose)
	f._apply(1.0, true)
	_cast[key] = f
	return f


func _scene(key: String, pos: Vector3, basis_ := Basis()) -> Node3D:
	var n := Node3D.new()
	n.name = "Set_" + key
	n.transform = Transform3D(basis_, pos)
	add_child(n)
	_sets[key] = n
	return n


func _prop(n: String, on: Node3D, pos: Vector3, yaw := 0.0) -> Node3D:
	var m := Art.model(n)
	on.add_child(m)
	m.position = pos
	m.rotation.y = yaw
	return m


## Writing on a board: seen from -z.
func _write(on: Node3D, pos: Vector3, text: String, high: float, c: Color, side := PI) -> Label3D:
	var l: Label3D = Art.label(on, pos, text, 96, c, false)
	l.outline_size = 0
	l.pixel_size = high / 96.0
	l.rotation.y = side
	return l


const CROWD := ["ped_business", "ped_granny", "ped_punk", "ped_teacher", "ped_chef", "ped_farmer", "ped_lady", "ped_student", "ped_biker", "ped_nun", "ped_clerk", "ped_fisher", "ped_worker", "ped_waiter",
	"ped_tourist", "ped_grandpa", "ped_office", "ped_barista", "ped_mechanic", "ped_hair", "ped_pilot", "ped_jogger", "ped_mime", "ped_courier"]

func _stage() -> void:
	var s := _scene("stage", PARK)
	_put("op_stage", s)
	var rng := RandomNumberGenerator.new()
	rng.seed = 412
	for i in CROWD.size():
		var row := i / 8
		var x := (i % 8 - 3.5) * 1.18 + rng.randf_range(-0.25, 0.25) + (0.5 if row % 2 == 1 else 0.0)
		var f := _who("crowd%d" % i, CROWD[i], s, Vector3(x, 0.02, -4.6 - row * 1.15 + rng.randf_range(-0.2, 0.2)), PI + rng.randf_range(-0.15, 0.15),
			["stand", "cross", "akimbo", "phone2", "lean", "behind", "clasp", "stand"][rng.randi() % 8], rng.randi() % 1000)
		f.set_meta("pose", f.doing)
	var old := _spot("op_stage", "old")
	_prop("armchair", s, Vector3(old[0], old[1], old[2] + 0.1), 0.0)
	var m := _who("old", "ped_mayor", s, Vector3(old[0], old[1], old[2] - 0.02), 0.0, "slouch")
	m.hold = ""
	m.asleep = true
	m.idle = false
	m.set_meta("bubble_h", 1.55)
	var sk := _spot("op_stage", "skimp")
	# (on a crate: the lectern was built for the other one)
	_who("skimp", "ped_skimp", s, Vector3(sk[0], sk[1] + 0.24, sk[2]), 0.0, "stand")
	Art.mesh_box(s, Vector3(sk[0], sk[1] + 0.12, sk[2] + 0.05), Vector3(0.6, 0.24, 0.5), Art.surface("wood", 1.0, Color(0.9, 0.7, 0.5)))
	for i in 3:
		var b := _spot("op_stage", "band", i)
		var who: String = ["ped_grandpa", "ped_teacher", "ped_student"][i]
		var f := _who("band%d" % i, who, s, Vector3(b[0], b[1], b[2]), -0.35, "work" if i == 1 else "till", 40 + i)
		f.hold = ""
		var ins := _put("op_drum" if i == 1 else "op_tuba", f, Vector3(0, 0.84, -0.46) if i == 1 else Vector3(0.02, 1.27, -0.27))
		ins.scale = Vector3.ONE * (1.0 if i == 1 else 0.9 if i == 0 else 0.6)
		_bits["ins%d" % i] = ins
	for i in 2:
		var at := _spot("op_stage", "score", i)
		_bits["score%d" % i] = _write(s, Vector3(at[0], at[1], at[2] - 0.004), "0", 0.82, GOLD)
	var conf := MeshInstance3D.new()
	var q := BoxMesh.new()
	q.size = Vector3(0.09, 0.004, 0.06)
	conf.mesh = q
	conf.material_override = Art.flat(Color("#E8432E"), 0.7)
	s.add_child(conf)
	_bits["confetti"] = conf


func _cuts() -> void:
	# the fire brigade, with its pole
	var f := Transform3D(Basis(Vector3.UP, PI), Vector3(42.8, 0, 18.5))
	for lm in world.anchors.get("landmarks", []):
		if lm["kind"] == "fire":
			f = lm["frame"]
			break
	var s := _scene("fire", f * Vector3(-1.9, 0, -1.25), f.basis.orthonormalized())
	var crew := Node3D.new()
	s.add_child(crew)
	_bits["crew"] = crew
	# (they walk along the front of the station, -x to the right of whoever looks at it)
	_put("op_pole", crew, Vector3(0, 1.43, 0.20), PI / 2)
	for i in 4:
		var p := _who("fire%d" % i, "ped_fire", crew, Vector3(1.95 - i * 1.3, 0.0, 0.0), PI / 2, "walk", i * 7)
		p.hold = "plank"
	_who("fire4", "ped_fire", crew, Vector3(4.3, 0, -0.3), PI / 2, "walk", 99).hold = "bag"

	# the police, without their caps
	s = _scene("police", STATION, Basis(Vector3.UP, -PI / 2))
	_put("op_caps", s)
	_bits["cap"] = _put("op_cap", s, Vector3.ZERO)
	_who("officer", "ped_officer", s, Vector3(-1.45, 0, 0.35), -1.2, "stand")
	var sg := _who("sarge", "ped_sarge", s, Vector3(1.55, 0, 0.15), 0.45, "clasp")
	var d: MeshInstance3D = Police._doughnut(0.20)
	sg.add_child(d)
	d.position = Vector3(0, 1.02, -0.36)
	d.rotation = Vector3(-PI / 2, 0, 0)
	_who("cop2", "ped_police", s, Vector3(-2.5, 0, 1.3), -0.9, "cross")

	# the hospital
	s = _scene("hospital", WARD)
	_prop("bench", s, Vector3.ZERO, 0.0)
	_who("doctor", "ped_doctor", s, Vector3(0.42, 0.0, 0.0), 0.0, "sit").hold = "clipboard"
	_cast["doctor"].sits_with = true
	_bits["bones"] = _put("op_bones", s, Vector3(-0.42, 0.47, 0.0))
	var board := Node3D.new()
	s.add_child(board)
	board.position = Vector3(1.75, 0, 0.35)
	board.rotation.y = -0.18
	Art.mesh_box(board, Vector3(0, 0.85, 0.05), Vector3(0.07, 1.7, 0.07), Art.surface("wood", 1.4, Color(0.62, 0.45, 0.30)))
	Art.mesh_box(board, Vector3(0, 1.45, 0), Vector3(1.15, 0.72, 0.03), Art.surface("cardboard", 1.1, Color(0.95, 0.84, 0.66)))
	_write(board, Vector3(0, 1.60, -0.02), "HOSPITAL", 0.19, RED)
	_write(board, Vector3(0, 1.38, -0.02), "(new building)", 0.10, INK)
	_write(board, Vector3(0, 1.22, -0.02), "BRING YOUR OWN PLASTER", 0.064, INK)

	# the army, off to its new owner
	s = _scene("army", QUAY, Basis(Vector3.UP, PI / 2))
	var tow := CarModel.make("car_pickup", Color("#C8D0D4"), true)
	tow.set_range(200.0)
	s.add_child(tow)
	tow.position = Vector3(0, 0, -2.6)
	_bits["tow"] = tow
	# (its new owner: she wanted something for the garden)
	var buyer: Node3D = Folk.make("ped_granny", 3)
	tow.add_child(buyer)
	buyer.seat_at(Cars.seat("car_pickup", 0), "drive", 1.0)
	_put("op_tank", s, Vector3(0, 0, 3.4))
	var rope := MeshInstance3D.new()
	var cy := CylinderMesh.new()
	cy.top_radius = 0.022
	cy.bottom_radius = 0.022
	cy.height = 1.5
	cy.radial_segments = 6
	rope.mesh = cy
	rope.material_override = Art.flat(Color("#C9AE7C"), 0.9)
	s.add_child(rope)
	rope.position = Vector3(0, 0.52, 0.80)
	rope.rotation.x = PI / 2
	_who("soldier", "ped_soldier", s, Vector3(0.2, 0, 7.0), 0.0, "stroll")

	# a monument to saving
	s = _scene("statue", PLINTH)
	_put("op_plinth", s)
	var g := _who("gold", "ped_skimp", s, Vector3(0, 1.84, 0), 0.0, "akimbo")
	g.still = true
	var gold := StandardMaterial3D.new()
	gold.albedo_color = Color("#F2B632")
	gold.metallic = 0.85
	gold.roughness = 0.24
	g.mi.material_override = gold
	g.scale = Vector3.ONE * 1.45
	_who("proud", "ped_skimp", s, Vector3(2.35, 0.0, -0.9), 0.12, "akimbo")
	_who("fan", "ped_granny", s, Vector3(-2.6, 0.0, -1.3), -0.9, "stand", 8)


func _rooms() -> void:
	var s := _scene("it", ROOM, Basis(Vector3.UP, PI))
	_put("op_it", s)
	var nerd := _spot("op_it", "nerd")
	_who("nerd", "ped_nerd", s, Vector3(nerd[0], 0.0, nerd[2]), PI, "desk")
	var pl := _spot("op_it", "plug")
	_bits["plug"] = _put("op_plug", s, Vector3(pl[0], pl[1], pl[2]))
	_who("puller", "ped_skimp", s, Vector3(pl[0] + 0.02, 0, pl[2] - 0.52), PI, "kneel")
	_lamp("itlamp", s, Vector3(0.2, 2.45, -0.3), Color("#E4EEFF"), 2.6, 7.5)
	var scr := MeshInstance3D.new()
	var q := QuadMesh.new()
	q.size = Vector2(0.37, 0.29)
	scr.mesh = q
	var m := StandardMaterial3D.new()
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.albedo_color = Color("#3FBF8A")
	scr.material_override = m
	scr.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var at := _spot("op_it", "screen")
	s.add_child(scr)
	scr.position = Vector3(at[0], at[1], at[2] - 0.004)
	scr.rotation.y = PI
	_bits["screen"] = scr
	# (in the dark there's only the whites of their eyes)
	var white := StandardMaterial3D.new()
	white.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	white.albedo_color = Color("#F4F6FA")
	var black := white.duplicate()
	black.albedo_color = Color("#101218")
	for k in ["nerd", "puller"]:
		var e := Node3D.new()
		s.add_child(e)
		for x in [-0.075, 0.075]:
			for r in [[0.062, 0.0, white], [0.028, -0.046, black]]:
				var b := MeshInstance3D.new()
				var sp := SphereMesh.new()
				sp.radius = r[0]
				sp.height = r[0] * 2.0
				sp.radial_segments = 20
				sp.rings = 10
				b.mesh = sp
				b.material_override = r[2]
				b.position = Vector3(x, 0, r[1])
				b.scale = Vector3(1.0, 1.25, 1.0)
				b.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
				e.add_child(b)
		_bits["eyes_" + k] = e

	s = _scene("room", ROOM, Basis(Vector3.UP, PI))
	_put("op_room", s)
	var dot := _spot("op_room", "dot")
	_who("dot", "ped_dot", s, Vector3(dot[0], 0.03, dot[2]), 0.0, "desk").set_meta("bubble_h", 1.62)
	var phones: Array = Arch.book("op_room").spots["phone"]
	for i in phones.size():
		var p: Array = phones[i]
		_bits["phone%d" % i] = _put(["op_phone_r", "op_phone_c", "op_phone_t", "op_phone_k"][(i * 7) % 4], s, Vector3(p[0], p[1], p[2]), float(p[3]))
	_lamp("dotlamp", s, Vector3(0, 2.25, -0.1), Color("#FFE2B4"), 3.2, 8.0)
	_lamp("dotfill", s, Vector3(0.6, 1.7, -2.6), Color("#FFEBD0"), 0.9, 6.0)
	(_bits["dotfill"] as OmniLight3D).shadow_enabled = false
	var bd := _spot("op_room", "board")
	for i in LIST.size():
		var y := float(bd[1]) + 0.90 - i * 0.132
		var small: bool = LIST[i][1] != ""
		var l := _write(s, Vector3(float(bd[0]) + 1.32, y, float(bd[2]) - 0.006), LIST[i][0], 0.125, Color("#F3F1E6"))
		l.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
		if small:
			var r := _write(s, Vector3(float(bd[0]) + 0.50, y - 0.008, float(bd[2]) - 0.006), LIST[i][1], 0.085, Color("#F3D77A"))
			r.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
		var line := Art.mesh_box(s, Vector3.ZERO, Vector3(1.0, 0.016, 0.004), Art.flat(Color("#F3F1E6"), 0.9))
		line.position = Vector3(float(bd[0]) + 1.36, y - 0.004, float(bd[2]) - 0.012)
		line.rotation.z = [0.02, -0.014, 0.01, -0.02, 0.016, -0.01, 0.0][i]
		line.visible = false
		_bits["line%d" % i] = line


const LIST := [["FIRE BRIGADE", ""], ["POLICE", ""], ["HOSPITAL", ""], ["ARMY", ""], ["I.T.", ""], ["LIFEGUARD", "(can't swim)"], ["MOVERS", "(1 star)"]]


func _lamp(key: String, on: Node3D, pos: Vector3, col: Color, energy: float, reach: float) -> void:
	var l := OmniLight3D.new()
	l.light_color = col
	l.light_energy = energy
	l.omni_range = reach
	l.shadow_enabled = true
	l.omni_attenuation = 1.1
	on.add_child(l)
	l.position = pos
	l.set_meta("full", energy)
	_bits[key] = l


func _truck() -> void:
	# (its back to the sun: one can look right in)
	var s := _scene("truck", YARD, Basis(Vector3.UP, PI))
	var v := CarModel.make("truck_movers", null, true)
	v.set_range(220.0)
	s.add_child(v)
	_bits["truck"] = v
	v.turn("Ramp", Basis(Vector3.RIGHT, deg_to_rad(19.7)))
	var couch := Node3D.new()
	s.add_child(couch)
	_bits["couch"] = couch
	_prop("couch", couch, Vector3.ZERO, PI)
	for i in 3:
		var f := _who("mover%d" % i, ["mover", "mover2", "mover3"][i], couch, Vector3((i - 1) * 0.60, 0.0, 0.0), PI, "slouch")
		f.colour(Net.COLORS[i])
	var f := _who("mover3", "mover4", s, Vector3(-0.72, 0.84, 1.55), PI - 0.5, "dazed")
	f.colour(Net.COLORS[3])
	_prop("box", s, Vector3(0.70, 0.81, 1.75), 0.3)
	_bits["call"] = _put("op_phone_r", s, Vector3(0.70, 1.23, 1.75), PI + 0.3)


# ------------------------------------------------------------------ running it

## Behind the loading card: every shot is drawn once without a sound, so nothing has to be fetched or compiled while it runs.
func rehearse() -> void:
	_mute = true
	cam.make_current()
	for k in SHOTS.size():
		_go(k)
		for u in [0.1, float(SHOTS[k][1]) * 0.5, float(SHOTS[k][1]) - 0.2]:
			_act(u)
			await get_tree().process_frame
			if world == null:
				return
	_mute = false
	_shot = -1
	t = 0.0
	_sheet.visible = true
	seek(0.0)

func _process(delta: float) -> void:
	if world == null or _shot < 0 or Net.covered() or world.hud.paused:
		if _music != null:
			_music.stream_paused = true
		return
	_music.stream_paused = false
	var down := Input.is_physical_key_pressed(KEY_SPACE) or Input.is_physical_key_pressed(KEY_ENTER) or Input.is_joy_button_pressed(0, JOY_BUTTON_A)
	held = held + delta if down and not world.test_mode else maxf(0.0, held - delta * 2.0)
	if held > SKIP and not left:
		_leave()
	if left:
		_fade = minf(1.0, _fade + delta / 0.45)
		_music.volume_db -= delta * 60.0
		_sheet.queue_redraw()
		if _fade >= 1.0:
			_end()
		return
	if not cam.current:
		cam.make_current()
	seek(t + delta)


## On to `at` seconds.
func seek(at: float) -> void:
	var dt := clampf(at - t, 0.0, 0.1)
	t = at
	var from := 0.0
	var k := 0
	while k < SHOTS.size() - 1 and at >= from + float(SHOTS[k][1]):
		from += float(SHOTS[k][1])
		k += 1
	if at >= _length:
		_leave()
		return
	if k != _shot:
		_go(k)
	_act(at - from)
	_shake = maxf(0.0, _shake - dt * 2.6)
	_sheet.queue_redraw()


func now() -> String:
	return SHOTS[_shot][0]


const PLACE := {"crowd": "stage", "old": "stage", "skimp": "stage", "score": "stage", "won": "stage", "phones": "room", "board": "room", "ohno": "room", "asleep": "truck", "out": "truck", "title": ""}

func _go(k: int) -> void:
	_shot = k
	_done = {}
	_shake = 0.0
	var key: String = SHOTS[k][0]
	var place: String = PLACE.get(key, key)
	for s in _sets:
		_sets[s].visible = s == place
	var room := place in ["it", "room"]
	cam.environment = _room_env if room else null
	world._sun.visible = not room
	_room_env.ambient_light_energy = 0.38
	if world.anchors.get("traffic") is Node3D:
		world.anchors["traffic"].visible = key != "fire"      # (they'd drive through the camera)
	for f in _hid:
		if is_instance_valid(f):
			f.visible = true
	_hid.clear()
	if place != "" and not room:
		var mid: Vector3 = _sets[place].global_position
		for f: Node3D in Folk.all:
			if f.is_visible_in_tree() and not is_ancestor_of(f) and f.global_position.distance_to(mid) < (13.0 if place == "stage" else 9.0):
				f.visible = false
				_hid.append(f)
	world.voice.bubbles.clear()
	match key:
		"crowd":
			_tune("op_march")
		"fire":
			_tune("op_cuts")
		"phones":
			_music.stop()
		"title":
			_tune("op_title")


func _tune(n: String) -> void:
	if _mute:
		return
	var s: AudioStream = load("res://assets/audio/%s.ogg" % n)
	if s is AudioStreamOggVorbis:
		s.loop = false
	_music.stream = s
	_music.play()


## Once, `when` seconds into the shot.
func _once(when: float, key: String, f: Callable) -> void:
	if _u >= when and not _done.has(key) and not _mute:
		_done[key] = true
		if _u < when + 0.6:          # (jumped over it: it's past)
			f.call()


func _say(when: float, who: String, line: String, tag := "", col := WHO) -> void:
	_once(when, "say" + line, func() -> void:
		var n: Node3D = _cast[who] if _cast.has(who) else _bits[who]
		world.voice.say(n, line, tag, col, true))


func _sound(when: float, id: String, db := 0.0, pitch := 1.0) -> void:
	_once(when, "snd%s%.2f" % [id, when], func() -> void: world.sfx.play(id, db, pitch))


## From one place to another, slowly off and slowly there.
func _look(a: Vector3, at: Vector3, b: Vector3, bt: Vector3, k: float, fov := 50.0, fov2 := -1.0) -> void:
	k = smoothstep(0.0, 1.0, k)
	var p := a.lerp(b, k)
	var q := at.lerp(bt, k)
	if _shake > 0.0:
		p += Vector3(sin(t * 91.0), sin(t * 117.0 + 1.0), sin(t * 83.0 + 2.0)) * _shake * 0.05
	cam.fov = fov if fov2 < 0.0 else lerpf(fov, fov2, k)
	cam.look_at_from_position(p, q)


func _act(u: float) -> void:
	_u = u
	var s: Node3D = _sets.get(PLACE.get(now(), now()))
	var x := s.global_transform if s != null else Transform3D()
	match now():
		"crowd":
			_band()
			for i in 2:
				(_bits["score%d" % i] as Label3D).text = "0"
			_look(x * Vector3(1.5, 7.6, -19.5), x * Vector3(0.0, 2.2, 0.0), x * Vector3(-0.6, 2.3, -11.6), x * Vector3(0.0, 2.35, 0.0), u / 4.6, 52.0)
		"old":
			_band()
			_cast["skimp"].act("stand")
			_cast["old"].act("slouch")
			_sound(0.3, "snore", -4.0)
			_say(0.5, "old", "Zzzzz...", "The mayor")
			_look(x * Vector3(2.9, 2.35, -3.3), x * Vector3(4.05, 2.0, 0.3), x * Vector3(3.3, 2.25, -2.5), x * Vector3(4.05, 2.0, 0.3), u / 3.4, 42.0)
		"skimp":
			_band()
			var f: Node3D = _cast["skimp"]
			f.act("wave" if u < 1.3 else "point" if u < 3.0 else "akimbo")
			_say(0.5, "skimp", "Vote for me! It's cheap. I know, I've done it 411 times today.", "Skimpton")
			_look(x * Vector3(-0.9, 2.5, -4.2), x * Vector3(-2.2, 2.45, 1.0), x * Vector3(-1.5, 2.6, -3.3), x * Vector3(-2.2, 2.5, 1.0), u / 4.4, 44.0)
		"score":
			_band()
			var n := clampi(int(411.0 * minf(1.0, u / 2.2)), 0, 411)
			(_bits["score0"] as Label3D).text = str(n)
			(_bits["score1"] as Label3D).text = str(n if u < 3.1 else 412)
			if n < 411:
				_once(floorf(u * 12.0) / 12.0, "tick%d" % int(u * 12.0), func() -> void: world.sfx.play("step", -14.0, 1.6))
			_sound(3.1, "bell", -4.0, 1.15)
			_once(3.1, "jolt", func() -> void: _shake = 0.4)
			var hop := exp(-(u - 3.1) * 5.0) if u > 3.1 else 0.0
			(_bits["score1"] as Label3D).scale = Vector3.ONE * (1.0 + 0.35 * hop)
			_look(x * Vector3(0.0, 2.9, -3.6), x * Vector3(0.0, 3.0, 3.0), x * Vector3(0.0, 2.85, -2.6), x * Vector3(0.0, 2.95, 3.0), u / 4.2, 56.0)
		"won":
			_band(u < 1.9)
			(_bits["score0"] as Label3D).text = "411"
			(_bits["score1"] as Label3D).text = "412"
			_cast["skimp"].act("cheer")
			_cast["old"].asleep = true
			for i in CROWD.size():
				var f: Node3D = _cast["crowd%d" % i]
				f.act("cheer" if i == 9 and u > 0.5 else String(f.get_meta("pose")))
			# one piece of confetti: there was money for one
			var c: Node3D = _bits["confetti"]
			c.visible = u > 0.5
			var v := u - 0.5
			c.position = Vector3(-1.9 + 0.22 * sin(v * 3.1), 4.15 - v * 0.60, 0.25 + 0.10 * cos(v * 2.3))
			c.rotation = Vector3(v * 5.0, v * 3.1, v * 4.0)
			_look(x * Vector3(-1.2, 2.2, -3.4), x * Vector3(-2.2, 2.75, 1.0), x * Vector3(-1.4, 2.1, -3.9), x * Vector3(-2.1, 2.70, 1.0), u / 3.8, 46.0)
		"fire":
			var go := 2.4 - u * 1.25
			var crew: Node3D = _bits["crew"]
			crew.position = Vector3(go, 0, 0)
			for i in 5:
				_cast["fire%d" % i].walk("walk", u * 1.25 + i * 0.37)
			_say(0.5, "fire1", "So now we take the stairs?", "Firefighter")
			_look(x * Vector3(0.6, 1.5, -6.6), x * Vector3(1.2, 1.55, 0.4), x * Vector3(0.0, 1.55, -6.4), x * Vector3(-0.3, 1.55, 0.4), u / 4.0, 52.0)
		"police":
			var k := clampf((u - 0.5) / 0.75, 0.0, 1.0)
			var cap: Node3D = _bits["cap"]
			cap.position = Vector3(-1.1, 1.25, 0.05).lerp(Vector3(0.02, 0.86, 0.0), k) + Vector3(0, sin(k * PI) * 0.75, 0)
			cap.rotation = Vector3(k * 6.6, k * 2.0, 0.2)
			_cast["officer"].act("reach" if u < 0.55 else "clasp" if u < 2.0 else "stand")
			_sound(1.2, "thud", -12.0, 1.4)
			_cast["officer"].watching = cap if u < 1.4 else _cast["sarge"]
			_say(1.3, "sarge", "The doughnut stays with ME.", "Sarge")
			_look(x * Vector3(0.4, 1.5, -4.4), x * Vector3(0.1, 1.02, 0.2), x * Vector3(0.9, 1.5, -3.6), x * Vector3(0.45, 1.06, 0.2), u / 4.0, 48.0)
		"hospital":
			_cast["doctor"].glance(0.9 if u > 1.6 and u < 3.0 else -0.5)
			_say(0.4, "doctor", "Number two, please!", "Doctor")
			var b: Node3D = _bits["bones"]
			b.rotation.z = -0.16 * smoothstep(1.5, 1.8, u) + 0.02 * sin(u * 30.0) * exp(-maxf(0.0, u - 1.8) * 4.0) * float(u > 1.8)
			_sound(1.6, "rattle", -12.0, 1.5)
			_look(x * Vector3(0.9, 1.45, -4.2), x * Vector3(0.60, 0.78, 0.0), x * Vector3(0.5, 1.40, -3.6), x * Vector3(0.50, 0.78, 0.0), u / 4.0, 46.0)
		"army":
			s.position = QUAY + Vector3(2.6 - u * 1.5, 0, 0)
			x = s.global_transform
			(_bits["tow"] as Node3D).roll(u * 1.5 / 0.37)
			_cast["soldier"].walk("stroll", u * 1.5)
			_say(0.4, "soldier", "Goodbye, Susan.", "The army")
			_look(QUAY + Vector3(6.2, 1.9, -7.4), QUAY + Vector3(4.8, 1.0, 0.4), QUAY + Vector3(5.4, 1.7, -7.0), QUAY + Vector3(2.6, 1.0, 0.4), u / 4.0, 58.0)
		"it":
			var dark := u > 1.6
			for l in ["itlamp"]:
				(_bits[l] as Light3D).light_energy = 0.0 if dark else float(_bits[l].get_meta("full"))
			_room_env.ambient_light_energy = 0.028 if dark else 0.38
			(_bits["screen"] as Node3D).visible = not dark
			var pl: Array = _spot("op_it", "plug")
			var pull := smoothstep(1.35, 1.75, u)
			(_bits["plug"] as Node3D).position = Vector3(pl[0], pl[1] + 0.10 * pull, float(pl[2]) - 0.34 * pull)
			_cast["nerd"].act("desk")
			_cast["puller"].act("kneel")
			_sound(1.58, "plug", -2.0)
			_say(2.3, "nerd", "That was the internet.", "I.T.")
			_say(3.5, "puller", "Was it expensive?", "Skimpton")
			for k in ["nerd", "puller"]:
				var e: Node3D = _bits["eyes_" + k]
				var f: Node3D = _cast[k]
				var wink := fmod(u * 1.0 + (0.45 if k == "nerd" else 0.0), 1.3) < 0.12
				e.visible = dark and not wink
				var at: Transform3D = s.global_transform.affine_inverse() * f.sk.global_transform * f.sk.get_bone_global_pose(Folk.HEAD)
				# (they've both turned round to us, in the dark)
				e.position = at.origin + Vector3(0.0, 0.20, -0.15)
				e.rotation = Vector3.ZERO
			_look(x * Vector3(0.1, 1.55, -4.1), x * Vector3(-0.15, 1.0, 1.4), x * Vector3(0.0, 1.45, -3.3), x * Vector3(-0.15, 1.0, 1.4), u / 5.6, 54.0)
		"statue":
			_cast["proud"].act("akimbo" if u < 3.0 else "cheer")
			_cast["fan"].act("stand" if u < 1.2 else "fist")
			_say(0.7, "proud", "Worth every penny.", "Mayor Skimpton")
			_look(x * Vector3(1.9, 1.3, -5.2), x * Vector3(1.1, 1.15, 0.0), x * Vector3(0.6, 1.3, -8.0), x * Vector3(0.1, 1.75, 0.0), u / 2.6, 54.0)
		"phones":
			_ringing()
			_cast["dot"].act("desk" if fmod(u, 1.5) < 0.9 else "scared")
			_cast["dot"].glance(sin(u * 3.0) * 0.8)
			_say(1.3, "dot", "Fire brigade? They left. With the pole.", "Dot")
			_say(3.5, "dot", "Police? ...He only has a doughnut.", "Dot")
			_look(x * Vector3(0.25, 1.05, -1.75), x * Vector3(-0.3, 0.86, -0.6), x * Vector3(0.0, 1.85, -4.15), x * Vector3(0.0, 1.05, 0.2), u / 3.0, 58.0)
		"board":
			_ringing(-14.0)
			for i in LIST.size() - 1:
				var when := 0.5 + i * 0.48
				var line: Node3D = _bits["line%d" % i]
				var k := clampf((u - when) / 0.16, 0.0, 1.0)
				var long := float(LIST[i][0].length()) * 0.072 + 0.08
				line.visible = k > 0.0
				line.scale = Vector3(maxf(0.01, long * k), 1, 1)
				line.position.x = float(_spot("op_room", "board")[0]) + 1.36 - long * k * 0.5
				_sound(when, "rustle", -8.0, 1.5)
			var b: Array = _spot("op_room", "board")
			var c := Vector3(b[0], float(b[1]) + 0.52, b[2])
			var last := Vector3(b[0] + 0.72, float(b[1]) + 0.90 - 6 * 0.132, b[2])
			var k := smoothstep(3.6, 4.7, u)
			_look(x * (c + Vector3(0.0, 0.05, -2.35)).lerp(last + Vector3(0.0, 0.02, -1.05), k), x * c.lerp(last, k), x * (c + Vector3(0.0, 0.05, -2.2)).lerp(last + Vector3(0.0, 0.02, -0.95), k), x * c.lerp(last, k), u / 6.0, 46.0)
			_sound(4.9, "ding", -6.0, 0.7)
		"ohno":
			_cast["dot"].act("scared" if u < 0.5 else "desk")
			_cast["dot"].glance(0.0)
			_say(0.4, "dot", "Oh no.", "Dot")
			_look(x * Vector3(0.28, 1.32, -1.15), x * Vector3(0.0, 1.20, 0.5), x * Vector3(0.18, 1.30, -0.85), x * Vector3(0.0, 1.22, 0.5), u / 2.0, 40.0)
		"asleep", "out":
			_couch(u, x)
		"title":
			_sound(2.35, "boom", -10.0)
			cam.look_at_from_position(YARD + Vector3(0, 40, 0), YARD + Vector3(0, 80, 1))
	if FORMS.has(now()):
		var when: float = FORMS[now()][2]
		_once(when, "stamp", func() -> void:
			_shake = 1.0
			world.sfx.play("boom", -14.0, 1.5)
			world.sfx.play("cash" if now() == "statue" else "thud", -3.0))


func _band(on := true) -> void:
	for i in 3:
		var f: Node3D = _cast["band%d" % i]
		var b := sin(t * TAU / 1.154 + i * 0.5)
		f.rotation.z = 0.05 * b if on else 0.0
		f.position.y = float(_spot("op_stage", "band", i)[1]) + (0.03 * absf(b) if on else 0.0)


## All of them at once: each hops for a second and holds its breath for one.
func _ringing(db := -6.0) -> void:
	for i in (Arch.book("op_room").spots["phone"] as Array).size():
		var p: Node3D = _bits["phone%d" % i]
		var at: Array = _spot("op_room", "phone", i)
		var on := fmod(t + i * 0.37, 1.9) < 1.15
		var a := t * 62.0 + i * 1.7
		p.position = Vector3(at[0], float(at[1]) + (0.014 * absf(sin(a * 0.5)) if on else 0.0), at[2])
		p.rotation = Vector3(0.0, float(at[3]), 0.055 * sin(a) if on else 0.0)
	for k in 6:
		_sound(0.05 + k * 1.05, "ring", db + (k % 2) * -4.0, [1.0, 1.18, 0.86, 1.3, 0.94, 1.1][k])


## Asleep in the back of the truck; then the phone, and the ramp.
func _couch(u: float, x: Transform3D) -> void:
	var first := now() == "asleep"
	var c: Node3D = _bits["couch"]
	var rest := Vector3(0, 0.81, 0.95)
	var ring := (first and u > 2.2) or (not first and u < 0.9)
	var call: Node3D = _bits["call"]
	call.rotation = Vector3(0, PI + 0.3, 0.07 * sin(t * 62.0) if ring else 0.0)
	call.position.y = 1.23 + (0.02 * absf(sin(t * 31.0)) if ring else 0.0)
	var v: Node3D = _bits["truck"]
	v.rotation.z = 0.006 * sin(t * 47.0) if ring else 0.0
	if first:
		c.position = rest
		c.rotation = Vector3.ZERO
		for i in 4:
			_cast["mover%d" % i].asleep = true
		_cast["mover3"].act("dazed")
		_sound(0.2, "snore", -3.0)
		_sound(1.5, "snore", -8.0, 1.25)
		_sound(2.2, "ring", 0.0)
		_say(0.4, "mover1", "Zzzzz...", "")
		_look(x * Vector3(1.5, 1.9, 8.4), x * Vector3(0.0, 1.35, 1.0), x * Vector3(0.5, 1.75, 5.6), x * Vector3(0.0, 1.35, 1.0), u / 4.0, 46.0)
		return
	# down the ramp: it starts slowly
	var w := maxf(0.0, u - 0.9)
	var s := 1.1 * w * w if w < 1.45 else 2.31 + (1.0 - exp(-(w - 1.45) * 2.6)) * 1.15
	var edge := 1.25                              # m from where it stands to the edge
	var down := 2.4
	var tip := smoothstep(edge - 0.35, edge + 0.35, s) - smoothstep(edge + down - 0.35, edge + down + 0.35, s + 0.55)
	var fall := clampf((s - edge) / down, 0.0, 1.0)
	c.position = rest + Vector3(0, -0.81 * fall + 0.05 * absf(sin(w * 9.0)) * float(w > 0.0 and w < 2.2), s)
	c.rotation = Vector3(0.34 * tip, 0.10 * smoothstep(1.4, 2.3, w), 0)
	_sound(1.0, "rattle", -4.0, 0.9)
	_sound(1.7, "whoosh", -6.0)
	_sound(2.35, "crash", -8.0, 1.2)
	_sound(2.4, "boing", -4.0)
	for i in 4:
		var f: Node3D = _cast["mover%d" % i]
		f.asleep = u < (1.5 if i < 3 else 2.5)
		if i < 3:
			f.act("slouch" if u < 1.5 else ["whee", "eek", "eek"][i] if u < 3.0 else "sit")
		else:
			f.act("dazed" if u < 2.9 else "dazed")
	_say(3.1, "call", "Movers? It's Dot. You're the fire brigade now.", "Dot", Color("#FF8C7A"))
	_say(4.7, "call", "And the police. And the army. Don't hang up.", "Dot", Color("#FF8C7A"))
	call.set_meta("bubble_h", 0.45)
	var back := smoothstep(1.2, 2.6, u)
	_look(x * Vector3(0.5, 1.75, 5.6).lerp(Vector3(1.5, 1.65, 8.6), back), x * Vector3(0.0, 1.35, 1.0).lerp(Vector3(0.0, 0.95, 3.0), back), x * Vector3(0.5, 1.75, 5.6).lerp(Vector3(1.1, 1.55, 8.0), back),
		x * Vector3(0.0, 1.35, 1.0).lerp(Vector3(0.1, 1.05, 3.0), back), u / 6.0, 46.0, 50.0)


# ------------------------------------------------------------------ the end of it

func _leave() -> void:
	left = true


func _end() -> void:
	if world == null:
		return
	var w := world
	world = null
	w.opening = null
	w.sworn_in = w.time < 0.5
	w._sun.visible = true
	if w.anchors.get("traffic") is Node3D:
		w.anchors["traffic"].visible = true
	for f in _hid:
		if is_instance_valid(f):
			f.visible = true
	w.voice.bubbles.clear()
	if _hour != "day":
		w._time_of_day(_hour)
	var me = w.local_player()
	if me != null and me.camera != null:
		me.camera.make_current()
	Net.opening_again = false
	if not Net.automated():
		Career.all()["opening"] = true
		Career.save()
	over.emit()
	# (the black goes away over the town)
	for s in _sets.values():
		s.queue_free()
	cam.queue_free()
	_music.stop()
	var tw := create_tween()
	tw.tween_method(func(k: float) -> void:
		_fade = k
		_sheet.queue_redraw(), 1.0, 0.0, 0.6)
	tw.tween_callback(queue_free)


# ------------------------------------------------------------------ what's on the paper in front of it all

class Sheet extends Control:
	var play: Node3D
	var _stars := 0

	func _ready() -> void:
		set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
		mouse_filter = Control.MOUSE_FILTER_IGNORE

	func _draw() -> void:
		play._paint(self)


static func _ease_back(x: float) -> float:
	var c := 1.70158
	return 1.0 + (c + 1.0) * pow(x - 1.0, 3.0) + c * pow(x - 1.0, 2.0)


func _paint(on: Control) -> void:
	var sz := on.get_viewport_rect().size
	var k := sz.y / 720.0
	if world == null:
		on.draw_rect(Rect2(Vector2.ZERO, sz), Color(0, 0, 0, _fade))
		return
	var title := UI.title()
	var bold := UI.bold()
	# a strip above and below, like at the pictures
	var bar := 50.0 * k
	if now() == "title":
		_paint_title(on, sz, k)
	else:
		on.draw_rect(Rect2(0, 0, sz.x, bar), Color.BLACK)
		on.draw_rect(Rect2(0, sz.y - bar, sz.x, bar), Color.BLACK)
	if now() == "won" and _u > 1.0:
		_ribbon(on, Vector2(sz.x * 0.5, sz.y - 118.0 * k), "MAYOR SKIMPTON", "SPEND LESS. HOPE MORE.", clampf((_u - 1.0) / 0.3, 0.0, 1.0), k)
	if FORMS.has(now()):
		_paint_form(on, sz, k)
	# how to get on with it
	var hint := "hold  SPACE  to skip"
	var hs := int(15.0 * k)
	var hw := bold.get_string_size(hint, HORIZONTAL_ALIGNMENT_LEFT, -1, hs).x
	var at := Vector2(sz.x - hw - 24.0 * k, sz.y - 18.0 * k)
	on.draw_string(bold, at, hint, HORIZONTAL_ALIGNMENT_LEFT, -1, hs, Color(1, 1, 1, 0.45 if held <= 0.0 else 0.95))
	if held > 0.0:
		on.draw_arc(at + Vector2(-20.0 * k, -5.0 * k), 9.0 * k, -PI / 2, -PI / 2 + TAU * clampf(held / SKIP, 0.0, 1.0), 28, GOLD, 4.0 * k, true)
	# from black, and back to it
	var dark := _fade
	if t < 0.7:
		dark = maxf(dark, 1.0 - t / 0.7)
	if now() == "phones" and _u < 0.25:
		dark = maxf(dark, 1.0 - _u / 0.25)
	if now() == "statue" and _u > 4.6:
		dark = maxf(dark, (_u - 4.6) / 0.4)
	if dark > 0.0:
		on.draw_rect(Rect2(Vector2.ZERO, sz), Color(0, 0, 0, clampf(dark, 0.0, 1.0)))


func _ribbon(on: Control, c: Vector2, big: String, small: String, a: float, k: float) -> void:
	var title := UI.title()
	var bold := UI.bold()
	var w := title.get_string_size(big, HORIZONTAL_ALIGNMENT_LEFT, -1, int(44 * k)).x + 70.0 * k
	on.draw_set_transform(c, deg_to_rad(-1.5), Vector2(_ease_back(a), _ease_back(a)))
	on.draw_style_box(UI.card(RED, int(14 * k), int(4 * k), int(6 * k)), Rect2(-w * 0.5, -36.0 * k, w, 78.0 * k))
	on.draw_string(title, Vector2(-w * 0.5, 8.0 * k), big, HORIZONTAL_ALIGNMENT_CENTER, w, int(44 * k), CREAM)
	on.draw_string(bold, Vector2(-w * 0.5, 31.0 * k), small, HORIZONTAL_ALIGNMENT_CENTER, w, int(18 * k), GOLD)
	on.draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)


## The form, and the stamp on it.
func _paint_form(on: Control, sz: Vector2, k: float) -> void:
	var title := UI.title()
	var bold := UI.bold()
	var e: Array = FORMS[now()]
	var when: float = e[2]
	var inn := _ease_back(clampf(_u / 0.35, 0.0, 1.0))
	var w := 640.0 * k
	var h := 128.0 * k
	var c := Vector2(sz.x * 0.5, sz.y - 128.0 * k + (1.0 - inn) * 240.0 * k)
	var hit := _u - when
	var jolt := exp(-hit * 9.0) * 7.0 * k if hit >= 0.0 else 0.0
	on.draw_set_transform(c + Vector2(0, jolt), deg_to_rad(-1.2), Vector2.ONE)
	on.draw_style_box(UI.card(CREAM, int(8 * k), int(3 * k), int(8 * k)), Rect2(-w * 0.5, -h * 0.5, w, h))
	on.draw_string(bold, Vector2(-w * 0.5 + 22 * k, -h * 0.5 + 27 * k), "CITY BUDGET, PAGE %d" % [["fire", "police", "hospital", "army", "it", "statue"].find(now()) + 1], HORIZONTAL_ALIGNMENT_LEFT, -1, int(15 * k), Color(INK, 0.6))
	on.draw_string(bold, Vector2(w * 0.5 - 230 * k, -h * 0.5 + 27 * k), "FORM 27-B, IN TRIPLICATE", HORIZONTAL_ALIGNMENT_RIGHT, 208 * k, int(12 * k), Color(INK, 0.4))
	on.draw_line(Vector2(-w * 0.5 + 18 * k, -h * 0.5 + 38 * k), Vector2(w * 0.5 - 18 * k, -h * 0.5 + 38 * k), Color(INK, 0.35), 2.0 * k)
	var fs := 42
	while title.get_string_size(e[0], HORIZONTAL_ALIGNMENT_LEFT, -1, int(fs * k)).x > w * 0.60:
		fs -= 2
	on.draw_string(title, Vector2(-w * 0.5 + 22 * k, 28.0 * k), e[0], HORIZONTAL_ALIGNMENT_LEFT, -1, int(fs * k), INK)
	on.draw_string(title, Vector2(w * 0.5 - 250 * k, 28.0 * k), e[1], HORIZONTAL_ALIGNMENT_RIGHT, 228 * k, int(28 * k), INK)
	if hit >= -0.10:
		var s := 1.0 + 2.6 * clampf(-hit / 0.10, 0.0, 1.0)
		var good := now() == "statue"
		var word := "APPROVED" if good else "CUT"
		var col := Color(GREEN if good else RED, 0.55 if hit < 0.0 else 0.93)
		var ts := int((96 if not good else 66) * k)
		var tw := title.get_string_size(word, HORIZONTAL_ALIGNMENT_LEFT, -1, ts).x
		on.draw_set_transform(c + Vector2((90.0 if not good else 40.0) * k, 4.0 * k + jolt), deg_to_rad(-11.0), Vector2(s, s))
		var r := Rect2(-tw * 0.5 - 20 * k, -ts * 0.56, tw + 40 * k, ts * 1.12)
		var sb := StyleBoxFlat.new()
		sb.draw_center = false
		sb.set_border_width_all(int(8 * k))
		sb.border_color = col
		sb.set_corner_radius_all(int(12 * k))
		on.draw_style_box(sb, r)
		on.draw_string(title, Vector2(-tw * 0.5, ts * 0.355), word, HORIZONTAL_ALIGNMENT_LEFT, -1, ts, col)
	on.draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)


func _paint_title(on: Control, sz: Vector2, k: float) -> void:
	var title := UI.title()
	on.draw_rect(Rect2(Vector2.ZERO, sz), Color("#12151E"))
	var words := [["SEND", 0.8, 150, CREAM, -74.0], ["ANYONE!", 1.45, 190, GOLD, 92.0]]
	for i in 2:
		var e: Array = words[i]
		var a := clampf((_u - float(e[1])) / 0.16, 0.0, 1.0)
		if a <= 0.0:
			continue
		var fs := int(float(e[2]) * k)
		var w := title.get_string_size(e[0], HORIZONTAL_ALIGNMENT_LEFT, -1, fs).x
		var s := lerpf(2.4, 1.0, a)
		on.draw_set_transform(Vector2(sz.x * 0.5, sz.y * 0.5 + (float(e[4]) - 40.0) * k), deg_to_rad(-3.0), Vector2(s, s))
		on.draw_string_outline(title, Vector2(-w * 0.5, fs * 0.36), e[0], HORIZONTAL_ALIGNMENT_LEFT, -1, fs, int(22 * k), Color(INK, a))
		on.draw_string(title, Vector2(-w * 0.5, fs * 0.36), e[0], HORIZONTAL_ALIGNMENT_LEFT, -1, fs, Color(e[3], a))
	on.draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
	# and with the last chord the whole lot of them
	var b := clampf((_u - 2.35) / 0.22, 0.0, 1.0)
	if b > 0.0:
		if _logo == null:
			_logo = load("res://assets/ui/logo.png")
		on.draw_rect(Rect2(Vector2.ZERO, sz), Color("#2E7F8C"))
		for i in 18:
			var a := i * TAU / 18.0 + _u * 0.10
			var c := sz * 0.5
			on.draw_colored_polygon(PackedVector2Array([c, c + Vector2(cos(a), sin(a)) * sz.x, c + Vector2(cos(a + 0.17), sin(a + 0.17)) * sz.x]), Color("#3B97A4"))
		var w := minf(sz.x * 0.72, 1100.0 * k) * (_ease_back(b) * 0.6 + 0.4)
		var h := w * _logo.get_height() / _logo.get_width()
		on.draw_texture_rect(_logo, Rect2(sz * 0.5 - Vector2(w, h) * 0.5 + Vector2(0, 3.0 * k * sin(_u * 2.0)), Vector2(w, h)), false)
