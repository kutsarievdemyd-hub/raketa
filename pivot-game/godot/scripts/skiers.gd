## Skiers coming down the snow island's two pistes, skaters on the rink and out on the lake. Where they
## are comes from the shared clock, as with the cars; get in one's way with something heavy and they're
## off their feet (on this computer: nobody's score depends on it), to be back on the next round.
extends Node3D

const Art = preload("res://scripts/art.gd")
const Folk = preload("res://scripts/folk.gd")
const Isle = preload("res://scripts/isle.gd")

const SEEN := 420.0
const TICK := 0.25
const FROM := 52000              # (their numbers among the people who get thrown about)
## [what they are, which skis, which piste, how wide they swing (m), metres from bend to bend, how quick (1 = 8 m/s), where in the round]
const SKIERS := [
	["ped_skier", "ski_red", 0, 3.4, 34.0, 1.12, 0.02], ["ped_skier2", "ski_blue", 1, 3.0, 38.0, 0.95, 0.07], ["ped_snowkid", "ski_yellow", 1, 1.2, 24.0, 1.25, 0.13],
	["ped_grandpa", "ski_blue", 1, 4.2, 44.0, 0.62, 0.21], ["ped_skier", "ski_yellow", 0, 2.6, 30.0, 1.05, 0.25], ["ped_nun", "ski_red", 0, 0.3, 60.0, 1.42, 0.33],
	["ped_skier2", "ski_red", 0, 3.6, 36.0, 0.98, 0.41], ["ped_woolly", "ski_yellow", 1, 3.8, 40.0, 0.74, 0.46], ["ped_skier", "ski_blue", 1, 3.2, 34.0, 1.08, 0.55],
	["ped_snowkid", "ski_red", 1, 0.8, 22.0, 1.32, 0.60], ["ped_business", "ski_blue", 0, 2.8, 42.0, 0.9, 0.67], ["ped_skier2", "ski_yellow", 0, 3.0, 32.0, 1.1, 0.74],
	["ped_skier", "ski_red", 1, 3.6, 38.0, 0.9, 0.81], ["ped_granny", "ski_yellow", 1, 2.2, 50.0, 0.5, 0.88], ["ped_woolly", "ski_blue", 0, 3.2, 38.0, 0.82, 0.93],
]
## [what they are, the middle of their round, half as long, half as wide, metres a second, where in it, turned]
const SKATERS := [
	["ped_snowkid", Vector3(706.0, 0.05, -546.0), 9.6, 5.0, 3.2, 0.0, 0.0], ["ped_woolly", Vector3(706.0, 0.05, -546.0), 8.2, 3.9, 2.4, 0.3, 0.0],
	["ped_grandpa", Vector3(706.0, 0.05, -546.0), 6.6, 2.7, 1.3, 0.62, 0.0], ["ped_nun", Vector3(706.0, 0.05, -546.0), 10.2, 5.6, 4.2, 0.5, 0.0],
	["ped_skier2", Vector3(706.0, 0.05, -546.0), 8.9, 4.5, 2.8, 0.78, 0.0], ["ped_snowkid", Vector3(709.0, 0.05, -545.0), 3.2, 1.6, 1.8, 0.1, 0.4],
	["ped_woolly", Vector3(974.0, 4.06, -657.0), 19.0, 13.0, 3.4, 0.2, 0.2], ["ped_business", Vector3(972.0, 4.06, -655.0), 13.0, 8.0, 3.0, 0.7, -0.3],
]
## From the lift to where the pistes start, and from where they end to the lift.
const TO_START := [[Vector2(868.6, -947.0), Vector2(860.0, -944.0), Vector2(854.0, -934.0)], [Vector2(878.0, -946.0), Vector2(884.0, -940.0), Vector2(882.5, -930.0)]]
const TO_LIFT := [[Vector2(762.0, -640.8), Vector2(776.0, -642.2), Vector2(787.0, -645.2)], [Vector2(816.0, -641.0), Vector2(803.0, -642.4), Vector2(793.0, -645.2)]]

class Skier:
	var id := 0
	var kind := ""
	var node: Node3D
	var way := 0
	var wide := 0.0
	var k := 0.0
	var pace := 1.0
	var off := 0.0
	var hidden := false
	var till := -1.0       # knocked over: not to be seen before then
	var rows := []         # [what they skate round]
	var near := false

var world: Node = null
var ways: Array = []            # a piste each: [points a quarter of a second apart, which way it goes there, how steep, how far down it, how much it swings, how many seconds]
var skiers: Array[Skier] = []
var skaters: Array[Skier] = []
var _ticks := 0


func setup() -> void:
	name = "Skiers"
	for i in 2:
		ways.append(_plan(i))
	for i in SKIERS.size():
		var d: Array = SKIERS[i]
		var s := _one(i, d[0], i * 3 + 1)
		s.way = d[2]
		s.wide = d[3]
		s.k = TAU / float(d[4])
		s.pace = d[5]
		s.off = d[6]
		s.node.act("ski")
		var kit := Art.prop(d[1])
		s.node.add_child(kit)
		skiers.append(s)
	for i in SKATERS.size():
		var d: Array = SKATERS[i]
		var s := _one(100 + i, d[0], i * 5 + 2)
		s.rows = d
		s.node.act("skate")
		skaters.append(s)


func _one(id: int, kind: String, looks: int) -> Skier:
	var s := Skier.new()
	s.id = id
	s.kind = kind
	s.node = Folk.make(kind, looks)
	s.node.set_meta("keep", true)
	add_child(s.node)
	s.node.visible = false
	return s


## A piste's round: out of the lift, down, and back to the lift, a point every quarter of a second at 8 m/s.
func _plan(i: int) -> Array:
	var line := Isle.way("snow", ["Regret Run", "The Granny Slope"][i])
	var pts := PackedVector2Array()
	for p in TO_START[i]:
		pts.append(p)
	for p in line:
		pts.append(Vector2(p.x, p.z))
	var n0: int = (TO_START[i] as Array).size()
	var n1 := pts.size()
	for p in TO_LIFT[i]:
		pts.append(p)
	# even steps of half a metre
	var out := PackedVector3Array()
	var part := PackedFloat32Array()
	for j in pts.size() - 1:
		var l := pts[j].distance_to(pts[j + 1])
		var m := maxi(1, roundi(l / 0.5))
		for q in m:
			var p := pts[j].lerp(pts[j + 1], float(q) / m)
			out.append(Vector3(p.x, 0.0, p.y))
			part.append(0.0 if j < n0 else (2.0 if j >= n1 - 1 else 1.0))
	# (corners rounded off)
	for r in 24:
		for j in range(1, out.size() - 1):
			out[j] = (out[j - 1] + out[j] * 2.0 + out[j + 1]) * 0.25
	for j in out.size():
		out[j].y = Isle.height(out[j].x, out[j].z)
	var start := part.find(1.0)
	var stop := part.rfind(1.0)
	var at := PackedFloat32Array([0.0])
	var v := 1.6
	for j in range(1, out.size()):
		var want := 1.8
		if j > start and j < stop:
			want = minf(8.0, sqrt(1.8 * 1.8 + 2.0 * 2.2 * (stop - j) * 0.5))
		v = minf(want, v + 1.6 * 0.5 / maxf(v, 1.0))
		at.append(at[j - 1] + 0.5 / v)
	var secs := at[at.size() - 1]
	var rows := int(secs / TICK)
	var ps := PackedVector3Array()
	var yaws := PackedFloat32Array()
	var ups := PackedFloat32Array()
	var far := PackedFloat32Array()
	var sw := PackedFloat32Array()
	var j := 0
	for r in rows:
		while j < at.size() - 2 and at[j + 1] < r * TICK:
			j += 1
		var f := clampf((r * TICK - at[j]) / maxf(at[j + 1] - at[j], 1e-5), 0.0, 1.0)
		ps.append(out[j].lerp(out[j + 1], f))
		var a := out[maxi(j - 3, 0)]
		var b := out[mini(j + 4, out.size() - 1)]
		var d := b - a
		yaws.append(atan2(-d.x, -d.z))
		ups.append(atan2(d.y, Vector2(d.x, d.z).length()))
		far.append((j + f) * 0.5)
		sw.append(smoothstep(0.0, 24.0, (j - start) * 0.5) * smoothstep(0.0, 26.0, (stop - j) * 0.5))
	return [ps, yaws, ups, far, sw, secs]


func _physics_process(delta: float) -> void:
	if world == null:
		return
	_ticks += 1
	var cam := get_viewport().get_camera_3d()
	if cam == null:
		return
	var eye := cam.global_position
	if eye.distance_squared_to(Vector3(830.0, 60.0, -760.0)) > 760.0 * 760.0:
		if _ticks % 30 == 0:
			for s: Skier in skiers + skaters:
				s.node.visible = false
		return
	var t0 := Time.get_ticks_usec()
	var now: float = world.time
	for s: Skier in skiers:
		if s.near or (_ticks + s.id) % 5 == 0:
			_ski(s, now, eye)
	for s: Skier in skaters:
		if s.near or (_ticks + s.id) % 5 == 0:
			_skate(s, now, eye)
	if _ticks % 3 == 0:
		_meets()
	Net.slow(t0, "skiers", 4.0)


func _ski(s: Skier, now: float, eye: Vector3) -> void:
	var w: Array = ways[s.way]
	var ps: PackedVector3Array = w[0]
	# (a minute in the lift and with a cup of something hot, then they're up there again)
	var round_ := float(w[5]) / s.pace + 75.0
	var t := fposmod(now + s.off * round_, round_) * s.pace
	var x := t / TICK
	if x >= ps.size() - 1 or now < s.till:
		s.node.visible = false
		s.near = false
		return
	var i := int(x)
	var f := x - i
	var p := ps[i].lerp(ps[i + 1], f)
	var d2 := p.distance_squared_to(eye)
	s.near = d2 < 90.0 * 90.0
	if d2 > SEEN * SEEN:
		s.node.visible = false
		return
	var yaw := lerp_angle(w[1][i], w[1][i + 1], f)
	var sw := lerpf(w[4][i], w[4][i + 1], f) * s.wide
	var a := lerpf(w[3][i], w[3][i + 1], f) * s.k + s.id * 1.7
	var side := Vector3(cos(yaw), 0, -sin(yaw))
	p += side * sin(a) * sw
	p.y = Isle.height(p.x, p.z) + 0.03
	var turn := atan(sw * s.k * cos(a))
	var pitch: float = lerpf(w[2][i], w[2][i + 1], f) * cos(turn)
	var v := 8.0 * s.pace
	var roll := clampf(-sw * s.k * s.k * sin(a) * v * v / 9.8 * 0.55, -0.6, 0.6)
	var fresh := not s.node.visible
	s.node.visible = true
	# (they stand straight off the slope; across it one side's higher than the other)
	s.node.transform = Transform3D(Basis(Vector3.UP, yaw - turn) * Basis(Vector3.RIGHT, pitch) * Basis(Vector3.BACK, -roll), p)
	if fresh:
		s.node.reset_physics_interpolation()


func _skate(s: Skier, now: float, eye: Vector3) -> void:
	var d: Array = s.rows
	var m: Vector3 = d[1]
	var d2 := m.distance_squared_to(eye)
	s.near = d2 < 90.0 * 90.0
	if d2 > SEEN * SEEN * 0.5 or now < s.till:
		s.node.visible = false
		return
	var rx: float = d[2]
	var rz: float = d[3]
	var way := PI * (3.0 * (rx + rz) - sqrt((3.0 * rx + rz) * (rx + 3.0 * rz)))
	var a := -(now * float(d[4]) / way + float(d[5])) * TAU
	var b := Basis(Vector3.UP, d[6])
	var p := m + b * Vector3(cos(a) * rx, 0.0, sin(a) * rz)
	var along := b * Vector3(sin(a) * rx, 0.0, -cos(a) * rz)
	var yaw := atan2(-along.x, -along.z)
	var lean := clampf(float(d[4]) * float(d[4]) / rz / 9.8, 0.0, 0.3)
	var fresh := not s.node.visible
	s.node.visible = true
	s.node.transform = Transform3D(Basis(Vector3.UP, yaw + sin(now * 2.6 + s.id) * 0.07) * Basis(Vector3.BACK, lean + sin(now * 2.6 + s.id) * 0.05), p)
	s.node.act("skate" if sin(now * 2.6 + s.id) > 0.0 else "skate2")
	if fresh:
		s.node.reset_physics_interpolation()


## Whoever's been run into.
func _meets() -> void:
	for s: Skier in skiers + skaters:
		if not s.near or not s.node.visible:
			continue
		var p := s.node.position + Vector3(0, 0.8, 0)
		for v in world.vehicles:
			if v == null or not is_instance_valid(v) or (v as Node3D).global_position.distance_squared_to(p) > 140.0 or not "sweep_lo" in v:
				continue
			var box := AABB(v.sweep_lo, v.sweep_hi - v.sweep_lo).grow(0.4)
			if box.has_point((v as Node3D).global_transform.affine_inverse() * p):
				var vel: Vector3 = v.linear_velocity if "linear_velocity" in v else Vector3.ZERO
				_down(s, vel + Vector3(0, 2.2 + vel.length() * 0.18, 0), v)
				break


func _down(s: Skier, vel: Vector3, by: Node3D) -> void:
	s.till = float(world.time) + 45.0
	s.node.visible = false
	s.near = false
	var ppl = world.anchors.get("people")
	if ppl != null:
		ppl.throw_out(FROM + s.id, s.kind, s.id * 3 + 1, Transform3D(Basis(Vector3.UP, s.node.rotation.y), s.node.position), vel, "ped_hit", world.voice.pick("ped_hit") if world.get("voice") != null else 0, by)
	if world.get("sfx") != null:
		world.sfx.play_at("thud", s.node.position, 0.0, 1.0)
