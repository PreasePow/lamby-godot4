class_name DripFx
extends Node2D
## A vizes Lambyről lecsöpögő víz: a testéről lehulló cseppek, és a szétfröcskölő víz, amikor megrázza magát.

const TONE := Color(0.86, 0.94, 1.0, 0.85)

# Hol van alatta a talaj vagy a víz színe (pályaképpont); INF, ha egyik sincs a közelben.
var floor_y := INF
var _drops: Array[Dictionary] = []
var _rings: Array[Dictionary] = []
var _due := 0.0


func _ready() -> void:
	top_level = true
	z_index = 6


## Csöpög: az at a teste közepe, a rate a másodpercenkénti cseppek száma.
func drip(at: Vector2, speed: Vector2, rate: float, delta: float) -> void:
	_due += rate * delta
	while _due >= 1.0:
		_due -= 1.0
		# A haja széléről, a füle hegyéről, a sáljáról, a kezéről és a ruhája aljáról.
		var from: Vector2 = [Vector2(-15, -8), Vector2(15, -8), Vector2(-9, 4), Vector2(9, 4), Vector2(-12, 14), Vector2(12, 14), Vector2(-5, 18), Vector2(5, 18)].pick_random()
		_drops.append({"at": at + from + Vector2(randf_range(-2, 2), randf_range(-2, 2)), "speed": speed * 0.5 + Vector2(randf_range(-6, 6), 10), "size": randf_range(0.7, 1.3)})


## Megrázza magát: minden irányba repülnek a cseppek.
func spray(at: Vector2, many: int) -> void:
	for i in many:
		var way := Vector2.from_angle(randf_range(-PI, 0.35 * PI))
		_drops.append({"at": at + Vector2(way.x * 13.0, -12.0 + way.y * 12.0), "speed": way * randf_range(90, 260) + Vector2(0, -40), "size": randf_range(0.7, 1.5)})


func _physics_process(delta: float) -> void:
	if _drops.is_empty() and _rings.is_empty():
		return
	for drop in _drops:
		drop.speed.y += 900.0 * delta
		drop.at += drop.speed * delta
		if drop.at.y > floor_y and drop.speed.y > 0.0:
			drop.done = true
			if _rings.size() < 24:
				_rings.append({"at": Vector2(drop.at.x, floor_y), "age": 0.0, "wide": drop.size * 4.2})
	_drops = _drops.filter(func(drop: Dictionary) -> bool: return not drop.has("done") and drop.speed.y < 900.0)
	for ring in _rings:
		ring.age += delta / 0.3
	_rings = _rings.filter(func(ring: Dictionary) -> bool: return ring.age < 1.0)
	queue_redraw()


func _draw() -> void:
	for drop in _drops:
		# A gyors csepp csíkká nyúlik.
		var tail: Vector2 = -(drop.speed as Vector2) * 0.012
		draw_line(drop.at, drop.at + tail, Color(TONE, 0.5), drop.size * 1.2, true)
		draw_circle(drop.at, drop.size, TONE, true, -1.0, true)
	for ring in _rings:
		draw_set_transform(ring.at, 0.0, Vector2(1.0, 0.28))
		draw_arc(Vector2.ZERO, ring.wide * (0.3 + 0.7 * ring.age), 0.0, TAU, 14, Color(TONE, 0.6 * (1.0 - ring.age)), 0.8, true)
		draw_set_transform(Vector2.ZERO)
