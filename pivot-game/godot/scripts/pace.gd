## Keeps the game smooth on whatever machine it runs: measures how long the graphics card takes for
## a picture and, when that's longer than the screen can wait, draws the 3D part a little smaller
## (FSR sharpens it back up; menus and text stay as sharp as ever). When there's time to spare it
## goes back up. A few steps only, and seldom: every change means new buffers for the picture.
## The first time in a town on a graphics card it also finds out which quality level the card is up to.
extends Node

const STEPS := [0.5, 0.58, 0.67, 0.75, 0.83, 0.91, 1.0]
const FIXED := 0.3            # the share of the card's work that doesn't depend on the picture's size
const COST := [0.36, 0.62, 1.0, 1.4]        # what the levels cost the card, against High
const DRAWS := [0.55, 0.75, 1.0, 1.25]      # and the processor, for telling the card what to draw
const LEAST := [0.5, 0.58, 0.72, 1.0]       # any smaller, and the level below at more pixels looks better
const LEAST_2 := [0.5, 0.5, 0.58, 0.67]     # (FSR 2 makes more of a small picture)

var on := false
var step := STEPS.size() - 1
var tight := false            # it's down to very few pixels: the dearest effects are off too (world.gd: apply_strain)
var gpu := 0.0                # ms, smoothed
var cpu := 0.0                # what telling the card takes the processor
var game := 0.0               # what the game itself takes it: physics, people, traffic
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
var _began := 0               # when this frame's work began (us; 0: it hasn't)
var _game_now := 0.0


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	_vp = get_tree().root.get_viewport_rid()
	RenderingServer.viewport_set_measure_render_time(_vp, true)
	get_tree().physics_frame.connect(_begin)
	get_tree().process_frame.connect(_begin)
	RenderingServer.frame_pre_draw.connect(func() -> void:
		if _began > 0:
			_game_now = (Time.get_ticks_usec() - _began) / 1000.0
		_began = 0)


func _begin() -> void:
	if _began == 0:
		_began = Time.get_ticks_usec()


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
	var k := sqrt((1.3e6 if Net.steadied() else 2.6e6) / maxf(px, 1.0))
	var best := 0
	for i in STEPS.size():
		if STEPS[i] <= k + 0.02:
			best = i
	return maxi(best, 2)


## Behind the loading card, everything being ready: how long does this machine take for a picture of the
## town at full size? The best level it can hold is picked from that, and kept for this card.
func tune(world: Node) -> void:
	var tree := get_tree()
	var was: int = Net.gfx
	var keep := on
	on = false
	Net.set_scale(1.0)
	# (a card dozes while there's little to do: it gets a moment to wake up)
	for i in 24:
		await tree.process_frame
	var g: Array[float] = []
	var c: Array[float] = []
	for i in 15:
		await tree.process_frame
		g.append(RenderingServer.viewport_get_measured_render_time_gpu(_vp))
		c.append(RenderingServer.viewport_get_measured_render_time_cpu(_vp) + RenderingServer.get_frame_setup_time_cpu())
	g.sort()
	c.sort()
	if g[7] > 0.05:
		Net.gfx = fits(g[7] / COST[was], c[7] / DRAWS[was], budget, Net.steady and not small_card())
		Net.gfx_for = RenderingServer.get_video_adapter_name()
		Net.save_settings()
		print("PACE %s: %.1f ms for a picture on %s (processor %.1f) -> %s" % [Net.gfx_for, g[7], Net.GFX_NAMES[was], c[7], Net.GFX_NAMES[Net.gfx]])
	if Net.gfx != was:
		if is_instance_valid(world):
			world.apply_gfx()
		await Net.warm.look_round(world, 6.0)      # (other settings, other programs)
	Net.auto_step = -1
	on = keep
	if on:
		start(true)


## The best level for a machine whose card takes `ms` for a picture on High at full size, and whose
## processor needs `draws` ms to tell it what to draw.
static func fits(ms: float, draws: float, room: float, steady := false) -> int:
	for q in [3, 2, 1]:
		var least: float = LEAST_2[q] if steady else LEAST[q]
		var may := room if least > 0.75 or steady and q == 3 else maxf(room, 13.3)
		if ms * COST[q] * (FIXED + (1.0 - FIXED) * least * least) <= may * 0.9 and draws * DRAWS[q] <= maxf(room, 13.3) * 0.7:
			return q
	return 0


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
	game = lerpf(game, minf(_game_now, 200.0), k)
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
	if tight != (step <= (0 if Net.steadied() else 1)):
		tight = not tight
		get_tree().call_group("world", "apply_strain")


func report() -> String:
	var s := "%d FPS  ·  card %.1f ms  ·  processor %.1f ms (game %.1f, drawing %.1f)  ·  slowest %d ms" % [Engine.get_frames_per_second(), gpu,
		game + cpu, game, cpu, worst]
	var w := DisplayServer.window_get_size()
	var k := get_tree().root.scaling_3d_scale
	return s + "\n%d x %d (%d%%)  ·  %s  ·  %s" % [w.x * k, w.y * k, roundi(k * 100.0), Net.GFX_NAMES[Net.gfx], RenderingServer.get_video_adapter_name()]


## Is this the small card that's built into the processor? Laptops often have a big one as well, and Windows may
## have picked the wrong one.
static func small_card() -> bool:
	return RenderingServer.get_video_adapter_type() == RenderingDevice.DEVICE_TYPE_INTEGRATED_GPU


## What's holding it back, in words (for the settings page).
func verdict() -> String:
	if frame <= budget * 1.12:
		return "Smooth. Nothing is holding it back."
	if gpu > maxf(game + cpu, budget * 0.9) and small_card():
		return "The game is on this computer's small graphics card. Has it got a big one? Windows Settings, System, Display, Graphics: add Fragile Movers, High performance."
	if gpu > maxf(game + cpu, budget * 0.9):
		return "The graphics card is the limit right now: a lower Quality helps most."
	if game + cpu > budget * 0.9:
		return "The processor is the limit right now: a lower Quality draws less and helps a little."
	return "Something else on this computer is busy right now."
