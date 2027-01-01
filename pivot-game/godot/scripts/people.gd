## The people in the streets: they walk round their blocks, wait for the bus, sit on benches,
## chat, take the dog out; they jump at a horn, leap out of a truck's way (or don't), fly, lie
## there seeing stars, and get up again. Only for the looks, and every player has their own: where
## somebody is comes from the game's clock, so everyone sees the same crowd. What a player does
## to them on purpose goes through the host (world.gd: "punch").
extends Node3D

const Art = preload("res://scripts/art.gd")
const Folk = preload("res://scripts/folk.gd")
const Pet = preload("res://scripts/pet.gd")
const Ragdoll = preload("res://scripts/ragdoll.gd")
const Roads = preload("res://scripts/roads.gd")
const Lights = preload("res://scripts/lights.gd")
const Fx = preload("res://scripts/fx.gd")
const INSET := 2.35          # the line they walk, metres inside the curb (it bends round lamps and benches)

## how fast (m/s), and how
const PACE := {"ped_jogger": [2.6, 3.2, "run"], "ped_granny": [0.65, 0.8, "old"], "ped_grandpa": [0.65, 0.85, "old"], "ped_skater": [1.5, 1.9, "walk"],
	"ped_courier": [1.8, 2.1, "march"], "ped_tourist": [0.75, 0.95, "stroll"], "ped_parent": [0.9, 1.1, "stroll"], "ped_worker": [1.0, 1.2, "walk"],
	"ped_lady": [1.0, 1.3, "stroll"], "ped_nun": [0.9, 1.1, "stroll"], "ped_mayor": [1.0, 1.2, "march"], "ped_police": [0.9, 1.1, "stroll"],
	"ped_kid": [1.2, 1.6, "walk"], "ped_girl": [1.1, 1.5, "walk"], "ped_beach": [0.8, 1.1, "stroll"], "ped_office": [1.4, 1.8, "walk"]}
## what they say when it all goes wrong, on top of the usual
const OWN_LINES := {"ped_chef": "chef_hit", "ped_tourist": "tourist_hit", "ped_courier": "courier_hit", "ped_worker": "worker_hit",
	"ped_skater": "skater_hit", "ped_parent": "parent_hit", "ped_police": "police_hit", "ped_doctor": "doctor_hit", "ped_nun": "vicar_hit",
	"ped_punk": "punk_hit", "ped_biker": "biker_hit", "ped_farmer": "farmer_hit", "ped_fisher": "fisher_hit", "ped_mayor": "mayor_hit",
	"ped_grandpa": "grandpa_hit", "ped_granny": "granny_hit", "ped_girl": "kid_hit", "ped_kid": "kid_hit", "ped_student": "student_hit",
	"ped_beach": "beach_hit", "ped_teacher": "teacher_hit", "ped_pilot": "pilot_hit", "ped_waiter": "waiter_hit", "ped_office": "office_hit",
	"ped_business": "office_hit", "ped_dog": "dog_hit"}
## who doesn't take it lying down
const QUICK := ["ped_kid", "ped_girl", "ped_snowkid"]      # (nothing on wheels ever catches these)
const ONE_HAND := ["ped_business", "ped_granny", "ped_lady", "ped_doctor", "karen"]     # (a bag or something in the left)
const CANES := ["ped_granny", "ped_grandpa", "ped_mayor", "client"]                  # (and these a stick in the right)
const HELPERS := ["ped_doctor", "ped_nun", "ped_police", "ped_teacher", "ped_parent", "ped_lady", "ped_granny", "ped_steward"]
const FIGHTERS := ["ped_punk", "ped_biker", "ped_worker", "ped_fisher", "ped_police", "ped_farmer", "ped_mechanic", "ped_granny", "karen"]

## Who is out and about, by the sort of block, and how many of them.
const CROWD := {
	"city": [7, {"ped_business": 4, "ped_lady": 4, "ped_office": 4, "ped_courier": 2, "ped_tourist": 2, "ped_student": 2, "ped_hair": 1, "ped_barista": 1,
		"ped_police": 1, "ped_punk": 1, "ped_mime": 1, "ped_doctor": 1, "ped_teacher": 1, "ped_dog": 2, "ped_parent": 1, "ped_jogger": 1, "ped_granny": 1,
		"ped_grandpa": 1, "ped_mayor": 0.4, "ped_steward": 0.5, "ped_pilot": 0.5, "ped_biker": 0.5}],
	"suburb": [4, {"ped_parent": 3, "ped_dog": 4, "ped_jogger": 3, "ped_kid": 2, "ped_girl": 2, "ped_granny": 2, "ped_grandpa": 2, "ped_courier": 1,
		"ped_teacher": 1, "ped_lady": 1, "ped_student": 1, "ped_skater": 1}],
	"park": [6, {"ped_jogger": 4, "ped_dog": 4, "ped_parent": 3, "ped_kid": 2, "ped_girl": 2, "ped_granny": 1, "ped_grandpa": 2, "ped_skater": 1,
		"ped_student": 1, "ped_tourist": 1, "ped_mime": 1, "ped_lady": 1}],
	"works": [4, {"ped_worker": 6, "ped_mechanic": 2, "ped_business": 1, "ped_courier": 1, "ped_driver": 1}],
	"market": [7, {"ped_farmer": 3, "ped_lady": 2, "ped_granny": 2, "ped_chef": 2, "ped_tourist": 2, "ped_parent": 1, "ped_grandpa": 1, "ped_office": 1,
		"ped_barista": 1, "ped_nun": 1, "ped_dog": 1}],
	"school": [6, {"ped_student": 4, "ped_kid": 3, "ped_girl": 3, "ped_teacher": 2, "ped_parent": 2, "ped_skater": 1}],
	"gas": [4, {"ped_mechanic": 2, "ped_biker": 3, "ped_driver": 2, "ped_courier": 2, "ped_jogger": 1, "ped_punk": 1}],
	"storage": [3, {"ped_worker": 2, "ped_driver": 2, "ped_mechanic": 1, "ped_business": 1, "ped_punk": 1}],
	"skate": [5, {"ped_skater": 5, "ped_punk": 3, "ped_student": 2, "ped_kid": 2, "ped_girl": 1}],
	"fair": [7, {"ped_kid": 3, "ped_girl": 3, "ped_parent": 2, "ped_tourist": 2, "ped_mime": 2, "ped_grandpa": 1, "ped_lady": 1, "ped_student": 1}],
	"lake": [5, {"ped_fisher": 3, "ped_jogger": 3, "ped_dog": 2, "ped_lady": 1, "ped_grandpa": 1, "ped_tourist": 1, "ped_parent": 1, "ped_beach": 1}],
	"higgins": [6, {"ped_business": 2, "ped_lady": 2, "ped_courier": 2, "ped_jogger": 1, "ped_dog": 2, "ped_kid": 1, "ped_office": 1, "ped_granny": 1}],
}
const TOWN_CROWD := {
	"country": {"ped_farmer": 6, "ped_grandpa": 2, "ped_granny": 2, "ped_dog": 2, "ped_kid": 1, "ped_girl": 1, "ped_lady": 1, "ped_mechanic": 1, "ped_parent": 1, "ped_biker": 1,
		"ped_teacher": 1, "ped_driver": 1},
	"snow": {"ped_tourist": 4, "ped_hair": 2, "ped_parent": 2, "ped_girl": 2, "ped_kid": 2, "ped_lady": 2, "ped_grandpa": 2, "ped_dog": 1, "ped_courier": 1, "ped_chef": 1, "ped_punk": 1},
	"cove": {"ped_fisher": 5, "ped_farmer": 2, "ped_grandpa": 3, "ped_granny": 2, "ped_tourist": 2, "ped_dog": 2, "ped_kid": 1, "ped_girl": 1, "ped_nun": 1,
		"ped_worker": 1, "ped_teacher": 1, "ped_lady": 1},
	"lava": {"ped_tourist": 5, "ped_kid": 4, "ped_girl": 4, "ped_parent": 4, "ped_hair": 2, "ped_beach": 2, "ped_punk": 1, "ped_student": 2, "ped_lady": 2, "ped_skater": 1, "ped_granny": 1, "ped_grandpa": 1,
		"ped_nun": 1, "ped_mime": 1, "ped_police": 1, "ped_dog": 1},
	"palm": {"ped_beach": 5, "ped_tourist": 4, "ped_lady": 2, "ped_jogger": 2, "ped_skater": 1, "ped_girl": 1, "ped_kid": 1, "ped_waiter": 1, "ped_pilot": 1,
		"ped_steward": 1, "ped_parent": 1, "ped_courier": 1},
}
## who goes for a walk with whom
const WITH := {"ped_granny": "ped_grandpa", "ped_grandpa": "ped_granny", "ped_parent": "ped_girl", "ped_business": "ped_office", "ped_lady": "ped_business",
	"ped_student": "ped_student", "ped_tourist": "ped_lady", "ped_kid": "ped_girl", "ped_beach": "ped_lady", "ped_punk": "ped_student", "ped_office": "ped_lady",
	"ped_teacher": "ped_kid", "ped_nun": "ped_granny", "ped_fisher": "ped_grandpa"}

enum {ON, DOWN, LEAP}

class Person:
	var id := 0
	var node: Node3D             # the Folk
	var kind := ""
	var crowd: Crowd
	# walkers: a loop, and where on it they are at the clock's zero
	var path := false
	var s0 := 0.0
	var dir := 1.0
	var speed := 1.3
	var gait := "walk"
	var side := 0.0              # metres to the right of the line
	var lag := 0.0               # metres they've lost waiting
	var go := 1.0                # 0 standing .. 1 walking
	var over := false            # they're on the zebra crossing
	var kerb := 0.0              # since when they've stood at the kerb (the walkers' clock), 0 = they don't
	var wait := false
	# those who stay somewhere
	var spot := Vector3.ZERO
	var yaw0 := 0.0
	var pose := "stand"
	var lift := 0.0
	var with_: Person = null     # whom they're with
	# what has happened to them
	var state := ON
	var away := Vector3.ZERO     # how far off their place they are
	var mood := ""               # what they do about it (a pose), and for how long
	var mood_t := 0.0
	var panic := 0.0             # seconds of running left
	var leap := Vector3.ZERO
	var leap_t := 0.0
	var hop := -1.0
	var hits := 0                # punches taken
	var cross := 0.0             # seconds they'll go on being angry
	var foe: Node3D = null
	var next: Array = []         # what comes after this mood: [[mood, seconds, what they say], ...]
	var hurt := 0.0              # how bad it was (0..1)
	var down_t := 0.0            # seconds they've been lying there
	var limp_t := 0.0            # seconds of limping left
	var held := ""               # what they had in their hands before that
	var cares: Person = null     # whom they've gone to help
	var phone: Node3D = null
	var waits := 0.0             # the ambulance is on its way: they stay where they are (that long, if it doesn't come)
	var say_cd := 0.0
	var at := Vector3.ZERO
	var gone := 0.0              # metres walked in all (the feet go by it)
	var yaw := 0.0
	var fresh := true            # hasn't been put anywhere yet
	var every := 1               # moved every so many frames
	var errand := ""             # (extras: what they're up to)
	var acts: Array = []         # what they have to do, one thing after another: see step_out()
	var begun := false
	var then := ""               # ...and after that
	var other: Node3D = null     # whom they have it out with
	var guest := false           # only joined the others round the block: gone when nobody looks
	var wet := false            # in the sea, and swimming back
	var duty := 0                # (the police: 1 off their beat, after somebody; 2 on their way back to it)
	var back_at := 0.0
	var goal := Vector3.ZERO     # (the police: where the host has them, and how fast they're going)
	var drift := Vector3.ZERO
	var clock := 0.0
	# indoors
	var gone_for_good := false
	var staff := false           # says hello
	var looks_about := 0.0       # seconds till they look at something else (0: they don't)
	var chair: Node3D = null     # what they're sitting on, and where that was
	var chair_at := Vector3.ZERO
	var tool: Node3D = null      # what's in their hands while they're at it
	# the dog, the balloon
	var pet: Node3D = null
	var pet_at := Vector3.ZERO
	var pet_gone := 0.0
	var pet_v := 0.0
	var pet_yaw := 0.0
	var line: MeshInstance3D = null
	var balloon: MeshInstance3D = null
	var balloon_v := Vector3.ZERO

class Crowd:                     # the people round one block (or at one place)
	var center := Vector3.ZERO
	var reach := 0.0
	var pts := PackedVector3Array()
	var cum := PackedFloat32Array()
	var length := 0.0
	var bend := PackedFloat32Array()   # metres the line gives way (every BEND metres), to the right
	var people: Array = []
	var shown := false
	var nap := 1                 # it's enough to go through them in steps of so many (none of them has a turn more often)
	var over: Array = []         # where it leads across a street: [from (m along it), to, do the cars there come along x?, the crossing (Roads.Cross)]

const BEND := 1.0

var world: Node
var walkers: Array = []          # everybody (also those who only sit about), in the same order everywhere
var others: Dictionary = {}      # those who come and go (indoors, thrown out of cars): number -> Person
var crowds: Array = []
var _crossers: Array[Person] = []   # those whose way leads across a street
var _on_road: Array[Person] = []    # ...and who's on it now
var _about: Array[Crowd] = []       # the few groups near enough to matter (of over six hundred), looked up now and then
var _about_n := -1                  # how many there were in all then
var _about_eye := Vector3.INF
var _about_far := 0.0
var _about_age := 0
var _by_me: Array = []              # who's within a few steps of our own mover (asked eight times a second)
var _by_me_at := Vector3.INF
var extras: Crowd = null         # who turns up in the course of things (drivers, thrown out)
var _done: Array = []            # crowds that go when the last of them has left
var shy := 0.0                   # nobody's drawn nearer to the camera than this (one that goes round something by itself)
var _clock := -1.0
var _frame := 0
var _item_prev: Dictionary = {}
var _tick := 0


# ------------------------------------------------------------------ who, and where

## A block's pavement. `rng` is the town's own: it's asked for the same numbers it always was, so
## that whatever is built afterwards doesn't change; who it is and how they look has its own dice.
func add_loop(block: Rect2, count: int, rng: RandomNumberGenerator, sort := "city", town := "") -> void:
	var c := _round(block)
	var own := RandomNumberGenerator.new()
	own.seed = hash(block.position.snapped(Vector2.ONE))
	var mix: Array = CROWD.get(sort, CROWD["city"])
	var olds: Array = []
	for k in count:
		var old := rng.randi() % 12
		rng.randf_range(1.1, 1.6)
		if old in [1, 2, 5, 6, 7, 8, 9]:
			rng.randf_range(1.0, 2.0)
		olds.append([rng.randf(), rng.randf() < 0.5])
		rng.randf()
	var n: int = maxi(count, int(mix[0]))
	for k in n:
		var who: Dictionary = TOWN_CROWD[town] if TOWN_CROWD.has(town) and own.randf() < 0.7 else mix[1]
		var p := _add(c, pick(who, own), own.randi())
		var pace: Array = PACE.get(p.kind, [1.15, 1.55, "walk"])
		p.path = true
		p.speed = own.randf_range(pace[0], pace[1])
		p.gait = pace[2]
		p.s0 = (float(olds[k][0]) if k < olds.size() else own.randf()) * c.length
		p.dir = 1.0 if (bool(olds[k][1]) if k < olds.size() else own.randf() < 0.5) else -1.0
		p.side = own.randf_range(-0.22, 0.22)
		if WITH.has(p.kind) and own.randf() < 0.3:
			var q := _add(c, WITH[p.kind], own.randi())
			q.path = true
			q.speed = p.speed
			q.gait = "stroll" if p.gait == "old" else p.gait
			q.s0 = p.s0 + own.randf_range(-0.12, 0.12)
			q.dir = p.dir
			p.side = -0.33
			q.side = 0.33
			p.with_ = q
			q.with_ = p



## Round two blocks that are neighbours, `a` and `b`, and so twice across the street between them: by the zebra
## crossings, at the lights. Nobody who's too slow for one green, and no children.
func add_crossers(a: Rect2, b: Rect2, count: int, rng: RandomNumberGenerator, sort := "city", town := "") -> void:
	var c := _round(a.merge(b))
	var ew := b.position.x < a.end.x           # (they're one behind the other: the street between them runs along x)
	var gap := Rect2(a.position.x, a.end.y, a.size.x, b.position.y - a.end.y) if ew else Rect2(a.end.x, a.position.y, b.position.x - a.end.x, a.size.y)
	var lo := gap.position.y if ew else gap.position.x
	var hi := gap.end.y if ew else gap.end.x
	for i in c.pts.size() - 1:
		var p := c.pts[i].z if ew else c.pts[i].x
		var q := c.pts[i + 1].z if ew else c.pts[i + 1].x
		if minf(p, q) < lo and maxf(p, q) > hi:
			var s0 := c.cum[i] + absf((lo if q > p else hi) - p)
			var mid := (lo + hi) * 0.5
			var x := Vector3(c.pts[i].x, 0, mid) if ew else Vector3(mid, 0, c.pts[i].z)
			c.over.append([s0, s0 + hi - lo, ew, x])
	var mix: Dictionary = TOWN_CROWD[town] if TOWN_CROWD.has(town) else CROWD.get(sort, CROWD["city"])[1]
	for k in count:
		var kind := ""
		for t in 12:
			kind = pick(mix, rng)
			if float(PACE.get(kind, [1.15])[0]) >= 1.0 and not QUICK.has(kind):
				break
			kind = "ped_business"
		var pace: Array = PACE.get(kind, [1.15, 1.55, "walk"])
		var p := _add(c, kind, rng.randi())
		p.path = true
		p.speed = maxf(1.1, rng.randf_range(pace[0], pace[1]))
		p.gait = pace[2]
		p.s0 = (k + rng.randf()) / count * c.length
		p.dir = 1.0 if rng.randf() < 0.5 else -1.0
		p.side = rng.randf_range(-0.5, 0.5)
		p.pose = ["stand", "akimbo", "clasp", "cross"][rng.randi() % 4]
		_crossers.append(p)


## May whoever needs `secs` for it step off the kerb at `o` (Crowd.over)?
func _may_cross(o: Array, secs: float, stood := 0.0) -> bool:
	if o[3] is Vector3:
		for x in Roads.crosses:
			if Vector2(x.at.x - o[3].x, x.at.z - o[3].z).length() < 12.0:
				o[3] = x
				break
	var tr = world.anchors.get("traffic")
	if not o[3] is Vector3 and o[3].lit >= 0.0 and not (tr != null and tr._dead.has(o[3].no)):
		return Lights.shows(o[3].lit, o[2], world.time) == 0 and Lights.wait(o[3].lit, o[2], world.time) > secs
	# (no lights: when there's nobody coming; and after a while they hold a hand up and go, the cars stop)
	if tr != null:
		var clear := 26.0 if stood < 7.0 else 11.0
		var at: Vector3 = o[3] if o[3] is Vector3 else o[3].at
		for car in tr.cars:
			if car.v > 1.0 and car.body.position.distance_squared_to(at) < clear * clear:
				return false
	return true


## Somebody whose way leads across a street: do they have to wait at the kerb?
func _at_kerb(p: Person) -> bool:
	var c := p.crowd
	var s := fposmod(p.s0 + (_clock * p.speed - p.lag) * p.dir, c.length)
	if p.over:
		_on_road.erase(p)
	p.over = false
	for o in c.over:
		var wide: float = o[1] - o[0]
		var d := fposmod(o[0] - s if p.dir > 0.0 else s - o[1], c.length)
		if d > c.length - wide:
			p.over = true
			_on_road.append(p)
		elif d < 0.3 + p.speed * 0.22:
			if p.kerb <= 0.0:
				p.kerb = _clock
			if not _may_cross(o, (wide + 1.0) / p.speed, _clock - p.kerb):
				return true
			p.kerb = 0.0
			return false
	return false


## Nobody's looked at them for a while: if that has them in the middle of the road with the cars coming, they were
## still at the kerb after all.
func _off_the_road(p: Person) -> void:
	var c := p.crowd
	var s := fposmod(p.s0 + (_clock * p.speed - p.lag) * p.dir, c.length)
	for o in c.over:
		if s > o[0] and s < o[1] and not _may_cross(o, 0.0):
			p.lag += (s - o[0] if p.dir > 0.0 else o[1] - s) + 0.4


## Those who are crossing a street just now: [[where, how fast], ...] (traffic.gd waits for them).
func crossing() -> Array:
	var out: Array = []
	for p in _on_road:
		if p.crowd.shown and not p.fresh and p.state == ON:
			out.append([p.at, Vector3(-sin(p.yaw), 0, -cos(p.yaw)) * p.speed * p.go])
	return out


## The line round `block`, along its pavement.
func _round(block: Rect2) -> Crowd:
	var c := Crowd.new()
	var r := block.grow(-INSET)
	c.center = Vector3(r.get_center().x, 0, r.get_center().y)
	c.reach = r.size.length() * 0.5
	# the corners are rounded off
	var cr := 1.1
	for k in 4:
		var a0 := -PI / 2 + k * PI / 2
		var ctr: Vector2 = [Vector2(r.end.x, r.position.y), r.end, Vector2(r.position.x, r.end.y), r.position][k]
		ctr += Vector2(-1, 1).rotated(k * PI / 2) * cr
		for i in 5:
			var a := a0 + PI / 2 * i / 4.0
			c.pts.append(Vector3(ctr.x + cos(a) * cr, 0, ctr.y + sin(a) * cr))
	c.pts.append(c.pts[0])
	c.cum.append(0.0)
	for i in range(1, c.pts.size()):
		c.cum.append(c.cum[i - 1] + c.pts[i].distance_to(c.pts[i - 1]))
	c.length = c.cum[c.cum.size() - 1]
	crowds.append(c)
	return c


## People walking along a way that ends where it begins: [[where, ...], ...].
func add_way(way: Array, count: int, rng: RandomNumberGenerator, town: String) -> void:
	var c := Crowd.new()
	var box := AABB(way[0][0], Vector3.ZERO)
	for e in way:
		c.pts.append(e[0])
		box = box.expand(e[0])
	c.pts.append(c.pts[0])
	c.center = box.get_center()
	c.reach = box.size.length() * 0.5
	c.cum.append(0.0)
	for i in range(1, c.pts.size()):
		c.cum.append(c.cum[i - 1] + c.pts[i].distance_to(c.pts[i - 1]))
	c.length = c.cum[c.cum.size() - 1]
	crowds.append(c)
	for k in count:
		var p := _add(c, pick(TOWN_CROWD[town], rng), rng.randi())
		var pace: Array = PACE.get(p.kind, [1.15, 1.55, "walk"])
		p.path = true
		p.speed = rng.randf_range(pace[0], pace[1]) * 0.85
		p.gait = pace[2] if pace[2] != "run" else "walk"
		p.s0 = (k + rng.randf()) / count * c.length
		p.dir = 1.0 if rng.randf() < 0.5 else -1.0
		p.side = rng.randf_range(-0.9, 0.9)


const LYING := ["sleep", "lie", "sit"]


## Somebody at a place: `pose` as in Folk.POSES; `chat` puts them with whoever came before.
func add_at(c: Crowd, kind: String, looks: int, pos: Vector3, yaw: float, pose: String, seat := 0.0, hold := "", id := -1) -> Person:
	var p := _add(c, kind, looks, id)
	p.spot = pos
	p.yaw0 = yaw
	p.yaw = yaw
	p.pose = pose
	p.node.rotation.y = yaw
	if hold != "":
		p.node.hold = hold
	if seat > 0.0:
		p.lift = seat - 0.46 * float(p.node.size)
		# (what's written for people on their feet: on a chair it's only the arms that do it)
		var how: Dictionary = Folk.POSES.get(pose, {})
		if not Folk.GAITS.has(pose) and (how.get("hips", Vector3.ZERO) as Vector3).y > -0.25 and not pose in LYING:
			p.pose = "sit"
			if how.has("arms"):
				p.node.hold = pose
				p.node.sits_with = true
	return p


## Benches and bus stops: somebody sits there with their phone, two of them wait for a bus that
## never comes. `seats`: [what, where, which way it faces, town].
func settle(seats: Array) -> void:
	for s in seats:
		var at: Vector3 = s[1]
		var rng := RandomNumberGenerator.new()
		rng.seed = hash(at.snapped(Vector3.ONE * 0.5))
		if s[0] == "bench" and rng.randf() > 0.5:
			continue
		var who: Dictionary = TOWN_CROWD[s[3]] if TOWN_CROWD.has(s[3]) and rng.randf() < 0.7 else CROWD["city"][1] if s[0] == "bus_stop" else CROWD["park"][1]
		var c := add_place(at, 3.0)
		var b := Basis(Vector3.UP, float(s[2]))
		if s[0] == "bench":
			var two := rng.randf() < 0.4
			var x := 0.42 * (1.0 if rng.randf() < 0.5 else -1.0)
			var p := add_at(c, _sitter(who, rng), rng.randi(), at + b * Vector3(x, 0, 0.0), float(s[2]), _pose_of(["sit", "slouch", "sit", "sit"], rng), 0.48)
			if not two and rng.randf() < 0.5:
				p.node.hold = "phone2" if p.node.hold == "" else p.node.hold
			if two:
				var q := add_at(c, _sitter(who, rng), rng.randi(), at + b * Vector3(-x, 0, 0.0), float(s[2]), "sit", 0.48)
				p.with_ = q
				q.with_ = p
		else:
			var n := 1 + rng.randi() % 3
			for k in n:
				var o := Vector3(-1.05 + k * 1.05 + rng.randf_range(-0.15, 0.15), 0, -0.85 - 0.5 * (k % 2) + rng.randf_range(-0.1, 0.1))
				add_at(c, pick(who, rng), rng.randi(), at + b * o, float(s[2]) + rng.randf_range(-0.5, 0.5),
					_pose_of(["stand", "cross", "akimbo", "lean", "behind", "stand"], rng), 0.0, ["", "phone2", "coffee", ""][rng.randi() % 4])


func _pose_of(from: Array, rng: RandomNumberGenerator) -> String:
	return from[rng.randi() % from.size()]


## (somebody with a pram, a plank or a dog doesn't sit down)
func _sitter(who: Dictionary, rng: RandomNumberGenerator) -> String:
	for i in 6:
		var k := pick(who, rng)
		if not k in ["ped_parent", "ped_worker", "ped_dog", "ped_jogger", "ped_kid", "ped_tourist"]:
			return k
	return "ped_student"


## A place where people hang about: those near it are moved, the others aren't.
func add_place(center: Vector3, reach: float) -> Crowd:
	var c := Crowd.new()
	c.center = center
	c.reach = reach
	crowds.append(c)
	return c


static func pick(from: Dictionary, rng: RandomNumberGenerator) -> String:
	return Folk.pick(from, rng)


func _add(c: Crowd, kind: String, looks: int, id := -1) -> Person:
	var p := Person.new()
	p.id = walkers.size() if id < 0 else id
	p.kind = kind
	p.crowd = c
	p.clock = float(looks % 1000) * 0.01
	var f := Folk.make(kind, 1 + (looks & 0xFFFFF))
	f.visible = false
	f.set_meta("bubble_h", 1.18 * float(f.size) * 1.76)
	f.physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	add_child(f)
	p.node = f
	if kind == "ped_dog":
		p.pet = Pet.make(Pet.DOGS[looks % 4], looks >> 3)
		p.pet.visible = false
		p.pet.physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
		add_child(p.pet)
		p.line = _string(0.0042, Color("#C2342B"))
	elif kind == "ped_kid":
		p.line = _string(0.0025, Color("#F4F1EA"))
		p.balloon = _balloon(looks)
	if id < 0:
		walkers.append(p)
	else:
		others[id] = p
	c.people.append(p)
	return p


static var _unit_line: CylinderMesh

func _string(r: float, col: Color) -> MeshInstance3D:
	if _unit_line == null:
		_unit_line = CylinderMesh.new()
		_unit_line.top_radius = 1.0
		_unit_line.bottom_radius = 1.0
		_unit_line.height = 1.0
		_unit_line.radial_segments = 6
		_unit_line.rings = 1
	var m := MeshInstance3D.new()
	m.mesh = _unit_line
	m.material_override = Art.flat(col, 0.7)
	m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	m.scale = Vector3(r, 1, r)
	m.set_meta("r", r)
	m.visible = false
	m.physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	add_child(m)
	return m


static func _stretch(m: MeshInstance3D, a: Vector3, b: Vector3) -> void:
	var d := b - a
	var l := d.length()
	if l < 0.01:
		return
	var y := d / l
	var x := y.cross(Vector3.FORWARD if absf(y.z) < 0.9 else Vector3.RIGHT).normalized()
	var r: float = m.get_meta("r")
	m.global_transform = Transform3D(Basis(x * r, y * l, x.cross(y) * r), (a + b) * 0.5)


const BALLOONS := ["#E8384F", "#3FA7D6", "#F7C531", "#59C173", "#F277B0"]
static var _balloon_mesh: ArrayMesh

func _balloon(looks: int) -> MeshInstance3D:
	if _balloon_mesh == null:
		var st := SurfaceTool.new()
		st.begin(Mesh.PRIMITIVE_TRIANGLES)
		var prof := [[-0.225, 0.012], [-0.215, 0.022], [-0.205, 0.008], [-0.195, 0.02], [-0.16, 0.065], [-0.10, 0.118], [-0.02, 0.152], [0.06, 0.160], [0.13, 0.134],
			[0.175, 0.085], [0.196, 0.035], [0.20, 0.0]]
		var n := 20
		for i in prof.size():
			for j in n + 1:
				var a := TAU * j / n
				st.set_smooth_group(0)
				st.add_vertex(Vector3(cos(a) * prof[i][1], prof[i][0], sin(a) * prof[i][1]))
		for i in prof.size() - 1:
			for j in n:
				var q := i * (n + 1) + j
				for v in [q, q + n + 1, q + 1, q + 1, q + n + 1, q + n + 2]:
					st.add_index(v)
		st.generate_normals()
		_balloon_mesh = st.commit()
	var m := MeshInstance3D.new()
	m.mesh = _balloon_mesh
	var mat := StandardMaterial3D.new()
	mat.albedo_color = Color(BALLOONS[looks % BALLOONS.size()])
	mat.roughness = 0.12
	mat.clearcoat_enabled = true
	mat.clearcoat = 0.7
	mat.clearcoat_roughness = 0.05
	mat.rim_enabled = true
	mat.rim = 0.35
	mat.cull_mode = BaseMaterial3D.CULL_DISABLED
	m.material_override = mat
	m.visible = false
	m.physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	add_child(m)
	return m


# ------------------------------------------------------------------ indoors

const INSIDE := 2000000      # their numbers: this + 64 for every building
const STAFF := {"bakery": {"ped_chef": 2, "ped_barista": 1}, "cafe": {"ped_barista": 1}, "restaurant": {"ped_waiter": 3, "ped_chef": 1}, "salon": {"ped_hair": 1},
	"laundry": {"ped_clerk": 2, "ped_granny": 1}, "boutique": {"ped_clerk": 2, "ped_lady": 1, "ped_hair": 1}, "furniture": {"ped_clerk": 2, "ped_business": 1},
	"books": {"ped_teacher": 2, "ped_student": 1}, "store": {"ped_clerk": 1}, "convenience": {"ped_clerk": 2, "ped_student": 1, "ped_punk": 0.6},
	"supermarket": {"ped_clerk": 1}, "gym": {"ped_jogger": 1}, "dance": {"ped_beach": 1}, "garage": {"ped_mechanic": 1}, "office": {"ped_office": 2, "ped_business": 2},
	"warehouse": {"ped_worker": 1, "ped_driver": 1}, "hangar": {"ped_mechanic": 2, "ped_pilot": 1}, "church": {"ped_nun": 1}, "school": {"ped_teacher": 1},
	"terminal": {"ped_steward": 2, "ped_pilot": 1}, "hotel": {"ped_steward": 2, "ped_clerk": 1}, "storage": {"ped_guard": 1}, "parking": {"ped_guard": 1},
	"cinema": {"ped_waiter": 1}, "museum": {"ped_guard": 1}, "library": {"ped_teacher": 1}, "bank": {"ped_clerk": 2, "ped_guard": 1}, "cityhall": {"ped_mayor": 1, "ped_office": 1},
	"lobby": {"ped_guard": 2, "ped_granny": 1}}
const DROP_IN := {
	"office": {"ped_business": 3, "ped_office": 4, "ped_lady": 1, "ped_courier": 1}, "school": {"ped_student": 4, "ped_girl": 3}, "gym": {"ped_jogger": 3, "ped_punk": 1, "ped_beach": 1, "ped_mayor": 0.6},
	"garage": {"ped_driver": 2, "ped_biker": 2, "ped_lady": 1}, "warehouse": {"ped_driver": 2, "ped_mechanic": 1, "ped_business": 1}, "hangar": {"ped_pilot": 2, "ped_mechanic": 1},
	"church": {"ped_granny": 3, "ped_grandpa": 2, "ped_lady": 1, "ped_mayor": 0.6, "ped_business": 1}, "terminal": {"ped_business": 2, "ped_lady": 2, "ped_beach": 2, "ped_student": 1, "ped_steward": 1, "ped_pilot": 1},
	"dance": {"ped_lady": 2, "ped_girl": 2, "ped_granny": 1, "ped_punk": 1}, "museum": {"ped_teacher": 2, "ped_student": 2, "ped_lady": 1, "ped_grandpa": 1, "ped_mime": 1},
	"library": {"ped_student": 4, "ped_teacher": 1, "ped_grandpa": 1, "ped_granny": 1}, "hotel": {"ped_business": 2, "ped_beach": 2, "ped_lady": 2, "ped_pilot": 1},
	"storage": {"ped_driver": 1, "ped_punk": 1}}
const ANYONE := {"ped_lady": 3, "ped_business": 2, "ped_office": 3, "ped_student": 3, "ped_granny": 2, "ped_grandpa": 2, "ped_hair": 1, "ped_teacher": 1, "ped_punk": 1,
	"ped_beach": 1, "ped_girl": 1, "ped_mime": 0.5, "ped_nun": 0.5, "ped_farmer": 0.7, "ped_fisher": 0.5, "ped_police": 0.7, "ped_doctor": 0.7, "ped_driver": 0.7}
const AT_HOME := {"ped_granny": 3, "ped_grandpa": 3, "ped_lady": 1, "ped_teacher": 1, "ped_student": 2, "ped_girl": 1, "ped_hair": 1, "ped_punk": 1, "ped_farmer": 0.6,
	"ped_mime": 0.5, "ped_beach": 0.6, "ped_office": 1, "ped_clerk": 1}
const PRIVATE := ["bath", "bathroom", "bedroom", "wc", "nursery", "kids", "attic"]
## where one sits on it: [x, z, how high, turned (radians)]
const SEATS := {"cafe_chair": [[0.0, -0.02, 0.48, 0.0]], "dining_chair": [[0.0, -0.02, 0.49, 0.0]], "office_chair": [[0.0, -0.03, 0.49, 0.0]],
	"armchair": [[0.0, -0.08, 0.60, 0.0]], "couch": [[-0.48, -0.08, 0.56, 0.0], [0.48, -0.08, 0.56, 0.0]], "stool": [[0.0, 0.0, 0.73, 0.0]],
	"pew": [[-0.72, 0.0, 0.47, 0.0], [0.05, 0.0, 0.47, 0.0], [0.75, 0.0, 0.47, 0.0]], "school_desk": [[0.0, -0.36, 0.45, PI]], "barber_chair": [[0.0, -0.08, 0.51, 0.0]],
	"booth": [[-0.74, 0.12, 0.49, -PI * 0.5], [0.74, -0.1, 0.49, PI * 0.5]], "bench": [[-0.42, 0.0, 0.47, 0.0], [0.42, 0.0, 0.47, 0.0]],
	"cinema_seats": [[-0.6, -0.02, 0.49, 0.0], [0.0, -0.02, 0.49, 0.0]], "rocking_chair": [[0.0, -0.02, 0.54, 0.0]]}
## how full the chairs are, and what people do in them
const SITTING := {"cafe": [0.45, "eat"], "restaurant": [0.5, "eat"], "bakery": [0.4, "eat"], "office": [0.6, "desk"], "school": [0.7, "desk"], "church": [0.22, "sit"],
	"cinema": [0.4, "slouch"], "salon": [0.7, "sit"], "hotel": [0.4, "sit"], "terminal": [0.45, "sit"], "laundry": [0.4, "slouch"], "library": [0.45, "desk"],
	"books": [0.5, "sit"], "museum": [0.3, "sit"], "bank": [0.35, "sit"], "cityhall": [0.35, "sit"], "dance": [0.3, "sit"], "garage": [0.3, "slouch"]}

## Whoever is in room `root` of building `b` (the same people for everybody): `n` more at most.
func move_in(c: Crowd, b: int, theme: String, root: Node3D, rng: RandomNumberGenerator, n: int) -> void:
	if theme in PRIVATE or n <= 0:
		return
	var home := not STAFF.has(theme)
	var most := c.people.size() + n
	var xf := root.global_transform
	var turn := xf.basis.get_euler().y
	var spots: Array = root.get_meta("spots", [])
	var taken: Array = []
	# behind the counter first
	for s in spots:
		if c.people.size() >= most:
			return
		if not s[0] in ["keeper", "cook"]:
			continue
		if s[0] == "cook" and home and rng.randf() < 0.5:
			continue
		var kind := pick(AT_HOME, rng) if home else ("ped_chef" if s[0] == "cook" and theme in ["restaurant", "cafe", "bakery"] else pick(STAFF[theme], rng))
		var p := add_at(c, kind, rng.randi(), xf * (s[1] as Vector3), turn + float(s[2]), "cook" if s[0] == "cook" else _pose_of(["till", "till", "work", "clasp"], rng), 0.0, "", INSIDE + b * 64 + c.people.size())
		p.staff = not home
		taken.append(s[1])
		_settled(p)
	# hair's cut by one or two of them, whether the customer likes it or not
	var cuts := 0
	for s in spots:
		if s[0] != "snip" or cuts >= 2 or c.people.size() >= most - 1:
			continue
		cuts += 1
		var p := add_at(c, "ped_hair", rng.randi(), xf * (s[1] as Vector3), turn + float(s[2]), "work", 0.0, "", INSIDE + b * 64 + c.people.size())
		p.staff = true
		taken.append(s[1])
		_settled(p)
	# then the chairs
	var sit: Array = SITTING.get(theme, [0.3 if home else 0.0, "sit"])
	for ch in root.get_children():
		var model := String(ch.get_meta("kind", ""))
		if not SEATS.has(model):
			continue
		for e in SEATS[model]:
			var q: Transform3D = (ch as Node3D).transform
			var minded: bool = model == "barber_chair" and taken.any(func(o: Vector3) -> bool: return o.distance_to(q.origin) < 0.9)
			if (rng.randf() > float(sit[0]) and not minded) or c.people.size() >= most:
				continue
			var at: Vector3 = q * Vector3(e[0], 0, e[1])
			at.y = 0.035
			var kind := _sitter(AT_HOME if home else DROP_IN.get(theme, ANYONE), rng)
			var pose := String(sit[1])
			if model in ["armchair", "couch", "bench", "rocking_chair", "barber_chair"] and pose in ["eat", "desk"]:
				pose = "sit"
			var p := add_at(c, kind, rng.randi(), xf * at, turn + q.basis.get_euler().y + float(e[3]), pose, float(e[2]), "", INSIDE + b * 64 + c.people.size())
			if pose == "sit" and rng.randf() < 0.4 and p.node.hold == "":
				p.node.hold = "phone2"
			p.chair = ch
			p.chair_at = (ch as Node3D).global_position
			taken.append(at)
			_settled(p)
	# and who's just looking round
	for s in spots:
		if c.people.size() >= most:
			return
		if s[0] != "guest" or taken.any(func(o: Vector3) -> bool: return o.distance_to(s[1]) < 0.75):
			continue
		if home and rng.randf() < 0.6:
			continue
		var p := add_at(c, pick(AT_HOME if home else DROP_IN.get(theme, ANYONE), rng), rng.randi(), xf * (s[1] as Vector3), turn + float(s[2]),
			_pose_of(["stand", "cross", "reach", "behind", "akimbo"], rng), 0.0, "", INSIDE + b * 64 + c.people.size())
		p.looks_about = rng.randf_range(2.0, 9.0)
		taken.append(s[1])
		_settled(p)


## Drill Guy, at it. He's never done.
func driller(c: Crowd, b: int, at: Vector3, yaw: float) -> Node3D:
	var p := add_at(c, "ped_drill", 0, at, yaw, "drill", 0.0, "", INSIDE + b * 64)
	p.staff = true
	var tool := Node3D.new()
	tool.name = "Drill"
	var body := Art.flat(Color("#FFC93C"), 0.45)
	var dark := Art.flat(Color("#23262B"), 0.6)
	var steel := Art.flat(Color("#B8BEC6"), 0.3, 0.8)
	Art.mesh_box(tool, Vector3(0, 0.02, -0.02), Vector3(0.062, 0.075, 0.19), body, Basis(), 0.018)
	Art.mesh_box(tool, Vector3(0, 0.02, 0.078), Vector3(0.056, 0.068, 0.03), dark, Basis(), 0.012)
	Art.mesh_box(tool, Vector3(0, -0.07, 0.035), Vector3(0.036, 0.13, 0.045), dark, Basis(Vector3.RIGHT, 0.22), 0.012)
	Art.mesh_box(tool, Vector3(0, -0.145, 0.05), Vector3(0.06, 0.045, 0.1), dark, Basis(), 0.012)
	Art.mesh_box(tool, Vector3(0, 0.02, -0.14), Vector3(0.04, 0.04, 0.06), dark, Basis(), 0.014)
	Art.mesh_box(tool, Vector3(0, 0.02, -0.25), Vector3(0.012, 0.012, 0.17), steel, Basis(), 0.0)
	tool.position = Vector3(0.05, 1.21, -0.33)
	p.node.add_child(tool)
	p.tool = tool
	_settled(p)
	return tool


## (lit by the lamps in there, and not by the sun through the roof)
func _settled(p: Person) -> void:
	Art.indoors(p.node)
	p.node.phase = p.clock


## The building's shut again.
func move_out(c: Crowd) -> void:
	for p: Person in c.people.duplicate():
		_leave(p)
	crowds.erase(c)


## Somebody who's in there, the nearest to `pos`.
func one_in(c: Crowd, pos: Vector3) -> Person:
	var best: Person = null
	for p: Person in c.people:
		if p.state != DOWN and not p.fresh and (best == null or p.at.distance_squared_to(pos) < best.at.distance_squared_to(pos)):
			best = p
	return best


# ------------------------------------------------------------------ the line they walk

func _sample(c: Crowd, s: float, side: float) -> Vector3:
	s = fposmod(s, c.length)
	var lo := 0
	var hi := c.cum.size() - 1
	while hi - lo > 1:
		var mid := (lo + hi) >> 1
		if c.cum[mid] <= s:
			lo = mid
		else:
			hi = mid
	var a := c.pts[lo]
	var b := c.pts[hi]
	var seg := c.cum[hi] - c.cum[lo]
	var d := (b - a) / maxf(seg, 0.001)
	if not c.bend.is_empty():
		var x := s / BEND
		var i := int(x)
		var n := c.bend.size()
		side += lerpf(c.bend[i % n], c.bend[(i + 1) % n], x - i)
	return a.lerp(b, (s - c.cum[lo]) / maxf(seg, 0.001)) + Vector3(-d.z, 0, d.x) * side


## Feels its way along the line once, when somebody first comes near: where a lamp, a bench or a
## pile of crates is in the way, the line goes round it.
func _feel(c: Crowd) -> void:
	var space := get_world_3d().direct_space_state
	var q := PhysicsShapeQueryParameters3D.new()
	var cap := CapsuleShape3D.new()
	cap.radius = 0.34
	cap.height = 1.3
	q.shape = cap
	q.collision_mask = 1 | 16
	var n := int(ceil(c.length / BEND))
	var raw := PackedFloat32Array()
	raw.resize(n)
	var none := PackedFloat32Array()
	var last := 0.0
	c.bend = none
	for i in n:
		if c.over.any(func(o: Array) -> bool: return i * BEND > o[0] and i * BEND < o[1]):
			continue               # (on the road: whatever stands there now won't for long)
		var best := 0.0
		var cost := INF
		for o in [0.0, 0.35, -0.35, 0.7, -0.7, 1.05, -1.05, 1.4, -1.4]:
			var k := absf(o) + 0.8 * absf(o - last)
			if k >= cost:
				continue
			var p := _sample(c, i * BEND, o)
			q.transform = Transform3D(Basis(), p + Vector3(0, 0.98, 0))
			if space.intersect_shape(q, 1).is_empty():
				cost = k
				best = o
		raw[i] = best
		last = best
	# give way in good time, and gently
	c.bend.resize(n)
	for i in n:
		var a := 0.0
		for k in [-1, 0, 1]:
			var v := raw[(i + k + n) % n]
			if absf(v) > absf(a):
				a = v
		c.bend[i] = a
	for pass_ in 2:
		var old := c.bend.duplicate()
		for i in n:
			c.bend[i] = (old[(i + n - 1) % n] + old[i] * 2.0 + old[(i + 1) % n]) * 0.25


# ------------------------------------------------------------------ drawing them

func _process(delta: float) -> void:
	var t0 := Time.get_ticks_usec()
	_do_process(delta)
	Net.slow(t0, "people frame", 6.0)


func _do_process(delta: float) -> void:
	if world == null:
		return
	var cam := get_viewport().get_camera_3d()
	if cam == null:
		return
	var eye := cam.global_position
	# their clock is the game's, but it runs without steps
	var t: float = world.time
	_clock = t if absf(t - _clock) > 0.3 else _clock + delta + (t - _clock) * minf(1.0, delta * 2.0)
	_frame += 1
	var far: float = 95.0 * [1.0, 1.4, 1.9, 2.5][Net.gfx]
	var me: Node3D = world.local_player()
	var ahead := -cam.global_basis.z
	var fast := clampi(roundi(Engine.get_frames_per_second() / 60.0), 1, 4)     # (twice the frames: every other one will do)
	for i in range(_done.size() - 1, -1, -1):
		if (_done[i] as Crowd).people.is_empty():
			crowds.erase(_done[i])
			_done.remove_at(i)
	_about_age += 1
	if _about_age > 12 or _about_n != crowds.size() or _about_far != far or eye.distance_squared_to(_about_eye) > 64.0:
		_about_age = 0
		_about_n = crowds.size()
		_about_far = far
		_about_eye = eye
		_about.clear()
		for c: Crowd in crowds:
			if Vector2(eye.x - c.center.x, eye.z - c.center.z).length() < far + c.reach + 9.0:
				_about.append(c)
			elif c.shown:
				_hide(c)
	for c: Crowd in _about:
		var d := Vector2(eye.x - c.center.x, eye.z - c.center.z).length()
		if d > far + c.reach:
			if c.shown:
				_hide(c)
			continue
		if not c.shown:
			c.shown = true
			c.nap = 1
			if c.length > 0.0 and c.bend.is_empty():
				_feel(c)
		# (where they're all far off, most of them have no turn anyhow: straight to those who have. Now and then all
		# of them are asked how far off they are)
		var step := c.nap if (_frame + int(c.center.x)) % 30 != 0 else 1
		var i := c.people.size() - 1
		i -= posmod(i + _frame, step)
		c.nap = 99 if step == 1 else step
		for i_ in range(i, -1, -step):
			i = i_
			var p: Person = c.people[i]
			c.nap = mini(c.nap, p.every)
			if p.duty > 0 and not _back_on_the_beat(p, eye, ahead):
				continue
			# those further off, and whoever's behind the camera, only take their turn now and then
			if p.every > 1 and (_frame + i) % p.every != 0 and p.state != DOWN and not p.fresh:
				continue
			p.clock += delta * p.every
			if p.state == DOWN:
				p.every = 1
				p.lag += p.speed * delta
				p.at = p.node.global_position
				for t0 in [1.6, 5.0]:
					if p.hurt > t0 * 0.12 and p.down_t < t0 and p.down_t + delta >= t0:
						_say(p, "ped_groan")
				p.down_t += delta
				if p.pet != null and p.pet.visible:
					p.pet.act("scared")
					p.pet.step(delta)
				_fly_off(p, delta)
				continue
			var dist := eye.distance_to(p.at) if not p.fresh else 0.0
			_move(p, delta * p.every, dist, far, me, cam)
			p.every = 1 if dist < 45.0 else 3 * fast if dist < 90.0 else 6 * fast
			if p.guest and p.clock > 25.0 and p.state != DOWN and (dist > 70.0 or dist > 30.0 and (p.at - eye).dot(ahead) < 0.0):
				_leave(p)
				continue
			if p.every == 1 and dist > 14.0 and (p.at - eye).dot(ahead) < dist * 0.3:
				p.every = 3 * fast


## Where one of those who are always about would be now, whether or not anybody sees them.
func place_of(p: Person) -> Vector3:
	if not p.fresh:
		return p.at
	return _sample(p.crowd, p.s0 + (world.time * p.speed - p.lag) * p.dir, p.side * p.dir) if p.path else p.spot


## An officer who was walking about (or having a coffee) is after somebody: police.gd has a figure of its own for that,
## and this one's not to be seen till it's over.
func on_duty(p: Person) -> void:
	p.duty = 1
	p.fresh = true
	p.node.visible = false
	p.away = Vector3.ZERO
	p.mood = ""
	p.mood_t = 0.0
	p.leap_t = 0.0
	p.panic = 0.0
	p.hits = 0
	p.next = []


func off_duty(p: Person) -> void:
	if p.duty == 1:
		p.duty = 2
		p.back_at = _clock + 20.0


## Back where they always are, as soon as nobody sees them turn up there out of nowhere.
func _back_on_the_beat(p: Person, eye: Vector3, ahead: Vector3) -> bool:
	if p.duty == 1 or _clock < p.back_at:
		return false
	var d := place_of(p) - eye
	if d.length_squared() < 4900.0 and (d.length_squared() < 200.0 or d.normalized().dot(ahead) > 0.3):
		return false
	p.duty = 0
	return true


func _hide(c: Crowd) -> void:
	c.shown = false
	for i in range(c.people.size() - 1, -1, -1):
		var p: Person = c.people[i]
		if p.state == DOWN:
			c.shown = true
			continue
		if p.guest or p.errand == "stroll":
			_leave(p)
			continue
		p.node.visible = false
		p.fresh = true
		p.away = Vector3.ZERO
		p.mood_t = 0.0
		p.panic = 0.0
		p.next = []
		p.limp_t = minf(p.limp_t, 0.01)
		if p.errand == "help":
			p.errand = ""
		if p.pet != null:
			p.pet.visible = false
		if p.line != null:
			p.line.visible = false
		if p.balloon != null:
			p.balloon.visible = false


func _move(p: Person, delta: float, dist: float, far: float, me: Node3D, cam: Camera3D) -> void:
	var f := p.node
	# standing for a moment, running for their life, or just walking
	var busy := p.mood_t > 0.0 or p.leap_t > 0.0 or p.errand == "help" or p.errand == "acts"
	if p.limp_t > 0.0:
		p.limp_t -= delta
		p.lag += p.speed * delta * p.go * 0.5
		if p.limp_t <= 0.0:
			f.hold = p.held
	p.go = move_toward(p.go, 0.0 if busy or p.wait else 1.0, delta * 3.5)
	var run := 0.0
	if p.panic > 0.0 and not busy:
		p.panic -= delta
		run = 4.3 * float(f.size)
		p.go = 1.0
	p.lag += p.speed * delta * (1.0 - p.go)
	if run > 0.0:
		p.lag -= (run - p.speed) * delta
	var base := p.spot
	if p.path and p.fresh and not p.crowd.over.is_empty():
		_off_the_road(p)
	if p.path:
		base = _sample(p.crowd, p.s0 + (_clock * p.speed - p.lag) * p.dir, p.side * p.dir)
	if p.leap_t > 0.0:
		p.away += p.leap * delta
		p.leap_t -= delta
	elif p.away != Vector3.ZERO and p.mood_t <= 0.0 and p.errand == "":
		p.away = p.away.move_toward(Vector3.ZERO, maxf(1.25 if p.limp_t <= 0.0 else 0.75, run) * delta)
	if p.errand != "":
		_errand(p, delta, dist, cam)
	if p.mood == "guard" and p.mood_t > 0.0:
		_fight(p, delta, base, me)
	var to := base + p.away
	var step := to - p.at
	step.y = 0.0
	var l := step.length()
	if p.fresh or l > 3.0 + 8.0 * delta:
		p.fresh = false
		p.at = to
		if p.path:
			var ahead := _sample(p.crowd, p.s0 + (_clock * p.speed - p.lag + 0.6) * p.dir, p.side * p.dir) - to
			p.yaw = atan2(-ahead.x, -ahead.z)
		else:
			p.yaw = p.yaw0
		if p.pet != null:
			p.pet_at = to + Basis(Vector3.UP, p.yaw) * Vector3(0.45, 0, -0.7)
			p.pet_yaw = p.yaw
		l = 0.0
		dist = cam.global_position.distance_to(to)
	p.at = to
	var seen := dist < far and dist > shy
	if f.visible != seen:
		f.visible = seen
	if not seen:
		if p.pet != null:
			p.pet.visible = false
			p.line.visible = false
		if p.balloon != null:
			p.balloon.visible = false
			p.line.visible = false
		return
	var v := l / maxf(delta, 0.0001)
	var y := p.lift if v < 0.3 and p.away.length_squared() < 0.04 else 0.0
	if p.hop >= 0.0:
		p.hop += delta
		y += maxf(0.0, sin(p.hop * PI / 0.36)) * 0.30 if p.hop < 0.36 else 0.0
		if p.hop > 0.36:
			p.hop = -1.0
	if p.leap_t > 0.0:
		y += sin(clampf(p.leap_t / 0.5, 0.0, 1.0) * PI) * 0.35
	if v > 0.22 and p.leap_t <= 0.0:
		p.gone += l
		p.yaw = lerp_angle(p.yaw, atan2(-step.x, -step.z), 1.0 - exp(-delta * (9.0 if v < 2.5 else 14.0)))
		var g := p.gait
		if p.panic > 0.0 or p.errand == "run":
			g = "flee"
		elif p.limp_t > 0.0 and v < 2.0:
			g = "limp"
		elif v > 2.3 and g != "run":
			g = "run"
		elif v < 0.55 and g != "old":
			g = "old"
		f.walk(g, p.gone)
	else:
		if p.leap_t > 0.0:
			f.act("flail")
		elif p.mood_t > 0.0:
			f.act(p.mood)
		elif p.path:
			f.act(p.pose)
		else:
			if p.looks_about > 0.0 or p.chair != null or p.staff:
				_at_home(p, delta, me)
			f.act(p.pose)
			p.yaw = lerp_angle(p.yaw, p.yaw0, 1.0 - exp(-delta * 6.0))
		if (p.mood_t > 0.0 or p.leap_t > 0.0) and is_instance_valid(p.foe):
			var w := p.foe.global_position - to
			if p.mood in ["fist", "guard", "punch", "akimbo", "cross", "wave", "stand", "point", "film", "film1", "shock", "shock1", "kneel", "reach"] and w.length_squared() > 0.1:
				p.yaw = lerp_angle(p.yaw, atan2(-w.x, -w.z), 1.0 - exp(-delta * 8.0))
	if p.mood_t > 0.0 and p.leap_t <= 0.0:
		p.mood_t -= delta
		if p.mood_t <= 0.0:
			_next_mood(p)
	f.transform = Transform3D(Basis(Vector3.UP, p.yaw), to + Vector3(0, y, 0))
	if p.wet:
		_swims(p, f, to, v > 0.22)
	if p.tool != null:
		p.tool.visible = p.mood_t <= 0.0 and p.leap_t <= 0.0
	if dist < 20.0:
		# they look at you, or at whoever they're with
		var near := me != null and me.global_position.distance_squared_to(to) < 30.0
		f.watching = me if near else (p.with_.node if p.with_ != null and p.with_.state != DOWN and fmod(p.clock, 9.0) < 5.5 else null)
		if p.with_ != null and not near and f.talk <= 0.0 and randf() < delta * 0.25:
			f.speak(randf_range(1.0, 3.2))
	if p.pet != null:
		_walk_dog(p, delta, dist)
	elif p.balloon != null:
		_hold_balloon(p, delta, dist)


const SEA := -1.2

## Somebody on their way back out of the sea: the crawl, or treading water, till there's something to stand on.
func _swims(p: Person, f: Node3D, to: Vector3, goes: bool) -> void:
	var ray := PhysicsRayQueryParameters3D.create(Vector3(to.x, 2.5, to.z), Vector3(to.x, SEA - 1.0, to.z), 1)
	var hit := get_world_3d().direct_space_state.intersect_ray(ray)
	if not hit.is_empty():
		f.transform.origin.y = maxf(float(hit["position"].y), to.y) if float(hit["position"].y) > -0.3 else float(hit["position"].y)
		if p.away.length_squared() < 0.1 or float(hit["position"].y) > -0.3:
			p.wet = false
			f.transform.origin.y = to.y
		return
	if goes:
		f.walk("crawl", p.gone * 1.4)
	else:
		f.walk("tread", _clock * 0.8)
	var b := Basis(Vector3.UP, p.yaw) * Basis(Vector3.RIGHT, -1.42 if goes else -0.12)
	f.transform = Transform3D(b, Vector3(to.x, SEA + 0.08 + 0.04 * sin(_clock * 1.9 + p.yaw), to.z) - b * Vector3(0, 1.5 * f.size, 0))


## Indoors: the staff greet whoever walks in, the customers look at one thing after another, and
## nobody stays sitting on a chair that's gone.
func _at_home(p: Person, delta: float, me: Node3D) -> void:
	if p.chair_at != Vector3.ZERO and (not is_instance_valid(p.chair) or p.chair.global_position.distance_squared_to(p.chair_at) > 0.06):
		p.chair = null
		p.chair_at = Vector3.ZERO
		p.lift = 0.0
		p.pose = "stand"
		p.looks_about = 4.0
		p.mood = "scared"
		p.mood_t = 1.4
		p.node.open_wide(1.0)
		return
	if p.looks_about > 0.0:
		p.looks_about -= delta
		if p.looks_about <= 0.0:
			p.looks_about = randf_range(5.0, 12.0)
			p.pose = ["stand", "reach", "cross", "stand", "behind", "akimbo", "reach"][randi() % 7]
			p.yaw0 += randf_range(-0.9, 0.9)
	if p.staff and p.say_cd <= 0.0 and me != null and me.seat < 0 and me.global_position.distance_squared_to(p.at) < 20.0:
		p.say_cd = 75.0
		p.mood = "wave"
		p.mood_t = 1.5
		p.foe = me
		_say(p, "ped_hello")


func _next_mood(p: Person) -> void:
	if p.phone != null and is_instance_valid(p.phone):
		p.phone.visible = false
	if not p.next.is_empty():
		var e: Array = p.next.pop_front()
		p.mood = e[0]
		p.mood_t = e[1]
		if p.phone != null and is_instance_valid(p.phone):
			p.phone.visible = p.mood.begins_with("film")
		if e[2] != "":
			_say(p, e[2])
		return
	match p.mood:
		"cower", "scared", "flail":
			if p.cross > 0.0:
				p.mood = "fist"
				p.mood_t = 1.8
				p.cross = 0.0
				return
	p.mood = ""


func _walk_dog(p: Person, delta: float, dist: float) -> void:
	var pet := p.pet
	pet.visible = dist < 90.0
	p.line.visible = dist < 32.0
	if not pet.visible:
		return
	var side := Basis(Vector3.UP, p.yaw)
	var want := p.at + side * Vector3(0.42 + 0.12 * sin(p.clock * 0.7), 0, -0.95 + 0.25 * sin(p.clock * 0.4))
	var d := want - p.pet_at
	d.y = 0.0
	var v := clampf(d.length() * 2.6, 0.0, 6.0)
	if d.length() > 6.0:
		p.pet_at = want
		v = 0.0
	if d.length() < 0.16 and p.go < 0.3:
		v = 0.0
	p.pet_v = lerpf(p.pet_v, v, 1.0 - exp(-delta * 6.0))
	if p.pet_v > 0.25 and d.length() > 0.02:
		p.pet_at += d.normalized() * minf(p.pet_v * delta, d.length())
		p.pet_gone += p.pet_v * delta
		p.pet_yaw = lerp_angle(p.pet_yaw, atan2(-d.x, -d.z), 1.0 - exp(-delta * 7.0))
		pet.walk(p.pet_gone, p.pet_v)
	else:
		pet.act("scared" if p.mood == "scared" or p.panic > 0.0 else ("sit" if fmod(p.clock, 14.0) > 5.0 else "sniff"))
	pet.transform = Transform3D(Basis(Vector3.UP, p.pet_yaw), p.pet_at)
	pet.watching = p.node.watching if p.node.watching != null else p.node
	if dist < 45.0 or _frame % 3 == 0:
		pet.step(delta if dist < 45.0 else delta * 3.0)
	if near_dog(p, delta):
		_woof(p)
	if p.line.visible:
		var f := p.node
		var hand: Vector3 = f.global_transform * ((f.sk as Skeleton3D).get_bone_global_pose(Folk.HAND_R) * (Vector3(0, -0.07, 0) * float(f.size)))
		var neck: Vector3 = pet.global_transform * (pet.sk as Skeleton3D).get_bone_global_pose(Folk.HEAD).origin
		_stretch(p.line, hand, neck)


## The balloon hangs back a little when they walk, and swings on when they stop.
func _hold_balloon(p: Person, delta: float, dist: float) -> void:
	var b := p.balloon
	b.visible = dist < 110.0
	p.line.visible = dist < 32.0
	if not b.visible:
		return
	var f := p.node
	var hand: Vector3 = f.global_transform * ((f.sk as Skeleton3D).get_bone_global_pose(Folk.HAND_R) * (Vector3(0, -0.07, 0) * float(f.size)))
	var was := b.global_position
	if was.distance_squared_to(hand) > 9.0:
		b.global_position = hand + Vector3(0, 0.95, 0)
		p.balloon_v = Vector3.ZERO
		return
	var dt := minf(delta, 0.05)
	var wind := Vector3(sin(p.clock * 0.9) * 0.5, 0, cos(p.clock * 0.6) * 0.4)
	p.balloon_v += (Vector3(0, 4.0, 0) + wind) * dt
	p.balloon_v *= exp(-dt * 1.8)
	var to := was + p.balloon_v * dt
	var d := to - hand
	if d.length() > 1.0:
		to = hand + d.normalized()
		p.balloon_v = (to - was) / maxf(dt, 0.001)
	b.global_position = to
	b.basis = Basis(Quaternion(Vector3.UP, (to - hand).normalized().slerp(Vector3.UP, 0.4)))
	_stretch(p.line, hand, to - b.basis.y * 0.22)


## Let go of: up, up and away.
func _fly_off(p: Person, delta: float) -> void:
	if p.balloon == null or not p.balloon.visible:
		return
	p.line.visible = false
	p.balloon_v = p.balloon_v.lerp(Vector3(0.7, 2.4, 0.3), minf(1.0, delta))
	p.balloon.global_position += p.balloon_v * delta


# ------------------------------------------------------------------ what happens to them

func _say(p: Person, group: String) -> void:
	if world == null or world.get("voice") == null or p.kind == "":
		return
	if p.kind == "ped_mime":
		group = "mime"           # silent outrage, in asterisks
	elif OWN_LINES.has(p.kind) and group in ["ped_hit", "ped_thrown", "ped_bump", "ped_punch"] and randf() < 0.65 and world.voice.count(OWN_LINES[p.kind]) > 0:
		group = OWN_LINES[p.kind]
	world.voice.at(p.node, group, world.voice.pick(group), "Mime" if p.kind == "ped_mime" else "", Color("#FFE7BF"))


## A horn nearby: those within earshot jump, and one of them has something to say.
func on_honk(pos: Vector3) -> void:
	var said := false
	for p: Person in _near(pos, 14.0):
		if p.state == DOWN or p.leap_t > 0.0:
			continue
		p.hop = 0.0
		p.foe = _nearest_vehicle(p.at)
		if p.path and p.mood_t <= 0.0:
			if randf() < 0.4:
				p.mood = "scared"
				p.mood_t = 0.7
				p.cross = 1.0 if randf() < 0.5 else 0.0
			else:
				p.lag -= 1.2 * p.speed      # a startled little hurry
		if not said:
			said = true
			_say(p, "ped_honk")


func _nearest_vehicle(at: Vector3) -> Node3D:
	var best: Node3D = null
	var d := 400.0
	for v in world.vehicles:
		if v != null and is_instance_valid(v) and (v as Node3D).global_position.distance_squared_to(at) < d:
			d = (v as Node3D).global_position.distance_squared_to(at)
			best = v
	return best


## Everybody within `r` of a place who's being shown.
func _near(pos: Vector3, r: float) -> Array:
	var out: Array = []
	# (close to the camera the short list will do)
	var among: Array = _about if r < 30.0 and pos.distance_squared_to(_about_eye) < 900.0 and _about_n == crowds.size() else crowds
	for c: Crowd in among:
		if not c.shown or Vector2(pos.x - c.center.x, pos.z - c.center.z).length() > c.reach + r + 12.0:
			continue
		for p: Person in c.people:
			if not p.fresh and p.at.distance_squared_to(pos) < r * r:
				out.append(p)
	return out


## Somebody's just picked up a thing of theirs at `pos`, and is walking off with it.
func robbed(pos: Vector3) -> void:
	var best: Person = null
	for p: Person in _near(pos, 8.0):
		if p.state == DOWN or p.leap_t > 0.0 or p.path or absf(p.at.y - pos.y) > 2.0:
			continue
		if best == null or p.at.distance_squared_to(pos) < best.at.distance_squared_to(pos):
			best = p
	if best != null:
		if best.mood_t <= 0.0:
			best.mood = "fist" if randf() < 0.6 else "scared"
			best.mood_t = 2.4
		_say(best, "ped_robbed")


## Something to clap for at `pos`.
func applaud(pos: Vector3, r: float, secs := 5.0) -> void:
	for p: Person in _near(pos, r):
		if p.state != DOWN and p.leap_t <= 0.0 and p.mood_t <= 0.0 and p.panic <= 0.0:
			p.mood = "cheer" if not p.kind in CANES else "fist"
			p.mood_t = secs * randf_range(0.5, 1.0)


## Something terrible at `pos`: those near it run, those who sit there duck.
func scare(pos: Vector3, r: float, secs := 6.0) -> void:
	for p: Person in _near(pos, r):
		if p.state != ON:
			continue
		if p.path:
			# away from it, whichever way round the block that is
			var s := p.s0 + (_clock * p.speed - p.lag) * p.dir
			var a := _sample(p.crowd, s + 2.0, 0.0).distance_squared_to(pos)
			var b := _sample(p.crowd, s - 2.0, 0.0).distance_squared_to(pos)
			_turn(p, 1.0 if a > b else -1.0)
			p.panic = secs * randf_range(0.7, 1.2)
			p.mood_t = 0.0
		else:
			p.mood = "cower" if p.lift < 0.2 else "eek"
			p.mood_t = secs * randf_range(0.4, 0.8)
			if p.mood == "cower" and p.crowd != extras:
				# (and then they can't believe it, and somebody has to be told)
				p.next = [[_show_it(p, "shock"), randf_range(1.5, 4.0), ""], [["akimbo", "phone", "cross", "phone"][randi() % 4], randf_range(5.0, 12.0), ""]]
		if randf() < 0.3:
			p.node.open_wide(1.5)


## Turns round without jumping to another place on the line.
func _turn(p: Person, way: float) -> void:
	if p.dir == way:
		return
	var s := p.s0 + (_clock * p.speed - p.lag) * p.dir
	p.dir = way
	p.s0 = s - (_clock * p.speed - p.lag) * way


## Knocked over by something that came along at `vel` (m/s).
## Something blew up at `at`: whoever's within `r` metres is thrown, everybody further off runs.
func blast(at: Vector3, r: float, seed: int) -> void:
	var said := false
	for p: Person in _near(at, r):
		if p.state == DOWN:
			continue
		var d := p.at + Vector3(0, 0.9, 0) - at
		var k := clampf(1.0 - d.length() / r, 0.0, 1.0)
		d.y = 0.0
		p.hits += 1
		p.hurt = k
		knock(p, d.normalized() * lerpf(2.5, 11.0, k) + Vector3(0, lerpf(2.0, 7.0, k), 0), 3.0 + 6.0 * k, "", 2.4 + 2.0 * k)
		if k > 0.35:
			for g in p.node.find_children("*", "GeometryInstance3D", true, false):
				(g as GeometryInstance3D).set_instance_shader_parameter("soot", 0.85)
	scare(at, r * 5.0, 9.0)
	for p: Person in _near(at, r * 2.6):
		if not said and p.state == ON:
			said = true
			_say(p, "ped_boom")


## The floor's gone from under whoever stood or sat in `where`: down they come (to height `down`), and
## wherever that is they stay from now on.
func floor_gone(where: AABB, vel: Vector3, down := 0.0) -> void:
	var said := false
	for c: Crowd in crowds:
		if c.people.is_empty() or Vector2(where.get_center().x - c.center.x, where.get_center().z - c.center.z).length() > c.reach + where.size.length() * 0.5 + 6.0:
			continue
		for p: Person in c.people:
			if p.path or p.spot.y < down + 1.2 or not where.grow(0.35).has_point(p.spot + Vector3(0, 0.15, 0)):
				continue
			var at := p.spot
			p.spot.y = down
			p.lift = 0.0
			p.pose = "cower"
			p.chair = null
			if not c.shown or p.fresh:
				continue
			p.at = Vector3(at.x, p.at.y, at.z)
			p.hits += 1
			knock(p, vel + Vector3(randf_range(-0.8, 0.8), 0.6, randf_range(-0.8, 0.8)), randf_range(1.0, 3.0), "" if said else "ped_boom", 3.0)
			said = true


## A piece of wall `wide` to either side of `at` comes in at `vel`: whoever's right behind it goes down with it.
func bricks(at: Vector3, vel: Vector3, wide: float) -> void:
	var v := Vector3(vel.x, 0, vel.z)
	if v.length() < 2.5:
		return
	var dir := v.normalized()
	for p: Person in _near(at, wide + 2.4):
		if p.state == DOWN:
			continue
		var d := p.at - at
		d.y = 0.0
		var along := d.dot(dir)
		if along < -0.4 or along > 2.0 or absf(d.dot(dir.cross(Vector3.UP))) > wide:
			continue
		if QUICK.has(p.kind):
			_jump_clear(p, vel, d, wide)
			continue
		p.hits += 1
		p.hurt = clampf(v.length() * 0.05, 0.25, 0.8)
		p.chair = null
		p.chair_at = Vector3.ZERO
		knock(p, v * 0.45 + Vector3(0, 1.6, 0), 3.0, "ped_hit", 2.0 + p.hurt * 3.0)


## Something heavy came down on whoever was in `where`.
func crushed(where: AABB, vel: Vector3) -> void:
	for p: Person in _near(where.get_center(), where.size.length() * 0.5 + 0.5):
		if p.state != DOWN and where.grow(0.3).has_point(p.at + Vector3(0, 1.2, 0)):
			p.hits += 1
			p.hurt = 0.7
			knock(p, Vector3(vel.x * 0.4, 0.8, vel.z * 0.4), 2.0, "ped_hit", 2.6)


func knock(p: Person, vel: Vector3, spin: float, group := "ped_hit", limp := 1.6, run_over := {}) -> void:
	if p.state == DOWN:
		return
	p.state = DOWN
	p.crowd.nap = 1
	p.down_t = 0.0
	p.next = []
	if not _floored.has(p):
		_floored.append(p)
	if p.errand == "help":
		p.errand = ""
	if p.phone != null and is_instance_valid(p.phone):
		p.phone.visible = false
	p.leap_t = 0.0
	p.mood_t = 0.0
	if p.balloon != null and p.balloon.visible:
		_bye_balloon(p)
	p.node.visible = true
	var r := Ragdoll.drop(p.node, vel, spin, _up_again.bind(p), limp, run_over)
	if p.hurt > 0.0:
		r.up_as = "dazed"
	if group != "":
		_say(p, group)
	if world.sfx != null:
		world.sfx.play_at("punch" if group == "ped_punch" else "bonk", p.at + Vector3(0, 0.9, 0), clampf(-6.0 + vel.length() * 0.5, -6.0, 3.0), randf_range(0.9, 1.25))
	if p.pet != null:
		_woof(p)


## A dog has something to say to whoever comes close, now and then.
func near_dog(p: Person, delta: float) -> bool:
	_woof_cd -= delta
	if _woof_cd > 0.0 or p.node.watching == null or not p.node.watching is CharacterBody3D or p.pet_at.distance_squared_to((p.node.watching as Node3D).global_position) > 9.0:
		return false
	_woof_cd = randf_range(5.0, 14.0)
	return randf() < 0.6


var _woof_cd := 3.0

func _woof(p: Person) -> void:
	p.pet.bark()
	if world.sfx != null:
		world.sfx.play_at("woof", (p.pet as Node3D).global_position + Vector3(0, 0.3, 0), -5.0, randf_range(0.9, 1.25))


## (it's gone for good; the next one is a new one)
func _bye_balloon(p: Person) -> void:
	var b := p.balloon
	var free := b.duplicate() as MeshInstance3D
	add_child(free)
	free.global_transform = b.global_transform
	var tw := free.create_tween()
	tw.tween_property(free, "position", free.position + Vector3(9.0, 42.0, 5.0), 16.0).set_trans(Tween.TRANS_SINE)
	tw.tween_callback(free.queue_free)
	b.visible = false
	p.line.visible = false


func _up_again(at: Vector3, yaw: float, p: Person) -> void:
	if p.gone_for_good:
		return
	p.state = ON
	p.yaw = yaw
	var base := p.spot
	if p.path:
		base = _sample(p.crowd, p.s0 + (_clock * p.speed - p.lag) * p.dir, p.side * p.dir)
	if at.y < -0.9 and absf(base.y) < 3.0 and at.distance_to(base) < 90.0:
		p.wet = true             # (fell off the quay: they swim for it)
	elif at.y < -0.5 or at.distance_to(base) > 60.0:
		at = base
	p.away = at - base
	p.away.y = 0.0
	p.at = base + p.away
	p.go = 0.0
	p.mood = "cower"
	p.mood_t = 0.9
	p.panic = 0.0
	if p.hits >= 2 and FIGHTERS.has(p.kind) == false:
		p.panic = 6.0
	p.hits = 0
	p.cross = 1.0
	if p.hurt > 0.0:
		# sits there for a bit, gets up in stages, says what has to be said, and limps on
		p.panic = 0.0
		p.cross = 0.0
		p.mood = "dazed"
		p.mood_t = 1.1 + 2.8 * p.hurt
		p.next = [["kneel", 0.45, ""], ["hurt", 1.2 + p.hurt, "ped_after" if p.errand == "" else ""]]
		if p.errand == "":
			p.next.append(["point" if randf() < 0.5 else "fist", 2.0, ""])
		if p.limp_t <= 0.0:
			p.held = p.node.hold
		p.limp_t = 7.0 + 26.0 * p.hurt
		if not p.held in ["pram", "cane"]:
			p.node.hold = "ache"
		p.hurt = 0.0
	if p.errand == "thrown":
		p.errand = "angry"
		p.clock = 0.0
		p.mood_t = 0.8
	elif p.errand == "police":
		# (that's not going to stop them)
		p.next = []
		p.mood_t = minf(p.mood_t, 2.2)
		p.limp_t = minf(p.limp_t, 9.0)
		p.goal = p.at
		p.drift = Vector3.ZERO
	if p.waits > 0.0:
		p.mood = "dazed"
		p.mood_t = p.waits


# ------------------------------------------------------------------ the physics of it

func _physics_process(delta: float) -> void:
	var t0 := Time.get_ticks_usec()
	_do_physics_process(delta)
	Net.slow(t0, "people tick", 6.0)


func _do_physics_process(delta: float) -> void:
	if world == null:
		return
	_tick += 1
	# things flying through the air (their speed from where they were, so that guests see the same)
	var flying: Array = []
	if _item_prev.size() > 4 * maxi(1, world.items.size()):
		_item_prev.clear()       # a restart replaced the items
	for it in world.items:
		if not is_instance_valid(it) or it.sleeping and not it.freeze:     # (a guest's are led by hand: always looked at)
			continue
		var pos: Vector3 = it.global_position
		var prev: Vector3 = _item_prev.get(it, pos)
		_item_prev[it] = pos
		var v := (pos - prev) / maxf(delta, 0.001)
		if v.length() > 4.0 and v.length() < 40.0:
			flying.append([pos, v, clampf(it.mass / 40.0, 0.25, 1.4)])
	var cam := get_viewport().get_camera_3d()
	var eye := cam.global_position if cam != null else Vector3.ZERO
	# what could run somebody over
	var danger: Array = []
	for v in world.vehicles:
		if v != null and is_instance_valid(v) and v.global_position.distance_squared_to(eye) < 10000.0:
			var vel: Vector3 = v.linear_velocity
			danger.append([v.global_transform, v.hull_c, v.hull_e, vel, Vector2(vel.x, vel.z).length(), v])
	for w in get_tree().get_nodes_in_group("cars_moved"):
		if w is RigidBody3D and not w.sleeping and w.linear_velocity.length() > 2.5 and w.global_position.distance_squared_to(eye) < 6400.0:
			danger.append([w.global_transform, Vector3(0, 0.7, 0), Vector3(0.95, 0.75, 2.0), w.linear_velocity, w.linear_velocity.length(), w])
	var me: Node3D = world.local_player()
	# (nothing on its way anywhere: a third of them a step is enough)
	var calm := flying.is_empty() and danger.all(func(dg: Array) -> bool: return dg[4] < 1.0)
	for c: Crowd in _about:
		if not c.shown or Vector2(eye.x - c.center.x, eye.z - c.center.z).length() > c.reach + 60.0:
			continue
		# (what's nowhere near these can't hit any of them)
		var by := danger
		if not calm:
			by = danger.filter(func(dg: Array) -> bool:
				var o: Vector3 = dg[0].origin
				return Vector2(o.x - c.center.x, o.z - c.center.z).length() < c.reach + 6.0 + float(dg[2].z) + absf(dg[1].z) + float(dg[4]) * 0.9)
		var quiet: bool = calm or flying.is_empty() and by.all(func(dg: Array) -> bool: return dg[4] < 1.0)
		for i in range(posmod(-_tick, 3) if quiet else 0, c.people.size(), 3 if quiet else 1):
			var turn := (_tick + i) % 3 == 0
			var p: Person = c.people[i]
			if p.state == DOWN or p.fresh or not p.node.visible:
				continue
			if turn:
				p.say_cd -= delta * 3.0
			var hit := false
			for f in flying:
				var d: Vector3 = f[0] - p.at
				if d.y > -0.3 and d.y < 1.95 and d.x * d.x + d.z * d.z < 0.6:
					var fv: Vector3 = f[1]
					knock(p, Vector3(fv.x, 1.6, fv.z).limit_length(7.0) * float(f[2]) + Vector3(0, 0.8, 0), 4.0, "ped_thrown")
					hit = true
					break
			if hit:
				continue
			for dg in (by if p.away.length_squared() < 25.0 else danger):       # (whoever's run off isn't where the others are)
				if _run_over(p, dg):
					hit = true
					break
			if hit or not turn:
				continue
			_look_where(p, me)
	_keep_off(me)


## Is this one about to hit them? True if it just did.
func _run_over(p: Person, dg: Array) -> bool:
	var xf: Transform3D = dg[0]
	var c: Vector3 = dg[1]
	var e: Vector3 = dg[2]
	var o := p.at - xf.origin
	var reach := e.z + absf(c.z) + 1.0 + float(dg[4]) * 0.9
	if o.x * o.x + o.z * o.z > reach * reach:
		return false
	var l := xf.basis.inverse() * o
	var in_y: bool = l.y < c.y + e.y and l.y > c.y - e.y - 1.7
	if absf(l.x - c.x) < e.x + 0.28 and absf(l.z - c.z) < e.z + 0.28 and in_y:
		var vel: Vector3 = dg[3]
		if float(dg[4]) > 2.0:
			if QUICK.has(p.kind):
				if p.leap_t <= 0.0:
					_jump_clear(p, vel, o, e.x)
				return false
			_hit_by(p, dg, l)
			return true
		# (standing in it: they're squeezed out sideways)
		var out := xf.basis.x * signf(l.x - c.x)
		p.away += out * 0.05
		return false
	# coming their way, fast: jump!
	var sp: float = dg[4]
	if sp > 4.5 and p.leap_t <= 0.0 and p.mood_t <= 0.0:
		var v: Vector3 = dg[3]
		var dir := Vector3(v.x, 0, v.z) / sp
		var along := o.dot(dir)
		var side := dir.cross(Vector3.UP)
		var off := o.dot(side)
		if along > 0.0 and along < e.z + sp * 0.85 and absf(off) < e.x + 0.5:
			p.foe = dg[5]
			if randf() < 0.62 or QUICK.has(p.kind):
				_jump_clear(p, v, o, e.x)
			else:
				p.mood = "scared"       # rabbit, headlights
				p.mood_t = 1.4
				p.cross = 1.0
	return false


## Out of the way of something `wide` either side that comes along at `v`; they're `o` from the middle of it.
func _jump_clear(p: Person, v: Vector3, o: Vector3, wide: float) -> void:
	var side := Vector3(v.x, 0, v.z).normalized().cross(Vector3.UP)
	var off := o.dot(side)
	var way := signf(off) if absf(off) > 0.1 else (1.0 if randf() < 0.5 else -1.0)
	p.leap = side * way * maxf(4.6, (wide + 0.7 - absf(off)) * 2.2)
	p.leap_t = 0.5
	p.mood = "cower"
	p.mood_t = 1.1
	p.cross = 1.0
	if QUICK.has(p.kind):
		p.leap *= 1.5
		p.mood = "cheer"
	if p.say_cd <= 0.0:
		p.say_cd = 5.0
		_say(p, "kid_dodge" if QUICK.has(p.kind) else "ped_leap")


## Run over. A low nose takes their legs away from under them and they go down on the bonnet, up the windscreen, or
## clean over the roof; a flat front (a truck, a bus) takes all of them along.
func _hit_by(p: Person, dg: Array, l: Vector3) -> void:
	var c: Vector3 = dg[1]
	var e: Vector3 = dg[2]
	var vel: Vector3 = dg[3]
	var sp: float = dg[4]
	var car: Node3D = dg[5]
	var dir := Vector3(vel.x, 0, vel.z).normalized()
	var side := dir.cross(Vector3.UP)
	var off := clampf((p.at - (dg[0] as Transform3D).origin).dot(side) / maxf(e.x, 0.3), -1.0, 1.0)
	var flat: bool = (c.y + e.y) > 1.9
	var bike: bool = e.x < 0.5
	p.hurt = clampf((sp - 2.5) / 13.0, 0.06, 1.0) * (0.5 if bike else 1.0)
	p.foe = car
	p.hits += 1
	# in front of it, not in it
	var local_dir := (dg[0] as Transform3D).basis.inverse() * dir
	var deep := 0.0
	if absf(local_dir.z) > absf(local_dir.x):
		deep = e.z + 0.2 - (l.z - c.z) * signf(local_dir.z)
	else:
		deep = e.x + 0.2 - (l.x - c.x) * signf(local_dir.x)
	var how := {"low": 1.05, "high": 0.94 if flat else lerpf(0.55, 0.25, clampf(sp / 14.0, 0.0, 1.0)),
		"up": clampf(sp * 0.10, 0.4, 2.2) if flat else clampf(sp * 0.10 + maxf(0.0, sp - 9.0) * 0.34, 0.5, 7.5),
		"side": side * off * sp * (0.28 if flat else 0.12), "off": dir * clampf(deep, 0.0, 0.7)}
	if bike:
		how["high"] = 0.7
		how["low"] = 0.8
	knock(p, Vector3(vel.x, 0, vel.z), 0.0, "ped_hit", 1.0 + 5.5 * p.hurt, how)
	if world.sfx != null:
		world.sfx.play_at("thud", p.at + Vector3(0, 0.8, 0), clampf(-6.0 + sp * 0.5, -4.0, 5.0), randf_range(0.75, 0.95))
	if sp > 7.0:
		_lose_things(p, vel)
	_witnesses(p, car, sp)
	if world.has_method("on_person_hit"):
		world.on_person_hit(p.at, car, sp, p.kind)


## Knocked out of their shoes, and whatever they were carrying's all over the road.
func _lose_things(p: Person, vel: Vector3) -> void:
	var upper := Art.flat([Color("#2B2622"), Color("#5A3A22"), Color("#F4F1EA"), Color("#8C2F39")][p.id % 4], 0.5)
	var sole := Art.flat(Color("#D9D2C4"), 0.7)
	for i in 2:
		var b := RigidBody3D.new()
		b.collision_layer = 0
		b.collision_mask = 1 | 2
		b.mass = 0.4
		b.angular_damp = 1.0
		Art.shape_box(b, Vector3(0, 0.06, 0), Vector3(0.09, 0.12, 0.26))
		Art.mesh_box(b, Vector3(0, 0.018, 0), Vector3(0.09, 0.035, 0.26), sole, Basis(), 0.01)
		Art.mesh_box(b, Vector3(0, 0.055, 0), Vector3(0.085, 0.05, 0.24), upper, Basis(), 0.015)
		Art.mesh_box(b, Vector3(0, 0.10, 0.055), Vector3(0.08, 0.06, 0.12), upper, Basis(), 0.015)
		add_child(b)
		b.global_transform = Transform3D(Basis(Vector3.UP, p.yaw), p.at + Basis(Vector3.UP, p.yaw) * Vector3(-0.1 + 0.2 * i, 0.1, 0))
		b.linear_velocity = Vector3(vel.x, 0, vel.z) * randf_range(0.35, 0.8) + Vector3(randf_range(-2, 2), randf_range(3.0, 6.5), randf_range(-2, 2))
		b.angular_velocity = Vector3(randf_range(-14, 14), randf_range(-8, 8), randf_range(-14, 14))
		Fx._track(b, 14.0)
	if p.kind in ["ped_business", "ped_office", "ped_teacher", "ped_student", "ped_mayor", "ped_tourist"]:
		Fx.shards(self, p.at + Vector3(0, 1.1, 0), [Color("#FFFDF4"), Color("#F4EEDD"), Color("#E9F0F6")], 14, 0.15, 4.5, true)
	elif p.kind in ["ped_courier"]:
		Fx.shards(self, p.at + Vector3(0, 1.1, 0), [Color("#C9995C"), Color("#B5824A")], 10, 0.12, 4.0)


## Somebody's been run over: who saw it, and what do they do about it? One goes and helps, some film it, some run, and
## the rest can't believe it.
func _witnesses(victim: Person, car: Node3D, sp: float) -> void:
	var seen: Array = []
	for p: Person in _near(victim.at, 26.0):
		if p != victim and p.state == ON and p.leap_t <= 0.0 and p.errand == "" and p.panic <= 0.0 and p.chair == null:
			seen.append([p.at.distance_to(victim.at) * (0.5 if HELPERS.has(p.kind) else 1.0), p])
	seen.sort_custom(func(a, b): return a[0] < b[0])
	var helped := false
	var films := 0
	var said := false
	for e in seen:
		var p: Person = e[1]
		var d := p.at.distance_to(victim.at)
		p.foe = victim.node
		p.next = []
		if not helped and d < 20.0 and not QUICK.has(p.kind) and p.lift < 0.2:
			helped = true
			p.errand = "help"
			p.cares = victim
			_floored.append(p)
			p.clock = 0.0
			p.leap = Vector3.ZERO
			p.mood = _show_it(p, "shock")
			p.mood_t = randf_range(0.7, 1.4)
			p.node.open_wide(1.0)
			_say(p, "ped_shock")
			continue
		var x := randf()
		if d < 9.0 and x < 0.4 and sp > 5.0 and p.path:
			var s := p.s0 + (_clock * p.speed - p.lag) * p.dir
			_turn(p, 1.0 if _sample(p.crowd, s + 2.0, 0.0).distance_squared_to(victim.at) > _sample(p.crowd, s - 2.0, 0.0).distance_squared_to(victim.at) else -1.0)
			p.panic = randf_range(4.0, 7.0)
			p.mood_t = 0.0
			p.node.open_wide(1.6)
		elif films < 2 and x < 0.7 and p.lift < 0.2:
			films += 1
			p.mood = _show_it(p, "shock")
			p.mood_t = randf_range(0.5, 1.1)
			p.next = [[_show_it(p, "film"), randf_range(6.0, 11.0), "ped_film" if films == 1 else ""]]
			if not p.kind in CANES:
				_give_phone(p)
		else:
			p.mood = _show_it(p, "shock") if p.lift < 0.2 else "eek"
			p.mood_t = randf_range(2.0, 4.5)
			if p.lift < 0.2 and is_instance_valid(car) and randf() < 0.5:
				p.next = [["point", 2.0, "ped_shock" if not said else ""]]
				said = true


## How this one shows it, with what they've got in their hands.
func _show_it(p: Person, pose: String) -> String:
	if p.kind in CANES:
		return {"shock": "scared", "film": "fist"}.get(pose, pose)
	return pose + "1" if p.kind in ONE_HAND and pose in ["shock", "film"] else pose


## Somebody's sent for an ambulance: whoever's been hit near there had better not move.
func wait_for_help(at: Vector3, secs: float) -> void:
	for p: Person in _near(at, 8.0):
		if p.state == DOWN or p.mood_t > 0.0 and p.mood == "dazed":
			p.waits = secs
			if p.state != DOWN:
				p.mood_t = maxf(p.mood_t, secs)


## Whoever's worst off near there (null: nobody).
func patient(at: Vector3, reach: float) -> Person:
	var best: Person = null
	var d := reach
	for p: Person in _near(at, reach):
		if p.waits > 0.0 or p.state == DOWN or p.mood_t > 0.0 and p.mood == "dazed":
			var l := p.at.distance_to(at) - (3.0 if p.waits > 0.0 else 0.0)
			if l < d:
				d = l
				best = p
	return best


## The doctor's done: up they get, right as rain.
func treated(p: Person) -> void:
	if p.gone_for_good or p.state != ON or p.waits <= 0.0 and p.mood != "dazed":
		return
	p.waits = 0.0
	p.mood = "kneel"
	p.mood_t = 0.5
	p.next = [["stand", 0.5, ""], [_show_it(p, "cheer") if not p.kind in CANES else "fist", 1.8, "patched"], ["wave", 1.4, ""]]
	p.limp_t = minf(p.limp_t, 3.0)
	if p.errand == "angry":
		p.clock = 9.0


func _give_phone(p: Person) -> void:
	if p.phone != null and is_instance_valid(p.phone):
		return
	var hand := BoneAttachment3D.new()
	(p.node.sk as Skeleton3D).add_child(hand)
	hand.bone_idx = Folk.HAND_R
	Art.mesh_box(hand, Vector3(-0.03, -0.09, -0.035) * float(p.node.size), Vector3(0.075, 0.012, 0.15), Art.flat(Color("#1C1E22"), 0.3, 0.2), Basis(), 0.004)
	hand.visible = false
	p.phone = hand


var _floored: Array = []      # whoever's been knocked down, and those who went to help, till they're all right again

## Where people are lying (or sitting, or kneeling by them) in the road: traffic waits.
func in_the_road() -> PackedVector3Array:
	var out := PackedVector3Array()
	for i in range(_floored.size() - 1, -1, -1):
		var p: Person = _floored[i]
		if not p.gone_for_good and (p.state == DOWN or p.mood_t > 0.0 and p.mood in ["dazed", "kneel", "hurt"] or p.errand == "help"):
			out.append(p.at)
		else:
			_floored.remove_at(i)
	for p: Person in others.values():
		if p.errand == "acts" and not p.fresh:
			out.append(p.at)
	return out


## Somebody or something in the way: round them if there's room, else wait (and say so).
func _look_where(p: Person, me: Node3D) -> void:
	p.wait = false
	if not p.path or p.mood_t > 0.0 or p.panic > 0.0:
		return
	if not p.crowd.over.is_empty() and _at_kerb(p):
		p.wait = true
		return
	var fwd := Vector3(-sin(p.yaw), 0, -cos(p.yaw))
	for id in world.players:
		var pl: Node3D = world.players[id]
		if pl.seat >= 0:
			continue
		var d := pl.global_position - p.at
		if absf(d.y) > 1.5:
			continue
		d.y = 0.0
		var along := d.dot(fwd)
		if along < 0.0 or along > 2.6:
			continue
		var off := d.dot(Vector3(-fwd.z, 0, fwd.x))      # + : to their right
		if absf(off) > 0.75:
			continue
		if along < 0.85:
			p.wait = true
			if p.say_cd <= 0.0 and pl == me:
				p.say_cd = 9.0
				_say(p, "ped_bump")
		# aside, where there's room (not into the wall)
		var want := (-1.0 if off > 0.0 else 1.0) * (0.95 - absf(off))
		p.away += Vector3(-fwd.z, 0, fwd.x) * want * 0.055
	for v in world.vehicles:
		if v == null or not is_instance_valid(v):
			continue
		var e: Vector3 = v.hull_e
		var o: Vector3 = p.at + fwd * 0.9 - v.global_position
		if o.length_squared() > (e.z + 4.0) * (e.z + 4.0):
			continue
		var l: Vector3 = v.global_basis.inverse() * o
		if absf(l.x - v.hull_c.x) < e.x + 0.35 and absf(l.z - v.hull_c.z) < e.z + 0.35 and l.y > -1.7:
			# parked across the pavement: about turn
			p.wait = true
			if p.say_cd <= 0.0:
				p.say_cd = 7.0
				_say(p, "ped_bump")
				_turn(p, -p.dir)
			return


# ------------------------------------------------------------------ you can't walk through them

var _posts: Array = []
var _post_of: Array = []      # whose each of them is (a Person, or null)

## The few nearest to the player are solid: capsules on the players' own layer.
func _keep_off(me: Node3D) -> void:
	if me == null or me.seat >= 0:
		for i in _posts.size():
			_free_post(i)
		return
	if _posts.is_empty():
		for i in 6:
			var b := AnimatableBody3D.new()
			b.sync_to_physics = false
			b.collision_layer = 8
			b.collision_mask = 0
			var cs := CollisionShape3D.new()
			var cap := CapsuleShape3D.new()
			cap.radius = 0.24
			cap.height = 1.6
			cs.shape = cap
			cs.position.y = 0.82
			b.add_child(cs)
			b.physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
			b.position = Vector3(i, -50.0, 0.0)
			add_child(b)
			_posts.append(b)
			_post_of.append(null)
	var here := me.global_position
	var close: Array = []
	if _tick % 8 == 0 or _by_me_at.distance_squared_to(here) > 1.0:
		_by_me = _near(here, 6.0)
		_by_me_at = here
	for p: Person in _by_me:
		if p.state != DOWN and not p.fresh and is_instance_valid(p.node) and p.node.visible and p.at.distance_squared_to(here) < 9.0:
			close.append([p.at.distance_squared_to(here), p])
	close.sort_custom(func(a, b): return a[0] < b[0])
	var vel: Vector3 = me.velocity
	vel.y = 0.0
	close.resize(mini(close.size(), _posts.size()))
	# (everybody keeps their own post: one that changed hands would shoot across, and whatever's lying
	# between the two would be sent flying)
	var with_: Array = close.map(func(e): return e[1])
	for i in _posts.size():
		if _post_of[i] != null and not with_.has(_post_of[i]):
			_free_post(i)
	for e in close:
		var p: Person = e[1]
		var k := _post_of.find(p)
		if k < 0 or (_posts[k] as Node3D).position.distance_squared_to(p.at) > 1.0:
			k = _post_of.find(null) if k < 0 else k
			_post_of[k] = p
			Art.put_down(_posts[k], Transform3D(Basis(), p.at))
		else:
			(_posts[k] as Node3D).position = p.at
		var d := p.at - here
		d.y = 0.0
		var dist := d.length()
		if dist < 0.72 and dist > 0.01:
			d /= dist
			var into := vel.dot(d)
			if into > 4.6 and p.leap_t <= 0.0 and p.mood_t <= 0.0:
				# run into at full tilt
				knock(p, d * 3.0 + Vector3(0, 1.2, 0), 2.5, "ped_bump", 0.7)
			elif into > 0.6:
				p.away += d * minf(into, 1.6) * 0.012
				p.wait = true
				if p.say_cd <= 0.0:
					p.say_cd = 8.0
					_say(p, "ped_bump")


func _free_post(i: int) -> void:
	if _post_of[i] == null and (_posts[i] as Node3D).position.y < -40.0:
		return
	_post_of[i] = null
	Art.put_down(_posts[i], Transform3D(Basis(), Vector3(i, -50.0, 0.0)))


# ------------------------------------------------------------------ fists

## Who's in front of somebody, within arm's reach: their number, or -1.
func in_front(from: Vector3, dir: Vector3, reach := 1.7) -> int:
	var best := -1
	var most := 0.55
	dir.y = 0.0
	dir = dir.normalized()
	for p: Person in _near(from, reach):
		if p.state == DOWN:
			continue
		var d := p.at - from
		if absf(d.y) > 1.6:
			continue
		d.y = 0.0
		var k := d.normalized().dot(dir) + (1.0 - d.length() / reach) * 0.4
		if k > most:
			most = k
			best = p.id
	return best


## Everybody: number `id` takes a punch from `by` (a player).
func punched(id: int, by: Node3D, dir: Vector3, hard := 1.0) -> void:
	var p: Person = walkers[id] if id >= 0 and id < walkers.size() else others.get(id)
	if p == null or p.fresh or p.state == DOWN:
		return
	p.hits += 1
	p.foe = by
	dir.y = 0.0
	dir = dir.normalized()
	if p.hits >= 2 or hard > 1.4 or p.kind in ["ped_kid", "ped_girl"]:
		knock(p, dir * (3.2 * hard + 1.0) + Vector3(0, 2.2 * hard, 0), 4.0, "ped_punch", 2.2)
		p.hits = 2
		return
	p.leap = dir * 2.4 * hard
	p.leap_t = 0.22
	_say(p, "ped_punch" if p.errand != "police" else "cop_punched")
	if p.errand == "police":
		p.mood = "dazed"
		p.mood_t = 1.5
	elif FIGHTERS.has(p.kind):
		p.mood = "guard"
		p.mood_t = 6.0
	else:
		p.mood = "scared"
		p.mood_t = 0.9
		p.panic = 7.0
		if p.path and by != null:
			var s := p.s0 + (_clock * p.speed - p.lag) * p.dir
			_turn(p, 1.0 if _sample(p.crowd, s + 2.0, 0.0).distance_squared_to(by.global_position) > _sample(p.crowd, s - 2.0, 0.0).distance_squared_to(by.global_position) else -1.0)


## They square up to whoever hit them, step in, and hit back. (Everybody sees that; who gets hit
## feels it on their own machine.)
func _fight(p: Person, delta: float, base: Vector3, me: Node3D) -> void:
	if not is_instance_valid(p.foe) or p.foe.get("seat") == null or int(p.foe.seat) >= 0:
		p.mood_t = minf(p.mood_t, 0.3)
		return
	var d := p.foe.global_position - (base + p.away)
	d.y = 0.0
	var l := d.length()
	if l > 7.0:
		p.mood_t = minf(p.mood_t, 0.3)     # (they got away)
		return
	if l > 0.95:
		p.away += d / l * minf(2.6 * delta, l - 0.95)
	p.cross += delta
	if l < 1.25 and p.cross > 1.25:
		p.cross = 0.0
		p.node.swing()
		if world.sfx != null:
			world.sfx.play_at("whoosh", p.at + Vector3(0, 1.2, 0), -6.0, randf_range(1.0, 1.3))
		if p.foe == me and not me.stunned:
			me.bonk(d / l * 3.4, 0.55)
			world.sfx.play_at("punch", me.global_position + Vector3(0, 1.4, 0), 0.0, randf_range(0.9, 1.1))


# ------------------------------------------------------------------ those who turn up

## Somebody who wasn't there before: thrown out of their car, say. They pick themselves up, tell
## you what they think, and run.
func throw_out(id: int, kind: String, looks: int, xf: Transform3D, vel: Vector3, group: String, line: int, by: Node3D = null) -> Person:
	if others.has(id):
		_leave(others[id])
	if extras == null:
		extras = add_place(xf.origin, 10.0)
	extras.shown = true
	extras.center = xf.origin
	extras.reach = 60.0
	var p := _add(extras, kind, looks, id)
	p.fresh = false
	p.at = xf.origin
	p.spot = xf.origin
	p.spot.y = 0.0
	p.yaw = xf.basis.get_euler().y
	p.foe = by
	p.errand = "thrown"
	p.node.visible = true
	p.node.transform = Transform3D(Basis(Vector3.UP, p.yaw), xf.origin)
	p.node.act("drive")
	p.node._apply(1.0, true)
	p.state = DOWN
	p.crowd.nap = 1
	Ragdoll.drop(p.node, vel, 3.5, _up_again.bind(p), 0.8)
	if group != "" and world.get("voice") != null:
		world.voice.at(p.node, group, line, "Driver", Color("#FF9A8A"), true)
	return p


## One of them belongs to other people from now on, and has another number.
func hand_over(p: Person, to: Crowd, id: int) -> void:
	others.erase(p.id)
	p.crowd.people.erase(p)
	p.crowd = to
	to.people.append(p)
	to.nap = 1
	p.id = id
	others[id] = p


## One of those who come and go is off.
func _leave(p: Person) -> void:
	others.erase(p.id)
	p.crowd.people.erase(p)
	p.fresh = true
	p.gone_for_good = true
	for n in [p.node, p.pet, p.line, p.balloon]:
		if n != null and is_instance_valid(n):
			n.queue_free()


## Somebody who gets out of a car, say, and has something to do: `acts` = [[where (INF: right there), how fast, what
## they do there (a pose), for how long, what they say (a group of lines), whom they look at (null: whomever they
## have it out with)], ...]. `then`: "in" (gone at the end), "off" (they go their way) or "back" (to what they did).
func step_out(c: Crowd, id: int, kind: String, looks: int, at: Vector3, yaw: float, acts: Array, then: String) -> Person:
	if others.has(id):
		_leave(others[id])
	var p := add_at(c, kind, looks, at, yaw, "stand", 0.0, "", id)
	p.fresh = false
	p.at = at
	p.node.visible = true
	p.node.transform = Transform3D(Basis(Vector3.UP, yaw), at)
	c.shown = true
	do_acts(p, acts, then)
	return p


func do_acts(p: Person, acts: Array, then: String) -> void:
	p.errand = "acts"
	p.acts = acts
	p.then = then
	p.begun = false
	p.clock = 0.0


## This crowd isn't needed any more: it goes with the last of them.
func let_go(c: Crowd) -> void:
	if not _done.has(c):
		_done.append(c)


func _act(p: Person, delta: float) -> void:
	if p.mood_t > 0.0:
		return
	if p.begun:
		p.begun = false
		p.acts.pop_front()
	if p.acts.is_empty():
		match p.then:
			"in":
				_leave(p)
			"back":
				p.errand = ""
			_:
				_join(p)
		return
	var e: Array = p.acts[0]
	if e[0] != Vector3.INF:
		var go: Vector3 = e[0] - p.at
		var l := go.length()
		if l > 0.12:
			p.away += go / l * minf(float(e[1]) * delta * (0.6 if p.limp_t > 0.0 else 1.0), l)
			return
	p.begun = true
	p.foe = e[5] if is_instance_valid(e[5]) else p.other if is_instance_valid(p.other) else null
	if e[3] > 0.0:
		p.mood = e[2]
		p.mood_t = e[3]
	if e[4] != "":
		_say(p, e[4])


## They mix with those who walk round the block, and one day they're gone.
func _join(p: Person) -> void:
	p.errand = "stroll"
	p.clock = 0.0
	if p.leap.length_squared() < 0.1:
		p.leap = -p.node.global_basis.z
	var best: Crowd = null
	var best_d := 5.0
	var best_s := 0.0
	for c: Crowd in crowds:
		if c.length <= 0.0 or Vector2(p.at.x - c.center.x, p.at.z - c.center.z).length() > c.reach + 5.0:
			continue
		for i in c.pts.size() - 1:
			var q := Geometry3D.get_closest_point_to_segment(p.at, c.pts[i], c.pts[i + 1])
			var d := q.distance_to(p.at)
			if d < best_d:
				best_d = d
				best = c
				best_s = c.cum[i] + c.pts[i].distance_to(q)
	if best == null:
		return
	p.crowd.people.erase(p)
	p.crowd = best
	best.people.append(p)
	best.nap = 1
	p.guest = true
	p.path = true
	p.errand = ""
	var pace: Array = PACE.get(p.kind, [1.15, 1.55, "walk"])
	p.speed = (float(pace[0]) + float(pace[1])) * 0.5
	p.gait = pace[2]
	p.dir = 1.0 if _sample(best, best_s + 1.0, 0.0).distance_squared_to(p.at + p.leap) < _sample(best, best_s - 1.0, 0.0).distance_squared_to(p.at + p.leap) else -1.0
	p.lag = 0.0
	p.s0 = best_s - _clock * p.speed * p.dir
	p.away = p.at - _sample(best, best_s, p.side * p.dir)


func _errand(p: Person, delta: float, dist: float, cam: Camera3D) -> void:
	match p.errand:
		"acts":
			_act(p, delta)
		"police":
			# (where they are, and which way they're going, the host says: police.gd)
			p.goal += p.drift * delta
			if p.leap_t <= 0.0:
				var want := p.goal - p.spot
				p.away = p.away.lerp(want, 1.0 - exp(-delta * 16.0)) if want.distance_squared_to(p.away) < 16.0 else want
		"stroll":
			p.away += p.leap * 1.35 * delta
			if p.clock > 60.0 or p.clock > 4.0 and (dist > 45.0 or dist > 14.0 and cam.is_position_behind(p.at + Vector3(0, 1, 0))):
				_leave(p)
		"help":
			var v := p.cares
			var lying := v != null and not v.gone_for_good and not v.fresh and (v.state == DOWN or (v.mood_t > 0.0 and v.mood in ["dazed", "kneel"]))
			if not lying or p.clock > 45.0:
				# (they're up: that'll do)
				p.errand = ""
				p.cares = null
				p.mood = "stand"
				p.mood_t = 1.6
				return
			if p.mood_t > 0.0 and (p.mood.begins_with("shock") or p.mood == "scared"):
				return
			var to := v.at
			var d := p.at - to
			d.y = 0.0
			if p.leap == Vector3.ZERO and d.length() < 2.5:
				p.leap = d.normalized() if d.length() > 0.05 else Vector3.RIGHT
			var want := to + (p.leap if p.leap != Vector3.ZERO else d.normalized()) * 0.85
			var go := want - p.at
			go.y = 0.0
			if go.length() > 0.22:
				p.away += go.normalized() * minf(3.3 * delta, go.length())
				if p.mood == "kneel":
					p.mood_t = 0.0
			else:
				if p.mood != "kneel" or p.mood_t <= 0.0:
					if p.say_cd <= 0.0:
						p.say_cd = 9.0
						_say(p, "ped_help")
				p.mood = "kneel"
				p.mood_t = 0.4
				p.foe = v.node
		"angry":
			if p.mood_t <= 0.0:
				if p.clock < 3.4:
					p.mood = "fist"
					p.mood_t = 1.2
				else:
					p.errand = "run"
					var d := p.at - (p.foe.global_position if is_instance_valid(p.foe) else cam.global_position)
					d.y = 0.0
					p.leap = d.normalized() if d.length() > 0.1 else Vector3.RIGHT
					p.clock = 0.0
		"run":
			p.away += p.leap * 4.2 * delta
			# out of sight, out of mind
			var hidden := dist > 45.0 or (dist > 14.0 and cam.is_position_behind(p.at + Vector3(0, 1, 0)))
			if p.clock > 3.0 and (hidden or p.clock > 25.0):
				_leave(p)
