## BODGE & DODGE: everything one can have done to a car, what it costs, what it does to the driving and how it's put on.
## What a car's had done is its `tune`, a small dictionary {slot: number of the option or colour}. The host sells (garage.gd),
## everybody puts it on for themselves (put_on) and the result is the same everywhere.
extends RefCounted

const Art = preload("res://scripts/art.gd")
const Cars = preload("res://scripts/cars.gd")
const CarModel = preload("res://scripts/car_model.gd")
const Crumple = preload("res://scripts/crumple.gd")

const BOOK := "res://assets/cars/tuning.res"

## What the paint shop has on its shelf (and, in the same order, what it's called).
const COLOURS := ["#D83A34", "#8E1F2B", "#F2B21C", "#FFE14A", "#8CC63E", "#3C9A5B", "#1F6F5C", "#36B5B0", "#7FC8A9", "#4FA3E0", "#2E6FD8", "#1D3C70",
	"#E86FA8", "#F6C8D6", "#8A4B2F", "#C79A62", "#F4F1E8", "#C9CED2", "#7E878F", "#23262B"]
const CALLED := ["Ketchup", "Jam", "Mustard", "Rubber duck", "Frog", "Pool table", "Bottle", "Bathroom", "Toothpaste", "Sunday", "Ballpoint", "Exam",
	"Bubblegum", "Ham", "Old sofa", "Cardboard", "Milk", "Fork", "Tuesday", "Oven"]
## What rims come in: [colour, metal in it, how rough, lacquer].
const RIM_COLOURS := [["#C9CED2", 0.85, 0.30, 0.0], ["#EDF1F4", 1.0, 0.06, 0.0], ["#23262B", 0.3, 0.35, 0.8], ["#D9A534", 0.95, 0.22, 0.0], ["#F4F1E8", 0.0, 0.35, 1.0], ["#D83A34", 0.1, 0.3, 1.0],
	["#2E6FD8", 0.3, 0.3, 1.0], ["#3C9A5B", 0.2, 0.3, 1.0], ["#FFE14A", 0.0, 0.3, 1.0], ["#FF8DA6", 0.0, 0.3, 1.0]]
const RIM_CALLED := ["Silver", "Chrome", "Black", "Gold", "White", "Red", "Blue", "Green", "Yellow", "Strawberry"]
const NEONS := ["", "#39A9FF", "#4BFF6A", "#FF3A3A", "#F4F8FF", "#FFE04A", "#FF6FB0", "disco"]

## The workshop's shelves: [what's written on it, its slots]. A slot: [key, title, options], an option: [name, $, what they say about it].
## (Option 0 is always how the car came. A slot without a list is a rack of colours: its price.)
const SHELVES := [
	["PAINT", [
		["paint", "Colour", 80.0],
		["finish", "Finish", [["As it came", 0, "Whatever the factory had left."], ["Gloss", 120, "So shiny you'll see yourself crash."], ["Metallic", 200, "There's glitter in it. We don't call it glitter."],
			["Pearl", 350, "Made from real oysters' disappointment."], ["Matt", 250, "Fingerprints not included. You'll bring those."], ["Chrome", 900, "Birds will hate you."], ["Candy", 500, "Please stop licking it."]]],
	]],
	["WRAPS", [
		["wrap", "Pattern", [["Nothing", 0, "Just the car."], ["Racing stripes", 220, "Five miles an hour each."], ["Flames", 320, "It's supposed to look like that."], ["Chequered", 260, "You've already won."],
			["Zebra", 280, "Free right of way at crossings. (It isn't.)"], ["Cow", 280, "Moo-tor vehicle."], ["Cardboard", 180, "This side up. Please."], ["Camouflage", 300, "Where did you park it?"],
			["Fade", 260, "Couldn't decide. Didn't have to."], ["Hazard", 200, "Fair warning."], ["Dots", 220, "Somebody's grandmother approves."], ["Barn find", 150, "Forty years of rust in one afternoon."],
			["Two-tone", 220, "Posh on top, mud below."], ["Beetle", 600, "Changes colour when you look at it funny."], ["Tartan", 300, "Goes well with rain."], ["Leopard", 320, "Cannot be changed. Oh wait, it can."]]],
		["wrap2", "Its colour", 40.0],
	]],
	["WHEELS", [
		["rims", "Rims", [["Its own", 0, "They're round. They work."], ["Fivers", 300, "Five spokes. Count them."], ["Spaghetti", 380, "Twenty spokes. Don't count them."], ["Sheriff", 320, "A star on every corner."],
			["Soup plates", 420, "Deep enough to eat from."], ["Grandpa's", 450, "Wire wheels. He wants them back."], ["Blender", 480, "Do not put fingers in."], ["Pizza", 400, "Pepperoni. Getting cold fast."],
			["Doughnuts", 400, "The police will follow you anywhere."], ["Cheese", 350, "Gouda grip."]]],
		["rimcol", "Their colour", 40.0],
		["tyres", "Tyres", [["Its own", 0, "Black. Rubbery."], ["Stickies", 500, "Corner like you mean it. Picks up gum."], ["All-year winter", 420, "Ice, rubble, somebody's living room: no problem."], ["Soap", 300, "Every corner is a party."]]],
	]],
	["BODY", [
		["wing", "At the back", [["Nothing", 0, "Clean."], ["Lip", 150, "For people with a job."], ["GT", 380, "Holds down air. The air had it coming."], ["Ironing board", 290, "Pressed for time? Iron still on it."],
			["Double decker", 650, "Two wings are better than sense."]]],
		["hood", "Bonnet", [["Nothing", 0, "You can see the road."], ["Scoop", 180, "Eats flies."], ["Blower", 700, "Not connected to anything. Don't tell anyone."]]],
		["pipes", "Exhaust", [["Its own", 0, "Pff."], ["Four trumpets", 260, "Two of them are real."]]],
		["top", "On the roof", [["Nothing", 0, "Roof."], ["Wind-up key", 180, "Explains the engine."], ["Fin", 200, "Dun-dun. Dun-dun."], ["Propeller hat", 220, "Does not fly. We checked twice."], ["Crown", 350, "For the king of double parking."],
			["Couch", 300, "Pivot practice."], ["Flamingo", 160, "His name is Kevin."], ["Doughnut", 260, "Attracts a certain uniform."], ["Disco ball", 280, "Every traffic light is a dance floor."],
			["Piano", 500, "One owner. He was going up the stairs."], ["Moose", 340, "He'll be the one asking questions."], ["Trophy", 150, "Participation."], ["Gnome", 90, "He is watching the road for you."], ["Throne", 120, "The seat is down."]]],
		["neon", "Under it", [["Nothing", 0, "Dark, like everybody else's."], ["Blue", 300, "The road is a swimming pool."], ["Green", 300, "Looks like it's leaking."], ["Red", 300, "Looks like it's angry."], ["White", 300, "For finding your keys."],
			["Yellow", 300, "Bananas."], ["Pink", 300, "Flamingo approved."], ["Disco", 550, "Can't choose? It can't either."]]],
		["tint", "Windows", [["Clear", 0, "Wave at people."], ["Smoked", 90, "Still wave. They can't tell."], ["Dark", 120, "Celebrity. Or sleeping."], ["Limo", 160, "Headlights recommended, even at noon."]]],
		["horn", "Horn", [["Its own", 0, "Beep."], ["Truck horn", 120, "For small cars with big feelings."], ["Ahooga", 140, "Nineteen twenty-seven called."], ["La Cucaracha", 220, "Everybody within a mile knows where you are."],
			["Shave and a haircut", 180, "Two bits."], ["Cow", 90, "Moo-ve."], ["Goat", 90, "It really sounds like that."], ["Duck", 60, "Quack."], ["Doorbell", 60, "People open their doors. Science."], ["Sad trombone", 160, "For after the crash."]]],
	]],
	["ENGINE", [
		["engine", "Engine", [["Its own", 0, "One careful owner."], ["Chipped", 800, "We plugged a laptop in and pressed yes."], ["Bored out", 1900, "It was bored already."], ["From a boat", 3600, "It won't fit. It's in."]]],
		["brakes", "Brakes", [["Its own", 0, "Eventually."], ["Sport", 450, "Stops before the wall."], ["Anchor", 1100, "Hold on to your teeth."]]],
		["ride", "Springs", [["Its own", 0, "Normal height, for a car."], ["Lowered", 320, "Speed bumps are now a lifestyle."], ["Lifted", 420, "You can see your house from here."], ["Monster", 1500, "Bring a ladder."]]],
		["nitro", "Nitro", [["None", 0, "Sensible."], ["A bottle", 900, "Hold Shift. Hold on."], ["Two bottles", 2100, "Hold Shift. Write a will."]]],
	]],
]

## What a wreck's worth here without its papers, as good as new ($). (What isn't in the list, they don't buy.)
const WORTH := {"car": 260, "car_sedan": 380, "car_wagon": 360, "car_van": 480, "car_suv": 640, "car_pickup": 560, "car_sport": 1900, "car_muscle": 1300, "car_taxi": 420, "car_police": 900, "car_limo": 1500,
	"truck_box": 850, "truck_garbage": 700, "ambulance": 950, "ice_cream": 800}
const CALLS := {"car": "city car", "car_sedan": "sedan", "car_wagon": "wagon", "car_van": "van", "car_suv": "SUV", "car_pickup": "pickup", "car_sport": "sports car", "car_muscle": "muscle car", "car_taxi": "taxi",
	"car_police": "patrol car", "car_limo": "limousine", "truck_box": "box truck", "truck_garbage": "garbage truck", "ambulance": "ambulance", "ice_cream": "ice cream van", "truck_movers": "removal truck"}

const PUSH := [1.0, 1.25, 1.5, 1.85]            # what an engine does: how hard it pushes...
const FLAT_OUT := [1.0, 1.1, 1.2, 1.32]         # ...how fast it goes...
const FRONT := [0.0, 0.12, 0.28, 0.42]          # ...and how much of it goes to the front wheels (the back ones can't put it all down)
const STOP := [1.0, 1.35, 1.75]
const GRIP := [[1.0, 1.0, 1.0], [1.28, 1.25, 1.0], [1.05, 1.0, 1.0], [0.95, 0.95, 0.34]]      # tyres: grip, how stiff sideways, the same at the back
const HIGHER := [0.0, -0.075, 0.16, 0.42]       # springs (m)
const BIGGER := [1.0, 1.0, 1.08, 1.5]           # ...and the wheels that go with them
const TANK := [0.0, 2.6, 4.6]                   # nitro (s)

const FINISHES := [Vector4.ZERO, Vector4(0.02, 0.16, 1.0, 0.0), Vector4(0.62, 0.30, 1.0, 0.0), Vector4(0.34, 0.26, 1.0, 1.0), Vector4(0.0, 0.88, 0.0, 0.0), Vector4(1.0, 0.07, 0.0, 0.0), Vector4(0.72, 0.17, 1.0, 0.25)]
const DARK := [0.0, 0.45, 0.78, 1.0]
const RIMS := ["", "RimFive", "RimMulti", "RimStar", "RimDish", "RimWire", "RimTurbine", "RimPizza", "RimDoughnut", "RimCheese"]
const WINGS := ["", "WingLip", "WingGT", "WingBoard", "WingDouble"]
const HOODS := ["", "Scoop", "Blower"]
const HORNS := [["", 1.0], ["airhorn", 1.0], ["ahooga", 1.0], ["cucaracha", 1.0], ["haircut", 1.0], ["moo", 1.0], ["goat", 1.0], ["quack", 1.0], ["doorbell", 1.0], ["trombone", 1.0]]
## On the roof: [one of ours or a prop, how big, turned (degrees), how high up it's put, forwards (m), what it weighs].
const TOPS := [[], ["Key", 0.95, 0.0, 0.0, 0.0, 9.0], ["Fin", 1.15, 0.0, 0.0, 0.0, 5.0], ["Beanie", 0.95, 0.0, 0.0, 0.0, 4.0], ["Crown", 1.0, 0.0, 0.02, 0.0, 12.0], ["couch", 0.82, 0.0, 0.335, 0.0, 30.0], ["flamingo", 0.62, 0.0, 0.0, 0.05, 3.0],
	["Doughnut", 1.75, 90.0, 0.56, 0.0, 8.0], ["Ball", 1.1, 0.0, 0.0, 0.0, 6.0], ["piano", 0.62, 0.0, 0.0, -0.05, 60.0], ["moose_head", 0.95, 0.0, -0.17, 0.0, 14.0], ["trophy", 1.5, 0.0, 0.0, 0.0, 7.0],
	["gnome", 1.0, 0.0, 0.0, 0.0, 5.0], ["toilet", 0.95, 0.0, 0.0, 0.05, 25.0]]

static var _book: Resource
static var _meshes := {}


static func book() -> Resource:
	if _book == null:
		_book = load(BOOK)
		for e: Array in _book.parts:
			var m := ArrayMesh.new()
			m.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, e[3], [], e[5])
			m.surface_set_material(0, CarModel.solid())
			_meshes[e[0]] = m
	return _book


static func part(n: String) -> ArrayMesh:
	book()
	return _meshes.get(n)


# ---------------------------------------------------------------- what there is

## Which kind of car that is for the workshop ("" : nothing they'd touch).
static func kind_of(v: Object) -> String:
	if v == null or not is_instance_valid(v):
		return ""
	if v.kind == "truck":
		return "truck_movers"
	return v.car_kind if v.kind == "car" and WORTH.has(v.car_kind) else ""


## Whether `slot` is something they can do to that kind of car.
static func can(kind: String, slot: String) -> bool:
	if slot == "ride":
		return kind != "truck_movers"      # (its ramp has to reach the ground)
	if slot == "hood":
		return (book().notes["spots"].get(kind, {}) as Dictionary).has("hood")
	if slot == "horn":
		return not kind in Cars.SIRENS and kind != "ice_cream"      # (theirs is better)
	return true


static func options(slot: String) -> Array:
	for s: Array in SHELVES:
		for e: Array in s[1]:
			if e[0] == slot:
				return e[2] if e[2] is Array else [["", e[2], ""]]
	return []


## Out of how many one can choose there.
static func how_many(slot: String) -> int:
	return RIM_COLOURS.size() if slot == "rimcol" else COLOURS.size() if is_colour(slot) else options(slot).size()


static func is_colour(slot: String) -> bool:
	return slot in ["paint", "wrap2", "rimcol"]


static func price(slot: String, i: int) -> int:
	var o := options(slot)
	return int(o[0][1]) if is_colour(slot) else int(o[clampi(i, 0, o.size() - 1)][1])


## What's on that car in this slot (a number; for the paint -1: the colour it came in).
static func at(tune: Dictionary, slot: String) -> int:
	return int(tune.get(slot, -1 if slot == "paint" else 0))


## What it's paid for already: it can have that back for nothing.
static func has_paid(tune: Dictionary, slot: String, i: int) -> bool:
	return i == 0 and not is_colour(slot) or i in (tune.get("own", {}) as Dictionary).get(slot, [])


## The same tune with one thing changed.
static func with(tune: Dictionary, slot: String, i: int) -> Dictionary:
	var t := tune.duplicate(true)
	t[slot] = i
	# (a pattern in the colour of the car isn't one)
	if slot == "wrap" and i > 0 and (not t.has("wrap2") or at(t, "wrap2") == at(t, "paint")):
		t["wrap2"] = {6: 0, 11: 14, 15: 19, 5: 19, 9: 3}.get(i, 16 if at(t, "paint") in [0, 1, 10, 11, 14, 19] else 19)
	return t


static func bought(tune: Dictionary, slot: String, i: int) -> Dictionary:
	var t := with(tune, slot, i)
	if not is_colour(slot) and i > 0:
		var own: Dictionary = t.get_or_add("own", {})
		if not i in own.get_or_add(slot, []):
			own[slot].append(i)
	return t


## (From a file, or from somebody else's machine: only what makes sense gets through.)
static func checked(t: Variant) -> Dictionary:
	var out := {}
	if not t is Dictionary:
		return out
	for s: Array in SHELVES:
		for e: Array in s[1]:
			var k: String = e[0]
			if (t as Dictionary).has(k) and (t[k] is float or t[k] is int):
				var most: int = (COLOURS.size() if k != "rimcol" else RIM_COLOURS.size()) if is_colour(k) else (e[2] as Array).size()
				out[k] = clampi(int(t[k]), 0, most - 1)
	if t.get("own") is Dictionary:
		var own := {}
		for k in t["own"]:
			if t["own"][k] is Array and not options(str(k)).is_empty():
				own[str(k)] = (t["own"][k] as Array).filter(func(x): return x is float or x is int).map(func(x): return int(x))
		out["own"] = own
	return out


## What's been spent on it.
static func value_of(tune: Dictionary) -> int:
	var sum := 0
	for k: String in tune:
		if k != "own" and not is_colour(k):
			sum += price(k, int(tune[k]))
	return sum


## For the panel's bars (0..1): top speed, push, grip, brakes.
static func figures(kind: String, tune: Dictionary) -> Array:
	var spec: Dictionary = Cars.KINDS.get(kind, {"mass": 1800.0, "fast": 0.6})
	var fast: float = spec.get("fast", 1.0)
	var top := lerpf(32.0, 25.0, clampf((float(spec["mass"]) - 950.0) / 950.0, 0.0, 1.0)) * (0.6 + 0.4 * fast) if kind != "truck_movers" else 19.0
	var push := 5.6 * fast if kind != "truck_movers" else 3.9
	var g: Array = GRIP[at(tune, "tyres")]
	return [top * FLAT_OUT[at(tune, "engine")] / 52.0, push * PUSH[at(tune, "engine")] / 15.0, (1.2 if kind != "truck_movers" else 1.05) * g[0] * lerpf(0.55, 1.0, g[2]) / 1.7, 9.0 * STOP[at(tune, "brakes")] / 17.0]


# ---------------------------------------------------------------- putting it on

## Everything of `tune` on `v` (a car or the movers' truck), on whoever's machine this is.
static func put_on(v: Node, tune: Dictionary) -> void:
	v.tune = checked(tune)
	var t: Dictionary = v.tune
	var e := at(t, "engine")
	v.t_push = PUSH[e]
	v.t_top = FLAT_OUT[e]
	v.t_front = FRONT[e]
	v.t_brake = STOP[at(t, "brakes")]
	var g: Array = GRIP[at(t, "tyres")]
	v.t_grip = g[0]
	v.t_side = g[1]
	v.t_tail = g[2]
	v.t_studs = at(t, "tyres") == 2
	v.t_tank = TANK[at(t, "nitro")]
	v.nitro = minf(v.nitro, v.t_tank) if v.nitro > 0.0 else v.t_tank
	v.stands(HIGHER[at(t, "ride")], BIGGER[at(t, "ride")])
	dress(v, t)


## Only how it looks (also for trying something on that's not paid for).
static func dress(v: Node, t: Dictionary) -> void:
	var m: Node3D = v.model
	var kind := kind_of(v)
	if m == null or kind == "":
		return
	var c := at(t, "paint")
	var col: Color = Color(COLOURS[c]) if c >= 0 else v.came_in()
	v.paint_now(col)
	m.paint(col)
	look(m, t)
	if v.extras != null and is_instance_valid(v.extras):
		v.extras.get_parent().remove_child(v.extras)
		v.extras.queue_free()
	v.extras = things(kind, t, HIGHER[at(t, "ride")], col, m._look["finish"])
	v.add_child(v.extras)
	Art.smooth(v)
	var h: Array = HORNS[at(t, "horn")]
	if h[0] != "":
		v.horn_sound = h[0]
		v.horn_pitch = h[1]
	else:
		v.own_horn()


## The model's own part of it: finish, pattern, windows, wheels.
static func look(m: Node3D, t: Dictionary) -> void:
	var f := at(t, "finish")
	if not m.has_meta("finish"):
		m.set_meta("finish", m._look["finish"])
	m.look("finish", FINISHES[f] if f > 0 else m.get_meta("finish"))
	m.wrap(at(t, "wrap"), Color(COLOURS[at(t, "wrap2")]))
	var s: Vector4 = m._look["state"]
	if s.z > 0.03:
		m.look("state", Vector4(s.x, s.y, 0.02, s.w))      # (they've washed it)
	m.tint(DARK[at(t, "tint")])
	var big: float = BIGGER[at(t, "ride")]
	var r: Array = RIM_COLOURS[at(t, "rimcol")]
	var n: String = RIMS[at(t, "rims")]
	if n == "" and at(t, "ride") == 3:
		n = "RimMonster"
	if n != "" or big != 1.0 or not m._rim.is_empty():
		m.rims(part(n) if n != "" else null, Color(r[0]), Vector4(r[1], r[2], r[3], 0.0), big)
	m.fine = 2.0
	m.set_range(m._reach.x, m._reach.y)


static func _thing(on: Node3D, n: String, name_: String, xf: Transform3D, col := Color.WHITE, shine := Vector4(0.3, 0.32, 1.0, 0.0)) -> Node3D:
	var it: Node3D
	if part(n) != null:
		var mi := MeshInstance3D.new()
		mi.mesh = part(n)
		mi.set_meta("keep", true)
		mi.set_instance_shader_parameter("paint", col)
		mi.set_instance_shader_parameter("paint2", Color("#FF8DA6") if n == "Doughnut" else Color("#F4F1E8"))
		mi.set_instance_shader_parameter("finish", shine)
		it = mi
	else:
		it = Node3D.new()
		var p := Art.prop(n)
		it.add_child(p)
	it.name = name_
	on.add_child(it)
	it.transform = xf
	return it


## What's screwed to the outside, on a node of its own (`up`: how much higher than normal the car stands).
static func things(kind: String, t: Dictionary, up := 0.0, col := Color.WHITE, shine := Vector4(0.3, 0.32, 1.0, 0.0)) -> Node3D:
	var root := Node3D.new()
	root.name = "Extras"
	var spots: Dictionary = book().notes["spots"].get(kind, {})
	if spots.is_empty():
		return root
	var put := func(s: Array, k := 1.0) -> Transform3D:
		return Transform3D(Basis(Vector3.RIGHT, -float(s[2])) * Basis.from_scale(Vector3(k, 1, 1)), Vector3(0, s[0], s[1]))
	var wide: float = spots["tail"][3]
	if at(t, "wing") > 0:
		_thing(root, WINGS[at(t, "wing")], "Wing", put.call(spots["tail"], wide / 0.92), col, shine)
	if at(t, "hood") > 0 and spots.has("hood"):
		_thing(root, HOODS[at(t, "hood")], "Bonnet", put.call(spots["hood"], clampf(wide / 0.9, 0.9, 1.3)), col, shine)
	if at(t, "pipes") > 0:
		_thing(root, "Pipes", "Pipes", Transform3D(Basis.from_scale(Vector3(wide / 0.9, 1, 1)), Vector3(0, 0.27 if wide < 1.1 else 0.42, float(spots["end"][1]) + 0.05)))
	var o := at(t, "top")
	if o > 0:
		var w: Array = TOPS[o]
		var s: Array = spots["roof"]
		var th := _thing(root, w[0], "Top", Transform3D(Basis(Vector3.RIGHT, -float(s[2])) * Basis(Vector3.UP, deg_to_rad(w[2])) * Basis.from_scale(Vector3.ONE * float(w[1])), Vector3(0, float(s[0]) + float(w[3]), float(s[1]) - float(w[4]))))
		if o == 3:
			_thing(th, "Blades", "Blades", Transform3D(Basis(), Vector3(0, 0.49, 0)))
	var n := at(t, "neon")
	if n > 0:
		_neon(root, NEONS[n], spots, up)
	if at(t, "ride") >= 2 and Cars.KINDS.has(kind):
		_axles(root, kind, t, up)
	for g in root.find_children("*", "GeometryInstance3D", true, false):
		if g.name != "Glow":
			var far: float = 60.0 + 20.0 * Net.gfx if g.name != "Tubes" else 90.0
			(g as GeometryInstance3D).visibility_range_end = far
			(g as GeometryInstance3D).visibility_range_end_margin = 4.0
	return root


## What holds a raised one up, now that one can see it: axles, a pumpkin in the middle of each, yellow springs.
static func _axles(root: Node3D, kind: String, t: Dictionary, up: float) -> void:
	var b := CarModel.book_of(kind)
	var hub: float = float(b.notes["wr"]) * BIGGER[at(t, "ride")] - up
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var ys := SurfaceTool.new()
	ys.begin(Mesh.PRIMITIVE_TRIANGLES)
	var bar := func(on: SurfaceTool, p: Vector3, q: Vector3, r: float, sides: int) -> void:
		var c := CylinderMesh.new()
		c.top_radius = r
		c.bottom_radius = r
		c.height = p.distance_to(q)
		c.radial_segments = sides
		c.rings = 0
		var d := (q - p).normalized()
		var x := d.cross(Vector3.BACK if absf(d.z) < 0.9 else Vector3.RIGHT).normalized()
		on.append_from(c, 0, Transform3D(Basis(x, d, x.cross(d)), (p + q) * 0.5))
	for w: String in ["WheelFL", "WheelRL"]:
		var at_: Vector3 = (b.parts[b.index[w]][2] as Transform3D).origin
		var x := absf(at_.x)
		bar.call(st, Vector3(-x, hub, at_.z), Vector3(x, hub, at_.z), 0.042, 10)
		var s := SphereMesh.new()
		s.radius = 0.13
		s.height = 0.24
		s.radial_segments = 14
		s.rings = 8
		st.append_from(s, 0, Transform3D(Basis(), Vector3(0.0, hub, at_.z)))
		for sx: float in [-1.0, 1.0]:
			bar.call(st, Vector3(sx * x * 0.62, hub, at_.z), Vector3(sx * x * 0.5, hub + 0.05, at_.z * 0.45), 0.024, 6)
			bar.call(ys, Vector3(sx * x * 0.66, hub + 0.02, at_.z), Vector3(sx * x * 0.58, 0.42, at_.z + 0.03), 0.045, 9)
			bar.call(st, Vector3(sx * x * 0.67, hub, at_.z), Vector3(sx * x * 0.56, 0.52, at_.z + 0.035), 0.022, 6)
	for e: Array in [[st, Art.flat(Color("#3A3F46"), 0.5, 0.5), "Axles"], [ys, Art.flat(Color("#F2C21C"), 0.45), "Springs"]]:
		var mi := MeshInstance3D.new()
		mi.name = e[2]
		mi.mesh = (e[0] as SurfaceTool).commit()
		mi.material_override = e[1]
		root.add_child(mi)


static var _glows := {}
static var _dark := false

## Light under it: tubes along the sills, what they throw on the road, and (from Medium up) a little on everything else.
static func _neon(root: Node3D, col: String, spots: Dictionary, up: float) -> void:
	var half: float = spots["end"][3]
	var tail: float = spots["end"][1]
	var nose: float = -tail if not spots.has("hood") or absf(float(spots["hood"][1])) < tail else float(spots["hood"][1]) - 1.0
	var l := tail - nose
	if not _glows.has(col):
		var m := ShaderMaterial.new()
		m.shader = load("res://shaders/neon.gdshader")
		m.set_shader_parameter("colour", Color(col) if col != "disco" else Color.WHITE)
		m.set_shader_parameter("disco", 1.0 if col == "disco" else 0.0)
		var tube := ShaderMaterial.new()
		tube.shader = load("res://shaders/neon_tube.gdshader")
		tube.set_shader_parameter("colour", Color(col) if col != "disco" else Color.WHITE)
		tube.set_shader_parameter("disco", 1.0 if col == "disco" else 0.0)
		_glows[col] = [m, tube]
		for x: ShaderMaterial in _glows[col]:
			x.set_shader_parameter("night", 1.0 if _dark else 0.0)
	var p := PlaneMesh.new()
	p.size = Vector2(half * 2.0 + 1.9, l + 1.9)
	var g := MeshInstance3D.new()
	g.name = "Glow"
	g.mesh = p
	g.material_override = _glows[col][0]
	g.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	g.position = Vector3(0, 0.045 - up, (nose + tail) * 0.5)
	g.set_instance_shader_parameter("size", Vector2(half - 0.12, l * 0.5 - 0.25))
	g.visibility_range_end = 160.0
	root.add_child(g)
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var rod := CylinderMesh.new()
	rod.top_radius = 0.018
	rod.bottom_radius = 0.018
	rod.height = l - 1.9
	rod.radial_segments = 6
	rod.rings = 0
	var tubes := MeshInstance3D.new()
	tubes.name = "Tubes"
	var side := Basis(Vector3.RIGHT, PI * 0.5)
	for sx: float in [-1.0, 1.0]:
		st.append_from(rod, 0, Transform3D(side, Vector3(sx * (half - 0.16), 0.2, (nose + tail) * 0.5)))
	tubes.mesh = st.commit()
	tubes.material_override = _glows[col][1]
	tubes.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	root.add_child(tubes)
	if Net.gfx >= 1:
		var o := OmniLight3D.new()
		o.name = "NeonLight"
		o.light_color = Color(col) if col != "disco" else Color.WHITE
		o.light_energy = 0.0
		o.omni_range = 3.2
		o.light_specular = 0.3
		o.shadow_enabled = false
		o.distance_fade_enabled = true
		o.distance_fade_begin = 45.0
		o.distance_fade_length = 10.0
		o.position = Vector3(0, 0.14 - up, (nose + tail) * 0.5)
		root.add_child(o)


static func night(on: bool) -> void:
	_dark = on
	for k in _glows:
		for m: ShaderMaterial in _glows[k]:
			m.set_shader_parameter("night", 1.0 if on else 0.0)


## Every frame, for one that has something that moves: the key unwinds, the propeller goes round, the disco ball turns.
static func alive(v: Node, delta: float, now: float) -> void:
	var x: Node3D = v.extras
	var o := at(v.tune, "top")
	if o == 1 or o == 3 or o == 8:
		var th := x.get_node_or_null("Top") as Node3D
		if th != null:
			var it: Node3D = th.get_node_or_null("Blades") if o == 3 else th
			if it != null:
				it.rotate_object_local(Vector3.UP, delta * (minf(absf(v.speed), 30.0) * (0.28 if o == 1 else 1.7) + (0.0 if o == 1 else 0.7 if o == 8 else 0.4)))
	if at(v.tune, "neon") > 0:
		var li := x.get_node_or_null("NeonLight") as OmniLight3D
		if li != null:
			li.light_energy = 1.5 if v.world != null and v.world.get("hour") == "night" else 0.0
			if at(v.tune, "neon") == 7:
				li.light_color = Color.from_hsv(fposmod(now * 0.25, 1.0), 0.75, 1.0)


## It's been hit: what's on the roof or at the back may not be up to it (the same everywhere: it goes by the crash's seed).
static func knocked(v: Node, p: Vector3, dv: float, seed: int, vel: Vector3) -> void:
	var x: Node3D = v.extras
	if x == null or not is_instance_valid(x):
		return
	var rng := RandomNumberGenerator.new()
	rng.seed = seed + 77
	for e: Array in [["Top", 6.5, 0.0], ["Wing", 8.0, 1.0], ["Bonnet", 9.0, -1.0], ["Pipes", 6.0, 1.0]]:
		var luck := rng.randf()
		var th := x.get_node_or_null(e[0]) as Node3D
		if th == null:
			continue
		var near: float = 1.0 if e[2] == 0.0 else clampf(1.15 - absf(p.z - th.position.z) * 0.45, 0.0, 1.0)
		if dv * near > float(e[1]) * lerpf(0.85, 1.5, luck):
			var kg: float = TOPS[at(v.tune, "top")][5] if e[0] == "Top" and at(v.tune, "top") > 0 else 6.0
			var up := Vector3(rng.randf_range(-1.0, 1.0), 2.2 + 2.5 * rng.randf(), rng.randf_range(-1.0, 1.0))
			Crumple.detach(th, v.get_parent(), vel + up, kg, 50.0)
