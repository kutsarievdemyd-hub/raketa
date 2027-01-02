## A mover gets better at whatever they do a lot of: running, carrying, throwing, driving, flying, not breaking things.
## Everybody's own, kept in their own career file; the host is told how good everybody is (world.gd, "good"), because it does
## the lifting, the throwing and the driving for all of them.
extends RefCounted

const Career = preload("res://scripts/career.gd")

const MOST := 10
## key: [what it's called, how much makes the first level (every next one takes as much more), what it's good for]
const ALL := {
	"legs": ["Legs", 140.0, "Run faster, jump higher."],
	"back": ["Back", 110.0, "Heavy things weigh less. You carry them faster."],
	"arms": ["Arms", 60.0, "Throw things further. They still weren't yours."],
	"hands": ["Hands", 70.0, "What you carry breaks less when you bump it into the doorframe. Again."],
	"wheel": ["Driving", 170.0, "Everything on wheels grips better when you're at the wheel."],
	"wings": ["Flying", 90.0, "Whatever flies does more of what you meant."],
}
const SAID := {
	"legs": ["You could outrun a pensioner now. A slow one.", "The dog's stopped trying to keep up.", "Stairs have started to fear you.", "Somebody asked if you do this for a living. You do."],
	"back": ["You can lift a couch and your spirits.", "The fridge called you 'sir'.", "Your back has stopped making that noise.", "Pianos move over when you walk in."],
	"arms": ["That's how far a lamp flies. Good to know.", "You could post a parcel from here.", "The neighbours have moved their cars.", "Somewhere, a shot-putter is crying."],
	"hands": ["You carried a vase and it's still a vase.", "Eggs trust you.", "You could move a soap bubble.", "Mrs. Higgins almost smiled."],
	"wheel": ["You've found out what the other pedal does.", "Your passengers have opened their eyes.", "You parked. Between the lines. Nobody saw it.", "The insurance has sent a thank-you card."],
	"wings": ["You know which way is up now.", "You landed, and then the plane stopped. In that order.", "The tower has stopped screaming.", "Seagulls salute you."],
}

static var _fresh := 0.0        # what's been learnt since it was last written down
static var _held := {}          # {key: what's come in since the last time anybody counted}


static func points(k: String) -> float:
	var s = Career.all().get("skills", {})
	return float(s.get(k, 0.0)) if s is Dictionary else 0.0


## 0..MOST. (Level n takes n(n+1)/2 times what the first one took.)
static func level(k: String) -> int:
	return level_of(points(k) / float(ALL[k][1]))


static func level_of(much: float) -> int:
	return clampi(int((sqrt(1.0 + 8.0 * maxf(much, 0.0)) - 1.0) * 0.5), 0, MOST)


## How far it is to the next one, 0..1.
static func on_the_way(k: String) -> float:
	var n := level(k)
	if n >= MOST:
		return 1.0
	var much := points(k) / float(ALL[k][1])
	return clampf((much - n * (n + 1) * 0.5) / (n + 1), 0.0, 1.0)


## Every step, whatever they're at (cheap: it's counted once a second).
static func did(k: String, much: float) -> void:
	_held[k] = float(_held.get(k, 0.0)) + much


## Once a second: [[key, new level], ...] for what they've got better at.
static func count() -> Array:
	var out: Array = []
	for k: String in _held:
		var n := learn(k, _held[k])
		if n > 0:
			out.append([k, n])
	_held.clear()
	return out


## Learnt a bit more. Returns the new level when that was enough for one, else -1.
static func learn(k: String, much: float) -> int:
	if much <= 0.0:
		return -1
	var d: Dictionary = Career.all()
	if not d.get("skills") is Dictionary:
		d["skills"] = {}
	var was := level(k)
	d["skills"][k] = points(k) + much
	_fresh += much / float(ALL[k][1])
	var now := level(k)
	if now > was or _fresh > 1.0:
		_fresh = 0.0
		Career.save()
	return now if now > was else -1


static func said(k: String, n: int) -> String:
	var l: Array = SAID[k]
	return "%s %d.  %s" % [String(ALL[k][0]).to_upper(), n, l[clampi((n - 1) * l.size() / MOST, 0, l.size() - 1)]]


## All of them, for the host: {key: 0..1}.
static func good() -> Dictionary:
	var out := {}
	for k: String in ALL:
		out[k] = level(k) / float(MOST)
	return out
