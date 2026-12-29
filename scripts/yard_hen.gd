class_name YardHen
extends Node3D
## Kapirgáló tyúk a háttérben: sétál, csipeget, és arrébb szalad, ha Lamby a közelébe fut. Csak látvány.

# Ezek között mozog (képpont).
var from := 0.0
var to := 100.0
var floor_at: Callable
var coat := Color(0.95, 0.92, 0.86)

var _head := MeshInstance3D.new()
var _speed := 0.0
var _side := 1.0
var _timer := 0.0
var _peck := 0.0
var _step := 0.0
var _rng := RandomNumberGenerator.new()


## A törzse és a feje két külön háló, hogy csipegetni tudjon.
func build(look: Material, number: int) -> void:
	_rng.seed = number * 77 + 5
	var body := SolidMesh.new()
	body.rock(Vector3(0, 7, 0), Vector3(27, 19, 18), coat, _rng, 10, 5)
	body.rock(Vector3(-13, 14, 0), Vector3(12, 15, 6), coat.darkened(0.12), _rng, 7, 3)
	for z: float in [-8.0, 8.0]:
		body.rock(Vector3(-2, 11, z), Vector3(17, 10, 4), coat.darkened(0.08), _rng, 7, 3)
	for z: float in [-3.5, 3.5]:
		body.tube(PackedVector3Array([Vector3(1, 8, z), Vector3(2, 0, z)]), PackedFloat32Array([1.1, 0.9]), Color(0.93, 0.66, 0.3), Color(0.93, 0.66, 0.3), 4)
		body.box(Vector3(4, -0.4, z), Vector3(6, 1.2, 4), Color(0.93, 0.66, 0.3), Color(0.93, 0.66, 0.3))
	var trunk := MeshInstance3D.new()
	trunk.mesh = body.mesh()
	trunk.material_override = look
	add_child(trunk)
	var head := SolidMesh.new()
	head.tube(PackedVector3Array([Vector3(0, -3, 0), Vector3(3, 9, 0)]), PackedFloat32Array([5, 3.6]), coat, coat, 7)
	head.rock(Vector3(4, 7, 0), Vector3(9.5, 9, 8.5), coat, _rng, 8, 4)
	head.tube(PackedVector3Array([Vector3(8, 11, 0), Vector3(13, 10, 0)]), PackedFloat32Array([1.8, 0.3]), Color(0.95, 0.68, 0.28), Color(0.95, 0.68, 0.28), 5)
	for k in 3:
		head.rock(Vector3(1.6 + k * 2.4, 14.6, 0), Vector3(3, 4.6 - absf(k - 1.0), 2.2), Color(0.8, 0.22, 0.2), _rng, 6, 2)
	head.rock(Vector3(8, 6, 0), Vector3(2.4, 4, 2.4), Color(0.8, 0.22, 0.2), _rng, 6, 2)
	for z: float in [-3.9, 3.9]:
		head.rock(Vector3(6, 11, z), Vector3(1.7, 1.7, 1.4), Color(0.12, 0.1, 0.12), _rng, 6, 2)
	_head.mesh = head.mesh()
	_head.material_override = look
	_head.position = Vector3(10, 20, 0)
	add_child(_head)
	physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	_side = 1.0 if number % 2 == 0 else -1.0


func _process(delta: float) -> void:
	_timer -= delta
	var player := get_tree().get_first_node_in_group("player") as CharacterBody2D
	var scared := false
	if player != null:
		var gap := position.x - player.global_position.x
		if absf(gap) < 130.0 and absf(player.velocity.x) > 200.0:
			scared = true
			_side = signf(gap) if gap != 0.0 else 1.0
	if scared:
		_speed = 150.0
		_timer = 0.5
		_peck = 0.0
	elif _timer <= 0.0:
		_timer = _rng.randf_range(0.7, 2.6)
		var walks := _rng.randf() < 0.45
		_speed = 26.0 if walks else 0.0
		if walks and _rng.randf() < 0.5:
			_side = -_side
		_peck = 0.0 if walks else _timer
	if position.x > to:
		_side = -1.0
	elif position.x < from:
		_side = 1.0
	position.x += _side * _speed * delta
	_step += _speed * delta * 0.32
	position.y = floor_at.call(position.x, position.z) + absf(sin(_step)) * (1.6 if _speed < 100.0 else 4.0)
	rotation.y = lerp_angle(rotation.y, 0.35 if _side > 0.0 else PI - 0.35, 1.0 - exp(-9.0 * delta))
	rotation.z = 0.0
	# Csipegetéskor a feje a földig hajol, séta közben biccent.
	_peck = maxf(0.0, _peck - delta)
	var bow := 0.0
	if _peck > 0.0:
		bow = -1.5 * smoothstep(0.1, 0.7, 0.5 + 0.5 * sin(_peck * 9.0)) * smoothstep(0.0, 0.25, _peck)
	else:
		bow = 0.14 * sin(_step * 2.0)
	_head.rotation.z = lerpf(_head.rotation.z, bow, 1.0 - exp(-18.0 * delta))
