class_name LifeBar
extends ColorRect
## Az életcsík rajza a szülő ProgressBar fölött, a végén a pajzzsal. Az értéket onnan veszi, számot nem ír ki.
## Sérüléskor a vér fölkavarodik, és a veszített rész egy pillanatig halványabban ott marad, aztán utána fogy.

const LOOK := preload("res://shaders/life_bar.gdshader")
# Ennyi élet jut egy osztásra; a pajzs ennyi osztásnyi; ennyivel nagyobb a rajz a csíknál.
@export var step := 50.0
@export var shield_parts := 3
@export var rim := Vector2(24, 16)

var glass := ShieldGlass.new()
var _look := ShaderMaterial.new()
var _ghost := 1.0
var _wait := 0.0
var _stir := 0.0


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	_look.shader = LOOK
	material = _look
	var bar := get_parent() as ProgressBar
	for part: String in ["background", "fill"]:
		bar.add_theme_stylebox_override(part, StyleBoxEmpty.new())
	_ghost = _share()
	glass.bed = _look
	add_child(glass)
	_fit()
	bar.value_changed.connect(_on_value_changed)
	bar.changed.connect(_fit)
	bar.resized.connect(_fit)


func _share() -> float:
	var bar := get_parent() as ProgressBar
	return bar.value / bar.max_value if bar.max_value > 0.0 else 0.0


# A pajzs egy osztása ugyanolyan széles, mint az életé.
func _fit() -> void:
	var bar := get_parent() as ProgressBar
	var wide := bar.size.x / maxf(1.0, round(bar.max_value / step)) * shield_parts if bar.max_value >= step else bar.size.x * 0.1 * shield_parts
	position = -rim
	size = bar.size + Vector2(wide, 0) + rim * 2.0
	# A vaspánt és a cső lekerekített vége mellett marad hely.
	glass.fit(Vector2(wide - 9.0, bar.size.y - 2.0))
	glass.position = rim + Vector2(bar.size.x + 6.0, 1.0)
	_look.set_shader_parameter("box", size)
	_look.set_shader_parameter("rim", rim)
	_look.set_shader_parameter("shield", wide)
	_refresh()


func _refresh() -> void:
	_look.set_shader_parameter("parts", maxf(1.0, round((get_parent() as ProgressBar).max_value / step)))
	_look.set_shader_parameter("fill", _share())
	_look.set_shader_parameter("ghost", _ghost)


func _on_value_changed(_value: float) -> void:
	_wait = 0.35
	_stir = 1.0
	_ghost = maxf(_ghost, _share())
	set_process(true)
	_refresh()


func _process(delta: float) -> void:
	_wait -= delta
	_stir = move_toward(_stir, 0.0, delta * 0.7)
	if _wait <= 0.0:
		_ghost = move_toward(_ghost, _share(), delta * 0.45)
	_ghost = maxf(_ghost, _share())
	_look.set_shader_parameter("ghost", _ghost)
	_look.set_shader_parameter("stir", _stir * _stir)
	if _ghost <= _share() and _stir == 0.0:
		set_process(false)
