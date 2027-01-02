## The gondola up the snow island's mountain: two stations, six pylons, a cable up and one down, and
## cabins that come round every quarter of a minute. Where they are is written in a timetable worked
## out beforehand; the shared clock says which line of it we're on, so everybody sees the same. You
## can ride in them, with whatever you've carried in. Knock a pylon down and it all stops: the cable
## drops as low as the next pylons let it, cabins and all.
extends "res://scripts/carrier.gd"

const Arch = preload("res://scripts/arch.gd")
const Folk = preload("res://scripts/folk.gd")
const Isle = preload("res://scripts/isle.gd")
const Smash = preload("res://scripts/smash.gd")

const LOW := Vector3(790.0, 0.0, -655.0)        # (make_isles.py clears the way between them)
const TOP := Vector3(872.0, 128.0, -936.0)
## The pylons: [metres from the lower station's middle, how far the cable is over the ground there].
const POSTS := [[16.0, 9.6], [62.0, 11.0], [112.0, 11.0], [162.0, 11.0], [206.0, 10.0], [250.0, 9.0]]
const SIDE := 2.5              # the way up's on the left, the way down on the right, this far from the middle
const CABLE := 5.2             # over the ground in the stations
const FLOOR := -4.58           # the cabins' floor, under the cable
const WHEEL := 2.2             # the wheels are this far behind the stations' middles
const MOUTH := 6.6             # and their open sides this far in front of them
const CABINS := 16
const SLOW := 0.62             # m/s in the stations
const FAST := 6.0              # and out on the line
const TAKE := 1.25             # how quickly it gets there (m/s²)
const TICK := 0.25             # seconds from line to line of the timetable
const ROOM := AABB(Vector3(-1.12, -4.75, -1.46), Vector3(2.2, 2.6, 2.92))
## Who's in which cabin: [seat, who, what they're doing].
const RIDERS := {
	1: [[0, "ped_skier", "sit"], [3, "ped_skier2", "sit"]], 3: [[1, "ped_woolly", "phone2"], [0, "ped_snowkid", "sit"]], 6: [[2, "ped_sherpa", "slouch"]],
	8: [[0, "ped_skier2", "sit"], [1, "ped_skier", "sit"], [2, "ped_snowkid", "sit"]], 11: [[3, "ped_tourist", "sit"], [2, "ped_lady", "sit"]], 14: [[0, "ped_nun", "sit"], [2, "ped_punk", "slouch"]],
}

var length := 0.0
var secs := 0.0                          # how long once round takes
var ahead := Vector3.ZERO                # up the line, level
var right := Vector3.ZERO
var gone := 0                            # which pylons are down (a bit each; the stations are 64 and 128)
var stopped := -1.0                      # when it stopped, on the shared clock
var _u := PackedFloat32Array()           # the timetable: how far up the line …
var _v := PackedFloat32Array()           # … how far to the right of it …
var _yaw := PackedFloat32Array()         # … which way it faces …
var _door := PackedFloat32Array()        # … how far its door's open …
var _lean := PackedFloat32Array()        # … and how much it hangs back or forward
var _wire := PackedFloat32Array()        # the cable's height every metre from 6 m behind the lower station's middle on
var _was := PackedFloat32Array()         # (the same before the last pylon went)
var _will := PackedFloat32Array()
var _drop := 99.0                        # seconds since then
var _leaves: Array = []                  # [the two halves of its door, what's solid about them] a cabin
var _feet: Array = []                    # [number in the book of what breaks, which bit of `gone`]
var _ropes: MeshInstance3D
var _ticks := 0
var _hum: Array = []


## The stations and the pylons.
static func place(c: Dictionary, put: Callable) -> void:
	var line := TOP - LOW
	line.y = 0.0
	var a := line.normalized()
	var yaw := atan2(-a.x, -a.z)
	var feet: Array = []
	var n := Smash.items.size()
	put.call("sn_low", LOW, yaw)
	feet.append([_named(n, "Frame"), 64])
	n = Smash.items.size()
	put.call("sn_top", TOP, wrapf(yaw + PI, -PI, PI))
	feet.append([_named(n, "Frame"), 128])
	for i in POSTS.size():
		var p := LOW + a * float(POSTS[i][0])
		p.y = Isle.height(p.x, p.z) + float(POSTS[i][1])
		feet.append([Smash.items.size(), 1 << i])
		Arch.put(c, "sn_pylon", p, yaw)
	c["lift_feet"] = feet


## (the number of the part called `part` of what was put up last)
static func _named(from: int, part: String) -> int:
	for i in range(from, Smash.items.size()):
		for b in Smash.items[i]["bits"]:
			if b.has("arch") and (b["arch"] as RefCounted).book.parts[b["part"]]["name"] == part:
				return i
	return -1


func setup(feet: Array) -> void:
	name = "Lift"
	_feet = feet
	process_physics_priority = -20       # (before whoever's in it takes a step)
	var line := TOP - LOW
	line.y = 0.0
	length = line.length()
	ahead = line / length
	right = Vector3(-ahead.z, 0.0, ahead.x)
	_wire = _cable(0)
	_timetable()
	_ropes = MeshInstance3D.new()
	_ropes.name = "Ropes"
	_ropes.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_ropes.set_meta("keep", true)
	var m := ShaderMaterial.new()
	m.shader = load("res://shaders/wire.gdshader")
	m.set_shader_parameter("thick", 0.028)
	_ropes.material_override = m
	add_child(_ropes)
	_string()
	var leaf := Arch.book("sn_leaf")
	for i in CABINS:
		var b := Arch.book("sn_cabin%d" % (1 + i % 3))
		var body := body_of("Cabin%d" % i, b.parts[0]["boxes"])
		var mi := MeshInstance3D.new()
		mi.mesh = b.whole
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		body.add_child(mi)
		if b.fine != null:
			body.add_child(Arch.fine(b))
		var sh := MeshInstance3D.new()
		sh.mesh = b.shadow
		sh.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_SHADOWS_ONLY
		sh.visibility_range_end = 160.0
		body.add_child(sh)
		var two: Array = []
		for k in 2:
			var d := MeshInstance3D.new()
			d.mesh = leaf.whole
			d.visibility_range_end = 220.0
			d.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			d.position = Vector3(-1.075, FLOOR, -0.38 if k == 0 else 0.38)
			d.rotation.y = 0.0 if k == 0 else PI
			body.add_child(d)
			if leaf.fine != null:
				var pane := Arch.fine(leaf)
				pane.visibility_range_end = 220.0
				d.add_child(pane)
			two.append(d)
		var cs := CollisionShape3D.new()
		var bx := BoxShape3D.new()
		bx.size = Vector3(0.08, 2.2, 1.5)
		cs.shape = bx
		cs.position = Vector3(-1.08, FLOOR + 1.1, 0.0)
		body.add_child(cs)
		_leaves.append([two[0], two[1], cs])
		add_child(body)
		Art.smooth(body)
		cars.append([body, ROOM, Transform3D.IDENTITY])
		for r in RIDERS.get(i, []):
			var s: Array = (b.spots["seat"] as Array)[r[0]]
			var f := Folk.make(r[1], i)
			body.add_child(f)
			f.position = Vector3(s[0], FLOOR, s[2])
			f.rotation.y = s[3]
			f.act(r[2])
			f.no_shadow()
	reach = AABB(LOW + Vector3(-20, -8, 12), Vector3.ZERO).expand(TOP + Vector3(20, 24, -14)).expand(LOW + Vector3(-20, 0, 0))
	for i in CABINS:
		_put(i, 0.0, true)


# ------------------------------------------------------------------ the line

## How high the cable hangs, every metre, with those pylons gone.
func _cable(less: int) -> PackedFloat32Array:
	var low := LOW.y + CABLE
	var top := TOP.y + CABLE
	if less & 64:
		low = LOW.y + 1.0
	if less & 128:
		top = TOP.y + 1.0
	var on: Array = [[-6.0, low], [MOUTH, low]]
	for i in POSTS.size():
		if less & (1 << i) == 0:
			var p := LOW + ahead * float(POSTS[i][0])
			on.append([float(POSTS[i][0]), Isle.height(p.x, p.z) + float(POSTS[i][1])])
	on.append_array([[length - MOUTH, top], [length + 7.0, top]])
	var out := PackedFloat32Array()
	var k := 0
	for i in int(length + 13.0):
		var u := float(i) - 6.0
		while k < on.size() - 2 and u > float(on[k + 1][0]):
			k += 1
		var a: Array = on[k]
		var b: Array = on[k + 1]
		var span: float = b[0] - a[0]
		var t := clampf((u - float(a[0])) / span, 0.0, 1.0)
		var y := lerpf(a[1], b[1], t)
		if k > 0 and k < on.size() - 2:
			y -= span * span * 0.0006 * 4.0 * t * (1.0 - t)
		out.append(y)
	return out


func cable(u: float) -> float:
	var x := clampf(u + 6.0, 0.0, _wire.size() - 1.001)
	var i := int(x)
	return lerpf(_wire[i], _wire[i + 1], x - i)


## Once round, a line every quarter of a second: up on the left, round the upper wheel, down on the
## right, round the lower one.
func _timetable() -> void:
	var a := -WHEEL
	var b := length + WHEEL
	var turn := PI * SIDE
	var way := (b - a) * 2.0 + turn * 2.0
	var ds := 0.2
	var n := ceili(way / ds)
	var at := PackedFloat32Array()       # when it gets to each step of the way
	var t := 0.0
	for i in n + 1:
		at.append(t)
		t += ds / _pace(_spot(minf(i * ds, way))[0])
	secs = at[n]
	var lines := roundi(secs / TICK)
	var up := atan2(-ahead.x, -ahead.z)
	var k := 0
	for i in lines:
		var want := secs * i / lines
		while k < n - 1 and at[k + 1] < want:
			k += 1
		var s := (k + (want - at[k]) / maxf(at[k + 1] - at[k], 1e-6)) * ds
		var q := _spot(minf(s, way))
		_u.append(q[0])
		_v.append(q[1])
		_yaw.append(up - q[2])
		# the door opens once it's well inside, and shuts before it's out again
		_door.append(smoothstep(MOUTH - 0.8, MOUTH - 2.4, q[0]) if q[0] < length * 0.5 else smoothstep(length - MOUTH + 0.8, length - MOUTH + 2.4, q[0]))
		var v0 := _pace(_spot(maxf(s - 0.6, 0.0))[0])
		var v1 := _pace(_spot(minf(s + 0.6, way))[0])
		_lean.append(-(v1 * v1 - v0 * v0) / 2.4 / 9.8 * 0.45)
	# (from a standstill it doesn't tip over all at once)
	for r in 3:
		var was := _lean.duplicate()
		for i in lines:
			_lean[i] = (was[(i + lines - 2) % lines] + was[(i + lines - 1) % lines] + was[i] * 2.0 + was[(i + 1) % lines] + was[(i + 2) % lines]) / 6.0


## `s` metres into its round: [how far up the line, how far to the right, how far it's turned].
func _spot(s: float) -> Array:
	var a := -WHEEL
	var b := length + WHEEL
	var turn := PI * SIDE
	if s < b - a:
		return [a + s, -SIDE, 0.0]
	s -= b - a
	if s < turn:
		var w := s / SIDE
		return [b + sin(w) * SIDE, -cos(w) * SIDE, w]
	s -= turn
	if s < b - a:
		return [b - s, SIDE, PI]
	s -= b - a
	var w := minf(s / SIDE, PI)
	return [a - sin(w) * SIDE, cos(w) * SIDE, PI + w]


func _pace(u: float) -> float:
	var out := minf(u - MOUTH + 1.0, length - MOUTH + 1.0 - u)
	if out <= 0.0:
		return SLOW
	return minf(FAST, sqrt(SLOW * SLOW + 2.0 * TAKE * out))


# ------------------------------------------------------------------ running

func _physics_process(delta: float) -> void:
	if world == null:
		return
	_ticks += 1
	var t0 := Time.get_ticks_usec()
	if _drop < 6.0:
		_drop += delta
		var w := 1.0 - exp(-1.6 * _drop) * cos(4.4 * _drop)
		for i in _wire.size():
			_wire[i] = lerpf(_was[i], _will[i], w)
		if _ticks % 2 == 0:
			_string()
	var now: float = world.time
	if stopped >= 0.0 and now > stopped:
		now = stopped + (1.0 - exp(-(now - stopped) / 0.9)) * 0.9
	var cam := get_viewport().get_camera_3d()
	var eye := cam.global_position if cam != null else LOW
	var room := reach.grow(700.0)
	var me = world.local_player()
	var far := not room.has_point(eye) and (me == null or not room.has_point(me.global_position))
	for i in CABINS:
		if far and (_ticks + i) % 12 != 0:
			cars[i][2] = Transform3D.IDENTITY
			continue
		_put(i, now, false)
	if _ticks % 20 == 0 and world.multiplayer.is_server():
		_look()
	Net.slow(t0, "lift tick", 4.0)


func _put(i: int, now: float, jump: bool) -> void:
	var n := _u.size()
	var x := fposmod(now / secs + float(i) / CABINS, 1.0) * n
	var k := int(x) % n
	var f := x - int(x)
	var l := (k + 1) % n
	var u := lerpf(_u[k], _u[l], f)
	var v := lerpf(_v[k], _v[l], f)
	var yaw := lerp_angle(_yaw[k], _yaw[l], f)
	var p := LOW + ahead * u + right * v
	p.y = cable(u)
	var lean := lerpf(_lean[k], _lean[l], f)
	var out := minf(smoothstep(MOUTH + 4.0, MOUTH + 30.0, u), smoothstep(length - MOUTH - 4.0, length - MOUTH - 30.0, u))
	var sway := sin(now * 1.1 + i * 2.4) * 0.012 * out
	if stopped >= 0.0:
		# hanging there, or lying in the snow
		sway += sin(_drop * 3.1 + i) * 0.16 * exp(-_drop * 0.5) * (1.0 if _drop < 90.0 else 0.0)
		var g := Isle.height(p.x, p.z) if out > 0.0 else -INF
		if p.y + FLOOR < g + 0.16:
			p.y = g + 0.16 - FLOOR
			sway *= 0.2
	shift(i, Transform3D(Basis(Vector3.UP, yaw) * Basis(Vector3.RIGHT, lean) * Basis(Vector3.BACK, sway), p), jump)
	var open := lerpf(_door[k], _door[l], f) if stopped < 0.0 else 1.0
	var d: Array = _leaves[i]
	if absf(open - float(d[0].get_meta("open", -1.0))) > 0.001:
		d[0].set_meta("open", open)
		(d[0] as Node3D).position = Vector3(-1.075 - 0.05 * minf(open * 6.0, 1.0), FLOOR, -0.38 - 0.74 * open)
		(d[1] as Node3D).position = Vector3(-1.075 - 0.05 * minf(open * 6.0, 1.0), FLOOR, 0.38 + 0.74 * open)
		(d[2] as CollisionShape3D).disabled = open > 0.35


# ------------------------------------------------------------------ when something of it goes

## (host) Is it all still standing?
func _look() -> void:
	var now := gone
	for e in _feet:
		if int(e[0]) >= 0 and Smash.items[e[0]]["broken"]:
			now |= int(e[1])
	if now != gone:
		world._event_all("lift", [now, stopped if stopped >= 0.0 else float(world.time)])


func told(less: int, when: float, fresh := true) -> void:
	if less == gone:
		return
	gone = less
	stopped = when
	_was = _wire.duplicate()
	_will = _cable(less)
	_drop = 0.0 if fresh else 5.9
	if fresh and world != null and world.get("sfx") != null:
		world.sfx.play_at("clang", LOW.lerp(TOP, 0.5), 4.0, 0.6)


## What somebody who comes later has to know.
func news() -> Array:
	return [[gone, stopped]] if gone != 0 else []


## The cables' mesh.
func _string() -> void:
	var line := PackedVector3Array()
	var a := -WHEEL
	var b := length + WHEEL
	var pt := func(u: float, v: float) -> void:
		line.append(LOW * Vector3(1, 0, 1) + ahead * u + right * v + Vector3(0, cable(u), 0))
	var u := a
	while u < b:
		pt.call(u, -SIDE)
		u += 2.0
	for i in 15:
		pt.call(b + sin(PI * i / 14.0) * SIDE, -cos(PI * i / 14.0) * SIDE)
	u = b
	while u > a:
		pt.call(u, SIDE)
		u -= 2.0
	for i in 15:
		pt.call(a - sin(PI * i / 14.0) * SIDE, cos(PI * i / 14.0) * SIDE)
	_ropes.mesh = tube(line, 0.028, 5)


## A tube along the line.
static func tube(line: PackedVector3Array, r: float, sides := 5) -> ArrayMesh:
	var vs := PackedVector3Array()
	var ns := PackedVector3Array()
	var ix := PackedInt32Array()
	for i in line.size():
		var d := (line[mini(i + 1, line.size() - 1)] - line[maxi(i - 1, 0)]).normalized()
		var x := d.cross(Vector3.UP)
		x = Vector3.RIGHT if x.length_squared() < 1e-6 else x.normalized()
		var y := x.cross(d)
		for k in sides:
			var n := x * cos(TAU * k / sides) + y * sin(TAU * k / sides)
			vs.append(line[i] + n * r)
			ns.append(n)
		if i > 0:
			var o := (i - 1) * sides
			for k in sides:
				var l := (k + 1) % sides
				ix.append_array([o + k, o + l, o + sides + k, o + l, o + sides + l, o + sides + k])
	var arr := []
	arr.resize(Mesh.ARRAY_MAX)
	arr[Mesh.ARRAY_VERTEX] = vs
	arr[Mesh.ARRAY_NORMAL] = ns
	arr[Mesh.ARRAY_INDEX] = ix
	var m := ArrayMesh.new()
	m.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arr)
	return m
