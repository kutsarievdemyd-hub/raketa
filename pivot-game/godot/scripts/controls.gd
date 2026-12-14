## One player's controls. Player 1 uses the WASD side of the keyboard, player 2 the arrows side.
## Gamepad N (if connected) also controls player N.
## The force_* fields let the automated test drive a player without a keyboard.
extends RefCounted

var index: int = 0

var force_move = null  # Vector2 or null
var force_grab = null  # bool or null
var force_jump: bool = false
var force_shout: bool = false

const DEADZONE := 0.2


func _init(i: int) -> void:
	index = i


func move_name() -> String:
	return "WASD" if index == 0 else "Arrows"


func grab_name() -> String:
	return "L-Shift" if index == 0 else "R-Shift"


func jump_name() -> String:
	return "Space" if index == 0 else "Enter"


func shout_name() -> String:
	return "Q" if index == 0 else "/"


func _pad() -> int:
	var pads := Input.get_connected_joypads()
	if index < pads.size():
		return pads[index]
	return -1


func move() -> Vector2:
	if force_move != null:
		return force_move
	var v := Vector2.ZERO
	if index == 0:
		if Input.is_physical_key_pressed(KEY_W): v.y += 1.0
		if Input.is_physical_key_pressed(KEY_S): v.y -= 1.0
		if Input.is_physical_key_pressed(KEY_D): v.x += 1.0
		if Input.is_physical_key_pressed(KEY_A): v.x -= 1.0
	else:
		if Input.is_physical_key_pressed(KEY_UP): v.y += 1.0
		if Input.is_physical_key_pressed(KEY_DOWN): v.y -= 1.0
		if Input.is_physical_key_pressed(KEY_RIGHT): v.x += 1.0
		if Input.is_physical_key_pressed(KEY_LEFT): v.x -= 1.0
	var p := _pad()
	if p >= 0:
		var s := Vector2(Input.get_joy_axis(p, JOY_AXIS_LEFT_X), -Input.get_joy_axis(p, JOY_AXIS_LEFT_Y))
		if s.length() > DEADZONE:
			v += s
	return v.limit_length(1.0)


func grab_held() -> bool:
	if force_grab != null:
		return force_grab
	var held: bool = left_shift_down if index == 0 else right_shift_down
	var p := _pad()
	if p >= 0:
		held = held or Input.is_joy_button_pressed(p, JOY_BUTTON_X) \
			or Input.is_joy_button_pressed(p, JOY_BUTTON_RIGHT_SHOULDER) \
			or Input.get_joy_axis(p, JOY_AXIS_TRIGGER_RIGHT) > 0.5
	return held


func jump_held() -> bool:
	if force_jump:
		return true
	var held := false
	if index == 0:
		held = Input.is_physical_key_pressed(KEY_SPACE)
	else:
		held = Input.is_physical_key_pressed(KEY_ENTER) or Input.is_physical_key_pressed(KEY_KP_ENTER)
	var p := _pad()
	if p >= 0:
		held = held or Input.is_joy_button_pressed(p, JOY_BUTTON_A)
	return held


func shout_held() -> bool:
	if force_shout:
		return true
	var held := false
	if index == 0:
		held = Input.is_physical_key_pressed(KEY_Q)
	else:
		held = Input.is_physical_key_pressed(KEY_SLASH)
	var p := _pad()
	if p >= 0:
		held = held or Input.is_joy_button_pressed(p, JOY_BUTTON_Y)
	return held


# Godot reports both shift keys as KEY_SHIFT; game.gd reads each key event's
# location (left/right) and stores which physical shift is down here.
static var left_shift_down: bool = false
static var right_shift_down: bool = false
