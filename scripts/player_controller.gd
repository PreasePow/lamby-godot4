class_name PlayerController
extends CharacterBody2D
## Futás és ugrás. A bemenetet a PlayerHUD jelei adják.
## A TODO_ értékek kipróbálható helyőrzők, nem balanszdöntések.

@export var TODO_run_speed := 260.0
@export var TODO_acceleration := 2200.0
@export var TODO_jump_velocity := -520.0
@export var TODO_gravity := 1400.0
@export var TODO_coyote_time := 0.1
@export var TODO_jump_buffer := 0.12

var _left := false
var _right := false
var _coyote_left := 0.0
var _buffer_left := 0.0


func set_move_left(pressed: bool) -> void:
	_left = pressed


func set_move_right(pressed: bool) -> void:
	_right = pressed


func request_jump() -> void:
	_buffer_left = TODO_jump_buffer


func _physics_process(delta: float) -> void:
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
