## The depot at work (free roam): six bays for cars of their own, and BODGE & DODGE next door, who do things to them.
## Leave any car in a bay and it's yours: it's there again next time, tuned the way you had it, and when you wreck it or
## leave it at the other end of the map it finds its way home. The host's garage and the host's money count; it decides,
## and tells everybody through events ("kept", "tune", "bank").
extends Node

const Tuning = preload("res://scripts/tuning.gd")
const Career = preload("res://scripts/career.gd")
const TuneUI = preload("res://scripts/tune_ui.gd")
const Fx = preload("res://scripts/fx.gd")

const BAYS := 6
const PIT := 2.5              # how near the turntable's middle a car has to stand (m)
const LONG := 100.0           # a car nobody's been anywhere near for so long (s) goes home by itself

var world: Node
var bays: Array = []          # [where, yaw] each
var shop: Array = []          # the turntable's middle, and which way the gate is
var cars: Array = []          # whose number lives in which bay (-1: free)
var wish := ""                # the kind of car they pay double for today
var sold := {}                # {kind: how many they've had of it since this morning}
var _bank := 0                # (a guest's machine: what the host's got)
var _since := {}              # host: {vehicle no.: standing in a bay since}
var _burnt := {}              # host: {vehicle no.: since when it's a wreck}
var _alone := {}              # host: {vehicle no.: since when nobody's been near it}
var _now := 0.0
var _next := 0.0
var _far := 260.0             # (that's "anywhere near")
var _said := false
var _drove := 0.0


## A new town: whatever was here is gone.
func forget() -> void:
	bays = []
	shop = []
	cars = []
	for i in BAYS:
		cars.append(-1)
	wish = ""
	sold = {}
	_since.clear()
	_burnt.clear()
	_alone.clear()


## The town stands: `at` is what depot.gd left (see City.build's "garage"). In free roam the host brings the cars out;
## the crew's truck looks the way they had it done on every job.
func open_up(at: Dictionary) -> void:
	if at.is_empty():
		return
	bays = at["bays"]
	shop = at["shop"]
	if not world.multiplayer.is_server():
		return
	Career.money()
	if world.truck != null and world.truck.kind == "truck":
		var t := Tuning.checked(Career.data.get("truck", {}))
		if not t.is_empty():
			world._event_all("tune", [0, t, ""])
	if not world.free_roam:
		return
	var kinds: Array = Tuning.WORTH.keys()
	wish = kinds[randi() % kinds.size()]
	var saved: Array = Career.data.get("garage", []) if Career.data.get("garage") is Array else []
	for b in mini(bays.size(), saved.size()):
		if not saved[b] is Dictionary or not Tuning.WORTH.has(str(saved[b].get("kind", ""))):
			continue
		var e: Dictionary = saved[b]
		var vi: int = world.vehicles.size()
		var args := [vi, str(e["kind"]), str(e.get("paint", "ffffff")), _in_bay(b), "garage", b, -1, Tuning.checked(e.get("tune", {}))]
		world._hijack_log.append(args)
		world._event_all("hijack", args)
	tell_bank()


func _in_bay(b: int) -> Transform3D:
	return Transform3D(Basis(Vector3.UP, float(bays[b][1])), bays[b][0])


## Which bay that place is in (-1: none).
func bay_at(p: Vector3) -> int:
	for b in bays.size():
		var q := _in_bay(b).affine_inverse() * p
		if absf(q.x) < 1.6 and absf(q.z) < 3.9 and absf(q.y) < 2.0:
			return b
	return -1


## Is it standing where they can get at it?
func on_table(v) -> bool:
	if shop.is_empty() or v == null or not is_instance_valid(v) or Tuning.kind_of(v) == "" or v.burnt:
		return false
	var d: Vector3 = v.global_position - shop[0]
	return Vector2(d.x, d.z).length() < PIT and absf(d.y) < 1.6 and absf(v.speed) < 1.0


## A line for whoever is at the wheel: [[key, what it does]...].
func hint(me) -> Array:
	var v = me.vehicle
	if not world.free_roam or v == null or me.seat != 0 or bays.is_empty():
		return []
	if on_table(v):
		return [["T", "tune it up"]]
	if v.kind == "car" and v.bay < 0 and Tuning.kind_of(v) != "" and absf(v.speed) < 6.0 and bay_at(v.global_position) >= 0:
		return [["E", "leave it here and it's yours"]]
	return []


# ---------------------------------------------------------------- whose is it

func _physics_process(delta: float) -> void:
	if bays.is_empty() or not world.multiplayer.is_server() or not world.free_roam:
		return
	_now += delta
	var now := _now
	if now < _next:
		return
	_next = now + 0.4
	_who_parked(now)
	_tow(now)
	if not _said and cars.all(func(x): return int(x) < 0):
		# (nobody's told them yet that they can have one)
		var in_one := false
		for id in world.players:
			var v = world.vehicle_of(id)
			in_one = in_one or v != null and v.kind == "car" and not v.bike and Tuning.kind_of(v) != "" and not world.police.wanted.has(id)
		_drove = _drove + 0.4 if in_one else 0.0
		if _drove > 14.0:
			_said = true
			world.dispatch("gar_first")


func _who_parked(now: float) -> void:
	for i in world.vehicles.size():
		var v = world.vehicles[i]
		if v == null or not is_instance_valid(v) or v.kind != "car" or v.bike:
			continue
		var b := bay_at(v.global_position)
		if b < 0 or v.bay == b or v.burnt or not v.is_upright() or v.linear_velocity.length() > 0.5 or world.police.has(i) or v.seats.any(func(x): return int(x) != 0):
			_since.erase(i)
			continue
		if now - float(_since.get_or_add(i, now)) < 0.9:
			continue
		_since[i] = now + 20.0      # (and if they won't have it, that needn't be said every second)
		keep(i, b)


## Car `i` stands in bay `b`, and nobody's in it.
func keep(i: int, b: int) -> void:
	var v = world.vehicles[i]
	if Tuning.kind_of(v) == "":
		world.dispatch("gar_big", 20.0)
		return
	var there: int = cars[b]
	if v.bay >= 0:
		# one of theirs in another bay: whoever lives there swaps
		var was: int = v.bay
		cars[was] = -1
		if there >= 0:
			_give(there, was)
		_give(i, b)
		_save()
		return
	if there >= 0:
		var room := cars.find(-1)
		if room < 0:
			world.dispatch("gar_full", 20.0)
			return
		_give(there, room)
	_give(i, b)
	_save()
	world._event_all("sfx", ["ding", v.global_position + Vector3(0, 1.5, 0), 0.0, 1.0, 0.0])
	world.dispatch("gar_kept", 6.0)


func _give(i: int, b: int) -> void:
	world._event_all("kept", [i, b])


## Every peer: car `i` lives in bay `b` from now on (-1: it doesn't).
func kept(i: int, b: int) -> void:
	for k in cars.size():
		if cars[k] == i:
			cars[k] = -1
	var v = world._vehicle_at(i)
	if v == null:
		return
	v.bay = b
	if b >= 0 and b < bays.size():
		cars[b] = i
		v.home = _in_bay(b).translated(Vector3(0, 0.06, 0))


## Host: into the career file.
func _save() -> void:
	var out: Array = []
	for b in BAYS:
		var v = world._vehicle_at(cars[b]) if cars[b] >= 0 else null
		out.append({"kind": v.car_kind, "paint": (v.came_in() as Color).to_html(false), "tune": v.tune.duplicate(true)} if v != null else null)
	Career.data["garage"] = out
	if world.truck != null and world.truck.kind == "truck":
		Career.data["truck"] = world.truck.tune.duplicate(true)
	Career.save()


## Host: wrecks are fetched, and so is what somebody left at the other end of the map.
func _tow(now: float) -> void:
	for b in cars.size():
		var i: int = cars[b]
		var v = world._vehicle_at(i) if i >= 0 else null
		if v == null:
			continue
		var near := INF
		for id in world.players:
			near = minf(near, (world.players[id] as Node3D).global_position.distance_to(v.global_position))
		if v.burnt:
			var t: float = now - float(_burnt.get_or_add(i, now))
			if (t > 12.0 and near > 45.0 or t > 40.0 and near > 4.0) and _room_in(b, i):
				_burnt.erase(i)
				var xf := _in_bay(b)
				world._event_all("mend", [i, xf.origin + Vector3(0, 0.1, 0), float(bays[b][1])])
				v.last_active = Time.get_ticks_msec() * 0.001
				world.dispatch("gar_towed", 6.0)
			continue
		_burnt.erase(i)
		if near < _far or v.seats.any(func(x): return int(x) != 0) or bay_at(v.global_position) == b:
			_alone.erase(i)
			continue
		if now - float(_alone.get_or_add(i, now)) > LONG and _room_in(b, i):
			_alone.erase(i)
			v.place(v.home.origin, float(bays[b][1]))
			v.last_active = Time.get_ticks_msec() * 0.001


## Is there nobody and nothing else in the bay?
func _room_in(b: int, but: int) -> bool:
	var at: Vector3 = bays[b][0]
	for i in world.vehicles.size():
		var v = world.vehicles[i]
		if i != but and v != null and is_instance_valid(v) and v.global_position.distance_to(at) < 4.5 and bay_at(v.global_position) == b:
			return false
	for id in world.players:
		if (world.players[id] as Node3D).global_position.distance_to(at) < 3.0:
			return false
	return true


## Host: somebody's just joined: what's whose, and what's been done to it.
func catch_up(id: int) -> void:
	for b in cars.size():
		if cars[b] >= 0:
			world._event_to(id, "kept", [cars[b], b])
	if world.truck != null and not world.truck.tune.is_empty():
		world._event_to(id, "tune", [0, world.truck.tune.duplicate(true), ""])
	world._event_to(id, "bank", [Career.money(), wish, sold])


# ---------------------------------------------------------------- BODGE & DODGE

## What there is to spend (the firm's money: everybody on the crew may).
func bank() -> int:
	return Career.money() if world.multiplayer.is_server() else _bank


func tell_bank() -> void:
	world._event_all("bank", [Career.money(), wish, sold.duplicate()])


## Every peer.
func banked(much: int, what: String, had: Dictionary) -> void:
	_bank = much
	wish = what
	sold = had.duplicate()


## How it still is, 1 (as good as new) down to 0.3.
static func shape(v) -> float:
	var off := 0
	for w in v.wheel_off:
		off += 1 if w else 0
	return clampf(1.0 - maxf(0.0, float(v.dents) - 0.05) * 0.32 - 0.12 * off, 0.3, 1.0)


## What they'd give for it (0: they don't want it).
func offer(v) -> int:
	var kind := Tuning.kind_of(v)
	if kind == "" or v.kind != "car":
		return 0
	var p: float = float(Tuning.WORTH[kind]) * shape(v) * (2.0 if kind == wish else 1.0) * pow(0.6, float(sold.get(kind, 0)))
	return int(roundf((p + 0.4 * Tuning.value_of(v.tune)) / 10.0)) * 10


## What it costs to have it straightened out (0: nothing's bent).
func bill_for(v) -> int:
	var bad := 1.0 - shape(v)
	return 0 if bad < 0.02 and float(v.hurt) < 1.0 else 30 + int(roundf(bad * 40.0)) * 10


## The one at the wheel wants: "buy" [slot, number], "fix" [], "sell" [].
func ask(v, what: String, args: Array = []) -> void:
	var no: int = world.vehicles.find(v)
	if world.multiplayer.is_server():
		_do(world.multiplayer.get_unique_id(), no, what, args)
	else:
		_c_ask.rpc_id(1, no, what, args)


@rpc("any_peer", "reliable")
func _c_ask(no: int, what: String, args: Array) -> void:
	if world.multiplayer.is_server():
		_do(world.multiplayer.get_remote_sender_id(), no, what, args)


## Host: may they? Then it's done.
func _do(id: int, no: int, what: String, args: Array) -> void:
	var v = world._vehicle_at(no) if no < world.RIDES else null
	if v == null or not world.free_roam or v.driver() != id or not on_table(v):
		return
	if hot(id):
		world.dispatch("gar_hot", 8.0)
		return
	match what:
		"buy":
			if args.size() == 2 and args[0] is String and args[1] is int:
				_sell_them(id, no, v, args[0], args[1])
		"fix":
			var cost := bill_for(v)
			if cost > 0 and _paid(cost):
				world._event_all("mend", [no, v.global_position + Vector3(0, 0.08, 0), v.global_rotation.y])
				v.last_active = Time.get_ticks_msec() * 0.001
				tell_bank()
		"sell":
			var much := offer(v)
			if much > 0:
				_take_it(id, no, v, much)


## Do the police have an eye on them right now?
func hot(id: int) -> bool:
	var w: Array = world.police.wanted.get(id, [0, false, Vector3.ZERO])
	return int(w[0]) > 0 and not bool(w[1])


func _paid(cost: int) -> bool:
	if cost > Career.money():
		world.dispatch("gar_poor", 5.0)
		return false
	if cost > 0:
		Career.spend(cost)
	return true


func _sell_them(id: int, no: int, v, slot: String, i: int) -> void:
	var kind := Tuning.kind_of(v)
	var n := Tuning.how_many(slot)
	if i < 0 or i >= n or not Tuning.can(kind, slot) or Tuning.at(v.tune, slot) == i:
		return
	var cost := 0 if Tuning.has_paid(v.tune, slot, i) else Tuning.price(slot, i)
	if v.kind == "car" and v.bay < 0 and cars.find(-1) < 0:
		world.dispatch("gar_full", 5.0)
		return
	if not _paid(cost):
		return
	if v.kind == "car" and v.bay < 0:
		# (what one's put money into is one's own: papers thrown in)
		_give(no, cars.find(-1))
		world.dispatch("gar_papers", 6.0)
	elif cost >= 300:
		world.dispatch("gar_shop", 45.0)
	var t := Tuning.bought(v.tune, slot, i)
	world._event_all("tune", [no, t, slot])
	_save()
	tell_bank()
	if slot in ["paint", "wrap", "wrap2", "finish"]:
		world.police.lose(id)


func _take_it(id: int, no: int, v, much: int) -> void:
	var kind: String = v.car_kind
	var out: Vector3 = world.exit_spot(0, v)
	var yaw: float = world.players[id].yaw if world.players.has(id) else 0.0
	for k in v.seats.size():
		var who := int(v.seats[k])
		if who > 0:
			v.seats[k] = 0
			world._event_all("seat", [who, -1, no])
			world._event_to(who, "teleport", [out + Vector3(0, 0, 0.7 * k), yaw])
	_give(no, -1)
	world._event_all("unhijack", [no])
	world._hijack_log = world._hijack_log.filter(func(a): return int(a[0]) != no)
	Career.earn(much)
	sold[kind] = int(sold.get(kind, 0)) + 1
	world._event_all("sfx", ["cash", out + Vector3(0, 1.2, 0), -2.0, 1.0, 0.0])
	world.dispatch("gar_wished" if kind == wish else "gar_sold", 4.0)
	if kind == wish:
		wish = ""
	_save()
	tell_bank()


## Every peer: this is what's on it now (`slot`: what they've just been at, "" when it only has to be told).
func tuned(no: int, t: Dictionary, slot: String) -> void:
	var v = world._vehicle_at(no)
	if v == null:
		return
	Tuning.put_on(v, t)
	for a in world._hijack_log:
		if int(a[0]) == no:
			while a.size() < 8:
				a.append(-1)
			a[7] = v.tune.duplicate(true)
	if slot == "":
		return
	var at: Vector3 = v.global_position
	if slot in ["paint", "wrap", "wrap2", "finish", "rimcol", "tint"]:
		world.sfx.play_at("hiss", at + Vector3(0, 1, 0), -4.0, 1.25)
		Fx.dust(world.level_root, at + Vector3(0, 0.9, 0), 1.6, (v.model.colour as Color).lightened(0.25) if v.model != null else Color.WHITE)
	elif slot == "horn":
		world.sfx.play_at(v.horn_sound, at + Vector3(0, 1, 0), 2.0, v.horn_pitch)
	else:
		world.sfx.play_at("drill", at + Vector3(0, 1, 0), -6.0, 1.3)
		world.sfx.play_at("clang", at + Vector3(0, 0.6, 0), -8.0, 1.2)
		Fx.sparks(world.level_root, at + Vector3(0, 0.5, 0), Vector3(0, 1, 0), 14)


# ---------------------------------------------------------------- the counter

## Whoever is at the wheel on the turntable has pressed T.
func open_panel(me) -> void:
	if world.hud.tuner != null or me.seat != 0 or not on_table(me.vehicle):
		return
	if not world.free_roam:
		world.voice.note("You're on the clock. BODGE & DODGE is for days off.", 3.0)
		return
	if hot(me.peer_id):
		world.voice.note("Shut. They can see you, you know.", 3.0)
		return
	var ui := TuneUI.new()
	ui.garage = self
	ui.v = me.vehicle
	ui.me = me
	world.hud.tuner = ui
	world.hud.add_child(ui)
