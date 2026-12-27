## The traffic up there: airliners that come in over the sea, land, taxi past the terminal and take
## off again, a private jet, a stunt plane with its smoke over the beach, a banner towed round the
## town, a flying boat that comes down on the water, helicopters, balloons, an airship, and white
## lines high up. Where each of them is comes from the shared clock, like the cars' places in the
## street (traffic.gd); only the host decides who has to wait for the runway or go round again, who
## has been hit, and when there's a new one.
extends Node3D

const Art = preload("res://scripts/art.gd")
const Arch = preload("res://scripts/arch.gd")
const AirBody = preload("res://scripts/air_body.gd")
const Airport = preload("res://scripts/airport.gd")
const EngineSound = preload("res://scripts/engine_sound.gd")
const Folk = preload("res://scripts/folk.gd")
const Fx = preload("res://scripts/fx.gd")
const Islands = preload("res://scripts/islands.gd")
const Planes = preload("res://scripts/planes.gd")
const Rig = preload("res://scripts/plane_rig.gd")
const Way = preload("res://scripts/flightpath.gd")

const FROM := 600               # their numbers in the street begin here (street.gd: a wreck's number)
const NEW_ONE := 150.0          # seconds till there's another one for one that's gone
const RX := Airport.RX
const AX := Airport.AX
const SEA := -1.2

var world: Node
var flyers: Array = []
var _tick := 0
var _smoke: ShaderMaterial
var _hour := ""
var _trails: Array = []         # high up: [the plane, its line, from, how fast, how often, when]
var copter: Flyer = null        # the police's helicopter: it can be sent after somebody (police.gd)
static var _lamp_mat: ShaderMaterial


class Flyer extends RefCounted:
	var id := 0
	var kind := ""
	var col = null
	var legs := {}              # name -> {"way", "next", "ask" ("land", "go"), "over" (then the runway's free)}
	var home := ""              # the leg a new one starts on
	var leg := ""
	var t0 := 0.0               # when it began that leg, on the shared clock
	var then: Array = []        # [leg, when]: what the host has said comes next
	var asked := false
	var strip := ""             # the runway it uses
	var drift: Array = []       # a balloon has no way, it goes round and round: [middle, how wide, how deep, how long, when]
	var people: Array = []      # who's in it
	var body: AnimatableBody3D
	var model: Node3D
	var rig: RefCounted
	var lamps: MeshInstance3D
	var voice: Node3D
	var who: Array = []
	var beam: SpotLight3D
	var gone_till := -1.0
	var near := INF             # how far off the nearest pair of eyes is
	var was := INF
	var rolled := 0.0
	var smooth := false
	var bumped := 0
	var vel := Vector3.ZERO
	var how := Vector4.ZERO
	var free := false           # off its rounds (the police's helicopter, after somebody or on its way back):
	var after := 0              # ...whom: a mover's number
	var spot := Vector3.ZERO    # ...where it is
	var going := Vector3.ZERO   # ...how fast
	var yaw := 0.0
	var spin := 0.0             # ...how fast it's turning
	var tilt := Vector2.ZERO    # ...nose down, to the right
	var roof := 0.0             # ...the highest thing under its way
	var wall := 0.0             # ...and right in front of it
	var back := 0.0             # ...how far it's on its rounds again
	var to := Vector3.INF       # ...where they are, or were last seen
	var their := Vector3.ZERO   # ...and how fast they're going
	var aim := Vector3.INF      # ...where its lamp points


# ------------------------------------------------------------------ who flies where

func build() -> void:
	name = "AirTraffic"
	var pilot := ["ped_pilot"]
	var lap := 333.0
	var liner := _airport_legs("air_liner", lap)
	# (a third of a lap apart)
	_add("air_liner", null, liner, "far", 128.0, "main", pilot)
	_add("air_liner2", null, liner, "land", 24.0, "main", pilot)
	_add("air_bizjet", Color("#F1EEE6"), _airport_legs("air_bizjet", lap), "far", 20.0, "main", pilot)
	_add("air_light", Color("#F2C230"), _palm_legs(), "tour", 60.0, "palm", ["ped_pilot", "ped_tourist"])
	_add("air_light", Color("#D8455A"), _round(_banner_way()), "round", 20.0, "", ["ped_pilot"])
	_banner(flyers[flyers.size() - 1])
	var show := _show_way()
	_add("air_biplane", null, _round(show[0]), "round", 6.0, "", ["ped_pilot"])
	_smoke_line(show[0], show[1])
	_add("air_flyboat", null, _sea_legs(), "tour", 118.0, "sea", ["ped_pilot", "ped_tourist"])
	copter = _add("air_heli_police", null, _round(_patrol_way()), "round", 0.0, "", ["ped_police", "ped_police"])
	_add("air_heli", null, _round(_tour_way()), "round", 30.0, "", ["ped_pilot", "ped_tourist"])
	_add("air_blimp", null, _round(_blimp_way()), "round", 40.0, "", ["ped_pilot", "ped_mayor"])
	for e in [["air_balloon", [Vector3(-560.0, 88.0, 90.0), 110.0, 230.0, 1100.0, 200.0]], ["air_balloon2", [Vector3(470.0, 96.0, 470.0), 130.0, 120.0, 900.0, 0.0]],
			["air_balloon3", [Vector3(170.0, 74.0, 610.0), 210.0, 70.0, 1000.0, 420.0]], ["air_balloon2", [Vector3(-60.0, 118.0, -420.0), 120.0, 60.0, 950.0, 640.0]]]:
		var f := _add(e[0], null, {}, "", 0.0, "", ["ped_pilot", "ped_tourist"], e[1])
		f.home = "drift"
	for f: Flyer in flyers:
		_make(f)
		_put(f, 0.0)
	_high()


func _add(kind: String, col, legs: Dictionary, leg: String, into: float, strip: String, people: Array, drift: Array = []) -> Flyer:
	var f := Flyer.new()
	f.id = flyers.size()
	f.kind = kind
	f.col = col
	f.legs = legs
	f.leg = leg
	f.home = leg if legs.size() == 1 else "far" if legs.has("far") else "tour"
	f.t0 = -into
	f.strip = strip
	f.people = people
	f.drift = drift
	flyers.append(f)
	return f


## One that only ever goes round.
static func _round(w: RefCounted) -> Dictionary:
	return {"round": {"way": w, "next": "round"}}


static func _way_for(kind: String) -> RefCounted:
	var w := Way.new()
	for e in Planes.notes(kind).get("wheels", []):
		if not bool(e[5]) and absf(float(e[1])) > 0.2:
			w.pivot = maxf(0.0, e[3])
	return w


## In from the south over the sea, down on the runway, off it at the middle, along the taxiway past
## the hangars back to its southern end, and away to the north. Once round takes `lap` seconds, for
## all of them: they keep out of each other's way as long as nobody has to wait.
static func _airport_legs(kind: String, lap: float) -> Dictionary:
	var v: Array = Planes.KINDS[kind]["v"]
	var va: float = v[1] * 1.12
	var vr: float = v[1] * 1.02
	var cr: float = v[2]
	var push: float = Planes.KINDS[kind]["push"] * 0.9
	var s: float = Airport.RS
	var fz := s + 2200.0
	var mz := s + 420.0
	var y := func(z: float) -> float: return (z - 290.0) * 0.07
	var final := _way_for(kind)
	final.go([Way.pt(Vector3(RX, y.call(fz), fz), cr * 0.7, 0, 3, 0.4, 0, 0.6), Way.pt(Vector3(RX, y.call(s + 1300.0), s + 1300.0), va * 1.05, 0, 5, 0.45, 0, 1), Way.pt(Vector3(RX, y.call(mz), mz), va, 0, 5.5, 0.45, 0, 1)], -0.07, -0.07)
	var land := _way_for(kind)
	var down := s - 36.0
	var brake := va * va * 0.74 / (2.0 * 3.7)
	land.go([Way.pt(Vector3(RX, y.call(mz), mz), va, 0, 5.5, 0.45, 0, 1), Way.pt(Vector3(RX, 2.4, s), va * 0.97, 0, 6.5, 0.3, 0, 1), Way.pt(Vector3(RX, 0, down), va * 0.9, 0, 5.5, 0.15, 0, 1),
		Way.pt(Vector3(RX, 0, down - 55.0), va * 0.8, 0, 0, 0.95, 0, 1), Way.pt(Vector3(RX, 0, maxf(118.0, down - 55.0 - brake)), 9.0, 0, 0, 0.35, 0, 1), Way.pt(Vector3(RX, 0, 100), 6.5, 13, 0, 0.3, 0, 0.3),
		Way.pt(Vector3(AX, 0, 100), 6.0, 13, 0, 0.35), Way.pt(Vector3(AX - 2.6, 0, 138), 9.0, 60, 0, 0.32), Way.pt(Vector3(AX - 2.6, 0, 184), 9.0, 60, 0, 0.32), Way.pt(Vector3(AX, 0, 216), 9.0, 60, 0, 0.3),
		Way.pt(Vector3(AX, 0, 262), 7.0, 0, 0, 0.3), Way.pt(Vector3(AX, 0, 283), 0.0, 0, 0, 0.3)], -0.07)
	var off := _way_for(kind)
	var up := 284.0 - vr * vr / (2.0 * push)
	off.go([Way.pt(Vector3(AX, 0, 283), 0, 0, 0, 0.45), Way.pt(Vector3(AX, 0, 306), 4.6, 13, 0, 0.35, 0, 0.5), Way.pt(Vector3(RX, 0, 306), 4.6, 13, 0, 0.35, 0, 0.5), Way.pt(Vector3(RX, 0, 284), 0, 0, 0, 0.35, 0, 0.5)])
	off.wait(1.5, 0.4).wait(2.0, 1.0)
	off.go([Way.pt(Vector3(RX, 0, 284), 0, 0, 0, 1, 0, 0.5), Way.pt(Vector3(RX, 0, up), vr, 0, 0, 1, 0, 0.5), Way.pt(Vector3(RX, 0, up - vr), vr * 1.08, 0, 8.0, 1, 0, 0.5),
		Way.pt(Vector3(RX, 17, up - vr * 4.2), vr * 1.18, 0, 5, 1, 1, 0.4), Way.pt(Vector3(RX, 95, minf(-420.0, up - vr * 11.0)), lerpf(vr, cr, 0.4), 0, 4, 0.95, 1), Way.pt(Vector3(RX, 210, -1000), lerpf(vr, cr, 0.75), 0, 3, 0.85, 1),
		Way.pt(Vector3(RX, 300, -1700), cr, 0, 2, 0.7, 1)], INF, 0.06)
	var around := _way_for(kind)
	around.go([Way.pt(Vector3(RX, y.call(mz), mz), va, 0, 5.5, 0.6, 0, 1), Way.pt(Vector3(RX, 24, mz - va * 3.0), va, 0, 9, 1, 0, 0.8), Way.pt(Vector3(RX, 40, s), va * 1.08, 0, 8, 1, 1, 0.5),
		Way.pt(Vector3(RX, 120, -300), lerpf(va, cr, 0.4), 0, 5, 1, 1), Way.pt(Vector3(RX, 230, -1000), lerpf(va, cr, 0.8), 0, 3, 0.85, 1), Way.pt(Vector3(RX, 300, -1700), cr, 0, 2, 0.7, 1)], -0.07, 0.06)
	var far: RefCounted
	var west := -2300.0
	for twice in 2:
		# (as far out as it takes to be back in time)
		far = _way_for(kind)
		far.go([Way.pt(Vector3(RX, 300, -1700), cr, 0, 2, 0.7, 1), Way.pt(Vector3(RX, 340, -2700), cr, 700, 1, 0.65, 1), Way.pt(Vector3(west, 380, -2700), cr, 800, 1, 0.6, 1),
			Way.pt(Vector3(west, 330, 3500), cr * 0.9, 800, 1, 0.5, 1), Way.pt(Vector3(RX, 230, 3500), cr * 0.75, 650, 2, 0.4, 1, 0.3), Way.pt(Vector3(RX, y.call(fz), fz), cr * 0.7, 0, 3, 0.4, 0, 0.6)], 0.06, -0.07)
		west -= (lap - far.secs - final.secs - land.secs - off.secs) * cr * 0.45
	return {
		"far": {"way": far, "next": "final"},
		"final": {"way": final, "next": "land", "ask": "land"},
		"land": {"way": land, "next": "off", "ask": "go"},
		"off": {"way": off, "next": "far", "over": off.when(2, -320.0, 20.0)},
		"around": {"way": around, "next": "far"},
	}


## The little one from Palm Isle: a tour over the beach, the town and the harbour, down on its strip
## from the north, round at the end of it and off again.
static func _palm_legs() -> Dictionary:
	var k := "air_light"
	var x := Islands.RUNWAY_X
	var tour := _way_for(k)
	tour.go([Way.pt(Vector3(x, 46, -520), 26, 0, 4, 0.9), Way.pt(Vector3(x, 62, -396), 30, 110, 2, 0.75), Way.pt(Vector3(-130, 68, -262), 32, 120, 1, 0.7), Way.pt(Vector3(110, 74, -214), 32, 180, 1, 0.7),
		Way.pt(Vector3(236, 78, -20), 32, 150, 1, 0.7), Way.pt(Vector3(196, 80, 268), 32, 150, 1, 0.7), Way.pt(Vector3(20, 88, 420), 32, 170, 1, 0.75), Way.pt(Vector3(-330, 128, 640), 33, 200, 2, 0.85),
		Way.pt(Vector3(-980, 150, 560), 35, 260, 1, 0.7), Way.pt(Vector3(-1000, 140, -900), 35, 300, 1, 0.65), Way.pt(Vector3(-760, 120, -1960), 32, 260, 1, 0.5), Way.pt(Vector3(x, 82, -1960), 27, 190, 1, 0.4, 0, 0.4),
		Way.pt(Vector3(x, 60, -1640), 24, 0, 2, 0.35, 0, 0.7)], 0.13, -0.075)
	var final := _way_for(k)
	final.go([Way.pt(Vector3(x, 60, -1640), 24, 0, 2, 0.35, 0, 0.7), Way.pt(Vector3(x, 18.5, -1086), 21, 0, 4, 0.4, 0, 1)], -0.075, -0.075)
	var land := _way_for(k)
	land.go([Way.pt(Vector3(x, 18.5, -1086), 21, 0, 4, 0.4, 0, 1), Way.pt(Vector3(x, 5.0, -905), 20, 0, 5, 0.3, 0, 1), Way.pt(Vector3(x, 0, -838), 17.5, 0, 6, 0.05, 0, 1), Way.pt(Vector3(x, 0, -812), 14, 0, 0, 0.1, 0, 1),
		Way.pt(Vector3(x, 0, -762), 5, 0, 0, 0.3, 0, 0.3), Way.pt(Vector3(x, 0, -754), 3.4, 6.4, 0, 0.35), Way.pt(Vector3(x + 12.8, 0, -754), 3.4, 6.4, 0, 0.35), Way.pt(Vector3(x + 12.8, 0, -780), 5, 12, 0, 0.35),
		Way.pt(Vector3(x + 9.0, 0, -850), 5, 30, 0, 0.35), Way.pt(Vector3(x + 9.0, 0, -872), 3.2, 4.5, 0, 0.35), Way.pt(Vector3(x, 0, -872), 3.2, 4.5, 0, 0.35), Way.pt(Vector3(x, 0, -862), 0, 0, 0, 0.32)], -0.075).wait(9.0, 0.3)
	var off := _way_for(k)
	off.go([Way.pt(Vector3(x, 0, -862), 0, 0, 0, 1, 0, 0.4), Way.pt(Vector3(x, 0, -810), 19.5, 0, 0, 1, 0, 0.4), Way.pt(Vector3(x, 0, -794), 21, 0, 7, 1, 0, 0.4), Way.pt(Vector3(x, 9, -720), 23, 0, 5, 1, 0, 0.2), Way.pt(Vector3(x, 46, -520), 26, 0, 4, 0.9)], INF, 0.13)
	var around := _way_for(k)
	around.go([Way.pt(Vector3(x, 18.5, -1086), 21, 0, 4, 0.7, 0, 1), Way.pt(Vector3(x, 22, -860), 23, 0, 7, 1, 0, 0.5), Way.pt(Vector3(x, 46, -520), 26, 0, 4, 0.9)], -0.075, 0.13)
	return {"tour": {"way": tour, "next": "final"}, "final": {"way": final, "next": "land", "ask": "land"}, "land": {"way": land, "next": "off", "ask": "go"},
		"off": {"way": off, "next": "tour", "over": 14.0}, "around": {"way": around, "next": "tour"}}


## The flying boat: comes down on the water off the beach, has a look at the bathers, and off again
## round Crate Island and the Cove.
static func _sea_legs() -> Dictionary:
	var k := "air_flyboat"
	var w := Way.new()
	var y: float = SEA - float(Planes.notes(k).get("floats", 0.86))
	var tour := Way.new()
	tour.go([Way.pt(Vector3(-190, 62, -372), 30, 0, 3, 0.9, 1), Way.pt(Vector3(-560, 96, -372), 33, 190, 2, 0.8, 1), Way.pt(Vector3(-590, 110, -60), 34, 160, 1, 0.7, 1), Way.pt(Vector3(-760, 120, 560), 34, 260, 1, 0.7, 1),
		Way.pt(Vector3(-420, 120, 1130), 34, 260, 1, 0.7, 1), Way.pt(Vector3(250, 86, 1090), 34, 260, 1, 0.65, 1), Way.pt(Vector3(470, 80, 640), 34, 240, 1, 0.65, 1), Way.pt(Vector3(930, 84, 420), 34, 200, 1, 0.65, 1),
		Way.pt(Vector3(960, 80, -210), 33, 200, 1, 0.6, 1), Way.pt(Vector3(820, 62, -372), 30, 150, 1, 0.5, 1, 0.3), Way.pt(Vector3(640, 46, -372), 27, 0, 2, 0.4, 1, 0.6)], 0.15, -0.12)
	var final := Way.new()
	final.go([Way.pt(Vector3(640, 46, -372), 27, 0, 2, 0.4, 1, 0.6), Way.pt(Vector3(430, 20, -372), 24, 0, 4, 0.4, 1, 1)], -0.12, -0.13)
	w.go([Way.pt(Vector3(430, 20, -372), 24, 0, 4, 0.4, 1, 1), Way.pt(Vector3(300, 1.0, -372), 21.5, 0, 6, 0.25, 1, 1), Way.pt(Vector3(268, y + 0.3, -372), 19.5, 0, 4, 0.1, 1, 1), Way.pt(Vector3(190, y, -372), 7, 0, 1.5, 0.15, 1, 0.6),
		Way.pt(Vector3(130, y, -366), 4.6, 40, 0, 0.3, 1), Way.pt(Vector3(92, y, -290), 4.6, 26, 0, 0.3, 1), Way.pt(Vector3(60, y, -262), 3.4, 16, 0, 0.3, 1), Way.pt(Vector3(26, y, -262), 0, 0, 0, 0.28, 1)], -0.13).wait(16.0, 0.26)
	w.go([Way.pt(Vector3(26, y, -262), 0, 0, 0, 0.4, 1), Way.pt(Vector3(-24, y, -262), 5, 24, 0, 0.35, 1), Way.pt(Vector3(-24, y, -318), 5, 20, 0, 0.35, 1), Way.pt(Vector3(20, y, -345), 5, 18, 0, 0.35, 1),
		Way.pt(Vector3(62, y, -345), 4.5, 13, 0, 0.35, 1), Way.pt(Vector3(62, y, -372), 4.5, 13, 0, 0.35, 1), Way.pt(Vector3(40, y, -372), 0, 0, 0, 0.4, 1)])
	var off := Way.new()
	off.go([Way.pt(Vector3(40, y, -372), 0, 0, 3, 1, 1, 0.5), Way.pt(Vector3(-20, y + 0.25, -372), 18, 0, 3, 1, 1, 0.5), Way.pt(Vector3(-52, y + 0.4, -372), 22.5, 0, 6, 1, 1, 0.5), Way.pt(Vector3(-110, 14, -372), 25, 0, 6, 1, 1, 0.4),
		Way.pt(Vector3(-190, 62, -372), 30, 0, 3, 0.9, 1)], 0.0, 0.15)
	var around := Way.new()
	around.go([Way.pt(Vector3(430, 20, -372), 24, 0, 4, 0.6, 1, 1), Way.pt(Vector3(200, 34, -372), 26, 0, 6, 1, 1, 0.4), Way.pt(Vector3(-190, 62, -372), 30, 0, 3, 0.9, 1)], -0.13, 0.15)
	return {"tour": {"way": tour, "next": "final"}, "final": {"way": final, "next": "land", "ask": "land"}, "land": {"way": w, "next": "off", "ask": "go"},
		"off": {"way": off, "next": "tour", "over": 10.0}, "around": {"way": around, "next": "tour"}}


## Round the town with a banner.
static func _banner_way() -> RefCounted:
	var w := Way.new()
	var a := Way.pt(Vector3(120, 66, -232), 21, 0, 2, 0.7)
	return w.go([a, Way.pt(Vector3(420, 68, -232), 21, 110, 2, 0.7), Way.pt(Vector3(420, 72, 218), 21, 110, 2, 0.7), Way.pt(Vector3(-124, 72, 218), 21, 100, 2, 0.7), Way.pt(Vector3(-124, 66, -232), 21, 100, 2, 0.7), a])


## The stunt plane's show over the sea: [its way, when it smokes].
static func _show_way() -> Array:
	var w := Way.new()
	var a := Way.pt(Vector3(-60, 78, -470), 33, 0, 0, 0.9)
	w.steepest = 1.25
	w.lean = 1.0
	w.go([a, Way.pt(Vector3(300, 80, -470), 34, 0, 0, 0.9), Way.pt(Vector3(400, 118, -470), 30, 58, 0, 1.0), Way.pt(Vector3(400, 122, -590), 30, 58, 0, 0.8), Way.pt(Vector3(280, 84, -590), 34, 0, 0, 0.7),
		Way.pt(Vector3(-140, 78, -590), 35, 0, 0, 0.9), Way.pt(Vector3(-240, 112, -590), 30, 58, 0, 1.0), Way.pt(Vector3(-240, 116, -470), 30, 58, 0, 0.8), Way.pt(Vector3(-130, 78, -470), 34, 0, 0, 0.8), a])
	var smokes: Array = []
	# (backwards: every loop makes what comes after it later)
	var t3 := w.when(0, 60.0, w.when(2, -589.0, 8.0))
	var t2 := w.when(0, 130.0)
	w.roll(w.when(0, 200.0, w.when(2, -589.0, 8.0)), 2.6)
	w.roll(w.when(0, -20.0), 2.2)
	w.roll(w.when(0, 230.0), 2.2, -1.0)
	var l3 := w.loop(t3, 27.0)
	var l2 := w.loop(t2, 34.0)
	smokes.append([w.when(0, -20.0) - 1.5, t2 + l2 + 6.0])
	smokes.append([t3 + l2 - 7.0, t3 + l2 + l3 + 7.0])
	return [w, smokes]


## The police: along the streets, low, standing still over a crossing now and then.
static func _patrol_way() -> RefCounted:
	var w := Way.new()
	var a := Vector3(-54, 64, -10)
	w.go([Way.pt(a, 0, 0, 0, 0.8), Way.pt(a + Vector3(0, 0, 40), 13, 0, -5, 0.8), Way.pt(Vector3(-54, 62, 217), 15, 60, -5, 0.8), Way.pt(Vector3(60, 60, 217), 12, 0, -4, 0.8), Way.pt(Vector3(120, 60, 217), 0, 0, 5, 0.8)])
	w.wait(9.0, 0.8)
	w.go([Way.pt(Vector3(120, 60, 217), 0, 0, 0, 0.8), Way.pt(Vector3(150, 60, 217), 12, 0, -5, 0.8), Way.pt(Vector3(226, 62, 217), 15, 50, -5, 0.8), Way.pt(Vector3(226, 64, 0), 15, 60, -5, 0.8), Way.pt(Vector3(110, 66, -118), 15, 60, -5, 0.8),
		Way.pt(Vector3(20, 66, -118), 12, 0, -4, 0.8), Way.pt(Vector3(-30, 66, -118), 0, 0, 5, 0.8)])
	w.wait(8.0, 0.8)
	return w.go([Way.pt(Vector3(-30, 66, -118), 0, 0, 0, 0.8), Way.pt(Vector3(-70, 66, -118), 12, 0, -5, 0.8), Way.pt(Vector3(-166, 66, -118), 14, 50, -5, 0.8), Way.pt(Vector3(-166, 64, 40), 14, 40, -5, 0.8), Way.pt(Vector3(-110, 64, 84), 12, 30, -4, 0.8),
		Way.pt(Vector3(-54, 64, 60), 9, 22, -3, 0.8), Way.pt(a + Vector3(0, 0, -34), 7, 9, -2, 0.8), Way.pt(a + Vector3(-22, 0, -44), 6, 9, -2, 0.8), Way.pt(a + Vector3(-22, 0, -22), 5, 9, 0, 0.8), Way.pt(a + Vector3(0, 0, -22), 5, 9, 1, 0.8), Way.pt(a, 0, 0, 0, 0.8)])


## Round the islands with a load of tourists, a stop at everything worth a picture.
static func _tour_way() -> RefCounted:
	var w := Way.new()
	var a := Vector3(140, 44, -250)
	w.go([Way.pt(a, 0, 0, 0, 0.8), Way.pt(a + Vector3(80, 4, 0), 20, 0, -7, 0.85), Way.pt(Vector3(560, 58, -230), 32, 200, -7, 0.9), Way.pt(Vector3(900, 62, -60), 30, 160, -6, 0.9), Way.pt(Vector3(890, 58, 200), 26, 0, -4, 0.85), Way.pt(Vector3(880, 56, 300), 0, 0, 7, 0.8)])
	w.wait(6.0, 0.8)
	w.go([Way.pt(Vector3(880, 56, 300), 0, 0, 0, 0.8), Way.pt(Vector3(872, 56, 380), 18, 0, -7, 0.85), Way.pt(Vector3(780, 60, 640), 32, 220, -7, 0.9), Way.pt(Vector3(420, 58, 800), 28, 200, -6, 0.9), Way.pt(Vector3(250, 52, 740), 0, 0, 7, 0.8)])
	w.wait(6.0, 0.8)
	w.go([Way.pt(Vector3(250, 52, 740), 0, 0, 0, 0.8), Way.pt(Vector3(180, 54, 715), 18, 0, -7, 0.85), Way.pt(Vector3(-190, 60, 580), 30, 160, -7, 0.9), Way.pt(Vector3(-300, 124, 470), 31, 150, -5, 0.95), Way.pt(Vector3(-520, 118, 300), 32, 150, -6, 0.9),
		Way.pt(Vector3(-540, 76, -300), 34, 200, -7, 0.85), Way.pt(Vector3(-480, 58, -560), 28, 160, -5, 0.85), Way.pt(Vector3(-468, 54, -700), 0, 0, 7, 0.8)])
	w.wait(6.0, 0.8)
	return w.go([Way.pt(Vector3(-468, 54, -700), 0, 0, 0, 0.8), Way.pt(Vector3(-464, 54, -780), 18, 0, -7, 0.85), Way.pt(Vector3(-440, 56, -960), 24, 90, -5, 0.85), Way.pt(Vector3(-160, 56, -970), 26, 100, -6, 0.85), Way.pt(Vector3(-40, 58, -760), 30, 130, -6, 0.9),
		Way.pt(Vector3(-30, 52, -330), 26, 100, -5, 0.85), Way.pt(Vector3(60, 46, -250), 14, 60, 3, 0.8), Way.pt(a, 0, 0, 0, 0.8)], INF, 0.0)


## The airship: round and round, over the roofs.
static func _blimp_way() -> RefCounted:
	var w := Way.new()
	w.lean = 0.5
	var a := Way.pt(Vector3(40, 88, -70), 9, 0, 1, 0.6)
	return w.go([a, Way.pt(Vector3(236, 90, -70), 9, 95, 1, 0.6), Way.pt(Vector3(236, 86, 268), 9, 95, 1, 0.6), Way.pt(Vector3(-118, 86, 268), 9, 95, 1, 0.6), Way.pt(Vector3(-118, 90, -70), 9, 95, 1, 0.6), a])


# ------------------------------------------------------------------ what they're made of

func _make(f: Flyer) -> void:
	var b := AnimatableBody3D.new()
	b.name = "Fly%d_%s" % [f.id, f.kind]
	b.sync_to_physics = false
	b.collision_layer = 0
	b.collision_mask = 0
	b.set_meta("flyer", f.id)
	b.set_meta("fixed", true)
	Planes.shapes(b, f.kind)
	var m := Planes.proxy(f.kind, f.col, true)
	b.add_child(m)
	add_child(b)
	f.body = b
	f.model = m
	f.rig = Rig.new(m)
	f.smooth = false
	f.was = INF
	f.near = INF
	if f.drift.is_empty():
		f.lamps = _lamps_of(f.kind)
		f.lamps.set_instance_shader_parameter("turn", fposmod(f.id * 0.37, 1.0))
		b.add_child(f.lamps)
	b.physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	if f.kind == "air_heli_police":
		var l := SpotLight3D.new()
		l.light_color = Color(0.86, 0.93, 1.0)
		l.light_energy = 26.0
		l.spot_range = 130.0
		l.spot_angle = 6.5
		l.spot_angle_attenuation = 0.5
		l.shadow_enabled = false
		l.position = Vector3(0, 0.3, -1.5)
		l.visible = false
		b.add_child(l)
		f.beam = l
		# (and what you see of it on its way down)
		var c := CylinderMesh.new()
		c.top_radius = 0.12
		c.bottom_radius = 8.4
		c.height = 74.0
		c.radial_segments = 28
		c.rings = 1
		c.cap_top = false
		c.cap_bottom = false
		var mi := MeshInstance3D.new()
		mi.name = "Beam"
		mi.mesh = c
		var bm := ShaderMaterial.new()
		bm.shader = load("res://shaders/beam.gdshader")
		mi.material_override = bm
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		mi.transform = Transform3D(Basis(Vector3.RIGHT, PI / 2), Vector3(0, 0, -37.0))
		l.add_child(mi)


## Every lamp it has as one mesh (navlight.gdshader), where its wing tips and its tail are.
func _lamps_of(kind: String) -> MeshInstance3D:
	if _lamp_mat == null:
		_lamp_mat = ShaderMaterial.new()
		_lamp_mat.shader = load("res://shaders/navlight.gdshader")
		Arch.wakes(_lamp_mat)
	var n := Planes.notes(kind)
	var tip := Vector3.ZERO
	var tail := Vector3(0, 0, -100)
	var top := Vector3.ZERO
	for s in n["shapes"]:
		var out := absf(float(s[0])) + float(s[3]) * 0.5
		if out > tip.x:
			tip = Vector3(out, s[1], s[2])
		var back := float(s[2]) + float(s[5]) * 0.5
		if absf(float(s[0])) < 0.1 and back > tail.z:
			tail = Vector3(0, float(s[1]) + 0.2, back)
		var high := float(s[1]) + float(s[4]) * 0.5
		if absf(float(s[0])) < 0.1 and high > top.y and float(s[3]) > 0.4:
			top = Vector3(0, high, s[2])
	var list: Array = [[Vector3(-tip.x, tip.y, tip.z), Color(1.0, 0.08, 0.05), 0.0, 0.0], [tip, Color(0.05, 1.0, 0.25), 0.0, 0.0], [tail, Color(1, 1, 1), 1.0, 0.0],
		[top + Vector3(0, 0.15, 0), Color(1.0, 0.1, 0.05), 2.0, 0.0], [Vector3(0, 0.4, top.z), Color(1.0, 0.1, 0.05), 2.0, 0.5]]
	for e in n.get("beams", []):
		list.append([Vector3(e[0], e[1], float(e[2]) - 0.3), Color(1.0, 0.96, 0.86), 3.0, 0.0])
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for e in list:
		for c in [Vector2(0, 0), Vector2(1, 0), Vector2(1, 1), Vector2(0, 0), Vector2(1, 1), Vector2(0, 1)]:
			st.set_normal(Vector3(0, -0.06, -1).normalized())
			st.set_color(e[1])
			st.set_uv(c)
			st.set_uv2(Vector2(e[2], e[3]))
			st.add_vertex(e[0])
	var mi := MeshInstance3D.new()
	mi.name = "Lamps"
	mi.mesh = st.commit()
	mi.material_override = _lamp_mat
	mi.custom_aabb = AABB(Vector3(-1, 0, -1) * 0.6 * maxf(float(n["l"]), float(n["w"])) - Vector3(8, 8, 8), Vector3(1.2 * maxf(float(n["l"]), float(n["w"])) + 16.0, float(n["roof"]) + 16.0, 1.2 * maxf(float(n["l"]), float(n["w"])) + 16.0))
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	mi.set_meta("no_dent", true)
	return mi


## The strip of cloth, and what it hangs on.
func _banner(f: Flyer) -> void:
	f.legs["round"]["tows"] = true


func _tow(b: Node3D) -> void:
	var mat := ShaderMaterial.new()
	mat.shader = load("res://shaders/banner.gdshader")
	mat.set_shader_parameter("words", load("res://assets/textures/banner.png"))
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var long := 30.0
	var high := 2.6
	for i in 48:
		for c in [Vector2(0, 0), Vector2(1, 1), Vector2(1, 0), Vector2(0, 0), Vector2(0, 1), Vector2(1, 1)]:
			var u: float = (i + c.x) / 48.0
			st.set_uv(Vector2(u, c.y))
			st.set_normal(Vector3(1, 0, 0))
			st.add_vertex(Vector3(0, high * (0.5 - c.y), u * long))
	var mi := MeshInstance3D.new()
	mi.name = "Banner"
	mi.mesh = st.commit()
	mi.material_override = mat
	mi.position = Vector3(0, 0.6, 17.0)
	mi.custom_aabb = AABB(Vector3(-3, -4, -2), Vector3(6, 8, 36))
	mi.visibility_range_end = 1500.0
	b.add_child(mi)
	Art.mesh_box(b, Vector3(0, 1.1, 10.7), Vector3(0.03, 0.03, 12.6), Art.flat(Color("#2A2A2E"), 0.9))
	Art.mesh_box(b, Vector3(0, 0.6, 17.0), Vector3(0.07, 2.7, 0.07), Art.flat(Color("#C9CDD4"), 0.4, 0.6))


## Its smoke: a puff every two metres of where it lets some out.
func _smoke_line(w: RefCounted, when: Array) -> void:
	_smoke = ShaderMaterial.new()
	_smoke.shader = load("res://shaders/skysmoke.gdshader")
	_smoke.set_shader_parameter("lumps", load("res://assets/textures/puff.png"))
	var at: Array = []
	var gap: float = 1.9 * [1.6, 1.25, 1.0, 1.0][Net.gfx]
	for e in when:
		var t: float = e[0]
		while t < float(e[1]):
			var xf: Transform3D = w.at(t)
			at.append([xf * Vector3(0, 0.9, 3.6), t])
			t += gap / maxf(w.how(t).x, 10.0)
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.use_custom_data = true
	var quad := QuadMesh.new()
	quad.size = Vector2(1, 1)
	mm.mesh = quad
	mm.instance_count = at.size()
	for i in at.size():
		mm.set_instance_transform(i, Transform3D(Basis(), at[i][0]))
		mm.set_instance_custom_data(i, Color(at[i][1], fposmod(i * 0.618034, 1.0), 0, 0))
	var mi := MultiMeshInstance3D.new()
	mi.name = "Smoke"
	mi.multimesh = mm
	mi.material_override = _smoke
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(mi)


## Three airliners miles up, each at the end of a white line.
func _high() -> void:
	for e in [[Vector3(-9000, 2700, -5200), Vector3(9500, 2700, -1200), 235.0, 210.0, 150.0], [Vector3(6800, 3100, 9000), Vector3(-5200, 3100, -9000), 225.0, 260.0, 90.0], [Vector3(-8000, 2400, 6400), Vector3(9000, 2400, 4200), 240.0, 320.0, 10.0]]:
		var a: Vector3 = e[0]
		var b: Vector3 = e[1]
		var d := (b - a).normalized()
		var l := a.distance_to(b)
		var mat := ShaderMaterial.new()
		mat.shader = load("res://shaders/contrail.gdshader")
		mat.set_shader_parameter("lumps", load("res://assets/textures/puff.png"))
		var st := SurfaceTool.new()
		st.begin(Mesh.PRIMITIVE_TRIANGLES)
		var n := 90
		for i in n:
			for c in [Vector2(0, 0), Vector2(1, 0), Vector2(1, 1), Vector2(0, 0), Vector2(1, 1), Vector2(0, 1)]:
				var s: float = l * (i + c.y) / n
				st.set_normal(d)
				st.set_uv(Vector2(c.x, s / 260.0))
				st.set_uv2(Vector2(s / float(e[2]), 0))
				st.add_vertex(a + d * s)
		var line := MeshInstance3D.new()
		line.name = "Contrail"
		line.mesh = st.commit()
		line.material_override = mat
		line.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		add_child(line)
		var p := MeshInstance3D.new()
		p.name = "High"
		p.mesh = Planes.book("air_liner").far
		p.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		p.transform = Transform3D(Basis.looking_at(d), a)
		add_child(p)
		_trails.append([p, mat, a, d, float(e[2]), float(e[3]), float(e[4]), l])


# ------------------------------------------------------------------ the clock

func _physics_process(delta: float) -> void:
	var t0 := Time.get_ticks_usec()
	_do_physics_process(delta)
	Net.slow(t0, "air tick", 6.0)


func _do_physics_process(delta: float) -> void:
	if world == null:
		return
	_tick += 1
	var now: float = world.time
	var host: bool = world.multiplayer.is_server()
	var eyes := PackedVector3Array()
	for id in world.players:
		eyes.append((world.players[id] as Node3D).global_position)
	var cam := get_viewport().get_camera_3d()
	if cam != null:
		eyes.append(cam.global_position)
	for f: Flyer in flyers:
		if f.body == null:
			if host and now > f.gone_till:
				world._event_all("air", [f.id, f.home, now])
			continue
		_advance(f, now, host)
		if f.near > 2400.0 and (_tick + f.id) % 4 != 0:
			continue
		var at := f.body.global_position
		f.near = INF
		for e in eyes:
			f.near = minf(f.near, e.distance_to(at))
		_put(f, now, delta)
		if host and (_tick + f.id) % 2 == 0:
			_meets(f, delta * 2.0)
	if _hour != world.hour:
		_hour = world.hour
		for e in _trails:
			(e[1] as ShaderMaterial).set_shader_parameter("tint", {"night": Color(0.42, 0.5, 0.72, 0.3), "gold": Color(1.0, 0.8, 0.62, 0.85)}.get(_hour, Color(1, 1, 1, 0.9)))
	for e in _trails:
		var t := fposmod(now + float(e[6]), float(e[5]))
		(e[1] as ShaderMaterial).set_shader_parameter("now", t)
		(e[0] as Node3D).visible = t * float(e[4]) < float(e[7])
		(e[0] as Node3D).position = (e[2] as Vector3) + (e[3] as Vector3) * t * float(e[4])


## What leg it's on by now.
func _advance(f: Flyer, now: float, host: bool) -> void:
	if f.legs.is_empty():
		return
	for guard in 60:
		if not f.then.is_empty() and now >= float(f.then[1]):
			f.leg = f.then[0]
			f.t0 = f.then[1]
			f.then = []
			f.asked = false
			continue
		var leg: Dictionary = f.legs[f.leg]
		var secs: float = leg["way"].secs
		var left := f.t0 + secs - now
		var ask: String = leg.get("ask", "")
		if ask == "land" and host and left < 1.0 and not f.asked:
			f.asked = true
			if not free_for(f, false):
				world._event_all("air", [f.id, "around", f.t0 + secs])
				if _movers_there(f.strip):
					world.dispatch("air_around", 90.0)
				continue
		if left > 0.0:
			return
		if ask == "go":
			# it waits at the end of the runway till it may
			if host and (left < -400.0 or ((_tick + f.id * 7) % 20 == 0 and free_for(f, true))):
				world._event_all("air", [f.id, leg["next"], now])
				continue
			return
		f.t0 += secs
		f.leg = leg["next"]
		f.asked = false


## Every peer: the host says that flyer `id` begins `leg` at `when`. (One that was gone is back.)
func told(id: int, leg: String, when: float) -> void:
	var f: Flyer = flyers[id]
	if f.body == null:
		_make(f)
		f.then = []
		f.t0 = when
		f.leg = leg if f.legs.has(leg) else ""
		_put(f, when)
		return
	if f.legs.has(leg):
		f.then = [leg, when]


## Host: somebody has joined: this is how things stand. [[id, leg, since], ...]
func news() -> Array:
	var out: Array = []
	for f: Flyer in flyers:
		if f.body != null and not f.legs.is_empty():
			out.append([f.id, f.leg, f.t0])
	return out


const STRIPS := {"main": [Airport.RX, 22.0, Airport.RN - 30.0, Airport.RS + 70.0], "palm": [Islands.RUNWAY_X, 20.0, -930.0, -500.0]}

## Host: may it land (or, `go`, roll out and take off)?
func free_for(f: Flyer, go: bool) -> bool:
	for o: Flyer in flyers:
		if o == f or o.strip != f.strip or o.body == null:
			continue
		if o.leg == "land" or o.leg == "off" and world.time - o.t0 < float(o.legs["off"]["over"]):
			return false
		if go and (o.leg == "final" and o.legs["final"]["way"].secs - (world.time - o.t0) < 24.0):
			return false
	if f.strip == "sea":
		for v in world.vehicles:
			if v != null and (v.global_position - Vector3(120, 0, -350)).length() < 320.0 and v.global_position.z < -215.0 and v.global_position.y < 25.0:
				return false
		return true
	if _movers_there(f.strip):
		return false
	# (wrecks lying about on it)
	var s: Array = STRIPS[f.strip]
	for b in get_tree().get_nodes_in_group("planes"):
		if b is AirBody and _on_strip((b as Node3D).global_position, s, 6.0):
			return false
	if go:
		# somebody of ours is coming in to land
		for v in world.vehicles:
			if v != null and v.kind == "plane" and v.global_position.y > 3.0 and v.global_position.y < 110.0 and absf(v.global_position.x - float(s[0])) < 90.0 \
					and v.global_position.z > float(s[2]) - 700.0 and v.global_position.z < float(s[3]) + 700.0 and v.linear_velocity.y < 0.5:
				return false
	return true


static func _on_strip(p: Vector3, s: Array, high: float) -> bool:
	return absf(p.x - float(s[0])) < float(s[1]) and p.z > float(s[2]) and p.z < float(s[3]) and p.y < high


## Somebody of the movers' (or what they've driven there) on the runway?
func _movers_there(strip: String) -> bool:
	if not STRIPS.has(strip):
		return false
	var s: Array = STRIPS[strip]
	for v in world.vehicles:
		if v != null and is_instance_valid(v) and _on_strip(v.global_position, s, 24.0):
			return true
	for id in world.players:
		if world.players[id].seat < 0 and _on_strip(world.players[id].global_position, s, 6.0):
			return true
	return false


# ------------------------------------------------------------------ where it is and how it lies

func _put(f: Flyer, now: float, delta := 0.0) -> void:
	var xf: Transform3D
	if f.legs.is_empty():
		# a balloon: round and round where the wind takes it, up a little, down a little
		var d := f.drift
		var a := (now + float(d[4])) / float(d[3]) * TAU
		var c: Vector3 = d[0]
		xf = Transform3D(Basis(Vector3.UP, a * 2.3 + f.id), c + Vector3(cos(a) * float(d[1]) + sin(a * 3.0) * 14.0, sin(a * 5.0) * 13.0 + sin(a * 2.0) * 9.0, sin(a) * float(d[2])))
		f.how = Vector4(2.0, 0.0, 0.0, 0.0)
	elif f.free:
		xf = _hunt(f, now, delta)
	else:
		var w: RefCounted = f.legs[f.leg]["way"]
		var t := now - f.t0
		xf = w.at(t)
		f.how = w.how(t)
		if xf.origin.y > 6.0:
			# (the air isn't a rail)
			xf.origin += Vector3(sin(now * 0.7 + f.id) * 0.35, sin(now * 0.9 + f.id * 2.0) * 0.45, 0.0)
			xf.basis = xf.basis * Basis(Vector3.BACK, sin(now * 0.8 + f.id * 1.7) * 0.02)
		elif xf.origin.y < SEA:
			xf.origin.y += sin(now * 1.3 + f.id) * 0.06
			xf.basis = xf.basis * Basis(Vector3.BACK, sin(now * 1.1) * 0.02) * Basis(Vector3.RIGHT, sin(now * 0.9) * 0.012)
	if delta > 0.0:
		f.vel = (xf.origin - f.body.global_position) / delta if f.near < 2400.0 and f.was < 2400.0 else f.vel
		if f.vel.length() > 200.0:
			f.vel = Vector3.ZERO
	var close := f.near < 900.0
	if close != f.smooth:
		f.smooth = close
		f.body.global_transform = xf
		if close:
			Art.smooth(f.body)
		else:
			f.body.physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	f.body.global_transform = xf
	f.body.collision_layer = 1 if f.near < 140.0 else 0
	f.was = f.near


# ------------------------------------------------------------------ the police's helicopter, after somebody

const FLAT_OUT := 42.0          # m/s

## Every peer: it's after mover `id` from now on (0: that was that, back to its rounds). Everybody works out for themselves
## where it is: it's drawn to the same place everywhere.
func hunt(id: int) -> void:
	var f := copter
	if f == null or f.body == null:
		return
	f.after = id
	f.back = 0.0
	if id <= 0 or f.free:
		return
	var xf := f.body.global_transform
	f.free = true
	f.spot = xf.origin
	f.going = f.vel.limit_length(FLAT_OUT)
	f.yaw = atan2(xf.basis.z.x, xf.basis.z.z)
	f.spin = 0.0
	f.tilt = Vector2.ZERO
	f.roof = 40.0
	f.wall = 0.0
	f.to = Vector3.INF
	f.their = Vector3.ZERO
	f.aim = Vector3.INF


## Is it still after somebody?
func hunting() -> bool:
	return copter != null and copter.body != null and copter.free and copter.after > 0


## Where it is now: over whoever it's after, slowly round them, above whatever's in the way.
func _hunt(f: Flyer, now: float, dt: float) -> Transform3D:
	var home := Transform3D()
	var goal: Vector3
	var want: Vector3
	if f.after > 0:
		_whereabouts(f, dt)
		var lost := _lost(f)
		var a := now * 0.17
		goal = f.to + Vector3(cos(a), 0, sin(a)) * (12.0 if lost else 21.0) + f.their * 0.9
		want = f.their + (goal - f.spot) * 0.9
	else:
		var w: RefCounted = f.legs[f.leg]["way"]
		home = w.at(now - f.t0)
		goal = home.origin
		want = w.vel(now - f.t0) + (goal - f.spot) * 0.6
	want.y = 0.0
	want = want.limit_length(FLAT_OUT if f.after > 0 else 30.0)
	if (_tick + f.id) % 5 == 0 or f.roof == 40.0:
		_roofs(f, goal)
	var high := maxf(f.to.y + 27.0 if f.after > 0 else goal.y, f.roof + 11.0)
	want = want.limit_length(f.wall)       # (over the roofs first)
	want.y = clampf((high - f.spot.y) * 1.1, -8.0, 13.0)
	var was := f.going
	f.going = f.going.move_toward(want, 13.0 * dt)
	f.spot += f.going * dt
	# nose to them, or along with the speed
	var to := goal - f.spot if f.after <= 0 else f.to - f.spot
	var fast := Vector2(f.going.x, f.going.z).length()
	var look := f.going if fast > 13.0 or Vector2(to.x, to.z).length() > 70.0 else to
	var round_ := angle_difference(f.yaw, atan2(-look.x, -look.z)) if Vector2(look.x, look.z).length() > 1.0 else 0.0
	f.spin = move_toward(f.spin, clampf(round_ * 1.6, -1.5, 1.5), dt * 2.6)
	f.yaw += f.spin * dt
	# and it leans the way it's being pulled
	var acc := (f.going - was) / maxf(dt, 0.001)
	var ahead := Vector3(-sin(f.yaw), 0, -cos(f.yaw))
	var right := Vector3(cos(f.yaw), 0, -sin(f.yaw))
	var lean := Vector2(acc.dot(ahead) * 0.03 + f.going.dot(ahead) * 0.0075, acc.dot(right) * 0.03 + f.going.dot(right) * 0.0075)
	f.tilt = f.tilt.lerp(lean.clamp(Vector2(-0.4, -0.4), Vector2(0.4, 0.4)), 1.0 - exp(-dt * 2.6))
	f.how = Vector4(fast, 0.85, 0.0, 0.0)
	var xf := Transform3D(Basis(Vector3.UP, f.yaw) * Basis(Vector3.RIGHT, -f.tilt.x) * Basis(Vector3.BACK, -f.tilt.y), f.spot + Vector3(sin(now * 0.7) * 0.4, sin(now * 0.9) * 0.5, 0.0))
	if f.after <= 0 and (f.back > 0.0 or home.origin.distance_to(f.spot) < 9.0):
		f.back += dt / 2.5
		xf = xf.interpolate_with(home, smoothstep(0.0, 1.0, f.back))
		if f.back >= 1.0:
			f.free = false
	return xf


## Does nobody know where they are?
func _lost(f: Flyer) -> bool:
	return bool(world.police.wanted.get(f.after, [0, true])[1])


## Where whoever it's after is (or where they were last seen), and how fast that's going.
func _whereabouts(f: Flyer, dt: float) -> void:
	var w: Array = world.police.wanted.get(f.after, [])
	var p = world.players.get(f.after)
	if p == null or w.is_empty():
		f.their = f.their.move_toward(Vector3.ZERO, dt * 20.0)
		if not f.to.is_finite():
			f.to = f.spot - Vector3(0, 30, 0)
		return
	var v = world.vehicle_of(f.after)
	var at: Vector3 = w[2] if w[1] else v.global_position if v != null else p.global_position
	if not f.to.is_finite():
		f.to = at
	var their := (at - f.to) / maxf(dt, 0.001)
	their.y = 0.0
	f.their = f.their.lerp(their if their.length() < 95.0 else Vector3.ZERO, 0.08)
	f.to = at


## How high it has to be, here and where it will be soon; and how fast it may go there, so that it's over a roof before it's at it.
func _roofs(f: Flyer, goal: Vector3) -> void:
	var space := get_world_3d().direct_space_state
	var but: Array[RID] = [f.body.get_rid()]
	f.roof = SEA
	f.wall = FLAT_OUT
	var way := Vector3(f.going.x, 0, f.going.z)
	if way.length() < 5.0:
		way = Vector3(goal.x - f.spot.x, 0, goal.z - f.spot.z)
	way = way.normalized() if way.length() > 0.5 else Vector3.ZERO
	var side := Vector3(-way.z, 0, way.x) * 5.5
	for far: float in [0.0, 7.0, 14.0, 22.0, 32.0, 44.0]:
		var y := SEA
		for k: float in [-1.0, 0.0, 1.0]:
			var at := f.spot + way * far + side * k
			var hit := space.intersect_ray(PhysicsRayQueryParameters3D.create(Vector3(at.x, 320.0, at.z), Vector3(at.x, SEA, at.z), 1, but))
			if not hit.is_empty():
				y = maxf(y, (hit["position"] as Vector3).y)
		f.roof = maxf(f.roof, y)
		var up := y + 6.0 - f.spot.y
		if up > 0.0:
			f.wall = minf(f.wall, maxf(far - 8.0, 0.0) / (up / 11.0 + 0.3))


## Its lamp: on them, a little late; to and fro over where they were if nobody knows.
func _point(f: Flyer, delta: float) -> void:
	var t: float = world.time
	var lost := _lost(f)
	var to := f.to + Vector3(sin(t * 0.9) * 13.0 + sin(t * 0.37) * 6.0, 0.0, cos(t * 0.73) * 14.0)
	if not lost:
		var p = world.players.get(f.after)
		var v = world.vehicle_of(f.after)
		if p == null:
			return
		to = Art.shown(v if v != null else p).origin
	f.aim = f.aim.lerp(to, 1.0 - exp(-delta * (2.0 if lost else 5.0))) if f.aim.is_finite() else to
	var d: Vector3 = (Art.shown(f.body).affine_inverse() * f.aim - f.beam.position).normalized()
	if d.is_finite() and d.length() > 0.5:
		f.beam.basis = Basis.looking_at(d, Vector3.FORWARD if absf(d.y) > 0.9 else Vector3.UP)


func _process(delta: float) -> void:
	if world == null:
		return
	for f: Flyer in flyers:
		if f.body == null:
			continue
		var near := f.near < 650.0
		if near:
			_alive(f, delta)
		elif f.has_meta("lively"):
			f.remove_meta("lively")
		_hear(f, delta)
	if _smoke != null:
		for f: Flyer in flyers:
			if f.kind == "air_biplane":
				if f.body != null:
					_smoke.set_shader_parameter("until", 100000.0)
					_smoke.set_shader_parameter("now", world.time - f.t0)
				else:
					_smoke.set_shader_parameter("until", _shot_at)
					_smoke.set_shader_parameter("now", world.time - f.t0)

var _shot_at := 100000.0


## Everything that moves on it, while there's somebody to see it.
func _alive(f: Flyer, delta: float) -> void:
	var how := f.how
	if not f.has_meta("lively"):
		f.set_meta("lively", true)
		f.rig.rev = how.y
		f.rig.set_gear(how.z)
		if f.legs.get("round", {}).has("tows") and f.body.get_node_or_null("Banner") == null:
			_tow(f.body)
	if not f.legs.is_empty():
		f.rig.run(delta, how.y if f.kind != "air_heli" and f.kind != "air_heli_police" else maxf(0.8, how.y), 0.35)
		if f.free:
			f.rig.steer(clampf(f.tilt.y * 2.5, -1.0, 1.0), clampf(-f.tilt.x * 2.5, -1.0, 1.0), 0.0, 0.0)
		elif f.near < 260.0:
			var w: RefCounted = f.legs[f.leg]["way"]
			var t: float = world.time - f.t0
			var lean: float = w.at(t).basis.x.y
			var soon: float = w.at(t + 0.7).basis.x.y
			f.rig.steer(clampf((lean - soon) * 4.0 + sin(world.time * 1.7 + f.id) * 0.06, -1.0, 1.0), clampf(0.12 + sin(world.time * 1.1 + f.id) * 0.08 + (0.4 if how.y < 0.3 and how.x > 15.0 else 0.0), -1.0, 1.0), 0.0, how.w)
			f.rig.fold(delta, how.z > 0.5)
			var low := f.body.global_position.y < 0.6 and f.body.global_position.y > -0.5
			f.rolled += how.x * delta * (1.0 if low else 0.25)
			f.rig.roll(f.rolled, 0.0)
	else:
		var on := 1.0 if fposmod(world.time + f.id * 5.3, 13.0) < 2.6 else 0.0
		f.rig.burn(delta, on, Vector2(sin(world.time * 0.7 + f.id) * 0.012, cos(world.time * 0.53) * 0.012))
	f.model.lights(false, false, 0, true)
	if f.lamps != null:
		var low2 := f.body.global_position.y < 260.0 and how.x > 6.0 or how.x < 6.0 and how.y > 0.36
		f.lamps.set_instance_shader_parameter("land", 1.0 if low2 else 0.0)
	if f.beam != null:
		var on2: bool = f.near < 620.0 if f.free and f.after > 0 else world.hour == "night" and f.near < 420.0
		f.beam.visible = on2
		if on2 and f.free:
			_point(f, delta)
		elif on2:
			f.beam.rotation = Vector3(-PI / 2 + 0.5 + sin(world.time * 0.43) * 0.3, sin(world.time * 0.31) * 0.6, 0.0)
	_crew(f, f.near < (75.0 if f.who.is_empty() else 90.0))


func _crew(f: Flyer, there: bool) -> void:
	if there == not f.who.is_empty():
		return
	if not there:
		for g in f.who:
			g.queue_free()
		f.who = []
		return
	var seats: Array = Planes.notes(f.kind)["seats"]
	for i in mini(f.people.size(), seats.size()):
		var g: Node3D = Folk.make(f.people[i], hash(f.id * 31 + i) & 0xFFFFF | 1)
		if f.legs.is_empty():
			g.position = Vector3(seats[i][0], seats[i][1], seats[i][2])
			g.rotation.y = 0.6 if i == 0 else 2.4
			g.act("lean" if i == 0 else "wave")
		else:
			g.seat_at(Planes.seat(f.kind, i), "drive" if i == 0 else "along", Planes.RIDER)
		g.physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
		f.body.add_child(g)
		f.who.append(g)


# ------------------------------------------------------------------ what you hear of it

## [how far you can hear it, how loud it is from close by]
const LOUD := {"jet": [1500.0, 34.0], "plane": [620.0, 15.0], "heli": [760.0, 20.0]}

func _hear(f: Flyer, delta: float) -> void:
	var spec: Dictionary = Planes.KINDS[f.kind]
	var engine: String = spec["engine"]
	if engine == "":
		return
	var l: Array = LOUD[engine]
	var cam := get_viewport().get_camera_3d()
	if cam == null or world.sfx == null:
		return
	var to := f.body.global_position - cam.global_position
	var far := to.length()
	if far > float(l[0]) * (1.0 if f.voice == null else 1.15) or Net.automated() and not world.sfx.has_method("stream"):
		if f.voice != null:
			f.voice.queue_free()
			f.voice = null
		return
	if f.voice == null:
		f.voice = EngineSound.new()
		f.voice.setup(engine, float(l[1]), float(l[0]) * 1.1)
		f.body.add_child(f.voice)
		f.voice.position = Vector3(0, 2, 0)
	var rpm: Array = {"plane": [1100.0, 2600.0], "jet": [25.0, 100.0], "heli": [150.0, 400.0]}[engine]
	# it comes at you higher than it goes away
	var away := f.vel.dot(to / maxf(far, 0.1))
	var want := lerpf(float(rpm[0]), float(rpm[1]), clampf(f.how.y if engine != "heli" else 0.92, 0.0, 1.0)) * float(spec.get("pitch", 1.0)) * 340.0 / (340.0 + clampf(away, -90.0, 90.0))
	f.voice.running = true
	f.voice.effort = f.how.y
	f.voice.rpm = lerpf(f.voice.rpm, want, minf(1.0, delta * 3.0))


# ------------------------------------------------------------------ when it's hit

## Host: does something the movers drive run into it (or it into that)?
func _meets(f: Flyer, dt: float) -> void:
	if f.bumped > _tick:
		return
	var n := Planes.notes(f.kind)
	var size := maxf(maxf(float(n["l"]), float(n["w"])), float(n["roof"])) * 0.6
	var xf := f.body.global_transform
	var spec: Dictionary = Planes.KINDS[f.kind]
	for v in world.vehicles:
		if v == null or not is_instance_valid(v):
			continue
		var he: Vector3 = v.hull_e
		var vx: Transform3D = v.global_transform
		if vx.origin.distance_to(xf * Vector3(0, float(n["roof"]) * 0.5, 0)) > size + he.length() + 5.0:
			continue
		var rel: Vector3 = v.linear_velocity - f.vel
		if rel.length() < 2.0:
			continue
		var ahead: Transform3D = vx.translated(rel * dt * 1.2)
		var best := Vector3.ZERO
		for s in n["shapes"]:
			var hit := _touch(ahead, v.hull_c, he, xf, Vector3(s[0], s[1], s[2]), Vector3(s[3], s[4], s[5]) * 0.5)
			if hit != Vector3.ZERO:
				best = hit
				var c: Vector3 = xf * Vector3(s[0], s[1], s[2])
				var mid: Vector3 = vx * v.hull_c
				var at: Vector3 = v.global_transform * v.into_hull(vx.affine_inverse() * (c + (mid - c).limit_length(float(s[3]) * 0.5)))
				_hit(f, v, at, best.normalized(), rel, spec)
				return


## Host: they've met at `at`; `n` points from it to the vehicle.
func _hit(f: Flyer, v, at: Vector3, n: Vector3, rel: Vector3, spec: Dictionary) -> void:
	var vn := maxf(-rel.dot(n), rel.length() * 0.35)
	var m1: float = v.mass * (2.2 if v.kind == "truck" else 1.0)
	var m2: float = spec["mass"]
	var j := 1.2 * vn / (1.0 / m1 + 1.0 / m2)
	var up := f.body.global_position.y > 2.0
	f.bumped = _tick + 40
	v.linear_velocity += n * (j / m1)
	v.angular_velocity += Vector3(randf_range(-1, 1), randf_range(-1, 1), randf_range(-1, 1)) * minf(2.0, j / m1 * 0.1)
	v._prev_vel = v.linear_velocity
	world.on_rammed(v, j / m1 if v.kind != "truck" else j / v.mass * 0.7, n, at)
	if (up and vn > 3.0) or j / m2 > 1.4 or vn > 14.0:
		_down(f, f.vel - n * (j / m2), at, -n, clampf(j / m2 * 1.2 + vn * 0.25, 4.0, 24.0), v)


## Host: that's the end of its flight.
func _down(f: Flyer, vel: Vector3, at: Vector3, n: Vector3, dv: float, by = null) -> void:
	var k := 9000.0 / (9000.0 + float(Planes.KINDS[f.kind]["mass"]))
	var spin := Vector3(randf_range(-0.6, 0.6), randf_range(-1.2, 1.2), randf_range(-1.6, 1.6)) * lerpf(0.4, 1.6, k)
	world.wreck_traffic(FROM + f.id, f.body.global_transform, vel, spin, at, n, dv, randi(), by)
	world.boom.hurt("s%d" % (world.street.WRECK + FROM + f.id), 24.0 * float(Planes.KINDS[f.kind]["tough"]))
	world.dispatch("air_down", 45.0)


## Host: something blew up at `at` and threw things about as far as `r`.
func blast(at: Vector3, r: float) -> void:
	for f: Flyer in flyers:
		if f.body == null or f.near > 1500.0:
			continue
		var p: Vector3 = f.body.to_global(Vector3(0, 1.8, 0))
		var d := p - at
		var k := 1.0 - (d.length() - float(Planes.notes(f.kind)["l"]) * 0.35) / r
		if k > 0.15:
			_down(f, f.vel * 0.8 + d.normalized() * 6.0 * k + Vector3(0, 3.0 * k, 0), p - d.normalized(), d.normalized(), 5.0 + 9.0 * k)


## Every peer: it was hit while it was at `xf`: from now on it's a wreck, falling out of the sky (or
## what's left of it, for somebody who comes later: only the first two).
func wreck(id: int, xf: Transform3D, vel := Vector3.ZERO, spin := Vector3.ZERO, at := Vector3.INF, n := Vector3.ZERO, dv := 0.0, seed := 0, by: Node3D = null) -> void:
	var f: Flyer = flyers[id]
	if f.body == null:
		return
	var m := f.model
	_free(f, false)
	f.gone_till = world.time + NEW_ONE
	if f.kind == "air_biplane":
		_shot_at = world.time - f.t0
	var late := at == Vector3.INF
	m.rotation = Vector3.ZERO
	m.lights(false)
	m.rolls = false
	var rb := AirBody.new()
	rb.name = "Down_" + f.kind
	rb.setup(m, f.kind)
	rb.set_meta("color", f.col if f.col != null else Color.WHITE)
	add_child(rb)
	rb.global_transform = xf
	Art.smooth(rb)
	world.street.add_wreck(FROM + id, rb)
	rb.add_to_group("cars_moved")
	if late:
		m.knock(rb, Vector3(0, 1.5, -float(Planes.notes(f.kind)["l"]) * 0.4), Vector3(0, 0, 0.5), 9.0, id, Vector3.ZERO)
		rb.damage = 20.0
		return
	if Planes.KINDS[f.kind]["way"] == "balloon":
		rb.gravity_scale = 0.22      # (the cloth lets it down, more or less gently)
		rb.linear_damp = 0.5
	if by != null:
		rb.add_collision_exception_with(by)
		var a: WeakRef = weakref(rb)
		var b: WeakRef = weakref(by)
		get_tree().create_timer(0.35).timeout.connect(func() -> void:
			if a.get_ref() != null and b.get_ref() != null:
				a.get_ref().remove_collision_exception_with(b.get_ref()))
	rb.hit(at, n * dv, dv, seed)
	rb.shove(vel, spin)
	if world.sfx != null:
		world.sfx.play_at("crash", at, 4.0, 0.6)


func _free(f: Flyer, whole := true) -> void:
	if f.voice != null:
		f.voice = null
	f.who = []
	f.body.collision_layer = 0
	if not whole:
		f.body.remove_child(f.model)
	f.body.queue_free()
	f.body = null
	f.model = null
	f.rig = null
	f.lamps = null
	f.beam = null
	f.then = []
	f.near = INF
	f.free = false
	f.after = 0
	if f.has_meta("lively"):
		f.remove_meta("lively")


# ------------------------------------------------------------------ taking one

## Free roam: one that stands (or barely rolls) within `reach` of `pos`: [flyer or null, how far].
func near_one(pos: Vector3, reach: float) -> Array:
	var best: Flyer = null
	var best_d := reach
	for f: Flyer in flyers:
		if f.body == null or f.near > 60.0 or f.how.x > 2.5 or f.legs.is_empty():
			continue
		var q := f.body.global_transform.affine_inverse() * pos
		if absf(q.y) > 2.5:
			continue
		var d := Planes.away(f.kind, q)
		if d < best_d:
			best_d = d
			best = f
	return [best, best_d]


## Every peer: it's somebody else's now: how it looks, for whoever flies it.
func take(id: int) -> Node3D:
	var f: Flyer = flyers[id]
	if f.body == null:
		return null
	var m := f.model
	_free(f, false)
	f.gone_till = world.time + NEW_ONE
	m.rotation = Vector3.ZERO
	return m


func crew_of(id: int) -> Array:
	var f: Flyer = flyers[id]
	var out: Array = []
	for i in f.people.size():
		out.append([f.people[i], hash(f.id * 31 + i) & 0xFFFFF | 1])
	return out


# ------------------------------------------------------------------ boxes

## Do two boxes (middle and half size, each in its own space) touch? Which way out of the second one
## the first one gets soonest, or nothing.
static func _touch(ax: Transform3D, ac: Vector3, ae: Vector3, bx: Transform3D, bc: Vector3, be: Vector3) -> Vector3:
	var a := ax.basis.orthonormalized()
	var b := bx.basis.orthonormalized()
	var d := ax * ac - bx * bc
	var best := INF
	var out := Vector3.ZERO
	for n: Vector3 in [a.x, a.y, a.z, b.x, b.y, b.z, a.x.cross(b.x), a.x.cross(b.y), a.x.cross(b.z), a.y.cross(b.x), a.y.cross(b.y), a.y.cross(b.z), a.z.cross(b.x), a.z.cross(b.y), a.z.cross(b.z)]:
		var l := n.length()
		if l < 0.05:
			continue
		n /= l
		var ra := absf(n.dot(a.x)) * ae.x + absf(n.dot(a.y)) * ae.y + absf(n.dot(a.z)) * ae.z
		var rb := absf(n.dot(b.x)) * be.x + absf(n.dot(b.y)) * be.y + absf(n.dot(b.z)) * be.z
		var over := ra + rb - absf(d.dot(n))
		if over <= 0.0:
			return Vector3.ZERO
		if over < best:
			best = over
			out = n * (over if d.dot(n) >= 0.0 else -over)
	return out
