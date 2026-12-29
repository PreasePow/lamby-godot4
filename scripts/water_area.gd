class_name WaterArea
extends Node2D
## Víz a pályán. Egyelőre csak látvány: úszás még nincs, a fenekén járni lehet.

var outline := PackedVector2Array()
# A víz felszíne.
var level := 0.0


func _draw() -> void:
	var order := Geometry2D.triangulate_polygon(outline)
	var arrays := []
	arrays.resize(Mesh.ARRAY_MAX)
	var uvs := PackedVector2Array()
	for p in outline:
		uvs.append(Vector2(p.x, p.y - level))
	arrays[Mesh.ARRAY_VERTEX] = outline
	arrays[Mesh.ARRAY_TEX_UV] = uvs
	arrays[Mesh.ARRAY_INDEX] = order
	_mesh = ArrayMesh.new()
	_mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays, [], {}, Mesh.ARRAY_FLAG_USE_2D_VERTICES)
	draw_mesh(_mesh, null)


# A rajzolás hivatkozik rá, ezért meg kell tartani.
var _mesh: ArrayMesh
