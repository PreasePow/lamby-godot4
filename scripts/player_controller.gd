class_name PlayerController
extends CharacterBody2D
## Futás, ugrás, guggolás, leugrás a platformról, elrugaszkodás a faltól és duplakoppos Dash. A bemenetet a PlayerHUD jelei adják.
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
# Guggolva ekkora részére csökken a test magassága.
@export var TODO_crouch_height := 0.65
@export var TODO_crouch_speed := 80.0
# A faltól elfordulva egy rövid ideig ennyivel gyorsabban indul.
@export var TODO_wall_push_speed := 380.0
@export var TODO_wall_push_time := 0.2

# Ellökte magát a faltól; side = melyik oldalon volt a fal.
signal pushed_off_wall(side: float)

var _left := false
var _right := false
var _down := false
var _crouching := false
# Varázslás közben egy helyben áll: nem fut, nem ugrik, nem Dashel.
var _rooted := false
# Melyik oldalon ért falhoz: -1 = balra, 1 = jobbra, 0 = nincs fal.
var _wall := 0.0
var _push_left := 0.0
# Az a platform, amelyiken éppen átesik.
var _dropping: PhysicsBody2D
var _drop_from := 0.0
var _coyote_left := 0.0
var _buffer_left := 0.0
var _clock := 0.0
# Irányonként az utolsó lenyomás ideje.
var _last_tap := {-1.0: -INF, 1.0: -INF}
var _dash_direction := 0.0
var _dash_left := 0.0
var _cooldown_left := 0.0
var _dash_buffer_left := 0.0
var _stand_height := 0.0

@onready var _shape: CollisionShape2D = $Shape


func _ready() -> void:
	add_to_group("player")
	# Saját alak, mert guggoláskor változik.
	_shape.shape = _shape.shape.duplicate()
	_stand_height = _shape.shape.size.y


func set_move_left(pressed: bool) -> void:
	if pressed and not _left:
		_register_tap(-1.0)
	_left = pressed


func set_move_right(pressed: bool) -> void:
	if pressed and not _right:
		_register_tap(1.0)
	_right = pressed


# Lehúzva a földön guggol, átjárható platformról pedig leugrik. Oldalra is húzva guggolva megy.
func set_move_down(pressed: bool) -> void:
	_down = pressed


func set_rooted(rooted: bool) -> void:
	_rooted = rooted


func request_jump() -> void:
	_buffer_left = TODO_jump_buffer


func is_dashing() -> bool:
	return _dash_left > 0.0


func is_crouching() -> bool:
	return _crouching


func wall_side() -> float:
	return _wall


# Akkor támaszkodik a falnak, ha nekiment; addig tart, amíg mellette marad.
func _touch_wall(direction: float) -> void:
	if direction != 0.0 and is_on_wall() and signf(get_wall_normal().x) == -direction:
		_wall = direction
	elif _wall != 0.0 and not test_move(global_transform, Vector2(_wall * 3.0, 0)):
		_wall = 0.0


# A faltól elfordulva ellöki magát.
func _push_off_wall(direction: float, delta: float) -> void:
	_push_left = maxf(0.0, _push_left - delta)
	if direction == 0.0:
		_push_left = 0.0
	elif direction == -_wall and not _crouching:
		_push_left = TODO_wall_push_time
		pushed_off_wall.emit(_wall)
		_wall = 0.0


# Az átjárható (egyirányú) platform, amelyiken áll, vagy null.
func _platform_below() -> PhysicsBody2D:
	var touch := KinematicCollision2D.new()
	if not is_on_floor() or not test_move(global_transform, Vector2(0, 4), touch):
		return null
	var shape := touch.get_collider_shape() as CollisionShape2D
	return touch.get_collider() as PhysicsBody2D if shape != null and shape.one_way_collision else null


func _drop_through(platform: PhysicsBody2D) -> void:
	_dropping = platform
	_drop_from = global_position.y
	add_collision_exception_with(platform)
	_coyote_left = 0.0
	_buffer_left = 0.0
	velocity.y = maxf(velocity.y, 0.0)


# Amint a teste már nem ér a platformhoz, az újra szilárd lesz.
func _finish_drop() -> void:
	if _dropping == null or global_position.y < _drop_from + 8.0:
		return
	var query := PhysicsShapeQueryParameters2D.new()
	query.shape = _shape.shape
	query.transform = _shape.global_transform
	query.exclude = [get_rid()]
	for hit in get_world_2d().direct_space_state.intersect_shape(query):
		if hit.collider == _dropping:
			return
	remove_collision_exception_with(_dropping)
	_dropping = null


# A talpa a helyén marad, csak a teteje lesz alacsonyabb. Alacsony helyen nem tud felállni.
func _set_crouch(crouch: bool) -> void:
	if crouch == _crouching:
		return
	var low := _stand_height * TODO_crouch_height
	if not crouch and test_move(global_transform, Vector2(0, low - _stand_height)):
		return
	_crouching = crouch
	_shape.shape.size.y = low if crouch else _stand_height
	_shape.position.y = (_stand_height - _shape.shape.size.y) * 0.5


func _register_tap(direction: float) -> void:
	# Guggolva az irányváltás nem Dash.
	if _down:
		return
	if _clock - float(_last_tap[direction]) <= TODO_double_tap_window:
		_dash_direction = direction
		_dash_buffer_left = TODO_dash_buffer
		# A harmadik koppintás ne számítson újabb duplának.
		_last_tap[direction] = -INF
	else:
		_last_tap[direction] = _clock


func _physics_process(delta: float) -> void:
	_clock += delta
	_finish_drop()
	if _rooted:
		_buffer_left = 0.0
		_dash_buffer_left = 0.0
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
		_set_crouch(false)
		velocity = Vector2(_dash_direction * TODO_dash_speed, 0.0)
		_buffer_left = maxf(0.0, _buffer_left - delta)
		move_and_slide()
		_touch_wall(_dash_direction)
		if not is_dashing():
			velocity.x = _dash_direction * TODO_run_speed
		return

	var direction := 0.0 if _rooted else float(_right) - float(_left)
	if _down and direction == 0.0 and not _rooted and is_on_floor() and _dropping == null:
		var platform := _platform_below()
		if platform != null:
			_drop_through(platform)
	_set_crouch(_down and is_on_floor() and _dropping == null)

	_push_off_wall(direction, delta)
	var speed := TODO_crouch_speed if _crouching else TODO_run_speed
	if _push_left > 0.0:
		speed = TODO_wall_push_speed
	velocity.x = move_toward(velocity.x, direction * speed, TODO_acceleration * delta)

	if is_on_floor() and _dropping == null:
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
	_touch_wall(direction)
