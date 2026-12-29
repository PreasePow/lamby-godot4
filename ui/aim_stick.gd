class_name AimStick
extends TouchStick
## Célzó joystick: húzd a kívánt irányba, elengedéskor lő.
## Koppintásra, bárhol éri a kört, a kar középen marad, és nulla irányt küld:
## "amerre néz". Célozni húzással kell, az érintés helyéhez képest.

signal held_changed(pressed: bool)
signal aim_changed(direction: Vector2)
signal released(direction: Vector2)

const DEAD_ZONE := 0.25

var _start := Vector2.ZERO


func _started(at: Vector2) -> void:
	_start = at
	held_changed.emit(true)


func _move(at: Vector2) -> void:
	_knob = (at - _start).limit_length(_radius())
	if _knob.length() <= _radius() * DEAD_ZONE:
		_knob = Vector2.ZERO
	aim_changed.emit(_knob.normalized())
	queue_redraw()


func _finish(fire: bool) -> void:
	var direction := _knob.normalized()
	super(fire)
	aim_changed.emit(Vector2.ZERO)
	if fire:
		released.emit(direction)
	# A lövés után jön, így lövés nélkül érkezve megszakítást jelent.
	held_changed.emit(false)


func _notification(what: int) -> void:
	if what == NOTIFICATION_TRANSLATION_CHANGED:
		queue_redraw()


func _draw_signs(_center: Vector2) -> void:
	draw_string(ThemeDB.fallback_font, Vector2(0, size.y - 16), tr("TÁMADÁS"),
		HORIZONTAL_ALIGNMENT_CENTER, size.x, 16)
