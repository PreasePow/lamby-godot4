class_name SandSpray
extends MultiMeshInstance3D
## A fölvert homok: csomók, amiket a rák lába és teste kihány, és iszapfelhők, amik utána még sokáig állnak a vízben.
## Képpontban számol, a színpad terében (y fölfelé).

const LOOK := preload("res://shaders/sand_spray.gdshader")
const MOST := 260

var _bits: Array[Dictionary] = []
var _look := ShaderMaterial.new()


func _init() -> void:
	var quad := QuadMesh.new()
	quad.size = Vector2(2, 2)
	multimesh = MultiMesh.new()
	multimesh.transform_format = MultiMesh.TRANSFORM_3D
	multimesh.use_custom_data = true
	multimesh.mesh = quad
	multimesh.instance_count = MOST
	multimesh.visible_instance_count = 0
	multimesh.physics_interpolation_quality = MultiMesh.INTERP_QUALITY_FAST
	physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	_look.shader = LOOK
	_look.render_priority = 2
	_look.set_shader_parameter("noise_map", preload("res://assets/world/zaj.png"))
	material_override = _look
	cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	custom_aabb = AABB(Vector3(-20000, -20000, -800), Vector3(40000, 40000, 1600))


func begin() -> void:
	_bits.clear()
	multimesh.visible_instance_count = 0


func lit(light: Color) -> void:
	_look.set_shader_parameter("light", Vector3(maxf(light.r, 0.20), maxf(light.g, 0.24), maxf(light.b, 0.30)))


## Csomók egy pontból: way az átlagos sebességük, wild a szórása, size a méretük.
func fling(at: Vector3, count: int, way: Vector3, wild := 90.0, size := 15.0) -> void:
	for i in count:
		if _bits.size() >= MOST:
			return
		var push := way * randf_range(0.45, 1.15) + Vector3(randf_range(-wild, wild), randf_range(-wild, wild), randf_range(-wild, wild) * 0.3)
		_bits.append({"at": at + Vector3(randf_range(-14, 14), randf_range(-6, 8), randf_range(-12, 12)), "speed": push, "size": size * randf_range(0.5, 1.35), "age": 0.0, "last": randf_range(0.7, 1.5), "cloud": false, "seed": randf(), "tone": randf_range(0.75, 1.15)})


## Iszapfelhő: kibomlik, és lassan elül.
func haze(at: Vector3, count: int, wide := 40.0, size := 60.0, rise := 24.0) -> void:
	for i in count:
		if _bits.size() >= MOST - 40:
			return
		_bits.append({"at": at + Vector3(randf_range(-wide, wide), randf_range(-4, 18), randf_range(-20, 20)), "speed": Vector3(randf_range(-46, 46), rise * randf_range(0.4, 1.6), 0), "size": size * randf_range(0.6, 1.3), "age": 0.0, "last": randf_range(1.4, 3.0), "cloud": true, "seed": randf(), "tone": randf_range(0.8, 1.05)})


func _physics_process(delta: float) -> void:
	for i in range(_bits.size() - 1, -1, -1):
		var one: Dictionary = _bits[i]
		one.age += delta
		if one.age >= one.last:
			_bits[i] = _bits[-1]
			_bits.pop_back()
			continue
		var speed: Vector3 = one.speed
		if one.cloud:
			speed *= exp(-1.1 * delta)
		else:
			speed.y -= 430.0 * delta
			speed *= exp(-1.5 * delta)
		one.speed = speed
		one.at += speed * delta
	multimesh.visible_instance_count = _bits.size()
	for i in _bits.size():
		var one: Dictionary = _bits[i]
		var t: float = one.age / one.last
		var size: float = one.size
		var x := Vector3.RIGHT
		var long := 1.0
		if one.cloud:
			size *= 0.45 + 1.0 * sqrt(t)
			x = Vector3.RIGHT.rotated(Vector3.BACK, one.seed * TAU + t * 0.5)
		else:
			# Repülés közben megnyúlik a sebessége irányába.
			var flat := Vector3(one.speed.x, one.speed.y, 0)
			x = flat.normalized() if flat.length() > 20.0 else Vector3.RIGHT
			long = 1.0 + minf(1.1, flat.length() / 420.0)
			size *= 0.85 + 0.9 * t
		var y := Vector3.BACK.cross(x)
		multimesh.set_instance_transform(i, Transform3D(Basis(x * size * long, y * size, Vector3.BACK), one.at))
		multimesh.set_instance_custom_data(i, Color(one.seed, t, 1.0 if one.cloud else 0.0, one.tone))
