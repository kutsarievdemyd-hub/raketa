## The police. Whoever does something they'd rather nobody had seen gets stars, and company: patrol cars that come by road
## (chase.gd), and people in uniform who get out and run after them. The host does the thinking. Everybody else is told
## who's wanted, who has got out where, and which way they're running; the cars they see like any other vehicle.
extends Node

const Achievements = preload("res://scripts/achievements.gd")
const Art = preload("res://scripts/art.gd")
const Career = preload("res://scripts/career.gd")
const Cars = preload("res://scripts/cars.gd")
const Chase = preload("res://scripts/chase.gd")
const Folk = preload("res://scripts/folk.gd")
const Fx = preload("res://scripts/fx.gd")
const Roads = preload("res://scripts/roads.gd")
const Traffic = preload("res://scripts/traffic.gd")

const COPS := 5000000        # the officers' numbers among the people (people.gd) begin here
const ABOARD := -1           # in a vehicle's seat: an officer
const MOST := [0, 1, 1, 2, 3, 4]
const ODD := ["ice_cream", "bus_school"]      # what else they come in when it's really serious
const CARS := 5              # so many at once, whoever they're after
const RUN := 5.2             # m/s (a mover walks at 4.3 and sprints at 6.6)
const DAZED := ["dazed", "cower", "hurt", "kneel", "scared", "flail"]
const FUEL := 50.0           # seconds the helicopter can stay with somebody...
const TANK := 80.0           # ...and how long it's away after that
## What there is to be had up for: [stars on a day off, stars at work, how it's put on the charge sheet, what it costs]
const CRIMES := {
	"punch": [0.5, 0.15, "Aggressive high-fiving", 40],
	"gun": [0.5, 0.0, "Discharging furniture in a built-up area", 120],
	"glass": [0.15, 0.0, "Opening a window that was closed", 60],
	"cop_punch": [1.3, 1.0, "High-fiving an officer. In the face.", 150],
	"jack": [1.0, 1.0, "Borrowing a car with somebody still in it", 180],
	"cop_car": [2.0, 2.0, "Borrowing a police car", 320],
	"lift": [0.12, 0.0, "Removals without a customer", 35],
	"steal": [0.34, 0.34, "Borrowing a parked car, forever", 90],
	"bike": [0.15, 0.15, "Grand theft bicycle", 20],
	"air": [1.6, 1.6, "Borrowing an aircraft. A whole aircraft.", 900],
	"run_over": [0.8, 0.5, "Pedestrian used as a speed bump", 140],
	"cop_over": [1.5, 1.1, "Officer used as a speed bump", 260],
	"ram": [0.35, 0.0, "Bumper cars, outside the fair", 70],
	"cop_ram": [0.7, 0.6, "Putting a dent in the law", 210],
	"boom": [1.2, 0.5, "Unlicensed fireworks (it was a car)", 500],
	"house": [0.55, 0.0, "Taking a short cut through a living room", 350],
	"stolen": [1.4, 2.0, "Moving stolen goods, with a smile", 200],
	"doughnut": [0.0, 0.0, "Dodging a doughnut", 5],
	"run": [0.0, 0.0, "Making officers run before lunch", 15],
}

class Suspect extends RefCounted:
	var id := 0
	var heat := 0.0
	var stars := 0
	var most := 0                 # the most stars they've had this time
	var blink := false
	var here := Vector3.INF       # where they are...
	var going := Vector3.ZERO     # ...and how fast they're going
	var clear := false            # somebody's looking at them
	var at := Vector3.ZERO        # where they were last seen
	var vel := Vector3.ZERO
	var met := false              # one of them has had a look at them since it began
	var unseen := 0.0             # how long nobody's seen them...
	var hid := 0.0                # ...and how much of that somebody's been looking for them where they last were
	var since := 0.0              # when it began
	var next := 0.0               # when another car may come
	var tip := 0.0                # when somebody rings up next
	var hold := 0.0               # somebody's had them by the collar for so long
	var held := false
	var sheet := {}               # what they've done: crime -> how often
	var lately := {}              # crime -> when last
	var trail: Array[Vector3] = []
	var first := 0                # (the number of the oldest of those)

class Unit extends RefCounted:
	var no := 0                   # which vehicle
	var v = null
	var drv: Chase
	var who: Suspect = null
	var state := "go"             # go, out, leave; for a road block: block (on its way there), wall
	var cops: Array[Cop] = []     # those who've got out of it
	var t := 0.0
	var plan_t := 0.0
	var planned := Vector3.INF
	var line := false             # nothing between it and whoever it's after
	var over := 0.0
	var knocks := 0
	var car: Traffic.Car = null   # what the traffic sees of it
	var n := 0
	var post := Vector3.INF       # a road block: where it has to stand...
	var heading := Vector3.ZERO   # ...facing which way...
	var from := Vector3.ZERO      # ...and which way whoever they're waiting for is going
	var near := INF
	var shift := 0.0              # how much longer they feel like it
	var icing := Vector3.INF      # where the icing goes, if it's this one's job

class Cop extends RefCounted:
	var n := 0
	var p = null                  # people.gd's Person
	var body: CharacterBody3D
	var unit: Unit = null
	var seat := 0
	var who: Suspect = null
	var state := "run"            # run, look, back
	var t := 0.0
	var k := -1                   # which of the suspect's footprints they're making for
	var sees := false
	var turn := 0.0               # round something in the way
	var stuck := 0.0
	var was := Vector3.ZERO
	var throw_t := 3.0
	var say_t := 0.0
	var lunge := 0.0
	var tired := 0.0
	var breath := 14.0            # seconds of running left in them
	var puff := 0.0               # getting it back: hands on their knees for so long
	var floored := false
	var pace := RUN
	var tick := 0
	var wait := 0.0               # (they've only just noticed)
	var post := -1                # which walker that is, if they were on foot anyway
	var stand := Vector3.INF      # at a road block: their place
	var mark := Vector3.INF       # where they were a second ago...
	var idle := 0                 # ...and for how many seconds they've been getting nowhere

var world
var on := true
var suspects := {}                # host: mover -> Suspect
var units: Array[Unit] = []       # host
var cops: Array[Cop] = []         # host
var wanted := {}                  # everybody: mover -> [stars, are they out of sight]
var cell: Array = []              # where whoever's been caught wakes up: [where, which way they look]
var _crowd = null                 # everybody: the officers on foot
var _n := 0
var _next := 0
var _crews := {}                  # everybody: vehicle -> who's drawn in it, seat -> Folk
var _floored: Array = []          # host: officers thrown out of a car: [their number among the people, whose doing that is, since when]
var _posted := {}                 # everybody: officer's number -> which walker that is, off their beat
var _beat := PackedInt32Array()   # host: the walkers in uniform...
var _beat_of = null               # ...among these people
var _sweets: Array = []           # everybody: doughnuts in the air: [node, where, how fast, s, whom it's for, turn, how long, down, how big]
var _heli := 0                    # host: whom the helicopter's after...
var _heli_till := 0.0             # ...as long as there's fuel
var _heli_next := 0.0             # host: when it can come again
var _heli_say := 0.0
var _heli_drop := 0.0
var _block_next := 0.0            # host: when there can be a road block again
var _slicks: Array = []           # everybody: icing on the road: [node, since]


func _ready() -> void:
	name = "Police"
	on = not Net.automated() or OS.get_environment("PIVOT_POLICE") != ""


## A new town (or the old one, new): nobody's done anything yet.
func forget() -> void:
	for u in units:
		if u.car != null and is_instance_valid(u.car.body):
			u.car.body.queue_free()
	for c in cops:
		if is_instance_valid(c.body):
			c.body.queue_free()
	for e in _sweets:
		if is_instance_valid(e[0]):
			e[0].queue_free()
	units.clear()
	cops.clear()
	_floored.clear()
	suspects.clear()
	wanted.clear()
	_sweets.clear()
	_crews.clear()
	_posted.clear()
	_beat_of = null
	_crowd = null
	for e in _slicks:
		if is_instance_valid(e[0]):
			e[0].queue_free()
	_slicks.clear()
	_heli = 0
	_heli_next = 0.0
	_block_next = 0.0


func _people():
	return world.anchors.get("people") if world != null else null


func _traffic():
	return world.anchors.get("traffic") if world != null else null


static func looks_of(no: int, seat: int) -> int:
	return (no * 7919 + seat * 104729 + 17) & 0xFFFFF | 1


static func _flat(v: Vector3) -> Vector3:
	return Vector3(v.x, 0.0, v.z)


# ---------------------------------------------------------------- what's been done

## Host: mover `id` has done `what` at `at`.
func crime(id: int, what: String, at: Vector3) -> void:
	if not on or id <= 0 or world == null or not world.players.has(id) or not world.is_playing() or not CRIMES.has(what):
		return
	var s: Suspect = suspects.get(id)
	var now: float = world.time
	var c: Array = CRIMES[what]
	var much: float = c[0] if world.free_roam else c[1]
	if s != null and now - float(s.lately.get(what, -99.0)) < (1.5 if much > 0.2 else 0.5):
		return
	if s == null and much <= 0.0:
		return
	if (s == null or s.stars == 0) and what != "stolen" and not _noticed(at):
		return                    # (nobody saw it: it never happened)
	if s == null:
		s = Suspect.new()
		s.id = id
		s.here = world.players[id].global_position
		suspects[id] = s
	s.lately[what] = now
	var times := int(s.sheet.get(what, 0)) + 1
	s.sheet[what] = times
	s.heat = minf(s.heat + much / (1.0 + 0.2 * (times - 1)), 5.9 if world.free_roam else 2.4)
	s.at = at
	s.vel = s.going
	s.hid = 0.0
	_count(s)


## Host: mover `id` has hit person number `key`.
func punched(id: int, key: int, at: Vector3) -> void:
	var ppl = _people()
	var p = null if ppl == null else ppl.walkers[key] if key >= 0 and key < ppl.walkers.size() else ppl.others.get(key)
	if p != null:
		crime(id, "cop_punch" if p.kind == "ped_police" else "punch", at)


## Host: something's blown up: whoever's nearest looks guilty.
func on_boom(_key: String, at: Vector3) -> void:
	var by := 0
	var least := 34.0
	for id in world.players:
		var d: float = world.players[id].global_position.distance_to(at)
		if d < least:
			least = d
			by = id
	crime(by, "boom", at)


## Is there anybody about who'd ring up the police?
func _noticed(at: Vector3) -> bool:
	for c in cops:
		if c.p.at.distance_to(at) < 60.0:
			return true
	for u in units:
		if is_instance_valid(u.v) and u.v.global_position.distance_to(at) < 90.0:
			return true
	var tr = _traffic()
	if tr != null:
		for car in tr.cars:
			if car.body.position.distance_squared_to(at) < 2500.0:
				return true
	var ppl = _people()
	if ppl != null:
		for c in ppl.crowds:
			if not c.people.is_empty() and c != _crowd and Vector2(c.center.x - at.x, c.center.z - at.z).length() < c.reach + 28.0 and absf(c.center.y - at.y) < 30.0:
				return true
	return false


## Host: so many stars it is, then.
func _count(s: Suspect) -> void:
	var n := int(s.heat)
	if n == s.stars:
		return
	var now: float = world.time
	if s.stars == 0:
		s.since = now
		s.met = false
		s.unseen = 0.0
		s.most = 0
		s.next = now + randf_range(2.0, 4.0)
		s.tip = now + 12.0
	elif n > s.stars:
		s.next = minf(s.next, now + 2.0)
	s.stars = n
	s.most = maxi(s.most, n)
	_tell_stars(s)
	if n > 0:
		world.dispatch("wanted", 1.0, false, clampi((n - 1) * 3 + randi() % 3, 0, 14))


func _tell_stars(s: Suspect) -> void:
	world._event_all("wanted", [s.id, s.stars, s.blink, s.at])


## Everybody: that's how things stand with mover `id` (last seen at `at`).
func told(id: int, stars: int, blink: bool, at: Vector3) -> void:
	if stars > 0:
		wanted[id] = [stars, blink, at]
	else:
		wanted.erase(id)


## Host: a line for the charge sheet, the worst first: [[what, how often], ...], and what it all costs.
func _bill(s: Suspect) -> Array:
	var list: Array = []
	var fine := 0
	for k: String in s.sheet:
		var n := int(s.sheet[k])
		list.append([int(CRIMES[k][3]) * n, String(CRIMES[k][2]), n])
		fine += int(CRIMES[k][3]) * n
	list.sort_custom(func(a: Array, b: Array) -> bool: return a[0] > b[0])
	return [list.map(func(e: Array) -> Array: return [e[1], e[2]]), fine]


## Host: they can go home.
func _give_up(s: Suspect) -> void:
	for c in cops:
		if c.who == s and c.state == "run":
			c.state = "look"
			c.t = 0.0
	_clean(s)


## Host: a new coat of paint, and nobody was looking: that isn't the car they're after.
func lose(id: int) -> void:
	if not suspects.has(id) or (suspects[id] as Suspect).stars < 1:
		return
	world.dispatch("gar_lost", 5.0)
	_give_up(suspects[id])


## Host: they've given up on them (or they've got them): the slate's clean.
func _clean(s: Suspect) -> void:
	s.heat = 0.0
	s.stars = 0
	s.blink = false
	s.hid = 0.0
	s.hold = 0.0
	s.sheet.clear()
	s.lately.clear()
	_tell_stars(s)
	suspects.erase(s.id)


# ---------------------------------------------------------------- the host thinks

func _physics_process(delta: float) -> void:
	var t0 := Time.get_ticks_usec()
	_do_physics_process(delta)
	Net.slow(t0, "police tick", 6.0)


func _do_physics_process(delta: float) -> void:
	if world == null or not multiplayer.is_server() or not on:
		return
	_n += 1
	if suspects.is_empty() and units.is_empty() and cops.is_empty() and _heli == 0:
		return
	for i in range(_floored.size() - 1, -1, -1):
		_getting_up(i)
	for s: Suspect in suspects.values():
		_watch(s, delta)
	for u: Unit in units.duplicate():
		_unit(u, delta)
	for c: Cop in cops.duplicate():
		_cop(c, delta)
	if _n % 12 == 0:
		_fly()
	if _n % 6 == 0 and not cops.is_empty() and not world._ready_peers.is_empty():
		_send_news()


## Where they are, who can see them, and what comes of it.
func _watch(s: Suspect, dt: float) -> void:
	var p = world.players.get(s.id)
	if p == null:
		_clean(s)
		return
	var now: float = world.time
	var tv = world.vehicle_of(s.id)
	var at: Vector3 = tv.global_position if tv != null else p.global_position
	if s.here.is_finite():
		var v := (at - s.here) / dt
		s.going = s.going.lerp(v if v.length() < 90.0 else Vector3.ZERO, 0.2)
	s.here = at
	if s.trail.is_empty() or s.trail[-1].distance_to(at) > 1.1:
		s.trail.append(at)
		if s.trail.size() > 160:
			s.trail.pop_front()
			s.first += 1
	if s.stars == 0:
		s.heat -= dt * 0.02
		if s.heat <= 0.0:
			suspects.erase(s.id)
		return
	if (_n + s.id) % 9 == 0:
		s.clear = _seen(s, p, tv)
		if s.clear:
			s.at = at
			s.vel = s.going
	if s.clear:
		s.hid = 0.0
		s.unseen = 0.0
		s.met = true
	else:
		s.vel = s.vel.move_toward(Vector3.ZERO, dt * 4.0)
		s.unseen += dt
		# (nobody gives up before they've had a look round)
		var close := now - s.since > 75.0
		for u in units:
			close = close or u.who == s and is_instance_valid(u.v) and u.v.global_position.distance_to(s.at) < 45.0
		for c in cops:
			close = close or c.who == s and c.p.at.distance_to(s.at) < 60.0
		if _heli == s.id:
			var f = _copter()
			close = close or f != null and _flat(f.body.global_position - s.at).length() < 60.0
		if close:
			s.hid += dt
		if now > s.tip:
			# somebody's seen them go by, and rings up
			s.tip = now + (34.0 - 3.0 * s.stars) * randf_range(0.8, 1.3)
			if s.stars > 2 and at.distance_to(s.at) > 25.0 and at.y < 40.0 and _outdoors(at) and _noticed(at):
				s.at = at
				s.vel = s.going
				s.hid = maxf(0.0, s.hid - 3.0)
				if s.blink:
					_tell_stars(s)
	if s.blink != (s.met and s.unseen > 1.2):
		s.blink = not s.blink
		_tell_stars(s)
	if s.hid > 6.0 + 2.0 * s.stars:
		world.dispatch("lost_cops", 5.0)
		if now - s.since > 45.0:
			world._event_to(s.id, "got_away", [s.most])
		_give_up(s)
		return
	if (_n + s.id * 5) % 24 == 0:
		_on_the_beat(s)
	if now > s.next and units.size() < CARS:
		var mine := 0
		for u in units:
			mine += 1 if u.who == s and u.state != "leave" else 0
		s.next = now + (randf_range(9.0, 14.0) if _call(s, mine) else 4.0)
	if s.stars >= 5 and now > _block_next and (_n + s.id) % 30 == 0 and now - s.since > 10.0:
		if _block(s):
			_block_next = now + randf_range(38.0, 60.0)
			world.dispatch("block", 20.0)
	_collar(s, p, tv, dt)


func _outdoors(at: Vector3) -> bool:
	var q := PhysicsRayQueryParameters3D.create(at + Vector3(0, 1.6, 0), at + Vector3(0, 14.0, 0), 1)
	return world.get_world_3d().direct_space_state.intersect_ray(q).is_empty()


## Those in uniform who are about anyway (on their beat, at their desks, having a coffee): whoever sees them joins in.
func _on_the_beat(s: Suspect) -> void:
	var ppl = _people()
	if ppl == null:
		return
	if _beat_of != ppl:
		_beat_of = ppl
		_beat.clear()
		for i in ppl.walkers.size():
			if ppl.walkers[i].kind == "ped_police":
				_beat.append(i)
	var mine := 0
	for c in cops:
		mine += 1 if c.who == s and c.unit == null else 0
	var space: PhysicsDirectSpaceState3D = world.get_world_3d().direct_space_state
	for i in _beat:
		if mine >= [0, 1, 2, 3, 4, 5][s.stars]:
			return
		var p = ppl.walkers[i]
		if p.duty != 0 or p.state != 0 or p.leap_t > 0.0:
			continue
		var at: Vector3 = ppl.place_of(p)
		var d := at.distance_to(s.here)
		if d > 32.0 or absf(at.y - s.here.y) > 12.0:
			continue
		if d > 8.0 and not _in_sight(space, at + Vector3(0, 1.55, 0), s.here + Vector3(0, 1.1, 0), 32.0):
			continue
		var n := _next
		_next += 1
		world._event_all("beat", [n, i, at])
		var c := _officer(n, s)
		if c != null:
			c.post = i
			c.wait = randf_range(0.9, 1.6)
			mine += 1
			say(c, "cop_stop", true)


## Does any of them see that mover?
func _seen(s: Suspect, p, tv) -> bool:
	var space: PhysicsDirectSpaceState3D = world.get_world_3d().direct_space_state
	var at: Vector3 = p.global_position + Vector3(0, 1.1, 0) if tv == null else tv.global_position + Vector3(0, minf(tv.hull_c.y + 0.3, 2.0), 0)
	# (keep still in a bush, and you're a bush)
	var bush := 0.0
	if tv == null and s.going.length() < 0.8 and world.anchors.has("woods"):
		bush = world.anchors["woods"].thick(p.global_position)
	for c in cops:
		c.sees = c.who == s and c.p.state == 0 and _in_sight(space, c.p.at + Vector3(0, 1.55, 0), at, 44.0 if bush < 0.3 else 4.0)
	var got := false
	for c in cops:
		got = got or c.sees
	if got:
		return true
	for u in units:
		if u.who == s and is_instance_valid(u.v) and (u.v.seats[0] < 0 or u.v.seats.has(ABOARD)):
			if _in_sight(space, u.v.global_position + Vector3(0, 1.35, 0), at, 62.0 if bush < 0.3 else 4.0):
				return true
	if _heli == s.id and bush < 0.3:
		var f = _copter()
		if f != null and f.body.global_position.distance_to(at) < 90.0:
			var q := PhysicsRayQueryParameters3D.create(f.body.global_position, at, 1, [f.body.get_rid()])
			return space.intersect_ray(q).is_empty()
	return false


static func _in_sight(space: PhysicsDirectSpaceState3D, a: Vector3, b: Vector3, reach: float) -> bool:
	if a.distance_squared_to(b) > reach * reach:
		return false
	return space.intersect_ray(PhysicsRayQueryParameters3D.create(a, b, 1)).is_empty()


## An officer who's close enough takes them by the collar; a second later that's that.
func _collar(s: Suspect, p, tv, dt: float) -> void:
	var by: Cop = null
	for c in cops:
		if c.who != s or c.wait > 0.0 or c.puff > 0.0 or c.p.state != 0 or c.p.mood_t > 0.0 and c.p.mood in DAZED:
			continue
		if tv == null:
			var d: Vector3 = p.global_position - c.p.at
			if Vector2(d.x, d.z).length() < 1.3 and absf(d.y) < 1.4:
				by = c
		elif s.going.length() < 1.7:
			var q: Vector3 = tv.global_transform.affine_inverse() * c.p.at
			var a := maxf(0.0, absf(q.x - tv.hull_c.x) - tv.hull_e.x)
			var b := maxf(0.0, absf(q.z - tv.hull_c.z) - tv.hull_e.z)
			if Vector2(a, b).length() < 1.15 and absf(q.y) < 2.6:
				by = c
	if by == null:
		s.hold = maxf(0.0, s.hold - dt * 2.5)
		return
	if s.hold == 0.0:
		say(by, "cop_out" if tv != null else "cop_grab", true)
	s.hold += dt
	if s.hold > (1.1 if tv == null else 2.2):
		_caught(s, tv, by)


## Got them.
func _caught(s: Suspect, tv, by: Cop) -> void:
	if world.time - s.since > 50.0:
		s.sheet["run"] = 1
	var bill := _bill(s)
	var id := s.id
	if world.free_roam:
		if tv != null and tv.kind != "ride":
			var seat: int = tv.seats.find(id)
			if seat >= 0:
				tv.seats[seat] = 0
				tv.throttle = 0.0
				tv.steer_input = 0.0
				tv.handbrake = true
			world._event_all("seat", [id, -1, world._index_of(tv)])
			world._event_to(id, "teleport", [world.exit_spot(maxi(seat, 0), tv), world.players[id].yaw])
		world._event_all("busted", [id, bill[0], bill[1], randi(), by.p.node.looks if by.p.node.get("looks") != null else 1])
		if not cell.is_empty():
			var where: Array = cell
			get_tree().create_timer(2.4).timeout.connect(func() -> void:
				if world != null and world.players.has(id):
					world._event_to(id, "teleport", [where[0], where[1]]))
	else:
		# (at work it's a ticket, and on you go)
		world.stats["tickets"] = int(world.stats.get("tickets", 0)) + 1
		world.stats["fines"] = int(world.stats.get("fines", 0)) + mini(int(bill[1]), 400)
		world._event_all("ticket", [id, bill[0], mini(int(bill[1]), 400), randi()])
		say(by, "cop_ticket", true)
	for c in cops:
		if c.who == s:
			c.state = "back"
			c.t = 0.0
	_clean(s)


# ---------------------------------------------------------------- the helicopter (air_traffic.gd flies it)

## It, if it's in one piece and in the air.
func _copter():
	var air = world.anchors.get("air")
	return air.copter if air != null and air.copter != null and air.copter.body != null else null


## Host: from three stars on it comes along, as long as the fuel lasts. It sees a lot from up there; under a roof it doesn't.
func _fly() -> void:
	var f = _copter()
	var now: float = world.time
	if _heli == 0:
		if f == null or now < _heli_next or not world.free_roam:
			return
		for s: Suspect in suspects.values():
			if s.stars >= 4 and now - s.since > 14.0:
				_heli = s.id
				_heli_till = now + FUEL + f.body.global_position.distance_to(s.here) / 36.0
				_heli_say = now + 14.0
				_heli_drop = now + 16.0
				world._event_all("heli", [s.id])
				world.dispatch("heli_up", 5.0)
				return
		return
	var s: Suspect = suspects.get(_heli)
	if f == null:
		_heli = 0                 # (somebody's had it out of the sky)
		_heli_next = now + 120.0
		return
	if s == null or s.stars < 4 or now > _heli_till:
		if now > _heli_till:
			world.dispatch("heli_home", 5.0)
		_heli = 0
		_heli_next = now + TANK
		world._event_all("heli", [0])
		return
	var at: Vector3 = f.body.global_position
	var d := _flat(at - s.here).length()
	if now > _heli_say and d < 80.0:
		_heli_say = now + randf_range(13.0, 21.0)
		var group := "heli_loud" if s.clear else "heli_lost"
		world._event_all("loud", [group, world.voice.pick(group)])
	elif s.stars >= 4 and s.clear and now > _heli_drop and d < 45.0:
		_heli_drop = now + randf_range(3.5, 7.0)
		_drop_one(s, at + Vector3(0, -1.0, 0))


## Down goes a doughnut: a big one, from up there.
func _drop_one(s: Suspect, from: Vector3) -> void:
	var t := clampf(sqrt(maxf(from.y - s.here.y, 4.0) / 7.0), 0.8, 2.8)
	var to: Vector3 = s.here + Vector3(0, 1.0, 0) + _flat(s.going) * t * randf_range(0.85, 1.1) + Vector3(randf_range(-1.4, 1.4), 0.0, randf_range(-1.4, 1.4))
	world._event_all("doughnut", [-1, from, (to - from) / t + Vector3(0, 7.0 * t, 0), s.id, t])
	if randf() < 0.35:
		world._event_all("loud", ["heli_drop", world.voice.pick("heli_drop")])


## Everybody: what the helicopter has to say, for the whole street to hear.
func loud(group: String, idx: int) -> void:
	var f = _copter()
	var cam := get_viewport().get_camera_3d()
	if f != null and cam != null and f.body.global_position.distance_to(cam.global_position) < 170.0:
		world.voice.loud(group, idx)


# ---------------------------------------------------------------- the cars

## Host: another one after them. `have`: how many there are already.
func _call(s: Suspect, have: int) -> bool:
	var tr = _traffic()
	if have >= MOST[s.stars] or tr == null or s.here.y > 60.0:
		return false
	# one that's on its rounds near there?
	var best = null
	var least := 190.0
	for car in tr.cars:
		if car.kind != "car_police" or car.stands or not car.out.is_empty() or tr.rescue._under.has(car.id):
			continue
		var d: float = car.body.position.distance_to(s.at)
		if d < least:
			least = d
			best = car
	if best != null:
		return _enlist(best.body.global_transform, best.id, best.v, s) != null
	var from := _round_the_corner(s.at, 80.0, 330.0)
	if from.is_empty():
		return false
	# (when it's really serious they come in whatever there is)
	var kind := "car_police"
	if s.stars >= 5 and have > 0:
		for k: String in ODD:
			if not units.any(func(o: Unit) -> bool: return is_instance_valid(o.v) and o.v.car_kind == k):
				kind = k
				break
	var u := _enlist(from[0], -1, 9.0, s, kind)
	if u != null and kind in ODD:
		world.dispatch("odd_" + kind, 60.0)
	return u != null


## A lane somewhere near `at` where nobody sees one turn up: [where, how far that is by road], or nothing.
func _round_the_corner(at: Vector3, near: float, far: float) -> Array:
	var tr = _traffic()
	var eyes := PackedVector3Array()
	for id in world.players:
		eyes.append(world.players[id].global_position)
	var to := Roads.nearest(at, 130.0)
	if to.is_empty():
		return []
	var goal: Roads.Way = to[0]
	var ends: Array = []
	if goal.cross >= 0:
		for i in Roads.crosses[goal.cross].into:
			ends.append(i)
	else:
		ends = [goal.no, goal.twin] if goal.twin >= 0 else [goal.no]
	var list: Array = []
	for i in Roads.lanes:
		var w := Roads.ways[i]
		if w.closed or w.links.is_empty() or w.long < 22.0:
			continue
		var u := w.long * randf_range(0.2, 0.7)
		var d := w.at(u).distance_to(at)
		if d > near and d < far:
			list.append([absf(d - near - 25.0), w, u])
	list.sort_custom(func(a: Array, b: Array) -> bool: return a[0] < b[0])
	var best: Array = []
	var least := INF
	var found := 0
	for e: Array in list.slice(0, 40):
		var w: Roads.Way = e[1]
		var u: float = e[2]
		var free := true
		for o in tr._on[w.no]:
			free = free and absf(o.u - u) > 9.0
		for v in world.vehicles:
			free = free and (v == null or v.global_position.distance_squared_to(w.at(u)) > 80.0)
		if not free or not tr.rescue._hidden(w.at(u), eyes):
			continue
		for g: int in ends:
			var way := Roads.route(w.no, g)
			if way.is_empty():
				continue
			var l := -u
			for k in way:
				l += Roads.ways[k].long + 14.0
			if l < least:
				least = l
				var d := w.dir(u)
				best = [Transform3D(Basis(Vector3.UP, atan2(-d.x, -d.z)), w.at(u)), l]
		if not best.is_empty():
			found += 1
			if found > 4:
				break
	return best


## Host: a real car with two of them in it, at `xf` (`id`: it was number so-and-so in the traffic till now), going `v` m/s.
func _enlist(xf: Transform3D, id: int, v: float, s: Suspect, kind := "car_police") -> Unit:
	var no: int = world.vehicles.size()
	var args := [no, kind, Color.WHITE.to_html(), xf, "police", id, -1]
	world._hijack_log.append(args)
	world._event_all("hijack", args)
	var car = world._vehicle_at(no)
	if car == null:
		return null
	var u := Unit.new()
	u.no = no
	u.v = car
	u.who = s
	u.drv = Chase.new(car, world)
	_man(u, 2 if kind != "bus_school" else 7)
	car.linear_velocity = -car.global_basis.z * v
	car.last_active = Time.get_ticks_msec() * 0.001
	u.car = Traffic.Car.new()
	u.car.body = AnimatableBody3D.new()
	u.car.body.name = "Seen%d" % no
	add_child(u.car.body)
	u.car.urgent = true
	u.shift = randf_range(38.0, 70.0) + 6.0 * s.stars
	units.append(u)
	world._event_all("siren", [no, true])
	return u


## So many of them in it.
func _man(u: Unit, n: int) -> void:
	for i in mini(n, u.v.seats.size()):
		u.v.seats[i] = ABOARD


## Is that vehicle one of theirs (and still in their hands)?
func has(no: int) -> bool:
	for u in units:
		if u.no == no:
			return true
	return false


func _drop(u: Unit) -> void:
	units.erase(u)
	for c in u.cops:
		c.unit = null
	if u.car != null:
		var tr = _traffic()
		if tr != null:
			tr.blue.erase(u.car)
		u.car.body.queue_free()
		u.car = null
	if is_instance_valid(u.v):
		u.v.throttle = 0.0
		u.v.steer_input = 0.0


func _unit(u: Unit, dt: float) -> void:
	var v = u.v
	if not is_instance_valid(v) or world._vehicle_at(u.no) != v or v.burnt or v.seats[0] > 0:
		_drop(u)                  # (it's burnt, it's gone, or it's ours now)
		return
	u.t += dt
	u.n += 1
	u.over = u.over + dt if not v.is_upright() or v.wheel_off.count(true) > 1 else 0.0
	if u.over > 2.5 and v.seats.has(ABOARD):
		_all_out(u)               # (on its roof: on foot, then)
		_drop(u)
		return
	_shown(u)
	if v.crashes != u.knocks:
		u.knocks = v.crashes
		_who_was_that(u)
	match u.state:
		"go":
			_go(u, dt)
		"out":
			_stand(u, dt)
		"leave":
			_leave(u, dt)
		"block":
			_to_post(u, dt)
		"wall":
			_wall(u, dt)


## What the traffic makes of it: something with a blue light, on that lane, so far along.
func _shown(u: Unit) -> void:
	var tr = _traffic()
	if tr == null or u.car == null:
		return
	u.car.body.transform = u.v.global_transform
	u.car.v = maxf(u.v.speed, 0.0)
	u.car.off_to = -2.6
	if u.n % 10 != 1:
		return
	var at := Roads.nearest(u.v.global_position, 9.0, -u.v.global_basis.z) if u.state in ["go", "block"] and u.v.siren != null else []
	if at.is_empty():
		tr.blue.erase(u.car)
		return
	u.car.way = at[0]
	u.car.u = at[1]
	if not tr.blue.has(u.car):
		tr.blue.append(u.car)


## It's had a knock: from whom?
func _who_was_that(u: Unit) -> void:
	for id in world.players:
		var o = world.vehicle_of(id)
		if o == null or o.driver() != id or o.kind == "ride":
			continue
		var d: Vector3 = u.v.global_position - o.global_position
		if d.length() < o.hull_e.z + 4.5 and o._prev_vel.dot(d.normalized()) > maxf(4.0, u.v._prev_vel.dot(-d.normalized()) + 1.0):
			crime(id, "cop_ram", u.v.global_position)


## After them.
func _go(u: Unit, dt: float) -> void:
	var s := u.who
	if s == null or s.stars == 0:
		_send_off(u)
		return
	var v = u.v
	u.shift -= dt
	if u.shift <= 0.0 and v.seats[0] == ABOARD:
		# (that's enough for today: there are doughnuts going cold somewhere)
		s.next = maxf(s.next, world.time + randf_range(16.0, 26.0))
		u.who = null
		u.state = "leave"
		u.t = 0.0
		u.plan_t = 0.0
		world._event_all("siren", [u.no, false])
		world.dispatch("cop_break", 12.0)
		return
	var tv = world.vehicle_of(s.id)
	var to := s.here if s.clear else s.at
	var vel := _flat(s.vel)
	var me: Vector3 = v.global_position
	var d := _flat(to - me).length()
	var slow := vel.length() < 2.6
	var half: float = tv.hull_e.z if tv != null else 0.4
	var drv := u.drv
	drv.most = minf(14.0 + 1.9 * s.stars, v.top_speed)       # (the movers' own truck does 19)
	if u.n % 8 == 0:
		u.line = d < 48.0 and absf(to.y - me.y) < 5.0 and _in_sight(world.get_world_3d().direct_space_state, me + Vector3(0, 0.9, 0), to + Vector3(0, 0.9, 0), 60.0)
	if u.line and (d < 26.0 or not slow):
		drv.goal = to + vel * clampf(d / 26.0, 0.0, 0.7)
		drv.goal_v = vel
		drv.gap = 4.0 + half if slow else 3.0 + half if s.stars < 2 or not world.free_roam else -1.5
		u.plan_t = 0.0
	else:
		u.plan_t -= dt
		if u.plan_t <= 0.0:
			u.plan_t = 0.8
			if drv.goal.is_finite() or drv.path.is_empty() or u.planned.distance_to(to) > 7.0:
				u.planned = to
				if not drv.plan(to, vel):
					drv.goal = to
					drv.goal_v = Vector3.ZERO
					drv.gap = 5.0
	var there := d < 11.0 + half and slow or not drv.goal.is_finite() and drv.left() < 7.0 and slow and d < 130.0 or u.t > 4.0 and drv.tries > 3 and d < 60.0 and slow
	drv.halt = there
	drv.drive(dt, tv)
	if there and absf(v.speed) < 1.3 and u.t > 1.0:
		_all_out(u)
		u.state = "out"
		u.t = 0.0


## Everybody out (a whole bus of them: one after the other, _stand()).
func _all_out(u: Unit) -> void:
	for i in mini(u.v.seats.size(), 4):
		if u.v.seats[i] == ABOARD:
			_get_out(u, i)
	if u.v.siren != null and u.v.is_upright():
		world._event_all("siren", [u.no, false, true])


func _get_out(u: Unit, seat: int) -> void:
	if _people() == null:
		return
	u.v.seats[seat] = 0
	var n := _next
	_next += 1
	world._event_all("cop", [n, u.no, seat, looks_of(u.no, seat), u.v.door_position(seat)])
	var c := _officer(n, u.who)
	if c == null:
		return
	c.unit = u
	c.seat = seat
	u.cops.append(c)
	if seat == 0:
		say(c, "cop_stop")


## Host: mover `id` has thrown one of theirs out of a car (person number `key`).
func floored(key: int, id: int) -> void:
	if on:
		_floored.append([key, id, world.time])


## Back on their feet, those run after whoever did it.
func _getting_up(i: int) -> void:
	var e: Array = _floored[i]
	var ppl = _people()
	var p = ppl.others.get(e[0]) if ppl != null else null
	if p == null or world.time - float(e[2]) > 25.0:
		_floored.remove_at(i)
		return
	if p.state != 0 or p.errand != "angry" or p.clock < 1.2:
		return
	_floored.remove_at(i)
	var s: Suspect = suspects.get(e[1])
	if s == null or s.stars == 0:
		return
	var n := _next
	_next += 1
	world._event_all("copup", [n, e[0], p.node.looks - 1, p.at])
	var c := _officer(n, s)
	if c != null:
		say(c, "cop_up", true)


## Number `n`, on foot, after `s`: with a body, so that walls are walls.
func _officer(n: int, s: Suspect) -> Cop:
	var c := Cop.new()
	c.n = n
	c.p = _people().others.get(COPS + n)
	if c.p == null:
		return null
	c.who = s
	c.pace = RUN * randf_range(0.92, 1.06)
	c.breath = randf_range(9.0, 15.0)
	c.throw_t = randf_range(2.0, 5.0)
	c.tick = n
	c.body = CharacterBody3D.new()
	c.body.collision_layer = 0
	c.body.collision_mask = 1 | 2
	c.body.floor_snap_length = 0.4
	c.body.floor_max_angle = deg_to_rad(52)
	c.body.platform_floor_layers = 0
	var cs := CollisionShape3D.new()
	var cap := CapsuleShape3D.new()
	cap.radius = 0.3
	cap.height = 1.5
	cs.shape = cap
	cs.position.y = 0.8
	c.body.add_child(cs)
	c.body.position = c.p.at
	add_child(c.body)
	c.was = c.p.at
	cops.append(c)
	return c


## They're out: it waits for them.
func _stand(u: Unit, dt: float) -> void:
	var s := u.who
	var v = u.v
	u.drv.halt = true
	u.drv.drive(dt)
	var off := s == null or s.stars == 0
	if u.n % 22 == 0 and u.t < 9.0 and v.seats.size() > 4 and not off:
		for i in range(4, v.seats.size()):
			if v.seats[i] == ABOARD:
				_get_out(u, i)
				break
	if u.cops.is_empty():
		if not v.seats.has(ABOARD):
			_drop(u)              # (none of them's come back)
			return
		if v.seats[0] != ABOARD:
			v.seats[v.seats.find(ABOARD)] = 0
			v.seats[0] = ABOARD
		u.drv.halt = false
		u.t = 0.0
		if off:
			_send_off(u)
		else:
			u.state = "go"
			world._event_all("siren", [u.no, true])
		return
	if off:
		return                    # (they know)
	# they're getting away? Back in
	var tv = world.vehicle_of(s.id)
	var d: float = _flat(s.here - v.global_position).length()
	var gone: bool = tv != null and _flat(s.going).length() > 4.0 and d > 15.0 or d > 75.0
	for c in u.cops:
		if gone and c.state != "back":
			c.state = "back"
			c.t = 0.0
		elif not gone and c.state == "back":
			c.state = "run"
			c.t = 0.0
			c.k = -1


## That was that: off they go, and when nobody's looking they're gone.
func _send_off(u: Unit) -> void:
	# (there's another one they're after?)
	for s: Suspect in suspects.values():
		if s.stars > 0 and s.at.distance_to(u.v.global_position) < 300.0:
			u.who = s
			u.state = "go"
			u.t = 0.0
			return
	u.who = null
	u.state = "leave"
	u.t = 0.0
	u.plan_t = 0.0
	if u.v.siren != null or u.v.flash:
		world._event_all("siren", [u.no, false])


func _leave(u: Unit, dt: float) -> void:
	var v = u.v
	var at: Vector3 = v.global_position
	u.plan_t -= dt
	if u.plan_t <= 0.0 or u.drv.left() < 12.0:
		u.plan_t = 25.0
		for k in 12:
			var w := Roads.ways[randi() % Roads.lanes]
			var d := w.at(w.long * 0.5).distance_to(at)
			if not w.closed and d > 160.0 and d < 500.0 and u.drv.plan(w.at(w.long * 0.5)):
				break
	u.drv.halt = false
	u.drv.most = 11.0
	u.drv.drive(dt)
	if u.n % 30 != 0:
		return
	var eyes := PackedVector3Array()
	var least := INF
	for id in world.players:
		eyes.append(world.players[id].global_position)
		least = minf(least, world.players[id].global_position.distance_to(at))
	if _traffic().rescue._hidden(at, eyes) or u.t > 70.0 and least > 110.0:
		_drop(u)
		world._event_all("unhijack", [u.no])
		world._hijack_log = world._hijack_log.filter(func(a: Array) -> bool: return int(a[0]) != u.no)


## Host: mover `id` drags whoever's at the wheel of car number `no` out of it.
func pull_out(id: int, no: int) -> void:
	var v = world._vehicle_at(no)
	if v == null:
		return
	for i in v.seats.size():
		if v.seats[i] == ABOARD:
			v.seats[i] = 0
			world._event_all("evict", [no, i, id])
			floored(1300000 + no * 16 + i, id)
	for u in units:
		if u.no == no:
			_drop(u)
			break
	crime(id, "cop_car", v.global_position)


## Host: car number `no` has blown up, or they're thrown out of it.
func blown(no: int, seat: int) -> void:
	world._event_all("evict", [no, seat, 0])


# ---------------------------------------------------------------- road blocks

## Host: from four stars on: two of them come out of the side streets and stop across a crossing that's coming up.
func _block(s: Suspect) -> bool:
	var fast := _flat(s.going)
	var v := fast.length()
	if v < 8.0 or not s.clear or units.size() >= CARS or world.vehicle_of(s.id) == null:
		return false
	var on := Roads.nearest(s.here, 9.0, fast)
	if on.is_empty():
		return false
	var w: Roads.Way = on[0]
	var far: float = w.long - float(on[1])
	if w.cross >= 0:
		w = Roads.ways[w.to]
		far += w.long
	for k in 5:
		if w.to < 0 or far > maxf(210.0, v * 11.0):
			return false
		var x := Roads.crosses[w.to]
		var at := far + x.stop
		if at > maxf(80.0, v * 6.0) and x.street and x.arms >= 3 and _seal(s, x, w.dir(w.long), at / v):
			return true
		# (straight on, as far as anybody can tell)
		var best := -1
		for l in w.links:
			if best < 0 or absf(Roads.ways[l].turn) < absf(Roads.ways[best].turn):
				best = l
		if best < 0 or absf(Roads.ways[best].turn) > 0.5:
			return false
		w = Roads.ways[Roads.ways[best].to]
		far += Roads.ways[best].long + w.long
	return false


## Out of the side streets of crossing `x`, where nobody sees them turn up; whoever it's for comes along `d` in about `secs`.
func _seal(s: Suspect, x: Roads.Cross, d: Vector3, secs: float) -> bool:
	var tr = _traffic()
	var eyes := PackedVector3Array()
	for id in world.players:
		eyes.append(world.players[id].global_position)
	var list: Array = []
	for i in x.into:
		var l := Roads.ways[i]
		var ld := l.dir(l.long)
		if absf(ld.dot(d)) > 0.5 or l.closed or l.long < 26.0:
			continue
		for back: float in [clampf((secs - 3.5) * 9.0, 18.0, 70.0), 26.0, 36.0, 48.0, 18.0]:
			var u := l.long - back
			if u < 2.0:
				continue
			var p := l.at(u)
			var free: bool = tr.rescue._hidden(p, eyes)
			for o in tr._on[l.no]:
				free = free and absf(o.u - u) > 8.0
			for v in world.vehicles:
				free = free and (v == null or v.global_position.distance_squared_to(p) > 80.0)
			if free:
				list.append([p, ld])
				break
	if list.is_empty():
		return false
	list = list.slice(0, mini(2, CARS - units.size()))
	for k in list.size():
		var ld: Vector3 = list[k][1]
		var u := _enlist(Transform3D(Basis(Vector3.UP, atan2(-ld.x, -ld.z)), list[k][0]), -1, 8.0, s)
		if u == null:
			continue
		var r := Vector3(-ld.z, 0.0, ld.x)
		u.state = "block"
		u.heading = ld
		u.from = d
		u.post = x.at + (r * 2.6 - ld * 2.7 if list.size() > 1 else r * 1.2 - ld * 0.3)
		if k == 0:
			u.icing = x.at - d * 15.5
	return true


## There it goes: up to the crossing, and out into the middle of it.
func _to_post(u: Unit, dt: float) -> void:
	var s := u.who
	if s == null or s.stars == 0:
		_send_off(u)
		return
	var d := _flat(u.post - u.v.global_position).length()
	u.drv.most = 13.0
	u.drv.goal = u.post + u.heading * u.v.hull_e.z
	u.drv.goal_v = Vector3.ZERO
	u.drv.gap = 0.0
	u.drv.halt = false
	u.drv.drive(dt)
	var still: bool = absf(u.v.speed) < 0.8
	if d < 1.7 and still or u.t > 3.0 and still and d < 6.0:
		u.state = "wall"
		u.t = 0.0
		u.near = INF
		_all_out(u)
		for c in u.cops:
			c.stand = u.post + u.from * 2.7 + u.heading * (1.4 if c.seat == 0 else -1.2)
			c.stand.y = u.v.global_position.y
		if u.cops.size() > 0:
			say(u.cops[0], "cop_block", true)
		if u.icing.is_finite() and s.clear and s.here.distance_to(u.icing) > 22.0:
			world._event_all("glaze", [u.icing, atan2(-u.from.x, -u.from.z), randi()])
	elif _flat(s.here - u.post).dot(u.from) > 4.0 or u.t > 11.0:
		u.state = "go"                # (too late, or they've gone another way)
		u.t = 0.0


## Across the road, and nobody gets past. (Till somebody does.)
func _wall(u: Unit, dt: float) -> void:
	var s := u.who
	u.drv.halt = true
	u.drv.drive(dt)
	var over := s == null or s.stars == 0
	var d := INF if over else _flat(s.here - u.v.global_position).length()
	u.near = minf(u.near, d)
	if over or u.t > 24.0 or d < 20.0 and _flat(s.going).length() < 3.0 or u.near < 50.0 and d > u.near + 14.0 or _flat(s.here - u.post).dot(u.from) > 3.0:
		u.state = "out"
		u.t = 0.0


## Theirs is a place behind the car, waving at whoever's coming to stop.
func _keep_post(c: Cop, s: Suspect, dt: float) -> void:
	var q := _flat(c.stand - c.body.global_position) if c.stand.is_finite() else Vector3.ZERO
	if q.length() > 0.4 and c.t < 5.0:
		_walk(c, q.normalized(), 3.2, dt)
		return
	_walk(c, Vector3.ZERO, 0.0, dt)
	c.p.foe = world.players.get(s.id)
	c.p.mood = "point" if c.n % 2 == 0 else "wave"
	c.p.mood_t = 0.25
	if c.say_t <= 0.0 and randf() < dt * 0.4 and c.p.at.distance_to(s.here) < 60.0:
		say(c, "cop_block")


## Everybody: a bucket of icing over the road, kerb to kerb. Pink, with sprinkles, and as slippery as it looks.
func glazed(at: Vector3, yaw: float, seed: int) -> void:
	var b := StaticBody3D.new()
	b.name = "Icing"
	b.collision_layer = 1
	b.collision_mask = 0
	b.set_meta("ice", true)
	b.set_meta("fixed", true)
	Art.shape_box(b, Vector3(0, 0.015, 0), Vector3(11.2, 0.03, 6.0))
	var mi := MeshInstance3D.new()
	mi.mesh = icing()
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	mi.rotation.y = PI if seed % 2 == 0 else 0.0
	b.add_child(mi)
	b.transform = Transform3D(Basis(Vector3.UP, yaw), at)
	world.level_root.add_child(b)
	mi.scale = Vector3(0.08, 1.0, 0.08)
	_slicks.append([b, world.time])
	if world.sfx != null:
		world.sfx.play_at("splash", at, -2.0, 1.25)


static var _icing: ArrayMesh = null

static func icing() -> ArrayMesh:
	if _icing != null:
		return _icing
	var list: Array = []
	var rng := RandomNumberGenerator.new()
	rng.seed = 21
	# a big blob with a few fingers, a darker rim round it
	for coat in 2:
		var st := SurfaceTool.new()
		st.begin(Mesh.PRIMITIVE_TRIANGLES)
		var rim := PackedVector3Array()
		for i in 72:
			var a := TAU * i / 72.0
			var r := 1.0 + 0.07 * sin(a * 5.0 + 1.0) + 0.06 * sin(a * 9.0) + 0.045 * sin(a * 14.0 + 2.0)
			var c := Vector2(cos(a), sin(a))
			# (nearly a rectangle)
			c *= 1.0 / pow(pow(absf(c.x), 3.4) + pow(absf(c.y), 3.4), 1.0 / 3.4)
			rim.append(Vector3(c.x * (5.35 * r + 0.09 * (1 - coat)), 0.012 + 0.016 * coat, c.y * (2.85 * r + 0.09 * (1 - coat))))
		st.set_normal(Vector3.UP)
		for i in 72:
			st.add_vertex(Vector3(0, rim[0].y, 0))
			st.add_vertex(rim[i])
			st.add_vertex(rim[(i + 1) % 72])
		list.append([st.commit(), 0, Transform3D(), Art.flat(Color("#D9688F") if coat == 0 else Color("#F792B8"), 0.18 if coat == 1 else 0.5)])
	for i in 150:
		var s := BoxMesh.new()
		s.size = Vector3(0.05, 0.03, 0.19)
		var at := Vector3(rng.randf_range(-4.9, 4.9), 0.035, rng.randf_range(-2.5, 2.5))
		list.append([s, 0, Transform3D(Basis(Vector3.UP, rng.randf() * TAU), at), Art.flat([Color("#FFFFFF"), Color("#FFD23F"), Color("#4FB3E8"), Color("#57C26B")][i % 4], 0.5)])
	_icing = Art.merge_parts(list, false)
	return _icing


func _melt() -> void:
	for i in range(_slicks.size() - 1, -1, -1):
		var b = _slicks[i][0]
		if not is_instance_valid(b):
			_slicks.remove_at(i)
			continue
		var age: float = world.time - float(_slicks[i][1])
		if age < 1.4:
			var k := 0.08 + 0.92 * (1.0 - pow(1.0 - clampf(age / 1.2, 0.0, 1.0), 3.0))
			(b.get_child(1) as Node3D).scale = Vector3(k, 1.0, k)
		elif age > 60.0:
			var k := 1.0 - (age - 60.0) / 3.0
			if k < 0.05:
				b.queue_free()
				_slicks.remove_at(i)
			else:
				(b.get_child(1) as Node3D).scale = Vector3(k, 1.0, k)


# ---------------------------------------------------------------- on foot

func _cop(c: Cop, dt: float) -> void:
	var p = c.p
	c.tick += 1
	c.t += dt
	c.say_t -= dt
	if p.gone_for_good:
		_off_duty(c, false)
		return
	if p.state != 0:
		c.floored = true
		p.drift = Vector3.ZERO
		return
	if c.floored or p.leap_t > 0.0:
		c.floored = false
		_put_down(c, p.at)
	if p.mood_t > 0.0 and (p.mood in DAZED or p.mood == "punch"):
		_walk(c, Vector3.ZERO, 0.0, dt)
		return
	if c.puff > 0.0:
		c.puff -= dt
		_walk(c, Vector3.ZERO, 0.0, dt)
		p.mood = "hurt"
		p.mood_t = 0.25
		if c.puff <= 0.0:
			c.breath = randf_range(7.0, 11.0)
		return
	var s := c.who
	if s != null and s.stars == 0 and c.state == "run":
		c.state = "look"
		c.t = 0.0
	match c.state:
		"run":
			if c.wait > 0.0 and s != null:
				# (you there!)
				c.wait -= dt
				_walk(c, Vector3.ZERO, 0.0, dt)
				p.foe = world.players.get(s.id)
				p.mood = "point"
				p.mood_t = 0.25
				return
			if c.unit != null and c.unit.state == "wall" and s != null:
				_keep_post(c, s, dt)
				return
			if c.tick % 60 == 0:
				_stands_there(c, s)
			c.breath -= dt
			if c.breath <= 0.0 and s != null and c.p.at.distance_to(s.here) > 2.5:
				c.puff = randf_range(2.6, 4.2)
				say(c, "cop_puff", true)
				return
			_after(c, s, dt)
		"look":
			# (this way? That way?)
			_walk(c, Vector3.ZERO, 0.0, dt)
			if c.t < 0.1:
				p.mood = "akimbo" if c.n % 2 == 0 else "point"
				p.mood_t = 2.2
				say(c, "cop_lost")
			if c.t > 2.6 + 0.5 * (c.n % 3):
				c.state = "back"
				c.t = 0.0
		"back":
			_to_car(c, dt)


## Running for seconds and getting nowhere? Then they've got stuck in something: a step aside, and on.
func _stands_there(c: Cop, s: Suspect) -> void:
	var at: Vector3 = c.p.at
	c.idle = c.idle + 1 if c.mark.is_finite() and c.mark.distance_to(at) < 0.5 and s != null and s.here.distance_to(at) > 4.0 else 0
	c.mark = at
	if c.idle < 3:
		return
	c.idle = 0
	c.k = -1
	c.turn = 0.0
	c.stuck = 0.0
	c.p.mood_t = 0.0
	var space: PhysicsDirectSpaceState3D = world.get_world_3d().direct_space_state
	for i in 8:
		var to := at + Basis(Vector3.UP, TAU * i / 8.0 + c.n) * Vector3(1.4, 0, 0)
		if _in_sight(space, at + Vector3(0, 1.2, 0), to + Vector3(0, 1.2, 0), 9.0):
			_put_down(c, to)
			return


## Where the body is, that's where they are (the figure glides after it, everywhere the same).
func _put_down(c: Cop, at: Vector3) -> void:
	var q := PhysicsRayQueryParameters3D.create(at + Vector3(0, 1.4, 0), at - Vector3(0, 3.0, 0), 1 | 2)
	var hit: Dictionary = world.get_world_3d().direct_space_state.intersect_ray(q)
	Art.put_down(c.body, Transform3D(Basis(), (hit["position"] if not hit.is_empty() else at) + Vector3(0, 0.05, 0)))
	c.body.velocity = Vector3.ZERO


func _after(c: Cop, s: Suspect, dt: float) -> void:
	var p = c.p
	var tv = world.vehicle_of(s.id)
	var me: Vector3 = c.body.global_position
	var to: Vector3 = s.here
	if tv != null:
		# to the door, whichever is nearer
		var seat: int = maxi(tv.seats.find(s.id), 0)
		to = tv.door_position(seat)
		if tv.door_spots.size() > 1:
			var l: Vector3 = tv.door_spots[seat]
			var o: Vector3 = tv.global_transform * Vector3(-l.x, l.y, l.z)
			if o.distance_to(me) < to.distance_to(me) - 1.0:
				to = o
		to.y = tv.global_position.y
	var d := _flat(to - me)
	var l := d.length()
	c.throw_t -= dt
	if c.sees:
		c.k = -1
		if l < 0.95 if tv == null else l < 0.45:
			_walk(c, Vector3.ZERO, 0.0, dt)
			p.foe = world.players[s.id]
			p.mood = "reach" if s.hold > 0.0 else "point"
			p.mood_t = 0.25
			return
		var v := c.pace
		if tv == null and l < 2.7 and c.lunge <= 0.0 and c.tired <= 0.0 and _flat(s.going).length() > 3.2:
			c.lunge = 0.45         # (got you!)
			c.tired = 3.2
		if c.lunge > 0.0:
			c.lunge -= dt
			v = 8.6
		elif c.tired > 2.0:
			v = 2.2
		c.tired = maxf(0.0, c.tired - dt)
		_walk(c, d / l, v, dt)
		if tv == null and s.stars >= 2 and c.throw_t <= 0.0 and l > 4.5 and l < 19.0 and world.free_roam:
			_throw(c, s, l)
		elif c.say_t <= 0.0 and randf() < dt * 0.25:
			say(c, "cop_stop")
		return
	# out of sight: the way they went
	if c.tick % 9 == 0 or c.k < 0:
		_pick_up_trail(c, s, me)
	if c.k < 0:
		var there := _flat(s.at - me)
		if there.length() < 2.0:
			c.state = "look"
			c.t = 0.0
			c.who = s
			return
		_walk(c, there.normalized(), c.pace * 0.9, dt)
		return
	var i := c.k - s.first
	if i < 0 or i >= s.trail.size():
		c.k = -1
		_walk(c, Vector3.ZERO, 0.0, dt)
		return
	var q := _flat(s.trail[i] - me)
	if q.length() < 0.8:
		c.k += 1
		return
	_walk(c, q.normalized(), c.pace, dt)


## The freshest of their footprints that can be seen from here.
func _pick_up_trail(c: Cop, s: Suspect, me: Vector3) -> void:
	var space: PhysicsDirectSpaceState3D = world.get_world_3d().direct_space_state
	var best := -1
	if c.k < 0:
		var least := 400.0
		for i in s.trail.size():
			var d := s.trail[i].distance_squared_to(me)
			if d < least:
				least = d
				best = i
		if best < 0:
			return
	else:
		best = c.k - s.first
	for ahead: int in [24, 12, 6, 3]:
		var i := best + ahead
		if i < s.trail.size() and i >= 0 and _in_sight(space, me + Vector3(0, 0.9, 0), s.trail[i] + Vector3(0, 0.9, 0), 40.0):
			best = i
			break
	c.k = clampi(best, 0, s.trail.size() - 1) + s.first


## Home, or what goes for it.
func _to_car(c: Cop, dt: float) -> void:
	var u := c.unit
	if u == null or not is_instance_valid(u.v) or u.v.seats[0] > 0 or c.t > 14.0:
		_off_duty(c, true)
		return
	var seat := c.seat
	if u.v.seats[seat] != 0:
		seat = u.v.seats.find(0)
		if seat < 0:
			_off_duty(c, true)
			return
	var to: Vector3 = u.v.door_position(seat)
	var d := _flat(to - c.body.global_position)
	if d.length() < 1.15 or c.t > 6.0 and d.length() < 2.6:
		u.v.seats[seat] = ABOARD
		u.cops.erase(c)
		cops.erase(c)
		c.body.queue_free()
		world._event_all("copin", [c.n])
		return
	_walk(c, d.normalized(), c.pace * (0.92 if c.who != null and c.who.stars > 0 else 0.42), dt)


## Nothing left to get into: they walk home.
func _off_duty(c: Cop, walk: bool) -> void:
	cops.erase(c)
	if c.unit != null:
		c.unit.cops.erase(c)
	if is_instance_valid(c.body):
		c.body.queue_free()
	if walk:
		world._event_all("copoff", [c.n])


## A step in that direction, at `v` m/s: round what's in the way, or over it.
func _walk(c: Cop, dir: Vector3, v: float, dt: float) -> void:
	var b := c.body
	var me := b.global_position
	if v > 0.0 and (c.tick % 7 == 0 or c.turn != 0.0 and c.tick % 4 == 0):
		_feel(c, dir, me)
	if c.turn != 0.0:
		dir = dir.rotated(Vector3.UP, -c.turn)
	var want := dir * v
	b.velocity.x = move_toward(b.velocity.x, want.x, 26.0 * dt)
	b.velocity.z = move_toward(b.velocity.z, want.z, 26.0 * dt)
	b.velocity.y = b.velocity.y - 14.0 * dt if not b.is_on_floor() else maxf(b.velocity.y, -0.5)
	b.move_and_slide()
	var now := b.global_position
	if v > 1.0 and Vector2(now.x - me.x, now.z - me.z).length() < v * dt * 0.25:
		c.stuck += dt
		if c.stuck > 0.35 and b.is_on_floor():
			b.velocity.y = 5.6
			if c.stuck > 1.2:
				c.stuck = 0.0
				c.turn = randf_range(-1.8, 1.8)
	else:
		c.stuck = maxf(0.0, c.stuck - dt)
	c.p.goal = now
	c.p.drift = Vector3(now.x - me.x, 0.0, now.z - me.z) / maxf(dt, 0.001)
	if now.y < -1.6:
		# (in the drink: out they climb where they were)
		_put_down(c, c.was)
	elif b.is_on_floor() and c.tick % 20 == 0:
		c.was = now


func _feel(c: Cop, dir: Vector3, me: Vector3) -> void:
	var space: PhysicsDirectSpaceState3D = world.get_world_3d().direct_space_state
	var best := 0.0
	var room := 0.0
	for a: float in [0.0, 0.5, -0.5, 1.0, -1.0, 1.55, -1.55]:
		var way := dir.rotated(Vector3.UP, -a)
		var low := PhysicsRayQueryParameters3D.create(me + Vector3(0, 0.55, 0), me + Vector3(0, 0.55, 0) + way * 1.9, 1 | 2)
		var hit := space.intersect_ray(low)
		var far := 1.9 if hit.is_empty() else me.distance_to(hit["position"])
		if not hit.is_empty() and a == 0.0 and c.body.is_on_floor():
			# (a fence, a hedge, a bonnet: over it)
			var up := PhysicsRayQueryParameters3D.create(me + Vector3(0, 1.18, 0), me + Vector3(0, 1.18, 0) + way * 2.2, 1 | 2)
			if space.intersect_ray(up).is_empty():
				if far < 1.15:
					c.body.velocity.y = 5.7
				c.turn = 0.0
				return
		if signf(a) != 0.0 and signf(a) == signf(c.turn):
			far += 0.25            # (the way round they're going already)
		if far > room + 0.05:
			room = far
			best = a
		if hit.is_empty():
			break
	c.turn = best


func _throw(c: Cop, s: Suspect, l: float) -> void:
	c.throw_t = randf_range(3.5, 6.5)
	var from: Vector3 = c.p.at + Vector3(0, 1.5, 0)
	var t := l / 13.0 + 0.12
	var to: Vector3 = s.here + Vector3(0, 1.1, 0) + _flat(s.going) * t * randf_range(0.7, 1.1) + Vector3(randf_range(-0.5, 0.5), 0.0, randf_range(-0.5, 0.5))
	var vel := (to - from) / t + Vector3(0, 7.0 * t, 0)
	world._event_all("doughnut", [c.n, from, vel, s.id, t])
	if randf() < 0.6:
		say(c, "cop_throw")


## Host: one of them has something to say.
func say(c: Cop, group: String, now := false) -> void:
	if c.say_t > 0.0 and not now:
		return
	c.say_t = randf_range(3.5, 6.0)
	world._event_all("copsay", [c.n, group, world.voice.pick(group)])


# ---------------------------------------------------------------- what everybody sees

## Somebody's got out of vehicle `no`.
func got_out(n: int, no: int, seat: int, looks: int, at: Vector3) -> void:
	var ppl = _people()
	if ppl == null:
		return
	if _crowd == null:
		_crowd = ppl.add_place(Vector3.ZERO, 1.0e6)
	var v = world._vehicle_at(no)
	var yaw := 0.0
	if v != null:
		var d := _flat(at - v.global_position)
		yaw = atan2(-d.x, -d.z)
		at.y = maxf(at.y, v.global_position.y)
		if v.seats[seat] == ABOARD:
			v.seats[seat] = 0
		if v.model != null:
			v.model.use_door(seat)
	var p = ppl.step_out(_crowd, COPS + n, "ped_police", looks, at, yaw, [], "off")
	p.errand = "police"
	p.goal = at
	p.drift = Vector3.ZERO


## One who's been thrown out of a car (person number `key`) is up again, and on duty.
func got_up(n: int, key: int, looks: int, at: Vector3) -> void:
	var ppl = _people()
	if ppl == null:
		return
	if _crowd == null:
		_crowd = ppl.add_place(Vector3.ZERO, 1.0e6)
	var p = ppl.others.get(key)
	if p == null:
		p = ppl.step_out(_crowd, COPS + n, "ped_police", looks, at, 0.0, [], "off")
	else:
		ppl.hand_over(p, _crowd, COPS + n)
	p.errand = "police"
	p.mood_t = minf(p.mood_t, 0.2)
	p.goal = at
	p.drift = Vector3.ZERO


## One who was on foot anyway (walker number `i`) has seen enough.
func joined(n: int, i: int, at: Vector3) -> void:
	var ppl = _people()
	if ppl == null or i < 0 or i >= ppl.walkers.size():
		return
	if _crowd == null:
		_crowd = ppl.add_place(Vector3.ZERO, 1.0e6)
	var was = ppl.walkers[i]
	if not was.fresh and was.at.distance_to(at) < 6.0:
		at = was.at
	var p = ppl.step_out(_crowd, COPS + n, "ped_police", was.node.looks - 1, at, was.yaw, [], "off")
	ppl.on_duty(was)
	_posted[n] = i
	p.errand = "police"
	p.goal = at
	p.drift = Vector3.ZERO


## (That was one of those on foot: they'll be back on their beat before long.)
func _relieved(n: int) -> void:
	var ppl = _people()
	if _posted.has(n) and ppl != null:
		ppl.off_duty(ppl.walkers[_posted[n]])
	_posted.erase(n)


func got_in(n: int) -> void:
	_relieved(n)
	var ppl = _people()
	if ppl != null and ppl.others.has(COPS + n):
		ppl._leave(ppl.others[COPS + n])


func went_home(n: int) -> void:
	_relieved(n)
	var ppl = _people()
	if ppl != null and ppl.others.has(COPS + n):
		var p = ppl.others[COPS + n]
		p.leap = Vector3.ZERO
		ppl._join(p)


## Out of car `no` by the scruff of the neck (or because it blew up).
func evicted(no: int, seat: int, by: int) -> void:
	var ppl = _people()
	var v = world._vehicle_at(no)
	if ppl == null or v == null:
		return
	if v.seats[seat] == ABOARD:
		v.seats[seat] = 0
	var side := signf((v.door_spots[seat] as Vector3).x) if seat < v.door_spots.size() else 1.0
	var b: Basis = (v.global_basis as Basis).orthonormalized()
	var at: Vector3 = v.door_position(seat) + Vector3(0, 0.3, 0)
	ppl.throw_out(1300000 + no * 16 + seat, "ped_police", looks_of(no, seat), Transform3D(b, at), b * Vector3(side * 3.0, 1.9, 0.6) if by > 0 else b * Vector3(side * 5.0, 4.0, 0.0),
		"cop_evict" if seat == 0 else "", world.voice.pick("cop_evict"), world.players.get(by))


func says(n: int, group: String, idx: int) -> void:
	var ppl = _people()
	if ppl == null or not ppl.others.has(COPS + n):
		return
	var p = ppl.others[COPS + n]
	world.voice.at(p.node, group, idx, "Officer", Color("#A9CBFF"), true)
	if group == "cop_stop" and world.sfx != null:
		world.sfx.play_at("whistle", p.at + Vector3(0, 1.6, 0), -3.0, randf_range(0.95, 1.08))


## A doughnut, on its way to somebody.
func thrown(n: int, from: Vector3, vel: Vector3, id: int, secs: float) -> void:
	var ppl = _people()
	if ppl != null and ppl.others.has(COPS + n):
		ppl.others[COPS + n].node.swing()
	if world.sfx != null:
		world.sfx.play_at("whoosh", from, -8.0, randf_range(1.3, 1.6))
	var big := 0.17 if n >= 0 else 0.34
	var d := _doughnut(big)
	add_child(d)
	d.global_position = from
	_sweets.append([d, from, vel, 0.0, id, randf_range(5.0, 12.0), secs, false, big])


static var _dough: ArrayMesh = null

## Pink icing, sprinkles, a bite out of nobody's budget.
static func _doughnut(r: float) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	mi.mesh = throwable()
	mi.scale = Vector3.ONE * r
	return mi


static func throwable() -> ArrayMesh:
	if _dough == null:
		var a := TorusMesh.new()
		a.inner_radius = 0.42
		a.outer_radius = 1.0
		a.rings = 20
		a.ring_segments = 10
		var b := TorusMesh.new()
		b.inner_radius = 0.45
		b.outer_radius = 0.97
		b.rings = 20
		b.ring_segments = 10
		var list: Array = [[a, 0, Transform3D(), Art.flat(Color("#D79A55"), 0.8)], [b, 0, Transform3D(Basis(), Vector3(0, 0.075, 0)), Art.flat(Color("#F58FB4"), 0.35)]]
		var rng := RandomNumberGenerator.new()
		rng.seed = 4
		for i in 22:
			var s := BoxMesh.new()
			s.size = Vector3(0.05, 0.03, 0.13)
			var t := rng.randf() * TAU
			var o := rng.randf_range(-0.16, 0.16)
			var at := Vector3(cos(t), 0, sin(t)) * (0.71 + o) + Vector3(0, 0.075 + sqrt(maxf(0.0, 0.26 * 0.26 - o * o)), 0)
			list.append([s, 0, Transform3D(Basis(Vector3.UP, rng.randf() * TAU), at), Art.flat([Color("#FFFFFF"), Color("#FFD23F"), Color("#4FB3E8"), Color("#57C26B")][i % 4], 0.5)])
		_dough = Art.merge_parts(list, false)
	return _dough


func _process(delta: float) -> void:
	if world == null:
		return
	if Engine.get_process_frames() % 6 == 0:
		_show_crews()
	if not _slicks.is_empty():
		_melt()
	for i in range(_sweets.size() - 1, -1, -1):
		var e: Array = _sweets[i]
		var node: Node3D = e[0]
		e[3] = float(e[3]) + delta
		if e[7]:
			if float(e[3]) > 14.0:
				node.queue_free()
				_sweets.remove_at(i)
			continue
		var v: Vector3 = e[2]
		var was: Vector3 = e[1]
		v.y -= 14.0 * delta
		e[2] = v
		e[1] = was + v * delta
		node.global_transform = Transform3D(Basis(Vector3(0.6, 0.2, 0.77).normalized(), float(e[3]) * float(e[5])).scaled(Vector3.ONE * float(e[8])), e[1])
		var me = world.local_player()
		# (whoever it's meant for knows best whether it hit)
		if me != null and me.peer_id == int(e[4]) and _got(me, was, e[1], float(e[8])):
			if me.seat < 0:
				me.bonk(_flat(v).normalized() * 2.6, 0.5)
				world.hud.splat(randi())
			else:
				world.hud.splat(randi(), 0.62)      # (on the windscreen)
			_splat(e, i)
			continue
		if float(e[3]) > float(e[6]) * 0.8 and (e[1] as Vector3).y < was.y:
			var q := PhysicsRayQueryParameters3D.create(was, e[1] + Vector3(0, -0.06, 0), 1 | 2)
			var hit: Dictionary = world.get_world_3d().direct_space_state.intersect_ray(q)
			if not hit.is_empty() or float(e[3]) > 5.0:
				if not hit.is_empty():
					node.global_transform = Transform3D(Basis(Vector3.UP, float(e[5])).scaled(Vector3.ONE * float(e[8])), hit["position"] + Vector3(0, 0.3 * float(e[8]), 0))
				e[7] = true
				e[3] = 0.0
				if world.sfx != null:
					world.sfx.play_at("land", e[1], -8.0, 1.4)
				if multiplayer.is_server():
					crime(int(e[4]), "doughnut", e[1])


## Does it hit mover `me`, on its way from `a` to `b`: in the face, or on whatever they're sitting in?
func _got(me, a: Vector3, b: Vector3, r: float) -> bool:
	if me.seat < 0:
		var mid: Vector3 = me.global_position + Vector3(0, 1.0, 0)
		return Geometry3D.get_closest_point_to_segment(mid, a, b).distance_to(mid) < 0.55 + r
	var v = world.vehicle_of(me.peer_id)
	if v == null or v.kind == "ride":
		return false
	var in_: Transform3D = v.global_transform.affine_inverse()
	for k in 4:
		var q: Vector3 = in_ * a.lerp(b, (k + 1) / 4.0) - v.hull_c
		if absf(q.x) < v.hull_e.x + r and absf(q.y) < v.hull_e.y + r and absf(q.z) < v.hull_e.z + r:
			return true
	return false


func _splat(e: Array, i: int) -> void:
	Fx.fluff(world.level_root, e[1], 5, Color("#F58FB4"))
	if world.sfx != null:
		world.sfx.play_at("bonk", e[1], -2.0, 1.5)
	(e[0] as Node3D).queue_free()
	_sweets.remove_at(i)


## Mover `id` has been had: that's what for, and what it costs.
func busted(id: int, charges: Array, fine: int, seed: int, looks: int) -> void:
	wanted.erase(id)
	var me = world.local_player()
	if me != null and me.peer_id == id:
		me.release(false)
		me.stun(3.0)
		if not world.test_mode:
			Career.pay_fine(fine)
			Achievements.unlock("busted")
		get_tree().create_timer(5.2).timeout.connect(_good_morning)
		world.hud.show_sheet(charges, fine, seed, true)
		if world.sfx != null:
			world.sfx.play("clang", -4.0, 0.8)
	elif world.players.has(id):
		world.voice.note("%s has been arrested." % world.players[id].pname, 4.0)


## You wake up in the cell, and whoever has the watch has a word with you.
func _good_morning() -> void:
	var me = world.local_player() if world != null else null
	var ppl = _people()
	if me == null or ppl == null or cell.is_empty() or me.global_position.distance_to(cell[0]) > 4.0:
		return
	for p in ppl._near(cell[0], 9.0):
		if p.kind == "ped_police" and p.state == 0 and p.duty == 0:
			p.foe = me
			p.mood = "wave"
			p.mood_t = 1.6
			world.voice.at(p.node, "cop_cell", world.voice.pick("cop_cell"), "Officer", Color("#A9CBFF"), true)
			return


## At work it's only a ticket.
func ticket(id: int, charges: Array, fine: int, seed: int) -> void:
	wanted.erase(id)
	var me = world.local_player()
	if me != null and me.peer_id == id:
		world.hud.show_sheet(charges, fine, seed, false)
		if world.sfx != null:
			world.sfx.play("cash", -6.0, 0.8)


func got_away(most: int) -> void:
	if most >= 3 and not world.test_mode:
		Achievements.unlock("getaway")


## Whoever's in the police's cars, while there's somebody near enough to see them.
func _show_crews() -> void:
	var cam := get_viewport().get_camera_3d()
	if cam == null:
		return
	for no in _crews.keys():
		var v = world._vehicle_at(no)
		var all: Dictionary = _crews[no]
		for seat: int in all.keys():
			if v == null or not is_instance_valid(all[seat]) or seat >= v.seats.size() or v.seats[seat] != ABOARD:
				if is_instance_valid(all[seat]):
					all[seat].queue_free()
				all.erase(seat)
		if all.is_empty():
			_crews.erase(no)
	for no in world.vehicles.size():
		var v = world.vehicles[no]
		if v == null or v.kind != "car" or not v.seats.has(ABOARD) or v.global_position.distance_squared_to(cam.global_position) > 19600.0:
			continue
		var all: Dictionary = _crews.get(no, {})
		for seat in v.seats.size():
			if v.seats[seat] != ABOARD or all.has(seat):
				continue
			var f: Node3D = Folk.make("ped_police", looks_of(no, seat))
			f.seat_at(Cars.seat(v.car_kind, seat), Cars.pose(v.car_kind, seat), Cars.rider(v.car_kind))
			f.physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
			v.add_child(f)
			all[seat] = f
		_crews[no] = all


## The officers on foot, for whoever's asking who's about (doors open for them).
func on_foot() -> Array:
	return _crowd.people.map(func(p) -> Vector3: return p.at) if _crowd != null else []


# ---------------------------------------------------------------- online

func _send_news() -> void:
	var b := PackedByteArray()
	b.resize(cops.size() * 18)
	var i := 0
	for c in cops:
		b.encode_u16(i, c.n & 0xFFFF)
		var at: Vector3 = c.p.at if c.p.state != 0 else c.p.goal
		b.encode_float(i + 2, at.x)
		b.encode_float(i + 6, at.y)
		b.encode_float(i + 10, at.z)
		b.encode_s8(i + 14, clampi(roundi(c.p.drift.x / 0.08), -127, 127))
		b.encode_s8(i + 15, clampi(roundi(c.p.drift.z / 0.08), -127, 127))
		b.encode_u8(i + 16, 1 if c.p.mood_t > 0.0 and c.p.mood == "reach" else 2 if c.p.mood_t > 0.0 and c.p.mood == "point" else 3 if c.p.mood_t > 0.0 and c.p.mood == "akimbo" else 0)
		b.encode_u8(i + 17, 0)
		i += 18
	for peer in world._ready_peers:
		world.street._s_beat.rpc_id(peer, b)


## A guest: that's where they are.
func take_news(b: PackedByteArray) -> void:
	var ppl = _people()
	if ppl == null:
		return
	for i in range(0, b.size() - 17, 18):
		var p = ppl.others.get(COPS + b.decode_u16(i))
		if p == null or p.errand != "police":
			continue
		p.goal = Vector3(b.decode_float(i + 2), b.decode_float(i + 6), b.decode_float(i + 10))
		p.drift = Vector3(b.decode_s8(i + 14) * 0.08, 0.0, b.decode_s8(i + 15) * 0.08)
		var m := b.decode_u8(i + 16)
		if m > 0 and (p.mood_t <= 0.0 or p.mood in ["reach", "point", "akimbo"]):
			p.mood = ["", "reach", "point", "akimbo"][m]
			p.mood_t = 0.3


## Host: how things stand, for somebody who's just come.
func catch_up(id: int) -> void:
	for s: Suspect in suspects.values():
		if s.stars > 0:
			world._event_to(id, "wanted", [s.id, s.stars, s.blink, s.at])
	if _heli != 0:
		world._event_to(id, "heli", [_heli])
	for u: Unit in units:
		if is_instance_valid(u.v) and (u.v.siren != null or u.v.flash):
			world._event_to(id, "siren", [u.no, true] if u.v.siren != null else [u.no, false, true])
	for e in _slicks:
		if is_instance_valid(e[0]) and world.time - float(e[1]) < 55.0:
			world._event_to(id, "glaze", [e[0].position, e[0].rotation.y, 0])
	for c: Cop in cops:
		if c.p.gone_for_good:
			continue
		if c.post >= 0:
			world._event_to(id, "beat", [c.n, c.post, c.p.at])
		else:
			world._event_to(id, "cop", [c.n, -1, 0, c.p.node.looks - 1, c.p.at])
