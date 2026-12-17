## Sound effects synthesized at startup (no audio files needed).
## play() is 2D (UI / your own body), play_at() is positional 3D audio.
extends Node

const RATE := 22050

var _sounds: Dictionary = {}
var _players2d: Array = []
var _players3d: Array = []
var _n2 := 0
var _n3 := 0


func _ready() -> void:
	add_to_group("sfx")
	for i in 8:
		var p := AudioStreamPlayer.new()
		add_child(p)
		_players2d.append(p)
	for i in 16:
		var p := AudioStreamPlayer3D.new()
		p.unit_size = 6.0
		p.max_distance = 40.0
		add_child(p)
		_players3d.append(p)
	_build()


func _build() -> void:
	_sounds["bonk"] = _make(0.3, func(t: float) -> float:
		var f := lerpf(150.0, 50.0, t / 0.3)
		return (sin(TAU * f * t) * 0.9 + randf_range(-0.35, 0.35)) * exp(-t * 13.0))
	_sounds["thud"] = _make(0.2, func(t: float) -> float:
		return (sin(TAU * 65.0 * t) + randf_range(-0.25, 0.25)) * exp(-t * 18.0) * 0.8)
	_sounds["clink"] = _make(0.5, func(t: float) -> float:
		return (sin(TAU * 2100.0 * t) * 0.5 + sin(TAU * 3170.0 * t) * 0.3) * exp(-t * 9.0))
	_sounds["crash"] = _make(0.9, func(t: float) -> float:
		var n := randf_range(-1.0, 1.0)
		return (n * 0.6 + sin(TAU * 2600.0 * t) * 0.2 * randf()) * exp(-t * 5.0))
	_sounds["jump"] = _make(0.14, func(t: float) -> float:
		return sin(TAU * lerpf(260.0, 520.0, t / 0.14) * t) * 0.3 * (1.0 - t / 0.14))
	_sounds["land"] = _make(0.12, func(t: float) -> float:
		return randf_range(-1.0, 1.0) * 0.35 * exp(-t * 35.0))
	_sounds["step"] = _make(0.07, func(t: float) -> float:
		return (randf_range(-1.0, 1.0) * 0.25 + sin(TAU * 120.0 * t) * 0.3) * exp(-t * 60.0))
	_sounds["grab"] = _make(0.09, func(t: float) -> float:
		return sin(TAU * lerpf(500.0, 800.0, t / 0.09) * t) * 0.25 * (1.0 - t / 0.09))
	_sounds["release"] = _make(0.09, func(t: float) -> float:
		return sin(TAU * lerpf(700.0, 380.0, t / 0.09) * t) * 0.2 * (1.0 - t / 0.09))
	_sounds["whoosh"] = _make(0.35, func(t: float) -> float:
		return randf_range(-1.0, 1.0) * 0.4 * sin(PI * t / 0.35))
	_sounds["slip"] = _make(0.5, func(t: float) -> float:
		return sin(TAU * lerpf(900.0, 140.0, t / 0.5) * t) * 0.4 * (1.0 - t / 0.5))
	_sounds["honk"] = _make(0.6, func(t: float) -> float:
		var v := signf(sin(TAU * 392.0 * t)) * 0.18 + signf(sin(TAU * 494.0 * t)) * 0.18
		return v * minf(1.0, t * 40.0) * minf(1.0, (0.6 - t) * 20.0))
	# the truck radio keying up: a click and a burst of hiss
	_sounds["radio_on"] = _make(0.16, func(t: float) -> float:
		var click := sin(TAU * 1800.0 * t) * 0.5 * exp(-t * 300.0)
		return click + randf_range(-1.0, 1.0) * 0.22 * exp(-t * 18.0))
	_sounds["crunch"] = _make(0.8, func(t: float) -> float:
		return (randf_range(-1.0, 1.0) * 0.7 + sin(TAU * 90.0 * t) * 0.4) * exp(-t * 6.0))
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
	# city ambience: a low traffic rumble, a far-off horn, and birds now and then
	var amb_len := 9.0
	var rum := [0.0, 0.0]
	var chirps: Array = []
	var crng := RandomNumberGenerator.new()
	crng.seed = 42
	for i in 6:
		chirps.append([crng.randf_range(0.3, amb_len - 0.6), crng.randf_range(2600.0, 4200.0), crng.randi_range(2, 4)])
	var amb := _make(amb_len, func(t: float) -> float:
		rum[0] = lerpf(rum[0], randf_range(-1.0, 1.0), 0.02)
		rum[1] = lerpf(rum[1], rum[0], 0.05)
		var v: float = rum[1] * 3.0 * (0.75 + 0.25 * sin(TAU * t / amb_len))
		for c in chirps:
			var dt: float = t - c[0]
			if dt > 0.0 and dt < 0.09 * c[2]:
				var k := fmod(dt, 0.09) / 0.09
				v += sin(TAU * (c[1] + 900.0 * k) * dt) * 0.12 * sin(PI * k)
		# fade the loop seam
		var edge := minf(t, amb_len - t)
		return v * minf(1.0, 0.6 + edge * 2.0))
	amb.loop_mode = AudioStreamWAV.LOOP_FORWARD
	amb.loop_end = int(amb_len * RATE)
	_sounds["ambience"] = amb
	_sounds["clang"] = _make(0.7, func(t: float) -> float:
		return (sin(TAU * 523.0 * t) * 0.4 + sin(TAU * 1347.0 * t) * 0.25 + sin(TAU * 2213.0 * t) * 0.15 + randf_range(-0.2, 0.2) * exp(-t * 40.0)) * exp(-t * 6.0))
	_sounds["shatter"] = _make(1.1, func(t: float) -> float:
		var tinkle := 0.0
		for k in 4:
			var tk := 0.08 + k * 0.17
			if t > tk:
				tinkle += sin(TAU * (2400.0 + k * 730.0) * (t - tk)) * exp(-(t - tk) * 22.0) * 0.25
		return randf_range(-1.0, 1.0) * 0.6 * exp(-t * 9.0) + tinkle)
	_sounds["rattle"] = _make(0.35, func(t: float) -> float:
		return randf_range(-1.0, 1.0) * 0.35 * (0.5 + 0.5 * signf(sin(TAU * 28.0 * t))) * exp(-t * 7.0))
	_sounds["door"] = _make(0.25, func(t: float) -> float:
		return (sin(TAU * 110.0 * t) * 0.6 + randf_range(-0.3, 0.3)) * exp(-t * 22.0))
	# engine: a seamless one-second loop (all partials are whole Hz)
	var eng := _make(1.0, func(t: float) -> float:
		var v := sin(TAU * 55.0 * t) * 0.35 + sin(TAU * 110.0 * t) * 0.2 + signf(sin(TAU * 27.0 * t)) * 0.12
		return v * (0.8 + 0.2 * sin(TAU * 9.0 * t)))
	eng.loop_mode = AudioStreamWAV.LOOP_FORWARD
	eng.loop_end = RATE
	_sounds["engine"] = eng
	_sounds["drill"] = _make(2.4, func(t: float) -> float:
		var buzz := signf(sin(TAU * 95.0 * t)) * 0.22 + sin(TAU * 1900.0 * t) * 0.07
		return buzz * (0.6 + 0.4 * sin(TAU * 6.0 * t)) * minf(1.0, (2.4 - t) * 4.0))
	_sounds["achoo"] = _make(0.55, func(t: float) -> float:
		if t < 0.2:
			return sin(TAU * lerpf(350.0, 520.0, t / 0.2) * t) * 0.3
		return randf_range(-1.0, 1.0) * 0.6 * exp(-(t - 0.2) * 8.0))
	_sounds["meow"] = _make(0.42, func(t: float) -> float:
		var k := t / 0.42
		var f := 620.0 + 520.0 * sin(PI * k)
		var v := sin(TAU * f * t) + 0.4 * sin(TAU * f * 2.0 * t)
		return v * 0.22 * sin(PI * k))
	_sounds["win"] = _make(1.1, func(t: float) -> float:
		var notes := [523.0, 659.0, 784.0, 1047.0, 1319.0]
		var n: int = mini(int(t / 0.18), 4)
		return (sin(TAU * notes[n] * t) + 0.3 * sin(TAU * notes[n] * 2.0 * t)) * 0.25 * exp(-fmod(t, 0.18) * 4.0))
	_sounds["lose"] = _make(1.2, func(t: float) -> float:
		var notes := [392.0, 370.0, 349.0, 233.0]
		var n: int = mini(int(t / 0.3), 3)
		return signf(sin(TAU * notes[n] * t)) * 0.12 * (1.0 - fmod(t, 0.3) * 2.0))
	_sounds["ding"] = _make(0.6, func(t: float) -> float:
		return (sin(TAU * 1320.0 * t) + 0.5 * sin(TAU * 1980.0 * t)) * 0.22 * exp(-t * 5.0))
	_sounds["cash"] = _make(0.5, func(t: float) -> float:
		var f := 1500.0 if t < 0.1 else 2200.0
		return sin(TAU * f * t) * 0.25 * exp(-fmod(t, 0.1) * 12.0) + randf_range(-1, 1) * 0.1 * exp(-t * 10.0))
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
	p.global_position = pos
	p.play()
