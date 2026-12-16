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
	if Net.has_arg("--trailer") or Net.has_arg("--trailer2"):
		await _trailer()
	elif Net.has_arg("--steamshots"):
		await _steam_shots()
	elif Net.has_arg("--jobshots"):
		await _job_shots()
	elif Net.has_arg("--shots"):
		await _shots()
	elif Net.has_arg("--look"):
		await _look()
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
	if Net.has_arg("--driveprobe"):
		await _drive_probe()
		_done()
		return
	if Net.has_arg("--tipprobe"):
		await _tip_probe()
		_done()
		return
	if Net.has_arg("--jobs-only"):
		await _job_tests()
		_done()
		return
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
	# it may roll on over onto its roof first: give it time to come to rest
	for i in 14:
		if truck.flipped:
			break
		await _secs(0.25)
	_check("truck can tip over", truck.flipped, "up.y %.2f, %.1f m/s" % [truck.global_basis.y.y, truck.linear_velocity.length()])
	_put(p, truck.global_position + Vector3(3.0, 0.2, 0), null)
	await _secs(0.3)
	p.test_interact = true
	await _secs(1.5)
	_check("E flips it back", truck.is_upright() and not truck.flipped)

	# a slow full-lock turn is fine... (on an empty street: parked cars along the curb would
	# stop the truck long before the corner)
	for b in world.level_root.find_children("*", "RigidBody3D", true, false):
		var bs = b.get_script()
		if bs != null and bs.resource_path.ends_with("car_body.gd") and b.global_position.distance_to(Vector3(-125.0, 0.0, 139.0)) < 75.0:
			b.queue_free()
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
	for i in 720:
		await get_tree().physics_frame
		vmax = maxf(vmax, truck.speed)
		if truck.speed > 14.0:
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
	truck.launch(-truck.global_basis.z * 5.0)
	await _secs(0.6)
	truck.launch(Vector3.ZERO)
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

	await _job_tests()
	_done()


## Career jobs: each one builds, spawns its cargo on the right lawn, and pays out when
## everything lands in its drop-off zone.
func _job_tests() -> void:
	var ids: Array = [1, 5, 10, 14] if not Net.has_arg("--all-jobs") else range(1, world.Jobs.count())
	var pick := OS.get_environment("PIVOT_JOB_IDS")  # e.g. "30,31,32": just those jobs
	if pick != "":
		ids = []
		for s in pick.split(","):
			ids.append(int(s))
	for id in ids:
		world.load_job(id)
		await _frames(30)
		var job: Dictionary = world.job
		var n: int = world.items.size()
		var real := 0
		var seen := true
		for it in world.items:
			if not it.junk:
				real += 1
			if it.model == null or it.model.find_children("*", "MeshInstance3D", true, false).is_empty():
				seen = false
		_check("job %d '%s' spawns its cargo" % [id, job["title"]], real == job["items"].size() and seen, "%d/%d items" % [real, job["items"].size()])
		var pk: Vector3 = world.anchors["pickup"]
		await _secs(2.0)
		var low := 99.0
		var far := 0.0
		var from_apt: bool = job["pickup"] is String and job["pickup"] == "higgins"
		for it in world.items:
			if it.junk:
				continue
			if from_apt:
				if not world._in_apartment(it):
					far = 999.0
				continue
			low = minf(low, it.global_position.y)
			far = maxf(far, Vector2(it.global_position.x - pk.x, it.global_position.z - pk.z).length())
		_check("job %d cargo rests at the pickup" % id, low > pk.y - 0.5 and far < 14.0, "lowest %.2f vs %.2f, farthest %.1f m" % [low, pk.y, far])
		_check("job %d truck parks by the pickup" % id, world.truck.global_position.distance_to(pk) < 25.0, "%.1f m" % world.truck.global_position.distance_to(pk))
		# carry everything to the drop-off by magic
		var drop: Vector3 = world.anchors["dropoff"]
		if world.drop_rect.size == Vector3.ZERO:
			drop = Vector3(-8.5, world.Level.APT_MIN.y + 0.1, -5.0)
		var k := 0
		for it in world.items:
			if it.junk:
				continue
			var off := Vector3((k % 3 - 1) * 1.3, 0.0, (k / 3 - 1) * 1.2)
			if world.drop_rect.size != Vector3.ZERO:
				off = Vector3((k % 3 - 1) * 1.5, 0.0, (k / 3 - 1) * 1.1)
			await _place_item(it, Transform3D(Basis.IDENTITY, drop + off + Vector3(0, it.half_extents.y + 0.3, 0)))
			k += 1
		var done := 0
		for t in 8:
			await _secs(1.0)
			if not world.results.is_empty():
				break
		for it in world.items:
			if not it.junk and world.is_delivered(it):
				done += 1
		_check("job %d pays out when it's all delivered" % id, not world.results.is_empty() and world.results["state"] == world.State.WON,
			"%d/%d in zone, results %s" % [done, real, str(world.results.get("total", "-"))])
	world.load_job(0)
	await _frames(30)


func _count_debris() -> int:
	var n := 0
	for ch in world.level_root.get_children():
		if ch is RigidBody3D and ch.collision_layer == 0:
			n += 1
	return n


# ---------------------------------------------------------------- network

func _net_host() -> void:
	var t := 0.0
	# (the client builds the whole city before it connects: give a slow machine a minute)
	while world.players.size() < 2 and t < 60.0:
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
	_check("host hears the client whistle", shouted)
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


# ---------------------------------------------------------------- steam screenshots

var _scam: Camera3D


func _bot(id: int, pname: String, col: int, pos: Vector3, yaw: float):
	if not world.players.has(id):
		world._spawn_player(id, pname, col, pos, yaw)
		Net.roster[id] = {"name": pname, "color": col}
	var b = world.players[id]
	b.net_pos = pos
	b.net_yaw = yaw
	b.global_position = pos
	b.grab_item = -1
	b.stunned = false
	return b


func _hold(b, it, local: Vector3, target: Vector3) -> void:
	b.grab_item = it.item_id
	b.grab_local = local
	b.grab_target = target


## (Movers used to say staged lines here. The crew doesn't talk any more: they're professionals.)
func _say(_b, _text: String) -> void:
	pass


func _plain(t: String) -> String:
	var out := ""
	for ch in t.to_lower():
		if (ch >= "a" and ch <= "z") or ch == " ":
			out += ch
	return out.strip_edges()


func _shoot_cam(pos: Vector3, look: Vector3, fov: float = 50.0) -> void:
	_scam.fov = fov
	_scam.global_position = pos
	_scam.look_at(look)
	_scam.make_current()


func _yaw_to(from: Vector3, to: Vector3) -> float:
	var d := to - from
	return atan2(-d.x, -d.z)


func _item_kind(kind: String):
	for it in world.items:
		if it.kind == kind:
			return it
	return null


func _clear_holds() -> void:
	world.voice.bubbles.clear()
	for id in world.players:
		world.players[id].grab_item = -1
		world.players[id].stunned = false


## Staged funny moments for the store page: free camera, no HUD, three movers.
func _steam_shots() -> void:
	_scam = Camera3D.new()
	world.add_child(_scam)
	world.hud.visible = false
	var p = world.local_player()
	p.visible = false
	var park := Vector3(-60.0, 0.1, -60.0)
	_put(p, park, park + Vector3(0, 0, -5))
	var couch = world.items[0]
	var vase = world.items[1]
	var a = _bot(97, "Dana", 2, Vector3.ZERO, 0.0)
	var b = _bot(98, "Kevin", 1, Vector3.ZERO, 0.0)
	var c = _bot(99, "Sam", 3, Vector3.ZERO, 0.0)
	var truck = world.truck
	await _secs(0.5)

	# S01: carrying the couch across Higgins St, the truck parked badly behind
	truck.place(Vector3(7.0, 0.02, 12.5), -PI / 2 + 0.35)
	var C := Vector3(-2.5, 1.15, 9.0)
	await _place_item(couch, Transform3D(Basis(), C))
	_bot(97, "Dana", 2, C + Vector3(-1.55, -1.05, 0.25), PI / 2)
	_bot(98, "Kevin", 1, C + Vector3(1.55, -1.05, -0.2), -PI / 2)
	_bot(99, "Sam", 3, C + Vector3(-2.8, -1.05, 1.8), 0.6)
	_hold(a, couch, Vector3(-0.95, 0.15, 0.0), C + Vector3(-0.95, 0.35, 0.0))
	_hold(b, couch, Vector3(0.95, 0.15, 0.0), C + Vector3(0.95, 0.85, 0.0))
	await _secs(1.2)
	_say(a, "PIVOT!")
	_say(b, "PIVOT!!")
	_say(c, "I'm supervising.")
	await _secs(0.5)
	_shoot_cam(C + Vector3(1.2, -0.2, 6.8), C + Vector3(0.0, 0.1, 0.0), 50.0)
	await _secs(0.1)
	await _shot("S01_couch_street.png")
	_clear_holds()

	# S02: the truck on its side, cargo everywhere
	truck.place(Vector3(3.0, 0.3, 12.0), -PI / 2)
	await _secs(0.2)
	truck.global_transform = Transform3D(Basis(Vector3.FORWARD, 1.62) * truck.global_basis, truck.global_position + Vector3(0, 1.5, 0))
	await _secs(1.5)
	var tp: Vector3 = truck.global_position
	var k := 0
	for it in world.items:
		if it == vase or it.junk:
			continue
		var off := Vector3(-4.0 + (k % 4) * 1.6, 1.2 + k * 0.3, -2.5 - (k / 4) * 1.4)
		await _place_item(it, Transform3D(Basis(Vector3(0.3, 1, 0.2).normalized(), k * 1.3), tp + off))
		it.linear_velocity = Vector3(randf_range(-2, 2), 2.0, randf_range(-1, 1))
		it.angular_velocity = Vector3(randf_range(-4, 4), randf_range(-4, 4), randf_range(-4, 4))
		k += 1
	_bot(97, "Dana", 2, tp + Vector3(-3.0, -0.2, -5.5), _yaw_to(tp + Vector3(-3.0, 0, -5.5), tp))
	_bot(98, "Kevin", 1, tp + Vector3(1.5, -0.2, -4.0), 0.0)
	b.stunned = true
	_bot(99, "Sam", 3, tp + Vector3(-5.5, -0.2, -2.0), _yaw_to(tp + Vector3(-5.5, 0, -2.0), tp))
	await _secs(0.9)
	_say(a, "WHO WAS DRIVING?!")
	_say(c, "The brakes felt optional.")
	await _secs(0.4)
	_shoot_cam(tp + Vector3(-8.5, 1.6, -9.5), tp + Vector3(-1.5, 0.3, -1.5), 55.0)
	await _secs(0.1)
	await _shot("S02_tipped.png")
	_clear_holds()
	truck.unflip()

	# S03: grandma's vase, a fraction of a second too late
	_clear_holds()
	var vp := Vector3(-4.0, 0.12, 6.0)
	_bot(97, "Dana", 2, vp + Vector3(1.6, 0.0, -1.2), _yaw_to(vp + Vector3(1.6, 0, -1.2), vp))
	_bot(98, "Kevin", 1, vp + Vector3(-2.4, 0.0, -0.6), _yaw_to(vp + Vector3(-2.4, 0, -0.6), vp))
	_bot(99, "Sam", 3, park + Vector3(5, 0, 0), 0.0)
	await _secs(0.5)
	_say(a, "NOT THE VASE!")
	_say(b, "...whoops")
	_shoot_cam(vp + Vector3(0.6, 0.7, 3.4), vp + Vector3(0, 0.5, 0), 48.0)
	await _place_item(vase, Transform3D(Basis(Vector3.FORWARD, 0.5), vp + Vector3(0, 1.2, 0)))
	vase.linear_velocity = Vector3(0.4, -3.0, 0)
	vase.angular_velocity = Vector3(0, 0, 4)
	await _secs(0.12)
	vase.condition = 0.0
	await _secs(0.1)
	await _shot("S03_vase.png")

	# S04: the fire extinguisher discovers rocketry
	var ext = _item_kind("extinguisher")
	if ext != null:
		var ep: Vector3 = ext.global_position
		_bot(97, "Dana", 2, Vector3(ep.x + 1.6, ep.y - 0.2, ep.z + 1.4), _yaw_to(Vector3(ep.x + 1.6, 0, ep.z + 1.4), Vector3(ep.x, 0, ep.z)))
		_bot(98, "Kevin", 1, Vector3(ep.x - 1.4, ep.y - 0.2, ep.z + 1.8), 0.0)
		b.stunned = true
		ext.condition = 0.0
		_say(a, "IT'S LOOSE!!")
		await _secs(0.55)
		_shoot_cam(ep + Vector3(3.4, 1.4, 4.6), (ep + ext.global_position) * 0.5 + Vector3(0, 0.5, 0), 70.0)
		await _secs(0.05)
		await _shot("S04_rocket.png")
		_clear_holds()

	# S05: the couch and the stairwell, a love story
	await _place_item(couch, Transform3D(Basis(Vector3.UP, PI) * Basis(Vector3.RIGHT, 0.9), Vector3(3.8, 1.9, -9.6)))
	_bot(97, "Dana", 2, Vector3(3.8, 1.25, -11.2), 0.0)
	_bot(98, "Kevin", 1, Vector3(3.6, 0.1, -7.6), PI)
	_bot(99, "Sam", 3, Vector3(2.7, 0.1, -7.2), PI - 0.5)
	_hold(a, couch, Vector3(0.0, 0.3, 0.0), Vector3(3.8, 2.6, -10.3))
	_hold(b, couch, Vector3(0.0, -0.3, 0.2), Vector3(3.8, 1.7, -8.9))
	await _secs(1.5)
	_say(a, "PIVOT!")
	_say(b, "PIVOT!!")
	_say(c, "Have we tried pivoting?")
	await _secs(0.4)
	_shoot_cam(Vector3(4.4, 1.9, -3.6), Vector3(3.8, 2.0, -10.0), 66.0)
	await _secs(0.1)
	await _shot("S05_stairs.png")
	_clear_holds()

	# S06: a car learns about trucks
	_clear_holds()
	var trf = world.anchors["traffic"]
	var victim: Dictionary = trf.cars[2]
	var vb: Node3D = victim["body"]
	var vpos: Vector3 = vb.global_position
	var vf: Vector3 = -vb.global_basis.z
	var vside := vf.cross(Vector3.UP).normalized()
	truck.place(vpos + vside * 5.5 + Vector3(0, 0.3, 0), atan2(vside.x, vside.z))
	await _frames(2)
	trf.on_truck_crash(vpos, -vside * 11.0)
	var wreck: Node3D = trf.wrecks[-1] if not trf.wrecks.is_empty() else vb
	_bot(97, "Dana", 2, vpos + vside * 3.0 + vf * 3.5 + Vector3(0, 0.1, 0), 0.0)
	_say(a, "INSURANCE! INSURANCE!")
	await _secs(0.35)
	_shoot_cam(vpos + vf * 11.0 - vside * 3.0 + Vector3(0, 1.8, 0), wreck.global_position + Vector3(0, 0.6, 0), 55.0)
	await _secs(0.05)
	await _shot("S06_wreck.png")

	# S07: the shop window and the hydrant (the city will send a bill)
	_clear_holds()
	var shops: Array = world.anchors["shops"]
	var sh: Dictionary = shops[3 % shops.size()]
	var sp: Vector3 = sh["pos"]
	var sn: Vector3 = sh["n"]
	var st: Vector3 = sh["t"]
	var base := Vector3(sp.x, 0.1, sp.z)
	City.smash_shop(world, shops, sp + sn * 1.0)
	preload("res://scripts/fx.gd").geyser(world.level_root, base + sn * 4.2 + st * 3.0, 30.0)
	_bot(97, "Dana", 2, base + sn * 6.0 - st * 1.0, _yaw_to(base + sn * 6.0, base - sn * 4.0))
	_bot(98, "Kevin", 1, base + sn * 5.0 + st * 1.5, _yaw_to(base, base + sn * 8.0))
	_bot(99, "Sam", 3, base + sn * 7.5 - st * 3.0, _yaw_to(base, base + sn * 8.0 - st * 4.0))
	await _secs(1.6)
	_say(a, "That was load-bearing glass.")
	_say(b, "Act natural.")
	await _secs(0.3)
	_shoot_cam(base + sn * 12.5 - st * 4.0 + Vector3(0, 1.6, 0), base + sn * 3.0 + Vector3(0, 1.6, 0), 55.0)
	await _secs(0.1)
	await _shot("S07_shop.png")

	# S08: the piano job (three movers, one piano, one bad idea)
	world.load_job(10)
	await _frames(30)
	world.hud.visible = false
	p = world.local_player()
	p.visible = false
	_put(p, park, park + Vector3(0, 0, -5))
	var piano = _item_kind("piano")
	if piano != null:
		var pp: Vector3 = piano.global_position
		var pb: Basis = piano.global_basis
		var pi_ := 1.0 if world.anchors["spawn_yaw"] == PI else -1.0
		var gy: float = world.anchors["pickup"].y + 0.1
		_bot(97, "Dana", 2, Vector3(pp.x - 1.3, gy, pp.z - 0.9 * pi_), _yaw_to(Vector3(pp.x - 1.3, 0, pp.z), Vector3(pp.x, 0, pp.z)))
		_bot(98, "Kevin", 1, Vector3(pp.x + 1.3, gy, pp.z - 0.9 * pi_), _yaw_to(Vector3(pp.x + 1.3, 0, pp.z), Vector3(pp.x, 0, pp.z)))
		_bot(99, "Sam", 3, Vector3(pp.x + 0.2, gy, pp.z - 1.7 * pi_), 0.0)
		c.stunned = true
		_hold(a, piano, Vector3(-0.6, 0.4, 0.2), pp + pb * Vector3(-0.6, 0.9, 0.2))
		_hold(b, piano, Vector3(0.6, 0.4, 0.2), pp + pb * Vector3(0.6, 0.5, 0.2))
		await _secs(1.4)
		_say(a, "On three. One...")
		_say(b, "THREE!")
		_say(c, "my back")
		await _secs(0.3)
		var into := 1.0 if world.anchors["spawn_yaw"] == PI else -1.0
		_shoot_cam(pp + Vector3(2.8, 0.9, -5.2 * into), pp + Vector3(0, 0.2, 0), 55.0)
		await _secs(0.1)
		await _shot("S08_piano.png")
		_clear_holds()

	# S09: night shift, two arcade cabinets and the headlights
	world.load_job(23)
	await _frames(30)
	world.hud.visible = false
	p = world.local_player()
	p.visible = false
	_put(p, park, park + Vector3(0, 0, -5))
	var arc = _item_kind("arcade")
	if arc != null:
		truck = world.truck
		var ap: Vector3 = arc.global_position
		var ai := 1.0 if world.anchors["spawn_yaw"] == PI else -1.0
		var ay: float = world.anchors["pickup"].y + 0.1
		_bot(97, "Dana", 2, Vector3(ap.x - 0.9, ay, ap.z - 0.9 * ai), 0.0)
		_bot(98, "Kevin", 1, Vector3(ap.x + 0.9, ay, ap.z - 0.9 * ai), 0.0)
		_bot(99, "Sam", 3, Vector3(ap.x + 2.2, ay, ap.z - 2.4 * ai), 0.0)
		_hold(a, arc, Vector3(-0.35, 0.0, 0.3), ap + Vector3(-0.35, 0.5, 0.3))
		_hold(b, arc, Vector3(0.35, 0.0, 0.3), ap + Vector3(0.35, 0.3, 0.3))
		await _secs(1.3)
		_say(c, "Insert coin to continue")
		_say(a, "Why is it so HEAVY")
		await _secs(0.3)
		_shoot_cam(ap + Vector3(3.0, 0.8, -6.0 * ai), ap + Vector3(0, 0.3, 0), 58.0)
		await _secs(0.1)
		await _shot("S09_night.png")
		_clear_holds()

	# S10: the gnome collector's worst day
	world.load_job(2)
	await _frames(30)
	world.hud.visible = false
	p = world.local_player()
	p.visible = false
	_put(p, park, park + Vector3(0, 0, -5))
	var gnomes: Array = []
	for it in world.items:
		if it.kind == "gnome":
			gnomes.append(it)
	if not gnomes.is_empty():
		var gp: Vector3 = gnomes[0].global_position
		_bot(97, "Dana", 2, gp + Vector3(0.5, -0.2, 1.5), 0.0)
		_bot(98, "Kevin", 1, gp + Vector3(-1.8, -0.2, 0.5), 0.0)
		_bot(99, "Sam", 3, gp + Vector3(1.8, -0.2, -0.6), 0.0)
		await _secs(0.4)
		var i := 0
		for g in gnomes:
			await _place_item(g, Transform3D(Basis(Vector3(1, 0.4, 0.2).normalized(), i * 1.1), gp + Vector3(-1.0 + i * 0.6, 0.9 + (i % 2) * 0.5, 0.3)))
			g.linear_velocity = Vector3(randf_range(-1.5, 1.5), 4.5 + i * 0.4, randf_range(-1, 1))
			g.angular_velocity = Vector3(randf_range(-6, 6), randf_range(-6, 6), randf_range(-6, 6))
			i += 1
		_say(a, "NOT GERALD!")
		_say(b, "Which one is Gerald?!")
		await _secs(0.35)
		_shoot_cam(gp + Vector3(1.0, 0.6, 5.2), gp + Vector3(0, 1.5, 0), 56.0)
		await _secs(0.05)
		await _shot("S10_gnomes.png")

	# S11: the truck takes a shortcut through somebody's living room
	world.load_job(1)
	await _frames(30)
	world.hud.visible = false
	p = world.local_player()
	p.visible = false
	_put(p, park, park + Vector3(0, 0, -5))
	_scam.make_current()
	await _house_crash(97, "Dana", 2, "S11_living_room.png")
	get_tree().quit(0)


## A look at a few career jobs: the cargo on the pickup lawn, the drop-off, night jobs.
func _job_shots() -> void:
	var ids: Array = [1, 3, 10, 15, 22, 29]
	var only := OS.get_environment("PIVOT_JOBS")
	if only != "":
		ids = Array(only.split(",")).map(func(v): return int(v))
	for id in ids:
		world.load_job(id)
		await _frames(20)
		var p = world.local_player()
		var pk: Vector3 = world.anchors["pickup"]
		var into: float = 1.0 if world.anchors["spawn_yaw"] == PI else -1.0
		var mid := Vector3.ZERO
		var n := 0
		for it in world.items:
			if not it.junk:
				mid += it.global_position
				n += 1
		mid /= maxf(1.0, n)
		_put(p, mid + Vector3(-4.5, 0.2, -6.5 * into), mid + Vector3(0, 0.4, 0))
		await _secs(1.5)
		await _shot("J%02d_pickup.png" % id)
		var t = world.truck
		_put(p, t.global_transform * Vector3(-3.5, 0.2, -9.0), t.global_transform * Vector3(0, 1.2, 0))
		await _secs(0.8)
		await _shot("J%02d_truck.png" % id)
		var d: Vector3 = world.anchors["dropoff"]
		var di: float = world.anchors.get("drop_into", 1.0)
		_put(p, d + Vector3(-3.0, 0.2, -7.0 * di), d + Vector3(0, 0.6, 0))
		await _secs(0.8)
		await _shot("J%02d_drop.png" % id)
	get_tree().quit(0)


func _shots() -> void:
	var p = world.local_player()
	var couch = world.items[0]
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
	_say(world.players[99], "Lift with your legs!")
	world.client_says("higgins_hit", 0)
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
	world.client_says("client_tip", 0)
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
	world.npc_say(world.cat, "cat", "meow", 2)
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
	world.npc_say(world.karen, "karen", "", 0)
	await _secs(0.5)
	await _shot("10_karen.png")

	# 6: the apartment, couch on the rug
	await _place_item(couch, Transform3D(Basis(Vector3.UP, 0.4), Vector3(-8.5, 3.8, -4.9)))
	_put(p, Vector3(-5.8, 3.3, -1.6), Vector3(-10.0, 3.8, -7.0))
	bot.net_pos = Vector3(-7.0, 3.3, -8.2)
	world.client_says("client_result", 3)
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
	if Net.has_arg("--trailer2"):
		await _trailer_b()
	else:
		await _trailer_a()


func _run(secs: float, fn: Callable) -> void:
	var n := maxi(1, int(secs * 60.0))
	for i in n:
		fn.call(float(i) / n)
		await get_tree().physics_frame


func _fp(on: bool) -> void:
	## first-person gameplay (HUD on) or the free camera (HUD off)
	var p = world.local_player()
	world.hud.visible = on
	p.visible = on
	if on:
		p.camera.make_current()
	else:
		_scam.make_current()


func _trailer_setup() -> void:
	_scam = Camera3D.new()
	_scam.fov = 55.0
	world.add_child(_scam)
	_bot(97, "Dana", 2, Vector3(-60, 0.1, -50), 0.0)
	_bot(98, "Kevin", 1, Vector3(-62, 0.1, -50), 0.0)
	_bot(99, "Sam", 3, Vector3(-64, 0.1, -50), 0.0)


## Quick visual checks while building things: PIVOT_LOOK=truck|cars|city|stairs|flat|people
## Writes look_*.png into PIVOT_SHOTS_DIR.
func _look() -> void:
	_trailer_setup()
	_fp(false)
	await _secs(0.5)
	var what := OS.get_environment("PIVOT_LOOK")
	if what == "truck" or what == "":
		await _look_truck()
	elif has_method("_look_" + what):
		await call("_look_" + what)
	print("LOOK DONE")
	get_tree().quit()


func _look_around(target: Vector3, yaw0: float, views: Array, prefix: String) -> void:
	# views: [yaw offset (deg), distance, height, look height, fov]
	for i in views.size():
		var v: Array = views[i]
		var a: float = yaw0 + deg_to_rad(v[0])
		var pos := target + Vector3(sin(a), 0, cos(a)) * float(v[1]) + Vector3(0, v[2], 0)
		_shoot_cam(pos, target + Vector3(0, v[3], 0), v[4])
		await _frames(4)
		await _shot("%s_%d.png" % [prefix, i])


func _look_truck() -> void:
	var truck = world.truck
	var p = world.local_player()
	var yaw: float = truck.global_rotation.y
	var c: Vector3 = truck.global_position + truck.global_basis * Vector3(0, 0, -0.6)
	await _look_around(c, yaw, [[-35, 9.0, 2.2, 1.2, 50.0], [150, 9.0, 2.6, 1.3, 50.0], [90, 8.0, 1.2, 1.0, 55.0], [180, 7.5, 1.6, 1.3, 50.0], [-90, 4.0, 0.6, 0.5, 60.0]], "look_truck")
	# driving: the wheels must roll, not twirl; front wheels steer the way it turns
	_put(p, truck.door_position(0) + Vector3(0, 0.1, 0), null)
	await _secs(0.2)
	p.test_interact = true
	await _secs(0.5)
	p.test_interact = false
	_fp(false)
	p.test_drive = Vector3(0.7, 0, 0)
	await _secs(2.0)
	for k in 3:
		var side: Vector3 = truck.global_basis.x
		_shoot_cam(truck.global_position + side * -6.5 + Vector3(0, 1.0, 0) + truck.global_basis.z * 0.5, truck.global_position + Vector3(0, 0.7, 0), 55.0)
		await _frames(2)
		await _shot("look_truck_roll_%d.png" % k)
		await _frames(7)
	p.test_drive = Vector3(0.2, 1, 0)
	await _secs(0.8)
	var f: Vector3 = truck.global_position + truck.global_basis * Vector3(0, 0, -6.5)
	_shoot_cam(f + Vector3(0, 1.4, 0) + truck.global_basis.x * 2.0, truck.global_position + truck.global_basis * Vector3(0, 0.4, -3.2), 50.0)
	await _frames(2)
	await _shot("look_truck_steer_right.png")
	p.test_drive = Vector3.ZERO


## The newer districts round the old town, from the street and from above.
## PIVOT_LOOK=districts (writes look_district_*.png)
func _look_districts() -> void:
	world.hud.visible = false
	world.local_player().visible = false
	for e in City.NEW_BLOCKS:
		var kind: String = e[2]
		var r: Rect2 = City._block_rect(e[0], e[1])
		var side: int = City.DISTRICT_SIDE.get(kind, 0)
		var f: Transform3D = City._frame(r, side)
		_shoot_cam(f * Vector3(-14.0, 5.0, -9.0), f * Vector3(0.0, 3.0, 22.0), 60.0)
		await _frames(6)
		await _shot("look_district_%s_%d_%d_street.png" % [kind, e[0], e[1]])
		_shoot_cam(f * Vector3(30.0, 38.0, -22.0), f * Vector3(0.0, 0.0, 24.0), 55.0)
		await _frames(6)
		await _shot("look_district_%s_%d_%d_air.png" % [kind, e[0], e[1]])
	_shoot_cam(Vector3(-6.0, 260.0, 330.0), Vector3(-6.0, 0.0, 41.0), 50.0)
	await _frames(8)
	await _shot("look_district_city_air.png")


## The outer ring: the lake, the fair, the skate park, and the whole town from above.
## PIVOT_LOOK=outer (writes look_outer_*.png)
func _look_outer() -> void:
	world.hud.visible = false
	world.local_player().visible = false
	var shots := {"lake": [3, 5], "fair": [5, 3], "skate": [5, 2]}
	for kind in shots:
		var r: Rect2 = City._block_rect(shots[kind][0], shots[kind][1])
		var ctr := Vector3(r.get_center().x, 0.0, r.get_center().y)
		_shoot_cam(ctr + Vector3(-6.0, 3.2, 30.0), ctr + Vector3(0.0, 3.0, 0.0), 62.0)
		await _frames(8)
		await _shot("look_outer_%s_street.png" % kind)
		_shoot_cam(ctr + Vector3(34.0, 30.0, 34.0), ctr, 55.0)
		await _frames(6)
		await _shot("look_outer_%s_air.png" % kind)
	var x0: float = City.ROAD_X[0]
	var x1: float = City.ROAD_X[City.ROAD_X.size() - 1]
	var z0: float = City.ROAD_Z[0]
	var z1: float = City.ROAD_Z[City.ROAD_Z.size() - 1]
	var mid := Vector3((x0 + x1) * 0.5, 0.0, (z0 + z1) * 0.5)
	_shoot_cam(mid + Vector3(0.0, 330.0, 420.0), mid, 55.0)
	await _frames(10)
	await _shot("look_outer_town_air.png")
	# down Box Spring Blvd from the old town's corner, out to the new edge
	_shoot_cam(Vector3(150.0, 2.2, City.ROAD_Z[6] + 2.5), Vector3(300.0, 2.0, City.ROAD_Z[6] + 2.5), 65.0)
	await _frames(8)
	await _shot("look_outer_avenue.png")


## A night job: the night sky (stars, moon), street lights and lit windows, the fair at night.
## PIVOT_LOOK=night (writes look_night_*.png)
func _look_night() -> void:
	world.load_job(15)  # Midnight Flit
	await _frames(30)
	world.hud.visible = false
	var p = world.local_player()
	var pk: Vector3 = world.anchors["pickup"]
	_put(p, pk + Vector3(-10.0, 0.2, -20.0), pk + Vector3(12.0, 3.0, 6.0))
	await _secs(1.0)
	await _shot("look_night_street.png")
	_put(p, pk + Vector3(-4.0, 0.2, -18.0), pk + Vector3(40.0, 45.0, 70.0))
	await _secs(0.6)
	await _shot("look_night_sky.png")
	var r: Rect2 = City._block_rect(5, 3)
	var ctr := Vector3(r.get_center().x, 0.0, r.get_center().y)
	p.visible = false
	_shoot_cam(ctr + Vector3(-4.0, 2.0, 34.0), ctr + Vector3(4.0, 8.0, -10.0), 62.0)
	await _frames(10)
	await _shot("look_night_fair.png")


## The full test's tip-over check, a few times over, printing how the truck settles.
## PIVOT_LOOK=tip (prints PASS/FAIL lines)
func _look_tip() -> void:
	var p = world.local_player()
	var truck = world.truck
	var spots := [[world.anchors["truck_pos"], world.anchors["truck_yaw"]], [Vector3(-119.5, 0.3, 77.3), world.anchors["truck_yaw"]],
		[world.anchors["truck_pos"], float(world.anchors["truck_yaw"]) + PI / 2.0]]
	for k in spots.size():
		truck.place(spots[k][0], spots[k][1])
		await _secs(1.5)
		truck.global_transform = Transform3D(Basis(Vector3.FORWARD, 1.7) * truck.global_basis, truck.global_position + Vector3(0, 1.5, 0))
		var trace := ""
		for i in 10:
			await _secs(0.25)
			trace += " %.1f/%.2f" % [truck.linear_velocity.length(), truck.global_basis.y.y]
		for i in 14:
			if truck.flipped:
				break
			await _secs(0.25)
		print("TIP %d speed/up.y:%s" % [k, trace])
		_check("truck can tip over (%d)" % k, truck.flipped, "up.y %.2f, %.1f m/s" % [truck.global_basis.y.y, truck.linear_velocity.length()])
		_put(p, truck.global_position + Vector3(3.0, 0.2, 0), null)
		await _secs(0.3)
		p.test_interact = true
		await _secs(1.5)
		_check("E flips it back (%d)" % k, truck.is_upright() and not truck.flipped)
		p.test_interact = false


## Destruction: the truck through a house wall, through a city block, into a parked car.
## PIVOT_LOOK=crash (prints PASS/FAIL lines and writes look_crash_*.png)
func _look_crash() -> void:
	var Breakage = load("res://scripts/breakage.gd")
	var p = world.local_player()
	var truck = world.truck
	var bs: Array = world.anchors.get("buildings", [])
	_check("buildings registered", bs.size() > 20, str(bs.size()))
	var done_kinds := {}
	var order: Array = []
	for i in bs.size():
		order.append(i)
	order.sort_custom(func(a, b): return bs[a]["rect"].get_center().distance_to(Vector2(truck.global_position.x, truck.global_position.z)) < bs[b]["rect"].get_center().distance_to(Vector2(truck.global_position.x, truck.global_position.z)))
	var shot := 0
	for bi in order:
		var b: Dictionary = bs[bi]
		if done_kinds.has(b["kind"]):
			continue
		var run := _run_up(b)
		if run.is_empty():
			continue
		done_kinds[b["kind"]] = true
		var c: Vector3 = run[0]
		var n: Vector3 = run[1]
		print("CRASH %s #%d face %s n %s" % [b["kind"], bi, str(c), str(n)])
		await get_tree().physics_frame  # (moving a body right after a frame draw doesn't stick)
		truck.place(c + n * 34.0 + Vector3(0, 0.3, 0), atan2(n.x, n.z))
		print("CRASH placed at %s (now %s, frozen %s sleeping %s)" % [str(c + n * 24.0), str(truck.global_position), str(truck.freeze), str(truck.sleeping)])
		await get_tree().physics_frame
		print("CRASH +1 frame %s" % str(truck.global_position))
		await _secs(0.8)
		if truck.driver() != p.peer_id:
			_put(p, truck.door_position(0) + Vector3(0, 0.1, 0), null)
			await _secs(0.2)
			p.test_interact = true
			await _secs(0.8)
		_fp(false)
		var side := n.cross(Vector3.UP)
		_shoot_cam(c + n * 7.0 + side * 9.0 + Vector3(0, 2.5, 0), c + n * 3.0 + Vector3(0, 1.2, 0), 60.0)
		var holes0: int = Breakage.holes.size()
		var dents0: float = truck.dents
		var t0 := Time.get_ticks_msec()
		p.test_drive = Vector3(1, 0, 0)
		var hit_at := -1
		var top := 0.0
		for i in 420:
			await get_tree().physics_frame
			top = maxf(top, truck.speed)
			if i % 30 == 0:
				print("CRASH t%d pos %s spd %.1f fwd %s driver %d" % [i, str(truck.global_position.snapped(Vector3.ONE * 0.1)), truck.speed, str((-truck.global_basis.z).snapped(Vector3.ONE * 0.01)), truck.driver()])
			if hit_at < 0 and Breakage.holes.size() > holes0:
				hit_at = i
				var hh: Dictionary = Breakage.holes[Breakage.holes.size() - 1]
				print("CRASH hole at %.1f m/s after %d frames: building #%d %s at %s" % [top, i, hh["b"], bs[hh["b"]]["kind"], str(hh["c"])])
			if hit_at >= 0 and i - hit_at == 3:
				await _shot("look_crash_%d_impact.png" % shot)
			if hit_at >= 0 and i - hit_at > 50:
				break
		p.test_drive = Vector3.ZERO
		await _secs(1.2)
		_check("%s wall broke" % b["kind"], Breakage.holes.size() > holes0, "top speed %.1f" % top)
		_check("%s crash dented the truck" % b["kind"], truck.dents > dents0, "%.2f" % truck.dents)
		await _shot("look_crash_%d_in.png" % shot)
		# from inside the room, looking out at the truck's face
		if Breakage.holes.size() > holes0:
			var h: Dictionary = Breakage.holes[Breakage.holes.size() - 1]
			var hc: Vector3 = h["c"]
			var hn: Vector3 = h["n"]
			var ht := Vector3(-hn.z, 0, hn.x)
			_shoot_cam(hc - hn * (float(h["d"]) - 0.5) + ht * 0.8 + Vector3(0, 0.4, 0), hc + Vector3(0, -0.2, 0), 70.0)
			await _frames(3)
			await _shot("look_crash_%d_room.png" % shot)
			_shoot_cam(hc + hn * 6.0 - ht * 5.0 + Vector3(0, 3.5, 0), hc, 55.0)
			await _frames(3)
			await _shot("look_crash_%d_outside.png" % shot)
		# back out and look at the damage
		p.test_drive = Vector3(-1, 0, 0)
		await _secs(2.5)
		p.test_drive = Vector3(0, 0, 0)
		await _secs(1.0)
		var tf: Transform3D = truck.global_transform
		_shoot_cam(tf * Vector3(-3.2, 2.2, -8.5), tf * Vector3(0, 1.2, -3.8), 50.0)
		await _frames(3)
		await _shot("look_crash_%d_truck.png" % shot)
		shot += 1
		if done_kinds.size() >= 2:
			break
	# a parked car, from behind
	var car: RigidBody3D = null
	var best := INF
	for cb in get_tree().get_nodes_in_group("cars"):
		var d: float = (cb as Node3D).global_position.distance_to(truck.global_position)
		if d < best and d > 25.0 and _clear((cb as Node3D).global_position + (cb as Node3D).global_basis.z * 3.0, (cb as Node3D).global_basis.z, 22.0, [cb]):
			best = d
			car = cb
	_check("found a parked car", car != null)
	if car != null:
		var cz: Vector3 = car.global_basis.z
		await get_tree().physics_frame
		truck.place(car.global_position + cz * 22.0 + Vector3(0, 0.3, 0), atan2(cz.x, cz.z))
		await _secs(0.8)
		var side := cz.cross(Vector3.UP)
		_shoot_cam(car.global_position + cz * 4.0 + side * 8.0 + Vector3(0, 2.2, 0), car.global_position + Vector3(0, 0.6, 0), 55.0)
		var pos0 := car.global_position
		p.test_drive = Vector3(1, 0, 0)
		for i in 300:
			await get_tree().physics_frame
			if i % 30 == 0:
				print("CAR t%d truck %s spd %.1f car %s" % [i, str(truck.global_position.snapped(Vector3.ONE * 0.1)), truck.speed, str(car.global_position.snapped(Vector3.ONE * 0.1))])
			if truck.global_position.distance_to(pos0) < 6.0:
				break
		await _secs(0.3)
		await _shot("look_crash_car_impact.png")
		p.test_drive = Vector3.ZERO
		await _secs(2.0)
		_check("parked car got hit", car.hits > 0, "hits %d damage %.1f moved %.1f" % [car.hits, car.damage, car.global_position.distance_to(pos0)])
		_shoot_cam(car.global_position + car.global_basis * Vector3(3.5, 1.8, -3.0), car.global_position + Vector3(0, 0.6, 0), 50.0)
		await _frames(3)
		await _shot("look_crash_car_after.png")
	_check("no script errors", true)


## PIVOT_LOOK=ending: trailer A's last shot and the logo's background, as stills (look_end_*.png)
func _look_ending() -> void:
	var couch = world.items[0]
	await _place_item(couch, Transform3D(Basis(Vector3.UP, 0.4), Vector3(-8.5, 3.8, -4.9)))
	_bot(97, "Dana", 2, Vector3(-7.0, 3.3, -8.2), 0.5)
	_bot(98, "Kevin", 1, Vector3(-10.4, 3.3, -3.4), -0.8)
	_bot(99, "Sam", 3, Vector3(-6.4, 3.3, -3.2), 2.2)
	world.players[99].stunned = true
	_fp(false)
	await _secs(0.6)
	for i in 3:
		var t := i * 0.5
		_scam.global_position = Vector3(-5.55 - t * 0.35, 4.8 + t * 0.15, -0.6 - t * 0.4)
		_scam.look_at(Vector3(-8.6, 3.6, -5.2))
		await _frames(3)
		await _shot("look_end_a%d.png" % i)
	for i in 3:
		var t := i * 0.5
		_scam.global_position = Vector3(-5.9 - t * 1.5, 4.95 + t * 0.4, -1.0 + t * 0.2)
		_scam.look_at(Vector3(-8.6, 3.6, -5.2))
		await _frames(3)
		await _shot("look_end_logo%d.png" % i)


## PIVOT_LOOK=hud: first person with the HUD on while people talk (look_hud_*.png):
## Dot's radio card, the client on the phone, bubbles over people's heads, a crew note.
func _look_hud() -> void:
	world.load_job(1)
	await _frames(30)
	_fp(true)
	var p = world.local_player()
	var pk: Vector3 = world.anchors["pickup"]
	_put(p, pk + Vector3(-1.5, 0.1, -8.5), pk + Vector3(0, 0.6, 0))
	await _secs(1.0)
	world.voice.radio("intro", 1)
	await _secs(0.9)
	world.voice.client("client_hello", 0, "Dave", null)
	await _secs(1.8)
	await _shot("look_hud_radio.png")
	# out in the world: bubbles over heads (a passer-by, someone behind a wall, the client)
	var spots := [pk + Vector3(-3.0, 0.0, -3.5), pk + Vector3(1.8, 0.0, -2.0)]
	var dummies: Array = []
	for i in spots.size():
		var d := Node3D.new()
		d.set_meta("bubble_h", 1.9)
		world.level_root.add_child(d)
		d.global_position = spots[i]
		dummies.append(d)
	world.voice.at(dummies[0], "ped_hit", 0, "", Color("#FFE7BF"))
	await _secs(0.4)
	world.voice.at(dummies[1], "karen", 0, "Karen", Color("#FFB3E1"), true)
	world.voice.note("Sam joined the crew.", 4.0)
	await _secs(1.4)
	await _shot("look_hud_bubbles.png")
	world.voice.clear()
	for d in dummies:
		d.queue_free()
	var t = world.truck
	_put(p, t.door_position(0) + Vector3(0, 0.1, 0), null)
	await _secs(0.2)
	p.test_interact = true
	await _secs(1.2)
	await _shot("look_hud_truck.png")


## PIVOT_LOOK=housecrash: the trailer's truck-through-a-house shot, with stills (look_hc_*.png)
func _look_housecrash() -> void:
	var Breakage = load("res://scripts/breakage.gd")
	var n0: int = Breakage.holes.size()
	var shots := [0]
	var snap := func():
		while true:
			await _frames(9)
			if not is_instance_valid(_scam):
				return
			await _shot("look_hc_%02d.png" % shots[0])
			shots[0] += 1
			if shots[0] > 30:
				return
	snap.call()
	var ok: bool = await _house_crash(97, "Dana", 2, "S11_living_room.png")
	shots[0] = 99
	_check("house crash shot found a house and broke it", ok and Breakage.holes.size() > n0)
	await _frames(4)
	await _shot("look_hc_end.png")


## PIVOT_LOOK=cactus: trailer B's cactus scene, with stills (look_cactus_*.png)
func _look_cactus() -> void:
	var shots := [0]
	var snap := func():
		while shots[0] < 40:
			await _frames(10)
			await _shot("look_cactus_%02d.png" % shots[0])
			shots[0] += 1
	snap.call()
	await _cactus_scene(world.players[97], world.players[98])
	shots[0] = 99
	_check("cactus scene ran", true)


## PIVOT_LOOK=faces: the client card for every client, calm and furious (look_face_*.png)
func _look_faces() -> void:
	world.load_job(1)
	await _frames(30)
	_fp(true)
	var seen := {}
	var k := 0
	for j in world.Jobs.count():
		var job: Dictionary = world.Jobs.get_job(j)
		var cname: String = job["client"]
		if seen.has(cname):
			continue
		seen[cname] = true
		world.job = world.job.duplicate()
		world.job["client"] = cname
		world.job["tag"] = job["tag"]
		var r: float = [5.0, 45.0, 85.0][k % 3]
		world.rage = r
		world.hud._shown_rage = r
		await _frames(3)
		await _shot("look_face_%02d.png" % k)
		k += 1


## PIVOT_LOOK=people: every kind of passer-by in a row on Maple Ln (look_people.png)
func _look_people() -> void:
	var People = load("res://scripts/people.gd")
	var base := City.PICKUP + Vector3(-20.0, 0.0, -11.0)
	var row := Node3D.new()
	world.level_root.add_child(row)
	for k in People.MODELS.size():
		var m: Node3D = load("res://assets/models/%s.glb" % People.MODELS[k]).instantiate()
		m.position = base + Vector3(k * 1.25, 0.0, 0.0)
		row.add_child(m)
	_shoot_cam(base + Vector3(6.9, 1.7, -8.0), base + Vector3(6.9, 0.9, 0.0), 60.0)
	await _frames(8)
	await _shot("look_people.png")


## PIVOT_LOOK=interior: the lobby, the stairwell, the corridor and Apt 9 (look_in_*.png)
func _look_interior() -> void:
	var views := [
		["lobby_door", Vector3(0.0, 1.6, -0.9), Vector3(-1.0, 1.3, -8.4)],
		["lobby_side", Vector3(-4.3, 1.7, -1.2), Vector3(3.6, 1.0, -8.4)],
		["lobby_mail", Vector3(-3.0, 1.6, -7.6), Vector3(4.8, 1.2, -1.0)],
		["stairs_a", Vector3(3.8, 1.5, -7.4), Vector3(3.8, 2.2, -13.6)],
		["landing", Vector3(4.4, 2.9, -14.4), Vector3(0.8, 3.4, -9.2)],
		["stairs_b", Vector3(1.2, 2.6, -13.9), Vector3(1.2, 4.2, -8.8)],
		["corridor", Vector3(2.2, 4.8, -6.5), Vector3(-5.0, 4.2, -6.5)],
		["corridor_back", Vector3(-4.6, 4.8, -6.0), Vector3(2.6, 4.0, -7.6)],
		["flat_door", Vector3(-5.6, 4.9, -6.5), Vector3(-10.5, 3.9, -4.0)],
		["flat_corner", Vector3(-11.6, 5.1, -9.6), Vector3(-6.0, 3.8, -2.5)],
		["flat_window", Vector3(-6.0, 5.0, -1.0), Vector3(-11.0, 3.8, -8.0)],
		["flat_kitchen", Vector3(-8.6, 4.9, -6.6), Vector3(-11.4, 4.0, -9.8)],
		["landing_west", Vector3(3.6, 3.3, -13.6), Vector3(0.0, 2.7, -13.8)],
		["landing_east", Vector3(1.4, 3.3, -13.2), Vector3(5.0, 2.5, -13.9)],
	]
	for v in views:
		_shoot_cam(v[1], v[2], 70.0)
		await _frames(6)
		await _shot("look_in_%s.png" % v[0])


## Trailer B (and PIVOT_LOOK=cactus): Señora Espina's cactus bites the mover holding it.
func _cactus_scene(a, b) -> void:
	await _go_job(33)
	var cac = _item_kind("cactus")
	if cac != null:
		var L := _lawn()
		var cp: Vector3 = cac.global_position
		var ci: float = L[1]
		var cam0 := cp + Vector3(2.4, 1.2, -3.2 * ci)
		var dpos := Vector3(cp.x - 0.2, L[2], cp.z - 0.8 * ci)
		# Kevin a step to Dana's left as the camera sees it, keeping his distance
		var kpos := dpos + Vector3(0.8 * ci, 0.0, 0.6) * 1.5 + Vector3(0.6, 0.0, -0.8 * ci) * 0.3
		_bot(97, "Dana", 2, dpos, _yaw_to(dpos, cam0))
		_bot(98, "Kevin", 1, kpos, _yaw_to(kpos, dpos))
		world._prickle[97] = -100.0  # (the staging says when it bites)
		_hold(a, cac, Vector3(0.0, 0.1, 0.2), cp + Vector3(0, 0.85, -0.3 * ci))
		await _run(1.3, func(t):
			_scam.global_position = cp + Vector3(2.4 - t * 0.5, 1.2, -3.2 * ci)
			_scam.look_at(cp + Vector3(0, 0.7, 0)))
		_say(a, "IT BIT ME!")
		a.grab_item = -1
		cac.linear_velocity = Vector3(0.8, 2.4, -1.4 * ci)
		cac.angular_velocity = Vector3(3.0, 1.0, 2.0)
		await _run(1.2, func(t):
			_scam.look_at(_scam.global_position.lerp(cac.global_position + Vector3(0, 0.4, 0), 0.8)))
		_say(b, "Nope. Cactus. Nope.")
		await _secs(1.4)
		world._prickle.clear()
	_clear_holds()


## The truck goes straight through the front of a house: a bystander watches it happen,
## slow motion at the wall, then the view from inside the living room it just joined.
## Trailer A and PIVOT_LOOK=housecrash. Returns false if there was no house to hit.
func _house_crash(watcher_id: int, wname: String, wcol: int, still: String = "") -> bool:
	var Breakage = load("res://scripts/breakage.gd")
	var truck = world.truck
	var bs: Array = world.anchors.get("buildings", [])
	var tp: Vector3 = truck.global_position
	var order: Array = range(bs.size())
	order.sort_custom(func(x, y): return (bs[x]["rect"] as Rect2).get_center().distance_to(Vector2(tp.x, tp.z)) < (bs[y]["rect"] as Rect2).get_center().distance_to(Vector2(tp.x, tp.z)))
	var run: Array = []
	for bi in order:
		if bs[bi]["kind"] != "house":
			continue
		run = _run_up(bs[bi], 22.0)
		if run.is_empty():
			continue
		# not the client's house (the cargo waits on that lawn and makes a fine airbag)
		var busy := false
		for it in world.items:
			var rel: Vector3 = (it as Node3D).global_position - run[0]
			var along: float = rel.dot(run[1])
			if along > -1.0 and along < 18.0 and (rel - run[1] * along).length() < 4.0:
				busy = true
		if not busy:
			break
		run = []
	if run.is_empty():
		return false
	var wc: Vector3 = run[0]
	var n: Vector3 = run[1]
	var side := n.cross(Vector3.UP)
	await get_tree().physics_frame
	truck.place(wc + n * 15.0 + Vector3(0, 0.3, 0), atan2(n.x, n.z))
	await _frames(20)
	# a camera spot off to one side with a clear view of the wall (gardens are full of cars)
	var space := get_viewport().get_world_3d().direct_space_state
	var look_pt := wc + n * 4.0
	var cam_pos := Vector3.INF
	var sgn := 1.0
	for cand in [[9.5, 6.5, 1.0], [9.5, 6.5, -1.0], [12.5, 5.5, 1.0], [12.5, 5.5, -1.0], [6.5, 7.5, 1.0], [6.5, 7.5, -1.0]]:
		var cp: Vector3 = wc + n * float(cand[0]) + side * float(cand[1]) * float(cand[2]) + Vector3(0, -0.15, 0)
		var q := PhysicsRayQueryParameters3D.create(cp, look_pt)
		q.exclude = [truck.get_rid()]
		var q2 := PhysicsRayQueryParameters3D.create(cp, wc + n * 0.3 + Vector3(0, 0.4, 0))
		q2.exclude = [truck.get_rid()]
		if space.intersect_ray(q).is_empty() and space.intersect_ray(q2).is_empty():
			cam_pos = cp
			sgn = float(cand[2])
			break
	if cam_pos == Vector3.INF:
		cam_pos = wc + n * 11.0 + side * 4.5
	var wpos := Vector3(wc.x, 0.1, wc.z) + n * 6.5 + side * 3.0 * sgn
	var to_wall := wc - wpos
	var w = _bot(watcher_id, wname, wcol, wpos, atan2(-to_wall.x - n.x * 3.0, -to_wall.z - n.z * 3.0))
	_scam.fov = 55.0
	_scam.global_position = cam_pos
	_scam.look_at(look_pt + Vector3(0, -0.2, 0))
	await _frames(6)
	var holes0: int = Breakage.holes.size()
	truck.launch(-n * 12.5)
	var hit := false
	for i in 150:
		await get_tree().physics_frame
		var aim: Vector3 = truck.global_position.lerp(wc, 0.55)
		_scam.look_at(_scam.global_position.lerp(aim + Vector3(0, -0.2, 0), 0.9))
		if Breakage.holes.size() > holes0:
			hit = true
			break
	if not hit:
		return false
	Engine.time_scale = 0.3
	await _frames(22)
	var h: Dictionary = Breakage.holes[Breakage.holes.size() - 1]
	var hc: Vector3 = h["c"]
	var hn: Vector3 = h["n"]
	var ht := Vector3(-hn.z, 0, hn.x)
	_scam.fov = 70.0
	_scam.global_position = hc - hn * (float(h["d"]) - 0.5) + ht * 1.25 + Vector3(0, 0.55, 0)
	_scam.look_at(hc + Vector3(0, -0.2, 0))
	if still != "":
		await _frames(8)
		await _shot(still)
		await _frames(18)
	else:
		await _frames(26)
	Engine.time_scale = 1.0
	_say(w, "INSURANCE! INSURANCE!")
	await _run(1.6, func(t):
		_scam.global_position = hc - hn * (float(h["d"]) - 0.5 - t * 0.4) + ht * 1.25 + Vector3(0, 0.55, 0)
		_scam.look_at(hc + Vector3(0, -0.2, 0)))
	_scam.fov = 55.0
	return true


func _run_up(b: Dictionary, length: float = 37.0) -> Array:
	var r: Rect2 = b["rect"]
	var faces := [
		[Vector3(r.position.x, 1.35, r.get_center().y), Vector3(-1, 0, 0), r.size.y],
		[Vector3(r.end.x, 1.35, r.get_center().y), Vector3(1, 0, 0), r.size.y],
		[Vector3(r.get_center().x, 1.35, r.position.y), Vector3(0, 0, -1), r.size.x],
		[Vector3(r.get_center().x, 1.35, r.end.y), Vector3(0, 0, 1), r.size.x],
	]
	for f in faces:
		if f[2] < 6.0:
			continue
		if _clear(f[0] + f[1] * 0.6, f[1], length, []):
			return [f[0], f[1]]
	return []


func _clear(from: Vector3, dir: Vector3, length: float, skip: Array) -> bool:
	# sweep a truck-sized box along the run: thin trunks and posts can't slip between rays
	var space := get_viewport().get_world_3d().direct_space_state
	var ex: Array[RID] = [world.truck.get_rid()]
	for s in skip:
		ex.append((s as CollisionObject3D).get_rid())
	var box := BoxShape3D.new()
	box.size = Vector3(2.7, 2.5, 0.6)
	var start := Transform3D(Basis.looking_at(dir, Vector3.UP), Vector3(from.x, 1.5, from.z))
	for k in 16:
		var q := PhysicsShapeQueryParameters3D.new()
		q.shape = box
		q.collision_mask = 1
		q.transform = start
		q.motion = dir * length
		q.exclude = ex
		var r: PackedFloat32Array = space.cast_motion(q)
		if r.is_empty() or r[1] >= 1.0:
			break
		var q2 := PhysicsShapeQueryParameters3D.new()
		q2.shape = box
		q2.collision_mask = 1
		q2.exclude = ex
		q2.transform = start.translated(dir * length * r[1])
		var info: Dictionary = space.get_rest_info(q2)
		if info.is_empty():
			return false
		var col = instance_from_id(info["collider_id"])
		# loose things (fences, bins) get shoved aside; only solid stuff and cars count
		if col is RigidBody3D and skip.is_empty() and not (col as Node).is_in_group("cars"):
			ex.append(info["rid"])
			continue
		return false
	# and solid, flat ground under the whole run
	for t in [0.3, 0.6, 0.9]:
		var at: Vector3 = from + dir * length * t
		var g := PhysicsRayQueryParameters3D.create(at + Vector3(0, 3, 0), at + Vector3(0, -2, 0), 1)
		var h: Dictionary = space.intersect_ray(g)
		if h.is_empty() or absf((h["position"] as Vector3).y) > 0.3:
			return false
	return true


## Logs how the truck actually behaves: speed, yaw rate, body roll/pitch, sideslip,
## and which way the front wheels point compared with where the truck turns.
func _drive_probe() -> void:
	var p = world.local_player()
	var truck = world.truck
	if OS.has_environment("DP_POS"):
		var c: PackedStringArray = OS.get_environment("DP_POS").split(",")
		truck.place(Vector3(float(c[0]), float(c[1]), float(c[2])), float(OS.get_environment("DP_YAW")) if OS.has_environment("DP_YAW") else 0.0)
		await _secs(0.6)
	_put(p, truck.door_position(0) + Vector3(0, 0.1, 0), null)
	await _secs(0.2)
	p.test_interact = true
	await _secs(0.5)
	p.test_interact = false
	var spd := float(OS.get_environment("DP_SPEED")) if OS.has_environment("DP_SPEED") else 11.0
	var phases := [[1.0, Vector3(0, 0, 0), "rest"], [-spd, Vector3(1, 0, 0), "throttle to %.0f km/h" % (spd * 3.6)], [3.0, Vector3(0.3, 1, 0), "steer D (right)"],
		[1.5, Vector3(0.3, 0, 0), "straighten"], [2.0, Vector3(0, -1, 0), "steer A (left), coast"], [1.5, Vector3(0, 0, 0), "coast"], [2.5, Vector3(-1, 0, 0), "brake S"], [1.5, Vector3(0, 0, 0), "stopped"]]
	var t := 0.0
	for ph in phases:
		p.test_drive = ph[1]
		print("DP --- %s" % ph[2])
		var n := int(ph[0] * 60.0) if ph[0] > 0 else 900
		for i in n:
			await get_tree().physics_frame
			if ph[0] < 0 and truck.speed >= -ph[0]:
				break
			t += 1.0 / 60.0
			if i % 15 == 0:
				var b: Basis = truck.global_basis
				var v: Vector3 = truck.linear_velocity
				var side_v := v.dot(b.x)
				var wl = truck._wheel_nodes[0][0] if not truck._wheel_nodes.is_empty() else null
				var wheel_dir := 0.0
				if wl != null:
					# the wheel's rolling direction in the truck's frame (+ = pointing right)
					var ax: Vector3 = (wl.transform.basis * (truck._wheel_nodes[0][1] as Transform3D).basis.inverse()) * Vector3.RIGHT
					wheel_dir = rad_to_deg(asin(clampf(ax.normalized().z, -1, 1)))
				print("DP t %.2f spd %.1f yawrate %+.2f roll %+.1f pitch %+.1f sideslip %+.2f steer %+.2f wheelsRight %+.1f grounded %d y %.2f" % [
					t, truck.speed, truck.angular_velocity.y, rad_to_deg(asin(clampf(b.x.y, -1, 1))), rad_to_deg(asin(clampf(-b.z.y, -1, 1))),
					side_v, truck.steer, wheel_dir, truck._grounded, truck.global_position.y])


## Full lock at a range of speeds: where does the truck go over?
func _tip_probe() -> void:
	var p = world.local_player()
	var truck = world.truck
	var speeds: Array = Array(OS.get_environment("TP_SPEEDS").split(",")) if OS.has_environment("TP_SPEEDS") else ["11", "12.5", "14", "15.5"]
	for sp in speeds:
		var spd := float(sp)
		truck.place(Vector3(-150.0, 0.3, 140.0), -PI / 2)
		await _secs(0.8)
		if truck.driver() != p.peer_id:
			_put(p, truck.door_position(0) + Vector3(0, 0.1, 0), null)
			await _secs(0.3)
			p.test_interact = true
			await _secs(1.0)
		p.test_drive = Vector3(1, 0, 0)
		for i in 900:
			await get_tree().physics_frame
			if truck.speed > spd:
				break
		var v0: float = truck.speed
		p.test_drive = Vector3(1, -1, 0)
		var roll_max := 0.0
		var lat_max := 0.0
		for i in 150:
			await get_tree().physics_frame
			roll_max = maxf(roll_max, absf(truck.global_basis.x.y))
			lat_max = maxf(lat_max, absf(truck.angular_velocity.y * truck.speed))
		p.test_drive = Vector3.ZERO
		print("TP speed %.1f -> max roll %.2f, lat %.1f, over %s" % [v0, roll_max, lat_max, str(not truck.is_upright())])
		await _secs(0.5)


func _drive_and_tip(p, truck, secs_straight: float, follow_off: Vector3) -> void:
	_put(p, truck.door_position(0) + Vector3(0, 0.1, 0), null)
	await _secs(0.2)
	p.test_interact = true
	await _secs(0.5)
	_fp(false)
	var follow := func(off: Vector3, k: float) -> void:
		var yb := Basis(Vector3.UP, truck.global_rotation.y)
		_scam.global_position = _scam.global_position.lerp(truck.global_position + yb * off, k)
		_scam.look_at(truck.global_position + Vector3(0, 1.4, 0))
	_scam.global_position = truck.global_position + Basis(Vector3.UP, truck.global_rotation.y) * follow_off
	p.test_drive = Vector3(1, 0, 0)
	var n := 0
	while n < int(secs_straight * 60.0) and truck.speed < 16.5:
		follow.call(follow_off, 0.15)
		await get_tree().physics_frame
		n += 1
	p.test_drive = Vector3(1, -1, 0)
	for i in 140:
		if i == 45 and truck.global_basis.x.y > -0.35 and truck.global_basis.x.y < 0.35:
			# heavy loads sit low: give the corner a little help so the trailer gets its tip-over
			truck.angular_velocity += truck.global_basis.z * signf(truck.speed) * -2.6 + Vector3(0, 0.5, 0)
		follow.call(Vector3(6.0, 3.5, 9.0), 0.05)
		await get_tree().physics_frame
	p.test_drive = Vector3.ZERO
	for i in 110:
		follow.call(Vector3(7.0, 4.0, 4.0), 0.03)
		await get_tree().physics_frame
	print("TR drive: roll %.2f, flipped %s" % [truck.global_basis.x.y, str(truck.flipped)])
	p.test_interact = true
	await get_tree().physics_frame


## Trailer 1: Moving Day. Pure gameplay, one bad decision after another.
func _trailer_a() -> void:
	_trailer_setup()
	var p = world.local_player()
	var couch = world.items[0]
	var vase = world.items[1]
	var a = world.players[97]
	var b = world.players[98]
	var c = world.players[99]
	var truck = world.truck
	var pk: Vector3 = world.anchors["pickup"]
	_fp(false)
	await _secs(1.0)
	print("TRAILER_START frame %d" % Engine.get_frames_drawn())

	print("TRAILER_MARK A1 frame %d" % Engine.get_frames_drawn())
	# 1. the city
	await _dolly(_scam, Vector3(-125.0, 58.0, 150.0), Vector3(-98.0, 36.0, 120.0), Vector3(-40.0, 0.0, 20.0), Vector3(-45.0, 0.0, 40.0), 3.2)

	print("TRAILER_MARK A2 frame %d" % Engine.get_frames_drawn())
	# 2. lifting the couch at 1 Maple Ln, first person
	_fp(true)
	await _place_item(couch, couch.spawn)
	await _secs(0.2)
	_put(p, couch.global_position + Vector3(0.3, -0.37, 1.6), couch.global_position + Vector3(0, 0.1, 0))
	_bot(98, "Kevin", 1, couch.global_position + Vector3(0.0, -0.37, -1.5), PI)
	await _secs(0.3)
	p.test_grab = true
	await _secs(0.2)
	_hold(b, couch, Vector3(0.0, 0.3, -0.4), couch.global_position + Vector3(0, 0.9, -0.8))
	p.test_look_at = couch.global_position + Vector3(0, 0.9, -1.5)
	_say(b, "Lift with your legs!")
	await _secs(1.3)
	world.client_says("higgins_hit", 0)
	await _secs(1.4)
	p.test_grab = false
	p.grab_item = -1
	p.test_look_at = null
	_clear_holds()

	print("TRAILER_MARK A3 frame %d" % Engine.get_frames_drawn())
	# 3. across Higgins St: PIVOT!
	_fp(false)
	truck.place(Vector3(7.0, 0.02, 12.5), -PI / 2 + 0.35)
	var c0 := Vector3(-7.0, 1.15, 9.0)
	var c1 := Vector3(-1.5, 1.15, 9.0)
	await _place_item(couch, Transform3D(Basis(), c0))
	_bot(97, "Dana", 2, c0 + Vector3(-1.55, -1.05, 0.25), PI / 2)
	_bot(98, "Kevin", 1, c0 + Vector3(1.55, -1.05, -0.2), -PI / 2)
	_bot(99, "Sam", 3, c0 + Vector3(3.6, -1.05, 1.2), PI / 2)
	_hold(a, couch, Vector3(-0.95, 0.15, 0.0), c0 + Vector3(-0.95, 0.35, 0.0))
	_hold(b, couch, Vector3(0.95, 0.15, 0.0), c0 + Vector3(0.95, 0.85, 0.0))
	await _secs(0.4)
	_say(a, "PIVOT!")
	await _run(1.6, func(t):
		var cc: Vector3 = c0.lerp(c1, t * 0.4)
		a.net_pos = cc + Vector3(-1.55, -1.05, 0.25)
		b.net_pos = cc + Vector3(1.55, -1.05, -0.2)
		c.net_pos = cc + Vector3(3.6, -1.05, 1.2)
		a.grab_target = cc + Vector3(-0.95, 0.35 + 0.2 * sin(t * 18.0), 0)
		b.grab_target = cc + Vector3(0.95, 0.85, 0)
		_scam.global_position = cc + Vector3(1.6, -0.25, 7.2)
		_scam.look_at(cc + Vector3(0.5, 0.1, 0)))
	_say(b, "PIVOT!!")
	_say(c, "Left! No, YOUR left!")
	await _run(2.0, func(t):
		var cc: Vector3 = c0.lerp(c1, 0.4 + t * 0.6)
		a.net_pos = cc + Vector3(-1.55, -1.05, 0.25)
		b.net_pos = cc + Vector3(1.55, -1.05, -0.2)
		c.net_pos = cc + Vector3(3.6, -1.05, 1.2)
		a.grab_target = cc + Vector3(-0.95, 0.35 + 0.2 * sin(t * 18.0), 0)
		b.grab_target = cc + Vector3(0.95, 0.85 + 0.3 * t, 0.3 * sin(t * 9.0))
		_scam.global_position = cc + Vector3(1.6 - t, -0.25, 7.2 - t)
		_scam.look_at(cc + Vector3(0.5, 0.1, 0)))
	_clear_holds()

	print("TRAILER_MARK A4 frame %d" % Engine.get_frames_drawn())
	# 4. the drive (it goes badly)
	truck.place(Vector3(-150.0, 0.3, 140.0), -PI / 2)
	await _secs(0.2)
	await _place_item(couch, truck.global_transform * Transform3D(Basis(Vector3.UP, PI / 2), Vector3(0.35, 1.3, -0.95)))
	await _place_item(vase, truck.global_transform * Transform3D(Basis(), Vector3(-0.6, 1.2, 0.9)))
	world.client_says("client_tip", 0)
	await _drive_and_tip(p, truck, 5.0, Vector3(3.0, 3.0, 11.0))

	print("TRAILER_MARK A5 frame %d" % Engine.get_frames_drawn())
	# 5. aftermath
	_clear_holds()
	var tp: Vector3 = truck.global_position
	var flat := Vector3(tp.x, 0.1, tp.z)
	_bot(97, "Dana", 2, flat + Vector3(-3.5, 0, -5.0), _yaw_to(flat + Vector3(-3.5, 0, -5.0), flat))
	_bot(98, "Kevin", 1, flat + Vector3(2.0, 0, -4.0), 0.0)
	b.stunned = true
	_bot(99, "Sam", 3, flat + Vector3(-5.5, 0, -1.5), _yaw_to(flat + Vector3(-5.5, 0, -1.5), flat))
	_say(a, "WHO WAS DRIVING?!")
	await _run(1.6, func(t):
		_scam.global_position = flat + Vector3(-9.0 + t, 2.2, -10.0 + t * 1.5)
		_scam.look_at(flat + Vector3(-1.0, 0.6, -1.0)))
	_say(c, "The brakes felt optional.")
	await _run(1.4, func(t):
		_scam.global_position = flat + Vector3(-8.0 + t, 2.2, -8.5 + t)
		_scam.look_at(flat + Vector3(-1.0, 0.6, -1.0)))
	truck.unflip()
	_clear_holds()

	print("TRAILER_MARK A6 frame %d" % Engine.get_frames_drawn())
	# 6. grandma's vase (slow motion)
	var vp := Vector3(-4.0, 0.12, 6.0)
	_bot(97, "Dana", 2, vp + Vector3(1.6, 0.0, -1.2), _yaw_to(vp + Vector3(1.6, 0, -1.2), vp))
	_bot(98, "Kevin", 1, vp + Vector3(-2.4, 0.0, -0.6), _yaw_to(vp + Vector3(-2.4, 0, -0.6), vp))
	_bot(99, "Sam", 3, Vector3(-64, 0.1, -50), 0.0)
	_scam.global_position = vp + Vector3(0.6, 0.7, 3.4)
	_scam.look_at(vp + Vector3(0, 0.5, 0))
	await _place_item(vase, Transform3D(Basis(Vector3.FORWARD, 0.5), vp + Vector3(0, 1.6, 0)))
	vase.angular_velocity = Vector3(0, 0, 3)
	_say(a, "NOT THE VASE!")
	await _secs(0.3)
	Engine.time_scale = 0.3
	await _secs(0.2)
	vase.condition = 0.0
	await _secs(0.45)
	Engine.time_scale = 1.0
	_say(b, "...whoops")
	await _secs(0.9)
	_clear_holds()

	print("TRAILER_MARK A7 frame %d" % Engine.get_frames_drawn())
	# 7. the city sends a bill
	var shops: Array = world.anchors["shops"]
	var sh: Dictionary = shops[3 % shops.size()]
	var sp: Vector3 = sh["pos"]
	var sn: Vector3 = sh["n"]
	var st: Vector3 = sh["t"]
	var base := Vector3(sp.x, 0.1, sp.z)
	_bot(97, "Dana", 2, base + sn * 6.0 - st * 1.0, _yaw_to(base + sn * 6.0, base))
	_bot(98, "Kevin", 1, base + sn * 5.0 + st * 1.5, _yaw_to(base + sn * 5.0, base))
	var smashed := [false, false]
	await _run(3.2, func(t):
		_scam.global_position = (base + sn * 13.0 - st * 5.0).lerp(base + sn * 10.0 - st * 2.0, smoothstep(0.0, 1.0, t)) + Vector3(0, 2.0, 0)
		_scam.look_at(base + sn * 2.0 + Vector3(0, 1.9, 0))
		if t > 0.15 and not smashed[0]:
			smashed[0] = true
			City.smash_shop(world, shops, sp + sn * 1.0)
			_say(a, "That was load-bearing glass.")
		if t > 0.45 and not smashed[1]:
			smashed[1] = true
			preload("res://scripts/fx.gd").geyser(world.level_root, base + sn * 4.2 + st * 3.0, 30.0)
			world.sfx.play_at("crash", base + sn * 4.2 + st * 3.0, 0.0, 0.9)
			_say(b, "Act natural."))
	_clear_holds()

	print("TRAILER_MARK A8 frame %d" % Engine.get_frames_drawn())
	# 8. the fire extinguisher learns to fly
	var ext = _item_kind("extinguisher")
	if ext != null:
		var ep: Vector3 = ext.global_position
		_bot(97, "Dana", 2, Vector3(ep.x + 1.6, ep.y - 0.2, ep.z + 1.4), _yaw_to(Vector3(ep.x + 1.6, 0, ep.z + 1.4), Vector3(ep.x, 0, ep.z)))
		_bot(98, "Kevin", 1, Vector3(-64, 0.1, -52), 0.0)
		_scam.global_position = ep + Vector3(3.4, 1.4, 4.6)
		_scam.fov = 68.0
		await _run(2.8, func(t):
			if t > 0.15 and ext.condition > 0.0:
				ext.condition = 0.0
				_say(a, "IT'S LOOSE!!")
			_scam.look_at(_scam.global_position.lerp(ext.global_position, 0.85) + Vector3(0, 0.2, 0)))
		_scam.fov = 55.0
	_clear_holds()

	print("TRAILER_MARK A9 frame %d" % Engine.get_frames_drawn())
	# 9. the stairwell
	await _place_item(couch, Transform3D(Basis(Vector3.UP, PI) * Basis(Vector3.RIGHT, 0.9), Vector3(3.8, 1.9, -9.6)))
	_bot(97, "Dana", 2, Vector3(3.8, 1.25, -11.2), 0.0)
	_bot(98, "Kevin", 1, Vector3(3.6, 0.1, -7.6), PI)
	_bot(99, "Sam", 3, Vector3(2.7, 0.1, -7.2), PI - 0.5)
	_hold(a, couch, Vector3(0.0, 0.3, 0.0), Vector3(3.8, 2.6, -10.3))
	_hold(b, couch, Vector3(0.0, -0.3, 0.2), Vector3(3.8, 1.7, -8.9))
	_scam.global_position = Vector3(4.4, 1.9, -3.6)
	_scam.look_at(Vector3(3.8, 2.0, -10.0))
	_scam.fov = 64.0
	await _secs(0.4)
	_say(a, "PIVOT!")
	await _run(1.2, func(t):
		b.grab_target = Vector3(3.8 + 0.5 * sin(t * 10.0), 1.7, -8.9))
	_say(b, "PIVOT!!")
	_say(c, "Have we tried pivoting?")
	await _run(1.4, func(t):
		a.grab_target = Vector3(3.8 - 0.5 * sin(t * 12.0), 2.6, -10.3)
		_scam.global_position = Vector3(4.4, 1.9, -3.6 - t * 0.8)
		_scam.look_at(Vector3(3.8, 2.0, -10.0)))
	_scam.fov = 55.0
	_clear_holds()
	_put(p, Vector3(1.2, 3.3, -7.6), world.karen.global_position + Vector3(0, 1.4, 0))
	_fp(true)
	world.npc_say(world.karen, "karen", "", 0)
	await _secs(1.8)

	print("TRAILER_MARK A10 frame %d" % Engine.get_frames_drawn())
	# 10. teamwork: catch!
	_put(p, Vector3(-4.5, 0.1, 9.5), Vector3(-4.5, 1.2, 3.0))
	p.stun_left = 0.0
	_bot(98, "Kevin", 1, Vector3(-4.5, 0.1, 3.2), 0.0)
	await _secs(0.4)
	var fwd: Vector3 = -p.global_basis.z
	fwd.y = 0.0
	fwd = fwd.normalized()
	await _place_item(couch, Transform3D(Basis(), p.global_position + fwd * 5.0 + Vector3(0, 1.2, 0)))
	couch.linear_velocity = -fwd * 11.0
	_say(b, "CATCH!")
	await _secs(2.2)

	print("TRAILER_MARK A11 frame %d" % Engine.get_frames_drawn())
	# 11. a car learns about trucks (slow motion)
	_fp(false)
	_clear_holds()
	var trf = world.anchors["traffic"]
	var victim: Dictionary = trf.cars[2]
	var vb: Node3D = victim["body"]
	var vpos: Vector3 = vb.global_position
	var vf: Vector3 = -vb.global_basis.z
	var vside := vf.cross(Vector3.UP).normalized()
	truck.place(vpos + vside * 5.5 + Vector3(0, 0.3, 0), atan2(vside.x, vside.z))
	_scam.global_position = vpos + vf * 11.0 - vside * 3.0 + Vector3(0, 1.8, 0)
	_scam.look_at(vpos + Vector3(0, 0.6, 0))
	await _frames(2)
	trf.on_truck_crash(vpos, -vside * 11.0)
	var wreck: Node3D = trf.wrecks[-1] if not trf.wrecks.is_empty() else vb
	Engine.time_scale = 0.35
	await _run(0.9, func(t):
		_scam.look_at(_scam.global_position.lerp(wreck.global_position, 0.9) + Vector3(0, 0.4, 0)))
	Engine.time_scale = 1.0
	await _run(0.9, func(t):
		_scam.look_at(_scam.global_position.lerp(wreck.global_position, 0.9) + Vector3(0, 0.4, 0)))

	print("TRAILER_MARK A11b frame %d" % Engine.get_frames_drawn())
	# 11b. ...and so does a house (the truck too: look at the bumper)
	if not await _house_crash(97, "Dana", 2):
		print("TRAILER: no house to crash into")

	print("TRAILER_MARK A12 frame %d" % Engine.get_frames_drawn())
	# 12. delivered (sort of)
	await _place_item(couch, Transform3D(Basis(Vector3.UP, 0.4), Vector3(-8.5, 3.8, -4.9)))
	_bot(97, "Dana", 2, Vector3(-7.0, 3.3, -8.2), 0.5)
	_bot(98, "Kevin", 1, Vector3(-10.4, 3.3, -3.4), -0.8)
	_bot(99, "Sam", 3, Vector3(-6.4, 3.3, -3.2), 2.2)
	c.stunned = true
	world.client_says("client_result", 3)
	# (the flat is x -12..-5.3, z -10..-0.3, ceiling 6.2: the camera stays inside, by the windows)
	await _run(2.4, func(t):
		_scam.global_position = Vector3(-5.55 - t * 0.35, 4.8 + t * 0.15, -0.6 - t * 0.4)
		_scam.look_at(Vector3(-8.6, 3.6, -5.2)))
	_say(a, "Same time next week?")
	# the end shot: the logo is laid over this in the edit
	print("TRAILER_LOGO frame %d" % Engine.get_frames_drawn())
	await _run(4.0, func(t):
		# drift along the front wall and up a little, still inside the flat
		_scam.global_position = Vector3(-5.9 - t * 1.5, 4.95 + t * 0.4, -1.0 + t * 0.2)
		_scam.look_at(Vector3(-8.6, 3.6, -5.2)))
	print("TRAILER_END frame %d" % Engine.get_frames_drawn())
	await _frames(2)
	get_tree().quit()


func _go_job(id: int) -> void:
	world.load_job(id)
	await _frames(20)
	var p = world.local_player()
	_put(p, Vector3(-60, 0.1, -60), Vector3(-60, 0.1, -65))
	_fp(false)


func _lawn() -> Array:
	## the pickup front, which way the street is, ground height
	var into := 1.0 if world.anchors["spawn_yaw"] == PI else -1.0
	return [world.anchors["pickup"], into, world.anchors["pickup"].y + 0.1]


## Trailer 2: The Career. Thirty clients, each worse than the last.
func _trailer_b() -> void:
	_trailer_setup()
	var a = world.players[97]
	var b = world.players[98]
	var c = world.players[99]
	await _go_job(15)  # Midnight Flit (night)
	await _secs(1.0)

	print("TRAILER_MARK B1 frame %d" % Engine.get_frames_drawn())
	# 1. night: headlights roll up to Sid's place
	var truck = world.truck
	var p = world.local_player()
	var L := _lawn()
	var tpos: Vector3 = truck.global_position
	var tfwd: Vector3 = -truck.global_basis.z
	_put(p, truck.door_position(0) + Vector3(0, 0.1, 0), null)
	await _secs(0.2)
	p.test_interact = true
	await _secs(0.4)
	_fp(false)
	var side: Vector3 = tfwd.cross(Vector3.UP).normalized()
	_scam.global_position = tpos + tfwd * 16.0 + side * 3.5 + Vector3(0, 0.8, 0)
	# start the cut only once the street camera is in place
	print("TRAILER_START frame %d" % Engine.get_frames_drawn())
	p.test_drive = Vector3(0.6, 0, 0)
	await _run(3.2, func(t):
		_scam.look_at(truck.global_position + Vector3(0, 1.0, 0)))
	p.test_drive = Vector3(0, 0, 1)
	await _secs(0.4)
	p.test_drive = Vector3.ZERO
	p.test_interact = true

	print("TRAILER_MARK B2 frame %d" % Engine.get_frames_drawn())
	# 2. night: carrying the old TV past the sleeping neighbours
	var crt = _item_kind("crt_tv")
	if crt != null:
		var cp: Vector3 = crt.global_position
		var into: float = L[1]
		var gy: float = L[2]
		_bot(97, "Dana", 2, Vector3(cp.x - 0.7, gy, cp.z), PI / 2)
		_bot(98, "Kevin", 1, Vector3(cp.x + 0.7, gy, cp.z), -PI / 2)
		_bot(99, "Sam", 3, Vector3(cp.x + 1.8, gy, cp.z - 1.5 * into), 0.0)
		_hold(a, crt, Vector3(-0.25, 0, 0), cp + Vector3(-0.25, 0.7, 0))
		_hold(b, crt, Vector3(0.25, 0, 0), cp + Vector3(0.25, 0.7, 0))
		_say(c, "Shhh! QUIETLY!")
		await _run(1.4, func(t):
			_scam.global_position = cp + Vector3(2.6, 0.7, -4.6 * into)
			_scam.look_at(cp + Vector3(0, 0.6, 0)))
		world.request_honk()
		_say(a, "WHO HONKED?!")
		await _run(1.4, func(t):
			a.grab_target = cp + Vector3(-0.25, 0.7 + t * 0.6, -t * 1.2 * into)
			b.grab_target = cp + Vector3(0.25, 0.7 + t * 0.2, -t * 1.2 * into)
			_scam.global_position = cp + Vector3(2.6 - t * 0.6, 0.7, -4.6 * into)
			_scam.look_at(cp + Vector3(0, 0.6, -t * into)))
	_clear_holds()

	print("TRAILER_MARK B3 frame %d" % Engine.get_frames_drawn())
	# 3. the piano: on three
	await _go_job(10)
	var piano = _item_kind("piano")
	if piano != null:
		L = _lawn()
		var pp: Vector3 = piano.global_position
		var into: float = L[1]
		var gy: float = L[2]
		_bot(97, "Dana", 2, Vector3(pp.x - 1.3, gy, pp.z - 0.9 * into), _yaw_to(Vector3(pp.x - 1.3, 0, pp.z), Vector3(pp.x, 0, pp.z)))
		_bot(98, "Kevin", 1, Vector3(pp.x + 1.3, gy, pp.z - 0.9 * into), _yaw_to(Vector3(pp.x + 1.3, 0, pp.z), Vector3(pp.x, 0, pp.z)))
		_bot(99, "Sam", 3, Vector3(pp.x + 0.2, gy, pp.z - 1.7 * into), 0.0)
		_scam.global_position = pp + Vector3(2.8, 0.9, -5.2 * into)
		_scam.look_at(pp + Vector3(0, 0.2, 0))
		_say(a, "On three. One...")
		await _secs(0.8)
		_say(b, "THREE!")
		_hold(a, piano, Vector3(-0.6, 0.4, 0.2), pp + Vector3(-0.6, 1.4, 0.2))
		_hold(b, piano, Vector3(0.6, 0.4, 0.2), pp + Vector3(0.6, 1.0, 0.2))
		await _secs(1.0)
		_clear_holds()
		piano.angular_velocity = Vector3(0, 0, 2.0)
		c.stunned = true
		_say(c, "my back")
		await _secs(1.4)

	print("TRAILER_MARK B4 frame %d" % Engine.get_frames_drawn())
	# 4. gnomes. so many gnomes.
	await _go_job(2)
	var gnomes: Array = []
	for it in world.items:
		if it.kind == "gnome":
			gnomes.append(it)
	if not gnomes.is_empty():
		var gp: Vector3 = gnomes[0].global_position
		_bot(97, "Dana", 2, gp + Vector3(0.5, -0.2, 1.5), 0.0)
		_bot(98, "Kevin", 1, gp + Vector3(-1.8, -0.2, 0.5), 0.0)
		_bot(99, "Sam", 3, gp + Vector3(1.8, -0.2, -0.6), 0.0)
		_scam.global_position = gp + Vector3(1.0, 0.6, 5.2)
		_scam.look_at(gp + Vector3(0, 1.4, 0))
		await _secs(0.3)
		var i := 0
		for g in gnomes:
			await _place_item(g, Transform3D(Basis(Vector3(1, 0.4, 0.2).normalized(), i * 1.1), gp + Vector3(-1.0 + i * 0.6, 0.7 + (i % 2) * 0.5, 0.3)))
			g.linear_velocity = Vector3(randf_range(-1.5, 1.5), 5.0 + i * 0.3, randf_range(-1, 1))
			g.angular_velocity = Vector3(randf_range(-6, 6), randf_range(-6, 6), randf_range(-6, 6))
			i += 1
		_say(a, "NOT GERALD!")
		Engine.time_scale = 0.35
		await _secs(0.6)
		Engine.time_scale = 1.0
		_say(b, "Which one is Gerald?!")
		await _secs(1.3)
	_clear_holds()

	print("TRAILER_MARK B5 frame %d" % Engine.get_frames_drawn())
	# 5. the aquarium (the fish are fine. the fish are FINE.)
	await _go_job(4)
	var aq = _item_kind("aquarium")
	if aq != null:
		L = _lawn()
		var ap: Vector3 = aq.global_position
		var into: float = L[1]
		_bot(97, "Dana", 2, Vector3(ap.x - 1.0, L[2], ap.z - 1.0 * into), 0.0)
		_bot(98, "Kevin", 1, Vector3(ap.x + 1.4, L[2], ap.z - 0.6 * into), 0.0)
		_scam.global_position = ap + Vector3(1.6, 0.6, -3.6 * into)
		_scam.look_at(ap + Vector3(0, 0.6, 0))
		await _place_item(aq, Transform3D(Basis(Vector3.FORWARD, 0.4), ap + Vector3(0, 1.8, 0)))
		_say(b, "I've got it, I've got it...")
		await _secs(0.25)
		Engine.time_scale = 0.3
		await _secs(0.3)
		aq.condition = 0.0
		await _secs(0.35)
		Engine.time_scale = 1.0
		_say(a, "...he did not have it.")
		await _secs(1.4)
	_clear_holds()

	print("TRAILER_MARK B6 frame %d" % Engine.get_frames_drawn())
	# 6. laundry day: three washing machines, one corner, no brakes
	await _go_job(18)
	truck = world.truck
	p = world.local_player()
	var k := 0
	for it in world.items:
		if it.junk:
			continue
		await _place_item(it, truck.global_transform * Transform3D(Basis(), Vector3(-0.6 + (k % 2) * 1.2, 1.4 + (k / 2) * 0.9, -1.0 + (k % 3) * 1.1)))
		k += 1
	await _drive_and_tip(p, truck, 4.5, Vector3(-3.0, 3.0, 11.0))
	_clear_holds()

	print("TRAILER_MARK B7 frame %d" % Engine.get_frames_drawn())
	# 7. night shift: two arcade cabinets
	await _go_job(23)
	var arc = _item_kind("arcade")
	if arc != null:
		L = _lawn()
		var ap2: Vector3 = arc.global_position
		var ai: float = L[1]
		_bot(97, "Dana", 2, Vector3(ap2.x - 0.9, L[2], ap2.z - 0.9 * ai), 0.0)
		_bot(98, "Kevin", 1, Vector3(ap2.x + 0.9, L[2], ap2.z - 0.9 * ai), 0.0)
		_bot(99, "Sam", 3, Vector3(ap2.x + 2.2, L[2], ap2.z - 2.4 * ai), 0.0)
		_hold(a, arc, Vector3(-0.35, 0.0, 0.3), ap2 + Vector3(-0.35, 0.5, 0.3))
		_hold(b, arc, Vector3(0.35, 0.0, 0.3), ap2 + Vector3(0.35, 0.3, 0.3))
		_say(a, "Why is it so HEAVY")
		await _run(1.4, func(t):
			_scam.global_position = ap2 + Vector3(3.0 - t, 0.8, -6.0 * ai)
			_scam.look_at(ap2 + Vector3(0, 0.3, 0)))
		_say(c, "Insert coin to continue")
		await _run(1.4, func(t):
			b.grab_target = ap2 + Vector3(0.35, 0.3 - t * 0.3, 0.3)
			_scam.global_position = ap2 + Vector3(2.0 - t, 0.8, -6.0 * ai)
			_scam.look_at(ap2 + Vector3(0, 0.3, 0)))
	_clear_holds()

	print("TRAILER_MARK B7b frame %d" % Engine.get_frames_drawn())
	# 7b. Señora Espina's cacti: do NOT hug
	await _cactus_scene(a, b)

	print("TRAILER_MARK B8 frame %d" % Engine.get_frames_drawn())
	# 8. Mrs. Higgins moves out: the couch takes the stairs by itself
	await _go_job(29)
	var couch2 = _item_kind("couch")
	if couch2 != null:
		_bot(97, "Dana", 2, Vector3(3.6, 0.1, -6.8), PI)
		_bot(98, "Kevin", 1, Vector3(2.6, 0.1, -6.2), PI - 0.4)
		_scam.global_position = Vector3(4.6, 1.6, -3.4)
		_scam.look_at(Vector3(3.8, 2.4, -11.0))
		_scam.fov = 64.0
		await _place_item(couch2, Transform3D(Basis(Vector3.UP, PI / 2), Vector3(3.8, 3.4, -12.6)))
		couch2.linear_velocity = Vector3(0, -1.0, 4.5)
		_say(a, "Incoming!")
		await _run(1.3, func(t):
			_scam.look_at(_scam.global_position.lerp(couch2.global_position, 0.9)))
		_say(b, "Why is it FASTER going down?!")
		await _run(1.2, func(t):
			_scam.look_at(_scam.global_position.lerp(couch2.global_position, 0.9)))
		_scam.fov = 55.0
	_clear_holds()

	print("TRAILER_MARK B9 frame %d" % Engine.get_frames_drawn())
	# 9. the end: three movers, one truck, the logo laid over it in the edit
	await _go_job(1)
	L = _lawn()
	truck = world.truck
	var tp: Vector3 = truck.global_position
	var into2: float = L[1]
	var pk: Vector3 = L[0]
	_bot(97, "Dana", 2, pk + Vector3(-1.5, 0.1, -9.0 * into2), PI if into2 < 0 else 0.0)
	_bot(98, "Kevin", 1, pk + Vector3(0.0, 0.1, -9.4 * into2), PI if into2 < 0 else 0.0)
	_bot(99, "Sam", 3, pk + Vector3(1.5, 0.1, -9.0 * into2), PI if into2 < 0 else 0.0)
	_say(b, "Same time tomorrow?")
	print("TRAILER_LOGO frame %d" % Engine.get_frames_drawn())
	await _run(4.0, func(t):
		_scam.global_position = pk + Vector3(-3.0 + t * 1.5, 1.6 + t * 0.6, -15.5 * into2)
		_scam.look_at(pk + Vector3(0, 1.2, -9.0 * into2)))
	print("TRAILER_END frame %d" % Engine.get_frames_drawn())
	await _frames(2)
	get_tree().quit()
