class_name MoveStick
extends TouchStick
## Mozgató joystick: balra és jobbra fut, lefelé húzva guggol vagy leugrik,
## ferdén lefelé húzva guggolva megy. Kétszer gyorsan oldalra lökve vagy koppintva: Dash.

signal left_changed(pressed: bool)
signal right_changed(pressed: bool)
signal down_changed(pressed: bool)
signal moved(pull: Vector2)

# Mindenhol két határ van: az első a bekapcsoláshoz, a második a kikapcsoláshoz kell.
# Így a határon remegő ujj nem kapcsolgatja az irányt.
const SIDE := Vector2(0.35, 0.22)
const DOWN := Vector2(0.5, 0.35)
# Lefelé akkor számít, ha a húzás legalább ennyire meredek (függőleges / vízszintes).
const DOWN_SLOPE := Vector2(0.7, 0.55)
# Lehúzva akkor megy oldalra is, ha a húzás legalább ennyire ferde (vízszintes / függőleges).
const CREEP_SLOPE := Vector2(0.45, 0.32)

var _side := 0.0
var _down := false
# Bent fölfelé is lehet menni.
var all_ways := false:
	set(value):
		all_ways = value
		queue_redraw()


func _move(at: Vector2) -> void:
	_knob = (at - size * 0.5).limit_length(_radius())
	var pull := _knob / _radius()
	var state := read(pull, _side, _down)
	_set_state(state.x, state.y > 0.0)
	moved.emit(pull)
	queue_redraw()


## Mit jelent a kar állása az előzőhöz képest: x = oldalra (-1, 0, 1), y = lehúzva (0, 1). A kontroller is ezt használja.
static func read(pull: Vector2, side_before: float, down_before: bool) -> Vector2:
	var wide := absf(pull.x)
	var down := pull.y > _limit(DOWN, down_before) and pull.y > wide * _limit(DOWN_SLOPE, down_before)
	var side := signf(pull.x)
	var kept := side == side_before
	if down:
		if wide < pull.y * _limit(CREEP_SLOPE, kept):
			side = 0.0
	elif wide < _limit(SIDE, kept):
		side = 0.0
	return Vector2(side, float(down))


func _finish(completed: bool) -> void:
	super(completed)
	_set_state(0.0, false)
	moved.emit(Vector2.ZERO)


static func _limit(pair: Vector2, active: bool) -> float:
	return pair.y if active else pair.x


func _set_state(side: float, down: bool) -> void:
	if down != _down:
		_down = down
		down_changed.emit(down)
	if side == _side:
		return
	var before := _side
	_side = side
	# Előbb elengedi a régit, hogy sose legyen balra és jobbra egyszerre.
	_emit_side(before, false)
	_emit_side(side, true)


func _emit_side(side: float, pressed: bool) -> void:
	if side < 0.0:
		left_changed.emit(pressed)
	elif side > 0.0:
		right_changed.emit(pressed)


func _draw_signs(center: Vector2) -> void:
	for way: Vector2 in [Vector2.LEFT, Vector2.RIGHT, Vector2.DOWN, Vector2.UP]:
		if way == Vector2.UP and not all_ways:
			continue
		var active := _down if way == Vector2.DOWN else way.x == _side
		if all_ways:
			active = _knob.dot(way) > _radius() * 0.35
		var tip := center + way * _radius() * 0.86
		var wing := way.orthogonal() * 11.0
		draw_polyline(PackedVector2Array([tip - way * 10.0 + wing, tip, tip - way * 10.0 - wing]),
			Color(1, 1, 1, 0.95 if active else 0.45), 4.0, true)
