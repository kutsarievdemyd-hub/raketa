## A vehicle's engine, heard from where it sits: loops recorded (well, built) at a handful of
## engine speeds (tools/make_engine_sounds.py), cross-faded by rpm, each pitched a little so it
## lands right on it, a bit louder with the foot down. Starts and stops with a short fade.
extends Node3D

const Sfx = preload("res://scripts/sfx.gd")

## The rpm each loop of a kind was made at (their files: assets/audio/engine/<kind>_<rpm>.wav).
const LOOPS := {
	"truck": [650, 850, 1100, 1400, 1700, 2000],
	"train": [400, 520, 650, 780, 900],
	"ship": [320, 420, 540, 660, 800],
	"plane": [1100, 1450, 1850, 2250, 2600],
	"car": [850, 1300, 2000, 2900, 4000, 5200],
	"jet": [25, 45, 70, 100],
	"heli": [200, 300, 400],
	"hum": [60, 95, 150, 220],
	"putt": [750, 1250, 2000, 2900, 3600],
}
static var _streams := {}

var rpm := 650.0
var effort := 0.0      ## 0 coasting .. 1 foot down
var running := false
var volume_db := 0.0
var aboard := false    ## you're in it: as loud from behind it as from the seat
var _unit := 6.0
var _rpms: Array = []
var _players: Array = []
var _fade := 0.0


func setup(kind: String, unit_size: float = 6.0, max_distance: float = 0.0) -> void:
	_rpms = LOOPS.get(kind, LOOPS["truck"])
	_unit = unit_size
	rpm = float(_rpms[0])
	for r in _rpms:
		var p := AudioStreamPlayer3D.new()
		p.stream = _stream(kind, int(r))
		p.unit_size = unit_size
		if max_distance > 0.0:
			p.max_distance = max_distance
		p.volume_db = -80.0
		Sfx.clear_air(p)
		p.doppler_tracking = AudioStreamPlayer3D.DOPPLER_TRACKING_DISABLED
		add_child(p)
		_players.append(p)


static func _stream(kind: String, r: int) -> AudioStream:
	var key := "%s_%d" % [kind, r]
	if not _streams.has(key):
		var s: AudioStreamWAV = load("res://assets/audio/engine/%s.wav" % key)
		s.loop_mode = AudioStreamWAV.LOOP_FORWARD
		s.loop_begin = 0
		s.loop_end = int(round(s.get_length() * s.mix_rate))
		_streams[key] = s
	return _streams[key]


## Nothing to be heard of it any more?
func quiet() -> bool:
	return _fade <= 0.0


func _process(delta: float) -> void:
	_fade = move_toward(_fade, 1.0 if running else 0.0, delta * (2.5 if running else 1.6))
	if _fade <= 0.0:
		for p in _players:
			if p.playing:
				p.stop()
		return
	# the two loops this rpm sits between, and how far along
	var n := _rpms.size()
	var r := clampf(rpm, float(_rpms[0]) * 0.75, float(_rpms[n - 1]) * 1.2)
	var i := 0
	while i < n - 2 and r > float(_rpms[i + 1]):
		i += 1
	var x := clampf((r - float(_rpms[i])) / float(_rpms[i + 1] - _rpms[i]), 0.0, 1.0)
	var effort_db := lerpf(-4.5, 0.0, clampf(effort, 0.0, 1.0))
	for k in n:
		var p: AudioStreamPlayer3D = _players[k]
		var w := 0.0
		if k == i:
			w = cos(x * PI * 0.5)
		elif k == i + 1:
			w = sin(x * PI * 0.5)
		w *= _fade
		if w < 0.003:
			if p.playing:
				p.stop()
			continue
		if not p.playing:
			p.play(randf() * p.stream.get_length())
		p.unit_size = _unit * (2.4 if aboard else 1.0)
		p.pitch_scale = clampf(r / float(_rpms[k]), 0.5, 2.0)
		p.volume_db = volume_db + effort_db + linear_to_db(w)
