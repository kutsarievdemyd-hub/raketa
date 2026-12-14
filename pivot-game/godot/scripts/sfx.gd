## Sound effects generated from math at startup, so the prototype needs no audio files.
extends Node

const RATE := 22050

var _sounds: Dictionary = {}
var _players: Array = []
var _next: int = 0


func _ready() -> void:
	for i in 8:
		var p := AudioStreamPlayer.new()
		add_child(p)
		_players.append(p)
	_sounds["bonk"] = _make(0.28, func(t: float, _i: int) -> float:
		var f := lerpf(140.0, 55.0, t / 0.28)
		return (sin(TAU * f * t) * 0.9 + randf_range(-0.3, 0.3)) * exp(-t * 14.0))
	_sounds["thud"] = _make(0.18, func(t: float, _i: int) -> float:
		return (sin(TAU * 70.0 * t) + randf_range(-0.2, 0.2)) * exp(-t * 20.0) * 0.8)
	_sounds["jump"] = _make(0.14, func(t: float, _i: int) -> float:
		return sin(TAU * lerpf(300.0, 650.0, t / 0.14) * t) * 0.35 * (1.0 - t / 0.14))
	_sounds["grab"] = _make(0.07, func(t: float, _i: int) -> float:
		return signf(sin(TAU * 520.0 * t)) * 0.18 * (1.0 - t / 0.07))
	_sounds["slip"] = _make(0.45, func(t: float, _i: int) -> float:
		return sin(TAU * lerpf(900.0, 160.0, t / 0.45) * t) * 0.4 * (1.0 - t / 0.45))
	_sounds["drill"] = _make(1.4, func(t: float, _i: int) -> float:
		var buzz: float = signf(sin(TAU * 95.0 * t)) * 0.25 + sin(TAU * 1900.0 * t) * 0.08
		return buzz * (0.6 + 0.4 * sin(TAU * 7.0 * t)) * minf(1.0, (1.4 - t) * 5.0))
	_sounds["achoo"] = _make(0.4, func(t: float, _i: int) -> float:
		var a := randf_range(-1.0, 1.0) * 0.5
		if t < 0.12:
			a = sin(TAU * 420.0 * t) * 0.3
		return a * exp(-maxf(0.0, t - 0.12) * 9.0))
	_sounds["meow"] = _make(0.38, func(t: float, _i: int) -> float:
		var k := t / 0.38
		var f := 650.0 + 500.0 * sin(PI * k)
		return sin(TAU * f * t) * 0.3 * sin(PI * k))
	_sounds["win"] = _make(0.9, func(t: float, _i: int) -> float:
		var notes := [523.0, 659.0, 784.0, 1047.0]
		var n: int = mini(int(t / 0.2), 3)
		return sin(TAU * notes[n] * t) * 0.3 * (1.0 - fmod(t, 0.2) * 2.0))
	_sounds["lose"] = _make(1.0, func(t: float, _i: int) -> float:
		var notes := [392.0, 370.0, 349.0, 262.0]
		var n: int = mini(int(t / 0.25), 3)
		return signf(sin(TAU * notes[n] * t)) * 0.15 * (1.0 - fmod(t, 0.25) * 2.0))
	_sounds["ding"] = _make(0.5, func(t: float, _i: int) -> float:
		return sin(TAU * 1320.0 * t) * 0.3 * exp(-t * 6.0))


func _make(seconds: float, gen: Callable) -> AudioStreamWAV:
	var n := int(seconds * RATE)
	var data := PackedByteArray()
	data.resize(n * 2)
	for i in n:
		var v: float = gen.call(float(i) / RATE, i)
		data.encode_s16(i * 2, int(clampf(v, -1.0, 1.0) * 32000.0))
	var w := AudioStreamWAV.new()
	w.format = AudioStreamWAV.FORMAT_16_BITS
	w.mix_rate = RATE
	w.stereo = false
	w.data = data
	return w


func play(id: String, volume_db: float = 0.0, pitch: float = 1.0) -> void:
	if not _sounds.has(id):
		return
	var p: AudioStreamPlayer = _players[_next]
	_next = (_next + 1) % _players.size()
	p.stream = _sounds[id]
	p.volume_db = volume_db
	p.pitch_scale = pitch
	p.play()
