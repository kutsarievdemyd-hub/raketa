## GOT A MINUTE? On every island there's somebody who wants something moved, found or never seen again, and here comes
## a mover. A word with them (E), and it's on: what they've got stands beside them (a thing like any other: picks.gd),
## or it's up to you to find one, wherever that may be. Every favour's one line in LIST. The host says how it's going,
## the whole crew hears of it and gets paid. What's been done is in the host's book (Career.data["favours"]); when all
## of them are, they start wanting things again.
extends Node

const Airport = preload("res://scripts/airport.gd")
const Career = preload("res://scripts/career.gd")
const Fx = preload("res://scripts/fx.gd")
const Isle = preload("res://scripts/isle.gd")
const Picks = preload("res://scripts/picks.gd")
const Places = preload("res://scripts/places.gd")
const Races = preload("res://scripts/races.gd")
const UI = preload("res://scripts/ui.gd")

## sort: "take" what they've got to `to` (a place of places.gd, or [x, z, what it's called]), in `secs` if there's a hurry;
## "want": any `n` of these things, wherever they come from; "sink": into the sea with it; "drop": let it fall from high up.
const LIST := [
	# the city
	{"key": "cake", "who": "ped_chef", "name": "Bea", "at": [-45.6, 105.6, -1.6], "pose": "clasp", "sort": "take", "what": ["cake"], "kg": 6.0, "to": "yacht", "secs": 80.0, "pay": 260,
		"title": "Three tiers", "ask": "The wedding's at the Yacht Sea Club, in eighty seconds! It's three tiers. It used to be four.",
		"ta": "She said yes! To the cake.", "oh": "That was somebody's happiest day. I'll bake another."},
	{"key": "drums", "who": "ped_punk", "name": "Vince", "at": [98.0, 40.0, 1.57], "pose": "lean", "sort": "want", "what": ["drum_kit", "drum"], "pay": 180,
		"title": "The drummer left", "ask": "Our drummer's left, and so have the drums. Bring me drums. Any drums. We're not that good.",
		"ta": "Brilliant. Can you play them, too?"},
	{"key": "cones", "who": "ped_student", "name": "Theo", "at": [34.0, 160.0, 1.57], "pose": "phone2", "sort": "want", "what": ["cone"], "n": 3, "pay": 90,
		"title": "It's for a thesis", "ask": "I need three traffic cones. It's for my thesis. No, I'd rather not say what it's about.",
		"ta": "Three! Now it's a trend. That's a whole chapter."},
	{"key": "throne", "who": "ped_mayor", "name": "The Mayor", "at": [-94.0, 160.0, 1.57], "pose": "akimbo", "sort": "want", "what": ["toilet"], "pay": 130,
		"title": "A matter of state", "ask": "The town hall's only toilet has been occupied since Tuesday. Bring me another. Discreetly.",
		"ta": "The city thanks you. I'll be a while."},
	{"key": "gnome", "who": "ped_granny", "name": "Mrs Pott", "at": [162.0, -30.0, 1.57], "pose": "cane", "sort": "want", "what": ["gnome"], "pay": 100,
		"title": "Somebody else's gnome", "ask": "Somebody's taken my gnome. I'd like somebody else's, please.",
		"ta": "Lovely. It even looks like mine. Oh. It is mine."},
	{"key": "mime", "who": "ped_mime", "name": "", "at": [-30.0, 226.0, -1.57], "pose": "scared", "sort": "want", "what": ["mannequin"], "pay": 120,
		"title": "He won't say", "ask": "(Points at himself. Stands perfectly still. Points at a shop window. Shrugs.)",
		"ta": "(Hugs it. It doesn't hug him back. He seems to like that.)"},
	{"key": "copier", "who": "ped_office", "name": "Milton", "at": [-188.0, 92.0, 1.57], "pose": "fist", "sort": "drop", "what": ["copier"], "kg": 60.0, "to": [-330.0, 40.0, ""], "pay": 100,
		"title": "Paper jam", "ask": "It's been jammed since 2009. Drop it from as high up as you can get. I'll be listening.",
		"ta": "I heard that from here. Best day I've had at work.", "oh": "That was barely a stumble. We've got more of them, you know. Higher!"},
	{"key": "wardrobe", "who": "ped_lady", "name": "Celia", "at": [80.0, -150.0, 0.2], "pose": "cross", "sort": "sink", "what": ["wardrobe"], "kg": 70.0, "to": [80.0, -250.0, ""], "pay": 110,
		"title": "Till it's gone", "ask": "My ex's wardrobe. In the sea, please. No, don't open it. Nobody's in there. Any more.",
		"ta": "And he always said he wanted a place by the sea.", "oh": "Broken's good. Wet would've been better. There's a second one."},
	{"key": "tyres", "who": "ped_mechanic", "name": "Nigel", "at": [296.0, 240.0, -1.57], "pose": "akimbo", "sort": "want", "what": ["tyre_stack"], "n": 2, "pay": 120,
		"title": "Granny's eaten them", "ask": "Granny's been through another set. I need two stacks of tyres before she comes round again.",
		"ta": "That'll last her till lunch."},
	# the hills
	{"key": "harp", "who": "ped_lady", "name": "Lady Wonky", "at": [448.0, 214.0, 0.8], "pose": "scared", "sort": "take", "what": ["harp"], "kg": 45.0, "to": "glass3", "pay": 280,
		"title": "He's learning the harp", "ask": "My husband's learning the harp. My sister lives at Full Disclosure, on the far side. Take it to her. Today.",
		"ta": "Listen! Nothing. Isn't it wonderful?", "oh": "Well. That's one way. But he's got a spare."},
	# Crate Island
	{"key": "tick", "who": "ped_worker", "name": "Gary", "at": [656.0, 90.0, -1.57], "pose": "scared", "sort": "sink", "what": ["suitcase"], "kg": 14.0, "to": [600.0, 240.0, ""], "secs": 75.0, "boom": true, "pay": 300,
		"title": "It ticks", "ask": "It isn't mine and it ticks. Could you put it somewhere wet? You've got about a minute. ...Less, now.",
		"ta": "It's stopped! Turns out it was an alarm clock. Probably.", "oh": "So it wasn't an alarm clock. There's, er, another one."},
	{"key": "parcels", "who": "ped_courier", "name": "Pat", "at": [720.0, 14.0, -1.57], "pose": "clipboard", "sort": "take", "what": ["parcels"], "kg": 25.0, "to": "mount", "pay": 110,
		"title": "Return to sender", "ask": "Return to sender. The sender's Mount Returnmore. I've been carrying these since March.",
		"ta": "He's signed for it. In stone.", "oh": "Sorry we missed you, parcels. I've got another lot."},
	# the country
	{"key": "crow", "who": "ped_farmer", "name": "Farmer Backache", "at": [-752.0, -48.0, 2.4], "pose": "akimbo", "sort": "take", "what": ["scarecrow"], "kg": 12.0, "to": "farm3", "pay": 170,
		"title": "Afraid of crows", "ask": "He's afraid of crows. There's an opening at Sore Thumb Orchard, south of the village: just apples, no birds.",
		"ta": "They say he's outstanding in his field.", "oh": "He's gone to pieces. He does that. Here's his brother."},
	{"key": "couch", "who": "ped_tourist", "name": "Ingrid", "at": [-908.0, -262.0, 2.6], "pose": "slouch", "sort": "want", "what": ["couch"], "pay": 170,
		"title": "Smaller, please", "ask": "I've walked four hours to sit on the Giant Couch, and it's eight metres up. Haven't you got a normal one?",
		"ta": "Oh, that's better. Now a giant telly."},
	{"key": "jukebox", "who": "ped_waiter", "name": "Flo", "at": [-458.0, 318.0, -1.2], "pose": "tray", "sort": "want", "what": ["jukebox"], "pay": 280,
		"title": "It only knows one song", "ask": "Our jukebox only knows one song, and it's a car alarm. Get us another. I'm not asking where from.",
		"ta": "It plays! It's the same song. But louder."},
	{"key": "potty", "who": "ped_sherpa", "name": "Tenz", "at": [-1062.0, 84.0, -0.6], "pose": "cross", "sort": "want", "what": ["porta_potty"], "pay": 200,
		"title": "Nine campers, one bush", "ask": "There are nine of us and there's one bush. Please bring a porta-potty. Please hurry.",
		"ta": "You're a hero. Excuse me. Excuse me!"},
	{"key": "piano", "who": "ped_teacher", "name": "Miss Sharp", "at": [-599.0, 92.0, -1.57], "pose": "clasp", "sort": "take", "what": ["piano"], "kg": 160.0, "to": [-1281.0, -409.0, "the observatory"], "pay": 520,
		"title": "Music of the spheres", "ask": "Would you take my piano up to the observatory? The stars are terribly out of tune.",
		"ta": "Moonlight Sonata, by actual moonlight. I may cry.", "oh": "That was a B flat. Everything's flat now. I do have another..."},
	# Palm Isle
	{"key": "bed", "who": "ped_tourist", "name": "Room 12", "at": [-112.0, -812.0, -1.57], "pose": "phone", "sort": "want", "what": ["bed", "bed_single", "mattress"], "pay": 150,
		"title": "The bed's extra", "ask": "It's all exclusive here: the bed's extra. Bring me one. Anything flat will do.",
		"ta": "Finally. Is breakfast extra? Don't tell me."},
	{"key": "flamingo", "who": "ped_beach", "name": "Sandy", "at": [-60.0, -742.0, -1.0], "pose": "wave", "sort": "take", "what": ["flamingo"], "kg": 3.0, "to": [118.0, -757.0, "the little island"], "pay": 190,
		"title": "Born to be wild", "ask": "She's never seen another flamingo. Take her out to the little island past the lagoon. By boat. She can't fly.",
		"ta": "She hasn't moved since she got there. Neither would I.", "oh": "She broke a leg. She's only got the one. I'll fetch her sister."},
	{"key": "palm", "who": "ped_hair", "name": "Coco", "at": [-196.0, -760.0, 1.57], "pose": "coffee", "sort": "want", "what": ["drinks_fridge", "fridge"], "pay": 170,
		"title": "Something cold", "ask": "Thirty-four degrees again! Bring me a fridge. I'm going to leave its door open and stand in front of it.",
		"ta": "Ohhh. Yes. This is the holiday I paid for."},
	# the snow
	{"key": "milk", "who": "ped_skier", "name": "Olaf", "at": [714.0, -566.0, 3.1], "pose": "clasp", "sort": "take", "what": ["fridge"], "kg": 60.0, "to": "igloo", "pay": 240,
		"title": "Too warm for the milk", "ask": "Take this fridge to my igloo by the lake. It's too warm in there. For the milk.",
		"ta": "Now it's the coldest AND the warmest thing I own.", "oh": "Well, the milk's out. I'll get the other fridge."},
	{"key": "clock", "who": "ped_sherpa", "name": "Norbu", "at": [800.0, -628.0, 3.1], "pose": "stand", "sort": "take", "what": ["grandfather_clock"], "kg": 55.0, "to": "summit", "pay": 420,
		"title": "Time at the top", "ask": "There's no clock on the summit, so people stay for years. Take them this one.",
		"ta": "It's five to twelve up there! They're all coming down for lunch.", "oh": "Time flies. Usually not down a mountain. I've got one more."},
	# LAVALAND
	{"key": "teddy", "who": "ped_clerk", "name": "Barry", "at": [752.0, 678.0, 3.1], "pose": "scared", "sort": "want", "what": ["teddy"], "pay": 140,
		"title": "Somebody finally won", "ask": "Somebody's actually won. That was our only teddy. Find me another before the children notice.",
		"ta": "Back on the shelf. Nobody'll win this one, I've glued it."},
	{"key": "fire", "who": "ped_fire", "name": "Chief Ember", "at": [774.0, 652.0, -0.4], "pose": "akimbo", "sort": "want", "what": ["extinguisher"], "pay": 160,
		"title": "It's an active volcano", "ask": "That's a live volcano, and all we've got is a bucket. Bring me an extinguisher.",
		"ta": "Right. If it goes off now, we're ready for the first two seconds."},
	# Clamshell Cove
	{"key": "fish", "who": "ped_fisher", "name": "Old Finn", "at": [-32.0, 776.0, 0.4], "pose": "stand", "sort": "want", "what": ["cod", "swordfish"], "pay": 170,
		"title": "He tells everyone he fishes", "ask": "Thirty years I've told my wife I go fishing. She'd like to see a fish. Any big one.",
		"ta": "It was THIS big. It's still this big. She'll never believe it."},
	{"key": "treadmill", "who": "ped_jogger", "name": "Jim", "at": [120.0, 777.0, 0.2], "pose": "hurt", "sort": "sink", "what": ["treadmill"], "kg": 60.0, "to": [120.0, 755.0, ""], "pay": 100,
		"title": "New year, new me", "ask": "Bought it in January. It just stands there, judging me. Over the edge with it.",
		"ta": "I feel lighter already. See? Exercise.", "oh": "It broke? Good. No, wait: I've ordered another. In the sea with that one."},
	{"key": "bulb", "who": "ped_grandpa", "name": "The Keeper", "at": [306.0, 716.0, -0.6], "pose": "phone2", "sort": "want", "what": ["lamp", "lava_lamp"], "pay": 180,
		"title": "Any lamp will do", "ask": "The big light's gone out. Bring me a lamp. Any lamp. The ships aren't fussy.",
		"ta": "There. They'll see that from... well, from the car park."},
	{"key": "stool", "who": "ped_grandpa", "name": "The Druid", "at": [-148.0, 846.0, 0.6], "pose": "cane", "sort": "want", "what": ["stool"], "pay": 140,
		"title": "One's missing", "ask": "There was one more. It's bothered us for five thousand years. Bring me a stool. We don't mind which.",
		"ta": "It is complete. The stars align. Everybody may sit."},
]
const REACH := 2.7                   # m: from here one can have a word
const RING := 2.8                    # m: that's near enough to where it was meant to go
const HIGH := 18.0                   # m it has to fall
const PER_METRE := 3                 # $, for a good fall
const ALL_OF_IT := 2500              # $, for the last one

var world: Node = null
var near := -1                       # the one you could have a word with
var mine := -1                       # the one your crew's on to (the last that was asked for)
var state: Array[int] = []           # 0: they want something, 1: it's on, 2: it's been done
var slot: Array[int] = []            # which of world.items it's about
var until: Array[float] = []         # world.time when it's too late (0: whenever)
var _at: Array[Vector3] = []
var _who: Array = []                 # people.gd's Person
var _mark: Array[Label3D] = []
var _ring: MeshInstance3D = null
var _beam: Array = []                # a light over where it goes, as over any mark on the map
var _beam_at := Vector3.INF
var _lies := {}                      # host: how long it's lain where it should
var _high := {}                      # host: where it was let go
var _clock := 0.0
var _told := false
var _age := 0.0


static func build(c: Dictionary) -> void:
	if not Picks.THINGS.has("cake") or not c.has("airport_people"):
		return
	var rng := RandomNumberGenerator.new()
	rng.seed = 6789
	var me := (load("res://scripts/favours.gd") as GDScript).new() as Node
	me.name = "Favours"
	(c["root"] as Node).add_child(me)
	c["favours"] = me
	for e: Dictionary in LIST:
		var a: Array = e["at"]
		var p := ground(a[0], a[1])
		var crowd := Airport._crowd(c, p, 30.0)
		Airport._who(c, crowd, e["who"], p, a[2], e["pose"], rng)
		me._at.append(p)
		me.state.append(0)
		me.slot.append(-1)
		me.until.append(0.0)
		me._who.append(null)
		me._mark.append(me._sign(p))


static func ground(x: float, z: float) -> Vector3:
	return Vector3(x, maxf(0.0, Isle.height(x, z)), z)


## What's over their heads while they want something.
func _sign(p: Vector3) -> Label3D:
	var l := Label3D.new()
	l.font = UI.title()
	l.text = "!"
	l.font_size = 96
	l.outline_size = 26
	l.pixel_size = 0.0058
	l.modulate = UI.YELLOW
	l.outline_modulate = UI.INK
	l.billboard = BaseMaterial3D.BILLBOARD_FIXED_Y
	l.position = p + Vector3(0, 2.45, 0)
	l.visibility_range_end = 75.0
	l.visible = false
	l.set_meta("keep", true)
	l.set_meta("own_range", true)
	add_child(l)
	return l


# ------------------------------------------------------------------ what's what

static func title(k: int) -> String:
	return LIST[k]["title"]


## Where it's to go.
static func goal(k: int) -> Vector3:
	var to = LIST[k].get("to")
	if to is String:
		return Places.LIST[to][1]
	return ground(to[0], to[1]) if to is Array else Vector3.INF


static func called(k: int) -> String:
	var to = LIST[k].get("to")
	return Places.LIST[to][0] if to is String else to[2] if to is Array else ""


func person(k: int):
	if _who[k] == null and world != null and world.anchors.has("people"):
		for p in world.anchors["people"].walkers:
			if p.kind == LIST[k]["who"] and p.spot.distance_squared_to(_at[k]) < 0.01:
				_who[k] = p
				break
	return _who[k]


## On their feet, at their place, and in a mood to talk?
func _able(k: int) -> bool:
	var p = person(k)
	return p != null and p.state == 0 and p.panic <= 0.0 and p.away.length() < 3.0


func done() -> int:
	return state.count(2)


func thing(k: int):
	var i := slot[k]
	if i < 0 or i >= world.items.size() or world.items[i] == null or not is_instance_valid(world.items[i]) or world.items[i].sold:
		return null
	return world.items[i]


## For the HUD: what's to be done now, and where. Nothing, if there's nothing on.
func aim() -> Array:
	if mine < 0 or state[mine] != 1:
		return []
	var e: Dictionary = LIST[mine]
	var left := ""
	if until[mine] > 0.0:
		left = "  ·  %d s" % maxi(0, ceili(until[mine] - world.time))
	var it = thing(mine)
	var me = world.local_player()
	var what: String = Picks.title(e["what"][0])
	if e["sort"] == "want":
		var n: int = e.get("n", 1)
		return ["Wanted: %s%s" % [what if n == 1 else "%d x %s" % [n, what], left], _at[mine] + Vector3(0, 1.4, 0)]
	if it != null and me != null and it.global_position.distance_to(me.global_position) > 45.0 and e["sort"] != "drop":
		return ["You've left it here%s" % left, it.global_position]
	match e["sort"]:
		"sink":
			return ["Into the sea with it%s" % left, goal(mine)]
		"drop":
			return ["Drop it from as high as you can%s" % left, it.global_position if it != null else goal(mine)]
	return ["To %s%s" % [called(mine), left], goal(mine) + Vector3(0, 1.0, 0)]


# ------------------------------------------------------------------ the host

## Host: mover `id` has a word with number `k`.
func asked(id: int, k: int) -> void:
	var p = world.players.get(id)
	if p == null or k < 0 or k >= LIST.size() or not world.free_roam or state[k] == 2 or not _able(k):
		return
	if (p as Node3D).global_position.distance_to(_at[k]) > REACH + 1.5:
		return
	if state[k] == 1:
		world._event_all("favour", ["again", k, id, slot[k], maxf(0.0, until[k] - world.time)])
		return
	var e: Dictionary = LIST[k]
	var i := -1
	if e["sort"] != "want":
		i = _bring(k)
		if i < 0:
			world._event_to(id, "pick_full", [])
			return
	_lies[k] = 0.0
	_high.erase(k)
	world._event_all("favour", ["go", k, id, i, float(e.get("secs", 0.0))])


## Host: what they want taken away comes out beside them.
func _bring(k: int) -> int:
	var e: Dictionary = LIST[k]
	var a: Array = e["at"]
	var side := beside(k)
	var i: int = world.picks.fished(e["what"][0], e["kg"], Transform3D(Basis(Vector3.UP, float(a[2])), side + Vector3(0, 0.06, 0)), Vector3.ZERO, Vector3.ZERO)
	if i >= 0:
		world.items[i].set_meta("favour", k)
	return i


## A step to the side of them, a little in front.
static func beside(k: int) -> Vector3:
	var a: Array = LIST[k]["at"]
	var b := Basis(Vector3.UP, float(a[2]))
	var q := Vector3(a[0], 0, a[1]) + b * Vector3(1.7, 0, -0.5)
	return ground(q.x, q.z)


func _physics_process(delta: float) -> void:
	if world == null:
		return
	if not _told:
		_told = true
		if world.multiplayer.is_server() and not world.test_mode:
			Career._load()
			var list: Array = []
			for key in Career.data.get("favours", []):
				for k in LIST.size():
					if LIST[k]["key"] == key:
						list.append(k)
			told("all", -1, 0, 0, 0.0, list)
	_clock -= delta
	if _clock > 0.0:
		return
	_clock = 0.2
	_look_round()
	if world.multiplayer.is_server() and world.is_playing():
		for k in LIST.size():
			if state[k] == 1:
				_see_to(k, 0.2)


## Host: how's that one coming along?
func _see_to(k: int, dt: float) -> void:
	var e: Dictionary = LIST[k]
	if e["sort"] == "want":
		var n := 0
		for it in world.items:
			if not it.sold and it.kind in e["what"] and not it.is_broken() and it.global_position.distance_to(_at[k] + Vector3(0, 0.6, 0)) < 4.2 and _still(it):
				n += 1
		_lies[k] = float(_lies.get(k, 0.0)) + dt if n >= int(e.get("n", 1)) else 0.0
		if _lies[k] > 0.7:
			_over(k, "done", int(e["pay"]))
		return
	var it = thing(k)
	if it == null or int(it.get_meta("favour", -1)) != k:
		_over(k, "lost", 0)
		return
	var p: Vector3 = it.global_position
	if until[k] > 0.0 and world.time > until[k]:
		if e.has("boom"):
			world.picks.gone(slot[k])
			world.boom.set_off("", p, 0.9)
		_over(k, "oh", 0)
		return
	match e["sort"]:
		"take":
			var d: Vector3 = p - goal(k)
			var there: bool = Vector2(d.x, d.z).length() < RING and absf(d.y) < 3.0 and _still(it)
			_lies[k] = float(_lies.get(k, 0.0)) + dt if there else 0.0
			if it.is_broken():
				_over(k, "oh", 0)
			elif _lies[k] > 0.7:
				_over(k, "done", int(e["pay"]))
		"sink":
			if p.y < -1.9 and Isle.height(p.x, p.z) < -2.2:
				_over(k, "done", int(e["pay"]))
				world._event_all("splash", [Vector3(p.x, -1.0, p.z), 1.6])
				world._event_all("favour", ["sunk", k, 0, slot[k], 0.0])
			elif it.is_broken() and not e.has("boom"):
				_over(k, "oh", 0)
		"drop":
			if not it.is_broken():
				if not world.holders_of(it).is_empty() or world.picks._in_something(it) or it.linear_velocity.length() < 0.6:
					_high[k] = p.y
				else:
					_high[k] = maxf(p.y, _high.get(k, p.y))
			else:
				var fell: float = float(_high.get(k, p.y)) - p.y
				_over(k, "done" if fell >= HIGH else "oh", int(e["pay"]) + PER_METRE * int(minf(fell, 150.0)) if fell >= HIGH else 0)


func _still(it) -> bool:
	return world.holders_of(it).is_empty() and it.linear_velocity.length() < 0.6 and not world.picks._in_something(it)


func _over(k: int, how: String, pay: int) -> void:
	world._event_all("favour", [how, k, 0, slot[k], float(pay)])


# ------------------------------------------------------------------ everybody

## `what`: "go", "again", "done", "oh" (that went wrong: they'll want it again), "lost" (nobody knows where it is), "sunk", or
## for somebody who's only just come "all": `list` are done, and those that are on are told one by one.
func told(what: String, k: int, id: int, i: int, much: float, list: Array = []) -> void:
	if what == "all":
		for j in state.size():
			state[j] = 2 if j in list else 0
		return
	var e: Dictionary = LIST[k]
	match what:
		"go", "again":
			state[k] = 1
			slot[k] = i
			until[k] = world.time + much if much > 0.0 else 0.0
			mine = k
			if id > 0:
				_turn_to(k, id)
				_say(k, "ask")
				if what == "go":
					world.sfx.play("pop", -8.0, 1.1)
		"done":
			state[k] = 2
			_say(k, "ta")
			world.sfx.play("cash", -4.0)
			Fx.balls(world.level_root, (goal(k) if e["sort"] == "take" else _at[k]) + Vector3(0, 1.2, 0), [UI.YELLOW, UI.TEAL, UI.CREAM], 22, 0.07, 4.0)
			_cheer(k)
			var all := done() == LIST.size()
			world.voice.note("%s  ·  $%d%s" % [e["title"], int(much), "" if all else "   (%d of %d favours)" % [done(), LIST.size()]], 5.0)
			Career.earn(int(much) + (ALL_OF_IT if all else 0))
			if all:
				world.voice.note("That's everybody. The whole archipelago owes you a favour now. It sends $%d instead." % ALL_OF_IT, 8.0)
			if world.multiplayer.is_server():
				_write()
			if not world.test_mode:
				Career.save()
		"oh", "lost":
			state[k] = 0
			if what == "oh":
				_say(k, "oh")
				world.sfx.play("lose", -10.0)
			else:
				world.voice.note("%s: lost. They've probably got another." % e["title"], 4.0)
		"sunk":
			world.picks.gone(i)
	if mine >= 0 and state[mine] != 1:
		mine = state.find(1)


func _write() -> void:
	var list: Array = []
	for k in state.size():
		if state[k] == 2:
			list.append(LIST[k]["key"])
	Career.data["favours"] = [] if list.size() == LIST.size() else list


## Over their head if you're with them, otherwise a line at the top.
func _say(k: int, which: String) -> void:
	var e: Dictionary = LIST[k]
	var line: String = e.get(which, "")
	var p = person(k)
	var me = world.local_player()
	if line == "":
		return
	if p != null and me != null and me.global_position.distance_to(_at[k]) < 16.0:
		world.voice.say(p.node, line, e["name"], Color("#FFE7BF"), true)
	else:
		world.voice.note("%s: %s" % [e["name"], line] if e["name"] != "" else line, 7.0)


func _turn_to(k: int, id: int) -> void:
	var p = person(k)
	var who = world.players.get(id)
	if p != null and who != null:
		var d: Vector3 = who.global_position - _at[k]
		p.yaw0 = atan2(-d.x, -d.z)


func _cheer(k: int) -> void:
	if world.anchors.has("people") and _able(k):
		world.anchors["people"].applaud(_at[k], 7.0, 4.0)


## For somebody who's only just come: [what, k, id, item, seconds, done].
func tidings() -> Array:
	var out: Array = []
	var list: Array = []
	for k in state.size():
		if state[k] == 2:
			list.append(k)
	out.append(["all", -1, 0, 0, 0.0, list])
	for k in state.size():
		if state[k] == 1:
			out.append(["go", k, 0, slot[k], maxf(0.0, until[k] - world.time)])
	return out


func _look_round() -> void:
	near = -1
	var me = world.local_player()
	if me == null or me.vehicle != null or not world.free_roam or not world.is_playing():
		return
	for k in state.size():
		if state[k] != 2 and me.global_position.distance_squared_to(_at[k]) < REACH * REACH and _able(k):
			near = k
			return


func _process(delta: float) -> void:
	if world == null:
		return
	_age += delta
	if near >= 0 and not world.test_mode and Input.is_action_just_pressed("interact"):
		world.request_favour(near)
	# (so that they're seen from down the street)
	var free: bool = world.free_roam
	for k in _mark.size():
		var l := _mark[k]
		var on := free and state[k] != 2
		if on:
			var p = person(k)
			on = p != null and p.state == 0 and not world.voice.is_talking(p.node)
			l.text = "!" if state[k] == 0 else "..."
			l.position.y = _at[k].y + 2.45 + 0.07 * sin(_age * 3.0 + k)
		l.visible = on
	# where it's meant to go
	var show_: bool = free and mine >= 0 and state[mine] == 1 and LIST[mine]["sort"] in ["take", "want"]
	if show_ and _ring == null:
		_ring = Races.light(Races._band(RING, 0.8), 2.0, Color("#FFD23F"))
		_ring.visibility_range_end = 260.0
		add_child(_ring)
	var there := Vector3.INF
	if show_:
		there = goal(mine) if LIST[mine]["sort"] == "take" else _at[mine]
	if _ring != null:
		_ring.visible = show_
		if show_:
			_ring.position = there + Vector3(0, -0.1, 0)
	if there != _beam_at:
		_beam_at = there
		for b in _beam:
			if is_instance_valid(b):
				b.queue_free()
		_beam = load("res://scripts/city.gd").make_marker(world.level_root, there + Vector3(0, 0.0 if LIST[mine]["sort"] == "take" else 3.6, 0), UI.YELLOW, "") if show_ else []
