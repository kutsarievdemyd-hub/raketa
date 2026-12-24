## Meeting friends online (Net.meet): a short code in place of an IP address, the router's door
## opened by itself (UPnP), and the games on the same network found without any of that.
extends Node

signal changed          # there's something new to tell the friends (or it's clear that there won't be)
signal found            # the list of games nearby is a different one

const ASK := 7778                    # a host listens here for "anybody there?"
const HELLO := "FRAGILE MOVERS?"
## What codes are made of (no I, L, O and U: they look like 1, 1, 0 and V).
const LETTERS := "0123456789ABCDEFGHJKMNPQRSTVWXYZ"
const STIR := 0x35A93C6E1            # (so that the codes of one house don't all begin alike)

## The host's side: "" (not hosting), "asking" (the router), "open" (friends can come from anywhere),
## "shared" (the provider's own router is in between) or "closed" (the router doesn't do it).
var state := ""
var outside := ""                    # our address as the internet sees it
var outside_port := 0

var games := {}                      # nearby: id -> {"name", "job", "movers", "version", "ip", "port", "seen"}

var _port := 0
var _me := ""                        # (which game this is: a host answers on every network it's on)
var _router: Object = null           # UPNP, once it has let us in
var _work: Thread = null
var _ear: PacketPeerUDP = null       # the host's
var _voice: PacketPeerUDP = null     # and whoever's looking for one
var _call_t := 0.0


# ---------------------------------------------------------------- codes

## Eight letters: the address, which of eight ports, and one that catches a typo. ("" if it can't be said that way)
static func code(ip: String, port: int) -> String:
	var q := ip.split(".")
	var slot := port - Net.PORT
	if q.size() != 4 or slot < 0 or slot > 7:
		return "%s:%d" % [ip, port]
	var n := 0
	for s in q:
		n = n << 8 | (int(s) & 255)
	n = (n << 3 | slot) ^ STIR
	var out := ""
	var sum := 0
	for i in 7:
		var d := n >> (30 - 5 * i) & 31
		sum += d * (i + 1)
		out += LETTERS[d]
	out += LETTERS[sum % 31]
	return out.left(4) + "-" + out.right(4)


## What somebody typed or pasted: {"ip", "port"}, or {"wrong": what's wrong with it}.
static func read(text: String) -> Dictionary:
	var t := text.strip_edges()
	if t == "":
		return {"wrong": "Type your friend's code first."}
	var re := RegEx.create_from_string("\\b([0-9A-Za-z]{4})[- ]?([0-9A-Za-z]{4})\\b")
	if not t.contains(".") and not t.contains("://"):
		var m: RegExMatch = null
		for one in re.search_all(t):        # (a whole message pasted in: the code's the last thing like that in it)
			if one.get_string().contains("-") or m == null:
				m = one
		if m != null:
			var s := (m.get_string(1) + m.get_string(2)).to_upper().replace("O", "0").replace("I", "1").replace("L", "1").replace("U", "V")
			var n := 0
			var sum := 0
			for i in 7:
				var d := LETTERS.find(s[i])
				sum += d * (i + 1)
				n = n << 5 | d
			if LETTERS.find(s[7]) != sum % 31:
				return {"wrong": "There's a typo in that code. Compare it with your friend's, letter by letter."}
			n ^= STIR
			return {"ip": "%d.%d.%d.%d" % [n >> 27 & 255, n >> 19 & 255, n >> 11 & 255, n >> 3 & 255], "port": Net.PORT + (n & 7)}
	var at := t.rfind(":")
	if at > 0 and t.count(":") == 1 and t.substr(at + 1).is_valid_int():
		return {"ip": t.left(at), "port": clampi(t.substr(at + 1).to_int(), 1, 65535)}
	if t.contains(" ") or (not t.contains(".") and not t.contains(":") and t != "localhost"):
		return {"wrong": "That's not a code. It looks like this: " + code("192.168.1.20", Net.PORT)}
	return {"ip": t, "port": Net.PORT}


## Can the whole internet reach this address?
static func public(ip: String) -> bool:
	var q := ip.split(".")
	if q.size() != 4:
		return false
	var a := int(q[0])
	var b := int(q[1])
	return not (a == 0 or a == 10 or a == 127 or a >= 224 or (a == 172 and b >= 16 and b < 32) or (a == 192 and b == 168)
		or (a == 169 and b == 254) or (a == 100 and b >= 64 and b < 128))


## This computer's own addresses: [[address, "Wi-Fi" or the virtual network's name], …], the likeliest first.
static func addresses() -> Array:
	var out: Array = []
	for one in IP.get_local_interfaces():
		var label := String(one["friendly"]) + " " + String(one["name"])
		var low := label.to_lower()
		if low.contains("virtualbox") or low.contains("vmware") or low.contains("vethernet") or low.contains("hyper-v") or low.contains("wsl") or low.contains("docker") or low.contains("loopback"):
			continue
		for ip in one["addresses"]:
			var a := String(ip)
			if a.count(".") != 3 or a.begins_with("127.") or a.begins_with("169.254"):
				continue
			var kind := "Wi-Fi"
			for net in ["Radmin", "Hamachi", "ZeroTier", "Tailscale"]:
				if low.contains(net.to_lower()):
					kind = net
			if kind == "Wi-Fi" and a.begins_with("26."):
				kind = "Radmin"
			elif kind == "Wi-Fi" and a.begins_with("25."):
				kind = "Hamachi"
			out.append([a, kind])
	var rank := func(q: Array) -> int:
		return (0 if q[0].begins_with("192.168.") else (1 if not public(q[0]) else 2)) if q[1] == "Wi-Fi" else 3
	out.sort_custom(func(p: Array, q: Array) -> bool: return rank.call(p) < rank.call(q))
	return out


# ---------------------------------------------------------------- the host

func open(port: int) -> void:
	shut()
	_port = port
	_me = "%08x" % (randi() ^ Time.get_ticks_usec())
	_ear = PacketPeerUDP.new()
	if _ear.bind(ASK, "0.0.0.0") != OK:
		_ear = null          # (another game on this computer has it)
	state = "asking"
	_wait_for_work()
	_work = Thread.new()
	_work.start(_ask_router.bind(port))
	changed.emit()


## The game's over: the door is shut again.
func shut() -> void:
	if _ear != null:
		_ear.close()
		_ear = null
	if state == "":
		return
	_wait_for_work()
	if _router != null:
		var r := _router
		var at := outside_port
		_router = null
		_work = Thread.new()
		_work.start(func() -> void: r.delete_port_mapping(at, "UDP"))
	state = ""
	outside = ""
	changed.emit()


func busy() -> bool:
	return _work != null and _work.is_alive()


func _wait_for_work() -> void:
	if _work != null and _work.is_started():
		_work.wait_to_finish()
	_work = null


## (in a thread of its own: finding the router alone takes a couple of seconds)
func _ask_router(port: int) -> void:
	var u := UPNP.new()
	u.discover(2200, 2, "InternetGatewayDevice")
	var way := {"state": "closed", "ip": "", "port": 0}
	var door := u.get_gateway()
	if door != null and door.is_valid_gateway():
		way["ip"] = u.query_external_address()
		for i in 8:          # (somebody else in the house may be hosting too)
			var got := u.add_port_mapping(port + i, port, "Fragile Movers", "UDP", 21600)
			if got == UPNP.UPNP_RESULT_ONLY_PERMANENT_LEASE_SUPPORTED or got == UPNP.UPNP_RESULT_INVALID_DURATION or got == UPNP.UPNP_RESULT_INVALID_ARGS:
				got = u.add_port_mapping(port + i, port, "Fragile Movers", "UDP", 0)
			if got == UPNP.UPNP_RESULT_SUCCESS:
				way["port"] = port + i
				way["state"] = "open" if public(way["ip"]) else "shared"
				break
			if got != UPNP.UPNP_RESULT_CONFLICT_WITH_OTHER_MAPPING:
				break
	else:
		for i in u.get_device_count():      # (a router that has no real address itself counts as disconnected)
			if u.get_device(i).igd_status == UPNPDevice.IGD_STATUS_DISCONNECTED:
				way["state"] = "shared"
	_router_said.call_deferred(way, u if way["port"] > 0 else null)


func _router_said(way: Dictionary, u: Object) -> void:
	_wait_for_work()
	if state != "asking":
		return
	state = way["state"]
	outside = way["ip"]
	outside_port = way["port"]
	_router = u
	print("MEET router: %s %s" % [state, "(port %d)" % outside_port if outside_port > 0 else ""])
	changed.emit()


## The codes there are to give away: [[who it's for, the code], …].
func codes() -> Array:
	var out: Array = []
	if state == "open":
		out.append(["Friends anywhere", code(outside, outside_port)])
	var home := false
	for a in addresses():
		if a[1] != "Wi-Fi":
			out.append(["Friends in your " + a[1], code(a[0], _port)])
		elif not home:
			home = true
			out.append(["Same Wi-Fi", code(a[0], _port)])
	return out


## And what to say about it.
func advice() -> String:
	match state:
		"asking":
			return "Asking your router to let friends in..."
		"open":
			return "Your router let us in: friends can join from anywhere."
		"shared":
			return "Your internet provider gives many homes one address, so nobody can reach you from outside. Same Wi-Fi works. Far away: all of you install Radmin VPN (free) and join one network there."
		"closed":
			return "Your router didn't open its door. Same Wi-Fi works. Far away: all of you install Radmin VPN (free) and join one network there, or open UDP port %d on the router." % _port
	return ""


# ---------------------------------------------------------------- looking for games nearby

func look(on: bool) -> void:
	if on == (_voice != null):
		return
	if on:
		_voice = PacketPeerUDP.new()
		_voice.set_broadcast_enabled(true)
		_call_t = 0.0
	else:
		_voice.close()
		_voice = null
		games.clear()


func _process(delta: float) -> void:
	if _ear != null:
		while _ear.get_available_packet_count() > 0:
			var q := _ear.get_packet().get_string_from_utf8()
			var from := _ear.get_packet_ip()
			# (only to neighbours: nobody gets to bounce things off us)
			if q.begins_with(HELLO) and (not public(from) or from.begins_with("26.") or from.begins_with("25.")):
				_ear.set_dest_address(from, _ear.get_packet_port())
				_ear.put_packet(JSON.stringify({"id": _me, "name": Net.player_name, "job": Net.town_title(), "movers": Net.player_count(),
					"version": Net.VERSION, "port": _port}).to_utf8_buffer())
	if _voice == null:
		return
	_call_t -= delta
	if _call_t <= 0.0:
		_call_t = 1.2
		var to := {"255.255.255.255": true, "127.0.0.1": true}
		for a in addresses():
			var q := String(a[0]).split(".")
			to["%s.%s.%s.255" % [q[0], q[1], q[2]]] = true
			if q[0] in ["25", "26"]:
				to[q[0] + ".255.255.255"] = true
		for ip in to:
			_voice.set_dest_address(ip, ASK)
			_voice.put_packet(HELLO.to_utf8_buffer())
		var gone := false
		for id in games.keys():
			if Time.get_ticks_msec() - int(games[id]["seen"]) > 5000:
				games.erase(id)
				gone = true
		if gone:
			found.emit()
	var news := false
	while _voice.get_available_packet_count() > 0:
		var said = JSON.parse_string(_voice.get_packet().get_string_from_utf8())
		if not said is Dictionary or not said.has_all(["id", "name", "job", "movers", "version", "port"]):
			continue
		var g := {"name": String(said["name"]).left(16), "job": String(said["job"]).left(48), "movers": int(said["movers"]), "version": String(said["version"]).left(12),
			"ip": _voice.get_packet_ip(), "port": int(said["port"]), "seen": Time.get_ticks_msec()}
		var id := String(said["id"]).left(12)
		var was: Dictionary = games.get(id, {})
		if was.is_empty() and games.size() >= 12:
			continue
		if not was.is_empty():
			g["ip"] = was["ip"]          # (it answers on every network there is between us: the first will do)
		if was.is_empty() or was["movers"] != g["movers"] or was["job"] != g["job"] or was["name"] != g["name"]:
			news = true
		games[id] = g
	if news:
		found.emit()


func _exit_tree() -> void:
	look(false)
	shut()
	_wait_for_work()
