## Automated checks and screenshot tours. Not used in normal play.
##   --autotest            solo gameplay checks (headless)
##   --shots               screenshot tour (needs a display / xvfb), files go to $PIVOT_SHOTS_DIR
##   --trailer             scripted trailer; record it with --write-movie (see tools/make_trailer.sh)
##   --host --net-test     network check, host side
##   --join IP --net-test  network check, client side
extends Node

const City = preload("res://scripts/city.gd")

var world: Node
var _failed := false


func _ready() -> void:
	await _frames(20)
	if Net.has_arg("--trailer"):
		await _trailer()
	elif Net.has_arg("--shots"):
		await _shots()
	elif Net.has_arg("--net-test"):
		if multiplayer.is_server():
			await _net_host()
		else:
			await _net_client()
	else:
		await _solo()


func _frames(n: int) -> void:
	for i in n:
		await get_tree().physics_frame


func _secs(s: float) -> void:
	await _frames(int(s * 60.0))


func _check(label: String, ok: bool, detail: String = "") -> void:
	print(("PASS " if ok else "FAIL ") + label + ("  (" + detail + ")" if detail != "" else ""))
	if not ok:
		_failed = true


func _done() -> void:
	print("AUTOTEST " + ("FAILED" if _failed else "PASSED"))
	get_tree().quit(1 if _failed else 0)


func _put(p, pos: Vector3, look) -> void:
	p.global_position = pos
	p.velocity = Vector3.ZERO
	p.test_look_at = look
	p.test_move = Vector2.ZERO
	p.test_grab = false


# ---------------------------------------------------------------- solo

func _solo() -> void:
	if OS.has_environment("PIVOT_DEBUG_LOD"):
		var by := {}
		for g in world.find_children("*", "GeometryInstance3D", true, false):
			var n: Node = g
			while n.get_parent() != world.level_root and n.get_parent() != world and n.get_parent() != null:
				n = n.get_parent()
			var k: String = g.get_class() + " in " + n.name.rstrip("0123456789@").left(14)
			by[k] = by.get(k, 0) + 1
		var keys := by.keys()
		keys.sort_custom(func(a, b): return by[a] > by[b])
		for k in keys.slice(0, 25):
			print("  %6d  %s" % [by[k], k])
	var p = world.local_player()
	_check("local player spawned", p != null)
	if p == null:
		_done()
		return
	var items: Array = world.items
	var couch = items[0]
	var vase = items[1]
	var box = items[3]

	# walk
	var start: Vector3 = p.global_position
	p.yaw = 0.0  # face the street (the furniture is in the way the other way)
	p.test_move = Vector2(0, -1)
	await _secs(1.0)
	p.test_move = Vector2.ZERO
	_check("walks forward", p.global_position.distance_to(start) > 2.0, "%.2f m" % p.global_position.distance_to(start))

	# jump
	await _secs(0.5)
	var y0: float = p.global_position.y
	var top := y0
	p.test_jump = true
	for i in 40:
		await get_tree().physics_frame
		top = maxf(top, p.global_position.y)
	_check("jumps", top > y0 + 0.6, "%.2f m" % (top - y0))

	# walk up the truck ramp
	var tr = world.truck
	_put(p, tr.global_transform * Vector3(0, 0.1, 5.6), null)
	p.yaw = tr.global_rotation.y
	p.test_move = Vector2(0, -1)
	await _secs(1.4)
	p.test_move = Vector2.ZERO
	_check("walks up the truck ramp", p.global_position.y > 0.7, "y %.2f pos %s" % [p.global_position.y, p.global_position])

	# grab a box (moved onto the street) and lift it
	box.global_position = Vector3(-2.0, 0.4, 4.0)
	box.linear_velocity = Vector3.ZERO
	_put(p, Vector3(-2.0, 0.1, 5.6), box.global_position)
	await _secs(0.5)
	p.test_grab = true
	await _secs(0.4)
	_check("grabs a box", p.grab_item == box.item_id, "grab_item %d" % p.grab_item)
	p.test_look_at = p.global_position + Vector3(0, 2.2, -1.4)
	for i in 6:
		await _secs(0.17)
		print("  box %s target %s grab %d frozen %s mode %d" % [box.global_position, p.grab_target, p.grab_item, box.freeze, box.freeze_mode])
	_check("lifts the box", box.global_position.y > 1.4, "box y %.2f" % box.global_position.y)

	# throw it
	p.test_throw = true
	await _frames(3)
	var bv: float = box.linear_velocity.length()
	_check("throws the box", p.grab_item < 0 and bv > 2.0, "speed %.2f" % bv)
	p.test_grab = false
	await _secs(1.5)

	# solo player can lift the couch (heavy items need 2 only in co-op)
	couch.global_position = Vector3(-4.0, 0.5, 13.0)
	couch.global_basis = Basis()
	couch.linear_velocity = Vector3.ZERO
	_put(p, Vector3(-4.0, 0.1, 14.5), couch.global_position)
	await _secs(0.6)
	p.test_grab = true
	await _secs(0.3)
	_check("grabs the couch", p.grab_item == couch.item_id)
	p.test_look_at = p.global_position + Vector3(0, 2.3, -1.0)
	await _secs(1.5)
	_check("solo can lift the couch", couch.global_position.y > 1.0, "couch y %.2f" % couch.global_position.y)
	p.test_look_at = null  # keep the current view while strafing
	p.test_move = Vector2(-1, 0)
	await _secs(1.0)
	p.test_move = Vector2.ZERO
	_check("carries the couch sideways", couch.global_position.x < -5.5, "couch x %.2f, player x %.2f, grab %d" % [couch.global_position.x, p.global_position.x, p.grab_item])
	p.test_grab = false
	await _secs(1.5)
	print("  rage before the vase test: %.1f" % world.rage)

	# a drop from high up damages the vase and angers the client
	var c0: float = vase.condition
	vase.global_position = Vector3(0, 4.0, 3.0)
	vase.linear_velocity = Vector3.ZERO
	await _secs(2.0)
	_check("dropping the vase damages it", vase.condition < c0, "%.0f -> %.0f, rage %.1f" % [c0, vase.condition, world.rage])

	# banana
	world.banana.global_position = Vector3(3.6, 0.05, -6.0)
	world.banana.linear_velocity = Vector3.ZERO
	_put(p, Vector3(3.6, 0.1, -4.0), null)
	p.yaw = 0.0
	p.test_move = Vector2(0, -1)
	var slipped := false
	for i in 120:
		await get_tree().physics_frame
		slipped = slipped or p.stunned
	p.test_move = Vector2.ZERO
	_check("banana makes you slip", slipped)
	await _secs(2.0)

	# stairs: flight A then flight B
	_put(p, Vector3(3.8, 0.1, -7.6), null)
	p.yaw = 0.0
	p.test_move = Vector2(0, -1)
	await _secs(2.2)
	_check("climbs flight A to the landing", p.global_position.y > 1.4, "pos %s" % str(p.global_position.snapped(Vector3.ONE * 0.01)))
	_put(p, Vector3(1.2, 1.7, -13.6), null)
	p.yaw = PI
	p.test_move = Vector2(0, -1)
	await _secs(2.4)
	p.test_move = Vector2.ZERO
	_check("climbs flight B to floor 2", p.global_position.y > 3.0, "pos %s" % str(p.global_position.snapped(Vector3.ONE * 0.01)))

	# shouting at Karen three times makes her leave
	_put(p, world.karen.global_position + Vector3(1.5, 0.1, 0), null)
	for i in 3:
		world.request_shout()
		await _secs(0.3)
	await _secs(0.2)
	_check("Karen leaves after 3 shouts", world.karen.leaving, "shouted %d" % world.karen.shouted_at)

	# ---- the truck ----
	world.rage = 0.0
	var truck = world.truck
	couch.global_transform = truck.global_transform * Transform3D(Basis(), Vector3(0, 1.3, 0.3))
	couch.linear_velocity = Vector3.ZERO
	couch.angular_velocity = Vector3.ZERO
	var c_before: float = couch.condition
	_put(p, truck.door_position(0) + Vector3(0, 0.1, 0), null)
	await _secs(0.5)
	p.test_interact = true
	await _secs(0.3)
	_check("gets into the driver seat", truck.driver() == p.peer_id, "seats %s" % str(truck.seats))
	await _secs(1.0)
	_check("tailgate closes when driving", not truck.ramp_open)
	var t0: Vector3 = truck.global_position
	p.test_drive = Vector3(1, 0, 0)
	await _secs(2.0)
	var v_top: float = truck.speed
	p.test_drive = Vector3(-1, 0, 0)
	for i in 180:
		await get_tree().physics_frame
		if truck.speed < 0.5:
			break
	p.test_drive = Vector3.ZERO
	await _secs(0.8)
	_check("drives forward", truck.global_position.distance_to(t0) > 8.0, "%.1f m, top %.1f m/s" % [truck.global_position.distance_to(t0), v_top])
	_check("brakes to a stop", absf(truck.speed) < 1.0, "speed %.2f" % truck.speed)
	_check("careful driving keeps the couch safe", couch.condition > c_before - 12.0 and truck.local_cargo_point(couch.global_position), "%.0f -> %.0f" % [c_before, couch.condition])
	var yaw0: float = truck.global_rotation.y
	p.test_drive = Vector3(0.6, 1.0, 0)
	await _secs(1.8)
	p.test_drive = Vector3(-1, 0, 0)
	for i in 180:
		await get_tree().physics_frame
		if truck.speed < 0.5:
			break
	p.test_drive = Vector3.ZERO
	await _secs(0.5)
	_check("steers", absf(angle_difference(truck.global_rotation.y, yaw0)) > 0.3, "turned %.2f rad" % angle_difference(truck.global_rotation.y, yaw0))
	_check("player rides in the cab", p.global_position.distance_to(truck.seat_transform(0).origin) < 2.0)
	p.test_interact = true
	await _secs(0.4)
	_check("gets out of the truck", truck.driver() == 0 and p.seat < 0, "pos %s" % str(p.global_position.snapped(Vector3.ONE * 0.1)))
	await _secs(1.2)
	_check("ramp opens when parked", truck.ramp_open, "speed %.2f" % truck.speed)
	# tip it over on purpose
	truck.global_transform = Transform3D(Basis(Vector3.FORWARD, 1.7) * truck.global_basis, truck.global_position + Vector3(0, 1.5, 0))
	await _secs(2.5)
	_check("truck can tip over", truck.flipped, "up.y %.2f" % truck.global_basis.y.y)
	_put(p, truck.global_position + Vector3(3.0, 0.2, 0), null)
	await _secs(0.3)
	p.test_interact = true
	await _secs(1.5)
	_check("E flips it back", truck.is_upright() and not truck.flipped)

	# a slow full-lock turn is fine...
	truck.place(Vector3(-150.0, 0.3, 140.0), -PI / 2)
	await _secs(0.6)
	_put(p, truck.door_position(0) + Vector3(0, 0.1, 0), null)
	await _secs(0.3)
	p.test_interact = true
	await _secs(1.2)
	p.test_drive = Vector3(1, 0, 0)
	for i in 300:
		await get_tree().physics_frame
		if truck.speed > 6.5:
			break
	p.test_drive = Vector3(0, -1, 0)
	var roll_slow := 0.0
	for i in 120:
		await get_tree().physics_frame
		roll_slow = maxf(roll_slow, absf(truck.global_basis.x.y))
	_check("a slow sharp turn stays upright", roll_slow < 0.35 and not truck.flipped, "roll %.2f" % roll_slow)
	# ...but speeding into a hard turn rolls it (that's the whole point of driving carefully)
	p.test_drive = Vector3.ZERO
	truck.place(Vector3(-150.0, 0.3, 140.0), -PI / 2)
	await _secs(0.8)
	p.test_drive = Vector3(1, 0, 0)
	var vmax := 0.0
	for i in 300:
		await get_tree().physics_frame
		vmax = maxf(vmax, truck.speed)
		if truck.speed > 16.0:
			break
	p.test_drive = Vector3(1, -1, 0)
	var roll_max := 0.0
	var lat_max := 0.0
	for i in 150:
		await get_tree().physics_frame
		roll_max = maxf(roll_max, absf(truck.global_basis.x.y))
		lat_max = maxf(lat_max, absf(truck.angular_velocity.y * truck.speed))
		if OS.has_environment("PIVOT_DEBUG_TURN") and i % 10 == 0:
			print("   t%d v %.1f vel %.1f yawrate %.2f roll %.2f steer %.2f g %d" % [i, truck.speed, truck.linear_velocity.length(), truck.angular_velocity.y, truck.global_basis.x.y, truck.steer, truck._grounded])
	p.test_drive = Vector3.ZERO
	print("  hard turn: speed %.1f m/s, max roll %.2f, lat %.1f, flipped %s" % [vmax, roll_max, lat_max, str(truck.flipped)])
	_check("a hard turn at speed tips the truck", roll_max > 0.5, "roll %.2f at %.1f m/s" % [roll_max, vmax])
	var skids: Array = world.level_root.find_children("SkidMarks", "MultiMeshInstance3D", true, false)
	_check("sliding tyres leave skid marks", not skids.is_empty() and skids[0].multimesh.visible_instance_count > 4,
		"%d marks" % (skids[0].multimesh.visible_instance_count if not skids.is_empty() else 0))
	p.test_drive = Vector3.ZERO
	await _secs(0.3)

	# the whole trip: load up at Maple Ln, drive to Higgins St on an autopilot that drives like a
	# careful mover (slows for corners and speed bumps), and the cargo should arrive in one piece
	truck.place(world.anchors["truck_pos"], world.anchors["truck_yaw"])
	await _secs(0.8)
	var cargo := [[couch, Vector3(0, 1.3, 0.6)], [vase, Vector3(-0.6, 1.2, -1.3)], [box, Vector3(0.6, 1.1, -1.3)]]
	for e in cargo:
		e[0].global_transform = truck.global_transform * Transform3D(Basis(), e[1])
		e[0].linear_velocity = Vector3.ZERO
		e[0].angular_velocity = Vector3.ZERO
	await _secs(1.0)
	if truck.driver() != p.peer_id:
		_put(p, truck.door_position(0) + Vector3(0, 0.1, 0), null)
		await _secs(0.3)
		p.test_interact = true
		await _secs(1.2)
	var car0: Node3D = world.anchors["traffic"].cars[0]["body"]
	var car0_start: Vector3 = car0.global_position
	# a pedestrian near us (far ones are frozen to save time)
	var ped_w: Dictionary = world.anchors["people"].walkers[0]
	for w in world.anchors["people"].walkers:
		if (w["node"] as Node3D).global_position.distance_to(truck.global_position) < (ped_w["node"] as Node3D).global_position.distance_to(truck.global_position):
			ped_w = w
	var ped0: Vector3 = (ped_w["node"] as Node3D).global_position
	var cond0 := [couch.condition, vase.condition, box.condition]
	var route: Array = City.ROUTE
	var wp := 0
	var t_trip := 0.0
	while wp < route.size() and t_trip < 90.0:
		await get_tree().physics_frame
		t_trip += 1.0 / 60.0
		var target: Vector3 = route[wp]
		var lp: Vector3 = truck.global_transform.affine_inverse() * target
		if Vector2(lp.x, lp.z).length() < 4.5:
			wp += 1
			continue
		var ang := atan2(lp.x, -lp.z)
		var v_want := 8.0
		if absf(ang) > 0.2 or Vector2(lp.x, lp.z).length() < 12.0:
			v_want = 4.5
		for b in City.BUMPS:
			if truck.global_position.distance_to(b[0]) < 12.0:
				v_want = 2.5
		# don't rear-end the traffic
		var fwd: Vector3 = -truck.global_basis.z
		for car in world.anchors["traffic"].cars:
			var d: Vector3 = (car["body"] as Node3D).global_position - truck.global_position
			d.y = 0.0
			if d.dot(fwd) > 0.0 and d.dot(fwd) < 14.0 and absf(d.dot(fwd.cross(Vector3.UP))) < 2.6:
				v_want = 0.0 if d.dot(fwd) < 9.0 else 2.0
		p.test_drive = Vector3(clampf((v_want - truck.speed) * 0.6, -1.0, 1.0), clampf(ang * 2.5, -1.0, 1.0), 0)
	p.test_drive = Vector3(-1, 0, 0)
	for i in 120:
		await get_tree().physics_frame
		if truck.speed < 0.3:
			break
	p.test_drive = Vector3.ZERO
	await _secs(0.5)
	var ppl = world.anchors["people"]
	_check("pedestrians walk the sidewalks", ppl.walkers.size() > 20 and ped_w["node"].global_position.distance_to(ped0) > 3.0, "%d people" % ppl.walkers.size())
	_check("city traffic drives around", car0.global_position.distance_to(car0_start) > 5.0, "%d cars" % world.anchors["traffic"].cars.size())
	var arrived: bool = truck.global_position.distance_to(route[route.size() - 1]) < 9.0
	_check("drives the route to Higgins St", arrived and truck.is_upright(), "%.0f s, at %s, waypoint %d/%d" % [t_trip, str(truck.global_position.snapped(Vector3.ONE)), wp, route.size()])
	var all_in: bool = true
	for e in cargo:
		all_in = all_in and truck.local_cargo_point(e[0].global_position)
	_check("careful trip: cargo stays in the truck and intact", all_in and couch.condition > cond0[0] - 15.0 and not vase.is_broken(),
		"couch %.0f->%.0f vase %.0f->%.0f box %.0f->%.0f" % [cond0[0], couch.condition, cond0[1], vase.condition, cond0[2], box.condition])
	p.test_interact = true
	await _secs(0.5)
	truck.place(world.anchors["truck_pos"], world.anchors["truck_yaw"])
	await _secs(0.5)

	# delivery
	world.rage = 0.0
	world.rage = minf(world.rage, 30.0)
	couch.global_position = Vector3(-8.5, 3.8, -4.9)
	couch.global_basis = Basis()
	couch.linear_velocity = Vector3.ZERO
	couch.angular_velocity = Vector3.ZERO
	await _secs(3.5)
	_check("couch on the rug wins", world.state == world.State.WON, "state %d" % world.state)
	if not world.results.is_empty():
		print("RESULT total=$%d stars=%d review=%s" % [world.results["total"], world.results["stars"], world.results["review"]])
		print("RESULT awards=%s" % str(world.results["awards"]))

	# breaking things should look like breaking things
	var debris_before := _count_debris()
	vase.condition = 0.0
	items[3].condition = 0.0
	await _secs(0.3)
	_check("a broken vase shatters (model gone, shards flying)", not vase.model.visible and _count_debris() > debris_before + 20, "debris %d -> %d" % [debris_before, _count_debris()])
	_check("a broken box bursts flat", items[3].model.scale.y < 0.8)

	world.restart()
	await _secs(0.5)
	_check("restart resets the level", world.state == world.State.PLAYING and world.items[0].condition == 100.0 and world.results.is_empty())
	await _secs(1.4)
	couch = world.items[0]
	truck = world.truck
	# a couch flying into a mover knocks them flat
	p.stun_left = 0.0
	await _secs(0.3)
	var fwd: Vector3 = -p.global_basis.z
	fwd.y = 0.0
	fwd = fwd.normalized()
	couch.global_position = p.global_position + fwd * 2.2 + Vector3(0, 1.0, 0)
	couch.linear_velocity = -fwd * 9.0
	couch.angular_velocity = Vector3.ZERO
	var stunned_seen := false
	for i in 60:
		await get_tree().physics_frame
		stunned_seen = stunned_seen or p.stunned
	_check("a flying couch flattens a mover", stunned_seen and world._stats_for(p.peer_id)["bonks"] >= 1, "bonks %d" % world._stats_for(p.peer_id)["bonks"])

	# a car the truck slams into becomes a tumbling wreck
	var trf = world.anchors["traffic"]
	var n_cars: int = trf.cars.size()
	var victim: Dictionary = trf.cars[0]
	var vpos: Vector3 = victim["body"].global_position
	trf.on_truck_crash(vpos, Vector3(9.0, 0, 0))
	await _secs(1.2)
	var wreck_ok: bool = trf.wrecks.size() == 1 and trf.cars.size() == n_cars - 1 and trf.wrecks[0].global_position.distance_to(vpos) > 1.5
	_check("a car hit by the truck becomes a physical wreck", wreck_ok, "wrecks %d, moved %.1f m" % [trf.wrecks.size(), trf.wrecks[0].global_position.distance_to(vpos) if trf.wrecks.size() > 0 else 0.0])

	# a heavy slam leaves a scuff on the floor
	var Fx = load("res://scripts/fx.gd")
	var sc0: int = Fx._scuffs.size()
	couch.global_position = p.global_position + fwd * 3.0 + Vector3(0, 4.0, 0)
	couch.linear_velocity = Vector3(0, -14.0, 0)
	couch.angular_velocity = Vector3.ZERO
	await _secs(0.8)
	_check("a heavy slam scuffs the floor", Fx._scuffs.size() > sc0, "scuffs %d -> %d" % [sc0, Fx._scuffs.size()])

	# a broken extinguisher takes off
	var ext = null
	for it in world.items:
		if it.kind == "extinguisher":
			ext = it
	if ext != null:
		var e0: Vector3 = ext.global_position
		ext.condition = 0.0
		var far := 0.0
		for k in 20:
			await _secs(0.1)
			far = maxf(far, ext.global_position.distance_to(e0))
		_check("a broken extinguisher rockets around", ext._broken_shown and far > 1.5, "got %.1f m away" % far)
	else:
		_check("a broken extinguisher rockets around", false, "no extinguisher")

	# the truck snaps a hydrant: water everywhere
	var hyd: RigidBody3D = null
	for n in world.level_root.find_children("Knock_hydrant*", "RigidBody3D", true, false):
		hyd = n
		break
	if hyd != null:
		hyd.sleeping = false
		hyd.linear_velocity = Vector3(4, 1, 0)
		City._on_knock(truck, hyd)
		await _secs(0.5)
		_check("a hydrant hit by the truck becomes a geyser", not world.level_root.find_children("Geyser", "", true, false).is_empty())
	else:
		_check("a hydrant hit by the truck becomes a geyser", false, "no hydrant found")

	# a pot plant knocked over hard breaks
	var plant: RigidBody3D = null
	for n in world.level_root.find_children("Knock_plant*", "RigidBody3D", true, false):
		plant = n
		break
	if plant != null:
		plant.sleeping = false
		plant.linear_velocity = Vector3(5, 0, 0)
		City._on_knock(couch, plant)
		_check("a pot plant hit hard smashes", plant.has_meta("burst"))
	else:
		_check("a pot plant hit hard smashes", false, "no plant found")

	# the truck clips a lamp post: it bends
	var poles: Array = world.anchors["bendables"]
	if not poles.is_empty():
		var pole: Node3D = poles[0]
		var up0: Vector3 = pole.global_basis.y
		City.bend_pole(world, poles, pole.global_position + Vector3(0.5, 0, 0), Vector3(-1, 0, 0))
		await _secs(0.5)
		_check("a lamp post hit by the truck bends", pole.global_basis.y.angle_to(up0) > 0.25, "tilt %.2f" % pole.global_basis.y.angle_to(up0))
	# straps: strapped cargo rides with the truck; a roll snaps the strap
	truck.place(Vector3(-150.0, 0.3, 140.0), -PI / 2)
	await _secs(0.8)
	var sbox = world.items[3]
	sbox.global_transform = truck.global_transform * Transform3D(Basis(), Vector3(0, 1.4, 0.6))
	sbox.linear_velocity = Vector3.ZERO
	await _secs(1.2)
	world.request_strap(sbox.item_id)
	await _secs(0.2)
	var strapped_ok: bool = sbox.strapped and sbox._strap_vis != null and sbox._strap_vis.visible
	var l0: Vector3 = truck.global_transform.affine_inverse() * sbox.global_position
	truck.linear_velocity = -truck.global_basis.z * 5.0
	await _secs(0.6)
	truck.linear_velocity = Vector3.ZERO
	await _secs(0.4)
	var l1: Vector3 = truck.global_transform.affine_inverse() * sbox.global_position
	_check("a strapped box rides with the truck", strapped_ok and sbox.strapped and l0.distance_to(l1) < 0.05, "moved %.3f, strapped %s" % [l0.distance_to(l1), str(sbox.strapped)])
	truck.global_transform = Transform3D(Basis(Vector3.FORWARD, 1.7) * truck.global_basis, truck.global_position + Vector3(0, 1.5, 0))
	await _secs(0.3)
	_check("rolling the truck snaps the strap", not sbox.strapped and not sbox.freeze)
	truck.unflip()

	# a honk makes walkers hop
	var ppl2 = world.anchors["people"]
	var wk: Dictionary = ppl2.walkers[0]
	var wnode: Node3D = wk["node"]
	ppl2.on_honk(wnode.global_position)
	_check("walkers jump at a honk", wk.get("hop", -1.0) >= 0.0)

	_done()


func _count_debris() -> int:
	var n := 0
	for ch in world.level_root.get_children():
		if ch is RigidBody3D and ch.collision_layer == 0:
			n += 1
	return n


# ---------------------------------------------------------------- network

func _net_host() -> void:
	var t := 0.0
	while world.players.size() < 2 and t < 20.0:
		await _secs(0.5)
		t += 0.5
	_check("host sees the client join", world.players.size() == 2, "%d players" % world.players.size())
	var couch = world.items[0]
	var c0: Vector3 = couch.global_position
	var grabbed := false
	var shouted := false
	t = 0.0
	while t < 20.0 and not shouted:
		await _frames(6)
		t += 0.1
		for id in world.players.keys():
			if id == 1:
				continue
			if world.players[id].grab_item == couch.item_id:
				grabbed = true
			if world._stats_for(id)["shouts"] > 0:
				shouted = true
	_check("host sees the client grab the couch", grabbed)
	_check("host simulates the drag", couch.global_position.distance_to(c0) > 0.8, "moved %.2f m" % couch.global_position.distance_to(c0))
	_check("host hears the client shout", shouted)
	# the client takes the wheel
	var truck = world.truck
	t = 0.0
	while truck.driver() == 0 and t < 15.0:
		await _secs(0.2)
		t += 0.2
	_check("client gets into the driver seat", truck.driver() != 0 and truck.driver() != 1, "seats %s" % str(truck.seats))
	var tp: Vector3 = truck.global_position
	t = 0.0
	while truck.global_position.distance_to(tp) < 4.0 and t < 15.0:
		await _secs(0.2)
		t += 0.2
	_check("host simulates the client driving", truck.global_position.distance_to(tp) >= 4.0, "moved %.1f m" % truck.global_position.distance_to(tp))
	await _secs(3.0)
	_done()


func _net_client() -> void:
	var t := 0.0
	while (world.local_player() == null or world.players.size() < 2) and t < 15.0:
		await _secs(0.5)
		t += 0.5
	_check("client spawned with the host", world.players.size() == 2, "%d players" % world.players.size())
	var p = world.local_player()
	if p == null:
		_done()
		return
	var couch = world.items[0]
	await _secs(1.0)
	# stand on the street side (the host lerps our body over, and it must not sweep through the couch)
	_put(p, couch.global_position + Vector3(0, -0.35, -1.5), couch.global_position)
	await _secs(0.5)
	p.test_grab = true
	await _secs(0.5)
	var hit: Dictionary = p._raycast()
	_check("client grabs the couch", p.grab_item == couch.item_id, "me %s couch %s ray %s" % [str(p.global_position.snapped(Vector3.ONE * 0.1)), str(couch.global_position.snapped(Vector3.ONE * 0.1)), str(hit.get("position")) + " " + str(hit.get("collider").global_position if hit.has("collider") else "")])
	var c0: Vector3 = couch.global_position
	p.test_look_at = null
	p.test_move = Vector2(0, 1)  # back away, dragging it
	await _secs(2.0)
	p.test_move = Vector2.ZERO
	_check("client sees the couch dragged", couch.global_position.distance_to(c0) > 0.8, "moved %.2f m" % couch.global_position.distance_to(c0))
	p.test_grab = false
	world.request_shout()
	await _secs(1.5)
	# drive the truck (the host simulates it, we just send the pedals)
	var truck = world.truck
	_put(p, truck.door_position(0) + Vector3(0, 0.1, 0), null)
	await _secs(0.5)
	p.test_interact = true
	await _secs(1.0)
	_check("client sits in the driver seat", p.seat == 0, "seat %d" % p.seat)
	var tp: Vector3 = truck.global_position
	p.test_drive = Vector3(1, 0, 0)
	await _secs(2.5)
	p.test_drive = Vector3(-1, 0, 0)
	await _secs(1.5)
	p.test_drive = Vector3.ZERO
	_check("client sees the truck move", truck.global_position.distance_to(tp) > 4.0, "moved %.1f m" % truck.global_position.distance_to(tp))
	_check("client camera rides along", p.global_position.distance_to(truck.seat_transform(0).origin) < 2.0)
	await _secs(1.0)
	_done()


# ---------------------------------------------------------------- screenshots

func _shot(file: String) -> void:
	await RenderingServer.frame_post_draw
	var dir := OS.get_environment("PIVOT_SHOTS_DIR")
	if dir == "":
		dir = "user://"
	get_viewport().get_texture().get_image().save_png(dir.path_join(file))
	print("saved " + file)
	# PIVOT_SHOTS_UNTIL=01b_strapped.png stops the tour early (quick look at one shot)
	if OS.get_environment("PIVOT_SHOTS_UNTIL") == file:
		get_tree().quit(0)


func _shots() -> void:
	var p = world.local_player()
	var couch = world.items[0]
	world.hud._help_until = 0.0
	# a second (fake) mover to show co-op
	world._spawn_player(99, "Kevin", 1, Vector3(2.0, 0.82, 10.4), 0.0)
	Net.roster[99] = {"name": "Kevin", "color": 1}
	var bot = world.players[99]

	var pk: Vector3 = world.anchors["pickup"]
	var truck = world.truck

	# 0: moving day at 1 Maple Ln
	_put(p, pk + Vector3(-6.5, 0.1, -12.5), pk + Vector3(0.5, 1.2, -3.0))
	bot.net_pos = pk + Vector3(0.8, 0.1, -7.5)
	bot.net_yaw = PI * 0.9
	await _secs(1.5)
	await _shot("00_pickup.png")

	# 1: lifting the couch together on the lawn, the truck waiting at the curb
	_put(p, couch.global_position + Vector3(0.3, -0.37, 1.6), couch.global_position + Vector3(0, 0.1, 0))
	bot.net_pos = couch.global_position + Vector3(0.0, -0.37, -1.5)
	bot.net_yaw = PI
	await _secs(0.4)
	p.test_grab = true
	await _secs(0.2)
	bot.grab_item = couch.item_id
	bot.grab_local = Vector3(0.0, 0.3, -0.4)
	bot.grab_target = couch.global_position + Vector3(0, 0.9, -0.8)
	p.test_look_at = couch.global_position + Vector3(0, 0.9, -1.5)
	world.request_shout()
	await _secs(1.2)
	world._broadcast_say("player", 99, "Lift with your legs!", "babble")
	world.client_says("CAREFUL! That couch belonged to my late husband!")
	await _secs(0.6)
	await _shot("01_lift.png")
	p.test_grab = false
	p.grab_item = -1
	bot.grab_item = -1
	p.test_look_at = null

	# 1b: the truck bed, everything strapped down
	# (Jolt keeps a body that was just being held where it was: park it frozen first)
	couch.freeze_mode = RigidBody3D.FREEZE_MODE_KINEMATIC
	couch.freeze = true
	await get_tree().physics_frame
	couch.global_transform = truck.global_transform * Transform3D(Basis(Vector3.UP, PI / 2), Vector3(0.35, 1.3, -0.95))
	await get_tree().physics_frame
	await get_tree().physics_frame
	couch.freeze = false
	couch.linear_velocity = Vector3.ZERO
	couch.angular_velocity = Vector3.ZERO
	var bx = world.items[3]
	bx.global_transform = truck.global_transform * Transform3D(Basis(), Vector3(-0.6, 1.3, 0.6))
	var lampi = world.items[2]
	lampi.global_transform = truck.global_transform * Transform3D(Basis(), Vector3(0.7, 1.5, 0.9))
	await _secs(1.5)
	world.request_strap(couch.item_id)
	world.request_strap(bx.item_id)
	await _secs(0.3)
	_put(p, truck.global_transform * Vector3(0.25, 0.75, 3.6), truck.global_transform * Vector3(0, 1.0, -0.6))
	bot.net_pos = truck.global_transform * Vector3(2.2, 0.1, 3.6)
	bot.net_yaw = truck.global_rotation.y
	await _secs(1.0)
	print("STRAPSHOT ", truck.global_transform.affine_inverse() * couch.global_position, " strapped ", couch.strapped, " pgrab ", p.grab_item, " cond ", couch.condition)
	await _shot("01b_strapped.png")
	world._unstrap(couch, false)
	world._unstrap(bx, false)

	# 2: driving down Maple Ln
	couch.global_transform = truck.global_transform * Transform3D(Basis(), Vector3(0, 1.3, 0.6))
	truck.place(Vector3(-96.0, 0.3, 75.0), -PI / 2)
	await _secs(0.5)
	_put(p, truck.door_position(0) + Vector3(0, 0.1, 0), null)
	await _secs(0.3)
	p.test_interact = true
	await _secs(1.0)
	p.yaw = truck.global_rotation.y
	p.test_drive = Vector3(1, 0, 0)
	await _secs(2.6)
	p.test_drive = Vector3(0.3, 0, 0)
	world.client_says("Are you driving with my vase in there?!")
	await _secs(0.3)
	await _shot("02_drive.png")
	print("PERF drive: draw calls %d, objects %d" % [Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME), Performance.get_monitor(Performance.RENDER_TOTAL_OBJECTS_IN_FRAME)])
	p.test_drive = Vector3(-1, 0, 0)
	await _secs(2.0)
	p.test_drive = Vector3.ZERO
	p.test_interact = true
	await _secs(0.6)

	# 3: the city from above (a free camera)
	var cam := Camera3D.new()
	cam.fov = 60.0
	world.add_child(cam)
	cam.global_position = Vector3(-112.0, 60.0, 140.0)
	cam.look_at(Vector3(-38.0, 0.0, 20.0))
	cam.make_current()
	world.hud.visible = false
	await _secs(1.5)
	await _shot("03_city.png")
	print("PERF draw calls %d, objects %d, nodes %d, fps %d" % [Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME), Performance.get_monitor(Performance.RENDER_TOTAL_OBJECTS_IN_FRAME), Performance.get_monitor(Performance.OBJECT_NODE_COUNT), Performance.get_monitor(Performance.TIME_FPS)])
	# 4: a shopping street
	cam.global_position = Vector3(-30.5, 1.7, 64.0)
	cam.look_at(Vector3(-36.0, 3.0, 20.0))
	await _secs(1.2)
	await _shot("04_shops.png")
	# 5: the park
	cam.global_position = Vector3(-21.0, 2.0, 124.0)
	cam.look_at(Vector3(-6.0, 1.5, 105.0))
	await _secs(1.2)
	await _shot("05_park.png")
	world.hud.visible = true
	p.camera.make_current()
	cam.queue_free()

	# 6: oops
	truck.place(Vector3(-36.3, 0.3, 30.0), PI)
	await _secs(0.3)
	truck.global_transform = Transform3D(Basis(Vector3.FORWARD, 1.62) * truck.global_basis, truck.global_position + Vector3(0, 1.2, 0))
	await _secs(2.0)
	_put(p, truck.global_position + Vector3(4.5, 0.1, 6.0), truck.global_position + Vector3(0, 0.8, 0))
	bot.net_pos = Vector3(truck.global_position.x + 2.5, 0.1, truck.global_position.z + 2.5)
	await _secs(0.8)
	await _shot("06_tipped.png")
	truck.unflip()
	truck.place(Vector3(2.0, 0.02, 11.0), -PI / 2)

	# 6b: a bad day for Higgins St retail: a smashed shop window and a burst hydrant
	var shops: Array = world.anchors["shops"]
	var sh: Dictionary = shops[3 % shops.size()]
	var sp: Vector3 = sh["pos"]
	var sn: Vector3 = sh["n"]
	var st: Vector3 = sh["t"]
	City.smash_shop(world, shops, sp + sn * 1.0)
	preload("res://scripts/fx.gd").geyser(world.level_root, Vector3(sp.x, 0.0, sp.z) + sn * 4.2 + st * 3.0, 30.0)
	_put(p, Vector3(sp.x, 0.1, sp.z) + sn * 10.5 - st * 3.0, Vector3(sp.x, 1.6, sp.z) + sn * 2.5 + st * 1.0)
	bot.net_pos = Vector3(sp.x, 0.1, sp.z) + sn * 5.5 - st * 1.5
	await _secs(1.6)
	await _shot("06b_chaos.png")

	# 6c: grandma's vase meets the pavement (real pieces of the vase flying)
	var vz = world.items[1]
	var eye: Vector3 = Vector3(sp.x, 0.1, sp.z) + sn * 9.0 + st * 6.0
	_put(p, eye, eye + Vector3(0, 0.9, 0) - sn * 2.6 + st * 0.8)
	await _secs(0.4)
	await _place_item(vz, Transform3D(Basis(), eye - sn * 2.4 + st * 0.8 + Vector3(0, 1.4, 0)))
	vz.linear_velocity = Vector3(0, -2.0, 0)
	await _secs(0.08)
	vz.condition = 0.0
	await _secs(0.22)
	await _shot("06c_smash.png")
	await _secs(1.5)
	await _shot("06d_pieces.png")

	# 6e: the truck clipped a parked... well, a driving car
	var trf = world.anchors["traffic"]
	var victim: Dictionary = trf.cars[2]
	var vb: Node3D = victim["body"]
	var vf: Vector3 = -vb.global_basis.z
	var vside := vf.cross(Vector3.UP).normalized()
	_put(p, vb.global_position + vf * 9.0 + vside * 6.0 + Vector3(0, 0.1, 0), vb.global_position + Vector3(0, 0.8, 0))
	await _frames(2)
	trf.on_truck_crash(vb.global_position, -vside * 9.0)
	await _secs(0.45)
	await _shot("06e_wreck.png")

	# 7: made it to 9 Higgins St
	_put(p, Vector3(-4.5, 0.1, 9.5), Vector3(-6.5, 1.8, 0.0))
	bot.net_pos = Vector3(-3.0, 0.1, 4.0)
	bot.net_yaw = 0.3
	await _secs(1.2)
	await _shot("07_street.png")

	# 3: the lobby: cat, banana, broken elevator
	_put(p, Vector3(0.4, 0.1, -0.8), Vector3(0.0, 1.0, -8.0))
	world.cat.global_position = Vector3(-0.6, 0.3, -3.5)
	world.banana.global_position = Vector3(1.0, 0.05, -4.0)
	await _secs(0.8)
	world.npc_say(world.cat, "*judges you*")
	await _secs(0.4)
	await _shot("08_lobby.png")

	# 4: the stairs
	_put(p, Vector3(3.8, 0.1, -6.6), Vector3(3.8, 1.6, -13.0))
	bot.net_pos = Vector3(3.8, 0.9, -10.6)
	bot.net_yaw = PI
	await _secs(1.0)
	await _shot("09_stairs.png")

	# 5: the corridor with Karen
	_put(p, Vector3(1.2, 3.3, -7.6), world.karen.global_position + Vector3(0, 1.4, 0))
	bot.net_pos = Vector3(-0.6, 3.3, -5.6)
	await _secs(1.0)
	world.npc_say(world.karen, "Do you have a PERMIT for that couch?")
	await _secs(0.5)
	await _shot("10_karen.png")

	# 6: the apartment, couch on the rug
	await _place_item(couch, Transform3D(Basis(Vector3.UP, 0.4), Vector3(-8.5, 3.8, -4.9)))
	_put(p, Vector3(-5.8, 3.3, -1.6), Vector3(-10.0, 3.8, -7.0))
	bot.net_pos = Vector3(-7.0, 3.3, -8.2)
	world.client_says("Oh! It's lovely, dears!")
	await _secs(0.4)
	await _shot("11_apartment.png")
	await _secs(2.5)
	await _shot("12_results.png")
	get_tree().quit()


# ---------------------------------------------------------------- trailer

var _cards: CanvasLayer
var _card_bg: ColorRect
var _card_title: Label
var _card_sub: Label
var _bars: CanvasLayer


func _trailer_ui() -> void:
	var big := load("res://assets/fonts/LilitaOne-Regular.ttf")
	var round_font := load("res://assets/fonts/Fredoka-Variable.ttf")
	_bars = CanvasLayer.new()
	_bars.layer = 90
	add_child(_bars)
	for top in [true, false]:
		var r := ColorRect.new()
		r.color = Color.BLACK
		r.anchor_right = 1.0
		if top:
			r.anchor_bottom = 0.085
		else:
			r.anchor_top = 0.915
			r.anchor_bottom = 1.0
		_bars.add_child(r)
	_bars.visible = false
	_cards = CanvasLayer.new()
	_cards.layer = 100
	add_child(_cards)
	_card_bg = ColorRect.new()
	_card_bg.color = Color("#17142E")
	_card_bg.set_anchors_preset(Control.PRESET_FULL_RECT)
	_cards.add_child(_card_bg)
	_card_title = Label.new()
	_card_title.set_anchors_preset(Control.PRESET_FULL_RECT)
	_card_title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_card_title.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_card_title.add_theme_font_override("font", big)
	_card_title.add_theme_font_size_override("font_size", 120)
	_card_title.add_theme_constant_override("outline_size", 28)
	_card_title.add_theme_color_override("font_outline_color", Color("#0B0A18"))
	_card_title.add_theme_constant_override("shadow_offset_y", 10)
	_card_title.add_theme_color_override("font_shadow_color", Color(0, 0, 0, 0.5))
	_cards.add_child(_card_title)
	_card_sub = Label.new()
	_card_sub.set_anchors_preset(Control.PRESET_FULL_RECT)
	_card_sub.offset_top = 190.0
	_card_sub.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_card_sub.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_card_sub.add_theme_font_override("font", round_font)
	_card_sub.add_theme_font_size_override("font_size", 44)
	_card_sub.add_theme_color_override("font_color", Color("#FFF4DC"))
	_cards.add_child(_card_sub)
	_card_title.text = ""
	_card_sub.text = ""


## A full-screen title card that pops in.
func _card(title: String, sub: String, col: Color, secs: float, sound: String = "bonk") -> void:
	_cards.visible = true
	_card_title.text = title
	_card_title.add_theme_color_override("font_color", col)
	_card_sub.text = sub
	_card_title.pivot_offset = get_viewport().get_visible_rect().size / 2.0
	_card_title.scale = Vector2(1.5, 1.5)
	_card_title.rotation = randf_range(-0.05, 0.05)
	var tw := create_tween()
	tw.tween_property(_card_title, "scale", Vector2.ONE, 0.25).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	tw.parallel().tween_property(_card_title, "rotation", 0.0, 0.25)
	if sound != "":
		world.sfx.play(sound, -2.0, 0.7)
	await _secs(secs)
	_cards.visible = false


## A free camera gliding from one place to another.
func _dolly(cam: Camera3D, p0: Vector3, p1: Vector3, l0: Vector3, l1: Vector3, secs: float) -> void:
	var n := int(secs * 60.0)
	for i in n:
		var t := smoothstep(0.0, 1.0, float(i) / n)
		cam.global_position = p0.lerp(p1, t)
		cam.look_at(l0.lerp(l1, t))
		await get_tree().physics_frame


## Move an item that might have just been held (Jolt keeps a held body where it was otherwise).
func _place_item(it, xf: Transform3D) -> void:
	if it.strapped:
		world._unstrap(it, false)
	it.freeze_mode = RigidBody3D.FREEZE_MODE_KINEMATIC
	it.freeze = true
	await get_tree().physics_frame
	it.global_transform = xf
	await get_tree().physics_frame
	it.freeze = false
	it.linear_velocity = Vector3.ZERO
	it.angular_velocity = Vector3.ZERO


func _cinema(on: bool, cam: Camera3D, p) -> void:
	world.hud.visible = not on
	_bars.visible = on
	if on:
		cam.make_current()
	else:
		p.camera.make_current()


func _trailer() -> void:
	_trailer_ui()
	_cards.visible = true
	var p = world.local_player()
	var couch = world.items[0]
	var vase = world.items[1]
	world.hud._help_until = 0.0
	world._spawn_player(99, "Kevin", 1, Vector3(2.0, 0.82, 10.4), 0.0)
	Net.roster[99] = {"name": "Kevin", "color": 1}
	var bot = world.players[99]
	var pk: Vector3 = world.anchors["pickup"]
	var truck = world.truck
	var cam := Camera3D.new()
	cam.fov = 55.0
	world.add_child(cam)
	await _secs(1.0)
	print("TRAILER_START frame %d" % Engine.get_frames_drawn())

	# 1. who
	await _card("FRAGILE MOVERS INC.", "presents", Color("#FF8A2A"), 2.4, "")

	# 2. the city
	_cinema(true, cam, p)
	await _dolly(cam, Vector3(-125.0, 58.0, 150.0), Vector3(-95.0, 34.0, 118.0), Vector3(-40.0, 0.0, 20.0), Vector3(-45.0, 0.0, 40.0), 4.0)

	# 3. the job
	_cinema(false, cam, p)
	_put(p, couch.global_position + Vector3(0.3, -0.37, 1.6), couch.global_position + Vector3(0, 0.1, 0))
	bot.net_pos = couch.global_position + Vector3(0.0, -0.37, -1.5)
	bot.net_yaw = PI
	await _secs(0.3)
	p.test_grab = true
	await _secs(0.2)
	bot.grab_item = couch.item_id
	bot.grab_local = Vector3(0.0, 0.3, -0.4)
	bot.grab_target = couch.global_position + Vector3(0, 0.9, -0.8)
	p.test_look_at = couch.global_position + Vector3(0, 0.9, -1.5)
	world.request_shout()
	await _secs(1.0)
	world._broadcast_say("player", 99, "Lift with your legs!", "babble")
	world.client_says("CAREFUL! That couch belonged to my late husband!")
	await _secs(2.2)
	p.test_grab = false
	p.grab_item = -1
	bot.grab_item = -1
	p.test_look_at = null

	# 4. the pitch
	await _card("ONE COUCH.", "", Color("#3DDC84"), 1.0)
	await _card("ONE PRICELESS VASE.", "", Color("#4D96FF"), 1.0)
	await _card("ZERO TRAINING.", "", Color("#FF6B9A"), 1.3)
	await _card("DRIVE CAREFULLY.", "", Color("#FFD23F"), 1.3)

	# 5. the drive (it goes badly)
	truck.place(Vector3(-150.0, 0.3, 140.0), -PI / 2)
	await _secs(0.3)
	await _place_item(couch, truck.global_transform * Transform3D(Basis(Vector3.UP, PI / 2), Vector3(0.35, 1.3, -0.95)))
	await _place_item(vase, truck.global_transform * Transform3D(Basis(), Vector3(-0.6, 1.2, 0.9)))
	_put(p, truck.door_position(0) + Vector3(0, 0.1, 0), null)
	await _secs(0.2)
	p.test_interact = true
	await _secs(0.6)
	_cinema(true, cam, p)
	var follow := func(off: Vector3, k: float) -> void:
		var yb := Basis(Vector3.UP, truck.global_rotation.y)
		var want: Vector3 = truck.global_position + yb * off
		cam.global_position = cam.global_position.lerp(want, k)
		cam.look_at(truck.global_position + Vector3(0, 1.4, 0))
	cam.global_position = truck.global_position + Basis(Vector3.UP, truck.global_rotation.y) * Vector3(3.0, 3.0, 11.0)
	p.test_drive = Vector3(1, 0, 0)
	var n := 0
	while n < 330 and truck.speed < 16.5:
		follow.call(Vector3(3.0, 3.0, 11.0), 0.15)
		await get_tree().physics_frame
		n += 1
	world.client_says("Are you driving with my vase in there?!")
	p.test_drive = Vector3(1, -1, 0)
	for i in 150:
		follow.call(Vector3(6.0, 3.5, 9.0), 0.05)
		await get_tree().physics_frame
	p.test_drive = Vector3.ZERO
	for i in 120:
		follow.call(Vector3(7.0, 4.0, 4.0), 0.03)
		await get_tree().physics_frame
	print("TR drive: speed reached %.1f, roll %.2f, flipped %s" % [truck.speed, truck.global_basis.x.y, str(truck.flipped)])
	p.test_interact = true
	await get_tree().physics_frame

	# 6. the city sends a bill
	await _card("BREAK EVERYTHING.", "(the city will send you a bill)", Color("#FF7A1A"), 1.6)
	var shops: Array = world.anchors["shops"]
	var sh: Dictionary = shops[3 % shops.size()]
	var sp: Vector3 = sh["pos"]
	var sn: Vector3 = sh["n"]
	var st: Vector3 = sh["t"]
	var base := Vector3(sp.x, 0.0, sp.z)
	cam.global_position = base + sn * 13.0 - st * 5.0 + Vector3(0, 2.2, 0)
	cam.look_at(base + sn * 2.0 + Vector3(0, 2.0, 0))
	var c0 := cam.global_position
	var c1 := base + sn * 10.0 - st * 2.0 + Vector3(0, 1.8, 0)
	var done_smash := false
	var done_geyser := false
	for i in 210:
		var t := float(i) / 210.0
		cam.global_position = c0.lerp(c1, smoothstep(0.0, 1.0, t))
		cam.look_at(base + sn * 2.0 + Vector3(0, 2.0, 0))
		if i == 40 and not done_smash:
			done_smash = true
			City.smash_shop(world, shops, sp + sn * 1.0)
		if i == 95 and not done_geyser:
			done_geyser = true
			preload("res://scripts/fx.gd").geyser(world.level_root, base + sn * 4.2 + st * 3.0, 30.0)
			world.sfx.play_at("crash", base + sn * 4.2 + st * 3.0, 0.0, 0.9)
		await get_tree().physics_frame

	# 7. the fire extinguisher learns to fly
	var ext = null
	for it in world.items:
		if it.kind == "extinguisher":
			ext = it
	if ext != null:
		var ep: Vector3 = ext.global_position
		cam.global_position = ep + Vector3(3.2, 1.5, 2.6)
		cam.look_at(ep + Vector3(0, 0.6, 0))
		for i in 200:
			if i == 30:
				ext.condition = 0.0
			cam.look_at(ext.global_position + Vector3(0, 0.4, 0))
			await get_tree().physics_frame
		print("TR ext moved %.1f" % ext.global_position.distance_to(ep))

	# 8. the building
	_cinema(false, cam, p)
	await _card("THE ELEVATOR IS BROKEN.", "Mrs. Higgins lives on the \"9th\" floor", Color("#8E6BFF"), 1.6)
	await _place_item(couch, Transform3D(Basis(Vector3.UP, PI), Vector3(3.8, 1.6, -9.6)))
	_put(p, Vector3(3.8, 0.1, -6.4), Vector3(3.8, 1.8, -13.0))
	bot.net_pos = Vector3(3.8, 1.3, -11.4)
	bot.net_yaw = PI
	bot.grab_item = couch.item_id
	bot.grab_local = Vector3(0.0, 0.3, 0.0)
	bot.grab_target = Vector3(3.8, 2.4, -10.4)
	world._broadcast_say("player", 99, "PIVOT! PIVOT!!", "babble")
	await _secs(1.8)
	bot.grab_item = -1
	_put(p, Vector3(1.2, 3.3, -7.6), world.karen.global_position + Vector3(0, 1.4, 0))
	bot.net_pos = Vector3(-0.6, 3.3, -5.6)
	await _secs(0.3)
	world.npc_say(world.karen, "Do you have a PERMIT for that couch?")
	await _secs(2.0)

	# 9. teamwork
	_put(p, Vector3(-4.5, 0.1, 9.5), Vector3(-4.5, 1.2, 3.0))
	p.stun_left = 0.0
	await _secs(0.5)
	var fwd: Vector3 = -p.global_basis.z
	fwd.y = 0.0
	fwd = fwd.normalized()
	await _place_item(couch, Transform3D(Basis(), p.global_position + fwd * 5.0 + Vector3(0, 1.2, 0)))
	couch.linear_velocity = -fwd * 11.0
	world._broadcast_say("player", 99, "CATCH!", "babble")
	await _secs(2.3)
	print("TR bonks %d, stunned %s" % [world._stats_for(p.peer_id)["bonks"], str(p.stunned)])

	# 10. made it (sort of)
	await _card("DELIVER IT. SOMEHOW.", "", Color("#3DDC84"), 1.3)
	await _place_item(couch, Transform3D(Basis(Vector3.UP, 0.4), Vector3(-8.5, 3.8, -4.9)))
	_put(p, Vector3(-5.8, 3.3, -1.6), Vector3(-10.0, 3.8, -7.0))
	bot.net_pos = Vector3(-7.0, 3.3, -8.2)
	world.client_says("Oh! It's lovely, dears!")
	await _secs(2.8)
	await _secs(2.6)

	# 11. the logo
	_card_bg.color = Color("#17142E")
	await _card("PIVOT!", "A Fragile Movers Game\nOnline co-op for 1-4 movers  ·  lift with your legs", Color("#FF8A2A"), 4.5, "win")
	_cards.visible = true
	print("TRAILER_END frame %d" % Engine.get_frames_drawn())
	await _frames(2)
	get_tree().quit()
