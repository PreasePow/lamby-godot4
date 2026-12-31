class_name WaterBlast
extends Node2D
## A varázslat robbanása a víz alatt: az üreg kitágul, túllendül, a víz nyomása visszaroppantja, aztán még egyet lüktet,
## ahogy az igazi víz alatti robbanásoknál. Amíg nyitva van, bent nincs víz: Lamby esik benne, a lándzsák is.

const LOOK := preload("res://shaders/water_blast.gdshader")
# Ekkorára nyílik (képpont), és ennyi ideig tart az egész.
const WIDE := 178.0
const LASTS := 1.45
const SHEET := 330.0

var water: WaterZone
var room: LevelRoom
var _age := 0.0
var _hole := {}
var _look := ShaderMaterial.new()
var _bits: Array[Dictionary] = []
var _crushed := false


static func burst(parent: Node, at: Vector2, zone: WaterZone, where: LevelRoom) -> void:
	var blast := WaterBlast.new()
	blast.water = zone
	blast.room = where
	parent.add_child(blast)
	blast.global_position = at


func _ready() -> void:
	z_index = 4
	_look.shader = LOOK
	_look.set_shader_parameter("seed", randf() * 9.0)
	var sheet := ColorRect.new()
	sheet.size = Vector2.ONE * SHEET * 2.0
	sheet.position = -Vector2.ONE * SHEET
	sheet.material = _look
	sheet.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(sheet)
	_hole = {"at": global_position, "r": 0.0}
	water.hollows.append(_hole)
	_spray(46, 1.0)


# Az üreg sugara (0..1): gyors tágulás, lassú megállás, összeroppanás, kisebb visszapattanás.
static func opening(t: float) -> float:
	if t < 0.8:
		return pow(sin(PI * pow(t / 0.8, 0.62)), 0.72)
	if t < 1.2:
		return 0.36 * sin(PI * (t - 0.8) / 0.4)
	return 0.12 * sin(PI * minf(1.0, (t - 1.2) / 0.25))


func _physics_process(delta: float) -> void:
	var before: float = _hole.r
	_age += delta
	_hole.at = global_position
	_hole.r = WIDE * opening(_age)
	if room is CaveRoom:
		(room as CaveRoom).blow(global_position, _hole.r, (_hole.r - before) / delta)
	if not _crushed and _age > 0.8:
		_crushed = true
		_spray(30, 0.5)
	_look.set_shader_parameter("hole", _hole.r / SHEET)
	_look.set_shader_parameter("wave", minf(1.2, _age * 2.6))
	_look.set_shader_parameter("force", maxf(0.0, 1.0 - _age * 2.4))
	for one in _bits:
		one.age += delta
		one.speed = one.speed * exp(-3.2 * delta) + Vector2(sin(one.age * 6.0 + one.size) * 20.0, -95.0) * delta
		one.at += one.speed * delta
	queue_redraw()
	if _age > LASTS and _hole.r <= 0.5:
		water.hollows.erase(_hole)
		_hole.r = 0.0
	if _age > 2.6:
		queue_free()


func _spray(count: int, power: float) -> void:
	for i in count:
		var way := Vector2.from_angle(randf() * TAU)
		_bits.append({"at": way * randf_range(8, 40), "speed": way * randf_range(260, 760) * power, "size": randf_range(1.0, 4.6), "age": randf() * 0.2})


func _draw() -> void:
	for one in _bits:
		var fade := clampf(1.0 - one.age / 2.3, 0.0, 1.0)
		draw_circle(one.at, one.size, Color(0.85, 0.96, 1.0, 0.25 * fade), true, -1.0, true)
		draw_arc(one.at, one.size, 0.0, TAU, 12, Color(0.93, 0.99, 1.0, 0.8 * fade), 0.9, true)


func _exit_tree() -> void:
	water.hollows.erase(_hole)
