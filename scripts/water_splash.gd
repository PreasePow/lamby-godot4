class_name WaterSplash
extends BackBufferCopy
## Csobbanás a víz felszínén: gallér és korona csap föl, a nyelvei kerek cseppekre szakadnak, aztán vízoszlop szökken
## utánuk, a végén gyűrűk és habcsipke marad. A képsort a tools/csobbanas készíti. Magától eltűnik.

const LOOK := preload("res://shaders/splash.gdshader")
const FRAMES := preload("res://assets/world/csobbanas.png")
const COUNT := 48
const LASTS := 1.7
# Ennyi kocka megy egy másodperc alatt; a nagy csobbanás méltóságteljesebb.
const PACE := Vector2(40.0, 31.0)
# Egy kocka a játék képpontjaiban, és a felszín helye benne.
const SIZE := Vector2(360, 240)
const GROUND := 0.875
const CORNERS: PackedVector2Array = [Vector2(0, 0), Vector2(1, 0), Vector2(1, 1), Vector2(0, 1)]

var _age := 0.0
var _power := 1.0
var _lean := 0.0
var _look := ShaderMaterial.new()


## A power 0..1, a push a vízszintes sebessége: arra dől a korona, amerre a teste tartott.
static func burst(parent: Node, at: Vector2, power: float, push: float) -> void:
	var one := WaterSplash.new()
	one._power = clampf(power, 0.0, 1.0)
	one._lean = clampf(push * 0.0011, -0.34, 0.34)
	parent.add_child(one)
	one.global_position = at


func _ready() -> void:
	_look.shader = LOOK
	_look.set_shader_parameter("frames", FRAMES)
	_look.set_shader_parameter("flip", 1.0 if randf() < 0.5 else -1.0)
	_look.set_shader_parameter("seed", randf() * 40.0)
	material = _look
	# Csak a maga helyéről kér képet a fénytöréshez, nem az egész képernyőről.
	copy_mode = BackBufferCopy.COPY_MODE_RECT
	rect = Rect2(Vector2(-0.5, -GROUND) * SIZE, SIZE).grow(24.0)


func _scale() -> float:
	return lerpf(0.5, 1.05, _power)


func _process(delta: float) -> void:
	_age += delta
	if _age > LASTS:
		queue_free()
	_look.set_shader_parameter("at", minf(_age * lerpf(PACE.x, PACE.y, _power), COUNT - 1.0))
	_look.set_shader_parameter("age", _age / LASTS)
	_look.set_shader_parameter("zoom", get_screen_transform().get_scale().x)
	queue_redraw()


func _draw() -> void:
	var spots := PackedVector2Array()
	for uv in CORNERS:
		var at := Vector2(uv.x - 0.5, uv.y - GROUND) * SIZE * _scale()
		spots.append(at - Vector2(at.y * _lean, 0))
	draw_primitive(spots, PackedColorArray([Color.WHITE, Color.WHITE, Color.WHITE, Color.WHITE]), CORNERS)
