class_name ThoughtBubble
extends Node2D
## Gondolatbuborék: Lamby arról ábrándozik, hogy simogatják a plüssét.

const PLUSH := preload("res://assets/lamby/pluss.png")
const HAND := preload("res://assets/lamby/kez.png")
const HEART := preload("res://assets/lamby/sziv.png")
const CLOUD := preload("res://shaders/thought_cloud.gdshader")
# A kéz képe ekkora a felhőben, az origó ott van, ahol a tenyere a plüsshöz ér (models/pluss/forras/kez.py).
const HAND_BOX := Rect2(-16.5, -19, 50, 36.65)
# A felhő közepe a figurához képest.
const HOME := Vector2(84, -122)
# A kis buborékok a fejétől ívben kanyarodnak a felhő alá: hely és sugár.
const TRAIL: Array[Vector3] = [Vector3(25, -34, 4.0), Vector3(54, -48, 6.0), Vector3(76, -66.5, 8.2)]

var _time := 0.0
var _show := 0.0
var _side := 1.0
var _cloud := Polygon2D.new()


func _ready() -> void:
	z_index = 5
	texture_filter = TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	# A felhőt shader rajzolja, így bármekkora nagyításban éles a széle.
	_cloud.color = Color.WHITE
	_cloud.polygon = PackedVector2Array([Vector2(-180, -200), Vector2(180, -200), Vector2(180, -20), Vector2(-180, -20)])
	_cloud.show_behind_parent = true
	var paint := ShaderMaterial.new()
	paint.shader = CLOUD
	_cloud.material = paint
	add_child(_cloud)
	visible = false


func update(shown: float, facing: float, delta: float) -> void:
	# Oldalt csak akkor vált, amikor nem látszik.
	if _show <= 0.0:
		_side = facing
		_time = 0.0
	_show = shown
	_time += delta
	visible = _show > 0.0
	if visible:
		queue_redraw()


func _draw() -> void:
	var float_up := Vector2(0, 1.6 * sin(_time * 1.8))
	# Egymás után pattannak fel a fejétől a felhőig.
	var circles := PackedVector3Array()
	for i in TRAIL.size():
		var at := Vector2(TRAIL[i].x * _side, TRAIL[i].y) + float_up * (0.3 + 0.2 * i)
		circles.append(Vector3(at.x, at.y, TRAIL[i].z * _pop(_show * 2.6 - i * 0.35)))
	var size := _pop(_show * 2.0 - 0.95)
	var home := HOME * Vector2(_side, 1) + float_up
	var paint: ShaderMaterial = _cloud.material
	paint.set_shader_parameter("trail", circles)
	paint.set_shader_parameter("home", home)
	paint.set_shader_parameter("size", size)
	if size > 0.0:
		_draw_dream(size, home)


# Rugalmas felpattanás 0-ról 1-re.
func _pop(t: float) -> float:
	t = clampf(t, 0.0, 1.0)
	return 1.0 - pow(1.0 - t, 2.0) * cos(t * 7.0) if t > 0.0 else 0.0


func _draw_dream(size: float, home: Vector2) -> void:
	# A kéz ide-oda simít a plüss fején, a plüss puhán benyomódik alatta.
	var stroke := sin(_time * 3.6)
	var press := 0.5 + 0.5 * cos(_time * 7.2)
	var tall := 60.0
	var wide := tall * PLUSH.get_width() / PLUSH.get_height()
	var squash := Vector2(1.0 + 0.035 * press, 1.0 - 0.05 * press)
	draw_set_transform_matrix(
		Transform2D(0.0, Vector2.ONE * size, 0.0, home)
		* Transform2D(stroke * 0.05, squash, 0.0, Vector2(-3, 27))
	)
	draw_texture_rect(PLUSH, Rect2(-wide * 0.5, -tall, wide, tall), false)
	draw_set_transform(home, 0.0, Vector2.ONE * size)
	for i in 3:
		var life := fposmod(_time * 0.45 + i / 3.0, 1.0)
		var at := Vector2(-31.0 + i * 31.0 + 3.0 * sin(_time * 3.0 + i * 2.0), 2.0 - 34.0 * life)
		var wide_heart := 9.5 * sin(PI * life)
		draw_texture_rect(HEART, Rect2(at - Vector2.ONE * wide_heart * 0.5, Vector2.ONE * wide_heart), false, Color(1, 1, 1, sin(PI * life)))
	draw_set_transform_matrix(
		Transform2D(0.0, Vector2.ONE * size, 0.0, home)
		* Transform2D(0.16 * stroke, Vector2.ONE * 0.88, 0.0, Vector2(-1.0 + 8.0 * stroke, -30.0 + 2.2 * press + 1.6 * stroke * stroke))
	)
	draw_texture_rect(HAND, HAND_BOX, false)
