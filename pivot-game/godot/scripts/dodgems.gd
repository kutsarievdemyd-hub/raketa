## DODGY PARKING, LAVALAND's bumper cars: real cars like all the others (car_vehicle.gd), only with a tyre round them.
## Three stand there for whoever likes one. In the rest somebody's sitting already, and as soon as one of us gets in,
## the host lets go of the brakes: they pick on each other for a while, but mostly on us.
extends Node

const Cars = preload("res://scripts/cars.gd")
const Folk = preload("res://scripts/folk.gd")

const PAID := -2                  # in a vehicle's seat: somebody who's bought a ticket (police.gd has officers at -1)
const COLOURS := ["#D3222A", "#2E6FD8", "#FFC93C", "#2AA79B", "#F1EEE6", "#4DAF4A", "#23262C", "#7FD4FF", "#E8518D", "#FFC93C", "#D3222A"]
const WHO := ["ped_granny", "ped_punk", "ped_nun", "ped_business", "ped_student", "ped_grandpa", "ped_mayor", "ped_hair"]
const HALF := Vector2(12.0, 8.0)  # m: half as wide, half as deep as the floor
const AWAKE := 5                  # so many of them go round
const FROM := 54000               # (their numbers among the people who get thrown about)

var world: Node = null
var at: Transform3D
var bodies: Array = []            # where they're parked: the cars (gone as soon as somebody's taken them)
var bases: Array[Vector3] = []
var who: Array[String] = []       # who's in it ("": it's free)
var nos := {}                     # car -> its number among the vehicles
var _faces := {}                  # car -> who's drawn in it
var _mind := {}                   # car -> [whom it's after, till when, reversing till when, which way then, since when it's stuck]
var _busy := 0.0                  # s: so long they'll go on
var _wait := 0.0
var _glee := {}                   # car -> s: hands up


static func build(c: Dictionary, spots: Dictionary, xf: Transform3D) -> void:
	if not ResourceLoader.exists("res://assets/cars/dodgem.res"):
		return
	var me := (load("res://scripts/dodgems.gd") as GDScript).new() as Node
	me.name = "Dodgems"
	me.at = xf
	var k := 0
	for n in ["car", "free"]:
		for s: Array in spots[n]:
			var b := Cars.parked(c["root"], "dodgem", Color(COLOURS[k % COLOURS.size()]), s[0], s[1])
			me.bodies.append(b)
			me.bases.append(b.get_meta("base"))
			me.who.append(WHO[k] if n == "car" else "")
			k += 1
	(c["root"] as Node).add_child(me)
	c["dodgems"] = me


## Is that on the floor of it?
func inside(p: Vector3, more := 0.0) -> bool:
	var q := at.affine_inverse() * p
	return absf(q.x) < HALF.x + more and absf(q.z) < HALF.y + more and absf(q.y) < 3.0


## Everybody: the one that stood at `base` is vehicle `no` from now on.
func taken(no: int, base) -> void:
	if not base is Vector3:
		return
	for n in bases.size():
		if bases[n].distance_to(base) < 0.3:
			nos[n] = no
			if _faces.has(n) and is_instance_valid(_faces[n]):
				_faces[n].queue_free()
			_faces.erase(n)


func _car(n: int) -> Node3D:
	if nos.has(n):
		var v = world._vehicle_at(nos[n])
		return v if v != null and v.car_kind == "dodgem" else null
	return bodies[n] if is_instance_valid(bodies[n]) else null


## Everybody: two of them have met there.
func bounced(p: Vector3, hard: float) -> void:
	for n: int in _faces:
		var f = _faces[n]
		if is_instance_valid(f) and f.is_inside_tree() and f.global_position.distance_squared_to(p) < 5.0:
			f.act("whee")
			if hard > 3.0:
				f.open_wide(0.8)
			_glee[n] = 0.9
		if multiplayer.is_server() and nos.has(n) and _mind.has(n):
			var v = _car(n)
			if v != null and v.global_position.distance_squared_to(p) < 3.0 and world.time > float(_mind[n][2]) + 0.5:
				# that was fun: back off, and look for somebody else
				_mind[n][2] = world.time + randf_range(0.5, 1.3)
				_mind[n][3] = randf_range(-1.0, 1.0)
				_mind[n][1] = 0.0


func _physics_process(delta: float) -> void:
	if world == null:
		return
	if multiplayer.is_server() and _busy > 0.0:
		_busy -= delta
		for n: int in nos:
			if who[n] != "":
				_drive(n, delta)
	for n: int in _glee.keys():
		_glee[n] -= delta
		if _glee[n] <= 0.0:
			_glee.erase(n)
			if _faces.has(n) and is_instance_valid(_faces[n]):
				_faces[n].act("drive")
	_wait -= delta
	if _wait > 0.0:
		return
	_wait = 0.3
	_dress()
	if multiplayer.is_server():
		_look_round()


## Who's sitting in them, for whoever's near enough to see it.
func _dress() -> void:
	var cam := get_viewport().get_camera_3d()
	var near: bool = cam != null and cam.global_position.distance_squared_to(at.origin) < 8100.0
	var me = world.local_player()
	near = near or me != null and me.global_position.distance_squared_to(at.origin) < 2500.0
	for n in who.size():
		if who[n] == "":
			continue
		var b := _car(n) if near or _faces.has(n) or nos.has(n) else null
		if b != null and nos.has(n) and int(b.seats[0]) > 0:
			_out(n, b)
			continue
		var f = _faces.get(n)
		if b == null or not near:
			if f != null and is_instance_valid(f):
				f.queue_free()
			_faces.erase(n)
		elif f == null or not is_instance_valid(f):
			f = Folk.make(who[n], 700 + n)
			f.seat_at(Cars.seat("dodgem", 0), "drive", Cars.rider("dodgem"))
			f.no_shadow()
			b.add_child(f)
			_faces[n] = f


## Somebody's had them out of it.
func _out(n: int, b: Node3D) -> void:
	var kind := who[n]
	who[n] = ""
	if _faces.has(n) and is_instance_valid(_faces[n]):
		_faces[n].queue_free()
	_faces.erase(n)
	var ppl = world.anchors.get("people")
	if ppl != null:
		var p: Vector3 = b.global_transform * (Cars.door("dodgem", 0) + Vector3(0, 0.35, 0))
		ppl.throw_out(FROM + n, kind, 700 + n, Transform3D(Basis(Vector3.UP, b.global_rotation.y), p), Vector3(0, 1.5, 0) + b.global_basis.x * -1.6, "carjacked", 0, null)


# ------------------------------------------------------------------ the host's

func _look_round() -> void:
	var one := false             # is one of us at it?
	var by := INF
	for p in world.players.values():
		by = minf(by, (p as Node3D).global_position.distance_to(at.origin))
	for v in world.vehicles:
		if v != null and v.get("rubber") == true and v.driver() > 0 and inside(v.global_position):
			one = true
	if one:
		_busy = 6.0
		# one after another they wake up
		var on := 0
		for n: int in nos:
			on += 1 if who[n] != "" else 0
		if on < AWAKE:
			for n in who.size():
				if who[n] != "" and not nos.has(n) and is_instance_valid(bodies[n]) and inside(bodies[n].global_position):
					_wake(n)
					break
	for n: int in nos:
		var v = _car(n)
		if v == null or who[n] == "":
			continue
		if _busy <= 0.0:
			v.throttle = 0.0
			v.steer_input = 0.0
			v.handbrake = true
		# (nobody about: nothing to work out)
		var still: bool = by > 60.0 and _busy <= 0.0
		if v.freeze != still:
			v.freeze = still


func _wake(n: int) -> void:
	var b = bodies[n]
	var no: int = world.vehicles.size()
	var args := [no, "dodgem", (b.get_meta("color") as Color).to_html(), b.global_transform, "fair", b.get_meta("base"), -1]
	world._hijack_log.append(args)
	world._event_all("hijack", args)
	var v = world._vehicle_at(no)
	if v != null:
		v.seats[0] = PAID
		v.last_active = Time.get_ticks_msec() * 0.001


func _drive(n: int, delta: float) -> void:
	var v = _car(n)
	if v == null or int(v.seats[0]) != PAID or v.freeze:
		return
	var now: float = world.time
	var m: Array = _mind.get(n, [null, 0.0, 0.0, 1.0, 0.0])
	_mind[n] = m
	var here: Vector3 = v.global_position
	if m[0] == null or not is_instance_valid(m[0]) or now > m[1] or not inside(m[0].global_position, 0.5):
		# whom shall we have? One of us, if there's one
		var best = null
		var most := 0.0
		for o in world.vehicles:
			if o == null or o == v or o.get("rubber") != true or not inside(o.global_position):
				continue
			var after := 0          # (there's a queue: two after the same one is plenty)
			for e: Array in _mind.values():
				after += 1 if e != m and is_same(e[0], o) else 0
			var w: float = randf_range(0.2, 1.0) * (2.4 if o.driver() > 0 else 1.0) / (1.0 + 0.06 * here.distance_to(o.global_position)) / (1.0 + 2.0 * after * after)
			if w > most:
				most = w
				best = o
		m[0] = best
		m[1] = now + randf_range(3.0, 7.0)
	var to: Vector3 = (m[0].global_position + m[0].linear_velocity * 0.4) if m[0] != null else at.origin
	var q: Vector3 = v.global_transform.affine_inverse() * to
	var off := atan2(q.x, -q.z)
	v.handbrake = false
	if not inside(here, -0.9) and m[0] != null:
		# (not out of the gate: back into the middle)
		q = v.global_transform.affine_inverse() * (at * Vector3(0, 0, 0))
		off = atan2(q.x, -q.z)
		if now < m[2] and q.z < 0.0:
			m[2] = 0.0
	if now < m[2]:
		v.throttle = -1.0
		v.steer_input = m[3]
		return
	v.throttle = 1.0 if absf(off) < 1.9 or v.speed < 2.0 else 0.6
	v.steer_input = clampf(off * 1.7, -1.0, 1.0)
	m[4] = m[4] + delta if absf(v.speed) < 0.5 else 0.0
	if m[4] > 0.7:
		m[4] = 0.0
		m[2] = now + randf_range(0.6, 1.4)
		m[3] = 1.0 if randf() < 0.5 else -1.0
