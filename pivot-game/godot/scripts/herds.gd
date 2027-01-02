## Animals: cows, sheep, pigs, goats, horses and hens on the farms, deer and rabbits in the woods, geese on the
## water, gulls wherever there's a quay, penguins where it's cold, crabs where it's hot. Everybody of a herd is in
## one drawing (assets/beasts, made by tools/make_beasts.py; shaders/beast.gdshader moves the legs).
## Where they graze goes by the shared clock, so it's the same for everyone in the game; what they do when somebody
## turns up with a truck is made up on the spot. Nothing worse ever happens to one than a flight and a headache.
extends Node3D

const Art = preload("res://scripts/art.gd")
const Fx = preload("res://scripts/fx.gd")
const Isle = preload("res://scripts/isle.gd")
const Achievements = preload("res://scripts/achievements.gd")

enum {ON, FLEE, FLY, DOWN, BACK, UP, CHASE}

const G := 9.8
const NEAR := 75.0
## How far off a herd is still drawn, by how big they are.
const SEEN := {"cow": 420.0, "horse": 420.0, "sheep": 340.0, "goat": 280.0, "pig": 260.0, "deer": 300.0, "goose": 200.0, "gull": 150.0, "hen": 110.0, "penguin": 190.0,
	"crab": 80.0, "rabbit": 90.0}
const DYES := {
	"cow": ["#FFFFFF", "#F6E2C8", "#FFFFFF", "#D9A878"], "sheep": ["#FFFFFF", "#F2EADC", "#FFFFFF", "#6E625A"], "pig": ["#FFFFFF", "#F2D6CC", "#FFFFFF", "#D9B2A0"],
	"goat": ["#FFFFFF", "#D9B68E", "#9A7450", "#FFFFFF"], "horse": ["#FFFFFF", "#B8866A", "#F0D2B0", "#6A5448"], "deer": ["#FFFFFF", "#EFE0D0", "#D9C4B0", "#FFFFFF"],
	"hen": ["#FFFFFF", "#FFF4E8", "#5A3A30", "#FFE0B0"], "rabbit": ["#FFFFFF", "#FFF6EC", "#8A7464", "#D9C0A4"],
}
## Whose spots are another colour.
const PATCHES := {"cow": ["#2A211D", "#7A4526"], "goat": ["#7A5638", "#3A2E26"]}

## [what, how many, which land it stands on ("sea": afloat, "ray": whatever's there: a quay, a street), the middle x, z, half as wide, half as deep (m), more:
##   fenced: nobody gets out · turned (rad)]
const HERDS := [
	# Backache Farm
	["cow", 7, "country", -688.0, -42.0, 20.0, 20.0, {"fenced": true}],
	["horse", 3, "country", -818.0, -46.0, 13.0, 22.0, {"fenced": true}],
	["hen", 9, "country", -741.0, -31.0, 7.0, 5.0, {}],
	# Stiff Neck Dairy
	["cow", 9, "country", -869.0, 420.0, 21.0, 20.0, {"fenced": true}],
	["hen", 7, "country", -868.0, 494.0, 6.0, 5.0, {}],
	["hen", 6, "country", -676.0, 408.0, 6.0, 4.0, {}],
	# the woods, the lake, the quarry
	["deer", 5, "country", -1130.0, -215.0, 24.0, 18.0, {}],
	["deer", 4, "country", -1240.0, 520.0, 24.0, 20.0, {}],
	["deer", 5, "country", -1010.0, 690.0, 24.0, 18.0, {}],
	["rabbit", 7, "country", -888.0, -214.0, 12.0, 9.0, {}],
	["rabbit", 6, "country", -1046.0, 440.0, 14.0, 12.0, {}],
	["goose", 8, "sea", -1050.0, 172.0, 44.0, 26.0, {}],
	["goose", 6, "country", -1016.0, 92.0, 12.0, 5.0, {}],
	["goat", 6, "country", -1262.0, -20.0, 16.0, 14.0, {}],
	# penguins on the beach, and on the ice, which they love
	["penguin", 14, "snow", 800.0, -484.0, 40.0, 6.0, {}],
	["penguin", 9, "snow", 662.0, -492.0, 24.0, 6.0, {}],
	["penguin", 8, "snow", 948.0, -652.0, 7.0, 18.0, {}],
	["deer", 6, "snow", 900.0, -560.0, 26.0, 16.0, {}],
	["deer", 5, "snow", 640.0, -690.0, 18.0, 20.0, {}],
	["gull", 6, "ray", 731.0, -443.0, 14.0, 5.0, {"y": 1.0}],
	# where it's hot
	["goat", 6, "volcano", 680.0, 604.0, 40.0, 7.0, {}],
	["crab", 9, "volcano", 642.0, 579.0, 24.0, 5.0, {}],
	["gull", 5, "ray", 561.0, 693.0, 5.0, 14.0, {"y": 1.0}],
	["crab", 10, "palm", -64.0, -780.0, 6.0, 36.0, {}],
	["pig", 5, "palm", -56.0, -640.0, 8.0, 24.0, {}],
	["crab", 9, "palm", -190.0, -468.0, 30.0, 4.5, {}],
	["gull", 7, "palm", -340.0, -946.0, 28.0, 3.0, {}],
	# the Cove
	["gull", 9, "ray", 60.0, 775.0, 60.0, 3.5, {"y": 0.3}],
	["gull", 6, "cove", 318.0, 690.0, 12.0, 10.0, {}],
	["goat", 5, "cove", -40.0, 1040.0, 24.0, 16.0, {}],
	# the city's beach and piers, the hills, the golf course's pond
	["gull", 7, "ray", 154.0, -206.0, 3.0, 20.0, {"y": 2.0}],
	["gull", 8, "home", 40.0, -182.0, 34.0, 6.0, {}],
	["crab", 7, "home", 196.0, -198.0, 24.0, 7.0, {}],
	["gull", 6, "ray", 372.0, 140.0, 15.0, 1.0, {"y": 0.8}],
	["gull", 7, "ray", 20.0, 383.0, 50.0, 3.0, {"y": 0.3}],
	["goose", 5, "sea", 524.0, 354.0, 7.5, 4.5, {}],
	["goose", 4, "home", 524.0, 376.0, 8.0, 3.0, {}],
	["rabbit", 7, "home", 560.0, 346.0, 9.0, 12.0, {}],
	["goat", 6, "home", 690.0, 474.0, 26.0, 9.0, {}],
	["goat", 5, "home", 350.0, -300.0, 22.0, 14.0, {}],
	["cow", 6, "home", 846.0, -24.0, 7.0, 16.0, {}],
	["horse", 4, "home", 850.0, 112.0, 9.0, 24.0, {}],
]

class Beast:
	var state := ON
	var at := Vector3.ZERO
	var yaw := 0.0
	var home := Vector2.ZERO
	var seed := 0.0
	var span := 24.0           # how long till it goes somewhere else (s)
	var part := 0.0
	var size := 1.0
	var vel := Vector3.ZERO
	var tilt := Vector2.ZERO   # over on its side, over forwards (rad)
	var spin := Vector2.ZERO
	var t := 0.0
	var ph := 0.0
	var go := 0.0              # how hard the legs work
	var head := 0.0
	var wing := 0.0
	var up := 0.0              # how high above the ground
	var cd := 0.0
	var foe: Node3D = null
	var goal := Vector3.ZERO
	var fresh := true
	var y := 0.0               # the ground, and what slot of the clock that's from
	var slot := -1
	var y0 := 0.0
	var lean := 0.0


class Herd:
	var kind := ""
	var land := ""
	var at := Vector3.ZERO
	var half := Vector2.ZERO
	var turn := 0.0
	var fenced := false
	var reach := 0.0
	var meta: Dictionary
	var mm: MultiMesh
	var node: MultiMeshInstance3D
	var beasts: Array[Beast] = []
	var calm := 0.0
	var off := 0


var world: Node = null
var herds: Array[Herd] = []
var _frame := 0
var _posts: Array = []
var _post_of: Array = []
var _voice := 2.0
static var _mats := {}


## The material of a kind.
static func coat(kind: String, mesh: Mesh) -> ShaderMaterial:
	if _mats.has(kind):
		return _mats[kind]
	var m := ShaderMaterial.new()
	m.shader = load("res://shaders/beast.gdshader")
	var meta: Dictionary = mesh.get_meta("beast")
	m.set_shader_parameter("pivots", mesh.get_meta("pivots"))
	m.set_shader_parameter("knees", mesh.get_meta("knees"))
	var d := PackedVector3Array()
	for c in DYES.get(kind, ["#FFFFFF", "#FFFFFF", "#FFFFFF", "#FFFFFF"]):
		var l := Color(c).srgb_to_linear()
		d.append(Vector3(l.r, l.g, l.b))
	m.set_shader_parameter("dyes", d)
	if PATCHES.has(kind):
		var l := Color(PATCHES[kind][0]).srgb_to_linear()
		m.set_shader_parameter("patch", Vector3(l.r, l.g, l.b))
		m.set_shader_parameter("spots", 1.0)
	var n: Array = meta.get("neck", [0.0, 1.0, 0.0])
	m.set_shader_parameter("neck", Vector4(n[0], n[1], n[2], meta["graze"][1]))
	m.set_shader_parameter("graze", Vector2(meta["graze"][0], meta["graze"][2]))
	var sk: Array = meta.get("skull", [0.0, 0.0, 0.0])
	m.set_shader_parameter("skull", Vector3(sk[0], sk[1], sk[2]))
	m.set_shader_parameter("dots_", 1.0 if meta.has("dots") else 0.0)
	m.set_shader_parameter("wing", 3 if kind == "crab" else (2 if meta.has("waddles") else (1 if meta.has("wings") else 0)))
	m.set_shader_parameter("hops", 1.0 if meta.has("hops") else 0.0)
	m.set_shader_parameter("waddle", 0.17 if meta.has("waddles") else 0.0)
	_mats[kind] = m
	return m


func setup(list := HERDS) -> void:
	name = "Herds"
	var k := 0
	for e: Array in list + (_pastures() if list == HERDS else []):
		_herd(e, k)
		k += 1


## Whoever lives in the fields (tools/fields.py laid those out, with hedges round them).
static func _pastures() -> Array:
	var out: Array = []
	var who := ["cow", "sheep", "sheep", "horse", "cow", "goat", "sheep", "cow", "pig", "sheep"]
	var n := 0
	for land in Isle.KINDS:
		var b := Isle.book(land)
		for f: Array in b.things.get("fields", []):
			if f[0] != "pasture" or float(f[5]) < 8.0 or float(f[6]) < 7.0:
				continue
			var kind: String = who[n % who.size()]
			n += 1
			var room := float(f[5]) * float(f[6]) * 4.0
			var many := clampi(roundi(room / (150.0 if kind in ["sheep", "goat", "pig"] else 240.0)), 3, 12 if kind == "sheep" else 9)
			out.append([kind, many, land, f[2], f[3], float(f[5]) - 1.0, float(f[6]) - 1.0, {"fenced": true, "turned": -float(f[4])}])
	return out


func _herd(e: Array, no: int) -> void:
	var h := Herd.new()
	h.kind = e[0]
	h.land = e[2]
	h.half = Vector2(e[5], e[6])
	var how: Dictionary = e[7]
	h.fenced = how.get("fenced", false)
	h.turn = how.get("turned", 0.0)
	h.reach = h.half.length()
	h.off = no
	var y: float = how.get("y", 0.0)
	if h.land == "sea":
		y = -1.2
	elif h.land != "ray":
		y = Isle.book(h.land).height(e[3], e[4])
	h.at = Vector3(e[3], y, e[4])
	var mesh: Mesh = load("res://assets/beasts/%s.res" % h.kind)
	h.meta = mesh.get_meta("beast")
	var rng := RandomNumberGenerator.new()
	rng.seed = 7100 + no * 31
	h.mm = MultiMesh.new()
	h.mm.transform_format = MultiMesh.TRANSFORM_3D
	h.mm.use_custom_data = true
	h.mm.mesh = mesh
	h.mm.instance_count = e[1]
	var box := AABB(h.at, Vector3.ZERO)
	for i in int(e[1]):
		var b := Beast.new()
		b.home = _place(h, sqrt(rng.randf()) * 0.80, rng.randf() * TAU)
		b.seed = rng.randf() * 0.98
		b.span = rng.randf_range(17.0, 40.0)
		b.part = rng.randf()
		b.size = rng.randf_range(0.90, 1.08)
		if h.fenced and i == int(e[1]) - 1 and h.kind in ["cow", "sheep", "horse", "pig"]:
			b.size = 0.62           # (somebody's little one)
		h.beasts.append(b)
		b.y = _ground(h, b.home.x, b.home.y)
		b.at = Vector3(b.home.x, b.y, b.home.y)
		b.yaw = rng.randf() * TAU
		box = box.expand(b.at)
	h.node = MultiMeshInstance3D.new()
	h.node.name = "%s%d" % [h.kind.capitalize(), no]
	h.node.multimesh = h.mm
	h.node.material_override = coat(h.kind, mesh)
	# (one that's sent flying or that runs for it is still in here)
	h.mm.custom_aabb = box.grow(7.0)
	h.node.custom_aabb = box.grow(7.0)
	h.node.visibility_range_end = SEEN[h.kind] + h.reach
	h.node.set_meta("own_range", true)
	h.node.set_meta("keep", true)
	h.node.set_meta("landmark", true)
	h.node.physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	h.node.visible = false
	add_child(h.node)
	herds.append(h)
	for i in h.beasts.size():
		_write(h, i, 0.0)


## Somewhere in their field: `r` 0 the middle .. 1 the edge.
static func _place(h: Herd, r: float, a: float) -> Vector2:
	# (an oval's no use in a square field: pushed out into the corners a little)
	var c := cos(a)
	var s := sin(a)
	var k := lerpf(1.0, 1.0 / maxf(absf(c), absf(s)), 0.6) * r
	var q := Vector2(c * k * h.half.x, s * k * h.half.y).clamp(-h.half, h.half).rotated(-h.turn)
	return Vector2(h.at.x, h.at.z) + q


func _ground(h: Herd, x: float, z: float) -> float:
	if h.land == "sea":
		return -1.2
	if h.land == "ray":
		return h.at.y
	return Isle.book(h.land).height(x, z)


## What's under a gull's feet on a quay (needs the physics, so not while it's all being built).
func _under(h: Herd, x: float, z: float, y: float) -> float:
	var q := PhysicsRayQueryParameters3D.create(Vector3(x, y + 6.0, z), Vector3(x, -1.0, z), 1)
	var hit := get_world_3d().direct_space_state.intersect_ray(q)
	return float(hit["position"].y) if not hit.is_empty() else h.at.y


static func _mix(a: float, b: float) -> float:
	var x := sin(a * 12.9898 + b * 78.233) * 43758.5453
	return x - floorf(x)


## Where it is by the clock: grazing on the spot most of the time, then a few steps to the next one.
## [where, which way it looks, is it walking]
func _by_clock(h: Herd, b: Beast, now: float) -> Array:
	var s := now / b.span + b.part
	var k := int(floorf(s))
	var f := (s - k) * b.span
	var from := _stop(h, b, k - 1)
	var to := _stop(h, b, k)
	var far := from.distance_to(to)
	var slow: float = minf(0.75, float(h.meta["run"]) * 0.22)
	if h.land == "sea":
		slow = 0.35
	var need := far / slow
	var way := (to - from) / maxf(far, 0.01)
	var yaw := atan2(-way.x, -way.y)
	if h.meta.has("sideways"):
		yaw += PI / 2
	if f < need:
		return [from + way * (f * slow), yaw, slow]
	return [to, yaw + sin(b.seed * 90.0 + k) * 0.7 * clampf((f - need) * 0.5, 0.0, 1.0), 0.0]


func _stop(h: Herd, b: Beast, k: int) -> Vector2:
	var r := 1.0 + 4.6 * _mix(b.seed * 71.0, k) * clampf(h.reach / 14.0, 0.25, 1.4)
	var p := b.home + Vector2.from_angle(TAU * _mix(k, b.seed * 37.0)) * r
	return _inside(h, p)


static func _inside(h: Herd, p: Vector2) -> Vector2:
	var q := (p - Vector2(h.at.x, h.at.z)).rotated(h.turn)
	return Vector2(h.at.x, h.at.z) + q.clamp(-h.half, h.half).rotated(-h.turn)


func _process(delta: float) -> void:
	if world == null:
		return
	var t0 := Time.get_ticks_usec()
	_frame += 1
	var cam := get_viewport().get_camera_3d()
	if cam == null:
		return
	var eye := cam.global_position
	var me: Node3D = world.local_player()
	var closest: Herd = null
	var best := 60.0
	for h in herds:
		var d := Vector2(eye.x - h.at.x, eye.z - h.at.z).length() - h.reach
		var on: bool = d < float(SEEN[h.kind])
		h.calm = maxf(0.0, h.calm - delta)
		if h.node.visible != on:
			h.node.visible = on
			for b in h.beasts:
				b.fresh = true
		if not on:
			continue
		# (far away it's enough to move them now and then)
		var every := 1 if d < NEAR else (4 if d < 160.0 else 12)
		if h.calm <= 0.0 and (_frame + h.off) % every != 0:
			continue
		var dt := delta * every if h.calm <= 0.0 else delta
		for i in h.beasts.size():
			_move(h, i, dt, d < NEAR, me)
			_write(h, i, d)
		if d < best:
			best = d
			closest = h
	_voice -= delta
	if _voice <= 0.0:
		_voice = randf_range(2.5, 9.0)
		if closest != null and String(closest.meta["voice"]) != "":
			var b: Beast = closest.beasts[randi() % closest.beasts.size()]
			if b.state == ON and b.at.distance_to(eye) < 60.0:
				_say(closest, b, -9.0)
	Net.slow(t0, "herds", 4.0)


func _say(h: Herd, b: Beast, db := -3.0) -> void:
	var v: String = h.meta["voice"]
	if v != "" and b.cd <= 0.0 and world.sfx != null:
		b.cd = 1.2
		world.sfx.play_at(v, b.at + Vector3(0, float(h.meta["h"]) * 0.8, 0), db, randf_range(0.9, 1.1) * (1.0 if b.size > 0.8 else 1.45))


func _move(h: Herd, i: int, dt: float, near: bool, me: Node3D) -> void:
	var b := h.beasts[i]
	b.cd -= dt
	var swims := h.land == "sea"
	match b.state:
		ON, BACK:
			var c := _by_clock(h, b, world.time)
			var want: Vector2 = c[0]
			var y := b.y
			var here := Vector2(b.at.x, b.at.z)
			var moved := b.fresh
			var off := here.distance_to(want)
			if b.fresh:
				b.fresh = false
				b.state = ON
				off = 0.0
				b.yaw = c[1]
			var pace: float = c[2]
			if b.state == ON or off < 0.15:
				b.state = ON
				here = want
				_look(b, c[1], dt, 2.6)
			else:
				# it's been somewhere else: home, at a trot
				pace = clampf(off * 0.8, 0.5, float(h.meta["run"]) * 0.45)
				var way := (want - here) / off
				here += way * minf(pace * dt, off)
				_look(b, atan2(-way.x, -way.y) + (PI / 2 if h.meta.has("sideways") else 0.0), dt, 4.0)
			if h.land == "ray":
				var k := int(floorf(float(world.time) / b.span + b.part))
				if k != b.slot:
					b.slot = k
					b.y0 = b.y if b.y != 0.0 else h.at.y
					var to := _stop(h, b, k)
					b.goal.y = _under(h, to.x, to.y, h.at.y)
				b.y = move_toward(b.y, b.goal.y, dt * 0.6)
				y = b.y
			elif near or moved or pace > 0.0 or absf(here.x - b.at.x) + absf(here.y - b.at.z) > 0.01:
				y = _ground(h, here.x, here.y)
				b.y = y
			b.at = Vector3(here.x, y, here.y)
			b.ph = fposmod(b.ph + pace * dt / (float(h.meta["gait"]) * b.size), 1.0)
			b.go = move_toward(b.go, clampf(pace / 0.7, 0.0, 1.0) if not swims else 0.0, dt * 4.0)
			b.wing = move_toward(b.wing, 0.0, dt * 2.0)
			b.up = move_toward(b.up, 0.0, dt * 2.0)
			b.tilt = b.tilt.move_toward(Vector2.ZERO, dt * 4.0)
			# down in the grass, or looking who's there
			var h0 := 0.0
			if h.kind in ["cow", "sheep", "horse", "goat", "deer", "hen", "goose", "rabbit"] and not swims and pace <= 0.0:
				var s := fposmod(float(world.time) * (0.045 if h.kind != "hen" else 0.35) + b.seed * 9.0, 1.0)
				h0 = -1.0 if s < 0.72 else 0.10
			if near and me != null and h0 < 0.0 and me.global_position.distance_squared_to(b.at) < 20.0:
				h0 = 0.12
			b.head = move_toward(b.head, h0, dt * (1.6 if h.kind != "hen" else 6.0))
			if near:
				_mind(h, b, me)
		FLEE:
			b.t -= dt
			var run: float = float(h.meta["run"]) * (1.15 if b.size < 0.8 else 1.0)
			var dir := Vector2(b.goal.x, b.goal.z)
			var p := Vector2(b.at.x, b.at.z) + dir * run * dt
			if h.fenced or h.meta.has("sideways") or swims:
				var q := _inside(h, p)
				if q.distance_to(p) > 0.02:
					# along the fence, then
					var along := (q - Vector2(b.at.x, b.at.z))
					dir = along.normalized() if along.length() > run * dt * 0.3 else dir.rotated(1.9 if b.seed > 0.5 else -1.9)
					b.goal = Vector3(dir.x, 0, dir.y)
				p = q
			elif h.land != "ray" and _ground(h, p.x, p.y) < -0.6:
				dir = dir.rotated(1.2)
				b.goal = Vector3(dir.x, 0, dir.y)
				p = Vector2(b.at.x, b.at.z)
			var slides: bool = h.meta.has("slides")
			_look(b, atan2(-dir.x, -dir.y) + (PI / 2 if h.meta.has("sideways") else 0.0), dt, 9.0)
			b.y = _ground(h, p.x, p.y) if h.land != "ray" else b.y
			b.at = Vector3(p.x, b.y, p.y)
			b.ph = fposmod(b.ph + run * dt / (float(h.meta["gait"]) * b.size * 1.5), 1.0)
			b.go = move_toward(b.go, 0.0 if slides or swims else 1.0, dt * 6.0)
			b.head = move_toward(b.head, 0.18, dt * 4.0)
			if h.meta.has("wings"):
				b.wing = move_toward(b.wing, 1.0, dt * 5.0)
			if h.kind == "hen" or h.kind == "goose":
				b.up = absf(sin(b.t * 5.0)) * 0.35
			if slides:
				# onto its belly, and off
				b.tilt.y = move_toward(b.tilt.y, 1.35, dt * 5.0)
				b.up = 0.10 * sin(b.tilt.y)
			if b.t <= 0.0:
				b.state = BACK
				b.foe = null
		CHASE:
			b.t -= dt
			if me == null or b.t <= 0.0 or me.seat >= 0 or me.global_position.distance_to(b.at) > 14.0:
				b.state = BACK
			else:
				var d: Vector3 = me.global_position - b.at
				d.y = 0.0
				var l := d.length()
				var run2: float = h.meta["run"]
				_look(b, atan2(-d.x, -d.z), dt, 9.0)
				b.head = move_toward(b.head, -0.45, dt * 5.0)
				b.wing = move_toward(b.wing, 1.0, dt * 4.0)
				if l > 0.75:
					var p := b.at + d / l * minf(run2 * dt, l - 0.7)
					b.y = _ground(h, p.x, p.z) if h.land != "ray" and h.land != "sea" else b.y
					b.at = Vector3(p.x, b.y, p.z)
					b.ph = fposmod(b.ph + run2 * dt / float(h.meta["gait"]), 1.0)
					b.go = 1.0
				else:
					b.go = 0.0
					if b.cd <= 0.0:
						_say(h, b, -1.0)
						me.velocity += d / maxf(l, 0.1) * 3.4 + Vector3(0, 1.6, 0)
						world.sfx.play_at("punch", b.at, -10.0, 1.6)
						if h.kind == "goose":
							Achievements.unlock("goose_chase")
		FLY:
			if h.meta.has("flies") and b.goal != Vector3.ZERO:
				_wheel(h, b, dt)
				return
			b.vel.y -= G * dt
			b.at += b.vel * dt
			b.tilt += b.spin * dt
			b.go = 2.0
			b.wing = 1.0 if h.meta.has("wings") else 0.0
			var g := _ground(h, b.at.x, b.at.z) if h.land != "ray" else b.y
			b.y = g
			if b.at.y < g and b.vel.y < 0.0:
				b.at.y = g
				var hard := -b.vel.y
				if h.fenced and hard < 2.0:
					var q := _inside(h, Vector2(b.at.x, b.at.z))
					b.at = Vector3(q.x, g, q.y)
				if hard > 1.3:
					# boing
					b.vel = Vector3(b.vel.x * 0.62, hard * 0.46, b.vel.z * 0.62)
					b.spin *= 0.6
					world.sfx.play_at("thud", b.at, clampf(-14.0 + hard * 1.4, -14.0, 0.0), randf_range(1.0, 1.3))
					_puff(h, b, 0.6)
				else:
					b.state = DOWN
					b.t = randf_range(1.0, 2.0)
					b.vel = Vector3.ZERO
		DOWN:
			b.t -= dt
			b.go = 1.35
			b.tilt = b.tilt.lerp(Vector2(roundf(b.tilt.x / TAU) * TAU + (1.45 if b.seed > 0.5 else -1.45), roundf(b.tilt.y / TAU) * TAU), minf(1.0, dt * 9.0))
			b.up = float(h.meta["r"]) * 0.7
			b.wing = move_toward(b.wing, 0.0, dt)
			if b.t <= 0.0:
				b.state = UP
				b.t = 0.7
				b.tilt = Vector2(wrapf(b.tilt.x, -PI, PI), wrapf(b.tilt.y, -PI, PI))
				_say(h, b, 0.0)
		UP:
			b.t -= dt
			b.go = move_toward(b.go, 0.0, dt * 3.0)
			b.tilt = b.tilt.move_toward(Vector2.ZERO, dt * 3.2)
			b.up = move_toward(b.up, 0.0, dt * 1.2)
			b.head = sin(b.t * 24.0) * 0.25
			if b.t <= 0.0:
				b.fresh = false
				_run_from(h, b, b.foe.global_position if is_instance_valid(b.foe) else b.at + Vector3(randf() - 0.5, 0, randf() - 0.5), randf_range(2.0, 4.0))


## A gull that's had enough: up, round, and down again where it belongs. `goal`: the middle of its circle; `t`: seconds in the air.
func _wheel(h: Herd, b: Beast, dt: float) -> void:
	b.t += dt
	b.wing = 1.0
	b.go = 0.0
	b.head = 0.0
	var long := 9.0 + b.seed * 6.0
	var was := b.at
	if b.t < long:
		var a := b.t * (0.75 + b.seed * 0.3) * (1.0 if b.seed > 0.4 else -1.0) + b.seed * 20.0
		var r := 5.0 + b.seed * 7.0
		var want := b.goal + Vector3(cos(a) * r, 5.0 + b.seed * 5.0 + sin(b.t) * 0.7, sin(a) * r)
		b.at = b.at.move_toward(want, dt * 7.0)
	else:
		var c := _by_clock(h, b, world.time)
		var want := Vector3(c[0].x, b.y, c[0].y)
		var l := b.at.distance_to(want)
		b.at = b.at.move_toward(want + Vector3(0, clampf((l - 1.5) * 0.4, 0.0, 4.0), 0), dt * clampf(l * 1.6, 1.2, 6.0))
		if l < 0.2 or b.t > long + 14.0:
			b.state = ON
			b.goal = Vector3(0, b.y, 0)
			b.tilt = Vector2.ZERO
			b.wing = 0.6
			b.lean = 0.0
			return
	var v := (b.at - was) / maxf(dt, 0.001)
	if Vector2(v.x, v.z).length() > 0.5:
		var y0 := b.yaw
		_look(b, atan2(-v.x, -v.z), dt, 5.0)
		b.tilt.x = lerpf(b.tilt.x, clampf(angle_difference(y0, b.yaw) / maxf(dt, 0.001) * -0.35, -0.6, 0.6), minf(1.0, dt * 3.0))
	if b.cd <= 0.0 and randf() < dt * 0.15:
		_say(h, b, -4.0)


func _look(b: Beast, yaw: float, dt: float, quick: float) -> void:
	b.yaw = lerp_angle(b.yaw, yaw, minf(1.0, dt * quick))


## Does it mind who's there?
func _mind(h: Herd, b: Beast, me: Node3D) -> void:
	if me == null:
		return
	var shy: float = h.meta.get("shy", 0.0)
	var d := me.global_position.distance_to(b.at)
	if h.meta.has("cross") and h.land != "sea" and me.seat < 0 and d < 5.0 and b.cd <= 0.0 and b.seed > 0.45:
		b.state = CHASE
		b.t = randf_range(5.0, 9.0)
		b.cd = 0.0
		_say(h, b, 0.0)
		b.cd = 1.0
		return
	if shy > 0.0 and d < shy * (0.7 + b.seed * 0.5):
		if h.meta.has("flies"):
			_take_off(h, b)
		else:
			_run_from(h, b, me.global_position, randf_range(2.0, 4.0) if shy < 12.0 else randf_range(4.0, 7.0))
	elif d < 1.5 and me.seat < 0 and Vector2(me.velocity.x, me.velocity.z).length() > 4.6 and shy <= 0.0:
		# (somebody running into them)
		_run_from(h, b, me.global_position, 1.6)
		_say(h, b, -4.0)


func _take_off(h: Herd, b: Beast) -> void:
	b.state = FLY
	b.t = 0.0
	b.goal = Vector3(b.home.x, b.at.y, b.home.y)
	h.calm = 26.0
	if b.seed > 0.5:
		_say(h, b, -5.0)


func _run_from(h: Herd, b: Beast, from: Vector3, secs: float) -> void:
	if b.state in [FLY, DOWN]:
		return
	var d := b.at - from
	d.y = 0.0
	d = d.normalized() if d.length() > 0.05 else Vector3(sin(b.seed * 40.0), 0, cos(b.seed * 40.0))
	d = d.rotated(Vector3.UP, (b.seed - 0.5) * 1.1)
	b.state = FLEE
	b.goal = d
	b.t = secs
	h.calm = maxf(h.calm, secs + 6.0)


## A horn, a bang: everybody within `r` metres makes off (or up).
func scare(pos: Vector3, r: float) -> void:
	for h in herds:
		if not h.node.visible or Vector2(pos.x - h.at.x, pos.z - h.at.z).length() > h.reach + r:
			continue
		for b in h.beasts:
			if b.state in [ON, BACK] and b.at.distance_to(pos) < r:
				if h.meta.has("flies"):
					_take_off(h, b)
				else:
					_run_from(h, b, pos, randf_range(1.5, 3.5))


## Something blew up.
func blast(at: Vector3, r: float) -> void:
	scare(at, r * 5.0 + 20.0)
	for h in herds:
		if not h.node.visible:
			continue
		for b in h.beasts:
			var d := b.at - at
			if d.length() < r * 1.6 and b.state != FLY:
				d.y = 0.0
				_throw(h, b, d.normalized() * lerpf(9.0, 3.0, d.length() / (r * 1.6)) + Vector3(0, 6.0, 0), null)


func _throw(h: Herd, b: Beast, vel: Vector3, by: Node3D) -> void:
	b.state = FLY
	b.goal = Vector3.ZERO
	b.vel = vel
	b.spin = Vector2(randf_range(-7.0, 7.0), randf_range(-6.0, 6.0)) / maxf(0.5, sqrt(float(h.meta["h"])))
	b.up = 0.0
	b.foe = by
	b.cd = 0.0
	h.calm = maxf(h.calm, 12.0)
	_say(h, b, 3.0)
	_puff(h, b, 1.0)


## Wool, feathers, whatever comes off them.
func _puff(h: Herd, b: Beast, k: float) -> void:
	if h.kind in ["sheep", "hen", "goose", "gull", "rabbit"]:
		Fx.dust(world.level_root, b.at + Vector3(0, 0.3, 0), 0.5 * k)


func _physics_process(_delta: float) -> void:
	if world == null:
		return
	var cam := get_viewport().get_camera_3d()
	if cam == null:
		return
	var eye := cam.global_position
	var near := herds.filter(func(h: Herd) -> bool: return h.node.visible and Vector2(eye.x - h.at.x, eye.z - h.at.z).length() < h.reach + NEAR)
	if not near.is_empty():
		var danger: Array = []
		for v in world.vehicles:
			if v != null and is_instance_valid(v) and v.global_position.distance_squared_to(eye) < 14400.0:
				var vel: Vector3 = v.linear_velocity
				if Vector2(vel.x, vel.z).length() > 0.6:
					danger.append([v.global_transform, v.hull_c, v.hull_e, vel, Vector2(vel.x, vel.z).length(), v])
		for w in get_tree().get_nodes_in_group("cars_moved"):
			if w is RigidBody3D and not w.sleeping and w.linear_velocity.length() > 1.5 and w.global_position.distance_squared_to(eye) < 6400.0:
				danger.append([w.global_transform, Vector3(0, 0.7, 0), Vector3(0.95, 0.75, 2.0), w.linear_velocity, w.linear_velocity.length(), w])
		if not danger.is_empty():
			for h: Herd in near:
				for b in h.beasts:
					if b.state != FLY or not h.meta.has("flies"):
						for dg in danger:
							if _in_the_way(h, b, dg):
								break
	_keep_off(world.local_player(), near)


## Is this one about to hit it, or did it just do that?
func _in_the_way(h: Herd, b: Beast, dg: Array) -> bool:
	var xf: Transform3D = dg[0]
	var c: Vector3 = dg[1]
	var e: Vector3 = dg[2]
	var sp: float = dg[4]
	var o := b.at - xf.origin
	var reach := e.z + absf(c.z) + 2.0 + sp * 1.3
	if o.x * o.x + o.z * o.z > reach * reach:
		return false
	var l := xf.basis.inverse() * o
	var r: float = float(h.meta["r"]) * b.size
	var tall: float = float(h.meta["h"]) * b.size
	if absf(l.x - c.x) < e.x + r and absf(l.z - c.z) < e.z + r and l.y < c.y + e.y and l.y > c.y - e.y - tall:
		if b.state == FLY and b.vel.length() > sp * 0.6:
			return false
		var vel: Vector3 = dg[3]
		var kg: float = float(h.meta["kg"]) * b.size
		if sp > 2.2 or kg < 20.0:
			var flat := Vector3(vel.x, 0, vel.z)
			var side := flat.normalized().cross(Vector3.UP)
			var k := lerpf(1.15, 0.85, clampf(kg / 500.0, 0.0, 1.0))
			_throw(h, b, flat * k + side * randf_range(-0.2, 0.2) * sp + Vector3(0, clampf(sp * 0.42, 1.8, 8.5) * lerpf(1.0, 0.7, clampf(kg / 500.0, 0.0, 1.0)), 0), dg[5])
			world.sfx.play_at("thud", b.at + Vector3(0, tall * 0.5, 0), clampf(-6.0 + sp * 0.5, -4.0, 5.0), lerpf(1.3, 0.7, clampf(kg / 500.0, 0.0, 1.0)))
			world.on_beast_hit(b.at + Vector3(0, tall * 0.5, 0), dg[5], sp, kg, h.kind)
			for q in h.beasts:
				if q != b and q.state in [ON, BACK] and q.at.distance_to(b.at) < 18.0:
					_run_from(h, q, b.at, randf_range(1.5, 3.5))
		else:
			# nudged: it goes, but in its own time, and so does whoever's pushing
			b.at += xf.basis.x * signf(l.x - c.x) * 0.03
			b.state = BACK
			_say(h, b, -4.0)
			if kg > 100.0:
				world.on_beast_hit(b.at + Vector3(0, tall * 0.5, 0), dg[5], sp, kg * 0.5, h.kind)
		return true
	# coming their way
	if sp > 3.0 and b.state in [ON, BACK]:
		var v: Vector3 = dg[3]
		var dir := Vector3(v.x, 0, v.z) / sp
		var along := o.dot(dir)
		var off := o.dot(dir.cross(Vector3.UP))
		if along > 0.0 and along < e.z + sp * 1.2 and absf(off) < e.x + 2.2:
			b.foe = dg[5]
			if h.meta.has("flies"):
				_take_off(h, b)
			elif b.seed < 0.62 or h.kind in ["hen", "deer", "rabbit"]:
				_run_from(h, b, b.at - dir * 2.0 - dir.cross(Vector3.UP) * signf(off if absf(off) > 0.05 else b.seed - 0.3) * 3.0, randf_range(1.2, 2.6))
			else:
				b.head = 0.2         # (chewing, watching it come)
	return false


## The nearest few are solid for whoever's on foot.
func _keep_off(me: Node3D, near: Array) -> void:
	if me == null or me.seat >= 0 or near.is_empty():
		for i in _posts.size():
			if _post_of[i] != null:
				_free(i)
		return
	if _posts.is_empty():
		for i in 5:
			var p := AnimatableBody3D.new()
			p.sync_to_physics = false
			p.collision_layer = 8
			p.collision_mask = 0
			var cs := CollisionShape3D.new()
			cs.shape = BoxShape3D.new()
			p.add_child(cs)
			p.physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
			p.position = Vector3(i * 4.0, -60.0, 0.0)
			add_child(p)
			_posts.append(p)
			_post_of.append(null)
	var here := me.global_position
	var close: Array = []
	for h: Herd in near:
		if Vector2(here.x - h.at.x, here.z - h.at.z).length() > h.reach + 8.0 or float(h.meta["kg"]) < 8.0:
			continue
		for b in h.beasts:
			if b.state in [ON, BACK] and b.at.distance_squared_to(here) < 16.0:
				close.append([b.at.distance_squared_to(here), b, h])
	close.sort_custom(func(a, b): return a[0] < b[0])
	close.resize(mini(close.size(), _posts.size()))
	var with_: Array = close.map(func(e): return e[1])
	for i in _posts.size():
		if _post_of[i] != null and not with_.has(_post_of[i]):
			_free(i)
	for e in close:
		var b: Beast = e[1]
		var h: Herd = e[2]
		var k := _post_of.find(b)
		var tall: float = float(h.meta["h"]) * b.size
		var xf := Transform3D(Basis(Vector3.UP, b.yaw), b.at + Vector3(0, tall * 0.5, 0))
		if k < 0:
			k = _post_of.find(null)
			_post_of[k] = b
			((_posts[k] as Node3D).get_child(0).shape as BoxShape3D).size = Vector3(float(h.meta["r"]) * 1.15, tall, float(h.meta["l"]) * 1.5) * Vector3(b.size, 1.0, b.size)
			Art.put_down(_posts[k], xf)
		else:
			(_posts[k] as Node3D).transform = xf


func _free(i: int) -> void:
	_post_of[i] = null
	Art.put_down(_posts[i], Transform3D(Basis(), Vector3(i * 4.0, -60.0, 0.0)))


func _write(h: Herd, i: int, _d: float) -> void:
	var b := h.beasts[i]
	var y := Basis(Vector3.UP, b.yaw)
	if b.tilt != Vector2.ZERO:
		y = y * Basis(Vector3.BACK, b.tilt.x) * Basis(Vector3.RIGHT, -b.tilt.y)
	var at := b.at + Vector3(0, b.up, 0)
	var tall: float = float(h.meta["h"]) * b.size
	if b.state == FLY and b.goal == Vector3.ZERO:
		# (it turns about its middle)
		at += Vector3(0, tall * 0.45, 0) - y * Vector3(0, tall * 0.45, 0)
	if h.land == "sea":
		at.y += -tall * 0.17 + sin(float(world.time if world != null else 0.0) * 1.3 + b.seed * 30.0) * 0.02
	h.mm.set_instance_transform(i, Transform3D(y.scaled(Vector3.ONE * b.size), at))
	h.mm.set_instance_custom_data(i, Color(b.ph, b.go, b.head, b.seed * 0.99 + 2.0 * roundf(b.wing * 8.0)))
