class_name SandBed
extends MeshInstance3D
## Az óriási terem homokja. A páncélos rákszörny ebbe ássa be magát: fölpúposodik fölötte, járatot hagy maga után, a csapásai nyomán pedig
## kráter marad, ami lassan visszatelik. A formáját a shaders/sand_bed.gdshader adja, itt csak az adatai vannak.

const LOOK := preload("res://shaders/sand_bed.gdshader")
const STEP := 18.0
# A sorok: elöl a lapos perem mélysége, hátul a falra fölkúszó homok magassága.
const FRONT: Array[float] = [70.0, 46.0, 18.0, -14.0, -46.0]
const CLIMB: Array[float] = [9.0, 20.0, 33.0, 48.0, 66.0, 86.0, 110.0, 138.0]

var heap := Vector4(0, 300, 0, 0)
var track := Vector4.ZERO
var ember := Vector4.ZERO
var _dents: Array[Vector4] = []
var _next := 0
var _look := ShaderMaterial.new()


func build(room: ArenaRoom, from: float, to: float) -> void:
	var points := PackedVector3Array()
	var tones := PackedColorArray()
	var slopes := PackedVector2Array()
	var order := PackedInt32Array()
	var wide := FRONT.size() + CLIMB.size()
	var columns := int((to - from) / STEP)
	for i in columns + 1:
		var x := from + i * STEP
		var ground := room.shape.reach(Vector2(x, 1450), Vector2.DOWN).y
		var tilt := (room.shape.reach(Vector2(x - 40.0, 1450), Vector2.DOWN).y - room.shape.reach(Vector2(x + 40.0, 1450), Vector2.DOWN).y) / 80.0
		var ends := smoothstep(from, from + 170.0, x) * smoothstep(to, to - 170.0, x)
		for k in wide:
			var up := 0.0 if k < FRONT.size() else CLIMB[k - FRONT.size()]
			var z := FRONT[k] if k < FRONT.size() else maxf(-46.0 - 330.0 * (1.0 - exp(-up / 74.0)), room._depth(Vector2(x, ground - up)) + 12.0)
			var at := Vector3(x, -ground + up - (7.0 if k == 0 else 0.0), z)
			points.append(at)
			var light := room.light_at(at + Vector3(0, 50, 40))
			tones.append(Color(light.r, light.g, light.b, ends * (1.0 if k < wide - 4 else [0.86, 0.58, 0.30, 0.0][k - wide + 4])))
			slopes.append(Vector2(tilt, 0.0 if k < FRONT.size() else 0.45))
			if i < columns and k < wide - 1:
				var n := i * wide + k
				order.append_array([n, n + 1, n + wide, n + 1, n + wide + 1, n + wide])
	var parts := []
	parts.resize(Mesh.ARRAY_MAX)
	parts[Mesh.ARRAY_VERTEX] = points
	parts[Mesh.ARRAY_COLOR] = tones
	parts[Mesh.ARRAY_TEX_UV] = slopes
	parts[Mesh.ARRAY_INDEX] = order
	var net := ArrayMesh.new()
	net.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, parts)
	mesh = net
	custom_aabb = net.get_aabb().grow(260.0)
	cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_look.shader = LOOK
	_look.set_shader_parameter("noise_map", preload("res://assets/world/zaj.png"))
	material_override = _look
	begin()


func begin() -> void:
	_dents.clear()
	for i in 6:
		_dents.append(Vector4(0, 100, 0, 0))
	heap = Vector4(0, 300, 0, 0)
	track = Vector4.ZERO


## Kráter: becsapódás nyoma, ami lassan visszatelik.
func dent(x: float, wide: float, deep: float) -> void:
	# A közeli régit mélyíti, hogy ne fogyjon el a hely.
	for i in 6:
		if _dents[i].z > 2.0 and absf(_dents[i].x - x) < wide * 0.6:
			_dents[i] = Vector4(lerpf(_dents[i].x, x, 0.5), maxf(_dents[i].y, wide), maxf(_dents[i].z, deep), 0)
			return
	_dents[_next] = Vector4(x, wide, deep, 0)
	_next = (_next + 1) % 6


func _physics_process(delta: float) -> void:
	for i in 6:
		_dents[i].z = maxf(0.0, _dents[i].z - delta * (1.2 + 0.05 * _dents[i].z))
	_look.set_shader_parameter("dents", _dents)
	_look.set_shader_parameter("heap", heap)
	_look.set_shader_parameter("track", track)
	_look.set_shader_parameter("ember", ember)
