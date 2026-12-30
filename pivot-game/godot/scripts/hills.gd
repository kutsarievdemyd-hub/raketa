## Upper Crust, the hills east of town: villas, and whoever can afford them. The houses are
## tools/make_hills.py's (what stands in each is told by the names of its spots: sites.gd fill()), their plots
## tools/make_isles.py's. Built after everything else in the islands, from a random stream of its own.
extends RefCounted

const Arch = preload("res://scripts/arch.gd")
const City = preload("res://scripts/city.gd")
const Isle = preload("res://scripts/isle.gd")
const Sites = preload("res://scripts/sites.gd")

## Which house stands on which plot (as they come in the land's list).
const VILLAS := ["hv_deco", "hv_tudor", "hv_casa", "hv_glass", "hv_castle", "hv_deco2", "hv_casa2", "hv_glass2", "hv_haul", "hv_frame", "hv_tudor2", "hv_glass3"]


static func build(c: Dictionary) -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 6161
	var was: String = c.get("town", "")
	c["town"] = "hills"
	var plots: Array = Isle.book("home").things.get("villas", [])
	for i in mini(plots.size(), VILLAS.size()):
		_villa(c, VILLAS[i], Vector3(plots[i][0], plots[i][1], plots[i][2]), plots[i][3], rng)
	c["town"] = was


static func _villa(c: Dictionary, name: String, at: Vector3, yaw: float, rng: RandomNumberGenerator) -> void:
	if not Arch.has(name):
		return
	var s: Dictionary = Arch.put(c, name, at, yaw)["spots"]
	Sites.fill(c, s, at, 30.0, rng)
	var b := Basis(Vector3.UP, yaw)
	for sx in [-1.0, 1.0]:
		City._hedge(c, at + b * Vector3(sx * 12.95, 0, -11.4), at + b * Vector3(sx * 12.95, 0, 11.6), 1.15)
