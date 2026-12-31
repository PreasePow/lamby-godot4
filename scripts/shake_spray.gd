class_name ShakeSpray
extends MultiMeshInstance3D
## Bent, a szobában: a vizes Lambyről szétrepülő cseppek, amikor megrázza magát. A földre érve kis folttá lapulnak.
## Kint ugyanezt a DripFx rajzolja. Minden távolság képpontban van, a csomópont méretezi át a térre.

const MANY := 90
const TONE := Color(0.86, 0.94, 1.0, 0.8)
const FALL := 900.0
# Ennyi ideig látszik a folt a padlón (másodperc).
const STAIN := 0.9

var _drops: Array[Dictionary] = []


func _init() -> void:
	var drop := SphereMesh.new()
	drop.radius = 1.0
	drop.height = 2.0
	drop.radial_segments = 6
	drop.rings = 3
	var look := StandardMaterial3D.new()
	look.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	look.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	look.albedo_color = TONE
	drop.material = look
	multimesh = MultiMesh.new()
	multimesh.transform_format = MultiMesh.TRANSFORM_3D
	multimesh.mesh = drop
	multimesh.instance_count = MANY
	multimesh.visible_instance_count = 0
	cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	custom_aabb = AABB(Vector3.ONE * -2000.0, Vector3.ONE * 4000.0)
	physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	set_process(false)


## Az at a teste közepe, a ground a padló magassága.
func burst(at: Vector3, ground: float, many: int) -> void:
	for i in mini(many, MANY - _drops.size()):
		var way := Vector3(randf_range(-1, 1), randf_range(-0.25, 0.9), randf_range(-1, 1)).normalized()
		_drops.append({"at": at + way * 15.0 + Vector3(0, 8, 0), "speed": way * randf_range(80, 210), "size": randf_range(0.7, 1.4), "ground": ground, "lies": 0.0})
	set_process(true)


func _process(delta: float) -> void:
	for drop in _drops:
		if drop.lies > 0.0:
			drop.lies += delta
			continue
		drop.speed.y -= FALL * delta
		drop.at += drop.speed * delta
		if drop.at.y <= drop.ground + 0.4:
			drop.at.y = drop.ground + 0.4
			drop.lies = delta
	_drops = _drops.filter(func(drop: Dictionary) -> bool: return drop.lies < STAIN)
	multimesh.visible_instance_count = _drops.size()
	for i in _drops.size():
		var drop := _drops[i]
		var shape := Basis.from_scale(Vector3.ONE * float(drop.size))
		if drop.lies > 0.0:
			var wide: float = drop.size * 2.4 * (1.0 - drop.lies / STAIN)
			shape = Basis.from_scale(Vector3(wide, 0.15, wide))
		else:
			# A gyors csepp csíkká nyúlik.
			var speed: Vector3 = drop.speed
			shape = Basis(Quaternion(Vector3.UP, speed.normalized())) * Basis.from_scale(Vector3(drop.size, drop.size * (1.0 + speed.length() * 0.008), drop.size))
		multimesh.set_instance_transform(i, Transform3D(shape, drop.at))
	if _drops.is_empty():
		set_process(false)
