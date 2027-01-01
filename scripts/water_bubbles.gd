class_name WaterBubbles
extends Node2D
## Buborékok a vízben: a szereplők lélegzése, a mozgásuk és a penge nyoma. Valószerű, üveges rajzukat a bubble.gdshader adja.

const LOOK := preload("res://shaders/bubble.gdshader")
const CORNERS: PackedVector2Array = [Vector2(0, 0), Vector2(1, 0), Vector2(1, 1), Vector2(0, 1)]
# Ennyivel nagyobb a lapja a buboréknál (lásd a shaderben az 1.2-t).
const SHEET := 1.2

var water: WaterZone
# {at, size, age, seed}: imbolyogva száll föl a felszínig.
var _rising: Array[Dictionary] = []
# {at, speed, size, age, last, seed}: apró, gyorsan elfogyó szemek.
var _fizz: Array[Dictionary] = []
# Volt-e mit rajzolni: üresen nem kell lépésenként újrarajzolni.
var _drawn := false


func _ready() -> void:
	var look := ShaderMaterial.new()
	look.shader = LOOK
	material = look


## Egy-két nagyobb buborék valakinek a szájától. A size a nagyobb állatoké.
func breathe(at: Vector2, size := 1.0) -> void:
	for i in randi_range(1, 3):
		_rising.append({"at": at + Vector2(randf_range(-6, 6), randf_range(-4, 4)), "size": randf_range(1.6, 4.2) * size, "age": randf() * 6.0, "seed": randf()})


## Egy rövid életű apró buborék (a penge, a kéz vagy a láb nyomában).
func fizz(at: Vector2, speed: Vector2, size: float, last: float) -> void:
	_fizz.append({"at": at, "speed": speed, "size": size, "age": 0.0, "last": last, "seed": randf()})


func count() -> int:
	return _fizz.size()


func _physics_process(delta: float) -> void:
	if water == null:
		_rising.clear()
		_fizz.clear()
		_redraw()
		return
	for one in _rising:
		one.age += delta
		one.at += Vector2(sin(one.age * 5.0) * 14.0, -58.0 - one.size * 6.0) * delta
	_rising = _rising.filter(func(one: Dictionary) -> bool: return one.age < 14.0 and water.holds(one.at))
	for one in _fizz:
		one.age += delta
		one.speed = one.speed * exp(-4.0 * delta) + Vector2(0, -60.0 * delta)
		one.at += one.speed * delta
	_fizz = _fizz.filter(func(one: Dictionary) -> bool: return one.age < one.last)
	_redraw()


func _redraw() -> void:
	var busy := not _rising.is_empty() or not _fizz.is_empty()
	if busy or _drawn:
		queue_redraw()
	_drawn = busy


func _draw() -> void:
	for one in _fizz:
		_bubble(one.at, one.size, one.seed, 0.0, 1.0 - one.age / one.last)
	for one in _rising:
		_bubble(one.at, one.size, one.seed, smoothstep(1.8, 4.2, one.size) * (0.8 + 0.2 * sin(one.age * 9.0)), 1.0)


# A flat: mennyire lapul el emelkedés közben (0..1). A mélyben alig éri fény.
func _bubble(at: Vector2, size: float, seed_: float, flat: float, fade: float) -> void:
	var half_ := Vector2(1.0 + 0.10 * flat, 1.0 - 0.18 * flat) * (size + 0.45) * SHEET
	var tone := Color(seed_, lerpf(1.0, 0.36, smoothstep(40.0, 900.0, at.y - water.level)), flat, fade)
	draw_primitive(PackedVector2Array([at - half_, at + Vector2(half_.x, -half_.y), at + half_, at + Vector2(-half_.x, half_.y)]), PackedColorArray([tone, tone, tone, tone]), CORNERS)
