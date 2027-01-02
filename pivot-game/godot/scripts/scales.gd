## Somebody who buys whatever's put on their scales: the flea market's (market.gd), and the one on the pier at Clamshell
## Cove (fishing.gd). The host says what's sold and for how much; everybody in the crew gets paid.
extends Node

const Art = preload("res://scripts/art.gd")
const Career = preload("res://scripts/career.gd")
const Fx = preload("res://scripts/fx.gd")
const Picks = preload("res://scripts/picks.gd")

const PLATE := 1.85                  # half as wide as the scales are
const WAIT := 0.9                    # s it has to lie there

var world: Node = null
var which := 0                       # 0: the flea market's, 1: the pier's
var says := "fence"                  # whose lines (voice_lines.gd): "fence_hello", "fence_buys" ...
var buyer: Node3D
var plate := Vector3.ZERO
var dial: Node3D
var _hand := -130.0                  # degrees, and where it's going
var _hand_to := -130.0
var _hand_t := 0.0
var _lies := {}                      # host: item -> how long it's lain on the scales
var _told := -99.0
var _hello := -99.0


## `who`, `on` and `clock`: a model's spots, [where, which way].
func set_up(who: Array, on: Array, clock: Array) -> void:
	plate = on[0]
	buyer = Node3D.new()
	buyer.name = "Buyer"
	buyer.position = who[0]
	add_child(buyer)
	_make_hand(clock)


func _make_hand(at: Array) -> void:
	dial = Node3D.new()
	dial.name = "Hand"
	var bar := MeshInstance3D.new()
	var m := BoxMesh.new()
	m.size = Vector3(0.035, 0.5, 0.012)
	bar.mesh = m
	bar.position = Vector3(0, 0.19, -0.02)
	bar.material_override = Art.flat(Color("#D8433B"), 0.5)
	bar.visibility_range_end = 90.0
	dial.add_child(bar)
	dial.transform = Transform3D(Basis(Vector3.UP, float(at[1])), at[0])
	add_child(dial)
	_turn_hand()


func _turn_hand() -> void:
	dial.rotation.z = deg_to_rad(_hand)


## Where the hand points for that much money.
static func _angle(much: int) -> float:
	var k := 0.0
	var marks := [0, 10, 50, 100, 500, 1200]
	for i in marks.size() - 1:
		k += clampf(inverse_lerp(marks[i], marks[i + 1], much), 0.0, 1.0)
	return -130.0 + 52.0 * k


func _process(delta: float) -> void:
	if world == null or dial == null:
		return
	_hand_t = maxf(0.0, _hand_t - delta)
	if _hand_t <= 0.0:
		_hand_to = -130.0
	if absf(_hand - _hand_to) > 0.05:
		_hand = lerpf(_hand, _hand_to, minf(1.0, delta * 5.0))
		_turn_hand()
	# (a word to whoever walks up)
	var me = world.local_player()
	if me != null and me.seat < 0 and world.is_playing() and world.time - _hello > 45.0 and me.global_position.distance_squared_to(plate) < 30.0:
		_hello = world.time
		world.voice.at(buyer, says + "_hello", world.voice.pick(says + "_hello"), "", Color("#FFE7BF"), true)


func _physics_process(delta: float) -> void:
	if world == null or not world.multiplayer.is_server() or not world.is_playing() or world.picks == null:
		return
	for i in world.items.size():
		var it = world.items[i]
		if it.sold or not _on_plate(it):
			_lies.erase(i)
			continue
		if not world.holders_of(it).is_empty() or it.strapped or it.linear_velocity.length() > 0.5:
			_lies[i] = 0.0
			continue
		_lies[i] = float(_lies.get(i, 0.0)) + delta
		if float(_lies[i]) < WAIT:
			continue
		_lies.erase(i)
		if not it.junk:
			if world.time - _told > 12.0:
				_told = world.time
				world._event_all("sold", [-1, 0, says + "_cargo", which])
			continue
		var much := worth(it)
		var line := says + ("_junk" if it.is_broken() else "_dear" if much >= 200 else "_buys")
		world._event_all("sold", [i, much, line, which])


func _on_plate(it) -> bool:
	var d: Vector3 = it.global_position - plate
	return absf(d.x) < PLATE and absf(d.z) < PLATE and d.y > -0.2 and d.y < 2.2


## What they give for it: more or less what it's worth, by how they're feeling and what's left of it.
func worth(it) -> int:
	var full := float(Picks.price(it.kind, it.mass))
	if it.is_broken():
		return maxi(1, roundi(full * 0.1))
	return maxi(1, roundi(full * lerpf(0.35, 1.0, it.condition / 100.0) * randf_range(0.8, 1.15)))


## Everybody: it's theirs now, and the crew's a little richer. `late`: it was, before we came.
func bought(slot: int, much: int, line: String, late := false) -> void:
	if slot >= 0 and slot < world.items.size():
		var it = world.items[slot]
		if not late:
			Fx.dust(world.level_root, it.global_position, 1.2, Color(0.93, 0.90, 0.80))
		var what: String = it.item_name
		world.picks.gone(slot)
		if not late:
			_hand_to = _angle(much)
			_hand_t = 5.0
			world.sfx.play_at("cash", plate + Vector3(0, 1.0, 0), 0.0, randf_range(0.95, 1.1))
			world.voice.note("Sold: %s, $%d" % [what, much], 3.5)
			if not Career.data.is_empty() or not world.test_mode:
				Career.earn(much)
				if not world.test_mode:
					Career.save()
	if not late:
		world.voice.at(buyer, line, world.voice.pick(line), "", Color("#FFE7BF"), true)
