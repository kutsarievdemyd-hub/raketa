## Sound effects: hits, glass, rubble, horns and steps from files (tools/make_sfx.py makes them),
## little blips and hisses synthesized at startup.
## play() is 2D (UI / your own body), play_at() is positional 3D audio.
extends Node

const RATE := 22050

## name -> how many takes there are (assets/audio/sfx/<name>_<take>.wav): one at random each time.
const TAKES := {"crash": 3, "crunch": 4, "shatter": 3, "clang": 3, "clink": 3, "thud": 4, "bonk": 3, "step": 5, "land": 2,
	"door": 2, "rattle": 2, "whoosh": 2, "honk": 1, "airhorn": 1, "drill": 1, "cash": 1, "win": 1, "lose": 1, "meow": 1,
	"ambience": 1, "boom": 3, "fire": 1, "punch": 3, "woof": 3, "siren": 1, "chimes": 1, "burner": 1, "rustle": 3,
	"hydraulic": 1, "beeper": 1, "screech": 3, "spray": 1, "whistle": 3,
	"ahooga": 1, "cucaracha": 1, "haircut": 1, "moo": 1, "goat": 1, "ghost": 1, "quack": 1, "doorbell": 1, "trombone": 1,
	"baa": 3, "oink": 3, "neigh": 2, "cluck": 4, "goose": 3, "gull": 3, "penguin": 3, "ring": 1, "snore": 1, "plug": 1, "boing": 3, "bell": 1, "glug": 1, "paddle": 4}

var _sounds: Dictionary = {}
var _players2d: Array = []
var _players3d: Array = []
var _n2 := 0
var _n3 := 0


func _ready() -> void:
	add_to_group("sfx")
	if AudioServer.get_bus_effect_count(0) == 0:
		# five things breaking at once used to crackle: the loudest peaks are held down instead
		var lim := AudioEffectHardLimiter.new()
		lim.ceiling_db = -0.5
		AudioServer.add_bus_effect(0, lim)
		# (with your head under water)
		var dull := AudioEffectLowPassFilter.new()
		dull.cutoff_hz = 620.0
		dull.resonance = 0.4
		dull.db = AudioEffectFilter.FILTER_12DB
		AudioServer.add_bus_effect(0, dull)
		AudioServer.set_bus_effect_enabled(0, 1, false)
	for i in 8:
		var p := AudioStreamPlayer.new()
		add_child(p)
		_players2d.append(p)
	for i in 24:
		var p := AudioStreamPlayer3D.new()
		p.unit_size = 6.0
		clear_air(p)
		add_child(p)
		_players3d.append(p)
	_build()


## Distance (and every dB below full volume) takes the edge off a sound: by default so much of it
## that quiet knocks came out as if from under a blanket.
static func clear_air(p: AudioStreamPlayer3D) -> void:
	p.attenuation_filter_cutoff_hz = 7000.0
	p.attenuation_filter_db = -9.0


func _build() -> void:
	for id in TAKES:
		var takes: Array = []
		for k in int(TAKES[id]):
			takes.append(load("res://assets/audio/sfx/%s_%d.wav" % [id, k]))
		if takes.size() == 1:
			_sounds[id] = takes[0]
			continue
		var any := AudioStreamRandomizer.new()
		any.playback_mode = AudioStreamRandomizer.PLAYBACK_RANDOM_NO_REPEATS
		any.random_pitch = 1.04
		any.random_volume_offset_db = 1.0
		for w in takes:
			any.add_stream(-1, w)
		_sounds[id] = any
	for id in ["ambience", "fire", "siren", "burner", "hydraulic", "spray"]:
		var amb: AudioStreamWAV = _sounds[id]
		amb.loop_mode = AudioStreamWAV.LOOP_FORWARD
		amb.loop_end = int(round(amb.get_length() * amb.mix_rate))
	_sounds["jump"] = _make(0.14, func(t: float) -> float:
		return sin(TAU * lerpf(260.0, 520.0, t / 0.14) * t) * 0.3 * (1.0 - t / 0.14))
	_sounds["grab"] = _make(0.09, func(t: float) -> float:
		return sin(TAU * lerpf(500.0, 800.0, t / 0.09) * t) * 0.25 * (1.0 - t / 0.09))
	_sounds["release"] = _make(0.09, func(t: float) -> float:
		return sin(TAU * lerpf(700.0, 380.0, t / 0.09) * t) * 0.2 * (1.0 - t / 0.09))
	_sounds["slip"] = _make(0.5, func(t: float) -> float:
		return sin(TAU * lerpf(900.0, 140.0, t / 0.5) * t) * 0.4 * (1.0 - t / 0.5))
	# the truck radio keying up: a click and a burst of hiss
	_sounds["radio_on"] = _make(0.16, func(t: float) -> float:
		var click := sin(TAU * 1800.0 * t) * 0.5 * exp(-t * 300.0)
		return click + randf_range(-1.0, 1.0) * 0.22 * exp(-t * 18.0))
	# a loop: rushing water (low-passed noise with a slow swell)
	var lp := [0.0, 0.0]
	var water := _make(2.0, func(t: float) -> float:
		lp[0] = lerpf(lp[0], randf_range(-1.0, 1.0), 0.18)
		lp[1] = lerpf(lp[1], randf_range(-1.0, 1.0), 0.6)
		return (lp[0] * 1.4 + lp[1] * 0.25) * (0.8 + 0.2 * sin(TAU * 1.5 * t)))
	water.loop_mode = AudioStreamWAV.LOOP_FORWARD
	water.loop_end = int(2.0 * RATE)
	_sounds["water"] = water
	# something big hits the sea: a whump of white water and a bloop
	var sp := [0.0]
	_sounds["splash"] = _make(1.3, func(t: float) -> float:
		sp[0] = lerpf(sp[0], randf_range(-1.0, 1.0), 0.35)
		var bloop := sin(TAU * (190.0 - 130.0 * minf(t * 4.0, 1.0)) * t) * exp(-t * 8.0) * 0.55
		return sp[0] * 1.7 * exp(-t * 3.0) * minf(1.0, t * 60.0) + bloop)
	# an extinguisher letting go: a long hiss with sputters
	var hs := [0.0]
	_sounds["hiss"] = _make(3.2, func(t: float) -> float:
		hs[0] = lerpf(hs[0], randf_range(-1.0, 1.0), 0.75)
		var sputter := 0.75 + 0.25 * signf(sin(TAU * 7.0 * t))
		return hs[0] * 0.55 * sputter * minf(1.0, t * 30.0) * minf(1.0, (3.2 - t) * 2.0))
	_sounds["achoo"] = _make(0.55, func(t: float) -> float:
		if t < 0.2:
			return sin(TAU * lerpf(350.0, 520.0, t / 0.2) * t) * 0.3
		return randf_range(-1.0, 1.0) * 0.6 * exp(-(t - 0.2) * 8.0))
	_sounds["ding"] = _make(0.6, func(t: float) -> float:
		return (sin(TAU * 1320.0 * t) + 0.5 * sin(TAU * 1980.0 * t)) * 0.22 * exp(-t * 5.0))
	# two fingers, very loud: what the crew does instead of talking (fweet... FWEEEET)
	_sounds["whistle"] = _make(0.8, func(t: float) -> float:
		var ph := 0.0
		var a := 0.0
		if t < 0.17:
			ph = 2300.0 * t + 0.5 * 3800.0 * t * t
			a = minf(1.0, t * 70.0) * minf(1.0, (0.17 - t) * 45.0)
		elif t >= 0.23:
			var u := t - 0.23
			var r := minf(u, 0.16)
			ph = 2650.0 * r + 0.5 * 3700.0 * r * r + 3242.0 * maxf(0.0, u - 0.16) + 5.0 * sin(TAU * 7.0 * u) / TAU
			a = minf(1.0, u * 55.0) * minf(1.0, (0.8 - t) * 11.0)
		return (sin(TAU * ph) * 0.34 + sin(TAU * ph * 2.0) * 0.04 + randf_range(-1.0, 1.0) * 0.03) * a)
	# a speech bubble popping up: tiny, soft
	_sounds["pop"] = _make(0.08, func(t: float) -> float:
		return sin(TAU * (520.0 * t + 0.5 * 9000.0 * t * t)) * 0.42 * minf(1.0, t * 900.0) * exp(-t * 42.0))
	# the phone buzzing in your pocket: the client has something to say
	_sounds["buzz"] = _make(0.48, func(t: float) -> float:
		var u := t if t < 0.18 else t - 0.27
		if u < 0.0 or u > 0.18:
			return 0.0
		var a := minf(1.0, u * 120.0) * minf(1.0, (0.18 - u) * 120.0)
		return (signf(sin(TAU * 165.0 * t)) * 0.10 + sin(TAU * 330.0 * t) * 0.08) * (0.75 + 0.25 * sin(TAU * 32.0 * t)) * a)


func _make(seconds: float, gen: Callable) -> AudioStreamWAV:
	var n := int(seconds * RATE)
	var data := PackedByteArray()
	data.resize(n * 2)
	for i in n:
		var v: float = gen.call(float(i) / RATE)
		data.encode_s16(i * 2, int(clampf(v, -1.0, 1.0) * 32000.0))
	var w := AudioStreamWAV.new()
	w.format = AudioStreamWAV.FORMAT_16_BITS
	w.mix_rate = RATE
	w.stereo = false
	w.data = data
	return w


var _amb: AudioStreamPlayer

## Outdoor city sound; quieter indoors.
func ambience(indoors: bool, delta: float) -> void:
	if _amb == null:
		_amb = AudioStreamPlayer.new()
		_amb.stream = _sounds.get("ambience")
		_amb.volume_db = -40.0
		add_child(_amb)
		_amb.play()
	var target := -26.0 if indoors else -13.0
	_amb.volume_db = move_toward(_amb.volume_db, target, delta * 12.0)


func muffle(on: bool) -> void:
	if AudioServer.get_bus_effect_count(0) > 1:
		AudioServer.set_bus_effect_enabled(0, 1, on)


func stream(id: String) -> AudioStream:
	return _sounds.get(id)


func play(id: String, volume_db: float = 0.0, pitch: float = 1.0) -> void:
	if not _sounds.has(id):
		return
	var p: AudioStreamPlayer = _players2d[_n2]
	_n2 = (_n2 + 1) % _players2d.size()
	p.stream = _sounds[id]
	p.volume_db = volume_db
	p.pitch_scale = pitch
	p.play()


func play_at(id: String, pos: Vector3, volume_db: float = 0.0, pitch: float = 1.0) -> void:
	if not _sounds.has(id):
		return
	var p: AudioStreamPlayer3D = _players3d[_n3]
	_n3 = (_n3 + 1) % _players3d.size()
	p.stream = _sounds[id]
	p.volume_db = volume_db
	p.pitch_scale = pitch
	p.max_distance = 40.0 + maxf(0.0, volume_db) * 9.0   # (a wall coming down carries further than a cup)
	p.global_position = pos
	p.play()
