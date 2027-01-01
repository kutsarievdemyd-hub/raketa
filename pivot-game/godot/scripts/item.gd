## A deliverable item (couch, vase, boxes...).
## The host simulates its physics and damage; clients get snapshots and just follow them.
extends RigidBody3D

const Art = preload("res://scripts/art.gd")
const Fx = preload("res://scripts/fx.gd")

var world: Node
var item_id: int = 0
var item_name: String = "Thing"
var value: float = 100.0
var condition: float = 100.0
var fragility: float = 1.0
var half_extents: Vector3 = Vector3(0.3, 0.3, 0.3)
var heavy: bool = false
var junk: bool = false  # set dressing you can throw around; not paid, not counted
var picked := false     # it was somebody's, somewhere in town (picks.gd)
var sold := false       # it's gone for good, only its number's left
var spawn: Transform3D
var biggest_hit: float = 0.0
var last_holder: int = 0
var model: Node3D
var kind: String = ""
var stop: int = 0       # which of the job's drop-offs it's for
var _for := ""          # what that's called, when there are several
var melts := false      # it gets smaller instead of crooked
var _thin := 1.0
var _whole := {}

# damage you can see (every peer does this itself, from the synced condition)
var _shown_cond := 100.0
var _broken_shown := false
var _colors: Array = []

# client-side interpolation targets
var net_pos: Vector3
var net_rot: Quaternion
var _ride = null            # guest: the vehicle this is in the back of
var _ride_rel := Transform3D()   # where in it the host has it
var _rel := Transform3D()        # and where we show it

var _prev_vel := Vector3.ZERO
var _last_hit := -10.0

# strapped down in the truck: the host carries it along with the truck
var strapped := false
var strap_local := Transform3D.IDENTITY
var _strap_vis: Node3D

const HIT_SPEED := 2.6

# a broken extinguisher flies around under its own power for a while
var _rocket_t := 0.0
var _flies := 0.0              # s: it's been blown away by something, and is allowed to be that fast
var _damp := 0.3


func setup(w: Node, id: int, nm: String, model_name: String, kg: float, worth: float, fragile: float, extents: Vector3) -> void:
	world = w
	item_id = id
	item_name = nm
	name = "Item%d" % id
	mass = kg
	value = worth
	fragility = fragile
	half_extents = extents
	heavy = kg >= 15.0
	contact_monitor = true
	max_contacts_reported = 6
	collision_mask = 1 | 2 | 8
	can_sleep = true
	continuous_cd = true
	linear_damp = 0.3
	angular_damp = 1.5
	var pm := PhysicsMaterial.new()
	pm.friction = 0.8
	pm.bounce = 0.05
	physics_material_override = pm
	kind = model_name
	model = Art.folded(model_name)
	add_child(model)
	_colors = Fx.colors_of(model)
	Art.indoors(model)
	add_to_group("items")
	if model_name == "flamingo":
		# it's full of air: drifts down, bounces, and wanders off in the wind
		gravity_scale = 0.22
		linear_damp = 1.4
		angular_damp = 2.5
		pm.bounce = 0.55
	elif model_name == "disco_ball":
		pm.bounce = 0.3


## One of several drop-offs: a round sticker in its colour, and its letter.
func goes_to(k: int, where: String, col: Color) -> void:
	stop = k
	_for = where
	var he := half_extents
	var paint := Art.glow(col, 0.55)
	for e in [[Vector3(0, he.y + 0.012, 0), Basis()], [Vector3(0, he.y * 0.35, he.z + 0.012), Basis(Vector3.RIGHT, PI / 2)], [Vector3(0, he.y * 0.35, -he.z - 0.012), Basis(Vector3.RIGHT, -PI / 2)]]:
		var m := MeshInstance3D.new()
		var disc := CylinderMesh.new()
		disc.top_radius = 0.115
		disc.bottom_radius = 0.115
		disc.height = 0.012
		disc.radial_segments = 20
		disc.rings = 0
		m.mesh = disc
		m.material_override = paint
		m.transform = Transform3D(e[1], e[0])
		m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		m.visibility_range_end = 45.0
		add_child(m)
		var l := Art.label(m, Vector3(0, 0.009, 0), char(65 + k), 90, Color("#1F2430"), false)
		l.rotation.x = -PI / 2
		l.outline_size = 0
		l.pixel_size = 0.0019
		l.visibility_range_end = 20.0


func setup_network_role(is_host: bool) -> void:
	if not is_host:
		Art.follow(self)
		contact_monitor = false
	else:
		Art.smooth(self)
	net_pos = global_position
	net_rot = global_basis.get_rotation_quaternion()


## Guest: the host has this in the back of `v` (null: it hasn't).
func ride_in(v) -> void:
	if v == null:
		_ride = null
		return
	_ride_rel = v.net_xform.affine_inverse() * Transform3D(Basis(net_rot), net_pos)
	if _ride != v:
		_ride = v
		_rel = Art.shown(v).affine_inverse() * global_transform


## Orange ratchet straps over the top (every peer, on the host's say-so).
func show_strap(on: bool) -> void:
	if on and _strap_vis == null:
		_strap_vis = Node3D.new()
		add_child(_strap_vis)
		var m := Art.flat(Color("#FF8A3D"), 0.7)
		var he := half_extents
		for z in [-he.z * 0.45, he.z * 0.45]:
			Art.mesh_box(_strap_vis, Vector3(0, he.y + 0.015, z), Vector3(he.x * 2.0 + 0.05, 0.03, 0.07), m)
			for sx in [-1.0, 1.0]:
				Art.mesh_box(_strap_vis, Vector3(sx * (he.x + 0.02), 0, z), Vector3(0.03, he.y * 2.0 + 0.04, 0.07), m)
			Art.mesh_box(_strap_vis, Vector3(he.x * 0.4, he.y + 0.035, z), Vector3(0.1, 0.04, 0.09), Art.flat(Color("#3A3D44"), 0.4, 0.6))
	if _strap_vis != null:
		_strap_vis.visible = on


func is_broken() -> bool:
	return condition <= 0.0


func grab_label() -> String:
	if _for != "":
		return "%s, for %s%s" % [item_name, _for, "  (heavy: needs a friend)" if heavy else ""]
	if heavy:
		return "%s  (heavy: needs a friend)" % item_name
	return item_name


## Lift capacity of one player for this item. Two players are needed for heavy items,
## but a lone player (solo mode) gets enough strength to manage it slowly.
func lift_per_player(players: int) -> float:
	var w := mass * 9.8
	if players <= 1 or not heavy:
		return w + maxf(w * 0.25, 90.0)
	return w * maxf(0.6, 1.2 / float(players)) + 40.0


func apply_hold(holder_vel: Vector3, local_point: Vector3, target: Vector3, players: int, strong := 1.0) -> float:
	var gp := to_global(local_point)
	var err := target - gp
	var r := gp - global_position
	var point_vel := linear_velocity + angular_velocity.cross(r)
	var rel := point_vel - holder_vel
	var m := mass
	var k := 30.0 * m + 60.0
	var c := 1.6 * sqrt(k * m)
	var f := err * k - rel * c
	var horiz := Vector3(f.x, 0.0, f.z).limit_length(mass * 9.8 * 1.4 + 60.0)
	var lift := lift_per_player(players) * strong
	var vert := clampf(f.y, -lift, lift)
	apply_force(horiz + Vector3(0, vert, 0), r)
	# calm down wild spinning a little while held
	apply_torque(-angular_velocity * m * 0.4)
	return err.length()


## How fast what it lies in is going (nothing: it isn't in anything that moves).
func _taken_along() -> Vector3:
	var t: RigidBody3D = world.truck if world != null and is_instance_valid(world.truck) else null
	if t == null or t.linear_velocity.length_squared() < 1.0 or not t.local_cargo_point(global_position):
		return Vector3.ZERO
	return t.linear_velocity + t.angular_velocity.cross(global_position - t.global_transform * t.center_of_mass)


var _last_bonk: float = -10.0
const SEA_Y := -1.2
const AIR := 0.1        # the damping that every body has, on top of its own (Godot's default)
var _wet := false
var _adrift := 0.0      # s in the sea

## How long it floats (s), 0: like a stone. Somebody's favour may want it gone (favours.gd).
func afloat() -> float:
	if has_meta("favour"):
		return 2.5
	var dense := mass / (8000.0 * maxf(0.001, half_extents.x * half_extents.y * half_extents.z))
	return clampf(60.0 * (1.0 - dense * 1.6), 0.0, 50.0)


func _physics_process(_delta: float) -> void:
	if not multiplayer.is_server() or sold:
		return
	if strapped:
		_prev_vel = linear_velocity
		return
	if _rocket_t > 0.0:
		_rocket_t -= _delta
		sleeping = false
		# thrust opposite the nozzle, plus a wobble so it spins around wildly
		var thrust := global_basis.y * 58.0 - global_basis.x * 34.0
		apply_force(thrust, -global_basis.y * 0.15)
		apply_torque(Vector3(1.5 * sin(_rocket_t * 5.0), 5.0 * sin(_rocket_t * 9.0), 1.5 * cos(_rocket_t * 4.0)))
	var v := linear_velocity
	# in the back of something that moves: the air in there comes along (it doesn't blow the load backwards)
	var ride := _taken_along()
	if ride != Vector3.ZERO:
		apply_central_force(ride * (linear_damp + AIR) * mass)
	# safety: depenetration glitches (item squeezed by a player) must not launch it into orbit
	# (unless something meant to: headland.gd's foghorn)
	var most := 18.0
	if _flies > 0.0:
		_flies -= _delta
		most = 36.0
		# (a mattress catches more air than a safe)
		linear_damp = clampf(0.03 + 2.4 * half_extents.length_squared() / mass, 0.03, 0.9) if _flies > 0.0 else _damp
	if (v - ride).length() > most:
		v = ride + (v - ride).limit_length(most)
		linear_velocity = v
	# damage comes from losing speed in an impact, not from being shoved from rest
	var dv := minf((v - _prev_vel).length(), _prev_vel.length() * 1.6)
	var pre_speed := maxf((_prev_vel - ride).length(), (v - ride).length())
	var was := _prev_vel
	_prev_vel = v
	if world == null or not world.is_playing() or world.time < 1.5:
		return
	if global_position.y < -8.0:
		_fell()
		return
	if global_position.y < SEA_Y:
		# in the sea: a splash going in; it floats for a while (the lighter for its size, the longer), then it's had enough
		# and sinks (and turns up back at the pickup)
		if not _wet:
			_wet = true
			_adrift = 0.0
			world.on_splash(global_position, clampf(mass / 40.0, 0.3, 1.5))
		_adrift += _delta
		linear_velocity *= 0.95
		angular_velocity *= 0.95
		if _adrift < afloat():
			apply_central_force(Vector3.UP * mass * clampf(9.8 + (SEA_Y - 0.25 * half_extents.y - global_position.y) * 14.0, 0.0, 30.0))
		return
	_wet = false
	# out of a window (or in through one): the glass goes, it carries on
	if was.length() > 3.4 and mass >= 1.0:
		for b in get_colliding_bodies():
			if b.has_meta("glass"):
				world.break_glass(b.get_meta("glass")[0], b.get_meta("glass")[1], was)
				linear_velocity = was * 0.75
				_prev_vel = linear_velocity
				return
	# a heavy thing flying into a mover knocks them flat
	if mass >= 1.5 and pre_speed > 5.5 and world.time - _last_bonk > 1.0:
		var holders: Array = world.holders_of(self)
		for b in get_colliding_bodies():
			if b.is_in_group("players") and not holders.has(b.peer_id) and b.seat < 0 \
					and not (b.peer_id == last_holder and world.time - float(get_meta("thrown_at", -10.0)) < 0.6):
				_last_bonk = world.time
				world.on_player_hit(b, self, pre_speed)
				break
	if dv > HIT_SPEED and world.time - _last_hit > 0.25:
		# a shove from a walking mover is not an impact
		var hit_world := false
		for b in get_colliding_bodies():
			if b.is_in_group("players"):
				hit_world = false
				break
			hit_world = true
		if hit_world and world.anchors.get("resort") != null and world.anchors["resort"].soft(global_position):
			hit_world = false              # (on the bouncy castle: that's what it's for)
		if hit_world and world.time - float(get_meta("wet", -99.0)) < 4.0:
			hit_world = false              # (just out of the sea, and glad of it)
		if hit_world:
			_last_hit = world.time
			var dmg := minf(45.0, (dv - HIT_SPEED) * 5.0 * fragility)
			# (dropped from a roof or a plane: no matter what it's made of, that's that)
			dmg += maxf(0.0, -was.y - 13.0) * 15.0 * minf(1.0, fragility * 2.0)
			var by: Array = world.holders_of(self)
			if not by.is_empty():
				dmg *= 1.0 - 0.4 * world.skill(int(by[0]), "hands")
			condition = maxf(0.0, condition - dmg)
			biggest_hit = maxf(biggest_hit, dv)
			world.on_item_hit(self, dmg, dv)


## Host: off it goes, at `vel` more than it had.
func blown(vel: Vector3, spin: Vector3) -> void:
	if _flies <= 0.0:
		_damp = linear_damp
	_flies = 5.0
	sleeping = false
	linear_velocity += vel
	angular_velocity += spin


## Host: back to where it was picked up, whatever has become of it.
func bring_back() -> void:
	global_transform = spawn
	reset_physics_interpolation()
	linear_velocity = Vector3.ZERO
	angular_velocity = Vector3.ZERO
	_prev_vel = Vector3.ZERO


func _fell() -> void:
	bring_back()
	if junk:
		return
	condition = maxf(0.0, condition - 30.0)
	world.on_item_lost(self)


# cartoon squash-and-stretch when something lands hard (every peer, from positions)
var _sq_last_y := 0.0
var _sq_dt := 0.0
var _sq_vy := 0.0
var _sq_amount := 0.0
var _sq_t := 10.0
var _sq_applied := Vector3.ONE


func _squash(delta: float) -> void:
	if model == null or _broken_shown:
		return
	_sq_dt += delta
	var y := global_position.y
	if absf(y - _sq_last_y) > 0.0005 or _sq_dt > 0.1:
		var vy := (y - _sq_last_y) / _sq_dt
		if _sq_vy < -3.0 and vy > _sq_vy * 0.35 and _sq_dt < 0.1:
			_sq_amount = clampf(-_sq_vy * 0.035, 0.05, 0.28) / (1.0 + mass * 0.02)
			_sq_t = 0.0
		_sq_vy = vy
		_sq_last_y = y
		_sq_dt = 0.0
	_sq_t += delta
	var k := 0.0
	if _sq_t < 0.6:
		k = _sq_amount * cos(_sq_t * 26.0) * exp(-_sq_t * 7.0)
	var f := Vector3(1.0 + k * 0.6, 1.0 - k, 1.0 + k * 0.6)
	if f != _sq_applied:
		model.scale = model.scale / _sq_applied * f
		_sq_applied = f


func _process(delta: float) -> void:
	if sold:
		return
	_damage_fx()
	_squash(delta)
	if multiplayer.is_server():
		return
	var k := minf(1.0, delta * 18.0)
	if _ride != null and is_instance_valid(_ride):
		# cargo rides solidly with what it's in, however late the news from the host is
		_rel = _rel.interpolate_with(_ride_rel, k)
		global_transform = Art.shown(_ride) * _rel
		return
	global_position = global_position.lerp(net_pos, k)
	var q := global_basis.get_rotation_quaternion().slerp(net_rot, k)
	global_basis = Basis(q)


# ---------------------------------------------------------------- visible damage

func _damage_fx() -> void:
	if melts and model != null and not _broken_shown:
		# (little by little doesn't dent it)
		if _shown_cond - condition < 3.0:
			_shown_cond = condition
		if not _whole.has("at"):
			_whole = {"at": model.transform}
		var s := snappedf(lerpf(0.55, 1.0, condition / 100.0), 0.01)
		if s != _thin:
			_thin = s
			var x: Transform3D = _whole["at"]
			model.transform = Transform3D(x.basis.scaled(Vector3.ONE * s), x.origin * s - Vector3(0, half_extents.y * (1.0 - s), 0))
	if condition < _shown_cond - 5.0:
		var drop := _shown_cond - condition
		_shown_cond = condition
		var parent := get_parent()
		var chip := clampf(minf(half_extents.x, half_extents.z) * 0.25, 0.03, 0.09)
		Fx.dust(parent, global_position - Vector3(0, half_extents.y * 0.7, 0), clampf(drop / 14.0, 0.6, 2.2))
		Fx.shards(parent, global_position + Vector3(0, half_extents.y * 0.3, 0), _colors, int(clampf(drop / 5.0, 2.0, 9.0)), chip, 2.2)
		# a heavy, hard hit leaves a scuff on whatever it slammed into
		if drop >= 8.0 and mass >= 4.0:
			_scuff_below(drop)
		# dents: it gets a little more crooked with every hit
		if model != null and not _broken_shown:
			model.rotation += Vector3(randf_range(-0.03, 0.03), 0, randf_range(-0.03, 0.03)) * clampf(drop / 10.0, 0.5, 2.0)
	if is_broken() and not _broken_shown:
		_broken_shown = true
		_shatter()


## The model's bounding box in this item's space.
func _model_box() -> AABB:
	var inv := global_transform.affine_inverse()
	var box := AABB()
	var first := true
	for mi in model.find_children("*", "MeshInstance3D", true, false):
		if mi.mesh == null:
			continue
		var b: AABB = (inv * mi.global_transform) * mi.mesh.get_aabb()
		box = b if first else box.merge(b)
		first = false
	if first:
		box = AABB(-half_extents, half_extents * 2.0)
	return box


## Whatever is left after something breaks: a small pile of bits you can still pick up.
func _leave_pile(n: int) -> void:
	var floor_y := _model_box().position.y
	for i in n:
		var mi := MeshInstance3D.new()
		var bm := BoxMesh.new()
		bm.size = Vector3(randf_range(0.06, 0.14), randf_range(0.03, 0.08), randf_range(0.06, 0.14))
		mi.mesh = bm
		mi.material_override = Art.flat(_colors[i % _colors.size()], 0.35)
		mi.position = Vector3(randf_range(-0.14, 0.14), floor_y + 0.03 + randf() * 0.06, randf_range(-0.14, 0.14))
		mi.rotation = Vector3(randf() * 0.6, randf() * TAU, randf() * 0.6)
		add_child(mi)


func _scuff_below(drop: float) -> void:
	var space := get_world_3d().direct_space_state
	var r := maxf(half_extents.x, half_extents.z)
	var dirs := [Vector3.DOWN, _prev_vel.normalized()] if _prev_vel.length() > 1.0 else [Vector3.DOWN]
	for dir in dirs:
		var q := PhysicsRayQueryParameters3D.create(global_position, global_position + dir * (maxf(half_extents.y, r) + 0.6), 1)
		q.exclude = [get_rid()]
		var hit := space.intersect_ray(q)
		if hit.is_empty() or hit.collider is RigidBody3D or hit.collider.is_in_group("players"):
			continue
		Fx.scuff(get_parent(), hit.position, hit.normal, clampf(r * 1.4 * (0.6 + drop / 30.0), 0.5, 2.2))
		return


## The big moment: the thing breaks, and it should look like it.
func _shatter() -> void:
	if model != null and _sq_applied != Vector3.ONE:
		model.scale = model.scale / _sq_applied
		_sq_applied = Vector3.ONE
	var parent := get_parent()
	var c := global_position
	var sfx = get_tree().get_first_node_in_group("sfx")
	if sfx != null:
		sfx.play_at("shatter" if fragility >= 2.0 else "crunch", c, 0.0, randf_range(0.9, 1.1))
	match kind:
		"vase":
			# it really comes apart: a dozen pieces of the actual vase, plus fine bits and dust
			Fx.fracture(parent, model, global_transform, _model_box(), Vector3i(2, 3, 2), _prev_vel, 3.2)
			model.visible = false
			Fx.shards(parent, c, _colors, 10, 0.04, 3.8)
			Fx.dust(parent, c, 1.4, Color(0.95, 0.92, 0.85))
			_leave_pile(7)  # what's left: a sad little pile you still have to deliver
		"lamp":
			Fx.shards(parent, c + Vector3(0, 0.8, 0), [Color("#FFF7D6"), Color("#FFFFFF"), Color("#FFE08A")], 14, 0.04, 3.0)
			Fx.dust(parent, c, 1.0)
			model.rotation.z += 0.22  # bent pole
			model.rotation.x += 0.1
		"box":
			var stuff: Array = [Color("#C0392B"), Color("#2E86AB"), Color("#F6C85F"), Color("#6F4E37"), Color("#3DDC84")]
			if item_name.contains("Kitchen"):
				stuff = [Color("#FFFFFF"), Color("#DCE8F5"), Color("#4D96FF"), Color("#F4F1EA")]
			elif item_name.contains("???"):
				stuff = [Color("#FFD23F"), Color("#FF6B9A"), Color("#8E6BFF"), Color("#3DDC84"), Color("#FF7A1A")]
			Fx.shards(parent, c + Vector3(0, 0.15, 0), stuff, 9, 0.17, 2.6, true)
			Fx.fluff(parent, c, 10, Color("#F3E3C3"))
			Fx.dust(parent, c, 1.2, Color(0.8, 0.7, 0.55))
			model.scale = Vector3(1.12, 0.62, 1.08)  # squashed flat
			model.position.y -= half_extents.y * 0.35
		"couch":
			Fx.fluff(parent, c + Vector3(0, 0.3, 0), 34)
			Fx.splinters(parent, c + Vector3(0, 0.1, 0), Color("#8B5A2B"), 6, 0.45, 2.8)  # the frame gave up
			Fx.shards(parent, c + Vector3(0, 0.2, 0), _colors, 7, 0.16, 2.5)
			Fx.dust(parent, c, 2.0)
			model.scale = Vector3(1.0, 0.86, 1.0)
			model.rotation.z += 0.06  # it sags now
		"pizza_boxes":
			# pizza everywhere
			Fx.shards(parent, c + Vector3(0, 0.2, 0), [Color("#F6C85F"), Color("#E63946"), Color("#F4E1B5")], 10, 0.14, 3.0, true)
			Fx.shards(parent, c, _colors, 6, 0.12, 2.0, true)
			model.scale = Vector3(1.0, 0.5, 1.0)
		"parcels":
			Fx.shards(parent, c + Vector3(0, 0.2, 0), [Color("#FFD23F"), Color("#FF6B9A"), Color("#4D96FF"), Color("#FFFFFF")], 8, 0.15, 2.4)
			Fx.fluff(parent, c, 12, Color("#F3E3C3"))
			model.scale = Vector3(1.1, 0.6, 1.1)
		"extinguisher":
			# the valve snaps: foam everywhere, and it takes off like a rocket
			Fx.shards(parent, c + Vector3(0, 0.6, 0), [Color("#222222"), Color("#C0C0C0")], 4, 0.05, 3.0)
			Fx.foam(self, Vector3(0, 0.62, 0), Vector3(1, 0.3, 0).normalized(), 3.2)
			_rocket_t = 3.0
			if multiplayer.is_server():
				apply_central_impulse(Vector3(randf_range(-6, 6), 14.0, randf_range(-6, 6)))
			if sfx != null:
				sfx.play_at("hiss", c, -2.0, 1.0)
		"trash_can":
			# lid off, trash out
			Fx.shards(parent, c + Vector3(0, 0.6, 0), [Color("#E8E0CC"), Color("#9AAE6B"), Color("#D9534F"), Color("#F0E6D0"), Color("#6F4E37")], 12, 0.12, 2.6, true)
			Fx.balls(parent, c + Vector3(0, 0.6, 0), [Color("#E8E8E8"), Color("#3A3A3A")], 3, 0.1, 2.0)  # bin bags
			Fx.dust(parent, c, 1.0, Color(0.6, 0.6, 0.5))
			model.rotation.x += 0.12
			model.scale = Vector3(1.08, 0.9, 1.0)
		"knitting_basket":
			Fx.balls(parent, c + Vector3(0, 0.15, 0), [Color("#E63946"), Color("#4D96FF"), Color("#F6C85F"), Color("#8E6BFF"), Color("#3DDC84")], 6, 0.075, 3.0)
			Fx.splinters(parent, c, Color("#B08850"), 4, 0.25, 2.0)
			model.scale = Vector3(1.1, 0.7, 1.1)
		"side_table_phone":
			Fx.fracture(parent, model, global_transform, _model_box(), Vector3i(2, 2, 2), _prev_vel, 2.6)
			model.visible = false
			_leave_pile(5)
			Fx.splinters(parent, c + Vector3(0, 0.3, 0), _colors[0] if not _colors.is_empty() else Color("#8B5A2B"), 9, 0.4, 3.2)
			Fx.shards(parent, c + Vector3(0, 0.7, 0), [Color("#1F1F1F"), Color("#C9A227")], 5, 0.07, 3.0)
			Fx.dust(parent, c, 1.2)
		"cake":
			# frosting everywhere, the top tier lands somewhere else
			Fx.shards(parent, c + Vector3(0, 0.3, 0), [Color("#FFF8EE"), Color("#FF9EC2"), Color("#FF5C8A"), Color("#F4E1B5")], 14, 0.08, 3.2, true)
			Fx.fluff(parent, c + Vector3(0, 0.2, 0), 16, Color("#FFF8EE"))
			model.scale = Vector3(1.25, 0.45, 1.2)  # splat
			model.position.y -= half_extents.y * 0.4
		"flamingo":
			# pop. pfffffff.
			Fx.shards(parent, c + Vector3(0, 0.3, 0), [Color("#FF7FB0"), Color("#FFB3D1")], 8, 0.1, 2.4)
			model.scale = Vector3(1.15, 0.22, 1.15)
			model.position.y -= half_extents.y * 0.6
			if sfx != null:
				sfx.play_at("hiss", c, -4.0, 1.6)
		"lava_lamp":
			Fx.shards(parent, c + Vector3(0, 0.2, 0), [Color("#FF3D6E"), Color("#FFFFFF")], 10, 0.04, 3.0)
			Fx.balls(parent, c + Vector3(0, 0.15, 0), [Color("#FFB020"), Color("#FF3D6E")], 5, 0.05, 2.0)
			Fx.fracture(parent, model, global_transform, _model_box(), Vector3i(1, 3, 1), _prev_vel, 2.0)
			model.visible = false
			_leave_pile(4)
		"disco_ball", "chandelier":
			# a thousand little mirrors / crystals
			Fx.shards(parent, c + Vector3(0, 0.2, 0), [Color("#E6F4FF"), Color("#DDE3EA"), Color("#FFFFFF"), Color("#B9C9D9")], 22, 0.035, 3.6)
			Fx.fracture(parent, model, global_transform, _model_box(), Vector3i(2, 2, 2), _prev_vel, 2.8)
			model.visible = false
			_leave_pile(6)
			Fx.dust(parent, c, 0.8, Color(0.9, 0.95, 1.0))
		"armor":
			# it comes apart at the joints with a lot of clanging
			Fx.fracture(parent, model, global_transform, _model_box(), Vector3i(2, 4, 1), _prev_vel, 2.2)
			model.visible = false
			_leave_pile(5)
			if sfx != null:
				sfx.play_at("clang", c, 0.0, 0.8)
				sfx.play_at("clang", c + Vector3(0.3, 0, 0), -3.0, 1.2)
		"cactus":
			Fx.shards(parent, c + Vector3(0, 0.4, 0), [Color("#3E8E4E"), Color("#2F6B3B"), Color("#C8643C"), Color("#4A3020")], 12, 0.07, 2.6)
			Fx.dust(parent, c - Vector3(0, half_extents.y * 0.6, 0), 1.2, Color(0.45, 0.32, 0.2))
			model.rotation.z += 0.5  # snapped and leaning
			model.scale = Vector3(1.0, 0.85, 1.0)
		"umbrella_stand":
			Fx.fracture(parent, model, global_transform, _model_box(), Vector3i(1, 3, 1), _prev_vel, 2.0)
			model.visible = false
			_leave_pile(4)
			Fx.splinters(parent, c + Vector3(0, 0.5, 0), _colors[0] if not _colors.is_empty() else Color("#555555"), 5, 0.5, 2.5)
			Fx.dust(parent, c, 1.0)
		_:
			Fx.fracture(parent, model, global_transform, _model_box(), Vector3i(2, 2, 2), _prev_vel, 2.4)
			model.visible = false
			_leave_pile(5)
			Fx.shards(parent, c, _colors, 6, clampf(minf(half_extents.x, half_extents.z) * 0.3, 0.03, 0.08), 3.0)
			Fx.dust(parent, c, 1.2)
