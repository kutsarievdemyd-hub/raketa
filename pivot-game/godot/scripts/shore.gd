## What stands along the city's new shores and on Crate Island's hill: the pier and the beach's huts, the golf club,
## the yacht harbour, the EVER GIVEN UP across the strait, FORT NIGHTLY and MOUNT RETURNMORE. The models are
## tools/make_shore.py's and tools/make_harbour.py's (what the names of their spots mean: sites.gd fill()).
extends RefCounted

const Airport = preload("res://scripts/airport.gd")
const Arch = preload("res://scripts/arch.gd")
const Art = preload("res://scripts/art.gd")
const Cars = preload("res://scripts/cars.gd")
const City = preload("res://scripts/city.gd")
const Isle = preload("res://scripts/isle.gd")
const Sites = preload("res://scripts/sites.gd")

const SEA := -1.2
## The jetties go out from the quay at x = 342; [which boat, at which berth (from the quay out), which side of the jetty].
const QUAY_X := 342.2
const JETTIES := {
	70.0: [["hy_m3", 0, -1], ["hy_s1", 0, 1], ["hy_m1", 1, 1], ["hy_sunk", 2, -1], ["hy_s4", 3, 1], ["hy_m4", 4, -1]],
	142.0: [["hy_m2", 0, -1], ["hy_s3", 1, 1], ["hy_s2", 2, -1], ["hy_m1", 3, -1]],
}
const LONG := {"hy_m1": 17.0, "hy_m2": 15.0, "hy_m3": 21.0, "hy_m4": 18.0, "hy_s1": 10.5, "hy_s2": 12.5, "hy_s3": 9.0, "hy_s4": 9.8, "hy_sunk": 8.0}


static func build(c: Dictionary) -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 7373
	var was: String = c.get("town", "")
	c["town"] = "hills"
	_beach(c, rng)
	_golf(c, rng)
	_harbour(c, rng)
	_strait(c, rng)
	_landings(c, rng)
	var land: Dictionary = Isle.book("home").things
	for e in [["hb_letters", "letters", 8.0], ["hf_fort", "fort", 26.0], ["hb_bar", "bar", 16.0]]:
		if land.has(e[1]):
			var p: Array = land[e[1]]
			_put(c, e[0], Vector3(p[0], p[1], p[2]), p[3], e[2], rng)
	_put(c, "hm_mount", Vector3(866.0, 13.0, 45.0), PI / 2, 30.0, rng)
	c["town"] = was


static func _put(c: Dictionary, name: String, at: Vector3, yaw: float, reach: float, rng: RandomNumberGenerator, road := 4.0, way: Material = null) -> Dictionary:
	if not Arch.has(name):
		return {}
	var s := Arch.put(c, name, at, yaw)
	Sites.fill(c, s["spots"], at, reach, rng, road, way)
	return s


static func _beach(c: Dictionary, rng: RandomNumberGenerator) -> void:
	_put(c, "hb_pier", Vector3(154.0, 0.02, -146.0), 0.0, 100.0, rng)
	for e in [["hb_huts", 12.0, -172.0], ["hb_shack", 100.0, -177.0], ["hb_volley", 124.0, -180.0], ["hb_couch", -10.0, -177.0]]:
		_put(c, e[0], Sites.at(e[1], e[2]), 0.0, 14.0, rng)
	# a path over the headland to the bar
	var sand := Art.surface("sand", 2.0, Color(0.93, 0.86, 0.72))
	Sites.strip(c, Vector3(-86.0, 0.0, -138.0), Vector3(-92.0, 0.0, -176.0), 0.9, sand)
	Sites.strip(c, Vector3(-92.0, 0.0, -176.0), Vector3(-94.0, 0.0, -217.4), 0.9, sand)
	# whoever's paid for a towel lies on it
	var towels: Array = c.get("towels", [])
	var crowd := Airport._crowd(c, Vector3(20.0, 0.2, -180.0), 200.0)
	for k in towels.size():
		if k % 3 == 0:
			var p: Vector3 = towels[k]
			Airport._who(c, crowd, ["ped_beach", "ped_tourist", "ped_lady", "ped_beach"][(k / 3) % 4], p + Vector3(0.8, 0.02, 0.4), 0.0, "sleep", rng)


static func _golf(c: Dictionary, rng: RandomNumberGenerator) -> void:
	var home := Isle.book("home")
	var p: Array = home.things["club"]
	_put(c, "hc_club", Vector3(p[0], p[1], p[2]), p[3], 24.0, rng, 6.0)
	for k in 3:
		var h: Vector3 = home.spots["hole%d" % (k + 1)]
		var t: Vector3 = home.spots["tee%d" % (k + 1)]
		h.y = Sites.ground(h.x, h.z)
		t.y = Sites.ground(t.x, t.z)
		var d := h - t
		var yaw := atan2(-d.x, -d.z)
		_put(c, "hc_flag", h, yaw + 0.6, 6.0, rng)
		# (beside the tee, so that nobody has to play over it)
		_put(c, "hc_tee", t + Basis(Vector3.UP, yaw) * Vector3(2.6, 0, 1.0), yaw, 8.0, rng)
		# (how one gets there: on foot is for the caddy)
		var by := t + Basis(Vector3.UP, yaw) * Vector3(-4.6, 0, 2.4)
		by.y = Sites.ground(by.x, by.z)
		Cars.parked(c["root"], "golf_cart", Color(["#2F6DB5", "#C23B2E", "#F1EEE6"][k]), by, yaw + 0.25)


static func _harbour(c: Dictionary, rng: RandomNumberGenerator) -> void:
	for z: float in JETTIES:
		_put(c, "hy_jetty", Vector3(QUAY_X, 0.0, z), -PI / 2, 34.0, rng)
		for e: Array in JETTIES[z]:
			var side: float = e[2]
			var far: float = 2.4 + float(LONG[e[0]]) * 0.5 + (1.2 if String(e[0]).begins_with("hy_m") else 0.0)
			# (stern to the jetty; the one that sank isn't particular)
			_put(c, e[0], Vector3(QUAY_X + 12.5 + 9.0 * float(e[1]), SEA, z + side * far), (PI if side > 0.0 else 0.0) + rng.randf_range(-0.03, 0.03), 10.0, rng)
	Sites.clear(c, Rect2(308, 130, 26, 24))
	_put(c, "hy_club", Vector3(317.0, 0.01, 142.0), -PI / 2, 14.0, rng, 1.0)


## Where the boat puts in at the snow island and at the volcano (jobs.gd: "snowport", "lavaport").
static func _landings(c: Dictionary, rng: RandomNumberGenerator) -> void:
	const OUT := 50.0  # (from the shore to where the boat ties up: tools/make_piers.py)
	const OFF := 4.6
	for e in [["snowport", "hp_snow", Vector3(730.0, 0.0, -486.0), PI, PI / 2, "Numb Toe Landing"],
			["lavaport", "hp_lava", Vector3(604.0, 0.0, 690.0), PI / 2, 0.0, "LAVALAND Landing"]]:
		var out := Basis(Vector3.UP, float(e[3])) * Vector3.FORWARD
		var at: Vector3 = e[2]
		var end := at + out * OUT
		var side := Vector3(absf(out.z), 0, absf(out.x)) * 19.0
		var lo := (at - side).min(end + side)
		var hi := (at - side).max(end + side)
		Sites.clear(c, Rect2(lo.x, lo.z, hi.x - lo.x, hi.z - lo.z))
		_put(c, e[1], at + Vector3(0, 0.02, 0), e[3], 60.0, rng)
		c["transport"][e[0]] = {"pos": Vector3(end.x, SEA, end.z) + out * OFF, "yaw": e[4], "cargo": at + out * 43.0, "away": -out,
			"name": e[5], "spawn": at + out * 35.0, "face": out, "lay": [-6.5, 6.5, -4.0, 4.0]}
	# trodden into the snow, up to the village
	var snow := Art.surface("snow", 3.0, Color(0.80, 0.84, 0.90))
	Sites.strip(c, Vector3(730.0, 0.0, -485.0), Vector3(730.0, 0.0, -563.0), 1.6, snow)


## 84 metres of ship across 63 metres of water. The stern's on Crate Island's quay, the bow's up the beach.
static func _strait(c: Dictionary, rng: RandomNumberGenerator) -> void:
	var yaw := -2.406
	var mid := Vector3(678.0, SEA, 266.0)
	_put(c, "hy_ship", mid, yaw, 46.0, rng)
	# what's being done about it
	var b := Basis(Vector3.UP, yaw)
	var bow := mid + b * Vector3(0, 0, -42.0)
	# (at the water's edge beside it: further up it's too steep to stand on)
	var dig := bow + b * Vector3(9.8, 0, 4.7)
	dig.y = Sites.ground(dig.x, dig.z)
	Cars.parked(c["root"], "excavator", Color("#E9B93C"), dig, yaw + PI / 2)
	var crowd := Airport._crowd(c, bow, 18.0)
	for e in [["ped_worker", -3.6, -8.5, "cross", 0.2], ["ped_office", 1.4, -11.0, "clipboard", -0.1], ["ped_tourist", -8.6, -12.0, "film", 0.4], ["ped_grandpa", -6.4, -13.0, "point", 0.3], ["ped_kid", 8.8, -12.0, "cheer", -0.5], ["ped_worker", 6.9, -4.0, "lean", 1.2]]:
		var p := bow + b * Vector3(e[1], 0, e[2])
		p.y = Sites.ground(p.x, p.z)
		if p.y > -0.9:
			Airport._who(c, crowd, e[0], p, yaw + PI + float(e[4]), e[3], rng)
	for k in 5:
		var p := bow + b * Vector3(-7.0 + k * 3.4, 0, -14.6)
		p.y = Sites.ground(p.x, p.z)
		City._prop(c, "barrier", p, yaw, Vector3(1.2, 1.0, 0.4), 90.0)
