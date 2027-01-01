class_name LifeBar
extends ColorRect
## Az életcsík rajza a szülő ProgressBar fölött. Az értéket onnan veszi, számot nem ír ki.
## Sérüléskor a veszített rész egy pillanatig halványabb vörösen ott marad, aztán utána fogy.

const LOOK := preload("res://shaders/life_bar.gdshader")
# Ennyi élet jut egy osztásra, ennyivel nagyobb a rajz a csíknál.
@export var step := 50.0
@export var rim := Vector2(20, 16)

var _look := ShaderMaterial.new()
var _ghost := 1.0
var _wait := 0.0


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	_look.shader = LOOK
	material = _look
	var bar := get_parent() as ProgressBar
	for part: String in ["background", "fill"]:
		bar.add_theme_stylebox_override(part, StyleBoxEmpty.new())
	bar.value_changed.connect(_on_value_changed)
	bar.changed.connect(_refresh)
	bar.resized.connect(_fit)
	_ghost = _share()
	_fit()


func _share() -> float:
	var bar := get_parent() as ProgressBar
	return bar.value / bar.max_value if bar.max_value > 0.0 else 0.0


func _fit() -> void:
	var bar := get_parent() as ProgressBar
	position = -rim
	size = bar.size + rim * 2.0
	_look.set_shader_parameter("box", size)
	_look.set_shader_parameter("rim", rim)
	_refresh()


func _refresh() -> void:
	_look.set_shader_parameter("parts", maxf(1.0, round((get_parent() as ProgressBar).max_value / step)))
	_look.set_shader_parameter("fill", _share())
	_look.set_shader_parameter("ghost", _ghost)


func _on_value_changed(_value: float) -> void:
	_wait = 0.35
	_ghost = maxf(_ghost, _share())
	set_process(true)
	_refresh()


func _process(delta: float) -> void:
	_wait -= delta
	if _wait <= 0.0:
		_ghost = move_toward(_ghost, _share(), delta * 0.45)
	if _ghost <= _share():
		_ghost = _share()
		set_process(false)
	_look.set_shader_parameter("ghost", _ghost)
