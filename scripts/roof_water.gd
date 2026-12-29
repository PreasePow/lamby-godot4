class_name RoofWater
extends RefCounted
## Az esővíz útja a házakon: lefut a tetőn, az ejtőcső végén kiömlik, és a földön elfolyik.
## Csak a vízfelületeket gyűjti; a mozgásukat és az erejüket a runoff.gdshader adja az időjárásból.

const LOOK := preload("res://shaders/runoff.gdshader")

enum Kind { ROOF, JET, GROUND }

# A talaj magassága (x, z) helyen, képpontban.
var floor_at: Callable
# Ahol a kifolyó víz földet ér (képpont): itt fröccsen, és innen hallani.
var outlets: Array[Vector3] = []

var _points := PackedVector3Array()
var _normals := PackedVector3Array()
# UV: a víz útja képpontban (x = keresztben, y = lefelé). UV2: x = melyik fajta, y = mennyire fogyott el.
var _uvs := PackedVector2Array()
var _kinds := PackedVector2Array()


func _init(ground: Callable) -> void:
	floor_at = ground


## Tetősík: az a és a b a gerinc, a c és a d az eresz két sarka (a fölött d, b fölött c).
func roof(a: Vector3, b: Vector3, c: Vector3, d: Vector3) -> void:
	var wide := a.distance_to(b)
	var long := a.distance_to(d)
	var shift := fposmod(a.x * 1.7 + a.z, 400.0)
	_quad([a, b, c, d], [Vector2(shift, 0), Vector2(shift + wide, 0), Vector2(shift + wide, long), Vector2(shift, long)], Kind.ROOF, [0.0, 0.0, 0.0, 0.0], (c - a).cross(b - a).normalized())


## Az ejtőcső végéből kiömlő sugár, aztán a földön szétterülő erecske. A mouth a cső szája, a way (x, z) merre folyik.
func pour(mouth: Vector3, way: Vector2, long: float) -> void:
	var ahead := Vector3(way.x, 0, way.y)
	var ground: float = floor_at.call(mouth.x + way.x * 12.0, mouth.z + way.y * 12.0) + 3.0
	var fall := mouth.y - ground
	var line: Array[Vector3] = []
	for i in 7:
		var t := i / 6.0
		line.append(mouth + ahead * 14.0 * t - Vector3(0, fall * (0.25 * t + 0.75 * t * t), 0))
	const SIDES := 6
	var side := Vector3(-way.y, 0, way.x)
	for i in 6:
		for k in SIDES:
			var corners: Array = []
			var places: Array = []
			var outs: Array[Vector3] = []
			for pair: Vector2i in [Vector2i(i, k), Vector2i(i, k + 1), Vector2i(i + 1, k + 1), Vector2i(i + 1, k)]:
				var a := TAU * pair.y / SIDES
				var along := (line[mini(pair.x + 1, 6)] - line[maxi(pair.x - 1, 0)]).normalized()
				var out := side * cos(a) + side.cross(along) * sin(a)
				outs.append(out)
				corners.append(line[pair.x] + out * lerpf(2.7, 4.0, pair.x / 6.0))
				places.append(Vector2(pair.y * 3.4, pair.x * 4.0))
			_quad(corners, places, Kind.JET, [0.0, 0.0, 0.0, 0.0], Vector3.UP, outs)
	outlets.append(line[6])
	# Az erecske: kanyarogva követi a talajt, egyre szélesebb és sekélyebb.
	const PARTS := 9
	var rows: Array = []
	for i in PARTS + 1:
		var t := float(i) / PARTS
		var at := mouth + ahead * (9.0 + long * t) + side * sin(t * 5.0 + mouth.x) * 5.0 * t
		var half := lerpf(6.0, 13.0, t)
		var row: Array[Vector3] = []
		for edge: float in [-1.0, 1.0]:
			var p := at + side * edge * half
			row.append(Vector3(p.x, floor_at.call(p.x, p.z) + 2.6, p.z))
		rows.append(row)
	for i in PARTS:
		var u := float(i) / PARTS
		var v := float(i + 1) / PARTS
		_quad([rows[i][0], rows[i][1], rows[i + 1][1], rows[i + 1][0]], [Vector2(-1, u * long), Vector2(1, u * long), Vector2(1, v * long), Vector2(-1, v * long)], Kind.GROUND, [u, u, v, v], Vector3.UP)


func _quad(corners: Array, places: Array, kind: Kind, spent: Array, normal: Vector3, outs: Array[Vector3] = []) -> void:
	for k: int in [0, 1, 2, 0, 2, 3]:
		_points.append(corners[k])
		_normals.append(normal if outs.is_empty() else outs[k])
		_uvs.append(places[k])
		_kinds.append(Vector2(kind, spent[k]))


func is_empty() -> bool:
	return _points.is_empty()


func mesh() -> ArrayMesh:
	var arrays := []
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX] = _points
	arrays[Mesh.ARRAY_NORMAL] = _normals
	arrays[Mesh.ARRAY_TEX_UV] = _uvs
	arrays[Mesh.ARRAY_TEX_UV2] = _kinds
	var result := ArrayMesh.new()
	result.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
	return result
