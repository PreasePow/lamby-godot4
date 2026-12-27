class_name PlayerController
extends CharacterBody2D
## Futás, ugrás és duplakoppos Dash. A bemenetet a PlayerHUD jelei adják.
## A TODO_ értékek kipróbálható helyőrzők, nem balanszdöntések.

@export var TODO_run_speed := 260.0
@export var TODO_acceleration := 2200.0
@export var TODO_jump_velocity := -520.0
@export var TODO_gravity := 1400.0
@export var TODO_coyote_time := 0.1
@export var TODO_jump_buffer := 0.12
# Dash: a spec szerint ezek még nyitott értékek.
@export var TODO_double_tap_window := 0.25
@export var TODO_dash_speed := 720.0
@export var TODO_dash_time := 0.16
@export var TODO_dash_cooldown := 0.6
@export var TODO_dash_buffer := 0.15

var _left := false
var _right := false
var _coyote_left := 0.0
var _buffer_left := 0.0
var _clock := 0.0
# Irányonként az utolsó lenyomás ideje.
var _last_tap := {-1.0: -INF, 1.0: -INF}
var _dash_direction := 0.0
var _dash_left := 0.0
var _cooldown_left := 0.0
var _dash_buffer_left := 0.0


func set_move_left(pressed: bool) -> void:
	if pressed and not _left:
		_register_tap(-1.0)
	_left = pressed


func set_move_right(pressed: bool) -> void:
	if pressed and not _right:
		_register_tap(1.0)
	_right = pressed


func request_jump() -> void:
	_buffer_left = TODO_jump_buffer


func is_dashing() -> bool:
	return _dash_left > 0.0


func _register_tap(direction: float) -> void:
	if _clock - float(_last_tap[direction]) <= TODO_double_tap_window:
		_dash_direction = direction
		_dash_buffer_left = TODO_dash_buffer
		# A harmadik koppintás ne számítson újabb duplának.
		_last_tap[direction] = -INF
	else:
		_last_tap[direction] = _clock


func _physics_process(delta: float) -> void:
	_clock += delta
	_cooldown_left = maxf(0.0, _cooldown_left - delta)
	# A cooldown vége előtt kért Dash rövid ideig megmarad a pufferben.
	if _dash_buffer_left > 0.0 and _cooldown_left <= 0.0:
		_dash_left = TODO_dash_time
		_cooldown_left = TODO_dash_cooldown
		_dash_buffer_left = 0.0
	else:
		_dash_buffer_left = maxf(0.0, _dash_buffer_left - delta)
	if is_dashing():
		_dash_left -= delta
		velocity = Vector2(_dash_direction * TODO_dash_speed, 0.0)
		_buffer_left = maxf(0.0, _buffer_left - delta)
		move_and_slide()
		if not is_dashing():
			velocity.x = _dash_direction * TODO_run_speed
		return

	var direction := float(_right) - float(_left)
	velocity.x = move_toward(velocity.x, direction * TODO_run_speed, TODO_acceleration * delta)

	if is_on_floor():
		_coyote_left = TODO_coyote_time
	else:
		_coyote_left = maxf(0.0, _coyote_left - delta)
		velocity.y += TODO_gravity * delta

	if _buffer_left > 0.0 and _coyote_left > 0.0:
		velocity.y = TODO_jump_velocity
		_buffer_left = 0.0
		_coyote_left = 0.0
	else:
		_buffer_left = maxf(0.0, _buffer_left - delta)

	move_and_slide()
