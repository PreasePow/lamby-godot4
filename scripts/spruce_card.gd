class_name SpruceCard
extends RefCounted
## Távoli fenyők: fánként egy keskeny lap, rajta a részletes fa képe. A tools/fenyolap/ készíti a rajzokat
## a SpruceTree fáiból, és azt is kiméri, hol tömör a fa belseje (CORES). Mivel a kamera mindig szemből néz, messziről ugyanolyannak látszik, mint a részletes fa.

const CORE := preload("res://shaders/tree_card.gdshader")
const EDGE := preload("res://shaders/tree_card_edge.gdshader")
const SHEET := preload("res://assets/world/fenyok.png")
const WAYS := preload("res://assets/world/fenyok_irany.png")
# A rajz alja és magassága a fa saját méretében (képpont).
const LOW := -45.0
const HIGH := 565.0
const WIDE := HIGH * 400.0 / 640.0
# A fák közös körvonala fentről lefelé: (magasság, félszélesség) a lap arányában. Kifelé nem rajzolunk fölöslegesen.
const HULL := [Vector2(0, 0.1), Vector2(0.2, 0.47), Vector2(0.54, 0.82), Vector2(0.98, 0.9)]

# A tömör belső sorai (magasság), és változatonként a szélessége balra és jobbra, a lap felének arányában.
const ROWS := [0.14, 0.24, 0.34, 0.46, 0.58, 0.7, 0.8, 0.88]
const CORES: Array[Vector2] = [Vector2(0.000, 0.000), Vector2(0.000, 0.000), Vector2(0.090, 0.080), Vector2(0.088, 0.075), Vector2(0.115, 0.080), Vector2(0.337, 0.266), Vector2(0.340, 0.278), Vector2(0.233, 0.261), Vector2(0.000, 0.000), Vector2(0.017, 0.030), Vector2(0.075, 0.095), Vector2(0.165, 0.130), Vector2(0.215, 0.129), Vector2(0.231, 0.350), Vector2(0.260, 0.202), Vector2(0.328, 0.305), Vector2(0.010, 0.010), Vector2(0.060, 0.040), Vector2(0.195, 0.180), Vector2(0.237, 0.214), Vector2(0.315, 0.325), Vector2(0.321, 0.390), Vector2(0.429, 0.352), Vector2(0.333, 0.688), Vector2(0.050, 0.005), Vector2(0.080, 0.080), Vector2(0.065, 0.040), Vector2(0.134, 0.081), Vector2(0.115, 0.252), Vector2(0.290, 0.574), Vector2(0.367, 0.239), Vector2(0.348, 0.420), Vector2(0.100, 0.055), Vector2(0.102, 0.042), Vector2(0.050, 0.105), Vector2(0.255, 0.220), Vector2(0.153, 0.195), Vector2(0.365, 0.340), Vector2(0.235, 0.304), Vector2(0.080, 0.075), Vector2(0.000, 0.000), Vector2(0.000, 0.000), Vector2(0.145, 0.035), Vector2(0.075, 0.053), Vector2(0.109, 0.093), Vector2(0.365, 0.125), Vector2(0.407, 0.240), Vector2(0.250, 0.290), Vector2(0.000, 0.000), Vector2(0.015, 0.010), Vector2(0.065, 0.125), Vector2(0.059, 0.067), Vector2(0.135, 0.146), Vector2(0.165, 0.360), Vector2(0.303, 0.242), Vector2(0.300, 0.344), Vector2(0.011, 0.005), Vector2(0.022, 0.114), Vector2(0.225, 0.235), Vector2(0.185, 0.283), Vector2(0.295, 0.281), Vector2(0.370, 0.418), Vector2(0.496, 0.436), Vector2(0.388, 0.533), Vector2(0.015, 0.020), Vector2(0.054, 0.047), Vector2(0.075, 0.140), Vector2(0.182, 0.235), Vector2(0.248, 0.272), Vector2(0.380, 0.466), Vector2(0.314, 0.310), Vector2(0.213, 0.425), Vector2(0.076, 0.029), Vector2(0.131, 0.042), Vector2(0.120, 0.100), Vector2(0.093, 0.112), Vector2(0.110, 0.180), Vector2(0.345, 0.320), Vector2(0.105, 0.299), Vector2(0.085, 0.080)]

static var _looks: Array[ShaderMaterial] = []
static var _shapes: Array[ArrayMesh] = []


## Az összes távoli fa két rajzolással: a belsejük és a szélük. A places a talpuk helye és a méretük,
## a which 0..9 közti változat.
static func forest(places: Array[Transform3D], tints: PackedColorArray, which: PackedInt32Array) -> Node3D:
	if _looks.is_empty():
		_make()
	var order := range(places.size())
	# Elölről hátrafelé, így ami takarásban van, azt a videókártya ki se színezi.
	order.sort_custom(func(a: int, b: int) -> bool: return places[a].origin.z > places[b].origin.z)
	var whole := Node3D.new()
	for part in 2:
		var many := MultiMesh.new()
		many.transform_format = MultiMesh.TRANSFORM_3D
		many.use_colors = true
		many.use_custom_data = true
		many.mesh = _shapes[part]
		many.instance_count = places.size()
		for n in order.size():
			var i: int = order[n]
			many.set_instance_transform(n, places[i])
			many.set_instance_color(n, tints[i])
			many.set_instance_custom_data(n, Color(which[i] / 10.0, 0, 0))
		var node := MultiMeshInstance3D.new()
		node.multimesh = many
		node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		node.material_override = _looks[part]
		whole.add_child(node)
	return whole


static func _make() -> void:
	for shader: Shader in [CORE, EDGE]:
		var look := ShaderMaterial.new()
		look.shader = shader
		look.set_shader_parameter("sheet", SHEET)
		look.set_shader_parameter("ways", WAYS)
		look.set_shader_parameter("cores", PackedVector2Array(CORES))
		_looks.append(look)
	# Az átlátszó szélek minden tömör dolog után jönnek.
	_looks[1].render_priority = 1
	# A sarkok: magasság, oldal, belső sor (0 = a külső körvonalon van).
	var inside := []
	var around := [Vector3(HULL[0].x, -1, 0), Vector3(HULL[0].x, 1, 0), Vector3(ROWS[0], 1, 0), Vector3(ROWS[0], -1, 0)]
	for i in ROWS.size() - 1:
		var up: float = ROWS[i]
		var low: float = ROWS[i + 1]
		inside.append_array([Vector3(up, -1, i + 1), Vector3(up, 1, i + 1), Vector3(low, 1, i + 2), Vector3(low, -1, i + 2)])
		for side: float in [-1.0, 1.0]:
			around.append_array([Vector3(up, side, 0), Vector3(up, side, i + 1), Vector3(low, side, i + 2), Vector3(low, side, 0)])
	around.append_array([Vector3(ROWS[-1], -1, 0), Vector3(ROWS[-1], 1, 0), Vector3(HULL[-1].x, 1, 0), Vector3(HULL[-1].x, -1, 0)])
	for corners: Array in [inside, around]:
		_shapes.append(_card(corners))


# Négyszögekből álló háló; a belső pontokat az árnyaló húzza a helyükre, fánként máshová.
static func _card(corners: Array) -> ArrayMesh:
	var tool := SurfaceTool.new()
	tool.begin(Mesh.PRIMITIVE_TRIANGLES)
	for q in range(0, corners.size(), 4):
		for k: int in [0, 1, 2, 0, 2, 3]:
			var at: Vector3 = corners[q + k]
			var up := LOW + HIGH * (1.0 - at.x)
			var wide := 1.0 if at.z > 0.0 else _hull(at.x)
			var high := clampf(up / 450.0, 0.0, 1.2)
			tool.set_uv(Vector2(0.5 + at.y * wide * 0.5, at.x))
			tool.set_uv2(Vector2(high * high * 6.3, at.z))
			tool.add_vertex(Vector3(at.y * wide * WIDE * 0.5, up, 0))
	tool.index()
	return tool.commit()


# A külső körvonal félszélessége ezen a magasságon.
static func _hull(at: float) -> float:
	for i in HULL.size() - 1:
		if at <= HULL[i + 1].x:
			return lerpf(HULL[i].y, HULL[i + 1].y, (at - HULL[i].x) / (HULL[i + 1].x - HULL[i].x))
	return HULL[-1].y
