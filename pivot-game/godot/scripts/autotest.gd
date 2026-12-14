## Automated checks and screenshot tours. Not used in normal play.
##   --autotest            solo gameplay checks (headless)
##   --shots               screenshot tour (needs a display / xvfb), files go to $PIVOT_SHOTS_DIR
##   --host --net-test     network check, host side
##   --join IP --net-test  network check, client side
extends Node

var world: Node
var _failed := false


func _ready() -> void:
	await _frames(20)
	if Net.has_arg("--shots"):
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
	_put(p, Vector3(2.0, 0.1, 3.4), null)
	p.yaw = PI
	p.test_move = Vector2(0, -1)
	await _secs(1.4)
	p.test_move = Vector2.ZERO
	_check("walks up the truck ramp", p.global_position.y > 0.7, "y %.2f z %.2f" % [p.global_position.y, p.global_position.z])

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

	# delivery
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

	world.restart()
	await _secs(0.5)
	_check("restart resets the level", world.state == world.State.PLAYING and world.items[0].condition == 100.0 and world.results.is_empty())
	_done()


# ---------------------------------------------------------------- network

func _net_host() -> void:
	var t := 0.0
	while world.players.size() < 2 and t < 20.0:
		await _secs(0.5)
		t += 0.5
	_check("host sees the client join", world.players.size() == 2, "%d players" % world.players.size())
	var couch = world.items[0]
	var z0: float = couch.global_position.z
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
	_check("host simulates the drag", couch.global_position.z < z0 - 0.8, "z %.2f -> %.2f" % [z0, couch.global_position.z])
	_check("host hears the client shout", shouted)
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
	_put(p, Vector3(2.0, 0.82, 7.3), couch.global_position)
	await _secs(0.5)
	p.test_grab = true
	await _secs(0.5)
	_check("client grabs the couch", p.grab_item == couch.item_id)
	var z0: float = couch.global_position.z
	p.test_look_at = null
	p.test_move = Vector2(0, 1)  # back out of the truck, dragging it
	await _secs(2.0)
	p.test_move = Vector2.ZERO
	_check("client sees the couch dragged", couch.global_position.z < z0 - 0.8, "z %.2f -> %.2f" % [z0, couch.global_position.z])
	p.test_grab = false
	world.request_shout()
	await _secs(3.0)
	_done()


# ---------------------------------------------------------------- screenshots

func _shot(file: String) -> void:
	await RenderingServer.frame_post_draw
	var dir := OS.get_environment("PIVOT_SHOTS_DIR")
	if dir == "":
		dir = "user://"
	get_viewport().get_texture().get_image().save_png(dir.path_join(file))
	print("saved " + file)


func _shots() -> void:
	var p = world.local_player()
	var couch = world.items[0]
	world.hud._help_until = 0.0
	# a second (fake) mover to show co-op
	world._spawn_player(99, "Kevin", 1, Vector3(2.0, 0.82, 10.4), 0.0)
	Net.roster[99] = {"name": "Kevin", "color": 1}
	var bot = world.players[99]

	# 0: the street and the building (set dressing)
	_put(p, Vector3(-4.5, 0.1, 9.5), Vector3(-6.5, 1.8, 0.0))
	bot.net_pos = Vector3(-3.0, 0.1, 4.0)
	bot.net_yaw = 0.3
	await _secs(1.2)
	await _shot("00_street.png")

	# 1: arriving at the truck
	_put(p, Vector3(-0.4, 0.1, 2.6), Vector3(2.0, 1.4, 8.0))
	await _secs(1.5)
	await _shot("01_truck.png")

	# 2: lifting the couch together
	_put(p, Vector3(2.0, 0.82, 7.4), couch.global_position + Vector3(0.0, 0.1, 0))
	bot.net_pos = Vector3(2.0, 0.82, 10.3)
	bot.net_yaw = 0.0
	await _secs(0.4)
	p.test_grab = true
	await _secs(0.2)
	bot.grab_item = couch.item_id
	bot.grab_local = Vector3(0.0, 0.3, -0.4)
	bot.grab_target = couch.global_position + Vector3(0, 0.9, 0.8)
	p.test_look_at = couch.global_position + Vector3(0, 0.9, 0)
	world.request_shout()
	await _secs(1.2)
	world._broadcast_say("player", 99, "Lift with your legs!", "babble")
	world.client_says("CAREFUL! That couch belonged to my late husband!")
	await _secs(0.6)
	await _shot("02_lift.png")
	p.test_grab = false
	bot.grab_item = -1

	# 3: the lobby: cat, banana, broken elevator
	_put(p, Vector3(0.4, 0.1, -0.8), Vector3(0.0, 1.0, -8.0))
	world.cat.global_position = Vector3(-0.6, 0.3, -3.5)
	world.banana.global_position = Vector3(1.0, 0.05, -4.0)
	await _secs(0.8)
	world.npc_say(world.cat, "*judges you*")
	await _secs(0.4)
	await _shot("03_lobby.png")

	# 4: the stairs
	_put(p, Vector3(3.8, 0.1, -6.6), Vector3(3.8, 1.6, -13.0))
	bot.net_pos = Vector3(3.8, 0.9, -10.6)
	bot.net_yaw = PI
	await _secs(1.0)
	await _shot("04_stairs.png")

	# 5: the corridor with Karen
	_put(p, Vector3(1.2, 3.3, -7.6), world.karen.global_position + Vector3(0, 1.4, 0))
	bot.net_pos = Vector3(-0.6, 3.3, -5.6)
	await _secs(1.0)
	world.npc_say(world.karen, "Do you have a PERMIT for that couch?")
	await _secs(0.5)
	await _shot("05_karen.png")

	# 6: the apartment, couch on the rug
	couch.global_position = Vector3(-8.5, 3.8, -4.9)
	couch.global_basis = Basis(Vector3.UP, 0.4)
	couch.linear_velocity = Vector3.ZERO
	_put(p, Vector3(-5.8, 3.3, -1.6), Vector3(-10.0, 3.8, -7.0))
	bot.net_pos = Vector3(-7.0, 3.3, -8.2)
	world.client_says("Oh! It's lovely, dears!")
	await _secs(0.4)
	await _shot("06_apartment.png")
	await _secs(2.5)
	await _shot("07_results.png")
	get_tree().quit()
