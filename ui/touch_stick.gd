class_name TouchStick
extends Control
## Közös joystick-alap: egy ujjat (vagy az egeret) követ, akkor is, ha az kicsúszik a körből.
## A leszármazottak döntik el, mit jelent a kar állása.

const NO_FINGER := -2
const MOUSE := -1

var _finger := NO_FINGER
# A kar kitérése a középponttól.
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
		_move(_local(event.position))
	# Az érintésből emulált egeret kihagyja, különben duplán számolna.
	elif event.device != InputEvent.DEVICE_ID_EMULATION:
		if event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT:
			if event.pressed:
				_try_start(MOUSE, event.position)
			elif _finger == MOUSE:
				_finish(true)
		elif event is InputEventMouseMotion and _finger == MOUSE:
			_move(_local(event.position))


func _notification(what: int) -> void:
	# Elrejtéskor, szünetben vagy fókuszvesztéskor művelet nélkül elenged.
	if what in [NOTIFICATION_VISIBILITY_CHANGED, NOTIFICATION_PAUSED, NOTIFICATION_APPLICATION_FOCUS_OUT]:
		if _finger != NO_FINGER:
			_finish(false)


func _local(screen_position: Vector2) -> Vector2:
	return get_global_transform_with_canvas().affine_inverse() * screen_position


func _radius() -> float:
	return size.x * 0.5


func _try_start(finger: int, at: Vector2) -> void:
	if _finger == NO_FINGER and _local(at).distance_to(size * 0.5) <= _radius():
		_finger = finger
		_started(_local(at))
		_move(_local(at))


func _started(_at: Vector2) -> void:
	pass


func _move(_at: Vector2) -> void:
	pass


func _finish(_completed: bool) -> void:
	_finger = NO_FINGER
	_knob = Vector2.ZERO
	queue_redraw()


func _draw() -> void:
	var center := size * 0.5
	var held := _finger != NO_FINGER
	draw_circle(center, _radius(), Color(0.1, 0.1, 0.1, 0.55), true, -1.0, true)
	draw_arc(center, _radius() - 2.0, 0.0, TAU, 48, Color(1, 1, 1, 0.8 if held else 0.35), 3.0, true)
	_draw_signs(center)
	draw_circle(center + _knob, size.x * 0.22, Color(0.8, 0.8, 0.85, 0.9 if held else 0.6), true, -1.0, true)


func _draw_signs(_center: Vector2) -> void:
	pass
