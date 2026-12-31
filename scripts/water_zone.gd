class_name WaterZone
extends RefCounted
## Egy tó vagy medence a pályán: hol van benne víz, és hol a felszíne.

var outline := PackedVector2Array()
var level := 0.0


func _init(shape: PackedVector2Array, surface: float) -> void:
	outline = shape
	level = surface


## Víz van-e ezen a ponton (a buborékoknak).
func holds(at: Vector2) -> bool:
	return depth(at) > 2.0


## Milyen mélyen van ez a pont a felszín alatt. 0 vagy kevesebb: nincs vízben.
func depth(at: Vector2) -> float:
	var down := at.y - level
	if down < -40.0:
		return down
	# A felszín közelében elég, ha a tó fölött van.
	var probe := Vector2(at.x, maxf(at.y, level + 2.0))
	return down if Geometry2D.is_point_in_polygon(probe, outline) else -INF
