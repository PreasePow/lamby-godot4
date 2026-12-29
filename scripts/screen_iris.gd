class_name ScreenIris
extends CanvasLayer
## Az egész képernyőt eltakaró fekete, amin egy kör alakú nyílás szűkül vagy tágul.

const LOOK := preload("res://shaders/iris.gdshader")

var _rect := ColorRect.new()
var _look := ShaderMaterial.new()
var _open := 1.0
var _goal := 1.0
var _time := 0.45


func _ready() -> void:
	# A kezelőszervek fölött is.
	layer = 60
	_look.shader = LOOK
	_rect.material = _look
	_rect.set_anchors_preset(Control.PRESET_FULL_RECT)
	_rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_rect)
	_rect.hide()


func close(seconds: float) -> void:
	_goal = 0.0
	_time = seconds


func open(seconds: float) -> void:
	_goal = 1.0
	_time = seconds


func is_closed() -> bool:
	return _open <= 0.0


func is_open() -> bool:
	return _open >= 1.0


## A nyílás közepe a képernyőn.
func aim(at: Vector2) -> void:
	var size := _rect.get_viewport_rect().size
	_look.set_shader_parameter("size", size)
	_look.set_shader_parameter("center", at)
	# Teljesen nyitva a legtávolabbi sarkot is eléri.
	var far := 0.0
	for corner: Vector2 in [Vector2.ZERO, Vector2(size.x, 0), Vector2(0, size.y), size]:
		far = maxf(far, corner.distance_to(at))
	# Lassan indul, gyorsan zárul; nyitáskor fordítva.
	_look.set_shader_parameter("radius", (far + 4.0) * pow(_open, 1.7) if _open > 0.0 else -10.0)


func _process(delta: float) -> void:
	# Töltés után az első képkocka hosszú lehet; ne ugorjon át rajta az animáció.
	_open = move_toward(_open, _goal, minf(delta, 0.05) / _time)
	_rect.visible = _open < 1.0
