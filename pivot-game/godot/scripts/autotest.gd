## Automated checks and screenshot tours. Not used in normal play.
##   --autotest            solo gameplay checks (headless)
##   --shots               screenshot tour (needs a display / xvfb), files go to $PIVOT_SHOTS_DIR
##   --trailer, --trailer2, --trailer3   scripted trailers; record them with --write-movie (see tools/make_trailer.sh)
##   --host --net-test     network check, host side
##   --join IP --net-test  network check, client side
##     PIVOT_NET=town (all of them) with --freeroam on the host and two guests, the second one
##     PIVOT_NET_LATE=1 and started half a minute later: does everybody see the same town?
extends Node

const Skins = preload("res://scripts/skins.gd")
const Art = preload("res://scripts/art.gd")
const City = preload("res://scripts/city.gd")
const Smash = preload("res://scripts/smash.gd")
const Planes = preload("res://scripts/planes.gd")
const Cars = preload("res://scripts/cars.gd")
const Shells = preload("res://scripts/shells.gd")

## Somewhere flat and empty to try machines out: Palm's runway.
const YARD := Vector3(-330.0, 0.15, -640.0)

var world: Node
var _failed := false


func _ready() -> void:
	_quick = OS.get_environment("PIVOT_QUICK") != ""
	print("TEST ready %d ms, %d frames drawn" % [Time.get_ticks_msec(), Engine.get_frames_drawn()])
	await _frames(20)
	if Net.has_arg("--trailer") or Net.has_arg("--trailer2") or Net.has_arg("--trailer3"):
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
		if OS.get_environment("PIVOT_NET") == "town":
			if multiplayer.is_server():
				await _town_host()
			else:
				await _town_guest()
		elif OS.get_environment("PIVOT_NET") == "fly":
			if multiplayer.is_server():
				await _fly_host()
			else:
				await _fly_guest()
		elif OS.get_environment("PIVOT_NET") == "rail":
			if multiplayer.is_server():
				await _rail_host()
			else:
				await _rail_guest()
		elif OS.get_environment("PIVOT_NET") == "freight":
			if multiplayer.is_server():
				await _freight_host()
			else:
				await _freight_guest()
		elif OS.get_environment("PIVOT_NET") == "picks":
			if multiplayer.is_server():
				await _picks_host()
			else:
				await _picks_guest()
		elif OS.get_environment("PIVOT_NET") == "fish":
			if multiplayer.is_server():
				await _fish_host()
			else:
				await _fish_guest()
		elif OS.get_environment("PIVOT_NET") == "race":
			if multiplayer.is_server():
				await _race_host()
			else:
				await _race_guest()
		elif OS.get_environment("PIVOT_NET") == "boat":
			if multiplayer.is_server():
				await _boat_host()
			else:
				await _boat_guest()
		elif OS.get_environment("PIVOT_NET") == "favour":
			if multiplayer.is_server():
				await _favour_host()
			else:
				await _favour_guest()
		elif OS.get_environment("PIVOT_NET") == "spade":
			if multiplayer.is_server():
				await _spade_host()
			else:
				await _spade_guest()
		elif OS.get_environment("PIVOT_NET") == "guns":
			if multiplayer.is_server():
				await _guns_host()
			else:
				await _guns_guest()
		elif OS.get_environment("PIVOT_NET") == "horn":
			if multiplayer.is_server():
				await _horn_host()
			else:
				await _horn_guest()
		elif OS.get_environment("PIVOT_NET") == "garage":
			if multiplayer.is_server():
				await _garage_host()
			else:
				await _garage_guest()
		elif multiplayer.is_server():
			await _net_host()
		else:
			await _net_client()
	else:
		await _solo()


func _frames(n: int) -> void:
	if _quick:
		_blind(true)
	for i in n:
		await get_tree().physics_frame
	if _quick:
		_blind(false)


## (posed pictures: nothing gets drawn while the scene plays on its way to one: PIVOT_QUICK=1)
var _quick := false

func _blind(on: bool) -> void:
	RenderingServer.render_loop_enabled = not on
	get_viewport().disable_3d = on      # (the switch above doesn't always do it)


func _secs(s: float) -> void:
	await _frames(int(s * 60.0))


## Real seconds, for waiting on the other game over the network: headless, nothing holds the
## frame rate down, so 60 frames can go by long before a reply arrives.
func _rsecs(s: float) -> void:
	await get_tree().create_timer(s, true, false, true).timeout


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
	if Net.has_arg("--trips"):
		await _trip_tests()
		_done()
		return
	if world.free_roam:
		await _free_roam_tests()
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
	# by the driver's door on the ground, not dropped back through the cab into the cargo box
	await _secs(1.0)
	var out_l: Vector3 = truck.global_transform.affine_inverse() * p.global_position
	_check("gets out by the driver's door, outside", absf(out_l.x) > 1.3 and out_l.z < -1.5 and out_l.y < 0.9
		and not truck.local_cargo_point(p.global_position + Vector3(0, 0.3, 0)), "local %s" % str(out_l.snapped(Vector3.ONE * 0.1)))
	await _secs(1.2)
	_check("ramp opens when parked", truck.ramp_open, "speed %.2f" % truck.speed)
	# tip it over on purpose
	truck.global_transform = Transform3D(Basis(Vector3.FORWARD, 1.7) * truck.global_basis, truck.global_position + Vector3(0, 1.5, 0))
	await _secs(2.5)
	# it may roll on over onto its roof first: give it time to come to rest
	for i in 40:
		if truck.flipped and truck.linear_velocity.length() < 0.3:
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
		if i % 20 == 0 and world.anchors.get("traffic") != null:
			# (nobody else in the street, or it's a crash that's being tested)
			world.anchors["traffic"].clear(truck.global_position + Vector3(30, 0, 0), 60.0)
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
	var ped_w = null
	for w in world.anchors["people"].walkers:
		if w.path and not w.fresh and (ped_w == null or w.at.distance_to(truck.global_position) < ped_w.at.distance_to(truck.global_position)):
			ped_w = w
	var ped0: Vector3 = ped_w.at if ped_w != null else Vector3.ZERO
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
	_check("pedestrians walk the sidewalks", ppl.walkers.size() > 20 and ped_w != null and ped_w.at.distance_to(ped0) > 3.0, "%d people" % ppl.walkers.size())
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
	var victim = trf.cars[0]
	var vpos: Vector3 = victim["body"].global_position
	_ram(victim, Vector3(9.0, 0, 0))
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
	var post := -1
	for i in Smash.items.size():
		if String(Smash.items[i]["kind"]) == "street_lamp":
			post = i
			break
	_check("there's a lamp post to hit", post >= 0)
	if post >= 0:
		var pole: Node3D = Smash.items[post]["node"]
		var up0: Vector3 = pole.global_basis.y
		world._event_all("lean", [post, Vector3(-1, 0, 0), 7.0, 5])
		await _secs(0.8)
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
	var wk = null
	for w in ppl2.walkers:
		if not w.fresh and w.state == 0 and (wk == null or w.at.distance_to(p.global_position) < wk.at.distance_to(p.global_position)):
			wk = w
	if wk != null:
		ppl2.on_honk(wk.at)
	_check("walkers jump at a honk", wk != null and wk.hop >= 0.0)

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
		var low := INF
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
		var tkind: String = job.get("transport", "truck")
		if tkind == "truck":
			_check("job %d truck parks by the pickup" % id, world.truck.global_position.distance_to(pk) < 36.0 and world.truck.is_upright(), "%.1f m" % world.truck.global_position.distance_to(pk))
		else:
			var dock: Vector3 = world.anchors["truck_pos"]
			var vd: float = world.truck.global_position.distance_to(dock)
			_check("job %d: the %s waits at its dock" % [id, tkind], world.truck.kind == tkind and vd < 3.0 and world.truck.is_upright(),
				"%s, %.1f m from the dock, pickup %.0f m away, drop-off %.0f m from where it lands" % [world.truck.kind, vd, pk.distance_to(dock),
				(world.anchors["dropoff"] as Vector3).distance_to(world.anchors["arrive"])])
			await _vehicle_trip(id, tkind)
		# carry everything to the drop-off by magic
		var put := PackedInt32Array()
		put.resize(world.stops.size())
		for it in world.items:
			if it.junk:
				continue
			var s: Dictionary = world.stops[it.stop]
			var k := put[it.stop]
			put[it.stop] += 1
			var drop: Vector3 = s["at"]
			var turn := Basis((s["xf"] as Transform3D).basis)
			var off := Vector3((k % 3 - 1) * 1.3, 0.0, (k / 3 - 1) * 1.2)
			if s["rect"].size == Vector3.ZERO:
				drop = Vector3(-8.5, world.Level.APT_MIN.y + 0.1, -5.0)
			else:
				var cols := maxi(3, int(s["rect"].size.x / 1.6))
				off = Vector3((k % cols - (cols - 1) * 0.5) * 1.5, 0.0, (k / cols - 1) * 1.1)
			var at := drop + turn * off
			if s["xf"] != Transform3D():
				at.y = world._floor_y(at)
			await _place_item(it, Transform3D(turn, at + Vector3(0, it.half_extents.y + 0.3, 0)))
		var done := 0
		for t in 8:
			await _secs(1.0)
			if not world.results.is_empty():
				break
		for it in world.items:
			if not it.junk and world.is_delivered(it):
				done += 1
		_check("job %d pays out when it's all delivered" % id, not world.results.is_empty() and world.results["state"] == world.State.WON,
			"%d/%d in zone, results %s%s" % [done, real, str(world.results.get("total", "-")), "" if done == real else " " + str(world.items.filter(func(i) -> bool: return not i.junk and not world.is_delivered(i)).map(func(i) -> String: return "%s %s cond %d" % [i.kind, ((world.stops[i.stop]["xf"] as Transform3D).affine_inverse() * i.global_position).snapped(Vector3.ONE * 0.1), i.condition]))])
	world.load_job(0)
	await _frames(30)


## A boat (train, plane) job: hop in, open the throttle, it gets going, brake, hop out.
func _vehicle_trip(id: int, tkind: String) -> void:
	var v = world.truck
	var p = world.local_player()
	_put(p, v.door_position(0) + Vector3(0, 0.1, 0), null)
	await _secs(0.4)
	p.test_interact = true
	await _secs(0.4)
	_check("job %d: into the %s's driver seat" % [id, tkind], v.driver() == p.peer_id, "seats %s" % str(v.seats))
	var t0: Vector3 = v.global_position
	p.test_drive = Vector3(1, 0, 0)
	await _secs(4.0)
	var moved: float = v.global_position.distance_to(t0)
	var top: float = v.speed
	p.test_drive = Vector3(-1, 0, 1)
	await _secs(3.0)
	p.test_drive = Vector3.ZERO
	await _secs(0.5)
	_check("job %d: the %s gets going" % [id, tkind], moved > 4.0 and v.is_upright(), "%.1f m in 4 s, %.1f m/s, then %.1f m/s" % [moved, top, v.speed])
	p.test_interact = true
	await _secs(0.4)
	_check("job %d: and out of the %s again" % [id, tkind], v.driver() == 0, "seats %s, can exit %s" % [str(v.seats), str(v.can_exit())])
	if v.driver() != 0:
		world._do_interact(p.peer_id)
	v.place(world.anchors["truck_pos"], world.anchors["truck_yaw"])
	await _secs(1.0)


# ---------------------------------------------------------------- trips

## --trips: a bot takes the boat, the train and the plane where they're going, the way a
## player would (with the keys), and they must get there, stop and open up.
func _trip_tests() -> void:
	var which := OS.get_environment("PIVOT_TRIPS")
	if which == "" or "ship" in which:
		await _trip_ship()
	if which == "" or "train" in which:
		await _trip_train()
	if which == "" or "plane" in which:
		await _trip_plane()
	if which == "" or "airstart" in which:
		await _trip_airstart()
	world.load_job(0)
	await _frames(30)


## A plane put up in the air (trailer and look shots do it) flies on: it doesn't drop out of
## the sky or get put back at its gate.
func _trip_airstart() -> void:
	var v = await _pilot_in(39)
	var p = world.local_player()
	_check("in the plane's seat", v.seat_of(p.peer_id) == 0)
	v.place(Vector3(-330.0, 45.0, -150.0), 0.0)
	v.launch(Vector3(0, 0, -38.0))
	for k in 6:
		await _secs(0.5)
		print("  airstart t=%.1f pos=%s v=%s alt=%.1f air=%.2f" % [0.5 * (k + 1), str(v.global_position), str(v.linear_velocity), v.altitude, v.air_k])
	_check("a plane started in the air keeps flying", v.global_position.y > 35.0 and v.global_position.z < -200.0, str(v.global_position))
	p.test_drive = Vector3.ZERO
	# the approach to Palm Isle's strip is clear (nothing sticks up out of the water or the beach)
	var space: PhysicsDirectSpaceState3D = v.get_world_3d().direct_space_state
	var bumps: Array = []
	for zi in 50:
		for xi in 5:
			var at := Vector3(-334.0 + xi * 2.0, 30.0, -470.0 - zi * 2.0)
			var q := PhysicsRayQueryParameters3D.create(at, at - Vector3(0, 40.0, 0), 1)
			q.exclude = [v.get_rid()]
			var hit := space.intersect_ray(q)
			if not hit.is_empty() and float(hit["position"].y) > 0.6:
				bumps.append("%s at %s" % [str(hit["collider"].name) if hit["collider"] != null else "?", str(hit["position"])])
	print("  approach bumps: %d %s" % [bumps.size(), str(bumps.slice(0, 8))])
	_check("nothing sticks up on the approach to Palm Isle", bumps.is_empty(), str(bumps.slice(0, 4)))
	# a low pass over the beach: the invisible sea walls (they keep trucks out of the water)
	# don't stop a plane, or catch its wheels
	v.place(Vector3(-330.0, 3.0, -480.0), 0.0)
	v.linear_velocity = Vector3(0, 0, -30.0)
	v.power = 0.6
	v.air_k = 1.0
	var touched := 0
	for k in 60:
		await _frames(1)
		if v._grounded > 0 and v.global_position.z > -515.0:
			touched += 1
	_check("a low pass over the beach goes through the sea wall", v.global_position.z < -505.0 and v.speed > 20.0 and touched == 0,
		"at %s, %.1f m/s, wheels touched %d frames" % [str(v.global_position), v.speed, touched])


func _pilot_in(job_id: int):
	world.load_job(job_id)
	await _frames(30)
	await _secs(1.0)
	var v = world.truck
	var p = world.local_player()
	_put(p, v.door_position(0) + Vector3(0, 0.1, 0), null)
	await _secs(0.4)
	p.test_interact = true
	await _secs(0.5)
	return v


## Steering towards `target`: + is right.
func _steer_to(v, target: Vector3, k: float = 2.0) -> float:
	var d: Vector3 = target - v.global_position
	var f: Vector3 = -v.global_basis.z
	var e := wrapf(atan2(-d.x, -d.z) - atan2(-f.x, -f.z), -PI, PI)
	return clampf(-e * k, -1.0, 1.0)


func _hop_out(v) -> void:
	var p = world.local_player()
	p.test_drive = Vector3.ZERO
	p.test_interact = true
	await _secs(0.5)
	if v.driver() != 0:
		world._do_interact(p.peer_id)
	await _secs(2.5)


func _trip_ship() -> void:
	var v = await _pilot_in(37)
	var p = world.local_player()
	var dest: Vector3 = world.anchors["arrive"]
	var fwd := Basis(Vector3.UP, float(world.anchors["transport"]["cove"]["yaw"])) * Vector3.FORWARD
	var route := [v.global_position + Vector3(-30, 0, 50), Vector3(dest.x - 60.0, 0, dest.z - 60.0), dest - fwd * 45.0, dest - fwd * 16.0]
	var t := 0.0
	var wp := 0
	var t0: float = world.time
	while t < 300.0:
		var target: Vector3 = route[wp]
		var flat := Vector2(target.x - v.global_position.x, target.z - v.global_position.z).length()
		var last := wp == route.size() - 1
		if flat < (5.0 if last else 14.0):
			if last:
				break
			wp += 1
			continue
		var v_want := 10.0 if wp < 2 else (5.0 if wp == 2 else 2.5)
		p.test_drive = Vector3(clampf((v_want - v.speed) * 0.6, -1.0, 1.0), _steer_to(v, target, 2.2), 0)
		await _frames(6)
		t += 0.1
		if is_equal_approx(fmod(t, 10.0), 0.0) or fmod(t, 10.0) < 0.1:
			print("  ship t=%.0f wp=%d at %s speed %.1f" % [t, wp, str(v.global_position.round()), v.speed])
	print("  ship: %.0f s to the approach, %.1f m out" % [world.time - t0, v.global_position.distance_to(dest)])
	# hands off the wheel: the docking assist brings her alongside
	p.test_drive = Vector3.ZERO
	var tw := 0.0
	while tw < 25.0 and not v.docked:
		await _secs(0.5)
		tw += 0.5
	var off: float = Vector2(v.global_position.x - dest.x, v.global_position.z - dest.z).length()
	_check("ship: sails Pier 9 -> Clamshell Cove and docks by itself", v.docked and off < 2.0,
		"docked %s after %.1f s hands-off, %.1f m from the berth, %.0f s in all" % [str(v.docked), tw, off, world.time - t0])
	await _hop_out(v)
	var tip: Vector3 = v.global_transform * (v.ramp_frame * Transform3D(Basis(Vector3.RIGHT, v.ramp_angle), Vector3.ZERO) * Vector3(0, 0, v.ramp_size.y))
	_check("ship: its ramp comes down onto the quay", v.ramp_open and tip.y > -0.4 and tip.y < 0.5 and v.docked,
		"ramp %.0f deg, tip at %s" % [rad_to_deg(v.ramp_angle), str(tip)])


func _trip_train() -> void:
	var v = await _pilot_in(38)
	var p = world.local_player()
	var dest: Vector3 = world.anchors["arrive"]
	var t := 0.0
	var t0: float = world.time
	var dirx := signf((-v.global_basis.z).x)
	while t < 120.0:
		var togo: float = (dest.x - v.global_position.x) * dirx
		if togo < 0.6 and absf(v.speed) < 0.3:
			break
		var v_want := clampf(sqrt(maxf(0.0, 2.0 * 2.0 * togo)), 0.0, 18.0)
		p.test_drive = Vector3(clampf((v_want - v.speed) * 0.8, -1.0, 1.0), 0, 0)
		await _frames(6)
		t += 0.1
	print("  train: %.0f s, stopped %.1f m from the mark, crashes %d" % [world.time - t0, v.global_position.distance_to(dest), v.crashes])
	await _hop_out(v)
	var off: float = v.global_position.distance_to(dest)
	var tip: Vector3 = v.global_transform * (v.ramp_frame * Transform3D(Basis(Vector3.RIGHT, v.ramp_angle), Vector3.ZERO) * Vector3(0, 0, v.ramp_size.y))
	_check("train: runs Pivot Central -> Crate Island and stops at the platform", off < 3.0 and v.crashes == 0, "%.1f m off, %.0f s" % [off, world.time - t0])
	_check("train: the door opens onto the platform", v.ramp_open and absf(tip.y - 1.45) < 0.2, "step %.0f deg, its edge at %s" % [rad_to_deg(v.ramp_angle), str(tip)])


## A plane flown by somebody who knows the keys (one step of it): `turn` is A and D, `vy` how fast it should climb
## (m/s), `lever` where the throttle should be.
func _fly_it(v, p, turn: float, vy: float, lever: float, brake := 0.0) -> void:
	if v.air_k < 0.5 and v.altitude < 1.5:
		p.test_drive = Vector3(lever, turn, brake)
		p.test_yaw = 0.0
		p.test_lift = 1.0 if lever > 0.5 and v.speed > v.v_fly * 0.9 and v.global_basis.z.y > -0.2 else 0.0
		return
	var off: float = vy - v.linear_velocity.y
	p.test_drive = Vector3(clampf((lever - v.lever) * 6.0, -1.0, 1.0) if absf(lever - v.lever) > 0.03 or lever < 0.0 else 0.0, 0.0, brake)
	p.test_yaw = turn if absf(turn) > 0.06 else 0.0
	p.test_lift = clampf(off * 0.12, -1.0, 1.0) if absf(off) > 1.2 else 0.0


func _hands_off(p) -> void:
	p.test_drive = Vector3.ZERO
	p.test_yaw = 0.0
	p.test_lift = 0.0


func _trip_plane() -> void:
	var v = await _pilot_in(39)
	var p = world.local_player()
	var rx := -330.0
	var t := 0.0
	var t0: float = world.time
	var phase := "taxi"
	var top_alt := 0.0
	var touch := Vector3.INF
	var hard := 0.0
	while t < 200.0:
		var pos: Vector3 = v.global_position
		match phase:
			"taxi":
				# out along the taxiway and onto the runway, nose south
				var tgt := Vector3(rx + 2.0, 0, 92.0)
				_fly_it(v, p, _steer_to(v, tgt, 2.5), 0.0, clampf((5.0 - v.speed) * 0.5, -1.0, 1.0))
				if Vector2(pos.x - tgt.x, pos.z - tgt.z).length() < 6.0:
					phase = "roll"
			"roll", "climb":
				_fly_it(v, p, _steer_to(v, Vector3(rx, 0, pos.z - 80.0), 1.6), 6.0, 1.0)
				if v.altitude > 22.0:
					phase = "cruise"
			"cruise":
				_fly_it(v, p, _steer_to(v, Vector3(rx, 0, pos.z - 120.0), 1.2), 0.0, 0.6)
				# start down so as to touch down just past the start of Palm Isle's strip
				if pos.z < -560.0 + v.altitude * 5.5 + 60.0:
					phase = "descend"
			"descend":
				# (S held, and a hand on the rudder)
				p.test_drive = Vector3(-1.0, 0.0, 0.0)
				p.test_lift = 0.0
				p.test_yaw = _steer_to(v, Vector3(rx, 0, pos.z - 120.0), 1.2)
				if v.altitude > 0.5:
					hard = v.linear_velocity.y
				if v.air_k < 0.1 and v.altitude < 0.6:
					phase = "brake"
					touch = pos
			"brake":
				_fly_it(v, p, _steer_to(v, Vector3(rx, 0, pos.z - 60.0), 1.5), 0.0, -1.0, 1.0)
				if absf(v.speed) < 0.4:
					break
		top_alt = maxf(top_alt, v.altitude)
		await _frames(6)
		t += 0.1
		if fmod(t, 5.0) < 0.1 or phase == "descend" and fmod(t, 0.5) < 0.1:
			print("  plane t=%.1f %s at %s speed %.1f alt %.1f vy %.1f air %.2f" % [t, phase, str(pos.round()), v.speed, v.altitude, v.linear_velocity.y, v.air_k])
	var pos2: Vector3 = v.global_position
	_hands_off(p)
	print("  plane: %.0f s, top %.0f m, touched down at %s with %.1f m/s, stopped at %s, crashes %d" % [world.time - t0, top_alt, str(touch), hard, str(pos2.round()), v.crashes])
	_check("plane: takes off, flies to Palm Isle and lands on the strip", phase == "brake" and touch.z < -520.0 and pos2.z > -890.0 and pos2.y > -0.5 and v.is_upright() and top_alt > 15.0,
		"phase %s, top %.0f m, touched %s, stopped %s" % [phase, top_alt, str(touch), str(pos2)])
	# taxi in to the apron, hop out, ramp down
	var gate: Vector3 = world.anchors["arrive"]
	t = 0.0
	while t < 60.0:
		var pos: Vector3 = v.global_position
		if Vector2(pos.x - gate.x, pos.z - gate.z).length() < 5.0:
			break
		p.test_drive = Vector3(clampf((4.0 - v.speed) * 0.5, -1.0, 1.0), _steer_to(v, gate, 2.5), 0)
		await _frames(6)
		t += 0.1
	await _hop_out(v)
	_check("plane: taxis to the apron and opens up", v.global_position.distance_to(gate) < 45.0 and v.ramp_open, "%.1f m from the gate" % v.global_position.distance_to(gate))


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
		await _rsecs(0.5)
		t += 0.5
	_check("host sees the client join", world.players.size() == 2, "%d players" % world.players.size())
	if OS.get_environment("PIVOT_NET") == "leave":   # the host goes home: the friend must get the menu back
		await _rsecs(4.0)
		_done()
		return
	var couch = world.items[0]
	var c0: Vector3 = couch.global_position
	var grabbed := false
	var shouted := false
	t = 0.0
	while t < 20.0 and not shouted:
		await _rsecs(0.1)
		t += 0.1
		for id in world.players.keys():
			if id == 1:
				continue
			if world.players[id].grab_item == couch.item_id:
				grabbed = true
			if world._stats_for(id)["shouts"] > 0:
				shouted = true
	var seen := ""
	for id in world.players.keys():
		if id != 1:
			seen += "client %d holds %d at %s; " % [id, world.players[id].grab_item, str(world.players[id].net_pos.snapped(Vector3.ONE * 0.1))]
	_check("host sees the client grab the couch", grabbed, "%scouch is %d" % [seen, couch.item_id])
	_check("host simulates the drag", couch.global_position.distance_to(c0) > 0.8, "moved %.2f m" % couch.global_position.distance_to(c0))
	_check("host hears the client whistle", shouted)
	# the client takes the wheel
	var truck = world.truck
	t = 0.0
	while truck.driver() == 0 and t < 15.0:
		await _rsecs(0.2)
		t += 0.2
	_check("client gets into the driver seat", truck.driver() != 0 and truck.driver() != 1, "seats %s" % str(truck.seats))
	var tp: Vector3 = truck.global_position
	t = 0.0
	while truck.global_position.distance_to(tp) < 4.0 and t < 15.0:
		await _rsecs(0.2)
		t += 0.2
	_check("host simulates the client driving", truck.global_position.distance_to(tp) >= 4.0, "moved %.1f m" % truck.global_position.distance_to(tp))
	await _rsecs(3.0)
	_done()


func _net_client() -> void:
	var t := 0.0
	while is_instance_valid(world) and (world.local_player() == null or world.players.size() < 2) and t < 15.0:
		await _rsecs(0.5)
		t += 0.5
	if not is_instance_valid(world):
		_check("client stays in the game", false, "the host dropped us")
		_done()
		return
	_check("client spawned with the host", world.players.size() == 2, "%d players" % world.players.size())
	var p = world.local_player()
	if p == null:
		_done()
		return
	var couch = world.items[0]
	await _rsecs(1.0)
	# stand on the street side (the host lerps our body over, and it must not sweep through the couch)
	_put(p, couch.global_position + Vector3(0, -0.35, -1.5), couch.global_position)
	await _rsecs(0.5)
	p.test_grab = true
	await _rsecs(0.5)
	var hit: Dictionary = p._raycast()
	_check("client grabs the couch", p.grab_item == couch.item_id, "me %s couch %s ray %s" % [str(p.global_position.snapped(Vector3.ONE * 0.1)), str(couch.global_position.snapped(Vector3.ONE * 0.1)), str(hit.get("position")) + " " + str(hit.get("collider").global_position if hit.has("collider") else "")])
	var c0: Vector3 = couch.global_position
	p.test_look_at = null
	p.test_move = Vector2(0, 1)  # back away, dragging it
	await _rsecs(2.0)
	p.test_move = Vector2.ZERO
	_check("client sees the couch dragged", couch.global_position.distance_to(c0) > 0.8, "moved %.2f m" % couch.global_position.distance_to(c0))
	p.test_grab = false
	world.request_shout()
	await _rsecs(1.5)
	# drive the truck (the host simulates it, we just send the pedals)
	var truck = world.truck
	_put(p, truck.door_position(0) + Vector3(0, 0.1, 0), null)
	await _rsecs(0.5)
	p.test_interact = true
	await _rsecs(1.0)
	_check("client sits in the driver seat", p.seat == 0, "seat %d" % p.seat)
	var tp: Vector3 = truck.global_position
	p.test_drive = Vector3(1, 0, 0)
	await _rsecs(2.5)
	p.test_drive = Vector3(-1, 0, 0)
	await _rsecs(1.5)
	p.test_drive = Vector3.ZERO
	_check("client sees the truck move", truck.global_position.distance_to(tp) > 4.0, "moved %.1f m" % truck.global_position.distance_to(tp))
	_check("client camera rides along", p.global_position.distance_to(truck.seat_transform(0).origin) < 2.0)
	await _rsecs(1.0)
	_done()


# ---------------------------------------------------------------- network: the same town for all

var _reports: Dictionary = {}     # host: peer -> the town as they see it
var _phase := ""                  # guest: what the host wants us to do now


@rpc("authority", "reliable")
func _t_phase(ph: String) -> void:
	_phase = ph


@rpc("any_peer", "reliable")
func _t_report(r: Dictionary) -> void:
	_reports[multiplayer.get_remote_sender_id()] = r


## The town as this computer has it: what's down, the holes, the wrecks and the shoved cars, and
## where the traffic is around `at`.
func _town_report(at: Vector3) -> Dictionary:
	var down: Array = []
	for i in Smash.items.size():
		if Smash.items[i]["broken"]:
			down.append(i)
	var tr = world.anchors["traffic"]
	var cars := {}
	var notes := {}
	for c in tr.cars:
		var p: Vector3 = (c["body"] as Node3D).global_position
		if p.distance_to(at) < 110.0:
			cars[int(c["id"])] = p
			notes[int(c["id"])] = "%s %.1f m/s%s, %.2f m to catch up" % [c.kind, c.v, " held" if c.held else "", c.ds]
	var bodies := {}
	for no in world.street._bodies:
		var b = world.street._bodies[no]
		if is_instance_valid(b) and (no >= 1000 or b.has_meta("shoved") or (b as Node3D).global_position.distance_to(at) < 30.0):
			bodies[no] = b.global_position
			notes["b%d" % no] = "%s %s" % [str(b.get("kind")), str((b as Node3D).global_rotation.snapped(Vector3.ONE * 0.01))]
	var fleet: Array = []
	for v in world.vehicles:
		fleet.append([v.kind, v.global_position, v.global_basis.get_rotation_quaternion()] if v != null else [])
	var npcs: Array = []
	for n in world.npcs:
		npcs.append([n.global_position, n.global_basis.get_rotation_quaternion()])
	var panes := 0
	for fit in world.anchors["walkup"].fits:
		panes += 1 if fit.has("smashed") else 0
	return {"down": down, "holes": _cuts(), "cars": cars, "traffic": tr.cars.size(), "bodies": bodies, "fleet": fleet,
		"panes": panes, "notes": notes, "npcs": npcs, "time": world.time, "job": -1 if world.free_roam else world.job_id, "items": world.items.size(),
		"dents": world.truck.dents, "players": world.players.size(), "smashable": Smash.items.size()}


## Everybody reports; the host compares.
func _compare(label: String, at: Vector3, guests: Array) -> void:
	_reports.clear()
	for g in guests:
		_t_phase.rpc_id(g, "report %s" % var_to_str(at))
	var mine := _town_report(at)
	var t := 0.0
	while _reports.size() < guests.size() and t < 8.0:
		await _rsecs(0.1)
		t += 0.1
	for g in guests:
		if not _reports.has(g):
			_check("%s: guest %d answers" % [label, guests.find(g) + 1], false)
			continue
		var r: Dictionary = _reports[g]
		var who := "%s, guest %d" % [label, guests.find(g) + 1]
		_check(who + ": the same things are down", r["down"] == mine["down"], "%d, host %d (of %d / %d)" % [r["down"].size(), mine["down"].size(), r["smashable"], mine["smashable"]])
		_check(who + ": the same holes and windows", r["holes"] == mine["holes"] and r["panes"] == mine["panes"], "%d + %d, host %d + %d" % [r["holes"], r["panes"], mine["holes"], mine["panes"]])
		_check(who + ": the same traffic", r["traffic"] == mine["traffic"], "%d cars, host %d" % [r["traffic"], mine["traffic"]])
		var worst := 0.0
		var n := 0
		var said := ""
		for id in mine["cars"]:
			if r["cars"].has(id):
				n += 1
				var cd: float = (r["cars"][id] as Vector3).distance_to(mine["cars"][id])
				if cd > worst:
					worst = cd
					said = "%s, host %s" % [r["notes"].get(id), mine["notes"].get(id)]
		_check(who + ": its cars are where the host's are", (n > 0 or mine["cars"].is_empty()) and worst < 2.0, "%d nearby, worst %.2f m (%s), clock %.2f s off" % [n, worst, said, mine["time"] - r["time"]])
		worst = 0.0
		said = ""
		n = 0
		var lost := 0
		for no in mine["bodies"]:
			if not r["bodies"].has(no):
				if no >= 1000:
					lost += 1
					print("  LOST %d: %s at %s; still here %s; %s; there: %s" % [no, mine["notes"].get("b%d" % no), str(mine["bodies"][no]), world.street.body_no(no) != null, "in the log: %s" % str(world.street._log.filter(func(e): return e[1] is Array and not e[1].is_empty() and (e[1][0] is int and e[1][0] == no - 1000 or e[1][0] is int and e[1][0] == no)).map(func(e): return e[0])), str(r["bodies"].keys())])
				continue
			n += 1
			var cd: float = (r["bodies"][no] as Vector3).distance_to(mine["bodies"][no])
			if cd > worst:
				worst = cd
				said = "%d %s %s, host %s %s" % [no, r["notes"].get("b%d" % no), str(r["bodies"][no]), mine["notes"].get("b%d" % no), str(mine["bodies"][no])]
		_check(who + ": shoved and wrecked cars too", lost == 0 and worst < 0.6, "%d cars, worst %.2f m (%s), %d wrecks missing" % [n, worst, said, lost])
		var ok: bool = r["fleet"].size() == mine["fleet"].size()
		var which := ""
		worst = 0.0
		for i in mine["fleet"].size():
			if ok and mine["fleet"][i].size() > 0:
				ok = r["fleet"][i].size() > 0 and r["fleet"][i][0] == mine["fleet"][i][0]
				if ok:
					var fd: float = (r["fleet"][i][1] as Vector3).distance_to(mine["fleet"][i][1])
					fd += (r["fleet"][i][2] as Quaternion).angle_to(mine["fleet"][i][2]) * 3.0   # (askew counts too)
					if fd > worst:
						worst = fd
						which = "%s at %s, host %s" % [mine["fleet"][i][0], str(r["fleet"][i][1]), str(mine["fleet"][i][1])]
		_check(who + ": the same vehicles in the same places", ok and worst < 1.0, "%d, worst %.2f m %s" % [r["fleet"].size(), worst, which])
		worst = 0.0
		which = ""
		for i in mini(mine["npcs"].size(), r["npcs"].size()):
			# (they walk about, and the reports are a tenth of a second apart)
			var nd: float = (r["npcs"][i][0] as Vector3).distance_to(mine["npcs"][i][0]) + (r["npcs"][i][1] as Quaternion).angle_to(mine["npcs"][i][1]) * 0.4
			if nd > worst:
				worst = nd
				which = "%d at %s %s, host %s %s" % [i, str(r["npcs"][i][0]), str((r["npcs"][i][1] as Quaternion).get_euler().y), str(mine["npcs"][i][0]), str((mine["npcs"][i][1] as Quaternion).get_euler().y)]
		_check(who + ": Karen, the cat and the banana", mine["npcs"].size() == r["npcs"].size() and worst < 0.8, "worst %.2f %s" % [worst, which])
		_check(who + ": the same job and cargo", r["job"] == mine["job"] and r["items"] == mine["items"] and r["players"] == mine["players"],
			"job %d items %d players %d, host %d %d %d" % [r["job"], r["items"], r["players"], mine["job"], mine["items"], mine["players"]])


func _guests() -> Array:
	var out: Array = world.players.keys()
	out.erase(1)
	return out


func _wait_players(n: int, secs: float) -> bool:
	var t := 0.0
	while world.players.size() < n and t < secs:
		await _rsecs(0.25)
		t += 0.25
	return world.players.size() >= n


func _town_host() -> void:
	_check("town: the first guest joins", await _wait_players(2, 60.0), "%d players" % world.players.size())
	if world.players.size() < 2:
		_done()
		return
	await _rsecs(1.0)
	var truck = world.truck
	var here: Vector3 = truck.global_position
	var a: int = _guests()[0]
	# wreck the neighbourhood: a dozen street things, a house, a window, a car, a parked car
	var near: Array = range(Smash.items.size())
	near.sort_custom(func(x, y): return (Smash.items[x]["node"] as Node3D).global_position.distance_to(here) < (Smash.items[y]["node"] as Node3D).global_position.distance_to(here))
	for k in 12:
		Smash.smash(world, near[k], Vector3(6, 0, 3))
	var cut := 0
	for k in range(3, Shells.bs.size(), 29):
		var r: Rect2 = Shells.bs[k]["rect"]
		if not Shells.bs[k].has("F"):
			continue
		world.shells.blast(Vector3(r.get_center().x, 1.0, r.end.y), 1.3, 9.0, k)
		cut += 1
		if cut >= 3:
			break
	_check("town: walls to compare", _cuts() >= 3, str(_cuts()))
	world.break_glass(world.anchors["walkup"].idx, 2, Vector3(0, 0, -6))
	var tr = world.anchors["traffic"]
	var cs: Array = tr.cars.duplicate()
	cs.sort_custom(func(x, y): return (x["body"] as Node3D).global_position.distance_to(here) < (y["body"] as Node3D).global_position.distance_to(here))
	_ram(cs[0], Vector3(9, 0, 2))
	var parked: Array = get_tree().get_nodes_in_group("parked_cars")
	parked.sort_custom(func(x, y): return x.global_position.distance_to(here) < y.global_position.distance_to(here))
	for k in 3:
		parked[k].sleeping = false
		parked[k].linear_velocity = Vector3(5, 1.5, -4)
		parked[k].angular_velocity = Vector3(0, 2.0, 0)
	# the truck drives off, straight into whatever is there
	truck.crashes += 1
	world.on_truck_crash(8.0, Vector3(0, 0, -8), Vector3(0, 0, 6), null, Vector3.INF, truck)
	# our own mover stands in the road: cars wait, and the guest sees them wait
	var me = world.local_player()
	var c1 = cs[3]
	var bd: Node3D = c1["body"]
	_put(me, bd.global_position - bd.global_basis.z * 9.0, null)
	await _rsecs(7.0)
	await _compare("town", here, [a])
	await _compare("town, by the waiting cars", me.global_position, [a])
	# the guest takes a car out of the traffic, and a bicycle
	_t_phase.rpc_id(a, "steal")
	var t := 0.0
	while t < 25.0 and world.vehicle_of(a) == null:
		await _rsecs(0.1)
		t += 0.1
	var sv = world.vehicle_of(a)
	_check("town: the guest takes a car", sv != null and sv.kind == "car", str(sv.get("car_kind")) if sv != null else "none")
	if sv != null:
		var from: Vector3 = sv.global_position
		var off := 0.0          # (three seconds on, then back again)
		for k in 40:
			await _rsecs(0.1)
			off = maxf(off, sv.global_position.distance_to(from))
		_check("town: ...and drives it", off > 8.0, "%.1f m" % off)
	t = 0.0
	while t < 25.0 and (world.vehicle_of(a) == null or world.vehicle_of(a).kind != "bike"):
		await _rsecs(0.1)
		t += 0.1
	sv = world.vehicle_of(a)
	_check("town: the guest hops on a bicycle", sv != null and sv.kind == "bike")
	await _rsecs(5.0)
	# a car that only came into the traffic later on (the police, an ambulance) is wrecked before somebody comes late:
	# they've never heard of it
	var like = tr.cars.filter(func(x): return not x["sent"] and x["kind"] == "car_sedan" and (x["body"] as Node3D).global_position.distance_to(here) < 250.0)[0]
	world._event_all("sent", [580, "car_police", like["tour"], like["s"]])
	await _rsecs(0.3)
	_ram(tr.car_of(580), Vector3(8, 0, 2))
	await _rsecs(2.0)
	_check("town: the police car's a wreck", world.street.body_no(world.street.WRECK + 580) != null)
	print("LATE please")
	_check("town: the second guest joins", await _wait_players(3, 90.0), "%d players" % world.players.size())
	await _rsecs(5.0)
	var gs := _guests()
	gs.erase(a)
	gs.push_front(a)
	await _compare("late", here, gs)
	# and another job for everyone, by boat
	world.again(37)
	_check("next job: the host is there", world.job_id == 37 and world.truck.kind == "ship")
	t = 0.0
	while t < 40.0 and _reports.size() < gs.size() + 100:
		await _rsecs(0.5)
		t += 0.5
		if t > 14.0:
			break
	_check("next job: nobody got lost", world.players.size() == 3, "%d players" % world.players.size())
	await _compare("next job", world.truck.global_position, gs)
	for g in gs:
		_t_phase.rpc_id(g, "done")
	await _rsecs(1.5)
	_done()


func _town_guest() -> void:
	var t := 0.0
	while is_instance_valid(world) and _phase != "done" and t < 240.0:
		await _rsecs(0.05)
		t += 0.05
		if not is_instance_valid(world):
			break
		if _phase.begins_with("report "):
			var at: Vector3 = str_to_var(_phase.substr(7))
			_phase = ""
			_t_report.rpc_id(1, _town_report(at))
		elif _phase == "steal":
			_phase = ""
			await _town_steal()
	_check("guest: stayed till the end", _phase == "done", "%.0f s" % t)
	_done()


## PIVOT_NET=fly (--freeroam on the host and one guest): the guest flies a plane that the host works out:
## do the keys get through, does it glide on the guest's screen, and do both see it hit the ground?
func _fly_host() -> void:
	_check("fly: the guest joins", await _wait_players(2, 90.0), "%d players" % world.players.size())
	await _rsecs(3.0)
	var a: int = _guests()[0]
	var v = world.vehicles.filter(func(q): return q != null and q.kind == "plane")[0]
	v.place(Vector3(-900, 260, 700), 0.0)
	v.seats[0] = a
	world._event_all("seat", [a, 0, world._index_of(v)])
	v.launch(-v.global_basis.z * v.v_cruise * 0.9)
	_t_phase.rpc_id(a, "fly")
	var t := 0.0
	var pulled := 0.0
	var banked := 0.0
	var yaw0: float = v.global_rotation.y
	while t < 40.0 and not _reports.has(a):
		await _rsecs(0.1)
		t += 0.1
		pulled = maxf(pulled, v.global_position.y - 260.0)
		banked = maxf(banked, absf(v.global_basis.x.y))
	_check("fly: the guest's stick gets through", pulled > 12.0 and banked > 0.25, "up %.0f m, banked %.2f, turned %.0f deg" % [pulled, banked, rad_to_deg(wrapf(v.global_rotation.y - yaw0, -PI, PI))])
	print("  guest says %s" % [_reports.get(a)])
	# and into the ground with it
	var land := Vector3(-600, 40, 400)
	v.place(land, 0.0)
	v.global_basis = Basis(Vector3.RIGHT, -0.9)
	v.launch(-v.global_basis.z * v.v_cruise)
	await _rsecs(6.0)
	_check("fly: it's a wreck now", v.burnt or v.wear() > 0.3, "burnt %s, wear %.2f, at %s" % [v.burnt, v.wear(), v.global_position.round()])
	_check("fly: and the guest is out of it", v.seats[0] != a, str(v.seats))
	_reports.clear()
	_t_phase.rpc_id(a, "after")
	t = 0.0
	while t < 8.0 and not _reports.has(a):
		await _rsecs(0.1)
		t += 0.1
	var r: Dictionary = _reports.get(a, {})
	_check("fly: the guest sees the same wreck", not r.is_empty() and r["burnt"] == v.burnt and (r["at"] as Vector3).distance_to(v.global_position) < 1.5 and not r["aboard"], "%s, host's at %s" % [r, v.global_position])
	_t_phase.rpc_id(a, "done")
	await _rsecs(1.5)
	_done()


func _fly_guest() -> void:
	var p = world.local_player()
	var t := 0.0
	while is_instance_valid(world) and _phase != "done" and t < 120.0:
		await _rsecs(0.05)
		t += 0.05
		if _phase == "fly":
			_phase = ""
			t = 0.0
			while p.seat < 0 and t < 3.0:
				await _rsecs(0.05)
				t += 0.05
			var v = world.vehicle_of(p.peer_id)
			_check("guest: at the controls", v != null and v.kind == "plane" and p.seat == 0, "seat %d" % p.seat)
			if v == null:
				break
			await _rsecs(1.5)
			# hands off: how even is it, from one picture to the next?
			var was: Vector3 = Art.shown(v).origin
			var steps: Array[float] = []
			while steps.size() < 150:
				await get_tree().process_frame
				var here: Vector3 = Art.shown(v).origin
				steps.append(here.distance_to(was) / maxf(get_process_delta_time(), 0.0001))
				was = here
			var mid := steps.duplicate()
			mid.sort()
			print("  shown speed: median %.1f m/s, from %.1f to %.1f; the plane says %.1f" % [mid[75], mid[7], mid[142], v.speed])
			_check("guest: it glides", mid[75] > 15.0 and mid[142] < mid[75] * 1.6, "median %.1f, 95 %% under %.1f" % [mid[75], mid[142]])
			var info: Dictionary = v.hud_info()
			_check("guest: the dials show it", float(info.get("value", 0.0)) > 40.0 and info.has("flight"), "%.0f %s, %s" % [info.get("value", 0.0), info.get("unit", ""), info.get("extra", "")])
			p.test_lift = 1.0
			await _rsecs(1.6)
			p.test_lift = 0.0
			await _rsecs(1.0)
			p.test_drive = Vector3(0, 1, 0)
			await _rsecs(1.2)
			p.test_drive = Vector3.ZERO
			await _rsecs(1.0)
			_t_report.rpc_id(1, {"up": v.global_position.y, "stick": v.stick, "lever": v.lever, "bank": v.global_basis.x.y})
		elif _phase == "after":
			_phase = ""
			var v = world.vehicles.filter(func(q): return q != null and q.kind == "plane")[0]
			_t_report.rpc_id(1, {"burnt": v.burnt, "at": v.global_position, "aboard": p.seat >= 0, "me": p.global_position.round()})
	_check("guest: stayed till the end", _phase == "done", "%.0f s" % t)
	_done()


## PIVOT_NET=rail (--freeroam on the host and one guest): the trains stand in the same places on both, a guest walks
## about in one that's moving, drives it, and it finds its way back into the timetable for both.
func _rail_host() -> void:
	_check("rail: the guest joins", await _wait_players(2, 90.0), "%d players" % world.players.size())
	await _rsecs(2.0)
	var a: int = _guests()[0]
	var r = world.anchors["trains"]
	var ask := func(what: String, secs: float) -> Dictionary:
		_reports.erase(a)
		_t_phase.rpc_id(a, what)
		var t := 0.0
		while t < secs and not _reports.has(a):
			await _rsecs(0.1)
			t += 0.1
		return _reports.get(a, {})
	var t = r.trains[0]
	# it stands in town with its doors open (the clock goes to the guest with everything else)
	world.time = 4000.0 + fposmod(-(4000.0 + t.shift), t.round) + 1.0
	await _rsecs(2.0)
	var o: Dictionary = await ask.call("where", 10.0)
	var off := 0.0 if o.has("at") else 999.0
	for i in r.trains.size() if off == 0.0 else 0:
		off = maxf(off, absf(float(o["at"][i]) - r.trains[i].s))
	_check("rail: the trains are in the same places", off < 12.0, "%.1f m apart at most" % off)
	var body = world.players[a]
	o = await ask.call("sit", 20.0)
	await _rsecs(0.5)
	var by = r._pilot(t)
	_check("rail: the guest sits in the driver's seat, here too", bool(o.get("in", false)) and by != null and int(by.seats[0]) == a and t.mode == 1, "%s, mode %d" % [o, t.mode])
	o = await ask.call("drive", 30.0)
	_check("rail: ...and drives it", float(o.get("s", 0.0)) > t.lo + 30.0 and absf(t.v) < 2.0, "%s, here %.1f m, %.1f m/s" % [o, t.s, t.v])
	_check("rail: ...it stands in the same place on both", absf(float(o.get("s", 0.0)) - t.s) < 1.5, "%.2f m apart" % absf(float(o.get("s", 0.0)) - t.s))
	o = await ask.call("up", 20.0)
	await _rsecs(1.0)
	var car: Node3D = r.cars[t.first][0]
	var here: Vector3 = car.transform.affine_inverse() * body.global_position
	_check("rail: out of the cab, the guest stands beside the train, here too", not bool(o.get("aboard", true)) and here.distance_to(o.get("rel", Vector3.INF)) < 0.8, "%s, here %s" % [o, here])
	var secs := 0.0
	while t.mode != 0 and secs < 40.0:
		await _rsecs(0.2)
		secs += 0.2
	await _rsecs(1.0)
	o = await ask.call("where", 10.0)
	_check("rail: back in the timetable, on both", t.mode == 0 and int(o["mode"][0]) == 0 and absf(float(o["at"][0]) - t.s) < 3.0, "after %.0f s, %s, here %.1f" % [secs, o, t.s])
	_t_phase.rpc_id(a, "done")
	await _rsecs(1.5)
	_done()


func _rail_guest() -> void:
	var t := 0.0
	while is_instance_valid(world) and _phase != "done" and t < 170.0:
		await _rsecs(0.05)
		t += 0.05
		if not is_instance_valid(world):
			break
		var p = world.local_player()
		if not _phase in ["where", "sit", "drive", "up"] or p == null:
			continue
		var ph := _phase
		_phase = ""
		var r = world.anchors["trains"]
		var tr = r.trains[0]
		match ph:
			"where":
				_t_report.rpc_id(1, {"at": r.trains.map(func(x) -> float: return x.s), "mode": r.trains.map(func(x) -> int: return x.mode)})
			"sit":
				var s = tr.pilots[0]
				_put(p, (s.body as Node3D).transform * (s.aisle + Vector3(0, 0.1, 0)), null)
				await _rsecs(0.6)
				p.test_interact = true
				await _rsecs(1.0)
				_t_report.rpc_id(1, {"in": p.vehicle == s and p.seat == 0, "prompt": p.near_truck_prompt()})
			"drive":
				p.test_drive = Vector3(1, 0, 0)
				await _rsecs(9.0)
				var fast: float = tr.v
				p.test_drive = Vector3(0, 0, 1)
				await _rsecs(6.0)
				_t_report.rpc_id(1, {"s": tr.s, "fast": fast, "v": tr.v})
			"up":
				p.test_drive = Vector3.ZERO
				p.test_interact = true
				await _rsecs(3.0)
				var c: Node3D = r.cars[tr.first][0]
				_t_report.rpc_id(1, {"aboard": p.vehicle == null and r.carry(p.global_position + Vector3(0, 0.3, 0)) != null, "rel": c.transform.affine_inverse() * p.global_position, "v": tr.v})
	_check("guest: stayed till the end", _phase == "done", "%.0f s" % t)
	_done()


## PIVOT_NET=picks (--freeroam on the host, one guest, and another who comes in late): a guest picks a gnome up at the
## market and it's the same gnome for everybody; it's sold, and everybody's a little richer; the late one's told.
func _picks_seen(kind := "gnome") -> Dictionary:
	var Picks = load("res://scripts/picks.gd")
	var M = world.anchors["market"]
	var its: Array = []
	for it in world.items.slice(world.picks.first if world.picks.first >= 0 else world.items.size()):
		its.append([it.item_id, it.kind, it.global_position, it.sold, it.visible])
	return {"items": its, "money": int(load("res://scripts/career.gd").all()["money"]), "hand": M._hand_to, "claw": world.anchors["crates"]._where(),
		"loose": world.level_root.get_children().filter(func(b): return Picks.can(b) and b.get_meta("kind") == kind).size()}


func Picks_can(b) -> bool:
	return load("res://scripts/picks.gd").can(b)


func _picks_host() -> void:
	_check("picks: the guest joins", await _wait_players(2, 90.0), "%d players" % world.players.size())
	await _rsecs(2.0)
	var a: int = _guests()[0]
	var ask := func(who: int, what: String, secs: float) -> Dictionary:
		_reports.erase(who)
		_t_phase.rpc_id(who, what)
		var t := 0.0
		while t < secs and not _reports.has(who):
			await _rsecs(0.1)
			t += 0.1
		return _reports.get(who, {})
	var was: Dictionary = await ask.call(a, "look", 20.0)
	var had := _picks_seen()
	_check("picks: as many gnomes on both", was.get("loose", -1) == had["loose"], "%s, %d" % [str(was.get("loose")), had["loose"]])
	var r: Dictionary = await ask.call(a, "take", 40.0)
	await _rsecs(0.3)
	var here := _picks_seen()
	_check("picks: the guest has a gnome in their hands", bool(r.get("held", false)) and (here["items"] as Array).size() == 1 and int(world.players[a].grab_item) == int(here["items"][0][0]), "%s, %d" % [r.get("held"), world.players[a].grab_item])
	_check("picks: ...one less stands about, on both", int(r.get("loose", -1)) == int(was["loose"]) - 1 and int(here["loose"]) == int(had["loose"]) - 1)
	_check("picks: ...it's in the same place", (r["items"] as Array).size() == 1 and (r["items"][0][2] as Vector3).distance_to(here["items"][0][2]) < 0.35, "%.2f m" % (r["items"][0][2] as Vector3).distance_to(here["items"][0][2]))
	r = await ask.call(a, "drop", 20.0)
	await _rsecs(1.0)
	var it = world.items[world.picks.first]
	it.sleeping = false
	it.global_transform = Transform3D(Basis(), world.anchors["market"].plate + Vector3(0.3, 0.5, 0.2))
	it.linear_velocity = Vector3.ZERO
	await _rsecs(4.0)
	here = _picks_seen()
	r = await ask.call(a, "look", 20.0)
	_check("picks: sold, on both", bool(here["items"][0][3]) and bool(r["items"][0][3]) and not bool(r["items"][0][4]), "%s, %s" % [here["items"], r["items"]])
	_check("picks: ...and both got paid", int(here["money"]) - int(had["money"]) > 0 and int(here["money"]) - int(had["money"]) == int(r["money"]) - int(was["money"]), "$%d, $%d" % [int(here["money"]) - int(had["money"]), int(r["money"]) - int(was["money"])])
	# the Claw: the guest stands on the arrows, the host runs it, both see the same
	var C = world.anchors["crates"]
	var c0: Vector3 = C._where()
	r = await ask.call(a, "claw_right", 30.0)
	_check("picks: the guest sends the Claw to the right", (C._where() as Vector3).x < c0.x - 1.5 and (r["claw"] as Vector3).distance_to(C._where()) < 0.25, "%v from %v; %v over there" % [C._where(), c0, r["claw"]])
	for b in world.level_root.get_children():
		var q: Vector3 = C.xf.affine_inverse() * (b as Node3D).global_position if b is RigidBody3D else Vector3(99, 0, 0)
		if absf(q.x) < 2.6 and q.z > 1.2 and q.z < 8.0 and q.y > -0.2 and q.y < 2.5 and Picks_can(b) and b.has_meta("base") and b.mass < 60.0:
			C._tell(C.IDLE, Vector2(q.x, q.z))
			break
	await _rsecs(0.6)
	_reports.erase(a)
	_t_phase.rpc_id(a, "claw_drop")
	var seen: Array = []
	var tc := 0.0
	while tc < 30.0 and not _reports.has(a):
		await _rsecs(0.03)
		tc += 0.03
		if C.state == C.LIFT:
			C.slips = -1.0
		if C.got >= 0:
			seen.append([world.time, world.items[C.got].global_position])
	r = _reports.get(a, {})
	var near := 99.0
	for s: Array in seen:
		if absf(float(s[0]) - float(r.get("when", -9.0))) < 0.25 and r.get("thing") != null:
			near = minf(near, (s[1] as Vector3).distance_to(r["thing"]))
	_check("picks: it takes something, and it hangs there on both", near < 0.4, "%.2f m apart, %s" % [near, r.get("what", "?")])
	await _rsecs(9.0)
	# (what it won goes back to where it's nobody's: the rest of this is about gnomes)
	for i in range(world.picks.first, world.items.size()):
		if not world.items[i].sold and world.items[i].kind != "gnome":
			world._event_all("sold", [i, 0, "fence_junk", 0])
	await _rsecs(0.5)
	# another one, left lying; then somebody comes in
	r = await ask.call(a, "take", 40.0)
	r = await ask.call(a, "drop", 20.0)
	_check("picks: the number's used again", not bool(_picks_seen()["items"][0][3]), "%s" % [_picks_seen()["items"]])
	_check("picks: the second guest joins", await _wait_players(3, 90.0), "%d players" % world.players.size())
	await _rsecs(3.0)
	var b: int = _guests().filter(func(g): return g != a)[0]
	r = await ask.call(b, "look", 30.0)
	here = _picks_seen()
	_check("picks: whoever comes late sees the same", int(r.get("loose", -1)) == int(here["loose"]) and (r["items"] as Array).size() == (here["items"] as Array).size() and (r["claw"] as Vector3).distance_to(here["claw"]) < 0.3 and r["items"][0][1] == "gnome" and not bool(r["items"][0][3]) \
		and (r["items"][0][2] as Vector3).distance_to(here["items"][0][2]) < 0.35, "%s, %s; %s, %s loose" % [r.get("items"), here["items"], r.get("loose"), here["loose"]])
	for g in _guests():
		_t_phase.rpc_id(g, "done")
	await _rsecs(1.5)
	_done()


## PIVOT_NET=fish: the guest catches a bathtub. Has the host seen who's got the rod, is the tub in the same place on both,
## and does the crew get paid for it?
func _fish_host() -> void:
	_check("fish: the guest joins", await _wait_players(2, 90.0), "%d players" % world.players.size())
	await _rsecs(2.0)
	var a: int = _guests()[0]
	var F = world.anchors["fishing"]
	var me = world.local_player()
	_put(me, F.rods[2]["at"] + Vector3(0.9, 0, 1.2), F.rods[2]["at"] + F.rods[2]["dir"] * 9.0)
	_reports.erase(a)
	_t_phase.rpc_id(a, "fish")
	var seen := {}
	var turned_away := false
	var t := 0.0
	var tip := 0.0
	while t < 80.0 and not _reports.has(a):
		await _rsecs(0.05)
		t += 0.05
		var r: Dictionary = F.rods[2]
		seen[r["what"]] = true
		if int(r["who"]) == a and not turned_away and r["what"] == "reel":
			turned_away = true
			F.asked(2, 1, "cast", F.rods[2]["to"])           # (the host fancies it, too)
			turned_away = int(r["who"]) == a and r["what"] == "reel"
			tip = r["mesh"].global_position.distance_to(world.players[a].global_position + Vector3(0, 1.1, 0))
	var r: Dictionary = _reports.get(a, {})
	_check("fish: the host sees it cast, bite and fight", seen.has("cast") and seen.has("bite") and seen.has("reel") and tip < 1.2, "%s, the rod %.2f m from its hands" % [seen.keys(), tip])
	_check("fish: a rod that's taken is taken", turned_away)
	await _rsecs(4.0)
	var it = null
	for x in world.items:
		if x.kind == "bathtub" and not x.sold:
			it = x
	_check("fish: a bathtub on both", it != null and r.get("caught") == "bathtub", str(r))
	if it != null:
		_reports.erase(a)
		_t_phase.rpc_id(a, "look")
		await _rsecs(1.0)
		r = _reports.get(a, {})
		_check("fish: ...in the same place", r.get("at") != null and (r["at"] as Vector3).distance_to(it.global_position) < 0.35, "%s, %v" % [str(r.get("at")), it.global_position])
		var had: int = load("res://scripts/career.gd").data.get("money", 0)
		it.sleeping = false
		it.global_transform = Transform3D(Basis(), F.scales.plate + Vector3(0.2, 0.5, 0.2))
		it.linear_velocity = Vector3.ZERO
		await _rsecs(4.0)
		_reports.erase(a)
		_t_phase.rpc_id(a, "look")
		await _rsecs(1.0)
		var got: int = load("res://scripts/career.gd").data.get("money", 0) - had
		_check("fish: sold on the pier, and both got paid", it.sold and got > 0 and int(_reports.get(a, {}).get("money", 0)) - int(r.get("money", 0)) == got, "$%d, $%d" % [got, int(_reports.get(a, {}).get("money", 0)) - int(r.get("money", 0))])
		_check("fish: the board says so on both", "BATHTUB" in F._board[0].text and "BATHTUB" in String(_reports.get(a, {}).get("board", "")), F._board[0].text.replace("\n", " "))
	_t_phase.rpc_id(a, "done")
	await _rsecs(1.5)
	_done()


func _fish_guest() -> void:
	var t := 0.0
	while is_instance_valid(world) and _phase != "done" and t < 160.0:
		await _rsecs(0.05)
		t += 0.05
		if not is_instance_valid(world):
			break
		var p = world.local_player()
		if not _phase in ["fish", "look"] or p == null:
			continue
		var ph := _phase
		_phase = ""
		var F = world.anchors["fishing"]
		if ph == "fish":
			for i in F.CATCH.size():
				if F.CATCH[i][0] == "bathtub":
					F.sure = i
			var r: Dictionary = F.rods[2]
			_put(p, r["at"], r["at"] + r["dir"] * 12.0 + Vector3(0, 0.8, 0))
			await _rsecs(1.0)
			p.test_throw = true
			p.test_hold = true
			await _rsecs(0.8)
			p.test_hold = false
			var w := 0.0
			while w < 60.0 and (F.mine >= 0 or w < 0.5):
				await _rsecs(0.02)
				w += 0.02
				p.test_hold = F.st == "bite" and F._t > 0.4 or F.st == "reel" and not F.running
			p.test_hold = false
			await _rsecs(1.0)
		var said := {"caught": "", "board": F._board[0].text, "money": load("res://scripts/career.gd").data.get("money", 0)}
		for x in world.items:
			if x.kind == "bathtub":
				said["caught"] = x.kind
				said["at"] = x.global_position
		_t_report.rpc_id(1, said)
	_check("guest: stayed till the end", _phase == "done", "%.0f s" % t)
	_done()


## PIVOT_NET=horn: the guest pulls the foghorn's lever while the host stands in front of it, with a gnome; then the other
## way round. Does each see the other go, and do both boards say the same?
## Online: one treasure's up before the guest comes; they dig up the next one together, and the guest one alone.
func _spade_host() -> void:
	var T = world.anchors["treasure"]
	T.told(3, T.STROKES, 1, [])
	_check("spade: the guest joins", await _wait_players(2, 90.0), "%d players" % world.players.size())
	await _rsecs(2.0)
	var a: int = _guests()[0]
	var me = world.local_player()
	_put(me, T._at[0].origin + Vector3(0.9, 0.3, 0), null)
	_reports.erase(a)
	_t_phase.rpc_id(a, "both")
	var t := 0.0
	while t < 20.0 and T.done[0] == 0:
		await _rsecs(0.05)
		t += 0.05
	var began := t
	var next := t
	while t < 40.0 and T.done[0] < T.STROKES:
		if t >= next:
			world.request_spade(0)
			next = t + T.PACE
		await _rsecs(0.05)
		t += 0.05
	_check("spade: the two of them are quicker", T.done[0] == T.STROKES and t - began < T.PACE * (T.STROKES - 1) * 0.85, "%.1f s" % (t - began))
	while t < 60.0 and not _reports.has(a):
		await _rsecs(0.1)
		t += 0.1
	var r: Dictionary = _reports.get(a, {})
	_check("spade: the guest was told what had been dug up before", r.get("was", []) == [3], str(r.get("was")))
	_check("spade: ...and sees the chest, and no cross", r.get("chests", 0) >= 1 and r.get("crosses", 0) == T.done.size() - 2 and r.get("holes", 0) == 2, str(r))
	_reports.erase(a)
	_t_phase.rpc_id(a, "alone")
	while t < 100.0 and not _reports.has(a):
		await _rsecs(0.1)
		t += 0.1
	_check("spade: the guest can do it alone", T.done[2] == T.STROKES and world.items.any(func(x): return x.kind == "trophy" and not x.sold), str(T.done))
	_t_phase.rpc_id(a, "done")
	await _rsecs(1.5)
	_done()


func _spade_guest() -> void:
	var t := 0.0
	while is_instance_valid(world) and _phase != "done" and t < 160.0:
		await _rsecs(0.05)
		t += 0.05
		if not is_instance_valid(world):
			break
		var p = world.local_player()
		if not _phase in ["both", "alone"] or p == null:
			continue
		var k := 0 if _phase == "both" else 2
		_phase = ""
		var T = world.anchors["treasure"]
		var said := {"was": []}
		for i in T.done.size():
			if T.done[i] >= T.STROKES:
				said["was"].append(i)
		_put(p, T._at[k].origin + Vector3(-0.9, 0.3, 0), null)
		await _rsecs(1.2)
		var w := 0.0
		while w < 20.0 and T.done[k] < T.STROKES:
			world.request_spade(k)
			await _rsecs(T.PACE)
			w += T.PACE
		await _rsecs(1.5)
		said["chests"] = world.items.filter(func(x): return x.kind == "treasure_chest" and not x.sold).size()
		said["crosses"] = T._x.filter(func(x): return x.visible).size()
		said["holes"] = T._holes.filter(func(x): return x != null and x.visible).size()
		_t_report.rpc_id(1, said)
	_check("guest: stayed till the end", _phase == "done", "%.0f s" % t)
	_done()


## Online: the host's had a gun in their hands since before the guest came. The guest shoots the host (and leaves the
## other way), the host fills the guest up, and the guest gets into the cannon.
func _guns_host() -> void:
	var G = world.anchors["guns"]
	var me = world.local_player()
	G.take("sofa")
	_check("guns: the guest joins", await _wait_players(2, 90.0), "%d players" % world.players.size())
	await _rsecs(2.0)
	var a: int = _guests()[0]
	var t := 0.0
	var stand := func(at: Vector3, look: Vector3) -> void:
		_put(me, at, look)
		me.soars = -1.0
		me.stun_left = 0.0
	var ask := func(what: String, most: float, watch: Callable) -> Dictionary:
		_reports.erase(a)
		_t_phase.rpc_id(a, what)
		var w := 0.0
		while w < most and not _reports.has(a):
			await _rsecs(0.03)
			w += 0.03
			watch.call()
		return _reports.get(a, {})
	var none := func() -> void: pass
	stand.call(YARD, YARD + Vector3(0, 1.5, -20))
	var r: Dictionary = await ask.call("look", 15.0, none)
	_check("guns: the guest sees what the host's holding", r.get("host", "") == "sofa" and r.get("shown", false), str(r))
	var seen := {"down": false, "held": false, "high": 0.0, "in": false, "far": 0.0}
	stand.call(YARD + Vector3(0, 0, -7.0), YARD)
	r = await ask.call("shoot", 20.0, func() -> void:
		seen["down"] = seen["down"] or me.stunned
		seen["held"] = seen["held"] or G.holds(a) == "kickback" and G._held.has(a))
	_check("guns: the guest's shot knocks the host down", seen["down"], str(r))
	_check("guns: ...who sees the gun in the guest's hands", seen["held"])
	_check("guns: ...and the guest flies off backwards", r.get("far", 0.0) > 7.0, "%.1f m" % r.get("far", 0.0))
	G.take("balloon")
	await _rsecs(1.0)
	stand.call(YARD + Vector3(0, 0, -7.0), YARD + Vector3(0, 0.9, 0))
	var shot := [false]
	var since := [0.0]
	r = await ask.call("float", 25.0, func() -> void:
		since[0] += 0.03
		var g = world.players.get(a)
		if g == null:
			return
		if not shot[0] and since[0] > 2.5:
			shot[0] = true
			me.test_look_at = g.global_position + Vector3(0, 0.9, 0)
			await _ticks(3)
			G._ready_at = 0.0
			G.fire(me)
		seen["high"] = maxf(seen["high"], g.global_position.y - YARD.y))
	_check("guns: the host fills the guest up, and up they go", r.get("high", 0.0) > 4.0 and seen["high"] > 3.0, "%.1f m, seen from here %.1f m" % [r.get("high", 0.0), seen["high"]])
	r = await ask.call("cannon", 40.0, func() -> void:
		seen["in"] = seen["in"] or int(G.cannons[0]["who"]) == a and G.lying(a) == 0
		if world.players.has(a) and seen["in"]:
			seen["far"] = maxf(seen["far"], world.players[a].global_position.distance_to(G.cannons[0]["frame"].origin)))
	_check("guns: the guest's in the cannon", seen["in"], str(r))
	_check("guns: ...and out of it", r.get("far", 0.0) > 50.0 and seen["far"] > 50.0 and int(G.cannons[0]["who"]) == 0, "%.0f m, seen from here %.0f m" % [r.get("far", 0.0), seen["far"]])
	_t_phase.rpc_id(a, "done")
	await _rsecs(1.5)
	_done()


func _guns_guest() -> void:
	var t := 0.0
	while is_instance_valid(world) and _phase != "done" and t < 160.0:
		await _rsecs(0.05)
		t += 0.05
		if not is_instance_valid(world):
			break
		var p = world.local_player()
		if not _phase in ["look", "shoot", "float", "cannon"] or p == null:
			continue
		var what := _phase
		_phase = ""
		var G = world.anchors["guns"]
		var said := {}
		p.soars = -1.0
		match what:
			"look":
				_put(p, YARD + Vector3(0, 0, -4.0), YARD)
				await _rsecs(1.0)
				said["host"] = G.holds(1)
				said["shown"] = G._held.has(1) and G._held[1][1].global_position.distance_to(YARD) < 3.0
			"shoot":
				G.take("kickback")
				_put(p, YARD, YARD + Vector3(0, 0.9, -7.0))
				await _rsecs(1.5)
				G.fire(p)
				await _rsecs(3.5)
				said["far"] = p.global_position.distance_to(YARD)
			"float":
				G.hold("")
				_put(p, YARD, YARD + Vector3(0, 1.5, -7.0))
				p.stun_left = 0.0
				said["high"] = 0.0
				for i in 300:
					await _rsecs(0.03)
					said["high"] = maxf(said["high"], p.global_position.y - YARD.y)
			"cannon":
				var at: Vector3 = (G.cannons[0]["frame"] as Transform3D).origin
				_put(p, (G.cannons[0]["frame"] as Transform3D) * Vector3(1.3, -1.1, 0), null)
				await _rsecs(1.0)
				world.request_gun(["in", 0])
				await _rsecs(1.5)
				p.yaw = 0.0
				p.pitch = 0.8
				await _rsecs(1.0)
				p.test_grab = true
				await _rsecs(0.1)
				p.test_grab = false
				said["far"] = 0.0
				for i in 200:
					await _rsecs(0.03)
					said["far"] = maxf(said["far"], p.global_position.distance_to(at))
		_t_report.rpc_id(1, said)
	_check("guest: stayed till the end", _phase == "done", "%.0f s" % t)
	_done()


## Online: one favour's been done and one's on before the guest comes. The guest has a word with somebody, both are on to it,
## it gets there, and both are told and paid.
func _favour_host() -> void:
	var F = world.anchors["favours"]
	var at := func(key: String) -> int:
		for i in F.LIST.size():
			if F.LIST[i]["key"] == key:
				return i
		return -1
	F.told("all", -1, 0, 0, 0.0, [at.call("cones")])
	F.told("go", at.call("throne"), 0, -1, 0.0)
	_check("favour: the guest joins", await _wait_players(2, 90.0), "%d players" % world.players.size())
	await _rsecs(2.0)
	var a: int = _guests()[0]
	var k: int = at.call("parcels")
	_reports.erase(a)
	_t_phase.rpc_id(a, "ask")
	var t := 0.0
	while t < 40.0 and F.state[k] == 0:
		await _rsecs(0.05)
		t += 0.05
	var it = F.thing(k)
	_check("favour: the guest gets the parcels", F.state[k] == 1 and it != null and F.mine == k, "%.1f s" % t)
	if it == null:
		_done()
		return
	await _rsecs(3.0)
	_check("favour: ...and has them beside them", _reports.get(a, {}).get("near", 99.0) < 2.5 and _reports[a].get("was", []) == [2, 1], str(_reports.get(a)))
	var had: int = load("res://scripts/career.gd").data.get("money", 0)
	it.global_transform = Transform3D(Basis(), F.goal(k) + Vector3(0, it.half_extents.y + 0.1, 0))
	it.linear_velocity = Vector3.ZERO
	it.reset_physics_interpolation()
	_reports.erase(a)
	while t < 80.0 and F.state[k] != 2:
		await _rsecs(0.1)
		t += 0.1
	_check("favour: it's done", F.state[k] == 2 and F.mine == at.call("throne"), "%.1f s, now on to %d" % [t, F.mine])
	_t_phase.rpc_id(a, "tell")
	while t < 100.0 and not _reports.has(a):
		await _rsecs(0.1)
		t += 0.1
	var r: Dictionary = _reports.get(a, {})
	_check("favour: the guest knows, and is paid as well", r.get("state", 0) == 2 and r.get("done", 0) == 2 and r.get("paid", 0) == F.LIST[k]["pay"] and int(load("res://scripts/career.gd").data.get("money", 0)) - had == F.LIST[k]["pay"], str(r))
	_t_phase.rpc_id(a, "done")
	await _rsecs(1.5)
	_done()


func _favour_guest() -> void:
	var t := 0.0
	var had := 0
	var k := -1
	while is_instance_valid(world) and _phase != "done" and t < 160.0:
		await _rsecs(0.05)
		t += 0.05
		if not is_instance_valid(world):
			break
		var p = world.local_player()
		if not _phase in ["ask", "tell"] or p == null:
			continue
		var F = world.anchors["favours"]
		if _phase == "ask":
			_phase = ""
			var said := {"was": []}
			for i in F.LIST.size():
				if F.LIST[i]["key"] in ["cones", "throne"]:
					said["was"].append(F.state[i])
				elif F.LIST[i]["key"] == "parcels":
					k = i
			had = load("res://scripts/career.gd").data.get("money", 0)
			_put(p, F._at[k] + Vector3(1.6, 0.3, 0), F._at[k] + Vector3(0, 1.3, 0))
			await _rsecs(1.5)
			world.request_favour(k)
			await _rsecs(2.0)
			var it = F.thing(k)
			said["near"] = it.global_position.distance_to(F.beside(k)) if it != null else 99.0
			_t_report.rpc_id(1, said)
		else:
			_phase = ""
			await _rsecs(1.0)
			_t_report.rpc_id(1, {"state": F.state[k], "done": F.done(), "paid": int(load("res://scripts/career.gd").data.get("money", 0)) - had})
	_check("guest: stayed till the end", _phase == "done", "%.0f s" % t)
	_done()


## Online: the guest stops in a race's box and honks, the host's sitting beside them; both are counted in, both have a
## clock, both go through the gates (they're put there), both get their medal, and only the host's told of a solo run.
func _race_host() -> void:
	var R = world.anchors["races"]
	var me = world.local_player()
	_check("race: the guest joins", await _wait_players(2, 90.0), "%d players" % world.players.size())
	await _rsecs(2.0)
	while R._todo < R.COURSES.size():
		await _rsecs(0.1)
	var a: int = _guests()[0]
	var s: Array = R.start(10)
	_check("race: nothing's on yet", R.on < 0, "%d" % R.on)
	_t_phase.rpc_id(a, "in")
	var t := 0.0
	while t < 20.0 and world.players[a].vehicle == null:
		await _rsecs(0.1)
		t += 0.1
	var v = world.players[a].vehicle
	_check("race: the guest is at the wheel of something", v != null, str(v))
	if v == null:
		_done()
		return
	await _rsecs(1.0)
	_put(me, v.global_transform * Vector3(2.2, 0.3, -2.6), v.global_transform * Vector3(0, 1.2, -2.6))
	await _rsecs(0.6)
	world.request_interact()
	await _rsecs(0.8)
	_check("race: the host sits beside them", me.vehicle == v and me.seat > 0, "seat %d" % me.seat)
	v.place(s[0] + Vector3(0, 0.3, 0), atan2(-s[1].x, -s[1].z))
	await _rsecs(1.5)
	_check("race: the box knows the host too", R.box == 10, "%d" % R.box)
	_reports.erase(a)
	_t_phase.rpc_id(a, "honk")
	t = 0.0
	while t < 6.0 and R.on < 0:
		await _rsecs(0.05)
		t += 0.05
	_check("race: the guest honks, and both are counted in", R.on == 10 and R.phase == "count", "%d %s" % [R.on, R.phase])
	while R.phase == "count":
		await _rsecs(0.05)
	var gates: Array = R.way(10)["gates"]
	for g: Array in gates:
		v.place(g[0] - g[1] * 4.0 + Vector3(0, 0.6, 0), atan2(-g[1].x, -g[1].z))
		v.linear_velocity = g[1] * 14.0
		await _rsecs(1.0)
	_check("race: the host's through all the gates", R.result.get("k", -1) == 10, "gate %d, %s" % [R.gate, str(R.result)])
	t = 0.0
	while t < 20.0 and not _reports.has(a):
		await _rsecs(0.1)
		t += 0.1
	var r: Dictionary = _reports.get(a, {})
	_check("race: so is the guest", r.get("k", -1) == 10 and absf(float(r.get("secs", 0.0)) - float(R.result.get("secs", 99.0))) < 1.0, str(r))
	_check("race: and the guest was counted in", r.get("count", false), str(r))
	_t_phase.rpc_id(a, "done")
	await _rsecs(1.5)
	_done()


func _race_guest() -> void:
	var R = world.anchors["races"]
	var t := 0.0
	while is_instance_valid(world) and _phase != "done" and t < 160.0:
		await _rsecs(0.05)
		t += 0.05
		if not is_instance_valid(world):
			break
		var p = world.local_player()
		if not _phase in ["in", "honk"] or p == null:
			continue
		var now := _phase
		_phase = ""
		match now:
			"in":
				var at: Vector3 = world.truck.global_transform * Vector3(-2.2, 0.3, -2.6)
				_put(p, at, world.truck.global_position)
				await _rsecs(1.0)
				world.request_interact()
			"honk":
				world.anchors["races"].honked()
				var said := {}
				var w := 0.0
				while w < 60.0 and (R.result.is_empty() or R.on >= 0):
					await _rsecs(0.05)
					w += 0.05
					if R.phase == "count":
						said["count"] = true
				said["k"] = R.result.get("k", -1)
				said["secs"] = R.result.get("secs", 0.0)
				said["medal"] = R.result.get("medal", -1)
				_t_report.rpc_id(1, said)
	_check("guest: stayed till the end", _phase == "done", "%.0f s" % t)
	_done()


## Online: one boat has been wrecked before the guest comes; then the guest takes another, the host gets in beside them,
## and off they go, till it's had enough.
func _boat_host() -> void:
	var B = world.anchors["boats"]
	var me = world.local_player()
	_put(me, B.at(2) * Vector3(0, 1.2, 0), null)
	await _rsecs(1.0)
	world.request_interact()
	await _rsecs(0.6)
	if me.vehicle != null and me.vehicle.kind == "boat":
		B.break_up(me.vehicle, Vector3.ZERO, Vector3.INF, 0.0)
	_check("boat: one's been wrecked", int(B._all[2]["state"]) == B.GONE and Smash.items[B._all[2]["idx"]]["broken"], str(B._all[2]["state"]))
	_check("boat: the guest joins", await _wait_players(2, 90.0), "%d players" % world.players.size())
	await _rsecs(2.0)
	var a: int = _guests()[0]
	_reports.erase(a)
	_t_phase.rpc_id(a, "take")
	var t := 0.0
	while t < 20.0 and not _reports.has(a):
		await _rsecs(0.1)
		t += 0.1
	var r: Dictionary = _reports.get(a, {})
	_check("boat: the guest sees that one gone", r.get("gone", false) and not r.get("offered", true), str(r))
	_check("boat: the guest takes one", r.get("kind", "") == "boat" and r.get("hidden", false), str(r))
	var v = world.players[a].vehicle
	_check("boat: ...and the host sees them in it", v != null and v.kind == "boat" and v.no == 0 and int(B._all[0]["state"]) == B.OUT, str(v))
	if v == null:
		_t_phase.rpc_id(a, "done")
		await _rsecs(1.0)
		_done()
		return
	_put(me, v.global_transform * Vector3(0.3, 0.9, 1.0), null)
	await _rsecs(0.6)
	world.request_interact()
	await _rsecs(0.6)
	_check("boat: the host gets in beside them", me.vehicle == v and me.seat == 1, "seat %d" % me.seat)
	var from: Vector3 = v.global_position
	_reports.erase(a)
	_t_phase.rpc_id(a, "go")
	t = 0.0
	while t < 20.0 and not _reports.has(a):
		await _rsecs(0.1)
		t += 0.1
	r = _reports.get(a, {})
	_check("boat: off they go", v.global_position.distance_to(from) > 12.0 and (r.get("at", Vector3.INF) as Vector3).distance_to(v.global_position) < 6.0, "%.0f m; the guest thinks it's %.1f m from there" % [v.global_position.distance_to(from), (r.get("at", Vector3.INF) as Vector3).distance_to(v.global_position)])
	_reports.erase(a)
	_t_phase.rpc_id(a, "wreck")
	await _rsecs(0.5)
	B.break_up(v, Vector3.ZERO, Vector3.INF, 0.0)
	t = 0.0
	while t < 20.0 and not _reports.has(a):
		await _rsecs(0.1)
		t += 0.1
	r = _reports.get(a, {})
	_check("boat: both swim", me.vehicle == null and (me.swim.on or me.global_position.y > -0.5) and r.get("swims", false) and r.get("out", false), "%.1f, %s" % [me.global_position.y, str(r)])
	_check("boat: the guest sees it in pieces", r.get("gone", false) and r.get("boats", 9) == world.vehicles.filter(func(x): return x != null and x.kind == "boat").size(), str(r))
	# the truck goes into the harbour with the guest in it, and the host looks on
	_put(me, Vector3(-50.0, 0.1, 384.0), null)
	world._event_all("seat", [a, 0, 0])
	world.truck.place(Vector3(-60.0, 0.3, 398.0), PI)
	_reports.erase(a)
	_t_phase.rpc_id(a, "sink")
	t = 0.0
	while t < 40.0 and not _reports.has(a):
		await _rsecs(0.1)
		t += 0.1
	r = _reports.get(a, {})
	var g = world.players[a]
	_check("sink: the guest's been let out, in the water beside it", r.get("out", false) and r.get("swims", false) and float(r.get("leap", 99.0)) < 5.0 and g.vehicle == null and g.global_position.distance_to(world.truck.global_position) < 14.0, "%s; the host: %.1f m from the truck" % [str(r), g.global_position.distance_to(world.truck.global_position)])
	_reports.erase(a)
	_t_phase.rpc_id(a, "crawl")
	var flat := 0.0
	var does := {}
	t = 0.0
	while t < 20.0 and not _reports.has(a):
		await _rsecs(0.1)
		t += 0.1
		flat = maxf(flat, g._wet)
		does[g.model.doing] = int(does.get(g.model.doing, 0)) + 1
	r = _reports.get(a, {})
	_check("crawl: the host sees them swim", flat > 1.0 and does.has("crawl") and (r.get("at", Vector3.INF) as Vector3).distance_to(g.global_position) < 3.0, "lies %.2f, %s, %.1f m apart" % [flat, str(does), (r.get("at", Vector3.INF) as Vector3).distance_to(g.global_position)])
	_t_phase.rpc_id(a, "done")
	await _rsecs(1.5)
	_done()


func _boat_guest() -> void:
	var t := 0.0
	while is_instance_valid(world) and _phase != "done" and t < 160.0:
		await _rsecs(0.05)
		t += 0.05
		if not is_instance_valid(world):
			break
		var p = world.local_player()
		if not _phase in ["take", "go", "wreck", "sink", "crawl"] or p == null:
			continue
		var B = world.anchors["boats"]
		var now := _phase
		_phase = ""
		var said := {}
		match now:
			"take":
				said["gone"] = Smash.items[B._all[2]["idx"]]["broken"]
				said["offered"] = int(B.near(B.at(2).origin + Vector3(0, 1, 0), 3.0)[0]) == 2
				_put(p, B.at(0) * Vector3(0, 1.2, 0), null)
				await _rsecs(0.8)
				world.request_interact()
				await _rsecs(1.2)
				said["kind"] = p.vehicle.kind if p.vehicle != null else ""
				said["hidden"] = not (B._all[0]["stand"].whole as Node3D).visible
			"go":
				p.test_drive = Vector3(1, 0, 0)
				await _rsecs(6.0)
				p.test_drive = Vector3.ZERO
				await _rsecs(1.5)
				said["at"] = p.vehicle.global_position if p.vehicle != null else Vector3.INF
			"wreck":
				var w := 0.0
				while w < 8.0 and p.vehicle != null:
					await _rsecs(0.1)
					w += 0.1
				said["out"] = p.vehicle == null
				await _rsecs(4.0)
				said["y"] = p.global_position.y
				said["swims"] = p.swim.on or p.global_position.y > -0.5
				said["gone"] = Smash.items[B._all[0]["idx"]]["broken"] and int(B._all[0]["state"]) == B.GONE
				said["boats"] = world.vehicles.filter(func(x): return x != null and x.kind == "boat").size()
			"sink":
				var w := 0.0
				while w < 5.0 and p.vehicle == null:
					await _rsecs(0.1)
					w += 0.1
				await _rsecs(0.6)
				_leap = 0.0
				await _flow(p, 30.0, func() -> bool: return p.vehicle == null)
				await _flow(p, 3.0)
				said["out"] = p.vehicle == null
				said["swims"] = p.swim.on
				said["leap"] = _leap
			"crawl":
				await _flow(p, 10.0, func() -> bool: return not p.swim.under)
				p.yaw = PI
				p.pitch = 0.0
				p.test_move = Vector2(0, -1)
				await _rsecs(4.0)
				said["at"] = p.global_position
				p.test_move = Vector2.ZERO
		_t_report.rpc_id(1, said)
	_check("guest: stayed till the end", _phase == "done", "%.0f s" % t)
	_done()


func _horn_host() -> void:
	_check("horn: the guest joins", await _wait_players(2, 90.0), "%d players" % world.players.size())
	await _rsecs(2.0)
	var a: int = _guests()[0]
	var H = world.anchors["headland"]
	var f: Transform3D = H.frame
	var me = world.local_player()
	_put(me, f * Vector3(0.7, 0.2, -4.4), f * Vector3(0.7, 1.6, -30.0))
	var i: int = world.picks.fished("gnome", 4.0, Transform3D(f.basis, f * Vector3(-0.9, 0.5, -5.2)), Vector3.ZERO, Vector3.ZERO)
	world.items[i].spawn = Transform3D(Basis(), f * Vector3(9.0, 1.0, 4.0))
	_reports.erase(a)
	_t_phase.rpc_id(a, "pull")
	var far := 0.0
	var t := 0.0
	while t < 20.0 and not _reports.has(a):
		await _rsecs(0.05)
		t += 0.05
		far = maxf(far, me.global_position.distance_to(H.HORN))
	var r: Dictionary = _reports.get(a, {})
	_check("horn: the guest pulls, the host goes", far > 50.0, "%.0f m" % far)
	_check("horn: ...and the guest sees it go, the gnome too", float(r.get("other", 0.0)) > 50.0 and float(r.get("gnome", 0.0)) > 40.0, str(r))
	_check("horn: both boards say the same", r.get("board", "") == H._board.text and float(H.last[1]) > 50.0, "%s / %s" % [H._board.text.replace("\n", " "), String(r.get("board", "")).replace("\n", " ")])
	_check("horn: whoever pulled it got the prize", int(r.get("money", 0)) > 0 and int(load("res://scripts/career.gd").data.get("blown_prizes", 0)) == 0, "$%d" % int(r.get("money", 0)))
	# the other way round
	_reports.erase(a)
	_t_phase.rpc_id(a, "stand")
	_put(me, f * Vector3(2.1, 0.1, 3.5), f * Vector3(2.1, 1.2, 0.0))
	while t < 45.0 and (world.players[a].global_position.distance_to(f * Vector3(0, 0, -4.85)) > 0.8 or not H.full()):
		await _rsecs(0.1)
		t += 0.1
	await _rsecs(1.0)
	world.request_horn()
	far = 0.0
	for k in 200:
		await _rsecs(0.05)
		far = maxf(far, world.players[a].global_position.distance_to(H.HORN))
		if _reports.has(a):
			break
	r = _reports.get(a, {})
	_check("horn: and off goes the guest", far > 50.0 and float(r.get("self", 0.0)) > 50.0 and H.last[0] == world.players[a].pname, "%.0f m seen, %s; %s" % [far, str(r.get("self")), H.last])
	_t_phase.rpc_id(a, "done")
	await _rsecs(1.5)
	_done()


func _horn_guest() -> void:
	var t := 0.0
	while is_instance_valid(world) and _phase != "done" and t < 160.0:
		await _rsecs(0.05)
		t += 0.05
		if not is_instance_valid(world):
			break
		var p = world.local_player()
		if not _phase in ["pull", "stand"] or p == null:
			continue
		var ph := _phase
		_phase = ""
		var H = world.anchors["headland"]
		var f: Transform3D = H.frame
		var said := {"other": 0.0, "gnome": 0.0, "self": 0.0}
		if ph == "pull":
			_put(p, f * Vector3(2.1, 0.1, 3.5), f * Vector3(2.1, 1.2, 0.0))
			await _rsecs(1.0)
			world.request_horn()
		else:
			_put(p, f * Vector3(0, 0.2, -4.85), f * Vector3(0, 1.6, -30.0))
		var w := 0.0
		while w < (11.0 if ph == "pull" else 30.0):
			await _rsecs(0.05)
			w += 0.05
			said["other"] = maxf(said["other"], world.players[1].global_position.distance_to(H.HORN))
			said["self"] = maxf(said["self"], p.global_position.distance_to(H.HORN))
			for x in world.items:
				if x.kind == "gnome" and not x.sold:
					said["gnome"] = maxf(said["gnome"], x.global_position.distance_to(H.HORN))
			if ph == "stand" and float(said["self"]) > 50.0 and p.global_position.distance_to(H.HORN) < 12.0:
				break
		await _rsecs(1.0)
		said["board"] = H._board.text
		said["money"] = int(load("res://scripts/career.gd").data.get("blown_prizes", 0))
		_t_report.rpc_id(1, said)
	_check("guest: stayed till the end", _phase == "done", "%.0f s" % t)
	_done()


func _picks_guest() -> void:
	var Picks = load("res://scripts/picks.gd")
	var t := 0.0
	while is_instance_valid(world) and _phase != "done" and t < 220.0:
		await _rsecs(0.05)
		t += 0.05
		if not is_instance_valid(world):
			break
		var p = world.local_player()
		if not _phase in ["look", "take", "drop", "claw_right", "claw_drop"] or p == null:
			continue
		var ph := _phase
		_phase = ""
		if ph.begins_with("claw"):
			var C = world.anchors["crates"]
			_put(p, C.pads[ph.trim_prefix("claw_")] + Vector3(0, 0.05, 0), C.CLAW)
			await _rsecs(1.6 if ph == "claw_right" else 0.7)
			_put(p, C.CLAW + Vector3(-1.2, 0.05, -7.6), C.CLAW)
			await _rsecs(0.5)
			var seen := _picks_seen()
			if ph == "claw_drop":
				var w := 0.0
				while w < 8.0 and not (C.state in [C.LIFT, C.CARRY] and C.got >= 0):
					await _rsecs(0.03)
					w += 0.03
				await _rsecs(1.2)
				seen = _picks_seen()
				seen["when"] = world.time
				if C.got >= 0:
					seen["thing"] = world.items[C.got].global_position
					seen["what"] = world.items[C.got].item_name
			_t_report.rpc_id(1, seen)
			continue
		if ph == "take":
			var M = world.anchors["market"]
			var them: Array = world.level_root.get_children().filter(func(b): return Picks.can(b) and b.get_meta("kind") == "gnome" and b.global_position.distance_to(M.plate) < 40.0)
			var g: RigidBody3D = them[0]
			for from: Vector3 in [Vector3(0, 0.1, 1.1), Vector3(1.1, 0.1, 0), Vector3(0, 0.1, -1.1), Vector3(-1.1, 0.1, 0)]:
				_put(p, g.global_position + from, g.global_position + Vector3(0, 0.25, 0))
				await _rsecs(1.0)
				if p.hover_loose() == g:
					break
			p.test_grab = true
			var w := 0.0
			while w < 5.0 and p.grab_item < 0:
				await _rsecs(0.05)
				w += 0.05
			print("PICKS it took %.2f s" % w)
			await _rsecs(1.5)
			var r := _picks_seen()
			r["held"] = p.grab_item >= 0
			_t_report.rpc_id(1, r)
			continue
		if ph == "drop":
			p.test_grab = false
			await _rsecs(1.0)
		_t_report.rpc_id(1, _picks_seen())
	_check("guest: stayed till the end", _phase == "done", "%.0f s" % t)
	_done()


## PIVOT_NET=freight (the host and one guest): the movers' train on a line that bends, the guest at the wheel. Is it
## in the same place on both, bent the same way, with the same things in the same places inside?
func _freight_seen() -> Dictionary:
	var v = world.truck
	var its: Array = []
	for it in world.items:
		its.append(v.global_transform.affine_inverse() * (it as Node3D).global_position)
	return {"line": v.line, "s": v.at_s, "side": v.side, "cab": v.seat_transform(0).origin, "end": (v._off[2] as Transform3D) * Vector3(0, 0, 9), "open": v.ramp_open, "items": its, "seat": world.local_player().seat}


func _freight_host() -> void:
	_check("freight: the guest joins", await _wait_players(2, 90.0), "%d players" % world.players.size())
	await _rsecs(1.0)
	world.load_job(18)
	await _rsecs(6.0)
	var a: int = _guests()[0]
	var ask := func(what: String, secs: float) -> Dictionary:
		_reports.erase(a)
		_t_phase.rpc_id(a, what)
		var t := 0.0
		while t < secs and not _reports.has(a):
			await _rsecs(0.1)
			t += 0.1
		return _reports.get(a, {})
	var v = world.truck
	var z := -3.6
	for it in world.items.slice(0, 5):
		var deep: float = maxf(it.half_extents.x, it.half_extents.z)
		it.global_transform = v.global_transform * Transform3D(Basis(), Vector3(0, v.CAR_FLOOR + 0.05 + it.half_extents.y, z + deep))
		PhysicsServer3D.body_set_state(it.get_rid(), PhysicsServer3D.BODY_STATE_TRANSFORM, it.global_transform)
		z += deep * 2.0 + 0.2
	await _rsecs(1.5)
	var far := func(o: Dictionary, me: Dictionary) -> String:
		if not o.has("s") or o["line"] != me["line"]:
			return "nothing heard, or another line: %s" % str(o).left(120)
		var worst := 0.0
		for i in 5:
			worst = maxf(worst, (o["items"][i] as Vector3).distance_to(me["items"][i]))
		var bad := ""
		for e in [["along the line", absf(float(o["s"]) - float(me["s"])), 1.2], ["the cab", (o["cab"] as Vector3).distance_to(me["cab"]), 1.3], ["the caboose's end", (o["end"] as Vector3).distance_to(me["end"]), 0.25], ["the load", worst, 0.3]]:
			if e[1] > e[2]:
				bad += "%s %.2f m apart; " % [e[0], e[1]]
		return bad
	var o: Dictionary = await ask.call("look", 20.0)
	var bad: String = far.call(o, _freight_seen())
	_check("freight: it stands at the platform, on both", bad == "" and bool(o.get("open")) == v.ramp_open and o.get("side") == v.side, bad)
	v.seats[0] = a
	world._event_all("seat", [a, 0, 0])
	o = await ask.call("go", 60.0)
	var me := _freight_seen()
	_check("freight: the guest drives it", int(o.get("seat", -1)) == 0 and float(o.get("s", 0.0)) > 120.0, "at %.0f m, %.1f m/s" % [me["s"], v.speed])
	await _rsecs(3.0)
	o = await ask.call("look", 20.0)
	me = _freight_seen()
	bad = far.call(o, me)
	_check("freight: out on the bend it's the same on both", bad == "" and absf((me["end"] as Vector3).x) > 0.2, "%s bent %.2f m" % [bad, (me["end"] as Vector3).x])
	v.seats[0] = 0
	world._event_all("seat", [a, -1, 0])
	v.at_s = load("res://scripts/rails.gd").length(v.line) - 40.0
	v._moved = true
	await _rsecs(4.0)
	o = await ask.call("look", 20.0)
	bad = far.call(o, _freight_seen())
	_check("freight: ...and at the other end", bad == "" and o.get("side") == v.side, "%s side %s / %s" % [bad, o.get("side"), v.side])
	_t_phase.rpc_id(a, "done")
	await _rsecs(1.5)
	_done()


func _freight_guest() -> void:
	var t := 0.0
	while is_instance_valid(world) and _phase != "done" and t < 170.0:
		await _rsecs(0.05)
		t += 0.05
		var p = world.local_player() if is_instance_valid(world) else null
		if not _phase in ["look", "go"] or p == null:
			continue
		var ph := _phase
		_phase = ""
		if ph == "go":
			await _rsecs(0.5)
			p.test_drive = Vector3(1, 0, 0)
			var secs := 0.0
			while secs < 45.0 and world.truck.at_s < 190.0:
				await _rsecs(0.1)
				secs += 0.1
			p.test_drive = Vector3(0, 0, 1)
			await _rsecs(5.0)
			p.test_drive = Vector3.ZERO
		_t_report.rpc_id(1, _freight_seen())
	_check("guest: stayed till the end", _phase == "done", "%.0f s" % t)
	_done()


## PIVOT_NET=garage (--freeroam on the host and one guest): the guest sees the host's cars the way they were done up,
## buys something for one at the counter, drives off with nitro, and sells it.
func _garage_host() -> void:
	var Career_ = load("res://scripts/career.gd")
	_check("garage: the guest joins", await _wait_players(2, 90.0), "%d players" % world.players.size())
	await _rsecs(2.0)
	var a: int = _guests()[0]
	var d: Dictionary = Career_.all()
	d["garage"] = [null, {"kind": "car_sedan", "paint": "3c9a5b", "tune": {"paint": 3, "wing": 2, "rims": 7, "own": {"wing": [2], "rims": [7]}}},
		null, {"kind": "car_sport", "paint": "d8452f", "tune": {"wrap": 5, "wrap2": 19, "ride": 2, "own": {"wrap": [5], "ride": [2]}}}, null, null]
	d["truck"] = {"paint": 12, "wrap": 2, "wrap2": 3, "own": {"wrap": [2]}}
	d["money"] = 20000
	var ask := func(what: String, secs: float) -> Dictionary:
		_reports.erase(a)
		_t_phase.rpc_id(a, what)
		var t := 0.0
		while t < secs and not _reports.has(a):
			await _rsecs(0.1)
			t += 0.1
		return _reports.get(a, {})
	world.restart()
	var r: Dictionary = await ask.call("cars", 60.0)
	var mine := _garage_report()
	_check("garage: the guest has the same cars in the same bays", not r.is_empty() and var_to_str(r["cars"]) == var_to_str(mine["cars"]) and (mine["cars"] as Array).size() == 2, "%s\n   %s" % [r.get("cars"), mine["cars"]])
	_check("garage: ...the same truck, and the same money", r.get("truck") == mine["truck"] and int(r.get("bank", -1)) == 20000 and r.get("wish") == mine["wish"], "%s / %s" % [r, mine])
	# onto the turntable with it, the guest at the wheel
	var g = world.garage
	var i: int = g.cars[1]
	var v = world.vehicles[i]
	v.place(g.shop[0] + Vector3(0, 0.1, 0), g.shop[1])
	v.seats[0] = a
	world._event_all("seat", [a, 0, i])
	r = await ask.call("buy", 25.0)
	await _rsecs(0.5)
	var saved: Dictionary = d["garage"][1]
	_check("garage: the guest bought it a cow's coat, nitro and a doorbell", v.tune.get("wrap") == 5 and v.tune.get("nitro") == 2 and v.tune.get("horn") == 6 and v.t_tank > 0.0 and saved["tune"].hash() == v.tune.hash(), "%s, saved %s" % [v.tune, saved])
	_check("garage: ...and both know what's left", int(d["money"]) == int(r.get("bank", -1)) and int(d["money"]) < 20000 and r.get("tune", {}).hash() == v.tune.hash(), "$%d / $%s, %s" % [int(d["money"]), r.get("bank"), r.get("tune")])
	# down the road with the bottle open
	v.place(Vector3(-169.4, 0.2, 240), PI)
	r = await ask.call("nitro", 20.0)
	_check("garage: the guest's nitro is lit, on both machines", bool(r.get("lit", false)) and float(r.get("fast", 0.0)) > 14.0 and float(r.get("left", 9.0)) < v.t_tank - 0.8, str(r))
	# and sold
	v.place(g.shop[0] + Vector3(0, 0.1, 0), g.shop[1])
	var had := int(d["money"])
	r = await ask.call("sell", 20.0)
	await _rsecs(0.5)
	_check("garage: sold; it's gone from both, and the guest's on foot", world.vehicles[i] == null and bool(r.get("gone", false)) and int(d["money"]) > had and d["garage"][1] == null and world.vehicle_of(a) == null, "%s, $%d -> $%d" % [r, had, int(d["money"])])
	# somebody who comes in later gets it all told (the guest leaves and comes back: here just the telling)
	_t_phase.rpc_id(a, "done")
	await _rsecs(1.5)
	_done()


func _garage_report() -> Dictionary:
	var cars: Array = []
	for b in world.garage.cars.size():
		var v = world._vehicle_at(world.garage.cars[b]) if world.garage.cars[b] >= 0 else null
		if v != null:
			cars.append([b, world.garage.cars[b], v.car_kind, v.tune, (v.model.colour as Color).to_html(false), v.extras != null, v.global_position.snapped(Vector3.ONE * 0.2)])
	return {"cars": cars, "truck": world.truck.tune, "bank": world.garage.bank(), "wish": world.garage.wish}


func _garage_guest() -> void:
	var t := 0.0
	while is_instance_valid(world) and _phase != "done" and t < 150.0:
		await _rsecs(0.05)
		t += 0.05
		if not is_instance_valid(world):
			break
		var p = world.local_player()
		if not _phase in ["cars", "buy", "nitro", "sell"] or p == null:
			continue
		var ph := _phase
		_phase = ""
		if ph == "cars":
			await _rsecs(2.5)
			_t_report.rpc_id(1, _garage_report())
		elif ph == "buy":
			for k in 60:
				if p.seat == 0 and world.garage.on_table(p.vehicle):
					break
				await _rsecs(0.05)
			world.garage.open_panel(p)
			var ui = world.hud.tuner
			_check("guest: at the counter", ui != null, "seat %d, on the table %s" % [p.seat, world.garage.on_table(p.vehicle)])
			if ui != null:
				for e in [["wrap", 5], ["nitro", 2], ["horn", 6]]:
					ui._choose(e[0], e[1])
					await _rsecs(0.3)
					ui._buy()
					await _rsecs(0.7)
				ui.close()
				await _rsecs(0.3)
			_t_report.rpc_id(1, {"bank": world.garage.bank(), "tune": p.vehicle.tune if p.vehicle != null else {}, "horn": p.vehicle.horn_sound if p.vehicle != null else ""})
		elif ph == "nitro":
			await _rsecs(1.0)
			var v = p.vehicle
			p.test_drive = Vector3(1, 0, 0)
			await _rsecs(2.0)
			p.test_lift = 1.0
			await _rsecs(1.6)
			var out := {"lit": v.boosting, "fast": v.speed, "left": v.nitro, "at": v.global_position.round()}
			p.test_lift = 0.0
			p.test_drive = Vector3(-1, 0, 0)
			await _rsecs(1.5)
			p.test_drive = Vector3.ZERO
			_t_report.rpc_id(1, out)
		elif ph == "sell":
			for k in 60:
				if world.garage.on_table(p.vehicle):
					break
				await _rsecs(0.05)
			var i: int = world.vehicles.find(p.vehicle)
			world.garage.open_panel(p)
			var ui = world.hud.tuner
			if ui != null:
				ui._sell_it()
				await _rsecs(0.2)
				ui._sell_it()
			await _rsecs(1.2)
			_t_report.rpc_id(1, {"gone": world._vehicle_at(i) == null, "seat": p.seat, "closed": world.hud.tuner == null, "me": p.global_position.round(), "bank": world.garage.bank()})
	_check("guest: stayed till the end", _phase == "done", "%.0f s" % t)
	_done()


func _no_bike_near(at: Vector3) -> bool:
	for b in get_tree().get_nodes_in_group("bicycles") + get_tree().get_nodes_in_group("parked_cars"):
		if (b as Node3D).global_position.distance_to(at) < 9.0:
			return false
	return true


## A guest helps themselves: stands in front of a car till it stops, walks up, E; then a bicycle.
func _town_steal() -> void:
	var p = world.local_player()
	var tr = world.anchors["traffic"]
	var car = null
	var bd := INF
	for c in tr.cars:
		var d: float = (c["body"] as Node3D).global_position.distance_to(p.global_position)
		var bz: Vector3 = (c["body"] as Node3D).global_basis.z
		if Cars.KINDS[c["kind"]].get("big", false):
			continue
		# (and not one that's about to turn off, or on a crossing)
		if c.way == null or c.way.cross >= 0 or c.way.long - c.u < 24.0:
			continue
		# (the host stands in front of one himself, right in the way)
		if world.players.values().any(func(o): return o != p and o.global_position.distance_to((c["body"] as Node3D).global_position) < 13.0):
			continue
		if d > 14.0 and d < bd and maxf(absf(bz.x), absf(bz.z)) > 0.99 and _no_bike_near((c["body"] as Node3D).global_position - bz * 9.0):
			bd = d
			car = c
	var body: Node3D = car["body"]
	_put(p, body.global_position - body.global_basis.z * 9.0 + Vector3(0, 0.1, 0), null)
	await _rsecs(3.0)
	print("  car stops %.1f m away, held %s" % [body.global_position.distance_to(p.global_position), str(car.held)])
	for k in 120:
		if world.vehicle_of(p.peer_id) != null or not is_instance_valid(body):
			break
		var l: Vector3 = body.global_transform.affine_inverse() * p.global_position
		p.test_look_at = body.global_position + Vector3(0, 1.0, 0)
		p.test_move = Vector2(0, -1) if absf(l.z) > float(Cars.KINDS[car["kind"]]["l"]) * 0.5 + 0.7 else Vector2.ZERO
		if k % 20 == 0:
			var hits: Array = []
			for h in p.get_slide_collision_count():
				var sc: KinematicCollision3D = p.get_slide_collision(h)
				if absf(sc.get_normal().y) < 0.7:
					hits.append("%s %s" % [(sc.get_collider() as Node).get_path() if sc.get_collider() is Node else "?", str(sc.get_position())])
			print("  step %d: %.1f m ahead, %.1f aside, held %s %s" % [k, -l.z, l.x, str(car.held), str(hits)])
		if p.test_move == Vector2.ZERO:
			await _rsecs(0.3)
			p.test_interact = true
			await _rsecs(1.0)
		await _rsecs(0.05)
	p.test_move = Vector2.ZERO
	p.test_look_at = null
	var v = world.vehicle_of(p.peer_id)
	_check("guest: in somebody else's car", v != null and v.kind == "car")
	if v != null:
		p.test_drive = Vector3(1, 0, 0)
		await _rsecs(3.0)
		p.test_drive = Vector3(-1, 0, 0)
		await _rsecs(1.5)
		p.test_drive = Vector3.ZERO
		await _rsecs(1.5)
		p.test_interact = true
		await _rsecs(1.0)
		_check("guest: out again, beside it", world.vehicle_of(p.peer_id) == null and p.global_position.distance_to(v.global_position) < 4.5, "%.1f m" % p.global_position.distance_to(v.global_position))
	var bike = null
	bd = INF
	for b in get_tree().get_nodes_in_group("bicycles"):
		# (one with some road ahead of it)
		var d: float = (b as Node3D).global_position.distance_to(p.global_position)
		if d < bd and _clear((b as Node3D).global_position, -(b as Node3D).global_basis.z, 14.0, [b]):
			bd = d
			bike = b
	if bike != null:
		_put(p, bike.global_position - bike.global_basis.x * 0.9 + Vector3(0, 0.3, 0), bike.global_position)
		await _rsecs(1.5)
		p.test_interact = true
		await _rsecs(1.0)
		p.test_look_at = null
		var bv = world.vehicle_of(p.peer_id)
		_check("guest: on a bicycle", bv != null and bv.kind == "bike", "%.1f m away" % bd)
		if bv != null:
			var b0: Vector3 = bv.global_position
			p.test_drive = Vector3(1, 0, 0)
			await _rsecs(3.0)
			p.test_drive = Vector3.ZERO
			_check("guest: pedals off", bv.global_position.distance_to(b0) > 4.0, "%.1f m, from %s to %s" % [bv.global_position.distance_to(b0), str(b0), str(bv.global_position)])


# ---------------------------------------------------------------- screenshots

func _shot(file: String) -> void:
	if DisplayServer.get_name() == "headless":
		await get_tree().process_frame      # (nothing's drawn: there's nothing to keep)
		return
	if _quick:
		for i in 3:                         # (the clouds' and the shadows' last strokes)
			await RenderingServer.frame_post_draw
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


## Something ran into a car of the traffic: it's knocked away with `push` (m/s).
func _ram(car, push: Vector3) -> void:
	var body: Node3D = car["body"]
	var dir := Vector3(push.x, 0, push.z).normalized()
	var side := absf(dir.dot(body.global_basis.x))
	var spec: Dictionary = Cars.KINDS[car["kind"]]
	var at := body.global_position - dir * lerpf(float(spec["l"]), float(spec["w"]), side) * 0.5 + Vector3(0, 0.6, 0)
	world.wreck_traffic(int(car["id"]), body.global_transform, push * 0.85 + Vector3(0, 0.8, 0),
		dir.cross(Vector3.UP) * -push.length() * 0.12 + Vector3(0, 1.2, 0), at, dir, push.length(), 7, world.truck)


## How many times something has gone through a wall so far.
func _cuts() -> int:
	var n := 0
	for b in Shells.bs:
		for f in [b] + b.get("storeys", []):
			var cuts: Dictionary = f.get("cuts", {})
			for k in cuts:
				n += (cuts[k] as Array).size()
	return n


## The panes of the shop at `sp` (its window faces `sn`) go.
func _break_shop(sp: Vector3, sn: Vector3) -> void:
	for e in Shells.near(Vector2(sp.x, sp.z), 1.5):
		world.shells.shatter(e[0], sp + sn * 1.0, 4.5)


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
	_quick = true
	_scam = Camera3D.new()
	_scam.far = Net.FAR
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
	var victim = trf.cars[2]
	var vb: Node3D = victim["body"]
	var vpos: Vector3 = vb.global_position
	var vf: Vector3 = -vb.global_basis.z
	var vside := vf.cross(Vector3.UP).normalized()
	truck.place(vpos + vside * 5.5 + Vector3(0, 0.3, 0), atan2(vside.x, vside.z))
	await _frames(2)
	_ram(victim, -vside * 11.0)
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
	_break_shop(sp, sn)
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
	cam.far = Net.FAR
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
	_break_shop(sp, sn)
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
	var victim = trf.cars[2]
	var vb: Node3D = victim["body"]
	var vf: Vector3 = -vb.global_basis.z
	var vside := vf.cross(Vector3.UP).normalized()
	_put(p, vb.global_position + vf * 9.0 + vside * 6.0 + Vector3(0, 0.1, 0), vb.global_position + Vector3(0, 0.8, 0))
	await _frames(2)
	_ram(victim, -vside * 9.0)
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
	it._prev_vel = Vector3.ZERO   # (being put somewhere isn't a crash)


func _cinema(on: bool, cam: Camera3D, p) -> void:
	world.hud.visible = not on
	_bars.visible = on
	if on:
		cam.make_current()
	else:
		p.camera.make_current()


func _trailer() -> void:
	if Net.has_arg("--trailer3"):
		await _trailer_c()
	elif Net.has_arg("--trailer2"):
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
	_scam.far = Net.FAR
	_scam.fov = 55.0
	world.add_child(_scam)
	_bot(97, "Dana", 2, Vector3(-60, 0.1, -50), 0.0)
	_bot(98, "Kevin", 1, Vector3(-62, 0.1, -50), 0.0)
	_bot(99, "Sam", 3, Vector3(-64, 0.1, -50), 0.0)


## How the story begins (opening.gd): PIVOT_AT="crowd,2;skimp,1.5": pictures of those moments; or nothing, and it runs from
## the first to the last, and once more with somebody holding the key to skip it.
func _look_mayor() -> void:
	var O = load("res://scripts/opening.gd")
	if world.opening == null:
		world.opening = O.new()
		world.opening.world = world
		world.add_child(world.opening)
	var o = world.opening
	await o.rehearse()
	_check("it's on", world.opening == o and not world.can_move() and not world.mouse_captured())
	if OS.get_environment("PIVOT_AT") != "":
		world.hud.visible = true             # (it draws what they say)
		o.set_process(false)
		for a in OS.get_environment("PIVOT_AT").split(";", false):
			var e := a.split(",")
			var from := 0.0
			for s in O.SHOTS:
				if s[0] == e[0]:
					break
				from += float(s[1])
			var at := from + float(e[1])
			o.seek(from + 0.001)
			# (the bubbles and the people need some time to get where they are)
			var u := maxf(0.0, float(e[1]) - 1.2)
			while u < float(e[1]):
				o.seek(from + u)
				u += 0.1
				for b in world.voice.bubbles:
					b["until"] = Net.now() + 30.0      # (a frame takes a second here)
				await _frames(1)
			o.seek(at)
			await _frames(2)
			await _snap("op_%s_%s.png" % [e[0], e[1].replace(".", "")])
		return
	var t0: float = world.time
	var seen := {}
	var was: String = world.hour
	var life := 0.0
	while is_instance_valid(o) and world.opening == o and life < 120.0:
		life += await _tick_secs()
		if is_instance_valid(o) and world.opening == o and o._shot >= 0:
			seen[o.now()] = int(seen.get(o.now(), 0)) + 1
	_check("every shot's been on", seen.size() == O.SHOTS.size(), str(seen.size()))
	_check("it's as long as it says", absf(life - o._length if is_instance_valid(o) else life - 78.0) < 12.0, "%.1f s" % life)
	_check("nobody's job has begun meanwhile", world.time - t0 < 1.0, "%.1f" % (world.time - t0))
	await _secs(1.5)
	_check("it's gone, and the game's on", world.opening == null and world.can_move() and not is_instance_valid(o))
	_check("the sky's as it was", world.hour == was, world.hour)
	_check("one looks out of one's own eyes", get_viewport().get_camera_3d() == world.local_player().camera)
	_check("everybody's back", world._sun.visible and (world.anchors["traffic"] as Node3D).visible)
	o = O.new()
	o.world = world
	world.opening = o
	world.add_child(o)
	await o.rehearse()
	await _secs(1.0)
	o.held = 1.0
	await _secs(2.0)
	_check("skipped", world.opening == null and world.can_move())
	await _secs(2.0)
	_check("and Dot has a word to say about it", not world.sworn_in and world.time > 0.8)


func _tick_secs() -> float:
	await get_tree().process_frame
	return minf(0.1, get_process_delta_time())


## Quick visual checks while building things: PIVOT_LOOK=truck|cars|city|stairs|flat|people
## Writes look_*.png into PIVOT_SHOTS_DIR.
func _look() -> void:
	print("LOOK begins %d ms, %d frames drawn" % [Time.get_ticks_msec(), Engine.get_frames_drawn()])
	_trailer_setup()
	_fp(false)
	_try_env()
	await _secs(0.5)
	print("LOOK set up %d ms, %d frames drawn" % [Time.get_ticks_msec(), Engine.get_frames_drawn()])
	# several at once (PIVOT_LOOK=perf,blink,cab): the world takes minutes to build in software
	for what in OS.get_environment("PIVOT_LOOK").split(","):
		if what == "truck" or what == "":
			await _look_truck()
		elif has_method("_look_" + what):
			await call("_look_" + what)
		else:
			print("no such look: " + what)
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


## PIVOT_LOOK=perf: what each typical view costs. For a row of spots (the cab, streets, the
## stairwell, the islands, the town from the air) prints the objects, draw calls and primitives
## drawn (and again for the shadow maps), the CPU time the renderer took, scripts and physics.
## Also counts what the world is made of. Writes look_perf_*.png too, to see what was measured.
func _look_perf() -> void:
	world.hud.visible = false
	var vp := get_viewport()
	RenderingServer.viewport_set_measure_render_time(vp.get_viewport_rid(), true)
	_census(world)
	var truck = world.truck
	var tb: Transform3D = truck.global_transform
	var x0: float = City.ROAD_X[0]
	var x1: float = City.ROAD_X[City.ROAD_X.size() - 1]
	var z0: float = City.ROAD_Z[0]
	var z1: float = City.ROAD_Z[City.ROAD_Z.size() - 1]
	var mid := Vector3((x0 + x1) * 0.5, 0.0, (z0 + z1) * 0.5)
	var r11: Rect2 = City._block_rect(1, 1)
	var sw := Vector3(r11.position.x - 4.0, 1.7, r11.position.y + 3.0)
	var spots := [
		["cab", tb * Vector3(-0.5, 1.75, -2.95), tb * Vector3(-0.5, 1.6, -40.0), 75.0],
		["lobby", Vector3(0.0, 1.6, -0.9), Vector3(-1.0, 1.3, -8.4), 75.0],
		["flat", Vector3(-11.6, 5.1, -9.6), Vector3(-6.0, 3.8, -2.5), 75.0],
		["old_town", sw, sw + Vector3(0.0, 0.0, 60.0), 75.0],
		["avenue", Vector3(150.0, 2.2, City.ROAD_Z[6] + 2.5), Vector3(300.0, 2.0, City.ROAD_Z[6] + 2.5), 75.0],
		["roof", mid + Vector3(-40.0, 28.0, 60.0), mid + Vector3(40.0, 0.0, -80.0), 70.0],
		["air", mid + Vector3(0.0, 330.0, 420.0), mid, 55.0],
		["port", Vector3(-12.0, 6.0, 372.0), Vector3(80.0, 7.0, 394.0), 70.0],
		["palm_street", Vector3(-268.0, 2.2, -688.0), Vector3(-220.0, 3.0, -745.0), 70.0],
		["cove_street", Vector3(24.0, 2.2, 790.0), Vector3(90.0, 3.0, 850.0), 70.0],
		["islands", Vector3(1350.0, 760.0, -980.0), Vector3(180.0, 0.0, 40.0), 50.0],
		["market", Vector3(313.0, 2.2, 34.5), Vector3(313.0, 2.0, 66.0), 75.0],
		["boxtown", Vector3(646.0, 1.8, 16.0), Vector3(612.0, 3.0, 8.0), 75.0], ["claw", Vector3(605.0, 1.8, 139.5), Vector3(615.0, 4.0, 160.0), 75.0], ["docks", Vector3(655.0, 14.0, 34.0), Vector3(610.0, 2.0, 110.0), 70.0],
		["row", Vector3(-51.5, 2.2, 772.0), Vector3(-51.5, 1.5, 700.0), 75.0], ["cots", Vector3(-126.0, 13.0, 764.0), Vector3(-60.0, 3.0, 806.0), 75.0], ["stools", Vector3(-155.0, 27.9, 819.0), Vector3(-155.0, 27.4, 840.0), 75.0],
		["horn", Vector3(130.0, 20.2, 1050.0), Vector3(139.0, 19.6, 1057.0), 75.0], ["wreck", Vector3(8.0, 4.5, 1089.0), Vector3(24.0, 3.0, 1102.0), 75.0], ["cove", Vector3(-20.0, 14.0, 700.0), Vector3(-40.0, 2.0, 800.0), 70.0],
		["resort", Vector3(-58.0, 2.2, -800.0), Vector3(0.0, 1.5, -800.0), 75.0], ["beds", Vector3(-46.0, 3.4, -790.0), Vector3(-62.0, 0.6, -770.0), 75.0],
		["plots", Vector3(292.0, 2.2, 172.5), Vector3(312.0, 1.0, 172.0), 75.0],
		["kart", Vector3(305.0, 2.0, 275.0), Vector3(327.0, 3.0, 262.0), 75.0],
		["film", Vector3(-200.0, 2.4, 284.0), Vector3(-200.0, 6.0, 322.0), 75.0],
		["lido", Vector3(316.0, 3.6, -99.0), Vector3(316.0, 1.5, -70.0), 80.0],
	]
	const Land = preload("res://scripts/isle.gd")
	for e: Array in [["fields", -592.0, 330.0, -640.0, 250.0], ["corn", -700.0, 250.0, -780.0, 330.0], ["groves", -120.0, -540.0, -190.0, -580.0], ["walls", -66.0, 925.0, -110.0, 935.0]]:
		var a := Vector3(e[1], Land.height(e[1], e[2]) + 2.3, e[2])
		spots.append([e[0], a, Vector3(e[3], a.y - 1.0, e[4]), 75.0])
	for e: Array in [["park_gate", 640.0, 745.0, 745.0, 715.0], ["park_mid", 705.0, 745.0, 760.0, 690.0], ["park_back", 760.0, 690.0, 660.0, 760.0], ["park_south", 705.0, 745.0, 705.0, 850.0], ["park_stop", 575.0, 700.0, 700.0, 740.0]]:
		var a := Vector3(e[1], maxf(0.0, Land.height(e[1], e[2])) + 1.7, e[2])
		spots.append([e[0], a, Vector3(e[3], a.y + 2.0, e[4]), 75.0])
	var only := OS.get_environment("PIVOT_PERF_ONLY")
	if OS.get_environment("PIVOT_PERF_AS") != "":
		# (a small picture, but as detailed in its meshes as one this many lines high)
		vp.mesh_lod_threshold *= float(DisplayServer.window_get_size().y) / OS.get_environment("PIVOT_PERF_AS").to_float()
	print("PERF gfx=%d  %s" % [Net.gfx, str(vp.get_visible_rect().size)])
	print("PERF %-12s %7s %8s %9s | %7s %8s %9s | %6s %6s %6s %6s %5s" % ["spot", "obj", "draws", "prims", "sh_obj", "sh_draw", "sh_prims", "cpu_ms", "gpu_ms", "proc", "phys", "act"])
	var warm := false
	for s in spots:
		if only != "" and not String(s[0]) in only:
			continue
		_shoot_cam(s[1], s[2], s[3])
		if not warm:
			await _frames(30)      # (the buildings round the first one open)
			warm = true
		# PIVOT_PERF_FRAMES=4: fewer frames each (the counts don't change; on a software renderer
		# every frame takes seconds)
		var n := 20
		if OS.get_environment("PIVOT_PERF_FRAMES") != "":
			n = maxi(1, OS.get_environment("PIVOT_PERF_FRAMES").to_int())
		await _frames(24 if n >= 10 else 14)     # (what hides behind what counts from the 10th frame on)
		var acc := {}
		for k in n:
			await RenderingServer.frame_post_draw
			var row := {
				"obj": vp.get_render_info(Viewport.RENDER_INFO_TYPE_VISIBLE, Viewport.RENDER_INFO_OBJECTS_IN_FRAME),
				"draws": vp.get_render_info(Viewport.RENDER_INFO_TYPE_VISIBLE, Viewport.RENDER_INFO_DRAW_CALLS_IN_FRAME),
				"prims": vp.get_render_info(Viewport.RENDER_INFO_TYPE_VISIBLE, Viewport.RENDER_INFO_PRIMITIVES_IN_FRAME),
				"sh_obj": vp.get_render_info(Viewport.RENDER_INFO_TYPE_SHADOW, Viewport.RENDER_INFO_OBJECTS_IN_FRAME),
				"sh_draw": vp.get_render_info(Viewport.RENDER_INFO_TYPE_SHADOW, Viewport.RENDER_INFO_DRAW_CALLS_IN_FRAME),
				"sh_prims": vp.get_render_info(Viewport.RENDER_INFO_TYPE_SHADOW, Viewport.RENDER_INFO_PRIMITIVES_IN_FRAME),
				"cpu": RenderingServer.viewport_get_measured_render_time_cpu(vp.get_viewport_rid()),
				"gpu": RenderingServer.viewport_get_measured_render_time_gpu(vp.get_viewport_rid()),
				"proc": Performance.get_monitor(Performance.TIME_PROCESS) * 1000.0,
				"phys": Performance.get_monitor(Performance.TIME_PHYSICS_PROCESS) * 1000.0,
				"act": Performance.get_monitor(Performance.PHYSICS_3D_ACTIVE_OBJECTS),
			}
			for key in row:
				acc[key] = float(acc.get(key, 0.0)) + float(row[key]) / n
		print("PERF %-12s %7d %8d %9d | %7d %8d %9d | %6.1f %6.1f %6.2f %6.2f %5d" % [s[0], acc.obj, acc.draws, acc.prims, acc.sh_obj, acc.sh_draw, acc.sh_prims, acc.cpu, acc.gpu, acc.proc, acc.phys, acc.act])
		await _shot("look_perf_%s.png" % s[0])
	print("PERF nodes %d  static mem %.0f MB  video mem %.0f MB" % [Performance.get_monitor(Performance.OBJECT_NODE_COUNT), Performance.get_monitor(Performance.MEMORY_STATIC) / 1048576.0, Performance.get_monitor(Performance.RENDER_VIDEO_MEM_USED) / 1048576.0])


## PIVOT_LOOK=passes (start the engine with --gpu-profile): how long each pass of a picture takes, with
## everything there and then without one sort of thing after another (sorted by the shader it's drawn with).
## PIVOT_AT="x,y,z,tx,ty,tz[,fov];...", PIVOT_BY=shader|name, PIVOT_N frames each.
func _look_passes() -> void:
	world.hud.visible = false
	var rd := RenderingServer.get_rendering_device()
	var n := maxi(1, OS.get_environment("PIVOT_N").to_int())
	var by: String = OS.get_environment("PIVOT_BY")
	if OS.get_environment("PIVOT_PERF_AS") != "":
		get_viewport().mesh_lod_threshold *= float(DisplayServer.window_get_size().y) / OS.get_environment("PIVOT_PERF_AS").to_float()
	for at in OS.get_environment("PIVOT_AT").split(";", false):
		var q := at.split_floats(",")
		_shoot_cam(Vector3(q[0], q[1], q[2]), Vector3(q[3], q[4], q[5]), q[6] if q.size() > 6 else 70.0)
		await _frames(6)
		var all: Dictionary = await _passes(rd, n)
		print("PASSES at %s" % at)
		print("PASSES %-34s %s" % ["everything", _pass_text(all)])
		if by == "none":
			continue
		var groups := {}
		var stack: Array = [get_tree().root]
		while not stack.is_empty():
			var nd: Node = stack.pop_back()
			stack.append_array(nd.get_children())
			if not nd is GeometryInstance3D or not (nd as Node3D).is_visible_in_tree():
				continue
			var key := ""
			if by == "name":
				key = String(nd.name).rstrip("0123456789")
			else:
				var m: Material = nd.material_override
				if m == null and nd is MeshInstance3D and nd.mesh != null and nd.mesh.get_surface_count() > 0:
					m = nd.get_active_material(0)
				elif m == null and nd is MultiMeshInstance3D and nd.multimesh != null and nd.multimesh.mesh != null:
					m = nd.multimesh.mesh.surface_get_material(0)
				key = (m as ShaderMaterial).shader.resource_path.get_file() if m is ShaderMaterial and m.shader != null else "standard" if m != null else "none"
				if m is BaseMaterial3D and m.transparency != 0:
					key = "standard, alpha %d" % m.transparency
			if not groups.has(key):
				groups[key] = []
			groups[key].append(nd)
		var rows: Array = []
		if OS.has_environment("PIVOT_ONLY"):
			for key in groups.keys():
				if not key in OS.get_environment("PIVOT_ONLY").split(","):
					groups.erase(key)
		# PIVOT_ALONE=1: each sort all by itself (quicker, and nothing hides behind anything)
		var alone := OS.has_environment("PIVOT_ALONE")
		for key in groups if alone else []:
			for g in groups[key]:
				g.visible = false
		if alone:
			await _frames(2)
			all = await _passes(rd, n)
			print("PASSES %-34s %s" % ["nothing", _pass_text(all)])
		for key in groups:
			for g in groups[key]:
				if is_instance_valid(g):
					g.visible = alone
			await _frames(1)
			var now: Dictionary = await _passes(rd, n)
			for g in groups[key]:
				if is_instance_valid(g):
					g.visible = not alone
			var d := {}
			for k in all:
				d[k] = float(all[k]) - float(now.get(k, 0.0)) if not alone else maxf(0.0, float(now.get(k, 0.0)) - float(all[k]))
			rows.append([d, "%s x%d" % [key, groups[key].size()]])
			print("PASS one %-34s %s" % [rows[-1][1], _pass_text(d)])
		rows.sort_custom(func(a, b): return _pass_sum(a[0]) > _pass_sum(b[0]))
		for r in rows.slice(0, 24):
			print("PASSES %-34s %s" % [String(r[1]).left(34), _pass_text(r[0])])


func _pass_sum(d: Dictionary) -> float:
	var s := 0.0
	for k in d:
		s += d[k]
	return s


func _pass_text(d: Dictionary) -> String:
	var out := "sum %7.0f |" % _pass_sum(d)
	for k in d:
		if absf(d[k]) > 15.0:
			out += " %s %.0f," % [String(k).replace("Render ", "").replace("Process ", "").replace(" Pass", "").left(18), d[k]]
	return out


func _passes(rd: RenderingDevice, n: int) -> Dictionary:
	var out := {}
	await RenderingServer.frame_post_draw
	for i in n:
		await RenderingServer.frame_post_draw
		var c := rd.get_captured_timestamps_count()
		for k in range(0, c - 1):
			var nm := rd.get_captured_timestamp_name(k)
			if nm.begins_with("<") or nm.begins_with(">"):
				continue
			out[nm] = float(out.get(nm, 0.0)) + (rd.get_captured_timestamp_gpu_time(k + 1) - rd.get_captured_timestamp_gpu_time(k)) / 1000000.0 / n
	return out


## PIVOT_LOOK=tris: what the triangles of a view belong to. Hides one sort of thing after another
## and reads the card's counters. PIVOT_AT="x,y,z,tx,ty,tz" (or the spots' names of `perf`).
func _look_tris() -> void:
	world.hud.visible = false
	var vp := get_viewport()
	var tb: Transform3D = world.truck.global_transform
	if OS.get_environment("PIVOT_PERF_AS") != "":
		vp.mesh_lod_threshold *= float(DisplayServer.window_get_size().y) / OS.get_environment("PIVOT_PERF_AS").to_float()
	var spots := {
		"cab": [tb * Vector3(-0.5, 1.75, -2.95), tb * Vector3(-0.5, 1.6, -40.0), 75.0],
		"flat": [Vector3(-11.6, 5.1, -9.6), Vector3(-6.0, 3.8, -2.5), 75.0],
		"port": [Vector3(-12.0, 6.0, 372.0), Vector3(80.0, 7.0, 394.0), 70.0],
		"old_town": [Vector3(-93.0, 1.7, -46.0), Vector3(-93.0, 1.7, 14.0), 75.0],
		"avenue": [Vector3(150.0, 2.2, City.ROAD_Z[6] + 2.5), Vector3(300.0, 2.0, City.ROAD_Z[6] + 2.5), 75.0],
	}
	if OS.get_environment("PIVOT_TRIS_LAND") != "":
		spots = {
			"farm": [Vector3(-742.0, 8.4, -8.0), Vector3(-790.0, 9.0, -60.0), 75.0],
			"road": [Vector3(-560.0, 6.0, -196.0), Vector3(-720.0, 10.0, -250.0), 75.0],
			"village": [Vector3(-592.0, 2.2, 8.0), Vector3(-592.0, 3.0, 60.0), 75.0],
			"forest": [Vector3(-1000.0, 14.0, -120.0), Vector3(-1100.0, 14.0, -140.0), 75.0],
			"hill": [Vector3(-1290.0, 150.0, -250.0), Vector3(-1000.0, 0.0, 300.0), 75.0],
			"snow": [Vector3(738.0, 2.0, -560.0), Vector3(720.0, 4.0, -620.0), 75.0],
			"street": [Vector3(90.0, 1.7, -52.0), Vector3(120.0, 0.2, -54.7), 75.0],
		}
		const Land = preload("res://scripts/isle.gd")
		for e: Array in [["fields", -592.0, 330.0, -640.0, 250.0], ["corn", -700.0, 250.0, -780.0, 330.0], ["groves", -120.0, -540.0, -190.0, -580.0], ["walls", -66.0, 925.0, -110.0, 935.0]]:
			var a := Vector3(e[1], Land.height(e[1], e[2]) + 2.3, e[2])
			spots[e[0]] = [a, Vector3(e[3], a.y - 1.0, e[4]), 75.0]
	if OS.has_environment("PIVOT_AT"):
		var n := OS.get_environment("PIVOT_AT").split_floats(",")
		spots["at"] = [Vector3(n[0], n[1], n[2]), Vector3(n[3], n[4], n[5]), 75.0]
	var groups := {}
	var full := {}
	var stack: Array = [world]
	while not stack.is_empty():
		var nd: Node = stack.pop_back()
		for ch in nd.get_children():
			stack.append(ch)
		if not nd is GeometryInstance3D or not (nd as GeometryInstance3D).is_visible_in_tree():
			continue
		var mesh: Mesh = null
		var times := 1
		if nd is MeshInstance3D:
			mesh = nd.mesh
		elif nd is MultiMeshInstance3D and nd.multimesh != null:
			mesh = nd.multimesh.mesh
			times = nd.multimesh.instance_count
		var key := nd.get_class()
		if nd.has_meta("sort"):
			key = "tiles: " + str(nd.get_meta("sort"))
		elif mesh != null:
			key = mesh.resource_path.get_file()
			if key == "":
				key = mesh.resource_name
			if key == "":
				var up: Node = nd
				var path := ""
				while up != null and up != world:
					if not String(up.name).begins_with("@"):
						path = String(up.name) + "/" + path
					elif up.get_script() != null:
						path = (up.get_script() as Script).resource_path.get_file() + "/" + path
					up = up.get_parent()
				key = mesh.get_class() + " " + path.left(46)
				if key == "ArrayMesh Level/":
					# (nameless ones: by what they're made of)
					var mat: Material = nd.material_override if nd.material_override != null else mesh.surface_get_material(0)
					var mk := "?"
					if mat != null:
						mk = mat.resource_name if mat.resource_name != "" else String(mat.get_meta("tex")) if mat.has_meta("tex") else mat.get_class()
						if mat is ShaderMaterial and mat.shader != null:
							mk = mat.shader.resource_path.get_file()
					var tn: int = 0
					for s in mesh.get_surface_count():
						tn += mesh.surface_get_array_index_len(s) / 3
					key = "%s %s r%d %s" % ["mm" if nd is MultiMeshInstance3D else "one", mk, int(nd.visibility_range_end), str(tn) if nd is MultiMeshInstance3D else ""]
					if nd is MeshInstance3D and nd.cast_shadow == GeometryInstance3D.SHADOW_CASTING_SETTING_ON:
						key += " casts"
			else:
				key = key.get_slice("::", 0)
			if (nd as GeometryInstance3D).cast_shadow == GeometryInstance3D.SHADOW_CASTING_SETTING_SHADOWS_ONLY:
				key = "(shadow) " + key
		if not groups.has(key):
			groups[key] = []
			full[key] = 0
		groups[key].append(nd)
		if mesh is ArrayMesh:
			for s in mesh.get_surface_count():
				var ln: int = mesh.surface_get_array_index_len(s)
				full[key] += (ln if ln > 0 else mesh.surface_get_array_len(s)) / 3 * times
		elif mesh != null:
			full[key] += 100 * times
	var only := OS.get_environment("PIVOT_PERF_ONLY")
	if only == "":
		only = "cab"
	for name in only.split(","):
		var s: Array = spots[name]
		_shoot_cam(s[0], s[1], s[2])
		if OS.get_environment("PIVOT_TRIS_LAND") != "":
			await _frames(30)      # (what grows there has to come up first)
		world.process_mode = Node.PROCESS_MODE_DISABLED
		await _frames(12)
		var read := func() -> Array:
			await RenderingServer.frame_post_draw
			var V := Viewport.RENDER_INFO_TYPE_VISIBLE
			var H := Viewport.RENDER_INFO_TYPE_SHADOW
			return [vp.get_render_info(V, Viewport.RENDER_INFO_DRAW_CALLS_IN_FRAME), vp.get_render_info(V, Viewport.RENDER_INFO_PRIMITIVES_IN_FRAME),
				vp.get_render_info(H, Viewport.RENDER_INFO_DRAW_CALLS_IN_FRAME), vp.get_render_info(H, Viewport.RENDER_INFO_PRIMITIVES_IN_FRAME)]
		# (what's lit by nothing but its own first frame, and labels: out of the count)
		for g in get_tree().root.find_children("*", "Label3D", true, false):
			g.visible = false
		await _frames(6)
		var base: Array = await read.call()
		print("TRIS %s: draws %d prims %d, shadow draws %d prims %d" % [name, base[0], base[1], base[2], base[3]])
		var keys: Array = groups.keys()
		keys.sort_custom(func(a, b): return groups[a].size() > groups[b].size())
		if OS.get_environment("PIVOT_KEYS") == "*":      # (everything, in rough heaps)
			var heaps := {}
			for k: String in keys:
				var shadow := k.begins_with("(shadow) ")
				var h := k.trim_prefix("(shadow) ")
				if h.begins_with("tiles: "):
					h = h.left(30)
				elif h.ends_with(".res") and "_" in h:
					h = h.get_slice("_", 0) + "_*.res"
				elif "Level/Traffic" in h:
					h = "traffic's odds and ends"
				elif h.begins_with("ArrayMesh "):
					h = "/".join(h.split("/").slice(0, 3)).left(34)
				elif h.begins_with("one ") or h.begins_with("mm "):
					h = " ".join(h.split(" ").slice(0, 2))
				if shadow:
					h = "(shadow) " + h
				if not heaps.has(h):
					heaps[h] = []
				heaps[h].append_array(groups[k])
				groups["all " + h] = heaps[h]
				full["all " + h] = int(full.get("all " + h, 0)) + full[k]
			keys = heaps.keys().map(func(h: String) -> String: return "all " + h)
			keys = keys.filter(func(h: String) -> bool: return full[h] > 3000)
			keys.sort_custom(func(a, b): return full[a] > full[b])
			print("TRIS heaps %d: %s" % [keys.size(), ", ".join(PackedStringArray(keys)).left(3000)])
		elif OS.get_environment("PIVOT_KEYS").begins_with("="):      # (one by one, whatever begins like this)
			var how := OS.get_environment("PIVOT_KEYS").trim_prefix("=")
			keys = keys.filter(func(k: String) -> bool: return k.begins_with(how) and full[k] > 2000)
			keys.sort_custom(func(a, b): return full[a] > full[b])
		elif OS.has_environment("PIVOT_KEYS"):      # (only those with one of these in their names)
			var asked := OS.get_environment("PIVOT_KEYS").split(",")
			for a in asked:
				var name2 := "all " + a
				groups[name2] = []
				full[name2] = 0
				for k: String in keys:
					if a in k:
						groups[name2].append_array(groups[k])
						full[name2] += full[k]
			keys = Array(asked).map(func(a: String) -> String: return "all " + a)
		for key in keys.slice(0, int(OS.get_environment("PIVOT_N")) if OS.has_environment("PIVOT_N") else 140):
			var on: Array = []
			for g in groups[key]:
				if is_instance_valid(g) and g.visible:
					on.append(g)
					g.visible = false
			var now: Array = await read.call()
			for g in on:
				g.visible = true
			print("TRIS %-60s x%-5d %9d | %5d %8d | %5d %8d" % [key, on.size(), full[key], base[0] - now[0], base[1] - now[1], base[2] - now[2], base[3] - now[3]])
			if key == keys[0]:
				# (with all of it back it has to be as it was)
				var again: Array = await read.call()
				print("TRIS again: draws %d prims %d, shadow draws %d prims %d" % again)
				base = again
		world.process_mode = Node.PROCESS_MODE_INHERIT


## How many of each heavy kind of node the world holds (meshes, lights, labels, bodies...).
func _census(root: Node) -> void:
	var count := {}
	var shadowed_lights := 0
	var casters := 0
	var no_range := 0
	var mm_inst := 0
	var stack: Array = [root]
	while not stack.is_empty():
		var nd: Node = stack.pop_back()
		var c := nd.get_class()
		count[c] = int(count.get(c, 0)) + 1
		if nd is Light3D and nd.shadow_enabled and not nd is DirectionalLight3D:
			shadowed_lights += 1
		if nd is GeometryInstance3D:
			if nd.cast_shadow != GeometryInstance3D.SHADOW_CASTING_SETTING_OFF:
				casters += 1
			if nd.visibility_range_end <= 0.0:
				no_range += 1
		if nd is MultiMeshInstance3D and nd.multimesh != null:
			mm_inst += nd.multimesh.instance_count
		for ch in nd.get_children():
			stack.append(ch)
	var keys := count.keys()
	keys.sort_custom(func(a, b): return count[a] > count[b])
	var line := ""
	for k in keys.slice(0, 28):
		line += "%s=%d  " % [k, count[k]]
	print("CENSUS " + line)
	print("CENSUS shadow-casting geometry %d, geometry with no visibility range %d, shadowed omni/spot lights %d, multimesh instances %d" % [casters, no_range, shadowed_lights, mm_inst])


## PIVOT_LOOK=left: what the town still draws one by one, and why nothing gathered it up.
func _look_left() -> void:
	var by := {}
	var stack: Array = [world]
	while not stack.is_empty():
		var nd: Node = stack.pop_back()
		for ch in nd.get_children():
			stack.append(ch)
		if not nd is MeshInstance3D or (nd as MeshInstance3D).mesh == null or not (nd as MeshInstance3D).is_visible_in_tree():
			continue
		var mi := nd as MeshInstance3D
		if mi.has_meta("sort") or mi.has_meta("tiles") or mi.get_parent().has_meta("tiles"):
			continue
		var why := ""
		if mi.has_meta("keep"):
			why += "keep "
		if mi.has_meta("smash"):
			why += "smash "
		if mi.has_meta("bit"):
			why += "bit "
		if mi.has_meta("landmark"):
			why += "landmark "
		if not mi.get_groups().is_empty():
			why += "group "
		if mi.get_child_count() > 0:
			why += "parent "
		if mi.get_script() != null:
			why += "script "
		var up: Node = mi.get_parent()
		var path := ""
		while up != null and up != world:
			if up.get_script() != null:
				path = (up.get_script() as Script).resource_path.get_file().get_basename() + "/" + path
				if not "in-script" in why:
					why += "in-script "
			elif not String(up.name).begins_with("@"):
				path = String(up.name).rstrip("0123456789") + "/" + path
			else:
				path = up.get_class().left(4) + "/" + path
			up = up.get_parent()
		var mat: Material = mi.material_override if mi.material_override != null else mi.get_active_material(0)
		var mk := "?"
		if mat != null:
			mk = mat.resource_name if mat.resource_name != "" else String(mat.get_meta("tex")) if mat.has_meta("tex") else mat.get_class().left(8)
			if mat is ShaderMaterial and (mat as ShaderMaterial).shader != null:
				mk = (mat as ShaderMaterial).shader.resource_path.get_file().get_basename()
		var ab := mi.global_transform.basis.get_scale().abs() * mi.mesh.get_aabb().size
		var big := maxf(ab.x, maxf(ab.y, ab.z))
		var key := "%s | %s | %s | %s| r%d %s" % [path.left(70), mi.mesh.get_class() if mi.mesh.resource_path == "" else mi.mesh.resource_path.get_file().left(30), mk.left(24), why, int(mi.visibility_range_end),
			"casts" if mi.cast_shadow == GeometryInstance3D.SHADOW_CASTING_SETTING_ON else "only shadow" if mi.cast_shadow == GeometryInstance3D.SHADOW_CASTING_SETTING_SHADOWS_ONLY else ""]
		if not by.has(key):
			by[key] = [0, 0.0, {}, mi.global_position]
		by[key][0] += 1
		by[key][1] += big
		by[key][2][mi.mesh.get_instance_id()] = true
	var keys: Array = by.keys()
	keys.sort_custom(func(a, b): return by[a][0] > by[b][0])
	for k in keys.slice(0, int(OS.get_environment("PIVOT_N")) if OS.has_environment("PIVOT_N") else 90):
		print("LEFT %5d  %4d meshes  %5.1f m  %s  (%d, %d, %d)" % [by[k][0], (by[k][2] as Dictionary).size(), by[k][1] / by[k][0], k, by[k][3].x, by[k][3].y, by[k][3].z])


## PIVOT_LOOK=linked: are small things drawn by themselves where their tile already shows them?
func _look_linked() -> void:
	world.hud.visible = false
	var vp := get_viewport()
	vp.mesh_lod_threshold *= float(DisplayServer.window_get_size().y) / 1080.0
	_shoot_cam(Vector3(-93.0, 1.7, -46.0), Vector3(-93.0, 1.7, 14.0), 75.0)
	var eye := Vector3(-93.0, 1.7, -46.0)
	world.process_mode = Node.PROCESS_MODE_DISABLED
	await _frames(14)
	var read := func() -> String:
		await RenderingServer.frame_post_draw
		return "%d draws, %d triangles" % [vp.get_render_info(Viewport.RENDER_INFO_TYPE_VISIBLE, Viewport.RENDER_INFO_DRAW_CALLS_IN_FRAME), vp.get_render_info(Viewport.RENDER_INFO_TYPE_VISIBLE, Viewport.RENDER_INFO_PRIMITIVES_IN_FRAME)]
	print("LINKED at first: ", await read.call())
	for n in 12:
		await _frames(4)
		print("LINKED %d ms, frame %d: %s" % [Time.get_ticks_msec(), Engine.get_frames_drawn(), await read.call()])
	# (how finely it's worked out what hides behind what, and how much that finds)
	for rays: int in [512, 1024, 2048, 4096, 8192, 512]:
		RenderingServer.viewport_set_occlusion_rays_per_thread(rays)
		await _frames(14)
		print("LINKED %5d rays a thread: %s" % [rays, await read.call()])
	if OS.has_environment("PIVOT_RAYS"):
		return
	var mids := {}
	for g in world.find_children("*", "MeshInstance3D", true, false):
		if g.has_meta("sort") and String(g.get_meta("sort")).begins_with("Things"):
			mids[g.mesh.get_rid()] = g
	var sets := {"in a tile that shows": [], "in a tile that doesn't": [], "in no tile": [], "in a room": []}
	for p in world.find_children("*", "Node3D", true, false):
		if not p.has_meta("prop") or not p.has_node("Merged") or not (p.get_node("Merged") as Node3D).is_visible_in_tree():
			continue
		var one: MeshInstance3D = p.get_node("Merged")
		if not p.has_meta("tiles"):
			var up: Node = p
			while up != null and up != world and not String(up.name).begins_with("Open_"):
				up = up.get_parent()
			sets["in a room" if up != null and up != world else "in no tile"].append(one)
			continue
		var mid: MeshInstance3D = mids[p.get_meta("tiles")[0]["rid"]]
		var d := eye.distance_to((mid.global_transform * mid.get_aabb()).get_center())
		sets["in a tile that shows" if d > mid.visibility_range_begin else "in a tile that doesn't"].append(one)
	for k in sets:
		for g in sets[k]:
			g.visible = false
		var now: String = await read.call()
		for g in sets[k]:
			g.visible = true
		print("LINKED %-26s %5d hidden: %s, back: %s" % [k, sets[k].size(), now, await read.call()])
	world.process_mode = Node.PROCESS_MODE_INHERIT


## PIVOT_LOOK=loose: which small things have left the tiles (tiles.gd) without anybody touching them,
## some seconds after the town's there. (Headless.)
func _look_loose() -> void:
	for sec in [0.0, 1.0, 4.0]:
		await get_tree().create_timer(maxf(0.1, sec)).timeout
		var by := {}
		var n := 0
		for p in world.find_children("*", "Node3D", true, false):
			if not p.has_meta("prop") or not p.has_node("Merged") or not p.get_node("Merged").has_meta("keep"):
				continue
			n += 1
			if p.has_meta("tiles"):
				continue
			var k := str(p.get_meta("prop"))
			by[k] = by.get(k, [0, p.global_position])
			by[k][0] += 1
		var sum := 0
		for k in by:
			sum += by[k][0]
		print("LOOSE after %.0f s: %d of %d" % [sec, sum, n])
		for k in by:
			print("LOOSE   %4d %s at %s" % [by[k][0], k, by[k][1]])


## PIVOT_LOOK=vis: what a few typical views draw, by what it is (no renderer needed: in the
## camera's frustum and within its draw distance). PIVOT_VIS_SPOT=cab,old_town,flat,roof
## PIVOT_VIS_SHADOW=1: the shadow casters all round instead, as far as the shadows go.
func _look_vis() -> void:
	var shadows := OS.get_environment("PIVOT_VIS_SHADOW") != ""
	var tb: Transform3D = world.truck.global_transform
	var r11: Rect2 = City._block_rect(1, 1)
	var sw := Vector3(r11.position.x - 4.0, 1.7, r11.position.y + 3.0)
	var x0: float = City.ROAD_X[0]
	var x1: float = City.ROAD_X[City.ROAD_X.size() - 1]
	var z0: float = City.ROAD_Z[0]
	var z1: float = City.ROAD_Z[City.ROAD_Z.size() - 1]
	var mid := Vector3((x0 + x1) * 0.5, 0.0, (z0 + z1) * 0.5)
	var spots := {
		"cab": [tb * Vector3(-0.5, 2.35, -2.9), tb * Vector3(-0.5, 2.0, -40.0), 75.0],
		"old_town": [sw, sw + Vector3(0.0, 0.0, 60.0), 75.0],
		"flat": [Vector3(-11.6, 5.1, -9.6), Vector3(-6.0, 3.8, -2.5), 75.0],
		"roof": [mid + Vector3(-40.0, 28.0, 60.0), mid + Vector3(40.0, 0.0, -80.0), 70.0],
	}
	var tris_of := {}
	var want := OS.get_environment("PIVOT_VIS_SPOT")
	if want == "":
		want = "cab,old_town"
	for name in want.split(","):
		if not spots.has(name):
			continue
		var s: Array = spots[name]
		_shoot_cam(s[0], s[1], s[2])
		await _frames(2)
		var cam := get_viewport().get_camera_3d()
		var planes: Array = cam.get_frustum()
		var eye := cam.global_position
		var by := {}
		var tot := [0, 0, 0, 0]
		var stack: Array = [world]
		while not stack.is_empty():
			var nd: Node = stack.pop_back()
			for ch in nd.get_children():
				stack.append(ch)
			if not nd is GeometryInstance3D:
				continue
			var gi := nd as GeometryInstance3D
			if not gi.is_visible_in_tree() or gi is Label3D and gi.text == "":
				continue
			var over = gi.get_meta("under") if gi.has_meta("under") else null
			if over != null and is_instance_valid(over) and eye.distance_to((over as Node3D).global_transform * (over as MeshInstance3D).get_aabb().get_center()) >= (over as MeshInstance3D).visibility_range_begin:
				continue      # (its tile stands in for it)
			var ab: AABB = gi.global_transform * gi.get_aabb()
			var d := eye.distance_to(ab.get_center())
			if gi.visibility_range_end > 0.0 and d > gi.visibility_range_end + gi.visibility_range_end_margin:
				continue
			var out: bool = shadows and (gi.cast_shadow == GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
				or d - ab.size.length() * 0.5 > world._sun.directional_shadow_max_distance)
			for pl in planes if not shadows else []:
				var pn: Vector3 = (pl as Plane).normal
				var v := Vector3(ab.position.x if pn.x > 0.0 else ab.end.x, ab.position.y if pn.y > 0.0 else ab.end.y, ab.position.z if pn.z > 0.0 else ab.end.z)
				if (pl as Plane).distance_to(v) > 0.0:
					out = true
					break
			if out:
				continue
			var surfs := 1
			var mesh: Mesh = null
			if gi is MeshInstance3D:
				mesh = (gi as MeshInstance3D).mesh
			elif gi is MultiMeshInstance3D and (gi as MultiMeshInstance3D).multimesh != null:
				mesh = (gi as MultiMeshInstance3D).multimesh.mesh
			var tris := 0
			if mesh != null:
				surfs = mesh.get_surface_count()
				if not tris_of.has(mesh):
					var levels: Array = []   # per surface: [[error, triangles], ...]
					for si in surfs:
						var am := mesh as ArrayMesh
						if am == null:
							levels.append([[0.0, (mesh.surface_get_arrays(si)[Mesh.ARRAY_INDEX] as PackedInt32Array).size() / 3]])
							continue
						var whole: int = am.surface_get_array_index_len(si) if am.surface_get_array_index_len(si) > 0 else am.surface_get_array_len(si)
						var lv: Array = [[0.0, whole / 3]]
						var wide := am.surface_get_array_len(si) > 65535
						for ld in RenderingServer.mesh_get_surface(am.get_rid(), si).get("lods", []):
							lv.append([ld["edge_length"], (ld["index_data"] as PackedByteArray).size() / (4 if wide else 2) / 3])
						levels.append(lv)
					tris_of[mesh] = levels
				# the level the engine would pick from here (a pixel's error on a 1920 screen)
				var near_d := maxf(0.0, d - ab.size.length() * 0.5) if ab.size.length() < 60.0 else 0.0
				var allow := near_d * 2.0 * tan(deg_to_rad(float(s[2]) * 0.5)) * (16.0 / 9.0) / 1920.0 / gi.lod_bias
				for lv in tris_of[mesh]:
					var pick: int = lv[0][1]
					for l in lv:
						if float(l[0]) <= allow:
							pick = mini(pick, l[1])
					tris += pick
				if gi is MultiMeshInstance3D:
					var vis: int = (gi as MultiMeshInstance3D).multimesh.visible_instance_count
					tris *= vis if vis >= 0 else (gi as MultiMeshInstance3D).multimesh.instance_count
			var key := ""
			var a: Node = gi.get_parent()
			var depth := 0
			while a != null and depth < 5 and key == "":
				if a.has_meta("proxy"):
					key = "car proxy"
				elif a.has_meta("kind"):
					key = "kind:" + str(a.get_meta("kind"))
				elif a.scene_file_path != "" and a != world and not a.scene_file_path.ends_with("main.tscn"):
					key = "scene:" + a.scene_file_path.get_file()
				a = a.get_parent()
				depth += 1
			if key == "":
				var what := ""
				if mesh != null and mesh.get_surface_count() > 0:
					var sm := mesh.surface_get_material(0)
					if gi.material_override != null:
						sm = gi.material_override
					what = mesh.resource_name if mesh.resource_name != "" else (sm.resource_name if sm != null and sm.resource_name != "" else (sm.get_class() if sm != null else mesh.get_class()))
				key = "%s %s" % [gi.get_class().replace("Instance3D", ""), what]
				if gi.has_meta("sort"):
					key = "tiles: " + str(gi.get_meta("sort"))
				elif OS.get_environment("PIVOT_VIS_DETAIL") != "":
					# (the names above it that somebody gave it)
					var pn := ""
					var up: Node = gi
					while up != null and up != world:
						var un := String(up.name).rstrip("0123456789_")
						if not un.begins_with("@") and un != "" and un != "Level":
							pn = un.left(12) + ("/" + pn if pn != "" else "")
						elif up.get_script() != null:
							pn = (up.get_script() as Script).resource_path.get_file().get_basename() + ("/" + pn if pn != "" else "")
						up = up.get_parent()
					key += " <%s>%s%s%s %s" % [pn.left(40), " keep" if gi.has_meta("keep") else "", " smash" if gi.has_meta("smash") else "",
						" kids" if gi.get_child_count() > 0 else "", mesh.get_class() if mesh != null else ""]
					var sz := (gi.get_aabb().size * gi.global_transform.basis.get_scale()).length()
					key += " " + ("big" if sz > 20.0 else ("mid" if sz > 6.0 else "small"))
					if gi.visibility_range_end > 0.0:
						key += " r%d" % int(gi.visibility_range_end)
			var e: Array = by.get(key, [0, 0, 0, 0])
			e[0] += 1
			e[1] += surfs
			e[3] += tris
			tot[3] += tris
			if gi.cast_shadow != GeometryInstance3D.SHADOW_CASTING_SETTING_OFF:
				e[2] += surfs
			by[key] = e
			tot[0] += 1
			tot[1] += surfs
			if gi.cast_shadow != GeometryInstance3D.SHADOW_CASTING_SETTING_OFF:
				tot[2] += surfs
		var keys := by.keys()
		var col := 3 if OS.get_environment("PIVOT_VIS_TRIS") != "" else 1   # (sorted by triangles, or by surfaces)
		keys.sort_custom(func(x, y): return by[x][col] > by[y][col])
		print("VIS %s: %d instances, %d surfaces, %d casting shadows, %d k triangles" % [name, tot[0], tot[1], tot[2], tot[3] / 1000])
		for k in keys.slice(0, 32 if OS.get_environment("PIVOT_N") == "" else int(OS.get_environment("PIVOT_N"))):
			print("VIS   %-96s %6d inst %6d surf %6d shadow %6d ktri" % [str(k).left(96), by[k][0], by[k][1], by[k][2], by[k][3] / 1000])


## PIVOT_LOOK=small (headless): meshes under PIVOT_UNDER (Walkup) that have no draw distance or aren't
## in anybody's tiles, by what they hang on.
func _look_small() -> void:
	await _frames(3)
	var under: Node = world.find_child(OS.get_environment("PIVOT_UNDER") if OS.has_environment("PIVOT_UNDER") else "Walkup", true, false)
	var by := {}
	for mi in under.find_children("*", "GeometryInstance3D", true, false):
		if not mi.is_visible_in_tree() or mi.visibility_range_end > 0.0 or mi is Label3D and mi.text == "" or mi.has_meta("under"):
			continue
		var path := ""
		var up: Node = mi
		while up != under and up != null:
			path = "%s%s/" % [String(up.name).rstrip("0123456789").left(24), ":" + up.get_class() if String(up.name).begins_with("@") == false else ""] + path
			up = up.get_parent()
		var m: Material = mi.material_override if mi.material_override != null else (mi.get_active_material(0) if mi is MeshInstance3D and mi.mesh != null and mi.mesh.get_surface_count() > 0 else null)
		var key := "%s  %s %s %s" % [path, mi.get_class() if not mi is MeshInstance3D or mi.mesh == null else mi.mesh.get_class(), m.get_class() if m != null else "-", "casts" if mi.cast_shadow != 0 else ""]
		if not by.has(key):
			var body: Node = mi.get_parent()
			while body != under and not body is CollisionObject3D:
				body = body.get_parent()
			by[key] = [0, mi.get_aabb().size, "%s %s %s" % [mi.global_position.snappedf(0.1), body.get_script().resource_path.get_file() if body.get_script() != null else "", body.get_meta_list()]]
		by[key][0] += 1
	var keys := by.keys()
	keys.sort_custom(func(a, b): return by[a][0] > by[b][0])
	for k in keys.slice(0, 60):
		print("SMALL x%-4d %s  %s  %s" % [by[k][0], k, by[k][1].snappedf(0.01), by[k][2]])


## PIVOT_LOOK=cpu (headless, with --fixed-fps 60: then nothing waits for the clock): what a tick and
## a frame cost, all in all and script by script (each is stopped for a moment, and what's saved
## against the moments before and after is its share). PIVOT_AT=x,y,z puts you somewhere else.
func _look_cpu() -> void:
	var first := _Clock.new()
	var last := _Clock.new()
	first.process_priority = -100000
	first.process_physics_priority = -100000
	last.process_priority = 100000
	last.process_physics_priority = 100000
	last.first = first
	add_child(first)
	add_child(last)
	if OS.get_environment("PIVOT_AT") != "":
		var a := OS.get_environment("PIVOT_AT").split_floats(",")
		_put(world.local_player(), Vector3(a[0], a[1], a[2]), null)
	await _frames(150)
	var kinds := {}
	var stack: Array = [world]
	while not stack.is_empty():
		var nd: Node = stack.pop_back()
		for ch in nd.get_children():
			stack.append(ch)
		var sc: Script = nd.get_script()
		if sc != null and nd != self and (nd.is_processing() or nd.is_physics_processing()):
			var path := sc.resource_path.get_file()
			if path == "":
				path = "(%s)" % String(nd.name).rstrip("0123456789@")
			if not kinds.has(path):
				kinds[path] = []
			kinds[path].append([nd, nd.is_processing(), nd.is_physics_processing()])
	var n := 40
	await last.measure(self, n)
	var base: Array = await last.measure(self, 120)
	print("CPU all of it %.2f ms: scripts %.2f ms a tick, physics %.2f ms a tick, scripts %.2f ms a frame; moving bodies %d" % [base[3], base[0], base[2], base[1],
		Performance.get_monitor(Performance.PHYSICS_3D_ACTIVE_OBJECTS)])
	var rows: Array = []
	base = await last.measure(self, n)
	for k in kinds:
		for e in kinds[k]:
			(e[0] as Node).set_process(false)
			(e[0] as Node).set_physics_process(false)
		var now: Array = await last.measure(self, n)
		for e in kinds[k]:
			if is_instance_valid(e[0]):
				(e[0] as Node).set_process(e[1])
				(e[0] as Node).set_physics_process(e[2])
		var then: Array = await last.measure(self, n)
		var s: Array = range(4).map(func(q): return (base[q] + then[q]) * 0.5 - now[q])
		rows.append([s[0] + s[1], k, kinds[k].size(), s[0], s[1], s[3]])
		base = then
	rows.sort_custom(func(a, b): return a[0] > b[0])
	for r in rows:
		print("CPU   %-22s x%-4d %6.2f ms a tick %6.2f ms a frame, all in all %6.2f" % [r[1], r[2], r[3], r[4], r[5]])
	# and with none of them
	for k in kinds:
		for e in kinds[k]:
			if is_instance_valid(e[0]):
				(e[0] as Node).set_process(false)
				(e[0] as Node).set_physics_process(false)
	base = await last.measure(self, 120)
	print("CPU without scripts %.2f ms: %.2f a tick, physics %.2f, %.2f a frame" % [base[3], base[0], base[2], base[1]])


## PIVOT_LOOK=prof (headless, with the engine's own -d --ignore-error-breaks): what every single function costs, by the
## engine's profiler, while standing about (PIVOT_AT) or, with PIVOT_DRIVE=1, driving down a street. PIVOT_N: ticks.
func _look_prof() -> void:
	var p = world.local_player()
	if OS.get_environment("PIVOT_AT") != "":
		var a := OS.get_environment("PIVOT_AT").split_floats(",")
		_put(p, Vector3(a[0], a[1], a[2]), null)
	var drives := OS.get_environment("PIVOT_DRIVE") != ""
	_fp(true)        # (what's near the camera is what costs: it has to be where the player is)
	if drives:
		var v = world.truck
		v.place(Vector3(City.ROAD_X[1] + 3.0, 0.1, City.ROAD_Z[6] - 40.0), 0.0)
		world._event_all("seat", [p.peer_id, 0, 0])
		v.seats[0] = p.peer_id
		p.test_drive = Vector3(0.75, 0, 0)
	await _frames(int(OS.get_environment("PIVOT_WAIT")) if OS.has_environment("PIVOT_WAIT") else 150)
	var n := maxi(int(OS.get_environment("PIVOT_N")), 60)
	var ticks := Engine.get_physics_frames()
	var frames := Engine.get_process_frames()
	print("PROF begins")
	EngineDebugger.profiler_enable("scripts", true)
	var t0 := Time.get_ticks_usec()
	var tp := 0.0
	var tf := 0.0
	var all: Array[float] = []
	var was := t0
	for k in n:
		await get_tree().process_frame
		tp += Performance.get_monitor(Performance.TIME_PROCESS)
		tf += Performance.get_monitor(Performance.TIME_PHYSICS_PROCESS)
		all.append((Time.get_ticks_usec() - was) / 1000.0)
		was = Time.get_ticks_usec()
	EngineDebugger.profiler_enable("scripts", false)
	all.sort()
	# (with --fixed-fps 60 and nothing drawn: one step of the physics and one of everything else a frame)
	print("PROF wall %.2f ms a frame (middle %.2f, 99%% %.2f, longest %.2f); process %.2f, physics %.2f; %d bodies awake, %d pairs, %d islands" % [
		(was - t0) / 1000.0 / n, all[n / 2], all[n * 99 / 100], all[n - 1], tp / n * 1000.0, tf / n * 1000.0,
		Performance.get_monitor(Performance.PHYSICS_3D_ACTIVE_OBJECTS), Performance.get_monitor(Performance.PHYSICS_3D_COLLISION_PAIRS), Performance.get_monitor(Performance.PHYSICS_3D_ISLAND_COUNT)])
	var Fk = load("res://scripts/folk.gd")
	var kinds := {}
	for f in Fk._close:
		var k := "%s%s%s" % ["seen " if f.is_visible_in_tree() else "hidden ", "still " if f.still else "", str(f.get_parent().name).rstrip("0123456789@")]
		kinds[k] = kinds.get(k, 0) + 1
	print("PROF people: %d, near %d: %s" % [Fk.all.size(), Fk._close.size(), kinds])
	print("PROF ends: %d ticks, %d frames; camera %.0f m from the player, at %s" % [Engine.get_physics_frames() - ticks, Engine.get_process_frames() - frames, get_viewport().get_camera_3d().global_position.distance_to(p.global_position), p.global_position.round()])


## PIVOT_LOOK=smooth (headless, with --max-fps 144): does what's drawn glide? Speeds from one
## picture to the next, of the car on its own and as the camera sees it, against the physics' steps.
func _look_smooth() -> void:
	var p = world.local_player()
	var rides: Array = []
	if world.truck != null and not world.free_roam:
		rides.append(world.truck)
	for want in (["traffic"] if world.free_roam else []):
		var tr = world.anchors.get("traffic")
		var body: Node3D = tr.cars[0]["body"]
		_put(p, body.global_position - body.global_basis.x * 1.75 + Vector3(0, 0.3, 0), body.global_position)
		await _frames(2)
		p.test_look_at = null
		p.test_interact = true
		await _frames(5)
		rides.append(world.vehicle_of(p.peer_id))
	for v in rides:
		if v == null:
			print("SMOOTH no ride")
			continue
		if world.vehicle_of(p.peer_id) != v:
			_put(p, v.door_position(0) + Vector3(0, 0.1, 0), null)
			await _secs(0.3)
			p.test_look_at = null
			p.test_interact = true
			await _secs(0.8)
		var road := _clear_road(v)
		v.place(road[0], road[1])
		await _secs(0.6)
		for phase in [["pulling away", Vector3(1, 0, 0), 2.0], ["at speed", Vector3(1, 0, 0), 3.0], ["turning", Vector3(0.5, 0.5, 0), 1.5], ["braking", Vector3(-1, 0, 0), 1.5]]:
			p.test_drive = phase[1]
			var eye := _Eye.new()
			eye.p = p
			eye.v = v
			eye.process_priority = 100000
			add_child(eye)
			await _rsecs(float(phase[2]))
			var rows: Array = eye.rows
			eye.queue_free()
			var worst := [0.0, 0.0, 0.0, 0.0]
			var n := 0
			var same := 0
			for i in range(2, rows.size()):
				var a: Array = rows[i - 2]
				var b: Array = rows[i - 1]
				var c: Array = rows[i]
				var d1 := float(b[0]) - float(a[0])
				var d2 := float(c[0]) - float(b[0])
				if d1 < 0.05 or d2 < 0.05:
					continue
				n += 1
				# (how much the speed on the screen changes from one picture to the next, in m/s)
				worst[0] = maxf(worst[0], ((c[1] - b[1]) / d2 - (b[1] - a[1]) / d1).length() * 60.0)
				worst[1] = maxf(worst[1], ((c[2] - b[2]) / d2 - (b[2] - a[2]) / d1).length() * 60.0)
				worst[2] = maxf(worst[2], ((c[3] - b[3]) / d2 - (b[3] - a[3]) / d1).length() * 60.0)
				worst[3] = maxf(worst[3], ((c[4] - b[4]) / d2 - (b[4] - a[4]) / d1).length() * 60.0)
				if (c[3] as Vector3).is_equal_approx(b[3]):
					same += 1
			print("SMOOTH %s %-12s %3d pictures, %.1f m/s: jumps in speed: drawn %.2f, seen by the camera %.2f, the raw steps %.2f m/s (%d pictures nothing moved); view %.2f rad/s" % [
				v.kind, phase[0], n, rows[rows.size() - 1][5], worst[0], worst[1], worst[2], same, worst[3]])
		p.test_drive = Vector3.ZERO


## PIVOT_LOOK=hitch: which moments of the game make a picture late? Crashes, wrecks, breaking
## things, menus: the longest frames of each, and (with a renderer) the shaders compiled on the spot.
var _hw: _Watch

func _look_hitch() -> void:
	_hw = _Watch.new()
	_hw.process_priority = -100000
	add_child(_hw)
	var p = world.local_player()
	if OS.has_environment("PIVOT_WARM"):
		var w0 := Time.get_ticks_msec()
		Net.warm.gather()
		var w1 := Time.get_ticks_msec()
		var worst := 0
		var t := 0
		while true:
			t = Time.get_ticks_msec()
			var all: bool = Net.warm.work(0.0)
			worst = maxi(worst, Time.get_ticks_msec() - t)
			if all:
				break
		print("WARM asked in %d ms, all ready in %d ms, the longest one %d ms" % [w1 - w0, Time.get_ticks_msec() - w0, worst])
	Art.watch = true
	await _rsecs(2.0)
	await _hitch("standing still", 2.0)
	# a car from the traffic
	var tr = world.anchors.get("traffic")
	var body: Node3D = tr.cars[0]["body"]
	_put(p, body.global_position - body.global_basis.x * 1.75 + Vector3(0, 0.3, 0), body.global_position)
	await _frames(2)
	p.test_look_at = null
	p.test_interact = true
	await _hitch("taking a car", 1.0)
	var v = world.vehicle_of(p.peer_id)
	if v == null:
		print("HITCH no car")
		return
	v.place(Vector3(-150.0, 0.35, 332.2), -PI * 0.5)
	p.test_drive = Vector3(1, 0, 0)
	await _hitch("driving through the town", 8.0)
	p.test_drive = Vector3.ZERO
	# into walls: one of each kind of building
	var bs: Array = world.anchors.get("buildings", [])
	var kinds := {}
	for bi in bs.size():
		var b: Dictionary = bs[bi]
		var kd: String = str(b["kind"]) + "/" + str(b.get("shop_kind", "")).left(8)
		if kinds.has(b["kind"]) and (kinds.size() >= 6 or b["kind"] == "house"):
			continue
		if kinds.has(kd) or not is_instance_valid(b["body"]):
			continue
		var run := _run_up(b, 30.0)
		if run.is_empty():
			continue
		kinds[kd] = true
		kinds[b["kind"]] = true
		var c: Vector3 = run[0]
		var n: Vector3 = run[1]
		v.place(c + n * 14.0 + Vector3(0, 0.3, 0), atan2(n.x, n.z))
		await _rsecs(0.8)
		v.launch(-n * 17.0)
		p.test_drive = Vector3(1, 0, 0)
		await _hitch("into a wall (%s)" % kd, 1.6)
		p.test_drive = Vector3.ZERO
		await _rsecs(0.4)
		if kinds.size() >= 8:
			break
	# a parked car, a car in the traffic
	var best = null
	for cb in get_tree().get_nodes_in_group("parked_cars"):
		var z: Vector3 = (cb as Node3D).global_basis.z
		if _clear((cb as Node3D).global_position + z * 3.0, z, 16.0, [cb]):
			best = cb
			break
	if best != null:
		var z: Vector3 = best.global_basis.z
		v.place(best.global_position + z * 12.0 + Vector3(0, 0.3, 0), atan2(z.x, z.z))
		await _rsecs(0.6)
		v.launch(-z * 16.0)
		await _hitch("into a parked car", 1.5)
	var tc: Node3D = tr.cars[3]["body"]
	var tz: Vector3 = tc.global_basis.z
	v.place(tc.global_position + tz * 9.0 + Vector3(0, 0.3, 0), atan2(tz.x, tz.z))
	v.launch(-tz * 20.0)
	await _hitch("into a car of the traffic", 1.5)
	# trees and lamp posts
	var Sm = load("res://scripts/smash.gd")
	var seen := {}
	for e in Sm.items:
		if seen.has(e["kind"]) or e["broken"]:
			continue
		seen[e["kind"]] = true
		var at: Vector3 = e["pos"]
		v.place(at + Vector3(0, 0.4, 7.0), 0.0)
		v.launch(Vector3(0, 0, -17.0))
		await _hitch("through a " + str(e["kind"]), 0.9)
		if seen.size() > 9:
			break
	# the pause menu, and out of the car
	world.hud._pause_root.visible = true
	await _hitch("pause menu", 1.0)
	world.hud._pause_root.visible = false
	p.test_interact = true
	await _hitch("getting out", 1.0)


func _hitch(what: String, secs: float) -> void:
	_hw.begin()
	Net.spent.clear()
	var ticks := Engine.get_physics_frames()
	await _rsecs(secs)
	_hw.report(what)
	if Net.spent.is_empty():
		return
	var top: Array = []
	for k in Net.spent:
		top.append([Net.spent[k] / 1000.0, k])
	top.sort_custom(func(a, b): return a[0] > b[0])
	var n: float = maxf(Engine.get_physics_frames() - ticks, 1)
	var bodies := 0
	for b in get_tree().root.find_children("*", "RigidBody3D", true, false):
		if not b.sleeping and not b.freeze:
			bodies += 1
	print("SPENT  a tick: ", ", ".join(top.slice(0, 8).map(func(e): return "%s %.2f" % [e[1], e[0] / n])),
		"; physics %.2f ms, awake bodies %d, nodes %d" % [Performance.get_monitor(Performance.TIME_PHYSICS_PROCESS) * 1000.0, bodies, get_tree().get_node_count()])


## The time from one frame to the next, and what of it the scripts, the physics took.
class _Watch extends Node:
	var last := 0
	var ms: Array = []
	var pipes := []

	func _process(_d: float) -> void:
		var now := Time.get_ticks_usec()
		if last > 0:
			ms.append((now - last) / 1000.0)
		last = now

	func _pipes() -> Array:
		var out: Array = []
		for k in [RenderingServer.RENDERING_INFO_PIPELINE_COMPILATIONS_CANVAS, RenderingServer.RENDERING_INFO_PIPELINE_COMPILATIONS_MESH, RenderingServer.RENDERING_INFO_PIPELINE_COMPILATIONS_SURFACE,
				RenderingServer.RENDERING_INFO_PIPELINE_COMPILATIONS_DRAW, RenderingServer.RENDERING_INFO_PIPELINE_COMPILATIONS_SPECIALIZATION]:
			out.append(RenderingServer.get_rendering_info(k))
		return out

	func begin() -> void:
		ms.clear()
		last = 0
		pipes = _pipes()

	func report(what: String) -> void:
		var b := ms.duplicate()
		b.sort()
		b.reverse()
		var now := _pipes()
		var d: Array = []
		for i in now.size():
			d.append(now[i] - pipes[i])
		print("HITCH %-34s %4d frames, median %5.1f ms, longest %s   shaders canvas/mesh/surface/draw/special %s" % [what, ms.size(), b[b.size() / 2] if b.size() > 0 else 0.0,
			str(b.slice(0, 5).map(func(x): return snappedf(x, 0.1))), str(d)])


## Notes what's on the screen, once everybody else has moved.
class _Eye extends Node:
	var p
	var v
	var rows: Array = []

	func _process(_d: float) -> void:
		var cx: Transform3D = Art.shown(p.camera)
		var vx: Transform3D = Art.shown(v)
		rows.append([Engine.get_physics_frames() + Engine.get_physics_interpolation_fraction(), vx.origin, cx.affine_inverse() * vx.origin,
			v.global_position, cx.basis.get_euler(), v.speed])


## The outer half of the town's last street: no traffic there. [position, yaw]
func _clear_road(_v) -> Array:
	return [Vector3(-150.0, 0.35, 332.2), -PI * 0.5]


## Two of these, before and after every other script: what lies between is the scripts' time.
class _Clock extends Node:
	var first: Node
	var tick_at := 0
	var frame_at := 0
	var ticks: Array = []
	var frames: Array = []
	var steps: Array = []
	var wholes: Array = []
	var _done := 0

	func _physics_process(_d: float) -> void:
		tick_at = Time.get_ticks_usec()
		if first != null:
			ticks.append(tick_at - first.tick_at)
			_done = tick_at

	func _process(_d: float) -> void:
		frame_at = Time.get_ticks_usec()
		if first != null:
			frames.append(frame_at - first.frame_at)
			if _done > 0:
				steps.append(first.frame_at - _done)   # (the physics step comes right after the scripts' tick)
				_done = 0

	## [scripts a tick, scripts a frame, the physics' step, everything: from one tick to the next] in ms.
	func measure(who: Node, n: int) -> Array:
		ticks.clear()
		frames.clear()
		steps.clear()
		wholes.clear()
		var was := 0
		for i in n:
			await who.get_tree().physics_frame
			var now := Time.get_ticks_usec()
			if was > 0:
				wholes.append(now - was)
			was = now
		return [_mid(ticks), _mid(frames), _mid(steps), _mid(wholes)]

	func _mid(a: Array) -> float:
		if a.is_empty():
			return 0.0
		var b := a.duplicate()
		b.sort()
		return b[b.size() / 2] / 1000.0


## PIVOT_LOOK=lamps: what each lamp that casts shadows has to draw (six times over) whenever
## anything moves in its light.
func _look_lamps() -> void:
	await _frames(4)
	var lamps: Array = []
	var casters: Array = []
	var stack: Array = [world]
	while not stack.is_empty():
		var nd: Node = stack.pop_back()
		for ch in nd.get_children():
			stack.append(ch)
		if nd is OmniLight3D and (nd as OmniLight3D).shadow_enabled:
			lamps.append(nd)
		elif nd is GeometryInstance3D and (nd as GeometryInstance3D).is_visible_in_tree() \
				and (nd as GeometryInstance3D).cast_shadow != GeometryInstance3D.SHADOW_CASTING_SETTING_OFF:
			casters.append(nd)
	for l in lamps:
		var lamp := l as OmniLight3D
		var r := lamp.omni_range
		var box := AABB(lamp.global_position - Vector3.ONE * r, Vector3.ONE * r * 2.0)
		var by := {}
		var n := 0
		var masked := 0
		var all_tris := 0
		for c in casters:
			var gi := c as GeometryInstance3D
			var ab: AABB = gi.global_transform * gi.get_aabb()
			if not ab.intersects(box):
				continue
			if gi.layers & lamp.shadow_caster_mask == 0:
				masked += 1
				continue
			var mesh: Mesh = null
			if gi is MeshInstance3D:
				mesh = (gi as MeshInstance3D).mesh
			elif gi is MultiMeshInstance3D and (gi as MultiMeshInstance3D).multimesh != null:
				mesh = (gi as MultiMeshInstance3D).multimesh.mesh
			var surfs := mesh.get_surface_count() if mesh != null else 1
			var mat: Material = gi.material_override if gi.material_override != null else (mesh.surface_get_material(0) if mesh != null and mesh.get_surface_count() > 0 else null)
			var one := mesh.get_aabb().size.length() if mesh != null else 0.0
			var up: Node = gi
			while up.get_parent() != null and up.get_parent() != world and up.get_parent().name != "Level":
				up = up.get_parent()
			var key := "%s %s %s%s <%s> %s" % [gi.get_class().replace("Instance3D", ""), mat.get_class().left(8) if mat != null else "-",
				"smash " if gi.has_meta("smash") else "", "keep " if gi.has_meta("keep") else "", String(up.name).rstrip("0123456789_@").left(16),
				"<0.35" if one < 0.35 else ("<0.7" if one < 0.7 else ("<1.5" if one < 1.5 else "big"))]
			var tris := 0
			var am := mesh as ArrayMesh
			for si in surfs if mesh != null else 0:
				if am != null:
					tris += (am.surface_get_array_index_len(si) if am.surface_get_array_index_len(si) > 0 else am.surface_get_array_len(si)) / 3
				else:
					tris += (mesh.surface_get_arrays(si)[Mesh.ARRAY_INDEX] as PackedInt32Array).size() / 3
			if gi is MultiMeshInstance3D and (gi as MultiMeshInstance3D).multimesh != null:
				tris *= (gi as MultiMeshInstance3D).multimesh.instance_count
			var e: Array = by.get(key, [0, 0, 0])
			e[0] += 1
			e[1] += surfs
			e[2] += tris
			by[key] = e
			n += surfs
			all_tris += tris
		var keys := by.keys()
		keys.sort_custom(func(x, y): return by[x][2] > by[y][2])
		print("LAMP at %v range %.1f: %d surfaces, %d k triangles in its light, six times over (%d kept out)" % [lamp.global_position, r, n, all_tris / 1000, masked])
		for k in keys.slice(0, 14):
			print("LAMP   %-62s %5d inst %5d surf %5d ktri" % [k, by[k][0], by[k][1], by[k][2] / 1000])


## PIVOT_LOOK=census: what the 60 000 meshes are. Groups every mesh instance by the model (or
## builder) it belongs to, with how many cast shadows and how many sit in smashable props.
## Vehicles run into each other, and one stands on another: a van into the truck's side; a car on
## the ship's deck while it sails.
func _look_bump() -> void:
	var p = world.local_player()
	var tr = world.truck
	tr.place(Vector3(100, 0.3, 73.3), PI / 2)
	var made: Array = []
	for k in ["car_van", "car"]:
		var c = load("res://scripts/car_vehicle.gd").new()
		c.configure(k, Color("#E8C547"))
		c.setup(world, true)
		world.level_root.add_child(c)
		world.vehicles.append(c)
		made.append(c)
	var van = made[0]
	van.place(Vector3(100, 0.3, 90.0), 0.0)
	made[1].place(Vector3(140, 0.3, 90.0), 0.0)
	_put(p, Vector3(110, 0.1, 80), null)
	await _secs(1.5)
	_check("they stand still beside each other", van.linear_velocity.length() < 0.2 and tr.linear_velocity.length() < 0.2, "%s %s" % [van.linear_velocity, tr.linear_velocity])
	var was: Vector3 = tr.global_position
	van.linear_velocity = Vector3(0, 0, -15.0)
	var most := 0.0
	for i in 90:
		await get_tree().physics_frame
		most = maxf(most, tr.linear_velocity.length())
	_check("a van runs into the truck's side", van.global_position.z > 74.0 and most > 0.7 and van.crashes > 0 and tr.crashes > 0,
			"van at %s, the truck got %.1f m/s and moved %.2f m, crashes %d / %d" % [van.global_position, most, was.distance_to(tr.global_position), van.crashes, tr.crashes])
	var ship = null
	for v in world.vehicles:
		if v != null and v.kind == "ship":
			ship = v
	if ship != null:
		var car = made[1]
		var deck: Vector3 = ship.global_transform * Vector3(0, 4.0, 0)
		var q := PhysicsRayQueryParameters3D.create(deck + Vector3(0, 3, 0), deck - Vector3(0, 8, 0), 2)
		var hit: Dictionary = world.get_world_3d().direct_space_state.intersect_ray(q)
		print("BUMP deck at ", hit.get("position", "nowhere"), " ship at ", ship.global_position)
		if not hit.is_empty():
			car.place((hit["position"] as Vector3) + Vector3(0, 0.25, 0), ship.global_rotation.y)
			await _secs(2.0)
			var rel0: Vector3 = ship.to_local(car.global_position)
			var from: Vector3 = ship.global_position
			for i in 420:
				var fw: Vector3 = -ship.global_basis.z
				ship.linear_velocity = Vector3(fw.x, 0, fw.z).normalized() * minf(6.0, i * 0.03) + Vector3(0, ship.linear_velocity.y, 0)
				await get_tree().physics_frame
			var rel1: Vector3 = ship.to_local(car.global_position)
			_check("a car rides along on the ship's deck", rel0.distance_to(rel1) < 1.5 and ship.global_position.distance_to(from) > 8.0,
					"the ship went %.1f m, the car slid %.2f m; now at %s" % [ship.global_position.distance_to(from), rel0.distance_to(rel1), rel1])
	print("BUMP DONE")


## Two cars meet, tick by tick, from the side: how close do they get, and do they stay together?
## PIVOT_TOUCH=head,side,rear,corner,traffic,wall (what), PIVOT_SPEED=12, PIVOT_WITH=car_sedan (or truck).
func _look_touch() -> void:
	var tr = world.anchors["traffic"]
	var Crash = load("res://scripts/crash.gd")
	var with: String = OS.get_environment("PIVOT_WITH") if OS.get_environment("PIVOT_WITH") != "" else "car_sedan"
	var speed := float(OS.get_environment("PIVOT_SPEED")) if OS.get_environment("PIVOT_SPEED") != "" else 12.0
	var what: String = OS.get_environment("PIVOT_TOUCH") if OS.get_environment("PIVOT_TOUCH") != "" else "head,side,rear,corner,traffic"
	var parked: Array = get_tree().get_nodes_in_group("parked_cars")
	var shots := DisplayServer.get_name() != "headless"
	_blind(true)
	_put(world.local_player(), Vector3(100, 0.1, 82), null)
	var n := 0
	for w in what.split(","):
		var v = world.truck
		if with != "truck":
			v = load("res://scripts/car_vehicle.gd").new()
			v.configure(with, Color("#E8C547"))
			v.setup(world, true)
			world.level_root.add_child(v)
			world.vehicles.append(v)
		var b: Node3D = null
		var car = null
		var spot := Vector3(100, 0.05, 73.3)
		var dir := Vector3(-1, 0, 0)
		if w == "traffic":
			for c in tr.cars:
				var a: Vector3 = tr._along(c, 0.0, 0.0)
				var f: Vector3 = tr._along(c, 26.0, 0.0)
				if c.kind == "car_sedan" and a.distance_to(f) > 25.8 and a.length() < 260.0:
					car = c
					break
			b = car["body"]
			dir = b.global_basis.z
			spot = b.global_position
		elif w != "wall":
			for q in parked:
				if is_instance_valid(q) and q.kind == "car_sedan" and not q.has_meta("used"):
					b = q
					break
			b.set_meta("used", true)
			tr.clear(spot, 40.0)
			var yaw: float = {"head": -PI / 2, "rear": PI / 2, "side": 0.0, "corner": -PI / 2 + 0.5}.get(w, 0.0)
			b.global_transform = Transform3D(Basis(Vector3.UP, yaw), spot + (Vector3(0, 0, 0.9) if w == "corner" else Vector3.ZERO))
			b.reset_physics_interpolation()
		if w == "wall":
			var house: Dictionary = world.anchors["buildings"][int(OS.get_environment("PIVOT_WALL")) if OS.get_environment("PIVOT_WALL") != "" else 5]
			var run := _run_up(house)
			spot = run[0]
			dir = -(run[1] as Vector3)
		v.place(spot - dir * (speed * 0.75 + 5.0) + Vector3(0, 0.25, 0), atan2(-dir.x, -dir.z))
		await get_tree().physics_frame
		await _secs(0.5)
		var side := dir.cross(Vector3.UP)
		var mid := spot + Vector3(0, 0.75, 0)
		await _frames(3)
		_blind(true)
		var t0 := Time.get_ticks_msec()
		var from: Vector3 = v.global_position
		v.linear_velocity = dir * speed
		var seen := -1
		var line := ""
		for i in 160:
			await get_tree().physics_frame
			if car != null and not is_instance_valid(b):
				b = tr.wrecks[tr.wrecks.size() - 1] if tr.wrecks.size() > 0 else null
			var gap := INF
			if b != null and is_instance_valid(b):
				var qa: PackedVector2Array = Crash._lay(v.global_transform, Crash.plan_of(v))
				var qb: PackedVector2Array = Crash._lay(b.global_transform, Crash.plan_of(b) if b is RigidBody3D else Crash.plan(car["kind"]))
				gap = _apart_by(qa, qb)
			elif w == "wall":
				gap = (spot - (v.global_transform * Vector3(0, 0, -v.hull_e.z + v.hull_c.z))).dot(dir)
			if gap < speed / 60.0 + 0.05 and seen < 0:
				seen = i
				line = "TOUCH %s %s %.0f m/s:" % [w, with, speed]
			if seen >= 0:
				if (i - seen) < 12 or (i - seen) % 10 == 0:
					line += " %+.2f(%.1f|%.1f)" % [gap, v.linear_velocity.length(), b.linear_velocity.length() if b is RigidBody3D else 0.0]
				if shots and i - seen < 14 and (i - seen) % 2 == 0 or shots and i - seen in [20, 40]:
					mid = v.global_transform * Vector3(0, 0.75, -v.hull_e.z + v.hull_c.z)
					_shoot_cam(mid + side * 6.4 + dir * -0.6 + Vector3(0, 1.1, 0), mid + dir * 0.4, 42.0)
					await _snap("touch_%d_%s_%02d.png" % [n, w, i - seen])
			if seen >= 0 and i - seen > 50:
				break
		print("TOUCH took %d ms" % (Time.get_ticks_msec() - t0))
		print(line if line != "" else "TOUCH %s never got there (from %s to %s)" % [w, from, v.global_position])
		n += 1
		if with != "truck":
			world.vehicles[world.vehicles.find(v)] = null
			v.queue_free()
		if b != null and is_instance_valid(b) and b is RigidBody3D:
			b.global_position += Vector3(0, -60, 0)
			b.freeze = true
		await _frames(3)
	_blind(false)
	print("TOUCH DONE")


## Straight through a row of houses, foot on the floor: what does it cost? PIVOT_WITH=truck,car_sedan (which),
## PIVOT_SPEED=20, PIVOT_ROW=0 (which row, the longest first), PIVOT_SNAP=1 (pictures).
func _look_plough() -> void:
	var p = world.local_player()
	var bs: Array = world.anchors["buildings"]
	var speed := float(OS.get_environment("PIVOT_SPEED")) if OS.get_environment("PIVOT_SPEED") != "" else 20.0
	var rows: Array = []
	for i in bs.size():
		if bs[i]["kind"] != "house" and not String(bs[i]["kind"]).contains("house"):
			continue
		for d: Vector2 in [Vector2(1, 0), Vector2(-1, 0), Vector2(0, 1), Vector2(0, -1)]:
			var c: Vector2 = (bs[i]["rect"] as Rect2).get_center()
			var on: Array = []
			var size: Vector2 = (bs[i]["rect"] as Rect2).size
			var face: Vector2 = c - d * (absf(d.x) * size.x + absf(d.y) * size.y) * 0.5
			if not _clear(Vector3(face.x, 1.35, face.y) - Vector3(d.x, 0, d.y) * 0.6, -Vector3(d.x, 0, d.y), 24.0, []):
				continue
			for j in bs.size():
				var r: Rect2 = bs[j]["rect"]
				var q := r.get_center() - c
				if absf(q.dot(Vector2(-d.y, d.x))) < 2.5 and q.dot(d) >= 0.0 and q.dot(d) < 90.0:
					on.append(j)
			if on.size() >= 3:
				rows.append([on.size(), i, d])
	rows.sort_custom(func(a, b): return a[0] > b[0])
	var pick := int(OS.get_environment("PIVOT_ROW"))
	print("PLOUGH rows %d, first %s" % [rows.size(), rows.slice(0, 6)])
	var shots := OS.get_environment("PIVOT_SNAP") != ""
	_blind(true)
	var which: String = OS.get_environment("PIVOT_WITH") if OS.get_environment("PIVOT_WITH") != "" else "truck"
	for with in which.split(","):
		var row: Array = rows[pick]
		pick += 1
		var d := Vector3(row[2].x, 0, row[2].y)
		var r: Rect2 = bs[row[1]]["rect"]
		var c := Vector3(r.get_center().x, 0, r.get_center().y)
		var spot := c - d * (absf(d.x) * r.size.x + absf(d.z) * r.size.y) * 0.5
		var v = world.truck
		if with != "truck":
			v = load("res://scripts/car_vehicle.gd").new()
			v.configure(with, Color("#C0392B"))
			v.setup(world, true)
			world.level_root.add_child(v)
			world.vehicles.append(v)
		v.place(spot - d * 16.0 + Vector3(0, 0.3, 0), atan2(-d.x, -d.z))
		await _secs(0.4)
		_put(p, v.door_position(0) + Vector3(0, 0.1, 0), null)
		await _secs(0.2)
		p.test_interact = true
		await _secs(0.7)
		v.place(spot - d * 16.0 + Vector3(0, 0.3, 0), atan2(-d.x, -d.z))
		await get_tree().physics_frame
		p.test_drive = Vector3(1, 0, 0)
		v.linear_velocity = d * speed
		var was := speed
		var cuts := _cuts()
		var line := "PLOUGH %s (%s) from %s:" % [with, "driven" if v.driver() == p.peer_id else "NOBODY IN IT", bs[row[1]]["kind"]]
		var still := 0
		for i in 900:
			await get_tree().physics_frame
			var now: float = v.linear_velocity.length()
			var went: float = (v.global_position - spot).dot(d)
			if _cuts() > cuts:
				cuts = _cuts()
				var last: Dictionary = world.shells.last
				line += "\n   %5.1f m  #%d wall %d %s: %.1f -> %.1f m/s" % [went, last["b"], last["k"], bs[last["b"] & 4095].get("kind", ""), was, now]
			if shots and i % 9 == 0 and i < 160:
				var mid: Vector3 = v.global_transform * v.hull_c
				_shoot_cam(mid + d.cross(Vector3.UP) * 13.0 - d * 3.0 + Vector3(0, 6.0, 0), mid + d * 2.0, 60.0)
				await _snap("plough_%s_%03d.png" % [with, i])
			if was - now > 1.5 and v._hit_frame >= Engine.get_physics_frames() - 2:
				line += "\n   %5.1f m  hit %s (%s) at %s: %.1f -> %.1f" % [went, v._hit_obj, (str(v._hit_obj.get_path()) + " wall %s" % v._hit_obj.get_meta("wall", "-")) if v._hit_obj is Node else "", v.to_local(v._hit_pos).snapped(Vector3.ONE * 0.01), was, now]
			was = now
			still = still + 1 if now < 0.7 else 0
			if still > 40 or went > 130.0:
				line += "\n   ends %.1f m from the first wall, %.1f m/s, after %.1f s" % [went, now, i / 60.0]
				break
		print(line)
		p.test_drive = Vector3.ZERO
		await _secs(0.3)
		p.test_interact = true
		await _secs(0.5)
	_blind(false)
	print("PLOUGH DONE")


## DOUG at work. PIVOT_DIG=drive,arm,ground,wall,hold,swat (all of them if there's nothing), PIVOT_EYES=1: pictures through
## the driver's eyes rather than from behind.
func _look_dig() -> void:
	var p = world.local_player()
	var env := OS.get_environment("PIVOT_DIG")
	var only: PackedStringArray = env.split(",") if env != "" else PackedStringArray(["drive", "arm", "ground", "wall", "hold", "swat"])
	var shots := DisplayServer.get_name() != "headless"
	var v = load("res://scripts/digger.gd").new()
	v.configure("excavator", Color("#F2B21C"))
	v.setup(world, true)
	world.level_root.add_child(v)
	world.vehicles.append(v)
	var yard := YARD
	v.place(yard, 0.0)
	await _frames(10)
	world._event_all("seat", [p.peer_id, 0, world.vehicles.size() - 1])
	v.seats[0] = p.peer_id
	if shots:
		_fp(true)
		world.hud.visible = true
		if OS.get_environment("PIVOT_EYES") != "":
			p.flip_view()
	_blind(true)
	p.test_aim = yard + Vector3(0, 0.1, -5.5)
	await _ticks(60)
	print("DIG stands at %s, leans %.3f, springs %s, heavy %.0f, swing %.2f pin %s tip %.0f" % [v.global_position, v.global_basis.y.y, v._comp, v.mass, v.swing, v.pin, rad_to_deg(v.tip)])
	_check("stands on its tracks", v.global_basis.y.y > 0.995 and absf(v.global_position.y) < 0.12 and v.linear_velocity.length() < 0.05, str(v.linear_velocity.length()))
	if "drive" in only:
		var from: Vector3 = v.global_position
		p.test_drive = Vector3(1, 0, 0)
		await _ticks(150)
		var went: Vector3 = v.global_position - from
		_check("goes forwards", v.speed > 4.4 and v.speed < 5.8 and went.z < -8.0 and absf(went.x) < 0.6, "%.1f m/s, %s" % [v.speed, went])
		p.test_drive = Vector3(0, 0, 0)
		await _ticks(80)
		from = v.global_position
		var yaw0: float = v.rotation.y
		p.test_drive = Vector3(0, 1, 0)
		await _ticks(120)
		var turned := wrapf(v.rotation.y - yaw0, -PI, PI)
		_check("turns on the spot", turned < -1.2 and turned > -2.2 and v.global_position.distance_to(from) < 0.5, "%.2f rad, %.2f m off" % [turned, v.global_position.distance_to(from)])
		p.test_drive = Vector3.ZERO
		await _ticks(40)
		from = v.global_position
		await _ticks(60)
		_check("stands still", v.global_position.distance_to(from) < 0.02, "%.3f" % v.global_position.distance_to(from))
		p.test_drive = Vector3(-1, 0, 0)
		await _ticks(90)
		_check("backs up", v.speed < -2.8, "%.1f m/s" % v.speed)
		p.test_drive = Vector3.ZERO
		await _ticks(50)
	if "arm" in only:
		v.place(yard, 0.4)
		await _ticks(30)
		for q in [Vector3(0, 0, -5.5), Vector3(-5.0, 0, 0), Vector3(3.2, 0, 3.4), Vector3(0.5, 0, -3.2), Vector3(0, 0, -12)]:
			p.test_aim = yard + (q as Vector3)
			await _ticks(200)
			var at: Vector3 = v._mid_of(v.bucket()).origin
			var a: float = Vector2(at.x - v.global_position.x, at.z - v.global_position.z).angle_to(Vector2(p.test_aim.x - v.global_position.x, p.test_aim.z - v.global_position.z))
			_check("the bucket's where one looks", absf(a) < 0.06 and at.y > 0.5, "%s: %.1f degrees off, %.1f m out, %.1f up" % [q, rad_to_deg(a), Vector2(at.x - v.global_position.x, at.z - v.global_position.z).length(), at.y])
	if "ground" in only:
		v.place(yard, 0.0)
		p.test_aim = yard + Vector3(1.0, -0.1, -5.6)
		await _ticks(150)
		var low := INF
		var out: Array = []
		p.test_dig = 1
		for i in 130:
			await get_tree().physics_frame
			if i == 6:
				p.test_dig = 0
			var tooth: Vector3 = v.bucket() * Vector3(0, -0.08, -1.18)
			low = minf(low, tooth.y)
			if i % 10 == 0:
				out.append("%.1f/%.1f/%.0f" % [v.pin.x, v.pin.y, rad_to_deg(v.tip)])
			if shots and i in [4, 18, 40, 70, 100]:
				await _snap("ground_%03d.png" % i)
		print("DIG ground: teeth down to %.2f, %s" % [low, ", ".join(out)])
		_check("it takes a bite out of the ground", v.heap == 1.0 and v._pits.size() > 0 and low < -0.05 and low > -0.6, "%.2f deep" % low)
		p.test_aim = yard + Vector3(-5.2, -0.1, -1.0)
		await _ticks(130)
		p.test_dig = 2
		await _ticks(4)
		p.test_dig = 0
		await _ticks(12)
		if shots:
			await _snap("tipped.png")
		_check("and tips it out", v.heap == 0.0)
	if "wall" in only:
		await _dig_walls(v, p, shots)
	if "hold" in only:
		v.place(yard, 0.0)
		var car = _dig_car(yard + Vector3(0.4, 0.1, -5.4), 0.3)
		await _ticks(30)
		p.test_aim = car.global_position + Vector3(0, 1.4, 0)
		await _ticks(140)
		# (down on it, till it touches, and take hold)
		p.test_aim = car.global_position + Vector3(0, 0.2, 0)
		await _ticks(60)
		p.test_dig = 2
		await _ticks(6)
		p.test_dig = 0
		_check("takes hold of a car", v.held == car, "%s; the bucket's %.1f m from it" % [v.held, v._mid_of(v.bucket()).origin.distance_to(car.global_position)])
		p.test_aim = yard + Vector3(0, 2.5, -5.4)
		await _ticks(130)
		if shots:
			await _snap("hold_0.png")
		_check("and up it goes", car.global_position.y > 1.0, "%.2f m up, leans %.2f" % [car.global_position.y, v.global_basis.y.y])
		p.test_aim = yard + Vector3(-5.0, 2.0, 1.0)
		await _ticks(200)
		if shots:
			await _snap("hold_1.png")
		_check("and round it goes", car.global_position.x < yard.x - 3.0, str(car.global_position - yard))
		_check("without falling over", v.global_basis.y.y > 0.97, "%.3f" % v.global_basis.y.y)
		p.test_dig = 2
		await _ticks(4)
		p.test_dig = 0
		await _ticks(100)
		if shots:
			await _snap("hold_2.png")
		_check("and down again", v.held == null and car.global_position.y < 0.6, "%.2f m up" % car.global_position.y)
		Art.put_down(car, Transform3D(Basis(), yard + Vector3(20, 0.2, 0)))
	if "swat" in only:
		v.place(yard, 0.0)
		var car = _dig_car(yard + Vector3(-0.4, 0.1, -5.6), 1.2)
		await _ticks(30)
		p.test_aim = car.global_position + Vector3(0, 1.4, 0)
		await _ticks(150)
		p.test_dig = 1
		for i in 160:
			await get_tree().physics_frame
			if i % 4 == 0 and OS.get_environment("PIVOT_TELL") != "":
				print("   %3d bucket %.2f up, pin %s, going %.1f m/s, blow %s, teeth %.2f, touches %s" % [i, v._mid_of(v.bucket()).origin.y, v.pin, v.tool_vel.length(), v._blow, (v.bucket() * Vector3(0, -0.08, -1.18)).y,
					world.get_world_3d().direct_space_state.intersect_shape(v._feels, 8).map(func(h): return h["collider"].name)])
			if shots and i in [10, 20, 26, 60, 150]:
				await _snap("swat_%03d.png" % i)
		p.test_dig = 0
		_check("swats a car flat", car.damage > 2.0, "damage %.2f, %d hits, %.2f m up" % [car.damage, car.hits, car.global_position.y])
	_blind(false)
	print("DIG DONE")


## PIVOT_LOOK=film (--freeroam): the drive-in shows its film, in time with the piano, until somebody breaks things.
func _look_film() -> void:
	var p = world.local_player()
	var film = world.anchors["film"]
	_blind(true)
	_put(p, film.AT + Vector3(0, 0.1, 17.0), film.AT + film.SCREEN + Vector3(0, 8, 0))
	await _frames(30)
	var seen := {}
	var t0: float = world.time
	while world.time < t0 + film._all + 1.0 and seen.size() < film.FILM.size():
		seen[film.frame] = true
		await _frames(1)
	_check("the whole film's shown", seen.size() == film.FILM.size() and not seen.has(-1), "%d pictures in %.1f s" % [seen.size(), world.time - t0])
	_check("somebody's at the piano", film._piano.playing or DisplayServer.get_name() == "headless")
	_check("its parts are known", not film._sheets.has(-1) and film._lens >= 0)
	Smash.smash(world, film._sheets[2], Vector3(0, 0, 6))
	await _secs(0.6)
	_check("no sheet, no picture there", int(film._look.get_shader_parameter("gone")) & 4 == 4 and film._screen.visible, "%d" % film._look.get_shader_parameter("gone"))
	Smash.smash(world, film._lens, Vector3(0, 0, 6))
	await _secs(0.6)
	_check("no projector, no film", not film._screen.visible and not film._piano.playing)
	Smash.smash(world, _part_of(film, "Leg0"), Vector3(0, 0, 9))
	await _secs(4.0)
	print("FILM gone %d" % film._look.get_shader_parameter("gone"))


func _part_of(film: Node, part: String) -> int:
	return preload("res://scripts/lift.gd")._named(film._sheets[0] - 8, part)


## PIVOT_LOOK=lido (--freeroam): in by the door, off every board, down the slide, out over the edge; what floats, and
## the lorry (PIVOT_PART=lorry: only that).
func _look_lido() -> void:
	var p = world.local_player()
	var L = world.anchors["lido"]
	var part := OS.get_environment("PIVOT_PART")
	_blind(true)
	var seen: Array = []
	var card := func() -> String: return " ".join(L._cards.map(func(l): return l.text))
	if part in ["", "door"]:
		_put(p, L.at(-2.0, 20.0, 0.1), L.at(-2.0, 0.0, 1.5))
		await _ticks(20)
		p.test_move = Vector2(0, -1)
		await _ticks(260)
		p.test_move = Vector2.ZERO
		_check("in by the door and up the steps", p.global_position.y > 1.25 and p.global_position.x > 301.5, str(p.global_position))
	if part in ["", "boards"]:
		for k in 3:
			var b: Array = preload("res://scripts/arch.gd").book("li_tower").spots["board"][k]
			var from: Vector3 = L.at(L.TOWER.x, L.TOWER.y, L.DECK) + Basis(Vector3.UP, L.yaw()) * Vector3(b[0], b[1], b[2])
			_put(p, from + Vector3(0, 0.05, 0), L.at(10.0, L.TOWER.y, from.y + 1.5))
			await _ticks(20)
			var stands: float = p.global_position.y
			p.test_move = Vector2(0, -1)
			for i in 200:
				await _ticks(1)
				if not p.is_on_floor() and k == 2:
					p.yaw += 0.12
				if p.wade > 0.0:
					break
			p.test_move = Vector2.ZERO
			await _ticks(30)
			_check("off board %d, into the water" % k, stands > from.y - 0.1 and p.wade > 0.5, "from %.1f m, up to %.2f in it, the cards say %s" % [stands, p.wade, card.call()])
		# and out again
		var y0: float = p.global_position.y
		_put(p, L.at(20.0, -1.2, 0.1), L.at(20.0, 8.0, 1.5))
		await _ticks(20)
		p.test_move = Vector2(0, -1)
		await _ticks(6)
		p.test_jump = true
		await _ticks(70)
		p.test_move = Vector2.ZERO
		_check("out over the edge with a jump", p.global_position.y > 1.2 and p.wade == 0.0, "%.2f -> %s" % [y0, str(p.global_position)])
		# on foot up the tower: the winding stair
	if part in ["", "stairs"]:
		for e: Array in [[L.at(L.TOWER.x, L.TOWER.y), 0.55, 1.95, PI, 10.0, "tower"], [L.at(-0.9, -13.6), 0.4, 1.75, -PI * 0.5, 5.0, "slide"]]:
			var mid: Vector3 = e[0]
			var a: float = e[3]
			var r := 1.25
			var spot := func(q: float) -> Vector3: return mid + Vector3(-sin(q) * r, 0, -cos(q) * r)
			_put(p, spot.call(a) + Vector3(0, L.DECK + 0.1, 0), null)
			await _ticks(20)
			var best := 0.0
			for i in 1500:
				var rel: Vector3 = p.global_position - mid
				var q := atan2(-rel.x, -rel.z)
				var to: Vector3 = spot.call(q + 0.55)
				p.yaw = atan2(-(to.x - p.global_position.x), -(to.z - p.global_position.z))
				p.test_move = Vector2(0, -1)
				await _ticks(1)
				best = maxf(best, p.global_position.y - L.DECK)
				if best > float(e[4]) - 0.15:
					break
			p.test_move = Vector2.ZERO
			_check("up the %s's stairs on foot" % e[5], best > float(e[4]) - 0.15, "%.2f m of %.1f" % [best, e[4]])
	if part in ["", "slide"]:
		_put(p, L._way[0] + Vector3(0.9, 0.1, 0.0), L._way[3])
		await _ticks(20)
		p.test_move = Vector2(0, -1)
		var top := 0.0
		var got := false
		var i := 0
		while i < 900:
			i += 1
			await _ticks(1)
			if L._on >= 0.0:
				got = true
				p.test_move = Vector2.ZERO
				top = maxf(top, L._fast)
			if got and p.wade > 0.0:
				break
		_check("down the slide", got and p.wade > 0.0, "%.1f s, %.1f m/s at the most, ends %s, cards %s" % [i / 60.0, top, str(p.global_position), card.call()])
	if part in ["", "float"]:
		var n := 0
		var up := 0
		for b: RigidBody3D in world.get_tree().root.find_children("*", "RigidBody3D", true, false):
			if b.collision_layer & 16 and L.MAIN.has_point(Vector2(L.AT.z - b.global_position.z, L.AT.x - b.global_position.x)):
				n += 1
				b.apply_central_impulse(Vector3(0, -2.0, 0) * b.mass)
				seen.append(b)
		await _secs(6.0)
		for b in seen:
			up += 1 if b.global_position.y > 0.8 and b.global_position.y < 1.35 else 0
		_check("what's loose floats", n >= 3 and up == n, "%d of %d: %s" % [up, n, str(seen.map(func(b): return snappedf(b.global_position.y, 0.01)))])
	if part in ["", "lorry"]:
		var v = world.truck
		if v == null:
			v = load("res://scripts/car_vehicle.gd").new()
			v.configure("car_van", Color("#C23B2E"))
			v.setup(world, true)
			world.level_root.add_child(v)
			world.vehicles.append(v)
		v.place(L.at(24.7, 30.0, 0.15), L.yaw(PI))
		_put(p, L.at(18.0, 14.0, 0.1), null)
		await _frames(10)
		world._event_all("seat", [p.peer_id, 0, world.vehicles.find(v)])
		v.seats[0] = p.peer_id
		await _frames(4)
		p.test_drive = Vector3(1, 0, 0)
		var most := 0.0
		for j in 420:
			await _ticks(1)
			most = maxf(most, v.linear_velocity.length())
			if v.global_position.x > 315.0:
				break
		p.test_drive = Vector3.ZERO
		await _ticks(120)
		_check("a trophy for that", preload("res://scripts/achievements.gd").has("deep_end"), "")
		_check("the lorry takes the ramp and gets three tens", card.call() == "10 10 10" and v.global_position.y < 1.2, "%s, %.1f m/s at the most, cards %s" % [str(v.global_position), most, card.call()])


## PIVOT_LOOK=striker (--freeroam): hit it badly, hit it well, jump on it, drop things on it. Rendered: pictures of it.
func _look_striker() -> void:
	var p = world.local_player()
	var S = world.anchors["strikers"]
	var pics := DisplayServer.get_name() != "headless"
	_blind(true)
	_check("there are two", S.all.size() == 2 and S.fun != null, "%d" % S.all.size())
	var k := 1
	var s: Dictionary = S.all[k]
	var xf: Transform3D = s["xf"]
	var got := []
	for hold: float in [0.25, 0.85]:
		_put(p, xf * Vector3(0, 0.2, -1.5), s["pad"])
		await _secs(0.6)
		if S.near != k:
			_check("near enough", false, "%d" % S.near)
		p.test_hold = true
		p.test_throw = true
		await _ticks(int(hold * 60.0) + 1)
		if pics and hold > 0.5:
			_fp(true)
			await _snap("striker_up.png")
		p.test_hold = false
		await _ticks(3)
		if pics and hold > 0.5:
			await _snap("striker_down.png")
			_fp(false)
		got.append(s["f"])
		var top := 0.0
		for i in 200:
			await get_tree().physics_frame
			top = maxf(top, s["puck"].position.y - s["home"].y)
		got.append(top)
	_check("too soon: next to nothing", got[0] < 0.35 and got[1] < 2.5, "%.2f, %.1f m" % [got[0], got[1]])
	_check("right on the beat: much higher", got[2] > 0.75 and got[3] > 4.5, "%.2f, %.1f m" % [got[2], got[3]])
	# from up on something
	p.global_position = s["pad"] + Vector3(0, 3.4, 0)
	p.velocity = Vector3.ZERO
	await _secs(2.0)
	_check("jumped on it", s["f"] > 0.5 and world.time - s["since"] < 2.1, "%.2f" % s["f"])
	await _secs(3.0)
	_put(p, xf * Vector3(2.0, 0.2, 2.5), s["pad"])
	# something heavy
	var it = null
	for x in world.items:
		if x != null and is_instance_valid(x) and (it == null or x.mass > it.mass):
			it = x
	s["f"] = 0.0
	it.freeze = false
	it.sleeping = false
	it.global_transform = Transform3D(Basis(), s["pad"] + Vector3(0, it.half_extents.y + 3.0, 0))
	it.linear_velocity = Vector3.ZERO
	await _secs(2.5)
	_check("the %s (%d kg) dropped on it" % [it.item_name, int(it.mass)], s["f"] > 0.2, "%.2f" % s["f"])
	world.strike(k, 1.1, p.peer_id, "")
	await _secs(2.5)
	_check("the bell", s["rang"], "%d of the fireworks to come" % S.fun._show.size())
	if pics:
		await _shoot_cam(s["pad"] + xf.basis * Vector3(14, 1.6, -30), s["pad"] + Vector3(0, 32, 0), 80.0)
		for i in 4:
			await _secs(0.55)
			await _snap("fire_%d.png" % i)


## PIVOT_LOOK=claw (--freeroam): stood on, the arrows send the Claw about; it comes down, it takes something, it brings it to the
## chute and it comes out at the front; it lets go of things now and then; it takes a mover as well.
## The resort: out along the jetty, into the bungalows (the one that's sinking, too), on to the bouncy castle.
## Barnacle Row at Clamshell Cove: along the pier and into the huts, a line out, a bathtub on it, and what they pay for that.
func _look_fishing() -> void:
	var p = world.local_player()
	var F = world.anchors.get("fishing")
	_check("the pier's there", F != null and F.rods.size() == 6 and F.scales != null, "%d rods" % (F.rods.size() if F != null else -1))
	if F == null:
		return
	var purse = load("res://scripts/career.gd")
	_blind(true)
	p.test_look_at = null
	var walk := func(from: Vector3, look: Vector3, ticks: int) -> void:
		_put(p, from, look)
		await _ticks(15)
		p.test_move = Vector2(0, -1)
		await _ticks(ticks)
		p.test_move = Vector2.ZERO
		await _ticks(5)
	await walk.call(Vector3(-51.5, 0.3, 776.0), Vector3(-51.5, 1.2, 700.0), 1100)
	_check("from the quay out to the end", p.global_position.z < 712.0 and absf(p.global_position.y - F.PIER.y) < 0.25, "%v" % p.global_position)
	for i in range(1, 6):
		var z: float = F.PIER.z - F.BIT * (i + 0.5)
		await walk.call(Vector3(-51.3, 0.4, z), Vector3(-70.0, 1.2, z), 170)
		_check("into hut %d" % i, p.global_position.x < -55.4, "%v" % p.global_position)
	# hold, let go, wait, strike, wind, let go when it pulls
	var names := []
	for e: Array in F.CATCH:
		names.append(e[0])
	var got := 0
	for t: Array in [[0, "cod"], [2, "bathtub"], [4, "treasure_chest"]]:
		var r: Dictionary = F.rods[t[0]]
		F.sure = names.find(t[1])
		var items: int = world.items.size()
		_put(p, r["at"], r["at"] + r["dir"] * 12.0 + Vector3(0, 0.8, 0))
		await _ticks(20)
		var seen: Dictionary = {}
		var said: int = F.near
		p.test_throw = true
		p.test_hold = true
		await _ticks(50)
		p.test_hold = false
		var hand: Vector3 = Vector3.ZERO
		var worst := 0.0
		var ticks := 0
		for i in 60 * 45:
			await _ticks(1)
			ticks = i
			seen[F.st] = true
			worst = maxf(worst, F.strain)
			if F.st == "bite":
				p.test_hold = true
			elif F.st == "reel":
				p.test_hold = not F.running
				hand = r["mesh"].global_position
			if F.st == "landed" or F.mine < 0:
				break
		p.test_hold = false
		await _ticks(3)
		var it = null
		for x in world.items:
			if x.kind == t[1] and not x.sold and x.has_meta("wet"):
				it = x
		_check("a %s on the line" % t[1], said == t[0] and seen.has("wait") and seen.has("bite") and seen.has("reel") and it != null, "rod %d, %s, %.1f s, strain up to %.2f, hand %.2f m off" % [said, seen.keys(), ticks / 60.0, worst, hand.distance_to(p.global_position + Vector3(0, 1.1, 0))])
		if it == null:
			continue
		got += 1
		await _ticks(300)
		_check("it lands on the pier, whole", it.global_position.y > -0.2 and it.global_position.distance_to(r["at"]) < 7.0 and it.condition > 99.0, "%v, %.0f %%" % [it.global_position, it.condition])
		# off to the scales
		var before: int = purse.data.get("money", 0) if not purse.data.is_empty() else 0
		it.global_transform = Transform3D(Basis(), F.scales.plate + Vector3(0, 0.5, 0))
		it.reset_physics_interpolation()
		it.linear_velocity = Vector3.ZERO
		it.angular_velocity = Vector3.ZERO
		it.sleeping = false
		await _ticks(260)
		_check("they buy it on the pier", it.sold, "money %d -> %d" % [before, purse.data.get("money", 0)])
	_check("what's written on the board", F._best > 80.0 and "KG" in F._board[0].text, F._board[0].text.replace("\n", " "))
	# wound in too hard, it snaps; let go of too long, it's gone; too soon, nothing
	F.sure = names.find("anchor")
	for how: String in ["snap", "slack", "late", "early"]:
		var r: Dictionary = F.rods[1]
		_put(p, r["at"], r["at"] + r["dir"] * 12.0 + Vector3(0, 0.8, 0))
		await _ticks(60)
		p.test_throw = true
		p.test_hold = true
		await _ticks(45)
		p.test_hold = false
		var last := ""
		for i in 60 * 40:
			await _ticks(1)
			if F.mine < 0 and i > 30:
				break
			if F.st == "wait" and how == "early" and F._t > 0.4:
				p.test_hold = true
			if F.st == "bite" and how != "late":
				p.test_hold = true
			elif F.st == "reel":
				p.test_hold = how == "snap"
			last = F.st if F.st != "" else last
		p.test_hold = false
		_check("%s: it's lost" % how, F.mine < 0 and int(r["who"]) == 0, last)
		await _ticks(50)
	_check("three were caught", got == 3, str(got))
	print("FISHING done")


## Everything there is to catch, at every rod: does it come down on the pier?
func _look_catches() -> void:
	var p = world.local_player()
	var F = world.anchors["fishing"]
	_blind(true)
	p.test_look_at = null
	var bad := 0
	var n := 0
	for k in F.rods.size():
		var r: Dictionary = F.rods[k]
		_put(p, r["at"], r["at"] + r["dir"] * 12.0 + Vector3(0, 0.8, 0))
		await _ticks(10)
		for i in F.CATCH.size():
			if (i + k) % 2 == 0:
				continue
			var had: int = world.items.size()
			F._out_it_comes(r, F.CATCH[i])
			var it = null
			for x in world.items:
				if x.kind == F.CATCH[i][0] and not x.sold and world.time - float(x.get_meta("wet", -9.0)) < 0.01:
					it = x
			if it == null:
				print("CATCHES no %s, %d things" % [F.CATCH[i][0], had])
				continue
			n += 1
			var way := []
			for t in 210:
				await _ticks(1)
				if t % 12 == 0:
					way.append("%.1f/%.1f" % [(it.global_position - r["at"]).dot(r["dir"]), it.global_position.y])
			var at: Vector3 = it.global_position
			var ok: bool = at.y > -0.1 and at.z > 703.4 and it.condition > 95.0
			bad += int(not ok)
			if not ok or OS.get_environment("PIVOT_TELL") != "":
				print("CATCHES %s rod %d %s: %v %.0f %%  %s" % ["ok" if ok else "BAD", k, it.kind, at, it.condition, " ".join(way)])
			world.picks.gone(world.items.find(it))
	print("CATCHES done %d, %d bad" % [n, bad])


## Pictures of it: lifting the rod, waiting, a bite, the fight, and what comes out of the water.
func _look_angler() -> void:
	var p = world.local_player()
	var F = world.anchors["fishing"]
	_blind(true)
	p.test_look_at = null
	var r: Dictionary = F.rods[2]
	for i in F.CATCH.size():
		if F.CATCH[i][0] == "bathtub":
			F.sure = i
	_put(p, r["at"], r["at"] + r["dir"] * 12.0 + Vector3(0, 1.1, 0))
	await _ticks(30)
	_fp(true)
	await _snap("a0_near.png")
	p.test_throw = true
	p.test_hold = true
	await _ticks(36)
	await _snap("a1_lift.png")
	p.test_hold = false
	await _ticks(75)
	await _snap("a2_wait.png")
	for i in 900:
		await _ticks(1)
		if F.st == "bite":
			break
	await _ticks(8)
	await _snap("a3_bite.png")
	p.test_hold = true
	await _ticks(3)
	var shot := false
	for i in 60 * 40:
		await _ticks(1)
		p.test_hold = not F.running
		if F.running and F._t > 2.5 and not shot:
			shot = true
			await _snap("a4_fight.png")
			_fp(false)
			p.visible = true
			_shoot_cam(r["at"] + Vector3(2.6, 1.5, 1.6), r["at"] + Vector3(-0.4, 1.1, -2.0), 65.0)
			await _ticks(2)
			await _snap("a5_side.png")
			_fp(true)
		if F.mine < 0:
			break
	p.test_hold = false
	await _ticks(32)
	await _snap("a6_out.png")
	await _ticks(28)
	_fp(false)
	p.visible = true
	_shoot_cam(r["at"] + Vector3(4.5, 1.6, 6.0), r["at"] + Vector3(-0.8, 1.4, -0.5), 65.0)
	await _snap("a7_lands.png")
	print("ANGLER done")


## Pictures of the foghorn being used: from beside it, and from the point of view of who stood on the plate.
func _look_blown() -> void:
	var p = world.local_player()
	var H = world.anchors["headland"]
	_blind(true)
	p.test_look_at = null
	var f: Transform3D = H.frame
	_put(p, f * Vector3(2.0, 0.1, 3.4), f * Vector3(0.6, 1.7, -2.0))
	await _ticks(40)
	_fp(true)
	await _snap("b0_lever.png")
	for e: Array in [["couch", 45.0, -0.9], ["piano", 160.0, 0.9], ["cow", 90.0, 0.0]]:
		if ResourceLoader.exists("res://assets/models/%s.glb" % e[0]):
			world.picks.fished(e[0], e[1], Transform3D(f.basis, f * Vector3(e[2], 0.7, -4.6)), Vector3.ZERO, Vector3.ZERO)
	await _ticks(60)
	_fp(false)
	_shoot_cam(f * Vector3(9.0, 2.2, -3.0), f * Vector3(0.0, 3.0, -7.0), 78.0)
	world.request_horn()
	await _ticks(int(H.WIND_UP * 60.0) + 6)
	for i in 5:
		await _snap("b%d_blow.png" % (i + 1))
		await _ticks([4, 6, 10, 20, 30][i])
	await _ticks(420)
	_put(p, f * Vector3(2.0, 0.1, 3.4), f * Vector3(0.6, 1.7, -2.0))
	await _ticks(20)
	H._ready_t = 0.0
	world.request_horn()
	_put(p, f * Vector3(0, 0.2, -4.85), f * Vector3(0, 1.6, -40.0))
	_fp(true)
	await _ticks(int(H.WIND_UP * 60.0) + 14)
	await _snap("b6_me.png")
	await _ticks(50)
	await _snap("b7_me.png")
	await _ticks(400)
	_put(p, f * Vector3(3.4, 0.1, 2.4), f * Vector3(-4.1, 1.9, -2.9))
	await _ticks(30)
	await _snap("b8_board.png")


## PIVOT_LOOK=treasure: every X there is (treasure.gd): is it lying on the ground where one can stand, and what comes up?
## Small boats (boats.gd, boat.gd): does every one lie free where it's tied up, can one get in and out, how do they go,
## and what happens when one meets a quay? PIVOT_PART=ties|sea|both
var _leap := 0.0          # the longest jump from one step to the next
var _leap_at := Vector3.ZERO

## `n` steps, and how far the mover ever got in a single one (nobody's to be moved about).
func _flow(p, secs: float, until := Callable()) -> void:
	var was: Vector3 = p.global_position
	for i in int(secs * 60.0):
		await get_tree().physics_frame
		var d: float = was.distance_to(p.global_position)
		if d > _leap:
			_leap = d
			_leap_at = p.global_position
		was = p.global_position
		if until.is_valid() and until.call():
			return


## In the water: off the quay, along, under, up again, out; from the beach; a truck, a car and a plane that go in.
func _look_swim() -> void:
	var p = world.local_player()
	_fp(true)
	var part := OS.get_environment("PIVOT_PART")
	var sea := -1.2
	if part in ["", "self"]:
		# off the south quay
		_put(p, Vector3(-60.0, 0.1, 381.0), null)
		await _secs(0.5)
		p.yaw = PI
		p.pitch = 0.0
		p.test_move = Vector2(0, -1)
		_leap = 0.0
		await _flow(p, 2.5)
		p.test_jump = true
		await _flow(p, 4.0, func() -> bool: return p.swim.on)
		await _flow(p, 2.0)
		_check("off the quay one swims", p.swim.on and _leap < 0.6, "at %s, longest step %.2f at %s" % [p.global_position, _leap, _leap_at])
		p.test_move = Vector2.ZERO
		await _flow(p, 2.0)
		_check("and floats, eyes out of the water", absf(p.global_position.y - (sea - 1.30)) < 0.12 and not p.swim.under, "y %.2f" % p.global_position.y)
		var a: Vector3 = p.global_position
		p.test_move = Vector2(0, -1)
		await _flow(p, 5.0)
		_check("gets along", a.distance_to(p.global_position) > 9.0 and absf(p.global_position.y - (sea - 1.30)) < 0.15, "%.1f m in 5 s, y %.2f" % [a.distance_to(p.global_position), p.global_position.y])
		p.test_move = Vector2.ZERO
		p.swim_down = true
		await _flow(p, 3.0)
		p.swim_down = false
		var low: float = p.global_position.y
		_check("dives", low < -5.0 and p.swim.under and p.swim.breath < 0.99, "down to %.1f, breath %.2f" % [low, p.swim.breath])
		p.pitch = 0.0
		p.test_move = Vector2(0, -1)
		await _flow(p, 2.0)
		_check("stays down while swimming level", absf(p.global_position.y - low) < 0.8, "%.1f" % p.global_position.y)
		p.test_move = Vector2.ZERO
		p.swim.breath = 0.01
		await _flow(p, 6.0)
		_check("out of breath: up by themselves", not p.swim.under and p.swim.breath > 0.1, "y %.2f breath %.2f" % [p.global_position.y, p.swim.breath])
		# back and out over the edge
		p.yaw = 0.0
		p.test_move = Vector2(0, -1)
		_leap = 0.0
		await _flow(p, 25.0, func() -> bool: return not p.swim.on and p.is_on_floor())
		_check("climbs out onto the quay", p.global_position.y > -0.2 and _leap < 0.6, "at %s, longest step %.2f" % [p.global_position, _leap])
		p.test_move = Vector2.ZERO
		# in from the beach, and out again
		_put(p, Vector3(20.0, 2.0, -190.0), null)
		await _secs(1.0)
		p.yaw = 0.0
		p.test_move = Vector2(0, -1)
		_leap = 0.0
		await _flow(p, 30.0, func() -> bool: return p.swim.on)
		var off: float = p.global_position.z
		await _flow(p, 3.0)
		_check("in from the beach", p.swim.on and _leap < 0.3, "swims from z %.1f, at %s" % [off, p.global_position])
		p.yaw = PI
		await _flow(p, 25.0, func() -> bool: return not p.swim.on and p.global_position.y > -0.9)
		_check("and out again", not p.swim.on and p.is_on_floor() and _leap < 0.3, "at %s, longest step %.2f" % [p.global_position, _leap])
		p.test_move = Vector2.ZERO
		# far out: a lift
		_put(p, Vector3(-60.0, -2.4, 520.0), null)
		await _secs(6.0)
		_check("far out", p.swim.on and p.swim.far, "shore %s" % p.swim.shore)
		world.lift_ashore(p)
		await _secs(3.0)
		_check("the coastguard brings them ashore", not p.swim.on and p.global_position.y > -1.0 and not world.hud.dipped(), "at %s" % p.global_position)
	if part in ["", "car"]:
		# the truck off the quay, somebody at the wheel
		var v = world.truck
		v.place(Vector3(-60.0, 0.3, 330.0), PI)
		await _secs(0.5)
		_put(p, v.door_position(0) + Vector3(0, 0.1, 0), null)
		await _secs(0.3)
		p.test_interact = true
		await _secs(0.5)
		p.test_drive = Vector3(1, 0, 0)
		_leap = 0.0
		await _flow(p, 14.0, func() -> bool: return v.global_position.y < -1.0)
		p.test_drive = Vector3.ZERO
		_check("the truck's in the sea", v.global_position.y < -0.9, "at %s" % v.global_position)
		await _flow(p, 3.0)
		_check("it floats to begin with", v.global_position.y > -3.4 and p.vehicle == v, "y %.1f, soaked %.2f, up %.2f" % [v.global_position.y, v._soaked, v.global_basis.y.y])
		p.test_interact = true
		await _flow(p, 1.0)
		_check("out by the door, into the water", p.vehicle == null and p.swim.on and p.global_position.distance_to(v.global_position) < 6.0, "at %s, truck %s" % [p.global_position, v.global_position])
		var t0: float = world.time
		for i in 8:
			await _flow(p, 3.0, func() -> bool: return v.global_position.y < -6.0)
		var bed: float = load("res://scripts/isle.gd").height(v.global_position.x, v.global_position.z)
		_check("it sinks", v.global_position.y < maxf(-6.0, bed + 0.8), "y %.1f after %.0f s, sea bed %.1f" % [v.global_position.y, world.time - t0, bed])
		_check("nobody was moved about", _leap < 4.0 and p.swim.on, "longest step %.2f at %s" % [_leap, _leap_at])
		_put(p, v.global_position + Vector3(25, 4, 0), null)
		await _secs(20.0)
		_check("the tow boat's put it back where it left the road", v.global_position.y > -0.5 and v.global_position.distance_to(Vector3(-60, 0, 372)) < 45.0 and v.is_upright(), "at %s" % v.global_position)
		_check("without the mover", p.vehicle == null and p.swim.on, "at %s" % p.global_position)
		# stays in it: let out at last
		_put(p, v.door_position(0) + Vector3(0, 0.1, 0), null)
		await _secs(0.4)
		p.test_interact = true
		await _secs(0.5)
		v.place(Vector3(-60.0, 0.5, 398.0), PI)
		await _flow(p, 30.0, func() -> bool: return p.vehicle == null)
		_check("let out in the end", p.vehicle == null, "truck at %s" % v.global_position)
		for i in 4:
			await _flow(p, 2.0)
		_check("and comes up", p.swim.on and not p.swim.under, "at %s breath %.2f" % [p.global_position, p.swim.breath])
	if part in ["", "plane"]:
		var v = null
		for q in world.vehicles:
			if q != null and q.kind == "plane":
				v = q
		_put(p, v.door_position(0) + Vector3(0, 0.1, 0), null)
		await _secs(0.4)
		p.test_interact = true
		await _secs(0.5)
		_check("at the controls", p.vehicle == v, "")
		for hard: bool in [false, true]:
			if p.vehicle != v:
				v.seats[0] = p.peer_id
				world._event_all("seat", [p.peer_id, 0, world.vehicles.find(v)])
			v.place(Vector3(0.0, 9.0 if not hard else 60.0, 560.0), PI / 2)
			await get_tree().physics_frame
			v.launch(Vector3(-20.0, -1.0, 0) if not hard else Vector3(-34.0, -26.0, 0))
			_leap = 0.0
			p.test_drive = Vector3(-1, 0, 0)
			p.test_lift = -0.5 if hard else 0.0
			await _flow(p, 12.0, func() -> bool: return v._soaked > 0.0 or v.burnt)
			p.test_drive = Vector3.ZERO
			p.test_lift = 0.0
			var wet: Vector3 = p.global_position
			for i in 8:
				await _flow(p, 0.5)
			await _flow(p, 2.0)
			p.test_interact = true
			await _flow(p, 14.0)
			_check("%s: in the sea and swimming" % ("a crash" if hard else "ditched"), p.vehicle == null and p.swim.on and wet.distance_to(p.global_position) < 40.0 and _leap < (5.0 if not hard else 9.0),
				"%.0f m from where it went in, longest step %.2f at %s, burnt %s, plane %s" % [wet.distance_to(p.global_position), _leap, _leap_at, v.burnt, v.global_position])
			await _secs(3.0)
			if hard:
				break
			_put(p, Vector3(-60.0, -2.4, 520.0), null)
			await _secs(30.0 if not v.burnt else 50.0)
			_check("the plane's back at its airport", v.global_position.distance_to(v.home.origin) < 4.0 and not v.burnt, "at %s" % v.global_position)
	if part in ["", "things"]:
		var n := 0
		for it in world.items:
			if n >= 5 or it.strapped:
				continue
			n += 1
			it.global_position = Vector3(-20.0 - n * 3.0, 0.5, 400.0)
			it.linear_velocity = Vector3.ZERO
			it.sleeping = false
			it.set_meta("seen", n)
		await _secs(6.0)
		for it in world.items:
			if it.has_meta("seen"):
				print("FLOAT %s %.0f kg afloat %.0f s: y %.2f" % [it.item_name, it.mass, it.afloat(), it.global_position.y])
	if part == "pics":
		_blind(true)
		_fp(true)
		p.flip_view()
		var q := Vector3(56.0, -2.5, -238.0)
		_put(p, q, null)
		p.yaw = 0.4
		p.pitch = -0.1
		p.test_move = Vector2(0, -1)
		await _secs(3.0)
		await _snap("0_own.png")
		_fp(false)
		p.visible = true
		for sh: Array in [["1_crawl", Vector2(0, -1), 0.0, false], ["2_tread", Vector2.ZERO, 0.0, false], ["3_frog", Vector2(0, -1), -0.3, true]]:
			p.test_move = sh[1]
			p.pitch = sh[2]
			p.swim_down = sh[3]
			await _secs(2.6)
			p.swim_down = false
			await _ticks(3)
			var b := Basis(Vector3.UP, p.yaw)
			var e: Vector3 = p.global_position + Vector3(0, 1.4, 0)
			_shoot_cam(e + b * Vector3(2.4, 0.9 if not sh[3] else 0.3, -1.6), e, 60.0)
			await _ticks(1)
			await _snap(sh[0] + "a.png")
			await _ticks(14)
			e = p.global_position + Vector3(0, 1.4, 0)
			_shoot_cam(e + b * Vector3(2.4, 0.9 if not sh[3] else 0.3, -1.6), e, 60.0)
			await _ticks(1)
			await _snap(sh[0] + "b.png")
		_fp(true)
		await _ticks(4)
		await _snap("4_under.png")
		# out at the quay
		_put(p, Vector3(-60.0, -2.4, 393.5), null)
		p.yaw = 0.0
		p.pitch = 0.0
		await _secs(1.0)
		await _snap("5_edge.png")
		p.test_move = Vector2(0, -1)
		for i in 300:
			await _ticks(1)
			if not p.swim.on or p.swim.get("climbs") == true:
				break
		_fp(false)
		p.visible = true
		_shoot_cam(p.global_position + Vector3(3.0, 2.0, 2.4), p.global_position + Vector3(0, 0.9, 0), 60.0)
		await _ticks(12)
		await _snap("6_out.png")
		p.test_move = Vector2.ZERO
		# the truck in it
		var v = world.truck
		v.place(Vector3(-60.0, 0.3, 398.0), PI)
		await _secs(3.5)
		_shoot_cam(v.global_position + Vector3(8.0, 3.0, 7.0), v.global_position, 60.0)
		await _ticks(1)
		await _snap("7_truck.png")
		await _secs(9.0)
		_shoot_cam(v.global_position + Vector3(7.0, 1.5, 6.0), v.global_position, 65.0)
		await _ticks(1)
		await _snap("8_truck.png")
	if part == "people":
		# somebody on the promenade is knocked into the harbour
		_put(p, Vector3(-62.0, 0.1, 384.0), null)
		await _secs(1.0)
		var ppl = world.anchors["people"]
		var next = ppl.walkers[0]
		for w in ppl.walkers:
			if w.at.distance_squared_to(p.global_position) < next.at.distance_squared_to(p.global_position):
				next = w
		var who = ppl.add_at(next.crowd, "ped_business", 3, Vector3(-60.0, 0.0, 386.0), PI, "stand")
		await _secs(0.5)
		ppl.knock(who, Vector3(0.5, 7.0, 9.0), 4.0)
		for i in 14:
			await _secs(1.5)
			print("FALLS IN %s state %d wet %s away %.1f doing %s" % [who.node.global_position, who.state, who.wet, who.away.length(), who.node.doing])
		_check("out again and back", not who.wet and who.node.global_position.y > -0.2 and who.node.global_position.distance_to(Vector3(-60, 0, 386)) < 3.0, "at %s" % who.node.global_position)
	print("SWIM done")


func _look_boats() -> void:
	var B = world.anchors.get("boats")
	_check("boats are tied up", B != null and B.size() == B.list().size(), "%d" % (B.size() if B != null else 0))
	var part := OS.get_environment("PIVOT_PART")
	var p = world.local_player()
	var space: PhysicsDirectSpaceState3D = p.get_world_3d().direct_space_state
	var bad := 0
	for no in B.size() if part != "sea" else 0:
		var kind: String = B.kind_of(no)
		var spec: Dictionary = world.BoatScript.KINDS[kind]
		var xf: Transform3D = B.at(no)
		var said := ""
		if Smash.items[B._all[no]["idx"]]["broken"]:
			bad += 1
			print("BOAT %d %s: SOMEBODY'S BROKEN IT ALREADY" % [no, kind])
			continue
		_put(p, xf * Vector3(0, float(spec["rim"]) + 0.5, 0), null)
		await _secs(0.5)
		var box := BoxShape3D.new()
		box.size = Vector3(float(spec["w"]) + 0.3, 1.4, float(spec["l"]) + 0.4)
		var q := PhysicsShapeQueryParameters3D.new()
		q.shape = box
		q.transform = xf * Transform3D(Basis(), Vector3(0, 0.2, 0))
		q.collision_mask = 1 | 2 | 16
		q.exclude = [(B._all[no]["body"] as CollisionObject3D).get_rid()]
		for h in space.intersect_shape(q, 8):
			said += " IN ITS WAY: %s/%s" % [(h["collider"] as Node).get_parent().name, (h["collider"] as Node).name]
		var deep := 99.0
		for c: Vector3 in [Vector3(-1, 0, -1), Vector3(1, 0, -1), Vector3(-1, 0, 1), Vector3(1, 0, 1)]:
			var at := xf * (c * Vector3(float(spec["w"]) * 0.5, 0, float(spec["l"]) * 0.5))
			var r := PhysicsRayQueryParameters3D.create(at + Vector3(0, 1.2, 0), at - Vector3(0, 12, 0), 1)
			r.exclude = q.exclude
			var hit := space.intersect_ray(r)
			if not hit.is_empty():
				deep = minf(deep, at.y - float(hit["position"].y))
		if deep < 0.7:
			said += " SHALLOW %.1f" % deep
		if p.near_truck_prompt() != "steal":
			said += " NO PROMPT (%s)" % p.near_truck_prompt()
		world.request_interact()
		await _secs(0.6)
		var v = p.vehicle
		if v == null or v.kind != "boat":
			bad += 1
			print("BOAT %d %s at (%.1f, %.1f): NOT TAKEN%s" % [no, kind, xf.origin.x, xf.origin.z, said])
			continue
		await _secs(1.5)
		if absf(v.global_position.y - xf.origin.y) > 0.3 or not v.is_upright() or v.global_basis.y.y < 0.94:
			said += " LIES at %.2f, up %.2f" % [v.global_position.y, v.global_basis.y.y]
		if Vector2(v.global_position.x - xf.origin.x, v.global_position.z - xf.origin.z).length() > 0.8:
			said += " PUSHED %v" % (v.global_position - xf.origin).snapped(Vector3.ONE * 0.1)
		# out, onto whatever's beside it; and from there it's offered again
		world.request_interact()
		await _secs(1.0)
		var stood: Vector3 = p.global_position
		if p.vehicle != null:
			said += " CAN'T GET OUT"
		elif v.carries(stood + Vector3(0, 0.3, 0)) or stood.y < -1.8:
			said += " NOWHERE TO GET OUT (%v)" % stood.snapped(Vector3.ONE * 0.1)
		elif p.near_truck_prompt() != "enter_driver":
			said += " NOT OFFERED FROM %v (%s)" % [(stood - xf.origin).snapped(Vector3.ONE * 0.1), p.near_truck_prompt()]
		var vi: int = world.vehicles.find(v)
		world._event_all("unhijack", [vi])
		world.forget_taken(vi)
		await _secs(0.5)
		if p.near_truck_prompt() != "steal" and not said.contains("NOWHERE"):
			said += " TIED UP, OUT OF REACH FROM %v (%s)" % [(stood - xf.origin).snapped(Vector3.ONE * 0.1), p.near_truck_prompt()]
		# and off
		_put(p, xf * Vector3(0, float(spec["rim"]) + 0.5, 0), null)
		await _secs(0.3)
		world.request_interact()
		await _secs(0.4)
		v = p.vehicle
		if v != null and v.kind == "boat":
			p.test_drive = Vector3(1, 0, 0)
			var t := 0.0
			while t < 7.0 and is_instance_valid(v) and p.vehicle == v and v.global_position.distance_to(xf.origin) < 18.0:
				await _ticks(3)
				t += 0.05
			p.test_drive = Vector3.ZERO
			if not is_instance_valid(v) or v.is_queued_for_deletion() or p.vehicle != v:
				said += " BROKE UP LEAVING"
			else:
				var gone: float = v.global_position.distance_to(xf.origin)
				if gone < 17.0 or v.crashes > 0:
					said += " ONLY GOT %.0f m, %d crashes" % [gone, v.crashes]
				vi = world.vehicles.find(v)
				world.request_interact()
				await _secs(0.4)
				world._event_all("unhijack", [vi])
				world.forget_taken(vi)
		if said != "":
			bad += 1
		print("BOAT %d %s at (%.1f, %.1f), %.1f m deep, out at %v%s" % [no, kind, xf.origin.x, xf.origin.z, deep, (stood - xf.origin).snapped(Vector3.ONE * 0.1), said if said != "" else ", fine"])
	if part != "sea":
		_check("every boat can be reached, taken and left", bad == 0, "%d bad" % bad)
	if part in ["", "both", "sea"]:
		await _boats_at_sea(B, p)
	if part == "ramps":
		await _boats_jump(B, p)
	print("BOATS done, %d bad" % bad)


## Off every ramp, in everything that floats.
func _boats_jump(B, p) -> void:
	var seen := {}
	for no in B.size():
		var kind: String = B.kind_of(no)
		if seen.has(kind):
			continue
		seen[kind] = true
		if p.vehicle != null:
			var was: int = world.vehicles.find(p.vehicle)
			world.request_interact()
			await _secs(0.4)
			world._event_all("unhijack", [was])
			world.forget_taken(was)
			await _secs(0.2)
		_put(p, B.at(no) * Vector3(0, 1.3, 0), null)
		await _secs(0.5)
		world.request_interact()
		await _secs(0.5)
		var v = p.vehicle
		if v == null or v.kind != "boat":
			_check("%s: taken" % kind, false, "no")
			continue
		for i in B.RAMPS.size():
			var xf := Transform3D(Basis(Vector3.UP, float(B.RAMPS[i][1])), B.RAMPS[i][0])
			v.hurt = 0.0
			v.place(xf * Vector3(0, 0, 75.0), float(B.RAMPS[i][1]))
			await _secs(0.3)
			p.test_drive = Vector3(1, 0, 0)
			var t := 0.0
			var air := 0.0
			var high := -9.0
			var fast := 0.0
			var before: int = v.crashes
			var gone := false
			while t < 26.0:
				await _ticks(2)
				t += 2.0 / 60.0
				if not is_instance_valid(v) or p.vehicle != v:
					gone = true
					break
				var l := xf.affine_inverse() * (v.global_position as Vector3)
				if l.z < -5.0 and v._grounded == 0:
					air += 2.0 / 60.0
				if absf(l.z) < 8.0:
					fast = maxf(fast, v.speed)
				high = maxf(high, v.global_position.y)
				if l.z < -45.0:
					break
			p.test_drive = Vector3.ZERO
			if gone:
				print("JUMP %s ramp %d: IT'S IN PIECES after %.1f s" % [kind, i, t])
				break
			print("JUMP %s ramp %d: %.1f m/s up it, %.2f s in the air, %.1f m up, %d crashes, hurt %.1f, ends upright %.2f at %v" % [kind, i, fast, air, high + 1.2, v.crashes - before, v.hurt, v.global_basis.y.y, (xf.affine_inverse() * (v.global_position as Vector3)).snapped(Vector3.ONE * 0.1)])


## Rendered: standing beside each kind, driving it (from behind and from the seat), and over the ramp seen from the side.
func _look_boatpics() -> void:
	var B = world.anchors["boats"]
	var p = world.local_player()
	_blind(true)
	p.test_look_at = null
	var seen := {}
	var xf := Transform3D(Basis(Vector3.UP, float(B.RAMPS[3][1])), B.RAMPS[3][0])
	for no in B.size():
		var kind: String = B.kind_of(no)
		if seen.has(kind) or not OS.get_environment("PIVOT_KINDS").contains(kind.trim_prefix("bt_")) and OS.get_environment("PIVOT_KINDS") != "":
			continue
		seen[kind] = true
		var k := kind.trim_prefix("bt_")
		var at: Transform3D = B.at(no)
		var l: float = world.BoatScript.KINDS[kind]["l"]
		_put(p, at * Vector3(0.8, 0.9, l * 0.5 + 1.3), at * Vector3(0, 0.6, 0))
		await _ticks(30)
		_fp(true)
		await _snap("%s_0.png" % k)
		p.test_look_at = null
		world.request_interact()
		await _ticks(30)
		var v = p.vehicle
		if v == null:
			print("BOATPICS %s: not taken" % k)
			continue
		v.place(xf * Vector3(0, 0, 90.0), float(B.RAMPS[3][1]))
		p.yaw = v.global_rotation.y
		p.pitch = -0.08
		p.test_drive = Vector3(1, 0, 0)
		await _ticks(200)
		await _snap("%s_1.png" % k)
		p.flip_view()
		await _ticks(20)
		p.test_drive = Vector3(1, 0.7, 0)
		await _ticks(60)
		await _snap("%s_2.png" % k)
		p.flip_view()
		p.test_drive = Vector3(1, 0, 0)
		v.place(xf * Vector3(0, 0, 45.0), float(B.RAMPS[3][1]))
		var t := 0
		while t < 60 * 14 and (xf.affine_inverse() * (v.global_position as Vector3)).z > -7.5:
			await _ticks(1)
			t += 1
		_fp(false)
		p.visible = true
		_shoot_cam(xf * Vector3(8.5, 1.8, -9.0), v.global_position + Vector3(0, 0.6, 0), 60.0)
		await _ticks(1)
		await _snap("%s_3.png" % k)
		p.test_drive = Vector3.ZERO
		var vi: int = world.vehicles.find(v)
		world.request_interact()
		await _ticks(10)
		world._event_all("unhijack", [vi])
		world.forget_taken(vi)
		await _ticks(5)
		_fp(true)
	print("BOATPICS done")


func _boats_at_sea(B, p) -> void:
	var seen := {}
	for no in B.size():
		var kind: String = B.kind_of(no)
		if seen.has(kind):
			continue
		seen[kind] = true
		var spec: Dictionary = world.BoatScript.KINDS[kind]
		_put(p, B.at(no) * Vector3(0, float(spec["rim"]) + 0.5, 0), null)
		await _secs(0.5)
		world.request_interact()
		await _secs(0.5)
		var v = p.vehicle
		if v == null or v.kind != "boat":
			_check("%s: taken" % kind, false, "no")
			continue
		v.place(Vector3(1250.0, -1.2, 60.0 * seen.size()), -PI / 2)
		await _secs(1.5)
		var eyes: Vector3 = p.global_position
		p.test_drive = Vector3(1, 0, 0)
		var most := 0.0
		var pitch := 0.0
		var half := -1.0
		var t := 0.0
		while t < 11.0:
			await _ticks(3)
			t += 0.05
			most = maxf(most, v.speed)
			pitch = maxf(pitch, v.global_basis.z.y * -1.0)
			if half < 0.0 and v.speed > float(spec["top"]) * 0.7:
				half = t
		_check("%s: gets up to speed" % kind, most > float(spec["top"]) * 0.86 and most < float(spec["top"]) * 1.12, "%.1f of %.1f m/s, 70%% after %.1f s, nose up %.0f deg" % [most, spec["top"], half, rad_to_deg(asin(clampf(pitch, -1, 1)))])
		var yaw0: float = v.global_rotation.y
		var turned := 0.0
		var tilt := 1.0
		p.test_drive = Vector3(1, 1, 0)
		t = 0.0
		while t < 5.0:
			await _ticks(3)
			t += 0.05
			turned += wrapf(v.global_rotation.y - yaw0, -PI, PI)
			yaw0 = v.global_rotation.y
			tilt = minf(tilt, v.global_basis.y.y)
		_check("%s: turns, and stays the right way up" % kind, turned < -1.6 and tilt > 0.75, "%.0f deg in 5 s, leaning %.0f, still %.1f m/s" % [rad_to_deg(turned), rad_to_deg(acos(clampf(tilt, -1, 1))), v.speed])
		p.test_drive = Vector3(0, 0, 1)
		await _secs(3.5)
		_check("%s: stops" % kind, absf(v.speed) < 1.0, "%.1f m/s" % v.speed)
		p.test_drive = Vector3(-1, 0, 0)
		await _secs(3.0)
		_check("%s: goes backwards" % kind, v.speed < -0.8, "%.1f m/s" % v.speed)
		p.test_drive = Vector3.ZERO
		# out in the middle of nowhere: one stands up in it, and it takes one along
		world.request_interact()
		await _secs(1.2)
		_check("%s: standing in it at sea" % kind, p.vehicle == null and v.carries(p.global_position + Vector3(0, 0.3, 0)), "%v" % (v.global_transform.affine_inverse() * p.global_position).snapped(Vector3.ONE * 0.01))
		# over the side, and back
		p.global_position = v.global_transform * Vector3(4.0, 0.5, 0)
		await _secs(2.5)
		_check("%s: in the water beside it" % kind, p.swim.on and p.global_position.distance_to(v.global_position) < 9.0, "%.0f m off" % p.global_position.distance_to(v.global_position))
		p.yaw = _yaw_to(p.global_position, v.global_position)
		p.test_move = Vector2(0, -1)
		await _secs(3.0)
		p.test_move = Vector2.ZERO
		world.request_interact()
		await _secs(0.5)
		_check("%s: back in the seat" % kind, p.vehicle == v, str(p.vehicle))
		# a beach (the home island's, in the south): up it, and off again
		v.place(Vector3(-300.0, -1.2, 470.0), 0.0)
		await _secs(0.5)
		p.test_drive = Vector3(1, 0, 0)
		await _secs(7.0)
		if is_instance_valid(v):
			var up: Vector3 = v.global_position
			p.test_drive = Vector3(-1, 0, 0)
			await _secs(9.0)
			print("BEACH %s: ran up to %v, after 9 s of backwards at %v, hurt %.0f, wet %d" % [kind, up.snapped(Vector3.ONE * 0.1), v.global_position.snapped(Vector3.ONE * 0.1), v.hurt, v._grounded])
		# and what happens when one meets the harbour wall
		p.test_drive = Vector3.ZERO
		if is_instance_valid(v):
			v.hurt = 0.0
			v.place(Vector3(20.0, -1.2, 470.0), 0.0)
			await _secs(0.5)
			p.test_drive = Vector3(1, 0, 0)
			t = 0.0
			while t < 25.0 and is_instance_valid(v) and p.vehicle == v:
				await _ticks(3)
				t += 0.05
			print("WALL %s: after %.1f s: %s" % [kind, t, "gone" if not is_instance_valid(v) or v.is_queued_for_deletion() else "still there, hurt %.0f at %v" % [v.hurt, v.global_position.snapped(Vector3.ONE * 0.1)]])
		p.test_drive = Vector3.ZERO
		await _secs(4.0)
		var out: bool = p.vehicle == null and (p.swim.on or p.global_position.y > -1.0)
		if is_instance_valid(v) and world.vehicles.has(v):
			world.anchors["boats"].break_up(v, Vector3.ZERO, Vector3.INF, 20.0)
			await _secs(5.0)
			out = p.vehicle == null and not p.swim.under
		_check("%s: comes apart, and the crew swims" % kind, out and int(B._all[no]["state"]) == 2 and Smash.items[B._all[no]["idx"]]["broken"], "%v" % p.global_position.snapped(Vector3.ONE * 0.1))


func _look_treasure() -> void:
	const Career = preload("res://scripts/career.gd")
	var T = world.anchors.get("treasure")
	_check("somebody's buried something", T != null and T.done.size() == T.SPOTS.size(), "%d places" % (T.done.size() if T != null else 0))
	var p = world.local_player()
	var money := int(Career.data.get("money", 0))
	var n: int = T.done.size()
	var bad := 0
	for k in n:
		var at: Vector3 = T._at[k].origin
		var e: Array = T.SPOTS[k]
		_put(p, at + Vector3(0.6, 0.4, 0.3), null)
		await _secs(0.7)
		T._look_round()
		var said := ""
		var up: Vector3 = T._at[k].basis.y
		if up.y < 0.88:
			said += " STEEP %.2f" % up.y
		if at.y < -0.9:
			said += " UNDER WATER %.1f" % at.y
		if absf(p.global_position.y - at.y) > 0.6:
			said += " STANDS %.1f m OFF THE GROUND" % (p.global_position.y - at.y)
		if T.near != k:
			said += " OUT OF REACH"
		var box := PhysicsShapeQueryParameters3D.new()
		var ball := SphereShape3D.new()
		ball.radius = 1.1
		box.shape = ball
		box.transform = Transform3D(Basis(), at + Vector3(0, 1.5, 0))
		box.collision_mask = 1 | 2 | 16
		for h in p.get_world_3d().direct_space_state.intersect_shape(box, 8):
			said += " IN THE WAY: %s" % (h["collider"] as Node).name
		var had: int = world.items.size()
		var t := 0.0
		var tries := 0
		while T.done[k] < T.STROKES and tries < 20:
			world.request_spade(k)
			await _secs(T.PACE)
			t += T.PACE
			tries += 1
		var it = null
		for x in world.items:
			if x.kind == e[4] and not x.sold and x.global_position.distance_to(at) < 6.0:
				it = x
		if it == null:
			said += " NOTHING CAME UP"
		else:
			await _secs(2.5)
			var q: Vector3 = it.global_position
			var ground: float = maxf(load("res://scripts/isle.gd").height(q.x, q.z), -1.2)
			if it.is_broken():
				said += " BROKEN"
			if q.distance_to(at) > 14.0 or q.y < ground - 0.5:
				said += " ENDED UP %.0f m AWAY, %.1f m over the ground" % [q.distance_to(at), q.y - ground]
			it.sold = true
			it.global_position = Vector3(0, -50 - k * 4, 0)
		if T._x[k].visible or T._holes[k] == null or not T._holes[k].visible:
			said += " NO HOLE"
		if said != "":
			bad += 1
		print("TREASURE %d %s at %v: %d strokes, %.1f s%s" % [k, e[4], at.snapped(Vector3.ONE * 0.1), tries, t, said if said != "" else ", fine"])
	_check("every one of them can be dug up", bad == 0, "%d bad" % bad)
	_check("the last one pays", int(Career.data.get("money", 0)) - money == T.ALL_OF_IT and (Career.data.get("dug", [1]) as Array).is_empty(), "$%d, %s" % [int(Career.data.get("money", 0)) - money, Career.data.get("dug")])
	T.told(-1, 0, 0, [1, 4])
	_check("a latecomer sees what's left", T.left().size() == n - 2 and not T._x[1].visible and T._holes[4].visible and T._x[2].visible, "%d left" % T.left().size())
	print("TREASURE done, %d bad" % bad)


## The Cove outside its town (headland.gd): cottages one can walk into, the wreck one can walk onto, and the foghorn.
func _look_headland() -> void:
	var p = world.local_player()
	var H = world.anchors.get("headland")
	_check("the headland's there", H != null and H.whole() and H.horn_no >= 0 and H.post_no >= 0, "horn %d, post %d" % [H.horn_no if H != null else -1, H.post_no if H != null else -1])
	if H == null:
		return
	_blind(true)
	p.test_look_at = null
	var walk := func(from: Vector3, look: Vector3, ticks: int) -> void:
		_put(p, from, look)
		await _ticks(15)
		p.test_move = Vector2(0, -1)
		await _ticks(ticks)
		p.test_move = Vector2.ZERO
		await _ticks(5)
	var part := OS.get_environment("PIVOT_PART")
	if part in ["", "walk"]:
		for e: Array in H.COTS:
			var b := Basis(Vector3.UP, e[3])
			var o := Vector3(e[1], e[4], e[2]) + b * Vector3(0, 0, 2.2)
			await walk.call(o + b * Vector3(0, 0.3, -9.0), o + b * Vector3(0, 1.4, 6.0), 150)
			var l: Vector3 = b.inverse() * (p.global_position - o)
			_check("into %s through its garden" % e[0], l.z > -2.2 and absf(l.x) < 1.6 and absf(l.y - 0.16) < 0.12, "%v" % l)
		var w := Transform3D(Basis(Vector3.UP, -PI / 2), H.WRECK)
		await walk.call(w * Vector3(-8.6, 0.3, 2.0), w * Vector3(3.0, 1.6, 2.0), 190)
		var l: Vector3 = w.affine_inverse() * p.global_position
		_check("up the gangplank, onto the wreck", l.x > -2.6 and l.y > 0.9, "%v" % l)
		await walk.call(w * Vector3(0.0, 2.4, 4.0), w * Vector3(0.0, 2.6, 12.0), 170)
		l = w.affine_inverse() * p.global_position
		_check("into the captain's cabin", l.z > 7.0 and l.y > 1.0, "%v" % l)
		var chest := false
		for b in world.level_root.get_children():
			chest = chest or b is RigidBody3D and b.get_meta("kind", "") == "treasure_chest" and b.global_position.distance_to(p.global_position) < 6.0
		_check("...where the chest is", chest)
		await walk.call(w * Vector3(2.2, 1.6, 2.2), w * Vector3(2.2, 5.0, 9.0), 190)
		l = w.affine_inverse() * p.global_position
		_check("up the steps to the poop", l.y > 3.9, "%v" % l)
		await walk.call(Vector3(-184.0, H.STOOLS.y - 6.0, 856.0), Vector3(-177, 20, 868), 10)
		_check("Stoolhenge stands on level ground", absf(preload("res://scripts/isle.gd").height(H.STOOLS.x, H.STOOLS.z) - H.STOOLS.y) < 0.25 and absf(preload("res://scripts/isle.gd").height(H.STOOLS.x + 9.0, H.STOOLS.z - 9.0) - H.STOOLS.y) < 0.4)
	if part in ["", "horn"]:
		H._ready_t = 0.0
		var f: Transform3D = H.frame
		_put(p, f * Vector3(2.1, 0.1, 3.6), f * Vector3(2.1, 1.2, 2.0))
		await _ticks(30)
		_check("one can pull the lever", H.near_lever and H.full(), "%v" % (f.affine_inverse() * p.global_position))
		# a sofa on the plate
		var kinds := ["couch", "piano", "gnome", "bathtub", "cone"]
		for k in kinds:
			var i: int = world.picks.fished(k, {"couch": 45.0, "piano": 160.0, "gnome": 4.0, "bathtub": 90.0, "cone": 3.0}[k], Transform3D(f.basis, f * Vector3(0, 0.6, -4.85)), Vector3.ZERO, Vector3.ZERO)
			var it = world.items[i]
			it.spawn = Transform3D(Basis(), f * Vector3(9.0, 1.0, 4.0 - 2.0 * kinds.find(k)))      # (not back onto the plate)
			await _ticks(60)
			H._ready_t = 0.0
			world.request_horn()
			await _ticks(12)
			var again: bool = H.full()
			await _ticks(700)
			_check("off goes the %s" % k, H.last[0] == it.item_name and H.last[1] > (30.0 if k == "piano" else 45.0) and not again, "%s, %.1f m; %s" % [H.last[0], H.last[1], H._board.text.replace("\n", " / ")])
		# somebody
		H._ready_t = 0.0
		world.request_horn()
		_put(p, f * Vector3(0, 0.2, -4.85), f * Vector3(0, 1.6, -20.0))
		var fast := 0.0
		var high := 0.0
		var far := 0.0
		for i in 700:
			await _ticks(1)
			fast = maxf(fast, p.velocity.length())
			high = maxf(high, p.global_position.y - H.HORN.y)
			far = maxf(far, Vector2(p.global_position.x - H.HORN.x, p.global_position.z - H.HORN.z).length())
		_check("off goes the mover", fast > 25.0 and high > 8.0 and far > 50.0 and H.last[0] == p.pname, "%.1f m/s, %.1f m up, %.1f m away; %s" % [fast, high, far, H.last])
		_check("and is fished out again", not p.stunned and p._flung < 0.0 and p.global_position.y > 0.0, "%v" % p.global_position)
		# a car
		var car = preload("res://scripts/cars.gd").parked(world.level_root, "sedan", Color.RED, f * Vector3(0, 0.1, -4.9), 0.0)
		await _ticks(60)
		var was: Vector3 = car.global_position
		_put(p, f * Vector3(2.1, 0.1, 3.6), f * Vector3(2.1, 1.2, 2.0))
		await _ticks(5)
		H._ready_t = 0.0
		world.request_horn()
		await _ticks(500)
		_check("one's enough for one car", H.whole())
		_check("off goes a car", car.global_position.distance_to(was) > 12.0, "%.1f m" % car.global_position.distance_to(was))
		# no lever, no horn
		preload("res://scripts/smash.gd").smash(world, H.post_no, Vector3(0, 0, 9))
		await _ticks(30)
		H._ready_t = 0.0
		world.request_horn()
		await _ticks(10)
		_check("without its lever it's only a horn", not H.whole() and H._wind < 0.0)
	print("HEADLAND done")


func _look_resort() -> void:
	var p = world.local_player()
	var R = world.anchors.get("resort")
	_check("the resort's there", R != null and R.floor_no >= 0 and R.whole() and R._runs.size() == 4, "floor %d" % (R.floor_no if R != null else -1))
	if R == null:
		return
	_blind(true)
	p.test_look_at = null
	var walk := func(from: Vector3, look: Vector3, ticks: int) -> void:
		_put(p, from, look)
		await _ticks(15)
		p.test_move = Vector2(0, -1)
		await _ticks(ticks)
		p.test_move = Vector2.ZERO
		await _ticks(5)
	await walk.call(Vector3(-64.0, 0.6, -800.0), Vector3(20.0, 1.2, -800.0), 1500)
	_check("up the slope and out to the bar", p.global_position.x > 7.0 and absf(p.global_position.y - R.BOARDS) < 0.2, "%v" % p.global_position)
	for v: Array in [["No. 1", -38.5, -1.0], ["No. 2", -22.9, -1.0], ["No. 3 (sinking)", -7.3, -1.0], ["No. 4", -38.5, 1.0], ["No. 5", -22.9, 1.0]]:
		await walk.call(Vector3(v[1], 0.35, -800.0), Vector3(v[1], 1.2, -800.0 + 20.0 * v[2]), 170)
		_check("into " + v[0], absf(p.global_position.z + 800.0) > 7.9, "%v" % p.global_position)
	# on the castle
	_put(p, R.bounce * Vector3(0.0, 1.6, -0.5), R.bounce * Vector3(0.0, 1.6, 6.0))
	var hops := 0
	var high := 0.0
	var was := 0.0
	for i in 420:
		await _ticks(1)
		hops += int(p.velocity.y > 2.5 and was <= 0.5)
		was = p.velocity.y
		high = maxf(high, p.global_position.y - R.bounce.origin.y)
	_check("a mover bounces", hops >= 4 and high > 1.0, "%d times in 7 s, up to %.2f m" % [hops, high])
	# the piano
	var piano: RigidBody3D = null
	for b in world.level_root.get_children():
		if b is RigidBody3D and b.get_meta("kind", "") == "piano" and (piano == null or b.global_position.distance_to(R.BOUNCY) < piano.global_position.distance_to(R.BOUNCY)):
			piano = b
	if piano != null:
		var it = world.picks.claim(piano, piano.global_position)
		var body: RigidBody3D = world.items[it] if it is int and it >= 0 else piano
		_put(p, R.bounce * Vector3(2.2, 0.7, 1.6), R.bounce * Vector3(-1.0, 1.0, -1.0))
		await _ticks(10)
		body.global_transform = R.bounce * Transform3D(Basis(), Vector3(-1.2, 3.4, -1.0))
		body.reset_physics_interpolation()
		body.linear_velocity = Vector3.ZERO
		body.sleeping = false
		var before: float = body.get("condition") if body.get("condition") != null else 0.0
		var flew := 0.0
		var up := 0.0
		for i in 240:
			await _ticks(1)
			flew = maxf(flew, p.velocity.y)
			up = maxf(up, body.linear_velocity.y)
		_check("a piano on it, and everybody else goes up", flew > 8.0 and up > 2.0, "mover %.1f m/s, piano %.1f m/s" % [flew, up])
		_check("the piano's none the worse for it", body.get("condition") == null or float(body.condition) >= before - 0.01, "%.1f, was %.1f" % [float(body.condition) if body.get("condition") != null else -1.0, before])
	# the bell
	_put(p, Vector3(-90.4, 1.1, -808.0), Vector3(-90.4, 1.0, -811.0))
	await _ticks(30)
	_check("one can ring", R.near_bell, "%v" % p.global_position)
	for i in 3:
		world.request_bell()
		await _ticks(20)
	_check("and it rings", R.rung == 3, "%d" % R.rung)
	# the derby (its clock, not ours)
	_put(p, R.derby * Vector3(0, 0.1, -4.6), R.derby * Vector3(0, 0.3, 0))
	var k := floori(world.time / R.LAP) + 2
	var plan: Array = R.plan(k)
	var first: int = R.winner(plan)
	world.time = k * R.LAP + 18.0 + 40.0
	await _ticks(20)
	var xs: Array = R._runs.map(func(m: Node3D) -> float: return snappedf((R.derby.affine_inverse() * m.global_position).x, 0.01))
	world.time = k * R.LAP + 18.0 + float(plan[first]["time"]) + 0.2
	await _ticks(20)
	var end: Array = R._runs.map(func(m: Node3D) -> float: return snappedf((R.derby.affine_inverse() * m.global_position).x, 0.01))
	_check("they're off", xs.max() > -4.8 and xs.max() < 5.0, "after 40 s: %s" % [xs])
	_check("one of them wins", end[first] > 5.4 and end[3] < 4.0, "%s with %s" % [R.NAMES[first], end])
	print("RESORT done")


func _look_claw() -> void:
	var p = world.local_player()
	var C = world.anchors["crates"]
	_check("the Claw's there", C != null and C.pads.size() == 5 and C.tower.size() == 6 and C.stands(), "%s, %d posts and rails" % [C.pads.keys(), C.tower.size()])
	p.test_look_at = null
	var stand := func(n: String, secs: float) -> void:
		p.global_position = C.pads[n] + Vector3(0, 0.05, 0)
		p.velocity = Vector3.ZERO
		await _secs(secs)
	var off := func(secs: float) -> void:
		p.global_position = C.CLAW + Vector3(-1.2, 0.05, -7.5)
		await _secs(secs)
	await off.call(0.5)
	var was: Vector3 = C._where()
	await stand.call("right", 1.5)
	var w: Vector3 = C._where()
	_check("RIGHT sends it to the right", w.x < was.x - 2.0 and absf(w.z - was.z) < 0.1, "%v to %v" % [was, w])
	await stand.call("far", 1.6)
	var w2: Vector3 = C._where()
	_check("and AWAY away", w2.z > w.z + 2.0, "%v" % w2)
	await off.call(0.4)
	var w3: Vector3 = C._where()
	await _secs(0.5)
	_check("nobody on them: it stands still", (C._where() as Vector3).distance_to(w3) < 0.05, "%v" % C._where())
	# over something, and down (as often as it takes: it does let go)
	var won := 0
	var dropped := 0
	var seen := 0
	for k in 9:
		if won > 0 and dropped > 0:
			break
		# (the nearest thing to where it is, by hand)
		var best: Node3D = null
		for b in world.level_root.get_children():
			if b is RigidBody3D and world.picks.can(b) and b.has_meta("base"):
				var q: Vector3 = C.xf.affine_inverse() * b.global_position
				if absf(q.x) < 5.0 and q.z > 1.2 and q.z < 8.0 and q.y < 2.5 and q.y > -0.2 and not (q.x > 2.8 and q.z < 4.3) and (best == null or b.mass < best.mass):
					best = b
		if best == null:
			break
		var kind: String = best.get_meta("kind")
		var to: Vector3 = C.xf.affine_inverse() * best.global_position
		C._tell(C.IDLE, Vector2(to.x, to.z))
		await _secs(0.2)
		await stand.call("drop", 0.3)
		await off.call(0.2)
		var t := 0.0
		var had := false
		while C.state != C.IDLE and t < 30.0:
			await _secs(0.1)
			t += 0.1
			if C.state in [C.LIFT, C.CARRY] and C.got >= 0:
				had = true
		seen += int(had)
		if not had:
			print("CLAW %s: nothing" % kind)
			best.free()
			continue
		await _secs(2.5)
		var it = world.items[world.items.size() - 1]
		var out: Vector3 = C.xf.affine_inverse() * it.global_position
		var home: bool = out.z < 0.6 and out.x > 2.0
		won += int(home)
		dropped += int(not home)
		print("CLAW %s: %s at %v, %s" % [kind, "won" if home else "dropped", out, it.item_name])
		if home and won == 1:
			_check("what it brings home comes out at the front", out.z < -0.2 and out.y < 1.6, "%v" % out)
	_check("it gets hold of things", seen >= 2, "%d times" % seen)
	_check("some come home, some don't", won > 0 and dropped > 0, "%d won, %d dropped" % [won, dropped])
	# a mover in the pit
	var me_at := Vector2(-3.0, 6.0)
	for b in world.level_root.get_children():
		if b is RigidBody3D and b.has_meta("base"):
			var q: Vector3 = C.xf.affine_inverse() * b.global_position
			if Vector2(q.x, q.z).distance_to(me_at) < 1.6:
				b.free()
	p.global_position = C.xf * Vector3(me_at.x, 0.12, me_at.y)
	C._tell(C.IDLE, me_at)
	await _secs(0.3)
	C.low = C._bottom(me_at)
	C.got = -1
	C.who = 0
	C._tell(C.DROP, me_at)
	var high := 0.0
	var t2 := 0.0
	while t2 < 14.0:
		await _secs(0.1)
		t2 += 0.1
		high = maxf(high, p.global_position.y)
		if C.state == C.LIFT and C.slips >= 0.0:
			C.slips = -1.0
	var end: Vector3 = C.xf.affine_inverse() * p.global_position
	_check("it takes movers as well", high > 3.0, "%.1f m up" % high)
	_check("and drops them down the chute", end.x > 2.0 and end.z < 3.4, "%v" % end)
	print("CLAW done")


## PIVOT_LOOK=market (--freeroam): something from the street is sold at the flea market, something broken, and cargo isn't.
func _look_market() -> void:
	var p = world.local_player()
	var M = world.anchors["market"]
	var Career = load("res://scripts/career.gd")
	_blind(true)
	Career._load()
	_check("there's a market", M != null and M.plate != Vector3.ZERO, "%v" % M.plate)
	_put(p, M.plate + Vector3(0, 0.2, -4.5), M.plate)
	await _secs(1.0)
	_check("he says hello", world.voice.bubbles.any(func(b): return b["node"] == M.buyer))
	var Picks = load("res://scripts/picks.gd")
	var gnome: RigidBody3D = null
	for b in world.level_root.get_children():
		if Picks.can(b) and b.get_meta("kind") == "gnome" and b.global_position.distance_to(M.plate) < 40.0:
			gnome = b
	_check("a gnome to begin with", gnome != null and await _take(p, gnome), "%v" % gnome.global_position if gnome != null else "none")
	p.test_grab = false
	await _ticks(5)
	var it = world.items[world.items.size() - 1]
	for k in 3:
		it.sleeping = false
		it.global_transform = Transform3D(Basis(), M.plate + Vector3(0.4, 0.5, 0.3))
		it.linear_velocity = Vector3.ZERO
		if k == 1:
			it.condition = 0.0
		var money: int = Career.data["money"]
		await _secs(2.4)
		_check(["whole", "broken", "gone for good"][k], it.sold and (int(Career.data["money"]) > money) == (k < 2), "$%d, the hand at %d" % [int(Career.data["money"]) - money, int(M._hand)])
		if k < 2:
			# (another one like it)
			if k == 0:
				var one: Array = world.level_root.get_children().filter(func(b): return Picks.can(b) and b.get_meta("kind") in ["gnome", "cone", "bench"] and b.has_meta("base"))
				p.global_position = one[0].global_position + Vector3(0, 0.5, 1.0)
				world.picks.ask(one[0], one[0].global_position)
				await _ticks(5)
				it = world.items[world.items.size() - 1]
				_check("its number's used again", not it.sold and it.picked, it.item_name)
	# cargo: he won't
	it = world.items[0]
	it.junk = false
	it.global_transform = Transform3D(Basis(), M.plate + Vector3(-0.5, 1.0, 0))
	it.sleeping = false
	await _secs(2.6)
	_check("not somebody's cargo", not it.sold and world.voice.since("fence_cargo") < 5.0)
	print("MARKET done")


## PIVOT_LOOK=carry (--freeroam): things that aren't cargo get picked up: in the street, in a room; thrown, strapped
## down, and more of them than there's a number for.
func _look_carry() -> void:
	var p = world.local_player()
	var Picks = load("res://scripts/picks.gd")
	_blind(true)
	var before: int = world.items.size()
	# in the street: whatever's nearest of each kind
	var kinds := {}
	for b in world.level_root.get_children():
		if Picks.can(b) and not kinds.has(b.get_meta("kind")) and b.global_basis.y.y > 0.9 and b.global_position.y < 3.0:
			kinds[b.get_meta("kind")] = b
	print("CARRY kinds in the street: ", " ".join(kinds.keys()))
	var some := ["bench", "cone", "gnome", "trash_can", "wheelbarrow", "piano"].filter(func(k): return kinds.has(k))
	var got := 0
	for k: String in some:
		if await _take(p, kinds[k]):
			got += 1
		else:
			print("CARRY couldn't take the ", k, " at ", kinds[k].global_position if is_instance_valid(kinds[k]) else "?")
		p.test_grab = false
		await _ticks(4)
	_check("things out of the street", got == some.size(), "%d of %d, %d things now" % [got, some.size(), world.items.size() - before])
	# one of them, carried and thrown
	var it = world.items[before]
	for from: Vector3 in [Vector3(0, 0.1, 1.6), Vector3(1.6, 0.1, 0), Vector3(0, 0.1, -1.6), Vector3(-1.6, 0.1, 0)]:
		_put(p, it.global_position + from, it.global_position)
		await _ticks(20)
		var to: Vector3 = (it.global_position - p.camera.global_position).normalized()
		p.yaw = atan2(-to.x, -to.z)
		p.pitch = asin(to.y)
		await _ticks(3)
		p.test_grab = true
		await _ticks(30)
		if p.grab_item >= 0:
			break
		print("CARRY not from %v: at %v, eyes %v, sold %s, seat %d" % [from, it.global_position, p.camera.global_position, it.sold, p.seat])
		p.test_grab = false
		await _ticks(3)
	var y: float = it.global_position.y
	p.test_look_at = null        # (it's looked at all the time otherwise)
	p.pitch = 0.25
	await _ticks(60)
	_check("it can be lifted again", p.grab_item == it.item_id and it.global_position.y > y + 0.2, "%s, %.2f m up; holds %d, that is %d, %.0f kg, eyes %v, it %v" % [it.item_name, it.global_position.y - y, p.grab_item, it.item_id, it.mass, p.camera.global_position, it.global_position])
	var at: Vector3 = it.global_position
	p.test_throw = true
	await _ticks(50)
	p.test_grab = false
	_check("and thrown", it.global_position.distance_to(at) > 1.0 and p.grab_item < 0, "%.1f m" % it.global_position.distance_to(at))
	# out of a room
	var sh = world.shells
	var taken := 0
	var tried := 0
	var no := -1
	for i in sh.bs.size():
		if taken >= 3 or tried >= 5:
			break
		if not sh.bs[i].has("F") or sh.bs[i]["kind"] == "clock":
			continue
		tried += 1
		sh.keep[i] = true
		var b = sh.open(i)
		b.furnish()
		for t in 80:
			if b.furnish_some():
				break
		await _ticks(10)
		var n0: int = world.items.size()
		var pick: RigidBody3D = null
		for root in b.roots:
			for n in root.get_children():
				if pick == null and Picks.can(n) and n.has_meta("room") and n.mass < 40.0 and n.global_position.y < 2.0:
					pick = n
		if pick == null:
			continue
		var kind: String = pick.get_meta("kind")
		var room: Array = pick.get_meta("room")
		if await _take(p, pick):
			taken += 1
			no = i
			await _ticks(3)
			_check("a %s out of number %d" % [Picks.title(kind), i], not is_instance_valid(pick) and room[0].has(room[1]) and world.items.size() == n0 + 1, "worth $%d" % Picks.price(kind, 5.0))
		else:
			print("CARRY couldn't take the ", kind, " out of ", i)
		p.test_grab = false
	_check("things out of rooms", taken >= 2, "%d of %d" % [taken, tried])
	# into the truck, and strapped down
	var tr = world.truck
	it = world.items[before + 1]
	it.sleeping = false
	it.global_transform = tr.global_transform * Transform3D(Basis(), Vector3(0, 1.9, 1.5))
	it.linear_velocity = Vector3.ZERO
	await _secs(1.2)
	world.request_strap(it.item_id)
	await _ticks(5)
	_check("strapped down in the truck", it.strapped, "%s, in it: %s" % [it.item_name, tr.local_cargo_point(it.global_position)])
	# more than there are numbers for
	var all: Array = world.level_root.get_children().filter(func(b): return Picks.can(b) and b.has_meta("base"))
	for i in mini(all.size(), Picks.MOST + 6):
		var b: RigidBody3D = all[i]
		p.global_position = b.global_position + Vector3(0, 0.5, 1.0)
		world.picks.ask(b, b.global_position)
		await _ticks(1)
	await _ticks(5)
	_check("never more than %d of them" % Picks.MOST, world.items.size() - before == Picks.MOST, "%d" % (world.items.size() - before))
	_check("the strapped one's still there", world.item_by_id(it.item_id) == it and is_instance_valid(it) and it.strapped)
	var late: Array = world.street._log.filter(func(e): return e[0] == "pick")
	_check("latecomers hear of them", late.size() >= Picks.MOST, "%d" % late.size())
	print("CARRY done")


## Mover `p` goes up to `b`, looks at it, and picks it up.
func _take(p, b: RigidBody3D) -> bool:
	if not is_instance_valid(b):
		return false
	var box: AABB = b.get_meta("box") if b.has_meta("box") else load("res://scripts/interiors.gd").model_aabb(b.get_meta("kind"))
	var mid := b.global_transform * box.get_center()
	var n0: int = world.items.size()
	for a in 8:
		var d := Vector3.FORWARD.rotated(Vector3.UP, a * TAU / 8.0)
		p.test_grab = false
		_put(p, Vector3(mid.x, b.global_position.y + 0.15, mid.z) + d * (maxf(box.size.x, box.size.z) * 0.5 + 0.9), mid)
		await _ticks(6)
		var eye: Vector3 = p.camera.global_position
		var to := (mid - eye).normalized()
		p.yaw = atan2(-to.x, -to.z)
		p.pitch = asin(to.y)
		await _ticks(3)
		if p.hover_loose() == b:
			p.test_grab = true
			await _ticks(4)
			return world.items.size() == n0 + 1 and p.grab_item == n0
	return false


## PIVOT_LOOK=dodgems (--freeroam): get into a bumper car, and the others are after you. Rendered: pictures of it.
func _look_dodgems() -> void:
	var p = world.local_player()
	var D = world.anchors["dodgems"]
	_blind(true)
	var pics := DisplayServer.get_name() != "headless"
	_check("they're there", D.bodies.size() == 11, "%d, %d with somebody in" % [D.bodies.size(), D.who.filter(func(w): return w != "").size()])
	var free: Node3D = D.bodies[9]
	_put(p, free.global_position + free.global_basis.x * -1.3 + Vector3(0, 0.1, 0), free.global_position)
	await _secs(1.0)
	var cam := get_viewport().get_camera_3d()
	_check("somebody's sitting in the rest", D._faces.size() == 8, "%d, camera %s" % [D._faces.size(), str(cam.global_position.distance_to(D.at.origin)) if cam != null else "none"])
	if pics:
		await _shoot_cam(D.at * Vector3(8.0, 2.6, 5.5), D.at * Vector3(-2.0, 0.6, -2.0), 75.0)
		await _snap("dodgems_0.png")
	var c = world.steal_candidate(p.global_position)
	_check("one can take a free one", c != null and not c.is_empty() and c["kind"] == "dodgem", str(c.get("type") if c != null else null))
	world._hijack(p.peer_id, c)
	await _frames(5)
	var v = p.vehicle
	var rims := 0
	for it in preload("res://scripts/smash.gd").items:
		rims += 1 if it["broken"] else 0
	var bounces := 0
	var went := 0.0
	var theirs := 0.0
	var t := 0.0
	var fast := 0.0
	var tilt := 1.0
	var prev: Vector3 = v.linear_velocity
	if pics:
		_fp(true)
	while t < 26.0:
		await get_tree().physics_frame
		t += 1.0 / 60.0
		# round and round, out of everybody's way
		var q: Vector3 = v.global_transform.affine_inverse() * (D.at * Vector3(sin(t * 0.6) * 9.0, 0, cos(t * 0.45) * 5.0))
		p.test_drive = Vector3(1.0 if fmod(t, 5.0) < 4.2 else -1.0, clampf(atan2(q.x, -q.z) * 1.5, -1, 1), 0)
		fast = maxf(fast, v.linear_velocity.length())
		went += v.linear_velocity.length() / 60.0
		for n: int in D.nos:
			if D.who[n] != "" and D._car(n) != null:
				theirs += D._car(n).linear_velocity.length() / 300.0
		if v.global_basis.y.y < tilt - 0.03:
			tilt = v.global_basis.y.y
			print("TILT %.2f at %.2f s, y %.2f, spin %s, hit %s" % [tilt, t, v.global_position.y, v.angular_velocity, v._hit_obj.name if is_instance_valid(v._hit_obj) and v._hit_obj is Node else ""])
		bounces += 1 if (v.linear_velocity - prev).length() > 1.5 else 0
		prev = v.linear_velocity
		if pics and int(t * 60.0) in [240, 600, 900]:
			await _snap("dodgems_fp%d.png" % int(t * 60.0))
		if pics and int(t * 60.0) == 1200:
			_fp(false)
			await _shoot_cam(D.at * Vector3(-10.0, 2.9, 6.5), D.at * Vector3(1.0, 0.4, -1.0), 75.0)
			await _snap("dodgems_1.png")
	p.test_drive = Vector3.ZERO
	var on := 0
	var least := 1.0
	var out := 0
	var dents := 0.0
	var says := []
	for n: int in D.nos:
		var o = D._car(n)
		if o == null:
			continue
		on += 1
		least = minf(least, o.global_basis.y.y)
		out += 0 if D.inside(o.global_position, 0.6) else 1
		dents += o.dents
		says.append("%.1f" % o.linear_velocity.length())
	_check("the others woke up", on == 6, "%d of them on the move: %s m/s" % [on, " ".join(says)])
	_check("nobody's fallen over or got out", least > 0.9 and out == 0 and tilt > 0.85, "%.2f, %d out, mine %.2f" % [least, out, tilt])
	_check("they bounce", bounces >= 3 and dents < 0.05, "%d times, %.1f m/s at the most, %.0f m in all (the others %.0f each), dents %.2f" % [bounces, fast, went, theirs, dents])
	var gone := -rims
	for it in preload("res://scripts/smash.gd").items:
		gone += 1 if it["broken"] else 0
	_check("and the place is still standing", gone == 0, "%d broken" % gone)
	# out of it: after a while they stop
	world._event_all("seat", [p.peer_id, -1, world.vehicles.find(v)])
	_put(p, D.at * Vector3(0, 0.2, 16.0), D.at.origin)
	await _secs(14.0)
	var mo := 0.0
	for n: int in D.nos:
		if D._car(n) != null:
			mo = maxf(mo, D._car(n).linear_velocity.length())
	_check("nobody left to bump: they stop", mo < 0.2, "%.2f m/s" % mo)


## PIVOT_LOOK=karts (--freeroam): a kart is taken and driven: on the flat, then PIVOT_LAPS (2) times round the track;
## and how long those who live there need for it.
func _look_karts() -> void:
	var p = world.local_player()
	var clock = world.anchors["laps"]
	_blind(true)
	var got: Node3D = null
	var n := 0
	for b: Node3D in get_tree().get_nodes_in_group("parked_cars"):
		if b.name.begins_with("Parked_go_kart") or String(b.get("kind")) == "go_kart":
			n += 1
			if got == null or b.global_position.x > got.global_position.x:
				got = b
	_check("there are karts to take", n == 7, "%d" % n)      # (one of them went to the pictures)
	var v = load("res://scripts/car_vehicle.gd").new()
	v.configure("go_kart", Color("#D3222A"))
	v.setup(world, true)
	world.level_root.add_child(v)
	world.vehicles.append(v)
	v.place(YARD, 0.0)
	await _frames(10)
	world._event_all("seat", [p.peer_id, 0, world.vehicles.find(v)])
	v.seats[0] = p.peer_id
	await _ticks(60)
	_check("it stands on its wheels", v.global_basis.y.y > 0.995 and v.linear_velocity.length() < 0.1, "%.3f m/s, %.2f up" % [v.linear_velocity.length(), v.global_position.y])
	var from: Vector3 = v.global_position
	p.test_drive = Vector3(1, 0, 0)
	await _ticks(150)
	var went: Vector3 = v.global_position - from
	_check("goes straight", went.z < -10.0 and absf(went.x) < 0.8, "%.1f m/s after 2.5 s, %s" % [v.speed, went])
	p.test_drive = Vector3(1, 1, 0)
	var least := 1.0
	for i in 150:
		await get_tree().physics_frame
		least = minf(least, v.global_basis.y.y)
	_check("turns without falling over", absf(v.rotation.y) > 0.8 and least > 0.9, "%.2f rad, leans %.3f, %.1f m/s" % [v.rotation.y, least, v.speed])
	p.test_drive = Vector3(-1, 0, 0)
	await _ticks(200)
	_check("stops and backs up", v.speed < -1.5, "%.1f m/s" % v.speed)
	# a race
	var way: PackedVector2Array = clock.line
	var m := way.size()
	var s := posmod(clock.start - 10, m)
	var d := (way[(s + 1) % m] - way[s]).normalized()
	v.place(Vector3(way[s].x, 0.1, way[s].y), atan2(-d.x, -d.y))
	var others: Array = []
	for car in world.anchors["traffic"].cars:
		if car.kind == "go_kart":
			others.append([car, car.u, 0.0, 0.0, 0])
	print("KARTS %d race" % others.size())
	var laps := 0
	var seen := 100.0
	var at := s
	var t := 0.0
	var fast := 0.0
	var off := 0.0
	var want_laps := int(OS.get_environment("PIVOT_LAPS")) if OS.get_environment("PIVOT_LAPS") != "" else 2
	var pics := DisplayServer.get_name() != "headless"
	if pics:
		_fp(true)
	while laps < want_laps and t < 160.0:
		await get_tree().physics_frame
		t += 1.0 / 60.0
		if pics and int(t * 60.0) in [150, 420, 1320, 1500]:
			await _snap("kart_%04d.png" % int(t * 60.0))
			for o in others:
				if o[0].body.global_position.distance_to(v.global_position) < 60.0:
					var x: Transform3D = o[0].body.global_transform
					_shoot_cam(x * Vector3(-1.6, 1.3, -3.4), x * Vector3(0, 0.6, 0), 45.0)
					await _snap("kart_%04d_granny.png" % int(t * 60.0))
					_shoot_cam(v.global_transform * Vector3(2.0, 1.5, -3.2), v.global_transform * Vector3(0, 0.5, 0), 50.0)
					await _snap("kart_%04d_me.png" % int(t * 60.0))
					p.camera.make_current()
					break
		var here := Vector2(v.global_position.x, v.global_position.z)
		for k in 30:
			if way[(at + 1) % m].distance_squared_to(here) <= way[at].distance_squared_to(here):
				at = (at + 1) % m
			else:
				break
		off = maxf(off, way[at].distance_to(here))
		fast = maxf(fast, v.speed)
		if OS.get_environment("PIVOT_TRACE") != "" and int(t * 60.0) % 60 == 0:
			print("KARTS t=%.0f at %d (start %d) %s off %.1f, %.1f m/s, drive %s, clock on=%s rel=%d gate=%d, limp %.2f %s rough %.2f, cars near %d" % [t, at, clock.start, here, way[at].distance_to(here), v.speed, p.test_drive, clock.on, clock._rel, clock._gate, v.limp, v.wheel_off, v._rough, others.filter(func(o): return o[0].body.global_position.distance_to(v.global_position) < 4.0).size()])
		var ahead := 3 + int(v.speed * 0.28)
		var aim := way[(at + ahead) % m]
		var bend := absf((way[(at + ahead) % m] - way[at]).angle_to(way[(at + ahead + 7) % m] - way[(at + ahead) % m]))
		var to: Vector3 = v.global_basis.inverse() * (Vector3(aim.x, v.global_position.y, aim.y) - v.global_position)
		var want := lerpf(17.0, float(OS.get_environment("PIVOT_BEND")) if OS.get_environment("PIVOT_BEND") != "" else 8.5, clampf(bend * 1.5, 0.0, 1.0))
		p.test_drive = Vector3(1.0 if v.speed < want else -0.6 if v.speed > want + 1.5 else 0.0, clampf(atan2(to.x, -to.z) * 2.6, -1.0, 1.0), 0)
		if clock.ago < seen:
			laps += 1 if clock.ago < 0.1 else 0
			if clock.ago < 0.1:
				print("KARTS lap %d: %.1f s, up to %.1f m/s, up to %.1f m off the middle" % [laps, clock.last, fast, off])
				fast = 0.0
				off = 0.0
		seen = clock.ago
		if OS.get_environment("PIVOT_TRACE") != "" and int(t * 60.0) % 60 == 0:
			print("KARTS   they: ", " | ".join(others.map(func(o): return "u %.0f v %.1f a %.1f cause %d wait %.1f off %.1f stands %s" % [o[0].u, o[0].v, o[0].a, o[0].cause, o[0].wait, o[0].off, o[0].stands])))
		for o in others:
			if o[0].u < o[1] - 100.0:
				if o[4] > 0:
					print("KARTS granny: %.1f s" % o[2])
				o[4] += 1
				o[2] = 0.0
			o[1] = o[0].u
			o[2] += 1.0 / 60.0
	_check("round it goes, and the clock says so", laps >= want_laps, "%d laps in %.0f s, best %.1f" % [laps, t, clock.best()])
	print("KARTS DONE")


## The tractor and the golf cart: how they go, turn, stop and back up; then through a hedge and a field wall, and
## the removal truck after them. PIVOT_LOOK=farm PIVOT_WOODS=1 [PIVOT_KINDS=tractor]
func _look_farm() -> void:
	var p = world.local_player()
	var env := OS.get_environment("PIVOT_KINDS")
	var kinds: PackedStringArray = (env if env != "" else "tractor,golf_cart,truck").split(",")
	const Farm := preload("res://scripts/isle.gd")
	_blind(true)
	var woods = world.anchors["woods"]
	for kind in kinds:
		var v = world.truck
		if kind != "truck":
			v = load("res://scripts/car_vehicle.gd").new()
			v.configure(kind, Color("#C23B2E"))
			v.setup(world, true)
			world.level_root.add_child(v)
			world.vehicles.append(v)
		var yard := YARD
		if p.vehicle != null:
			await _hop_out(p.vehicle)
		v.place(yard, 0.0)
		await _frames(10)
		world._event_all("seat", [p.peer_id, 0, world.vehicles.find(v)])
		v.seats[0] = p.peer_id
		await _ticks(60)
		_check("%s stands on its wheels" % kind, v.global_basis.y.y > 0.995 and v.linear_velocity.length() < 0.1, "%.3f m/s, %.2f up" % [v.linear_velocity.length(), v.global_position.y])
		if kind != "truck":
			var from: Vector3 = v.global_position
			p.test_drive = Vector3(1, 0, 0)
			await _ticks(210)
			var went: Vector3 = v.global_position - from
			_check("%s goes straight" % kind, went.z < -12.0 and absf(went.x) < 0.8, "%.1f m/s after 3.5 s, %s" % [v.speed, went])
			p.test_drive = Vector3(1, 1, 0)
			var least := 1.0
			for i in 150:
				await get_tree().physics_frame
				least = minf(least, v.global_basis.y.y)
			_check("%s turns without falling over" % kind, absf(v.rotation.y) > 0.8 and least > 0.9, "%.2f rad, leans %.3f, %.1f m/s" % [v.rotation.y, least, v.speed])
			p.test_drive = Vector3(-1, 0, 0)
			await _ticks(200)
			_check("%s stops and backs up" % kind, v.speed < -1.5, "%.1f m/s" % v.speed)
			p.test_drive = Vector3.ZERO
		# where a hedge, and where a wall stands: across it at a run
		for what in [&"hedge_a", &"wall_a"]:
			var best: Array = []
			for own: Array in woods._grid.values():
				for t in own:
					if t.grove.isle == woods.TOWN:
						continue
					for q in t.groups:
						if q[0] != what or int(q[2]) < 6:
							continue
						var xf: Transform3D = woods._xf(t.grove.isle, int(q[1]) + int(q[2]) / 2, t.grove.mid)
						var side := xf.basis.z.normalized()
						# (level, dry, and nothing else on the way)
						var a := xf.origin - side * 13.0
						var b := xf.origin + side * 9.0
						a.y = Farm.height(a.x, a.z)
						b.y = Farm.height(b.x, b.z)
						if a.y < 0.5 or b.y < 0.5 or absf(a.y - xf.origin.y) > 1.3 or absf(b.y - xf.origin.y) > 1.3 or woods.in_the_way(a, b + side * 5.0, 2.6):
							continue
						best.append([a, b, xf.origin, side, t.grove.isle, int(q[1]) + int(q[2]) / 2, t.grove.mid])
			if best.is_empty():
				print("FARM no %s to be found" % what)
				continue
			var e: Array = best[(best.size() / 2 + kinds.find(kind) * 8) % best.size()]
			var d: Vector3 = e[3]
			v.place(e[0] + Vector3(0, 0.3, 0), atan2(-d.x, -d.z))
			await _secs(0.6)
			p.test_drive = Vector3(1, 0, 0)
			var top := 0.0
			var after := 99.0
			for i in 420:
				await get_tree().physics_frame
				var on: float = (v.global_position - e[2]).dot(d)
				if i % 30 == 0 and OS.has_environment("PIVOT_TRACE"):
					var hits: Array = []
					for o in v.get_colliding_bodies():
						hits.append("%s/%s" % [o.get_parent().name, o.name])
						for t in woods._solid:
							if t.body == o or t.hedge == o:
								for g in t.groups:
									for r in range(int(g[1]), int(g[1]) + int(g[2])):
										var x: Transform3D = woods._xf(t.grove.isle, r, t.grove.mid)
										if x.origin.distance_to(v.global_position) < 7.0 and not g[0] in woods.CROPS:
											hits.append("%s %s %.1f" % [g[0], v.to_local(x.origin).snapped(Vector3.ONE * 0.1), x.basis.y.length()])
					print("FARM %3d on %.1f v %.1f y %.2f nose %.2f ground %.2f %s" % [i, on, v.speed, v.global_position.y, v.global_basis.z.y, Farm.height(v.global_position.x, v.global_position.z), hits])
				if on < -float(v.sweep_hi.z) - 0.6:
					top = maxf(top, v.speed)
				elif on < 3.5:
					after = minf(after, v.speed)
				if on > 6.0:
					break
			p.test_drive = Vector3.ZERO
			var through: float = (v.global_position - e[2]).dot(d)
			# (it may have slid a bit to the side on its way: any of the pieces round there)
			var down := false
			for r in range(e[5] - 2, e[5] + 3):
				var lies: Transform3D = woods._xf(e[4], r, e[6])
				if lies.origin.distance_to(e[2]) < 2.6:
					down = down or (lies.basis.y.length() < 0.5 if what == &"wall_a" else lies.basis.y.normalized().y < 0.6)
			if OS.has_environment("PIVOT_TRACE"):
				var near := PackedStringArray()
				for r in range(e[5] - 3, e[5] + 4):
					var x: Transform3D = woods._xf(e[4], r, e[6])
					near.append("%.1f:%.2f" % [x.origin.distance_to(e[2]), x.basis.y.length()])
				print("FARM pieces ", near)
			_check("%s through a %s" % [kind, what], through > 3.0 and v.global_basis.y.y > 0.8 and down, "%.1f m past it, %.1f m/s before, %.1f after, at %s, %d such places" % [through, top, after, e[2], best.size()])
			await _secs(1.0)
	print("FARM DONE")


## CHUCK at work. PIVOT_FORK=drive,crate,high,car,wall (all of them if there's nothing).
func _look_fork() -> void:
	var p = world.local_player()
	var env := OS.get_environment("PIVOT_FORK")
	var only: PackedStringArray = env.split(",") if env != "" else PackedStringArray(["drive", "crate", "high", "car", "wall"])
	var shots := DisplayServer.get_name() != "headless"
	var v = load("res://scripts/lifter.gd").new()
	v.configure("forklift", Color("#D8452F"))
	v.setup(world, true)
	world.level_root.add_child(v)
	world.vehicles.append(v)
	var yard := YARD
	v.place(yard, 0.0)
	await _frames(10)
	world._event_all("seat", [p.peer_id, 0, world.vehicles.size() - 1])
	v.seats[0] = p.peer_id
	if shots:
		_fp(true)
		world.hud.visible = true
		if OS.get_environment("PIVOT_EYES") != "":
			p.flip_view()
	_blind(true)
	await _ticks(60)
	print("FORK stands at %s, leans %.3f, springs %s, wheels %s" % [v.global_position, v.global_basis.y.y, v._comp, v.c_wheels])
	_check("stands on its wheels", v.global_basis.y.y > 0.995 and absf(v.global_position.y) < 0.12 and v.linear_velocity.length() < 0.05, "%.3f m/s" % v.linear_velocity.length())
	if "drive" in only:
		var from: Vector3 = v.global_position
		p.test_drive = Vector3(1, 0, 0)
		await _ticks(150)
		var went: Vector3 = v.global_position - from
		_check("goes forwards", v.speed > 5.4 and v.speed < 7.0 and went.z < -8.0 and absf(went.x) < 0.6, "%.1f m/s, %s" % [v.speed, went])
		p.test_drive = Vector3(1, 1, 0)
		var least := 1.0
		for i in 120:
			await get_tree().physics_frame
			least = minf(least, v.global_basis.y.y)
		_check("turns right without falling over", v.rotation.y < -0.8 and least > 0.93, "%.2f rad, leans %.3f, %.1f m/s" % [v.rotation.y, least, v.speed])
		p.test_drive = Vector3(0, 0, 0)
		await _ticks(80)
		from = v.global_position
		await _ticks(60)
		_check("stands still", v.global_position.distance_to(from) < 0.02, "%.3f" % v.global_position.distance_to(from))
		p.test_drive = Vector3(-1, 0, 0)
		await _ticks(90)
		_check("backs up", v.speed < -4.0, "%.1f m/s" % v.speed)
		p.test_drive = Vector3.ZERO
		await _ticks(60)
	var Inn = load("res://scripts/interiors.gd")
	for e in [["crate", "washing_machine", 60.0], ["high", "fridge", 90.0], ["car", "", 0.0]]:
		if not e[0] in only:
			continue
		v.place(yard, 0.0)
		var b: RigidBody3D
		var at := yard + Vector3(0.05, 0.02, -4.6)
		if e[1] == "":
			b = _dig_car(at + Vector3(0, 0, -0.6), PI * 0.5)
		else:
			b = Inn.furniture(world.level_root, e[1], at, 0.0, e[2])
		await _ticks(40)
		var rests := b.global_position.y
		# up to it, slowly, till it's against what's behind the forks
		p.test_drive = Vector3(0.35, 0, 0)
		var pushed := 0.0
		for i in 160:
			await get_tree().physics_frame
			pushed = b.global_position.z - at.z
			if v.global_position.z - 1.13 < b.global_position.z + (0.9 if e[1] == "" else 0.36):
				break
		p.test_drive = Vector3.ZERO
		await _ticks(30)
		if shots:
			await _snap("%s_0.png" % e[0])
		_check("the forks slide in under it", absf(pushed) < 1.1 and v._under.has(b.get_instance_id()), "%s pushed %.2f m, under %d things, %.2f m ahead" % [e[0], pushed, v._under.size(), v.global_position.z - b.global_position.z])
		p.test_dig = 1
		await _ticks(200 if e[0] == "high" else 60)
		p.test_dig = 0
		await _ticks(20)
		if shots:
			await _snap("%s_1.png" % e[0])
		_check("and up it goes", v._holds(b) and absf(b.global_position.y - rests - v.lift - 0.055) < 0.12, "%s: %.2f m up, the forks %.2f, leans %.3f" % [e[0], b.global_position.y - rests, v.lift, v.global_basis.y.y])
		# somewhere else with it
		p.test_drive = Vector3(-1, 0.6, 0)
		await _ticks(100)
		if shots:
			await _snap("%s_2.png" % e[0])
		p.test_drive = Vector3(1, -0.6, 0)
		await _ticks(60)
		p.test_drive = Vector3.ZERO
		await _ticks(50)
		var l: Vector3 = v.forks().affine_inverse() * b.global_position
		_check("it rides along", v._holds(b) and absf(l.x) < 0.5 and l.z < -1.1 and l.z > -2.6 and b.global_basis.y.y > 0.95, "%s: at %s on them, leans %.3f, the machine %.3f" % [e[0], l, b.global_basis.y.y, v.global_basis.y.y])
		p.test_dig = 2
		for i in (200 if e[0] == "high" else 90):
			await get_tree().physics_frame
			if i % 5 == 0 and OS.get_environment("PIVOT_TELL") != "":
				print("   %3d lift %.3f lean %.3f, it's at %s, leans %.3f, held %s, turning %s" % [i, v.lift, v.lean, v.forks().affine_inverse() * b.global_position, b.global_basis.y.y, v._holds(b), b.angular_velocity])
		p.test_dig = 0
		await _ticks(30)
		_check("and it's put down", not v._holds(b) and absf(b.global_position.y - rests) < 0.08 and b.global_basis.y.y > 0.98, "%s: %.2f m up, leans %.3f, lift %.2f" % [e[0], b.global_position.y - rests, b.global_basis.y.y, v.lift])
		var there := b.global_position
		p.test_drive = Vector3(-1, 0, 0)
		await _ticks(70)
		p.test_drive = Vector3.ZERO
		await _ticks(60)
		if shots:
			await _snap("%s_3.png" % e[0])
		_check("and stays there", b.global_position.distance_to(there) < 0.25, "%s: %.2f m off, the machine %.1f m away" % [e[0], b.global_position.distance_to(there), v.global_position.distance_to(b.global_position)])
		if e[1] == "":
			Art.put_down(b, Transform3D(Basis(), yard + Vector3(20, 0.2, 0)))
		else:
			b.queue_free()
	if "truck" in only:
		# into the back of the truck with it, up the ramp
		var tk = world.truck
		v.place(yard, 0.0)
		tk.place(yard + Vector3(0, 0.05, -15.0), 0.0)
		await _ticks(90)
		var b: RigidBody3D = null
		for it in world.items:
			if is_instance_valid(it) and it.mass < 200.0 and it.half_extents.y < 0.9 and it.half_extents.x > 0.25:
				b = it
				break
		if b == null:
			b = Inn.furniture(world.level_root, "washing_machine", yard + Vector3(0.05, 0.02, -3.2), 0.0, 60.0)
		else:
			Art.put_down(b, Transform3D(Basis(), yard + Vector3(0.05, b.half_extents.y + 0.02, -3.2)))
		await _ticks(40)
		p.test_drive = Vector3(0.3, 0, 0)
		for i in 200:
			await get_tree().physics_frame
			if v.global_position.z - 1.13 < b.global_position.z + 0.42:
				break
		p.test_drive = Vector3.ZERO
		await _ticks(30)
		p.test_dig = 1
		await _ticks(50)
		p.test_dig = 0
		await _ticks(10)
		print("FORK truck: %s (%s) on the forks %s, %.2f m up, ramp %.2f open, the truck at %s" % [b.name, b.get("kind"), v._holds(b), b.global_position.y - yard.y, tk.ramp_angle, tk.global_position])
		if shots:
			await _snap("truck_0.png")
		p.test_drive = Vector3(0.6, 0, 0)
		var steep := 1.0
		for i in 420:
			await get_tree().physics_frame
			steep = minf(steep, v.global_basis.y.y)
			if OS.get_environment("PIVOT_TELL") != "" and i % 20 == 0:
				print("   %3d: %.2f m to go, %.2f m up, leans %.3f, %.1f m/s, the load %s leans %.3f, held %s" % [i, v.global_position.z - tk.global_position.z, v.global_position.y - yard.y, v.global_basis.y.y, v.speed,
					tk.global_transform.affine_inverse() * b.global_position, b.global_basis.y.y, v._holds(b)])
			if shots and i in [60, 100, 140]:
				await _snap("truck_%03d.png" % i)
			if (tk.global_transform.affine_inverse() * v.global_position).z < 1.6:
				break
		p.test_drive = Vector3.ZERO
		await _ticks(40)
		_check("up the ramp and in it goes", tk.in_cargo(tk.global_transform, b.global_position) and v._holds(b), "the load's at %s in the truck, the machine %.2f m up, leant %.3f at most" % [
			tk.global_transform.affine_inverse() * b.global_position, v.global_position.y - yard.y, steep])
		p.test_dig = 2
		await _ticks(90)
		p.test_dig = 0
		if shots:
			await _snap("truck_in.png")
		p.test_drive = Vector3(-0.6, 0, 0)
		await _ticks(200)
		p.test_drive = Vector3.ZERO
		await _ticks(40)
		if shots:
			await _snap("truck_out.png")
		_check("and stays in there when the forks come out", tk.in_cargo(tk.global_transform, b.global_position) and not v._holds(b) and b.global_basis.y.y > 0.9, "at %s, leans %.3f, condition %s, the machine %.1f m away" % [
			tk.global_transform.affine_inverse() * b.global_position, b.global_basis.y.y, b.get("condition"), v.global_position.distance_to(tk.global_position)])
	if "wall" in only:
		var bs: Array = world.shells.bs
		for i in bs.size():
			var b: Dictionary = bs[i]
			if not b.has("F") or String(b.get("style", b["kind"])) not in ["classic", "row", "modern"]:
				continue
			var f: Transform3D = b["F"]
			var into := f.basis.z.normalized()
			var foot: Vector3 = f.origin - into * 9.0 + into.cross(Vector3.UP) * 1.2
			if not _clear(foot + Vector3(0, 1.0, 0) - into * 2.0, into, 9.5, []):
				continue
			v.place(foot + Vector3(0, 0.3, 0), atan2(-into.x, -into.z))
			p.test_dig = 1
			await _ticks(50)
			p.test_dig = 0
			var cuts := _cuts()
			p.test_drive = Vector3(1, 0, 0)
			for k in 160:
				await get_tree().physics_frame
				if shots and k in [70, 80, 90, 120, 158]:
					await _snap("wall_%03d.png" % k)
			p.test_drive = Vector3.ZERO
			await _ticks(40)
			print("FORK wall: %s #%d, %d cuts, %.2f m past it, %.1f m/s, lift %.2f" % [b.get("style", b["kind"]), i, _cuts() - cuts, (v.global_position - f.origin).dot(into), v.speed, v.lift])
			break
	_blind(false)
	print("FORK DONE")


## One of every sort of fixed thing on the map gets hit, with pictures of it before, just then and after. PIVOT_KINDS=tree,solid:wood
## (as the list of sorts names them, or the beginning of that), PIVOT_FROM=n, PIVOT_N=how many sorts, PIVOT_SPEED=m/s.
func _look_break() -> void:
	var p = world.local_player()
	_put(p, YARD, null)
	_blind(true)
	var shots := DisplayServer.get_name() != "headless"
	var sorts := {}
	for i in Smash.items.size():
		var e: Dictionary = Smash.items[i]
		if e["broken"]:
			continue
		var n := String(e["kind"])
		if n == "solid":
			var s: Vector3 = (e["wb"] as AABB).size
			var how: Array = Smash.spec_of(e)
			var wide := maxf(s.x, s.z)
			n = "solid:%s:%s:%s%s" % [e.get("made", "?"), how[0], "tiny" if maxf(wide, s.y) < 1.0 else ("small" if maxf(wide, s.y) < 2.6 else ("big" if maxf(wide, s.y) < 7.0 else "huge")),
				"" if maxf(wide, s.y) < 1.0 else ("_tall" if s.y > wide * 1.6 else ("_flat" if s.y < wide * 0.35 else ""))]
		if not sorts.has(n):
			sorts[n] = []
		sorts[n].append(i)
	var names: Array = sorts.keys()
	names.sort()
	print("BREAK %d sorts among %d things" % [names.size(), Smash.items.size()])
	var env := OS.get_environment("PIVOT_KINDS")
	var only: PackedStringArray = env.split(",") if env != "" else PackedStringArray()
	var from := int(OS.get_environment("PIVOT_FROM"))
	var most := int(OS.get_environment("PIVOT_N")) if OS.get_environment("PIVOT_N") != "" else 1000
	var fast := float(OS.get_environment("PIVOT_SPEED")) if OS.get_environment("PIVOT_SPEED") != "" else 9.0
	var space := get_viewport().get_world_3d().direct_space_state
	var sun: Vector3 = world._sun.global_basis.z if world.get("_sun") != null else Vector3(0.4, 0.8, 0.3)
	var k := 0
	for n: String in names:
		if not only.is_empty() and not Array(only).any(func(o: String) -> bool: return n.begins_with(o)):
			continue
		k += 1
		if k <= from or k > from + most:
			continue
		# the one that can be seen best: nothing between it and the camera, and the sun behind that
		var best := -1
		var cam := Vector3.ZERO
		var good := -INF
		var idx: Array = sorts[n]
		for t in mini(idx.size(), 24):
			var i: int = idx[(t * 37) % idx.size()]
			var e: Dictionary = Smash.items[i]
			var mid: Vector3 = Vector3(e["pos"].x, (float(e["y0"]) + float(e["y1"])) * 0.5, e["pos"].z)
			var big: float = maxf(float(e["r"]) * 2.0, float(e["y1"]) - float(e["y0"]))
			var mine: Array[RID] = []
			for c in e["cols"]:
				if is_instance_valid(c) and c is CollisionObject3D:
					mine.append((c as CollisionObject3D).get_rid())
			for a in 12:
				var d := Vector3(cos(a * TAU / 12.0), 0.0, sin(a * TAU / 12.0))
				var c := mid + d * (2.6 + big * 1.25) + Vector3(0, 0.8 + big * 0.25, 0)
				var q := PhysicsRayQueryParameters3D.create(c, mid, 1 | 16)
				q.exclude = mine
				q.hit_from_inside = true
				var hit := space.intersect_ray(q)
				var s := d.dot(Vector3(sun.x, 0, sun.z).normalized()) - (0.0 if hit.is_empty() else 3.0 * (hit["position"] as Vector3).distance_to(mid))
				var lit := PhysicsRayQueryParameters3D.create(mid + sun * 0.4, mid + sun * 40.0, 1)
				lit.exclude = mine
				if not space.intersect_ray(lit).is_empty():
					s -= 0.8
				if s > good:
					good = s
					best = i
					cam = c
		if best < 0:
			continue
		var e: Dictionary = Smash.items[best]
		var how: Array = Smash.spec_of(e)
		var mid: Vector3 = Vector3(e["pos"].x, (float(e["y0"]) + float(e["y1"])) * 0.5, e["pos"].z)
		var tag := "%02d_%s" % [k, n.replace(":", "-")]
		_put(p, Vector3(cam.x, maxf(0.2, cam.y), cam.z), mid)
		if shots:
			await _ticks(4)
			_shoot_cam(cam, mid, 60.0)
			await _snap(tag + "_0.png")
		var side := (mid - cam).cross(Vector3.UP).normalized()
		var vel: Vector3 = (side + (mid - cam).normalized() * 0.25).normalized() * maxf(fast, float(how[1]) * 1.3)
		var had: int = world.level_root.get_child_count()
		Smash.smash(world, best, vel)
		await _ticks(9)
		if shots:
			_shoot_cam(cam, mid, 60.0)
			await _snap(tag + "_1.png")
		await _ticks(110)
		if shots:
			_shoot_cam(cam, mid, 60.0)
			await _snap(tag + "_2.png")
		print("BREAK %s (%d of them): %s, at %s, broken %s, %d new nodes" % [n, idx.size(), how, mid, e["broken"], world.level_root.get_child_count() - had])
	_blind(false)
	print("BREAK DONE")


## Every machine that stands about on the map is walked up to, taken and driven. PIVOT_KINDS=excavator,forklift (or any car).
## The garage and the workshop: PIVOT_GAR = keep, shop, drive, again, crash, tow, sell (all of them, in this order, if it isn't said).
func _look_garage() -> void:
	var p = world.local_player()
	var g = world.garage
	var T = load("res://scripts/tuning.gd")
	var Career_ = load("res://scripts/career.gd")
	var shots := DisplayServer.get_name() != "headless"
	var which: String = OS.get_environment("PIVOT_GAR") if OS.get_environment("PIVOT_GAR") != "" else "keep,shop,drive,crash,tow,again,sell"
	Career_.money()
	Career_.data["money"] = 30000
	Career_.data.erase("garage")
	Career_.data.erase("truck")
	world.hud.visible = shots
	if shots:
		_fp(true)
	_blind(true)
	var tell := func(ok: bool, what: String) -> void:
		print("GARAGE %s %s" % ["PASS" if ok else "FAIL", what])
	var make := func(kind: String, col: String, at: Vector3, yaw: float):
		var vi: int = world.vehicles.size()
		world._event_all("hijack", [vi, kind, col, Transform3D(Basis(Vector3.UP, yaw), at), "test", -1, -1])
		world._hijack_log.append([vi, kind, col, Transform3D(Basis(Vector3.UP, yaw), at), "test", -1, -1])
		return world.vehicles[vi]
	var sit := func(v, seat: int) -> void:
		if seat >= 0:
			v.seats[seat] = p.peer_id
		world._event_all("seat", [p.peer_id, seat, world.vehicles.find(v)])
	print("GARAGE bays %s, table %s, wish %s" % [str(g.bays.map(func(b): return b[0])), str(g.shop), g.wish])
	tell.call(g.bays.size() == 6 and g.cars == [-1, -1, -1, -1, -1, -1], "it's open, and empty")
	var v = null
	for what in which.split(","):
		var t0 := Time.get_ticks_msec()
		match what:
			"keep":
				# in from the street, nose first, get out: ours
				var b0: Transform3D = g._in_bay(2)
				world.anchors["traffic"].clear(b0.origin + Vector3(14, 0, 0), 30.0)
				v = make.call("car_sedan", "3c9a5b", Vector3(-177.0, 0.1, b0.origin.z), PI * 0.5)
				await _ticks(30)
				sit.call(v, 0)
				p.test_drive = Vector3(0.45, 0, 0)
				var seen: Array = []
				for i in 400:
					await _ticks(1)
					var h: Array = g.hint(p)
					if not h.is_empty() and seen.is_empty():
						seen = h
					var x: float = v.global_position.x
					p.test_drive = Vector3(0.4 if x > b0.origin.x + 2.0 and v.speed < 4.0 else -1.0 if v.speed > 0.6 and x < b0.origin.x + 1.6 else 0.0, 0, 0)
					if x < b0.origin.x + 1.9 and absf(v.speed) < 0.3:
						break
				p.test_drive = Vector3.ZERO
				await _ticks(20)
				if shots:
					await _gar_shot("ga_bay.png")
				p.test_interact = true
				await _ticks(130)
				var saved: Array = Career_.data.get("garage", [])
				tell.call(v.bay == 2 and g.cars[2] == world.vehicles.find(v) and saved.size() == 6 and saved[2] is Dictionary and saved[2]["kind"] == "car_sedan", "left in bay 2: bay %d, saved %s, it stands at %s, the hint was %s" % [v.bay, str(saved), v.global_position, str(seen)])
				# a bus: no
				var bus = make.call("bus", "ffffff", g._in_bay(4).origin + Vector3(1.0, 0.1, 0), PI * 0.5)
				await _ticks(120)
				tell.call(bus.bay < 0, "a bus isn't a car")
				world._event_all("unhijack", [world.vehicles.find(bus)])
				# ours into another bay: moves; a second one where the first lived
				v.place(g._in_bay(0).origin + Vector3(0, 0.1, 0), PI * 0.5)
				await _ticks(120)
				tell.call(v.bay == 0 and g.cars == [world.vehicles.find(v), -1, -1, -1, -1, -1], "moved over to bay 0: %s" % str(g.cars))
				var w = make.call("car_sport", "d83a34", g._in_bay(1).origin + Vector3(0, 0.1, 0), -PI * 0.5)
				await _ticks(120)
				tell.call(w.bay == 1, "a second one in bay 1: %s" % str(g.cars))
			"shop":
				if v == null:
					v = make.call("car_sedan", "3c9a5b", g.shop[0] + Vector3(0, 0.1, 0), PI * 0.5)
				v.place(g.shop[0] + Vector3(0, 0.1, 0), PI * 0.5)
				await _ticks(30)
				sit.call(v, 0)
				await _ticks(30)
				var h: Array = g.hint(p)
				var had: int = g.bank()
				g.open_panel(p)
				var ui = world.hud.tuner
				tell.call(ui != null and not h.is_empty() and h[0][0] == "T" and not world.can_move(), "on the turntable: hint %s, the counter's open" % str(h))
				if ui == null:
					continue
				await _ticks(5)
				if shots:
					await _gar_pics(ui, v)
				# only looked at: nothing's changed
				ui._show_shelf(0)
				ui._choose("paint", 3)
				var tried: Color = v.model.colour
				ui._show_shelf(4)
				tell.call(tried.is_equal_approx(Color("#FFE14A")) and v.model.colour.is_equal_approx(v.came_in()) and g.bank() == had, "tried yellow on, took it off again: %s, then %s" % [tried, v.model.colour])
				var spent := 0
				for e: Array in [[0, "paint", 3], [0, "finish", 2], [1, "wrap", 2], [2, "rims", 7], [2, "tyres", 1], [3, "wing", 3], [3, "hood", 2], [3, "pipes", 1], [3, "top", 5], [3, "neon", 1], [3, "horn", 5], [4, "engine", 3], [4, "brakes", 2], [4, "ride", 2], [4, "nitro", 2]]:
					ui._show_shelf(e[0])
					ui._choose(e[1], e[2])
					await _ticks(2)
					ui._buy()
					await _ticks(2)
					spent += T.price(e[1], e[2])
				tell.call(g.bank() == had - spent and T.at(v.tune, "engine") == 3 and v.horn_sound == "moo" and v.t_tank > 4.0, "bought it all: $%d gone of $%d, %s" % [had - g.bank(), had, str(v.tune)])
				var was: int = g.bank()
				ui._choose("engine", 0)
				ui._buy()
				ui._choose("engine", 3)
				ui._buy()
				tell.call(g.bank() == was and T.at(v.tune, "engine") == 3, "the old engine and the new one back: nothing to pay")
				Career_.data["money"] = 50
				ui._choose("nitro", 1)
				ui._buy()
				tell.call(T.at(v.tune, "nitro") == 2, "no money, no bottle")
				Career_.data["money"] = 30000
				if shots:
					await _gar_shot("ga_done.png")
				ui.close()
				await _ticks(6)       # (the key that closed it isn't for the game for three more)
				tell.call(world.hud.tuner == null and world.can_move() and T.at(v.tune, "nitro") == 2 and v.t_tank > 4.0, "closed: what's paid for is on")
				await _ticks(90)
				tell.call(v.is_upright() and absf(v.global_position.y) < 0.6 and v.linear_velocity.length() < 0.3, "it stands on its new springs: %s" % v.global_position)
				sit.call(v, -1)
			"skills":
				await _gar_skills(p, tell)
			"drive":
				await _gar_drive(T, make, sit)
			"crash":
				await _gar_crash(T, make, sit, tell)
			"tow":
				if g.cars[1] < 0:
					var q = make.call("car_sport", "d83a34", g._in_bay(1).origin + Vector3(0, 0.1, 0), PI * 0.5)
					await _ticks(120)
					print("  (%s)" % str(g.cars))
				var i: int = g.cars[1]
				var c = world.vehicles[i]
				world._event_all("tune", [i, T.bought(c.tune, "wing", 2), ""])
				c.place(Vector3(-150, 0.1, 201.3), 0.0)
				_put(p, Vector3(-150, 0.1, 235), null)
				await _ticks(60)
				world.boom.set_off("v%d" % i, c.global_position + Vector3(0, 0.5, 0), 1.0)
				await _ticks(60)
				var black: bool = c.burnt
				_put(p, Vector3(-90, 0.1, 201), null)
				for k in g._burnt:
					g._burnt[k] -= 30.0
				await _ticks(60)
				for k in g._burnt:
					g._burnt[k] -= 30.0
				await _ticks(120)
				tell.call(black and not c.burnt and g.bay_at(c.global_position) == 1 and c.extras != null and c.extras.has_node("Wing"), "blown up (%s), fetched: at %s, wing %s" % [str(black), c.global_position, str(c.extras != null and c.extras.has_node("Wing"))])
				c.place(Vector3(100, 0.1, 9.3), 0.0)
				_put(p, Vector3(-190, 0.1, 230), null)
				g._far = 100.0
				await _ticks(60)
				for k in g._alone:
					g._alone[k] -= 200.0
				await _ticks(60)
				tell.call(g.bay_at(c.global_position) == 1, "left at the other end of town: at %s" % c.global_position)
			"again":
				var before: Array = (Career_.data["garage"] as Array).duplicate(true)
				world.restart()
				await _ticks(60)
				p = world.local_player()
				var same := true
				var list: Array = []
				for b in 6:
					var i: int = g.cars[b]
					var e = before[b]
					if e == null:
						same = same and i < 0
						continue
					var c = world.vehicles[i] if i >= 0 else null
					same = same and c != null and c.car_kind == e["kind"] and c.tune == e["tune"] and g.bay_at(c.global_position) == b and c.came_in().to_html(false) == e["paint"]
					list.append([b, c.car_kind if c != null else "-", c.global_position if c != null else Vector3.ZERO, c.linear_velocity.length() if c != null else -1.0])
				tell.call(same and not list.is_empty(), "the next day they're all there: %s" % str(list))
			"sell":
				if g.cars[1] < 0:
					make.call("car_sport", "d83a34", g._in_bay(1).origin + Vector3(0, 0.1, 0), PI * 0.5)
					await _ticks(120)
				var i: int = g.cars[1]
				var c = world.vehicles[i]
				c.place(g.shop[0] + Vector3(0, 0.1, 0), PI * 0.5)
				await _ticks(20)
				sit.call(c, 0)
				await _ticks(20)
				g.wish = "car_sport"
				var much: int = g.offer(c)
				var had: int = g.bank()
				g.open_panel(p)
				await _ticks(3)
				world.hud.tuner._sell_it()
				world.hud.tuner._sell_it()
				await _ticks(10)
				tell.call(g.bank() == had + much and much > 3000 and world._vehicle_at(i) == null and g.cars[1] < 0 and p.vehicle == null and world.hud.tuner == null and Career_.data["garage"][1] == null, "sold for $%d (what they'd wanted): bays %s, I'm at %s" % [much, str(g.cars), p.global_position])
		print("  (%s: %.1f s)" % [what, (Time.get_ticks_msec() - t0) / 1000.0])
	print("GARAGE DONE")


## Getting better at things: practice, what it changes, and the treadmill.
func _gar_skills(p, tell: Callable) -> void:
	var S = load("res://scripts/skills.gd")
	var Career_ = load("res://scripts/career.gd")
	Career_.all().erase("skills")
	world.learning = true
	world.tell_good()
	var run := func(on: bool) -> float:
		_put(p, Vector3(-200, 0.1, 270), null)
		p.test_look_at = Vector3(-200, 1.6, 320)
		if on:
			Input.action_press("sprint")
		await _ticks(30)
		p.test_move = Vector2(0, -1)
		await _ticks(90)
		var v: float = Vector2(p.velocity.x, p.velocity.z).length()
		p.test_move = Vector2.ZERO
		Input.action_release("sprint")
		return v
	var v0: float = await run.call(true)
	await _ticks(70)
	var had: float = S.points("legs")
	S.learn("legs", 140.0 * 55.0)
	world.tell_good()
	var v1: float = await run.call(true)
	var w1: float = await run.call(false)
	tell.call(had > 3.0 and S.level("legs") == 10 and absf(v0 - 6.6) < 0.2 and v1 > 7.9 and absf(w1 - 4.3) < 0.1, "legs: %.1f m of practice, sprints %.2f m/s, at level %d %.2f m/s (walks %.2f)" % [had, v0, S.level("legs"), v1, w1])
	# throwing: the same box, before and after
	var far: Array = []
	for lv: float in [0.0, 60.0 * 55.0]:
		Career_.all()["skills"]["arms"] = lv
		world.tell_good()
		var it = null
		for x in world.items:
			if x.mass < 7.0 and x.mass > 2.0 and x.kind != "cactus" and not x.strapped and x.item_name.begins_with("Traffic"):
				it = x
		if it == null:
			it = world.items[0]
		_put(p, Vector3(-200, 0.1, 270), Vector3(-200, 1.6, 320))
		p.test_look_at = Vector3(-200, 1.3, 320)
		it.global_transform = Transform3D(Basis(), Vector3(-200, 1.2, 271.6))
		it.linear_velocity = Vector3.ZERO
		it.angular_velocity = Vector3.ZERO
		await _ticks(2)
		p.grab_item = it.item_id
		p.grab_local = Vector3.ZERO
		p.hold_dist = 1.6
		p.test_grab = true
		await _ticks(40)
		p.test_throw = true
		await _ticks(3)
		p.test_grab = false
		await _ticks(150)
		far.append([it.item_name, snappedf(it.mass, 0.1), snappedf(it.global_position.z - 271.6, 0.1)])
	tell.call(float(far[1][2]) > float(far[0][2]) * 1.25, "throwing: %s" % str(far))
	# the treadmill: standing still one goes off the back of it, running one stays
	Career_.all()["skills"] = {}
	world.tell_good()
	var mill: Node3D = null
	for b in world.level_root.find_children("*", "StaticBody3D", true, false):
		if b.has_meta("belt"):
			mill = b
	if mill == null:
		tell.call(false, "there's no treadmill")
		return
	var way: Vector3 = mill.get_meta("belt")
	var stays := [0.0, 0.0]
	for k in 2:
		_put(p, mill.global_position + Vector3(0, 0.35, 0) + way * 0.1, null)
		p.test_look_at = p.global_position - way * 30.0 + Vector3(0, 1.5, 0)
		if k == 1:
			Input.action_press("sprint")
		await _ticks(10)
		var off := 0
		var x0 := 0.0
		for i in 360:
			var rel: float = (p.global_position - mill.global_position).dot(way)
			# (running just as hard as it takes)
			p.test_move = Vector2(0, -clampf(0.5 + (rel - 0.0) * 1.6 + p._belt / 6.6 * 0.5, 0.0, 1.0)) if k == 1 else Vector2.ZERO
			await _ticks(1)
			if p.global_position.y > mill.global_position.y + 0.12:
				off = i
			else:
				break
		stays[k] = off / 60.0
		p.test_move = Vector2.ZERO
		Input.action_release("sprint")
		await _ticks(20)
	tell.call(stays[0] < 2.0 and stays[0] > 0.3 and stays[1] > 5.5, "the treadmill at %s: standing one's off it after %.1f s, running one stays %.1f s; legs %.0f points" % [mill.global_position, stays[0], stays[1], S.points("legs")])
	Career_.all().erase("skills")
	world.learning = false
	world.tell_good()


func _gar_shot(file: String) -> void:
	_blind(false)
	await _shot(file)
	_blind(true)


## The counter from in front, every shelf of it.
func _gar_pics(ui, v) -> void:
	ui._look(9.0)
	for e: Array in [[0, "paint", 3, 0.75], [1, "wrap", 2, 0.75], [2, "rims", 7, 1.4], [3, "top", 5, 2.4], [4, "engine", 2, -0.6]]:
		ui._show_shelf(e[0])
		ui._choose(e[1], e[2])
		ui._turn = v.global_rotation.y + e[3]
		ui._idle = 0.0
		ui._bar_now = load("res://scripts/tuning.gd").figures("car_sedan", ui._wearing())
		await _ticks(3)
		ui._look(9.0)
		await _gar_shot("ga_shelf_%d.png" % e[0])


## How fast, how hard, how well round a corner: as it came and with everything on (on the runway).
func _gar_drive(T, make: Callable, sit: Callable) -> void:
	var p = world.local_player()
	var at := Vector3(-332.0, 0.1, 300.0)
	for kind: String in (OS.get_environment("PIVOT_KINDS") if OS.get_environment("PIVOT_KINDS") != "" else "car_sedan,car_sport,truck_box").split(","):
		for t: Dictionary in [{}, {"engine": 3, "brakes": 2, "tyres": 1, "nitro": 2}, {"engine": 3, "tyres": 3}, {"ride": 3, "engine": 2}, {"ride": 1, "tyres": 1}]:
			var v = make.call(kind, "ffffff", at, 0.0)
			T.put_on(v, t)
			await _ticks(40)
			sit.call(v, 0)
			await _ticks(5)
			var line := "GARDRIVE %-10s %-50s" % [kind, str(t)]
			# flat out
			var gone := 0.0
			var to60 := 0.0
			for i in 60 * 11:
				p.test_drive = Vector3(1, clampf((v.global_position.x + 332.0) * -0.03 - v.global_basis.z.x * -1.2, -0.3, 0.3), 0)
				p.test_lift = 1.0 if t.has("nitro") else 0.0
				await _ticks(1)
				if to60 == 0.0 and v.speed > 26.8:
					to60 = (i + 1) / 60.0
				gone = maxf(gone, v.speed)
			var x_end: float = absf(v.global_position.x + 332.0)
			var up: float = v.global_basis.y.y
			# and stop
			p.test_lift = 0.0
			var from: Vector3 = v.global_position
			var v0: float = v.speed
			var n := 0
			while v.speed > 0.5 and n < 600:
				p.test_drive = Vector3(-1, 0, 0)
				await _ticks(1)
				n += 1
			var stop: float = from.distance_to(v.global_position)
			line += "  60 mph in %4.1f s, flat out %4.1f m/s (%.1f m off the line, upright %.2f), stops from there in %3.0f m (%.1f m/s2)" % [to60, gone, x_end, up, stop, v0 * v0 / maxf(2.0 * stop, 0.1)]
			# round a corner at 14 m/s
			v.place(Vector3(-332.0, 0.1, 300.0), 0.0)
			await _ticks(20)
			while v.speed < 14.0:
				p.test_drive = Vector3(1, 0, 0)
				await _ticks(1)
			var turned := 0.0
			var slip := 0.0
			var lean := 1.0
			for i in 90:
				p.test_drive = Vector3(0.45, 1, 0)
				await _ticks(1)
				if i > 30:
					turned += absf(v.angular_velocity.y) * v.linear_velocity.length() / 59.0
					var side: Vector3 = v.global_basis.inverse() * v.linear_velocity
					slip = maxf(slip, absf(atan2(side.x, -side.z)))
				lean = minf(lean, v.global_basis.y.y)
			line += "; corner %.1f m/s2, slides %.0f deg, leans %.2f" % [turned, rad_to_deg(slip), lean]
			p.test_drive = Vector3.ZERO
			print(line)
			sit.call(v, -1)
			world._event_all("unhijack", [world.vehicles.find(v)])
			await _ticks(3)


## Into a wall with everything on the roof: it comes off; mended, it's on again.
func _gar_crash(T, make: Callable, sit: Callable, tell: Callable) -> void:
	var p = world.local_player()
	for dv: float in [4.0, 13.0]:
		var v = make.call("car_sedan", "4fa3e0", YARD, PI)
		T.put_on(v, {"top": 5, "wing": 2, "hood": 2, "pipes": 1, "wrap": 5, "rims": 2, "ride": 1})
		await _ticks(40)
		var had: Array = v.extras.get_children().map(func(n): return String(n.name))
		var loose0 := get_tree().get_nodes_in_group("rubble").size()
		world._event_all("tdent", [Vector3(0, 0.6, -2.2), Vector3(0, 0, 0.35 * dv / 13.0), 0.9, dv, 77, world.vehicles.find(v)])
		await _ticks(20)
		var has: Array = v.extras.get_children().map(func(n): return String(n.name))
		var off := had.size() - has.size()
		tell.call(off == 0 if dv < 5.0 else off >= 2, "hit with %.0f m/s: %s of %s still on" % [dv, str(has), str(had)])
		world._event_all("mend", [world.vehicles.find(v), v.global_position + Vector3(0, 0.1, 0), v.global_rotation.y])
		await _ticks(30)
		var again: Array = v.extras.get_children().map(func(n): return String(n.name))
		tell.call(again.size() == had.size() and v.is_upright(), "mended: %s" % str(again))
		world._event_all("unhijack", [world.vehicles.find(v)])
	print("  (rubble before %d)" % 0)


## PIVOT_LOOK=level: does everything that's parked stand on its four wheels? (How far the ground is from each corner.)
func _look_level() -> void:
	await _ticks(4)
	var bad := 0
	var n := 0
	for car: Node3D in get_tree().get_nodes_in_group("parked_cars"):
		n += 1
		var d: Dictionary = world.Cars.spec(car.kind)
		var hx: float = float(d.get("w", 1.8)) * 0.42
		var hz: float = float(d.get("l", 4.2)) * 0.36
		var off: Array = []
		for e in [[-hx, -hz], [hx, -hz], [-hx, hz], [hx, hz]]:
			var at := car.global_transform * Vector3(e[0], 0, e[1])
			var q := PhysicsRayQueryParameters3D.create(at + Vector3.UP * 0.9, at + Vector3.DOWN * 3.0, 1)
			q.exclude = [(car as CollisionObject3D).get_rid()]
			var hit := car.get_world_3d().direct_space_state.intersect_ray(q)
			off.append(snappedf(at.y - (hit["position"].y if not hit.is_empty() else at.y - 9.0), 0.01))
		if off.max() - off.min() > 0.34 or absf(off.max()) > 0.4:
			bad += 1
			print("LEVEL %s at %s: %s" % [car.kind, car.global_position.snapped(Vector3.ONE * 0.1), str(off)])
	print("LEVEL DONE %d, %d bad" % [n, bad])


func _look_take() -> void:
	var p = world.local_player()
	var env := OS.get_environment("PIVOT_KINDS")
	var kinds: PackedStringArray = (env if env != "" else "excavator,forklift").split(",")
	_blind(true)
	var all: Array = []
	for b in get_tree().get_nodes_in_group("parked_cars"):
		if b.kind in kinds:
			all.append([b, b.kind, b.global_transform, b.get_meta("base")])
	print("TAKE %d of them" % all.size())
	var good := 0
	for e in all:
		if not is_instance_valid(e[0]):
			continue
		var xf: Transform3D = (e[0] as Node3D).global_transform
		var slid: float = xf.origin.distance_to(e[3])
		var door: Vector3 = xf * (world.Cars.door(e[1]) + Vector3(0, 0.15, 0))
		_put(p, door, null)
		p.release(false)
		await _ticks(20)
		var pr: String = p.near_truck_prompt()
		var from: Vector3 = p.global_position
		p.test_interact = true
		await _ticks(30)
		var v = p.vehicle
		if v == null or v.get("car_kind") != e[1] or v.get("works") != (true if world.MACHINES.has(e[1]) else null):
			print("TAKE FAIL %s at %s: prompt '%s', in %s, stood at %s (wanted %s)" % [e[1], e[3], pr, v, from, door])
			if v != null:
				p.test_interact = true
				await _ticks(30)
			continue
		await _ticks(40)
		var stands: float = v.global_basis.y.y
		var at0: Vector3 = v.global_position
		p.test_drive = Vector3(-1, 0, 0)
		await _ticks(70)
		var back: float = v.global_position.distance_to(at0)
		p.test_drive = Vector3(1, 0.3, 0)
		await _ticks(110)
		p.test_drive = Vector3.ZERO
		await _ticks(30)
		var on := maxf(back, v.global_position.distance_to(at0))
		var ok: bool = on > 1.5 and v.global_basis.y.y > 0.8 and slid < 0.4
		good += 1 if ok else 0
		print("TAKE %s %s at %s: it had slid %.2f m, prompt '%s', leans %.3f then %.3f, went back %.1f m, %.1f m in all" % ["ok" if ok else "FAIL", e[1], e[3], slid, pr, stands, v.global_basis.y.y, back, on])
		p.test_interact = true
		await _ticks(40)
		if p.vehicle != null:
			print("TAKE FAIL %s: can't get out" % e[1])
			p.test_interact = true
			await _ticks(40)
	_blind(false)
	print("TAKE DONE %d of %d" % [good, all.size()])


## Turns the driver's eyes to what the bucket's meant to go for.
func _dig_look(v, p) -> void:
	for k in 4:
		var from: Vector3 = v.global_position + Vector3(0, v.chase_high, 0) - Basis(Vector3.UP, p.yaw).x * float(v.chase_side)
		if not p.chasing():
			from = v.seat_transform(0).origin
		var d: Vector3 = (p.test_aim - from).normalized()
		p.yaw = atan2(-d.x, -d.z)
		p.pitch = asin(d.y)


## One of the town's parked cars, brought over.
func _dig_car(pos: Vector3, yaw: float) -> RigidBody3D:
	for b in get_tree().get_nodes_in_group("parked_cars"):
		if b.kind in ["car", "car_sedan", "car_wagon", "car_suv"] and b.damage == 0.0 and b.no >= 0 and not b.has_meta("dug"):
			b.set_meta("dug", true)
			Art.put_down(b, Transform3D(Basis(Vector3.UP, yaw), pos))
			b.linear_velocity = Vector3.ZERO
			b.sleeping = false
			return b
	return null


func _ticks(n: int) -> void:
	var p = world.local_player()
	for i in n:
		await get_tree().physics_frame
		if p.test_aim != Vector3.INF and p.vehicle != null and p.vehicle.get("aims") == true:
			_dig_look(p.vehicle, p)


## A wall on the ground floor and one upstairs.
func _dig_walls(v, p, shots: bool) -> void:
	var bs: Array = world.shells.bs
	var n := 0
	for i in bs.size():
		var b: Dictionary = bs[i]
		if n >= (int(OS.get_environment("PIVOT_N")) if OS.get_environment("PIVOT_N") != "" else 1) or not b.has("F") or String(b.get("style", b["kind"])) not in ["classic", "row", "modern", "house"]:
			continue
		var f: Transform3D = b["F"]
		var into := f.basis.z.normalized()
		var foot: Vector3 = f.origin - into * 6.3
		if not _clear(foot + Vector3(0, 1.4, 0) - into * 4.0, into, 9.5, []) or not _clear(foot + Vector3(0, 1.4, 0) - into.cross(Vector3.UP) * 3.5, into.cross(Vector3.UP), 7.0, []):
			continue
		n += 1
		v.place(foot + Vector3(0, 0.3, 0), atan2(-into.x, -into.z))
		var side := into.cross(Vector3.UP)
		for e in [[1.7, "downstairs"], [5.0, "upstairs"]]:
			p.test_aim = f.origin + Vector3(0, e[0], 0) + side * 1.2
			p.test_up = -into
			p.test_dig = 0
			await _ticks(170)
			var cuts := _cuts()
			var before: Vector3 = v.global_position
			p.test_dig = 1
			var reach := 0.0
			for k in 150:
				await get_tree().physics_frame
				reach = maxf(reach, (v._mid_of(v.bucket()).origin - f.origin).dot(into))
				if k % 6 == 0 and OS.get_environment("PIVOT_TELL") != "":
					print("   %3d %s bucket %.2f in, %.2f up, tip %.0f, going %.1f m/s, blow %s" % [k, e[1], (v._mid_of(v.bucket()).origin - f.origin).dot(into), v._mid_of(v.bucket()).origin.y - f.origin.y, rad_to_deg(v.tip), v.tool_vel.length(), v._blow])
				if shots and k in [8, 20, 34, 60, 148]:
					await _snap("wall%d_%s_%03d.png" % [n, e[1], k])
			p.test_dig = 0
			await _ticks(60)
			p.test_up = Vector3.UP
			_check("a hole %s" % e[1], _cuts() > cuts, "%s #%d: %d cuts, the bucket %.2f m past the wall, the machine moved %.2f m" % [b.get("style", b["kind"]), i, _cuts() - cuts, reach, v.global_position.distance_to(before)])


## The wall goes, and what hangs on it? A truck through the outer wall behind a PIVOT_WHAT (mirror_oval), seen from inside
## the room. PIVOT_N=2 (how many of them), PIVOT_SPEED=14, PIVOT_ANY=1 (any building, any wall: a piece of it just goes).
## PIVOT_WHAT=person: somebody who's by the wall (with PIVOT_ANY=1).
func _look_hung() -> void:
	var what: String = OS.get_environment("PIVOT_WHAT") if OS.get_environment("PIVOT_WHAT") != "" else "mirror_oval"
	var most := int(OS.get_environment("PIVOT_N")) if OS.get_environment("PIVOT_N") != "" else 2
	var speed := float(OS.get_environment("PIVOT_SPEED")) if OS.get_environment("PIVOT_SPEED") != "" else 14.0
	var sh = world.shells
	var bs: Array = sh.bs
	var truck = world.truck
	var shots := DisplayServer.get_name() != "headless"
	var any := OS.get_environment("PIVOT_ANY") != ""
	_blind(true)
	var n := 0
	var tried := 0
	for i in bs.size():
		if n >= most or tried > (160 if any else 70):
			break
		if not bs[i].has("F") or not any and not String(bs[i]["kind"]).contains("house"):
			continue
		tried += 1
		sh.keep[i] = true
		var b = sh.open(i)
		b.furnish()
		for t in 60:
			if b.furnish_some():
				break
		var found = null
		if what == "person" and b.crowd != null:
			for p in b.crowd.people:
				for k in b.outside:
					var s = b.slabs[k]
					var q: Vector3 = s.local(p.at + Vector3(0, 1.2, 0))
					if q.z < -s.thick and q.z > -s.thick - 1.9 and q.x > 1.0 and q.x < s.length - 1.0:
						for r in b.roots:
							var l: Vector3 = r.to_local(p.at)
							if absf(l.x) < float(r.get_meta("w", 5.0)) * 0.5 and l.z < 0.1 and l.z > -float(r.get_meta("d", 5.0)) - 0.1:
								found = [r, p.node, s, q, k, p.at + Vector3(0, 1.2, 0)]
		for root in b.roots:
			if what == "person":
				break
			for ch in root.get_children():
				if String(ch.get_meta("prop", "")) != what:
					continue
				var c: Vector3 = (ch as Node3D).global_transform * load("res://scripts/interiors.gd").bounds(ch).get_center()
				for k in (b.slabs.size() if any else b.outside):
					var s = b.slabs[k]
					var q: Vector3 = s.local(c)
					var near: bool = q.z < -s.thick + 0.05 and q.z > -s.thick - 0.25 or k >= b.outside and q.z > -0.05 and q.z < 0.25
					if near and (any and q.x > 0.3 and q.x < s.length - 0.3 or q.x > 1.4 and q.x < s.length - 1.4):
						if any or _clear(s.at(Vector2(q.x, 1.35), 0.8), s.n, 22.0, []):
							found = [root, ch, s, q, k, c]
		if found == null:
			sh.keep.erase(i)
			sh.shut(i)
			continue
		var root: Node3D = found[0]
		var s = found[2]
		var q: Vector3 = found[3]
		print("HUNG #%d %s wall %d at u %.2f y %.2f room %s: %s" % [i, bs[i]["kind"], found[4], q.x, q.y, root.get_meta("theme", ""),
			root.get_children().map(func(e): return "%s%s" % [e.get_meta("prop", e.get_meta("kind", e.get_class())), "*" if e is RigidBody3D else ""])])
		var from: Vector3 = s.at(Vector2(q.x, 0.0), 17.0)
		await get_tree().physics_frame
		truck.place(Vector3(from.x, 0.3, from.z), atan2(s.n.x, s.n.z))
		await _secs(0.5)
		var w: float = root.get_meta("w", 5.0)
		var d: float = root.get_meta("d", 5.0)
		# (from the corner of the room that sees it best)
		var eye := Vector3.ZERO
		var best := -1.0
		for x in [-w * 0.5 + 0.35, w * 0.5 - 0.35, 0.0]:
			for z in [-d + 0.35, -0.75]:
				var e: Vector3 = root.to_global(Vector3(x, 1.75, z))
				var far := e.distance_to(found[5])
				var front: float = (-(s.local(e).z + s.thick) if q.z < -s.thick * 0.5 else s.local(e).z) / maxf(far, 0.1)
				if front * minf(far, 4.0) > best:
					best = front * minf(far, 4.0)
					eye = e
		var look_at: Vector3 = (found[5] as Vector3) + Vector3(0, -0.45, 0)
		if shots:
			await _frames(2)
			_shoot_cam(eye, look_at, 80.0)
			await _snap("hung_%d_00.png" % n)
		var cuts := _cuts()
		if any:
			var hole := PackedVector2Array([Vector2(q.x - 1.1, -0.1), Vector2(q.x + 1.1, -0.1), Vector2(q.x + 1.1, 2.6), Vector2(q.x - 1.1, 2.6)])
			world.wall_cut(i, found[4], hole, s.n * speed * (-1.0 if q.z < -s.thick * 0.5 else 1.0) * 0.6, 5, truck, 4.0)
		else:
			truck.linear_velocity = -s.n * speed
		var at := -1
		for t in 240:
			await get_tree().physics_frame
			if at < 0 and (_cuts() > cuts or any):
				at = t
			if at >= 0 and shots and t - at in ([4, 12, 30, 90, 200] if what == "person" else [2, 6, 14, 30, 80]):
				_shoot_cam(eye, look_at, 80.0)
				await _snap("hung_%d_%02d.png" % [n, t - at])
			if what == "person" and at >= 0 and t - at in [1, 12, 60, 200]:
				print("HUNG %d ticks on: %s" % [t - at, b.crowd.people.map(func(p): return "%s:%s/%s" % [p.kind.trim_prefix("ped_"), ["ON", "DOWN", "LEAP"][p.state], p.mood if p.mood_t > 0.0 else p.pose])])
			if at >= 0 and t - at > (205 if what == "person" else 90):
				break
		var still: Array = []
		for ch in root.get_children():
			var kind := String(ch.get_meta("prop", ch.get_meta("kind", "")))
			if ch is RigidBody3D and (ch as RigidBody3D).linear_velocity.length() > 0.2:
				kind += " (moves)"
			if kind != "" and not ch.is_queued_for_deletion():
				still.append(("%s*" if ch is RigidBody3D else "%s") % kind)
		print("HUNG after (%s, truck %.1f m/s): %s" % ["broke" if at >= 0 else "WALL HELD", truck.linear_velocity.length(), still])
		if shots:
			_shoot_cam(s.at(Vector2(q.x + 3.5, 2.6), 7.5), s.at(Vector2(q.x, 1.2), 0.0), 60.0)
			await _snap("hung_%d_99.png" % n)
		n += 1
		truck.place(Vector3(100, 0.3, 82), 0.0)
		sh.keep.erase(i)
	_blind(false)
	print("HUNG DONE %d of %d" % [n, tried])


## Somebody's run over, from the side, tick by tick, with others standing by. PIVOT_WITH=car_sedan,truck; PIVOT_SPEED=8,16
## (one after the other), PIVOT_WHO=ped_business, PIVOT_BRAKE=1 (the driver does after a moment).
func _look_runover() -> void:
	var ppl = world.anchors["people"]
	var shots := DisplayServer.get_name() != "headless"
	var with: String = OS.get_environment("PIVOT_WITH") if OS.get_environment("PIVOT_WITH") != "" else "car_sedan"
	var speeds: String = OS.get_environment("PIVOT_SPEED") if OS.get_environment("PIVOT_SPEED") != "" else "8,16"
	var who: String = OS.get_environment("PIVOT_WHO") if OS.get_environment("PIVOT_WHO") != "" else "ped_business"
	_blind(true)
	_put(world.local_player(), Vector3(100, 0.1, 82), null)
	var n := 0
	for w in with.split(","):
		var v = world.truck
		if w != "truck":
			v = load("res://scripts/car_vehicle.gd").new()
			v.configure(w, Color("#E8C547"))
			v.setup(world, true)
			world.level_root.add_child(v)
			world.vehicles.append(v)
		for sp in speeds.split(","):
			var speed := float(sp)
			var spot := Vector3(100.0, 0.03, 73.3)
			var dir := Vector3(-1, 0, 0)
			world.anchors["traffic"].clear(spot, 70.0)
			var crowd = ppl.add_place(spot, 12.0)
			var p = ppl.add_at(crowd, who, 3 + n, spot, 0.4, "phone2", 0.0, "", 60000 + n * 10)
			var kinds := ["ped_doctor", "ped_lady", "ped_tourist", "ped_office", "ped_punk"]
			for i in 5:
				ppl.add_at(crowd, kinds[i], 7 + i, spot + Vector3(-7.0 + 3.1 * i, 0, 5.6 if i % 2 == 0 else -5.4), PI if i % 2 else 0.0, "stand", 0.0, "", 60001 + n * 10 + i)
			v.place(spot - dir * (speed * 0.6 + 5.0) + Vector3(0, 0.25, 0), atan2(-dir.x, -dir.z))
			await get_tree().physics_frame
			_shoot_cam(spot + Vector3(1.0, 1.7, 7.5), spot + Vector3(0, 0.9, 0), 55.0)
			await _secs(0.4)
			_blind(true)       # (_secs switched it on again)
			if OS.get_environment("PIVOT_JUMP") == "":
				p.mood = "phone2"      # (busy: doesn't see it coming)
				p.mood_t = 6.0
			v.linear_velocity = dir * speed
			var at := -1
			var line := "RUNOVER %s %.0f m/s:" % [w, speed]
			var top := 0.0
			var last := ""
			for i in 1100:
				await get_tree().physics_frame
				if at < 0 and p.state != 0:
					at = i
				if at < 0:
					v.linear_velocity = dir * speed + Vector3(0, v.linear_velocity.y, 0)
					if i > 200:
						break
					continue
				var t := i - at
				if OS.get_environment("PIVOT_BRAKE") != "" and t > 14:
					v.linear_velocity = v.linear_velocity.move_toward(Vector3(0, v.linear_velocity.y, 0), 7.5 / 60.0)
				var hips: Vector3 = p.node.global_position
				top = maxf(top, p.node.global_position.y)
				if t in [0, 4, 8, 14, 24, 40, 70]:
					line += " t%d x%.1f y%.2f v%.1f |" % [t, (hips - spot).dot(dir), hips.y, v.linear_velocity.length()]
				var now := "%s %s%s" % [["ON", "DOWN", "LEAP"][p.state], p.mood if p.mood_t > 0.0 else "-", " limps" if p.limp_t > 0.0 else ""]
				for q in crowd.people:
					if q != p and (q.errand != "" or q.mood_t > 0.0 or q.panic > 0.0):
						now += ", %s:%s%s%s" % [q.kind.trim_prefix("ped_"), q.errand + " " if q.errand != "" else "", q.mood if q.mood_t > 0.0 else "", " runs" if q.panic > 0.0 else ""]
				if now != last:
					last = now
					line += "\n    %.1f s: %s" % [t / 60.0, now]
				var when := [1, 4, 7, 11, 16, 24, 36, 60, 120, 210, 300, 380, 440, 520]
				if OS.get_environment("PIVOT_TIMES") != "":
					when = Array(OS.get_environment("PIVOT_TIMES").split(",")).map(func(x: String) -> int: return int(x))
				if shots and t in when:
					var mid: Vector3 = spot.lerp(hips, 0.6 if t < 40 else 1.0)
					var back := 7.0 if t < 16 else 8.5 if t < 60 else 5.2
					_shoot_cam(Vector3(mid.x + 1.6, 1.8, mid.z + back), Vector3(mid.x, 0.9, mid.z), 55.0)
					await _snap("runover_%d_%03d.png" % [n, t])
				if t > 60 and p.state == 0 and p.mood_t <= 0.0:
					line += "\n    walks on after %.1f s" % (t / 60.0)
					break
			var others := []
			for q in crowd.people:
				if q != p:
					others.append("%s:%s/%s" % [q.kind.trim_prefix("ped_"), q.errand, q.mood])
			print(line, "\n    highest %.2f m; car %s dents %.2f; by them: %s" % [top, "%.1f m/s" % v.linear_velocity.length(), v.dents, " ".join(others)])
			n += 1
			v.linear_velocity = Vector3.ZERO
			ppl.move_out(crowd)
	_blind(false)
	print("RUNOVER DONE")


## A picture of this very frame.
func _snap(file: String) -> void:
	_blind(false)
	await RenderingServer.frame_post_draw
	_blind(true)     # (nobody's looking till the next one)
	var dir := OS.get_environment("PIVOT_SHOTS_DIR")
	get_viewport().get_texture().get_image().save_png((dir if dir != "" else "user://") + "/" + file)


## How far apart two outlines are (less than nothing: how deep they're in each other).
static func _apart_by(a: PackedVector2Array, b: PackedVector2Array) -> float:
	var in_ := Geometry2D.intersect_polygons(a, b)
	if not in_.is_empty():
		var least := INF
		for q: PackedVector2Array in [a, b]:
			for i in q.size():
				var e := q[(i + 1) % q.size()] - q[i]
				if e.length() < 0.02:
					continue
				var m := Vector2(e.y, -e.x).normalized()
				for s: float in [1.0, -1.0]:
					var most := -INF
					var low := INF
					for p in a:
						most = maxf(most, p.dot(m * s))
					for p in b:
						low = minf(low, p.dot(m * s))
					if most - low > 0.0:
						least = minf(least, most - low)
		return -least
	var out := INF
	for i in a.size():
		for k in b.size():
			var c := Geometry2D.get_closest_points_between_segments(a[i], a[(i + 1) % a.size()], b[k], b[(k + 1) % b.size()])
			out = minf(out, c[0].distance_to(c[1]))
	return out


## The job's own plane blows up far from home: a spare one, the crew and the cargo at the pickup again.
## (a look for a plane's job: PIVOT_JOB_IDS)
func _look_spare() -> void:
	for id in range(1, world.Jobs.count()):
		if world.Jobs.get_job(id).get("transport", "") == "plane":
			world.load_job(id)
			break
	await _frames(30)
	world.time = maxf(world.time, 3.0)
	var v = world.truck
	print("SPARE the job's %s, home %s, %d things, drop %s" % [v.kind, v.home.origin, world.items.size(), world.anchors["dropoff"]])
	var p = world.local_player()
	var far := Vector3(-330, 60, -400)
	v.place(far, 0.0)
	for it in world.items:
		it.global_position = Vector3(-300 + randf() * 6.0, 1.0, -760)
	p.global_position = Vector3(-300, 0.5, -755)
	await _secs(1.0)
	world.boom.hurt("v0", 90.0)
	var t0: float = world.time
	while not v.burnt and world.time - t0 < 14.0:
		await _secs(0.25)
	_check("it blows up", v.burnt, "after %.1f s, hurt %.0f" % [world.time - t0, v.hurt])
	await _secs(10.5)
	_check("there's a new one at home", not v.burnt and v.global_position.distance_to(v.home.origin) < 2.0, "at %s" % v.global_position)
	_check("the crew is back", p.global_position.distance_to(v.home.origin) < 70.0, "at %s" % p.global_position)
	var n := 0
	var all := 0
	for it in world.items:
		if not it.junk:
			all += 1
			if it.global_position.distance_to(it.spawn.origin) < 6.0:
				n += 1
	_check("so is the cargo", n >= all - 1, "%d of %d" % [n, all])
	print("SPARE DONE")


## Somebody takes the airliner that waits at the end of the runway; one plane flies into another; an
## explosion under a helicopter.
func _look_airhit() -> void:
	var air = world.anchors["air"]
	var p = world.local_player()
	_fp(true)
	# taking one
	var f = air.flyers[0]
	f.leg = "land"
	f.t0 = world.time - f.legs["land"]["way"].secs - 2.0
	f.then = []
	f.asked = false
	_put(p, Vector3(-306.0, 0.2, 268.0), Vector3(-300, 1.5, 268.0))
	world.truck.place(Vector3(-330, 0.5, 150), 0.0)      # (so that it has to wait)
	await _secs(1.0)
	print("AIRHIT it stands at %s, near %.0f, people %d" % [f.body.global_position, f.near, f.who.size()])
	_put(p, f.body.global_transform * (Planes.door("air_liner") + Vector3(0, 0.3, 0)), f.body.global_position + Vector3(0, 1.5, 0))
	await _secs(0.4)
	print("AIRHIT I stand at %s; there is %s" % [p.global_position, str(world.steal_candidate(p.global_position)).left(120)])
	p.test_interact = true
	await _secs(0.8)
	var v = world.vehicle_of(1)
	_check("somebody takes the airliner that waits to go", v != null and v.kind == "plane" and v.plane_kind == "air_liner" and f.body == null, str(v))
	await _secs(2.5)
	if v != null:
		_check("it stands still", v.linear_velocity.length() < 0.5 and v.crashes == 0 and v.is_upright(), "v %s crashes %d" % [v.linear_velocity, v.crashes])
	p.test_interact = true
	await _secs(0.4)
	world.time += 170.0
	await _secs(0.5)
	_check("after a while there's a new one", f.body != null)
	# one into the other
	for who in [[3, "tour", 20.0], [7, "round", 40.0], [9, "round", 30.0], [1, "far", 6.0], [11, "", 0.0]]:
		f = air.flyers[who[0]]
		if f.body == null:
			print("AIRHIT %s is gone" % f.kind)
			continue
		var at := Vector3.ZERO
		if who[1] != "":
			f.leg = who[1]
			f.t0 = world.time - float(who[2])
			f.then = []
			at = f.legs[f.leg]["way"].at(float(who[2]) + 1.0).origin
		else:
			await _frames(2)
			at = f.body.global_position + Vector3(0, 1.0, 0)
		var pl = null
		for w in world.vehicles:
			if w != null and w.kind == "plane" and w.plane_kind == "air_freighter":
				pl = w
		var b0: Basis = f.body.global_transform.basis
		pl.place(at - b0.x * 40.0 + Vector3(0, 0.5, 0), atan2(-b0.x.x, -b0.x.z))
		pl.launch(b0.x * 40.0)
		_put(p, Vector3(at.x, 0.2, at.z) + Vector3(30, 0, 0), null)
		p.global_position = at + Vector3(60, 0, 40)
		var down: Node3D = null
		for i in 150:
			await get_tree().physics_frame
			p.velocity = Vector3.ZERO
			p.global_position = at + Vector3(60, 0, 40)
			if f.body == null:
				break
		_check("%s: they collide in the air" % f.kind, f.body == null, "plane %s flyer %s" % [pl.global_position, f.body.global_position if f.body != null else Vector3.ZERO])
		for b in get_tree().get_nodes_in_group("planes"):
			if b.name.begins_with("Down_" + f.kind):
				down = b
		if down == null:
			continue
		var tell := ""
		for i in 14:
			tell += " %s/%.0f" % [str(down.global_position.snapped(Vector3.ONE)), down.linear_velocity.length()]
			await _secs(1.0)
			if not is_instance_valid(down):
				tell += " (gone)"
				break
		print("AIRHIT %s falls:%s" % [f.kind, tell])
		if is_instance_valid(down):
			print("AIRHIT   damage %.0f, stage %s; ours: at %s, crashes %d, hurt %.0f" % [down.damage, str(world.boom.stages.get("s%d" % (world.street.WRECK + 600 + f.id), "?")) if "stages" in world.boom else "?", pl.global_position, pl.crashes, pl.hurt])
	# an explosion below one
	f = air.flyers[8]
	f.leg = "round"
	f.t0 = world.time - 30.0
	await _frames(2)
	_put(p, Vector3(20, 0.2, 20), null)
	p.global_position = f.body.global_position + Vector3(20, 0, 20)
	await _frames(2)
	air.blast(f.body.global_position + Vector3(1.0, -5.0, 0), 14.0)
	await _frames(2)
	_check("a blast brings down a helicopter", f.body == null)
	print("AIRHIT DONE")


## Pictures of what flies about: PIVOT_SKY="flyer,leg,secs into it,x,y,z[,fov[,look at dx,dy,dz]];..." (the
## camera beside it: x to its right, y up, z behind it), or with an @ before the x a place on the map.
func _look_skies() -> void:
	var air = world.anchors["air"]
	world.hud.visible = false
	world.local_player().visible = false
	var k := 0
	for spec in OS.get_environment("PIVOT_SKY").split(";", false):
		var part := spec.split(",")
		var f = air.flyers[int(part[0])]
		var from: float = world.time - float(part[2])
		var there := part[3].begins_with("@")
		var v := Vector3(float(part[3].trim_prefix("@")), float(part[4]), float(part[5]))
		if f.legs.is_empty():
			f.drift[4] = float(part[2]) - world.time
		else:
			f.leg = part[1]
			f.t0 = from
			f.then = []
		f.near = 0.0
		var cam := Vector3.ZERO
		# (it goes on flying while the picture's taken: the camera goes along)
		for i in 7:
			var xf: Transform3D = f.body.global_transform
			if not f.legs.is_empty():
				xf = f.legs[f.leg]["way"].at(world.time - f.t0)
			var flat := Transform3D(Basis(Vector3.UP, xf.basis.get_euler().y), xf.origin)
			cam = v if there else flat * v
			var to := Vector3(0, 1.8, 0)
			if part.size() > 9:
				to = Vector3(float(part[7]), float(part[8]), float(part[9]))
			_shoot_cam(cam, flat * to if part.size() <= 9 or not there else to, float(part[6]) if part.size() > 6 else 60.0)
			await _frames(1)
		print("SKY %d %s %s at %s, near %.0f" % [k, f.kind, f.leg, str(f.body.global_position.snapped(Vector3.ONE)), f.near])
		await _shot("sky_%02d.png" % k)
		k += 1


## The traffic in the air: does anybody fly through a house, and does the runway work out?
func _look_air() -> void:
	var air = world.anchors["air"]
	var space: PhysicsDirectSpaceState3D = world.get_world_3d().direct_space_state
	var Pl = load("res://scripts/planes.gd")
	var mine: Array[RID] = []
	for f in air.flyers:
		if f.body != null:
			mine.append((f.body as CollisionObject3D).get_rid())
	var total := 0.0
	for f in air.flyers:
		for leg: String in f.legs:
			var w = f.legs[leg]["way"]
			total += w.secs
			var low := INF
			var fast := 0.0
			var hits := {}
			var t := 0.0
			var last: Vector3 = w.at(0.0).origin
			var jump := 0.0
			while t < w.secs:
				var xf: Transform3D = w.at(t)
				jump = maxf(jump, xf.origin.distance_to(last))
				last = xf.origin
				fast = maxf(fast, w.how(t).x)
				low = minf(low, xf.origin.y)
				for s in Pl.notes(f.kind)["shapes"]:
					var b := BoxShape3D.new()
					b.size = Vector3(s[3], s[4], s[5]) * 0.98
					var q := PhysicsShapeQueryParameters3D.new()
					q.shape = b
					q.transform = xf * Transform3D(Basis(), Vector3(s[0], float(s[1]) + 0.06, s[2]))
					q.collision_mask = 1
					q.exclude = mine
					for h in space.intersect_shape(q, 4):
						var n: String = str(h["collider"].name) + " " + str(h["collider"].get_parent().name)
						if not hits.has(n):
							hits[n] = "%.1f s at %s" % [t, xf.origin.snapped(Vector3.ONE * 0.1)]
				t += 0.4
			print("AIRWAY %s %d %s: %.0f s, up to %.0f m/s, lowest %.1f, longest step %.1f, ends %s -> %s" % [f.kind, f.id, leg, w.secs, fast, low, jump, w.p[0].snapped(Vector3.ONE), w.p[w.p.size() - 1].snapped(Vector3.ONE)])
			var after: String = f.legs[leg]["next"]
			for to: String in ([after, "around"] if f.legs[leg].get("ask", "") == "land" else [after]):
				var w2 = f.legs[to]["way"]
				var gap: float = w.p[w.p.size() - 1].distance_to(w2.p[0])
				var bend: float = (w.at(w.secs).basis.z).angle_to(w2.at(0.0).basis.z)
				if gap > 0.3 or bend > 0.06:
					print("FAIL %s: from %s to %s it jumps %.1f m, %.2f rad" % [f.kind, leg, to, gap, bend])
			for n in hits:
				print("FAIL %s %s flies through %s: %s" % [f.kind, leg, n, hits[n]])
	print("AIRWAY all %.0f s" % total)
	# the clock, run through a quarter of an hour
	var was := {}
	var landed := {}
	var t1 := Time.get_ticks_usec()
	var n1 := 0
	for i in 9000:
		world.time += 0.1
		air._do_physics_process(0.1)
		n1 += 1
		for f in air.flyers:
			if f.legs.size() > 1 and was.get(f.id, "") != f.leg:
				was[f.id] = f.leg
				if f.leg in ["land", "around"]:
					landed[f.id] = landed.get(f.id, 0) + (1 if f.leg == "land" else 0)
				if OS.get_environment("PIVOT_TELL") == "1":
					print("AIR %.0f s: %s %d %s" % [world.time, f.kind, f.id, f.leg])
	print("AIR %.0f us a tick; landings %s" % [float(Time.get_ticks_usec() - t1) / n1, str(landed)])
	for f in air.flyers:
		if f.legs.size() > 1:
			_check("%s %d lands and leaves again (%d times in 15 minutes)" % [f.kind, f.id, landed.get(f.id, 0)], int(landed.get(f.id, 0)) >= 2)
	# the movers' truck on the runway: whoever's coming in goes round again
	world.truck.place(Vector3(-330, 0.5, 150), 0.0)
	var arounds := 0
	was.clear()
	for i in 4000:
		world.time += 0.1
		air._do_physics_process(0.1)
		for f in air.flyers:
			if f.strip == "main" and was.get(f.id, "") != f.leg:
				was[f.id] = f.leg
				arounds += 1 if f.leg == "around" else 0
				if f.leg in ["land", "off"] and i > 300:
					print("FAIL: %s %s with a truck on the runway" % [f.kind, f.leg])
	_check("with a truck on the runway they go round (%d)" % arounds, arounds >= 2)
	_done()


## How high the town goes, square by square (where can one fly?).
func _look_tall() -> void:
	var tall := {}
	for n in world.level_root.find_children("*", "CollisionShape3D", true, false):
		var cs := n as CollisionShape3D
		if not cs.shape is BoxShape3D and not cs.shape is CylinderShape3D:
			continue
		var he := (cs.shape as BoxShape3D).size * 0.5 if cs.shape is BoxShape3D else Vector3(cs.shape.radius, cs.shape.height * 0.5, cs.shape.radius)
		var ab: AABB = cs.global_transform * AABB(-he, he * 2.0)
		if ab.end.y < 20.0 or ab.end.y > 400.0:
			continue
		for i in range(floori(ab.position.x / 60.0), floori(ab.end.x / 60.0) + 1):
			for k in range(floori(ab.position.z / 60.0), floori(ab.end.z / 60.0) + 1):
				var key := Vector2i(i, k)
				tall[key] = maxf(float(tall.get(key, 0.0)), ab.end.y)
	var xs: Array = tall.keys().map(func(q): return q.x)
	var zs: Array = tall.keys().map(func(q): return q.y)
	for k in range(zs.min(), zs.max() + 1):
		var row := "TALL z %5d:" % (k * 60)
		for i in range(xs.min(), xs.max() + 1):
			row += "%5d" % int(tall.get(Vector2i(i, k), 0.0))
		print(row)
	print("TALL x from %d" % (int(xs.min()) * 60))


func _look_census() -> void:
	var by := {}
	var stack: Array = [world]
	while not stack.is_empty():
		var nd: Node = stack.pop_back()
		for ch in nd.get_children():
			stack.append(ch)
		if not nd is GeometryInstance3D:
			continue
		var gi := nd as GeometryInstance3D
		# the model it's part of: the nearest ancestor that says what it is
		var owner_name := ""
		var a: Node = nd.get_parent()
		var depth := 0
		while a != null and depth < 6:
			if a.has_meta("kind"):
				owner_name = "kind:" + str(a.get_meta("kind"))
				break
			if a.scene_file_path != "":
				owner_name = "scene:" + a.scene_file_path.get_file()
				break
			a = a.get_parent()
			depth += 1
		if owner_name == "":
			var mname := ""
			if gi is MeshInstance3D and (gi as MeshInstance3D).mesh != null:
				var m: Mesh = (gi as MeshInstance3D).mesh
				mname = m.resource_name if m.resource_name != "" else m.get_class()
			owner_name = "%s/%s(%s)" % [str(nd.get_parent().name).left(24), gi.get_class(), mname]
		var e: Array = by.get(owner_name, [0, 0, 0, 0])
		e[0] += 1
		if gi.cast_shadow != GeometryInstance3D.SHADOW_CASTING_SETTING_OFF:
			e[1] += 1
		if gi.visibility_range_end <= 0.0:
			e[2] += 1
		if gi is MeshInstance3D and (gi as MeshInstance3D).mesh != null:
			e[3] += (gi as MeshInstance3D).mesh.get_surface_count()
		by[owner_name] = e
	var keys := by.keys()
	keys.sort_custom(func(x, y): return by[x][0] > by[y][0])
	print("CENSUS2 %-60s %7s %7s %7s %7s" % ["owner", "inst", "shadow", "norange", "surfs"])
	for k in keys.slice(0, 70):
		print("CENSUS2 %-60s %7d %7d %7d %7d" % [str(k).left(60), by[k][0], by[k][1], by[k][2], by[k][3]])


## PIVOT_LOOK=zfight (with PIVOT_ZF=1, which keeps the boxes unbatched; no renderer needed): flat
## faces that lie exactly in one another and look different flicker as you move. Prints the
## worst by the area that shows; PIVOT_ZF_BOX=x0,y0,z0,x1,y1,z1 looks only there.
func _look_zfight() -> void:
	var lim := AABB(Vector3(-1e5, -1e5, -1e5), Vector3(2e5, 2e5, 2e5))
	if OS.has_environment("PIVOT_ZF_BOX"):
		var f := OS.get_environment("PIVOT_ZF_BOX").split_floats(",")
		lim = AABB(Vector3(f[0], f[1], f[2]), Vector3(f[3] - f[0], f[4] - f[1], f[5] - f[2]))
	var boxes: Array = []   # [transform, its inverse, half size, corner radius, material, name]
	var stack: Array = [world.level_root]
	while not stack.is_empty():
		var nd: Node = stack.pop_back()
		for ch in nd.get_children():
			stack.append(ch)
		var xs: Array = []
		var mesh: Mesh = null
		var mat: Material = null
		if nd is MeshInstance3D:
			var mi := nd as MeshInstance3D
			if mi.mesh == null or not mi.is_visible_in_tree() or mi.cast_shadow == GeometryInstance3D.SHADOW_CASTING_SETTING_SHADOWS_ONLY:
				continue
			mesh = mi.mesh
			mat = mi.material_override
			xs = [Transform3D()]
		elif nd is MultiMeshInstance3D and nd.has_meta("xs"):
			mesh = (nd as MultiMeshInstance3D).multimesh.mesh
			mat = (nd as MultiMeshInstance3D).material_override
			xs = nd.get_meta("xs")
		else:
			continue
		var h := Vector3.ZERO
		var r := 0.0
		if mesh is BoxMesh:
			h = (mesh as BoxMesh).size * 0.5
		elif mesh is PlaneMesh:
			var sz := (mesh as PlaneMesh).size * 0.5
			h = Vector3(sz.x, 0, sz.y) if (mesh as PlaneMesh).orientation == PlaneMesh.FACE_Y else Vector3(sz.x, sz.y, 0)
		elif mesh.has_meta("box"):
			h = (mesh.get_meta("box")[0] as Vector3) * 0.5
			r = mesh.get_meta("box")[1]
		else:
			continue
		if mat == null and mesh.get_surface_count() > 0:
			mat = mesh.surface_get_material(0)
		for x in xs:
			var t: Transform3D = (nd as Node3D).global_transform * (x as Transform3D)
			if not lim.has_point(t.origin) and not lim.intersects(t * AABB(-h, h * 2.0)):
				continue
			boxes.append([t, t.affine_inverse() if h.x * h.y * h.z > 0.0 else null, h, r, mat, "%s/%s" % [nd.get_parent().name, nd.name]])
	print("ZF boxes: %d" % boxes.size())
	var cells := {}   # which boxes reach into each 6 m cell
	var bins := {}    # faces by direction and plane
	for i in boxes.size():
		var b: Array = boxes[i]
		var t: Transform3D = b[0]
		var h: Vector3 = b[2]
		if b[1] != null:
			var bb: AABB = t * AABB(-h, h * 2.0)
			var lo := Vector3i((bb.position / 6.0).floor())
			var hi := Vector3i((bb.end / 6.0).floor())
			for cx in range(lo.x, hi.x + 1):
				for cy in range(lo.y, hi.y + 1):
					for cz in range(lo.z, hi.z + 1):
						var ck := Vector3i(cx, cy, cz)
						if not cells.has(ck):
							cells[ck] = PackedInt32Array()
						cells[ck].append(i)
		var axes: Array = [t.basis.x, t.basis.y, t.basis.z]
		for k in 3:
			var u := (k + 1) % 3
			var v := (k + 2) % 3
			var a: Vector3 = axes[u] * maxf(h[u] - float(b[3]), 0.0)
			var e: Vector3 = axes[v] * maxf(h[v] - float(b[3]), 0.0)
			var area := 4.0 * a.length() * e.length()
			if area < 0.0004:
				continue
			for sg in ([1.0] if h[k] == 0.0 else [-1.0, 1.0]):
				var n: Vector3 = (axes[k] as Vector3).normalized() * sg
				var c: Vector3 = t.origin + (axes[k] as Vector3) * h[k] * sg
				var d := n.dot(c)
				var key := Vector4i(roundi(n.x * 400.0), roundi(n.y * 400.0), roundi(n.z * 400.0), roundi(d * 1000.0))
				if not bins.has(key):
					bins[key] = []
				var U := Vector3.BACK if absf(n.x) > 0.7 else Vector3.RIGHT
				var reach := absf(a.dot(U)) + absf(e.dot(U))
				bins[key].append([c.dot(U) - reach, c.dot(U) + reach, c, a, e, d, i, area, n])
	var found: Array = []
	for key in bins:
		var list: Array = bins[key].duplicate()
		var next := Vector4i(key.x, key.y, key.z, key.w + 1)
		var own: int = list.size()
		if bins.has(next):
			for f in bins[next]:
				var g: Array = f.duplicate()
				g.append(true)   # (from the next bin: only against ours)
				list.append(g)
		if list.size() < 2 or own == 0:
			continue
		list.sort_custom(func(p, q): return p[0] < q[0])
		var open: Array = []
		for f in list:
			open = open.filter(func(o): return o[1] > f[0])
			for o in open:
				if f.size() > 9 and o.size() > 9:
					continue
				if absf(f[5] - o[5]) > 0.0007 or f[6] == o[6]:
					continue
				var ma: Material = boxes[f[6]][4]
				var mb: Material = boxes[o[6]][4]
				if ma == mb or str(Art._same_look(ma)) == str(Art._same_look(mb)):
					continue
				var s: Array = f if f[7] < o[7] else o
				var l: Array = o if f[7] < o[7] else f
				var shown := 0
				var at := Vector3.ZERO
				for gi in 36:
					var q: Vector3 = (s[2] as Vector3) + (s[3] as Vector3) * ((gi % 6) - 2.5) / 2.7 + (s[4] as Vector3) * ((gi / 6) - 2.5) / 2.7
					var w: Vector3 = q - (l[2] as Vector3)
					if absf(w.dot(l[3])) > (l[3] as Vector3).length_squared() or absf(w.dot(l[4])) > (l[4] as Vector3).length_squared():
						continue
					q += (s[8] as Vector3) * 0.004
					var hid := false
					for bi in cells.get(Vector3i((q / 6.0).floor()), PackedInt32Array()):
						var bx: Array = boxes[bi]
						var lq: Vector3 = (bx[1] as Transform3D) * q
						var bh: Vector3 = bx[2]
						if absf(lq.x) < bh.x - 0.0005 and absf(lq.y) < bh.y - 0.0005 and absf(lq.z) < bh.z - 0.0005:
							hid = true
							break
					if not hid:
						shown += 1
						at = q
				if shown > 0:
					found.append([s[7] * shown / 36.0, at, s[8], s[6], l[6]])
			open.append(f)
	found.sort_custom(func(p, q): return p[0] > q[0])
	print("ZF pairs: %d" % found.size())
	var most := int(OS.get_environment("PIVOT_ZF_MAX")) if OS.has_environment("PIVOT_ZF_MAX") else 60
	var seen := {}
	for f in found:
		var A: Array = boxes[f[3]]
		var B: Array = boxes[f[4]]
		var what := "%s %s | %s %s" % [_zf_mat(A[4]), str(((A[2] as Vector3) * 2.0).snapped(Vector3.ONE * 0.01)), _zf_mat(B[4]), str(((B[2] as Vector3) * 2.0).snapped(Vector3.ONE * 0.01))]
		var short := "%s|%s" % [_zf_mat(A[4]), _zf_mat(B[4])]
		seen[short] = int(seen.get(short, 0)) + 1
		if int(seen[short]) > 4:
			continue
		most -= 1
		if most < 0:
			break
		print("ZF %.3f m2 at %s n %s: %s" % [f[0], str((f[1] as Vector3).snapped(Vector3.ONE * 0.01)), str((f[2] as Vector3).snapped(Vector3.ONE * 0.01)), what])
	for k in seen:
		if int(seen[k]) > 4:
			print("ZF ... %d of %s" % [seen[k], k])


func _zf_mat(m: Material) -> String:
	var b := m as BaseMaterial3D
	if b == null:
		return m.resource_name if m != null and m.resource_name != "" else str(m).left(20)
	return "%s%s%s" % [b.resource_name + " " if b.resource_name != "" else "", str(b.get_meta("tex", "")) + " " if b.has_meta("tex") else "", b.albedo_color.to_html(false)]


## PIVOT_LOOK=roadjunk (no renderer needed): everything that stands or hangs low over the
## middle of a road, by kind.
## Every solid thing in the whole archipelago that can't be broken, by size (headless).
func _look_solids() -> void:
	var by := {}
	var n := 0
	for sb in get_tree().root.find_children("*", "StaticBody3D", true, false):
		n += 1
		if sb.collision_layer & 1 == 0 or Smash.whose(sb) >= 0:
			continue
		var bi := int(sb.get_meta("building")) if sb.has_meta("building") else -1
		if bi >= 0 and (world.anchors["buildings"][bi] as Dictionary).has("F"):
			continue
		for cs in sb.get_children():
			if not cs is CollisionShape3D or cs.shape == null or cs.disabled:
				continue
			var bb: AABB = cs.global_transform * (cs.shape.get_debug_mesh() as Mesh).get_aabb()
			if bb.end.y < 0.32 or bb.position.y > 3.0 or bb.size.y < 0.1:
				continue
			var path := ""
			var up: Node = sb
			for i in 3:
				up = up.get_parent()
				if up == null or up == world.level_root:
					break
				path = str(up.name).rstrip("0123456789@") + "/" + path
			var k := "%s%s %s%s" % [path, str(sb.name).rstrip("0123456789@"), str(bb.size.snapped(Vector3.ONE * 0.2)), " building %s" % world.anchors["buildings"][bi].get("theme", world.anchors["buildings"][bi].get("kind", "?")) if bi >= 0 else ""]
			if not by.has(k):
				by[k] = []
			by[k].append(bb.get_center().snapped(Vector3.ONE * 0.1))
	print("SOLIDS %d bodies" % n)
	var keys := by.keys()
	keys.sort_custom(func(a, b): return by[a].size() > by[b].size())
	for k in keys:
		print("SOLID %4d x %s  %s" % [by[k].size(), k, str(by[k].slice(0, 2))])


## PIVOT_LOOK=ghosts with PIVOT_ZF=1 (headless, --freeroam): everything one can see but walk, drive (or, with PIVOT_HIGH=1, fly)
## straight through. Every mesh is asked at some places on its surface: is there anything solid there? PIVOT_UNDER=name: only what's
## under that node. PIVOT_N: how many lines.
## What pops up in front of one's eyes: everything that's only drawn up to some distance, and how big it is on the screen
## there (pixels at 1080 lines). PIVOT_PX: only what's bigger than that.
func _look_pop() -> void:
	await _frames(5)
	var least := float(OS.get_environment("PIVOT_PX")) if OS.get_environment("PIVOT_PX") != "" else 9.0
	var by := {}
	for gi: GeometryInstance3D in get_tree().root.find_children("*", "GeometryInstance3D", true, false):
		if gi.visibility_range_end <= 0.0 or gi.cast_shadow == GeometryInstance3D.SHADOW_CASTING_SETTING_SHADOWS_ONLY:
			continue
		if gi.visibility_parent != NodePath(""):
			continue
		var ab := gi.get_aabb()
		if ab.size == Vector3.ZERO:
			continue
		var sc: float = gi.global_transform.basis.get_scale().length() / sqrt(3.0)
		var s := ab.size * sc
		var one := s
		var round_ := s.length() * 0.5
		var mesh: Mesh = gi.multimesh.mesh if gi is MultiMeshInstance3D and gi.multimesh != null else gi.mesh if gi is MeshInstance3D else null
		if gi is MultiMeshInstance3D and mesh != null:
			one = mesh.get_aabb().size * sc
		if gi is Label3D or mesh == null:
			continue
		var tile := gi.has_meta("reach")
		# (the range counts from the middle of the whole thing; the nearest bit of it is so much nearer)
		var near := maxf(gi.visibility_range_end - (round_ if one != s or tile else 0.0), 1.0)
		var wide := [one.x, one.y, one.z]
		wide.sort()
		var px := 703.0 * float(wide[1]) / near
		if tile:
			px = 0.0
		if px < least and not tile:
			continue
		var n: Node = gi
		var name_ := ""
		for k in 4:
			if n == null or n == world:
				break
			var bare := String(n.name).rstrip("0123456789").trim_suffix("_")
			name_ = bare.left(26) + ("/" + name_ if name_ != "" else "")
			n = n.get_parent()
		var key := "%s | %s" % [name_, "tile %s" % str(gi.get_meta("reach")) if tile else "%.0f m" % gi.visibility_range_end]
		if not by.has(key):
			by[key] = [0, 0.0, one, near]
		by[key][0] += 1
		if px > by[key][1]:
			by[key][1] = px
			by[key][2] = one
			by[key][3] = near
	var ks := by.keys()
	ks.sort_custom(func(a, b): return by[a][1] > by[b][1])
	for k in ks:
		print("POP %4.0f px  %5d x  %s from %.0f m  %s" % [by[k][1], by[k][0], str((by[k][2] as Vector3).snappedf(0.1)), by[k][3], k])
	print("POP DONE")


func _look_ghosts() -> void:
	await _frames(20)
	var high := OS.has_environment("PIVOT_HIGH")
	var lo := 0.3 if not high else 2.5
	var hi := 2.3 if not high else 60.0
	var space: PhysicsDirectSpaceState3D = world.get_world_3d().direct_space_state
	var ball := SphereShape3D.new()
	ball.radius = 0.16
	var q := PhysicsShapeQueryParameters3D.new()
	q.shape = ball
	q.collision_mask = 1 | 2 | 16
	var isle: GDScript = load("res://scripts/isle.gd")
	var spots := {}
	var by := {}
	var seen := 0
	var top: Node = get_tree().root.find_child(OS.get_environment("PIVOT_UNDER"), true, false) if OS.has_environment("PIVOT_UNDER") else get_tree().root
	for gi in top.find_children("*", "GeometryInstance3D", true, false):
		if not gi.is_visible_in_tree() or gi.has_meta("blades") or gi.cast_shadow == GeometryInstance3D.SHADOW_CASTING_SETTING_SHADOWS_ONLY:
			continue
		var mesh: Mesh = null
		var where: Array = []
		if gi is MeshInstance3D:
			mesh = gi.mesh
			where = [gi.global_transform]
			if gi.skeleton != NodePath("") and gi.get_node_or_null(gi.skeleton) is Skeleton3D:
				continue
		# (without a screen a MultiMesh doesn't know where its pieces are)
		if mesh == null or mesh.get_aabb().get_longest_axis_size() * (where[0] as Transform3D).basis.get_scale().length() < 0.5:
			continue
		if not spots.has(mesh):
			spots[mesh] = _on_skin(mesh, 24)
		var on: PackedVector3Array = spots[mesh]
		for xf: Transform3D in where:
			seen += 1
			var g := maxf(0.0, float(isle.height(xf.origin.x, xf.origin.z)))
			var free := 0
			var all := 0
			var at := Vector3.ZERO
			for p in on:
				var w := xf * p
				if w.y - g < lo or w.y - g > hi:
					continue
				all += 1
				q.transform = Transform3D(Basis(), w)
				if space.intersect_shape(q, 1).is_empty():
					free += 1
					at = w
			if all < 3 or free < all * 0.6:
				continue
			var path := ""
			var up: Node = gi
			var name_ := ""
			for i in 5:
				if up == null or up == world:
					break
				if name_ == "" and up.has_meta("prop"):
					name_ = "prop " + str(up.get_meta("prop"))
				if not str(up.name).begins_with("@"):
					path = str(up.name).rstrip("0123456789@") + "/" + path
				up = up.get_parent()
			var size := (xf.basis.get_scale() * mesh.get_aabb().size).snapped(Vector3.ONE * 0.1)
			var key := "%s  %s" % [name_, path] if name_ != "" else "%s %s" % [path, size]
			if not by.has(key):
				var m: Material = gi.material_override if gi.material_override != null else gi.get_active_material(0)
				var of := mesh.get_class().trim_suffix("Mesh")
				if m is StandardMaterial3D:
					of += " #" + (m as StandardMaterial3D).albedo_color.to_html(false) + (" " + str(m.get_meta("tex")) if m.has_meta("tex") else "") + (" glassy" if m.transparency != 0 else "")
				elif m is ShaderMaterial:
					of += " " + (m as ShaderMaterial).shader.resource_path.get_file().trim_suffix(".gdshader")
				by[key] = [0, size, at.snapped(Vector3.ONE * 0.1), 0.0, of]
			by[key][0] += 1
			by[key][3] += float(free) / all
	var keys := by.keys()
	keys.sort_custom(func(a, b): return by[a][0] * (by[a][1] as Vector3).length() > by[b][0] * (by[b][1] as Vector3).length())
	print("GHOSTS among %d things: %d sorts" % [seen, keys.size()])
	for k in keys.slice(0, int(OS.get_environment("PIVOT_N")) if OS.has_environment("PIVOT_N") else 120):
		print("GHOST %4d x %s  size %s, %d %% free, one at %s, %s" % [by[k][0], k, by[k][1], roundi(by[k][3] / by[k][0] * 100.0), by[k][2], by[k][4]])


## `n` places on a mesh, more where there's more of it.
func _on_skin(mesh: Mesh, n: int) -> PackedVector3Array:
	var out := PackedVector3Array()
	var rng := RandomNumberGenerator.new()
	rng.seed = 5
	var corners := PackedVector3Array()
	var sum := PackedFloat32Array()
	var total := 0.0
	for s in mesh.get_surface_count():
		var a := mesh.surface_get_arrays(s)
		if a.is_empty() or a[Mesh.ARRAY_VERTEX] == null:
			continue
		var v: PackedVector3Array = a[Mesh.ARRAY_VERTEX]
		var ix: PackedInt32Array = a[Mesh.ARRAY_INDEX] if a[Mesh.ARRAY_INDEX] != null else PackedInt32Array(range(v.size()))
		var step := maxi(1, ix.size() / 3 / 3000) * 3
		for i in range(0, ix.size() - 2, step):
			total += (v[ix[i + 1]] - v[ix[i]]).cross(v[ix[i + 2]] - v[ix[i]]).length()
			sum.append(total)
			corners.append(v[ix[i]])
			corners.append(v[ix[i + 1]])
			corners.append(v[ix[i + 2]])
	if sum.is_empty():
		return out
	for i in n:
		var k := mini(sum.bsearch(rng.randf() * total), sum.size() - 1)
		var r := rng.randf()
		var t := rng.randf()
		if r + t > 1.0:
			r = 1.0 - r
			t = 1.0 - t
		out.append(corners[k * 3] + (corners[k * 3 + 1] - corners[k * 3]) * r + (corners[k * 3 + 2] - corners[k * 3]) * t)
	return out


## Everything tall that comes down in lengths, and what holds up a lot.
func _look_towers() -> void:
	for i in Smash.items.size():
		var e: Dictionary = Smash.items[i]
		if e.has("slim") or e.get("holds", []).size() > 5 or (e.has("bits") and e["spec"][0] == "tower"):
			print("TOWER %d %s %s %s holds %d of %d by %d" % [i, str((e["pos"] as Vector3).snapped(Vector3.ONE * 0.1)), str((e["box"] as AABB).size.snapped(Vector3.ONE * 0.1)), str(e["spec"]), e.get("holds", []).size(), Smash.items.size(), e.get("hold", []).size()])


## Knocks solids down: PIVOT_KNOCK="x,y,z[,n];..." the n nearest of them (default 1), with pictures.
func _look_knock() -> void:
	world.hud.visible = false
	world.local_player().visible = false
	var k := 0
	for spec in OS.get_environment("PIVOT_KNOCK").split(";", false):
		var v: PackedFloat64Array = spec.split_floats(",")
		var at := Vector3(v[0], v[1], v[2])
		var far := v[4] if v.size() > 4 else 11.0
		var list: Array = []
		for i in Smash.items.size():
			var e: Dictionary = Smash.items[i]
			if e.has("bits") and not e["broken"] and not e.has("walls"):
				list.append([(e["pos"] as Vector3).distance_to(at * Vector3(1, 0, 1)), i])
		list.sort_custom(func(a, b): return a[0] < b[0])
		var look := at * Vector3(1, 0, 1) + Vector3(0, 2.0 + far * 0.06, 0)
		_shoot_cam(look + Vector3(0.62, 0.0, 0.78) * far + Vector3(0, far * 0.28, 0), look, 62.0)
		await _secs(0.15)
		await _shot("knock_%02d_0.png" % k)
		var n := int(v[3]) if v.size() > 3 else 1
		var said: Array = []
		var t0 := Time.get_ticks_usec()
		for j in mini(n, list.size()):
			var i: int = list[j][1]
			said.append("%s %s %s holds %d" % [Smash.items[i]["made"], str(Smash.items[i]["spec"]), str((Smash.items[i]["box"] as AABB).size.snapped(Vector3.ONE * 0.01)), Smash.items[i].get("holds", []).size()])
			Smash.smash(world, i, Vector3(-7.5, 0, -6.0))
		print("KNOCK %d %.1f ms %s" % [k, (Time.get_ticks_usec() - t0) / 1000.0, "; ".join(said.slice(0, 3))])
		var times := OS.get_environment("PIVOT_TIMES").split_floats(",", false)
		if times.is_empty():
			times = PackedFloat64Array([0.35, 1.25, 3.45])
		var now := 0.0
		for q in times.size():
			await _secs(times[q] - now)
			now = times[q]
			await _shot("knock_%02d_%d.png" % [k, q + 1])
			for r in world.find_children("Ruin*", "RigidBody3D", true, false):
				print("  %.1f s: ruin of %d parts at %s, %.1f m/s, up %.2f, %d debris" % [now, r.left, str(r.global_position.snapped(Vector3.ONE * 0.1)), r.linear_velocity.length(), r.global_basis.y.y, load("res://scripts/fx.gd")._rubble.size()])
		k += 1


func _look_roadjunk() -> void:
	var by := {}
	var stack: Array = [world.level_root]
	while not stack.is_empty():
		var nd: Node = stack.pop_back()
		var named := false
		if nd is Node3D and nd != world.level_root and (nd as Node3D).is_visible_in_tree():
			var p: Vector3 = (nd as Node3D).global_position
			var on := false
			if p.y > -0.5 and p.y < 5.0:
				for x in City.ROAD_X:
					on = on or (absf(p.x - x) < City.HW - 1.2 and p.z > City.ROAD_Z[0] - City.HW and p.z < City.ROAD_Z[-1] + City.HW)
				for z in City.ROAD_Z:
					on = on or (absf(p.z - z) < City.HW - 1.2 and p.x > City.ROAD_X[0] - City.HW and p.x < City.ROAD_X[-1] + City.HW)
			var kind := ""
			if nd is Label3D:
				kind = "label \"%s\"" % (nd as Label3D).text.replace("\n", " / ").left(40)
			elif nd.has_meta("kind"):
				kind = "kind " + str(nd.get_meta("kind"))
			elif nd is MeshInstance3D:
				var bb: AABB = (nd as Node3D).global_transform * (nd as MeshInstance3D).get_aabb()
				if bb.size.y > 0.12:
					kind = "mesh in %s, %s tall %.1f" % [str(nd.get_parent().name).rstrip("0123456789@"), str(bb.size.snapped(Vector3.ONE * 0.1)), bb.size.y]
			elif nd is RigidBody3D or nd is AnimatableBody3D:
				kind = "body " + str(nd.name).rstrip("0123456789@")
			if on and kind != "":
				if not by.has(kind):
					by[kind] = []
				by[kind].append(p.snapped(Vector3.ONE * 0.1))
				named = nd is RigidBody3D
		if not named:
			for ch in nd.get_children():
				stack.append(ch)
	var keys := by.keys()
	keys.sort_custom(func(a, b): return by[a].size() > by[b].size())
	for k in keys:
		print("ROAD %4d  %s  %s" % [by[k].size(), k, str(by[k].slice(0, 5))])


## PIVOT_LOOK=blink: anything that flickers in the lobby. From a few spots on the way in (the
## camera standing still), 12 frames each a few frames apart: in a still view nothing should
## change but the smoke detector's LED. look_blink_<spot>_<k>.png, for tools to compare.
func _look_blink() -> void:
	world.hud.visible = false
	var spots := [
		["door", Vector3(0.0, 1.65, 1.6), Vector3(1.5, 1.2, -6.0)],
		["in", Vector3(0.6, 1.65, -1.6), Vector3(3.0, 1.0, -8.0)],
		["left", Vector3(1.5, 1.65, -3.0), Vector3(-4.0, 1.2, -6.0)],
		["up", Vector3(1.0, 1.65, -2.0), Vector3(0.5, 3.0, -6.0)],
		["stairs", Vector3(3.8, 1.65, -5.0), Vector3(3.8, 2.4, -12.0)],
		["back", Vector3(3.0, 1.65, -7.0), Vector3(0.0, 1.0, 0.0)],
	]
	for s in spots:
		_shoot_cam(s[1], s[2], 75.0)
		await _frames(12)
		for k in 12:
			await _frames(3)
			await _shot("look_blink_%s_%02d.png" % [s[0], k])


## PIVOT_LOOK=cab: the truck's cab from the driver's seat (ahead, both sides, the corners,
## up), before and after a few hard knocks: no gaps between the glass and the frame.
func _look_cab() -> void:
	var truck = world.truck
	var p = world.local_player()
	_fp(false)
	_put(p, truck.door_position(0) + Vector3(0, 0.1, 0), null)
	await _secs(0.3)
	p.test_interact = true
	await _secs(0.8)
	p.test_interact = false
	_fp(true)
	world.hud.visible = false
	var yaw0: float = truck.global_rotation.y
	var views := [["ahead", 0.0, -0.08], ["left", 70.0, -0.05], ["left_front", 35.0, 0.05], ["right", -70.0, -0.05],
		["right_front", -35.0, 0.05], ["up", 0.0, 0.6], ["back_left", 120.0, 0.1]]
	for round in 2:
		for v in views:
			p.yaw = yaw0 + deg_to_rad(v[1])
			p.pitch = v[2]
			await _frames(6)
			await _shot("look_cab_%s%s.png" % [v[0], "_dented" if round == 1 else ""])
		if round == 0:
			# knocks to the front corners and the roof line, as a crash would
			for k in 3:
				truck.dent(Vector3(-0.9 + 0.9 * k, 1.6, -4.3), Vector3(0, -0.05, 0.22), 1.2, 9.0, 11 + k)
			await _frames(4)


## PIVOT_LOOK=pause: the coffee-break menu, its settings and the settings scrolled to the end,
## at whatever --resolution the run has. Prints where the panel sits: it must be on the screen.
func _look_pause() -> void:
	var hud = world.hud
	_fp(true)
	await _frames(3)
	hud.paused = true
	hud._pause_root.visible = true
	hud._show_pause_main()
	var info: Label = hud._menu.find_child("Info", true, false)
	info.text = hud._session_info()
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	await _frames(4)
	_pause_fits(hud, "main")
	await _shot("look_pause_main.png")
	if OS.has_environment("PIVOT_MEET"):
		# (as the host sees it, with the longest there is to say)
		var peer := ENetMultiplayerPeer.new()
		peer.create_server(7784, 3)
		multiplayer.multiplayer_peer = peer
		for q in [["open", "85.12.7.33"], ["shared", ""]]:
			Net.meet._port = 7777
			Net.meet.state = q[0]
			Net.meet.outside = q[1]
			Net.meet.outside_port = 7777
			info.text = hud._session_info()
			hud._show_codes()
			if q[0] == "open":
				Net.code_toast(Net.meet.codes()[0][0], Net.meet.codes()[0][1])
			await _frames(40)
			_pause_fits(hud, q[0])
			await _shot("look_pause_host_%s.png" % q[0])
		Net.meet.state = ""
		peer.close()
		multiplayer.multiplayer_peer = OfflineMultiplayerPeer.new()
		hud._show_codes()
	hud._show_pause_settings()
	await _frames(4)
	_pause_fits(hud, "settings")
	await _shot("look_pause_settings.png")
	var scs: Array = hud._menu_body.find_children("*", "ScrollContainer", true, false)
	if not scs.is_empty():
		scs[0].scroll_vertical = 100000
	await _frames(4)
	await _shot("look_pause_settings_end.png")
	hud._resume()
	await _frames(2)


func _pause_fits(hud, what: String) -> void:
	var r: Rect2 = hud._menu.get_global_rect()
	var vp: Rect2 = hud.get_viewport_rect()
	print("PAUSE %s panel %s in %s -> %s" % [what, str(r), str(vp.size), "FITS" if vp.encloses(r) else "OFF SCREEN"])
	var c: Control = hud._menu.get_parent()
	print("PAUSE   hud %s  root %s  centre %s  anchors %s %s  offsets %s %s" % [str(hud.get_global_rect()), str(hud._pause_root.get_global_rect()),
		str(c.get_global_rect()), hud._pause_root.anchor_right, hud._pause_root.anchor_bottom, hud._pause_root.offset_right, hud._pause_root.offset_bottom])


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


## The sea and the islands: the port, the beach, the station and its bridge, the airport, and
## the three island towns. PIVOT_LOOK=islands (writes look_isle_*.png)
func _look_islands() -> void:
	world.hud.visible = false
	world.local_player().visible = false
	var shots := [
		["overview", Vector3(1350.0, 760.0, -980.0), Vector3(180.0, 0.0, 40.0), 50.0],
		["top", Vector3(200.0, 1900.0, 80.0), Vector3(200.0, 0.0, 20.0), 60.0],
		["port", Vector3(-12.0, 6.0, 372.0), Vector3(80.0, 7.0, 394.0), 62.0],
		["port_sea", Vector3(60.0, 5.0, 470.0), Vector3(60.0, 6.0, 380.0), 60.0],
		["beach", Vector3(40.0, 2.2, -133.0), Vector3(70.0, 0.0, -200.0), 62.0],
		["station", Vector3(304.0, 2.9, 111.0), Vector3(380.0, 2.0, 104.0), 62.0],
		["bridge", Vector3(470.0, 9.0, 30.0), Vector3(470.0, 6.0, 105.0), 60.0],
		["airport", Vector3(-190.0, 80.0, 230.0), Vector3(-300.0, 0.0, 80.0), 55.0],
		["airport_road", Vector3(-168.0, 2.4, 97.0), Vector3(-260.0, 3.0, 104.0), 62.0],
		["quay_walk", Vector3(338.5, 1.8, 40.0), Vector3(334.0, 2.4, -40.0), 66.0],
		["horizon", Vector3(341.0, 6.0, 200.0), Vector3(900.0, 30.0, 420.0), 40.0],
		["corner", Vector3(-460.0, 26.0, -470.0), Vector3(-420.0, 0.0, -530.0), 55.0],
		["crate", Vector3(700.0, 2.2, 54.0), Vector3(760.0, 5.0, 90.0), 62.0],
		["crate_station", Vector3(600.0, 3.0, 114.0), Vector3(660.0, 2.0, 104.0), 62.0],
		["cove", Vector3(60.0, 7.0, 690.0), Vector3(80.0, 5.0, 800.0), 60.0],
		["cove_street", Vector3(24.0, 2.2, 790.0), Vector3(90.0, 3.0, 850.0), 62.0],
		["palm", Vector3(-120.0, 140.0, -430.0), Vector3(-260.0, 0.0, -700.0), 55.0],
		["palm_street", Vector3(-268.0, 2.2, -688.0), Vector3(-220.0, 3.0, -745.0), 62.0],
		["shore", Vector3(-112.0, 1.9, -640.0), Vector3(-90.0, -1.0, -662.0), 62.0],
	]
	for s in shots:
		_shoot_cam(s[1], s[2], s[3])
		await _frames(10)
		await _shot("look_isle_%s.png" % s[0])


## PIVOT_LOOK=vehicles: the boat, the train and the plane, outside, from the seat, in the hold,
## and on the move (look_veh_*.png)
func _look_vehicles() -> void:
	var which := OS.get_environment("PIVOT_VEH")
	for e in [[37, "ship"], [38, "train"], [39, "plane"]]:
		if which != "" and not String(e[1]) in which:
			continue
		world.load_job(e[0])
		await _frames(30)
		await _secs(1.0)
		_fp(false)
		var v = world.truck
		var p = world.local_player()
		var yaw: float = v.global_rotation.y
		var c: Vector3 = v.global_position + v.global_basis * Vector3(0, 0, -2.0)
		await _look_around(c, yaw, [[-35, 24.0, 7.0, 2.0, 50.0], [145, 22.0, 5.0, 2.0, 50.0], [90, 18.0, 2.5, 2.0, 55.0], [-120, 14.0, 9.0, 1.0, 55.0]], "look_veh_%s" % e[1])
		# the hold, from just outside the door
		var inner: Vector3 = v.global_transform * ((v.cargo_lo + v.cargo_hi) * 0.5)
		var lp: Vector3 = v.load_point()
		var out := Vector3(lp.x - inner.x, 0, lp.z - inner.z).normalized()
		_shoot_cam(lp + out * 3.5 + Vector3(0, 1.0, 0), inner, 70.0)
		await _frames(6)
		await _shot("look_veh_%s_hold.png" % e[1])
		# in the driver's seat (first person, HUD on)
		_put(p, v.door_position(0) + Vector3(0, 0.1, 0), null)
		await _secs(0.3)
		p.test_interact = true
		await _secs(0.8)
		p.yaw = v.global_rotation.y
		p.pitch = -0.08
		_fp(true)
		await _frames(10)
		await _shot("look_veh_%s_seat.png" % e[1])
		# on the move
		match String(e[1]):
			"ship":
				p.test_drive = Vector3(1, -0.35, 0)   # (left: away from the quay)
				await _secs(9.0)
				_fp(false)
				for k in 2:
					var b: Basis = v.global_basis
					var cam: Vector3 = v.global_position + b * Vector3(-16.0 if k == 0 else 12.0, 6.0 if k == 0 else 3.0, 22.0 if k == 0 else -10.0)
					_shoot_cam(cam, v.global_position + Vector3(0, 1.5, 0), 55.0)
					await _frames(4)
					await _shot("look_veh_ship_sail_%d.png" % k)
			"train":
				p.test_drive = Vector3(1, 0, 0)
				await _secs(15.0)
				_fp(false)
				var tp: Vector3 = v.global_position
				_shoot_cam(tp + Vector3(-10.0, 4.0, -26.0), tp + Vector3(8.0, 2.0, 0), 50.0)
				await _frames(4)
				await _shot("look_veh_train_run_0.png")
				_fp(true)
				await _frames(4)
				await _shot("look_veh_train_run_1.png")
			"plane":
				v.place(Vector3(-330.0, 45.0, -150.0), 0.0)
				v.launch(Vector3(0, 0, -38.0))
				await _secs(2.5)
				for k in 2:
					var b: Basis = v.global_basis
					var cam: Vector3 = v.global_position + b * Vector3(-14.0 if k == 0 else 9.0, 4.0 if k == 0 else 2.0, 26.0 if k == 0 else -18.0)
					_fp(false)
					_shoot_cam(cam, v.global_position + Vector3(0, 2.0, 0), 50.0)
					await _frames(3)
					await _shot("look_veh_plane_fly_%d.png" % k)
				_fp(true)
				p.test_yaw = 0.6
				await _secs(1.0)
				await _shot("look_veh_plane_fly_2.png")
				p.test_yaw = 0.0
		p.test_drive = Vector3.ZERO


## Every landmark and one building of every style, from across the street.
## PIVOT_LOOK=styles (writes look_style_*.png)
func _look_styles() -> void:
	world.hud.visible = false
	world.local_player().visible = false
	var i := 0
	for lm in world.anchors.get("landmarks", []):
		var f: Transform3D = lm["frame"]
		print("LANDMARK %s at %s" % [lm["kind"], str(f.origin)])
		_shoot_cam(f * Vector3(-7.0, 3.0, -15.0), f * Vector3(0.0, 7.0, 3.0), 70.0)
		await _frames(6)
		await _shot("look_style_lm_%s_%d.png" % [lm["kind"], i])
		i += 1
	var seen := {}
	for b in world.anchors["buildings"]:
		var st: String = b.get("style", "")
		if st == "" or seen.get(st, 0) >= 2:
			continue
		var r: Rect2 = b["rect"]
		var n: Vector3 = Vector3.ZERO
		# the street side: the face nearest a road (the block's outer edge)
		var ctr := Vector3(r.get_center().x, 0.0, r.get_center().y)
		var best := INF
		for d in [Vector3(0, 0, -1), Vector3(0, 0, 1), Vector3(-1, 0, 0), Vector3(1, 0, 0)]:
			var probe: Vector3 = ctr + d * (maxf(r.size.x, r.size.y) * 0.5 + 6.0)
			var hits := 0
			for o in world.anchors["buildings"]:
				if (o["rect"] as Rect2).has_point(Vector2(probe.x, probe.z)):
					hits += 1
			if hits == 0:
				var dist: float = absf(d.dot(Vector3(r.size.x, 0, r.size.y))) * 0.5
				if dist < best:
					best = dist
					n = d as Vector3
		if n == Vector3.ZERO:
			continue
		seen[st] = seen.get(st, 0) + 1
		var face := ctr + n * best
		var t := Vector3(-n.z, 0, n.x)
		var hh: float = b["h"]
		_shoot_cam(face + n * 16.0 + t * 6.0 + Vector3(0, 2.0, 0), face + Vector3(0, minf(hh * 0.45, 14.0), 0), 72.0)
		await _frames(6)
		await _shot("look_style_%s_%d.png" % [st, seen[st]])
	_shoot_cam(Vector3(-40.0, 90.0, 150.0), Vector3(10.0, 0.0, 20.0), 60.0)
	await _frames(8)
	await _shot("look_style_air.png")


## Suburban houses from across the street, and a suburb from the air.
## PIVOT_LOOK=houses (writes look_house_*.png)
func _look_houses() -> void:
	world.hud.visible = false
	world.local_player().visible = false
	var hs: Array = world.anchors["houses"]
	var only := OS.get_environment("PIVOT_HOUSES").split(",", false)   # (PIVOT_HOUSES=3,12: only those)
	var picks := [1, 3, 6, 9, 12, 17, 22, 28, 35, 41, 47, 55]
	for k in picks:
		if k >= hs.size() or (not only.is_empty() and not str(k) in only):
			continue
		var h: Dictionary = hs[k]
		var f: Vector3 = h["front"]
		var into: float = h["into"]
		_shoot_cam(f + Vector3(5.5, 2.0, -15.0 * into), f + Vector3(0.0, 2.8, 3.0 * into), 62.0)
		await _frames(6)
		await _shot("look_house_%02d.png" % k)
	var r: Rect2 = City._block_rect(1, 3)
	_shoot_cam(Vector3(r.position.x - 10.0, 34.0, r.position.y - 28.0), Vector3(r.get_center().x, 0.0, r.get_center().y), 55.0)
	await _frames(8)
	await _shot("look_house_air.png")


## PIVOT_LOOK=inside: opens a building of every sort (shells.gd) and looks at it from the street
## and at each of its rooms. PIVOT_IN=bakery,house:3,school (a theme, a kind or a layout, and
## which one of them), PIVOT_IN_ROOMS=0 for the outsides only, PIVOT_IN_ALONE=1 hides the town.
func _look_inside() -> void:
	world.hud.visible = false
	world.local_player().visible = false
	var want := OS.get_environment("PIVOT_IN").split(",", false)
	if want.is_empty():
		want = PackedStringArray(["bakery", "house", "flats", "office", "warehouse", "cinema", "church", "civic", "hotel", "bays", "diner", "school",
			"supermarket", "convenience", "units", "terminal", "hangar", "parking", "clockroom"])
	for key in want:
		var no := int(key.get_slice(":", 1)) if ":" in key else 0
		var name_t: String = key.get_slice(":", 0)
		var pick := -1
		for i in Shells.bs.size():
			var b: Dictionary = Shells.bs[i]
			if not b.has("F"):
				continue
			if not b.has("plan"):
				b["plan"] = load("res://scripts/plan.gd").of(b)
			var themes: Array = b["plan"]["rooms"].map(func(r: Dictionary) -> String: return r["theme"])
			var fits: bool = b["kind"] == name_t or b.get("layout", "") == name_t or b.get("interior", "") == name_t or name_t in themes \
				or (name_t == "flats" and "hall" in themes and not b.has("layout")) or name_t == "#%d" % i
			if fits:
				if no == 0:
					pick = i
					break
				no -= 1
		if name_t.begins_with("as-"):
			# (a kind of hall the town hasn't got: the diner stands in for it)
			for i in Shells.bs.size():
				if Shells.bs[i].get("interior", "") == "diner" or Shells.bs[i].get("was_diner", false):
					pick = i
			if pick >= 0:
				var b2: Dictionary = Shells.bs[pick]
				b2.merge({"was_diner": true, "layout": "civic", "hall_kind": name_t.trim_prefix("as-"), "ring": 4.8}, true)
				b2.erase("interior")
				world.shells.keep.erase(pick)
				world.shells.shut(pick)
				b2["plan"] = load("res://scripts/plan.gd").of(b2)
		if pick < 0:
			print("INSIDE no such building: ", key)
			continue
		var b: Dictionary = Shells.bs[pick]
		var t0 := Time.get_ticks_usec()
		var sh = world.shells.open(pick)
		world.shells.keep[pick] = true
		var t1 := Time.get_ticks_usec()
		sh.furnish()
		var worst := 0.0
		while true:
			var t2 := Time.get_ticks_usec()
			var done: bool = sh.furnish_some()
			worst = maxf(worst, (Time.get_ticks_usec() - t2) / 1000.0)
			if done:
				break
		print("INSIDE %s #%d %.1fx%.1f ring %.1f  opened in %.1f ms, furnished in %.1f (worst step %.1f)  rooms %s  gaps %d" % [key, pick, b["w"], b["d"], b["ring"],
			(t1 - t0) / 1000.0, (Time.get_ticks_usec() - t1) / 1000.0, worst,
			" ".join(b["plan"]["rooms"].map(func(r: Dictionary) -> String: return "%s(%.1fx%.1f)" % [r["theme"], r["r"].size.x, r["r"].size.y])), b["gaps"].size()])
		if DisplayServer.get_name() == "headless":
			continue
		var alone := OS.get_environment("PIVOT_IN_ALONE") == "1"
		if alone:
			for n in world.level_root.get_children():
				if n is Node3D and n != world.shells and not n is Light3D:
					n.visible = false
		var F: Transform3D = b["F"]
		var nm: String = key.replace(":", "_").replace("#", "n")
		var wide: float = b["w"]
		var back := clampf(wide * 0.62, 7.0, 17.0)
		if OS.get_environment("PIVOT_IN_TOP") == "1":
			# the whole floor from above, the ceiling left out: every room in one picture
			await _shoot_plan(b, F)
			await _shot("in_%s_0top.png" % nm)
			_cam_flat(false)
			continue
		_shoot_cam(F * Vector3(wide * 0.24, 1.9, -back), F * Vector3(0, 1.9, 0), 66.0)
		await _frames(4)
		await _shot("in_%s_0out.png" % nm)
		if OS.get_environment("PIVOT_IN_ROOMS") == "0":
			continue
		var k := 0
		for rm in b["plan"]["rooms"]:
			k += 1
			var r: Rect2 = rm["r"]
			var y: float = b["floor"]
			var hi: float = minf(b["ring"] - 0.45, 2.35) if r.size.length() < 14.0 else minf(b["ring"] - 0.5, 3.4)
			var from := Vector3(r.position.x + 0.35, y + hi, r.position.y + 0.35)
			var to := Vector3(lerpf(r.position.x, r.end.x, 0.72), y + 0.7, lerpf(r.position.y, r.end.y, 0.72))
			_shoot_cam(F * from, F * to, 82.0)
			await _frames(3)
			await _shot("in_%s_%d%s.png" % [nm, k, rm["theme"]])
			if k >= int(OS.get_environment("PIVOT_IN_ROOMS")) and OS.has_environment("PIVOT_IN_ROOMS"):
				break


func _shoot_plan(b: Dictionary, F: Transform3D) -> void:
	var vp := get_viewport().get_visible_rect().size
	var mid := F * Vector3(0, float(b["ring"]) - 0.62, float(b["d"]) * 0.5)
	_shoot_cam(mid, mid - Vector3(0, 1, 0.001), 60.0)
	var cam := get_viewport().get_camera_3d()
	cam.global_transform = Transform3D(Basis(F.basis.x.normalized(), F.basis.z.normalized(), Vector3.UP), mid)
	if cam.global_basis.determinant() < 0.0:
		cam.global_transform = Transform3D(Basis(-F.basis.x.normalized(), F.basis.z.normalized(), Vector3.UP), mid)
	_cam_flat(true, maxf(float(b["d"]) + 0.6, (float(b["w"]) + 0.6) * vp.y / vp.x))
	await _frames(5)


func _cam_flat(on: bool, size: float = 10.0) -> void:
	var cam := get_viewport().get_camera_3d()
	cam.projection = Camera3D.PROJECTION_ORTHOGONAL if on else Camera3D.PROJECTION_PERSPECTIVE
	cam.size = size


## PIVOT_LOOK=at: pictures from anywhere: PIVOT_AT="x,y,z,to x,to y,to z[,fov];..." (building #i's own
## frame with "#i:x,y,z,..."). PIVOT_AT_OPEN=1 opens the buildings the frames are of.
## PIVOT_LOOK=flick: what blinks as one flies over it? PIVOT_AT="x,y,z,tx,ty,tz[,fov[,m/s]];...": seven pictures
## running from each, as close together as they come in the game (--fixed-fps 60). PIVOT_UP="fsr:0.5,fsr2:0.5,..."
## how the picture's brought up to size, one after the other; PIVOT_N pictures before those that are kept.
func _look_flick() -> void:
	var ups := OS.get_environment("PIVOT_UP").split(",", false)
	if ups.is_empty():
		ups = PackedStringArray([""])
	var warm := maxi(3, int(OS.get_environment("PIVOT_N")))
	world.hud.visible = false
	world.local_player().visible = false
	var k := 0
	for spec in OS.get_environment("PIVOT_AT").split(";", false):
		var q := spec.split_floats(",")
		var at := Vector3(q[0], q[1], q[2])
		var to := Vector3(q[3], q[4], q[5])
		var step := (to - at).slide(Vector3.UP).normalized() * (q[7] if q.size() > 7 else 60.0) / 60.0
		for up in ups:
			_blind(true)
			_shoot_cam(at, to, q[6] if q.size() > 6 else 70.0)
			await _frames(50)
			var vp := get_viewport()
			var smooth := up.begins_with("fsr2") or up.begins_with("taa")
			if up != "":
				vp.msaa_3d = Viewport.MSAA_DISABLED if smooth else Viewport.MSAA_2X
				vp.screen_space_aa = Viewport.SCREEN_SPACE_AA_DISABLED if smooth else Viewport.SCREEN_SPACE_AA_SMAA
				vp.use_taa = up.begins_with("taa")
				vp.scaling_3d_mode = {"fsr": Viewport.SCALING_3D_MODE_FSR, "taafsr": Viewport.SCALING_3D_MODE_FSR, "fsr2": Viewport.SCALING_3D_MODE_FSR2}.get(up.get_slice(":", 0), Viewport.SCALING_3D_MODE_BILINEAR)
				vp.scaling_3d_scale = float(up.get_slice(":", 1))
				vp.fsr_sharpness = 0.35
			_blind(false)
			for i in warm + 7:
				_scam.global_position = at + step * i
				await RenderingServer.frame_post_draw
				if i >= warm:
					get_viewport().get_texture().get_image().save_png("%s/f%d_%d.png" % [OS.get_environment("PIVOT_SHOTS_DIR"), k, i - warm])
			print("FLICK f%d: %s %s, a picture takes %d ms here" % [k, spec, up, Performance.get_monitor(Performance.TIME_PROCESS) * 1000.0])
			k += 1
	print("FLICK done")


func _look_at() -> void:
	world.hud.visible = false
	world.local_player().visible = false
	var k := 0
	var job := -1
	for spec in OS.get_environment("PIVOT_AT").split(";", false):
		var F := Transform3D()
		var nums: String = spec
		# (#salon:… the first building with a room like that)
		if spec.begins_with("#") and not spec.trim_prefix("#").get_slice(":", 0).is_valid_int():
			var want := spec.trim_prefix("#").get_slice(":", 0)
			var them := range(Shells.bs.size()).filter(func(i: int) -> bool: return str(Shells.bs[i].get("shop_kind", "")).contains(want))
			print("AT %s: buildings %s" % [want, them])
			if them.is_empty():
				continue
			spec = "#%d:%s" % [them[0], spec.get_slice(":", 1)]
		if spec.begins_with("vent:"):      # vent:3:… as seen from beside the third steaming manhole
			var i := int(spec.get_slice(":", 1))
			nums = spec.get_slice(":", 2)
			for n: MeshInstance3D in world.find_children("*", "MeshInstance3D", true, false):
				if n.material_override is ShaderMaterial and n.material_override.shader != null and n.material_override.shader.resource_path.ends_with("steam.gdshader"):
					i -= 1
					if i < 0:
						F.origin = n.global_position
						break
		elif spec.begins_with("#"):
			var i := int(spec.trim_prefix("#").get_slice(":", 0))
			nums = spec.get_slice(":", 1)
			F = Shells.bs[i]["F"]
			if OS.get_environment("PIVOT_AT_OPEN") == "1":
				var sh = world.shells.open(i)
				world.shells.keep[i] = true
				sh.furnish()
				while not sh.furnish_some():
					pass
		# (@palm:1:… from one of that line's cars)
		var on: Node3D = null
		if spec.begins_with("@"):
			nums = spec.get_slice(":", 2)
			for t in world.anchors["trains"].trains:
				if t.line == spec.get_slice(":", 0).trim_prefix("@"):
					on = world.anchors["trains"].cars[t.first + int(spec.get_slice(":", 1))][0]
		# (!7:300:… from the movers' own vehicle on job 7, 300 m along its line; !7::… where it starts)
		if spec.begins_with("!"):
			nums = spec.get_slice(":", 2)
			var id := int(spec.get_slice(":", 0).trim_prefix("!"))
			if job != id:
				job = id
				Net.free_roam = false
				world.load_job(id)
				await _frames(30)
				await _secs(1.0)
				world.hud.visible = false
				world.local_player().visible = false
			if spec.get_slice(":", 1) != "":
				world.truck.at_s = float(spec.get_slice(":", 1))
				world.truck._moved = true
				await _ticks(4)
			on = world.truck
		var v := nums.trim_prefix("~").split_floats(",")
		if v.size() > 7:
			# (what the clock says then)
			world.time = v[7]
			await _ticks(2)
			world.time = v[7]
		if on != null:
			F = on.global_transform
		if spec.begins_with("~"):
			# (both heights are above the ground there)
			for i in [0, 3]:
				var h: float = load("res://scripts/isle.gd").height(v[i], v[i + 2])
				v[i + 1] += h if h > -8.9 else 0.0
		_shoot_cam(F * Vector3(v[0], v[1], v[2]), F * Vector3(v[3], v[4], v[5]), v[6] if v.size() > 6 else 65.0)
		await _frames(5)
		await _shot("at_%02d.png" % k)
		k += 1


## PIVOT_LOOK=tired (headless, --fixed-fps 60): what every frame costs before and after a rampage, from the same spot;
## then _look_cost() with the wrecks of it all still about.
func _look_tired() -> void:
	var p = world.local_player()
	var home: Vector3 = p.global_position
	await _secs(3.0)
	var time := func(tag: String) -> void:
		await _frames(20)
		var t0 := Time.get_ticks_usec()
		for i in 240:
			await get_tree().process_frame
		print("TIRED %-26s %6.2f ms   active bodies %d, pairs %d, nodes %d" % [tag, (Time.get_ticks_usec() - t0) / 240000.0, Performance.get_monitor(Performance.PHYSICS_3D_ACTIVE_OBJECTS),
			Performance.get_monitor(Performance.PHYSICS_3D_COLLISION_PAIRS), get_tree().get_node_count()])
	await time.call("fresh")
	await _look_hitch()
	await time.call("after it all")
	_put(p, home, null)
	p.test_look_at = null
	for k in 3:
		await _secs(6.0)
		await time.call("home again, %d s" % (6 + 10 * k))
	await _look_cost()


## PIVOT_LOOK=cost (--freeroam, headless, --fixed-fps 60): what a frame with one tick costs all in all, and what's left of
## it without this or that. The engine's own share is what no profiler of scripts shows.
func _look_cost() -> void:
	await _secs(3.0)
	var time := func(tag: String) -> float:
		await _frames(20)
		var t0 := Time.get_ticks_usec()
		var n := 240
		for i in n:
			await get_tree().process_frame
		var ms := (Time.get_ticks_usec() - t0) / 1000.0 / n
		print("COST %-34s %6.2f ms   active bodies %d, pairs %d, islands %d" % [tag, ms, Performance.get_monitor(Performance.PHYSICS_3D_ACTIVE_OBJECTS), Performance.get_monitor(Performance.PHYSICS_3D_COLLISION_PAIRS), Performance.get_monitor(Performance.PHYSICS_3D_ISLAND_COUNT)])
		return ms
	await time.call("everything")
	await time.call("everything, again")
	PhysicsServer3D.set_active(false)
	await time.call("without the physics' steps")
	PhysicsServer3D.set_active(true)
	if OS.get_environment("PIVOT_PART") == "ours":
		# (each script file by itself: everything that runs it stands still)
		var by := {}
		for n: Node in world.find_children("*", "", true, false):
			if (n.is_processing() or n.is_physics_processing()) and n.get_script() != null:
				var f: String = n.get_script().resource_path.get_file()
				by[f] = by.get(f, []) + [[n, n.is_processing(), n.is_physics_processing()]]
		var base: float = await time.call("everything")
		var gain: Array = []
		for f: String in by:
			for q in by[f]:
				q[0].set_process(false)
				q[0].set_physics_process(false)
			var ms: float = await time.call("without %d × %s" % [by[f].size(), f])
			gain.append([base - ms, f])
			for q in by[f]:
				if is_instance_valid(q[0]):
					q[0].set_process(q[1])
					q[0].set_physics_process(q[2])
		gain.sort_custom(func(a, b): return a[0] > b[0])
		for q in gain:
			print("GAIN %6.2f ms  %s" % q)
		return
	# who's in the physics, and what it costs without them
	var heaps := {}
	for n: Node in get_tree().root.find_children("*", "CollisionObject3D", true, false):
		var key := n.get_class()
		if n is RigidBody3D:
			key += " asleep" if n.sleeping else (" frozen %d" % n.freeze_mode if n.freeze else " awake")
		elif n is Area3D:
			key += " watching" if n.monitoring else ""
		key += " (%s)" % (n.get_script().resource_path.get_file() if n.get_script() != null else String(n.get_parent().get_script().resource_path.get_file()) + "/" if n.get_parent() != null and n.get_parent().get_script() != null else "")
		if not heaps.has(key):
			heaps[key] = []
		heaps[key].append(n)
	var keys: Array = heaps.keys()
	keys.sort_custom(func(a, b): return heaps[a].size() > heaps[b].size())
	for key: String in keys:
		var shapes := 0
		for n: CollisionObject3D in heaps[key]:
			for o in n.get_shape_owners():
				shapes += n.shape_owner_get_shape_count(o)
		print("BODIES %-60s %6d, shapes %7d" % [key, heaps[key].size(), shapes])
	# (all scripts quiet: what's left is the engine's)
	var quiet: Array = []
	for n: Node in world.find_children("*", "", true, false) + [world]:
		if n.is_processing() or n.is_physics_processing():
			quiet.append([n, n.is_processing(), n.is_physics_processing()])
			n.set_process(false)
			n.set_physics_process(false)
	print("COST quiet: %d nodes" % quiet.size())
	await time.call("no scripts")
	PhysicsServer3D.set_active(false)
	await time.call("no scripts, no physics")
	PhysicsServer3D.set_active(true)
	await time.call("no scripts")
	# (the engine's own nodes that are at work every frame)
	var inner := {}
	for n: Node in world.find_children("*", "", true, false):
		if n.is_processing_internal() or n.is_physics_processing_internal():
			var up := n.get_parent()
			while up != null and up.get_script() == null:
				up = up.get_parent()
			var key := "%s%s%s in %s" % [n.get_class(), " p" if n.is_processing_internal() else "", " t" if n.is_physics_processing_internal() else "", String(up.get_script().resource_path.get_file()) if up != null else "?"]
			if not inner.has(key):
				inner[key] = []
			inner[key].append(n)
	for key: String in inner:
		print("INNER %-60s %5d" % [key, inner[key].size()])
	var classes := {}
	for key: String in inner:
		var c := key.get_slice(" ", 0)
		classes[c] = classes.get(c, []) + inner[key]
	for c: String in classes:
		for n: Node in classes[c]:
			n.set_meta("was", [n.is_processing_internal(), n.is_physics_processing_internal()])
			n.set_process_internal(false)
			n.set_physics_process_internal(false)
		await time.call("quiet: " + c)
	for c: String in classes:
		for n: Node in classes[c]:
			n.set_process_internal(n.get_meta("was")[0])
			n.set_physics_process_internal(n.get_meta("was")[1])
	await time.call("no scripts")
	for key: String in keys:
		if key.begins_with("Static") and heaps[key].size() < 200 or OS.get_environment("PIVOT_PART") == "inner":
			continue
		var were := {}
		for n: CollisionObject3D in heaps[key]:
			were[n] = [n.collision_layer, n.collision_mask, n.process_mode, n.disable_mode]
			n.disable_mode = CollisionObject3D.DISABLE_MODE_REMOVE
			n.process_mode = Node.PROCESS_MODE_DISABLED
		await time.call("no " + key)
		for n in were:
			if is_instance_valid(n):
				n.process_mode = were[n][2]
				n.disable_mode = were[n][3]
	await time.call("no scripts")
	for q in quiet:
		if is_instance_valid(q[0]):
			q[0].set_process(q[1])
			q[0].set_physics_process(q[2])
	for n: Node in world.get_children() + (world.get_node("Level").get_children() if world.has_node("Level") else []):
		if n is RigidBody3D or n.name == "Level" or n.process_mode == Node.PROCESS_MODE_DISABLED or n is Camera3D:
			continue
		if OS.get_environment("PIVOT_KEYS") != "" and not String(n.name) in OS.get_environment("PIVOT_KEYS").split(","):
			continue
		if OS.get_environment("PIVOT_KEYS") == "" and n.get_script() == null:
			continue
		var was := n.process_mode
		n.process_mode = Node.PROCESS_MODE_DISABLED
		await time.call("without %s %s" % [n.name, String(n.get_script().resource_path.get_file()) if n.get_script() != null else ""])
		n.process_mode = was
	world.process_mode = Node.PROCESS_MODE_DISABLED
	await time.call("nothing of ours")
	PhysicsServer3D.set_active(false)
	await time.call("nothing of ours, no physics")
	PhysicsServer3D.set_active(true)


## PIVOT_LOOK=herds (--freeroam): the animals: is there ground under all of them and nothing on top; what they do about
## a horn, a truck, somebody walking up. PIVOT_PART=list|do (both), pictures if it's drawn.
func _look_herds() -> void:
	const Isle = preload("res://scripts/isle.gd")
	var hs = world.anchors["herds"]
	var me = world.local_player()
	var part := OS.get_environment("PIVOT_PART")
	var space: PhysicsDirectSpaceState3D = world.get_world_3d().direct_space_state
	if part != "do":
		var bad := 0
		var many := 0
		for h in hs.herds:
			var wet := 0
			var under := 0
			var steep := 0
			var lo := INF
			var hi := -INF
			var n := 0
			for b in h.beasts:
				many += 1
				for k in 8:
					var p: Vector2 = hs._stop(h, b, k * 7 + 3)
					var y: float = hs._ground(h, p.x, p.y)
					if h.land == "ray":
						y = hs._under(h, p.x, p.y, h.at.y)
					n += 1
					lo = minf(lo, y)
					hi = maxf(hi, y)
					if h.land == "sea":
						if Isle.height(p.x, p.y) > -1.35:
							wet += 1
						continue
					if y < (-1.05 if h.kind == "crab" else -0.75):
						wet += 1
					if absf(float(hs._ground(h, p.x + 0.7, p.y)) - float(hs._ground(h, p.x - 0.7, p.y))) > 1.1 or absf(float(hs._ground(h, p.x, p.y + 0.7)) - float(hs._ground(h, p.x, p.y - 0.7))) > 1.1:
						steep += 1
					if k == 0:
						var on := space.intersect_ray(PhysicsRayQueryParameters3D.create(Vector3(p.x, y + 1.2, p.y), Vector3(p.x, y - 3.0, p.y), 1))
						if h.land != "ray" and (on.is_empty() or absf(on["position"].y - y) > 0.35):
							print("GAP %s %s at %.0f %.0f: %.2f, the ground's at %s, the book's %.2f" % [h.kind, h.land, p.x, p.y, y, "nowhere" if on.is_empty() else "%.2f" % on["position"].y, Isle.height(p.x, p.y)])
					var hit := space.intersect_ray(PhysicsRayQueryParameters3D.create(Vector3(p.x, y + 4.0, p.y), Vector3(p.x, y + 0.35, p.y), 1))
					if not hit.is_empty():
						under += 1
			var odd := wet > 0 or under > n * 0.04 or steep > n * (0.5 if h.kind == "goat" else 0.15)
			bad += int(odd)
			if odd or part == "list":
				print("HERD %s %-8s %-8s at %.0f %.0f: %d of %d wet, %d under something, %d on a slope, ground %.1f to %.1f" % ["!!" if odd else "ok", h.kind, h.land, h.at.x, h.at.z, wet, n, under, steep, lo, hi])
		_check("herds: everybody has somewhere to stand", bad == 0, "%d herds, %d animals, %d herds not" % [hs.herds.size(), many, bad])
	if part == "list":
		return
	if part == "pics":
		# (one of each, from close by: PIVOT_KEYS="cow,sheep@home,…")
		var k := 0
		for key in OS.get_environment("PIVOT_KEYS").split(","):
			var w := key.split("@")
			for h in hs.herds:
				if h.kind != w[0] or (w.size() > 1 and h.land != w[1]):
					continue
				_put(me, h.at + Vector3(0, 1.0, 30), h.at)
				me.global_position.y = maxf(Isle.height(me.global_position.x, me.global_position.z), -1.0) + 0.4
				await _frames(6)
				var b = h.beasts[0]
				var far: float = {"cow": 6.0, "horse": 6.5, "deer": 6.0, "sheep": 4.5, "goat": 4.5, "pig": 4.0}.get(h.kind, 2.6)
				var from: Vector3 = b.at + Vector3(far * 0.8, far * 0.32, far * 0.6)
				from.y = maxf(from.y, Isle.height(from.x, from.z) + 0.5)
				await _shoot_cam(from, b.at + Vector3(0, far * 0.14, 0), 60.0)
				await _frames(8)
				_shoot_cam(b.at + Vector3(far * 0.8, maxf(far * 0.32, Isle.height(from.x, from.z) + 0.5 - b.at.y), far * 0.6), b.at + Vector3(0, far * 0.14, 0), 60.0)
				await _frames(3)
				_snap("herds_%02d.png" % k)
				print("PIC %d %s %s at %s, state %d, shown %s, cam %s, up %.2f, there %s, aabb %s" % [k, h.kind, h.land, b.at, b.state, h.node.visible, _scam.global_position, b.up, h.mm.get_instance_transform(0).origin, h.mm.custom_aabb])
				k += 1
				break
		return
	# walking up to the cows
	var cows = hs.herds[0]
	_fp(true)
	_put(me, cows.at + Vector3(-6, 0.3, 26), cows.at + Vector3(0, 1.0, 0))
	await _secs(3.0)
	_check("herds: they're there", cows.node.visible, "")
	await _shot("herds_0.png")
	var t0 := Time.get_ticks_usec()
	for i in 60:
		hs._process(0.016)
	print("HERDS a frame beside them costs %.3f ms" % ((Time.get_ticks_usec() - t0) / 60000.0))
	hs.scare(cows.at, 30.0)
	await _secs(0.8)
	var ran := 0
	for b in cows.beasts:
		ran += int(b.state == 1)
	_check("herds: a horn makes them run", ran >= cows.beasts.size() - 1, str(ran))
	var out := 0
	for i in 240:
		await get_tree().physics_frame
		for b in cows.beasts:
			var q: Vector2 = hs._inside(cows, Vector2(b.at.x, b.at.z))
			out = maxi(out, int(q.distance_to(Vector2(b.at.x, b.at.z)) > 0.6))
	_check("herds: nobody gets out of the pasture", out == 0, "")
	await _secs(9.0)
	var back := 0
	for b in cows.beasts:
		back += int(b.state == 0)
	_check("herds: and then they go back to it", back >= cows.beasts.size() - 1, "%d of %d" % [back, cows.beasts.size()])
	# the truck, and somebody who's in the way
	var v = world.truck
	var b = cows.beasts[2]
	var from: Vector3 = b.at + Vector3(0, 0.9, 22)
	from.y = Isle.height(from.x, from.z) + 0.6
	v.global_transform = Transform3D(Basis(), from)
	v.linear_velocity = Vector3.ZERO
	v.angular_velocity = Vector3.ZERO
	await _ticks(20)
	_put(me, v.door_position(0) + Vector3(0, 0.1, 0), null)
	await _secs(0.4)
	me.test_interact = true
	await _secs(0.6)
	var fast := 0.0
	var flew = null
	var slow := 99.0
	var up := 0.0
	for i in 200:
		b = cows.beasts[2]
		if flew != null:
			up = maxf(up, flew.at.y - flew.y)
		var was: float = v.linear_velocity.length()
		if flew == null:
			v.global_transform.basis = v.global_transform.basis.slerp(Basis.looking_at((b.at - v.global_position) * Vector3(1, 0, 1), Vector3.UP), 0.2).orthonormalized()
			v.linear_velocity = -v.global_basis.z * minf(11.0, 3.0 + i * 0.15) + Vector3(0, minf(v.linear_velocity.y, 0.3), 0)
		await get_tree().physics_frame
		if flew == null:
			fast = was
			for o in cows.beasts:
				if o.state == 2:
					flew = o
					slow = v.linear_velocity.length()
		elif i % 10 == 0:
			await _shot("herds_hit_%d.png" % i)
	_check("herds: one that's hit flies", flew != null, "")
	_check("herds: and it costs the truck some speed", slow < fast - 0.3, "%.1f -> %.1f m/s, dents %d" % [fast, slow, v.crashes])
	if flew != null:
		for i in 900:
			await get_tree().physics_frame
			up = maxf(up, flew.at.y - flew.y)
			if flew.state in [0, 5, 1]:
				break
		_check("herds: it gets up again, cross", flew.state in [0, 1, 5], "%d, %.1f m up" % [flew.state, up])
	# the gulls
	if me.seat >= 0:
		me.test_interact = true
		await _secs(0.8)
	var gulls = null
	for h in hs.herds:
		if h.kind == "gull" and h.land == "home":
			gulls = h
	_put(me, gulls.at + Vector3(0, 0.4, 24), gulls.at)
	await _secs(3.0)
	await _shot("herds_1.png")
	var g = gulls.beasts[0]
	_put(me, g.at + Vector3(1.0, 0.4, 1.0), g.at)
	await _secs(1.5)
	var air := 0
	for o in gulls.beasts:
		air += int(o.at.y - o.y > 1.0)
	_check("herds: gulls take off", air > 0, "%d of %d" % [air, gulls.beasts.size()])
	await _shot("herds_2.png")
	await _secs(20.0)
	air = 0
	for o in gulls.beasts:
		air += int(o.state != 0)
	_put(me, gulls.at + Vector3(0, 0.4, 40), gulls.at)
	await _secs(14.0)
	air = 0
	for o in gulls.beasts:
		air += int(o.state != 0)
	_check("herds: and come down again", air <= 1, "%d still up" % air)
	# penguins
	for h in hs.herds:
		if h.kind == "penguin":
			_put(me, h.at + Vector3(-4, 0.4, 11), h.at)
			me.global_position.y = Isle.height(me.global_position.x, me.global_position.z) + 0.3
			await _secs(2.5)
			await _shot("herds_3.png")
			hs.scare(h.at, 60.0)
			await _secs(0.9)
			await _shot("herds_4.png")
			break


## PIVOT_LOOK=map (--freeroam): the map on M: opened with the key, zoomed, a mark put somewhere and the way there.
func _look_map() -> void:
	var hud = world.hud
	var me = world.local_player()
	var press := func(what: String) -> void:
		for down in [true, false]:
			var e := InputEventAction.new()
			e.action = what
			e.pressed = down
			Input.parse_input_event(e)
			await _frames(3)
	await press.call("map")
	_check("map: M opens it", hud.tuner != null and hud.tuner.get_script() == load("res://scripts/chart.gd"), "")
	if hud.tuner == null:
		return
	var ui = hud.tuner
	await _frames(20)
	await _shot("map_0.png")
	ui._k = 0.0
	await _frames(60)
	await _shot("map_1.png")
	# somewhere on the mainland: by road
	ui.mid = Vector2(-900, -240)
	ui.k = 0.7
	ui._k = 0.7
	await _frames(3)
	ui.put_mark(ui._to(-917, -249))
	_check("map: a mark goes onto the place it's next to", hud.mark_name == "The Giant Couch" and hud.mark.distance_to(Vector3(-920, hud.mark.y, -251)) < 1.0, "%s %s" % [hud.mark_name, hud.mark])
	await _frames(70)
	var long := 0.0
	for i in range(1, ui._way.size()):
		long += ui._way[i].distance_to(ui._way[i - 1])
	var line: float = me.global_position.distance_to(hud.mark)
	_check("map: there's a way there by road", ui._way.size() > 20 and long > line * 0.8 and long < line * 2.6, "%d m, %d m as the crow flies" % [long, line])
	var gap := 0.0
	for i in range(1, ui._way.size()):
		gap = maxf(gap, ui._way[i].distance_to(ui._way[i - 1]))
	_check("map: ...in one piece", gap < 70.0 and ui._way[-1].distance_to(hud.mark) < 160.0, "the longest step %.1f m, the last bit %.0f m" % [gap, ui._way[-1].distance_to(hud.mark) if ui._way.size() > 0 else -1.0])
	await _shot("map_2.png")
	ui._k = ui._least()
	await _frames(60)
	await _shot("map_3.png")
	ui.put_mark(ui._to(-330, -640))
	await _frames(70)
	_check("map: none across the water", ui._way.size() < 2, str(ui._way.size()))
	await press.call("map")
	_check("map: M shuts it", hud.tuner == null, "")
	var o: Array = hud._objective(me)
	_check("map: the sticker says where the mark is", o.size() >= 2 and o[0] == "Palm Isle airstrip", str(o))
	hud.set_mark(me.global_position + Vector3(9, 0, 0), "There")
	await _frames(4)
	_check("map: it's gone once they're there", hud.mark == Vector3.INF, "")
	# the arrow, at the wheel
	hud.set_mark(Vector3(-920, 0, -251), "The Giant Couch")
	_put(me, world.truck.door_position(0) + Vector3(0, 0.1, 0), null)
	await _secs(0.4)
	me.test_interact = true
	await _secs(0.8)
	var l: Array = hud._lead(me, hud.mark)
	_check("map: at the wheel it points along the road", me.seat == 0 and float(l[1]) > 500.0 and me.global_position.distance_to(l[0]) < 90.0, "seat %d, %s" % [me.seat, l])
	hud.visible = true
	await _frames(20)
	await _shot("map_4.png")


## PIVOT_LOOK=chart: the whole map from straight above, for the map on M (tools/make_chart.py puts it together).
## PIVOT_CHART="x0,z0,x1,z1" (the world), PIVOT_TILE=240 (metres a picture, square window), PIVOT_PART=0/1 (every n-th);
## chart_<x>_<z>.png, and with PIVOT_PART=ground only chart_ground.bin: what's highest there, every 2 m (float32).
func _look_chart() -> void:
	var w := OS.get_environment("PIVOT_CHART").split_floats(",") if OS.has_environment("PIVOT_CHART") else PackedFloat64Array([-1780.0, -1240.0, 1220.0, 1280.0])
	var dir := OS.get_environment("PIVOT_SHOTS_DIR")
	var space: PhysicsDirectSpaceState3D = world.get_world_3d().direct_space_state
	var top := func(x: float, z: float) -> float:
		var q := PhysicsRayQueryParameters3D.create(Vector3(x, 400.0, z), Vector3(x, -9.5, z), 1)
		var hit := space.intersect_ray(q)
		return hit["position"].y if not hit.is_empty() else -9.0
	await _ticks(4)
	var part := OS.get_environment("PIVOT_PART") if OS.has_environment("PIVOT_PART") else "0/1"
	if part == "ground":
		var nx := int((w[2] - w[0]) / 2.0)
		var nz := int((w[3] - w[1]) / 2.0)
		var out := PackedFloat32Array()
		out.resize(nx * nz)
		for k in nz:
			for i in nx:
				out[k * nx + i] = top.call(w[0] + i * 2.0 + 1.0, w[1] + k * 2.0 + 1.0)
			if k % 100 == 99:
				await get_tree().process_frame
				print("CHART row %d of %d" % [k + 1, nz])
		var f := FileAccess.open(dir.path_join("chart_ground.bin"), FileAccess.WRITE)
		f.store_buffer(out.to_byte_array())
		f.close()
		print("CHART %d x %d" % [nx, nz])
		return
	world.hud.visible = false
	world.local_player().visible = false
	world._env.fog_enabled = false
	world._env.volumetric_fog_enabled = false
	for v in world.vehicles:
		if v != null and is_instance_valid(v):
			v.visible = false
	for k in ["traffic", "air", "trains", "skiers"]:
		if world.anchors.get(k) is Node3D:
			world.anchors[k].visible = false
	for n in ["people", "birds"]:
		if n in world and world.get(n) is Node3D:
			world.get(n).visible = false
	for l in world.find_children("*", "DirectionalLight3D", true, false):
		l.shadow_opacity = 0.5        # (streets in black shadows are hard to read on a map)
	var side := float(OS.get_environment("PIVOT_TILE")) if OS.has_environment("PIVOT_TILE") else 240.0
	_scam.projection = Camera3D.PROJECTION_ORTHOGONAL
	_scam.size = side
	_scam.near = 0.5
	_scam.far = 700.0
	var no := 0
	# (PIVOT_TILES=x,z;x,z: only these, by their corners)
	var only := OS.get_environment("PIVOT_TILES").split(";", false)
	var z := w[1]
	while z < w[3]:
		var x := w[0]
		while x < w[2]:
			if not only.is_empty() and not "%d,%d" % [int(x), int(z)] in only:
				x += side
				continue
			var high := -9.0
			for a in 13:
				for b in 13:
					high = maxf(high, top.call(x + side * (a + 0.5) / 13.0, z + side * (b + 0.5) / 13.0))
			if high > -2.5:
				no += 1
				if no % int(part.get_slice("/", 1)) == int(part.get_slice("/", 0)):
					_scam.global_transform = Transform3D(Basis(Vector3.RIGHT, -PI / 2), Vector3(x + side * 0.5, high + 60.0, z + side * 0.5))
					_scam.make_current()
					await _frames(4)
					await _shot("chart_%d_%d.png" % [int(x), int(z)])
			x += side
		z += side
	print("CHART %d pictures" % no)


## PIVOT_LOOK=load: posed scenes for the pictures behind the loading card (assets/ui/load/1.jpg...).
## PIVOT_SCENE=beach,zebra,stairs,piano,promenade
func _look_load() -> void:
	_quick = true
	world.hud.visible = false
	var p = world.local_player()
	p.visible = false
	var park := Vector3(-60.0, 0.1, -60.0)
	_put(p, park, park + Vector3(0, 0, -5))
	var only := OS.get_environment("PIVOT_SCENE").split(",", false)
	for scene in ["beach", "zebra", "stairs", "promenade", "piano"]:
		if not only.is_empty() and not scene in only:
			continue
		for f in get_tree().get_nodes_in_group("posed"):
			f.free()
		await call("_scene_" + scene)
		_quick = true


func _posed(kind: String, at: Vector3, yaw: float, pose: String, looks := 0) -> Node3D:
	const Folk := preload("res://scripts/folk.gd")
	var f: Node3D = Folk.make(kind, looks)
	f.add_to_group("posed")
	world.level_root.add_child(f)
	f.global_transform = Transform3D(Basis(Vector3.UP, yaw), at)
	f.act(pose)
	return f


## (`at` is the spot it stands on, wherever its model's middle is)
func _prop(name_: String, at: Vector3, yaw := 0.0, tilt := Basis()) -> Node3D:
	const Art := preload("res://scripts/art.gd")
	const Interiors := preload("res://scripts/interiors.gd")
	var n: Node3D = Art.prop(name_)
	n.add_to_group("posed")
	world.level_root.add_child(n)
	n.global_transform = Transform3D(Basis(Vector3.UP, yaw) * tilt, at) * Transform3D(Basis(), Vector3(0, -Interiors.model_aabb(name_).position.y, 0))
	return n


## How high the ground is at (x, z).
func _ground(x: float, z: float) -> float:
	var hit: Dictionary = world.get_world_3d().direct_space_state.intersect_ray(PhysicsRayQueryParameters3D.create(Vector3(x, 60, z), Vector3(x, -8, z), 1))
	return hit["position"].y if hit else 0.0


## A day off: the client's couch, the sea.
func _scene_beach() -> void:
	const City := preload("res://scripts/city.gd")
	const Art := preload("res://scripts/art.gd")
	var x := 96.0
	var z := -186.6
	var y := _ground(x, z)
	var tip := Basis(Vector3.RIGHT, 0.06)
	_prop("couch", Vector3(x, y + 0.0, z), 0.0, tip)
	_posed("mover", Vector3(x - 0.55, y + 0.02, z - 0.12), 0.0, "slouch")
	_posed("mover3", Vector3(x + 0.55, y + 0.02, z - 0.12), 0.12, "slouch")
	_posed("mover2", Vector3(x + 2.5, _ground(x + 2.5, z - 1.0), z - 1.0), -0.9, "akimbo")
	_prop("lamp", Vector3(x - 1.75, y - 0.03, z + 0.1))
	_prop("flamingo", Vector3(x + 1.75, y - 0.05, z - 0.4), 0.7)
	_prop("box", Vector3(x - 2.9, _ground(x - 2.9, z + 0.4), z + 0.4), 0.4)
	var pole := Vector3(x - 0.1, y, z + 0.75)
	for e in [City._cyl(world.level_root, pole + Vector3(0, 1.4, 0), 0.03, 0.03, 2.8, Art.flat(Color("#F4F1EA"), 0.5), Basis(), 8),
			City._cyl(world.level_root, pole + Vector3(0, 2.75, 0), 0.05, 1.75, 0.5, Art.flat(Color("#E63946"), 0.6), Basis(), 14)]:
		if e is Node:
			e.add_to_group("posed")
	await _secs(1.2)
	_shoot_cam(Vector3(x - 1.7, y + 0.55, z - 5.6), Vector3(x + 0.1, y + 1.15, z), 52.0)
	await _shot("beach.png")


## The couch crosses Higgins St.
func _scene_zebra() -> void:
	var couch = world.items[0]
	var a = _bot(97, "", 2, Vector3.ZERO, 0.0)
	var b = _bot(98, "", 1, Vector3.ZERO, 0.0)
	var C := Vector3(-2.5, 1.15, 9.0)
	world.truck.place(Vector3(9.0, 0.02, 12.5), -PI / 2 + 0.35)
	await _place_item(couch, Transform3D(Basis(), C))
	_bot(97, "", 2, C + Vector3(-1.55, -1.05, 0.25), PI / 2)
	_bot(98, "", 1, C + Vector3(1.55, -1.05, -0.2), -PI / 2)
	_hold(a, couch, Vector3(-0.95, 0.15, 0.0), C + Vector3(-0.95, 0.35, 0.0))
	_hold(b, couch, Vector3(0.95, 0.15, 0.0), C + Vector3(0.95, 0.85, 0.0))
	_posed("mover4", C + Vector3(-3.0, -1.05, 1.7), 0.5 + PI, "wave")
	await _secs(1.2)
	_shoot_cam(C + Vector3(0.9, -0.35, 6.2), C + Vector3(0.0, 0.25, 0.0), 50.0)
	await _shot("zebra.png")
	_clear_holds()


## The couch and the stairs.
func _scene_stairs() -> void:
	var couch = world.items[0]
	var a = _bot(97, "", 2, Vector3.ZERO, 0.0)
	var b = _bot(98, "", 1, Vector3.ZERO, 0.0)
	await _place_item(couch, Transform3D(Basis(Vector3.UP, PI) * Basis(Vector3.RIGHT, 0.9), Vector3(3.8, 1.9, -9.6)))
	_bot(97, "", 2, Vector3(3.8, 1.25, -11.2), 0.0)
	_bot(98, "", 1, Vector3(3.6, 0.1, -7.6), PI)
	_hold(a, couch, Vector3(0.0, 0.3, 0.0), Vector3(3.8, 2.6, -10.3))
	_hold(b, couch, Vector3(0.0, -0.3, 0.2), Vector3(3.8, 1.7, -8.9))
	_posed("mover4", Vector3(2.55, 0.1, -6.3), -0.4, "cheer")
	await _secs(1.5)
	_shoot_cam(Vector3(4.6, 1.75, -3.3), Vector3(3.6, 1.75, -10.0), 62.0)
	await _shot("stairs.png")
	_clear_holds()


## Home along the sea front.
func _scene_promenade() -> void:
	var t = world.truck
	t.place(Vector3(52.0, 0.05, -121.8), -PI / 2)
	await _secs(1.0)
	var hit: Dictionary = world.get_world_3d().direct_space_state.intersect_ray(PhysicsRayQueryParameters3D.create(Vector3(50.0, 60, -121.8), Vector3(50.0, 0, -121.8), 3))
	var y: float = hit["position"].y
	_prop("couch", Vector3(50.0, y, -121.6))
	_posed("mover2", Vector3(49.45, y + 0.02, -121.72), 0.1, "slouch")
	_posed("mover4", Vector3(50.55, y + 0.02, -121.72), -0.1, "slouch")
	_posed("mover", Vector3(57.6, 0.12, -128.0), -0.7, "akimbo")
	await _secs(1.0)
	_shoot_cam(Vector3(48.2, 1.5, -131.6), Vector3(52.0, 2.75, -121.0), 58.0)
	await _shot("promenade.png")


## The piano job.
func _scene_piano() -> void:
	world.load_job(10)
	await _frames(30)
	world.hud.visible = false
	var p = world.local_player()
	p.visible = false
	_put(p, Vector3(-60.0, 0.1, -60.0), Vector3(-60.0, 0.1, -65.0))
	var piano = _item_kind("piano")
	var pp: Vector3 = piano.global_position
	var pb: Basis = piano.global_basis
	var s := 1.0 if world.anchors["spawn_yaw"] == PI else -1.0
	var gy: float = world.anchors["pickup"].y + 0.1
	var a = _bot(97, "", 2, Vector3(pp.x - 1.3, gy, pp.z - 0.9 * s), 0.0)
	var b = _bot(98, "", 1, Vector3(pp.x + 1.3, gy, pp.z - 0.9 * s), 0.0)
	_bot(97, "", 2, Vector3(pp.x - 1.3, gy, pp.z - 0.9 * s), _yaw_to(Vector3(pp.x - 1.3, 0, pp.z), Vector3(pp.x, 0, pp.z)))
	_bot(98, "", 1, Vector3(pp.x + 1.3, gy, pp.z - 0.9 * s), _yaw_to(Vector3(pp.x + 1.3, 0, pp.z), Vector3(pp.x, 0, pp.z)))
	_hold(a, piano, Vector3(-0.6, 0.4, 0.2), pp + pb * Vector3(-0.6, 0.9, 0.2))
	_hold(b, piano, Vector3(0.6, 0.4, 0.2), pp + pb * Vector3(0.6, 0.5, 0.2))
	_posed("ped_grandpa", Vector3(pp.x + 3.1, gy, pp.z + 0.6 * s), _yaw_to(Vector3(pp.x + 3.1, 0, pp.z), Vector3(pp.x, 0, pp.z)), "scared")
	await _secs(1.4)
	_shoot_cam(pp + Vector3(2.4, 0.75, -5.4 * s), pp + Vector3(0.4, 0.25, 0), 55.0)
	await _shot("piano.png")
	_clear_holds()


## PIVOT_LOOK=walls: the truck goes into buildings of every sort, off centre, at an angle and at
## different speeds, and the hole has to be where the truck was. PIVOT_WALLS=3 how many of each.
## With a screen it takes a picture of each (from outside, and from inside).
func _look_walls() -> void:
	const Slab := preload("res://scripts/slab.gd")
	world.hud.visible = false
	world.local_player().visible = false
	var seen := {}
	var each := int(OS.get_environment("PIVOT_WALLS")) if OS.has_environment("PIVOT_WALLS") else 2
	var only := OS.get_environment("PIVOT_IN").split(",", false)
	var rng := RandomNumberGenerator.new()
	rng.seed = 7
	var bad := 0
	var worst := 0.0
	var order := range(Shells.bs.size())
	var shapes: Array = []
	for k in 3:
		await get_tree().physics_frame     # (until the walls are there, everything's clear)
	for i in order:
		var b: Dictionary = Shells.bs[i]
		if not b.has("F"):
			continue
		if not b.has("plan"):
			b["plan"] = load("res://scripts/plan.gd").of(b)
		var sort: String = b.get("layout", b["kind"] if b["kind"] == "house" else "shop" if b.get("shop", false) else "flats")
		if seen.get(sort, 0) >= each or (not only.is_empty() and not sort in only):
			continue
		var run := _run_up(b, 14.0)
		if run.is_empty():
			continue
		seen[sort] = seen.get(sort, 0) + 1
		var n: Vector3 = run[1]
		var along := n.cross(Vector3.UP)
		var off := rng.randf_range(-1.6, 1.6)
		var skew := rng.randf_range(-0.3, 0.3)
		var hit: Vector3 = run[0] + along * off
		hit.y = 0.0
		var dir := (-n).rotated(Vector3.UP, skew)
		var v := rng.randf_range(9.0, 17.0)
		await get_tree().physics_frame
		world.truck.place(hit - dir * 12.0 + Vector3(0, 0.3, 0), atan2(-dir.x, -dir.z))
		for k in 25:
			await get_tree().physics_frame
			if OS.has_environment("PIVOT_TRACE"):
				print("   settling %d: y %.2f, vy %.2f, wheels %d, frozen %s, touches %s" % [k, world.truck.global_position.y, world.truck.linear_velocity.y, world.truck._grounded, world.truck.freeze,
					", ".join(world.truck.get_colliding_bodies().map(func(o: Node) -> String: return str(world.get_path_to(o)) + " " + str((o as Node3D).global_position.snapped(Vector3.ONE * 0.1))))])
		world.truck.launch(dir * v)
		var before: Dictionary = b["cuts"].duplicate(true)
		var slow := v
		for k in 200:
			world.truck.throttle = 1.0
			var t0 := Time.get_ticks_usec()
			await get_tree().physics_frame
			worst = maxf(worst, (Time.get_ticks_usec() - t0) / 1000.0)
			slow = world.truck.linear_velocity.length()
			if OS.has_environment("PIVOT_TRACE") and k < 60:
				print("   %d: at %s (floor %s), %.1f m to go, %.1f m/s, touches %s" % [k, world.truck.global_position.snapped(Vector3.ONE * 0.01),
					world.get_world_3d().direct_space_state.intersect_ray(PhysicsRayQueryParameters3D.create(hit - dir * 12.0 + Vector3(0, 2, 0), hit - dir * 12.0 - Vector3(0, 9, 0), 1, [world.truck.get_rid()])).get("position"),
					(hit - world.truck.global_position).dot(dir), slow,
					", ".join(world.truck.get_colliding_bodies().map(func(o: Node) -> String: return str(world.get_path_to(o)) + " " + str((o as Node3D).global_position.snapped(Vector3.ONE * 0.1))))])
			if slow < 0.7 or world.truck.global_position.distance_to(hit) > 26.0:
				break
		world.truck.throttle = 0.0
		var holes: Array = []
		var sh = world.shells.opened.get(i)
		for k in b["cuts"]:
			var had: int = (before[k] as Array).size() if before.has(k) else 0
			if (b["cuts"][k] as Array).size() <= had:
				continue
			var s = sh.slabs[k]
			var whole := Rect2()
			for c in (b["cuts"][k] as Array).slice(had):
				whole = Slab.box_of(c) if whole.size == Vector2.ZERO else whole.merge(Slab.box_of(c))
			holes.append([k, s.at(whole.get_center(), -s.thick * 0.5), whole.size])
		# where the truck's middle line meets the outside wall
		var miss := INF
		for h in holes:
			if h[0] < sh.outside:
				var p: Vector3 = h[1] - hit
				p.y = 0.0
				miss = minf(miss, absf(p.dot(along)))
		if not holes.is_empty():
			shapes.append(b["cuts"][holes[0][0]][0])
		var went: float = (world.truck.global_position - hit).dot(dir)
		print("WALLS %-15s #%d  %.0f km/h, %.1f m off the middle, %+.0f deg -> holes %s, off by %.2f m, ended %.1f m in" % [sort, i, v * 3.6, off, rad_to_deg(skew),
			" ".join(holes.map(func(h: Array) -> String: return "%d:%.1fx%.1f" % [h[0], h[2].x, h[2].y])), miss, went])
		if holes.is_empty() or miss > 0.75:
			bad += 1
			# what's in its way?
			var q := PhysicsShapeQueryParameters3D.new()
			var box := BoxShape3D.new()
			box.size = Vector3(2.9, 2.6, 8.4)
			q.shape = box
			q.transform = world.truck.global_transform * Transform3D(Basis(), Vector3(0, 1.7, 0))
			q.exclude = [world.truck.get_rid()]
			q.collision_mask = 1 | 2 | 16 | 32
			for h in world.get_world_3d().direct_space_state.intersect_shape(q, 12):
				var o: Node3D = h["collider"]
				var cs: Node = o.shape_owner_get_owner(o.shape_find_owner(h["shape"])) if o is CollisionObject3D else null
				print("WALLS    touches %s at %s, shape %s %s" % [str(world.get_path_to(o)), o.global_position.snapped(Vector3.ONE * 0.1),
					(cs as Node3D).global_position.snapped(Vector3.ONE * 0.1) if cs is Node3D else "-", (cs.shape.get("size") if cs is CollisionShape3D else "")])
		if DisplayServer.get_name() != "headless":
			_shoot_cam(hit + n * 7.5 + along * 4.5 + Vector3(0, 2.0, 0), hit + Vector3(0, 1.5, 0), 62.0)
			await _frames(5)
			await _shot("wall_%s_%d_out.png" % [sort, i])
			var F: Transform3D = b["F"]
			var inside := hit - n * 5.0 - along * 2.2 + Vector3(0, 1.75, 0)
			_shoot_cam(inside, hit + Vector3(0, 1.3, 0), 78.0)
			await _frames(4)
			await _shot("wall_%s_%d_in.png" % [sort, i])
	# no two holes alike
	var same := 0
	for x in shapes.size():
		for y in x:
			var p: PackedVector2Array = shapes[x]
			var q: PackedVector2Array = shapes[y]
			if p.size() == q.size() and p[0].distance_to(p[1]) == q[0].distance_to(q[1]):
				same += 1
	print("WALLS %s: %d bad, %d alike, slowest tick %.1f ms" % ["ok" if bad == 0 and same == 0 else "FAIL", bad, same, worst])


## Up close at eye height: walls, pavement, road and the truck should be sharp, not smeared.
## PIVOT_LOOK=smash: the truck ploughs through a tree, a lamp post, a bus stop, a fence and
## more, and a bench (look_smash_*.png); checks they all gave way.
func _look_smash() -> void:
	world.hud.visible = false
	world.local_player().visible = false
	var truck = world.truck
	var home: Vector3 = truck.global_position
	if OS.get_environment("PIVOT_SMASH") == "junk":
		await _look_smash_junk(home)
		return
	var k := 0
	var far_ok := ["soccer_goal"]  # (only a few of these, anywhere on the map)
	for kind in ["tree", "street_lamp", "bus_stop", "picket_fence", "traffic_light", "fountain", "dumpster", "soccer_goal"]:
		var best := -1
		var best_d := 1e9
		var run := Vector3.ZERO
		for i in Smash.items.size():
			var e: Dictionary = Smash.items[i]
			if e["kind"] != kind or e["broken"]:
				continue
			var p: Vector3 = e["pos"]
			var d := p.distance_to(home)
			if d > best_d or (d > 260.0 and not kind in far_ok):
				continue
			# (its own collider is in the way, of course: that's the one that has to give)
			var own: Array = []
			for col in e["cols"]:
				if is_instance_valid(col):
					own.append((col as CollisionObject3D).get_rid())
			var dir := _clear_run(p, 17.0, kind == "shop_awning", own)
			if dir == Vector3.ZERO:
				continue
			best = i
			best_d = d
			run = dir
		if best < 0:
			_check("smash: found a %s with room for a run-up" % kind, false)
			continue
		var p0: Vector3 = Smash.items[best]["pos"]
		var target := Vector3(p0.x, 0.0, p0.z)
		if kind == "shop_awning":
			target -= run * 0.6
		await get_tree().physics_frame
		truck.place(target + run * 17.0 + Vector3(0, 0.3, 0), atan2(run.x, run.z))
		await _frames(12)
		var side := run.cross(Vector3.UP)
		_shoot_cam(target + side * 9.0 + run * 5.0 + Vector3(0, 2.4, 0), target + Vector3(0, 1.4, 0), 60.0)
		await _frames(2)
		truck.launch(-run * 15.0)
		var hit_at := -1
		for f in 140:
			await get_tree().physics_frame
			if hit_at < 0 and Smash.items[best]["broken"]:
				hit_at = f
				await _shot("look_smash_%d_%s_a.png" % [k, kind])
			if hit_at >= 0 and f == hit_at + 14:
				await _shot("look_smash_%d_%s_b.png" % [k, kind])
			if hit_at >= 0 and f == hit_at + 40:
				await _shot("look_smash_%d_%s_c.png" % [k, kind])
				break
		_check("smash: the truck at 54 km/h wrecked a %s" % kind, hit_at >= 0)
		truck.launch(Vector3.ZERO)
		k += 1
	# a bench, a loose one: it flies, then breaks
	var bench: RigidBody3D = null
	var bd := 1e9
	for b in world.level_root.find_children("Knock_*", "RigidBody3D", true, false):
		if (b as Node).get_meta("kind", "") != "bench":
			continue
		var d: float = (b as Node3D).global_position.distance_to(home)
		if d < bd and _clear_run((b as Node3D).global_position, 17.0, false) != Vector3.ZERO:
			bd = d
			bench = b
	if bench != null:
		var bp := bench.global_position
		var run := _clear_run(bp, 17.0, false)
		truck.place(Vector3(bp.x, 0, bp.z) + run * 17.0 + Vector3(0, 0.3, 0), atan2(run.x, run.z))
		await _frames(12)
		var side := run.cross(Vector3.UP)
		_shoot_cam(bp + side * 8.0 + run * 4.0 + Vector3(0, 2.2, 0), bp + Vector3(0, 1.0, 0), 60.0)
		truck.launch(-run * 15.0)
		var wb: WeakRef = weakref(bench)
		var gone := -1
		for f in 120:
			await get_tree().physics_frame
			if gone < 0 and wb.get_ref() == null:
				gone = f
			if gone >= 0 and f == gone + 6:
				await _shot("look_smash_bench.png")
				break
		_check("smash: a bench hit at 54 km/h broke", gone >= 0)
	else:
		_check("smash: found a bench", false)
	await _look_smash_junk(home)


## The junk out in front of the storage units: it stands on the ground, it's loose, and the truck
## going past along the units wrecks it (PIVOT_SMASH=junk: just this).
func _look_smash_junk(home: Vector3) -> void:
	var truck = world.truck
	for kind in ["gnome", "piano", "couch", "box", "lamp"]:
		var junk: RigidBody3D = null
		var jd := 1e9
		# (by kind: only the first one under a parent keeps its "Knock_..." name, the rest get
		# made-up unique ones)
		for b in world.level_root.find_children("*", "RigidBody3D", true, false):
			if (b as Node).get_meta("kind", "") != kind or (b as Node).is_queued_for_deletion():
				continue
			var d: float = (b as Node3D).global_position.distance_to(home)
			if d < jd:
				jd = d
				junk = b
		if junk == null:
			_check("smash: found a storage unit's %s" % kind, false)
			continue
		var jp := junk.global_position
		var box: AABB = junk.get_meta("box")
		_check("smash: the %s stands on the ground (bottom at %.2f m)" % [kind, jp.y + box.position.y], absf(jp.y + box.position.y) < 0.12)
		# the unit it came out of: straight behind it (one way or the other)
		var space := get_viewport().get_world_3d().direct_space_state
		var n_in := junk.global_basis.z.normalized()
		var wall := {}
		for sgn in [1.0, -1.0]:
			var ray := PhysicsRayQueryParameters3D.create(jp + Vector3(0, 1.0, 0), jp + Vector3(0, 1.0, 0) + n_in * sgn * 4.0, 1)
			wall = space.intersect_ray(ray)
			if not wall.is_empty():
				n_in *= sgn
				break
		if wall.is_empty():
			_check("smash: found the unit behind the %s" % kind, false)
			continue
		var along := n_in.cross(Vector3.UP)
		var face: Vector3 = wall["position"]
		var lane := jp + n_in * (face - jp).dot(n_in) - n_in * (0.45 + 1.15)  # the truck's side 0.45 m off the doors
		lane.y = 0.0
		# coming from whichever end has room for the truck
		var tb := BoxShape3D.new()
		tb.size = Vector3(2.6, 2.3, 6.0)
		var tq := PhysicsShapeQueryParameters3D.new()
		tq.shape = tb
		tq.collision_mask = 1
		tq.exclude = [truck.get_rid()]
		for sgn in [1.0, -1.0]:
			tq.transform = Transform3D(Basis(Vector3.UP, atan2(along.x, along.z)), lane + along * sgn * 12.0 + Vector3(0, 1.65, 0))
			if space.intersect_shape(tq, 1).is_empty():
				along *= sgn
				break
		_shoot_cam(jp - n_in * 6.0 + along * 2.5 + Vector3(0, 2.2, 0), jp + Vector3(0, 0.6, 0), 60.0)
		await _frames(4)
		if kind in ["gnome", "piano"]:
			await _shot("look_smash_junk_%s_a.png" % kind)
		await get_tree().physics_frame
		truck.place(lane + Vector3(0, 0.3, 0) + along * 12.0, atan2(along.x, along.z))
		await _frames(10)
		var wj: WeakRef = weakref(junk)
		truck.launch(-along * 12.0)
		var broke := -1
		for f in 150:
			await get_tree().physics_frame
			if broke < 0 and wj.get_ref() == null:
				broke = f
			if broke >= 0 and f == broke + 10:
				if kind in ["gnome", "piano"]:
					await _shot("look_smash_junk_%s_b.png" % kind)
				break
		truck.launch(Vector3.ZERO)
		_check("smash: the truck going past wrecked a %s" % kind, broke >= 0)


## A clear run-up to `p`: the direction (on the ground, pointing from `p` back to where the
## truck would start, `dist` metres away), or zero if every way in is blocked. A truck-sized
## box is swept along the way, so thin poles and sign posts count too.
func _clear_run(p: Vector3, dist: float, high_ok: bool, ignore: Array = []) -> Vector3:
	var space := get_viewport().get_world_3d().direct_space_state
	var box := BoxShape3D.new()
	box.size = Vector3(2.7, 2.3 if not high_ok else 1.4, 1.0)
	var q := PhysicsShapeQueryParameters3D.new()
	q.shape = box
	q.collision_mask = 1
	q.exclude = [world.truck.get_rid()] + ignore
	for a in 16:
		var dir := Vector3(sin(a * TAU / 16.0), 0, cos(a * TAU / 16.0))
		var start := Vector3(p.x, 1.65 if not high_ok else 1.2, p.z) + dir * dist
		var end := Vector3(p.x, start.y, p.z) + dir * 2.2
		q.transform = Transform3D(Basis(Vector3.UP, atan2(dir.x, dir.z)), start)
		q.motion = end - start
		if not space.intersect_shape(q, 1).is_empty():
			continue
		var res := space.cast_motion(q)
		if res.size() < 1 or float(res[0]) < 1.0:
			continue
		# on the road or the pavement, not on a lawn behind a fence
		var down := PhysicsRayQueryParameters3D.create(Vector3(p.x, 3.0, p.z) + dir * dist, Vector3(p.x, -1.0, p.z) + dir * dist)
		var hit := space.intersect_ray(down)
		if hit.is_empty() or (hit["position"] as Vector3).y > 0.4:
			continue
		return dir
	return Vector3.ZERO


## PIVOT_LOOK=close (writes look_close_*.png)
func _look_close() -> void:
	world.hud.visible = false
	world.local_player().visible = false
	var spots := [[1, 1, "city"], [3, 0, "city2"], [0, 3, "suburb"], [4, 1, "city3"]]
	for s in spots:
		var r: Rect2 = City._block_rect(s[0], s[1])
		# on the north sidewalk, a step away from the buildings
		var p := Vector3(r.get_center().x + 2.0, 1.7, r.position.y + 1.0)
		_shoot_cam(p, p + Vector3(0.6, 0.3, 4.0), 70.0)
		await _frames(6)
		await _shot("look_close_%s_wall.png" % s[2])
		_shoot_cam(p, p + Vector3(-1.5, -1.6, 1.2), 70.0)
		await _frames(4)
		await _shot("look_close_%s_pavement.png" % s[2])
		_shoot_cam(p + Vector3(0.0, 0.0, -5.0), p + Vector3(12.0, -1.4, -9.0), 70.0)
		await _frames(4)
		await _shot("look_close_%s_road.png" % s[2])
		_shoot_cam(p + Vector3(0.0, 0.0, -4.0), p + Vector3(60.0, 2.0, -4.5), 65.0)
		await _frames(6)
		await _shot("look_close_%s_far.png" % s[2])
	var t: Vector3 = world.truck.global_position
	_shoot_cam(t + world.truck.global_basis * Vector3(2.6, 1.7, 3.5), t + Vector3(0, 1.2, 0), 60.0)
	await _frames(4)
	await _shot("look_close_truck.png")


## PIVOT_LOOK=merged: the city's one-mesh cars and street things (front row) next to the real
## models they stand in for (back row), on a slab up in the sky (writes look_merged_*.png)
func _look_merged() -> void:
	const CarsScript = preload("res://scripts/cars.gd")
	const ArtScript = preload("res://scripts/art.gd")
	world.hud.visible = false
	world.local_player().visible = false
	var root := Node3D.new()
	world.add_child(root)
	var base := Vector3(-300.0, 60.0, -300.0)
	ArtScript.solid(root, base + Vector3(0, -0.25, 0), Vector3(70, 0.5, 24), ArtScript.surface("asphalt", 6.0))
	var kinds := ["car", "car_sedan", "car_van", "car_pickup", "car_taxi"]
	for i in kinds.size():
		var col := Color(CarsScript.COLORS[(i * 2 + 1) % CarsScript.COLORS.size()])
		var a: Node3D = CarsScript.model(kinds[i], col)
		a.position = base + Vector3(-24.0 + i * 4.6, 0, -3.0)
		a.rotation.y = PI * 0.82
		root.add_child(a)
		var b: Node3D = CarsScript.proxy(kinds[i], col, i % 2 == 0)
		b.position = base + Vector3(-24.0 + i * 4.6, 0, 3.0)
		b.rotation.y = PI * 0.82
		root.add_child(b)
		b.get_node("Merged").visibility_range_end = 0.0
		var f: Node3D = CarsScript.proxy(kinds[i], col)   # what stands in for it across the street
		f.position = base + Vector3(-24.0 + i * 4.6, 0, 9.0)
		f.rotation.y = PI * 0.82
		root.add_child(f)
		f.get_node("Merged").visible = false
		f.get_node("Far").visibility_range_begin = 0.0
	var props := ["tree", "bench", "mailbox_blue", "news_box", "trash_can", "bus_stop", "shopping_cart", "gnome", "hydrant", "street_lamp"]
	for i in props.size():
		var a: Node3D = ArtScript.model(props[i])
		a.position = base + Vector3(-1.0 + i * 3.2, 0, -3.0)
		root.add_child(a)
		var b: Node3D = ArtScript.prop(props[i])
		b.position = base + Vector3(-1.0 + i * 3.2, 0, 3.0)
		root.add_child(b)
	for k in root.get_children():
		var line := ""
		for mi in k.find_children("*", "MeshInstance3D", true, false):
			var ms: Mesh = mi.mesh
			var names: Array = []
			for s in ms.get_surface_count():
				var sm: Material = mi.get_active_material(s)
				names.append("%s%s" % [sm.resource_name if sm != null else "?", "*" if mi.get_surface_override_material(s) != null else ""])
			line += "%s%s " % [mi.name, names]
		if k.has_node("Merged"):
			print("MERGED %s: %s" % [k.name, line.left(400)])
	await _frames(12)
	_shoot_cam(base + Vector3(-15.0, 6.0, 21.0), base + Vector3(-14.5, 0.6, 3.0), 50.0)
	await _frames(4)
	await _shot("look_merged_cars.png")
	for i in kinds.size():
		var c := base + Vector3(-24.0 + i * 4.6, 0.7, 0.0)
		_shoot_cam(c + Vector3(3.2, 4.2, 18.5), c + Vector3(0, 0, 4.5), 42.0)
		await _frames(3)
		await _shot("look_merged_%s.png" % kinds[i])
	_shoot_cam(base + Vector3(14.0, 5.5, 17.0), base + Vector3(13.5, 1.2, 0.0), 55.0)
	await _frames(4)
	await _shot("look_merged_props.png")
	root.queue_free()


## PIVOT_LOOK=ride (with --freeroam): a car off the street, a bicycle and the truck, driven,
## from behind and from the seat, and the dents and cracks after a knock (writes look_ride_*.png).
## PIVOT_RIDE=car,bike,truck: only those.
func _look_ride() -> void:
	var p = world.local_player()
	var only := OS.get_environment("PIVOT_RIDE")
	_fp(true)
	if only == "" or "car" in only:
		var best = null
		var bd := INF
		for b in get_tree().get_nodes_in_group("parked_cars"):
			var d: float = (b as Node3D).global_position.distance_to(p.global_position)
			if d < bd:
				bd = d
				best = b
		_put(p, best.global_position - best.global_basis.x * 1.8 + Vector3(0, 0.3, 0), best.global_position)
		await _frames(2)
		p.test_interact = true
		await _frames(4)
		p.test_look_at = null
		await _ride_shots(p, "car")
	# (anything there's a model of: it's put in the middle of the road)
	var Cars = load("res://scripts/cars.gd")
	for kind in only.split(",", false):
		if not Cars.KINDS.has(kind) or kind == "car":
			continue
		var at := Vector3(28.0, 0.0, 40.0)
		var b = Cars.parked(world.level_root, kind, Color("#B8D0E0"), at, 0.0)
		_put(p, b.global_transform * (Cars.door(kind) + Vector3(0, 0.3, 0)), b.global_position + Vector3(0, 1.5, 0))
		await _frames(4)
		p.test_interact = true
		await _frames(4)
		p.test_look_at = null
		await _ride_shots(p, kind)
	if only == "" or "bike" in only:
		var best = null
		var bd := INF
		for b in get_tree().get_nodes_in_group("bicycles"):
			var d: float = (b as Node3D).global_position.distance_to(p.global_position)
			if d < bd:
				bd = d
				best = b
		_put(p, best.global_position - best.global_basis.x * 0.9 + Vector3(0, 0.3, 0), best.global_position)
		await _frames(2)
		p.test_interact = true
		await _frames(4)
		p.test_look_at = null
		await _ride_shots(p, "bike")
	if only == "" or "truck" in only:
		var truck = world.truck
		_put(p, truck.door_position(0) + Vector3(0, 0.1, 0), null)
		await _frames(2)
		p.test_interact = true
		await _frames(4)
		await _ride_shots(p, "truck")


## PIVOT_LOOK=sound (headless, --freeroam): what the engines sound like in the game, off the
## master bus into snd_<what>.wav: idling, pulling away, coasting, from the seat and from the
## pavement, with a honk and a crash to compare. Prints when each part starts and ends.
func _look_sound() -> void:
	var p = world.local_player()
	var rec := AudioEffectRecord.new()
	rec.format = AudioStreamWAV.FORMAT_16_BITS
	AudioServer.add_bus_effect(0, rec)
	for what in OS.get_environment("PIVOT_RIDE").split(",", false):
		_fp(true)
		var seat = world.truck
		if what == "car":
			var bd := INF
			for b in get_tree().get_nodes_in_group("parked_cars"):
				var d: float = (b as Node3D).global_position.distance_to(p.global_position)
				if d < bd:
					bd = d
					seat = b
			_put(p, seat.global_position - seat.global_basis.x * 1.8 + Vector3(0, 0.3, 0), seat.global_position)
		else:
			_put(p, seat.door_position(0) + Vector3(0, 0.1, 0), null)
		await _rsecs(0.3)
		p.test_interact = true
		await _rsecs(0.4)
		p.test_look_at = null
		var v = world.vehicle_of(p.peer_id)
		if v == null:
			print("SND %s: not in" % what)
			continue
		rec.set_recording_active(true)
		var t0 := Time.get_ticks_msec()
		var now := func() -> float: return (Time.get_ticks_msec() - t0) / 1000.0
		for part in [["idle", 2.5, 0.0], ["pull", 5.0, 1.0], ["coast", 2.5, 0.0], ["brake", 2.5, -1.0]]:
			var a: float = now.call()
			p.test_drive = Vector3(part[2], 0.0, 0.0)
			await _rsecs(part[1])
			print("SND %s %s %.2f %.2f  rpm %.0f speed %.1f" % [what, part[0], a, now.call(), v._rpm, v.speed])
		p.test_drive = Vector3.ZERO
		await _rsecs(1.0)
		world.hud.visible = false
		_shoot_cam(v.global_position + v.global_basis.x * 6.0 + Vector3(0, 1.7, 0), v.global_position + Vector3(0, 1, 0), 60.0)
		await _rsecs(0.3)
		var b0: float = now.call()
		await _rsecs(2.0)
		print("SND %s outside_idle %.2f %.2f  rpm %.0f" % [what, b0, now.call(), v._rpm])
		for s in [v.horn_sound, "crash", "shatter", "clang", "crunch", "thud", "bonk", "clink", "rattle"]:
			var c0: float = now.call()
			world.sfx.play_at(s, v.global_position + Vector3(0, 1, 0), 0.0, v.horn_pitch if s == v.horn_sound else 1.0)
			await _rsecs(1.2)
			var cam := get_viewport().get_camera_3d()
			print("SND %s %s %.2f %.2f  %.1f m from %s, speed %.1f" % [what, s, c0, now.call(), cam.global_position.distance_to(v.global_position + Vector3(0, 1, 0)), cam.name, v.speed])
		rec.set_recording_active(false)
		rec.get_recording().save_to_wav(OS.get_environment("PIVOT_SHOTS_DIR") + "/snd_%s.wav" % what)
		_fp(true)
		p.test_interact = true
		await _rsecs(0.6)


func _ride_shots(p, tag: String) -> void:
	var v = world.vehicle_of(p.peer_id)
	if v == null:
		print("RIDE %s: not in" % tag)
		return
	if v.seats.size() > 1:
		v.seats[1] = 97   # Dana rides along
	await _frames(20)
	print("RIDE %s: %s at %s" % [tag, v.name, str(v.global_position)])
	var from_seat: bool = not v.chase_cam
	await _shot("look_ride_%s_%s.png" % [tag, "seat" if from_seat else "behind"])
	p.test_drive = Vector3(0.8, 0.0, 0)
	await _secs(1.6)
	p.test_drive = Vector3(0.5, 0.8 if tag != "truck" else 0.5, 0)
	await _secs(0.7)
	await _shot("look_ride_%s_%s_turn.png" % [tag, "seat" if from_seat else "behind"])
	p.flip_view()
	await _frames(6)
	await _shot("look_ride_%s_%s_turn.png" % [tag, "behind" if from_seat else "seat"])
	p.test_drive = Vector3(-0.6, 0, 0)
	await _secs(1.6)
	p.test_drive = Vector3.ZERO
	await _secs(0.8)
	if tag != "bike":
		var h: Vector3 = v.hull_e
		for k in 3:
			v.dent(Vector3(-h.x * 0.8 + h.x * 0.8 * k, v.hull_c.y + h.y * (0.35 if h.y < 1.0 else 0.0), v.hull_c.z - h.z + (0.9 if tag == "car" else 0.05)), Vector3(0, -0.03, 0.12), 1.2, 6.5, 11 + k)
		await _frames(6)
		await _shot("look_ride_%s_%s_hit.png" % [tag, "behind" if from_seat else "seat"])
		p.flip_view()
		await _frames(6)
		await _shot("look_ride_%s_%s_hit.png" % [tag, "seat" if from_seat else "behind"])
		p.flip_view()
	# somebody watching from the pavement
	p.flip_view()
	_fp(false)
	p.visible = true
	var c: Vector3 = v.global_transform * Vector3(-v.hull_e.x - 2.5 if tag != "truck" else -6.0, 1.7, -v.hull_e.z - 1.2 if tag != "truck" else -6.5)
	_shoot_cam(c, v.global_transform * Vector3(0, 0.9 if tag != "truck" else 1.5, -0.2 if tag != "truck" else -1.8), 48.0)
	await _frames(4)
	await _shot("look_ride_%s_outside.png" % tag)
	_fp(true)
	p.test_interact = true
	await _frames(6)
	await _shot("look_ride_%s_out.png" % tag)


## PIVOT_LOOK=glass: every kind of car close up, from the front, the back, the side and the
## driver's seat: no gap round any window (writes look_glass_*.png). PIVOT_CARS=car,car_van: only those.
func _look_glass() -> void:
	const CarsScript = preload("res://scripts/cars.gd")
	const ArtScript = preload("res://scripts/art.gd")
	world.hud.visible = false
	world.local_player().visible = false
	var root := Node3D.new()
	world.add_child(root)
	var base := Vector3(-300.0, 60.0, -300.0)
	ArtScript.solid(root, base + Vector3(0, -0.25, 0), Vector3(70, 0.5, 24), ArtScript.surface("asphalt", 6.0))
	var only := OS.get_environment("PIVOT_CARS")
	var i := -1
	for kind in ["car", "car_sedan", "car_van", "car_pickup", "car_taxi"]:
		i += 1
		if only != "" and not kind in only.split(","):
			continue
		var car: Node3D = CarsScript.model(kind, Color(CarsScript.COLORS[(i * 2 + 1) % CarsScript.COLORS.size()]))
		car.position = base + Vector3(-24.0 + i * 11.0, 0, 0)
		root.add_child(car)
		var spec: Dictionary = CarsScript.KINDS[kind]
		var cab: Vector4 = spec["cab"]
		var c := car.position + Vector3(0, float(spec["body"]) * 0.95, 0)
		await _frames(8)
		# (the model's front is -Z)
		for v in [["front", Vector3(-3.0, 0.9, -4.2)], ["back", Vector3(3.0, 1.1, 4.2)], ["side", Vector3(-4.6, 0.5, 0.3)]]:
			_shoot_cam(c + v[1], c + Vector3(0, 0.1, 0), 42.0)
			await _frames(3)
			await _shot("look_glass_%s_%s.png" % [kind, v[0]])
		var eye := car.position + Vector3(-0.36, lerpf(spec["body"], cab.y, 0.62), cab.w - cab.z * 0.5 + 1.0)
		for v in [["eye_ahead", Vector3(0.0, -0.12, -1.0)], ["eye_right", Vector3(1.0, -0.08, -0.35)], ["eye_rear", Vector3(0.35, -0.05, 1.0)]]:
			_shoot_cam(eye, eye + v[1], 80.0)
			await _frames(3)
			await _shot("look_glass_%s_%s.png" % [kind, v[0]])
	root.queue_free()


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
	# the walk-up from down the road, from across the street and from the flat (its lamps come on
	# as you get near)
	p.visible = false
	for e in [["far", Vector3(26.0, 1.7, 22.0), Vector3(-4.0, 4.0, -2.0)], ["near", Vector3(-4.0, 1.7, 13.0), Vector3(-4.0, 3.6, -2.0)],
			["lobby", Vector3(3.5, 1.7, -1.6), Vector3(-3.5, 1.2, -6.5)], ["flat", Vector3(-5.6, 5.1, -8.6), Vector3(-11.5, 4.3, -2.0)]]:
		_shoot_cam(e[1], e[2], 70.0)
		await _frames(8)
		await _shot("look_night_walkup_%s.png" % e[0])
	p.visible = true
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
		if world.anchors.has("traffic"):
			for car in world.anchors["traffic"].cars.duplicate():     # (nobody else in the way)
				if car.body.position.distance_to(c) < 170.0:
					world.anchors["traffic"].unsent(car.id)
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
		var holes0 := _cuts()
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
			if hit_at < 0 and _cuts() > holes0:
				hit_at = i
				print("CRASH hole at %.1f m/s after %d frames: %s" % [top, i, str(world.shells.last)])
			if hit_at >= 0 and i - hit_at == 3:
				await _shot("look_crash_%d_impact.png" % shot)
			if hit_at >= 0 and i - hit_at > 50:
				break
		p.test_drive = Vector3.ZERO
		await _secs(1.2)
		_check("%s wall broke" % b["kind"], _cuts() > holes0, "top speed %.1f" % top)
		_check("%s crash dented the truck" % b["kind"], truck.dents > dents0, "%.2f" % truck.dents)
		await _shot("look_crash_%d_in.png" % shot)
		# from inside the room, looking out at the truck's face
		if _cuts() > holes0:
			var h: Dictionary = world.shells.last
			var hc: Vector3 = h["at"]
			var hn: Vector3 = h["n"]
			var ht := Vector3(-hn.z, 0, hn.x)
			_shoot_cam(hc - hn * 4.0 + ht * 0.8 + Vector3(0, 0.4, 0), hc + Vector3(0, -0.2, 0), 70.0)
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
	var n0 := _cuts()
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
	_check("house crash shot found a house and broke it", ok and _cuts() > n0)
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


## PIVOT_LOOK=me: what you see of yourself (standing, looking down, about to take something,
## carrying, punching, at the wheel), and what the others see of the crew.
func _look_me() -> void:
	var p = world.local_player()
	var only := OS.get_environment("PIVOT_ME")
	world.hud.visible = false
	var couch = world.items[0]
	var at: Vector3 = couch.global_position
	var from := at + Vector3(0.0, 0.1, 2.3)
	from.y = p.global_position.y
	_fp(true)
	world.hud.visible = false
	if only == "" or "own" in only:
		_put(p, from, at)
		await _secs(0.7)
		await _shot("me_1_hover.png")
		p.test_look_at = null
		p.pitch = -1.25
		await _secs(0.5)
		await _shot("me_2_down.png")
		p.test_look_at = at
		await _secs(0.2)
		p.test_grab = true
		await _secs(0.4)
		p.test_look_at = null
		p.pitch = 0.0
		await _secs(0.7)
		await _shot("me_3_carry.png")
		p.test_grab = false
		p.release()
		p.yaw += PI
		await _secs(0.4)
		p.test_move = Vector2(0, -1)
		await _secs(0.5)
		p.pitch = -0.75
		await _secs(0.2)
		await _shot("me_4_walk.png")
		p.test_move = Vector2.ZERO
		p.pitch = 0.0
		p._swing = 0.0
		await get_tree().create_timer(0.07).timeout
		p._swing = 0.10
		await _shot("me_5_punch.png")
	if only == "" or "crew" in only:
		_fp(false)
		world.hud.visible = false
		var c: Vector3 = _open_ground(at)
		var a = _bot(97, "Dana", 2, c + Vector3(-1.1, 0, 0.0), 0.0)
		var b = _bot(98, "Kevin", 1, c + Vector3(0.9, 0, 0.2), 0.3)
		var d = _bot(99, "Sam", 3, c + Vector3(-3.0, 0, -0.4), -0.7)
		couch.global_transform = Transform3D(Basis(), c + Vector3(-0.1, 0.9, -1.6))
		couch.freeze = true
		a.grab_item = couch.item_id
		a.grab_local = Vector3(-0.7, 0.1, 0.2)
		b.grab_item = couch.item_id
		b.grab_local = Vector3(0.7, 0.1, 0.2)
		_shoot_cam(c + Vector3(-0.8, 1.7, -4.8), c + Vector3(-0.8, 0.95, 0), 52.0)
		await _secs(0.8)
		await _shot("me_6_crew.png")
		d.est_velocity = Vector3(0, 0, -3)
		d.stunned = true
		await _secs(0.35)
		await _shot("me_7_bowled.png")
		d.stunned = false
		couch.freeze = false
	if only == "" or "cab" in only:
		for id in [97, 98, 99]:
			if world.players.has(id):
				world.players[id].grab_item = -1
		_fp(true)
		world.hud.visible = false
		_put(p, world.truck.door_position(0) + Vector3(0, 0.1, 0), null)
		await _secs(0.3)
		p.test_interact = true
		await _secs(1.0)
		await _shot("me_8_cab.png")
		p.pitch = -0.7
		await _secs(0.3)
		await _shot("me_9_cab_down.png")
		world.truck.seats[1] = 97 if world.players.has(97) else 0
		p.pitch = -0.1
		p.yaw -= 1.1
		await _secs(0.4)
		await _shot("me_a_mate.png")
		p.yaw += 1.1
		p.flip_view()
		_fp(false)
		world.hud.visible = false
		var t: Transform3D = world.truck.global_transform
		_shoot_cam(t * Vector3(-3.2, 2.6, -5.6), t * Vector3(-0.5, 1.9, -2.2), 40.0)
		await _secs(0.4)
		await _shot("me_b_outside.png")


## Somewhere near `at` with nothing within five metres of it.
func _open_ground(at: Vector3) -> Vector3:
	var space := (world as Node3D).get_world_3d().direct_space_state
	var q := PhysicsShapeQueryParameters3D.new()
	var box := BoxShape3D.new()
	box.size = Vector3(8.0, 1.6, 9.0)
	q.shape = box
	q.collision_mask = 1 | 2 | 16
	for r in range(6, 60, 3):
		for k in 12:
			var c := at + Vector3(cos(TAU * k / 12.0), 0, sin(TAU * k / 12.0)) * r
			var ray := PhysicsRayQueryParameters3D.create(Vector3(c.x, 6, c.z), Vector3(c.x, -1, c.z), 1)
			var hit := space.intersect_ray(ray)
			if hit.is_empty() or hit["position"].y > 0.3:
				continue
			c.y = hit["position"].y
			q.transform = Transform3D(Basis(), c + Vector3(0, 1.1, -1.5))
			if space.intersect_shape(q, 1).is_empty():
				return c
	return at


## PIVOT_LOOK=boom (with --freeroam): a parked car on fire, and then it goes up (boom_*.png; what it
## does to the houses, the people and the cars round it is printed). PIVOT_BOOM=n picks another car.
## What stands within `far` metres of a car's nose: [who, how far] (empty: a free road).
func _ahead(car: Node3D, far: float) -> Array:
	# (the middle, and both its corners)
	for x in [0.0, -0.85, 0.85]:
		var from: Vector3 = car.global_position + Vector3(0, 0.6, 0) + car.global_basis.x * x
		var q := PhysicsRayQueryParameters3D.create(from, from - car.global_basis.z * far, 1 | 2 | 16)
		q.exclude = [car.get_rid()]
		var hit := car.get_world_3d().direct_space_state.intersect_ray(q)
		if not hit.is_empty():
			return [str(hit["collider"]), snappedf(from.distance_to(hit["position"]), 0.1)]
	return []


## PIVOT_LOOK=fly (--freeroam): each kind in the air over the coast, from behind (the camera you
## fly it with), from beside it and out of the pilot's eyes. PIVOT_AIR=kind,kind.
func _look_fly() -> void:
	var want := OS.get_environment("PIVOT_AIR")
	var list: Array = Planes.KINDS.keys() if want == "" else Array(want.split(","))
	var views := OS.get_environment("PIVOT_VIEWS")
	if views == "":
		views = "chase,side,eyes"
	var p = world.local_player()
	for kind in list:
		var v = world.PlaneScript.new()
		v.configure(kind)
		v.setup(world, true)
		world.level_root.add_child(v)
		v.headlights(world.hour != "day")
		world.vehicles.append(v)
		var vi: int = world.vehicles.size() - 1
		world._event_all("seat", [p.peer_id, 0, vi])
		v.seats[0] = p.peer_id
		var low: bool = v.way != "wing" and v.way != "sea"
		v.place(Vector3(-430.0, 22.0 if low else 34.0, 260.0), -0.25)
		v.launch(-v.global_basis.z * (v.v_cruise if not low else v.v_cruise * 0.6))
		v.air_k = 1.0
		v._air_t = 1.0
		v.altitude = 34.0
		v.power = 0.7
		v.rig.rev = 0.9
		v.rig.set_gear(1.0 if v.rig.notes.has("folds") else 0.0)
		p.test_drive = Vector3({"balloon": 1.0, "ship": 0.4}.get(v.way, 0.0), 0.0, 0.0)
		p.test_lift = -0.4 if v.way == "heli" else 0.0
		p.test_yaw = 0.35
		p.yaw = v.global_rotation.y
		p.pitch = -0.1
		await _secs(1.2)
		for e in views.split(","):
			match e:
				"chase":
					_fp(true)
					if not p.chasing():
						p.flip_view()
					await _frames(30)
					await _shot("fly_%s_chase.png" % kind)
				"eyes":
					_fp(true)
					if p.chasing():
						p.flip_view()
					p.yaw = v.global_rotation.y
					p.pitch = -0.05
					await _frames(6)
					await _shot("fly_%s_eyes.png" % kind)
				"side":
					_fp(false)
					var l: float = maxf(float(v.rig.notes["l"]), float(v.rig.notes["roof"]))
					var b: Basis = Basis(Vector3.UP, v.global_rotation.y)
					_shoot_cam(v.global_position + b * Vector3(-l * 0.95, l * 0.28 + v.hull_c.y, -l * 0.75), v.global_position + Vector3(0, v.hull_c.y if v.way != "balloon" else 9.0, 0), 50.0)
					await _frames(2)
					await _shot("fly_%s_side.png" % kind)
		_hands_off(p)
		v.seats[0] = 0
		world._event_all("seat", [p.peer_id, -1, vi])
		await _frames(2)
		world.vehicles[vi] = null
		v.queue_free()


## PIVOT_LOOK=land: coming in to land at the airport (or PIVOT_FROM="x,y,z,yaw") with the hud on, S held; a picture
## every PIVOT_EVERY seconds.
## PIVOT_LOOK=reverse: every kind of plane, on the ground: S and it rolls back, W and it stops and goes again;
## in the air S never makes it go backwards.
func _look_reverse() -> void:
	var p = world.local_player()
	var kinds: Array = []
	for k: String in world.PlaneScript.Planes.KINDS:
		kinds.append(k)
	var part := int(OS.get_environment("PIVOT_PART"))
	kinds = kinds.filter(func(k: String) -> bool: return kinds.find(k) % 3 == part)
	for kind: String in kinds:
		var v = world.PlaneScript.new()
		v.configure(kind)
		v.setup(world, true)
		world.level_root.add_child(v)
		world.vehicles.append(v)
		var vi: int = world.vehicles.size() - 1
		v.place(YARD + Vector3(0, 0.1, 60.0), 0.0)
		if v.floats and not v.spec.get("lands", false):
			v.place(Vector3(20.0, -1.0, -680.0), 0.0)
		world._event_all("seat", [p.peer_id, 0, vi])
		v.seats[0] = p.peer_id
		await _ticks(60)
		var from: Vector3 = v.global_position
		var ahead: Vector3 = -v.global_basis.z
		p.test_drive = Vector3(-1.0, 0.0, 0.0)
		await _ticks(300)
		var back: float = (v.global_position - from).dot(ahead)
		var vb: float = v.linear_velocity.dot(ahead)
		p.test_drive = Vector3.ZERO
		await _ticks(200)
		var at2: Vector3 = v.global_position
		p.test_lift = 1.0
		await _ticks(150)
		var arrow: float = (v.global_position - at2).dot(ahead)
		p.test_lift = 0.0
		p.test_drive = Vector3(-1.0, 1.0, 0.0)
		var y0: float = v.global_rotation.y
		await _ticks(180)
		var round_ := rad_to_deg(wrapf(v.global_rotation.y - y0, -PI, PI))
		ahead = -v.global_basis.z
		p.test_drive = Vector3(1.0, 0.0, 0.0)
		await _ticks(240)
		var vf: float = v.linear_velocity.dot(-v.global_basis.z)
		var way: String = v.spec.get("way", "")
		_check("%s (%s) rolls back on the ground" % [kind, way], not (way in ["wing", "sea"]) or back < -12.0 and back > -40.0 and vf > 0.5 and arrow < -2.0, "back %.1f m, %.1f m/s, turned %.0f deg, then ahead %.1f m/s; arrow down %.1f m" % [back, vb, round_, vf, arrow])
		if way == "wing" or way == "sea":
			v.place(Vector3(-330.0, 120.0, -300.0), 0.0)
			v.launch(-v.global_basis.z * v.v_cruise)
			p.test_drive = Vector3(-1.0, 0.0, 0.0)
			var least := 99.0
			for i in 300:
				await get_tree().physics_frame
				least = minf(least, v.linear_velocity.dot(-v.global_basis.z))
			_check("%s doesn't go backwards in the air" % kind, least > 0.0, "slowest %.1f m/s" % least)
		_hands_off(p)
		world._event_all("seat", [p.peer_id, -1, vi])
		v.place(Vector3(-360.0 + 30.0 * (vi % 12), 0.5, -900.0 - 30.0 * (vi / 12)), 0.0)       # (out of the way)
		v.freeze = true
	print("REVERSE done")


func _look_land() -> void:
	var p = world.local_player()
	var kind := OS.get_environment("PIVOT_AIR")
	var v = world.PlaneScript.new()
	v.configure(kind if kind != "" else "air_light")
	v.setup(world, true)
	world.level_root.add_child(v)
	world.vehicles.append(v)
	var vi: int = world.vehicles.size() - 1
	world._event_all("seat", [p.peer_id, 0, vi])
	v.seats[0] = p.peer_id
	var from := OS.get_environment("PIVOT_FROM").split_floats(",") if OS.has_environment("PIVOT_FROM") else PackedFloat64Array([-300.0, 62.0, 640.0, 0.1])
	v.place(Vector3(from[0], from[1], from[2]), from[3])
	v.launch(-v.global_basis.z * v.v_cruise * 0.9)
	_fp(true)
	world.hud.visible = true
	var every := float(OS.get_environment("PIVOT_EVERY")) if OS.has_environment("PIVOT_EVERY") else 2.5
	var most := int(OS.get_environment("PIVOT_N")) if OS.has_environment("PIVOT_N") else 9
	for i in most:
		var t := 0.0
		while t < every:
			var d: float = v.global_position.x + 330.0
			var yaw := wrapf(v.global_rotation.y - clampf(d * 0.012, -0.5, 0.5), -PI, PI)
			p.test_drive = Vector3(-1.0, 0.0, 0.0)
			p.test_yaw = clampf(yaw * 2.5, -1.0, 1.0) if absf(yaw) > 0.03 else 0.0
			_blind(_quick)
			await get_tree().physics_frame
			await get_tree().physics_frame
			t += 2.0 / 60.0
		print("LAND %d at %s speed %.1f vy %.1f alt %.1f spot %s" % [i, v.global_position.round(), v.speed, v.linear_velocity.y, v.altitude, str(v.landing_spot())])
		await _snap("land_%02d.png" % i)
	_hands_off(p)


## PIVOT_LOOK=storeys: the floors above the ground floor. Headless: every storey of some buildings of every
## style is opened, furnished and shut, with what that takes and what's odd about it; then a wall, a floor and
## a roof are cut. On a screen: pictures of PIVOT_STYLES=glass,classic,... shut, open, with a hole in a wall
## and with one in the roof.
func _look_storeys() -> void:
	const Storeys := preload("res://scripts/storeys.gd")
	world.hud.visible = false
	world.local_player().visible = false
	var sh = world.shells
	sh.set_process(false)
	sh.set_physics_process(false)
	await _frames(3)
	var by := {}
	for i in Shells.bs.size():
		var b: Dictionary = Shells.bs[i]
		if not b.has("F") or not b.has("spans") or (b["spans"] as Array).is_empty():
			continue
		var key := _style_of(b)
		if not by.has(key):
			by[key] = []
		by[key].append(i)
	var only := OS.get_environment("PIVOT_STYLES").split(",", false)
	var each := int(OS.get_environment("PIVOT_N")) if OS.has_environment("PIVOT_N") else 2
	if not only.is_empty():
		for key: String in by.keys():
			if not Array(only).any(func(o: String) -> bool: return key == o or key.begins_with(o + "_")):
				by.erase(key)
	if DisplayServer.get_name() != "headless":
		await _storey_pictures(by, each)
		return
	var bad := 0
	for key: String in by:
		for i: int in (by[key] as Array).slice(0, each):
			var b: Dictionary = Shells.bs[i]
			var spans: Array = b["spans"]
			print("STOREYS %s #%d  %.1f x %.1f, h %.1f, ring %.1f, floors %s, %d pieces, %s" % [key, i, b["w"], b["d"], b["h"], b["ring"],
				", ".join(spans.map(func(q: Array) -> String: return "%.1f-%.1f" % [q[0], q[1]])), b["high"].size(),
				" ".join((b["high"] as Array).reduce(func(d: Dictionary, e: Dictionary) -> Dictionary:
					d[e["role"]] = d.get(e["role"], 0) + 1
					return d, {}).keys())])
			var high := _roof_heights(b)
			for s in range(1, spans.size() + 1):
				var n := i + s * Shells.STOREY
				var t0 := Time.get_ticks_usec()
				var up = sh.open(n)
				var t1 := Time.get_ticks_usec()
				if up == null:
					print("  %d: didn't open" % s)
					bad += 1
					continue
				up.furnish()
				var worst := 0.0
				var t2 := Time.get_ticks_usec()
				while not up.todo.is_empty():
					var a := Time.get_ticks_usec()
					up.furnish_some()
					worst = maxf(worst, (Time.get_ticks_usec() - a) / 1000.0)
				var e: Dictionary = up.b
				var odd := ""
				for g in e["gaps"]:
					if g["y1"] - g["y0"] < 0.7:
						odd += " window %.2f..%.2f" % [g["y0"], g["y1"]]
				if e["walls"].is_empty() and not e.has("attic"):
					odd += " no walls"
				if up.floor_k < 0 or up.ceil_k < 0 and not e.has("attic") or e.has("attic") and up.slopes.size() < 2:
					odd += " no decks"
				if odd != "":
					bad += 1
				print("  %d: %.1f ms, rooms %s %.1f ms (worst %.1f), %d windows, %d trims, %d bits, %d walls, %d on top %s%s" % [s, (t1 - t0) / 1000.0,
					",".join((e["plan"]["rooms"] as Array).map(func(r: Dictionary) -> String: return r["theme"])), (Time.get_ticks_usec() - t2) / 1000.0, worst,
					up.fits.size(), up.trims.size(), e["bits"].size(), up.slabs.size(), up.over.size(), "top" if e["top"] else "", " ODD:" + odd if odd != "" else ""])
				await _frames(1)
			# one stands on it as before
			await _frames(2)
			var now := _roof_heights(b)
			var off := 0.0
			for k in now.size():
				off = maxf(off, absf(now[k] - high[k]))
			print("  its roof: shut %s, open %s" % [str(high), str(now)])
			if off > 0.5:
				print("  FAIL: the open roof isn't where the shut one is")
				bad += 1
			# holes: in its front on the first floor up, in the floor of the one above, in the roof
			var F: Transform3D = b["F"]
			var hi: Array = spans[spans.size() - 1]
			var mid: Vector2 = (hi[2] as Rect2).get_center()
			sh.blast(F * Vector3(0.6, float(spans[0][0]) + 1.4, 0.0), 1.6, 6.0, i + Shells.STOREY, true)
			await _frames(2)
			sh.blast(F * Vector3(mid.x + 0.4, float(hi[1]) + 0.2, mid.y), 1.7, 6.0, i)
			await _frames(2)
			var cuts: Array = []
			for s in range(0, spans.size() + 1):
				var e := Shells.house(i + s * Shells.STOREY)
				cuts.append("%d: %s" % [s, str(e["cuts"].keys())])
			print("  cuts: ", ", ".join(cuts), "   open ", sh.opened.size())
			var got := Shells.house(i + spans.size() * Shells.STOREY)
			if (got["cuts"] as Dictionary).is_empty():
				print("  FAIL: no hole in the roof")
				bad += 1
			# a hole in one floor's ceiling has to be one in the next one's floor
			var plain: int = maxi((b["levels"] as Array).size(), 1) - (0 if b.has("roof") else 1)
			for s in range(0 if b.has("roof") else 1, plain):
				var lower = sh.opened.get(i + s * Shells.STOREY)
				var upper = sh.opened.get(i + (s + 1) * Shells.STOREY)
				var a: Array = lower.b["cuts"].get(lower.ceil_k, []) if lower != null else []
				var c: Array = upper.b["cuts"].get(upper.floor_k, []) if upper != null else []
				if a.size() != c.size():
					print("  FAIL: %d holes in the ceiling of %d, %d in the floor above" % [a.size(), s, c.size()])
					bad += 1
			var rect: Rect2 = b["rect"]
			print("  colliders of the shut part: ", _boxes_of(b["body"]), "  ", rect.size)
			for n in sh.opened.keys():
				sh.shut(n)
			await _frames(1)
			print("  shut again: ", _boxes_of(b["body"]), " rest ", b.has("rest"))
	print("STOREYS done, %d bad" % bad)


## How high up one would stand on building `b`, at a few places.
func _roof_heights(b: Dictionary) -> Array:
	var space := (world as Node3D).get_world_3d().direct_space_state
	var out: Array = []
	for x in [-0.38, -0.05, 0.3]:
		for z in [0.16, 0.45, 0.8]:
			var p: Vector3 = (b["F"] as Transform3D) * Vector3(float(b["w"]) * x, 80.0, float(b["d"]) * z)
			var hit := space.intersect_ray(PhysicsRayQueryParameters3D.create(p, Vector3(p.x, -1.0, p.z), 1 | 16))
			out.append(snappedf(hit["position"].y, 0.01) if not hit.is_empty() else -1.0)
	return out


func _style_of(b: Dictionary) -> String:
	if b.has("roof"):
		return "house_%s_%s%s" % [b["roof"]["kind"], b["roof"]["plan"], "_snow" if b["roof"]["snow"] > 0.0 else ""]
	return b.get("landmark", b.get("interior", b.get("style", "") if b.get("style", "") != "" else "classic"))


func _boxes_of(body: Node) -> String:
	var out: Array = []
	for o in body.get_children():
		if o is CollisionShape3D and not o.disabled:
			if o.shape is BoxShape3D:
				out.append("%.2f..%.2f" % [o.global_position.y - o.shape.size.y * 0.5, o.global_position.y + o.shape.size.y * 0.5])
			else:
				out.append(o.shape.get_class().trim_suffix("Shape3D"))
	return str(out)


func _storey_pictures(by: Dictionary, each: int) -> void:
	var sh = world.shells
	var what := OS.get_environment("PIVOT_WHAT").split(",", false)
	if what.is_empty():
		what = PackedStringArray(["shut", "open", "hole", "roof"])
	_blind(true)
	for key: String in by:
		for i: int in (by[key] as Array).slice(0, each):
			var b: Dictionary = Shells.bs[i]
			var F: Transform3D = b["F"]
			var spans: Array = b["spans"]
			var s := clampi(int(OS.get_environment("PIVOT_STOREY")) if OS.has_environment("PIVOT_STOREY") else 2, 1, spans.size())
			var top: Array = spans[spans.size() - 1]
			var y: float = spans[s - 1][0] + 1.5
			var from := F * Vector3(4.5, y + 1.6, -11.0)
			var to := F * Vector3(0.5, y + 0.2, 0.0)
			var over := F * Vector3(float(b["w"]) * 0.5 + 5.0, float(top[1]) + 9.0, -6.0)
			var mid := F * Vector3(0.0, float(top[1]), float(b["d"]) * 0.45)
			if b.has("roof"):
				y = float(top[0]) + float(b["roof"]["rise"]) * 0.45
				from = F * Vector3(5.5, float(top[1]) + 0.8, -8.0)
				to = F * Vector3(0.0, float(top[0]) + 0.1, 2.0)
				over = F * Vector3(-7.5, float(top[1]) + 2.6, -3.0)
				mid = F * Vector3(0.0, float(top[0]) + 0.4, 3.0)
			_put(world.local_player(), F * Vector3(0, 0.2, -14.0), null)
			var no := 0
			for w in what:
				match w:
					"shut":
						pass
					"open", "openroof":
						var up = sh.open(i + (s if w == "open" else spans.size()) * Shells.STOREY)
						up.furnish()
						while not up.furnish_some():
							pass
					"openall":
						for q in spans.size() + 1:
							var up = sh.open(i + q * Shells.STOREY)
							up.furnish()
							while not up.furnish_some():
								pass
					"hole":
						sh.set_process(true)
						if b.has("roof"):
							sh.blast(F * Vector3(0.8, y, 0.9), 1.5, 7.0, i)
						else:
							sh.blast(F * Vector3(0.6, y, -0.2), 2.3, 7.0, i, false)
					"roof":
						sh.blast(F * Vector3((top[2] as Rect2).get_center().x + 0.4, float(top[1]) + 0.3, (top[2] as Rect2).get_center().y), 2.4, 7.0, i)
				sh.set_process(true)
				await _frames(4 if w in ["shut", "open", "openroof", "openall", "attic"] else 75)
				_blind(true)
				for n in sh.opened:
					sh.opened[n].wear()
				await _frames(3)
				_blind(true)
				if w == "attic":
					# (from inside, under the ridge)
					var A: Dictionary = Shells.house(i + spans.size() * Shells.STOREY)
					var G: Transform3D = A["F"]
					var side: bool = b["roof"]["kind"] == "gx"
					_shoot_cam(G * (Vector3(3.6, 1.7, 3.5) if side else Vector3(0.1, 1.7, 0.5)), G * (Vector3(-3.0, 0.5, 3.3) if side else Vector3(0.0, 0.5, 6.5)), 78.0)
				elif w in ["roof", "openroof"]:
					_shoot_cam(over, mid, 62.0)
				else:
					_shoot_cam(from, to, 62.0)
				await _snap("st_%s_%d_%d_%s.png" % [key, i, no, w])
				print("PICTURE st_%s_%d_%d_%s storey %d of %d" % [key, i, no, w, s, spans.size()])
				no += 1
			for n in sh.opened.keys():
				if n & 4095 == i:
					sh.shut(n)
			await _frames(1)
			_blind(true)


## PIVOT_LOOK=into: an aircraft flown into the upper floors of a building. PIVOT_STYLES=glass,classic,roof:deco,...
## (roof: comes down onto the roof), PIVOT_AIR=air_light,air_liner,..., PIVOT_H=how high up (0..1).
func _look_into() -> void:
	world.hud.visible = false
	var p = world.local_player()
	var sh = world.shells
	var drawn := DisplayServer.get_name() != "headless"
	var airs := OS.get_environment("PIVOT_AIR").split(",", false)
	if airs.is_empty():
		airs = PackedStringArray(["air_light"])
	var up := float(OS.get_environment("PIVOT_H")) if OS.has_environment("PIVOT_H") else 0.6
	var times := OS.get_environment("PIVOT_TIMES").split_floats(",", false) if OS.has_environment("PIVOT_TIMES") else PackedFloat64Array([-0.05, 0.12, 0.35, 0.9, 2.2, 6.0])
	await _frames(3)
	var space := (world as Node3D).get_world_3d().direct_space_state
	var used := {}
	for spec in OS.get_environment("PIVOT_STYLES").split(",", false):
		for air in airs:
			var dive := spec.begins_with("roof:")
			var want := spec.trim_prefix("roof:")
			var v = world.PlaneScript.new()
			v.configure(air)
			v.setup(world, true)
			world.level_root.add_child(v)
			world.vehicles.append(v)
			var vi: int = world.vehicles.size() - 1
			var speed: float = (v.v_fly * 1.35 if v.way in ["wing", "sea"] else 14.0) * (float(OS.get_environment("PIVOT_SPEED")) if OS.has_environment("PIVOT_SPEED") else 1.0)
			# a building of that style with nothing in front of it, up there
			var pick := -1
			var y := 0.0
			for i in Shells.bs.size():
				var b: Dictionary = Shells.bs[i]
				if used.has(i) or not b.has("F") or not b.has("roof") and (b["levels"] as Array).size() < 3:
					continue
				var key := _style_of(b)
				if key != want and not key.begins_with(want + "_"):
					continue
				y = lerpf(b["ring"], b["h"], up)
				if b.has("roof"):
					y = float(b["h"]) + float(b["roof"]["rise"]) * up
				var F: Transform3D = b["F"]
				var free := true
				for x in [-6.0, 0.0, 6.0]:
					var q := PhysicsRayQueryParameters3D.create(F * Vector3(x, y, -1.5), F * Vector3(x, y + (0.0 if not dive else 0.0), -75.0), 1)
					free = free and space.intersect_ray(q).is_empty()
				if free or dive:
					pick = i
					break
			if pick < 0:
				print("INTO %s: there's none that's free in front" % want)
				continue
			used[pick] = true
			var b: Dictionary = Shells.bs[pick]
			var F: Transform3D = b["F"]
			world._event_all("seat", [p.peer_id, 0, vi])
			v.seats[0] = p.peer_id
			var at := F * Vector3(0.7, y - v.hull_c.y, -speed * 1.6)
			var face := _yaw_to(at, F * Vector3(0.7, y, 0))
			var high: float = b["h"] if not b.has("roof") else float(b["h"]) + float(b["roof"]["rise"]) * 0.7
			# (a house has trees in front of it: over those, then, and down)
			var steep := deg_to_rad(45.0 if dive else 32.0 if b.has("roof") else 0.0)
			var line := F.basis * Vector3(0.0, -sin(steep), cos(steep))
			if steep > 0.0:
				var aim := F * (Vector3(0.5, high, float(b["d"]) * 0.45) if dive else Vector3(0.7, y, 1.0))
				at = aim - line * speed * 1.6 - Vector3(0, v.hull_c.y, 0)
			v.place(at, face)
			if steep > 0.0:
				v.global_basis = v.global_basis * Basis(Vector3.RIGHT, -steep)
				v.reset_physics_interpolation()
			var held: Basis = v.global_basis
			v.launch(-v.global_basis.z * speed)
			print("INTO %s #%d with %s (%.0f kg, tough %.1f) at %.1f of %.1f m, %.1f m/s" % [want, pick, air, v.mass, v.tough, y, b["h"], speed])
			var t0 := -1.0
			var t := 0.0
			var next := 0
			var told := {}
			var was := -1
			if drawn:
				_blind(true)
			while t < 12.0 and next < times.size():
				if t0 < 0.0:
					p.test_drive = Vector3(0.0, 0.0, 0.0)
					p.test_lift = -0.8 if dive else 0.0
					if steep > 0.0 and t < 1.6 - v.hull_e.z / speed - 0.1:
						# (on rails till just before)
						v.global_basis = held
						v.linear_velocity = line * speed
						v.angular_velocity = Vector3.ZERO
				await get_tree().physics_frame
				t += 1.0 / 60.0
				var where: Vector3 = F.affine_inverse() * (v.global_transform * v.hull_c)
				var nose: float = where.z + v.hull_e.z if not dive else where.y - v.hull_e.z * 0.7
				if t0 < 0.0 and (nose > times[0] * -speed * -1.0 if not dive else nose < high - times[0] * speed * 0.7):
					t0 = t + (times[0] * -1.0)
				if t0 < 0.0:
					continue
				var holes := 0
				for n in sh.opened:
					if n & 4095 == pick:
						for k in sh.opened[n].b["cuts"]:
							holes += (sh.opened[n].b["cuts"][k] as Array).size()
				if int((t - t0) * 10.0) != was and t - t0 < 1.6:
					was = int((t - t0) * 10.0)
					print("  %+5.2f s  %5.1f m/s  %5.1f m in, y %5.1f   %d holes, %d floors open%s%s" % [t - t0, v.linear_velocity.length(), where.z + v.hull_e.z, v.global_position.y, holes, sh.opened.size(), "  BURNT" if v.burnt else "", "  thrown out" if v.seats[0] == 0 or v.seats[0] == null else ""])
				if t - t0 >= times[next]:
					if drawn:
						var side := 1.0
						var from := F * Vector3(15.0 * side, y + 5.0, -19.0)
						if dive:
							from = F * Vector3(float(b["w"]) * 0.5 + 9.0, high + 11.0, -12.0)
						elif b.has("roof"):
							from = F * Vector3(9.0, y + 4.0, -12.0)
						_shoot_cam(from, F * Vector3(0.0, y if not dive else high, 1.0 if not dive else float(b["d"]) * 0.4), 60.0)
						p.visible = false
						await _snap("into_%s_%s_%d.png" % [want, air, next])
						_blind(true)
					next += 1
			var list: Array = []
			for n in sh.opened:
				if n & 4095 == pick:
					var cuts: Dictionary = sh.opened[n].b["cuts"]
					list.append("%d: %s" % [n >> 12, ", ".join(cuts.keys().map(func(k: int) -> String:
						var a := 0.0
						for poly in cuts[k]:
							a += absf(Shells.Slab.area_of(poly))
						return "%d (%.1f m2)" % [k, a]))])
			print("  after %.1f s: at %s, %.1f m/s, burnt %s, out of its seat %s; floor by floor: %s; lost %s" % [t - t0, v.global_position.round(), v.linear_velocity.length(), v.burnt, v.seats[0] != p.peer_id, "; ".join(list),
				str(sh.opened[pick + ((b["spans"] as Array).size()) * Shells.STOREY].b["lost"].keys().filter(func(k) -> bool: return str(k).begins_with("o"))) if sh.opened.has(pick + ((b["spans"] as Array).size()) * Shells.STOREY) else "-"])
			_hands_off(p)
			await _frames(30)



## PIVOT_LOOK=who: who's within 20 m of PIVOT_AT="x,y,z;..." and what they're doing, twice.
func _look_who() -> void:
	for spec in OS.get_environment("PIVOT_AT").split(";", false):
		var v := spec.split_floats(",")
		var at := Vector3(v[0], v[1], v[2])
		_put(world.local_player(), at, null)
		_shoot_cam(at, at + Vector3(0, 0, -5), 65.0)
		for round_ in 2:
			await _secs(0.4 if round_ == 0 else 3.0)
			for p in world.anchors["people"]._near(at, 20.0):
				print("WHO %d %s at %.2v pose %s doing %s mood %s %.1f lift %.2f hold '%s' chair %s" % [p.id, p.kind, p.at, p.pose, p.node.doing, p.mood, p.mood_t, p.lift, p.node.hold, p.chair])
			print("WHO --")


## PIVOT_LOOK=ski: skiers on their way down, skaters on their rounds (PIVOT_WHO=numbers, 100+ skaters).
func _look_ski() -> void:
	world.hud.visible = false
	world.local_player().visible = false
	var sk = world.anchors["skiers"]
	var k := 0
	for w in OS.get_environment("PIVOT_WHO").split(","):
		var i := int(w)
		var s = sk.skaters[i - 100] if i >= 100 else sk.skiers[i]
		if i < 100:
			var secs: float = float(sk.ways[s.way][5]) / s.pace
			var round_ := secs + 75.0
			world.time = round_ * (2.0 - s.off) + secs * (0.35 + 0.11 * k)
			_put(world.local_player(), Vector3(830, 60, -760), null)
			_shoot_cam(Vector3(830, 60, -760), Vector3(800, 60, -800), 65.0)
		else:
			_shoot_cam(s.rows[1] + Vector3(0, 3, 8), s.rows[1], 65.0)
		await _frames(8)
		var t: Transform3D = s.node.transform
		var f := -t.basis.z
		_shoot_cam(t.origin + f * 4.6 + t.basis.x * (2.6 if k % 2 == 0 else -2.6) + Vector3(0, 1.7, 0), t.origin + Vector3(0, 0.8, 0), 60.0)
		await _frames(3)
		await _shot("ski_%02d.png" % k)
		k += 1


## PIVOT_LOOK=lift (--freeroam): somebody walks into a cabin at the bottom, rides to the top and walks
## out; then a pylon's knocked down with them on the way. On a screen: pictures from inside instead,
## PIVOT_TIMES=seconds after getting in.
## PIVOT_LOOK=rides: sits down in every ride of the park and goes once round. With a screen: pictures from
## the seats, PIVOT_SEAT="coaster:1@30,44[/yaw,pitch];tower:0@35" (which seat, when on the shared clock).
func _look_rides() -> void:
	var p = world.local_player()
	var pk = world.anchors["park"]
	if DisplayServer.get_name() != "headless":
		var n := 0
		_fp(true)
		for e in OS.get_environment("PIVOT_SEAT").split(";", false):
			var a := e.split("@")
			var w := a[0].split(":")
			var b := a[1].split("/")
			var s = pk._of[w[0]][int(w[1])]
			if p.seat >= 0:
				world.leave_ride(p.peer_id)
				await get_tree().physics_frame
			for r in pk.riders:
				if r[1] == s:
					(r[0] as Node3D).visible = false
			world._event_all("seat", [p.peer_id, 1, world._index_of(s)])
			for t in b[0].split_floats(","):
				world.time = t - 0.12
				for q in 8:
					await get_tree().physics_frame
				p.yaw = 0.0
				p.pitch = 0.0
				if b.size() > 1:
					p.yaw = b[1].split_floats(",")[0]
					p.pitch = b[1].split_floats(",")[1]
				p._settle = 0.0
				await _frames(3)
				await _shot("ride_%02d_%s.png" % [n, w[0]])
				n += 1
		return
	var only := OS.get_environment("PIVOT_RIDE")
	for ride: String in ["carousel", "tower", "swings", "ship", "wheel", "coaster"]:
		if only != "" and not only.split(",").has(ride):
			continue
		var s = null
		for tries in 60 * 130:
			await get_tree().physics_frame
			for e in pk._of[ride]:
				if e.vacant() and (ride != "ship" or e.position.x < -0.5):
					s = e
			if s != null:
				break
		_check("%s: stands, with a free seat" % ride, s != null, "at %.0f s" % world.time)
		if s == null:
			continue
		_put(p, s.way_out() + Vector3(0, 0.1, 0), null)
		await _secs(0.5)
		var pr: String = p.near_truck_prompt()
		var stood: Vector3 = p.global_position
		p.test_interact = true
		await _secs(0.2)
		_check("%s: one can sit down" % ride, p.seat == 1 and p.vehicle != null and p.vehicle.ride == ride, "prompt '%s', stood at %s" % [pr, stood])
		if p.seat != 1:
			continue
		s = p.vehicle
		var off := 0.0
		var top := 0.0
		var high := 0.0
		var low := 999.0
		var felt := 0.0
		var a := Vector3.INF
		var va := Vector3.INF
		var t0: float = world.time
		var left := false
		for i in 60 * 140:
			await get_tree().physics_frame
			var q: Vector3 = s.seat_transform(1).origin
			off = maxf(off, (p.global_position + Vector3(0, p.EYE, 0)).distance_to(q))
			high = maxf(high, q.y)
			low = minf(low, q.y)
			if a != Vector3.INF:
				var v := (q - a) * 60.0
				top = maxf(top, v.length())
				if va != Vector3.INF:
					felt = maxf(felt, ((v - va) * 60.0 + Vector3(0, 9.81, 0)).length() / 9.81)
				va = v
			a = q
			left = left or not s.open
			if left and s.open:
				break
		_check("%s: once round" % ride, left and s.open and off < 0.02, "%.0f s, %.1f m/s at most, %.1f … %.1f m high, %.1f g at worst, eyes off the seat by %.3f m" % [world.time - t0, top, low, high, felt, off])
		p.test_interact = true
		await _secs(1.2)
		_check("%s: off again, on one's feet" % ride, p.seat < 0 and p.is_on_floor(), "at %s" % p.global_position)
	if only != "" and not only.split(",").has("jump"):
		return
	# and off it at full speed
	var s = null
	for e in pk._of["coaster"]:
		if int(e.seats[1]) == 0:
			s = e
	world.time = (pk._round + pk.WAITS) * 3.0 + pk.WAITS + 26.0
	await _secs(0.3)
	world._event_all("seat", [p.peer_id, 1, world._index_of(s)])
	for i in 60 * 80:
		await get_tree().physics_frame
		if s.speed > 24.0:
			break
	var v0: float = s.vel.length()
	p.test_interact = true
	await _secs(0.1)
	var v1: float = p.velocity.length()
	await _secs(9.0)
	_check("coaster: jumping off at full speed", p.seat < 0 and v1 > 12.0 and p.is_on_floor() and p.global_position.y > -1.0, "%.0f m/s, thrown with %.0f, lies at %s" % [v0, v1, p.global_position])


## The trains to the islands: nothing stands in their way, one can walk in in town and out on the island, and drive one.
## What one sees from every train's cab, and where one is after getting up (pictures).
func _look_trains() -> void:
	var p = world.local_player()
	var r = world.anchors["trains"]
	_blind(true)
	_fp(true)
	var todo: Array = r.trains.duplicate()
	todo.append_array(world.vehicles.filter(func(v) -> bool: return v != null and v.kind == "train"))
	for t in todo:
		var own: bool = t is Node3D
		var called: String = "express" if own else t.line
		if OS.get_environment("PIVOT_LINE") != "" and not OS.get_environment("PIVOT_LINE").contains(called):
			continue
		for cab in 1 if own else t.pilots.size():
			var v = t if own else t.pilots[cab]
			if own:
				_put(p, v.door_position(0) + Vector3(0, 0.1, 0), null)
			else:
				world.time = 4000.0 + fposmod(-(4000.0 + t.shift), t.round) + 6.0
				await _ticks(3)
				_put(p, v.body.transform * (v.aisle + Vector3(0, 0.1, 0)), null)
			await _ticks(12)
			p.test_interact = true
			await _ticks(8)
			p.test_look_at = null
			p.yaw = 0.0
			p.pitch = 0.0
			var tag: String = "%s%d" % [called, cab]
			await _ticks(10)
			await _snap(tag + "_0.png")
			p.test_drive = Vector3(1, 0, 0)
			await _ticks(60 * (9 if cab == 0 else 2))
			await _snap(tag + "_1.png")
			p.flip_view()
			await _ticks(90)
			await _snap(tag + "_4.png")
			p.flip_view()
			await _ticks(3)
			p.yaw = 0.7
			p.pitch = -0.25
			await _ticks(4)
			await _snap(tag + "_2.png")
			p.yaw = 0.0
			p.pitch = 0.0
			p.test_drive = Vector3(0, 0, 1)
			await _ticks(60 * 6)
			p.test_drive = Vector3.ZERO
			p.test_interact = true
			await _ticks(40)
			await _snap(tag + "_3.png")
			print("TRAINS %s: out at %s, seat %d" % [tag, p.global_position, p.seat])
	print("TRAINS done")


func _look_rails() -> void:
	var p = world.local_player()
	var r = world.anchors["trains"]
	var Rails = load("res://scripts/rails.gd")
	var only := OS.get_environment("PIVOT_LINE")
	var space: PhysicsDirectSpaceState3D = p.get_world_3d().direct_space_state
	await _ticks(3)
	for t in r.trains:
		print("RAILS %s: %.0f m, %.0f s out, %.0f s round, top %.1f m/s" % [t.line, t.hi - t.lo, t.trip, t.round, float(t.spec["top"])])
	var box := BoxShape3D.new()
	box.size = Vector3(2.96, 3.3, 3.2)
	var q := PhysicsShapeQueryParameters3D.new()
	q.shape = box
	q.collision_mask = 1 | 2 | 16
	var not_us: Array[RID] = []
	for c in r.cars:
		not_us.append((c[0] as PhysicsBody3D).get_rid())
	q.exclude = not_us
	for t in r.trains:
		if only != "" and only != t.line:
			continue
		var bad := {}
		var x: float = t.lo - t.long
		while x < t.hi:
			var a: Array = Rails.at(t.line, x)
			var b: Array = Rails.at(t.line, x + 1.0)
			var dir := ((b[0] as Vector3) - (a[0] as Vector3)).normalized()
			q.transform = Transform3D(Basis.looking_at(dir), (a[0] as Vector3) + Vector3(0, 0.32 + 0.75 + 1.65, 0))
			for h in space.intersect_shape(q, 8):
				var n: String = "%s/%s" % [h["collider"].get_parent().name, h["collider"].name]
				if not bad.has(n):
					bad[n] = [x, a[0]]
			x += 2.5
		for n in bad:
			print("   in the way of %s: %s at %.0f m %s" % [t.line, n, bad[n][0], bad[n][1]])
		_check("%s: the line is clear" % t.line, bad.is_empty(), "%d things" % bad.size())
	for t in r.trains:
		if only != "" and only != t.line:
			continue
		# it's just come in in town
		world.time = 4000.0 + fposmod(-(4000.0 + t.shift), t.round) + 2.5
		await _ticks(2)
		var i: int = t.first + (1 if t.line in ["volcano", "cove"] else 0)
		var car: Node3D = r.cars[i][0]
		var side: float = t.spec["side"][0] * t.ways[i - t.first]
		var z := 0.0
		for e in r.CarModel.book_of(t.spec["cars"][i - t.first][0]).notes["doors"]:
			if float(e[0]) == side:
				z = e[1]
		_put(p, car.transform * Vector3(side * 2.4, 1.3, z), null)
		await _ticks(20)
		var before: Vector3 = p.global_position
		var go := func(to: Vector3, most: int) -> void:
			for k in most:
				var d: Vector3 = car.transform * to - p.global_position
				d.y = 0.0
				if d.length() < 0.2:
					break
				p.yaw = atan2(-d.x, -d.z)
				p.test_move = Vector2(0, -1)
				await get_tree().physics_frame
			p.test_move = Vector2.ZERO
		await go.call(Vector3(0.0, 1.2, z), 120)
		await _ticks(20)
		var rel: Vector3 = car.transform.affine_inverse() * p.global_position
		_check("%s: one can walk in from the platform" % t.line, absf(rel.x) < 0.6 and absf(rel.z - z) < 0.6 and rel.y > 1.1 and rel.y < 1.35, "from %.2f up, now at %s" % [before.y, rel])
		var worst := 0.0
		var most := 0.0
		var side2: float = t.spec["side"][1] * t.ways[i - t.first]
		var n := 0
		while n < 60 * 200:
			await get_tree().physics_frame
			n += 1
			most = maxf(most, absf(t.v))
			var now: Vector3 = car.transform.affine_inverse() * p.global_position
			worst = maxf(worst, (now - rel).length())
			if t.at == 2 and t.open > 0.95:
				break
		_check("%s: it takes you along to the island" % t.line, t.at == 2 and worst < 0.4, "%.0f s, %.1f m/s at most, slipped %.2f m" % [n / 60.0, most, worst])
		await go.call(Vector3(side2 * 2.7, 1.2, z), 160)
		await _ticks(30)
		rel = car.transform.affine_inverse() * p.global_position
		_check("%s: out on the platform there" % t.line, rel.x * side2 > 2.0 and p.is_on_floor() and p.global_position.y > 1.2, "%s, at %s" % [rel, p.global_position])
	if only == "" or only == "palm":
		# into the driver's seat
		var t = r.trains[0]
		world.time = 8000.0 + fposmod(-(8000.0 + t.shift), t.round) + 3.0
		await _ticks(3)
		var s = t.pilots[0]
		var car: Node3D = s.body
		_put(p, car.transform * (s.aisle + Vector3(0, 0.1, 0)), null)
		await _ticks(10)
		p.test_interact = true
		await _ticks(6)
		_check("one can sit down in the driver's seat", p.vehicle == s and p.seat == 0, "%s, seat %d, %s" % [p.vehicle, p.seat, p.near_truck_prompt()])
		p.test_drive = Vector3(1, 0, 0)
		await _secs(14.0)
		var v0: float = t.v
		_check("and drive it", t.s > t.lo + 20.0 and v0 > 6.0 and t.open == 0.0, "%.0f m along, %.1f m/s" % [t.s - t.lo, v0])
		p.test_drive = Vector3(0, 0, 1)
		await _secs(6.0)
		_check("it brakes", absf(t.v) < 0.1, "%.1f m/s" % t.v)
		p.test_drive = Vector3(-1, 0, 0)
		await _secs(3.0)
		p.test_drive = Vector3.ZERO
		_check("and goes back", t.v < -1.0, "%.1f m/s" % t.v)
		await _secs(4.0)
		p.test_interact = true
		await _ticks(4)
		_check("up again while it's going, and still aboard", p.vehicle == null and r.carry(p.global_position + Vector3(0, 0.3, 0)) != null, "%.1f m/s, %s" % [t.v, car.transform.affine_inverse() * p.global_position])
		# along the train to its doors: the handle
		await _walk_in(p, car, [Vector3(0.0, 1.2, -5.6), Vector3(0.0, 1.2, -3.55), Vector3(0.8, 1.2, -3.55)])
		await _ticks(12)
		_check("the handle's in front of them", p.near_truck_prompt() == "handle", "%s at %s" % [p.near_truck_prompt(), car.transform.affine_inverse() * p.global_position])
		p.test_interact = true
		await _secs(7.0)
		_check("that stops it, and opens the doors", absf(t.v) < 0.05 and t.open > 0.8, "%.1f m/s, open %.2f, station %d" % [t.v, t.open, t.at])
		await _walk_in(p, car, [Vector3(2.6, 1.2, -3.55)])
		await _secs(1.5)
		_check("and one's out of it", r.carry(p.global_position + Vector3(0, 0.3, 0)) == null, "at %s" % p.global_position)
		var n := 0
		while n < 60 * 90 and t.mode != 0:
			await get_tree().physics_frame
			n += 1
		_check("it finds its way back into the timetable", t.mode == 0, "after %.0f s, at %.0f m, station %d" % [n / 60.0, t.s, t.at])
		await _secs(4.0)
		_check("and opens its doors", t.open > 0.9 and t.at != 0, "%.2f" % t.open)


## On foot in something that moves, from one spot in it to the next.
func _walk_in(p, car: Node3D, spots: Array) -> void:
	for to: Vector3 in spots:
		for k in 200:
			var d: Vector3 = car.transform * to - p.global_position
			d.y = 0.0
			if d.length() < 0.2:
				break
			p.yaw = atan2(-d.x, -d.z)
			p.test_move = Vector2(0, -1)
			await get_tree().physics_frame
		p.test_move = Vector2.ZERO


## Out of every cab there is, standing in a station and out on the line: one's beside it, on something, and can walk away.
func _look_cabout() -> void:
	var p = world.local_player()
	var r = world.anchors["trains"]
	var Rails = load("res://scripts/rails.gd")
	for t in r.trains:
		for cab in t.pilots.size():
			for where: float in [0.0, 0.25, 0.5, 0.75, 1.0]:
				t.mode = 2
				t.halt = 99.0
				t.v = 0.0
				t.s = lerpf(t.lo, t.hi, where)
				await _ticks(4)
				var s = t.pilots[cab]
				var car: Node3D = s.body
				if where == 0.0:
					_put(p, car.transform * (s.aisle + Vector3(0, 0.1, 0)), null)
				else:
					_put(p, car.transform * ((s.gates[0] as Vector3) + Vector3(0, 0.2, 0)), null)
				await _ticks(3)
				world.request_interact()
				await _ticks(5)
				var sat: bool = p.vehicle == s
				t.s = lerpf(t.lo, t.hi, where)
				t.v = 0.0
				world.request_interact()
				await _ticks(40)
				var q: Vector3 = car.transform.affine_inverse() * p.global_position
				var out: bool = r.carry(p.global_position + Vector3(0, 0.3, 0)) == null
				var from: Vector3 = p.global_position
				var stands: bool = p.is_on_floor()
				p.yaw = car.global_rotation.y + (0.0 if q.x > 0.0 else PI)
				p.yaw -= PI / 2
				p.test_move = Vector2(0, -1)
				await _ticks(50)
				p.test_move = Vector2.ZERO
				_check("%s cab %d at %d%%" % [t.line, cab, roundi(where * 100.0)], sat and p.vehicle == null and stands and (out or where > 0.0 and where < 1.0), "sat %s, out %s, at %s in the car (%s), then %.1f m away" % [sat, out, q.snapped(Vector3.ONE * 0.1), from.snapped(Vector3.ONE * 0.1), p.global_position.distance_to(from)])
		t.halt = 0.0
	print("CABOUT done")


## The movers' own train on the lines to the islands: is there room at the boxcar's door at both ends, does it get
## there, does the door open on to the platform (PIVOT_JOBS=ids: only those).
## With PIVOT_FREE="x,z,r;…": where near there seven metres by nine are free, for a job to begin or to end (places.gd).
func _look_freight() -> void:
	await _ticks(4)
	if OS.has_environment("PIVOT_FREE"):
		for s in OS.get_environment("PIVOT_FREE").split(";", false):
			var w := s.split_floats(",")
			var found: Array = []
			var why := {}
			var x := -w[2]
			while x <= w[2]:
				var z := -w[2]
				while z <= w[2]:
					var p := Vector3(w[0] + x, 0.0, w[1] + z)
					z += 1.0
					p.y = _ground_at(p)
					if p.y < -0.3:
						continue
					for k in 8:
						var m := _bay(p, k * PI * 0.25)
						if m[1] != "" or m[0] > 0.6:
							var no: String = m[1] if m[1] != "" else "slope"
							why[no] = why.get(no, 0) + 1
							continue
						found.append([Vector2(x, z - 1.0).length() + m[0] * 4.0, p.snapped(Vector3.ONE * 0.01), k * 45, m[0]])
				x += 1.0
			found.sort_custom(func(a: Array, b: Array) -> bool: return a[0] < b[0])
			print("FREE near %s: %s" % [s, found.slice(0, 6)])
			if found.is_empty():
				print("   ", why)
		return
	var ids: Array = []
	for i in world.Jobs.count():
		var j: Dictionary = world.Jobs.get_job(i)
		if j.get("transport") == "train" and world.anchors["transport"][j["dock"]].has("line"):
			ids.append(i)
	if OS.has_environment("PIVOT_JOBS"):
		ids = Array(OS.get_environment("PIVOT_JOBS").split(",")).map(func(q: String) -> int: return int(q))
	for id in ids:
		var v = await _pilot_in(id)
		var p = world.local_player()
		var j: Dictionary = world.Jobs.get_job(id)
		var from: Dictionary = world.anchors["transport"][j["dock"]]
		var dest: Vector3 = world.anchors["arrive"]
		var name := "%d %s" % [id, j["title"]]
		_check("%s: it stands at the platform" % name, v.global_position.distance_to(from["pos"]) < 0.6, "at %.1f m, side %d" % [v.at_s, int(v.side)])
		var room := _door_room(v)
		_check("%s: there's room at the door" % name, room.is_empty(), str(room))
		# some of it goes in loose, down the middle of the boxcar
		var freight: Array = []
		var z := -4.3
		for it in world.items:
			var h: Vector3 = it.half_extents
			var deep := maxf(h.z, h.x)
			if z + deep * 2.0 > 4.3:
				continue
			var xf: Transform3D = v.global_transform * Transform3D(Basis(), Vector3(0.0, v.CAR_FLOOR + 0.05 + h.y, z + deep))
			it.global_transform = xf
			PhysicsServer3D.body_set_state(it.get_rid(), PhysicsServer3D.BODY_STATE_TRANSFORM, xf)
			it.linear_velocity = Vector3.ZERO
			it.angular_velocity = Vector3.ZERO
			it._prev_vel = Vector3.ZERO
			z += deep * 2.0 + 0.12
			freight.append([it, it.condition, Vector3.ZERO])
		await _secs(1.0)
		for e in freight:
			e[1] = e[0].condition
			e[2] = v.global_transform.affine_inverse() * e[0].global_position
		var t := 0.0
		var t0: float = world.time
		var top := 0.0
		var worst := 0.0
		var rel := Vector3.INF
		while t < 200.0:
			var Rails = load("res://scripts/rails.gd")
			var togo: float = (Rails.near(v.line, dest) - v.at_s) * v.way if v.line != "" else (dest - v.global_position).dot(-v.global_basis.z)
			if togo < 0.5 and absf(v.speed) < 0.3:
				break
			var want := clampf(sqrt(maxf(0.0, 2.0 * 2.0 * togo)), 0.0, 18.0)
			p.test_drive = Vector3(clampf((want - v.speed) * 0.8, -1.0, 1.0), 0, 0)
			await _ticks(6)
			t += 0.1
			top = maxf(top, absf(v.speed))
			# (the eyes stay in the cab)
			var eng: Transform3D = (v.cars[0][0] as Node3D).global_transform
			var eye := eng.affine_inverse() * (v.seat_transform(0) as Transform3D).origin
			if rel == Vector3.INF:
				rel = eye
			worst = maxf(worst, eye.distance_to(rel))
		var secs: float = world.time - t0
		var lost := 0
		var hurt := 0.0
		var slid := 0.0
		for e in freight:
			var l: Vector3 = v.global_transform.affine_inverse() * e[0].global_position
			if not v.local_cargo_point(e[0].global_position):
				lost += 1
				print("FREIGHT %s is at %s" % [e[0].kind, l.snapped(Vector3.ONE * 0.01)])
			hurt = maxf(hurt, e[1] - e[0].condition)
			slid = maxf(slid, l.distance_to(e[2]))
		_check("%s: the freight's still in it" % name, lost == 0 and hurt < 6.0, "%d things, %d lost, slid %.2f m at most, %.0f%% off the worst" % [freight.size(), lost, slid, hurt])
		await _hop_out(v)
		var off: float = v.global_position.distance_to(dest)
		var tip: Vector3 = v.global_transform * (v.ramp_frame * Transform3D(Basis(Vector3.RIGHT, v.ramp_angle), Vector3.ZERO) * Vector3(0, 0, v.ramp_size.y))
		_check("%s: gets there" % name, off < 1.5 and v.crashes == 0, "%.1f m off, %.0f s, %.0f m/s at most, crashes %d, seat moved %.2f m" % [off, secs, top, v.crashes, worst])
		_check("%s: the door opens onto the platform" % name, v.ramp_open and absf(tip.y - 1.45) < 0.2, "step %.0f deg, its edge at %s" % [rad_to_deg(v.ramp_angle), tip])
		room = _door_room(v)
		_check("%s: there's room at the door there" % name, room.is_empty(), str(room))
		print("FREIGHT %s: from the door to the drop-off %.0f m" % [name, tip.distance_to(world.stops[0]["at"])])


## What stands in front of the boxcar's door (three metres wide, two deep).
func _door_room(v) -> Array:
	var q := PhysicsShapeQueryParameters3D.new()
	var box := BoxShape3D.new()
	box.size = Vector3(3.0, 1.9, 2.0)
	q.shape = box
	q.transform = v.global_transform * v.ramp_frame * Transform3D(Basis(), Vector3(0, 1.3, 1.45))
	q.collision_mask = 1 | 16
	var out: Array = []
	for h in world.get_world_3d().direct_space_state.intersect_shape(q, 8):
		if h["collider"] is RigidBody3D and h["collider"] in world.items:
			continue
		out.append("%s at %s" % [h["collider"].name, (h["collider"] as Node3D).global_position.snapped(Vector3.ONE * 0.1)])
	return out


func _look_lift() -> void:
	var p = world.local_player()
	var l = world.anchors["lift"]
	# the cabin that's just come round to the way up, with its door open
	var up := func(i: int) -> float:
		return (l.cars[i][0].position - l.LOW).dot(l.ahead)
	var inn := -1
	world.time = 200.0
	for tries in 2400:
		await get_tree().physics_frame
		for i in l.CABINS:
			var x: float = up.call(i)
			var side: float = (l.cars[i][0].position - l.LOW).dot(l.right)
			if side < -2.0 and x > -1.6 and x < 0.4 and float((l._leaves[i][0] as Node).get_meta("open")) > 0.95:
				inn = i
		if inn >= 0:
			break
	_check("a cabin comes round with its door open", inn >= 0, "cabin %d" % inn)
	if inn < 0:
		return
	var cab: Node3D = l.cars[inn][0]
	print("LIFT once round takes %.1f s, a cabin every %.1f s" % [l.secs, l.secs / l.CABINS])
	if DisplayServer.get_name() != "headless":
		p.visible = false
		world.hud.visible = false
		var k := 0
		var t0: float = world.time
		for s in OS.get_environment("PIVOT_TIMES").split_floats(","):
			world.time = t0 + s
			await _frames(4)
			world.time = t0 + s
			_shoot_cam(cab.transform * Vector3(0.0, l.FLOOR + 1.5, 1.05), cab.transform * Vector3(-0.35 if k % 2 == 0 else 0.6, l.FLOOR + 1.25, -3.0), 78.0)
			await _shot("lift_%02d.png" % k)
			k += 1
		return
	# in through the door on its left
	var door: Vector3 = cab.transform * Vector3(-1.9, l.FLOOR, 0.0)
	_put(p, door + Vector3(0, 0.15, 0), null)
	await _frames(1)
	for i in 100:
		var to: Vector3 = cab.transform * Vector3(0.0, l.FLOOR, 0.0) - p.global_position
		to.y = 0.0
		if to.length() < 0.25:
			break
		p.yaw = atan2(-to.x, -to.z)
		p.test_move = Vector2(0, -1)
		await get_tree().physics_frame
	p.test_move = Vector2.ZERO
	await _secs(1.0)
	var rel0: Vector3 = cab.transform.affine_inverse() * p.global_position
	_check("one can walk in", absf(rel0.x) < 1.0 and absf(rel0.z) < 1.4 and absf(rel0.y - l.FLOOR) < 0.4, "in the cabin at %s" % rel0)
	var worst := 0.0
	var t1: float = world.time
	var there := false
	for i in 60 * 110:
		await get_tree().physics_frame
		var rel: Vector3 = cab.transform.affine_inverse() * p.global_position
		worst = maxf(worst, Vector2(rel.x - rel0.x, rel.z - rel0.z).length())
		if OS.get_environment("PIVOT_TELL") == "1" and up.call(inn) > 6.0 and up.call(inn) < 14.0 and i % 6 == 0:
			var hits := ""
			for q in p.get_slide_collision_count():
				hits += " %s %.2v" % [(p.get_slide_collision(q).get_collider() as Node).name, p.get_slide_collision(q).get_normal()]
			print("TELL u %.2f rel %.2v carried %s vel %.2v floor %s%s" % [up.call(inn), rel, l.carry(p.global_position + Vector3(0, 0.3, 0)) != null, p.velocity, p.is_on_floor(), hits])
		if i % 600 == 0:
			print("LIFT %.0f s: %.1f m up the line, %.1f m high, in the cabin at %s" % [world.time - t1, up.call(inn), p.global_position.y, rel])
		if up.call(inn) > l.length + 0.5:
			there = true
			break
	_check("it takes you to the top", there and p.global_position.y > 127.0 and worst < 0.6, "after %.0f s at %s, slid %.2f m in the cabin" % [world.time - t1, p.global_position, worst])
	# out again
	for i in 240:
		var to: Vector3 = cab.transform.basis * Vector3(-1, 0, 0)
		p.yaw = atan2(-to.x, -to.z)
		p.test_move = Vector2(0, -1)
		await get_tree().physics_frame
		if (p.global_position - cab.position).length() > 6.4:
			break
	p.test_move = Vector2.ZERO
	await _secs(1.0)
	_check("one can walk out on top", p.global_position.y > 127.0 and l.carry(p.global_position + Vector3(0, 0.3, 0)) == null, "at %s" % p.global_position)
	# and now a pylon goes, with somebody between two of them
	var mid := 0
	for i in l.CABINS:
		if absf(up.call(i) - 137.0) < absf(up.call(mid) - 137.0):
			mid = i
	cab = l.cars[mid][0]
	_put(p, cab.transform * Vector3(0.0, l.FLOOR + 0.05, 0.0), null)
	await _secs(1.0)
	var y0 := p.global_position.y as float
	var Sm = load("res://scripts/smash.gd")
	Sm.smash(world, l._feet[4][0], Vector3(9, 0, 0))
	await _secs(4.0)
	var rel1: Vector3 = cab.transform.affine_inverse() * p.global_position
	var at0: Vector3 = cab.position
	await _secs(2.0)
	_check("a pylon goes: it all stops, and hangs lower", l.gone != 0 and cab.position.distance_to(at0) < 0.3 and p.global_position.y < y0 - 1.0 and absf(rel1.x) < 1.2 and absf(rel1.z) < 1.6,
			"gone %d, stopped at %.1f, %.1f m lower, in the cabin at %s, the cabin still moves %.2f m" % [l.gone, l.stopped, y0 - p.global_position.y, rel1, cab.position.distance_to(at0)])
	print("LIFT DONE")


## (Three or four kinds at a time: further west the edge of the map turns them back.) PIVOT_LOOK=flights (headless, --freeroam): every kind that flies takes off, turns, comes down
## and stops, each on a strip of its own out at sea. PIVOT_AIR=kind,kind for some of them.
func _look_flights() -> void:
	var want := OS.get_environment("PIVOT_AIR")
	var list: Array = Planes.KINDS.keys() if want == "" else Array(want.split(","))
	var left := [list.size()]
	# (the town may sleep meanwhile)
	for k in ["traffic", "air", "woods", "lift", "skiers", "park", "people"]:
		if world.anchors.get(k) is Node:
			world.anchors[k].process_mode = Node.PROCESS_MODE_DISABLED
	for i in list.size():
		_fly_one(list[i], i, left)
	while left[0] > 0:
		await get_tree().physics_frame
	print("FLIGHTS DONE")


func _fly_one(kind: String, lane: int, left: Array) -> void:
	const H := 250.0     # (over all the hills)
	var x := -900.0 - 450.0 * lane
	var strip := StaticBody3D.new()
	world.level_root.add_child(strip)
	Art.shape_box(strip, Vector3(x, H - 0.5, 0.0), Vector3(60, 1, 1400))
	var v = world.PlaneScript.new()
	v.configure(kind)
	v.setup(world, true)
	world.level_root.add_child(v)
	v.place(Vector3(x, H + 0.02, 600), 0.0)
	v.home = v.global_transform
	world.vehicles.append(v)
	var say := func(what: String) -> void:
		var b: Basis = v.global_basis
		print("  %-16s %-9s z %5.0f x %4.0f alt %5.1f speed %5.1f vy %5.1f bank %5.2f pitch %5.2f yaw %5.2f power %.2f lever %.2f gear %.1f on %d" % [kind, what, v.global_position.z, v.global_position.x - x, v.altitude, v.linear_velocity.length(), v.linear_velocity.y,
			-asin(clampf(b.x.y, -1, 1)), asin(clampf(-b.z.y, -1, 1)), atan2(b.z.x, b.z.z), v.power, v.lever, v.rig.gear, v._grounded])
	# (as from the keys: W and S, left and right, down and up arrow (+: pulling), A and D, Space)
	var high := func() -> float:
		return v.global_position.y - H
	var fly := func(th: float, roll: float, pull: float, rudder := 0.0, space := false) -> void:
		v.throttle = th
		v.steer_input = roll
		v.lift_input = pull
		v.yaw_input = rudder
		v.handbrake = space
	var air := func(at: Vector3, speed: float) -> void:
		v.place(at, 0.0)
		v.linear_velocity = Vector3(0, 0, -speed)
		v._forget_speed()
		v.air_k = 1.0
		v._air_t = 1.0
		v._loose = 1.0
		v.altitude = at.y - H if at.y > 100.0 else at.y + 1.2
		v.power = 0.58
		v.lever = 0.58
		v.climb = 0.0
		v.stalled = 0.0
		v.crashes = 0
	if OS.has_environment("PIVOT_REST"):
		for k in 24:
			await _secs(0.25)
			say.call("rests")
			print("      ", v._comp, " ", v.linear_velocity, " ", v.angular_velocity)
	await _secs(2.0)
	say.call("parked")
	var rest_y: float = v.global_position.y - H
	_check("%s: stands still by itself" % kind, v.linear_velocity.length() < 0.1 and v.is_upright() and absf(rest_y) < 0.35, "y %.2f v %.2f" % [rest_y, v.linear_velocity.length()])
	v.seats[0] = 99
	var tells := OS.has_environment("PIVOT_TELL")
	match v.way:
		"wing", "sea":
			fly.call(1.0, 0.0, 0.0)
			var t := 0.0
			var off := INF
			while t < 40.0 and v.altitude < 45.0:
				await _frames(6)
				t += 0.1
				# (the hint on the screen says when)
				fly.call(1.0, 0.0, 1.0 if v.speed > v.v_fly * 0.9 and v.global_basis.z.y > -0.22 else 0.0)
				if tells and fmod(t, 0.5) < 0.1:
					say.call("takes off")
				if off == INF and v.altitude > 1.0:
					off = 600.0 - v.global_position.z
					say.call("off")
			say.call("up")
			_check("%s: takes off" % kind, v.altitude >= 45.0 and off < 420.0, "after %.0f m, 45 m up after %.0f s" % [off, t])
			# level: a touch of the stick, the throttle back to the middle, hands off
			t = 0.0
			while t < 8.0 and v.linear_velocity.y > 1.5:
				fly.call(-1.0 if v.lever > 0.6 else 0.0, 0.0, -0.6)
				await _frames(3)
				t += 0.05
			fly.call(0.0, 0.0, 0.0)
			while v.lever > 0.6:
				fly.call(-1.0, 0.0, 0.0)
				await _frames(3)
			fly.call(0.0, 0.0, 0.0)
			await _secs(6.0)
			say.call("level")
			var h0: float = v.altitude
			await _secs(3.0)
			_check("%s: keeps its height with nobody on the stick" % kind, absf(v.altitude - h0) < 5.0 and absf(v.global_basis.x.y) < 0.06 and v.speed > v.v_fly * 1.3 and v.speed < v.v_cruise * 1.2, "%.1f m in 3 s, %.0f of %.0f m/s" % [v.altitude - h0, v.speed, v.v_cruise])
			# up arrow: nose down; down arrow: nose up
			fly.call(0.0, 0.0, -1.0)
			await _secs(1.0)
			var fell: float = v.linear_velocity.y
			say.call("pushed")
			fly.call(0.0, 0.0, 1.0)
			await _secs(2.0)
			say.call("pulled")
			_check("%s: pushing the stick goes down, pulling goes up" % kind, fell < -3.0 and v.linear_velocity.y > fell + 10.0, "%.1f, then %.1f m/s" % [fell, v.linear_velocity.y])
			fly.call(0.0, 0.0, -0.5)
			while v.linear_velocity.y > 1.0:
				await _frames(3)
			fly.call(0.0, 0.0, 0.0)
			await _secs(2.0)
			# round the corner with D
			var y0: float = v.global_rotation.y
			var h1: float = high.call()
			var turned := 0.0
			fly.call(0.0, 0.0, 0.0, 1.0)
			for k in 20:
				await _secs(0.2)
				turned += wrapf(y0 - v.global_rotation.y, -PI, PI)
				y0 = v.global_rotation.y
			say.call("right")
			var lost: float = high.call() - h1
			fly.call(0.0, 0.0, 0.0)
			await _secs(4.0)
			say.call("straight")
			_check("%s: D turns right and it levels out" % kind, turned > 0.5 and absf(v.global_basis.x.y) < 0.1 and absf(lost) < 9.0 + v.v_fly * 0.1, "%.2f rad in 4 s, %.1f m lower" % [turned, -lost])
			# the right arrow rolls it all the way round
			air.call(Vector3(x, H + 150.0, 500.0), v.v_cruise * 1.15)
			fly.call(0.4, 1.0, 0.0)
			var over := 1.0
			for k in int((TAU / float(v.spec["roll"]) + 1.3) * 10.0):
				await _frames(6)
				over = minf(over, v.global_basis.y.y)
			fly.call(0.0, 0.0, 0.0)
			await _secs(4.0)
			say.call("rolled")
			_check("%s: the right arrow rolls it over, and it rights itself" % kind, over < -0.85 and v.global_basis.y.y > 0.9 and high.call() > 40.0, "%.0f m left of 150" % high.call())
			# too slow
			air.call(Vector3(x, H + 150.0, 500.0), v.v_fly * 1.1)
			var stall := false
			t = 0.0
			while t < 14.0 and not stall:
				fly.call(-1.0, 0.0, 1.0)
				await _frames(6)
				t += 0.1
				stall = v.stalled > 0.0
			var hs: float = high.call()
			fly.call(1.0, 0.0, 0.0)
			var lowest := INF
			for k in 30:
				await _secs(0.2)
				lowest = minf(lowest, high.call())
			say.call("stalled")
			_check("%s: too slow, it stalls; W, and it catches itself" % kind, stall and hs - lowest < 60.0 and v.stalled <= 0.0 and v.linear_velocity.y > -2.0, "after %.0f s, from %.0f m down to %.0f m" % [t, hs, lowest])
			if v.spec.has("stunts"):
				for st in [0.0, 1.0, -1.0]:
					air.call(Vector3(x, H + 90.0, 500.0), v.v_cruise)
					await _secs(0.5)
					var h: float = high.call()
					fly.call(0.0, 0.0, 0.0, st, true)
					await _secs(0.2)
					fly.call(0.0, 0.0, 0.0)
					var low := INF
					var top := -INF
					over = 1.0
					for k in 24:
						await _secs(0.16)
						low = minf(low, high.call())
						top = maxf(top, high.call())
						over = minf(over, v.global_basis.y.y)
					say.call("stunt")
					_check("%s: %s" % [kind, "a loop" if st == 0.0 else "a roll"], over < -0.8 and v.global_basis.y.y > 0.93, "height %.0f, between %.0f and %.0f" % [h, low, top])
			# coming in the way anybody would: S held, nothing else, and the ground comes up
			air.call(Vector3(x, H + 45.0, 640.0), v.v_cruise * 0.9)
			t = 0.0
			var down := INF
			var hard := 0.0
			var was := 0.0
			while t < 60.0:
				fly.call(-1.0, 0.0, 0.0, clampf((x - v.global_position.x) * 0.03 + v.global_rotation.y * 1.5, -1.0, 1.0))
				await _frames(3)
				t += 0.05
				if tells and fmod(t, 0.5) < 0.05:
					say.call("lands")
				if down == INF and v._grounded > 0:
					down = v.global_position.z
					hard = was
					say.call("down")
				was = v.linear_velocity.y
				if down != INF and v.linear_velocity.length() < 0.6:
					break
			say.call("stopped")
			_check("%s: lands with S held and nothing else" % kind, down != INF and v.linear_velocity.length() < 0.6 and v.is_upright() and v.crashes == 0 and hard > -3.5, "down at %.0f with %.1f m/s, stopped after %.0f m, crashes %d" % [down, hard, down - v.global_position.z, v.crashes])
			# and the way it shouldn't be done
			air.call(Vector3(x, H + 120.0, 500.0), v.v_cruise)
			t = 0.0
			while t < 14.0 and not v.burnt:
				fly.call(0.0, 0.0, -1.0)
				await _frames(6)
				t += 0.1
			say.call("crashed")
			_check("%s: straight into the ground, and that's the end of it" % kind, v.burnt, "after %.1f s, wings %s, tail %.1f" % [t, v._wing, v._tail])
			v.mend()
			world.boom._on.erase("v%d" % world.vehicles.find(v))
			v.seats[0] = 99
		"heli", "ship":
			var heli: bool = v.way == "heli"
			var up := func(k: float) -> void:
				fly.call(k if heli else 0.0, 0.0, 0.0 if heli else k)
			var go := func(k: float, rudder := 0.0) -> void:
				fly.call(0.0 if heli else k, 0.0, -k if heli else 0.0, rudder)
			up.call(1.0)
			await _secs(8.0)
			say.call("up")
			_check("%s: goes up" % kind, v.altitude > 12.0 and v.is_upright(), "%.0f m in 8 s" % v.altitude)
			up.call(0.0)
			await _secs(3.0)
			var h: float = v.altitude
			await _secs(2.0)
			say.call("hover")
			_check("%s: stays where it is" % kind, absf(v.altitude - h) < 0.6 and v.linear_velocity.length() < 1.0, "%.1f m/s" % v.linear_velocity.length())
			go.call(1.0)
			await _secs(8.0)
			say.call("ahead")
			_check("%s: flies ahead" % kind, v.speed > v.v_cruise * 0.6 and absf(v.altitude - h) < 6.0, "%.0f m/s, %.0f m lower" % [v.speed, h - v.altitude])
			var y1: float = v.global_rotation.y
			go.call(1.0, 1.0)
			await _secs(2.0 if heli else 5.0)
			say.call("right")
			_check("%s: turns" % kind, wrapf(y1 - v.global_rotation.y, -PI, PI) > 0.3)
			go.call(0.0)
			await _secs(6.0)
			if heli:
				v.place(Vector3(x, H + 25.0, 0.0), 0.0)
				v.altitude = 25.0
				fly.call(0.0, 1.0, 0.0)
				await _secs(4.0)
				say.call("aside")
				_check("%s: leans over and goes sideways" % kind, v.linear_velocity.dot(v.global_basis.x) > 5.0 and v.is_upright(), "%.1f m/s" % v.linear_velocity.dot(v.global_basis.x))
			v.place(Vector3(x, H + 25.0, 0.0), 0.0)
			v.altitude = 25.0
			up.call(-1.0)
			var t2 := 0.0
			while t2 < 30.0 and (v.altitude > 0.3 or v.linear_velocity.length() > 0.5):
				await _frames(6)
				t2 += 0.1
			await _secs(1.0)
			say.call("down")
			_check("%s: sets down" % kind, v.altitude < 0.4 and v.is_upright() and v.crashes == 0, "%.0f s, crashes %d" % [t2, v.crashes])
		"balloon":
			fly.call(1.0, 0.0, 0.0)
			await _secs(14.0)
			say.call("up")
			_check("%s: goes up" % kind, v.altitude > 20.0 and v.is_upright(), "%.0f m in 14 s" % v.altitude)
			fly.call(0.0, 0.0, 0.0)
			await _secs(5.0)
			say.call("drifts")
			_check("%s: drifts" % kind, v.linear_velocity.length() > 0.7 and absf(v.linear_velocity.y) < 0.5, "%.1f m/s" % v.linear_velocity.length())
			fly.call(-1.0, 0.0, 0.0)
			var t3 := 0.0
			while t3 < 60.0 and v.altitude > 0.3:
				await _frames(6)
				t3 += 0.1
			await _secs(2.0)
			say.call("down")
			_check("%s: sets down" % kind, v.altitude < 0.4 and v.is_upright() and v.crashes == 0, "%.0f s, crashes %d" % [t3, v.crashes])
	if v.floats:
		# and off the water
		var sea := Vector3(2300.0, -1.2, 500.0)
		v.place(sea, 0.0)
		fly.call(0.0, 0.0, 0.0)
		v.seats[0] = 0
		await _secs(4.0)
		say.call("afloat")
		var wl: float = v.global_position.y + float(v.rig.notes["floats"])
		_check("%s: floats" % kind, absf(wl - v.SEA_LEVEL) < 0.25 and v.is_upright() and v.linear_velocity.length() < 0.6, "waterline at %.2f (the sea at %.2f)" % [wl, v.SEA_LEVEL])
		v.seats[0] = 99
		var t := 0.0
		while t < 30.0 and v.altitude < 25.0:
			fly.call(1.0, 0.0, 0.8 if v.speed > v.v_fly * 0.9 and v.global_basis.z.y > -0.2 else 0.0)
			await _frames(6)
			t += 0.1
		say.call("off water")
		_check("%s: takes off from the water" % kind, v.altitude >= 25.0, "%.0f s, %.0f m" % [t, 500.0 - v.global_position.z])
		air.call(Vector3(sea.x, 25.0, 900.0), v.v_cruise * 0.9)
		t = 0.0
		while t < 50.0 and (v.altitude > 1.0 or v.linear_velocity.length() > 2.0):
			fly.call(-1.0, 0.0, 0.0)
			await _frames(6)
			t += 0.1
		say.call("on water")
		_check("%s: lands on the water" % kind, v.is_upright() and v.altitude < 1.0 and v.linear_velocity.length() <= 2.5 and v.crashes == 0, "%.0f s, crashes %d" % [t, v.crashes])
	v.seats[0] = 0
	world.vehicles.erase(v)
	v.queue_free()
	left[0] -= 1


func _look_boom() -> void:
	var p = world.local_player()
	world.hud.visible = false
	p.set_physics_process(false)
	var tr = world.anchors["traffic"]
	var list: Array = []
	for b in get_tree().get_nodes_in_group("parked_cars"):
		var near := 0
		for o in get_tree().get_nodes_in_group("parked_cars"):
			if o != b and (o as Node3D).global_position.distance_to(b.global_position) < 8.0:
				near += 1
		var wall := 99.0
		for e in Shells.near(Vector2(b.global_position.x, b.global_position.z), 12.0):
			wall = minf(wall, e[1])
		if near >= 1 and wall < 7.0:
			list.append([near * 2.0 - wall, b])
	list.sort_custom(func(x, y): return x[0] > y[0])
	if list.is_empty():
		_check("boom: a car to blow up", false)
		return
	var car = list[int(OS.get_environment("PIVOT_BOOM")) % list.size()][1]
	var at: Vector3 = car.global_position
	var key := "s%d" % car.no
	print("BOOM car %s %s at %s, houses near %s" % [key, car.model.kind, str(at), str(Shells.near(Vector2(at.x, at.z), 11.0).map(func(e): return [e[0], snappedf(e[1], 0.1)]))])
	# from the road, with the houses behind it
	var h: Array = Shells.near(Vector2(at.x, at.z), 12.0)
	h.sort_custom(func(x, y): return x[1] < y[1])
	var c: Vector2 = (Shells.bs[h[0][0]]["rect"] as Rect2).get_center()
	var r: Rect2 = Shells.bs[h[0][0]]["rect"]
	var wallp := Vector2(clampf(at.x, r.position.x, r.end.x), clampf(at.z, r.position.y, r.end.y))
	var out := Vector3(at.x - wallp.x, 0, at.z - wallp.y).normalized()
	var side := out.cross(Vector3.UP)
	p.global_position = at + out * 13.0 + Vector3(0, 0.1, 0)
	_fp(false)
	p.visible = false
	var eye := at + out * 12.5 + side * 5.0 + Vector3(0, 2.6, 0)
	_shoot_cam(eye, at + Vector3(0, 1.8, 0), 62.0)
	await _secs(0.5)
	await _shot("boom_00_before.png")
	world.boom.light(key, 3)
	await _secs(1.7)
	await _shot("boom_02_fire.png")
	var cuts0 := _cuts()
	var burnt0: int = world.boom._on.size()
	var ppl = world.anchors["people"]
	if OS.has_environment("PIVOT_PROF"):
		EngineDebugger.profiler_enable("scripts", true)      # (with prof.sh: what all of it takes)
	var t0 := Time.get_ticks_usec()
	world.boom.set_off(key, car.global_transform * Vector3(0, 0.6, 0), 1.0)
	print("BOOM set off in %.1f ms" % ((Time.get_ticks_usec() - t0) / 1000.0))
	if OS.has_environment("PIVOT_PROF"):
		await get_tree().process_frame
		EngineDebugger.profiler_enable("scripts", false)
	var t := 0.0
	for e in [0.04, 0.13, 0.3, 0.65, 1.2, 2.4]:
		await _secs(e - t)
		t = e
		await _shot("boom_1_%03d.png" % int(e * 100))
	_shoot_cam(at + out * 7.0 - side * 3.5 + Vector3(0, 1.9, 0), at + Vector3(0, 0.7, 0), 62.0)
	await _secs(1.0)
	await _shot("boom_2_after.png")
	var burnt := 0
	for b in get_tree().get_nodes_in_group("parked_cars"):
		burnt += 1 if b.burnt else 0
	var panes := 0
	for i in world.shells.opened:
		for fit in world.shells.opened[i].fits:
			panes += 1 if fit.has("smashed") else 0
	print("BOOM walls cut %d, panes %d, on fire %d, wrecks %d" % [_cuts() - cuts0, panes, world.boom._on.size(), tr.wrecks.size()])
	_shoot_cam(eye + out * 9.0, at + Vector3(0, 3.0, 0), 62.0)
	await _secs(1.0)
	await _shot("boom_3_later.png")
	_check("boom: it's a burnt wreck", car.burnt)
	_check("boom: the house has a hole in it", _cuts() > cuts0)


## PIVOT_LOOK=rounds (headless, --freeroam): a minute and a half of traffic: nobody may touch what's
## parked at the kerb, and nobody may stand about for no reason.
func _look_rounds() -> void:
	var tr = world.anchors["traffic"]
	await _secs(1.0)
	var from := {}
	for b in get_tree().get_nodes_in_group("parked_cars"):
		from[b] = b.global_position
	var t0: float = world.time
	while world.time - t0 < 90.0:
		await _secs(5.0)
	var moved := 0
	for b in from:
		if is_instance_valid(b) and b.global_position.distance_to(from[b]) > 0.25:
			moved += 1
			var by := ""
			var best := INF
			for car in tr.cars:
				if car.body.position.distance_to(b.global_position) < best:
					best = car.body.position.distance_to(b.global_position)
					by = car.kind
			print("ROUNDS shoved: %s at %s by %.2f m (%s goes by here)" % [b.kind, str(from[b]), b.global_position.distance_to(from[b]), by])
	var late := 0
	for car in tr.cars:
		if car.wait > 20.0:
			late += 1
			print("ROUNDS late: %s %d has waited %.1f s at %s" % [car.kind, car.id, car.wait, str(car.body.global_position)])
	print("ROUNDS %d parked, %d shoved; %d cars, %d late" % [from.size(), moved, tr.cars.size(), late])


## PIVOT_LOOK=flow (headless, --freeroam): PIVOT_N seconds of the whole traffic, all of it awake: does anybody drive
## through anybody, or through a red light? Who stands about for ever? How fast are they? What happens?
func _look_flow() -> void:
	var tr = world.anchors["traffic"]
	var Lights = load("res://scripts/lights.gd")
	var Roads = load("res://scripts/roads.gd")
	var secs := int(OS.get_environment("PIVOT_N")) if OS.get_environment("PIVOT_N") != "" else 120
	var tell := OS.get_environment("PIVOT_TELL") != ""
	tr.all_seen = true
	if OS.get_environment("PIVOT_CALM") != "":
		tr._scenes.set("_next", INF)       # (nothing out of the ordinary)
	world.local_player().global_position = Vector3(58, 60, 105)
	world.local_player().set_physics_process(false)
	var parked := {}
	for b in get_tree().get_nodes_in_group("parked_cars"):
		parked[b] = b.global_position
	var was := {}          # car -> [way it was on, how long it's been standing, metres it's done, longest stand, where]
	for car in tr.cars:
		was[car.id] = [car.way.no, 0.0, 0.0, 0.0, Vector3.ZERO, 0.0]
	var touching := {}
	var hits := 0
	var reds := 0
	var ticks := 0
	var spent := 0
	var seen := {}
	print("FLOW %d cars, %d of them big, %d lights" % [tr.cars.size(), tr.cars.filter(func(c): return c.big).size(), tr.lights.list.size()])
	for i in secs * 60:
		await get_tree().physics_frame
		ticks += 1
		for k in tr._scenes._last:
			var at: float = tr._scenes._last[k]
			if seen.get(k, -1.0) != at:
				seen[k] = at
				print("FLOW %.0f s: %s" % [i / 60.0, k])
		for car in tr.cars:
			if not was.has(car.id):
				was[car.id] = [car.way.no, 0.0, 0.0, 0.0, Vector3.ZERO, 0.0]
			var w: Array = was[car.id]
			w[2] += car.v / 60.0
			if car.v < 0.3 and not car.stands:
				w[1] += 1.0 / 60.0
				if w[1] > w[3]:
					w[3] = w[1]
					w[4] = car.body.position
					w[5] = i / 60.0
			else:
				w[1] = 0.0
			if car.way.no != w[0]:
				var l = car.way
				if l.cross >= 0 and Roads.crosses[l.cross].lit >= 0.0 and l.from == w[0] and Lights.shows(Roads.crosses[l.cross].lit, Roads.ways[l.from].ew, world.time) == 0:
					if not car.urgent and car.blind <= 0.0:
						reds += 1
						print("FLOW red light: %s %d at %s, %.1f m/s, amber was %.1f s ago" % [car.kind, car.id, str(car.body.position.round()), car.v,
							fposmod(world.time + Roads.crosses[l.cross].lit + (13.0 if Roads.ways[l.from].ew else 0.0), 26.0) - 12.4])
				w[0] = car.way.no
		if i % 6 != 0:
			continue
		var now := {}
		for a in tr.cars.size():
			var x = tr.cars[a]
			for b in a:
				var y = tr.cars[b]
				var d: Vector3 = x.body.position - y.body.position
				if absf(d.x) > 13.0 or absf(d.z) > 13.0 or absf(d.y) > 3.0:
					continue
				if _boxes_meet(x.body.transform, x.wide - 0.08, x.reach - 0.08, y.body.transform, y.wide - 0.08, y.reach - 0.08):
					var key := "%d-%d" % [x.id, y.id]
					now[key] = true
					if not touching.has(key):
						hits += 1
						print("FLOW %.1f s: %s %d and %s %d in one place at %s: ways %d (%s%.1f) and %d (%s%.1f), %.1f and %.1f m/s, off %.1f %.1f%s%s" % [i / 60.0, x.kind, x.id, y.kind, y.id, str(x.body.position.round()),
							x.way.no, "x " if x.way.cross >= 0 else "", x.u, y.way.no, "x " if y.way.cross >= 0 else "", y.u, x.v, y.v, x.off, y.off, " (stands)" if x.stands or y.stands else "", " BLIND" if x.blind > 0.0 or y.blind > 0.0 else ""])
		touching = now
		if i % 900 == 0:
			var moving := 0
			var sum := 0.0
			for car in tr.cars:
				moving += 1 if car.v > 0.5 else 0
				sum += car.v
			print("FLOW %d s: %d of %d move, %.1f m/s on average, %d wrecks" % [i / 60, moving, tr.cars.size(), sum / tr.cars.size(), tr.wrecks.size()])
	var list: Array = []
	for car in tr.cars:
		list.append([was[car.id][3], car])
	list.sort_custom(func(a, b): return a[0] > b[0])
	for e in list.slice(0, 12):
		var car = e[1]
		var w: Array = was[car.id]
		print("FLOW stood %.0f s (till %.0f) at %s: %s %d, mood %.2f, now on %d (%s) u %.1f of %.1f, waits %.1f, cause %d, let %d" % [e[0], w[5], str((w[4] as Vector3).round()), car.kind, car.id, car.mood,
			car.way.no, "x" if car.way.cross >= 0 else "lane", car.u, car.way.long, car.wait, car.cause, car.let_])
	var by := {}
	for car in tr.cars:
		var m: float = was[car.id][2] / float(secs)
		var kind: String = tr.crew_of(car.id, car.kind)[0][0]
		if not by.has(kind):
			by[kind] = []
		by[kind].append(m)
	if tell:
		for k in by:
			var sum := 0.0
			for m in by[k]:
				sum += m
			print("FLOW %s: %d, %.1f m/s all in all" % [k, by[k].size(), sum / by[k].size()])
	var pushed := 0
	for b in parked:
		if is_instance_valid(b) and b.global_position.distance_to(parked[b]) > 0.25:
			pushed += 1
			print("FLOW shoved: %s at %s" % [b.kind, str(parked[b])])
	print("FLOW DONE %d s: %d times two in one place, %d red lights, %d parked cars shoved, %d wrecks" % [secs, hits, reds, pushed, tr.wrecks.size()])


## PIVOT_LOOK=scenes (--freeroam): what happens in the streets, one thing after another (PIVOT_SCENE=argue,boil,red,
## drop,bins,cones,bus,yell), seen from close by, with pictures if there's a screen.
func _look_scenes() -> void:
	var tr = world.anchors["traffic"]
	var ppl = world.anchors["people"]
	var sc = tr._scenes
	var shots := DisplayServer.get_name() != "headless"
	var which: String = OS.get_environment("PIVOT_SCENE") if OS.get_environment("PIVOT_SCENE") != "" else "argue,boil,red,drop,bins,cones,bus,yell"
	var me = world.local_player()
	me.set_physics_process(false)
	world.hud.visible = false
	tr.all_seen = true
	sc.set("_next", INF)
	_blind(true)
	for kind in which.split(","):
		me.global_position = Vector3(58, 60, 105)
		_shoot_cam(Vector3(58, 60, 105), Vector3(58, 0, 100), 60.0)
		sc.last = []
		var t0: float = world.time
		var car = null
		var wrecks: int = tr.wrecks.size()
		while world.time - t0 < 150.0:
			await _ticks(12)
			if kind == "bus":
				if not sc.last.is_empty() and sc.last[0] == "bus":
					car = tr.car_of(int(sc.last[1]))
					break
				for c in tr.cars:
					if c.kind == "bus" and c.stands and c.stopped >= 0.0 and c.till - world.time > 7.0 and c.way.no < tr._on.size() and tr._stops.has(c.way.no):
						car = c
				if car != null:
					break
				continue
			if kind == "yell":
				car = tr.cars.filter(func(c): return not c.big and c.way.cross < 0 and c.way.half > 2.5 and c.v > 6.0 and c.body.position.length() < 320.0)[0]
				me.global_position = car.body.global_transform * Vector3(-3.5, 0.1, 0.0)
				tr.nudge(car, -car.body.basis.z * 1.5)
				sc.complain(car, me.peer_id)
				break
			var near: Array = tr.cars.filter(func(c): return not c.stands and c.out.is_empty() and not c.urgent and c.way.cross < 0 and c.tap == null and c.blind <= 0.0 and c.way.half > 2.5 and c.body.position.length() < 420.0)
			near.shuffle()
			if sc.now_please(kind, near):
				if kind == "argue":
					car = near.filter(func(c): return c.tap != null)[0]
				elif kind == "red":
					car = near.filter(func(c): return c.blind > 0.0)[0]
				else:
					car = tr.car_of(int(sc.last[1]))
				break
		if car == null:
			print("SCENE %s: never" % kind)
			continue
		var id: int = car.id
		print("SCENE %s: %s %d at %s after %.0f s" % [kind, car.kind, id, str(car.body.position.round()), world.time - t0])
		t0 = world.time
		var said := {}
		var shot := 0
		var off_at := -1.0
		var began := -1.0
		var where: Vector3 = car.body.position
		var tick := 0
		var c0: float = car.gone
		while world.time - t0 < 75.0:
			await _ticks(3)
			tick += 1
			if is_instance_valid(car.body) and tr.car_of(id) != null:
				where = car.body.position
				var side: Vector3 = car.body.basis.x
				var f: Vector3 = -car.body.basis.z
				if kind != "yell":
					me.global_position = where + side * 7.5 + f * 1.5
				if tick % 4 == 1:
					_shoot_cam(where + side * -5.4 + f * 3.4 + Vector3(0, 2.3, 0), where + f * 0.4 + side * -0.4 + Vector3(0, 0.8, 0), 62.0)
			elif tick % 4 == 1:
				_shoot_cam(where + Vector3(7, 4.5, 7), where + Vector3(0, 0.6, 0), 62.0)
			var t: float = world.time - t0
			if began < 0.0 and (not car.out.is_empty() or kind in ["drop", "bus", "cones"] or tr.wrecks.size() > wrecks):
				began = t
				print("  begins after %.1f s: %s" % [t, str(sc.last)])
			for p in ppl.others.values():
				if p.errand == "acts" and p.at.distance_to(where) < 30.0:
					var key := "%d %d %s" % [p.id, p.acts.size(), p.mood if p.mood_t > 0.0 else "walks"]
					if not said.has(key):
						said[key] = true
						if OS.get_environment("PIVOT_TELL") != "":
							print("  %.1f s: %s %d: %s, %d to go, %.1f m from the car" % [t, p.kind, p.id, p.mood if p.mood_t > 0.0 else "walks", p.acts.size(), p.at.distance_to(where)])
			if began >= 0.0 and shots and shot < 6 and t - began > [0.6, 3.5, 6.5, 10.0, 15.0, 22.0][shot]:
				await _snap("sc_%s_%d.png" % [kind, shot])
				shot += 1
			if tr.car_of(id) == null:
				if off_at < 0.0:
					off_at = t
					print("  %.1f s: it's a wreck, %d wrecks more" % [t, tr.wrecks.size() - wrecks])
				if t - off_at > (24.0 if shots else 6.0):
					break
				continue
			if began >= 0.0 and car.out.is_empty() and not car.stands and car.v > 2.0:
				print("  %.1f s: off it goes, %d of its people still about" % [t, sc._on[id][0].people.size() if sc._on.has(id) else 0])
				break
		if world.time - t0 >= 75.0:
			print("  FAIL never over: out %s, stands %s, till %.1f s, v %.1f, wait %.1f, on: %s" % [str(car.out.keys()), str(car.stands), car.till - world.time, car.v, car.wait, str(sc._on.has(id))])
	_blind(false)
	print("SCENES DONE, %d still on" % sc._on.size())


## PIVOT_LOOK=rescue (--freeroam): somebody's run over, a car burns, two of them crash (PIVOT_RESCUE=medic,hose,report):
## who comes, how long it takes them, and what they do there. With pictures if there's a screen.
## Three calls at a time, all over the town: who comes, how far that is and how long it takes them. (PIVOT_N rounds)
func _look_calls() -> void:
	var tr = world.anchors["traffic"]
	var rs = tr.rescue
	var me = world.local_player()
	me.set_physics_process(false)
	tr._scenes.set("_next", INF)
	tr.all_seen = true
	seed(int(OS.get_environment("PIVOT_SEED")) if OS.get_environment("PIVOT_SEED") != "" else 5)
	var rng := RandomNumberGenerator.new()
	rng.seed = int(OS.get_environment("PIVOT_SEED")) if OS.get_environment("PIVOT_SEED") != "" else 5
	var times: Array = []
	var never := 0
	_blind(true)
	await _ticks(200)
	for round in maxi(1, int(OS.get_environment("PIVOT_N")) if OS.has_environment("PIVOT_N") else 2):
		for i in 40:
			if rs._under.values().all(func(e: Dictionary) -> bool: return e["done"]):
				break
			await _ticks(60)
		rs._seen.clear()
		var t0: float = world.time
		var calls := {}
		for kind: String in ["ambulance", "truck_fire", "car_police"]:
			var w = tr.Roads.ways[rng.randi() % 270]
			while w.closed or w.dirt or w.links.is_empty() or w.long < 30.0:
				w = tr.Roads.ways[rng.randi() % 270]
			var at: Vector3 = w.at(w.long * rng.randf_range(0.2, 0.9), 4.0)
			calls[kind] = {"at": at, "id": -1, "came": -1.0, "slow": 0.0, "told": false}
			if kind == "car_police":
				me.global_position = at + Vector3(0, 0.1, 0)
			rs.wanted(kind, at, "report", "", 0.5)
		while world.time - t0 < 85.0:
			await _ticks(6)
			var t: float = world.time - t0
			var left := 0
			for kind: String in calls:
				var c: Dictionary = calls[kind]
				if c["came"] >= 0.0:
					continue
				left += 1
				if c["id"] < 0:
					for id in rs._under:
						if rs._under[id]["kind"] == kind and not rs._under[id]["done"] and (rs._under[id]["at"] as Vector3).distance_to(c["at"]) < 1.0:
							c["id"] = id
							var car = tr.car_of(id)
							c["far"] = rs._far(car.way, car.u, [tr.Roads.ways[car.goal], car.goal_u]) if car.way.cross < 0 else -1.0
							print("CALL %s %d sent to %s after %.1f s, %.0f m by road%s" % [kind, id, str((c["at"] as Vector3).round()), t, c["far"], ", new" if rs._under[id]["new"] else ""])
					continue
				var car = tr.car_of(c["id"])
				if car == null:
					var wr = world.street.body_no(world.street.WRECK + int(c["id"]))
					print("CALL %s %d is gone after %.1f s%s" % [kind, c["id"], t, ", a wreck at " + str(wr.global_position.round()) if wr != null else ""])
					c["came"] = 999.0
					never += 1
				elif rs._under.has(c["id"]) and rs._under[c["id"]]["there"]:
					c["came"] = t
					times.append(t)
					print("CALL %s %d there after %.1f s, %.1f m from it" % [kind, c["id"], t, car.body.position.distance_to(c["at"])])
				else:
					if OS.get_environment("PIVOT_TELL") == kind and int(t / 2.0) != int((t - 0.1) / 2.0):
						print("CALL     %.0f s: %s, %.1f m/s, on %d (%s) u %.0f of %.0f, off %.1f to %.1f, goal %d u %.0f, cause %d, wait %.1f, let %d" % [t, str(car.body.position.round()), car.v, car.way.no,
							"x" if car.way.cross >= 0 else "lane", car.u, car.way.long, car.off, car.off_to, car.goal, car.goal_u, car.cause, car.wait, car.let_])
					c["slow"] = c["slow"] + 0.1 if car.v < 0.5 else 0.0
					if c["slow"] > 4.0 and not c["told"]:
						c["told"] = true
						var who := ""
						for o in tr.cars:
							if o != car and o.body.position.distance_to(car.body.position) < 16.0:
								who += " | %s %d off %.1f v %.1f on %d%s let %d%s" % [o.kind, o.id, o.off, o.v, o.way.no, "x" if o.way.cross >= 0 else "", o.let_, " stands" if o.stands else ""]
						print("CALL   %s %d stands at %s, on %d (%s) u %.0f of %.0f, off %.1f, cause %d, wait %.1f, let %d%s" % [kind, c["id"], str(car.body.position.round()), car.way.no, "x" if car.way.cross >= 0 else "lane", car.u, car.way.long, car.off, car.cause, car.wait, car.let_, who.left(700)])
					elif c["slow"] <= 0.0:
						c["told"] = false
			if left == 0:
				break
		for kind: String in calls:
			if calls[kind]["came"] < 0.0:
				never += 1
				print("CALL %s %d never came" % [kind, calls[kind]["id"]])
	times.sort()
	print("CALLS DONE %d came, %d never, half of them within %.0f s, the last after %.0f s" % [times.size(), never, times[times.size() / 2] if not times.is_empty() else -1.0, times.back() if not times.is_empty() else -1.0])


## PIVOT_POL=jack,foot,run,car,hide,evict (with PIVOT_POLICE=1): somebody does something they shouldn't, and what the
## police do about it. PIVOT_TELL=1: a line whenever something changes.
func _look_police() -> void:
	var po = world.police
	var tr = world.anchors["traffic"]
	var me = world.local_player()
	var which: String = OS.get_environment("PIVOT_POL") if OS.get_environment("PIVOT_POL") != "" else "jack,foot,run,car,hide,evict"
	if OS.has_environment("PIVOT_CLOCK"):        # (another moment: whoever's on the beat is somewhere else)
		world.time += float(OS.get_environment("PIVOT_CLOCK"))
	var shots := DisplayServer.get_name() != "headless"
	seed(int(OS.get_environment("PIVOT_SEED")) if OS.get_environment("PIVOT_SEED") != "" else 5)
	tr._scenes.set("_next", INF)
	world.hud.visible = false
	_blind(true)
	print("POLICE on %s, %d of them in the traffic" % [str(po.on), tr.cars.filter(func(c): return c.kind == "car_police").size()])
	for what in which.split(","):
		if not (world.hud.get("_sheet") as Dictionary).is_empty():
			await _ticks(480)      # (arrested: they're still on their way to the cell)
		_pol_clean(po, me)
		if what == "drive":
			await _pol_drive(po, me, tr)
			continue
		if what == "cards":
			await _pol_cards(po, me)
			continue
		if what == "jail":
			await _pol_jail(po, me)
			continue
		if what == "beat":
			await _pol_beat(po, me)
			continue
		if what == "heli":
			await _pol_heli(po, me, tr)
			continue
		if what == "block":
			await _pol_block(po, me, tr)
			continue
		if what == "odd":
			await _pol_odd(po, me)
			continue
		var at := Vector3(58, 0.1, 80.6)        # (a pavement in the middle of the town)
		_put(me, at, null)
		await _ticks(40)
		var id: int = me.peer_id
		var drv = null                           # who drives the player's car, if they're in one
		var pv = null
		var ok := false
		var said := {}
		var t0: float = world.time
		var last := 70.0
		var first_seen := -1.0
		var nearest := INF
		var note := ""
		print("POLICE %s" % what)
		match what:
			"jack", "evict":
				var car = null
				if what == "jack":
					for c in tr.cars:
						if c.kind == "car_police" and not c.stands and (car == null or c.body.position.distance_to(at) < car.body.position.distance_to(at)):
							car = c
					if car == null:
						print("  no patrol car about")
						continue
					var b: Basis = car.body.global_basis
					_put(me, car.body.position - b.z * 9.0 + Vector3(0, 0.1, 0), null)
					await _ticks(200)
					_put(me, car.body.global_transform * (Cars.door("car_police", 0) + Vector3(0, 0.1, 0)), car.body.position)
				else:
					po.crime(id, "cop_over", me.global_position)
					for k in 1500:
						await _ticks(1)
						if not po.units.is_empty() and po.units[0].v.seats.has(-1) and po.units[0].v.global_position.distance_to(me.global_position) < 24.0 and absf(po.units[0].v.speed) < 3.0:
							break
					if po.units.is_empty():
						print("  FAIL nobody came")
						continue
					var v = po.units[0].v
					_put(me, v.door_position(0) + Vector3(0, 0.1, 0), v.global_position)
				await _ticks(12)
				print("  at the door: prompt %s" % me.near_truck_prompt())
				me.test_interact = true
				await _ticks(8)
				pv = world.vehicle_of(id)
				print("  %s; stars %s; %d on the ground" % ["at the wheel of a %s" % pv.car_kind if pv != null else "FAIL not in it", str(po.wanted.get(id)), po._floored.size()])
				if pv == null:
					continue
				# off with it, thirty metres
				me.test_drive = Vector3(1, 0, 0)
				await _ticks(150)
				me.test_drive = Vector3(-1, 0, 1)
				await _ticks(70)
				me.test_drive = Vector3.ZERO
				await _ticks(30)
				if not is_instance_valid(pv):
					print("  the car's gone: wanted %s, now in %s at %s" % [str(po.wanted.get(id)), str(world.vehicle_of(id)), str(me.global_position.round())])
					continue
				print("  drove %.0f m, stands at %s" % [pv.global_position.distance_to(at), str(pv.global_position.round())])
				if what == "evict":
					me.test_interact = true
					await _ticks(20)
				last = 60.0
			"foot":
				po.crime(id, "cop_over", me.global_position)
			"run":
				po.crime(id, "cop_car", me.global_position)
				_put(me, at, Vector3(-150, 1.5, 80.6))
				me.test_move = Vector2(0, -1)
				last = 60.0
			"car":
				# (three stars, and somebody at the wheel who knows the way)
				var vi: int = world.vehicles.size()
				var w = tr.Roads.nearest(Vector3(58, 0, 73.3), 12.0)[0]
				var d: Vector3 = w.dir(8.0)
				world._event_all("hijack", [vi, "car_sedan", Color("#C8433A").to_html(), Transform3D(Basis(Vector3.UP, atan2(-d.x, -d.z)), w.at(8.0) + Vector3(0, 0.2, 0)), "test", -1, -1])
				pv = world._vehicle_at(vi)
				pv.seats[0] = id
				world._event_all("seat", [id, 0, vi])
				await _ticks(4)
				me.set_physics_process(false)
				drv = load("res://scripts/chase.gd").new(pv, world)
				drv.most = float(OS.get_environment("PIVOT_SPEED")) if OS.get_environment("PIVOT_SPEED") != "" else 15.0
				po.crime(id, "cop_car", pv.global_position)
				po.crime(id, "cop_over", pv.global_position)
				last = 75.0
			"hide":
				po.crime(id, "cop_over", me.global_position)
				last = 75.0
		var stop := 45.0
		var hidden := -1.0
		var far0: float = 0.0
		var from: Vector3 = me.global_position
		var bumps := 0
		var lines := 0
		var pics := {}
		var next_pic := 0.0
		while world.time - t0 < last and not ok:
			await _ticks(1)
			var t: float = world.time - t0
			var here: Vector3 = pv.global_position if pv != null and world.vehicle_of(id) == pv else me.global_position
			if shots and t > next_pic:
				# (what the player sees, and what it looks like from outside)
				var who: Vector3 = Vector3.INF
				var tag := ""
				for c in po.cops:
					var l: float = c.p.at.distance_to(here)
					if c.state == "run" and l < 13.0 and l > 1.5 and pics.get("officer", 0) < 3:
						who = c.p.at + Vector3(0, 1.2, 0)
						tag = "officer"
				if tag == "":
					for u in po.units:
						var l: float = u.v.global_position.distance_to(here)
						if u.state != "leave" and l < 32.0 and pics.get("car", 0) < (6 if drv != null else 3):
							who = u.v.global_position + Vector3(0, 0.9, 0)
							tag = "car"
				if tag != "":
					pics[tag] = pics.get(tag, 0) + 1
					next_pic = t + (0.5 if tag == "officer" else 2.0 if drv != null else 1.2)
					if drv == null:
						me.test_look_at = who
						await _ticks(2)
						_fp(true)
						await _snap("po_%s_%s_%d_eyes.png" % [what, tag, pics[tag]])
						_fp(false)
					else:
						var f: Vector3 = -pv.global_basis.z
						_shoot_cam(here + f * 7.5 + pv.global_basis.x * 3.0 + Vector3(0, 2.6, 0), here - f * 6.0 + Vector3(0, 0.6, 0), 62.0)
						await _snap("po_%s_%s_%d_out.png" % [what, tag, pics[tag]])
			if drv != null:
				if t < stop:
					if drv.left() < 25.0 or drv.path.is_empty() or drv.tries > 3:
						drv.tries = 0
						for k in 20:
							var w = tr.Roads.ways[randi() % tr.Roads.lanes]
							if tr.Roads.crosses[w.from].town == "city" and w.at(5.0).distance_to(here) > 150.0 and drv.plan(w.at(5.0), w.dir(5.0)):
								break
				else:
					drv.halt = true
				drv.drive(get_physics_process_delta_time())
			if what == "hide" and hidden < 0.0 and not po.cops.is_empty() and t > 2.5:     # (before whoever was on the beat round the corner has got hold of them)
				hidden = t
				print("  %.1f s: away" % t)
				_put(me, Vector3(-640.0, load("res://scripts/isle.gd").height(-640.0, 160.0) + 0.3, 160.0), null)      # (out in the country; there's an officer at the drive-in)
			for u in po.units:
				var d: float = u.v.global_position.distance_to(here)
				nearest = minf(nearest, d)
				if first_seen < 0.0 and d < 40.0:
					first_seen = t
					print("  %.1f s: the first one's 40 m away" % t)
				var k := "%d %s" % [u.no, u.state]
				if not said.has(k):
					said[k] = true
					if OS.get_environment("PIVOT_TELL") != "":
						print("  %.1f s: car %d %s, %.0f m away" % [t, u.no, u.state, d])
			for c in po.cops:
				var k := "c%d %s" % [c.n, c.state]
				if not said.has(k):
					said[k] = true
					if OS.get_environment("PIVOT_TELL") != "":
						print("  %.1f s: officer %d: %s, %.0f m away" % [t, c.n, c.state, c.p.at.distance_to(here)])
			var w: Array = po.wanted.get(id, [0, false])
			var ks := "%d %s" % [w[0], str(w[1])]
			if ks != note:
				note = ks
				print("  %.1f s: %d stars%s" % [t, w[0], ", out of sight" if w[1] else ""])
				if w[0] == 0:
					ok = true
			if OS.get_environment("PIVOT_TELL") != "" and int(t / 4.0) > lines:
				lines = int(t / 4.0)
				var s := "     %.0f s: %s at %s %.1f m/s;" % [t, "they", str(here.round()), po.suspects[id].going.length() if po.suspects.has(id) else 0.0]
				for u in po.units:
					s += " car %d %s %.0f m, %.1f m/s (wants %.1f, %s, %d tries, %.0f left)%s;" % [u.no, u.state, u.v.global_position.distance_to(here), u.v.speed, u.drv.want, "straight" if u.drv.goal.is_finite() else "road", u.drv.tries, minf(u.drv.left(), 9999.0), " sees" if u.line else ""]
				for c in po.cops:
					s += " officer %d %s %.1f m%s%s;" % [c.n, c.state, c.p.at.distance_to(here), " sees" if c.sees else "", " down" if c.p.state != 0 else ""]
					if c.state == "run" and c.p.at.distance_to(here) > 3.0 and c.body.velocity.length() < 0.6:
						s += " (stands at %s, body at %s, mood %s %.1f, floor %s, turn %.2f, stuck %.2f, errand %s, touching %s)" % [str(c.p.at.snapped(Vector3.ONE * 0.1)), str(c.body.global_position.snapped(Vector3.ONE * 0.1)), c.p.mood, c.p.mood_t, c.body.is_on_floor(), c.turn, c.stuck, c.p.errand, str(range(c.body.get_slide_collision_count()).map(func(k): return _pol_what(c.body.get_slide_collision(k).get_collider())))]
				print(s)
		var t1: float = world.time - t0
		var sheet: Dictionary = world.hud.get("_sheet")
		var had: bool = not sheet.is_empty() and Net.now() - float(sheet["t"]) < 3.0
		var right: bool = had if what != "hide" else ok and not had
		print("POLICE %s %s: %.1f s, %s; the nearest car came to %.1f m, %d cars, first near after %.1f s" % [what, "PASS" if right else "FAIL", t1, "caught: %s, $%d" % [str(sheet["charges"]), sheet["fine"]] if had else "gave up" if ok else "still at it", nearest, said.size(), first_seen])
		if shots and had:
			me.test_look_at = null
			await _ticks(40)
			_fp(true)
			await _snap("po_%s_x_sheet.png" % what)
			_fp(false)
		me.set_physics_process(true)
		me.test_move = Vector2.ZERO
		me.test_drive = Vector3.ZERO
		me.test_look_at = null
		await _ticks(30)
	_pol_clean(po, me)
	print("POLICE DONE")


## The helicopter: it comes at three stars, follows a car through the town, loses whoever's under a roof, and flies home again.
func _pol_heli(po, me, tr) -> void:
	var f = world.anchors["air"].copter
	var shots := DisplayServer.get_name() != "headless"
	var id: int = me.peer_id
	var space: PhysicsDirectSpaceState3D = world.get_world_3d().direct_space_state
	_put(me, Vector3(58, 0.1, 80.6), null)
	await _ticks(40)
	var vi: int = world.vehicles.size()
	var w0 = tr.Roads.nearest(Vector3(58, 0, 73.3), 12.0)[0]
	var d0: Vector3 = w0.dir(8.0)
	world._event_all("hijack", [vi, "car_sedan", Color("#C8433A").to_html(), Transform3D(Basis(Vector3.UP, atan2(-d0.x, -d0.z)), w0.at(8.0) + Vector3(0, 0.2, 0)), "test", -1, -1])
	var pv = world._vehicle_at(vi)
	pv.seats[0] = id
	world._event_all("seat", [id, 0, vi])
	await _ticks(4)
	me.set_physics_process(false)
	var drv = load("res://scripts/chase.gd").new(pv, world)
	drv.most = float(OS.get_environment("PIVOT_SPEED")) if OS.get_environment("PIVOT_SPEED") != "" else 17.0
	po.crime(id, "cop_car", pv.global_position)
	po.crime(id, "cop_over", pv.global_position)
	if OS.get_environment("PIVOT_STARS") != "":
		po.suspects[id].heat = float(OS.get_environment("PIVOT_STARS")) + 0.1
		po._count(po.suspects[id])
	var t0: float = world.time
	var came := -1.0
	var there := -1.0
	var least := INF
	var worst := INF
	var ticks := 0
	var saw := 0
	var line := 0
	var pics := 0
	var next_pic := 6.0
	var turn := 0.0
	var yaw_was := 0.0
	while world.time - t0 < (62.0 if shots else 42.0):
		await _ticks(1)
		var t: float = world.time - t0
		var here: Vector3 = pv.global_position
		if drv.left() < 25.0 or drv.path.is_empty() or drv.tries > 3:
			drv.tries = 0
			for k in 20:
				var w = tr.Roads.ways[randi() % tr.Roads.lanes]
				if tr.Roads.crosses[w.from].town == "city" and w.at(5.0).distance_to(here) > 150.0 and drv.plan(w.at(5.0), w.dir(5.0)):
					break
		drv.drive(get_physics_process_delta_time())
		if not po.suspects.has(id) or world.vehicle_of(id) != pv:
			print("  %.1f s: that's over (%s)" % [t, "in the cell" if not world.hud._sheet.is_empty() else "away"])
			break
		if po._heli == 0 or f.body == null:
			continue
		if came < 0.0:
			came = t
			yaw_was = f.yaw
			print("  %.1f s: it's on its way, %.0f m off" % [t, f.body.global_position.distance_to(here)])
		var p: Vector3 = f.body.global_position
		var d := Vector2(p.x - here.x, p.z - here.z).length()
		if there < 0.0 and d < 45.0:
			there = t
			print("  %.1f s: it's here" % t)
		var hit := space.intersect_ray(PhysicsRayQueryParameters3D.create(p, p - Vector3(0, 300, 0), 1, [f.body.get_rid()]))
		var room: float = p.y - (hit["position"].y if not hit.is_empty() else -1.2)
		worst = minf(worst, room)
		turn = maxf(turn, absf(wrapf(f.yaw - yaw_was, -PI, PI)) * 60.0)
		yaw_was = f.yaw
		if there > 0.0:
			ticks += 1
			saw += 1 if po.suspects[id].clear else 0
			least = minf(least, d)
		if int(t / 4.0) > line:
			line = int(t / 4.0)
			var a: float = 0.0
			if f.beam != null and f.aim.is_finite():
				a = f.aim.distance_to(here)
			print("     %.0f s: %.0f m off, %.0f m up, %.0f m of room under it, %.1f m/s (they: %.1f), sees them %s, lamp %.1f m beside them" % [t, d, p.y, room, f.going.length(), pv.speed, po.suspects[id].clear, a])
		if shots and there > 0.0 and t > next_pic and pics < 8:
			next_pic = t + 4.0
			var ahead: Vector3 = -pv.global_basis.z
			if pics % 2 == 0:
				_shoot_cam(here + ahead * 11.0 + pv.global_basis.x * 3.5 + Vector3(0, 1.7, 0), here.lerp(p, 0.45), 78.0)
			else:
				var side: Vector3 = f.body.global_basis.x
				_shoot_cam(p + side * 9.0 + Vector3(0, 3.0, 0) + (p - here).normalized() * 8.0, p.lerp(here, 0.35), 70.0)
			await _snap("po_heli_%d.png" % pics)
			pics += 1
	print("POLICE heli %s: sent after %.1f s, here after %.1f s, nearest %.0f m; saw them %d %% of the time; least room under it %.1f m; turned at most %.1f rad/s" % ["PASS" if there > 0.0 and worst > 5.0 else "FAIL",
		came, there, least, 100 * saw / maxi(1, ticks), worst, turn])
	# under a roof
	if po.suspects.has(id):
		pv.seats[0] = 0
		world._event_all("seat", [id, -1, vi])
		_put(me, Vector3(-197.0, 0.35, 155.6), null)
		po._heli_till = world.time + 60.0
		var t1: float = world.time
		var gone := -1.0
		while world.time - t1 < 40.0 and po.suspects.has(id):
			await _ticks(1)
			if gone < 0.0 and po.wanted.has(id) and po.wanted[id][1]:
				gone = world.time - t1
		print("POLICE heli %s: under a roof they lost sight after %.1f s, gave up %s" % ["PASS" if gone >= 0.0 else "FAIL", gone, "after %.1f s" % (world.time - t1) if not po.suspects.has(id) else "not yet"])
	po._heli_till = 0.0
	var t2: float = world.time
	while world.time - t2 < 60.0 and f.free:
		await _ticks(1)
	print("POLICE heli %s: back on its rounds after %.1f s" % ["PASS" if not f.free else "FAIL", world.time - t2])
	me.set_physics_process(true)
	me.test_move = Vector2.ZERO


## A road block: down a long street with four stars; are they there in time, and what happens then?
func _pol_block(po, me, tr) -> void:
	var shots := DisplayServer.get_name() != "headless"
	var id: int = me.peer_id
	var rounds := int(OS.get_environment("PIVOT_N")) if OS.get_environment("PIVOT_N") != "" else 3
	# (streets one can go straight along for a while)
	var runs := [[Vector3(-150, 0, 201), Vector3(1, 0, 0)], [Vector3(-38, 0, -100), Vector3(0, 0, 1)], [Vector3(270, 0, 73), Vector3(-1, 0, 0)], [Vector3(90, 0, 310), Vector3(0, 0, -1)]]
	for r in rounds:
		_pol_clean(po, me)
		var from: Vector3 = runs[r % runs.size()][0]
		var way: Vector3 = runs[r % runs.size()][1]
		_put(me, from + Vector3(0, 0.1, 0), null)
		await _ticks(20)
		var vi: int = world.vehicles.size()
		var on = tr.Roads.nearest(from, 14.0, way)
		var w0 = on[0]
		var d0: Vector3 = w0.dir(on[1])
		world._event_all("hijack", [vi, "car_sedan", Color("#C8433A").to_html(), Transform3D(Basis(Vector3.UP, atan2(-d0.x, -d0.z)), w0.at(on[1]) + Vector3(0, 0.2, 0)), "test", -1, -1])
		var pv = world._vehicle_at(vi)
		pv.seats[0] = id
		world._event_all("seat", [id, 0, vi])
		await _ticks(4)
		me.set_physics_process(false)
		var drv = load("res://scripts/chase.gd").new(pv, world)
		drv.most = float(OS.get_environment("PIVOT_SPEED")) if OS.get_environment("PIVOT_SPEED") != "" else 17.0
		po.crime(id, "cop_car", pv.global_position)
		po.suspects[id].heat = 4.1
		po._count(po.suspects[id])
		po.suspects[id].since = world.time - 20.0
		po.suspects[id].next = world.time + 25.0        # (only the road block, no chase)
		po._heli_next = INF
		po._block_next = 0.0
		var t0: float = world.time
		var set_up := -1.0
		var walls := 0
		var state := {}
		var slid := 0
		var pics := 0
		var next_pic := 0.0
		var end: Vector3 = from + way * 420.0
		drv.plan(end, way)
		var ends := ""
		while world.time - t0 < 34.0 and ends == "":
			await _ticks(1)
			var t: float = world.time - t0
			var here: Vector3 = pv.global_position
			if po.suspects.has(id):
				po.suspects[id].clear = true
			if drv.left() < 12.0 or drv.path.is_empty():
				ends = "at the end of the street"
			drv.drive(get_physics_process_delta_time())
			for u in po.units:
				if u.state in ["block", "wall", "out"] and u.post.is_finite():
					if set_up < 0.0:
						set_up = t
						print("  %.1f s: a road block %.0f m ahead (at %s)" % [t, here.distance_to(u.post), str(u.post.round())])
					var k := "%d %s" % [u.no, u.state]
					if not state.has(k):
						state[k] = true
						walls += 1 if u.state == "wall" else 0
						print("  %.1f s: car %d %s, %.1f m from its place, stands %.0f degrees across; they're %.0f m off, %.1f m/s" % [t, u.no, u.state, u.v.global_position.distance_to(u.post),
							rad_to_deg((-u.v.global_basis.z).angle_to(u.from)), here.distance_to(u.post), pv.speed])
			if not po._slicks.is_empty():
				var q: Vector3 = po._slicks[-1][0].global_transform.affine_inverse() * here
				if absf(q.x) < 5.6 and absf(q.z) < 3.0:
					slid += 1
			if not po.suspects.has(id):
				ends = "caught" if not world.hud._sheet.is_empty() else "lost"
			elif set_up > 0.0 and t > set_up + 9.0 and absf(pv.speed) < 1.0:
				ends = "stopped"
			if shots and set_up > 0.0 and t > next_pic and pics < 9 and (walls > 0 or t > set_up + 2.0):
				next_pic = t + 0.8
				var at: Vector3 = po.units[0].post if not po.units.is_empty() and po.units[0].post.is_finite() else here
				var f: Vector3 = -pv.global_basis.z
				if pics % 3 == 2:
					_shoot_cam(at + Vector3(0, 9.0, 0) - way * 24.0 + way.cross(Vector3.UP) * 6.0, at - way * 5.0, 60.0)
				else:
					_shoot_cam(here - f * 6.5 + Vector3(0, 2.7, 0), here + f * 10.0 + Vector3(0, 0.6, 0), 70.0)
				await _snap("po_block_%d_%d.png" % [r, pics])
				pics += 1
		print("POLICE block %d %s: set up after %.1f s, %d of %d cars in place; %d ticks on the icing; then: %s after %.1f s, crashes %d" % [r, "PASS" if walls > 0 else "FAIL", set_up, walls, po.units.filter(func(u): return u.post.is_finite()).size(),
			slid, ends if ends != "" else "still going", world.time - t0, pv.crashes])
		me.set_physics_process(true)


## Five stars: the ice cream van and the school bus come too.
func _pol_odd(po, me) -> void:
	var shots := DisplayServer.get_name() != "headless"
	var id: int = me.peer_id
	_put(me, Vector3(58, 0.1, 80.6), null)
	await _ticks(40)
	po.crime(id, "cop_car", me.global_position)
	po.suspects[id].heat = 5.2
	po._count(po.suspects[id])
	po._heli_next = INF
	po._block_next = INF
	var s = po.suspects[id]
	s.next = INF
	for kind in ["ice_cream", "bus_school"]:
		var from = po._round_the_corner(s.at, 60.0, 330.0)
		print("  %s from %s: %s" % [kind, str(from[0].origin.round()) if not from.is_empty() else "nowhere", "there" if not from.is_empty() and po._enlist(from[0], -1, 9.0, s, kind) != null else "FAIL"])
		await _ticks(30)
	var t0: float = world.time
	var most := 0
	var came := {}
	var pics := 0
	var next_pic := 0.0
	var tell := 0.0
	while world.time - t0 < 40.0 and po.suspects.has(id):
		await _ticks(1)
		s.hold = 0.0                      # (nobody's caught in here)
		var t: float = world.time - t0
		if OS.get_environment("PIVOT_TELL") == "2" and t > tell:
			tell = t + 2.0
			for u in po.units:
				print("     %2.0f s %s %s at %s, %.1f m/s (wants %.1f), %.0f m to go, stuck %.1f, tries %d, back %.1f, side %.1f -> %.1f, goal %s, dead end %s" % [t, u.v.car_kind, u.state, str(u.v.global_position.round()), u.v.speed, u.drv.want, u.drv.left(), u.drv.stuck, u.drv.tries, u.drv.back, u.drv.side, u.drv.shift, u.drv.goal.is_finite(), u.drv._dead_end])
		most = maxi(most, po.cops.size())
		for u in po.units:
			if u.state == "out" and not came.has(u.no):
				came[u.no] = t
				print("  %.1f s: the %s is here (%.0f m), siren %s, lights %s, lamp %s" % [t, u.v.car_kind, u.v.global_position.distance_to(me.global_position), u.v.siren != null, u.v.flash, u.v._lamp != null])
				next_pic = t + 0.6
		if shots and not came.is_empty() and t > next_pic and pics < 8:
			next_pic = t + 1.3
			var u = po.units[pics % po.units.size()]
			var at: Vector3 = u.v.global_position
			var side: Vector3 = u.v.global_basis.x * (1.0 if pics % 4 < 2 else -1.0)
			_shoot_cam(at + side * 8.0 - u.v.global_basis.z * 7.0 + Vector3(0, 2.4, 0), at + Vector3(0, 1.2, 0), 68.0)
			await _snap("po_odd_%d.png" % pics)
			pics += 1
	print("POLICE odd %s: %d of 2 came, %d officers on foot at most" % ["PASS" if came.size() == 2 and most >= 7 else "FAIL", came.size(), most])


## What the police put on the screen: the stars, the arrest, a ticket, a doughnut in the face.
func _pol_cards(po, me) -> void:
	var id: int = me.peer_id
	_put(me, Vector3(58, 0.1, 80.6), Vector3(30, 1.6, 74))
	await _ticks(10)
	_fp(true)
	me.test_look_at = Vector3(30, 1.6, 74)
	world._event_all("wanted", [id, 3, false, me.global_position])
	await _ticks(50)
	await _snap("po_cards_1_stars.png")
	world._event_all("wanted", [id, 3, true, me.global_position])
	await _ticks(25)
	await _snap("po_cards_2_lost.png")
	world.hud.splat(7)
	await _ticks(20)
	await _snap("po_cards_3_icing.png")
	await _ticks(60)
	await _snap("po_cards_4_icing.png")
	await _ticks(200)
	world._event_all("busted", [id, [["Borrowing a police car", 1], ["Officer used as a speed bump", 2], ["Making officers run before lunch", 1], ["Taking a short cut through a living room", 3]], 940, 11, 2])
	for k in 4:
		await _ticks(35 if k < 2 else 80)
		await _snap("po_cards_5_busted_%d.png" % k)
	await _ticks(400)
	world._event_all("wanted", [id, 0, false, me.global_position])
	world._event_all("ticket", [id, [["Bumper cars, outside the fair", 2], ["Officer used as a speed bump", 1]], 180, 5])
	for k in 2:
		await _ticks(40)
		await _snap("po_cards_6_ticket_%d.png" % k)
	_fp(false)
	me.test_look_at = null


## A fight in the police station, of all places; and one next to somebody on their beat.
func _pol_beat(po, me) -> void:
	var ppl = world.anchors["people"]
	var pre = load("res://scripts/precinct.gd")
	var id: int = me.peer_id
	var beat: Array = []
	for i in ppl.walkers.size():
		if ppl.walkers[i].kind == "ped_police":
			beat.append(i)
	print("POLICE beat: %d in uniform among the walkers, %s" % [beat.size(), str(beat.filter(func(i): return ppl.walkers[i].path).size()) + " of them walking"])
	var shots := DisplayServer.get_name() != "headless"
	_fp(true)
	for round_ in 2:
		_pol_clean(po, me)
		var key := -1
		if round_ == 0:
			_put(me, pre._in(0.6, -2.2, 0.3), pre._in(-1.0, 0.0, 1.5))
			await _ticks(30)
			for p in ppl._near(me.global_position, 6.0):
				if p.kind == "ped_police":
					key = p.id
		else:
			for i in beat:
				if ppl.walkers[i].path and ppl.place_of(ppl.walkers[i]).y < 1.0:
					key = i
					break
			var at: Vector3 = ppl.place_of(ppl.walkers[key])
			_put(me, at + Vector3(1.0, 0.1, 0.4), at + Vector3(0, 1.5, 0))
			await _ticks(20)
			at = ppl.place_of(ppl.walkers[key])
			_put(me, at + Vector3(1.0, 0.1, 0.4), at + Vector3(0, 1.5, 0))
			await _ticks(3)
		if key < 0:
			print("  FAIL nobody to hit")
			continue
		var p0 = ppl.walkers[key] if key < ppl.walkers.size() else null
		var d: Vector3 = p0.at - me.global_position
		world._do_punch(id, "ped", key, Vector3(d.x, 0, d.z).normalized())
		var t0: float = world.time
		var most := 0
		var caught := -1.0
		var first := -1.0
		for k in 1500:
			await _ticks(1)
			var n: int = po.cops.filter(func(c): return c.post >= 0).size()
			if n > most:
				most = n
				first = world.time - t0 if first < 0.0 else first
			if shots and k in [30, 75, 120]:
				await _snap("po_beat_%d_%d.png" % [round_, k])
			if po.cell.size() > 0 and me.global_position.distance_to(po.cell[0]) < 1.6 and k > 60:
				caught = world.time - t0
				break
		print("POLICE beat %d %s: %d of them joined in, the first after %.1f s, in the cell after %.1f s; walkers off their beat: %d, stars %s" % [round_, "PASS" if most > 0 and caught > 0.0 else "FAIL", most, first, caught, beat.filter(func(i): return ppl.walkers[i].duty > 0).size(), str(po.wanted)])
		await _ticks(200)
	# are they back where they belong?
	_put(me, Vector3(-900, 40, 300), null)
	me.set_physics_process(false)
	await _ticks(60 * 24)
	var left: Array = beat.filter(func(i): return ppl.walkers[i].duty > 0)
	print("POLICE beat: %d still off their beat after 24 s %s" % [left.size(), str(left.map(func(i): return [i, ppl.walkers[i].duty]))])
	me.set_physics_process(true)
	_fp(false)


## Arrested for real: do you wake up in the cell, and does one get out of there on foot?
func _pol_jail(po, me) -> void:
	print("POLICE jail")
	_put(me, Vector3(58, 0.1, 80.6), null)
	await _ticks(20)
	po.crime(me.peer_id, "cop_over", me.global_position)
	var got := false
	for k in 3600:
		await _ticks(1)
		if po.cell.is_empty():
			break
		if me.global_position.distance_to(po.cell[0]) < 1.6:
			got = true
			break
	var shots := DisplayServer.get_name() != "headless"
	print("POLICE jail %s: woke up at %s, the cell's at %s" % ["PASS" if got else "FAIL", str(me.global_position.round()), str(po.cell)])
	if not got:
		return
	var pre = load("res://scripts/precinct.gd")
	if shots:
		_fp(true)
		await _ticks(12)
		await _snap("po_jail_0.png")
	await _ticks(200)
	var way := [Vector2(7.0, 0.6), Vector2(6.85, -3.6), Vector2(6.2, -4.2), Vector2(3.8, -4.2), Vector2(0.0, -4.4), Vector2(0.0, -8.2), Vector2(0.0, -12.0), Vector2(0.0, -20.5)]
	var n := 0
	for w: Vector2 in way:
		var to: Vector3 = pre._in(w.x, w.y, 0.3)
		var near := INF
		for k in 420:
			var d: Vector3 = to - me.global_position
			d.y = 0.0
			near = minf(near, d.length())
			if d.length() < 0.35:
				break
			me.test_look_at = to + Vector3(0, 1.5, 0) if d.length() > 0.8 else me.test_look_at
			me.test_move = Vector2(0, -1)
			await _ticks(1)
		me.test_move = Vector2.ZERO
		n += 1
		print("  %s to %s: %.2f m off, at height %.2f" % ["PASS" if near < 0.4 else "FAIL", str(w), near, me.global_position.y])
		if near >= 0.4:
			for k in me.get_slide_collision_count():
				var b = me.get_slide_collision(k).get_collider()
				print("    against %s %s" % [b.get_path() if b != null else "?", str(b.get_meta_list()) if b != null else ""])
			break
		if shots:
			await _snap("po_jail_%d.png" % n)
	me.test_look_at = null
	if shots:
		_fp(false)


func _pol_what(b) -> String:
	var k = b.get("kind") if b.get("kind") != null else b.get_meta("kind", "")
	return "%s%s at %s" % [str(k) if str(k) != "" else String(b.name).rstrip("0123456789@"), " (traffic)" if b.has_meta("traffic") else " (wreck)" if b.get_parent().name == "Traffic" else "", str(b.global_position.round())]


## How well do they drive? Five of them, a minute through the town, with nobody to catch.
func _pol_drive(po, me, tr) -> void:
	_put(me, Vector3(-198, 0.1, 210), null)
	var n: int = int(OS.get_environment("PIVOT_N")) if OS.get_environment("PIVOT_N") != "" else 5
	var secs := 60.0
	var us: Array = []
	var s = po.Suspect.new()
	s.id = -77
	for k in n:
		var w = tr.Roads.ways[randi() % tr.Roads.lanes]
		while w.closed or w.long < 30.0 or tr.Roads.crosses[w.from].town != "city" or us.any(func(e): return e["v"].global_position.distance_to(w.at(12.0)) < 25.0) or tr._on[w.no].any(func(o): return absf(o.u - 12.0) < 9.0):
			w = tr.Roads.ways[randi() % tr.Roads.lanes]
		var d: Vector3 = w.dir(12.0)
		var u = po._enlist(Transform3D(Basis(Vector3.UP, atan2(-d.x, -d.z)), w.at(12.0)), -1, 5.0, s)
		po.units.erase(u)          # (we do the thinking)
		u.drv.most = 21.0
		us.append({"u": u, "v": u.v, "way": 0.0, "was": u.v.global_position, "still": 0.0, "longest": 0.0, "where": Vector3.ZERO, "tries": 0, "had": 0, "to": Vector3.INF, "there": 0, "with": {}, "late": 0.0})
	var t0: float = world.time
	while world.time - t0 < secs:
		await _ticks(1)
		var dt := get_physics_process_delta_time()
		for e in us:
			var v = e["v"]
			var drv = e["u"].drv
			if not is_instance_valid(v) or v.burnt:
				continue
			po._shown(e["u"])
			e["u"].n += 1
			if drv.path.is_empty() or drv.left() < 14.0:
				e["there"] += 1 if not drv.path.is_empty() else 0
				for k in 40:
					var w = tr.Roads.ways[randi() % tr.Roads.lanes]
					if not w.closed and tr.Roads.crosses[w.from].town == "city" and w.at(5.0).distance_to(v.global_position) > 170.0 and drv.plan(w.at(5.0), w.dir(5.0)):
						break
			drv.halt = false
			drv.drive(dt)
			# (how did it get off the road?)
			var tr_: Array = e.get_or_add("trace", [])
			if e["u"].n % 15 == 0 and not drv.path.is_empty():
				var wy = tr.Roads.ways[drv.path[drv.leg]]
				tr_.append("%.1f:%s%s %.0f/%.0f v%.1f w%.1f s%.1f/%.1f b%.2f r%.0f lim%.1f st%.1f th%.1f" % [world.time - t0, "x" if wy.cross >= 0 else "", ("%+.1f" % wy.turn) if wy.cross >= 0 else str(wy.no), drv.u, wy.long, v.speed, drv.want, drv.side, drv.shift, drv._bend, minf(drv._room, 99.0), minf(drv._limit, 99.0), v.steer_input, v.throttle])
				if tr_.size() > 14:
					tr_.pop_front()
			var off: bool = absf(drv.side) > 3.4 and drv.side > 0.0
			if off and not e.get("off", false) and OS.get_environment("PIVOT_TELL") == "2":
				print("     %.1f s: car %d is off the road at %s, heading %s, wheels down %d\n        %s" % [world.time - t0, e["u"].no, str(v.global_position.round()), str((-v.global_basis.z).snapped(Vector3.ONE * 0.1)), v._grounded, "\n        ".join(PackedStringArray(tr_))])
			e["off"] = off
			var step: float = v.global_position.distance_to(e["was"])
			e["way"] += step
			e["was"] = v.global_position
			if step < 0.012:
				e["still"] += dt
				if e["still"] > e["longest"]:
					e["longest"] = e["still"]
					e["where"] = v.global_position
			else:
				e["still"] = 0.0
			if drv.tries != e["had"]:
				if drv.tries > e["had"]:
					e["tries"] += 1
					var hits: Array = v.get_colliding_bodies().map(_pol_what)
					if OS.get_environment("PIVOT_TELL") != "":
						if OS.get_environment("PIVOT_TELL") == "3":
							print("        " + "\n        ".join(PackedStringArray(e.get("trace", []))))
						print("     %.1f s: car %d backs up at %s, wants %.1f, shift %.1f, side %.1f, on %s, touching %s" % [world.time - t0, e["u"].no, str(v.global_position.round()), drv.want, drv.shift, drv.side, "x" if tr.Roads.ways[drv.path[drv.leg]].cross >= 0 else "lane %d" % drv.path[drv.leg], str(hits)])
				e["had"] = drv.tries
			for b in v.get_colliding_bodies():
				if v.crashes > e["with"].size():
					e["with"]["%.0f s %s" % [world.time - t0, _pol_what(b)]] = true
	var all := 0.0
	var tries := 0
	var knocks := 0
	for e in us:
		var v = e["v"]
		if not is_instance_valid(v):
			continue
		all += e["way"] / secs / us.size()
		tries += e["tries"]
		knocks += v.crashes
		print("  car %d: %.0f m, %.1f m/s, there %d times, backed up %d times, %d knocks, stood still %.1f s at %s, wear %.2f%s; %s" % [e["u"].no, e["way"], e["way"] / secs, e["there"], e["tries"], v.crashes, e["longest"], str(e["where"].round()), v.wear(), " BURNT" if v.burnt else "", str(e["with"].keys())])
	print("POLICE drive: %.1f m/s, backed up %d times, %d knocks, %d wrecks in the street" % [all, tries, knocks, world.street._bodies.keys().filter(func(no): return no >= 1000).size()])
	for e in us:
		po._drop(e["u"])
		world._event_all("unhijack", [e["u"].no])


## Nobody's done anything, and nobody's after anybody.
func _pol_clean(po, me) -> void:
	for s in po.suspects.values():
		po._clean(s)
	for c in po.cops.duplicate():
		po._off_duty(c, false)
		world._event_all("copin", [c.n])
	for u in po.units.duplicate():
		po._drop(u)
		world._event_all("unhijack", [u.no])
	po._floored.clear()
	world.hud.set("_sheet", {})
	var v = world.vehicle_of(me.peer_id)
	if v != null:
		var seat: int = v.seat_of(me.peer_id)
		v.seats[seat] = 0
		v.throttle = 0.0
		v.handbrake = true
		world._event_all("seat", [me.peer_id, -1, world._index_of(v)])
	me.stun_left = 0.0
	me.test_drive = Vector3.ZERO
	me.set_physics_process(true)


func _look_rescue() -> void:
	var tr = world.anchors["traffic"]
	var ppl = world.anchors["people"]
	var rs = tr.rescue
	var shots := DisplayServer.get_name() != "headless"
	var which: String = OS.get_environment("PIVOT_RESCUE") if OS.get_environment("PIVOT_RESCUE") != "" else "medic,hose,report"
	var me = world.local_player()
	me.set_physics_process(false)
	world.hud.visible = false
	tr._scenes.set("_next", INF)
	seed(int(OS.get_environment("PIVOT_SEED")) if OS.get_environment("PIVOT_SEED") != "" else 5)
	_blind(true)
	for what in which.split(","):
		var at := Vector3.ZERO
		var key := ""
		var hurt = null
		me.global_position = Vector3(58, 0.1, 82)
		await _ticks(90)
		if what == "medic":
			for p in ppl._near(me.global_position, 60.0):
				if p.path and p.state == 0 and not p.kind in ppl.QUICK and p.pet == null and not (tr.Roads.nearest(p.at, 12.0) as Array).is_empty():
					hurt = p
					break
			at = hurt.at
			hurt.hurt = 0.8
			ppl.knock(hurt, Vector3(0, 2.6, 5.0), 4.0, "", 1.0)
			await _ticks(60)
			rs.wanted("ambulance", hurt.at, "medic", "", 1.0)
		elif what == "hose":
			var near = null
			for b in get_tree().get_nodes_in_group("parked_cars"):
				if near == null or b.global_position.distance_to(me.global_position) < near.global_position.distance_to(me.global_position):
					near = b
			key = "s%d" % near.no
			at = near.global_position
			world.boom.light(key, 3, 1.0)
		else:
			var c = null
			for o in tr.cars:
				if not o.big and o.way.cross < 0 and o.v > 5.0 and o.way.no < 300 and (c == null or o.body.position.distance_to(me.global_position) < c.body.position.distance_to(me.global_position)):
					c = o
			at = c.body.position
			var xf: Transform3D = c.body.global_transform
			for i in 6:
				tr._scenes.set("_next", INF)
				rs._calls.clear()
				rs._seen.clear()
				if i == 0:
					world.wreck_traffic(c.id, xf, -xf.basis.z * 3.0, Vector3(0, 0.6, 0), xf * Vector3(0, 0.6, -2.0), xf.basis.z, 7.0, 77)
			rs.wanted("car_police", at, "report", "", 1.0)
		me.global_position = at + Vector3(9, 0.1, 9)
		_shoot_cam(at + Vector3(9, 4.2, 9), at + Vector3(0, 0.7, 0), 62.0)
		var t0: float = world.time
		print("RESCUE %s at %s%s" % [what, str(at.round()), (": %s, hurt" % hurt.kind) if hurt != null else ""])
		var car = null
		var came := -1.0
		var said := {}
		var shot := 0
		var gone_at := -1.0
		var ok := {}
		while world.time - t0 < 150.0:
			await _ticks(3)
			var t: float = world.time - t0
			if car == null:
				for id in rs._under:
					var e: Dictionary = rs._under[id]
					if e["what"] == what:
						car = tr.car_of(id)
						print("  %.1f s: %s %d comes, %s, %.0f m away" % [t, car.kind, id, "a new one" if e["new"] else "one of the traffic", car.body.position.distance_to(at)])
				continue
			if came < 0.0 and OS.get_environment("PIVOT_TELL") != "" and int(t / 2.0) != int((t - 0.05) / 2.0):
				var left := 0.0
				var k: int = car.leg
				while tr.Roads.ways[car.tour[k]].no != car.goal and left < 2000.0 and car.goal >= 0:
					left += tr.Roads.ways[car.tour[k]].long
					k = (k + 1) % car.tour.size()
				print("     %.0f s: %s, %.1f m/s, %.0f m to go, on %d (%s) u %.0f of %.0f, off %.1f, cause %d, waits %.1f, let %d" % [t, str(car.body.position.round()), car.v, left + car.goal_u - car.u, car.way.no, "x" if car.way.cross >= 0 else "lane", car.u, car.way.long, car.off, car.cause, car.wait, car.let_])
			if came < 0.0 and rs._under.has(car.id) and rs._under[car.id]["there"]:
				came = t
				print("  %.1f s: there, %.1f m from it" % [t, car.body.position.distance_to(at)])
				var c: Vector3 = car.body.position
				var mid := c.lerp(at, 0.62)
				var s := _clear_view(mid, (at - c).cross(Vector3.UP).normalized(), 8.5, 3.6)
				_shoot_cam(mid + s * 8.5 + Vector3(0, 3.6, 0), mid + Vector3(0, 0.8, 0), 66.0)
				me.global_position = mid + s * 9.0
			if hurt != null and OS.get_environment("PIVOT_TELL") != "":
				var k := "%s %d" % [hurt.mood if hurt.mood_t > 0.0 else "-", hurt.state]
				if not said.has(k):
					said[k] = true
					print("  %.1f s: the one who's hurt: %s, state %d, waits %.0f" % [t, hurt.mood if hurt.mood_t > 0.0 else "-", hurt.state, hurt.waits])
			for i in car.out:
				var p = car.out[i]
				var k := "%d %d %s" % [i, p.acts.size(), p.mood if p.mood_t > 0.0 else "walks"]
				if not said.has(k):
					said[k] = true
					if OS.get_environment("PIVOT_TELL") != "":
						print("  %.1f s: %s %d: %s, %d to go, %.1f m from it" % [t, p.kind, i, p.mood if p.mood_t > 0.0 else "walks", p.acts.size(), p.at.distance_to(hurt.at if hurt != null else at)])
			if hurt != null and came >= 0.0 and hurt.waits <= 0.0 and hurt.state == 0 and not hurt.mood in ["dazed", "kneel"] and not ok.has("up"):
				ok["up"] = t
			if what == "hose":
				if not rs._hoses.is_empty() and not (rs._hoses[0]["wet"] as Array).is_empty() and not ok.has("water"):
					ok["water"] = t
				var burns := 0
				var n = world.boom.thing(key)
				for ch in n.get_children():
					if String(ch.name).begins_with("Afterburn"):
						for q in ch.get_children():
							if q is GPUParticles3D and q.emitting:
								burns += 1
				if burns > 0:
					ok["burnt"] = t
				elif ok.has("burnt") and not ok.has("out"):
					ok["out"] = t
			if shots and came >= 0.0 and shot < 7 and t - came > [0.3, 3.0, 5.0, 7.0, 10.0, 13.0, 17.0][shot]:
				await _snap("re_%s_%d.png" % [what, shot])
				shot += 1
			if came >= 0.0 and car.out.is_empty() and not car.stands and gone_at < 0.0:
				gone_at = t
				print("  %.1f s: off it goes, called %s, hoses %d" % [t, str(car.called), rs._hoses.size()])
			if gone_at >= 0.0 and (tr.car_of(car.id) == null or not car.sent) or t - came > 95.0 and came > 0.0:
				print("  %.1f s: %s" % [t, "gone from the map" if tr.car_of(car.id) == null else "one of the traffic again" if not car.sent else "still about, %.0f m away" % car.body.position.distance_to(at)])
				break
		var good: bool = came >= 0.0 and gone_at >= 0.0 and (what != "medic" or ok.has("up")) and (what != "hose" or ok.has("water") and ok.has("out"))
		print("RESCUE %s %s %s" % [what, "PASS" if good else "FAIL", str(ok)])
	_blind(false)
	print("RESCUE DONE")


## The side of `mid` from which it can be seen best, `far` away and `high` above the ground (`like`: if there's a choice).
func _clear_view(mid: Vector3, like: Vector3, far: float, high: float) -> Vector3:
	var space: PhysicsDirectSpaceState3D = world.get_world_3d().direct_space_state
	var woods = world.anchors.get("woods")
	var best := like
	var most := -INF
	var trees: Array = []
	if woods != null:
		for e: Array in woods.planted:
			if (e[1] as Vector3).distance_to(mid) < far + 4.0:
				trees.append(e[1])
	for i in 24:
		var d := like.rotated(Vector3.UP, i * TAU / 24.0)
		var got := d.dot(like) * 0.5
		var eye := mid + d * far + Vector3(0, high, 0)
		var hit := space.intersect_ray(PhysicsRayQueryParameters3D.create(mid + Vector3(0, 1.2, 0), eye + d * 0.6, 1 | 2))
		if not hit.is_empty():
			got -= 6.0 * (1.0 - mid.distance_to(hit["position"]) / far)
		for k in 7:
			var q := (mid + Vector3(0, 1.2, 0)).lerp(eye, 0.3 + k * 0.12)
			if woods != null:
				got -= 3.0 * float(woods.thick(Vector3(q.x, mid.y, q.z)))
			for t: Vector3 in trees:
				if Vector2(t.x - q.x, t.z - q.z).length() < 2.8:
					got -= 1.0
		if got > most:
			most = got
			best = d
	return best


static func _boxes_meet(a: Transform3D, aw: float, al: float, b: Transform3D, bw: float, bl: float) -> bool:
	var d := Vector2(b.origin.x - a.origin.x, b.origin.z - a.origin.z)
	var ax := Vector2(a.basis.x.x, a.basis.x.z).normalized()
	var az := Vector2(a.basis.z.x, a.basis.z.z).normalized()
	var bx := Vector2(b.basis.x.x, b.basis.x.z).normalized()
	var bz := Vector2(b.basis.z.x, b.basis.z.z).normalized()
	for n: Vector2 in [ax, az, bx, bz]:
		if absf(d.dot(n)) > absf(ax.dot(n)) * aw + absf(az.dot(n)) * al + absf(bx.dot(n)) * bw + absf(bz.dot(n)) * bl:
			return false
	return true


## PIVOT_LOOK=drivers (with --freeroam): who's at the wheel out there, dragging one of them out,
## a punch or two in the street, a crash, and changing seats (writes drv_*.png).
func _look_drivers() -> void:
	var p = world.local_player()
	var only := OS.get_environment("PIVOT_DRV")
	var tr = world.anchors["traffic"]
	var ppl = world.anchors["people"]
	world.hud.visible = false
	var shot := 0
	if only == "" or "cars" in only:
		_fp(false)
		for n in 6:
			var car = tr.cars[n * 5 % tr.cars.size()]
			var body: Node3D = car["body"]
			p.global_position = body.global_position + Vector3(0, 40, 0)
			p.set_physics_process(false)
			for i in 3:
				_shoot_cam(body.global_transform * Vector3(-1.6, 1.55, -4.6), body.global_transform * Vector3(-0.1, 1.05, 0.0), 38.0)
				await _frames(1)
			await _shot("drv_1_%d.png" % n)
			if n == 1:
				_shoot_cam(body.global_transform * Vector3(-2.6, 1.5, -0.6), body.global_transform * Vector3(-0.1, 1.05, -0.1), 40.0)
				await _shot("drv_1_side.png")
		p.set_physics_process(true)
	if "big" in only:
		# the big ones, out on their rounds: from the pavement, a third along and from behind
		_fp(false)
		p.set_physics_process(false)
		var n := 0
		for car in tr.cars:
			var kd := OS.get_environment("PIVOT_KIND")
			if car["kind"] != kd if kd != "" else not load("res://scripts/cars.gd").KINDS[car["kind"]].has("big"):
				continue
			var body: Node3D = car["body"]
			var half: float = car["reach"]
			print("BIG %d %s crew %s" % [car["id"], car["kind"], str(tr.crew_of(car["id"], car["kind"]))])
			p.global_position = body.global_position + Vector3(0, 40, 0)
			for view in 2:
				for i in 3:
					var from := Vector3(-4.2, 1.9, -half - 3.0) if view == 0 else Vector3(4.4, 2.1, half * 0.35)
					var to := Vector3(0.2, 1.4, -half * 0.35) if view == 0 else Vector3(0.0, 1.5, -half * 0.3)
					_shoot_cam(body.global_transform * from, body.global_transform * to, 62.0)
					await _frames(1)
				await _shot("big_%02d_%s_%d.png" % [n, car["kind"], view])
			n += 1
			if n >= (3 if kd != "" else 8):
				break
		p.set_physics_process(true)
	if only == "" or "jack" in only:
		var best = null
		for car in tr.cars:
			if OS.get_environment("PIVOT_KIND") != "" and car["kind"] != OS.get_environment("PIVOT_KIND"):
				continue
			if best == null or (car["body"] as Node3D).global_position.length() < (best["body"] as Node3D).global_position.length():
				best = car
		var body: Node3D = best["body"]
		best.stands = true
		best.till = world.time + 6.0
		print("JACK car %d %s crew %s" % [best["id"], best["kind"], str(tr.crew_of(best["id"], best["kind"]))])
		_put(p, body.global_transform * Vector3(-1.75, 0.2, 0.2), body.global_position + Vector3(0, 1, 0))
		_fp(false)
		var spot: Vector3 = load("res://scripts/cars.gd").door(best["kind"])
		var look := func() -> void:
			_put(p, body.global_transform * (spot + Vector3(0, 0.2, 0)), body.global_position + Vector3(0, 1, 0))
			var s := signf(spot.x)
			_shoot_cam(body.global_transform * (spot + Vector3(s * 4.2, 2.1, -3.4)), body.global_transform * (spot + Vector3(s * 0.4, 0.8, 0.6)), 56.0)
		look.call()
		world.hud.visible = false
		await _secs(0.25)
		look.call()
		await _shot("drv_2_before.png")
		p.test_interact = true
		for k in 6:
			await _secs(0.35 if k < 3 else 1.2)
			await _shot("drv_2_%d.png" % k)
		var v = world.vehicle_of(p.peer_id)
		print("JACK in ", v, " seat ", p.seat)
		if v != null:
			world.request_seat()
			await _secs(0.4)
			print("SEAT now ", p.seat, " ", v.seats)
			await _shot("drv_3_seat.png")
			world.request_seat()
			await _secs(0.3)
			print("SEAT now ", p.seat, " ", v.seats)
			p.test_interact = true
			await _secs(0.4)
	if only == "" or "punch" in only:
		var got = null
		var bd := INF
		for w in ppl.walkers:
			if not w.path or w.kind != ("ped_punk" if "punk" in only else "ped_business"):
				continue
			var c: Vector3 = w.crowd.center
			if c.length() < bd:
				bd = c.length()
				got = w
		p.global_position = got.crowd.center + Vector3(0, 30, 0)
		_shoot_cam(got.crowd.center + Vector3(0, 12, 1), got.crowd.center, 60.0)
		await _secs(0.4)
		var f := Vector3(-sin(got.yaw), 0, -cos(got.yaw))
		_put(p, got.at + f * 1.25 + Vector3(0, 0.1, 0), got.at + Vector3(0, 1.2, 0))
		_fp(false)
		world.hud.visible = false
		var right := f.cross(Vector3.UP)
		await _ticks(2)          # (their own camera has to turn first)
		_put(p, got.at + f * 1.25 + Vector3(0, 0.1, 0), got.at + Vector3(0, 1.2, 0))
		await _frames(1)
		for k in 9:
			if k in [0, 3]:
				var id: int = ppl.in_front(p.global_position, got.at - p.global_position)
				print("PUNCH in front: ", id, " want ", got.id, " state ", got.state, " hits ", got.hits)
				p._punch()
			_shoot_cam(got.at + right * 3.6 + f * 0.6 + Vector3(0, 1.5, 0), got.at + f * 0.5 + Vector3(0, 0.95, 0), 50.0)
			await _secs(0.12 if k in [0, 3, 4] else 0.4)
			await _shot("drv_4_%d.png" % k)
			if k in [0, 3]:
				print("PUNCH %s: %d hits, state %d, %s" % ["PASS" if got.hits == [1, 0, 0, 2][k] else "FAIL", got.hits, got.state, got.mood])
			if k == 2:
				_put(p, got.at + (p.global_position - got.at).normalized() * 1.2, got.at + Vector3(0, 1.2, 0))
	if only == "" or "crash" in only:
		var car = tr.cars[7]
		var body: Node3D = car["body"]
		var xf := body.global_transform
		p.global_position = xf.origin + Vector3(0, 40, 0)
		p.set_physics_process(false)
		_fp(false)
		world.hud.visible = false
		for k in 2:
			_shoot_cam(xf * Vector3(-5.0, 2.4, -7.0), xf * Vector3(0, 0.8, -1.0), 52.0)
			await _frames(2)
		var hard := 16.0 if "hard" in only else 7.0
		_ram(car, body.global_basis.z * hard)
		for k in 7:
			await _secs(0.25 if k < 3 else 0.9)
			await _shot("drv_5_%d.png" % k)
		p.set_physics_process(true)


## PIVOT_LOOK=people: a walk round the town to see who's about (PIVOT_N pictures, PIVOT_PEOPLE: from which block on)
func _look_people() -> void:
	var ppl = world.anchors["people"]
	# a walk round the town: the liveliest street of every sort, from eye height
	var want := OS.get_environment("PIVOT_PEOPLE")
	var spots: Array = []
	for c in ppl.crowds:
		if c.length <= 0.0:
			continue
		var kinds := {}
		for p in c.people:
			kinds[p.kind] = true
		spots.append([kinds.size(), c])
	print("CROWD %d people in %d places" % [ppl.walkers.size(), ppl.crowds.size()])
	var n := int(OS.get_environment("PIVOT_N")) if OS.get_environment("PIVOT_N") != "" else 8
	var step := maxi(1, spots.size() / n)
	for k in n:
		var c = spots[(k * step + (int(want) if want != "" else 0)) % spots.size()][1]
		_shoot_cam(c.center + Vector3(0, 30, 0), c.center, 60.0)
		await _frames(6)
		# in front of whoever has the most company
		var best = null
		var most := -1.0
		for p in c.people:
			var near := 0.0
			for q in ppl._near(p.at, 14.0):
				near += 1.0 / (1.0 + q.at.distance_to(p.at) * 0.1)
			if near > most:
				most = near
				best = p
		var fwd := Vector3(-sin(best.yaw), 0, -cos(best.yaw))
		var eye: Vector3 = best.at + fwd * 5.0 + Vector3(-fwd.z, 0, fwd.x) * 1.6 + Vector3(0, 1.6, 0)
		_shoot_cam(eye, best.at + Vector3(0, 1.0, 0) - fwd * 1.0, 58.0)
		await _secs(0.25)
		await _shot("look_people_%02d.png" % k)


## PIVOT_LOOK=interior: the lobby, the stairwell, the corridor and Apt 9 (look_in_*.png)
## PIVOT_ENV=glow_bloom:0.03,glow_hdr_threshold:1.6 tries other settings of the environment.
func _try_env() -> void:
	for e in OS.get_environment("PIVOT_ENV").split(",", false):
		var kv := e.split(":")
		if kv[0] == "shine":
			for m in Art._mats.values():
				if m is StandardMaterial3D and m.has_meta("tex") and not Art.SHINE.has(m.get_meta("tex")):
					m.metallic_specular = float(kv[1])
			continue
		world._env.set(kv[0], float(kv[1]))


## PIVOT_LOOK=fronts: a pane of every kind you can look into (shops, the diner, the hotel, MEGA
## MART...), two of each, from the pavement; then streets with houses. PIVOT_KINDS=1,2 picks.
func _look_fronts() -> void:
	var by_kind := {}
	for mi: Array in load("res://scripts/tiles.gd").shop_list:
		var k: int = mi[1][1]
		var w: float = mi[1][0]
		var key := "%d_%s" % [k, "big" if w > 3.4 or absf(w - 1.3) < 0.02 or absf(w - 1.5) < 0.02 else "shop"]
		if not by_kind.has(key):
			by_kind[key] = []
		by_kind[key].append(mi)
	var only := OS.get_environment("PIVOT_KINDS")
	var keys := by_kind.keys()
	keys.sort()
	for key in keys:
		print("  panes %s: %d" % [key, by_kind[key].size()])
		if only != "" and not String(key).split("_")[0] in only.split(","):
			continue
		var list: Array = by_kind[key]
		for j in mini(2, list.size()):
			var g: Transform3D = list[(j * (list.size() / 2)) % list.size()][0]
			var n: Vector3 = g.basis.z.normalized()
			var t: Vector3 = g.basis.x.normalized()
			var w: float = list[(j * (list.size() / 2)) % list.size()][1][0]
			var from := g.origin + n * (4.0 + w * 0.7) + t * 1.2
			from.y = 1.7
			_shoot_cam(from, g.origin + Vector3(0, 0.35, 0), 66.0)
			await _frames(5)
			await _shot("look_front_%s_%d.png" % [key, j])
	_check("panes with a room behind them", by_kind.size() >= 9, str(keys))


## PIVOT_LOOK=walkup: the walk-up inside and out, and the places that got real signs. Which:
## PIVOT_VIEWS=front,yard,... (all by default).
func _look_walkup() -> void:
	var City = load("res://scripts/city.gd")
	var pk: Vector3 = City.PICKUP
	var views := [
		["front", Vector3(-2.5, 3.2, 20.0), Vector3(-3.5, 4.6, 0.0), 62.0],
		["front_left", Vector3(-15.0, 1.7, 12.5), Vector3(-23.0, 4.5, 0.0), 68.0],
		["front_right", Vector3(4.0, 1.7, 12.0), Vector3(12.0, 4.5, 0.0), 68.0],
		["door", Vector3(1.6, 1.65, 4.6), Vector3(0.2, 1.7, -0.5), 62.0],
		["wall_left", Vector3(-7.6, 1.65, 4.6), Vector3(-9.2, 1.9, 0.0), 62.0],
		["flat_window_out", Vector3(-8.4, 1.7, 7.5), Vector3(-8.5, 5.0, 0.0), 50.0],
		["lobby", Vector3(0.0, 1.6, -0.6), Vector3(-0.6, 1.4, -8.4), 72.0],
		["lobby_ne", Vector3(-3.4, 1.6, -1.6), Vector3(4.2, 1.5, -8.4), 70.0],
		["lobby_nw", Vector3(3.6, 1.6, -1.4), Vector3(-4.6, 1.5, -8.2), 70.0],
		["stairs_up", Vector3(3.8, 1.6, -7.8), Vector3(3.6, 2.6, -14.0), 72.0],
		["landing_window", Vector3(2.6, 3.2, -12.9), Vector3(2.5, 3.2, -16.0), 66.0],
		["stairs_top", Vector3(1.2, 3.2, -13.8), Vector3(1.2, 4.9, -8.0), 72.0],
		["corridor", Vector3(2.2, 4.8, -6.5), Vector3(-5.0, 4.4, -6.5), 74.0],
		["corridor_back", Vector3(-4.4, 4.8, -6.9), Vector3(2.6, 4.6, -5.4), 74.0],
		["flat_window", Vector3(-7.6, 4.85, -4.2), Vector3(-9.4, 4.7, 0.0), 74.0],
		["flat_look_out", Vector3(-9.9, 4.85, -1.1), Vector3(-10.3, 4.0, 6.0), 70.0],
		["flat", Vector3(-5.7, 4.9, -9.2), Vector3(-10.5, 4.2, -1.0), 76.0],
		["roof", Vector3(12.0, 26.0, 20.0), Vector3(-3.0, 6.0, -8.0), 60.0],
		["yard", Vector3(-6.0, 24.0, -40.0), Vector3(-3.0, 3.0, -12.0), 60.0],
		["works", Vector3(-15.5, 1.7, 8.6), Vector3(-24.0, 1.0, 5.6), 60.0],
		["lawn", pk + Vector3(-3.0, 1.7, -14.0), pk + Vector3(0.5, 1.6, 0.0), 66.0],
		["road_from_truck", Vector3(-45.0, 2.4, 9.6), Vector3(0.0, 2.2, 5.0), 60.0],
	]
	views.append_array([
		["r_drill", Vector3(-11.5, 1.68, -0.8), Vector3(-5.6, 1.0, -4.7), 74.0],
		["r_drill2", Vector3(-6.0, 1.68, -1.2), Vector3(-11.6, 1.0, -4.9), 74.0],
		["r_bed", Vector3(-5.8, 1.68, -6.6), Vector3(-11.4, 0.8, -9.7), 74.0],
		["r_living", Vector3(-4.5, 4.88, -0.8), Vector3(1.2, 3.9, -3.7), 74.0],
		["r_living2", Vector3(0.9, 4.88, -3.7), Vector3(-4.4, 3.9, -0.8), 74.0],
		["r_kitchen", Vector3(2.0, 4.88, -3.8), Vector3(4.6, 3.9, -0.7), 80.0],
		["r_bath", Vector3(4.6, 4.88, -4.9), Vector3(3.2, 3.7, -8.2), 80.0],
	])
	var up = world.anchors["walkup"]
	up.furnish()
	while not up.furnish_some():
		await _frames(1)
	await _secs(0.5)
	var only := OS.get_environment("PIVOT_VIEWS")
	for v in views:
		if only != "" and not v[0] in only.split(","):
			continue
		_shoot_cam(v[1], v[2], v[3])
		await _frames(6)
		await _shot("look_walk_%s.png" % v[0])
	if only != "" and not "holes" in only.split(","):
		return
	# the truck comes through Drill Guy's wall, then through the front of the lobby; a vase
	# leaves Mrs. Higgins' flat by the window
	world.break_glass(up.idx, 2, Vector3(0, 1.0, 6.0))
	for e in [["drill", Vector3(-8.6, 1.35, 0.05), 1.9], ["lobby", Vector3(2.2, 1.35, 0.05), 1.7]]:
		var n0 := _cuts()
		world.shells.blast(e[1], e[2], 9.0, up.idx)
		_check("a hole into the %s" % e[0], _cuts() > n0)
		await _secs(1.6)
		var c: Vector3 = e[1]
		_shoot_cam(c + Vector3(1.6, 0.6, 6.5), c + Vector3(0, 0.1, -1.0), 60.0)
		await _frames(6)
		await _shot("look_walk_hole_%s.png" % e[0])
		_shoot_cam(c + Vector3(0.5, 0.4, 0.2 if e[0] == "drill" else 1.2), c + Vector3(-0.3, 0.1, -4.0), 78.0)
		await _frames(6)
		await _shot("look_walk_hole_%s_in.png" % e[0])
	_shoot_cam(Vector3(-0.5, 1.6, -6.8), Vector3(1.8, 1.2, 0.0), 74.0)
	await _frames(6)
	await _shot("look_walk_hole_lobby_from.png")
	_shoot_cam(Vector3(-8.0, 1.7, 7.5), Vector3(-9.0, 4.8, 0.0), 45.0)
	await _frames(6)
	await _shot("look_walk_pane.png")
	_check("no script errors", true)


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
func _house_crash(watcher_id: int, wname: String, wcol: int, still: String = "", ready: Callable = Callable(), staged: Callable = Callable()) -> bool:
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
	if staged.is_valid():
		staged.call()  # (the camera's in place)
	await _frames(6)
	var holes0 := _cuts()
	if ready.is_valid():
		ready.call()  # (all set: the shot starts here)
	truck.launch(-n * 12.5)
	var hit := false
	for i in 150:
		await get_tree().physics_frame
		var aim: Vector3 = truck.global_position.lerp(wc, 0.55)
		_scam.look_at(_scam.global_position.lerp(aim + Vector3(0, -0.2, 0), 0.9))
		if _cuts() > holes0:
			hit = true
			break
	if not hit:
		return false
	print("TRAILER_MARK @hit frame %d" % Engine.get_frames_drawn())   # (for the music, in trailer 3)
	Engine.time_scale = 0.3
	await _frames(22)
	var h: Dictionary = world.shells.last
	var hc: Vector3 = h["at"]
	var hn: Vector3 = h["n"]
	var ht := Vector3(-hn.z, 0, hn.x)
	_scam.fov = 70.0
	_scam.global_position = hc - hn * 4.0 + ht * 1.25 + Vector3(0, 0.55, 0)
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
	# (a sweep that starts inside the house next door doesn't notice it)
	for k in 5:
		var q0 := PhysicsShapeQueryParameters3D.new()
		q0.shape = box
		q0.collision_mask = 1
		q0.exclude = ex
		q0.transform = start.translated(dir * length * k * 0.25)
		for h in space.intersect_shape(q0, 8):
			if h["collider"] is StaticBody3D:
				return false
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
				var wl = truck.model.wheels[0][0] if not truck.model.wheels.is_empty() else null
				var wheel_dir := 0.0
				if wl != null:
					# the wheel's rolling direction in the truck's frame (+ = pointing right)
					var ax: Vector3 = (wl.transform.basis * (truck.model.wheels[0][1] as Transform3D).basis.inverse()) * Vector3.RIGHT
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
			_break_shop(sp, sn)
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
	var victim = trf.cars[2]
	var vb: Node3D = victim["body"]
	var vpos: Vector3 = vb.global_position
	var vf: Vector3 = -vb.global_basis.z
	var vside := vf.cross(Vector3.UP).normalized()
	truck.place(vpos + vside * 5.5 + Vector3(0, 0.3, 0), atan2(vside.x, vside.z))
	_scam.global_position = vpos + vf * 11.0 - vside * 3.0 + Vector3(0, 1.8, 0)
	_scam.look_at(vpos + Vector3(0, 0.6, 0))
	await _frames(2)
	_ram(victim, -vside * 11.0)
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


# ---------------------------------------------------------------- trailer 3

var _t3_started := false
var _t3_riders: Array = []   # [bot, spot in the boat's frame, yaw in the boat's frame]
var _t3_cargo: Array = []    # [item, its place in the boat's frame]: lashed to the deck


## A cut to a new shot: the recording is kept from here. (The edit leaves out what goes on
## between shots, while the next one is set up; the first cut starts the trailer.)
func _t3_cut(name: String) -> void:
	var f := Engine.get_frames_drawn()
	if get_viewport().disable_3d:
		_t3_live()
		print("T3 cold cut: %s" % name)
	_t3_clean()
	if not _t3_started:
		_t3_started = true
		print("TRAILER_START frame %d" % f)
	print("TRAILER_KEEP frame %d" % f)
	print("TRAILER_MARK %s frame %d" % [name, f])


## Nothing on screen that isn't the game world itself: no name tags over the crew or the
## client, no PICKUP / DROP-OFF light columns in the sky.
func _t3_clean() -> void:
	for id in world.players:
		var pl = world.players[id]
		if pl._nameplate != null:
			pl._nameplate.visible = false
	if is_instance_valid(world.client_model):
		for l in world.client_model.find_children("*", "Label3D", true, false):
			(l as Label3D).visible = false
	if world.anchors.has("markers"):
		for l in world.anchors["markers"]:
			if is_instance_valid(l):
				(l as Node).queue_free()
		world.anchors["markers"] = []


## The end of a shot: from here to the next cut is left out of the edit.
func _t3_skip() -> void:
	print("TRAILER_SKIP frame %d" % Engine.get_frames_drawn())
	_t3_dark()


## Between shots nothing in 3D gets drawn (the edit leaves those frames out anyway), which
## makes the recording a lot quicker on a slow machine. Each shot turns it back on a few frames
## before its cut, so the picture has settled (fog, light bounce) by the time it's kept.
func _t3_dark() -> void:
	get_viewport().disable_3d = true


func _t3_live() -> void:
	get_viewport().disable_3d = false


## The free camera, or the local mover's own eyes. No HUD either way: no text in this trailer.
func _t3_view(first_person: bool) -> void:
	var p = world.local_player()
	world.hud.visible = false
	p.visible = first_person
	if first_person:
		p.camera.make_current()
	else:
		_scam.make_current()


## The camera keeps `aim` (a point) in view, a beat behind it like a camera operator would;
## `move` (if given) says where the camera is at t (0..1); `each` is called every frame too.
func _t3_follow(secs: float, aim: Callable, move: Callable = Callable(), lag: float = 0.12, each: Callable = Callable()) -> void:
	var look := [aim.call()]
	await _run(secs, func(t):
		if move.is_valid():
			_scam.global_position = move.call(t)
		look[0] = (look[0] as Vector3).lerp(aim.call(), lag)
		_scam.look_at(look[0])
		if each.is_valid():
			each.call(t))


## `want`, moved off anything in `avoid` (points) so one of the crew put there doesn't land in it
## (a mover dropped into the aquarium sends it over the side).
func _t3_away(want: Vector3, avoid: Array, gap: float = 1.5) -> Vector3:
	var p := want
	for _pass in 3:
		for a in avoid:
			var d := Vector3(p.x - (a as Vector3).x, 0, p.z - (a as Vector3).z)
			if d.length() < gap:
				p += (d.normalized() if d.length() > 0.01 else Vector3.RIGHT) * (gap - d.length())
	return p


func _t3_deck_things() -> Array:
	var pts: Array = []
	for it in world.items:
		if is_instance_valid(it) and world.truck.local_cargo_point((it as Node3D).global_position):
			pts.append((it as Node3D).global_position)
	return pts


## The crew riding on the boat keep their spots on her deck (they don't ride along by themselves),
## and what's lashed down stays put.
func _t3_ride(v) -> void:
	var xf: Transform3D = v.global_transform
	var yaw: float = v.global_rotation.y
	for r in _t3_riders:
		r[0].net_pos = xf * (r[1] as Vector3)
		r[0].net_yaw = yaw + float(r[2])
	for e in _t3_cargo:
		if is_instance_valid(e[0]):
			(e[0] as Node3D).global_transform = xf * (e[1] as Transform3D)


## Lashes `it` down where it stands on the deck (upright, sitting on it): nothing knocks it about
## until it's let go again (the aquarium has had enough excitement).
func _t3_stow(v, it, deck_y: float) -> void:
	var p: Vector3 = (it as Node3D).global_position
	var ax: Vector3 = (it as Node3D).global_basis.x
	var xf := Transform3D(Basis(Vector3.UP, atan2(-ax.z, ax.x)), Vector3(p.x, deck_y + float(it.half_extents.y) + 0.01, p.z))
	it.freeze_mode = RigidBody3D.FREEZE_MODE_KINEMATIC
	it.freeze = true
	it.linear_velocity = Vector3.ZERO
	it.angular_velocity = Vector3.ZERO
	(it as Node3D).global_transform = xf
	_t3_cargo.append([it, v.global_transform.affine_inverse() * xf])


func _t3_unstow(it) -> void:
	_t3_cargo = _t3_cargo.filter(func(e): return e[0] != it)
	it.freeze = false
	it._prev_vel = Vector3.ZERO


## Moves the boat somewhere else, going at `vel`, with whatever is on her deck and whoever rides on it.
func _t3_move_ship(v, pos: Vector3, yaw: float, vel: Vector3) -> void:
	var old: Transform3D = v.global_transform
	var aboard: Array = []
	for it in world.items:
		if is_instance_valid(it) and v.local_cargo_point((it as Node3D).global_position):
			aboard.append([it, old.affine_inverse() * (it as Node3D).global_transform])
	v.place(pos, yaw)
	v.launch(vel)
	var xf: Transform3D = v.global_transform
	for e in aboard:
		var it: RigidBody3D = e[0]
		var nx: Transform3D = xf * (e[1] as Transform3D)
		it.global_transform = nx
		PhysicsServer3D.body_set_state(it.get_rid(), PhysicsServer3D.BODY_STATE_TRANSFORM, nx)
		it.linear_velocity = vel
		it.angular_velocity = Vector3.ZERO
		it._prev_vel = vel   # (a jump in speed reads as a crash: this one isn't)
	_t3_ride(v)
	for r in _t3_riders:
		r[0].global_position = r[0].net_pos


## Two of the crew carry `it` between them, its middle going from `from` to `to` (`ground`
## gives the ground's height at a point), the one in front walking backwards. With `place` it's
## put at `from` first, held up; else it's picked up from where it lies. `cut` (if given) starts
## a shot once all is set; `extra` is called every frame with t and the item's middle.
func _t3_carry(it, front, back, from: Vector3, to: Vector3, secs: float, ground: Callable, place := true, cut := "", extra: Callable = Callable()) -> void:
	var he: Vector3 = it.half_extents
	var dir := Vector3(to.x - from.x, 0, to.z - from.z).normalized()
	var along_x: bool = he.x >= he.z
	var half: float = maxf(he.x, he.z)
	var grip := Vector3(half * 0.8, 0, 0) if along_x else Vector3(0, 0, half * 0.8)
	var reach: float = half + 0.5
	var hold_h: float = maxf(1.0, he.y + 0.12)   # (a tall mirror is carried clear of the ground)
	var y0: float = (it as Node3D).global_position.y
	if place:
		var rot := Basis(Vector3.UP, atan2(-dir.z, dir.x)) if along_x else Basis(Vector3.UP, atan2(dir.x, dir.z))
		y0 = float(ground.call(from)) + hold_h
		await _place_item(it, Transform3D(rot, Vector3(from.x, y0, from.z)))
	elif ((it as Node3D).global_basis * grip).dot(dir) < 0.0:
		grip = -grip   # (the front one takes whichever end is in front)
	var lift := func(t: float, c: Vector3) -> float:
		var g: float = ground.call(c)
		if t < 0.15 and not place:
			return lerpf(y0, g + hold_h, t / 0.15)
		if t > 0.85:
			return lerpf(g + hold_h, g + he.y + 0.12, (t - 0.85) / 0.15)
		return g + hold_h
	var gl: float = grip.length()
	var pose := func(t: float) -> void:
		var c: Vector3 = from.lerp(to, t)
		var pf: Vector3 = c + dir * reach
		var pb: Vector3 = c - dir * reach
		front.net_pos = Vector3(pf.x, float(ground.call(pf)) + 0.1, pf.z)
		front.net_yaw = atan2(dir.x, dir.z)
		back.net_pos = Vector3(pb.x, float(ground.call(pb)) + 0.1, pb.z)
		back.net_yaw = atan2(-dir.x, -dir.z)
		var h: float = lift.call(t, c)
		front.grab_target = Vector3(c.x, h, c.z) + dir * gl
		back.grab_target = Vector3(c.x, h, c.z) - dir * gl
		# held by two hands at its ends it could roll about them: kept upright
		var tilt: Vector3 = (it as Node3D).global_basis.y.normalized().cross(Vector3.UP)
		it.angular_velocity = tilt * 8.0 + Vector3(0, it.angular_velocity.y, 0)
		if extra.is_valid():
			extra.call(t, c)
	_hold(front, it, grip, (it as Node3D).global_position)
	_hold(back, it, -grip, (it as Node3D).global_position)
	pose.call(0.0)
	if cut != "":
		_t3_live()
	await _frames(6)
	if cut != "":
		_t3_cut(cut)
	await _run(secs, func(t): pose.call(t))


## Trailer 3: Island Hopping. The boat, the train and the plane out to the islands, the truck
## through everything in town, a landing on Palm Isle, and the logo. Pure gameplay, no text.
## PIVOT_T3=ship,train,plane,smash,end records just those parts (for checking the shots).
func _trailer_c() -> void:
	_trailer_setup()
	var only := OS.get_environment("PIVOT_T3")
	world.hud.visible = false
	_t3_dark()
	if only == "" or "ship" in only:
		await _t3_ship()
	if only == "" or "train" in only:
		await _t3_train()
	if only == "" or "plane" in only:
		await _t3_plane()
	if only == "" or "smash" in only:
		await _t3_smash()
	if only == "" or "end" in only:
		await _t3_end()
	print("TRAILER_END frame %d" % Engine.get_frames_drawn())
	Engine.time_scale = 1.0
	await _frames(2)
	get_tree().quit()


## The boat: loading her at Pier 9, out to sea, and in at Clamshell Cove.
func _t3_ship() -> void:
	var a = world.players[97]
	var b = world.players[98]
	var c = world.players[99]
	await _go_job(37)
	_t3_view(false)
	await _secs(1.5)
	var v = world.truck
	var p = world.local_player()
	var berth: Vector3 = v.global_position
	var b0 := Vector3(berth.x, 0.0, berth.z)
	var xf: Transform3D = v.global_transform
	var hinge: Vector3 = xf * v.ramp_frame.origin
	var out: Vector3 = xf.basis * (v.ramp_frame.basis * Vector3.BACK)
	out = Vector3(out.x, 0, out.z).normalized()   # (across the quay, away from the boat)
	var fw: Vector3 = -xf.basis.z
	fw = Vector3(fw.x, 0, fw.z).normalized()
	var rl: float = v.ramp_size.y
	var tip: Vector3 = Vector3(hinge.x, 0.0, hinge.z) + out * rl
	var deck_y: float = hinge.y
	var ground := func(pt: Vector3) -> float:
		return lerpf(0.0, deck_y, clampf((pt - tip).dot(-out) / rl, 0.0, 1.0))
	print("T3 ship at %s, ramp hinge %s, out %s, forward %s" % [str(berth), str(hinge), str(out), str(fw)])
	var boxes: Array = []
	for it in world.items:
		if it.kind == "box":
			boxes.append(it)
	var aq = _item_kind("aquarium")
	var globe = _item_kind("globe")

	# 1. in over the sea: the skyline, the cranes, the boat waiting at Pier 9
	var p0: Vector3 = b0 - out * 150.0 - fw * 40.0 + Vector3(0, 2.2, 0)
	var p1: Vector3 = b0 - out * 30.0 - fw * 9.0 + Vector3(0, 2.6, 0)
	var l0: Vector3 = b0 + out * 40.0 + Vector3(0, 9.0, 0)
	var l1: Vector3 = b0 + out * 4.0 + Vector3(0, 2.4, 0)
	_scam.fov = 55.0
	_scam.global_position = p0
	_scam.look_at(l0)
	_t3_live()
	await _frames(6)
	_t3_cut("ship_sea")
	await _dolly(_scam, p0, p1, l0, l1, 3.6)
	_t3_skip()

	# 2. the aquarium goes aboard, two to carry it; Sam behind with a box
	var from: Vector3 = tip + out * 3.4 + fw * 0.5
	var to: Vector3 = tip - out * (rl + 2.2) + fw * 0.5
	var m: Vector3 = tip + out * 0.8
	var cam2: Vector3 = m + fw * 7.2 + out * 1.8 + Vector3(0, 1.5, 0)
	_scam.global_position = cam2
	_scam.look_at(m + Vector3(0, 0.9, 0) - out * 0.6)
	var shelf = _item_kind("bookshelf")
	if shelf != null:   # (out of the camera's way)
		await _place_item(shelf, Transform3D(Basis(Vector3.UP, atan2(out.x, out.z)), m + fw * 12.0 + out * 5.0 + Vector3(0, shelf.half_extents.y + 0.05, 0)))
	var sbox = boxes[0] if boxes.size() > 0 else null
	if sbox != null:
		await _place_item(sbox, Transform3D(Basis(), from + out * 2.9 + Vector3(0, 1.05, 0)))
		_hold(c, sbox, Vector3.ZERO, from + out * 2.9 + Vector3(0, 1.05, 0))
	if aq != null:
		await _t3_carry(aq, a, b, from, to, 3.4, ground, true, "ship_aquarium", func(t, cm):
			var sp: Vector3 = cm + out * 3.5
			c.net_pos = Vector3(sp.x, float(ground.call(sp)) + 0.1, sp.z)
			c.net_yaw = atan2(out.x, out.z)
			if sbox != null:
				c.grab_target = Vector3(sp.x, float(ground.call(sp)) + 1.05, sp.z) - out * 0.6
			_scam.global_position = cam2 - out * (t * 1.2)
			_scam.look_at(m + Vector3(0, 0.9, 0) - out * (0.6 + t * 1.0)))
		_t3_stow(v, aq, deck_y)
	_clear_holds()
	await _secs(0.3)
	_t3_skip()

	# 3. first person: a box off the quay, up the ramp, aboard
	var deck_mid: Vector3 = Vector3(hinge.x, deck_y, hinge.z) - out * 3.0
	if sbox != null:
		await _place_item(sbox, Transform3D(Basis(), deck_mid + fw * 3.4 - out * 0.6 + Vector3(0, 0.4, 0)))
	var things: Array = _t3_deck_things()
	if aq != null:
		print("T3 aquarium put down at %s (aboard %s)" % [str(aq.global_position), str(v.local_cargo_point(aq.global_position))])
	_bot(97, "Dana", 2, _t3_away(deck_mid + fw * 2.4 + out * 0.4, things) + Vector3(0, 0.1, 0), atan2(-out.x, -out.z) + PI)
	_bot(98, "Kevin", 1, _t3_away(deck_mid - fw * 0.9 - out * 0.8, things) + Vector3(0, 0.1, 0), atan2(out.x, out.z) + 0.5)
	_bot(99, "Sam", 3, _t3_away(deck_mid + fw * 1.8 - out * 1.4, things) + Vector3(0, 0.1, 0), atan2(out.x, out.z) - 0.4)
	var pbox = boxes[1] if boxes.size() > 1 else null
	var fp0: Vector3 = tip + out * 3.6 - fw * 1.7
	var bpos: Vector3 = fp0 - out * 1.15 + Vector3(0, 0.3, 0)
	if pbox != null:
		await _place_item(pbox, Transform3D(Basis(Vector3.UP, atan2(fw.x, fw.z)), bpos))
	_put(p, fp0 + Vector3(0, 0.1, 0), bpos)
	await _secs(0.6)
	_t3_view(true)
	_t3_live()
	await _frames(6)
	_t3_cut("ship_fp")
	p.test_grab = true
	await _secs(0.3)
	var look_a: Vector3 = bpos
	var look_b: Vector3 = Vector3(hinge.x, 1.2, hinge.z) - out * 4.0 - fw * 1.7
	await _run(0.45, func(t): p.test_look_at = look_a.lerp(look_b, smoothstep(0.0, 1.0, t)))
	p.test_move = Vector2(0, -1)
	await _run(1.8, func(t): p.test_look_at = look_b - out * (t * 3.0))
	p.test_move = Vector2.ZERO
	p.test_grab = false
	await _secs(0.3)
	_t3_skip()
	p.test_look_at = null
	_t3_view(false)

	# 4. Kevin throws the globe aboard. Over the boat. Into the sea.
	_put(p, xf * Vector3(-1.6, 1.5, 3.0), null)
	var kpos: Vector3 = tip + out * 2.4 + fw * 2.6
	_bot(98, "Kevin", 1, kpos + Vector3(0, 0.1, 0), atan2(out.x, out.z))
	things = _t3_deck_things()
	_bot(97, "Dana", 2, _t3_away(deck_mid + fw * 4.4 + out * 0.2, things) + Vector3(0, 0.1, 0), atan2(-out.x, -out.z))
	_bot(99, "Sam", 3, _t3_away(deck_mid - fw * 2.6, things) + Vector3(0, 0.1, 0), atan2(-out.x, -out.z) - 0.3)
	var hold_at: Vector3 = kpos - out * 0.55 + Vector3(0, 1.25, 0)
	if globe != null:
		await _place_item(globe, Transform3D(Basis(), hold_at))
		_hold(b, globe, Vector3.ZERO, hold_at)
	# (watching from the water off her bow: Kevin on the quay, the deck, and the sea beyond)
	var cam4: Vector3 = Vector3(hinge.x, 2.2, hinge.z) - out * 8.0 + fw * 13.0
	var mid4: Vector3 = Vector3(hinge.x, 1.6, hinge.z) - out * 1.5 + fw * 2.6
	_scam.fov = 55.0
	_scam.global_position = cam4
	_scam.look_at(mid4.lerp(kpos + Vector3(0, 1.3, 0), 0.5))
	await _secs(0.3)
	_t3_live()
	await _frames(6)
	_t3_cut("ship_overboard")
	# a wind-up, a big swing, and let go (well clear of himself)
	await _run(0.4, func(t):
		b.grab_target = hold_at + out * (0.35 * sin(t * PI * 0.5)) + Vector3(0, -0.15 * sin(t * PI * 0.5), 0))
	await _run(0.12, func(t):
		b.grab_target = (hold_at + out * 0.35 + Vector3(0, -0.15, 0)).lerp(hold_at - out * 0.6 + Vector3(0, 0.5, 0), t))
	b.grab_item = -1
	if globe != null:
		globe.add_collision_exception_with(b)
		globe.linear_velocity = -out * 12.0 + Vector3(0, 8.4, 0)
		globe.angular_velocity = Vector3(5.0, 1.5, -3.0)
		globe._prev_vel = globe.linear_velocity   # (a throw, not a crash)
		await _t3_follow(2.3, func(): return mid4.lerp(globe.global_position, 0.55), Callable(), 0.1, func(t):
			if OS.get_environment("PIVOT_T3_DBG") != "":
				var gn: Array = []
				for hb in globe.get_colliding_bodies():
					gn.append(str(hb.name) + ":" + hb.get_class() + "@" + str(hb.global_position))
				print("T3DBG globe t %.3f %s v %s touches %s" % [t, str(globe.global_position), str(globe.linear_velocity), str(gn)]))
		print("T3 globe ends at %s" % str(globe.global_position))
	_t3_skip()

	# 5. all aboard: a blast on the horn and off she goes
	_clear_holds()
	_t3_riders = [[a, Vector3(-1.5, 1.45, -6.2), 0.0], [b, Vector3(1.4, 1.45, -4.4), 0.3], [c, Vector3(-0.8, 1.45, 1.8), -0.3]]
	_t3_ride(v)
	for r in _t3_riders:
		r[0].global_position = r[0].net_pos
	_put(p, v.door_position(0) + Vector3(0, 0.1, 0), null)
	await _secs(0.2)
	p.test_interact = true
	await _run(0.8, func(t): _t3_ride(v))
	print("T3 ship: at the helm %s" % str(v.driver() == p.peer_id))
	var cam5: Vector3 = b0 + fw * 27.0 + out * 7.4 + Vector3(0, 1.3, 0)
	_scam.fov = 52.0
	_scam.global_position = cam5
	_scam.look_at(b0 + Vector3(0, 1.5, 0))
	_t3_live()
	await _frames(6)
	_t3_cut("ship_depart")
	world.request_honk()
	v.launch(fw * 2.2)
	p.test_drive = Vector3(1, -0.4, 0)
	await _t3_follow(3.6, func(): return v.global_position + Vector3(0, 2.6, 0), Callable(), 0.1, func(t): _t3_ride(v))
	_t3_skip()

	# 6. flat out across the bay, Clamshell Cove ahead
	var cove: Dictionary = world.anchors["transport"]["cove"]
	var cpos: Vector3 = cove["pos"]
	var cyaw: float = float(cove["yaw"])
	var cfw: Vector3 = Basis(Vector3.UP, cyaw) * Vector3.FORWARD
	var appr: Vector3 = cpos - cfw * 70.0
	var spos: Vector3 = berth.lerp(appr, 0.55) + Vector3(-15.0, 0, 0)
	spos.y = berth.y
	var d6: Vector3 = appr - spos
	var syaw := atan2(-d6.x, -d6.z)
	_t3_move_ship(v, spos, syaw, Basis(Vector3.UP, syaw) * Vector3.FORWARD * 9.5)
	p.test_drive = Vector3(1, 0, 0)
	var off0 := Vector3(-12.0, 1.6, -11.0)
	var off1 := Vector3(-15.0, 4.2, 15.0)
	var chase := func(t: float) -> Vector3:
		return v.global_position + Basis(Vector3.UP, v.global_rotation.y) * off0.lerp(off1, smoothstep(0.0, 1.0, t))
	await _run(0.1, func(t): _t3_ride(v))
	_scam.fov = 55.0
	_t3_live()
	await _run(0.2, func(t):
		_t3_ride(v)
		_scam.global_position = chase.call(0.0)
		_scam.look_at(v.global_position + Vector3(0, 2.4, 0)))
	_t3_cut("ship_sea_run")
	await _t3_follow(3.4, func(): return v.global_position + Vector3(0, 2.4, 0), chase, 0.3, func(t):
		_t3_ride(v)
		p.test_drive = Vector3(1, _steer_to(v, appr, 1.5), 0))
	_t3_skip()

	# 7. Clamshell Cove: tied up, the ramp comes down on the quay, the aquarium goes ashore
	p.test_drive = Vector3.ZERO
	_t3_move_ship(v, cpos, cyaw, Vector3.ZERO)
	await _run(1.2, func(t): _t3_ride(v))
	var xf7: Transform3D = v.global_transform
	var hinge7: Vector3 = xf7 * v.ramp_frame.origin
	var out7: Vector3 = xf7.basis * (v.ramp_frame.basis * Vector3.BACK)
	out7 = Vector3(out7.x, 0, out7.z).normalized()
	var fw7: Vector3 = -xf7.basis.z
	fw7 = Vector3(fw7.x, 0, fw7.z).normalized()
	var tip7: Vector3 = Vector3(hinge7.x, 0.0, hinge7.z) + out7 * rl
	var deck7: float = hinge7.y
	var ground7 := func(pt: Vector3) -> float:
		return lerpf(0.0, deck7, clampf((pt - tip7).dot(-out7) / rl, 0.0, 1.0))
	if aq != null and not v.local_cargo_point(aq.global_position):
		print("T3 cove: the aquarium isn't aboard (at %s)" % str(aq.global_position))
		aq = null
	var ap: Vector3 = aq.global_position if aq != null else Vector3(hinge7.x, deck7, hinge7.z) - out7 * 2.0
	var ahe: Vector3 = aq.half_extents if aq != null else Vector3(0.5, 0.3, 0.3)
	var areach: float = maxf(ahe.x, ahe.z) + 0.5
	# Dana and Kevin at the tank's two ends, ready to lift; Sam stays aboard
	var apf: Vector3 = Vector3(ap.x, 0, ap.z) + out7 * areach
	var apb: Vector3 = Vector3(ap.x, 0, ap.z) - out7 * areach
	_t3_riders = [[a, xf7.affine_inverse() * Vector3(apf.x, deck7 + 0.1, apf.z), PI], [b, xf7.affine_inverse() * Vector3(apb.x, deck7 + 0.1, apb.z), 0.0],
		[c, Vector3(-0.8, 1.45, 1.8), -0.3]]
	# (the riders' yaw is in the boat's frame: face across her, towards the quay or away)
	var yq: float = atan2(-out7.x, -out7.z) - float(v.global_rotation.y)
	_t3_riders[0][2] = yq + PI
	_t3_riders[1][2] = yq
	_t3_ride(v)
	for r in _t3_riders:
		r[0].global_position = r[0].net_pos
	# from the quay: down comes the ramp, and down it comes the aquarium, towards us
	# (off to the side, so the tank shows between the two of them)
	var cam7a: Vector3 = tip7 + out7 * 5.0 + fw7 * 5.2 + Vector3(0, 2.5, 0)
	var cam7b: Vector3 = tip7 + out7 * 3.8 + fw7 * 4.6 + Vector3(0, 2.1, 0)
	var look7a: Vector3 = Vector3(hinge7.x, deck7, hinge7.z) + out7 * 1.2 + Vector3(0, 0.9, 0)
	var look7b: Vector3 = tip7 + out7 * 1.4 + Vector3(0, 0.8, 0)
	var cam7 := func(k: float) -> void:
		var e: float = smoothstep(0.0, 1.0, k)
		_scam.global_position = cam7a.lerp(cam7b, e)
		_scam.look_at(look7a.lerp(look7b, e))
	_scam.fov = 55.0
	cam7.call(0.0)
	_t3_live()
	await _run(0.3, func(t): _t3_ride(v))
	_t3_cut("ship_cove")
	p.test_interact = true   # out of the wheelhouse: she's tied up, so down comes the ramp
	await _run(1.6, func(t):
		_t3_ride(v)
		cam7.call(t * 0.4))
	_t3_riders = [_t3_riders[2]]
	if aq != null:
		_t3_unstow(aq)
		await _t3_carry(aq, a, b, Vector3(ap.x, 0, ap.z), tip7 + out7 * 2.4, 2.4, ground7, false, "", func(t, cm):
			_t3_ride(v)
			cam7.call(0.4 + t * 0.6)
			if OS.get_environment("PIVOT_T3_DBG") != "":
				var hit_names: Array = []
				for hb in aq.get_colliding_bodies():
					hit_names.append(str(hb.name) + ":" + hb.get_class())
				print("T3DBG t %.3f aq %s v %s touches %s" % [t, str(aq.global_position), str(aq.linear_velocity), str(hit_names)]))
	_clear_holds()
	_t3_skip()
	_t3_riders = []
	_t3_cargo = []


## The train: over the bridge to Crate Island, from the shore and from the cab.
func _t3_train() -> void:
	var v = await _pilot_in(38)
	var p = world.local_player()
	_t3_view(false)
	var yaw: float = v.global_rotation.y
	var ly: float = v.global_position.y
	var lz: float = v.global_position.z
	print("T3 train at %s, yaw %.2f, driver %s" % [str(v.global_position), yaw, str(v.driver() == p.peer_id)])
	# 8. over the bridge
	v.place(Vector3(396.0, ly, lz), yaw)
	v.speed = 15.5
	p.test_drive = Vector3(1, 0, 0)
	await _frames(2)
	var mid := func() -> Vector3: return v.global_transform * Vector3(0, 2.0, -4.3)
	_scam.fov = 52.0
	_scam.global_position = Vector3(437.0, 2.6, lz - 21.0)
	_scam.look_at(mid.call())
	_t3_live()
	await _run(0.2, func(t): _scam.look_at(mid.call()))
	_t3_cut("train_bridge")
	await _t3_follow(3.4, mid, Callable(), 0.12)
	_t3_skip()
	# 9. riding along out in front of the engine, the arches sweeping by overhead
	var rig := func(t: float) -> Vector3:
		return v.global_transform * Vector3(1.8 - t * 0.6, 5.0 + t * 0.7, -25.0 + t * 2.5)
	var cab := func() -> Vector3: return v.global_transform * Vector3(0, 2.4, -9.0)
	_scam.fov = 56.0
	_scam.global_position = rig.call(0.0)
	_scam.look_at(cab.call())
	_t3_live()
	await _run(0.2, func(t):
		_scam.global_position = rig.call(0.0)
		_scam.look_at(cab.call()))
	_t3_cut("train_rig")
	await _run(2.6, func(t):
		_scam.global_position = rig.call(t)
		_scam.look_at(cab.call()))
	_t3_skip()
	p.test_drive = Vector3.ZERO


## The plane: loading her at Pivot International, the take-off, and out over the sea.
func _t3_plane() -> void:
	var a = world.players[97]
	var b = world.players[98]
	var c = world.players[99]
	await _go_job(39)
	_t3_view(false)
	await _secs(1.5)
	var v = world.truck
	var p = world.local_player()
	var xf: Transform3D = v.global_transform
	var hinge: Vector3 = xf * v.ramp_frame.origin
	var out: Vector3 = xf.basis * (v.ramp_frame.basis * Vector3.BACK)
	out = Vector3(out.x, 0, out.z).normalized()   # (out of the back, down the ramp)
	var side: Vector3 = out.cross(Vector3.UP)
	var hold_y: float = hinge.y
	var run_len: float = sqrt(maxf(0.1, v.ramp_size.y * v.ramp_size.y - hold_y * hold_y))
	var tip: Vector3 = Vector3(hinge.x, 0.0, hinge.z) + out * run_len
	var ground := func(pt: Vector3) -> float:
		return lerpf(0.0, hold_y, clampf((pt - tip).dot(-out) / run_len, 0.0, 1.0))
	print("T3 plane at %s, ramp hinge %s, out %s" % [str(v.global_position), str(hinge), str(out)])
	# 10. loading her: the mirror up the ramp, Sam behind with a flamingo
	var mirror = _item_kind("mirror")
	var flam = _item_kind("flamingo")
	var from: Vector3 = tip + out * 3.8
	var to: Vector3 = Vector3(hinge.x, 0.0, hinge.z) - out * 2.6
	var cam10: Vector3 = tip + out * 3.0 + side * 6.5 + Vector3(0, 1.5, 0)
	_scam.fov = 55.0
	_scam.global_position = cam10
	_scam.look_at(Vector3(hinge.x, 1.0, hinge.z) + out * 1.2)
	if flam != null:
		await _place_item(flam, Transform3D(Basis(), from + out * 3.0 + Vector3(0, 1.0, 0)))
		_hold(c, flam, Vector3.ZERO, from + out * 3.0 + Vector3(0, 1.0, 0))
	if mirror != null:
		await _t3_carry(mirror, a, b, from, to, 3.2, ground, true, "plane_load", func(t, cm):
			var sp: Vector3 = cm + out * 3.4
			c.net_pos = Vector3(sp.x, float(ground.call(sp)) + 0.1, sp.z)
			c.net_yaw = atan2(out.x, out.z)
			if flam != null:
				c.grab_target = Vector3(sp.x, float(ground.call(sp)) + 1.0, sp.z) - out * 0.6
			_scam.global_position = cam10 - out * (t * 1.5))
	_clear_holds()
	_t3_skip()
	# 11. the take-off: down the runway and up
	_put(p, v.door_position(0) + Vector3(0, 0.1, 0), null)
	await _secs(0.2)
	p.test_interact = true
	await _secs(0.6)
	print("T3 plane: in the seat %s" % str(v.driver() == p.peer_id))
	v.place(Vector3(-330.0, 0.15, 96.0), 0.0)
	v.launch(Vector3(0, 0, -17.0))
	v.power = 1.0
	p.test_drive = Vector3(1, 0, 0)
	p.test_lift = 0.6
	_scam.fov = 50.0
	_scam.global_position = Vector3(-313.0, 1.0, 44.0)
	_scam.look_at(v.global_position + Vector3(0, 2.2, 0))
	_t3_live()
	await _run(0.2, func(t): _scam.look_at(v.global_position + Vector3(0, 2.2, 0)))
	_t3_cut("plane_takeoff")
	await _t3_follow(3.6, func(): return v.global_position + Vector3(0, 2.2, 0), Callable(), 0.14)
	_t3_skip()
	print("T3 plane after the take-off: %s, %.1f m up, %.1f m/s" % [str(v.global_position), v.altitude, v.speed])
	# 12. over the sea, Palm Isle ahead
	v.place(Vector3(-330.0, 40.0, -240.0), 0.0)
	v.launch(Vector3(0, 0, -38.0))
	_hands_off(p)
	await _frames(2)
	var off0 := Vector3(-12.0, 1.0, -10.0)
	var off1 := Vector3(-15.0, 4.5, 15.0)
	var chase := func(t: float) -> Vector3:
		return v.global_position + Basis(Vector3.UP, v.global_rotation.y) * off0.lerp(off1, smoothstep(0.0, 1.0, t))
	_scam.fov = 55.0
	_t3_live()
	await _run(0.2, func(t):
		_scam.global_position = chase.call(0.0)
		_scam.look_at(v.global_position + Vector3(0, 2.0, 0)))
	_t3_cut("plane_flight")
	await _t3_follow(3.2, func(): return v.global_position + Vector3(0, 2.0, 0), chase, 0.3)
	_t3_skip()
	# 12b. in the cockpit, banking towards the island
	p.test_look_at = null
	p.yaw = v.global_rotation.y
	p.pitch = -0.07
	p.test_yaw = 0.35
	_t3_view(true)
	_t3_live()
	await _frames(6)
	_t3_cut("plane_cockpit")
	await _secs(2.4)
	_t3_skip()
	_t3_view(false)
	_hands_off(p)


## The truck through everything in town: a lamp post, a bus shelter, the fountain, a school bus,
## a goal, the gnomes outside the storage units, a parked car, and a house.
func _t3_smash() -> void:
	await _go_job(0)
	_t3_view(false)
	await _secs(1.0)
	var truck = world.truck
	var home: Vector3 = truck.global_position
	# PIVOT_T3_SMASH=fountain,house shoots just those again (see make_trailer.sh: PARTS)
	var pick := OS.get_environment("PIVOT_T3_SMASH")
	var want := func(what: String) -> bool: return pick == "" or what in pick.split(",")
	for s in [["street_lamp", false], ["bus_stop", false], ["fountain", true], ["soccer_goal", false]]:
		if want.call(String(s[0])):
			await _t3_smash_one(Smash, String(s[0]), home, bool(s[1]))
	if want.call("gnome"):
		await _t3_junk("gnome", home)
	if want.call("car"):
		await _t3_parked(home)
	if want.call("house"):
		truck.place(world.anchors["truck_pos"], world.anchors["truck_yaw"])
		await _secs(0.6)
		if not await _house_crash(97, "Dana", 2, "", func(): _t3_cut("smash_house"), func(): _t3_live()):
			print("T3: no house to crash into (or it missed)")
		_t3_skip()
	Engine.time_scale = 1.0


## Somewhere for the camera to watch the truck hit `p` coming in along -`run`: off to one side,
## standing on the ground, with nothing in the way of the thing or of the truck's run-up.
func _t3_smash_cam(p: Vector3, run: Vector3, own: Array) -> Vector3:
	var space := get_viewport().get_world_3d().direct_space_state
	var side := run.cross(Vector3.UP)
	var ex: Array[RID] = [world.truck.get_rid()]
	for r in own:
		ex.append(r)
	for cand in [[9.0, 5.0, 2.2], [-9.0, 5.0, 2.2], [10.0, -2.0, 2.0], [-10.0, -2.0, 2.0], [7.0, 9.0, 2.6], [-7.0, 9.0, 2.6], [6.0, -7.0, 1.8], [-6.0, -7.0, 1.8]]:
		var cp: Vector3 = Vector3(p.x, 0, p.z) + side * float(cand[0]) + run * float(cand[1]) + Vector3(0, float(cand[2]), 0)
		var ok := true
		for aim in [Vector3(p.x, 1.2, p.z), Vector3(p.x, 1.5, p.z) + run * 8.0, Vector3(p.x, 1.6, p.z) + run * 15.0]:
			var q := PhysicsRayQueryParameters3D.create(cp, aim, 1)
			q.exclude = ex
			q.hit_from_inside = true
			if not space.intersect_ray(q).is_empty():
				ok = false
				break
		if not ok:
			continue
		var g := PhysicsRayQueryParameters3D.create(cp, cp - Vector3(0, 4.0, 0), 1)
		g.exclude = ex
		var gh := space.intersect_ray(g)
		if gh.is_empty() or absf((gh["position"] as Vector3).y) > 0.5:
			continue
		return cp
	return Vector3.INF


## The truck at 54 km/h into the nearest `kind` it has a run at (and a camera can see), in slow
## motion as it hits if `slow`.
func _t3_smash_one(Smash, kind: String, home: Vector3, slow: bool) -> void:
	var truck = world.truck
	var far_ok := ["soccer_goal"]
	var best := -1
	var best_d := 1e9
	var run := Vector3.ZERO
	var cam := Vector3.INF
	for i in Smash.items.size():
		var e: Dictionary = Smash.items[i]
		if e["kind"] != kind or e["broken"]:
			continue
		var pos: Vector3 = e["pos"]
		var d := pos.distance_to(home)
		if d > best_d or (d > 260.0 and not kind in far_ok):
			continue
		var own: Array = []
		for col in e["cols"]:
			if is_instance_valid(col):
				own.append((col as CollisionObject3D).get_rid())
		var dir := _clear_run(pos, 17.0, false, own)
		if dir == Vector3.ZERO:
			continue
		var cp := _t3_smash_cam(pos, dir, own)
		if cp == Vector3.INF:
			continue
		best = i
		best_d = d
		run = dir
		cam = cp
	if best < 0:
		print("T3: no %s with a run-up and a view of it" % kind)
		return
	var p0: Vector3 = Smash.items[best]["pos"]
	var target := Vector3(p0.x, 0.0, p0.z)
	await get_tree().physics_frame
	truck.place(target + run * 17.0 + Vector3(0, 0.3, 0), atan2(run.x, run.z))
	await _frames(15)
	var aim := func() -> Vector3: return target.lerp(truck.global_position, 0.35) + Vector3(0, 1.4, 0)
	_scam.fov = 55.0
	_scam.global_position = cam
	_scam.look_at(aim.call())
	_t3_live()
	await _frames(6)
	_t3_cut("smash_" + kind)
	truck.launch(-run * 15.0)
	var look := [aim.call()]
	var hit := -1
	for f in 220:
		await get_tree().physics_frame
		look[0] = (look[0] as Vector3).lerp(aim.call(), 0.08)
		_scam.look_at(look[0])
		if hit < 0 and Smash.items[best]["broken"]:
			hit = f
			if slow:
				Engine.time_scale = 0.3
		if hit >= 0 and slow and f == hit + 24:
			Engine.time_scale = 1.0
		if hit >= 0 and f >= hit + (80 if slow else 66):
			break
		if hit < 0 and f > 110:
			break
	Engine.time_scale = 1.0
	truck.launch(Vector3.ZERO)
	_t3_skip()
	print("T3 smash %s: hit %s" % [kind, str(hit >= 0)])


## The junk out in front of the storage units: the truck comes along the doors, through it,
## at the camera.
func _t3_junk(kind: String, home: Vector3) -> void:
	var truck = world.truck
	var junk: RigidBody3D = null
	var jd := 1e9
	for bd in world.level_root.find_children("*", "RigidBody3D", true, false):
		if (bd as Node).get_meta("kind", "") != kind or (bd as Node).is_queued_for_deletion():
			continue
		var d: float = (bd as Node3D).global_position.distance_to(home)
		if d < jd:
			jd = d
			junk = bd
	if junk == null:
		print("T3: no %s about" % kind)
		return
	var jp := junk.global_position
	var space := get_viewport().get_world_3d().direct_space_state
	var n_in := junk.global_basis.z.normalized()
	var wall := {}
	for sgn in [1.0, -1.0]:
		var ray := PhysicsRayQueryParameters3D.create(jp + Vector3(0, 1.0, 0), jp + Vector3(0, 1.0, 0) + n_in * sgn * 4.0, 1)
		wall = space.intersect_ray(ray)
		if not wall.is_empty():
			n_in *= sgn
			break
	if wall.is_empty():
		print("T3: no unit behind the %s" % kind)
		return
	var along := n_in.cross(Vector3.UP)
	var face: Vector3 = wall["position"]
	var lane := jp + n_in * (face - jp).dot(n_in) - n_in * (0.45 + 1.15)
	lane.y = 0.0
	var tb := BoxShape3D.new()
	tb.size = Vector3(2.6, 2.3, 6.0)
	var tq := PhysicsShapeQueryParameters3D.new()
	tq.shape = tb
	tq.collision_mask = 1
	tq.exclude = [truck.get_rid()]
	for sgn in [1.0, -1.0]:
		tq.transform = Transform3D(Basis(Vector3.UP, atan2(along.x, along.z)), lane + along * sgn * 13.0 + Vector3(0, 1.65, 0))
		if space.intersect_shape(tq, 1).is_empty():
			along *= sgn
			break
	await get_tree().physics_frame
	truck.place(lane + Vector3(0, 0.3, 0) + along * 13.0, atan2(along.x, along.z))
	await _frames(12)
	# out in front, off the lane: the truck comes at the camera through the gnomes
	var cam: Vector3 = jp - along * 8.0 - n_in * 4.8
	cam.y = 1.3
	var aim := func() -> Vector3: return jp.lerp(truck.global_position, 0.3) + Vector3(0, 0.9, 0)
	_scam.fov = 58.0
	_scam.global_position = cam
	_scam.look_at(aim.call())
	_t3_live()
	await _frames(6)
	_t3_cut("smash_" + kind)
	truck.launch(-along * 12.0)
	await _t3_follow(2.1, aim, Callable(), 0.1)
	truck.launch(Vector3.ZERO)
	_t3_skip()


## A parked car, shoved down the street (and crumpled) by the truck; slow motion as it hits.
func _t3_parked(home: Vector3) -> void:
	var truck = world.truck
	var cars: Array = get_tree().get_nodes_in_group("parked_cars")
	cars.sort_custom(func(x, y): return (x as Node3D).global_position.distance_to(home) < (y as Node3D).global_position.distance_to(home))
	var car: RigidBody3D = null
	var run := Vector3.ZERO
	var cam := Vector3.INF
	for cc in cars.slice(0, 40):
		var cp: Vector3 = (cc as Node3D).global_position
		var own: Array = [(cc as RigidBody3D).get_rid()]
		var dir := _clear_run(cp, 16.0, false, own)
		if dir == Vector3.ZERO:
			continue
		var cm := _t3_smash_cam(cp, dir, own)
		if cm == Vector3.INF:
			continue
		car = cc
		run = dir
		cam = cm
		break
	if car == null:
		print("T3: no parked car to hit")
		return
	var target := Vector3(car.global_position.x, 0, car.global_position.z)
	await get_tree().physics_frame
	truck.place(target + run * 16.0 + Vector3(0, 0.3, 0), atan2(run.x, run.z))
	await _frames(15)
	var aim := func() -> Vector3: return target.lerp(truck.global_position, 0.3) + Vector3(0, 1.1, 0)
	_scam.fov = 55.0
	_scam.global_position = cam
	_scam.look_at(aim.call())
	_t3_live()
	await _frames(6)
	_t3_cut("smash_car")
	truck.launch(-run * 15.0)
	var look := [aim.call()]
	var hit := -1
	for f in 200:
		await get_tree().physics_frame
		look[0] = (look[0] as Vector3).lerp(aim.call(), 0.08)
		_scam.look_at(look[0])
		if hit < 0 and car.linear_velocity.length() > 2.5:
			hit = f
			Engine.time_scale = 0.3
		if hit >= 0 and f == hit + 18:
			Engine.time_scale = 1.0
		if hit >= 0 and f >= hit + 64:
			break
		if hit < 0 and f > 110:
			break
	Engine.time_scale = 1.0
	truck.launch(Vector3.ZERO)
	_t3_skip()
	print("T3 parked car: hit %s" % str(hit >= 0))


## The landing on Palm Isle, and the crew there with the plane for the logo.
func _t3_end() -> void:
	var a = world.players[97]
	var b = world.players[98]
	var c = world.players[99]
	var v = await _pilot_in(39)
	var p = world.local_player()
	_t3_view(false)
	# 13. touchdown on Palm Isle
	v.place(Vector3(-330.0, 11.0, -490.0), 0.0)
	v.launch(Vector3(0, -2.0, -31.0))
	v.power = 0.4
	v.air_k = 1.0
	p.test_drive = Vector3(-1, 0, 0)
	_scam.fov = 50.0
	_scam.global_position = Vector3(-313.5, 1.2, -588.0)
	_scam.look_at(v.global_position + Vector3(0, 1.6, 0))
	_t3_live()
	await _run(0.2, func(t): _scam.look_at(v.global_position + Vector3(0, 1.6, 0)))
	_t3_cut("land")
	var down := [false]
	await _t3_follow(3.6, func(): return v.global_position + Vector3(0, 1.6, 0), Callable(), 0.15, func(t):
		if not down[0] and v.air_k < 0.1 and v._grounded > 0:
			down[0] = true
			p.test_drive = Vector3(-1, 0, 1))
	_t3_skip()
	print("T3 landed %s, at %s, %.1f m/s" % [str(down[0]), str(v.global_position), v.speed])
	# 14. the end: the crew with their things on the apron, the plane behind; the logo goes over it
	var palm: Dictionary = world.anchors["transport"]["palm"]
	p.test_drive = Vector3.ZERO
	v.place(palm["pos"], float(palm["yaw"]))
	await _secs(0.4)
	p.test_interact = true
	await _secs(1.8)
	var pp: Vector3 = Vector3(v.global_position.x, 0.0, v.global_position.z)
	var pf: Vector3 = -v.global_basis.z
	pf = Vector3(pf.x, 0, pf.z).normalized()
	var left: Vector3 = -v.global_basis.x
	left = Vector3(left.x, 0, left.z).normalized()
	var cam0: Vector3 = pp + pf * 16.0 + left * 10.0 + Vector3(0, 1.6, 0)
	var look0: Vector3 = pp + left * 9.0 + Vector3(0, 2.4, 0)
	var fwd: Vector3 = Vector3(look0.x - cam0.x, 0, look0.z - cam0.z).normalized()
	var right: Vector3 = fwd.cross(Vector3.UP)
	var crew: Vector3 = Vector3(cam0.x, 0.0, cam0.z) + fwd * 8.0 + right * 4.5   # (right of the logo)
	var face := atan2(fwd.x, fwd.z)   # (facing the camera)
	_put(p, pp - pf * 25.0 + Vector3(0, 0.1, 0), null)
	_bot(97, "Dana", 2, crew - right * 1.0 + Vector3(0, 0.1, 0), face + 0.15)
	_bot(98, "Kevin", 1, crew + fwd * 0.4 + Vector3(0, 0.1, 0), face)
	_bot(99, "Sam", 3, crew + right * 1.0 + Vector3(0, 0.1, 0), face - 0.15)
	var flams: Array = []
	for it in world.items:
		if it.kind == "flamingo":
			flams.append(it)
	if flams.size() > 0:
		# Sam holds a flamingo up like a trophy
		var up_at: Vector3 = crew + right * 1.0 + fwd * 0.45 + Vector3(0, 2.3, 0)
		await _place_item(flams[0], Transform3D(Basis(), up_at))
		_hold(c, flams[0], Vector3.ZERO, up_at)
	if flams.size() > 1:
		await _place_item(flams[1], Transform3D(Basis(Vector3.UP, face), crew - fwd * 1.4 + right * 0.3 + Vector3(0, 0.6, 0)))
	var plant = _item_kind("plant")
	if plant != null:
		var hold_k: Vector3 = crew + fwd * 0.95 + Vector3(0, 1.15, 0)
		await _place_item(plant, Transform3D(Basis(), hold_k))
		_hold(b, plant, Vector3.ZERO, hold_k)
	_scam.fov = 50.0
	_scam.global_position = cam0
	_scam.look_at(look0)
	await _secs(0.5)
	_t3_live()
	await _frames(8)
	_t3_cut("end")
	print("TRAILER_LOGO frame %d" % Engine.get_frames_drawn())
	await _run(4.3, func(t):
		var s := smoothstep(0.0, 1.0, t)
		_scam.global_position = cam0 - fwd * (s * 1.6) + Vector3(0, s * 0.9, 0)
		_scam.look_at(look0 + Vector3(0, s * 0.5, 0)))


# ---------------------------------------------------------------- free roam

## --autotest --freeroam: no job; the whole fleet is out, and the street's cars and bicycles
## can be taken, driven and left.
func _free_roam_tests() -> void:
	var p = world.local_player()
	_check("free roam: local player spawned", p != null)
	if p == null:
		return
	_check("free roam: no cargo, no client", world.items.all(func(it): return it.junk), "%d items" % world.items.size())
	var kinds: Array = []
	for v in world.vehicles:
		if v != null:
			kinds.append(v.kind)
	_check("free roam: the whole fleet is out", kinds.has("truck") and kinds.has("ship") and kinds.has("train") and kinds.has("plane"), str(kinds))

	# a car from the traffic: walk up to it, E
	var tr = world.anchors.get("traffic")
	var car = null
	var cd := INF
	for c in tr.cars:
		var d: float = (c["body"] as Node3D).global_position.distance_to(p.global_position)
		if d < cd:
			cd = d
			car = c
	var n0: int = tr.cars.size()
	var body: Node3D = car["body"]
	_put(p, body.global_position - body.global_basis.x * 1.75 + Vector3(0, 0.3, 0), body.global_position)
	await _frames(1)
	p.test_look_at = null
	p.test_interact = true
	await _frames(4)
	var v = world.vehicle_of(p.peer_id)
	_check("free roam: takes a car out of the traffic", v != null and v.kind == "car" and tr.cars.size() == n0 - 1,
		"%s, traffic %d -> %d" % [str(v.get("car_kind")) if v != null else "none", n0, tr.cars.size()])
	if v != null:
		await _frames(30)
		var cam: Vector3 = p.camera.global_position
		var lc: Vector3 = v.global_transform.affine_inverse() * cam
		_check("free roam: the camera follows from behind", lc.z > 2.0 and lc.y > 1.0 and cam.distance_to(v.global_position) < 14.0, "local %s" % str(lc))
		var z0: Vector3 = v.global_position
		p.test_drive = Vector3(1, 0, 0)
		var vmax := 0.0
		for i in 180:
			await get_tree().physics_frame
			vmax = maxf(vmax, v.speed)
		var dist: float = v.global_position.distance_to(z0)
		_check("free roam: the car drives", dist > 8.0, "%.1f m in 3 s, top %.1f m/s" % [dist, vmax])
		p.test_drive = Vector3(0.6, 1, 0)
		var roll := 0.0
		for i in 120:
			await get_tree().physics_frame
			roll = maxf(roll, absf(v.global_basis.x.y))
		_check("free roam: it corners without falling over", v.is_upright() and roll < 0.3, "roll %.2f" % roll)
		p.test_drive = Vector3(-1, 0, 0)
		await _secs(1.5)
		p.test_drive = Vector3.ZERO
		await _secs(1.5)
		p.test_interact = true
		await _frames(4)
		var out_d: float = p.global_position.distance_to(v.global_position)
		_check("free roam: gets out beside it", world.vehicle_of(p.peer_id) == null and out_d < 3.5 and out_d > 0.8, "%.1f m" % out_d)
		await _frames(20)
		p.test_interact = true
		await _frames(4)
		_check("free roam: gets back in", world.vehicle_of(p.peer_id) == v)
		p.test_interact = true
		await _frames(4)

	# a parked car
	var best = null
	var bd := INF
	for b in get_tree().get_nodes_in_group("parked_cars"):
		var d: float = (b as Node3D).global_position.distance_to(p.global_position)
		if v != null and (b as Node3D).global_position.distance_to(v.global_position) < 7.0:
			continue      # (or it's the one just left that opens its door)
		if d < bd and world.anchors["woods"].in_the_way(b.global_position, b.global_position - (b as Node3D).global_basis.z * 12.0, 1.1):
			continue      # (it's parked with its nose to a tree)
		if d < bd and not _ahead(b, 9.0).is_empty():
			continue      # (or to a house, in somebody's drive)
		if d < bd:
			bd = d
			best = b
	if best != null:
		var bp: Vector3 = best.global_position
		print("parked car %s at %s, ahead of it %s" % [best.model.kind, str(bp), str(_ahead(best, 9.0))])
		_put(p, bp - best.global_basis.x * 1.8 + Vector3(0, 0.3, 0), bp)
		await _frames(2)
		p.test_interact = true
		await _frames(4)
		p.test_look_at = null
		var pv = world.vehicle_of(p.peer_id)
		_check("free roam: takes a parked car", pv != null and pv != v and pv.kind == "car" and not is_instance_valid(best),
			"%.1f m away" % bd)
		if pv != null:
			p.test_drive = Vector3(1, 0, 0)
			var far := 0.0
			for i in 9:
				await _secs(0.25)
				far = maxf(far, pv.global_position.distance_to(bp))
				print("  driven %.1f m, %.1f m/s, rolls %.2f, %s" % [pv.global_position.distance_to(bp), pv.linear_velocity.length(), pv.global_basis.y.y, str(pv.get_colliding_bodies().map(func(b): return str(b.name)))])
			p.test_drive = Vector3(-1, 0, 0)
			await _secs(0.8)
			p.test_drive = Vector3.ZERO
			_check("free roam: the parked car drives off", far > 3.0, "%.1f m" % far)
			p.test_interact = true
			await _frames(4)

	# a bicycle (the nearest ones with room in front of them: some stand facing a tree. And if somebody walks into
	# the way of the first, the next one will do)
	var bikes: Array = []
	for b in get_tree().get_nodes_in_group("bicycles"):
		var from: Vector3 = (b as Node3D).global_position + Vector3(0, 0.6, 0)
		var way := PhysicsRayQueryParameters3D.create(from, from - (b as Node3D).global_basis.z * 18.0, 1)
		way.exclude = [(b as CollisionObject3D).get_rid()]
		if world.get_world_3d().direct_space_state.intersect_ray(way).is_empty():
			bikes.append(b)
	bikes.sort_custom(func(x, y): return (x as Node3D).global_position.distance_to(p.global_position) < (y as Node3D).global_position.distance_to(p.global_position))
	_check("free roam: there are bicycles about", not bikes.is_empty())
	for k in mini(bikes.size(), 3):
		var bike = bikes[k]
		var kp: Vector3 = bike.global_position
		_put(p, kp - bike.global_basis.x * 0.9 + Vector3(0, 0.3, 0), kp)
		await _frames(2)
		p.test_interact = true
		await _frames(4)
		p.test_look_at = null
		var bv = world.vehicle_of(p.peer_id)
		_check("free roam: hops on a bicycle", bv != null and bv.kind == "bike")
		if bv == null:
			break
		var b0: Vector3 = bv.global_position
		p.test_drive = Vector3(1, 0, 0)
		var bmax := 0.0
		var hit := {}
		for i in 240:
			await get_tree().physics_frame
			bmax = maxf(bmax, bv.speed)
			for o in bv.get_colliding_bodies():
				hit["%s layer %d at %s" % [o.name, o.collision_layer, str((o as Node3D).global_position.snapped(Vector3.ONE * 0.1))]] = true
			if OS.has_environment("PIVOT_DEBUG_BIKE") and i % 30 == 0:
				print("BIKE f%d g=%d th=%.2f v=%s comp=%s sleep=%s frozen=%s contacts=%s pos=%s" % [i, bv._grounded, bv.throttle, str(bv.linear_velocity), str(bv._comp), str(bv.sleeping), str(bv.freeze), str(hit.keys()), str(bv.global_position)])
		p.test_drive = Vector3(1, 0.7, 0)
		await _secs(1.5)
		p.test_drive = Vector3.ZERO
		await _secs(1.0)
		var bd2: float = bv.global_position.distance_to(b0)
		var fine: bool = bd2 > 6.0 and bmax < 11.0 and bv.is_upright()
		var says := "%.1f m, top %.1f m/s, up %.2f, ran into %s" % [bd2, bmax, bv.global_basis.y.y, str(hit.keys())]
		if fine or k == mini(bikes.size(), 3) - 1:
			_check("free roam: pedals off on it", fine, says)
		else:
			print("  bicycle %d: %s" % [k, says])
		p.test_interact = true
		await _frames(4)
		_check("free roam: gets off the bicycle", world.vehicle_of(p.peer_id) == null)
		if fine:
			break

	# the boat at the port: in at the wheelhouse door
	for sv in world.vehicles:
		if sv != null and sv.kind == "ship":
			_put(p, sv.door_position(0) + Vector3(0, 0.4, 0), sv.global_position)
			await _frames(3)
			p.test_interact = true
			await _frames(4)
			_check("free roam: takes the boat out", world.vehicle_of(p.peer_id) == sv)
			p.test_interact = true
			await _frames(4)
	print("free roam: %d vehicles, top speed %.1f m/s" % [world.vehicles.size(), float(world.stats["top_speed"])])


## PIVOT_LOOK=what PIVOT_AT="x,y,z[,r];..." : what stands there (its shape, its meshes).
func _look_what() -> void:
	for s in OS.get_environment("PIVOT_AT").split(";", false):
		var v := s.split_floats(",")
		var at := Vector3(v[0], v[1], v[2])
		var q := PhysicsShapeQueryParameters3D.new()
		var ball := SphereShape3D.new()
		ball.radius = v[3] if v.size() > 3 else 0.5
		q.shape = ball
		q.transform = Transform3D(Basis(), at)
		q.collision_mask = 0xFFFFFFFF
		print("WHAT is at %s" % at)
		for h in world.get_world_3d().direct_space_state.intersect_shape(q, 24):
			var o: CollisionObject3D = h["collider"]
			var cs = o.shape_owner_get_owner(o.shape_find_owner(h["shape"]))
			print("WHAT   %s (%s, layer %d) at %s, shape %s %s, metas %s, meshes %s" % [world.get_path_to(o), o.get_class(), o.collision_layer, o.global_position.snapped(Vector3.ONE * 0.01),
				cs.global_position.snapped(Vector3.ONE * 0.01) if cs is Node3D else "-", (cs.shape.get("size") if cs is CollisionShape3D else ""), o.get_meta_list(),
				o.find_children("*", "MeshInstance3D", true, false).map(func(m: Node) -> String: return str((m as MeshInstance3D).mesh.get_aabb().size.snapped(Vector3.ONE * 0.01)))])


## PIVOT_LOOK=sites PIVOT_FIND="name,x,z,r[,how far the road may be];…": somewhere near there for a job to begin or to
## end (places.gd): seven metres by five of open, level ground, and a road beside it with room for the truck.
## Without PIVOT_FIND: whether the ones there are still are.
func _look_sites() -> void:
	const Places = preload("res://scripts/places.gd")
	await _ticks(4)
	if not OS.has_environment("PIVOT_FIND"):
		var bad := 0
		for k: String in Places.LIST:
			var e: Array = Places.LIST[k]
			var m := _bay(e[1], e[2])
			var t := _truck_room(e[3], e[4]) if not k.ends_with("stop") else ""     # (nobody gets there by truck)
			if m[0] > 1.1 or m[1] != "" or t != "":
				bad += 1
				print("SITE %s: slope %.2f, in the way: %s, the truck: %s" % [k, m[0], m[1], t])
		print("SITES DONE %d, %d bad" % [Places.LIST.size(), bad])
		return
	for s in OS.get_environment("PIVOT_FIND").split(";", false):
		var w := s.split(",")
		var c := Vector3(float(w[1]), 0, float(w[2]))
		var r := float(w[3]) if w.size() > 3 else 26.0
		var far := float(w[4]) if w.size() > 4 else 22.0
		var steep := float(w[5]) if w.size() > 5 else 0.55
		var roads := _roads_by(c, r + far)
		var found: Array = []
		var why := {}
		var x := -r
		while x <= r:
			var z := -r
			while z <= r:
				var p := c + Vector3(x, 0, z)
				z += 2.0
				if Vector2(p.x - c.x, p.z - c.z).length() > r:
					continue
				p.y = _ground_at(p)
				var way := _road_at(roads, p, far)
				if p.y < -0.9 or way.is_empty() or way[2] < 6.0:
					why["no road"] = why.get("no road", 0) + 1
					continue
				# (its rows end at the road, or stand across to it)
				var to: Vector3 = way[0] - p
				var yaw := atan2(to.x, to.z)      # (away from the road)
				var m := _bay(p, yaw)
				if m[0] > steep or m[1] != "":
					var k: String = "slope" if m[1] == "" else m[1]
					why[k] = why.get(k, 0) + 1
					continue
				why["bay ok"] = why.get("bay ok", 0) + 1
				# the truck: on the road beside it, or in the yard with its nose to the road
				var best: Array = []
				for i in 16:
					for far_: float in ([9.0, 12.0, 15.0, 19.0] if w.size() < 6 else [9.0, 12.0, 15.0, 19.0, 24.0, 29.0]):
						var t := p + Basis(Vector3.UP, TAU * i / 16.0) * Vector3.FORWARD * far_
						t.y = _ground_at(t)
						var road := _road_at(roads, t, far)
						if t.y < p.y - 2.5 or t.y > p.y + 2.5 or road.is_empty():
							continue
						for turn in 8:
							var ty := TAU * turn / 8.0
							if road[2] < 3.5:
								# (along it, on the right)
								if turn > 1:
									break
								var d: Vector3 = road[1] * (1.0 if turn == 0 else -1.0)
								ty = atan2(-d.x, -d.z)
								t = road[0] + Vector3(-d.z, 0, d.x) * 0.5
								t.y = _ground_at(t)
							var tb := Basis(Vector3.UP, ty)
							var tilt := absf(_ground_at(t + tb * Vector3(1.0, 0, 0)) - _ground_at(t - tb * Vector3(1.0, 0, 0))) + absf(_ground_at(t + tb * Vector3(0, 0, 3.5)) - _ground_at(t - tb * Vector3(0, 0, 3.5))) * 0.5
							if tilt > 0.5 or _truck_room(t, ty) != "":
								continue
							var space: PhysicsDirectSpaceState3D = world.get_world_3d().direct_space_state
							if not space.intersect_ray(PhysicsRayQueryParameters3D.create(p + Vector3(0, 1.3, 0), t + Vector3(0, 1.7, 0), 1 | 16)).is_empty() or \
									not space.intersect_ray(PhysicsRayQueryParameters3D.create(t + Vector3(0, 1.7, 0), road[0] + Vector3(0, 1.2, 0), 1 | 16)).is_empty():
								continue
							var nose := (tb * Vector3.FORWARD).dot(((road[0] as Vector3) - t).normalized()) if road[2] > 3.5 else 1.0
							var score: float = tilt * 20.0 + road[2] * 0.4 - nose * 4.0 + far_ * 0.3
							if best.is_empty() or score < best[0]:
								best = [score, t, ty, (t - p).normalized(), road[2], road[3]]
				if not best.is_empty():
					var away: Vector3 = best[3]
					var m2 := _bay(p, atan2(away.x, away.z))
					if m2[0] > steep or m2[1] != "":
						away = to.normalized()
					found.append([Vector2(x, z).length() + m[0] * 30.0 + best[0], p, yaw if m[1] == "" and _bay(p, atan2(away.x, away.z))[1] != "" else atan2(away.x, away.z), best[1], best[2], m[0], best[4], best[5]])
			x += 2.0
		found.sort_custom(func(a: Array, b: Array) -> bool: return a[0] < b[0])
		for i in mini(found.size(), 1):
			var e: Array = found[i]
			print("FOUND \t\"%s\": [\"\", Vector3(%.1f, %.2f, %.1f), %.2f, Vector3(%.1f, %.2f, %.1f), %.2f],   # %s, slope %.2f, the truck %.0f m off, the road %.0f m from it" % [w[0], e[1].x, e[1].y, e[1].z, e[2], e[3].x, e[3].y, e[3].z, wrapf(e[4], -PI, PI), e[7], e[5], Vector2(e[3].x - e[1].x, e[3].z - e[1].z).length(), e[6]])
		if found.is_empty():
			print("FOUND nothing for %s: %s" % [w[0], why])
	print("SITES DONE")


## The pieces of road within `reach` of `p`: the isles' (tracks, too) and the towns'. [a, b, what it's called]
func _roads_by(p: Vector3, reach: float) -> Array:
	const Isle = preload("res://scripts/isle.gd")
	const Roads = preload("res://scripts/roads.gd")
	var out: Array = []
	for k in Isle.KINDS:
		for l: Dictionary in Isle.book(k).lines:
			var line: PackedVector3Array = l["line"]
			for i in line.size() - 1:
				if Vector2(line[i].x - p.x, line[i].z - p.z).length() < reach:
					out.append([line[i], line[i + 1], "%s (%s)" % [l["name"], l["sort"]]])
	for i in Roads.lanes:
		var w: Roads.Way = Roads.ways[i]
		if w.line.size() == 2:
			var q := Geometry3D.get_closest_point_to_segment(p, w.line[0], w.line[1])
			if Vector2(q.x - p.x, q.z - p.z).length() < reach:
				out.append([w.line[0], w.line[1], "street"])
	return out


## [the place on the nearest of them, which way it runs there, how far that is, what it's called], or nothing within `far`.
func _road_at(roads: Array, p: Vector3, far: float) -> Array:
	var best: Array = []
	var d := far
	for e: Array in roads:
		var q := Geometry3D.get_closest_point_to_segment(p, e[0], e[1])
		var k := Vector2(q.x - p.x, q.z - p.z).length()
		if k < d:
			d = k
			best = [q, ((e[1] as Vector3) - (e[0] as Vector3)).normalized(), k, e[2]]
	return best


## PIVOT_LOOK=downhill: can the truck be driven down from the summit with a piano in the back? (job "It's All
## Downhill From Here")
func _look_downhill() -> void:
	var id := 0
	for i in world.Jobs.count():
		if str(world.Jobs.get_job(i)["pickup"]) == "summit":
			id = i
	world.load_job(id)
	await _secs(1.0)
	var v = world.truck
	var p = world.local_player()
	var z := 0.0
	for it in world.items:
		if not it.junk:
			it.global_transform = v.global_transform * Transform3D(Basis(Vector3.UP, PI / 2), Vector3(0, 0.75 + it.half_extents.y, -1.0 + z))
			z += 1.3
	await _secs(1.5)
	for it in world.items:
		if not it.junk:
			world.request_strap(it.item_id)
	await _secs(0.3)
	_put(p, v.door_position(0) + Vector3(0, 0.1, 0), null)
	await _secs(0.4)
	p.test_interact = true
	await _secs(0.4)
	print("DOWN at %s, driver %d, strapped %s" % [v.global_position.snapped(Vector3.ONE), v.driver(), world.items.filter(func(i) -> bool: return i.strapped).size()])
	var line := preload("res://scripts/isle.gd").way("snow", "Regret Run")
	line.append(world.stops[0]["at"] + Vector3(0, 0, -9.0))
	var want := float(OS.get_environment("PIVOT_V")) if OS.has_environment("PIVOT_V") else 7.0
	var k := 0
	var t := 0.0
	var top := 0.0
	var tilt := 1.0
	var over := 0
	while k < line.size() and t < 240.0:
		var q := Vector2(line[k].x - v.global_position.x, line[k].z - v.global_position.z).length()
		if k < line.size() - 1 and Vector2(line[k + 1].x - v.global_position.x, line[k + 1].z - v.global_position.z).length() < q:
			q = 0.0
		if fmod(t, 15.0) < 0.017 and t > 50.0:
			print("DOWN   t %.0f: point %d at %s, truck at %s, %.1f m/s" % [t, k, line[k].snapped(Vector3.ONE), v.global_position.snapped(Vector3.ONE), v.speed])
		if q < (7.0 if k < line.size() - 1 else 6.0):
			k += 1
			if k % 20 == 0:
				print("DOWN   %d of %d after %.0f s at %s, %.1f m/s" % [k, line.size(), t, v.global_position.snapped(Vector3.ONE), v.speed])
			continue
		p.test_drive = Vector3(clampf((want - v.speed) * 0.5, -1.0, 1.0), _steer_to(v, line[k]), 0)
		await get_tree().physics_frame
		t += 1.0 / 60.0
		top = maxf(top, v.speed)
		tilt = minf(tilt, v.global_basis.y.y)
		if v.global_basis.y.y < 0.3:
			over += 1
			if over > 240:
				break
	p.test_drive = Vector3(0, 0, 1)
	await _secs(1.0)
	print("DOWN %s after %.0f s: %d of %d, top %.1f m/s, least upright %.2f, at %s, the piano %d%%" % ["DONE" if k >= line.size() else "STUCK", t, k, line.size(), top, tilt, v.global_position.snapped(Vector3.ONE), int(world.items[0].condition)])


## PIVOT_LOOK=drives: the truck is driven all the way of the jobs PIVOT_JOBS=74,80,... (all that go by road, without it),
## along the roads the arrow shows. Does it get there, on its wheels?
func _look_drives() -> void:
	const Roads = preload("res://scripts/roads.gd")
	var ids: Array = []
	if OS.has_environment("PIVOT_JOBS"):
		for s in OS.get_environment("PIVOT_JOBS").split(","):
			ids.append(int(s))
	else:
		ids = range(world.Jobs.count())
	var want := float(OS.get_environment("PIVOT_V")) if OS.has_environment("PIVOT_V") else 12.0
	var bad := 0
	var n := 0
	for id: int in ids:
		if world.Jobs.get_job(id).has("transport"):
			continue
		n += 1
		world.load_job(id)
		await _secs(0.6)
		var v = world.truck
		var p = world.local_player()
		# (it's the way there that counts: nobody else on the road, and nothing in the back)
		_put(p, v.door_position(0) + Vector3(0, 0.1, 0), null)
		await _secs(0.3)
		p.test_interact = true
		await _secs(0.4)
		var said := ""
		var helped := ""
		for stop: Dictionary in world.stops:
			var goal: Vector3 = stop["at"]
			var line := Roads.path(v.global_position, goal, -v.global_basis.z)
			if line.is_empty():
				said += " NO ROAD"
				break
			var near := line[line.size() - 1].distance_to(goal)
			var k := 1
			var t := 0.0
			var still := 0.0
			var back := 0.0
			var tries := 0
			var limit := 60.0
			for i in line.size() - 1:
				limit += line[i].distance_to(line[i + 1]) / 5.0
			while k < line.size() and t < limit and said == "":
				var at := Vector2(v.global_position.x, v.global_position.z)
				while k < line.size() and at.distance_to(Vector2(line[k].x, line[k].z)) < 6.0:
					k += 1
				if k >= line.size() or at.distance_to(Vector2(goal.x, goal.z)) < 14.0 or k >= line.size() - 2 and at.distance_to(Vector2(line[k].x, line[k].z)) < 10.0:
					break
				# (slower into a bend)
				var f: Vector3 = -v.global_basis.z
				var off := 0.0
				var ahead := 0.0
				for i in range(k, mini(k + 12, line.size())):
					var to: Vector3 = line[i] - v.global_position
					off = maxf(off, absf(wrapf(atan2(-to.x, -to.z) - atan2(-f.x, -f.z), -PI, PI)))
					ahead += line[i].distance_to(line[i - 1])
					if ahead > 16.0:
						break
				var pace := want * clampf(1.15 - off * 1.0, 0.22, 1.0)
				if back > 0.0:
					back -= 1.0 / 60.0
					p.test_drive = Vector3(-0.8, -_steer_to(v, line[k]), 0)
				else:
					p.test_drive = Vector3(clampf((pace - v.speed) * 0.6, -1.0, 1.0), _steer_to(v, line[k]), 0)
				if fmod(t, 0.5) < 0.017:
					world.anchors["traffic"].clear(v.global_position - v.global_basis.z * 14.0, 32.0)
				await get_tree().physics_frame
				t += 1.0 / 60.0
				still = still + 1.0 / 60.0 if absf(v.speed) < 0.7 else 0.0
				if still > 2.5 and back <= 0.0:
					back = 2.0
					still = -2.0
					tries += 1
					if tries > 3:
						# (the test's driver isn't much of one: back on the road, and on. But where was that?)
						helped += " (%d,%d)" % [v.global_position.x, v.global_position.z]
						var near_ := PhysicsShapeQueryParameters3D.new()
						var hull := BoxShape3D.new()
						hull.size = v.hull_e * 2.0 + Vector3(0.7, -0.6, 0.7)
						near_.shape = hull
						near_.transform = v.global_transform * Transform3D(Basis(), v.hull_c + Vector3(0, 0.4, 0))
						near_.collision_mask = v.collision_mask
						near_.exclude = [v.get_rid()]
						for h in v.get_world_3d().direct_space_state.intersect_shape(near_, 12):
							var c: Node3D = h["collider"]
							print("STUCK   %s at %v, truck at %v facing %v, wants %v, %s" % [c.name, c.global_position.snapped(Vector3.ONE * 0.1), v.global_position.snapped(Vector3.ONE * 0.1), (-v.global_basis.z).snapped(Vector3.ONE * 0.1), line[k].snapped(Vector3.ONE * 0.1), c.get_meta("kind") if c.has_meta("kind") else c.get_meta_list()])
						var e: Vector3 = line[mini(k + 1, line.size() - 1)] - line[k]
						v.place(line[k] + Vector3(0, 0.4, 0), atan2(-e.x, -e.z))
						tries = 0
						back = 0.0
						still = 0.0
				if v.global_basis.y.y < 0.3:
					said = " ON ITS SIDE at %v" % v.global_position.snapped(Vector3.ONE)
				elif v.global_position.y < -2.5:
					said = " IN THE SEA at %v" % v.global_position.snapped(Vector3.ONE)
			if said == "" and t >= limit:
				said = " NOT THERE after %.0f s: at %v, wants to %v" % [t, v.global_position.snapped(Vector3.ONE), line[mini(k, line.size() - 1)].snapped(Vector3.ONE)]
			if said != "":
				break
			print("DRIVE   %d to %s: %.0f s, %.0f m short of it (the road ends %.0f m from it)" % [id, stop.get("name", "?"), t, v.global_position.distance_to(goal), near])
		p.test_drive = Vector3(0, 0, 1)
		if said != "":
			bad += 1
		print("DRIVE %d %s:%s" % [id, world.Jobs.get_job(id)["title"], (said if said != "" else " there") + (" STUCK at" + helped if helped != "" else "")])
	print("DRIVES DONE %d, %d bad" % [n, bad])


## PIVOT_LOOK=voyage: she's sailed from the port to the volcano and from there to the snow island, round everything
## that's in the way, and ties up at both.
func _look_voyage() -> void:
	var id := 0
	for i in world.Jobs.count():
		if String(world.Jobs.get_job(i)["title"]) == "Job One Hundred":
			id = i
	var v = await _pilot_in(id)
	var p = world.local_player()
	var legs := [[Vector3(140, 0, 430), Vector3(300, 0, 445), Vector3(380, 0, 520), Vector3(462, 0, 605), Vector3(518, 0, 607), Vector3(518, 0, 700), Vector3(512, 0, 770), Vector3(540, 0, 780)],
		[Vector3(545, 0, 620), Vector3(620, 0, 538), Vector3(700, 0, 524), Vector3(780, 0, 512), Vector3(850, 0, 400), Vector3(920, 0, 280), Vector3(1000, 0, 180), Vector3(1000, 0, -60), Vector3(860, 0, -290), Vector3(790, 0, -400)]]
	for k in 2:
		if OS.has_environment("PIVOT_LEG") and k != int(OS.get_environment("PIVOT_LEG")):
			continue
		if OS.has_environment("PIVOT_LEG") and k == 1:
			var from: Dictionary = world.anchors["transport"]["lavaport"]
			v.place(from["pos"], from["yaw"])
			_put(p, v.door_position(0) + Vector3(0, 0.1, 0), null)
			await _secs(0.5)
			if v.driver() == 0:
				p.test_interact = true
				await _secs(0.5)
			print("VOYAGE from the volcano, driver %d" % v.driver())
		var stop: Dictionary = world.stops[k]
		var dest: Vector3 = stop["berth"]
		var hub: Dictionary = world.anchors["transport"]["lavaport" if k == 0 else "snowport"]
		var fwd := Basis(Vector3.UP, float(hub["yaw"])) * Vector3.FORWARD
		var route: Array = legs[k] + [dest - fwd * 45.0, dest - fwd * 16.0]
		var t := 0.0
		var wp := 0
		var slow := 0.0
		while t < 420.0 and wp < route.size():
			var target: Vector3 = route[wp]
			var last := wp == route.size() - 1
			if Vector2(target.x - v.global_position.x, target.z - v.global_position.z).length() < (5.0 if last else 16.0):
				wp += 1
				continue
			var want := 10.0 if wp < route.size() - 2 else 2.5 if last else 5.0
			p.test_drive = Vector3(clampf((want - v.speed) * 0.6, -1.0, 1.0), _steer_to(v, target, 2.2), 0)
			await get_tree().physics_frame
			t += 1.0 / 60.0
			slow = slow + 1.0 / 60.0 if absf(v.speed) < 0.4 and t > 12.0 else 0.0
			if slow > 6.0:
				print("VOYAGE stuck at %s on the way to %s" % [v.global_position.snapped(Vector3.ONE), target])
				break
		p.test_drive = Vector3.ZERO
		var tw := 0.0
		while tw < 30.0 and not v.docked:
			await _secs(0.5)
			tw += 0.5
		await _hop_out(v)
		var tip: Vector3 = v.global_transform * (v.ramp_frame * Transform3D(Basis(Vector3.RIGHT, v.ramp_angle), Vector3.ZERO) * Vector3(0, 0, v.ramp_size.y))
		print("VOYAGE %s: %.0f s, docked %s, ramp's tip at %s, sticker %s next" % [stop["name"], t, v.docked, tip.snapped(Vector3.ONE * 0.1), char(65 + world.next_stop())])
		_put(p, v.door_position(0) + Vector3(0, 0.1, 0), null)
		await _secs(0.4)
		p.test_interact = true
		await _secs(0.4)
	print("VOYAGE DONE")


## PIVOT_LOOK=ways: how far every job has to go, by road (for its par time: jobs.gd).
func _look_ways() -> void:
	const Roads = preload("res://scripts/roads.gd")
	await _ticks(4)
	for id in world.Jobs.count():
		var j: Dictionary = world.Jobs.get_job(id)
		var pts: Array = [world._site(j["pickup"])["front"]]
		for d in (j["drop"] if j["drop"] is Array else [j["drop"]]):
			pts.append(world._site(d)["front"])
		var far := 0.0
		var told := PackedStringArray()
		for i in pts.size() - 1:
			var a := Roads.nearest(pts[i], 80.0)
			var b := Roads.nearest(pts[i + 1], 80.0)
			var leg: float = (pts[i] as Vector3).distance_to(pts[i + 1]) * 1.3
			if not a.is_empty() and not b.is_empty() and not j.has("transport"):
				var way := Roads.route((a[0] as Roads.Way).no, (b[0] as Roads.Way).no)
				var back := Roads.route((a[0] as Roads.Way).twin, (b[0] as Roads.Way).no) if (a[0] as Roads.Way).twin >= 0 else PackedInt32Array()
				var best := INF
				for r: PackedInt32Array in [way, back]:
					var l := 0.0
					for w in r:
						l += Roads.ways[w].long
					if not r.is_empty():
						best = minf(best, l)
				if best < INF:
					leg = best
				else:
					told.append("NO WAY")
			far += leg
			told.append("%.0f" % leg)
		print("WAY %d %.0f %d %s" % [id, far, (j["items"] as Array).size(), " ".join(told)])
	print("WAYS DONE")


## The ground under `p`: not a roof, not a tree.
func _ground_at(p: Vector3) -> float:
	var up := maxf(preload("res://scripts/isle.gd").height(p.x, p.z), 0.0)
	var ray := PhysicsRayQueryParameters3D.create(Vector3(p.x, up + 2.6, p.z), Vector3(p.x, up - 5.0, p.z), 1)
	var hit: Dictionary = world.get_world_3d().direct_space_state.intersect_ray(ray)
	return hit["position"].y if not hit.is_empty() else -9.0


## [how uneven it is, what's in the way] where a job's things would stand.
func _bay(p: Vector3, yaw: float) -> Array:
	var b := Basis(Vector3.UP, yaw)
	var lo := INF
	var hi := -INF
	for i in 5:
		for k in 4:
			var h := _ground_at(p + b * Vector3(-3.6 + i * 1.8, 0, -4.4 + k * 2.3))
			lo = minf(lo, h)
			hi = maxf(hi, h)
	if hi - lo > 1.3:
		return [hi - lo, ""]
	var q := PhysicsShapeQueryParameters3D.new()
	var box := BoxShape3D.new()
	box.size = Vector3(7.4, 2.4, 8.7)
	q.shape = box
	q.transform = Transform3D(b, Vector3(p.x, hi + 0.22 + 1.2, p.z) + b * Vector3(0, 0, -0.45))
	q.collision_mask = 1 | 2 | 16
	for h in world.get_world_3d().direct_space_state.intersect_shape(q, 4):
		return [hi - lo, "%s at %s" % [h["collider"].name, (h["collider"] as Node3D).global_position.snapped(Vector3.ONE * 0.1)]]
	var ray := PhysicsRayQueryParameters3D.create(Vector3(p.x, hi + 2.0, p.z), Vector3(p.x, hi + 14.0, p.z), 1)
	return [hi - lo, "" if world.get_world_3d().direct_space_state.intersect_ray(ray).is_empty() else "a roof"]


func _truck_room(p: Vector3, yaw: float) -> String:
	var q := PhysicsShapeQueryParameters3D.new()
	var box := BoxShape3D.new()
	box.size = Vector3(2.6, 2.4, 9.0)
	q.shape = box
	var b := Basis(Vector3.UP, yaw)
	var tip := (_ground_at(p + b * Vector3(0, 0, -3.5)) - _ground_at(p + b * Vector3(0, 0, 3.5))) / 7.0
	q.transform = Transform3D(b * Basis(Vector3.RIGHT, atan(tip)), p + Vector3(0, 1.75, 0))
	q.collision_mask = 1 | 16
	for h in world.get_world_3d().direct_space_state.intersect_shape(q, 4):
		return "%s at %s" % [h["collider"].name, (h["collider"] as Node3D).global_position.snapped(Vector3.ONE * 0.1)]
	return ""


## PIVOT_LOOK=lot PIVOT_RECT="x0,z0,x1,z1;…": what stands on a piece of land: trees, things that break, cars, lamps, loose things.
func _look_lot() -> void:
	for s in OS.get_environment("PIVOT_RECT").split(";", false):
		var v := s.split_floats(",")
		var r := Rect2(v[0], v[1], v[2] - v[0], v[3] - v[1])
		print("LOT %s" % r)
		var woods = world.anchors.get("woods")
		if woods != null:
			for i in woods.planted.size():
				var e: Array = woods.planted[i]
				if r.has_point(Vector2(e[1].x, e[1].z)):
					print("LOT   tree %d %s at %s, size %.2f" % [i, e[0], (e[1] as Vector3).snapped(Vector3.ONE * 0.1), e[3]])
		for i in Smash.items.size():
			var e: Dictionary = Smash.items[i]
			var p: Vector3 = e["pos"]
			if r.has_point(Vector2(p.x, p.z)) and not (e["node"] is Node and is_instance_valid(e["node"]) and str((e["node"] as Node).name).begins_with("cv_")):
				print("LOT   item %d %s%s at %s, r %.2f" % [i, e["kind"], " " + str(e.get("made", "")) if e.has("made") else "", p.snapped(Vector3.ONE * 0.1), e["r"]])
		for b in world.find_children("*", "RigidBody3D", true, false):
			var p: Vector3 = b.global_position
			if r.has_point(Vector2(p.x, p.z)):
				print("LOT   body %s at %s" % [b.name, p.snapped(Vector3.ONE * 0.1)])
		for l in world.city_lamps() if world.has_method("city_lamps") else []:
			print("LOT   lamp %s" % l)


## PIVOT_LOOK=surfaces: every mesh in the town that's drawn in more than one go, and why.
func _look_surfaces() -> void:
	var by := {}
	for gi in world.find_children("*", "GeometryInstance3D", true, false):
		var mesh: Mesh = null
		var n := 1
		if gi is MeshInstance3D:
			mesh = gi.mesh
		elif gi is MultiMeshInstance3D and gi.multimesh != null:
			mesh = gi.multimesh.mesh
			n = gi.multimesh.instance_count
		if mesh == null or mesh.get_surface_count() < 2:
			continue
		if not by.has(mesh):
			by[mesh] = [0, 0, "%s of %s" % [gi.name, gi.get_parent().name]]
		by[mesh][0] += 1
		by[mesh][1] += n
	var rows: Array = by.keys()
	rows.sort_custom(func(a, b): return by[a][0] * a.get_surface_count() > by[b][0] * b.get_surface_count())
	for m: Mesh in rows.slice(0, 60):
		var what: Array = []
		for s in m.get_surface_count():
			var mat := m.surface_get_material(s)
			var t: int = m.surface_get_array_index_len(s) / 3 if m is ArrayMesh else 0
			what.append("%s%s:%d" % [mat.resource_name if mat != null and mat.resource_name != "" else (mat.shader.resource_path.get_file() if mat is ShaderMaterial else str(mat).left(18)), "" if Skins.code(mat).is_empty() else "*", t])
		print("SURF x%-4d (%d) %s %s | %s" % [by[m][0], by[m][1], m.resource_name, by[m][2], " ".join(what)])

## PIVOT_LOOK=opening: what it costs to open and furnish one building of every kind, twice (the
## first time the furniture has to be fetched and put together). Headless; ms on this machine.
func _look_opening() -> void:
	var sh = world.shells
	sh.set_process(false)
	sh.set_physics_process(false)
	await _frames(3)
	var bs: Array = sh.get_script().bs
	var kinds := {}
	for i in bs.size():
		var b: Dictionary = bs[i]
		var key: String = str(b["kind"]) + "/" + str(b.get("shop_kind", b.get("style", "")))
		if b["kind"] in ["house", "flats"]:
			key = str(b["kind"]) + "/" + (str(b.get("shop_kind", "")) if b.get("shop", false) else "")
		if not kinds.has(key):
			kinds[key] = []
		if kinds[key].size() < 2:
			kinds[key].append(i)
	var rows: Array = []
	if OS.has_environment("PIVOT_WARM_LIST"):
		print("WARM town_folded ", Art._merged.keys())
		print("WARM town_scenes ", Art._scenes.keys())
	for turn in 2:
		for key in kinds:
			var list: Array = kinds[key]
			var i: int = list[mini(turn, list.size() - 1)]
			var t0 := Time.get_ticks_usec()
			var s = sh.open(i)
			var t1 := Time.get_ticks_usec()
			s.furnish()
			var worst := 0.0
			var sum := 0.0
			var n := 0
			var what := ""
			while not s.todo.is_empty():
				var room: Dictionary = s.b["plan"]["rooms"][s.todo[0][0]]
				var a := Time.get_ticks_usec()
				s.furnish_some()
				var ms := (Time.get_ticks_usec() - a) / 1000.0
				sum += ms
				n += 1
				if ms > worst:
					worst = ms
					what = str(room["theme"])
			await _frames(1)
			var t2 := Time.get_ticks_usec()
			sh.shut(i)
			var t3 := Time.get_ticks_usec()
			await _frames(1)
			rows.append([turn, key, (t1 - t0) / 1000.0, n, sum, worst, what, (t3 - t2) / 1000.0])
	if OS.has_environment("PIVOT_WARM_LIST"):
		# (every room there is, whatever the dice say: what warm.gd has to get ready)
		for i in bs.size():
			var s = sh.open(i)
			s.furnish()
			while not s.furnish_some():
				pass
			await _frames(1)
			sh.shut(i)
		await _frames(1)
		print("WARM folded ", Art._merged.keys())
		print("WARM scenes ", Art._scenes.keys())
		print("WARM boxes ", Art._boxes.keys())
	for turn in 2:
		var mine: Array = rows.filter(func(r): return r[0] == turn)
		mine.sort_custom(func(a, b): return a[5] > b[5])
		print("OPENING turn %d: %d kinds; opening avg %.1f worst %.1f; a room avg %.1f, worst %.1f; shutting avg %.1f" % [turn, mine.size(),
			_avg(mine, 2), mine.map(func(r): return r[2]).max(), _sum(mine, 4) / maxf(_sum(mine, 3), 1.0), mine[0][5], _avg(mine, 7)])
		for r in mine.slice(0, 22):
			print("OPENING  %-34s open %6.1f  rooms %2d  all %7.1f  worst %6.1f (%s)  shut %5.1f" % [r[1], r[2], r[3], r[4], r[5], r[6], r[7]])


func _sum(rows: Array, k: int) -> float:
	var s := 0.0
	for r in rows:
		s += float(r[k])
	return s


func _avg(rows: Array, k: int) -> float:
	return _sum(rows, k) / maxf(rows.size(), 1.0)


## PIVOT_LOOK=board (headless, --freeroam): walks up to every plane that stands about at the
## airport, gets in, sits still for a moment, gets out again. Then a walk through the terminal: in
## at a front door, past the gate, up the bridge, and up the tower's stairs.
func _look_board() -> void:
	var p = world.local_player()
	_fp(true)
	var list: Array = []
	for b in get_tree().get_nodes_in_group("parked_cars"):
		if String(b.kind).begins_with("air_"):
			list.append([b.kind, b.global_position, b.global_transform])
	print("PLANES standing about: %d" % list.size())
	var only := OS.get_environment("PIVOT_AIR")
	for e in list:
		if only == "none" or (only != "" and not only in String(e[0])):
			continue
		var xf: Transform3D = e[2]
		var door: Vector3 = xf * (Planes.door(e[0]) + Vector3(0, 0.3, 0))
		_put(p, door, xf.origin + Vector3(0, 1.5, 0))
		await _secs(0.4)
		var stood: Vector3 = p.global_position
		p.test_interact = true
		if OS.has_environment("PIVOT_REST"):
			for k in 14:
				await get_tree().physics_frame
				var vv = world.vehicle_of(1)
				if vv != null:
					print("   %d: y %.3f v %s  touching %s  on %d legs %d  holds %s" % [k, vv.global_position.y, vv.linear_velocity, vv.get_colliding_bodies(), vv._grounded, vv.legs.size(), vv._comp])
		await _secs(0.3)
		var v = world.vehicle_of(1)
		var ok: bool = v != null and v.kind == "plane" and v.plane_kind == e[0]
		_check("%s at (%.0f, %.0f): somebody gets in" % [e[0], xf.origin.x, xf.origin.z], ok, "stood at %s, in %s" % [stood - xf.origin, (v.plane_kind if v.kind == "plane" else v.kind) if v != null else "nothing"])
		if not ok:
			if v != null:
				p.test_interact = true
				await _secs(0.5)
			continue
		if OS.has_environment("PIVOT_REST"):
			for k in 10:
				print("   y %.2f  v %s  alt %.2f  on %d  power %.2f  lift %.2f  touching %s" % [v.global_position.y, v.linear_velocity, v.altitude, v._grounded, v.power, v.lift_input, v.get_colliding_bodies()])
				await _secs(0.25)
		else:
			await _secs(2.5)
		var moved: float = v.global_position.distance_to(xf.origin)
		_check("%s: it stays put" % e[0], moved < 0.8 and v.crashes == 0 and v.is_upright(), "moved %.2f, crashes %d" % [moved, v.crashes])
		p.test_interact = true
		await _secs(0.5)
		_check("%s: and out again" % e[0], world.vehicle_of(1) == null and p.global_position.y > -0.5, "at %s" % (p.global_position - xf.origin))
	# on foot
	var legs := {
		"through the terminal and up a bridge": [Vector3(-212.5, 0.2, -66.0), [Vector2(-216.9, -66.0), Vector2(-221.0, -66.0)], 0.0],
		"up the bridge to the plane's door": [Vector3(-236.0, 0.2, -86.0), [Vector2(-240.0, -86.0), Vector2(-246.0, -86.0), Vector2(-251.5, -86.0)], 3.0],
	}
	for n: String in legs:
		var leg: Array = legs[n]
		_put(p, leg[0], null)
		await _secs(0.3)
		var ok := true
		for to: Vector2 in leg[1]:
			var t := 0.0
			while t < 6.0 and Vector2(p.global_position.x, p.global_position.z).distance_to(to) > 0.5:
				p.test_look_at = Vector3(to.x, p.global_position.y + 1.5, to.y)
				p.test_move = Vector2(0, -1)
				await _frames(3)
				t += 0.05
			if t >= 6.0:
				ok = false
				print("   stuck at ", p.global_position, " on the way to ", to)
				break
		p.test_move = Vector2.ZERO
		await _secs(0.3)
		_check(n, ok and p.global_position.y > float(leg[2]) - 0.3, "at %s" % p.global_position)
	print("BOARD DONE")


## PIVOT_LOOK=races (--freeroam). PIVOT_PART=ways: every course's way, whether anything's in it, whether its stand is on something;
## drive: goes round them (PIVOT_K=0,3,…; PIVOT_CAR=car_sport), honking first; pics: pictures of one.
func _look_races() -> void:
	var R = world.anchors["races"]
	var part := OS.get_environment("PIVOT_PART")
	while R._todo < R.COURSES.size():
		await get_tree().physics_frame
	var ks: Array = range(R.COURSES.size())
	if OS.has_environment("PIVOT_K"):
		ks = Array(OS.get_environment("PIVOT_K").split(",")).map(func(s: String) -> int: return int(s))
	if part in ["", "ways"]:
		var t0 := Time.get_ticks_usec()
		for k in ks:
			R._way[k] = {}
			R.way(k)
		print("RACES worked out in %.1f ms" % ((Time.get_ticks_usec() - t0) / 1000.0))
		for k: int in ks:
			_race_way(R, k)
	if part in ["", "drive"]:
		for k: int in ks:
			await _race_drive(R, k)
	if part == "pics":
		await _race_pics(R, ks)
	print("RACES done")


func _race_way(R, k: int) -> void:
	const Land = preload("res://scripts/isle.gd")
	var e: Array = R.COURSES[k]
	var sort: String = e[2]
	var w: Dictionary = R.way(k)
	if w.is_empty():
		_check("%s: there's a way" % e[1], false, "none")
		return
	var line: PackedVector3Array = w["line"]
	var space: PhysicsDirectSpaceState3D = world.get_world_3d().direct_space_state
	var bad := ""
	var ball := SphereShape3D.new()
	ball.radius = {"road": 0.9, "sea": 1.6, "air": 9.0}[sort]
	var q := PhysicsShapeQueryParameters3D.new()
	q.shape = ball
	q.collision_mask = 1
	var hits := {}
	var turned := 0.0
	for i in line.size():
		if i > 1:
			var a := line[i - 1] - line[i - 2]
			var b := line[i] - line[i - 1]
			turned = maxf(turned, absf(wrapf(atan2(-b.x, -b.z) - atan2(-a.x, -a.z), -PI, PI)))
		if i % 2 == 0:
			q.transform = Transform3D(Basis(), line[i] + Vector3(0, {"road": 1.35, "sea": 1.15, "air": 0.0}[sort], 0))
			for h in space.intersect_shape(q, 4):
				var c: Node = h["collider"]
				if c is AnimatableBody3D and c.get_parent().name == "Traffic":
					continue
				var id: String = String(c.name) + " " + str(c.get_meta("kind") if c.has_meta("kind") else c.get_parent().name if c.get_parent() != null else "")
				if not hits.has(id):
					hits[id] = line[i].snapped(Vector3.ONE)
		if sort != "road" and (line[i].y - Land.height(line[i].x, line[i].z) < (0.65 if sort == "sea" else 12.0)) and Land.height(line[i].x, line[i].z) > -8.5:
			if not hits.has("the ground"):
				hits["the ground"] = [line[i].snapped(Vector3.ONE), snappedf(line[i].y - Land.height(line[i].x, line[i].z), 0.1)]
	if sort == "road":
		var under := 0.0
		for q2 in line:
			under = maxf(under, Land.height(q2.x, q2.z) - q2.y)
		print("  (at most %.2f m under the ground; starts %.1f m from its box)" % [under, line[0].distance_to(R.start(k)[0])])
	print("WAY %2d %-22s %-4s %5.0f m  %2d gates  gold %s silver %s bronze %s  avg %4.1f m/s, sharpest %.0f deg %s" % [k, e[1], sort, w["long"], (w["gates"] as Array).size(), R.clock(R.par(k, 3)), R.clock(R.par(k, 2)), R.clock(R.par(k, 1)),
		float(w["long"]) / float(w["gold"]), rad_to_deg(turned), "" if hits.is_empty() else "IN THE WAY: " + str(hits).left(400)])
	# what the stand stands on, and in
	var st: Dictionary = R._stand[k]
	var at: Vector3 = st["at"]
	var box := BoxShape3D.new()
	box.size = Vector3(4.6, 1.8, 1.0)
	q.shape = box
	var man: Node3D = st["man"]
	q.transform = Transform3D(man.global_basis, at + man.global_basis * Vector3(0.6, 0, 0) + Vector3(0, 1.35 if sort != "sea" else 1.9, 0))
	var own: Array = Smash.items[st["fan"]]["cols"] + Smash.items[st["board"]]["cols"]
	var near := []
	for h in space.intersect_shape(q, 16):
		var c: Node = h["collider"]
		if c in own or String(c.name).begins_with("Sack") or String(c.name).begins_with("Flag") or c is CharacterBody3D:
			continue
		near.append(String(c.name) + "/" + String(c.get_parent().name))
	var ys := []
	for d: Vector3 in [Vector3(-1.4, 0, 0), Vector3(2.8, 0, 0), Vector3(0.6, 0, 1.2), Vector3(0.6, 0, -1.2)]:
		var g := at + man.global_basis * d
		var ray := PhysicsRayQueryParameters3D.create(g + Vector3(0, 1.5 if sort != "sea" else 0.4, 0), g + Vector3(0, -4.0, 0), 1)
		ray.exclude = own.map(func(b: CollisionObject3D) -> RID: return b.get_rid())
		var h := space.intersect_ray(ray)
		ys.append(snappedf(h["position"].y - at.y, 0.01) if not h.is_empty() else NAN)
	if not near.is_empty():
		var free := []
		for along in range(-14, 15, 1):
			q.transform.origin = at + (R.start(k)[1] as Vector3) * along + man.global_basis * Vector3(0.6, 0, 0) + Vector3(0, 1.35, 0)
			if space.intersect_shape(q, 1).is_empty():
				free.append(along)
		print("  (free along the road: %s)" % str(free))
	print("  STAND at %v, ground %s%s" % [at.snapped(Vector3.ONE * 0.1), ys, "" if near.is_empty() else ", IN: " + str(near).left(200)])


## Something that goes for it: put into the box, honked in, driven along the line.
func _race_drive(R, k: int, shots := "") -> void:
	var e: Array = R.COURSES[k]
	var sort: String = e[2]
	var w: Dictionary = R.way(k)
	var p = world.local_player()
	var s: Array = R.start(k)
	var yaw := atan2(-s[1].x, -s[1].z)
	var v = null
	if p.vehicle != null:
		await _hop_out(p.vehicle)
	if shots != "":
		_blind(true)
	match sort:
		"road":
			var car: RigidBody3D = Cars.parked(world.level_root, OS.get_environment("PIVOT_CAR") if OS.has_environment("PIVOT_CAR") else "car_muscle", Color("#D3222A"), s[0] + Vector3(0, 0.25, 0), yaw)
			await _secs(0.4)
			_put(p, car.global_transform * Vector3(-1.9, 0.3, -0.2), car.global_position)
			await _secs(0.3)
		"sea":
			var B = world.anchors["boats"]
			for no in B.size():
				if B.kind_of(no) == "bt_speed" and B._all[no]["state"] == 0:
					_put(p, B.at(no) * Vector3(0, 1.6, 0), null)
					break
			await _secs(0.5)
		"air":
			v = world.PlaneScript.new()
			v.configure("air_biplane")
			v.setup(world, true)
			world.level_root.add_child(v)
			world.vehicles.append(v)
			world._event_all("seat", [p.peer_id, 0, world.vehicles.size() - 1])
			v.seats[0] = p.peer_id
			v.place(s[0] - s[1] * 130.0 + Vector3(0, 2, 0), yaw)
			v.launch(-v.global_basis.z * v.v_cruise * 0.95)
	if sort != "air":
		world.request_interact()
		await _secs(0.6)
		v = p.vehicle
		if v == null:
			_check("%s: in at the wheel" % e[1], false, "no")
			return
		v.place(s[0] + Vector3(0, 0.3 if sort == "road" else 0.0, 0), yaw)
		await _secs(1.2)
		_check("%s: the box knows them" % e[1], R.box == k, "%d" % R.box)
		R.honked()
		await _ticks(5)
		_check("%s: three, two, one" % e[1], R.on == k and R.phase == "count", "%d %s" % [R.on, R.phase])
		if shots != "":
			await _secs(1.2)
			_shoot_cam(v.global_transform * Vector3(1.0, 2.7, 8.0), v.global_transform * Vector3(0, 0.6, -14.0), 75.0)
			await _snap(shots + "_count.png")
		while R.phase == "count":
			await _ticks(1)
	var line: PackedVector3Array = w["line"]
	var when: PackedFloat32Array = w["when"]
	var at := 0
	var t := 0.0
	var still := 0.0
	var helped := 0
	var limit: float = R.par(k, 1) * 1.6 + 25.0
	var nexts := [0.12, 0.35, 0.6, 0.93]
	while (R.on == k or sort == "air" and at < 3) and t < limit:
		var here: Vector3 = v.global_position
		var best := INF
		for i in range(at, mini(at + 30, line.size())):
			var d := line[i].distance_squared_to(here)
			if d < best:
				best = d
				at = i
		var ahead := mini(line.size() - 1, at + int(clampf(v.speed * {"road": 0.42, "sea": 0.75, "air": 0.9}[sort] / 3.0, 2.0, 16.0)))
		var goal := line[ahead]
		if ahead == line.size() - 1:
			goal += (line[line.size() - 1] - line[line.size() - 3]).normalized() * 14.0
		if sort == "air":
			var f: Vector3 = -v.global_basis.z
			var to: Vector3 = goal - here
			var off := wrapf(atan2(-to.x, -to.z) - atan2(-f.x, -f.z), -PI, PI)
			var up := asin(clampf(to.normalized().y, -1, 1)) - asin(clampf(f.y, -1, 1))
			p.test_drive = Vector3(0.3, 0.0, 0.0)
			p.test_yaw = clampf(-off * 3.0, -1.0, 1.0)
			p.test_lift = clampf(up * 3.5, -1.0, 1.0)
		else:
			var j := mini(line.size() - 1, at + 2)
			var his := line[mini(j + 1, line.size() - 1)].distance_to(line[j]) / maxf(0.01, when[mini(j + 1, line.size() - 1)] - when[j]) if j < line.size() - 1 else 99.0
			for g in range(at, mini(at + int(v.speed * v.speed / (2.0 * 7.0) / 3.0) + 2, line.size() - 1)):
				var there := line[g + 1].distance_to(line[g]) / maxf(0.01, when[g + 1] - when[g])
				his = minf(his, sqrt(there * there + 2.0 * 6.0 * 3.0 * (g - at)))
			p.test_drive = Vector3(clampf((his * (float(OS.get_environment("PIVOT_PACE")) if OS.has_environment("PIVOT_PACE") else 1.0) - v.speed) * 0.8, -1.0, 1.0), _steer_to(v, goal, 2.4), 0)
			if sort == "road" and fmod(t, 0.4) < 0.017:
				world.anchors["traffic"].clear(here - v.global_basis.z * 16.0, 34.0)
		if shots != "" and not nexts.is_empty() and float(at) / line.size() > nexts[0]:
			nexts.pop_front()
			_shoot_cam(v.global_transform * Vector3(0.6, 2.7, 8.0) if sort != "air" else v.global_transform * Vector3(0, 3.6, 13.0), v.global_transform * Vector3(0, 0.6, -14.0), 75.0)
			await _snap("%s_%d.png" % [shots, 3 - nexts.size()])
		await get_tree().physics_frame
		t += 1.0 / 60.0
		still = still + 1.0 / 60.0 if absf(v.speed) < 0.8 and sort != "air" else 0.0
		if OS.has_environment("PIVOT_TELL") and fmod(t, 0.5) < 0.0167:
			print("  t %.1f at %v, %.1f m/s, line %.1f m off, crashes %d, line's end %v" % [t, v.global_position.snapped(Vector3.ONE * 0.1), v.speed, sqrt(best), v.crashes, goal.snapped(Vector3.ONE)])
		if still > 2.0:
			helped += 1
			var a := mini(at + 2, line.size() - 2)
			var d := line[a + 1] - line[a]
			var ball := SphereShape3D.new()
			ball.radius = 3.4
			var q := PhysicsShapeQueryParameters3D.new()
			q.shape = ball
			q.transform.origin = here + Vector3(0, 0.8, 0)
			q.exclude = [v.get_rid()]
			var round_ := []
			for h in world.get_world_3d().direct_space_state.intersect_shape(q, 8):
				round_.append("%s/%s" % [h["collider"].name, h["collider"].get_parent().name])
			print("  stuck at %v: %s, upright %.2f, throttle %.1f, wrecked %s" % [here.snapped(Vector3.ONE * 0.1), str(round_), v.global_basis.y.y, p.test_drive.x, str(v.get("dead"))])
			v.place(line[a] + Vector3(0, 0.4, 0), atan2(-d.x, -d.z))
			still = 0.0
	var r: Dictionary = R.result
	_check("%s: done" % e[1], r.get("k", -1) == k, "%s of Dash's %s, medal %d, +$%d, helped %d, at gate %d after %.0f s, at %v" % [R.clock(r.get("secs", 0.0)), R.clock(R.par(k, 3)), r.get("medal", -1), r.get("pay", 0), helped, R.gate, t, v.global_position.snapped(Vector3.ONE)])
	if shots != "":
		await _secs(0.8)
		await _snap(shots + "_done.png")
	R.stop()
	_hands_off(p)
	if sort == "air":
		v.place(Vector3(-330, 0.5, 100), 0.0)
	await _hop_out(v)


func _race_pics(R, ks: Array) -> void:
	world.hud.visible = true
	_fp(true)
	for k: int in ks:
		var st: Dictionary = R._stand[k]
		await _race_drive(R, k, "r%02d" % k)
		var man: Node3D = st["man"]
		_shoot_cam(st["at"] + man.global_basis * Vector3(-2.5, 0, -7.0) + Vector3(0, 2.0, 0), st["at"] + Vector3(0, 2.4, 0), 70.0)
		await _secs(0.5)
		_blind(false)
		await _shot("r%02d_stand.png" % k)
		await _shot("r%02d_stand.png" % k)
		_fp(true)


## PIVOT_LOOK=lanes (--freeroam): a low car goes along every lane there is, on paper: what would it break on the way?
## Also whether the ground's where the lane is.
func _look_lanes() -> void:
	const Roads = preload("res://scripts/roads.gd")
	const Land = preload("res://scripts/isle.gd")
	await _secs(1.0)
	var bad := 0
	for w in Roads.ways:
		var hits := {}
		var under := 0.0
		var line: PackedVector3Array = w.line
		var cum := 0.0
		var s := 0.0
		for i in line.size() - 1:
			var l := line[i].distance_to(line[i + 1])
			while s < cum + l:
				var p := line[i].lerp(line[i + 1], (s - cum) / l)
				s += 1.5
				var fwd := (line[i + 1] - line[i]).normalized()
				under = maxf(under, Land.height(p.x, p.z) - p.y)
				var xf := Transform3D(Basis.looking_at(fwd, Vector3.UP), p)
				for idx in Smash.within(p, 4.5):
					var e: Dictionary = Smash.items[idx]
					if hits.has(idx) or e["broken"] or float(e["y0"]) > p.y + 1.35 or float(e["y1"]) < p.y + 0.3:
						continue
					for q: Vector3 in e["pts"]:
						var d := xf.affine_inverse() * q
						if absf(d.x) < 0.95 + float(e["r"]) and absf(d.z) < 2.3 + float(e["r"]):
							hits[idx] = p
							break
			cum += l
		if under > 0.7:
			bad += 1
			print("LANE %d %s: %.1f m under the ground" % [w.no, w.name, under])
		for idx: int in hits:
			var e: Dictionary = Smash.items[idx]
			if Smash.spec_of(e)[0] == "leaf":
				continue
			bad += 1
			print("LANE %d %s at %v: %s, %s, %v high %.1f..%.1f %s" % [w.no, w.name if w.name != "" else w.town if w.get("town") != null else "", (hits[idx] as Vector3).snapped(Vector3.ONE), e.get("kind", ""), str(e.get("made", "")), (e["pos"] as Vector3).snapped(Vector3.ONE * 0.1) if e.has("pos") else Vector3.ZERO, e["y0"], e["y1"], str(Smash.spec_of(e)).left(50)])
	print("LANES done %d, %d bad" % [Roads.ways.size(), bad])


## PIVOT_LOOK=favours (--freeroam). PIVOT_PART=spots: is there room where they stand, for what they've got beside them and
## for it where it goes (PIVOT_NEAR=8: ...or else somewhere that near there is)? play: every one of them, from the first
## word to the last. pics: some of them, as they're seen.
func _look_favours() -> void:
	await _secs(1.0)
	var F = world.anchors.get("favours")
	if F == null:
		_check("there are favours", false, "")
		return
	match OS.get_environment("PIVOT_PART"):
		"play":
			await _favours_play(F)
		"pics":
			await _favours_pics(F)
		_:
			_favours_spots(F)


## What's in a ball of `r` at `p`, standing on the ground there (but for the ground).
func _in_way(p: Vector3, r: float, people := false) -> String:
	var q := PhysicsShapeQueryParameters3D.new()
	var ball := SphereShape3D.new()
	ball.radius = r
	q.shape = ball
	q.collision_mask = 1 | 2 | 16
	q.transform.origin = p + Vector3(0, r + 0.22, 0)
	for hit in world.get_world_3d().direct_space_state.intersect_shape(q, 12):
		var o: Node = hit["collider"]
		return String(o.name) + (" " + str(o.get_meta("kind")) if o.has_meta("kind") else "")
	for t in world.anchors.get("people").walkers if people else []:
		if not t.path and t.spot.distance_to(p) < r + 0.3 and t.spot.distance_to(p) > 0.05:
			return "somebody (%s)" % t.kind
	return ""


func _favours_spots(F) -> void:
	var Roads = load("res://scripts/roads.gd")
	var Land = load("res://scripts/isle.gd")
	var bad := 0
	# (people stand on it, off the road, with nothing in the way and it's more or less level)
	var fits := func(p: Vector3, r: float) -> String:
		var g := 0.0
		for a in 7:
			var q := p + Vector3(cos(a), 0, sin(a)) * (r if a < 6 else 0.0)
			var hit: Dictionary = world.get_world_3d().direct_space_state.intersect_ray(PhysicsRayQueryParameters3D.create(q + Vector3(0, 1.2, 0), q + Vector3(0, -2.0, 0), 1))
			if hit.is_empty():
				return "nothing to stand on"
			g = maxf(g, absf(hit["position"].y - p.y))
		if g > 0.35:
			return "slopes by %.2f" % g
		for w in Roads.ways:
			if w.name == "" and w.get("town") == null:
				continue
			for i in range(0, w.line.size() - 1):
				var c := Geometry3D.get_closest_point_to_segment(p, w.line[i], w.line[i + 1])
				if absf(c.y - p.y) < 2.0 and c.distance_to(p) < 2.6 + r * 0.5:
					return "on the road (%s)" % w.name
		return _in_way(p, r)
	var near := float(OS.get_environment("PIVOT_NEAR")) if OS.has_environment("PIVOT_NEAR") else 0.0
	for k in F.LIST.size():
		var e: Dictionary = F.LIST[k]
		var out := ""
		var a: Array = e["at"]
		var say := func(what: String, why: String, p: Vector3, r: float) -> String:
			if why == "":
				return ""
			var hint := ""
			for ring in range(1, int(near / 0.8) + 1):
				for s in 16:
					var q: Vector3 = F.ground(p.x + cos(s * TAU / 16) * ring * 0.8, p.z + sin(s * TAU / 16) * ring * 0.8)
					if fits.call(q, r) == "":
						return "  %s: %s, but (%.1f, %.1f)" % [what, why, q.x, q.z]
			return "  %s: %s" % [what, why]
		out += say.call("they", fits.call(F._at[k], 0.45), F._at[k], 0.45)
		if F.person(k) == null:
			out += "  nobody there"
		if e["sort"] != "want":
			out += say.call("it", fits.call(F.beside(k), 0.7), F.beside(k), 0.7)
		if e["sort"] == "take":
			var g: Vector3 = F.goal(k)
			out += say.call("there", fits.call(g, 1.2), g, 1.2)
		if e["sort"] == "sink":
			out += "" if Land.height(F.goal(k).x, F.goal(k).z) < -2.3 else "  no sea there (%.1f)" % Land.height(F.goal(k).x, F.goal(k).z)
		bad += 0 if out == "" else 1
		print("FAVOUR %-10s (%.1f, %.1f, %.1f)%s" % [e["key"], a[0], F._at[k].y, a[1], out])
	print("FAVOURS %d, %d bad" % [F.LIST.size(), bad])


func _favours_play(F) -> void:
	var me = world.local_player()
	var earned := 0
	for k in F.LIST.size():
		var e: Dictionary = F.LIST[k]
		_put(me, F._at[k] + Vector3(0, 0.3, 0) - Basis(Vector3.UP, float(e["at"][2])).z * 1.6, F._at[k] + Vector3(0, 1.3, 0))
		await _ticks(30)
		F._look_round()
		if F.near != k:
			_check("%s: a word with them" % e["key"], false, "near %d, person %s" % [F.near, str(F.person(k))])
			continue
		world.request_favour(k)
		await _ticks(6)
		if e["sort"] != "want":
			var it = F.thing(k)
			_check("%s: it's beside them" % e["key"], F.state[k] == 1 and it != null and it.global_position.distance_to(F.beside(k)) < 2.0, "%s" % str(it.global_position if it != null else null))
			if it == null:
				continue
			await _ticks(60)
			var tilt: float = it.global_basis.y.dot(Vector3.UP)
			_check("%s: standing up, whole" % e["key"], tilt > 0.8 and not it.is_broken(), "%.2f, condition %d" % [tilt, it.condition])
			var g: Vector3 = F.goal(k)
			match e["sort"]:
				"take":
					it.global_transform = Transform3D(Basis(), g + Vector3(0, it.half_extents.y + 0.1, 0))
				"sink":
					it.global_transform = Transform3D(Basis(), Vector3(g.x, 0.5, g.z))
				"drop":
					it.global_transform = Transform3D(Basis(), Vector3(g.x, 55.0, g.z))
			it.linear_velocity = Vector3.ZERO
			it.reset_physics_interpolation()
		else:
			for i in int(e.get("n", 1)):
				world.picks.fished(e["what"][0], 10.0, Transform3D(Basis(), F._at[k] + Basis(Vector3.UP, float(e["at"][2])) * Vector3(1.6, 0.9 + i * 0.9, -1.4)), Vector3.ZERO, Vector3.ZERO)
		var t := 0
		while F.state[k] == 1 and t < 1200:
			await _ticks(10)
			t += 10
		_check("%s: done" % e["key"], F.state[k] == 2, "state %d after %.1f s" % [F.state[k], t / 60.0])
		earned += int(e["pay"])
	print("FAVOURS played, %d done, pays %d" % [F.done(), earned])


func _favours_pics(F) -> void:
	var me = world.local_player()
	world.hud.visible = true
	for key in OS.get_environment("PIVOT_KEYS").split(",", false):
		var k := -1
		for i in F.LIST.size():
			if F.LIST[i]["key"] == key:
				k = i
		var e: Dictionary = F.LIST[k]
		_blind(true)
		var b := Basis(Vector3.UP, float(e["at"][2]))
		_put(me, F._at[k] + Vector3(0, 0.1, 0) - b.z * 2.2 + b.x * 0.7, F._at[k] + Vector3(0, 1.35, 0) + b.x * 0.4)
		await _secs(1.0)
		_fp(true)
		_blind(false)
		await _shot("%s_0.png" % key)
		await _shot("%s_0.png" % key)
		F._look_round()
		world.request_favour(k)
		await _frames(3)
		await _shot("%s_1.png" % key)


## PIVOT_LOOK=again: one job after the other (PIVOT_N of them): what's left behind each time?
func _look_again() -> void:
	var n := int(OS.get_environment("PIVOT_N")) if OS.has_environment("PIVOT_N") else 5
	for i in n:
		world.load_job(i % 4)
		await _secs(2.0)
		print("AGAIN %d: %d objects, %d resources, %d nodes, %d orphans, %d MB static" % [i, Performance.get_monitor(Performance.OBJECT_COUNT), Performance.get_monitor(Performance.OBJECT_RESOURCE_COUNT),
			Performance.get_monitor(Performance.OBJECT_NODE_COUNT), Performance.get_monitor(Performance.OBJECT_ORPHAN_NODE_COUNT), OS.get_static_memory_usage() >> 20])


## PIVOT_LOOK=soak (--freeroam): an evening in the town, in minutes (PIVOT_N of them): driving round and round, with
## something set off every minute. What piles up?
func _look_soak() -> void:
	var n := int(OS.get_environment("PIVOT_N")) if OS.has_environment("PIVOT_N") else 6
	var v = world.truck
	var me = world.local_player()
	_put(me, v.door_position(0) + Vector3(0, 0.1, 0), null)
	await _secs(0.5)
	me.test_interact = true
	await _secs(1.0)
	_blind(true)
	var corners := [Vector3(20, 0, 9.3), Vector3(154, 0, 9.3), Vector3(154, 0, 201.3), Vector3(-38, 0, 201.3), Vector3(-38, 0, 9.3)]
	var to := 0
	for m in n:
		for s in 120:
			var p: Vector3 = v.global_position
			if Vector2(p.x - corners[to].x, p.z - corners[to].z).length() < 14.0:
				to = (to + 1) % corners.size()
			var turn := _steer_to(v, corners[to], 1.6)
			# (stuck? back out of it)
			me.test_drive = Vector3(0.7 if absf(turn) < 0.5 else 0.45, turn, 0) if v.linear_velocity.length() > 0.7 or s % 8 < 5 else Vector3(-0.8, -turn, 0)
			await _secs(0.5)
		world.boom.set_off("", v.global_position + v.global_basis.z * 22.0 + Vector3(0, 0.6, 0), 0.8)
		await _secs(1.0)
		print("SOAK %d min: %d objects, %d resources, %d nodes, %d orphans, %d MB, at %s, script %.2f ms, physics %.2f ms, %d bodies" % [m + 1, Performance.get_monitor(Performance.OBJECT_COUNT), Performance.get_monitor(Performance.OBJECT_RESOURCE_COUNT),
			Performance.get_monitor(Performance.OBJECT_NODE_COUNT), Performance.get_monitor(Performance.OBJECT_ORPHAN_NODE_COUNT), OS.get_static_memory_usage() >> 20, str(v.global_position.snapped(Vector3.ONE)),
			Performance.get_monitor(Performance.TIME_PROCESS) * 1000.0, Performance.get_monitor(Performance.TIME_PHYSICS_PROCESS) * 1000.0, Performance.get_monitor(Performance.PHYSICS_3D_ACTIVE_OBJECTS)])


## PIVOT_LOOK=zebra (--freeroam): people cross at the lights, and nobody drives into them. PIVOT_N minutes at a crossing
## in the middle of town. PIVOT_PART=pics: some pictures of it.
func _look_zebra() -> void:
	var ppl = world.anchors["people"]
	var tr = world.anchors["traffic"]
	var me = world.local_player()
	var at := Vector3(90.0, 0, 73.3)
	if OS.has_environment("PIVOT_AT"):          # x,z of another crossing
		var q := OS.get_environment("PIVOT_AT").split_floats(",")
		at = Vector3(q[0], 0, q[1])
	_put(me, at + Vector3(9.5, 0.1, 9.5), at)
	_fp(true)       # (people wake up round the camera, and that stays behind otherwise)
	var far := 0.0
	var cars := 0
	var pics := OS.get_environment("PIVOT_PART") == "pics"
	if pics:
		_blind(true)
		world.hud.visible = false
	await _secs(2.0)
	var n := float(OS.get_environment("PIVOT_N")) if OS.has_environment("PIVOT_N") else 3.0
	var crossed := 0
	var waited := {}
	var on := {}
	var touched := 0
	var near := 99.0
	var kind := {}
	var stuck := {}
	var worst := 0.0
	var braked := {}
	var red := 0
	var shot := 0
	var t := 0.0
	print("ZEBRA %d of %d people have a street to cross" % [ppl._crossers.size(), ppl.walkers.size()])
	while t < n * 60.0:
		await _secs(0.1)
		t += 0.1
		var now_on := 0
		for p in ppl._crossers:
			if not p.crowd.shown or p.fresh:
				continue
			if p.wait and p.go < 0.1 and not on.has(p.id):
				waited[p.id] = true
			if p.over and not on.has(p.id):
				on[p.id] = t
				crossed += 1
				far = maxf(far, p.at.distance_to(at))
			elif not p.over and on.has(p.id):
				if t - on[p.id] > 14.0:
					red += 1
				on.erase(p.id)
			if not p.over or p.state != 0:
				continue
			now_on += 1
			for car in tr.cars:
				var l: Vector3 = car.body.global_transform.affine_inverse() * p.at
				var d := Vector2(maxf(0.0, absf(l.x) - car.wide), maxf(0.0, absf(l.z) - car.reach)).length()
				if absf(l.y) < 2.0 and d < near and car.v > 0.5:
					near = d
				if absf(l.y) < 2.0 and d < 0.12 and car.v > 0.5:
					touched += 1
		for car in tr.cars:
			if car.cause == tr.WALKS:
				braked[car.id] = true
			if car.body.position.distance_to(at) < 60.0:
				cars += 1
			if car.body.position.distance_to(at) < 60.0 and car.v < 0.2 and not car.stands:
				stuck[car.id] = float(stuck.get(car.id, 0.0)) + 0.1
				worst = maxf(worst, stuck[car.id])
			else:
				stuck.erase(car.id)
		if pics and now_on >= 1 and shot < 6 and t > shot * 6.0 + 3.0:
			var who = null
			for p in ppl._crossers:
				if p.over and p.crowd.shown and not p.fresh and p.node.visible:
					who = p
			if who != null:
				_blind(false)
				var to: Vector3 = who.at + Vector3(0, 0.9, 0)
				var f := Vector3(-sin(who.yaw), 0, -cos(who.yaw))
				_shoot_cam(who.at + f * 7.0 + Vector3(-f.z, 0, f.x) * 5.0 + Vector3(0, 1.9, 0), to, 60.0)
				await _frames(2)
				await _shot("zebra_%d.png" % shot)
				_blind(true)
				shot += 1
	print("ZEBRA at %s, camera at %s, the farthest who crossed %.0f m away, %.1f cars about" % [at, get_viewport().get_camera_3d().global_position, far, cars / maxf(1.0, t * 10.0)])
	print("ZEBRA in %.0f min: %d went across, %d waited at the kerb, %d cars stopped for them, nearest a moving car came %.2f m, touched %d, still at it after 14 s: %d; longest a car stood: %.0f s" % [n, crossed, waited.size(), braked.size(), near, touched, red, worst])
	_check("people cross the street", crossed >= 6, str(crossed))
	if not OS.has_environment("PIVOT_AT"):      # (the small towns have no lights, and hardly a car to wait for)
		_check("...and wait for the lights first", waited.size() >= 3, str(waited.size()))
	_check("nobody drives into them", touched == 0, "%d, nearest %.2f m" % [touched, near])
	_check("the traffic still flows", worst < 45.0, "%.0f s" % worst)


## The army's leftovers: what each of them does to whoever fires it, and to whatever it's fired at.
func _look_guns() -> void:
	var p = world.local_player()
	var G = world.anchors.get("guns")
	_check("the army's had its sale", G != null and G.pegs.size() >= 8 and G.cannons.size() >= 1, "%d pegs" % (G.pegs.size() if G != null else 0))
	if G == null:
		return
	_blind(true)
	_fp(true)
	var part := OS.get_environment("PIVOT_PART")
	var ppl = world.anchors["people"]
	var pull := func() -> void:
		G._ready_at = 0.0
		p.test_grab = true
		await _ticks(1)
		p.test_grab = false
		await _ticks(1)
	# up in the air and down again: [how far, how high, how long]
	var flight := func(most: float) -> Array:
		var from: Vector3 = p.global_position
		var high := 0.0
		var t := 0.0
		while t < most:
			await _ticks(1)
			t += 1.0 / 60.0
			high = maxf(high, p.global_position.y - from.y)
			if OS.has_environment("PIVOT_TELL") and int(t * 60.0) % 30 == 1:
				print("FLIGHT %.1f s at %v going %v, soars %.1f, ropes %s, full %s, stunned %s" % [t, p.global_position - from, p.velocity, p.soars, G.ropes, G.full, p.stunned])
			if t > 0.3 and p.is_on_floor() and p.soars < 0.0 and not p.stunned:
				break
		return [Vector2(p.global_position.x - from.x, p.global_position.z - from.z).length(), high, t]
	var stands := func(at: Vector3, look) -> void:
		_put(p, at, look)
		p.soars = -1.0
		p.stun_left = 0.0
		G.ropes.clear()
		G.full.clear()
		p.reset_physics_interpolation()
		await _ticks(25)
	if part in ["", "kick"]:
		var peg: Dictionary = G.pegs[0]
		await stands.call((peg["at"] as Vector3) + (peg["face"] as Vector3) * 1.9 - Vector3(0, (peg["at"] as Vector3).y - 0.1, 0), peg["at"])
		_check("there's one within reach at the stall", G.near == 0, "near %d, at %v, peg %v" % [G.near, p.global_position, peg["at"]])
		G.take(G.pegs[maxi(G.near, 0)]["kind"])
		await _ticks(5)
		_check("...and it's in our hands", G.holds(p.peer_id) == "kickback" and G._held.has(p.peer_id), "%s" % [G._held.keys()])
		for kind: String in (G.ORDER if not OS.has_environment("PIVOT_KEYS") else Array(OS.get_environment("PIVOT_KEYS").split(","))):
			G.take(kind)
			await stands.call(YARD, YARD + Vector3(0, 1.5, -40.0))
			if kind == "hiccup":
				G._hic = 99.0
				G.fire(p)
			else:
				await pull.call()
			var f: Array = await flight.call(7.0)
			var far: Array = {"kickback": [9.0, 1.0], "sofa": [18.0, 2.0], "sender": [0.5, 0.05], "hiccup": [0.2, 1.5], "plunger": [0.0, 0.0], "balloon": [0.0, 0.0], "toaster": [0.0, 0.0], "dip": [2.0, 0.3], "trombone": [0.8, 0.05]}[kind]
			_check("%s, straight ahead" % G.GUNS[kind]["name"], f[0] >= far[0] and f[1] >= far[1] and f[0] < 90.0, "%.1f m away, %.1f m up, %.1f s" % f)
			await _ticks(40)
			G.full.clear()
		G.take("kickback")
		await stands.call(YARD, YARD + Vector3(0.01, -5.0, 0))
		p.test_look_at = null
		p.pitch = -1.45
		await _ticks(2)
		await pull.call()
		var up: Array = await flight.call(7.0)
		_check("fired at one's feet: up on the roof", up[1] > 9.0, "%.1f m up, %.1f s" % [up[1], up[2]])
		await stands.call(YARD, null)
		p.pitch = -1.0
		await _ticks(2)
		await pull.call()
		await _ticks(45)
		await pull.call()
		var two: Array = await flight.call(9.0)
		_check("once more in mid-air", two[1] > 3.0 and two[2] < 9.0, "%.1f m further, %.1f m up, %.1f s" % [two[0], two[1], two[2]])
		G.take("hiccup")
		G._hic = 0.5
		await stands.call(YARD, YARD + Vector3(0, 1.5, -40.0))
		var hics := 0
		var was: float = G.since.get(p.peer_id, 0.0)
		for i in 60 * 14:
			await _ticks(1)
			if G.since.get(p.peer_id, 0.0) != was:
				was = G.since[p.peer_id]
				hics += 1
		_check("THE HICCUP goes off by itself", hics >= 2 and hics <= 11, "%d times in 14 s" % hics)
		G.hold("")
		await _ticks(5)
		_check("put away again", G.holds(p.peer_id) == "" and not G._held.has(p.peer_id))
	if part in ["", "aim"]:
		# things
		var far := YARD + Vector3(0, 0, -9.0)
		for e: Array in [["kickback", 1.0, 1.0], ["sofa", 4.0, 1.0], ["sender", 2.0, 1.0], ["dip", 1.0, 1.0], ["trombone", 3.0, 1.0]]:
			var i: int = world.picks.fished("couch", 45.0, Transform3D(Basis(), far + Vector3(0, 0.6, 0)), Vector3.ZERO, Vector3.ZERO)
			var it = world.items[i]
			G.take(e[0])
			await stands.call(YARD, far + Vector3(0, 0.5, 0))
			await _ticks(40)
			var from: Vector3 = it.global_position
			await pull.call()
			var most := 0.0
			for k in 150:
				await _ticks(1)
				most = maxf(most, it.global_position.distance_to(from))
			_check("a couch, hit by %s" % G.GUNS[e[0]]["name"], most > e[1], "%.1f m" % most)
			it.global_position = YARD + Vector3(30.0 + 3.0 * i, 1.0, 0)
		var i: int = world.picks.fished("couch", 45.0, Transform3D(Basis(), far + Vector3(0, 0.6, 0)), Vector3.ZERO, Vector3.ZERO)
		var it = world.items[i]
		G.take("balloon")
		await stands.call(YARD, far + Vector3(0, 0.5, 0))
		await _ticks(30)
		await pull.call()
		var high := 0.0
		for k in 60 * 9:
			await _ticks(1)
			high = maxf(high, it.global_position.y - YARD.y)
		_check("a couch on a balloon", high > 3.0 and it.gravity_scale > 0.1 and G.hauls.is_empty(), "%.1f m up, gravity %.2f again" % [high, it.gravity_scale])
		G.take("balloon")
		await stands.call(YARD, YARD + Vector3(0, 30.0, -30.0))
		await pull.call()
		high = 0.0
		for k in 60 * 9:
			await _ticks(1)
			high = maxf(high, p.global_position.y - YARD.y)
		_check("missed: it's us who go up", high > 5.0 and high < 40.0 and p.global_position.y < YARD.y + 1.0, "%.1f m up" % high)
		G.take("toaster")
		await stands.call(YARD, far)
		await pull.call()
		var t := 0.0
		_check("eight slices", G.shots.size() == 8, str(G.shots.size()))
		var near := 0
		while G.shots.size() > 0 and t < 14.0:
			var b: Array = G.shots.duplicate()
			await _ticks(1)
			t += 1.0 / 60.0
			for s in b:
				if s["over"] and (s["at"] as Vector3).distance_to(far) < 5.0:
					near += 1
		_check("...come down ten seconds later, round where we looked", near >= 6 and t > 7.5, "%d of 8 near it, the last after %.1f s" % [near, t])
		G.take("sender")
		await stands.call(YARD, YARD + Vector3(0, 1.4, -60.0))
		G._ready_at = 0.0
		var at: Vector3 = p.global_position
		await pull.call()
		_put(p, at, YARD + Vector3(0, 1.4, -60.0))
		p.soars = -1.0
		var back := false
		for k in 60 * 5:
			await _ticks(1)
			if k < 60:
				p.global_position = at
				p.velocity = Vector3.ZERO
			back = back or p.stunned
		_check("RETURN TO SENDER returns to the sender", back)
		# a car that stands about
		G.take("plunger")
		await stands.call(YARD, YARD + Vector3(0, -0.5, -25.0))
		await pull.call()
		await _ticks(200)
		_check("THE PLUNGER pulls us along", p.global_position.distance_to(YARD) > 9.0 and G.ropes.is_empty(), "%.1f m" % p.global_position.distance_to(YARD))
		G.hold("")
	if part in ["", "town"]:
		# a house, a window, somebody in the street
		var st := Vector3(150.0, 0.1, 267.0)
		G.hold("")
		_put(p, st, st + Vector3(0, 0, -10.0))
		await _secs(3.0)
		var space: PhysicsDirectSpaceState3D = p.get_world_3d().direct_space_state
		var eye: Vector3 = st + Vector3(0, 1.5, 0)
		var wall := Vector3.INF
		var pane := Vector3.INF
		for a in 200:
			var d := Vector3.FORWARD.rotated(Vector3.UP, TAU * a / 200.0)
			var h := space.intersect_ray(PhysicsRayQueryParameters3D.create(eye, eye + d * 22.0, 1))
			if h.is_empty() or eye.distance_to(h["position"]) < 4.0:
				continue
			if h["collider"].has_meta("glass"):
				pane = h["position"] if pane == Vector3.INF else pane
			elif wall == Vector3.INF and not world.shells.floors(Vector2(h["position"].x, h["position"].z), 0.4, 0.8, 1.8).is_empty() and absf((h["normal"] as Vector3).dot(d)) > 0.8:
				wall = h["position"]
		_check("a wall and a window to shoot at", wall != Vector3.INF and pane != Vector3.INF, "%v, %v" % [wall, pane])
		for e: Array in [["sofa", wall, "a hole in the wall"], ["kickback", pane, "a window broken"]]:
			if e[1] == Vector3.INF:
				continue
			G.take(e[0])
			var d: Vector3 = ((e[1] as Vector3) - eye).normalized()
			if e[0] == "kickback":
				st = (e[1] as Vector3) - d * 6.0 - Vector3(0, 1.4, 0)
				eye = st + Vector3(0, 1.5, 0)
			await stands.call(st, e[1])
			await pull.call()
			await _ticks(150)
			var h := space.intersect_ray(PhysicsRayQueryParameters3D.create(eye, (e[1] as Vector3) + d * 1.5, 1))
			var deep: float = 99.0 if h.is_empty() else (h["position"] as Vector3).distance_to(eye) - eye.distance_to(e[1])
			_check("%s: %s" % [G.GUNS[e[0]]["name"], e[2]], deep > 0.25, "%.2f m further in" % deep)
		var crowd = ppl.walkers[0]
		for w in ppl.walkers:
			if w.at.distance_squared_to(st) < crowd.at.distance_squared_to(st):
				crowd = w
		var n := 0
		for e: Array in [["ped_business", "kickback", true], ["ped_kid", "sofa", false], ["ped_lady", "trombone", true], ["ped_chef", "balloon", true], ["ped_kid", "trombone", false], ["ped_tourist", "plunger", true]]:
			var spot := st + Vector3(0, 0, 7.0)
			G.take(e[1])
			var who = ppl.add_at(crowd.crowd, e[0], 3 + n, spot, 0.0, "stand", 0.0, "", 61000 + n)
			n += 1
			await stands.call(st, spot + Vector3(0, 0.9 if e[0] != "ped_kid" else 0.6, 0))
			_put(p, st, who.at + Vector3(0, 0.9 if e[0] != "ped_kid" else 0.6, 0))
			await _ticks(2)
			await pull.call()
			var down := false
			var most := 0.0
			for k in 110:
				await _ticks(1)
				down = down or who.state == ppl.DOWN
				if who.node.has_meta("ragdoll") and is_instance_valid(who.node.get_meta("ragdoll")):
					for b in who.node.get_meta("ragdoll").body.values():
						most = maxf(most, (b as Node3D).global_position.y)
			_check("%s at %s" % [G.GUNS[e[1]]["name"], e[0]], down == e[2], "down %s, at most %.1f m up" % [down, most])
			who.at = Vector3(0, -50, 0)
			await _ticks(5)
			for o in ppl.walkers:
				if o.state == ppl.DOWN and o.node.has_meta("ragdoll") and is_instance_valid(o.node.get_meta("ragdoll")):
					o.node.get_meta("ragdoll").rise()
			await _ticks(20)
		# out of the window of the truck
		world.truck.place(YARD + Vector3(0, 0.3, 0), 0.0)
		world._event_all("seat", [p.peer_id, 0, world.vehicles.find(world.truck)])
		G.take("sofa")
		p.test_look_at = YARD + Vector3(0, 4.0, 60.0)
		await _ticks(60)
		var v0: float = world.truck.linear_velocity.length()
		await pull.call()
		await _ticks(8)
		_check("fired from the truck: the truck goes", world.truck.linear_velocity.length() > v0 + 1.0, "%.1f m/s" % world.truck.linear_velocity.length())
		world._event_all("seat", [p.peer_id, -1, world.vehicles.find(world.truck)])
		G.hold("")
	if part in ["", "cannon"]:
		var e: Dictionary = G.cannons[0]
		await stands.call((e["frame"] as Transform3D) * Vector3(1.3, -1.1, 0), (e["frame"] as Transform3D).origin)
		_check("one can get into the cannon", G.near_cannon == 0, "near %d, %v" % [G.near_cannon, (e["frame"] as Transform3D).affine_inverse() * p.global_position])
		world.request_gun(["in", 0])
		await _ticks(5)
		_check("...and is in it", G.inside == 0 and e["who"] == p.peer_id)
		p.test_look_at = null
		p.yaw = 0.0
		p.pitch = 0.8
		await _ticks(60)
		_check("the barrel goes where one looks", absf(float(e["pitch"]) - 0.8) < 0.05 and absf(wrapf(float(e["yaw"]), -PI, PI)) < 0.05, "%.2f %.2f" % [e["yaw"], e["pitch"]])
		p.test_grab = true
		await _ticks(1)
		p.test_grab = false
		var f: Array = await flight.call(12.0)
		_check("FIRE!", f[0] > 60.0 and f[1] > 18.0 and G.inside < 0 and e["who"] == 0, "%.0f m away, %.0f m up, %.1f s, landed at %v" % [f[0], f[1], f[2], p.global_position])
	print("GUNS done")


## Coming apart: every part comes off, what that means for the one it's off, and back on it goes.
func _look_parts() -> void:
	var p = world.local_player()
	var P = world.parts
	_blind(true)
	_fp(true)
	var me: int = p.peer_id
	var stands := func(at: Vector3, look) -> void:
		_put(p, at, look)
		p.soars = -1.0
		p.stun_left = 0.0
		p.reset_physics_interpolation()
		await _ticks(25)
	var pace := func() -> float:
		var from: Vector3 = p.global_position
		p.test_move = Vector2(0, -1)
		await _ticks(90)
		p.test_move = Vector2.ZERO
		return Vector2(p.global_position.x - from.x, p.global_position.z - from.z).length() / 1.5
	await stands.call(YARD, YARD + Vector3(0, 1.5, -40))
	var whole: float = await pace.call()
	for part: String in P.PARTS:
		await stands.call(YARD, YARD + Vector3(0, 1.5, -40))
		var n: int = world.items.size()
		_check("off comes the %s" % P.CALLED[part], P.hit(me, Vector3(0, 0, 4), 1.0, part) and P.lacks(me, part))
		await _ticks(5)
		var it = P._thing(int(P.off[me][part]))
		_check("...as something that can be picked up", it != null and it.is_in_group("items") and P._vis.has("%d/%s" % [me, part]), "%d things, now %d; %s" % [n, world.items.size(), it.item_name if it != null else "-"])
		if it == null:
			continue
		await _ticks(100)
		var fast: float = await pace.call()
		if part.begins_with("leg"):
			_check("...slower without it", fast < whole * 0.85 and fast > whole * 0.5, "%.1f m/s, was %.1f" % [fast, whole])
		if part == "head":
			_check("...and looks out of where it's lying", p.camera.global_position.distance_to(it.global_position) < 0.6 and p.model.mi.is_visible_in_tree(), "%.2f m" % p.camera.global_position.distance_to(it.global_position))
			_check("...while the hands go where the rest looks", p.looks().origin.distance_to(p.global_position) < 2.0)
		if part == "arm_l":
			_check("...one arm left", P.arms(me) == 1)
		# it comes back by itself
		P._hop[int(P.off[me][part])] = P.PATIENCE
		await stands.call(it.global_position + Vector3(6.0, 0.2, 0), null)
		var t := 0.0
		while t < 20.0 and it.global_position.distance_to(p.global_position) > 2.0:
			await _ticks(6)
			t += 0.1
		_check("...looks for us by itself", t < 20.0, "there after %.1f s" % t)
		await _ticks(40)
		_check("...within reach", not P.near.is_empty() and int(P.near["id"]) == me and P.prompt() != "", "%s: %s" % [P.near, P.prompt()])
		P.test_hold = true
		await _ticks(110)
		P.test_hold = false
		await _ticks(5)
		_check("...and back on", P.whole(me) and it.sold and P.on.has(me) and (P.on[me] as Dictionary).has(part), "%s" % [P.on.get(me)])
	# everything at once, in the wrong places
	await stands.call(YARD, YARD + Vector3(0, 1.5, -40))
	for part in P.PARTS:
		P.hit(me, Vector3.ZERO, 1.0, part)
	await _ticks(10)
	_check("nothing left to lose", not P.hit(me, Vector3.ZERO, 1.0, "head") and P.arms(me) == 0 and P.legs(me) == 0)
	await _ticks(60)
	await stands.call(YARD + Vector3(0, 0, -25), YARD + Vector3(0, 1.5, -80))      # (away from what's lying about)
	var crawl: float = await pace.call()
	_check("...and still on the way", crawl > 0.5 and crawl < whole * 0.5, "%.1f m/s, %.2f m shorter" % [crawl, p._sunk])
	var lies: Dictionary = (P.off[me] as Dictionary).duplicate()
	P.told(["on", me, "head", int(lies["arm_l"]), false, me])
	P.told(["on", me, "arm_l", int(lies["leg_r"]), false, me])
	P.told(["on", me, "leg_r", int(lies["head"]), false, me])
	await _ticks(20)
	_check("an arm for a head, a leg for an arm, a head for a leg", P.on[me]["head"][0] == "arm_l" and P.on[me]["leg_r"][0] == "head" and P._vis["%d/head" % me].has("limb"), str(P.on[me]))
	for part in P.PARTS:
		P.on[me].erase(part)
		P.off[me].erase(part)
		P._dress(me, part)
	for part in P.PARTS:
		_check("%s as it was" % P.CALLED[part], p.model.sk.get_bone_pose_scale(P.BONE[part]).x > 0.99)
	print("PARTS done")
