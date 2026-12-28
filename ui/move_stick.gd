class_name MoveStick
extends TouchStick
## Mozgató joystick: balra és jobbra fut, lefelé húzva guggol vagy leugrik.
## Egyszerre egy irány él. Kétszer gyorsan ugyanarra lökve vagy koppintva: Dash.

signal left_changed(pressed: bool)
signal right_changed(pressed: bool)
signal down_changed(pressed: bool)

# A kitérés ekkora része kell az induláshoz; a már élő irány kicsit tovább kitart,
# hogy a határon remegő ujj ne kapcsolgassa.
const SIDE_ON := 0.35
const SIDE_OFF := 0.22
const DOWN_ON := 0.5
const DOWN_OFF := 0.35
# Lefelé csak akkor számít, ha a húzás inkább lefelé mutat, mint oldalra.
const DOWN_SLOPE_ON := 1.0
const DOWN_SLOPE_OFF := 0.75

# Vector2.LEFT, RIGHT, DOWN vagy ZERO.
var _way := Vector2.ZERO


func _move(at: Vector2) -> void:
	_knob = (at - size * 0.5).limit_length(_radius())
	_set_way(_way_of(_knob / _radius()))
	queue_redraw()


func _finish(completed: bool) -> void:
	super(completed)
	_set_way(Vector2.ZERO)


func _way_of(pull: Vector2) -> Vector2:
	var is_down := _way == Vector2.DOWN
	if pull.y > (DOWN_OFF if is_down else DOWN_ON) \
			and pull.y > absf(pull.x) * (DOWN_SLOPE_OFF if is_down else DOWN_SLOPE_ON):
		return Vector2.DOWN
	var side := Vector2(signf(pull.x), 0)
	if absf(pull.x) > (SIDE_OFF if side == _way else SIDE_ON):
		return side
	return Vector2.ZERO


func _set_way(way: Vector2) -> void:
	if way == _way:
		return
	var before := _way
	_way = way
	# Előbb elengedi a régit, hogy sose legyen két irány egyszerre lenyomva.
	_signal_of(before, false)
	_signal_of(way, true)


func _signal_of(way: Vector2, pressed: bool) -> void:
	match way:
		Vector2.LEFT:
			left_changed.emit(pressed)
		Vector2.RIGHT:
			right_changed.emit(pressed)
		Vector2.DOWN:
			down_changed.emit(pressed)


func _draw_signs(center: Vector2) -> void:
	for way: Vector2 in [Vector2.LEFT, Vector2.RIGHT, Vector2.DOWN]:
		var tip := center + way * _radius() * 0.86
		var wing := way.orthogonal() * 11.0
		draw_polyline(PackedVector2Array([tip - way * 10.0 + wing, tip, tip - way * 10.0 - wing]),
			Color(1, 1, 1, 0.95 if way == _way else 0.45), 4.0, true)
