class_name AimStick
extends Control
## Célzó joystick: húzd a kívánt irányba, elengedéskor lő.
## Sima koppintás (holtzónán belül) nulla irányt küld: "amerre néz".

signal aim_changed(direction: Vector2)
signal released(direction: Vector2)

const DEAD_ZONE := 0.25
const NO_FINGER := -2
const MOUSE := -1

var _finger := NO_FINGER
var _knob := Vector2.ZERO


func _input(event: InputEvent) -> void:
	if not is_visible_in_tree():
		return
	if event is InputEventScreenTouch:
		if event.pressed:
			_try_start(event.index, event.position)
		elif event.index == _finger:
			_finish(not event.canceled)
	elif event is InputEventScreenDrag and event.index == _finger:
		_move(event.position)
	# Az érintésből emulált egeret kihagyja, különben duplán számolna.
	elif event.device != InputEvent.DEVICE_ID_EMULATION:
		if event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT:
			if event.pressed:
				_try_start(MOUSE, event.position)
			elif _finger == MOUSE:
				_finish(true)
		elif event is InputEventMouseMotion and _finger == MOUSE:
			_move(event.position)


func _notification(what: int) -> void:
	# Elrejtéskor, szünetben vagy fókuszvesztéskor lövés nélkül elenged.
	if what in [NOTIFICATION_VISIBILITY_CHANGED, NOTIFICATION_PAUSED, NOTIFICATION_APPLICATION_FOCUS_OUT]:
		if _finger != NO_FINGER:
			_finish(false)


func _local(screen_position: Vector2) -> Vector2:
	return get_global_transform_with_canvas().affine_inverse() * screen_position


func _try_start(finger: int, at: Vector2) -> void:
	if _finger == NO_FINGER and _local(at).distance_to(size * 0.5) <= size.x * 0.5:
		_finger = finger
		_move(at)


func _move(at: Vector2) -> void:
	_knob = (_local(at) - size * 0.5).limit_length(size.x * 0.5)
	aim_changed.emit(_direction())
	queue_redraw()


func _finish(fire: bool) -> void:
	var direction := _direction()
	_finger = NO_FINGER
	_knob = Vector2.ZERO
	aim_changed.emit(Vector2.ZERO)
	if fire:
		released.emit(direction)
	queue_redraw()


func _direction() -> Vector2:
	return _knob.normalized() if _knob.length() > size.x * 0.5 * DEAD_ZONE else Vector2.ZERO


func _draw() -> void:
	var center := size * 0.5
	var held := _finger != NO_FINGER
	draw_circle(center, size.x * 0.5, Color(0.1, 0.1, 0.1, 0.55), true, -1.0, true)
	draw_arc(center, size.x * 0.5 - 2.0, 0.0, TAU, 48, Color(1, 1, 1, 0.8 if held else 0.35), 3.0, true)
	draw_circle(center + _knob, size.x * 0.22, Color(0.8, 0.8, 0.85, 0.9 if held else 0.6), true, -1.0, true)
	draw_string(ThemeDB.fallback_font, Vector2(0, size.y - 16), "ATTACK",
		HORIZONTAL_ALIGNMENT_CENTER, size.x, 16)
