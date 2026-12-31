class_name SpruceCard
extends RefCounted
## Távoli fenyők: fánként egy keskeny lap, rajta a részletes fa képe. A tools/fenyolap/ készíti a rajzokat
## a SpruceTree fáiból. Mivel a kamera mindig szemből néz, messziről ugyanolyannak látszik, mint a részletes fa.

const LOOK := preload("res://shaders/tree_card.gdshader")
const SHEET := preload("res://assets/world/fenyok.png")
const WAYS := preload("res://assets/world/fenyok_irany.png")
# A rajz alja és magassága a fa saját méretében (képpont).
const LOW := -45.0
const HIGH := 565.0
const WIDE := HIGH * 400.0 / 640.0
# A fák közös körvonala fentről lefelé: (magasság, félszélesség) a lap arányában. Kifelé nem rajzolunk fölöslegesen.
const HULL := [Vector2(0, 0.1), Vector2(0.2, 0.47), Vector2(0.54, 0.82), Vector2(0.98, 0.9)]

static var _look: ShaderMaterial
static var _shape: ArrayMesh


## Az összes távoli fa egyetlen rajzolással. A places a talpuk helye és a méretük, a which 0..9 közti változat.
static func forest(places: Array[Transform3D], tints: PackedColorArray, which: PackedInt32Array) -> MultiMeshInstance3D:
	var order := range(places.size())
	# Elölről hátrafelé, így ami mögötte van, azt a videókártya ki se színezi.
	order.sort_custom(func(a: int, b: int) -> bool: return places[a].origin.z > places[b].origin.z)
	var many := MultiMesh.new()
	many.transform_format = MultiMesh.TRANSFORM_3D
	many.use_colors = true
	many.use_custom_data = true
	many.mesh = _card()
	many.instance_count = places.size()
	for n in order.size():
		var i: int = order[n]
		many.set_instance_transform(n, places[i])
		many.set_instance_color(n, tints[i])
		many.set_instance_custom_data(n, Color(which[i] / 10.0, 0, 0))
	var node := MultiMeshInstance3D.new()
	node.multimesh = many
	node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	if _look == null:
		_look = ShaderMaterial.new()
		_look.shader = LOOK
		_look.set_shader_parameter("sheet", SHEET)
		_look.set_shader_parameter("ways", WAYS)
	node.material_override = _look
	return node


static func _card() -> ArrayMesh:
	if _shape != null:
		return _shape
	var points := PackedVector3Array()
	var spots := PackedVector2Array()
	var sway := PackedVector2Array()
	var order := PackedInt32Array()
	for i in HULL.size():
		var row: Vector2 = HULL[i]
		var up := LOW + HIGH * (1.0 - row.x)
		for side: float in [-1.0, 1.0]:
			points.append(Vector3(side * row.y * WIDE * 0.5, up, 0))
			spots.append(Vector2(0.5 + side * row.y * 0.5, row.x))
			var high := clampf(up / 450.0, 0.0, 1.2)
			sway.append(Vector2(high * high * 6.3, 0))
		if i > 0:
			var k := i * 2
			order.append_array([k - 2, k - 1, k + 1, k - 2, k + 1, k])
	var arrays := []
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX] = points
	arrays[Mesh.ARRAY_TEX_UV] = spots
	arrays[Mesh.ARRAY_TEX_UV2] = sway
	arrays[Mesh.ARRAY_INDEX] = order
	_shape = ArrayMesh.new()
	_shape.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
	return _shape
