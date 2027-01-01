## The game world: level, items, NPCs, players, rules and networking.
## Host (peer 1) is authoritative for items, NPCs, damage, rage and results.
## Each player moves their own mover and sends its state to the host, and the host
## broadcasts a snapshot of everything ~30 times a second.
extends Node3D

const Art = preload("res://scripts/art.gd")
const Arch = preload("res://scripts/arch.gd")
const Level = preload("res://scripts/level.gd")
const PlayerScript = preload("res://scripts/player.gd")
const ItemScript = preload("res://scripts/item.gd")
const Parts = preload("res://scripts/parts.gd")
const Picks = preload("res://scripts/picks.gd")
const NpcScript = preload("res://scripts/npc.gd")
const SfxScript = preload("res://scripts/sfx.gd")
const VoiceScript = preload("res://scripts/voice.gd")
const HudScript = preload("res://scripts/hud.gd")
const TruckScript = preload("res://scripts/truck.gd")
const ShipScript = preload("res://scripts/ship.gd")
const BoatScript = preload("res://scripts/boat.gd")
const SEA_Y := -1.2
const TrainScript = preload("res://scripts/train.gd")
const PlaneScript = preload("res://scripts/plane.gd")
const Planes = preload("res://scripts/planes.gd")
const StreetScript = preload("res://scripts/street.gd")
const BoomScript = preload("res://scripts/boom.gd")
const PoliceScript = preload("res://scripts/police.gd")
const GarageScript = preload("res://scripts/garage.gd")
const Tuning = preload("res://scripts/tuning.gd")
const Skills = preload("res://scripts/skills.gd")
const CarVehicle = preload("res://scripts/car_vehicle.gd")
const Digger = preload("res://scripts/digger.gd")
const Lifter = preload("res://scripts/lifter.gd")
const RailTraffic = preload("res://scripts/rail_traffic.gd")
const Cars = preload("res://scripts/cars.gd")
## Who's driven by a script of their own.
const MACHINES := {"excavator": Digger, "forklift": Lifter}
const Fx = preload("res://scripts/fx.gd")
const Jobs = preload("res://scripts/jobs.gd")
const Places = preload("res://scripts/places.gd")
const Career = preload("res://scripts/career.gd")
const Achievements = preload("res://scripts/achievements.gd")

## Behind a new hole, by the kind of room: [what they say, who they are].
const HOLE_PEOPLE := {
	"bakery": ["ped_food", "Baker"], "cafe": ["ped_food", "Barista"], "restaurant": ["ped_food", "Waiter"],
	"salon": ["ped_shop", "Hairdresser"], "laundry": ["ped_shop", "Attendant"], "boutique": ["ped_shop", "Shop assistant"],
	"furniture": ["ped_shop", "Salesman"], "books": ["ped_shop", "Bookseller"], "store": ["ped_shop", "Shopkeeper"],
	"supermarket": ["ped_shop", "Cashier"], "convenience": ["ped_shop", "Cashier"], "gym": ["ped_shop", "Trainer"],
	"dance": ["ped_shop", "Dance teacher"], "garage": ["ped_work", "Mechanic"], "office": ["ped_office", "Office worker"],
	"warehouse": ["ped_work", "Foreman"], "storage": ["ped_work", "Caretaker"], "hangar": ["ped_work", "Mechanic"],
	"parking": ["ped_work", "Attendant"], "cinema": ["ped_cinema", "Usher"], "church": ["ped_church", "Vicar"],
	"school": ["ped_school", "Teacher"], "terminal": ["ped_terminal", "Traveller"], "hotel": ["ped_hotel", "Receptionist"],
	"drill": ["ped_drill", "Drill Guy"], "lobby": ["ped_lobby", "Concierge"],
}
const SHOP_ROOMS := ["bakery", "cafe", "restaurant", "salon", "laundry", "boutique", "furniture", "books", "store",
	"supermarket", "convenience", "gym", "dance", "garage"]
const City = preload("res://scripts/city.gd")
const Heaven = preload("res://scripts/heaven.gd")
const Opening = preload("res://scripts/opening.gd")
const Shells = preload("res://scripts/shells.gd")
const Smash = preload("res://scripts/smash.gd")
const Tiles = preload("res://scripts/tiles.gd")
const Crash = preload("res://scripts/crash.gd")
const Folk = preload("res://scripts/folk.gd")
const Traffic = preload("res://scripts/traffic.gd")
const AirTraffic = preload("res://scripts/air_traffic.gd")

enum State { PLAYING, WON, LOST }

const PAR_TIME := 540.0

signal leave_requested

var state: int = State.PLAYING
var job_id: int = 0
var job: Dictionary = {}
var pickup_name := "1 Maple Ln"
var drop_name := "9 Higgins St"
var drop_rect := AABB()  # house drop-offs: the front yard (higgins: the apartment)
var stops: Array = []    # every drop-off of the job: {"name", "at", "xf", "rect", "size", "col", "client", "client_yaw", "front", "into"}
var par_time := 540.0
var time: float = 0.0
var _bell_t := -9.0              # when the reception's bell was last rung
var rage: float = 0.0
var level_root: Node3D
var _draw_k := 1.0  # the draw distance factor the level was built with
var spare_town := {}  # the one the menu stood in, to move into: {"root", "anchors", "gfx"}
var players_root: Node3D
var players: Dictionary = {}  # peer id -> player
var items: Array = []
var npcs: Array = []
var karen
var cat
var banana
var truck
## Everything drivable: [0] is the job's truck (boat, train, plane); free roam adds the rest of
## the fleet and whatever the crew takes off the street. Same index on every peer (null = gone).
var vehicles: Array = []
var riding: Dictionary = {}      # mover -> the seat of a ride they're in (ride_seat.gd; those aren't vehicles)
var carriers: Array = []         # what goes round by the clock and takes along whoever's in it (carrier.gd)
var free_roam := false
var _hijack_log: Array = []      # host: every car taken so far (a late joiner gets them too)
var client_model: Node3D
var anchors: Dictionary
var sfx: Node
var voice: Node
var street: Node    # online: keeps everybody's street the same
var boom: Node3D    # fire and explosions
var police: Node    # ...and who comes to ask about them
var garage: Node    # whose cars are whose, and what's been done to them
var opening: Node3D = null       # how the story begins, while it's being shown (opening.gd)
var sworn_in := false            # ...it's just been: Dot has a word to say about that first
var good := {}      # host: mover -> {what: 0..1}, how good they've got at it (skills.gd)
var learning := true      # (the tests have to come out the same every time)
var _lesson := 0.0
var not_us := false # host: whatever's being broken just now, it isn't the crew's doing (truck.gd)
var hud: Control
var stats: Dictionary = {}
var results: Dictionary = {}
var client_line: String = ""
var client_line_time: float = -99.0
var hint: String = ""
var test_mode: bool = false

var _ready_peers: Array = []
var _shake: float = 0.0
var _snap_tick: int = 0
var _zone_timer: float = 0.0
var _next_drill: float = 0.0
var _drill_until: float = -1.0
var _jolt_cd: float = 0.0
var _next_sneeze: float = 0.0
var _next_haunt: float = 0.0
var _next_hot: float = 0.0
var _client_cd: float = 0.0
var _intro_pending := false    # host: dispatch introduces the job once the level is up
var _hello_pending := false    # host: then the client calls
var _late_said := false
var _rage_said := false
var _grip_strain: Dictionary = {}
var _grip_block: Dictionary = {}
var _prickle: Dictionary = {}  # player id -> seconds spent holding a cactus
var _client_wobble: float = 0.0
var _was_flipped := false
var _crash_cd := 0.0
var shells                       # the town's buildings and which are open (shells.gd)
var parts                        # who's missing an arm (parts.gd)
var picks                        # whatever loose things have been picked up (picks.gd)



## Host: property the movers wrecked on the way (billed at the end).
var city_damage := {"hydrants": 0, "windows": 0, "poles": 0, "cars": 0, "walls": 0, "trees": 0, "props": 0, "trucks": 0}
var city_bill := 0   # ...in dollars so far (everyone's HUD shows it)
const CITY_PRICES := {"hydrants": 75, "windows": 150, "poles": 60, "cars": 250, "walls": 400, "trees": 90, "props": 40, "trucks": 1500}
const CITY_NAMES := {"hydrants": "hydrant", "windows": "shop window", "poles": "lamp post", "cars": "car", "walls": "wall",
	"trees": "tree", "props": "street fixture", "trucks": "moving truck"}
var _truck_said := 0   # dispatch has commented on the truck's state (1 = hurt, 2 = totaled)


func city_total() -> int:
	var n := 0
	for k in city_damage:
		n += int(city_damage[k])
	return n


func on_city_damage(kind: String) -> void:
	if multiplayer.is_server() and is_playing() and city_damage.has(kind) and not not_us:
		city_damage[kind] += 1
		city_bill += int(CITY_PRICES[kind])


func _ready() -> void:
	name = "World"
	add_to_group("world")
	test_mode = Net.has_arg("--autotest") or Net.has_arg("--shots") or Net.has_arg("--jobshots") or Net.has_arg("--steamshots") or Net.has_arg("--trailer") or Net.has_arg("--trailer2") or Net.has_arg("--trailer3") or Net.has_arg("--net-test")
	sfx = SfxScript.new()
	add_child(sfx)
	voice = VoiceScript.new()
	voice.world = self
	add_child(voice)
	_environment()
	players_root = Node3D.new()
	players_root.name = "Players"
	add_child(players_root)
	var layer := CanvasLayer.new()
	add_child(layer)
	hud = HudScript.new()
	hud.world = self
	layer.add_child(hud)
	street = StreetScript.new()
	street.name = "Street"
	street.world = self
	add_child(street)
	boom = BoomScript.new()
	boom.name = "Boom"
	boom.world = self
	add_child(boom)
	police = PoliceScript.new()
	police.world = self
	add_child(police)
	garage = GarageScript.new()
	garage.name = "Garage"
	garage.world = self
	add_child(garage)
	_build_level()
	Net.player_joined.connect(_on_player_joined)
	Net.player_left.connect(_on_player_left)
	if multiplayer.is_server():
		for id in Net.roster.keys():
			_server_add_player(id)
	if not test_mode:
		Input.mouse_mode = Input.MOUSE_MODE_CAPTURED


var _env: Environment
var _sun: DirectionalLight3D
var _sky_mat: ShaderMaterial
var hour := "day"                   # what the sky's like: day, gold or night (heaven.gd)


func _environment() -> void:
	var env := Environment.new()
	_env = env
	env.background_mode = Environment.BG_SKY
	var sky := Sky.new()
	_sky_mat = Heaven.material()
	sky.sky_material = _sky_mat
	env.sky = sky
	env.ambient_light_source = Environment.AMBIENT_SOURCE_SKY
	env.ambient_light_energy = 0.42
	env.ambient_light_color = Color("#FFE2C4")
	env.ambient_light_sky_contribution = 0.55
	env.tonemap_mode = Environment.TONE_MAPPER_AGX
	env.tonemap_exposure = 1.15
	env.ssao_enabled = true
	env.ssao_radius = 1.2
	env.ssao_intensity = 2.2
	env.ssil_enabled = not Net.has_arg("--low")
	# reflections in windows, the truck's paint, puddles
	env.ssr_enabled = not Net.has_arg("--low")
	env.ssr_max_steps = 48
	env.ssr_fade_in = 0.15
	env.ssr_fade_out = 2.0
	env.glow_enabled = true
	env.glow_intensity = 0.6
	env.glow_bloom = 0.02
	env.glow_hdr_threshold = 1.6
	env.fog_enabled = true
	env.fog_light_color = Color("#D3E1F2")
	env.fog_density = 0.0006
	env.fog_aerial_perspective = 0.15
	env.fog_sky_affect = 0.0
	env.adjustment_enabled = true
	env.adjustment_saturation = 1.22
	env.adjustment_contrast = 1.14
	var we := WorldEnvironment.new()
	we.environment = env
	add_child(we)
	var sun := DirectionalLight3D.new()
	sun.rotation_degrees = Vector3(-32.0, 145.0, 0.0)
	sun.light_color = Color("#FFD9A8")
	sun.light_energy = 2.5
	sun.shadow_enabled = true
	add_child(sun)
	_sun = sun
	apply_gfx()


## Settings > Graphics: what the effects cost. High is for a real graphics card; the tests
## (software rendering) run on Low.
func apply_gfx() -> void:
	if _env == null or _sun == null:
		return
	# Low / Medium / High / Ultra. The costly screen effects (bounce light, sunbeams) are Ultra
	# only; High keeps reflections and far shadows; Medium is what a laptop is happy with.
	# (Everything here is paid for by the pixel, and by what the sun has to draw into its maps: an
	# RTX 2060 has to manage High at full size on a 1080p screen, sixty times a second.)
	var q: int = Net.gfx
	_env.ssr_enabled = q >= 2
	_env.ssr_max_steps = 40 if q >= 3 else 24
	RenderingServer.environment_set_ssil_quality(RenderingServer.ENV_SSIL_QUALITY_LOW, true, 0.5, 3, 50.0, 200.0)
	_env.ssao_enabled = q >= 1
	RenderingServer.environment_set_ssao_quality([RenderingServer.ENV_SSAO_QUALITY_VERY_LOW, RenderingServer.ENV_SSAO_QUALITY_LOW,
		RenderingServer.ENV_SSAO_QUALITY_MEDIUM, RenderingServer.ENV_SSAO_QUALITY_HIGH][q], true, 0.5, 2, 50.0, 300.0)
	# (worked out at full size it cost Ultra as much as all its shadows, and looked the same)
	# a whisper of light in the air: sunbeams between the buildings
	_env.volumetric_fog_density = 0.0012
	_env.volumetric_fog_albedo = Color("#F2F5FF")
	_env.volumetric_fog_anisotropy = 0.65
	_env.volumetric_fog_length = 90.0
	_env.volumetric_fog_sky_affect = 0.0
	_env.volumetric_fog_ambient_inject = 0.15
	_sun.directional_shadow_mode = DirectionalLight3D.SHADOW_PARALLEL_4_SPLITS if q >= 2 else DirectionalLight3D.SHADOW_PARALLEL_2_SPLITS
	# (the last cascade draws everything in a box twice this wide: the dearest metres of all)
	_sun.directional_shadow_split_1 = [0.25, 0.22, 0.075, 0.055][q]
	_sun.directional_shadow_split_2 = [0.22, 0.22, 0.22, 0.17][q]
	_sun.directional_shadow_split_3 = [0.5, 0.5, 0.5, 0.42][q]
	_sun.directional_shadow_blend_splits = q >= 3
	_sun.shadow_caster_mask = 0xFFFFF if q >= 3 else 0xFFFFF & ~Art.INDOORS      # (Art.inside_only)
	RenderingServer.directional_shadow_atlas_set_size(4096 if q >= 1 else 2048, true)
	RenderingServer.directional_soft_shadow_filter_set_quality([RenderingServer.SHADOW_QUALITY_SOFT_VERY_LOW, RenderingServer.SHADOW_QUALITY_SOFT_LOW,
		RenderingServer.SHADOW_QUALITY_SOFT_LOW, RenderingServer.SHADOW_QUALITY_SOFT_MEDIUM][q])
	RenderingServer.positional_soft_shadow_filter_set_quality([RenderingServer.SHADOW_QUALITY_SOFT_VERY_LOW, RenderingServer.SHADOW_QUALITY_SOFT_LOW,
		RenderingServer.SHADOW_QUALITY_SOFT_LOW, RenderingServer.SHADOW_QUALITY_SOFT_MEDIUM][q])
	apply_strain()
	var vp := get_viewport()
	if vp != null:
		# MSAA keeps edges clean; SMAA instead of FXAA, which smeared the textures. (Four samples
		# and SMAA on top of them look the same as two and SMAA, and cost a third of the picture.)
		# (FSR 2 does all that by itself, and better: nothing flickers in the distance)
		var steadies: bool = Net.steadied()
		vp.msaa_3d = Viewport.MSAA_DISABLED if steadies else [Viewport.MSAA_DISABLED, Viewport.MSAA_2X, Viewport.MSAA_2X, Viewport.MSAA_2X][q]
		vp.screen_space_aa = Viewport.SCREEN_SPACE_AA_DISABLED if steadies else Viewport.SCREEN_SPACE_AA_FXAA if q == 0 else Viewport.SCREEN_SPACE_AA_SMAA
		vp.anisotropic_filtering_level = [Viewport.ANISOTROPY_2X, Viewport.ANISOTROPY_4X, Viewport.ANISOTROPY_8X, Viewport.ANISOTROPY_16X][q]
		Net.set_scale(vp.scaling_3d_scale)
	if vp != null and OS.has_environment("PIVOT_NO_MSAA"):
		vp.msaa_3d = Viewport.MSAA_DISABLED      # (the software renderer works out hidden pixels too when it's on)
	if OS.has_environment("PIVOT_FAST_FX"):
		# (tests on a software renderer: this preset's geometry and shadows, none of the screen effects)
		_env.ssr_enabled = false
		_env.ssao_enabled = false
		if vp != null:
			vp.msaa_3d = Viewport.MSAA_DISABLED
			vp.screen_space_aa = Viewport.SCREEN_SPACE_AA_DISABLED
	# draw distance: everything already in the level stretches to the new setting
	var k := City.draw_k()
	if level_root != null and not is_equal_approx(k, _draw_k):
		City.rescale_ranges(level_root, k / _draw_k)
	_draw_k = k


## What goes first when the card can't keep up (pace.gd): nothing here needs new programs on the card, so
## it can come and go while somebody's driving.
func apply_strain() -> void:
	if _env == null or _sun == null:
		return
	var q: int = Net.gfx
	var tight: bool = Net.pace != null and Net.pace.tight
	var fx := not OS.has_environment("PIVOT_FAST_FX")
	_env.ssil_enabled = q >= 3 and not tight and fx
	_env.volumetric_fog_enabled = q >= 3 and not tight and fx
	_sun.directional_shadow_max_distance = [60.0, 90.0, 130.0, 190.0][q] * (0.7 if tight else 1.0)


## A clear day, a golden evening, or a night (see heaven.gd), with the town's lights to go with it.
func _time_of_day(kind: String) -> void:
	hour = kind
	if _env == null:
		return
	Heaven.paint(_sky_mat, kind)
	Heaven.light(_env, _sun, kind)
	City.set_daylight(Heaven.KINDS[kind]["daylight"])
	Art.set_night(kind == "night")
	Arch.set_night(kind == "night")
	Cars.night(kind == "night")
	Tuning.night(kind == "night")


func _build_level() -> void:
	Net.town_coming()
	police.forget()
	garage.forget()
	if level_root != null:
		level_root.free()
	items.clear()
	npcs.clear()
	if spare_town.get("gfx", -1) == Net.gfx and is_instance_valid(spare_town["root"]):
		# (the menu's town: nobody has laid a finger on it)
		level_root = spare_town["root"]
		add_child(level_root)
		anchors = spare_town["anchors"]
	else:
		if is_instance_valid(spare_town.get("root")):
			spare_town["root"].free()
		level_root = Node3D.new()
		level_root.name = "Level"
		add_child(level_root)
		anchors = Level.build(level_root)
	spare_town = {}
	_draw_k = City.draw_k()
	Net.step(0.92, "town's in the world")
	shells = Shells.new()
	shells.name = "Shells"
	shells.world = self
	level_root.add_child(shells)
	shells.adopt(anchors["walkup"])
	picks = Picks.new()
	picks.name = "Picks"
	picks.world = self
	level_root.add_child(picks)
	parts = Parts.new()
	parts.name = "Parts"
	parts.world = self
	level_root.add_child(parts)
	carriers.clear()
	riding.clear()
	Digger.forget()
	for k in ["traffic", "air", "woods", "lift", "skiers", "park", "trains", "herds"]:
		if anchors.has(k):
			anchors[k].world = self
			if (anchors[k] as Node).has_method("carry"):
				carriers.append(anchors[k])
	if anchors.has("people"):
		anchors["people"].world = self
	for k in ["laps", "film", "lido", "market", "crates", "resort", "fishing", "headland", "treasure", "boats", "races", "favours", "guns", "dodgems", "strikers", "fireworks"]:
		if anchors.get(k) != null:
			anchors[k].world = self
	if get_node_or_null("Deep") == null:
		var deep := preload("res://scripts/deep.gd").new()
		deep.world = self
		add_child(deep)
	police.cell = anchors.get("cell", [])
	var host: bool = multiplayer.is_server()
	free_roam = Net.free_roam
	if anchors.get("guns") != null:
		anchors["guns"].begin()
	job_id = 0 if free_roam else Net.job_id
	job = Jobs.get_job(job_id)
	par_time = float(job["par"]) * (0.6 if Jobs.has_twist(job, "rush") else 1.0)
	_job_sites()
	if free_roam and not (anchors.get("garage", {}) as Dictionary).is_empty():
		# a day off begins at home, with the cars
		var home: Dictionary = anchors["garage"]
		anchors["spawns"] = home["start"]
		anchors["spawn_yaw"] = home["yaw"]
		anchors["truck_pos"] = home["truck"][0]
		anchors["truck_yaw"] = home["truck"][1]
	# the job says how the stuff travels: the truck, or a boat, a train or a plane
	match String(job.get("transport", "truck")):
		"ship":
			truck = ShipScript.new()
		"train":
			truck = TrainScript.new()
			var dock: Dictionary = anchors["transport"][job["dock"]]
			if dock.has("line"):
				truck.on_line(dock["line"], [anchors["transport"]["c_" + dock["line"]], anchors["transport"]["r_" + dock["line"]]])
			else:
				var line: Dictionary = anchors["transport"]["station"]
				truck.x_min = line["x_min"]
				truck.x_max = line["x_max"]
			# the boxcar's door opens on the platform side, whichever way the train faces
			truck.side = 1.0 if (Basis(Vector3.UP, float(dock["yaw"])) * Vector3.RIGHT).dot(dock["away"]) > 0.0 else -1.0
		"plane":
			truck = PlaneScript.new()
		_:
			_clear_truck_lane()
			truck = TruckScript.new()
	if anchors.has("trains"):
		anchors["trains"].close(String(truck.get("line")) if truck.get("line") != null else "")
	truck.setup(self, host)
	level_root.add_child(truck)
	truck.place(anchors["truck_pos"], anchors["truck_yaw"])
	truck.home = truck.global_transform
	vehicles = [truck]
	_hijack_log.clear()
	_time_of_day(Heaven.of_job({} if free_roam else job, 0 if free_roam else job_id))
	truck.headlights(hour != "day")
	if free_roam:
		_free_roam_fleet(host)

	# things to deliver: waiting on the lawn of Mrs. Higgins' old house on Maple Ln
	var pk: Vector3 = anchors["pickup"]
	if job_id != 0:
		_job_items(host)
	var specs := [] if job_id != 0 or free_roam else [
		# name, model, kg, $, fragility, half extents, position, yaw
		["Couch", "couch", 30.0, 400.0, 1.0, Vector3(1.0, 0.41, 0.45), pk + Vector3(-1.5, 0.47, -5.8), 0.0],
		["Grandma's Vase", "vase", 2.0, 150.0, 5.0, Vector3(0.22, 0.3, 0.22), pk + Vector3(2.4, 0.34, -5.0), 0.0],
		["Floor Lamp", "lamp", 4.0, 80.0, 2.0, Vector3(0.25, 0.85, 0.25), pk + Vector3(3.2, 0.05, -6.0), 0.0],
		["Box: Books", "box", 6.0, 40.0, 0.4, Vector3(0.275, 0.21, 0.2), pk + Vector3(0.9, 0.24, -3.6), 0.0],
		["Box: Kitchen", "box", 4.0, 60.0, 1.5, Vector3(0.275, 0.21, 0.2), pk + Vector3(1.6, 0.24, -3.6), 0.3],
		["Box: ???", "box", 3.0, 30.0, 0.8, Vector3(0.275, 0.21, 0.2), pk + Vector3(1.25, 0.67, -3.6), -0.2],
	]
	for i in specs.size():
		var s: Array = specs[i]
		var it = ItemScript.new()
		it.setup(self, i, s[0], s[1], s[2], s[3], s[4], s[5])
		var he: Vector3 = s[5]
		match s[1]:
			"couch":
				Art.shape_box(it, Vector3(0, -0.14, 0.02), Vector3(2.0, 0.55, 0.86))
				Art.shape_box(it, Vector3(0, 0.17, -0.33), Vector3(1.98, 0.5, 0.24))
			"lamp":
				var lcs := CollisionShape3D.new()
				var cyl := CylinderShape3D.new()
				cyl.radius = 0.2
				cyl.height = 1.7
				lcs.shape = cyl
				lcs.position = Vector3(0, 0.85, 0)
				it.add_child(lcs)
				it.half_extents = Vector3(0.2, 0.85, 0.2)
				it.center_of_mass_mode = RigidBody3D.CENTER_OF_MASS_MODE_CUSTOM
				it.center_of_mass = Vector3(0, 0.4, 0)
			_:
				Art.shape_box(it, Vector3.ZERO, he * 2.0)
		it.position = s[6]
		it.rotation.y = s[7]
		level_root.add_child(it)
		it.spawn = it.transform
		it.setup_network_role(host)
		items.append(it)
	# the lamp's origin is at its base: shift so the "closest point" box is centered
	if job_id == 0 and not free_roam:
		items[2].half_extents = Vector3(0.25, 0.85, 0.25)

	# junk: grab it, throw it, nobody pays for it (and nobody gets angry about it)
	var junk := [
		# name, model, kg, collider center, collider size, position, yaw
		["Traffic Cone", "cone", 2.0, Vector3(0, 0.36, 0), Vector3(0.36, 0.72, 0.36), Vector3(0.3, 0.02, 4.4), 0.0],
		["Traffic Cone", "cone", 2.0, Vector3(0, 0.36, 0), Vector3(0.36, 0.72, 0.36), Vector3(3.8, 0.02, 4.5), 0.4],
		["Traffic Cone", "cone", 2.0, Vector3(0, 0.36, 0), Vector3(0.36, 0.72, 0.36), Vector3(-2.6, 0.02, 2.2), 1.0],
		["Somebody's Pizza", "pizza_boxes", 1.0, Vector3(0, 0.1, 0), Vector3(0.44, 0.2, 0.44), Vector3(-10.9, 0.5, 0.75), 0.2],
		["Trash Can", "trash_can", 8.0, Vector3(0, 0.48, 0), Vector3(0.6, 0.96, 0.6), Vector3(-4.8, 0.02, 0.55), 0.0],
		["Wet Floor Sign (it's dry)", "wet_floor", 3.0, Vector3(0, 0.31, 0), Vector3(0.45, 0.62, 0.32), Vector3(-4.45, 0.02, -1.7), PI / 2],
		["Umbrella Stand", "umbrella_stand", 3.0, Vector3(0, 0.6, 0), Vector3(0.32, 1.2, 0.32), Vector3(-1.1, 0.02, -0.8), 0.0],
		["Parcels for 4B", "parcels", 5.0, Vector3(0.2, 0.38, 0), Vector3(0.9, 0.76, 0.46), Vector3(4.2, 0.02, -4.6), PI / 2],
		["Fire Extinguisher", "extinguisher", 4.0, Vector3(0, 0.34, 0), Vector3(0.2, 0.68, 0.2), Vector3(-4.7, 0.02, -7.9), 0.0],
		["More Parcels for 4B", "parcels", 5.0, Vector3(0.2, 0.38, 0), Vector3(0.9, 0.76, 0.46), Vector3(-3.4, 3.22, -4.85), PI],
		["Knitting Basket", "knitting_basket", 1.5, Vector3(0, 0.15, 0), Vector3(0.44, 0.3, 0.44), Vector3(-10.2, 3.22, -1.3), 0.0],
		["Rotary Phone Table", "side_table_phone", 4.0, Vector3(0, 0.4, 0), Vector3(0.5, 0.8, 0.5), Vector3(-11.5, 3.22, -7.6), 0.0],
		["Yard Sale Pizza (cold)", "pizza_boxes", 1.0, Vector3(0, 0.1, 0), Vector3(0.44, 0.2, 0.44), anchors["junk_spots"][0], 0.4],
		["Unsold Parcels", "parcels", 5.0, Vector3(0.2, 0.38, 0), Vector3(0.9, 0.76, 0.46), anchors["junk_spots"][1], 0.5],
		["Traffic Cone", "cone", 2.0, Vector3(0, 0.36, 0), Vector3(0.36, 0.72, 0.36), anchors["junk_spots"][2], 0.0],
	]
	for j in junk.size():
		var s: Array = junk[j]
		var it = ItemScript.new()
		var size: Vector3 = s[4]
		# junk breaks too (it's just not our problem): some of it very easily
		var frag: float = {"pizza_boxes": 1.2, "side_table_phone": 2.5, "umbrella_stand": 1.5, "wet_floor": 0.8,
			"parcels": 1.0, "knitting_basket": 0.6, "trash_can": 0.4, "cone": 0.15, "extinguisher": 0.15}.get(s[1], 0.5)
		it.setup(self, items.size(), s[0], s[1], s[2], 0.0, frag, size * 0.5)
		it.junk = true
		Art.shape_box(it, s[3], size)
		it.center_of_mass_mode = RigidBody3D.CENTER_OF_MASS_MODE_CUSTOM
		it.center_of_mass = s[3] * 0.8
		it.position = s[5]
		it.rotation.y = s[6]
		level_root.add_child(it)
		it.spawn = it.transform
		it.setup_network_role(host)
		items.append(it)

	karen = _npc("karen", anchors["karen_pos"])
	karen.door = anchors["karen_door"]
	cat = _npc("cat", anchors["cat_pos"])
	cat.area_min = anchors["cat_min"]
	cat.area_max = anchors["cat_max"]
	banana = _npc("banana", anchors["banana_pos"])

	client_model = Folk.make(job.get("look", "client"))
	Art.indoors(client_model)
	level_root.add_child(client_model)
	if _stop_key(0) is String and _stop_key(0) == "higgins":
		client_model.position = anchors["client_pos"]
		client_model.rotation.y = PI * 0.8
	elif anchors.has("client_spot"):
		# at the dock, by the far side of the drop-off zone, watching the boat (train, plane) come in
		client_model.position = anchors["client_spot"]
		client_model.rotation.y = float(anchors["client_yaw"])
	else:
		# waiting at the front door of the new place
		var into: float = anchors["drop_into"]
		client_model.position = anchors["drop_front"] + Vector3(1.6, 0.0, -1.2 * into)
		client_model.rotation.y = 0.0 if into > 0.0 else PI
	Art.label(client_model, Vector3(0, 0.25 + 1.76 * client_model.size, 0), job["client"], 36, Color("#E2D6FF"))
	client_model.set_meta("bubble_h", 0.5 + 1.76 * client_model.size)
	client_model.visible = not free_roam
	# the beacons for this job
	anchors["markers"] = [] if free_roam else City.make_marker(level_root, anchors["dropoff"], stops[0]["col"], "DROP-OFF\n" + drop_name) \
		+ City.make_marker(level_root, anchors["pickup_mark"], Color("#FFC93C"), "PICKUP\n" + pickup_name)
	if not free_roam:
		_other_stops()
	for s: Dictionary in stops if not free_roam else []:
		if s.has("berth") and (s["berth"] as Vector3).distance_to(s["at"]) > 30.0:
			# and one where the boat (train, plane) has to get to
			anchors["markers"] += City.make_marker(level_root, s["berth"], Color("#5BC0EB"), "")

	state = State.PLAYING
	time = 0.0
	rage = 0.0
	results = {}
	hint = ""
	client_line = ""
	if voice != null:
		voice.clear()
	_intro_pending = multiplayer.is_server()
	_hello_pending = false
	_late_said = false
	_rage_said = false
	_zone_timer = 0.0
	_next_drill = randf_range(25.0, 35.0)
	_drill_until = -1.0
	_next_sneeze = randf_range(40.0, 60.0)
	_next_haunt = randf_range(9.0, 14.0)
	_next_hot = 0.0
	_grip_strain.clear()
	_prickle.clear()
	_grip_block.clear()
	stats = {"hits": 0, "drills": 0, "sneezes": 0, "fell": 0, "swims": 0, "sunk": 0, "crashes": 0, "flips": 0, "top_speed": 0.0, "per": {}}
	city_damage = {"hydrants": 0, "windows": 0, "poles": 0, "cars": 0, "walls": 0, "trees": 0, "props": 0, "trucks": 0}
	_spare_t = -1.0
	city_bill = 0
	_truck_said = 0
	_was_flipped = false
	street.town_built()
	boom.clear()
	garage.open_up(anchors.get("garage", {}))
	if hud != null:
		hud.unmark()
	if not Net.automated():
		boom.warm()
	if is_instance_valid(opening):
		opening.free()
	opening = null
	if Opening.due(self):
		opening = Opening.new()
		opening.world = self
		add_child(opening)


const STREETS := ["Maple Ln", "Birch Ave", "Willow Way", "Oak Ct", "Cedar Cres",
	"Elm St", "Pine Rd", "Aspen Pl", "Juniper Dr", "Poplar Row", "Hazel Grove", "Alder Ln"]


## Where this job's stuff is and where it goes, as city positions.
func _site(v) -> Dictionary:
	if v is String and v == "maple":
		return {"front": City.PICKUP, "into": 1.0, "name": "1 Maple Ln", "higgins": false}
	if v is String and v == "higgins":
		return {"front": City.DROPOFF, "into": -1.0, "name": "9 Higgins St", "higgins": true}
	var hub := _hub(v)
	if not hub.is_empty():
		# a port, a station or an airport: the stuff waits on the quay (the platform, the apron); or one of the
		# places all over the islands (places.gd)
		return {"front": hub["cargo"], "into": 1.0, "name": hub["name"], "higgins": false, "hub": v}
	var hs: Array = anchors["houses"]
	if v is String and ":" in v:
		# "cove:2": the island's third-nearest house to its harbour (station, airstrip)
		var isle: String = v.get_slice(":", 0)
		var list: Array = anchors["isle_houses"][isle]
		var ih: Dictionary = hs[int(list[int(v.get_slice(":", 1)) % list.size()])]
		return {"front": ih["front"], "into": ih["into"], "name": "%d %s" % [ih["number"], ih["street"]], "higgins": false, "dock": isle}
	var i := int(v) % int(anchors.get("main_houses", hs.size()))
	var h: Dictionary = hs[i]
	return {"front": h["front"], "into": h["into"], "name": "%d %s" % [h["number"], STREETS[mini(i / 8, STREETS.size() - 1)]], "higgins": false}


## The port, station, airport or place called that ({}: there's none).
func _hub(v) -> Dictionary:
	if not v is String:
		return {}
	var tr: Dictionary = anchors.get("transport", {})
	return tr[v] if tr.has(v) else Places.hub(v)


## Where stop number `i` of the job is, the way the job says it (jobs.gd).
func _stop_key(i: int):
	return (job["drop"] as Array)[i] if job["drop"] is Array else job["drop"]


## The ground there, if it isn't too far from `p`'s height.
func _floor_y(p: Vector3) -> float:
	var h := preload("res://scripts/isle.gd").height(p.x, p.z)
	return h if absf(h - p.y) < 1.4 else p.y


func _job_sites() -> void:
	var ps := _site(job["pickup"])
	var ds := _site(_stop_key(0))
	pickup_name = ps["name"]
	drop_name = ds["name"]
	var into: float = ps["into"]
	var pk: Vector3 = ps["front"]
	anchors["pickup"] = pk
	anchors["pickup_mark"] = pk + Vector3(0, 0, -6.0 * into)
	for k in ["arrive", "arrive_name", "client_spot", "client_yaw"]:
		anchors.erase(k)
	if job_id != 0:
		anchors["truck_pos"] = pk + Vector3(6.2, 0.02, -15.3 * into)
		anchors["truck_yaw"] = City.TRUCK_YAW
		anchors["spawns"] = [pk + Vector3(-2.0, 0.1, -9.6 * into), pk + Vector3(-0.6, 0.1, -9.6 * into),
			pk + Vector3(0.8, 0.1, -9.6 * into), pk + Vector3(2.2, 0.1, -9.6 * into)]
		anchors["spawn_yaw"] = PI if into > 0.0 else 0.0
	if ps.has("hub") and _hub(ps["hub"]).has("truck"):
		anchors["truck_pos"] = _hub(ps["hub"])["truck"]
		anchors["truck_yaw"] = _hub(ps["hub"])["truck_yaw"]
	# odd bits of junk about the place: a cold pizza and some parcels at the pickup, a cone by the truck
	anchors["junk_spots"] = [pk + Vector3(-4.8, 0.45, -4.6), pk + Vector3(-5.6, 0.02, -6.6), anchors["truck_pos"] + Vector3(6.5, 0.0, 0.4)]
	if String(job.get("transport", "truck")) != "truck":
		# a boat (train, plane) job: it waits at its dock, and has to get to the one by the drop-off
		var dock: Dictionary = anchors["transport"][job["dock"]]
		anchors["truck_pos"] = dock["pos"]
		anchors["truck_yaw"] = dock["yaw"]
		var dest := _berth(ds)
		anchors["arrive"] = dest["pos"]
		anchors["arrive_name"] = dest["name"]
		anchors["junk_spots"][2] = pk + Vector3(4.6, 0.02, -9.6 * into)  # (not by the dock: it'd go for a swim)
	if ps.has("hub"):
		# the crew starts on the quay (platform, apron) by the stuff, facing it
		var t := _hub(ps["hub"])
		var face: Vector3 = t["face"]
		var side := face.cross(Vector3.UP)
		var sp: Vector3 = t["spawn"]
		anchors["pickup_mark"] = pk
		anchors["spawns"] = [sp - side * 2.1, sp - side * 0.7, sp + side * 0.7, sp + side * 2.1]
		anchors["spawn_yaw"] = atan2(-face.x, -face.z)
		# and the junk lies at the other end of the cargo bay
		var away: Vector3 = t["away"]
		var across := away.cross(Vector3.UP)
		var lay: Array = t["lay"]
		var end := -1.0 if (sp - pk).dot(across) > 0.0 else 1.0
		var j0: Vector3 = pk + across * end * (absf(float(lay[0] if end < 0.0 else lay[1])) + 1.5)
		anchors["junk_spots"] = [j0 + Vector3(0, 0.45, 0), j0 + away * 1.7 + Vector3(0, 0.02, 0), j0 - away * 1.8 + Vector3(0, 0.02, 0)]
		if t.has("truck"):
			for i in 4:
				anchors["spawns"][i] = Vector3(anchors["spawns"][i].x, _floor_y(anchors["spawns"][i]) + 0.1, anchors["spawns"][i].z)
			for i in 3:
				var q: Vector3 = anchors["junk_spots"][i]
				anchors["junk_spots"][i] = Vector3(q.x, _floor_y(q) + (0.5 if i == 0 else 0.08), q.z)
	stops = []
	for i in ((job["drop"] as Array).size() if job["drop"] is Array else 1):
		stops.append(_stop(_site(_stop_key(i)), Color(STOP_COLORS[i % STOP_COLORS.size()])))
	if anchors.has("arrive"):
		for i in stops.size():
			var b := _berth(_site(_stop_key(i)))
			stops[i]["berth"] = b["pos"]
			stops[i]["berth_name"] = b["name"]
	var first: Dictionary = stops[0]
	anchors["dropoff"] = first["at"]
	anchors["drop_front"] = first["front"]
	anchors["drop_into"] = first["into"]
	drop_rect = first["rect"]
	if first.has("client"):
		anchors["client_spot"] = first["client"]
		anchors["client_yaw"] = first["client_yaw"]


## The dock (station, apron) that belongs to a drop-off.
func _berth(ds: Dictionary) -> Dictionary:
	return anchors["transport"][job.get("berth", ds.get("hub", ds.get("dock", job["dock"])))]


const STOP_COLORS := ["#3DDC84", "#4FB3F6", "#FF6FA5", "#F4F1EA"]


## One of the job's drop-offs: where it is, what's marked (`rect`, as seen from `xf`), and who waits where.
func _stop(ds: Dictionary, col: Color) -> Dictionary:
	if ds["higgins"]:
		return {"name": ds["name"], "at": City.DROPOFF, "front": City.DROPOFF, "into": 1.0, "xf": Transform3D(), "rect": AABB(), "col": col}
	if ds.has("hub"):
		# everything goes into the marked bay on the quay (platform, apron)
		var t := _hub(ds["hub"])
		var away: Vector3 = t["away"]
		var across := away.cross(Vector3.UP)
		var lay: Array = t["lay"]
		if t.has("truck"):
			# (it lies any old way there, and the ground needn't be flat)
			var xf := Transform3D(Basis(Vector3.UP, float(t["yaw"])), t["cargo"])
			var size := Vector2(float(lay[1]) - float(lay[0]), float(lay[3]) - float(lay[2]))
			xf.origin += away * (float(lay[2]) + float(lay[3])) * 0.5
			_zone_on_land(xf, size, col)
			var who: Vector3 = t["cargo"] + away * (float(lay[3]) + 0.75) + across * 1.2
			return {"name": ds["name"], "at": xf.origin, "front": xf.origin, "into": 1.0, "xf": xf, "col": col,
				"rect": AABB(Vector3(-size.x * 0.5, -1.0, -size.y * 0.5), Vector3(size.x, 4.6, size.y)),
				"client": Vector3(who.x, _floor_y(who), who.z), "client_yaw": wrapf(float(t["yaw"]) + PI, -PI, PI)}
		var cg: Vector3 = t["cargo"]
		var a: Vector3 = cg + across * float(lay[0]) + away * float(lay[2])
		var b: Vector3 = cg + across * float(lay[1]) + away * float(lay[3])
		var lo := a.min(b)
		var hi := a.max(b)
		var centre := Vector3((lo.x + hi.x) * 0.5, cg.y, (lo.z + hi.z) * 0.5)
		_drop_zone_visual(centre, Vector2(hi.x - lo.x, hi.z - lo.z), col)
		return {"name": ds["name"], "at": centre, "front": centre, "into": 1.0, "xf": Transform3D(), "col": col,
			"rect": AABB(Vector3(lo.x, cg.y - 0.5, lo.z), Vector3(hi.x - lo.x, 4.0, hi.z - lo.z)),
			"client": cg + away * (float(lay[3]) + 1.3), "client_yaw": atan2(away.x, away.z)}
	var df: Vector3 = ds["front"]
	var di: float = ds["into"]
	var centre: Vector3 = df + Vector3(0, 0, -4.6 * di)
	_drop_zone_visual(centre, Vector2(5.8, 4.6), col)
	return {"name": ds["name"], "at": centre, "front": df, "into": di, "xf": Transform3D(), "col": col,
		"rect": AABB(centre - Vector3(2.9, 0.5, 2.3), Vector3(5.8, 4.0, 4.6))}


## The job's other drop-offs: a light over each, and somebody who's waiting.
func _other_stops() -> void:
	const LOOKS := ["ped_grandpa", "ped_lady", "ped_worker", "ped_hair", "ped_office"]
	for i in range(1, stops.size()):
		var s: Dictionary = stops[i]
		anchors["markers"] += City.make_marker(level_root, s["at"], s["col"], "")
		var hosts: Array = job.get("hosts", [])
		var who: Array = hosts[i - 1] if i <= hosts.size() else ["", LOOKS[(job_id + i) % LOOKS.size()]]
		var m := Folk.make(who[1])
		Art.indoors(m)
		level_root.add_child(m)
		var into: float = s["into"]
		m.position = s["client"] if s.has("client") else (s["front"] as Vector3) + Vector3(1.6, 0.0, -1.2 * into)
		m.rotation.y = float(s["client_yaw"]) if s.has("client") else 0.0 if into > 0.0 else PI
		if who[0] != "":
			Art.label(m, Vector3(0, 0.25 + 1.76 * m.size, 0), who[0], 36, Color("#E2D6FF"))


## Which of the drop-offs is next: the one the truck's at, if there's still something for it, or else the first
## in line that hasn't got all of its things.
func next_stop() -> int:
	if stops.size() < 2:
		return 0
	var open := {}
	for it in items:
		if not it.junk and not it.is_broken() and not is_delivered(it):
			open[it.stop] = true
	var first := -1
	for i in stops.size():
		if open.has(i):
			if truck != null and truck.global_position.distance_to(stops[i]["at"]) < 40.0:
				return i
			if first < 0:
				first = i
	return maxi(first, 0)


## Parked cars in the truck's lane, where it parks and down the first stretch it drives off
## along, go home for the day: a job never starts with the truck boxed in. (Every peer builds
## the same city and runs this, so they all agree on which cars are gone.)
func _clear_truck_lane() -> void:
	var tp: Vector3 = anchors["truck_pos"]
	var fwd: Vector3 = Basis(Vector3.UP, float(anchors["truck_yaw"])) * Vector3.FORWARD
	var side := fwd.cross(Vector3.UP)
	for car in get_tree().get_nodes_in_group("parked_cars"):
		var d: Vector3 = (car as Node3D).global_position - tp
		if d.dot(fwd) > -14.0 and d.dot(fwd) < 40.0 and absf(d.dot(side)) < 3.6:
			car.remove_from_group("parked_cars")
			car.queue_free()


## A glowing rectangle on the lawn (the quay, the platform) with little flags: put everything here.
func _drop_zone_visual(c: Vector3, size := Vector2(5.8, 4.6), col := Color("#3DDC84")) -> void:
	var hx := size.x * 0.5
	var hz := size.y * 0.5
	var m := StandardMaterial3D.new()
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	m.albedo_color = Color(col, 0.22)
	Art.mesh_box(level_root, c + Vector3(0, 0.03, 0), Vector3(size.x, 0.02, size.y), m)
	var edge := Art.glow(col, 1.4)
	for sz in [-1.0, 1.0]:
		Art.mesh_box(level_root, c + Vector3(0, 0.04, sz * hz), Vector3(size.x, 0.03, 0.08), edge)
	for sx in [-1.0, 1.0]:
		Art.mesh_box(level_root, c + Vector3(sx * hx, 0.04, 0), Vector3(0.08, 0.03, size.y), edge)
	for sx in [-1.0, 1.0]:
		for sz in [-1.0, 1.0]:
			var flag := c + Vector3(sx * hx, 0, sz * hz)
			Art.mesh_box(level_root, flag + Vector3(0, 0.45, 0), Vector3(0.04, 0.9, 0.04), Art.flat(Color("#F4F1EA"), 0.5))
			Art.mesh_box(level_root, flag + Vector3(0.14, 0.78, 0), Vector3(0.26, 0.18, 0.02), edge)


## The same out in the country: it lies on the ground whichever way that goes.
func _zone_on_land(xf: Transform3D, size: Vector2, col: Color) -> void:
	var st := SurfaceTool.new()
	var hx := size.x * 0.5
	var hz := size.y * 0.5
	var sheet := func(x0: float, z0: float, x1: float, z1: float, up: float, m: Material) -> void:
		st.begin(Mesh.PRIMITIVE_TRIANGLES)
		var nx := maxi(1, ceili((x1 - x0) / 0.8))
		var nz := maxi(1, ceili((z1 - z0) / 0.8))
		for i in nx + 1:
			for k in nz + 1:
				var p := xf * Vector3(lerpf(x0, x1, float(i) / nx), 0, lerpf(z0, z1, float(k) / nz))
				st.set_normal(Vector3.UP)
				st.add_vertex(Vector3(p.x, _floor_y(p) + up, p.z))
		for i in nx:
			for k in nz:
				var q := i * (nz + 1) + k
				for o in [0, nz + 1, 1, 1, nz + 1, nz + 2]:
					st.add_index(q + o)
		var mi := MeshInstance3D.new()
		mi.mesh = st.commit()
		mi.material_override = m
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		level_root.add_child(mi)
	var m := StandardMaterial3D.new()
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	m.cull_mode = BaseMaterial3D.CULL_DISABLED
	m.albedo_color = Color(col, 0.22)
	sheet.call(-hx, -hz, hx, hz, 0.07, m)
	var edge: StandardMaterial3D = Art.glow(col, 1.4).duplicate()
	edge.cull_mode = BaseMaterial3D.CULL_DISABLED
	for s in [-1.0, 1.0]:
		sheet.call(-hx, s * hz - 0.05, hx, s * hz + 0.05, 0.10, edge)
		sheet.call(s * hx - 0.05, -hz, s * hx + 0.05, hz, 0.10, edge)
		for q in [-1.0, 1.0]:
			var flag := xf * Vector3(s * hx, 0, q * hz)
			flag.y = _floor_y(flag)
			Art.mesh_box(level_root, flag + Vector3(0, 0.45, 0), Vector3(0.04, 0.9, 0.04), Art.flat(Color("#F4F1EA"), 0.5))
			Art.mesh_box(level_root, flag + Vector3(0.14, 0.78, 0), Vector3(0.26, 0.18, 0.02), edge)


## This job's cargo, laid out on the front lawn of the pickup house.
func _job_items(host: bool) -> void:
	var pk: Vector3 = anchors["pickup"]
	var into := 1.0 if anchors["spawn_yaw"] == PI else -1.0
	var list: Array = []
	for said: String in job["items"]:
		var key := Jobs.item(said)
		var spec: Array = Jobs.CATALOG[key]
		var it = ItemScript.new()
		var frag: float = spec[4] * (1.8 if Jobs.has_twist(job, "fragile") else 1.0)
		it.setup(self, items.size(), spec[0], spec[1], spec[2], spec[3], frag, Vector3.ONE * 0.3)
		if spec.size() > 5:
			it.model.scale *= float(spec[5])
		var box := _centre_model(it)
		it.half_extents = box.size * 0.5
		if Jobs.has_twist(job, "heavy") and spec[2] >= 8.0:
			it.heavy = true  # "heavy" twist: anything over 8 kg wants two movers
		if spec[1] == "couch":
			Art.shape_box(it, Vector3(0, -0.14, 0.02), Vector3(2.0, 0.55, 0.86))
			Art.shape_box(it, Vector3(0, 0.17, -0.33), Vector3(1.98, 0.5, 0.24))
		else:
			Art.shape_box(it, Vector3.ZERO, box.size * Vector3(0.96, 1.0, 0.96))
		it.melts = Jobs.has_twist(job, "melts")
		items.append(it)
		list.append(it)
		if stops.size() > 1:
			var k := clampi(Jobs.stop_of(said), 0, stops.size() - 1)
			it.goes_to(k, stops[k]["name"], stops[k]["col"])
	var from_apt: bool = job["pickup"] is String and job["pickup"] == "higgins"
	# biggest first, in rows across the lawn
	var order := list.duplicate()
	order.sort_custom(func(a, b): return a.half_extents.x * a.half_extents.z > b.half_extents.x * b.half_extents.z)
	if not _hub(job["pickup"]).is_empty():
		_hub_items(order, _hub(job["pickup"]), host)
		return
	var x := -2.8
	var z := 3.2
	var row_depth := 0.0
	for it in order:
		var w: float = it.half_extents.x * 2.0
		var d: float = it.half_extents.z * 2.0
		if x + w > 2.9 and x > -2.8:
			x = -2.8
			z += row_depth + 0.35
			row_depth = 0.0
		var pos := pk + Vector3(x + w * 0.5, it.half_extents.y + 0.04, -(z + d * 0.5) * into)
		if from_apt:
			# moving OUT of Apt 9: the stuff starts upstairs, spread over the flat
			pos = Vector3(Level.APT_MIN.x + 1.2 + fmod(x + 2.8 + w * 0.5, 5.0), Level.APT_MIN.y + it.half_extents.y + 0.25, Level.APT_MIN.z + 1.4 + fmod(z - 3.2 + d * 0.5, 8.0))
		x += w + 0.35
		row_depth = maxf(row_depth, d)
		it.position = pos
		it.rotation.y = 0.0 if into > 0.0 else PI
		level_root.add_child(it)
		it.spawn = it.transform
		it.setup_network_role(host)


## The cargo waiting in rows in the marked bay of a port (station, airport), the first row
## nearest the boat (train, plane).
func _hub_items(order: Array, t: Dictionary, host: bool) -> void:
	var away: Vector3 = t["away"]
	var across := away.cross(Vector3.UP)
	var lay: Array = t["lay"]
	var cg: Vector3 = t["cargo"]
	var a0: float = float(lay[0]) + 0.3
	var a1: float = float(lay[1]) - 0.3
	var depth: float = float(lay[2]) + 0.3
	var a := a0
	var row := 0.0
	for it in order:
		var w: float = it.half_extents.x * 2.0
		var d: float = it.half_extents.z * 2.0
		if a + w > a1 and a > a0:
			a = a0
			depth += row + 0.35
			row = 0.0
		it.position = cg + across * (a + w * 0.5) + away * (depth + d * 0.5) + Vector3(0, it.half_extents.y + 0.04, 0)
		if t.has("truck"):
			var y := -INF
			for q in [Vector3.ZERO, across * w * 0.5 + away * d * 0.5, across * w * 0.5 - away * d * 0.5, -across * w * 0.5 + away * d * 0.5, -across * w * 0.5 - away * d * 0.5]:
				y = maxf(y, _floor_y(Vector3(it.position.x, cg.y, it.position.z) + q))
			it.position.y = y + it.half_extents.y + 0.08
		it.rotation.y = atan2(-across.z, across.x)
		a += w + 0.35
		row = maxf(row, d)
		level_root.add_child(it)
		it.spawn = it.transform
		it.setup_network_role(host)


## Moves an item's model so its bounding box is centred on the item; returns the box.
func _centre_model(it) -> AABB:
	var box := AABB()
	var first := true
	for mi in it.model.find_children("*", "MeshInstance3D", true, false):
		if mi.mesh == null:
			continue
		var xf := Transform3D.IDENTITY
		var n: Node = mi
		while n != it and n != null:
			xf = (n as Node3D).transform * xf
			n = n.get_parent()
		var b: AABB = xf * mi.mesh.get_aabb()
		box = b if first else box.merge(b)
		first = false
	if first:
		return AABB(Vector3(-0.3, -0.3, -0.3), Vector3(0.6, 0.6, 0.6))
	it.model.position -= box.get_center()
	return AABB(-box.size * 0.5, box.size)


func is_delivered(it) -> bool:
	var s: Dictionary = stops[it.stop] if it.stop < stops.size() else {"rect": drop_rect, "xf": Transform3D()}
	if (s["rect"] as AABB).size == Vector3.ZERO:
		return _in_apartment(it)
	return (s["rect"] as AABB).has_point((s["xf"] as Transform3D).affine_inverse() * it.global_position)


func _npc(kind: String, pos: Vector3):
	var n = NpcScript.new()
	n.setup(self, kind, pos)
	level_root.add_child(n)
	n.setup_network_role(multiplayer.is_server())
	npcs.append(n)
	return n


# ---------------------------------------------------------------- players

func _server_add_player(id: int) -> void:
	if not multiplayer.is_server():
		return
	if id != 1 and not _ready_peers.has(id):
		_ready_peers.append(id)
	var info: Dictionary = Net.roster.get(id, {"name": "Mover", "color": 0})
	var idx := players.size()
	var spawns: Array = anchors["spawns"]
	var pos: Vector3 = spawns[idx % spawns.size()]
	_spawn_player(id, info["name"], info["color"], pos, anchors["spawn_yaw"])
	for peer in _ready_peers:
		_s_spawn_player.rpc_id(peer, id, info["name"], info["color"], pos, anchors["spawn_yaw"])
	if id != 1:
		# tell the newcomer about everyone already here and the current state
		for other in players.keys():
			if other == id:
				continue
			var p = players[other]
			_s_spawn_player.rpc_id(id, other, p.pname, Net.roster.get(other, {"color": 0})["color"], p.global_position, p.yaw)
		if karen.gone:
			_s_event.rpc_id(id, "karen_gone", [])
		for a in _hijack_log:
			var b: Array = a.duplicate()
			var hv = _vehicle_at(int(b[0]))
			if hv != null:
				b[3] = hv.global_transform
			b[6] = -1  # (no one yells twice)
			_s_event.rpc_id(id, "hijack", b)
		for r in riding:
			_s_event.rpc_id(id, "seat", [r, riding[r].place, _index_of(riding[r])])
		street.catch_up(id)
		police.catch_up(id)
		garage.catch_up(id)
		if anchors.get("guns") != null:
			anchors["guns"].catch_up(id)
		parts.catch_up(id)
		_fleet_all_until = Time.get_ticks_msec() * 0.001 + 3.0
		if not results.is_empty():
			_s_results.rpc_id(id, results)
	_stats_for(id)


func _on_player_joined(id: int) -> void:
	_server_add_player(id)
	_broadcast_say("system", 0, "%s joined the crew." % Net.roster.get(id, {"name": "Someone"})["name"], 0)
	dispatch("joined", 20.0)


func _on_player_left(id: int) -> void:
	_ready_peers.erase(id)
	for v in vehicles:
		var k: int = v.seats.find(id) if v != null else -1
		if k >= 0:
			v.seats[k] = 0
			if k == 0:
				v.throttle = 0.0
				v.steer_input = 0.0
	if riding.has(id):
		_event_all("seat", [id, -1, _index_of(riding[id])])
	_despawn(id)
	for peer in _ready_peers:
		_s_despawn.rpc_id(peer, id)


func _spawn_player(id: int, pname: String, color_idx: int, pos: Vector3, face_yaw: float) -> void:
	if players.has(id):
		return
	var p = PlayerScript.new()
	p.setup(self, id, pname, Net.COLORS[color_idx % Net.COLORS.size()], pos, face_yaw)
	players_root.add_child(p)
	players[id] = p
	if id == multiplayer.get_unique_id():
		learning = not Net.automated() or OS.get_environment("PIVOT_SKILLS") != ""
		tell_good()


func _despawn(id: int) -> void:
	if players.has(id):
		players[id].queue_free()
		players.erase(id)


@rpc("authority", "reliable")
func _s_spawn_player(id: int, pname: String, color_idx: int, pos: Vector3, face_yaw: float) -> void:
	_spawn_player(id, pname, color_idx, pos, face_yaw)


@rpc("authority", "reliable")
func _s_despawn(id: int) -> void:
	_despawn(id)


func local_player():
	return players.get(multiplayer.get_unique_id())


func item_by_id(id: int):
	if id >= 0 and id < items.size():
		return items[id]
	return null


# ---------------------------------------------------------------- client -> host

## Called by the local player every physics frame.
func send_player_state(p) -> void:
	if multiplayer.is_server():
		return
	_c_state.rpc_id(1, p.global_position, p.yaw, p.pitch, p.grab_item, p.grab_local, p.grab_target, p.stunned)


@rpc("any_peer", "unreliable_ordered")
func _c_state(pos: Vector3, y: float, pt: float, gi: int, gl: Vector3, gt: Vector3, st: bool) -> void:
	var id := multiplayer.get_remote_sender_id()
	if not players.has(id):
		return
	var p = players[id]
	p.net_pos = pos
	p.net_yaw = y
	p.pitch = pt
	p.grab_item = gi
	p.grab_local = gl
	p.grab_target = gt
	p.stunned = st


# ---------------------------------------------------------------- the truck

## Local player pressed E: get in / out of the truck, or flip it back over.
func request_interact() -> void:
	if multiplayer.is_server():
		_do_interact(multiplayer.get_unique_id())
	else:
		_c_interact.rpc_id(1)


@rpc("any_peer", "reliable")
func _c_interact() -> void:
	_do_interact(multiplayer.get_remote_sender_id())


func _do_interact(id: int) -> void:
	if not players.has(id) or truck == null:
		return
	var p = players[id]
	var cur = vehicle_of(id)
	if cur != null and cur.kind == "ride":
		leave_ride(id)
		return
	if cur != null:
		var seat: int = cur.seat_of(id)
		if not cur.can_exit():
			# (not at 2,000 feet, you don't)
			dispatch("no_exit", 8.0)
			return
		# get out next to the door (or on top if it's lying on its side)
		cur.seats[seat] = 0
		if seat == 0:
			cur.throttle = 0.0
			cur.steer_input = 0.0
			cur.handbrake = false
		var out: Vector3 = exit_spot(seat, cur)
		_event_all("seat", [id, -1, vehicles.find(cur)])
		_event_to(id, "teleport", [out, p.yaw])
		_event_all("sfx", ["door", out, -6.0, 1.0, 0.0])
		return
	var pos: Vector3 = p.global_position
	for v in vehicles:
		if v != null and v.flipped and not v.burnt and pos.distance_to(v.global_position) < 6.0:
			v.unflip()
			if v == truck and not free_roam:
				dispatch("flipped_back")
				client_says("client_flip")
			return
	for v in vehicles:
		if v != null and not v.burnt and v.ladder(pos) < 3.0:
			_event_to(id, "teleport", [v.door_position(0) + Vector3(0, 0.4, 0), p.yaw])     # (up the rope ladder)
			_event_all("sfx", ["land", v.door_position(0), -6.0, 1.1, 0.0])
			return
	# the nearest free seat by a door
	var best = null
	var best_i := -1
	var best_d := 2.6
	for v in vehicles:
		if v == null or v.burnt or not v.is_upright():
			continue
		var law: bool = v.seats.has(PoliceScript.ABOARD)
		for i in v.seats.size():
			if int(v.seats[i]) != (PoliceScript.ABOARD if law else 0):
				continue
			var d: float = v.door_distance(i, pos)
			if d < best_d:
				best_d = d
				best = v
				best_i = i
	if best != null and best.seats[best_i] == PoliceScript.ABOARD:
		# there's an officer in it. Was.
		if best.linear_velocity.length() > 6.0:
			return
		p.release(false)
		police.pull_out(id, vehicles.find(best))
		best.seats[0] = id
		_event_all("seat", [id, 0, vehicles.find(best)])
		_event_all("sfx", ["door", best.door_position(best_i), -4.0, 1.0, 0.0])
		return
	if best == null and anchors.has("trains"):
		var h: int = anchors["trains"].handle_near(pos)
		if h >= 0:
			anchors["trains"].pull(h, id)
			return
	if best == null and anchors.has("park"):
		var s = ride_near(pos)
		if s != null:
			p.release(false)
			_event_all("seat", [id, s.place, _index_of(s)])
			_event_all("sfx", ["clink", s.door_position(1), -6.0, 0.8, 0.0])
			return
	if best != null:
		p.release(false)
		if best_i == 0 and police.has(vehicles.find(best)):
			police.crime(id, "cop_car", pos)        # (they'd only got out for a moment)
		best.seats[best_i] = id
		_event_all("seat", [id, best_i, vehicles.find(best)])
		_event_all("sfx", ["door", best.door_position(best_i), -6.0, 1.0, 0.0])
		if free_roam and best != truck and best.kind in ["ship", "train", "plane"]:
			dispatch("fr_vehicle", 300.0, false, {"ship": 0, "plane": 1, "train": 2}[best.kind])
		return
	# free roam: anything with wheels nearby is fair game
	if free_roam:
		var c := steal_candidate(pos)
		if not c.is_empty():
			_hijack(id, c)


## The vehicle peer `id` is sitting in (null: on foot).
func vehicle_of(id: int):
	for v in vehicles:
		if v != null and v.seats.has(id):
			return v
	return riding.get(id)


## The nearest free seat of a ride, or of a train to the islands.
func ride_near(pos: Vector3) -> Node3D:
	var s = anchors["trains"].seat_near(pos) if anchors.has("trains") else null
	return s if s != null else anchors["park"].seat_near(pos)


## (the seats of the rides count from here on)
const RIDES := 1000

func _vehicle_at(i: int):
	if i >= RIDES:
		if i >= RIDES + RailTraffic.FROM:
			var on: Array = anchors["trains"].seats if anchors.has("trains") else []
			var k := i - RIDES - RailTraffic.FROM
			return on[k] if k < on.size() else null
		var all: Array = anchors["park"].seats if anchors.has("park") else []
		return all[i - RIDES] if i - RIDES < all.size() else null
	return vehicles[i] if i >= 0 and i < vehicles.size() else null


func _index_of(v) -> int:
	return RIDES + int(v.number) if v.kind == "ride" else vehicles.find(v)


## Host: off a ride. Beside it while it stands; otherwise with whatever speed it's got.
func leave_ride(id: int, thrown := false) -> void:
	var s = riding.get(id)
	if s == null or not players.has(id):
		return
	var out: Vector3 = s.way_out()
	var v: Vector3 = Vector3.ZERO if s.open and not thrown else s.vel
	var face := wrapf(players[id].yaw + PlayerScript._yaw_of(s.global_basis), -PI, PI)
	_event_all("seat", [id, -1, _index_of(s)])
	_event_to(id, "teleport", [out, face])
	if v.length() > 1.5:
		_event_to(id, "bonk", [v, clampf(v.length() * 0.12, 0.6, 3.0)])
		parts.hit(id, v, clampf(v.length() * 0.05, 0.0, 0.9))


## Where a mover lands getting out: on the ground by their own door; if that's blocked (a wall,
## a car parked alongside, a stack of boxes) a step along the cab, then the other door. A
## vehicle on its side: on top of it. The boat: by the wheelhouse door, on deck.
func exit_spot(seat: int, v = null) -> Vector3:
	if v == null:
		v = truck
	if not v.is_upright():
		return v.global_position + Vector3(0, maxf(v.hull_e.x, v.hull_e.y) * 2.0 + 0.4, 0)
	if v.kind == "boat":
		return _ashore(v)
	if v.kind == "ship" or (v.door_spots.size() < 2 and v.kind != "bike"):
		return v.door_position(seat) + Vector3(0, 0.3, 0)
	var own: Vector3 = v.door_spots[seat]
	var other := Vector3(-own.x, own.y, own.z)
	var cands: Array = [own, own + Vector3(0, 0, 0.9), own + Vector3(0, 0, -0.9), other, other + Vector3(0, 0, 0.9),
		own + Vector3(signf(own.x) * 0.8, 0, 0)]
	var space := get_world_3d().direct_space_state
	var skip: Array[RID] = [v.get_rid(), v._proxy.get_rid()]
	var cap := CapsuleShape3D.new()
	cap.radius = 0.34
	cap.height = 1.45
	var q := PhysicsShapeQueryParameters3D.new()
	q.shape = cap
	q.collision_mask = 1 | 4
	q.exclude = skip
	for lc in cands:
		var c: Vector3 = v.global_transform * (lc as Vector3)
		# the ground there (a kerb, a slope): stand on it, not in it
		var rq := PhysicsRayQueryParameters3D.create(c + Vector3(0, 1.6, 0), c - Vector3(0, 1.6, 0), 1)
		rq.exclude = skip
		var hit := space.intersect_ray(rq)
		var feet := c
		if not hit.is_empty() and not (hit["collider"] is RigidBody3D):
			feet = hit["position"]
		q.transform = Transform3D(Basis(), feet + Vector3(0, 0.14 + cap.height * 0.5, 0))
		if space.intersect_shape(q, 1).is_empty():
			return feet + Vector3(0, 0.08, 0)
	return v.door_position(seat) + Vector3(0, 0.3, 0)


## Out of a small boat: onto the quay, the jetty or the beach it lies at (or into water one can stand in), whatever's
## nearest. Out at sea: one stands up in it.
func _ashore(v) -> Vector3:
	var space := get_world_3d().direct_space_state
	var skip: Array[RID] = [v.get_rid(), v._proxy.get_rid()]
	var cap := CapsuleShape3D.new()
	cap.radius = 0.32
	cap.height = 1.45
	var q := PhysicsShapeQueryParameters3D.new()
	q.shape = cap
	q.collision_mask = 1 | 4
	q.exclude = skip
	var best := Vector3.INF
	var best_d := 99.0
	for ring: float in [0.45, 1.0, 1.7, 2.5]:
		for i in 16:
			var a := TAU * i / 16.0
			var l := Vector3(sin(a) * (v.hull_e.x + ring), 0, cos(a) * (v.hull_e.z + ring))
			var c: Vector3 = v.global_transform * l
			var rq := PhysicsRayQueryParameters3D.create(Vector3(c.x, SEA_Y + 3.3, c.z), Vector3(c.x, SEA_Y - 0.8, c.z), 1)
			rq.exclude = skip
			var hit := space.intersect_ray(rq)
			if hit.is_empty() or hit["collider"] is RigidBody3D or (hit["normal"] as Vector3).y < 0.75:
				continue
			var p: Vector3 = hit["position"]
			var d := ring + 2.0 * maxf(0.0, SEA_Y + 0.1 - p.y)
			if d >= best_d:
				continue
			q.transform = Transform3D(Basis(), p + Vector3(0, 0.14 + cap.height * 0.5, 0))
			if space.intersect_shape(q, 1).is_empty():
				best = p
				best_d = d
	return best + Vector3(0, 0.08, 0) if best != Vector3.INF else v.global_transform * (v.spec["deck"] as Vector3) + Vector3(0, 0.25, 0)


# ---------------------------------------------------------------- free roam: the whole fleet, and taking cars

## Free roam: the boat at the port, the train at the platform and the plane on the apron are
## all there to take out too (every peer builds them, in this order).
func _free_roam_fleet(host: bool) -> void:
	var tr: Dictionary = anchors.get("transport", {})
	for k in ["ship", "train", "plane"]:
		var hub: String = {"ship": "port", "train": "station", "plane": "airport"}[k]
		if not tr.has(hub):
			continue
		var dock: Dictionary = tr[hub]
		var v
		match k:
			"ship":
				v = ShipScript.new()
			"train":
				v = TrainScript.new()
				v.x_min = dock["x_min"]
				v.x_max = dock["x_max"]
				v.side = 1.0 if (Basis(Vector3.UP, float(dock["yaw"])) * Vector3.RIGHT).dot(dock["away"]) > 0.0 else -1.0
			"plane":
				v = PlaneScript.new()
		v.setup(self, host)
		level_root.add_child(v)
		v.place(dock["pos"], dock["yaw"])
		v.home = v.global_transform
		v.headlights(hour != "day")
		vehicles.append(v)


var _parked_near: Array = []
var _parked_at := Vector3.INF
var _parked_t := -99.0

## Free roam: the car (or bicycle) a mover standing at `pos` could take; {} if there's none.
func steal_candidate(pos: Vector3) -> Dictionary:
	var best := {}
	var best_d := 1.3
	var tr = anchors.get("traffic")
	if tr != null:
		var r: Array = tr.car_near(pos, best_d)
		var car = r[0]
		if car != null:
			best_d = r[1]
			best = {"type": "traffic", "key": car.id, "kind": car.kind, "color": car.color, "xform": (car.body as Node3D).global_transform}
	if anchors.has("air"):
		var r: Array = anchors["air"].near_one(pos, best_d)
		if r[0] != null:
			best_d = r[1]
			best = {"type": "air", "key": r[0].id, "kind": r[0].kind, "color": r[0].col if r[0].col != null else Color.WHITE, "xform": r[0].body.global_transform}
	# (there are a thousand of them: those round about are picked out every two seconds, or some steps further on)
	if absf(time - _parked_t) > 2.0 or pos.distance_squared_to(_parked_at) > 144.0:
		_parked_t = time
		_parked_at = pos
		_parked_near = get_tree().get_nodes_in_group("parked_cars").filter(func(q: Node3D) -> bool: return q.global_position.distance_squared_to(pos) < 2025.0)
	for b in _parked_near:
		if not is_instance_valid(b) or not b.is_in_group("parked_cars"):
			continue
		var bp: Vector3 = (b as Node3D).global_position
		var air: bool = b.kind.begins_with("air_")
		if bp.distance_squared_to(pos) > (400.0 if air else 49.0) or not b.has_meta("base") or b.global_basis.y.y < 0.6 or b.burnt:
			continue
		if air:
			var q: Vector3 = (b as Node3D).global_transform.affine_inverse() * pos
			var da := Planes.away(b.kind, q)
			if da < best_d and absf(q.y) < 2.5:
				best_d = da
				best = {"type": "parked", "key": b.get_meta("base"), "kind": b.kind, "color": b.get_meta("color", Color.WHITE), "xform": (b as Node3D).global_transform}
			continue
		var spec: Dictionary = Cars.KINDS.get(b.kind, Cars.KINDS["car"])
		var l: Vector3 = (b as Node3D).global_transform.affine_inverse() * pos
		var d := Vector2(maxf(0.0, absf(l.x) - float(spec["w"]) * 0.5), maxf(0.0, absf(l.z) - float(spec["l"]) * 0.5)).length()
		if d < best_d and absf(l.y) < 2.5:
			best_d = d
			best = {"type": "parked", "key": b.get_meta("base"), "kind": b.kind, "color": b.get_meta("color", Color.WHITE), "xform": (b as Node3D).global_transform}
	for b in get_tree().get_nodes_in_group("bicycles"):
		var bp: Vector3 = (b as Node3D).global_position
		var d := Vector2(bp.x - pos.x, bp.z - pos.z).length() - 0.6
		if d < best_d and absf(bp.y - pos.y) < 2.0:
			best_d = d
			best = {"type": "bike", "key": b.get_meta("base"), "kind": "bicycle", "color": Color.WHITE, "xform": (b as Node3D).global_transform}
	var tied = anchors.get("boats")
	if tied != null:
		var r: Array = tied.near(pos, best_d + 0.5)
		if int(r[0]) >= 0:
			best = {"type": "boat", "key": r[0], "kind": tied.kind_of(r[0]), "color": Color.WHITE, "xform": tied.at(r[0])}
	return best


const MAX_TAKEN := 10

## Host: mover `id` takes car `c` (see steal_candidate). Every peer swaps the street's car for a
## drivable one; the traffic car's driver gets out, loudly.
func _hijack(id: int, c: Dictionary) -> void:
	var p = players[id]
	var vi := vehicles.size()
	var col: Color = c["color"]
	var line: int = voice.pick("carjacked") if c["type"] in ["traffic", "air"] else -1
	var args := [vi, c["kind"], col.to_html(), c["xform"], c["type"], c["key"], line]
	_hijack_log.append(args)
	_event_all("hijack", args)
	var v = _vehicle_at(vi)
	if v == null:
		return
	p.release(false)
	v.seats[0] = id
	_event_all("seat", [id, 0, vi])
	if c["type"] == "bike":
		_event_all("sfx", ["ding", v.global_position + Vector3(0, 1.0, 0), -8.0, 1.5, 0.0])
		dispatch("fr_bike", 120.0)
	elif c["type"] == "boat":
		_event_all("splash", [v.global_position + Vector3(0, 0.3, 0), 0.5])
		dispatch("fr_boat", 90.0)
	else:
		_event_all("sfx", ["door", v.door_position(0), -6.0, 1.0, 0.0])
		if Planes.has(c["kind"]):
			dispatch("fr_air", 90.0)
		else:
			dispatch("fr_stole", 60.0)
	stats["taken"] = int(stats.get("taken", 0)) + 1
	_tidy_fleet()
	var law: bool = c["kind"] in ["car_police", "air_heli_police"]
	if c["type"] != "boat":        # (those are for whoever fancies one)
		police.crime(id, "cop_car" if law else {"traffic": "jack", "air": "air", "bike": "bike"}.get(c["type"], "steal"), v.global_position)
	if law and c["type"] == "traffic":
		# (whoever was in it is on the pavement now. Not for long.)
		var crew: Array = Traffic.crew_of(int(c["key"]), c["kind"])
		for i in crew.size():
			police.floored(1000000 + int(c["key"]) * 16 + i, id)


## Every peer: was it the local player who took it? (the host seats them right after)
func _hijacker_is_me(a: Array) -> bool:
	var me = local_player()
	if me == null:
		return false
	var xf: Transform3D = a[3]
	return (me as Node3D).global_position.distance_to(xf.origin) < 9.0


## Every peer: make the taken car (args from _hijack) and take the street's one away.
func _make_stolen(a: Array) -> void:
	var vi: int = a[0]
	while vehicles.size() <= vi:
		vehicles.append(null)
	if vehicles[vi] != null:
		return
	var xf: Transform3D = a[3]
	var src: String = a[4]
	var gone: Array[RID] = []   # (the street's one is freed at the end of the frame: not in the way till then)
	var looks: Node3D = null    # (it's still the same car, dents and all)
	var hurt := 0.0
	match src:
		"traffic", "police":
			var tr = anchors.get("traffic")
			if tr != null and int(a[5]) >= 0:
				looks = tr.take_car(int(a[5]))
		"air":
			if anchors.has("air"):
				looks = anchors["air"].take(int(a[5]))
		"boat":
			if anchors.get("boats") != null:
				anchors["boats"].taken(int(a[5]))
		"parked", "bike", "fair":
			var group := "bicycles" if src == "bike" else "parked_cars"
			for b in get_tree().get_nodes_in_group(group):
				if (b.get_meta("base", Vector3.INF) as Vector3).distance_to(a[5]) < 0.3:
					b.remove_from_group(group)
					gone.append((b as CollisionObject3D).get_rid())
					# (it's still there for a step or two: the new one mustn't be squeezed out of it)
					b.collision_layer = 0
					b.collision_mask = 0
					if src != "bike":
						looks = b.model
						hurt = b.damage
						b.remove_child(looks)
					Tiles.let_go(b)
					b.queue_free()
					break
	var air := Planes.has(String(a[1]))
	var v = PlaneScript.new() if air else BoatScript.new() if src == "boat" else MACHINES[String(a[1])].new() if MACHINES.has(String(a[1])) else CarVehicle.new()
	v.hurt = hurt
	if src == "boat":
		v.no = int(a[5])
	v.configure(String(a[1]), Color(String(a[2])), looks)
	v.setup(self, multiplayer.is_server())
	level_root.add_child(v)
	if a.size() > 7 and a[7] is Dictionary and not (a[7] as Dictionary).is_empty():
		Tuning.put_on(v, a[7])
	var f := -xf.basis.z
	f.y = 0.0
	var yaw := atan2(-f.x, -f.z) if f.length() > 0.01 else 0.0
	# parked nose-in against a wall (a bike in a rack): it comes out facing the open side
	if not src in ["traffic", "police", "garage", "boat"] and not air and _nose_blocked(v, xf.origin, yaw, gone) and not _nose_blocked(v, xf.origin, yaw + PI, gone):
		yaw += PI
	v.place(xf.origin + Vector3(0, 0.06, 0), yaw)
	v.home = v.global_transform
	v.headlights(hour != "day" and src != "garage")
	vehicles[vi] = v
	if String(a[1]) == "dodgem" and anchors.get("dodgems") != null:
		anchors["dodgems"].taken(vi, a[5])
	if src == "garage":
		garage.kept(vi, int(a[5]))
	if src == "police" and v.kind == "car":
		v.lend()
	if src in ["traffic", "air"]:
		_flee(int(a[5]), String(a[1]), xf, int(a[6]) if a.size() > 6 else 0)


## Would a vehicle of v's size at `pos` facing `yaw` have something solid right in front of it?
func _nose_blocked(v, pos: Vector3, yaw: float, skip: Array[RID]) -> bool:
	var he: Vector3 = v.hull_e
	var box := BoxShape3D.new()
	box.size = Vector3(he.x * 2.0 - 0.1, maxf(0.3, he.y * 2.0 - 0.5), 0.9)
	var q := PhysicsShapeQueryParameters3D.new()
	q.shape = box
	q.collision_mask = 1
	q.exclude = skip
	var b := Basis(Vector3.UP, yaw)
	q.transform = Transform3D(b, pos + b * Vector3(0, he.y + 0.25, v.hull_c.z - he.z - 0.25))
	return not get_world_3d().direct_space_state.intersect_shape(q, 1).is_empty()


## Whoever was in the traffic car: dragged out onto the road by the collar. They get up, shake a
## fist and run for it.
func _flee(id: int, kind: String, xf: Transform3D, line: int) -> void:
	var ppl = anchors.get("people")
	if ppl == null:
		return
	var air := Planes.has(kind)
	var crew: Array = Traffic.crew_of(id, kind) if not air else anchors["air"].crew_of(id)
	var out: Array = anchors["traffic"].were_out(id) if not air and anchors.has("traffic") else []
	for i in crew.size():
		if out.has(i):
			continue         # (they weren't in it)
		var spot: Vector3 = Cars.door(kind, Traffic.seat_of(crew, i)) if not air else Planes.door(kind, i)
		var side := signf(spot.x)
		var b := xf.basis.orthonormalized()
		# (one after another out of the same door of a bus)
		var at := xf.origin + b * (spot + Vector3(side * 0.9 * (maxi(i, 1) - 1), 0.30, 0.1))
		var by = null
		for p in players.values():
			if by == null or p.global_position.distance_to(at) < by.global_position.distance_to(at):
				by = p
		ppl.throw_out((1000000 if not air else 1200000) + id * 16 + i, crew[i][0], crew[i][1], Transform3D(b, at), b * Vector3(side * 3.0, 1.9, 0.6), "carjacked" if i == 0 else "", line, by)


## Host: too many taken cars lying about: the oldest ones nobody is near go back to their owners.
func _tidy_fleet() -> void:
	var taken: Array = []
	for a in _hijack_log:
		var theirs = _vehicle_at(int(a[0]))
		if theirs != null and theirs.bay < 0:
			taken.append(int(a[0]))
	var extra := taken.size() - MAX_TAKEN
	for i in taken:
		if extra <= 0:
			break
		var v = vehicles[i]
		if v.seats.any(func(x): return int(x) != 0) or police.has(i):
			continue
		var near := false
		for pid in players:
			if (players[pid] as Node3D).global_position.distance_to(v.global_position) < 40.0:
				near = true
		if near:
			continue
		_event_all("unhijack", [i])
		forget_taken(i)
		extra -= 1


## Host: vehicle `i` isn't anybody's any more (whoever joins later needn't hear about it).
func forget_taken(i: int) -> void:
	_hijack_log = _hijack_log.filter(func(a): return int(a[0]) != i)


## How good mover `id` is at `what`, 0..1.
func skill(id: int, what: String) -> float:
	var g: Dictionary = good.get(id, {})
	return float(g.get(what, 0.0))


## This machine's own mover tells the host how good they are (when they come in, and when they've got better).
func tell_good() -> void:
	var g := Skills.good() if learning else {}
	good[multiplayer.get_unique_id()] = g
	if not multiplayer.is_server():
		_c_good.rpc_id(1, g)


@rpc("any_peer", "reliable")
func _c_good(g: Dictionary) -> void:
	if not multiplayer.is_server():
		return
	var kept := {}
	for k: String in Skills.ALL:
		if g.get(k) is float or g.get(k) is int:
			kept[k] = clampf(float(g[k]), 0.0, 1.0)
	good[multiplayer.get_remote_sender_id()] = kept


## Once a second: has anybody (well: the one at this machine) got better at something?
func _learnt(delta: float) -> void:
	_lesson += delta
	if _lesson < 1.0 or not learning:
		return
	_lesson = 0.0
	for e: Array in Skills.count():
		voice.note(Skills.said(e[0], e[1]), 5.0)
		if int(e[1]) >= Skills.MOST:
			Achievements.unlock("overqualified")
		sfx.play("ding", -4.0, 0.9)
		tell_good()


## The driver sends steering input every frame.
func send_drive(throttle: float, steer: float, handbrake: bool, lift := 0.0, rudder := 0.0) -> void:
	if multiplayer.is_server():
		_apply_drive(multiplayer.get_unique_id(), throttle, steer, handbrake, lift, rudder)
	else:
		_c_drive.rpc_id(1, throttle, steer, handbrake, lift, rudder)


@rpc("any_peer", "unreliable_ordered")
func _c_drive(throttle: float, steer: float, handbrake: bool, lift: float, rudder: float) -> void:
	_apply_drive(multiplayer.get_remote_sender_id(), throttle, steer, handbrake, lift, rudder)


func _apply_drive(id: int, throttle: float, steer: float, handbrake: bool, lift: float, rudder: float) -> void:
	var v = vehicle_of(id)
	if v == null or v.driver() != id:
		return
	v.throttle = clampf(throttle, -1.0, 1.0)
	v.steer_input = clampf(steer, -1.0, 1.0)
	v.handbrake = handbrake
	if v.kind == "plane":
		v.lift_input = clampf(lift, -1.0, 1.0)
		v.yaw_input = clampf(rudder, -1.0, 1.0)
	else:
		v.gas = lift > 0.5      # (the nitro)


## Somebody at the levers of something that works (machine.gd): what they look at, which way that faces, and their
## buttons (1: have at it, 2: take hold of it, or let go).
func send_dig(at: Vector3, up: Vector3, keys: int) -> void:
	if multiplayer.is_server():
		_apply_dig(multiplayer.get_unique_id(), at, up, keys)
	else:
		_c_dig.rpc_id(1, at, up, keys)


@rpc("any_peer", "unreliable_ordered")
func _c_dig(at: Vector3, up: Vector3, keys: int) -> void:
	_apply_dig(multiplayer.get_remote_sender_id(), at, up, keys)


func _apply_dig(id: int, at: Vector3, up: Vector3, keys: int) -> void:
	var v = vehicle_of(id)
	if v != null and v.driver() == id and v.get("works") == true and at.is_finite() and up.is_finite():
		v.levers(at, up, keys)


## C: over to the other seat (from the passenger's to the wheel and back), if nobody's in it.
func request_seat() -> void:
	if multiplayer.is_server():
		_do_seat(multiplayer.get_unique_id())
	else:
		_c_seat.rpc_id(1)


@rpc("any_peer", "reliable")
func _c_seat() -> void:
	_do_seat(multiplayer.get_remote_sender_id())


func _do_seat(id: int) -> void:
	var v = vehicle_of(id)
	if v == null or v.seats.size() < 2 or v.kind == "ride":
		return
	var cur: int = v.seat_of(id)
	var n: int = v.seats.size()
	# round the car seat by seat; in a bus it's to the wheel and back
	var next: Array = range(cur + 1, n) + range(0, cur)
	if n > 5 and cur > 0:
		next = [0] + next
	for to: int in next:
		if int(v.seats[to]) != 0:
			continue
		v.seats[cur] = 0
		v.seats[to] = id
		if cur == 0:
			v.throttle = 0.0
			v.steer_input = 0.0
			v.handbrake = false
		var vi := vehicles.find(v)
		_event_all("seat", [id, to, vi])
		_event_all("sfx", ["grab", v.global_position + Vector3(0, 1.5, 0), -8.0, 0.8, 0.0])
		return
	_event_to(id, "center", ["That seat's taken", 2.0])


## A punch: `what` is who or what was in the way ("player", "ped", "karen", "item", "glass" or
## "": thin air), `key` which one.
func request_punch(what: String, key, dir: Vector3) -> void:
	if multiplayer.is_server():
		_do_punch(multiplayer.get_unique_id(), what, key, dir)
	else:
		_c_punch.rpc_id(1, what, key, dir)


@rpc("any_peer", "reliable")
func _c_punch(what: String, key, dir: Vector3) -> void:
	_do_punch(multiplayer.get_remote_sender_id(), what, key, dir)


func _do_punch(id: int, what: String, key, dir: Vector3) -> void:
	var p = players.get(id)
	if p == null or p.seat >= 0 or not dir.is_finite():
		return
	dir = dir.normalized()
	_event_all("punch", [id, what, key, dir])
	match what:
		"ped":
			police.punched(id, int(key), p.global_position)
		"player":
			var to = players.get(int(key))
			if to != null and to.global_position.distance_to(p.global_position) < 3.0:
				_event_to(int(key), "bonk", [Vector3(dir.x, 0, dir.z) * 3.4, 0.7])
		"karen":
			if karen != null and not karen.gone and karen.global_position.distance_to(p.global_position) < 3.0:
				karen.apply_central_impulse(Vector3(dir.x, 0.25, dir.z) * karen.mass * 3.0)
				karen.on_shouted()
				rage = minf(100.0, rage + 6.0)
		"item":
			var it = item_by_id(int(key))
			if it != null and it.global_position.distance_to(p.global_position) < 4.0:
				it.sleeping = false
				it.apply_impulse(dir * minf(it.mass, 20.0) * 2.6)
		"glass":
			if key is Array and key.size() == 2:
				break_glass(int(key[0]), int(key[1]), dir * 5.0)
				police.crime(id, "glass", p.global_position)


func request_honk() -> void:
	if multiplayer.is_server():
		_do_honk(multiplayer.get_unique_id())
	else:
		_c_honk.rpc_id(1)


@rpc("any_peer", "reliable")
func _c_honk() -> void:
	_do_honk(multiplayer.get_remote_sender_id())


func _do_honk(id: int) -> void:
	var v = vehicle_of(id)
	if v == null:
		return
	if v.kind == "bike":
		_event_all("sfx", ["ding", v.global_position + Vector3(0, 1.0, 0), -4.0, 1.5, 0.0])
		return
	if v.kind == "plane":
		return        # (planes don't honk)
	if v.kind == "car" and v.has_siren():
		_event_all("siren", [vehicles.find(v), v.siren == null])
		return
	if v.kind == "ride" and v.ride != "train":
		return
	var big: bool = v.kind != "truck" and v.kind != "car"  # a ship's horn (a train's, a plane's) carries further
	_event_all("sfx", [v.horn_sound, v.global_position + Vector3(0, 1.0, 0), 7.0 if big else 4.0, v.horn_pitch, 0.0])
	if karen != null and not karen.gone and v.global_position.distance_to(karen.global_position) < 15.0:
		npc_say(karen, "karen_horn")


## Host: a vehicle's full of water and on its way down: whoever's still in it is let out by the door, into the water
## beside it. (Nobody is moved anywhere else: they swim.)
func float_out(v) -> void:
	var vi: int = vehicles.find(v)
	for k in v.seats.size():
		var id: int = v.seats[k]
		if id <= 0 or not players.has(id):
			continue
		var out: Vector3 = exit_spot(k, v)
		v.seats[k] = 0
		_event_all("seat", [id, -1, vi])
		_event_to(id, "teleport", [out, players[id].yaw])
		_event_all("sfx", ["door", out, -8.0, 0.6, 0.0])
	v.throttle = 0.0
	v.steer_input = 0.0


## Host: a vehicle's gone down in the sea. That counts, but it lies there for now.
func on_vehicle_sinking(v) -> void:
	if free_roam:
		dispatch("sinking", 40.0)
		return
	stats["crashes"] += 1
	stats["sunk"] += 1
	rage = minf(100.0, rage + 8.0)
	dispatch("sinking", 0.0, true)
	client_says("client_tip")


## Host: it's been lying down there for a while and nobody's near it: the tow boat fishes it out, and it's back where it
## left the road (`to`), or where it came from. Whatever was strapped down comes too. People don't: they'd swum for it.
func on_vehicle_sunk(v, to := Transform3D.IDENTITY) -> void:
	float_out(v)
	_event_all("splash", [Vector3(v.global_position.x, SEA_Y, v.global_position.z), 1.6])
	if to == Transform3D.IDENTITY:
		to = v.home
	var hf: Vector3 = -to.basis.z
	v.place(to.origin, atan2(-hf.x, -hf.z))
	dispatch("sunk", 20.0, not free_roam)


## The local mover `me`, a long way out at sea, has whistled for the coastguard: they're dropped off at their vehicle if
## that's on dry land (on a job), or else on the nearest shore.
func lift_ashore(me) -> void:
	if hud.dipped():
		return
	sfx.play("whistle", -4.0)
	var to := Vector3.INF
	if not free_roam and truck != null and is_instance_valid(truck) and truck.global_position.y > -0.6 and truck.kind != "train":
		to = exit_spot(0, truck)
	if to == Vector3.INF:
		to = me._shore(Vector3.INF)
	if to == Vector3.INF:
		to = anchors["spawns"][0]
	hud.dip("THE COASTGUARD GIVES YOU A LIFT", func() -> void:
		if not is_instance_valid(me) or me.vehicle != null:
			return
		me.swim.leave()
		me.global_position = to + Vector3(0, 0.1, 0)
		me.velocity = Vector3.ZERO
		me.reset_physics_interpolation())


## Host: somebody (or something big) fell in the sea.
func on_splash(pos: Vector3, strength: float) -> void:
	_event_all("splash", [pos, strength])


## Somebody's hit the pad of high striker `k`, or jumped on it.
func request_strike(k: int, f: float, how: String) -> void:
	if multiplayer.is_server():
		strike(k, f, multiplayer.get_unique_id(), how)
	else:
		_c_strike.rpc_id(1, k, f, how)


@rpc("any_peer", "reliable")
func _c_strike(k: int, f: float, how: String) -> void:
	strike(k, f, multiplayer.get_remote_sender_id(), how)


## Host: how high the puck goes (1: up to the bell).
func strike(k: int, f: float, who: int, how: String) -> void:
	if anchors.get("strikers") != null and is_finite(f):
		_event_all("strike", [k, clampf(f, 0.0, 1.35), who, how])


## A mover's landed in the lido, from high up: that's for the jury.
func request_dive(pos: Vector3, fast: float, turns: float, with_something: bool) -> void:
	if multiplayer.is_server():
		_do_dive(multiplayer.get_unique_id(), pos, fast, turns, with_something)
	else:
		_c_dive.rpc_id(1, pos, fast, turns, with_something)


@rpc("any_peer", "reliable")
func _c_dive(pos: Vector3, fast: float, turns: float, with_something: bool) -> void:
	_do_dive(multiplayer.get_remote_sender_id(), pos, fast, turns, with_something)


func _do_dive(id: int, pos: Vector3, fast: float, turns: float, with_something: bool) -> void:
	if anchors.get("lido") == null:
		return
	var rng := RandomNumberGenerator.new()
	rng.randomize()
	var m: Array = anchors["lido"].marks(fast, turns, with_something, rng)
	_event_all("splash", [Vector3(pos.x, anchors["lido"].WATER, pos.z), clampf(fast / 8.0, 0.4, 2.0)])
	_event_all("dive", [pos, m[0], m[1], m[2], id])


## Something about rod `k` on Barnacle Row (fishing.gd): it's been cast, something's biting...
func request_fish(k: int, what: String, arg) -> void:
	if multiplayer.is_server():
		_do_fish(k, multiplayer.get_unique_id(), what, arg)
	else:
		_c_fish.rpc_id(1, k, what, arg)


@rpc("any_peer", "reliable")
func _c_fish(k: int, what: String, arg) -> void:
	_do_fish(k, multiplayer.get_remote_sender_id(), what, arg)


func _do_fish(k: int, id: int, what: String, arg) -> void:
	if anchors.get("fishing") != null:
		anchors["fishing"].asked(k, id, what, arg)


## The foghorn's lever (headland.gd).
func request_horn() -> void:
	if multiplayer.is_server():
		_do_horn(multiplayer.get_unique_id())
	else:
		_c_horn.rpc_id(1)


@rpc("any_peer", "reliable")
func _c_horn() -> void:
	_do_horn(multiplayer.get_remote_sender_id())


func _do_horn(id: int) -> void:
	if anchors.get("headland") != null:
		anchors["headland"].asked(id)


## The shovel goes in at one of the X marks (treasure.gd).
func request_spade(k: int) -> void:
	if multiplayer.is_server():
		_do_spade(k, multiplayer.get_unique_id())
	else:
		_c_spade.rpc_id(1, k)


@rpc("any_peer", "reliable")
func _c_spade(k: int) -> void:
	_do_spade(k, multiplayer.get_remote_sender_id())


func _do_spade(k: int, id: int) -> void:
	if anchors.get("treasure") != null:
		anchors["treasure"].asked(id, k)


## A race's start box: somebody honked in it, or has got to the end (races.gd).
func request_race(what: String, k: int, secs: float) -> void:
	if multiplayer.is_server():
		_do_race(what, k, secs, multiplayer.get_unique_id())
	else:
		_c_race.rpc_id(1, what, k, secs)


@rpc("any_peer", "reliable")
func _c_race(what: String, k: int, secs: float) -> void:
	_do_race(what, k, secs, multiplayer.get_remote_sender_id())


func _do_race(what: String, k: int, secs: float, id: int) -> void:
	if anchors.get("races") != null:
		anchors["races"].asked(id, what, k, secs)


## A word with somebody who wants a favour (favours.gd).
func request_favour(k: int) -> void:
	if multiplayer.is_server():
		_do_favour(k, multiplayer.get_unique_id())
	else:
		_c_favour.rpc_id(1, k)


@rpc("any_peer", "reliable")
func _c_favour(k: int) -> void:
	_do_favour(k, multiplayer.get_remote_sender_id())


func _do_favour(k: int, id: int) -> void:
	if anchors.get("favours") != null:
		anchors["favours"].asked(id, k)


## The army's leftovers (guns.gd): taken, fired, put away.
func request_gun(what: Array) -> void:
	if multiplayer.is_server():
		_do_gun(what, multiplayer.get_unique_id())
	else:
		_c_gun.rpc_id(1, what)


@rpc("any_peer", "reliable")
func _c_gun(what: Array) -> void:
	_do_gun(what, multiplayer.get_remote_sender_id())


## Arms, legs and heads (parts.gd): put back on, or lost in a fall.
func request_part(what: Array) -> void:
	if multiplayer.is_server():
		parts.asked(multiplayer.get_unique_id(), what)
	else:
		_c_part.rpc_id(1, what)


@rpc("any_peer", "reliable")
func _c_part(what: Array) -> void:
	if parts != null:
		parts.asked(multiplayer.get_remote_sender_id(), what)


func _do_gun(what: Array, id: int) -> void:
	if anchors.get("guns") != null:
		anchors["guns"].asked(id, what)


## The bell at the resort's reception (resort.gd).
func request_bell() -> void:
	if multiplayer.is_server():
		_do_bell()
	else:
		_c_bell.rpc_id(1)


@rpc("any_peer", "reliable")
func _c_bell() -> void:
	_do_bell()


func _do_bell() -> void:
	if anchors.get("resort") != null and time - _bell_t > 0.12:
		_bell_t = time
		_event_all("bell", [int(anchors["resort"].rung) + 1])


## A mover fell in the sea (each peer moves its own mover, so it says so).
func report_splash(pos: Vector3, fast := 5.0) -> void:
	if multiplayer.is_server():
		_mover_splash(pos, fast)
	else:
		_c_splash.rpc_id(1, pos, fast)


@rpc("any_peer", "reliable")
func _c_splash(pos: Vector3, fast: float) -> void:
	_mover_splash(pos, fast)


## Everybody on foot and every vehicle on the move: what the buildings open for (shells.gd), as
## [where, how fast, is it somebody on foot].
func whereabouts() -> Array:
	var out: Array = []
	for p in players.values():
		if is_instance_valid(p) and p.vehicle == null:
			out.append([p.global_position, Vector3.ZERO, true])
	for v in vehicles:
		if v == null or not is_instance_valid(v):
			continue
		var vel: Vector3 = v.linear_velocity if v.is_host else v.seen_velocity
		if vel.length() > 0.8 or v.seats.any(func(id: int) -> bool: return id != 0):
			out.append([v.global_position, vel, false])
	for at: Vector3 in police.on_foot():
		out.append([at, Vector3.ZERO, true])
	return out


## Is there anybody, a vehicle or something to deliver in `r`, between those heights? (Then that building stays open.)
func anything_in(r: Rect2, lo := -INF, hi := INF) -> bool:
	for list in [players.values(), vehicles, items]:
		for n in list:
			if n != null and is_instance_valid(n) and r.has_point(Vector2(n.global_position.x, n.global_position.z)) \
					and n.global_position.y > lo and n.global_position.y < hi:
				return true
	return false


## Host: something went through a wall (shells.gd): everybody gets the same hole.
func wall_cut(i: int, k: int, poly: PackedVector2Array, vel: Vector3, seed: int, v = null, area: float = 0.0) -> void:
	_event_all("cut", [i, k, poly, vel, seed])
	if v == null or at_wheel(v) < 0:
		return
	if area > 0.8 and at_wheel(v) > 0:
		police.crime(at_wheel(v), "house", v.global_position)
	on_city_damage("walls")
	stats["crashes"] += 1
	if area > 0.8:
		if _crash_cd <= 0.0:
			_crash_cd = 4.0
			dispatch("house_hit")


## Host: a pane of a building breaks (something was thrown at it).
func break_glass(b: int, i: int, vel: Vector3) -> void:
	if shells == null or not shells.opened.has(b):
		return
	var fit: Dictionary = shells.opened[b].fits[i]
	if fit.has("smashed") or fit.has("lost"):
		return
	_event_all("glass", [b, i, vel])
	on_city_damage("windows")
	if b == int(anchors["walkup"].idx) and i in anchors["walkup"].FLAT and job.get("client", "") == "Mrs. Higgins" and _client_cd <= 0.0:
		_client_cd = 3.0
		rage = minf(99.0, rage + 5.0)
		client_says("higgins_hit")


var _voice_t := -99.0

## Every player: a wall came down. The noise of it, and what whoever's in there has to say.
func _wall_noise(i: int, k: int, poly: PackedVector2Array, vel: Vector3, seed: int) -> void:
	var sh = shells.opened.get(i)
	if sh == null or k >= sh.slabs.size():
		return
	var s = sh.slabs[k]
	var bx: Rect2 = s.box_of(poly)
	var c: Vector3 = s.at(bx.get_center(), -s.thick * 0.5)
	var big := clampf(bx.size.x * bx.size.y / 6.0, 0.15, 1.0)
	if s.hard > 0.5:
		sfx.play_at("crash", c, lerpf(-6.0, 7.0, big), randf_range(0.5, 0.65))
		sfx.play_at("crunch", c, lerpf(-6.0, 5.0, big), randf_range(0.4, 0.55))
	else:
		sfx.play_at("crunch", c, lerpf(-6.0, 2.0, big), randf_range(0.7, 0.9))
	sfx.play_at("rattle", c, lerpf(-10.0, 0.0, big), randf_range(0.55, 0.75))
	var me = local_player()
	if me != null:
		var near := clampf(1.0 - me.global_position.distance_to(c) / 30.0, 0.0, 1.0)
		_shake = maxf(_shake, 0.65 * near * big)
	get_tree().call_group("flocks", "scare_from", c)
	if anchors.get("people") != null and big > 0.2:
		anchors["people"].bricks(c, vel, bx.size.x * 0.5 + 0.4)
		anchors["people"].scare(c, 13.0, 5.0)
		if c.y > 6.0:
			anchors["people"].scare(Vector3(c.x, 0.0, c.z), 18.0, 6.0)     # (they've all seen it from down there)
	if k >= sh.outside or big < 0.35 or time - _voice_t < 5.0:
		return
	_voice_t = time
	var inside = null
	if anchors.has("people") and anchors["people"] != null:
		if sh.crowd != null:
			inside = anchors["people"].one_in(sh.crowd, c)
	var theme: String = sh.theme_at(c - s.n * 1.2)
	var who: Array = HOLE_PEOPLE.get(theme, ["ped_house", "Resident"])
	if inside != null:
		voice.at(inside.node, who[0], (seed >> 3) % maxi(1, voice.count(who[0])), who[1], Color("#FFE7BF"), true)
	else:
		say_at(c - s.n * 2.0 + Vector3(0, 0.2, 0), "ped_f" if seed % 2 == 0 else "ped_m", who[0], who[1], Color("#FFE7BF"), seed >> 3)
	if me != null and theme in SHOP_ROOMS:
		for v in vehicles:
			if v != null and is_instance_valid(v) and v.seats.size() > 0 and v.seats[0] == me.peer_id \
					and (v as Node3D).global_position.distance_to(c) < 12.0:
				Achievements.unlock("window_shopping")


func _mover_splash(pos: Vector3, fast: float) -> void:
	on_splash(pos, clampf(fast * 0.12, 0.4, 1.8))
	stats["swims"] += 1
	dispatch("splash", 25.0)


## Host: a vehicle hit something hard. `pre`: its velocity just before, `dvec`: how much
## that changed, `obj`/`at`: what it hit and where (when the physics could tell).
func on_truck_crash(dv: float, pre: Vector3 = Vector3.ZERO, dvec: Vector3 = Vector3.ZERO, obj: Object = null, at: Vector3 = Vector3.INF, v = null) -> void:
	if v == null:
		v = truck
	if v.kind in ["plane", "boat"] and v.smash_up(dv, dvec, at):
		return
	if v.rubber and dv < 16.0:
		on_bounced(at if at != Vector3.INF else v.global_position + Vector3(0, 0.2, 0), dv * 0.55)
		return
	if v.driver() >= 0:
		stats["crashes"] += 1
	_event_all("sfx", ["crunch" if v.kind != "bike" else "clang", v.global_position, clampf(-14.0 + dv * 1.5, -14.0, 3.0), randf_range(0.8, 1.1), minf(0.5, dv * 0.05)])
	if dv > 7.0 and _crash_cd <= 0.0 and v.driver() >= 0:
		_crash_cd = 4.0
		dispatch("crash")
	# (against a wall the nose goes in all by itself; and it's that much closer to the wall then)
	var deep := clampf(Crash.give(dv) * (1.0 if v.kind == "car" else 0.6), 0.05, 0.62)
	_truck_dent(dv, dvec, at, v, 0.0, deep)
	if v.kind in ["car", "truck"]:
		var to := -Vector3(dvec.x, 0, dvec.z)
		if to.length() > dv * 0.7 and v.global_basis.y.y > 0.8:
			v.global_position += to.normalized() * deep * 0.75
	# what it ran into has a mark of it too
	if obj is Node and v.mass > 500.0:
		var idx := Smash.whose(obj)
		if idx >= 0:
			_event_all("lean", [idx, pre.normalized(), dv, randi()])
	if at != Vector3.INF:
		_event_all("upset", [at])


## Every player: vehicle `v`, doing `speed`, has run over somebody (a `kind`) who stood at `at`. The people are everybody's own, so
## what it does to the vehicle goes by the host's: a bit of speed gone, a dent in the bonnet, a crack in the windscreen.
func on_person_hit(at: Vector3, v: Node3D, speed: float, kind: String) -> void:
	var me = local_player()
	var no := vehicles.find(v)
	if me != null and no >= 0 and me.seat >= 0 and me.global_position.distance_squared_to(v.global_position) < 90.0:
		_shake = maxf(_shake, clampf(speed * 0.035, 0.12, 0.6))
	if not multiplayer.is_server() and no >= 0 and me != null and v.driver() == me.peer_id:
		_c_person_hit.rpc_id(1, at, no, speed, kind)     # (the host may be too far off to have seen that)
	if not multiplayer.is_server() or no < 0:
		return
	_person_hits = _person_hits.filter(func(e: Array) -> bool: return time - float(e[0]) < 2.5)
	_person_hits.append([time, at])
	if v.driver() > 0:
		stats["ran_over"] = int(stats.get("ran_over", 0)) + 1
		if speed > 3.5:
			police.crime(v.driver(), "cop_over" if kind == "ped_police" else "run_over", at)
	if speed > 5.5 and anchors.get("traffic") != null:
		anchors["traffic"].rescue.wanted("ambulance", at, "medic", "", 2.5)
	v.linear_velocity *= 1.0 - minf(0.3, 62.0 / (v.mass + 62.0))
	v._prev_vel = v.linear_velocity
	if v.kind in ["car", "truck"] and speed > 5.5:
		var l: Vector3 = v.to_local(at + Vector3(0, 0.75, 0))
		var from: Vector3 = v.global_transform * Vector3(clampf(l.x, -v.hull_e.x * 0.8, v.hull_e.x * 0.8), v.hull_c.y + minf(0.1, v.hull_e.y * 0.3), l.z)
		var dv := clampf(2.4 + (speed - 5.5) * (0.42 if v.kind == "car" else 0.2), 2.4, 7.5)
		_truck_dent(dv, -(v.linear_velocity as Vector3).normalized() * dv, from, v, 0.55, clampf((speed - 5.0) * 0.007, 0.02, 0.11), 0.0)
	if time - _ran_over_t > 25.0 and v.driver() > 0:
		_ran_over_t = time
		dispatch("ran_over")


var _ran_over_t := -99.0
var _person_hits: Array = []      # host: who's been run over just now: [when, where]


## A guest has run somebody over (everybody has the passers-by to themselves: the host's may have been luckier).
@rpc("any_peer", "reliable")
func _c_person_hit(at: Vector3, no: int, speed: float, kind: String) -> void:
	var v = _vehicle_at(no) if no >= 0 and no < vehicles.size() else null
	if v == null or not at.is_finite() or v.driver() != multiplayer.get_remote_sender_id() or v.global_position.distance_to(at) > 25.0:
		return
	for e: Array in _person_hits:
		if (e[1] as Vector3).distance_to(at) < 3.0:
			return                # (seen that)
	on_person_hit(at, v, clampf(speed, 0.0, 40.0), kind)


var _beast_hits: Array = []       # host: which animals have been hit just now: [when, where]


## An animal (`kg`) got in the way of `v`, doing `speed`. A hen's nothing; a cow is most of a wall. It's fine, by
## the way. (Everybody sees to the ones near themselves; whoever's at the wheel tells the host.)
func on_beast_hit(at: Vector3, v: Node3D, speed: float, kg: float, kind: String) -> void:
	var me = local_player()
	var no := vehicles.find(v)
	if no < 0:
		return
	if me != null and me.seat >= 0 and me.global_position.distance_squared_to(v.global_position) < 90.0:
		_shake = maxf(_shake, clampf(speed * 0.035 * kg / (kg + 90.0), 0.02, 0.7))
		if kind == "cow" and speed > 4.0 and v.driver() == me.peer_id:
			Achievements.unlock("holy_cow")
	if not multiplayer.is_server():
		if me != null and v.driver() == me.peer_id:
			_c_beast_hit.rpc_id(1, at, no, speed, kg, kind)
		return
	_beast_hits = _beast_hits.filter(func(e: Array) -> bool: return time - float(e[0]) < 2.5)
	_beast_hits.append([time, at])
	if v.driver() > 0 and speed > 3.0:
		stats["beasts"] = int(stats.get("beasts", 0)) + 1
	v.linear_velocity *= 1.0 - minf(0.38, kg / (v.mass + kg))
	v._prev_vel = v.linear_velocity
	if v.kind in ["car", "truck"] and speed > 5.0 and kg > 30.0:
		var l: Vector3 = v.to_local(at)
		var from: Vector3 = v.global_transform * Vector3(clampf(l.x, -v.hull_e.x * 0.8, v.hull_e.x * 0.8), clampf(l.y, v.hull_c.y - v.hull_e.y * 0.4, v.hull_c.y + v.hull_e.y * 0.6), l.z)
		var dv := clampf(speed * kg / (v.mass + kg) * 1.6 + 1.5, 2.4, 9.0)
		var wide := clampf(kg * 0.0014, 0.3, 0.8)
		_truck_dent(dv, -(v.linear_velocity as Vector3).normalized() * dv, from, v, 0.4 + wide * 0.5, clampf(speed * kg * 0.000022, 0.02, 0.26), wide)
	if kg > 100.0 and time - _moo_t > 40.0 and v.driver() > 0:
		_moo_t = time
		dispatch("beast")


var _moo_t := -99.0


@rpc("any_peer", "reliable")
func _c_beast_hit(at: Vector3, no: int, speed: float, kg: float, kind: String) -> void:
	var v = _vehicle_at(no) if no >= 0 and no < vehicles.size() else null
	if v == null or not at.is_finite() or v.driver() != multiplayer.get_remote_sender_id() or v.global_position.distance_to(at) > 25.0:
		return
	for e: Array in _beast_hits:
		if (e[1] as Vector3).distance_to(at) < 3.0:
			return
	on_beast_hit(at, v, clampf(speed, 0.0, 40.0), clampf(kg, 0.5, 600.0), kind)


## Host: vehicle `v` went through a wall, or a lamp post, and it cost it something.
func on_ploughed(v, dv: float, dvec: Vector3, at: Vector3, radius := 0.0) -> void:
	v.crashes += 1
	_truck_dent(dv, dvec, at, v, radius)


## Host: vehicle `v` and another car ran into each other at `at` (crash.gd): that changed v's speed by `dv`
## along `dir`, and pushed its metal in by `deep`, `wide` to either side of there.
## Host: rubber's met something, at `vn` m/s.
func on_bounced(at: Vector3, vn: float) -> void:
	if vn > 1.2:
		_event_all("bounce", [at, vn])


func on_rammed(v, dv: float, dir: Vector3, at: Vector3, deep := -1.0, wide := 0.0) -> void:
	_event_all("sfx", ["crunch" if v.kind != "bike" else "clang", at, clampf(-10.0 + dv * 2.0, -10.0, 4.0), randf_range(0.8, 1.1), minf(0.6, dv * 0.08)])
	if dv < 0.6 and deep < 0.05:
		return
	v.crashes += 1
	if v.driver() >= 0:
		stats["crashes"] += 1
	if dv > 4.0 and _crash_cd <= 0.0 and v.driver() >= 0:
		_crash_cd = 4.0
		dispatch("crash")
	_truck_dent(dv * 1.2 + 1.0, dir * maxf(dv, 0.01), at, v, 0.0, deep, wide)


## Host: the vehicle gets a dent where it hit (every peer makes the same one): `radius` round there, `deep` if
## that's known, from something `wide` to either side.
func _truck_dent(dv: float, dvec: Vector3, at: Vector3, v = null, radius := 0.0, deep := -1.0, wide := 0.0) -> void:
	if v == null:
		v = truck
	if dvec == Vector3.ZERO:
		return
	var inv: Transform3D = v.global_transform.affine_inverse()
	var push: Vector3 = (inv.basis * dvec).normalized()
	var p: Vector3 = v.into_hull(inv * at) if at != Vector3.INF else v.hull_point(-push)
	var depth := clampf((dv - 3.0) * 0.045, 0.05, 0.36) if deep < 0.0 else maxf(deep, 0.03)
	if radius <= 0.0:
		radius = clampf(0.7 + dv * 0.06, 0.9, 1.6) * clampf(v.hull_e.x / 1.2, 0.6, 1.0)
	_event_all("tdent", [p, push * depth, radius, dv, randi(), vehicles.find(v), maxf(deep, 0.0), wide])
	v.limp = v.wear()
	v.hurt += maxf(0.0, dv - 3.5)
	boom.hurt("v%d" % vehicles.find(v), v.hurt)
	if v != truck:
		return
	# dispatch notices when the truck starts looking like a crumpled can
	if truck.dents > 1.1 and _truck_said < 2:
		_truck_said = 2
		dispatch("truck_wrecked")
	elif truck.dents > 0.45 and _truck_said < 1:
		_truck_said = 1
		dispatch("truck_hurt")


## Who's at the wheel of whatever that is: a mover's number, 0 (nobody: a car that's been knocked about, say) or -1 (an officer).
static func at_wheel(v) -> int:
	return v.driver() if v != null and is_instance_valid(v) and v.has_method("driver") else 0


## Host: something hit a car of the traffic hard: for everybody, it's a wreck now (Traffic.wreck).
func wreck_traffic(id: int, xf: Transform3D, vel: Vector3, spin: Vector3, at: Vector3, n: Vector3, dv: float, seed: int, by = null, deep := -1.0, wide := 0.0) -> void:
	if at_wheel(by) > 0 and anchors.get("traffic") != null and anchors["traffic"].car_of(id) != null:
		police.crime(at_wheel(by), "cop_ram" if anchors["traffic"].car_of(id).kind == "car_police" else "ram", at)
	not_us = at_wheel(by) < 0
	_event_all("wreck", [id, xf, vel, spin, at, n, dv, seed, vehicles.find(by) if by != null else -1, deep, wide])
	not_us = false


var _spare_t := -1.0      # host: how long till dispatch sends another truck

## Host: something blew up. If that was the movers' own truck, there's a spare one.
func on_boom(key: String, at: Vector3) -> void:
	if key == "v0" and truck != null and truck.kind in ["truck", "plane"]:
		if truck.kind == "truck":
			on_city_damage("trucks")
		_spare_t = 8.0
		dispatch("truck_boom" if truck.kind == "truck" else "plane_boom", 0.0, true)
		for it in items:
			if it.strapped:
				_unstrap(it, true)
	elif is_playing():
		dispatch("boom", 14.0)
	stats["booms"] = int(stats.get("booms", 0)) + 1
	police.on_boom(key, at)
	if anchors.get("traffic") != null:
		anchors["traffic"].rescue.wanted("truck_fire", at, "hose", key, 3.5)


var _wrecked := {}        # host: vehicle of the free-roam fleet -> how long it's been a wreck (s)
var _fleet_t := 0.0

## Host: what stands ready at the hubs in free roam and has been wrecked is there again a minute later, as good as new.
func _mend_fleet(delta: float) -> void:
	_fleet_t += delta
	if not free_roam or _fleet_t < 1.0:
		return
	var gone := _fleet_t
	_fleet_t = 0.0
	for i in range(1, mini(4, vehicles.size())):
		var v = vehicles[i]
		if v == null or not v.burnt or not v.kind in ["plane", "train", "ship"]:
			_wrecked.erase(i)
			continue
		_wrecked[i] = float(_wrecked.get(i, 0.0)) + gone
		if _wrecked[i] < 45.0 or players.values().any(func(p) -> bool: return is_instance_valid(p) and (p.global_position.distance_to(v.global_position) < 35.0 and _wrecked[i] < 120.0)):
			continue
		_wrecked.erase(i)
		var hf: Vector3 = -v.home.basis.z
		_event_all("mend", [i, v.home.origin, atan2(-hf.x, -hf.z)])


func _send_spare(delta: float) -> void:
	if _spare_t < 0.0:
		return
	_spare_t -= delta
	if _spare_t >= 0.0:
		return
	if truck.kind == "plane":
		_send_spare_plane()
		return
	# where the old one lies, if there's room to stand there; on its wheels
	var f: Vector3 = -truck.global_basis.z
	f.y = 0.0
	var at: Vector3 = truck.global_position
	at.y = 0.0
	var q := PhysicsRayQueryParameters3D.create(at + Vector3(0, 6.0, 0), at - Vector3(0, 6.0, 0), 1)
	q.exclude = truck._ray_exclude
	var hit := get_world_3d().direct_space_state.intersect_ray(q)
	if not hit.is_empty() and not hit["collider"] is RigidBody3D:
		at.y = float(hit["position"].y)
	_event_all("mend", [0, at + Vector3(0, 0.12, 0), atan2(-f.x, -f.z) if f.length() > 0.05 else 0.0])
	_truck_said = 0
	dispatch("spare_truck")


## Host: the new one stands where the first one stood, and so do the crew and whatever is left of
## the cargo (but for what has been delivered).
func _send_spare_plane() -> void:
	var hf: Vector3 = -truck.home.basis.z
	var at: Vector3 = truck.home.origin
	_event_all("mend", [0, at, atan2(-hf.x, -hf.z)])
	_truck_said = 0
	dispatch("spare_plane")
	if free_roam:
		return
	var spawns: Array = anchors["spawns"]
	var i := 0
	for id in players:
		if players[id].seat < 0 and players[id].global_position.distance_to(at) > 90.0:
			_event_to(id, "teleport", [spawns[i % spawns.size()], anchors["spawn_yaw"]])
		i += 1
	for it in items:
		if not it.junk and it.global_position.distance_to(stops[it.stop]["at"]) > 60.0 and it.global_position.distance_to(it.spawn.origin) > 60.0:
			it.bring_back()


## A parked car (or one from traffic) got properly wrecked.
func on_car_wrecked(_car: Node) -> void:
	if multiplayer.is_server() and is_playing():
		dispatch("car_wreck", 25.0)


# ---------------------------------------------------------------- straps

func request_strap(item_id: int) -> void:
	if multiplayer.is_server():
		_do_strap(item_id, multiplayer.get_unique_id())
	else:
		_c_strap.rpc_id(1, item_id)


@rpc("any_peer", "reliable")
func _c_strap(item_id: int) -> void:
	_do_strap(item_id, multiplayer.get_remote_sender_id())


func _do_strap(item_id: int, _by: int) -> void:
	var it = item_by_id(item_id)
	if it == null or truck == null:
		return
	if it.strapped:
		_unstrap(it, false)
		return
	if not truck.local_cargo_point(it.global_position) or not truck.is_upright() or not holders_of(it).is_empty():
		return
	it.strapped = true
	it.strap_local = truck.global_transform.affine_inverse() * it.global_transform
	it.freeze_mode = RigidBody3D.FREEZE_MODE_KINEMATIC
	it.freeze = true
	it.add_collision_exception_with(truck)  # it rides along; it must not shove the truck
	_event_all("strap", [item_id, true, false])


func _unstrap(it, snapped: bool) -> void:
	it.strapped = false
	it.freeze = false
	if truck != null:
		it.remove_collision_exception_with(truck)
	it.linear_velocity = truck.linear_velocity if truck != null else Vector3.ZERO
	it._prev_vel = it.linear_velocity
	_event_all("strap", [it.item_id, false, snapped])


## Host: strapped cargo rides with the truck; a crash or a roll snaps the straps.
func _carry_strapped() -> void:
	if truck == null:
		return
	var snap: bool = truck.global_basis.y.y < 0.6 or truck.last_dv > 7.0
	for it in items:
		if not it.strapped:
			continue
		if snap:
			_unstrap(it, true)
		else:
			it.global_transform = truck.global_transform * it.strap_local


## The local mover takes hold of something that isn't cargo (picks.gd).
func request_pick(a: Array) -> void:
	if multiplayer.is_server():
		picks.grant(a, multiplayer.get_unique_id())
	else:
		_c_pick.rpc_id(1, a)


@rpc("any_peer", "reliable")
func _c_pick(a: Array) -> void:
	picks.grant(a, multiplayer.get_remote_sender_id())


func request_throw(item_id: int, dir: Vector3) -> void:
	if multiplayer.is_server():
		_do_throw(item_id, dir, multiplayer.get_unique_id())
	else:
		_c_throw.rpc_id(1, item_id, dir)


@rpc("any_peer", "reliable")
func _c_throw(item_id: int, dir: Vector3) -> void:
	_do_throw(item_id, dir, multiplayer.get_remote_sender_id())


func _do_throw(item_id: int, dir: Vector3, by: int) -> void:
	var it = item_by_id(item_id)
	if it == null:
		return
	it.sleeping = false
	var strength := clampf(60.0 / it.mass, 0.6, 9.0) * (1.0 + 0.7 * skill(by, "arms"))
	it.apply_central_impulse(dir.normalized() * strength * it.mass + Vector3.UP * it.mass * 0.8)
	it.last_holder = by
	it.set_meta("thrown_at", time)
	_stats_for(by)["throws"] += 1


func request_shout() -> void:
	if multiplayer.is_server():
		_do_shout(multiplayer.get_unique_id())
	else:
		_c_shout.rpc_id(1)


@rpc("any_peer", "reliable")
func _c_shout() -> void:
	_do_shout(multiplayer.get_remote_sender_id())


func _do_shout(id: int) -> void:
	if not players.has(id):
		return
	var p = players[id]
	_stats_for(id)["shouts"] += 1
	# the crew doesn't talk: they whistle (two fingers, very loud)
	_event_all("sfx", ["whistle", p.global_position + Vector3(0, 1.6, 0), 0.0, randf_range(0.96, 1.05), 0.0])
	if not karen.gone and p.global_position.distance_to(karen.global_position) < 4.5:
		karen.on_shouted()


# ---------------------------------------------------------------- host -> everyone

func _peers_rpc(method: StringName, args: Array) -> void:
	for peer in _ready_peers:
		callv("rpc_id", [peer, method] + args)


## Host: someone says a line from a group in voice_lines.gd (as text: a bubble, or a card in
## the corner); everybody sees the same one. idx < 0 picks one at random. For "system",
## group is the raw text (a small note). The crew ("player") never speaks: only `sound` plays.
func _broadcast_say(kind: String, key: int, group: String, idx: int = -1, sound: String = "") -> void:
	if idx < 0:
		idx = voice.pick(group)
	_s_say(kind, key, group, idx, sound)
	_peers_rpc("_s_say", [kind, key, group, idx, sound])


func npc_say(npc: Node, group: String, sound: String = "", idx: int = -1) -> void:
	_broadcast_say("npc", npcs.find(npc), group, idx, sound)


func client_says(group: String, idx: int = -1) -> void:
	_broadcast_say("client", 0, group, idx)


## Host: Dot from dispatch says something on the radio (unless she said it recently).
func dispatch(group: String, cooldown: float = 0.0, urgent: bool = false, idx: int = -1) -> void:
	if cooldown > 0.0 and voice.since(group) < cooldown:
		return
	_broadcast_say("dispatch", 1 if urgent else 0, group, idx)


func _event_all(ev: String, args: Array) -> void:
	if ev in ["tdent", "cut", "glass", "boom", "lean", "pick", "sold"]:
		street.note(ev, args)
	_s_event(ev, args)
	_peers_rpc("_s_event", [ev, args])


func _event_to(id: int, ev: String, args: Array) -> void:
	if id == multiplayer.get_unique_id():
		_s_event(ev, args)
	elif id in multiplayer.get_peers():
		_s_event.rpc_id(id, ev, args)
	# (anyone else is a test bot with no connection: nothing to send)


@rpc("authority", "reliable")
func _s_say(kind: String, key: int, group: String, idx: int, sound: String) -> void:
	match kind:
		"dispatch":
			voice.radio(group, idx, key == 1)
			return
		"system":
			voice.note(group, 3.0)
			return
		"client":
			client_line = voice.text(group, idx)
			client_line_time = time
			voice.client(group, idx, String(job.get("client", "Mrs. Higgins")), client_model)
			return
		"player":
			# not a word from the crew, just the noise (a sneeze, a slip)
			var pl = players.get(key)
			if pl != null and sound != "":
				sfx.play_at(sound, pl.global_position + Vector3(0, 1.5, 0), -4.0, randf_range(0.9, 1.15))
			return
	if kind != "npc" or key < 0 or key >= npcs.size():
		return
	var node: Node3D = npcs[key]
	if group == "":
		voice.hide_bubble(node)
		return
	if sound != "":
		sfx.play_at(sound, node.global_position + Vector3(0, 0.5, 0), -4.0, randf_range(0.9, 1.15))
	var karen_talks: bool = node.kind == "karen"
	voice.at(node, group, idx, String(node.kind).capitalize(), Color("#FFB3E1") if karen_talks else Color("#FFD7A8"), karen_talks)


@rpc("authority", "reliable")
func _s_event(ev: String, args: Array) -> void:
	var me = local_player()
	match ev:
		"slip":
			if me != null:
				me.slip()
				if not test_mode:
					Achievements.unlock("banana")
		"sneeze":
			if me != null:
				me.sneeze()
		"haunt":
			var spook = items[int(args[0])] if int(args[0]) < items.size() else null
			if spook != null:
				sfx.play_at("ghost", spook.global_position, -2.0, randf_range(0.85, 1.2))
				Fx.dust(level_root, spook.global_position - Vector3(0, spook.half_extents.y * 0.8, 0), 0.7)
		"bonk":
			if me != null:
				me.bonk(args[0], args[1])
		"gun":
			if anchors.get("guns") != null:
				anchors["guns"].told(args)
		"part":
			parts.told(args)
		"gunned":
			if me != null:
				me.gunned(args[0], args[1])
		"punch":
			var pn = players.get(int(args[0]))
			if pn != null:
				if pn != me:
					pn._swing = 0.0
				var hit := String(args[1])
				sfx.play_at("whoosh" if hit == "" else "punch" if hit in ["ped", "player", "karen", "client"] else "bonk", pn.global_position + Vector3(0, 1.3, 0) + (args[3] as Vector3) * 0.8, -5.0, randf_range(1.05, 1.3))
				if String(args[1]) == "ped" and anchors.get("people") != null:
					anchors["people"].punched(int(args[2]), pn, args[3], 1.0)
		"pick":
			picks.take(args)
		"sold":
			var by = anchors.get("market") if int(args[3]) == 0 else anchors["fishing"].scales if anchors.get("fishing") != null else null
			if by != null:
				by.bought(int(args[0]), int(args[1]), String(args[2]), args.size() > 4)
		"pick_full":
			voice.note("Nobody can keep track of this many things. Put something down first.", 3.0)
		"strap":
			var sit = item_by_id(args[0])
			if sit != null:
				sit.strapped = args[1] if not multiplayer.is_server() else sit.strapped
				sit.show_strap(args[1])
				sfx.play_at("clang" if args[2] else "grab", sit.global_position, -2.0 if args[2] else -6.0, 0.7 if args[2] else 1.3)
				if args[2]:
					voice.radio("strap_snap", voice.pick("strap_snap"), true)
		"force_release":
			if me != null:
				me.force_release(args[0])
		"sfx":
			sfx.play_at(args[0], args[1], args[2], args[3])
			if args[0] in ["honk", "airhorn"] and anchors.has("people") and anchors["people"] != null:
				anchors["people"].on_honk(args[1])
			if anchors.get("herds") != null:
				anchors["herds"].scare(args[1], 17.0)
				get_tree().call_group("flocks", "scare_from", args[1])
			elif args[0] == "whistle":
				get_tree().call_group("flocks", "scare_from", args[1])
			_shake = maxf(_shake, args[4])
		"drill":
			sfx.play_at("drill", anchors["drill_pos"], 2.0)
			anchors["walkup"].drilling(2.4)
			_shake = maxf(_shake, 0.25)
			if voice.since("drill") > 50.0:
				voice.radio("drill", voice.pick("drill"))
		"karen_gone":
			karen.visible = false
		"teleport":
			if me != null:
				me.global_position = args[0]
				me.reset_physics_interpolation()
				me.yaw = args[1]
				me.velocity = Vector3.ZERO
				me.release(false)
		"seat":
			var sv = _vehicle_at(int(args[2]) if args.size() > 2 else 0)
			var was: int = sv.seats.find(int(args[0])) if sv != null else -1
			if was >= 0:
				sv.seats[was] = 0
			if sv != null and int(args[1]) >= 0:
				sv.seats[int(args[1])] = int(args[0])
			if sv != null and sv.kind == "ride":
				if int(args[1]) >= 0:
					riding[int(args[0])] = sv
				else:
					riding.erase(int(args[0]))
				if sv.ride == "train":
					sv.taken(int(args[1]) >= 0)
					if sv.place == 0:
						anchors["trains"].manned(sv)
			# (only for coming and going: whoever changes seats climbs over)
			if sv != null and sv.kind == "car" and (was < 0) != (int(args[1]) < 0):
				sv.model.use_door(was if was >= 0 else int(args[1]))
				if sv.bay >= 0 and hour != "day":
					sv.headlights(sv.seats.any(func(x): return int(x) != 0))      # (not all night long in the garage)
		"siren":
			var wv = _vehicle_at(int(args[0]))
			if wv != null and wv.kind == "car":
				wv.wail(args[1], args.size() > 2)
		"bounce":
			sfx.play_at("boing", args[0], clampf(-13.0 + 2.2 * float(args[1]), -13.0, 0.0), randf_range(0.85, 1.2))
			if anchors.get("dodgems") != null:
				anchors["dodgems"].bounced(args[0], float(args[1]))
		"hijack":
			_make_stolen(args)
			if not String(args[4]) in ["bike", "police", "garage", "fair"] and _hijacker_is_me(args):
				Achievements.unlock("grand_theft")
		"air":
			if anchors.has("air"):
				anchors["air"].told(int(args[0]), args[1], args[2])
		"lift":
			if anchors.has("lift"):
				anchors["lift"].told(int(args[0]), float(args[1]), args.size() < 3)
		"rail":
			if anchors.has("trains"):
				anchors["trains"].told(int(args[0]), args[1], args[2], args[3])
		"timber":
			if anchors.has("woods"):
				anchors["woods"].timber(int(args[0]), int(args[1]), args[2], args[3], args.size() < 5)
		"wreck":
			# (from a number on they're flyers)
			var up := int(args[0]) >= AirTraffic.FROM
			var tr = anchors.get("air" if up else "traffic")
			var one := int(args[0]) - (AirTraffic.FROM if up else 0)
			if tr != null and args.size() > 10 and not up:
				tr.wreck(one, args[1], args[2], args[3], args[4], args[5], args[6], args[7], _vehicle_at(int(args[8])), args[9], args[10])
			elif tr != null and args.size() > 8:
				tr.wreck(one, args[1], args[2], args[3], args[4], args[5], args[6], args[7], _vehicle_at(int(args[8])))
			elif tr != null:
				tr.wreck(one, args[1])
		"shunt":
			street.shunt(int(args[0]), args[1], args[2], args[3], args[4], args[5], args[6], args[7], args[8], args[9])
		"bump":
			if anchors.get("traffic") != null:
				anchors["traffic"].bump(int(args[0]), args[1], args[2], args[3], args[4], args.size() > 5)
		"scene":
			if anchors.get("traffic") != null:
				anchors["traffic"].scene(args)
		"newcar":
			if anchors.get("traffic") != null:
				anchors["traffic"].new_car(int(args[0]), args[1])
		"tour":
			if anchors.get("traffic") != null:
				anchors["traffic"].new_tour(int(args[0]), args[1], args[2])
		"sent":
			if anchors.get("traffic") != null:
				anchors["traffic"].sent(int(args[0]), args[1], args[2], args[3])
		"unsent":
			if anchors.get("traffic") != null:
				anchors["traffic"].unsent(int(args[0]))
		"sentfor":
			if anchors.get("traffic") != null:
				anchors["traffic"].rescue.world = self
				anchors["traffic"].rescue.told(args[0], args[1])
		"douse":
			boom.douse(args[0])
		"upset":
			if anchors.get("traffic") != null:
				anchors["traffic"].upset(args[0])
			get_tree().call_group("flocks", "scare_from", args[0])
		"lean":
			Smash.lean(self, args[0], args[1], args[2], args[3])
		"burn":
			boom.burn(args[0], args[1])
		"boom":
			boom.go(args[0], args[1], args[2], args[3], args.size() > 4)
		"mend":
			boom.mend(args[0], args[1], args[2])
		"tune":
			garage.tuned(int(args[0]), args[1], String(args[2]))
		"kept":
			garage.kept(int(args[0]), int(args[1]))
		"bank":
			garage.banked(int(args[0]), String(args[1]), args[2])
		"wanted":
			police.told(int(args[0]), int(args[1]), args[2], args[3])
		"heli":
			if anchors.get("air") != null:
				anchors["air"].hunt(int(args[0]))
		"loud":
			police.loud(args[0], int(args[1]))
		"glaze":
			police.glazed(args[0], args[1], int(args[2]))
		"cop":
			police.got_out(int(args[0]), int(args[1]), int(args[2]), int(args[3]), args[4])
		"beat":
			police.joined(int(args[0]), int(args[1]), args[2])
		"copup":
			police.got_up(int(args[0]), int(args[1]), int(args[2]), args[3])
		"copin":
			police.got_in(int(args[0]))
		"copoff":
			police.went_home(int(args[0]))
		"copsay":
			police.says(int(args[0]), args[1], int(args[2]))
		"evict":
			police.evicted(int(args[0]), int(args[1]), int(args[2]))
		"doughnut":
			police.thrown(int(args[0]), args[1], args[2], int(args[3]), args[4])
		"busted":
			police.busted(int(args[0]), args[1], int(args[2]), int(args[3]), int(args[4]))
		"ticket":
			police.ticket(int(args[0]), args[1], int(args[2]), int(args[3]))
		"got_away":
			police.got_away(int(args[0]))
		"soot":
			var sp = players.get(int(args[0]))
			if sp != null:
				sp.sooty()
		"unhijack":
			var gone = _vehicle_at(int(args[0]))
			if gone != null:
				vehicles[int(args[0])] = null
				if gone.kind == "boat" and anchors.get("boats") != null:
					anchors["boats"].back(gone.no)
				gone.queue_free()
		"boat_gone":
			var sunk = _vehicle_at(int(args[0]))
			if sunk != null:
				vehicles[int(args[0])] = null
				sunk.queue_free()
			if anchors.get("boats") != null:
				anchors["boats"].gone(int(args[1]), args[2], args[3])
		"curtain":
			Net.curtain(args[0])
		"restart":
			_build_level()
			_shake = 0.0
			Net.lift_curtain()
		"center":
			voice.note(args[0], args[1])
		"sound2d":
			sfx.play(args[0], args[1])
		"cut":
			var t0 := Time.get_ticks_usec()
			var late: bool = args.size() > 5
			shells.cut(args[0], args[1], args[2], args[3], args[4], late)
			if not late:
				_wall_noise(args[0], args[1], args[2], args[3], args[4])
			if test_mode:
				print("wall cut in %.1f ms" % ((Time.get_ticks_usec() - t0) / 1000.0))
		"glass":
			shells.smash_glass(args[0], args[1], args[2], args.size() > 3)
		"tdent":
			var dvh = _vehicle_at(int(args[5]) if args.size() > 5 else 0)
			if dvh != null:
				var wide: float = args[7] if args.size() > 7 else 0.0
				dvh.dent(args[0], args[1], args[2], args[3], args[4], wide)
				if args.size() > 6 and dvh.kind in ["car", "truck"]:
					Crash.fold(dvh, args[0], args[1], float(args[6]) * 0.9, [dvh._proxy])
		"dig":
			Digger.dug(self, args[0], args[1], args[2])
		"tip":
			Digger.tipped(self, args[0], args[1])
		"spark":
			Fx.sparks(level_root, args[0], args[1])
		"splash":
			Fx.splash(level_root, args[0], args[1])
			sfx.play_at("splash", args[0], -4.0 + 4.0 * float(args[1]), randf_range(0.85, 1.1))
		"claw":
			if anchors.get("crates") != null:
				anchors["crates"].told(args)
		"strike":
			if anchors.get("strikers") != null:
				anchors["strikers"].struck(int(args[0]), float(args[1]), int(args[2]), String(args[3]))
		"fish":
			if anchors.get("fishing") != null:
				anchors["fishing"].told(int(args[0]), int(args[1]), String(args[2]), args[3])
		"horn":
			if anchors.get("headland") != null:
				anchors["headland"].told(int(args[0]), int(args[1]), String(args[2]), float(args[3]))
		"spade":
			if anchors.get("treasure") != null:
				anchors["treasure"].told(int(args[0]), int(args[1]), int(args[2]), args[3])
		"favour":
			if anchors.get("favours") != null:
				anchors["favours"].told(String(args[0]), int(args[1]), int(args[2]), int(args[3]), float(args[4]), args[5] if args.size() > 5 else [])
		"race":
			if anchors.get("races") != null:
				anchors["races"].told(String(args[0]), int(args[1]), int(args[2]), float(args[3]))
		"bell":
			if anchors.get("resort") != null:
				anchors["resort"].rang(int(args[0]))
		"dive":
			if anchors.get("lido") != null:
				anchors["lido"].judged(args[0], args[1], args[2], args[3], int(args[4]))


@rpc("authority", "reliable")
func _s_results(r: Dictionary) -> void:
	results = r
	state = r["state"]
	if not test_mode:
		Achievements.from_results(r, Jobs.get_job(int(r.get("job", 0))))
	sfx.play("win" if state == State.WON else "lose", -2.0)
	if state == State.WON:
		sfx.play("cash", -4.0)


# ---------------------------------------------------------------- snapshots

var _snap_no := 0

func _send_snapshot() -> void:
	var ps: Array = []
	for id in players.keys():
		var p = players[id]
		ps.append([id, p.global_position, p.yaw, p.pitch, p.grab_item, p.grab_local, p.stunned])
	# items and NPCs packed as plain floats (8 per item): a list of Variants would blow past the
	# network MTU once the level has a couple of dozen things in it
	# (each with its number in front: what lies still is only mentioned now and then)
	var its := PackedFloat32Array()
	_snap_no += 1
	for i in items.size():
		var it = items[i]
		if it.sold or it.sleeping and not it.strapped and (_snap_no + i) % 12 != 0:
			continue
		var pp: Vector3 = it.global_position
		var q: Quaternion = it.global_basis.get_rotation_quaternion()
		its.append_array([i, pp.x, pp.y, pp.z, q.x, q.y, q.z, q.w, it.condition])
	var ns := PackedFloat32Array()
	for n in npcs:
		var np: Vector3 = n.global_position
		var nq: Quaternion = n.global_basis.get_rotation_quaternion()
		ns.append_array([np.x, np.y, np.z, nq.x, nq.y, nq.z, nq.w])
	var g := [state, time, rage, truck.snapshot(), HINTS.find(hint), _fleet_snapshot(), city_bill, anchors["trains"].snapshot() if anchors.has("trains") else []]
	for peer in _ready_peers:
		_s_snapshot.rpc_id(peer, ps, its, ns, g)


@rpc("authority", "unreliable_ordered")
func _s_snapshot(ps: Array, its: PackedFloat32Array, ns: PackedFloat32Array, g: Array) -> void:
	var me := multiplayer.get_unique_id()
	for e in ps:
		var id: int = e[0]
		if id == me or not players.has(id):
			continue
		var p = players[id]
		p.net_pos = e[1]
		p.net_yaw = e[2]
		p.pitch = e[3]
		p.grab_item = e[4]
		p.grab_local = e[5]
		p.stunned = e[6]
	for k in range(0, its.size() - 8, 9):
		var i := int(its[k])
		if i >= items.size() or items[i].sold:
			continue
		items[i].net_pos = Vector3(its[k + 1], its[k + 2], its[k + 3])
		items[i].net_rot = Quaternion(its[k + 4], its[k + 5], its[k + 6], its[k + 7]).normalized()
		items[i].condition = its[k + 8]
	for i in mini(ns.size() / 7, npcs.size()):
		var k := i * 7
		npcs[i].net_pos = Vector3(ns[k], ns[k + 1], ns[k + 2])
		npcs[i].net_rot = Quaternion(ns[k + 3], ns[k + 4], ns[k + 5], ns[k + 6]).normalized()
	if results.is_empty():
		state = g[0]
	# (our own clock runs in between, see _physics_process: this only keeps it right)
	var off: float = float(g[1]) - time
	time += off if absf(off) > 0.4 else off * 0.1
	rage = g[2]
	if truck != null:
		truck.apply_snapshot(g[3])
	if g.size() > 4:
		hint = HINTS[g[4]] if g[4] >= 0 and g[4] < HINTS.size() else ""
	if g.size() > 5:
		var fl: Array = g[5]
		for k in range(0, fl.size() - 1, 2):
			var fv = _vehicle_at(int(fl[k]))
			if fv != null:
				fv.apply_snapshot(fl[k + 1])
	if g.size() > 6:
		city_bill = int(g[6])
	if g.size() > 7 and not (g[7] as Array).is_empty() and anchors.has("trains"):
		anchors["trains"].heard(g[7])
	for it in items:
		var ride = null
		for v in vehicles:
			if v != null and v.in_cargo(v.net_xform, it.net_pos):
				ride = v
				break
		it.ride_in(ride)


var _fleet_all_until := 0.0

## The rest of the fleet: [index, snapshot, index, snapshot...] for the ones that moved lately
## or have someone in them (a car left at the kerb stops costing bandwidth after a while).
func _fleet_snapshot() -> Array:
	var out: Array = []
	var now := Time.get_ticks_msec() * 0.001
	for i in range(1, vehicles.size()):
		var v = vehicles[i]
		if v == null:
			continue
		if v.linear_velocity.length() > 0.05 or v.angular_velocity.length() > 0.05 or v.seats.any(func(x): return int(x) != 0):
			v.last_active = now
		if now - v.last_active < 3.0 or now < _fleet_all_until:
			out.append(i)
			out.append(v.snapshot())
	return out


# ---------------------------------------------------------------- main loop

func _physics_process(delta: float) -> void:
	var t0 := Time.get_ticks_usec()
	_do_physics_process(delta)
	Tiles.tick()
	Net.slow(t0, "world tick", 6.0)


func _do_physics_process(delta: float) -> void:
	if state == State.PLAYING and not Net.covered() and opening == null:
		time += delta
	_learnt(delta)
	if not multiplayer.is_server():
		return
	_carry_strapped()
	_apply_grabs(delta)
	_send_spare(delta)
	_mend_fleet(delta)
	if state == State.PLAYING and opening == null:
		_rules(delta)
	_snap_tick += 1
	if _snap_tick % 2 == 0 and not _ready_peers.is_empty():
		_send_snapshot()


func _apply_grabs(delta: float) -> void:
	var n := players.size()
	var holders_by_item: Dictionary = {}
	for id in players.keys():
		var p = players[id]
		if p.grab_item < 0:
			_grip_block.erase(id)
			continue
		if _grip_block.get(id, -1) == p.grab_item:
			continue
		var it = item_by_id(p.grab_item)
		if it == null:
			continue
		if it.strapped:
			_unstrap(it, false)  # grabbing it undoes the strap
		it.sleeping = false
		var err: float = it.apply_hold(p.local_velocity(), p.grab_local, p.grab_target, n, (1.0 + 0.6 * skill(id, "back")) * (1.0 if parts.arms(id) == 2 else 0.6))
		it.last_holder = id
		if not holders_by_item.has(it):
			holders_by_item[it] = []
		holders_by_item[it].append(id)
		# yanking too hard breaks the grip
		if err > 2.5:
			_grip_strain[id] = _grip_strain.get(id, 0.0) + delta
		else:
			_grip_strain[id] = 0.0
		if _grip_strain.get(id, 0.0) > 0.5:
			_grip_strain[id] = 0.0
			_grip_block[id] = p.grab_item
			_stats_for(id)["grips_lost"] += 1
			_event_to(id, "force_release", [""])
		# nobody holds a cactus for long
		if it.kind == "cactus":
			_prickle[id] = _prickle.get(id, 0.0) + delta
			if _prickle[id] > 3.2:
				_prickle[id] = 0.0
				_grip_block[id] = p.grab_item
				_event_to(id, "force_release", [""])
				_event_all("sfx", ["bonk", p.global_position + Vector3(0, 1.4, 0), -8.0, randf_range(1.5, 1.7), 0.0])
		else:
			_prickle.erase(id)
	for it in items:
		it.set_meta("holders", holders_by_item.get(it, []))


func holders_of(it) -> Array:
	return it.get_meta("holders", [])


func _rules(delta: float) -> void:
	_client_cd -= delta
	_crash_cd -= delta
	if free_roam:
		_rules_free()
		return
	var couch = items[0]

	# the truck: speed record, tipping over
	if truck != null:
		stats["top_speed"] = maxf(stats["top_speed"], absf(truck.speed))
		if truck.flipped and not _was_flipped:
			stats["flips"] += 1
			rage = minf(100.0, rage + 6.0)
			dispatch("tipped", 0.0, true)
			client_says("client_tip")
		_was_flipped = truck.flipped

	# the radio: Dot introduces the job, then the client calls
	if _intro_pending and time > 0.8:
		_intro_pending = false
		_hello_pending = true
		if sworn_in:
			sworn_in = false
			dispatch("op_begin", 0.0, false, 0 if job_id == 0 else 1)
		else:
			dispatch("intro", 0.0, false, clampi(job_id, 0, VoiceScript.count("intro") - 1))
		for t in job.get("twists", []).slice(0, 2):
			if VoiceScript.count("twist_" + String(t)) > 0:
				dispatch("twist_" + String(t))
	elif _hello_pending and time > 3.0 and not voice.radio_busy():
		_hello_pending = false
		client_says("higgins_hello" if job.get("client", "") == "Mrs. Higgins" and job_id == 0 else "client_hello")
	if time > par_time and not _late_said:
		_late_said = true
		dispatch("late")
	if rage > 70.0 and not _rage_said:
		_rage_said = true
		dispatch("rage")
	if time > par_time:
		rage = minf(100.0, rage + delta * 0.5)
		if _client_cd <= 0.0 and randf() < delta * 0.08:
			_client_cd = 5.0
			client_says("client_idle")
	if rage >= 100.0:
		_finish(false)
		return

	# chaos: Drill Guy
	if Jobs.has_twist(job, "drill") and time > _next_drill and _drill_until < 0.0:
		_drill_until = time + 2.4
		stats["drills"] += 1
		_event_all("drill", [])
	if _drill_until > 0.0:
		_jolt_cd -= delta
		if _jolt_cd <= 0.0:
			_jolt_cd = 0.2
			for it in items:
				if not holders_of(it).is_empty():
					it.apply_central_impulse(Vector3(randf_range(-1, 1), randf_range(0, 0.4), randf_range(-1, 1)) * it.mass * 0.3)
		if time > _drill_until:
			_drill_until = -1.0
			_next_drill = time + randf_range(25.0, 40.0)

	# chaos: someone sneezes and drops everything
	if Jobs.has_twist(job, "sneeze") and time > _next_sneeze:
		var holding: Array = []
		for id in players.keys():
			if players[id].grab_item >= 0:
				holding.append(id)
		if holding.is_empty():
			_next_sneeze = time + 4.0
		else:
			var id: int = holding.pick_random()
			stats["sneezes"] += 1
			_event_to(id, "sneeze", [])
			_broadcast_say("player", id, "", 0, "achoo")
			_next_sneeze = time + randf_range(45.0, 70.0)
	if job_id != 0:
		_rules_odd(delta)

	# delivery
	var ch := holders_of(couch)
	hint = ""
	if job_id != 0:
		_rules_delivery(delta)
	elif _on_rug(couch):
		if not ch.is_empty():
			hint = "Let go of the couch to deliver it!"
			_zone_timer = 0.0
		elif couch.linear_velocity.length() < 0.5:
			_zone_timer += delta
			hint = "Delivering..."
			if _zone_timer > 1.5:
				_finish(true)
		else:
			_zone_timer = 0.0
	else:
		_zone_timer = 0.0
		# a tip, the first few times there's loose cargo in a parked truck
		if truck != null and truck.driver() == 0 and _strap_tips < 400:
			var loose := 0
			for it in items:
				if not it.junk and not it.strapped and truck.local_cargo_point(it.global_position):
					loose += 1
			if loose >= 2:
				_strap_tips += 1
				hint = "Tip: look at cargo and press F to strap it down"


var _strap_tips := 0


## Cargo that's haunted, melting, or somebody else's.
func _rules_odd(delta: float) -> void:
	if Jobs.has_twist(job, "haunted") and time > _next_haunt:
		# something hops, if nothing's holding it down
		var free: Array = []
		for it in items:
			if not it.junk and not it.strapped and not it.is_broken() and holders_of(it).is_empty() and it.global_position.y > -1.0 and not is_delivered(it):
				free.append(it)
		_next_haunt = time + (randf_range(5.0, 10.0) if not free.is_empty() else 2.0)
		if not free.is_empty():
			var it = free.pick_random()
			it.sleeping = false
			it.apply_central_impulse(Vector3(randf_range(-0.9, 0.9), randf_range(2.6, 3.4), randf_range(-0.9, 0.9)) * it.mass)
			it.apply_torque_impulse(Vector3(0, randf_range(-0.8, 0.8), 0) * it.mass * 0.3)
			_event_all("haunt", [it.item_id])
			if randf() < 0.35:
				dispatch("haunt", 50.0)
	if Jobs.has_twist(job, "melts"):
		# a third of it by the time it should have been there
		for it in items:
			if not it.junk and not it.is_broken() and not is_delivered(it):
				it.condition = maxf(12.0, it.condition - delta * 34.0 / par_time)
				if it.condition < 66.0:
					dispatch("half_melted", 90.0)
	if Jobs.has_twist(job, "hot") and truck != null and time > _next_hot:
		_next_hot = time + 2.0
		if truck.global_position.distance_to(anchors["truck_pos"]) > 45.0 and items.any(func(it) -> bool: return not it.junk and truck.local_cargo_point(it.global_position)):
			# whoever's at the wheel gets the blame; and again, once they've shaken them off
			var who: int = truck.driver()
			if who > 0 and int((police.wanted.get(who, [0, false]) as Array)[0]) == 0:
				police.crime(who, "stolen", truck.global_position)
				dispatch("sirens", 60.0)
				_next_hot = time + 75.0


## Free roam: no client, no clock, no rage. Dot says hello and keeps an eye on the speedo.
func _rules_free() -> void:
	hint = ""
	if _intro_pending and time > 0.8:
		_intro_pending = false
		dispatch("fr_intro")
	for v in vehicles:
		if v != null and v.driver() > 0:
			stats["top_speed"] = maxf(stats["top_speed"], absf(v.speed))
const HINTS := ["", "Let go of the couch to deliver it!", "Delivering...", "Tip: look at cargo and press F to strap it down",
	"Put everything in the drop-off zone!", "Let go to deliver it!", "Press G to hand over what's here"]


## Career jobs: everything goes into the drop-off zone (or the apartment), then let go.
func _rules_delivery(delta: float) -> void:
	var total := 0
	var done := 0
	var held := false
	var moving := false
	for it in items:
		if it.junk:
			continue
		total += 1
		if is_delivered(it):
			done += 1
			if not holders_of(it).is_empty():
				held = true
			elif it.linear_velocity.length() > 0.5:
				moving = true
	if done == total and total > 0:
		if held:
			hint = "Let go to deliver it!"
			_zone_timer = 0.0
		elif not moving:
			_zone_timer += delta
			hint = "Delivering..."
			if _zone_timer > 1.5:
				_finish(true)
		return
	_zone_timer = 0.0
	var near: bool = truck != null and (stops.any(func(s: Dictionary) -> bool: return truck.global_position.distance_to(s["at"]) < 30.0) \
		or stops.any(func(s: Dictionary) -> bool: return s.has("berth") and truck.global_position.distance_to(s["berth"]) < 45.0))
	if done > 0 and near:
		hint = "Put everything in the drop-off zone!" if done < total - 1 or time < par_time else "Press G to hand over what's here"
	elif truck != null and truck.driver() == 0 and _strap_tips < 400:
		var loose := 0
		for it in items:
			if not it.junk and not it.strapped and truck.local_cargo_point(it.global_position):
				loose += 1
		if loose >= 2:
			_strap_tips += 1
			hint = "Tip: look at cargo and press F to strap it down"


## G: "that's all we've got" (host decides; needs at least one thing delivered).
func request_hand_over() -> void:
	if multiplayer.is_server():
		_do_hand_over()
	else:
		_c_hand_over.rpc_id(1)


@rpc("any_peer", "reliable")
func _c_hand_over() -> void:
	_do_hand_over()


func _do_hand_over() -> void:
	if job_id == 0 or not is_playing():
		return
	for it in items:
		if not it.junk and is_delivered(it):
			_finish(true)
			return
	dispatch("nothing_here", 4.0)


func _on_rug(it) -> bool:
	var p: Vector3 = it.global_position
	return p.x > Level.RUG_MIN.x and p.x < Level.RUG_MAX.x and p.z > Level.RUG_MIN.z and p.z < Level.RUG_MAX.z and p.y > Level.RUG_MIN.y and p.y < Level.RUG_MAX.y


func _in_apartment(it) -> bool:
	var p: Vector3 = it.global_position
	return p.x > Level.APT_MIN.x and p.x < Level.APT_MAX.x and p.z > Level.APT_MIN.z and p.z < Level.APT_MAX.z and p.y > Level.APT_MIN.y


func _process(delta: float) -> void:
	var t0 := Time.get_ticks_usec()
	_do_process(delta)
	Net.slow(t0, "world frame", 6.0)


func _do_process(delta: float) -> void:
	_shake = maxf(0.0, _shake - delta * 1.2)
	Heaven.drift(Net.now())
	var eye := get_viewport().get_camera_3d()
	if eye != null:
		Folk.tick(delta, eye.global_position, -eye.global_basis.z.normalized())
		if Engine.get_process_frames() % 24 == 0:
			City.wake_flocks(get_tree(), eye.global_position)
	var me = local_player()
	if me != null:
		var lp: Vector3 = me.global_position
		sfx.ambience(lp.x > -12.3 and lp.x < 5.3 and lp.z > -15.3 and lp.z < 0.0, delta)
	# Mrs. Higgins: shakes her fist when angry, looks at the couch, and at you when you come near
	_client_wobble += delta
	if client_model != null and client_model.visible:
		var angry := rage > 30.0 and fmod(_client_wobble, 6.0 - rage * 0.04) < 0.6 + rage * 0.02
		client_model.act("cheer" if state == State.WON else ("scared" if _shake > 0.5 else ("fist" if angry else "stand")))
		client_model.watching = me if me != null and me.global_position.distance_to(client_model.global_position) < 5.0 else (items[0] if items.size() > 0 else null)
	if client_model != null and items.size() > 0:
		var to: Vector3 = items[0].global_position - client_model.global_position
		to.y = 0
		if to.length() > 0.1:
			var target := Basis.looking_at(to.normalized(), Vector3.UP)
			client_model.global_basis = client_model.global_basis.slerp(target, minf(1.0, delta * 2.0))


# ---------------------------------------------------------------- events from items/NPCs (host)

func is_playing() -> bool:
	return state == State.PLAYING


func can_move() -> bool:
	# (the key that closed the counter is still down: it isn't meant for the car as well)
	return not hud.paused and hud.tuner == null and opening == null and Engine.get_physics_frames() > hud.tuner_gone


func mouse_captured() -> bool:
	if Net.covered() or opening != null:
		return false      # (the loading card's still up, or the curtain of another kind)
	return test_mode or Input.mouse_mode == Input.MOUSE_MODE_CAPTURED


func shake_amount() -> float:
	return _shake


func _stats_for(id: int) -> Dictionary:
	var per: Dictionary = stats["per"]
	if not per.has(id):
		per[id] = {"damage": 0.0, "shouts": 0, "slips": 0, "grips_lost": 0, "throws": 0, "bonks": 0}
	return per[id]


func on_item_hit(it, dmg: float, speed: float) -> void:
	if it.junk:
		_event_all("sfx", ["bonk", it.global_position, clampf(-16.0 + speed * 1.5, -16.0, -2.0), randf_range(1.1, 1.5), 0.0])
		return
	if test_mode:
		print("  hit %s dmg %.1f speed %.1f t %.1f rage %.0f" % [it.item_name, dmg, speed, time, rage])
	stats["hits"] += 1
	var fragile: bool = it.fragility >= 2.0
	var snd := Jobs.knock_sound(it.kind, it.fragility)   # (breaking has its own: Item._shatter)
	_event_all("sfx", [snd, it.global_position, clampf(-12.0 + speed * 1.5, -12.0, 2.0), randf_range(0.85, 1.15), minf(0.35, speed * 0.03)])
	var near: bool = it.global_position.distance_to(anchors["client_pos"]) < 45.0
	rage = minf(100.0, rage + dmg * 0.4 * (1.4 if fragile else 1.0) * (1.0 if near else 0.5))
	var blame: Array = holders_of(it)
	if blame.is_empty() and it.last_holder != 0:
		blame = [it.last_holder]
	for id in blame:
		_stats_for(id)["damage"] += dmg / blame.size()
	if _client_cd <= 0.0 and dmg > 2.0:
		_client_cd = 3.0
		if job.get("client", "") == "Mrs. Higgins" and randf() < 0.35:
			client_says("higgins_hit")
		else:
			client_says("client_fragile" if fragile else "client_hit")
	if it.is_broken() and not it.has_meta("announced"):
		it.set_meta("announced", true)
		dispatch("broke", 4.0)
	if rage >= 100.0:
		_finish(false)


func on_item_lost(it) -> void:
	stats["fell"] += 1
	rage = minf(100.0, rage + 15.0)
	dispatch("void", 6.0)


func on_slip(p) -> void:
	_stats_for(p.peer_id)["slips"] += 1
	_event_to(p.peer_id, "slip", [])
	_broadcast_say("player", p.peer_id, "", 0, "slip")


func on_player_hit(p, it, speed: float) -> void:
	var dir: Vector3 = it.linear_velocity
	dir.y = 0.0
	dir = dir.normalized() * minf(7.0, speed * 0.7)
	_stats_for(p.peer_id)["bonks"] += 1
	_event_to(p.peer_id, "bonk", [dir, minf(2.2, 0.6 + speed * 0.12)])
	_event_all("sfx", ["bonk", p.global_position + Vector3(0, 1.2, 0), 0.0, randf_range(0.6, 0.8), 0.0])


func on_karen_left() -> void:
	dispatch("karen_gone", 0.0, true)
	var t := get_tree().create_timer(2.5)
	t.timeout.connect(func(): _event_all("karen_gone", []))


func show_center(text: String, seconds: float = 2.0) -> void:
	voice.note(text, seconds)


## News only the local player needs (a lost grip...): a small note, not speech.
func local_say(_p, text: String) -> void:
	voice.note(text, 2.0)


## Somebody nobody can see (a shopkeeper inside, a neighbour) says a line from a spot: a
## bubble coming out of the wall. (`_vname` is from when people had voices.)
func say_at(pos: Vector3, _vname: String, group: String, who: String, color: Color, idx: int = -1) -> void:
	var anchor := Node3D.new()
	anchor.set_meta("bubble_h", 0.0)
	level_root.add_child(anchor)
	anchor.global_position = pos
	if idx < 0:
		idx = voice.pick(group)
	var secs: float = voice.at(anchor, group, idx % maxi(1, voice.count(group)), who, color, group == "ped_house")
	get_tree().create_timer(secs + 1.0).timeout.connect(anchor.queue_free)


# ---------------------------------------------------------------- endings

func _finish(won: bool) -> void:
	if state != State.PLAYING:
		return
	var r := {"state": State.WON if won else State.LOST, "time": time, "rage": rage}
	var lines: Array = []
	var total := 0.0
	var couch = items[0]
	for it in items:
		if it.junk:
			continue
		var delivered: bool = (_in_apartment(it) if it != couch else won) if job_id == 0 else is_delivered(it)
		var pay: float = it.value * it.condition / 100.0 if delivered else 0.0
		if won:
			total += pay
		lines.append([it.item_name, int(it.condition), delivered, int(pay)])
	var time_bonus := maxf(0.0, par_time - time) * 0.4 if won else 0.0
	total += time_bonus
	# stars: how much of the stuff arrived (and in what state), minus her blood pressure
	var possible := 0.0
	var got := 0.0
	var missing := 0
	for i in lines.size():
		var it = items.filter(func(x): return not x.junk)[i]
		possible += it.value
		got += float(lines[i][3])
		if not lines[i][2]:
			missing += 1
	var quality: float = got / maxf(1.0, possible)
	var stars := clampi(int(round(quality * 5.0 - rage / 35.0)), 1, 5) if won else 0
	# the city sends a bill
	var bill := 0
	var parts: Array = []
	for k in city_damage:
		var n: int = city_damage[k]
		if n > 0:
			bill += n * int(CITY_PRICES[k])
			parts.append("%d %s" % [n, CITY_NAMES[k] + ("s" if n > 1 else "")])
	if bill > 0:
		r["city_bill"] = [", ".join(parts), bill]
		if won:
			total = maxf(0.0, total - bill)
	if int(stats.get("fines", 0)) > 0:
		r["fines"] = [int(stats["tickets"]), int(stats["fines"])]
		total = maxf(0.0, total - int(stats["fines"]))
	r["missing"] = missing
	r["lines"] = lines
	r["time_bonus"] = int(time_bonus)
	r["total"] = int(total)
	r["stars"] = stars
	r["review"] = _review(stars, won)
	r["commentary"] = _commentary()
	r["awards"] = _awards()
	if not won:
		r["reason"] = "Mrs. Higgins called her nephew.\nHe's a lawyer." if job_id == 0 else "%s fired you.\nAnd left a review." % job["client"]
	r["job"] = job_id
	r["job_title"] = job["title"]
	r["won"] = won
	r["par"] = par_time
	r["flips"] = int(stats.get("flips", 0))
	r["sunk"] = int(stats.get("sunk", 0))
	r["broke"] = items.any(func(x): return not x.junk and x.is_broken())
	if won:
		Career.record(job_id, stars, int(total))
	r["career_stars"] = Career.total_stars()
	state = r["state"]
	results = r
	_s_results(r)
	_peers_rpc("_s_results", [r])
	if won:
		client_says("client_result", clampi(stars - 1, 0, 4))
		dispatch("won", 0.0, true)
	else:
		client_says("higgins_fired" if job.get("client", "") == "Mrs. Higgins" else "client_fired")
		dispatch("lost", 0.0, true)


func _review(stars: int, won: bool) -> String:
	var couch = items[0]
	if not won:
		return "\"Fired. FIRED. 0/5\""
	if job_id != 0:
		return _job_review(stars)
	if couch.condition < 5.0:
		return "\"They delivered... something. It used to be a couch. 1/5\""
	if items[1].condition <= 0.0:
		return "\"Lovely boys. The vase is now a mosaic. I will be framing it. %d/5\"" % stars
	if results.get("missing", 0) >= 3 or _missing_now() >= 3:
		return "\"They brought the couch. Just the couch. Where is my VASE? Where are my BOOKS? %d/5\"" % stars
	if city_damage["walls"] > 0:
		return "\"They came in through the neighbour's living room. The WALL of it. %d/5\"" % stars
	if city_total() >= 2:
		return "\"My things arrived fine. The rest of the city did not. %d/5\"" % stars
	var slips := 0
	for v in stats["per"].values():
		slips += v["slips"]
	if slips >= 2:
		return "\"They kept slipping on a banana. Where do they keep FINDING bananas? %d/5\"" % stars
	var by_stars := {
		1: "\"My cat now lives in the fridge. I don't know how that's related. 1/5\"",
		2: "\"Polite, but my walls look like a crime scene. 2/5\"",
		3: "\"The couch arrived. So did several new dents. 3/5\"",
		4: "\"Quick, and only a little bit of screaming. 4/5\"",
		5: "\"Flawless. Suspiciously flawless. Are they even real movers? 5/5\"",
	}
	return by_stars[stars]


func _job_review(stars: int) -> String:
	var key = items[0]
	var broken: Array = []
	for it in items:
		if not it.junk and it.is_broken():
			broken.append(it.item_name)
	if key.is_broken():
		return "\"The %s. THE %s. %d/5\"" % [key.item_name, key.item_name.to_upper(), stars]
	if not broken.is_empty():
		return "\"Everything arrived. Mostly. RIP %s. %d/5\"" % [broken[0], stars]
	if results.get("missing", 0) > 0:
		return "\"Some of my things are still on the old lawn. %d/5\"" % stars
	if city_damage["walls"] > 0:
		return "\"There is a truck-shaped hole on my street now. Lovely movers, though. %d/5\"" % stars
	if city_total() >= 2:
		return "\"My stuff is fine. The neighbourhood is on the news. %d/5\"" % stars
	var by_stars := {
		1: "\"I've seen a tornado move furniture more gently. 1/5\"",
		2: "\"Everything is here. Everything is also scratched. 2/5\"",
		3: "\"Fine. Just fine. Exactly as fine as I expected. 3/5\"",
		4: "\"Fast and friendly! One of them sang the whole time. 4/5\"",
		5: "\"Perfect. I'm telling all my friends. All four of them. 5/5\"",
	}
	return by_stars[stars]


func _missing_now() -> int:
	var n := 0
	for it in items:
		if not it.junk and it != items[0] and not (_in_apartment(it) if job_id == 0 else is_delivered(it)):
			n += 1
	return n


func _commentary() -> String:
	var hit := 0.0
	for it in items:
		hit = maxf(hit, it.biggest_hit)
	var slips := 0
	var lost := 0
	for v in stats["per"].values():
		slips += v["slips"]
		lost += v["grips_lost"]
	if hit > 7.0:
		return "\"AND THE COUCH MEETS THE WALL AT %d KM/H! UNBELIEVABLE! FOLKS, WE HAVE NEVER SEEN ANYTHING LIKE THIS!\"" % int(hit * 3.6)
	if slips > 0:
		return "\"He steps on the banana... HE STEPS ON THE BANANA! A classic! A true classic!\""
	if lost >= 4:
		return "\"They keep dropping it! %d times! Is this teamwork? I don't think this is teamwork!\"" % lost
	if hit > 4.0:
		return "\"A solid bonk there. The client is not amused. The client is NEVER amused.\""
	return "\"Clean, careful, professional. Honestly? Boring. Fire them.\""


func _awards() -> Array:
	var per: Dictionary = stats["per"]
	var out: Array = []
	var best := func(key: String) -> int:
		var top := -1
		var val := 0.0
		for id in per.keys():
			if float(per[id][key]) > val:
				val = float(per[id][key])
				top = id
		return top
	var specs := [
		["damage", "Most Destructive", "%d%% of all damage"],
		["shouts", "Loudest Mover", "%d whistles"],
		["slips", "Banana Victim", "slipped %d times"],
		["grips_lost", "Butterfingers", "dropped things %d times"],
		["throws", "Pro Yeeter", "threw things %d times"],
		["bonks", "Human Crash Mat", "got flattened by furniture %d times"],
	]
	var total_damage := 0.0
	for v in per.values():
		total_damage += v["damage"]
	for s in specs:
		var id: int = best.call(s[0])
		if id < 0 or not Net.roster.has(id):
			continue
		var v: float = per[id][s[0]]
		if s[0] == "damage":
			v = 100.0 * v / maxf(1.0, total_damage)
		var txt: String = s[2] % int(v)
		if int(v) == 1:
			txt = txt.replace(" times", " time").replace(" whistles", " whistle")
		out.append([s[1], Net.roster[id]["name"], txt])
	return out


var _changing := false

## Host, from the buttons: the loading card comes down for everyone, then the same job again
## (or job `next`).
func again(next: int = -1) -> void:
	if not multiplayer.is_server() or _changing:
		return
	_changing = true
	var title := Net.town_title(next if next >= 0 else Net.job_id)
	_peers_rpc("_s_event", ["curtain", [title]])
	await Net.curtain(title)
	_changing = false
	if next >= 0:
		load_job(next)
	else:
		restart()
	Net.lift_curtain()


## Host only: start the level again for everybody.
func restart() -> void:
	if not multiplayer.is_server():
		return
	_peers_rpc("_s_event", ["restart", []])
	Net.flush()   # (they build theirs while we build ours)
	_s_event("restart", [])
	var spawns: Array = anchors["spawns"]
	var i := 0
	for id in players.keys():
		_event_to(id, "teleport", [spawns[i % spawns.size()], anchors["spawn_yaw"]])
		i += 1
		_stats_for(id)
	pass


## Host: switch everybody to another career job (rebuilds the level).
func load_job(id: int) -> void:
	if not multiplayer.is_server():
		return
	Net.job_id = clampi(id, 0, Jobs.count() - 1)
	Net.free_roam = false
	_peers_rpc("_s_job", [Net.job_id])
	restart()


## Host: off the clock. Everyone goes to free roam (the same map, no job).
func load_free_roam() -> void:
	if not multiplayer.is_server():
		return
	Net.free_roam = true
	_peers_rpc("_s_job", [-1])
	restart()


@rpc("authority", "reliable")
func _s_job(id: int) -> void:
	Net.free_roam = id < 0
	if id < 0:
		return
	Net.job_id = id
