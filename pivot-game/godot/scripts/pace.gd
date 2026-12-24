## Keeps the game smooth on whatever machine it runs: measures how long the graphics card takes for
## a picture and, when that's longer than the screen can wait, draws the 3D part a little smaller
## (FSR sharpens it back up; menus and text stay as sharp as ever). When there's time to spare it
## goes back up. A few steps only, and seldom: every change means new buffers for the picture.
extends Node

const STEPS := [0.5, 0.58, 0.67, 0.75, 0.83, 0.91, 1.0]
const FIXED := 0.3            # the share of the card's work that doesn't depend on the picture's size

var on := false
var step := STEPS.size() - 1
var gpu := 0.0                # ms, smoothed
var cpu := 0.0
var frame := 0.0
var worst := 0.0              # the longest frame of the last few seconds
var budget := 16.0            # ms the card may take

var _vp: RID
var _seen := 0                # pictures measured since the last change
var _over := 0.0
var _spare := 0.0
var _rest := 0.0              # don't touch anything for this long
var _up_at := -999.0          # when it last went up, and to what
var _ceiling := STEPS.size() - 1
var _ceiling_till := 0.0
var _clock := 0.0
var _worst_t := 0.0
var _worst_now := 0.0


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	_vp = get_tree().root.get_viewport_rid()
	RenderingServer.viewport_set_measure_render_time(_vp, true)


## Settings were changed, or the game has just started: from here on by itself, or not.
func start(auto: bool) -> void:
	on = auto
	_rest = 2.0
	_over = 0.0
	_spare = 0.0
	_ceiling = STEPS.size() - 1
	budget = budget_for(DisplayServer.screen_get_refresh_rate(DisplayServer.window_get_current_screen()))
	if auto:
		step = clampi(Net.auto_step, 0, STEPS.size() - 1) if Net.auto_step >= 0 else first_guess(DisplayServer.window_get_size())
		_apply()


## How long the card may take: as long as the screen shows one picture; on a fast screen a rate
## between 90 and the most it can do is fine, and looks better sharp than hurried.
static func budget_for(hz: float) -> float:
	if hz < 30.0:
		hz = 60.0
	return 1000.0 / minf(hz, 95.0)


## Before anything is measured: about two and a half million pixels.
static func first_guess(size: Vector2i) -> int:
	var px := float(size.x) * float(size.y)
	var k := sqrt(2.6e6 / maxf(px, 1.0))
	var best := 0
	for i in STEPS.size():
		if STEPS[i] <= k + 0.02:
			best = i
	return maxi(best, 2)


## What the card would take at another step, going by what it takes now.
static func guess(now: float, from: int, to: int) -> float:
	var a: float = STEPS[from]
	var b: float = STEPS[to]
	return now * (FIXED + (1.0 - FIXED) * b * b) / (FIXED + (1.0 - FIXED) * a * a)


func _process(delta: float) -> void:
	_clock += delta
	var g := RenderingServer.viewport_get_measured_render_time_gpu(_vp)
	var c := RenderingServer.viewport_get_measured_render_time_cpu(_vp) + RenderingServer.get_frame_setup_time_cpu()
	var k := minf(1.0, delta * 3.0)
	gpu = lerpf(gpu, minf(g, 200.0), k)
	cpu = lerpf(cpu, minf(c, 200.0), k)
	frame = lerpf(frame, minf(delta * 1000.0, 200.0), k)
	_worst_now = maxf(_worst_now, delta * 1000.0)
	_worst_t += delta
	if _worst_t > 3.0:
		worst = _worst_now
		_worst_now = 0.0
		_worst_t = 0.0
	if not on:
		return
	if _rest > 0.0:
		_rest -= delta
		_seen = 0
		return
	_seen += 1
	if _seen < 20 or gpu <= 0.05 or get_tree().paused:
		return
	var to := decide(delta)
	if to != step:
		if to > step:
			_up_at = _clock
		elif _clock - _up_at < 25.0:
			# (it went up and couldn't hold it: not again for a good while)
			_ceiling = to
			_ceiling_till = _clock + 90.0
		step = to
		Net.auto_step = step
		_apply()
		_over = 0.0
		_spare = 0.0
		_rest = 2.5


## The step to be at, from what's been measured.
func decide(delta: float) -> int:
	if _clock > _ceiling_till:
		_ceiling = STEPS.size() - 1
	if gpu > allowed(step) * 0.98:
		_over += delta
		_spare = 0.0
	else:
		_over = maxf(0.0, _over - delta)
		var next := mini(step + 1, _ceiling)
		if next > step and guess(gpu, step, next) < budget * 0.88:
			_spare += delta
		else:
			_spare = 0.0
	if _over > 0.8 and step > 0:
		# down to where it fits
		var to := step - 1
		while to > 0 and guess(gpu, step, to) > allowed(to) * 0.9:
			to -= 1
		return to
	if _spare > 5.0:
		return mini(step + 1, _ceiling)
	return step


## At three quarters of the size and below, some 75 pictures a second will do.
func allowed(at: int) -> float:
	return budget if at > 3 else maxf(budget, 13.3)


func _apply() -> void:
	Net.set_scale(STEPS[step])


func report() -> String:
	var s := "%d FPS  ·  card %.1f ms  ·  processor %.1f ms  ·  slowest %d ms" % [Engine.get_frames_per_second(), gpu,
		cpu + Performance.get_monitor(Performance.TIME_PROCESS) * 1000.0, worst]
	var w := DisplayServer.window_get_size()
	var k := get_tree().root.scaling_3d_scale
	return s + "\n%d x %d (%d%%)  ·  %s  ·  %s" % [w.x * k, w.y * k, roundi(k * 100.0), Net.GFX_NAMES[Net.gfx], RenderingServer.get_video_adapter_name()]
