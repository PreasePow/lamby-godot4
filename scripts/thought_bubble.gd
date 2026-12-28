class_name ThoughtBubble
extends Node2D
## Gondolatbuborék: Lamby arról ábrándozik, hogy simogatják a plüssét.

const PLUSH := preload("res://assets/lamby/pluss.png")
const PAPER := Color(1.0, 0.99, 0.97)
const LINE := Color(0.16, 0.12, 0.16)
const HAND := Color(0.96, 0.80, 0.70)
const SLEEVE := Color(0.55, 0.66, 0.80)
const HEART := Color(0.93, 0.36, 0.45)
# A felhő körei: középpont és sugár.
const PUFFS: Array[Vector3] = [
	Vector3(0, 0, 36), Vector3(-33, 4, 22), Vector3(34, 5, 22), Vector3(-20, -24, 22),
	Vector3(9, -30, 20), Vector3(28, -21, 20), Vector3(-19, 24, 21), Vector3(18, 25, 21),
]

# A felhő közepe a figurához képest.
const HOME := Vector2(84, -122)

var _time := 0.0
var _show := 0.0
var _side := 1.0


func _ready() -> void:
	z_index = 5
	texture_filter = TEXTURE_FILTER_LINEAR_WITH_MIPMAPS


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
	var trail: Array[Vector3] = [Vector3(27, -52, 3.0), Vector3(35, -62, 4.6), Vector3(45, -74, 6.6)]
	for i in trail.size():
		var size := _pop(_show * 2.6 - i * 0.35)
		var at := Vector2(trail[i].x * _side, trail[i].y) + float_up * (0.3 + 0.2 * i)
		if size > 0.0:
			draw_circle(at, trail[i].z * size + 1.5, LINE, true, -1.0, true)
			draw_circle(at, trail[i].z * size, PAPER, true, -1.0, true)
	var size := _pop(_show * 2.0 - 0.95)
	if size <= 0.0:
		return
	draw_set_transform(HOME * Vector2(_side, 1) + float_up, 0.0, Vector2.ONE * size)
	for puff in PUFFS:
		draw_circle(Vector2(puff.x, puff.y), puff.z + 1.8, LINE, true, -1.0, true)
	for puff in PUFFS:
		draw_circle(Vector2(puff.x, puff.y), puff.z, PAPER, true, -1.0, true)
	_draw_dream(size, float_up)


# Rugalmas felpattanás 0-ról 1-re.
func _pop(t: float) -> float:
	t = clampf(t, 0.0, 1.0)
	return 1.0 - pow(1.0 - t, 2.0) * cos(t * 7.0) if t > 0.0 else 0.0


func _draw_dream(size: float, float_up: Vector2) -> void:
	var home := HOME * Vector2(_side, 1) + float_up
	# A kéz ide-oda simít a plüss fején, a plüss puhán benyomódik alatta.
	var stroke := sin(_time * 3.6)
	var press := 0.5 + 0.5 * cos(_time * 7.2)
	var tall := 60.0
	var wide := tall * PLUSH.get_width() / PLUSH.get_height()
	var squash := Vector2(1.0 + 0.035 * press, 1.0 - 0.05 * press)
	draw_set_transform_matrix(
		Transform2D(0.0, Vector2.ONE * size, 0.0, home)
		* Transform2D(stroke * 0.05, squash, 0.0, Vector2(-3, 40))
	)
	draw_texture_rect(PLUSH, Rect2(-wide * 0.5, -tall, wide, tall), false)
	draw_set_transform(home, 0.0, Vector2.ONE * size)
	_draw_hand(Vector2(-1.0 + 8.0 * stroke, -17.0 + 2.2 * press + 1.6 * stroke * stroke), 0.16 * stroke)
	for i in 3:
		var life := fposmod(_time * 0.45 + i / 3.0, 1.0)
		var at := Vector2(-30.0 + i * 28.0 + 3.0 * sin(_time * 3.0 + i * 2.0), 8.0 - 34.0 * life)
		_draw_heart(at, 4.2 * sin(PI * life), Color(HEART, sin(PI * life)))


# Simogató kéz: tenyér, négy ujj és hüvelykujj, a ruhaujj felülről jön.
func _draw_hand(at: Vector2, angle: float) -> void:
	var bones: Array = [
		[Vector2(19, -13), Vector2(9, -6), 4.6], [Vector2(9, -6), Vector2(1, -2), 5.6],
		[Vector2(-1, -4), Vector2(-11, -1.5), 2.7], [Vector2(0, -2), Vector2(-12, 1.5), 2.7],
		[Vector2(1, 0), Vector2(-10, 4.4), 2.6], [Vector2(3, 1), Vector2(-5, 6.2), 2.4],
		[Vector2(8, -1), Vector2(6, 6.0), 2.6],
	]
	var turn := Transform2D(angle, Vector2.ONE * 0.88, 0.0, at)
	for layer in 2:
		for bone: Array in bones:
			var from: Vector2 = turn * (bone[0] as Vector2)
			var to: Vector2 = turn * (bone[1] as Vector2)
			var radius: float = bone[2] + (1.3 if layer == 0 else 0.0)
			var color := LINE if layer == 0 else HAND
			radius *= 0.88
			draw_circle(from, radius, color, true, -1.0, true)
			draw_circle(to, radius, color, true, -1.0, true)
			draw_line(from, to, color, radius * 2.0, true)
	# A ruhaujj eltakarja a csuklót.
	for layer in 2:
		var from: Vector2 = turn * Vector2(15, -10)
		var to: Vector2 = turn * Vector2(24, -16)
		var radius := 6.6 if layer == 0 else 5.3
		var color := LINE if layer == 0 else SLEEVE
		draw_circle(from, radius, color, true, -1.0, true)
		draw_circle(to, radius, color, true, -1.0, true)
		draw_line(from, to, color, radius * 2.0, true)


func _draw_heart(at: Vector2, radius: float, color: Color) -> void:
	if radius < 0.3:
		return
	var points := PackedVector2Array()
	for i in 24:
		var a := TAU * i / 24.0
		points.append(at + Vector2(
			16.0 * pow(sin(a), 3.0), -(13.0 * cos(a) - 5.0 * cos(2.0 * a) - 2.0 * cos(3.0 * a) - cos(4.0 * a))
		) * radius / 16.0)
	draw_colored_polygon(points, color)
