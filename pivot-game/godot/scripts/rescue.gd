## Who comes when something has happened: an ambulance for somebody who's been run over, the fire brigade for
## whatever burns, a patrol car to write it all down. The host sends them (one that's about anyway and isn't far, or
## another from round the corner), the traffic brings them there (traffic.gd), and what they do once they're there
## everybody plays for themselves, the way it is with everything else in the street (scenes.gd).
extends Node

const Art = preload("res://scripts/art.gd")
const Cars = preload("res://scripts/cars.gd")
const Folk = preload("res://scripts/folk.gd")
const Fx = preload("res://scripts/fx.gd")
const Roads = preload("res://scripts/roads.gd")

const NEW := 300          # those who're sent for specially are numbered from here on (the flyers begin at 600)
const LAST := 590
const MOST := 3           # so many on their way at once
const FAR := 460.0        # m they may have to come
const HIDDEN := 330.0     # from here on nobody sees one turn up out of nowhere
const REACH := 24.0       # that close to a road it has to have happened
const STAY := {"medic": 17.0, "hose": 21.0, "report": 18.0}

var traffic
var world
var scenes
var _calls: Array = []    # host: [when, kind, where, what, key]
var _under := {}          # host: car number -> what it's been sent for
var _next := NEW
var _seen := {}           # host: kind -> when one was last sent for
var _hoses: Array = []    # everybody: the fire brigade at work
var _cared: Array = []    # and the doctors: [the doctor, their patient]


# ---------------------------------------------------------------- the host sends them

## Host: something's happened at `at`. They should send a `kind` to do `what` there ("medic", "hose": `key` is what's
## burning (boom.gd), "report"), once somebody's got through to them.
func wanted(kind: String, at: Vector3, what: String, key := "", wait := 3.0) -> void:
	if world == null or not world.multiplayer.is_server():
		return
	for e: Array in _calls:
		if e[1] == kind and (e[2] as Vector3).distance_to(at) < 30.0:
			return
	var busy := _calls.size()
	for e: Dictionary in _under.values():
		if e["done"]:
			continue
		busy += 1
		if e["kind"] == kind and (e["at"] as Vector3).distance_to(at) < 30.0:
			return
	if busy >= MOST or world.time - float(_seen.get(kind, -99.0)) < 20.0:
		return
	_calls.append([world.time + wait * randf_range(0.7, 1.4), kind, at, what, key])


## Host, twice a second.
func direct(now: float, eyes: PackedVector3Array) -> void:
	for e: Array in _calls:
		if now >= float(e[0]):
			if _send(e[1], e[2], e[3], e[4], eyes) or now > float(e[0]) + 10.0:
				_calls.erase(e)
			break
	for id: int in _under.keys():
		var car = traffic.car_of(id)
		var e: Dictionary = _under[id]
		if car == null:
			_under.erase(id)
			continue
		if e["done"]:
			# (the ones that were only sent for go back to where they came from)
			if not e["new"]:
				_under.erase(id)
			elif now > float(e["since"]) + 6.0 and car.out.is_empty() and _hidden(car.body.position, eyes):
				_under.erase(id)
				world._event_all("unsent", [id])
			continue
		if e["there"]:
			if e.has("wet") and now > float(e["wet"]):
				e.erase("wet")
				world._event_all("douse", [e["key"]])
			if not car.stands:
				_leaves(car, e, now)
		elif now > float(e["since"]) + 80.0:
			_leaves(car, e, now)           # (it never got there)


func _send(kind: String, at: Vector3, what: String, key: String, eyes: PackedVector3Array) -> bool:
	var spec: Dictionary = Cars.KINDS[kind]
	var goals := _goals(at, float(spec["l"]) * 0.5)
	if goals.is_empty():
		return true              # (no road goes there: nobody comes)
	var best := {}
	var least := FAR
	for car in traffic.cars:
		if car.kind != kind or car.called or car.stands or not car.out.is_empty() or car.way.cross >= 0 or car.way.no >= Roads.lanes or car.blind > 0.0:
			continue
		for g: Array in goals:
			var l := _far(car.way, car.u, g)
			if l < least:
				least = l
				best = {"car": car, "goal": g, "from": car.way.no, "u": car.u}
	if least > 200.0:
		# (nobody near: another one, then, unless that has just as far to go)
		var other := _from_somewhere(at, goals, float(spec["l"]) * 0.5, eyes, least - 60.0)
		if not other.is_empty():
			best = other
		if best.is_empty():
			return false
	var g: Array = best["goal"]
	var tour := there_and_back(best["from"], g[0].no)
	if tour.is_empty():
		return false
	var car = best.get("car")
	if car == null:
		while traffic.car_of(_next) != null or world.street.body_no(world.street.WRECK + _next) != null:
			_next = _next + 1 if _next < LAST else NEW
		var id := _next
		_next = _next + 1 if _next < LAST else NEW
		world._event_all("sent", [id, kind, tour, best["u"]])
		car = traffic.car_of(id)
		if car == null:
			return false
	else:
		world._event_all("tour", [car.id, tour, best["u"]])
	car.called = true
	car.goal = g[0].no
	car.goal_u = g[1]
	car.wait = 0.0
	_seen[kind] = world.time
	_under[car.id] = {"kind": kind, "at": at, "what": what, "key": key, "since": world.time, "there": false, "done": false, "new": not best.has("car")}
	world._event_all("sentfor", [kind, at])
	return true


## Where along the road they could stop: [the lane, how far along it], one for each way they could come.
func _goals(at: Vector3, reach: float) -> Array:
	var out: Array = []
	var near := Roads.nearest(at, REACH)
	if near.is_empty():
		return out
	var w: Roads.Way = near[0]
	if w.cross >= 0:
		for i in Roads.crosses[w.cross].into:
			var l := Roads.ways[i]
			if not l.closed and not l.links.is_empty() and l.long > reach * 2.0 + 2.0:
				out.append([l, l.long - reach - 0.6])
	elif w.no < Roads.lanes:
		for l: Roads.Way in ([w, Roads.ways[w.twin]] if w.twin >= 0 else [w]):
			if l.closed or l.links.is_empty() or l.long < reach * 2.0 + 2.0:
				continue
			var u: float = (near[1] if l == w else l.long - float(near[1])) - reach - 8.0
			if u < reach + 0.5:
				u = minf(u + reach * 2.0 + 13.0, l.long - reach - 0.5)          # (past it, then)
			out.append([l, u])
	return out


## How far it is from there to that place, by road (INF: it can't be done).
func _far(w: Roads.Way, u: float, goal: Array) -> float:
	var g: Roads.Way = goal[0]
	if w == g:
		return float(goal[1]) - u if u < float(goal[1]) - 14.0 else INF
	var path := Roads.route(w.no, g.no)
	if path.size() < 2:
		return INF
	var l := -u - (g.long - float(goal[1]))
	for i in path:
		l += Roads.ways[i].long + 14.0
	return l


## A lane round the corner where one could come from without anybody seeing it turn up.
func _from_somewhere(at: Vector3, goals: Array, reach: float, eyes: PackedVector3Array, most: float) -> Dictionary:
	var list: Array = []
	for i in Roads.lanes:
		var w := Roads.ways[i]
		if w.closed or w.dirt or w.links.is_empty() or w.long < 24.0:
			continue
		var u := w.long * randf_range(0.25, 0.6)
		var d := w.at(u).distance_to(at)
		if d > 80.0 and d < FAR * 0.8:
			list.append([absf(d - 130.0), w, u])
	list.sort_custom(func(a: Array, b: Array) -> bool: return a[0] < b[0])
	var best := {}
	var least := most if most < FAR - 61.0 else FAR * 1.5
	var found := 0
	for e: Array in list.slice(0, 45):
		var w: Roads.Way = e[1]
		var u: float = e[2]
		var free := true
		for o in traffic._on[w.no]:
			free = free and absf(o.u - u) > o.reach + reach + 7.0
		if not free or not _hidden(w.at(u), eyes):
			continue
		for g: Array in goals:
			var l := _far(w, u, g)
			if l < least and l > 70.0:
				least = l
				best = {"goal": g, "from": w.no, "u": u}
		if not best.is_empty():
			found += 1
			if found > 2:
				break
	return best


## Nobody would see something turn up (or go) there: it's far away, or there's a house in between.
func _hidden(p: Vector3, eyes: PackedVector3Array) -> bool:
	var space: PhysicsDirectSpaceState3D = traffic.get_world_3d().direct_space_state
	for e in eyes:
		var d := e.distance_to(p)
		if d > HIDDEN:
			continue
		if d < 60.0:
			return false
		for up: float in [0.8, 2.8]:
			var q := PhysicsRayQueryParameters3D.create(e + Vector3(0, 0.7, 0), p + Vector3(0, up, 0), 1)
			if space.intersect_ray(q).is_empty():
				return false
	return true


## The ways from one lane to another, and back again.
static func there_and_back(a: int, b: int) -> PackedInt32Array:
	var out := PackedInt32Array([a])
	if a == b:
		# (straight on, and round the block)
		var links := Roads.ways[a].links
		if links.is_empty():
			return PackedInt32Array()
		var next := Roads.ways[links[0]].to
		var home := Roads.route(next, a)
		if home.size() < 2:
			return PackedInt32Array()
		out.append(links[0])
		out.append(next)
		for i in range(1, home.size()):
			out.append(Roads.link(home[i - 1], home[i]))
			if i < home.size() - 1:
				out.append(home[i])
		return out
	for leg: PackedInt32Array in [Roads.route(a, b), Roads.route(b, a)]:
		if leg.size() < 2:
			return PackedInt32Array()
		for i in range(1, leg.size()):
			out.append(Roads.link(leg[i - 1], leg[i]))
			out.append(leg[i])
	out.resize(out.size() - 1)
	return out


## (it's as good as there)
func close_by(car) -> bool:
	return _under.has(car.id) and (_under[car.id]["at"] as Vector3).distance_to(car.body.position) < car.reach + 22.0


## Host: it's there (or as near as it gets).
func arrived(car) -> void:
	car.goal = -1
	var e: Dictionary = _under.get(car.id, {})
	if e.is_empty() or e["there"]:
		return
	e["there"] = true
	car.stands = true
	car.till = world.time + float(STAY[e["what"]])
	if e["what"] == "hose":
		e["wet"] = world.time + 8.5
	world._event_all("scene", [e["what"], car.id, randi(), e["at"], e["key"]])


## Host: that's that, on it goes.
func _leaves(car, e: Dictionary, now: float) -> void:
	if car.way.cross >= 0 or car.way.no >= Roads.lanes:
		return                   # (in a moment)
	var rng := RandomNumberGenerator.new()
	rng.seed = randi()
	var tour := Roads.tour(car.way.no, 12, rng, car.big)
	if tour.is_empty():
		return
	e["done"] = true
	e["since"] = now
	car.called = false
	car.goal = -1
	world._event_all("tour", [car.id, tour, car.u])


# ---------------------------------------------------------------- everybody plays it

func play(args: Array) -> void:
	var car = traffic.car_of(int(args[1]))
	if car == null or world.anchors.get("people") == null:
		return
	match String(args[0]):
		"medic":
			_medic(car, int(args[2]), args[3])
		"hose":
			_hose(car, int(args[2]), args[3], String(args[4]))
		"report":
			_report(car, int(args[2]), args[3])


## Somebody's been sent for.
func told(kind: String, at: Vector3) -> void:
	var ppl = world.anchors.get("people")
	if ppl != null and kind == "ambulance":
		ppl.wait_for_help(at, 60.0)


static func _flat(v: Vector3) -> Vector3:
	v.y = 0.0
	return v.normalized() if v.length() > 0.05 else Vector3.RIGHT


## Two doctors, one patient, one diagnosis.
func _medic(car, seed: int, at: Vector3) -> void:
	var who = world.anchors["people"].patient(at, 10.0)
	var to: Vector3 = who.at if who != null else at
	to.y = at.y if who == null else who.at.y
	var d := _flat(car.body.position - to)
	var on: Node3D = who.node if who != null else null
	var p = scenes._out(car, 0, [
		[to + d * 0.9, 3.4, "kneel", 5.0, "medic", on],
		[Vector3.INF, 0.0, "akimbo", 2.8, "medic_done", on],
		scenes._home(car, 0)])
	scenes._out(car, 1, [
		[to + d.rotated(Vector3.UP, -1.5) * 1.35, 3.1, "cross" if seed % 2 == 0 else "akimbo", 3.4, "", on],
		[Vector3.INF, 0.0, "point", 1.8, "medic" if seed % 3 == 0 else "", on],
		scenes._home(car, 1)])
	if p != null and who != null:
		_cared.append([p, who])


## Out with the hose.
func _hose(car, seed: int, at: Vector3, key: String) -> void:
	var fire: Node3D = world.boom.thing(key) if key != "" else null
	var aim: Vector3 = fire.global_position if fire != null else at
	if fire != null and aim.distance_to(at) > 25.0:
		aim = at                 # (it's rolled off somewhere)
	var ground := Vector3(aim.x, car.body.position.y, aim.z)
	var d := _flat(car.body.position - aim)
	var on: Node3D = fire if fire != null else car.body
	var turn := 0.45 if seed % 2 == 0 else -0.45
	var p = scenes._out(car, 0, [
		[ground + d.rotated(Vector3.UP, turn) * 5.6, 3.3, "drill", 9.5, "fire_come", on],
		[Vector3.INF, 0.0, "akimbo", 2.2, "fire_done", on],
		scenes._home(car, 0)])
	var q = scenes._out(car, 1, [
		[ground + d.rotated(Vector3.UP, -turn * 1.3) * 7.2, 3.1, "point", 2.2, "", on],
		[Vector3.INF, 0.0, "akimbo", 6.0, "", on],
		[Vector3.INF, 0.0, "cheer", 1.7, "", on],
		scenes._home(car, 1)])
	if p == null:
		return
	p.node.hold = "carry"
	_hoses.append({"car": car, "man": p, "aim": aim + Vector3(0, 0.75, 0), "seed": seed, "mesh": null, "wet": [], "t": 0.0, "n": 0})
	if q != null and world.sfx != null:
		world.sfx.play_at("clang", car.body.position + Vector3(0, 1, 0), -10.0, 1.2)


## Somebody has to write it down.
func _report(car, seed: int, at: Vector3) -> void:
	var d := _flat(car.body.position - at)
	var ground := Vector3(at.x, car.body.position.y, at.z)
	var on: Node3D = null
	for w in traffic.wrecks:
		if is_instance_valid(w) and w.global_position.distance_to(at) < 12.0:
			on = w
			ground = Vector3(w.global_position.x, ground.y, w.global_position.z)
			break
	var side := 1.0 if seed % 2 == 0 else -1.0
	var p = scenes._out(car, 0, [
		[ground + d * 3.4, 1.7, "akimbo", 2.6, "report_see", on],
		[ground + d.rotated(Vector3.UP, side * 0.8) * 3.3, 1.5, "point", 1.6, "", on],
		[Vector3.INF, 0.0, "clipboard", 3.6, "report_ask", on],
		[ground + d.rotated(Vector3.UP, side * 0.2) * 3.6, 1.5, "clipboard", 2.2, "", on],
		scenes._home(car, 0)])
	if p != null:
		_pad(p)


## A notebook, in the left hand.
func _pad(p) -> void:
	var hand := BoneAttachment3D.new()
	(p.node.sk as Skeleton3D).add_child(hand)
	hand.bone_idx = Folk.HAND_L
	Art.mesh_box(hand, Vector3(0.02, -0.08, -0.05) * float(p.node.size), Vector3(0.13, 0.012, 0.18), Art.flat(Color("#F2EFE4"), 0.9), Basis(), 0.004)
	Art.mesh_box(hand, Vector3(0.02, -0.074, -0.132) * float(p.node.size), Vector3(0.13, 0.022, 0.02), Art.flat(Color("#23314F"), 0.6), Basis(), 0.004)


# ---------------------------------------------------------------- and it goes on

func tick(delta: float) -> void:
	for i in range(_cared.size() - 1, -1, -1):
		var p = _cared[i][0]
		if p.gone_for_good or p.acts.size() <= 2 and not p.begun or p.mood == "akimbo":
			if not p.gone_for_good:
				world.anchors["people"].treated(_cared[i][1])
			_cared.remove_at(i)
	for i in range(_hoses.size() - 1, -1, -1):
		if not _water(_hoses[i], delta):
			_roll_up(_hoses[i])
			_hoses.remove_at(i)


## One hose: it lies where he's been with it, and does what it's there for while he stands there. False: it's over.
func _water(h: Dictionary, delta: float) -> bool:
	var car = h["car"]
	var p = h["man"]
	if p.gone_for_good or p.state != 0 or p.errand != "acts" or not is_instance_valid(car.body) or traffic.car_of(car.id) == null:
		return false
	h["n"] = int(h["n"]) + 1
	var at_it: bool = p.mood == "drill" and p.mood_t > 0.0
	if at_it:
		h["t"] = float(h["t"]) + delta
		if (h["wet"] as Array).is_empty() and float(h["t"]) > 0.7:
			_on(h)
	elif float(h["t"]) > 0.0 and not (h["wet"] as Array).is_empty():
		_off(h)
	var me = world.local_player()
	if me != null and me.global_position.distance_squared_to(p.at) > 14400.0:
		return true
	if not at_it and int(h["n"]) % 4 == 0 or h["mesh"] == null or at_it and int(h["n"]) % 30 == 0:
		_lay(h)
	return true


## The hose on the ground: from the side of the engine, in lazy bends, to his hands.
func _lay(h: Dictionary) -> void:
	var car = h["car"]
	var p = h["man"]
	var mi: MeshInstance3D = h["mesh"]
	if mi == null:
		mi = MeshInstance3D.new()
		mi.name = "Hose"
		mi.material_override = Art.flat(Color("#C8A24A"), 0.85)
		mi.physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
		world.level_root.add_child(mi)
		h["mesh"] = mi
	var a: Vector3 = car.body.global_transform * Vector3(-car.wide - 0.04, 0.95, 0.9)
	var out: Vector3 = -car.body.global_basis.x
	var who: Transform3D = p.node.global_transform
	var k: float = p.node.size
	var b: Vector3 = who * (Vector3(0.0, 1.15, -0.16) * k)
	var floor_y: float = car.body.position.y + 0.05
	var a1 := Vector3(a.x, floor_y, a.z) + out * 0.6
	var b1: Vector3 = who * (Vector3(0.12, 0.0, 0.75) * k)
	b1.y = floor_y
	var run := b1 - a1
	var side := Vector3(-run.z, 0.0, run.x).normalized()
	var wide := minf(run.length() * 0.09, 0.8)
	var ph := float(int(h["seed"]) % 100) * 0.06
	var pts := PackedVector3Array([a, a + out * 0.35 + Vector3(0, -0.25, 0), a1])
	var n := 26
	for i in range(1, n):
		var t := float(i) / n
		pts.append(a1 + run * t + side * sin(t * TAU * 1.6 + ph) * wide * sin(t * PI))
	pts.append(b1)
	pts.append(who * (Vector3(0.1, 0.55, 0.32) * k))
	pts.append(who * (Vector3(0.08, 1.0, 0.1) * k))
	pts.append(b)
	pts.append(who * (Vector3(0.0, 1.21, -0.52) * k))
	mi.mesh = _tube(pts, 0.036)


static func _tube(pts: PackedVector3Array, r: float) -> ArrayMesh:
	var v := PackedVector3Array()
	var nn := PackedVector3Array()
	var ix := PackedInt32Array()
	var up := Vector3.UP
	for i in pts.size():
		var d := (pts[mini(i + 1, pts.size() - 1)] - pts[maxi(i - 1, 0)]).normalized()
		if absf(d.dot(up)) > 0.94:
			up = Vector3.RIGHT if absf(d.x) < 0.7 else Vector3.BACK
		var x := d.cross(up).normalized()
		up = x.cross(d).normalized()
		for j in 7:
			var a := TAU * j / 6.0
			var o := x * cos(a) + up * sin(a)
			v.append(pts[i] + o * r)
			nn.append(o)
	for i in pts.size() - 1:
		for j in 6:
			var q := i * 7 + j
			ix.append_array([q, q + 7, q + 1, q + 1, q + 7, q + 8])
	var arr := []
	arr.resize(Mesh.ARRAY_MAX)
	arr[Mesh.ARRAY_VERTEX] = v
	arr[Mesh.ARRAY_NORMAL] = nn
	arr[Mesh.ARRAY_INDEX] = ix
	var m := ArrayMesh.new()
	m.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arr)
	return m


## Water!
func _on(h: Dictionary) -> void:
	var p = h["man"]
	var k: float = p.node.size
	var from: Vector3 = p.node.global_transform * (Vector3(0.0, 1.23, -0.72) * k)
	var to: Vector3 = h["aim"]
	var v := 15.0
	var flat := Vector2(to.x - from.x, to.z - from.z).length()
	var t := flat / v
	var dir := Vector3(to.x - from.x, 0.0, to.z - from.z).normalized() * v
	dir.y = (to.y - from.y) / maxf(t, 0.05) + 4.9 * t
	var jet := Fx.jet(world.level_root, from, dir, dir.length(), 120)
	jet.lifetime = maxf(0.15, t * 1.03)
	jet.spread = 1.6
	jet.scale_amount_min = 0.8
	jet.scale_amount_max = 1.6
	jet.visibility_range_end = 140.0
	var splash := Fx.jet(world.level_root, to, Vector3.UP, 3.4, 70)
	splash.spread = 62.0
	splash.lifetime = 0.65
	splash.initial_velocity_min = 1.2
	splash.visibility_range_end = 100.0
	h["wet"] = [jet, splash]
	# the nozzle
	var nz := MeshInstance3D.new()
	var c := CylinderMesh.new()
	c.top_radius = 0.022
	c.bottom_radius = 0.045
	c.height = 0.3
	c.radial_segments = 10
	c.rings = 1
	nz.mesh = c
	nz.material_override = Art.flat(Color("#B9BEC4"), 0.3, 0.8)
	p.node.add_child(nz)
	nz.transform = Transform3D(Basis(Vector3.RIGHT, -PI * 0.5 + 0.1), Vector3(0.0, 1.22, -0.6) * k)
	h["wet"].append(nz)
	if world.sfx != null:
		var s := AudioStreamPlayer3D.new()
		s.stream = world.sfx.stream("spray")
		s.volume_db = -6.0
		s.unit_size = 5.0
		s.max_distance = 90.0
		world.level_root.add_child(s)
		s.global_position = from.lerp(to, 0.5)
		s.play()
		h["wet"].append(s)
	if world.boom != null:
		var st: GPUParticles3D = world.boom.plume("steam", world.level_root, to, 26, 2.6, 1.5)
		st.emitting = true
		h["wet"].append(st)


func _off(h: Dictionary) -> void:
	for n in h["wet"]:
		if not is_instance_valid(n):
			continue
		if n is CPUParticles3D or n is GPUParticles3D:
			n.emitting = false
			get_tree().create_timer(4.0).timeout.connect(n.queue_free)
		else:
			n.queue_free()
	h["wet"] = []
	h["t"] = -99.0               # (once is enough)


func _roll_up(h: Dictionary) -> void:
	_off(h)
	if is_instance_valid(h["mesh"]):
		h["mesh"].queue_free()
	if not h["man"].gone_for_good and is_instance_valid(h["man"].node):
		h["man"].node.hold = ""
