class_name FishShoal
extends Node3D
## Apró halak raja: néha átúszik a képen, egymáshoz igazodva, és szétrebben Lamby és a békák elől. Csak látvány.
## Méret: képpont, a 2D-s pálya helyein (lefelé pozitív y) számol.

const COUNT := 13

var room: CaveRoom
var _many := MultiMesh.new()
var _at := PackedVector3Array()
var _speed := PackedVector3Array()
var _goal := Vector2.ZERO
var _wait := 0.0
var _rng := RandomNumberGenerator.new()
var _wag := PackedFloat32Array()


func build(where: CaveRoom, look: Material, seed_: int) -> void:
	room = where
	_rng.seed = seed_
	var ink := SolidMesh.new()
	ink.smooth = true
	var back: Color = [Color(0.3, 0.55, 0.62), Color(0.75, 0.42, 0.24), Color(0.5, 0.45, 0.72)][seed_ % 3]
	ink.tube(PackedVector3Array([Vector3(-6, 0, 0), Vector3(-3, 0, 0), Vector3(1, 0.2, 0), Vector3(4.5, 0, 0), Vector3(6.6, -0.2, 0)]), PackedFloat32Array([0.5, 1.5, 2.5, 1.8, 0.4]), back, back.lightened(0.35), 7)
	ink.done()
	ink.smooth = false
	for side: float in [1.0, -1.0]:
		var out := Vector3(0, 0, side)
		ink.face(Vector3(-5.4, 0, 0), Vector3(-10.4, 3.9, 0), Vector3(-8.6, 0, 0), Vector3(-10.4, -3.9, 0), out, back.lightened(0.2), back.lightened(0.4))
		ink.face(Vector3(1.5, 2.2, 0), Vector3(-0.5, 4.6, 0), Vector3(-2.4, 3.4, 0), Vector3(-2.4, 1.6, 0), out, back, back.lightened(0.3))
		ink.ball(Vector3(4.4, 0.6, side * 1.3), Vector3(1.4, 1.4, 0.8), Color(0.95, 0.98, 0.9, 0.0), 6, 4)
		ink.ball(Vector3(4.8, 0.6, side * 1.7), Vector3(0.8, 0.9, 0.5), Color(0.02, 0.02, 0.03), 5, 4)
	_many.transform_format = MultiMesh.TRANSFORM_3D
	_many.use_colors = true
	_many.mesh = ink.mesh()
	_many.instance_count = COUNT
	_many.custom_aabb = AABB(Vector3(-300, -300, -200), Vector3(600, 600, 300))
	var node := MultiMeshInstance3D.new()
	node.multimesh = _many
	node.material_override = look
	node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(node)
	_at.resize(COUNT)
	_speed.resize(COUNT)
	_wag.resize(COUNT)
	for i in COUNT:
		_wag[i] = _rng.randf() * TAU


## Elrejti, aztán egy idő múlva előbújik valamelyik zugból.
func begin() -> void:
	visible = false
	_wait = _rng.randf_range(2.0, 12.0)


func _physics_process(delta: float) -> void:
	_wait -= delta
	if not visible:
		if _wait <= 0.0:
			_appear()
		return
	if _wait <= 0.0:
		_goal = room.free_spot(_rng)
		_wait = _rng.randf_range(3.0, 7.0)
		# Néha hosszabb időre eltűnik, ha épp nem látszik.
		var lamby := room.player()
		if _rng.randf() < 0.35 and lamby != null and Vector2(_at[0].x, _at[0].y).distance_to(lamby.global_position) > 900.0:
			visible = false
			_wait = _rng.randf_range(8.0, 25.0)
			return
	var middle := Vector3.ZERO
	var drift := Vector3.ZERO
	for i in COUNT:
		middle += _at[i] / COUNT
		drift += _speed[i] / COUNT
	var scares: Array[Vector2] = []
	var player := room.player()
	if player != null:
		scares.append(player.global_position)
	for frog in room.frogs:
		scares.append(frog.position)
	for blast: Dictionary in room.water.hollows:
		scares.append(blast.at)
	position = Vector3(middle.x, -middle.y, 0)
	for i in COUNT:
		var p := _at[i]
		var flat := Vector2(p.x, p.y)
		var push := (_goal - flat).normalized() * 34.0
		var pull := Vector3(push.x, push.y, 0) + (middle - p) * 0.7 + (drift - _speed[i]) * 1.6
		pull.z += (-70.0 + 34.0 * sin(i * 2.4) - p.z) * 1.4
		for k in COUNT:
			var gap := p - _at[k]
			var far := gap.length()
			if k != i and far < 19.0:
				pull += gap / maxf(far, 0.5) * (19.0 - far) * 9.0
		for scare in scares:
			var gap := flat - scare
			if gap.length() < 150.0:
				var flee := gap.normalized() * (150.0 - gap.length()) * 14.0
				pull += Vector3(flee.x, flee.y, 0)
		var wall := room.shape.at(flat)
		if wall < 46.0:
			var free := room.shape.away(flat) * (46.0 - wall) * 16.0
			pull += Vector3(free.x, free.y, 0)
		var speed := (_speed[i] + pull * delta).limit_length(330.0)
		speed = speed.lerp(speed.normalized() * clampf(speed.length(), 42.0, 86.0), 1.0 - exp(-1.8 * delta))
		_speed[i] = speed
		p += speed * delta
		_at[i] = p
		_wag[i] += delta * (7.0 + speed.length() * 0.09)
		var way := Vector3(speed.x, -speed.y * 0.7, speed.z).normalized()
		var turn := Basis(way, Vector3.UP, way.cross(Vector3.UP).normalized()).orthonormalized() * Basis(Vector3.UP, sin(_wag[i]) * 0.34)
		_many.set_instance_transform(i, Transform3D(turn.scaled(Vector3.ONE * (0.8 + 0.5 * fposmod(i * 0.37, 1.0))), Vector3(p.x, -p.y, p.z) - position))
		if (Engine.get_physics_frames() + i) % 12 == 0:
			var light := room.light_at(Vector3(p.x, -p.y, p.z))
			_many.set_instance_color(i, Color(light.r * 1.3, light.g * 1.3, light.b * 1.3))


func _appear() -> void:
	var from := room.free_spot(_rng)
	var player := room.player()
	# Ne a szeme előtt bukkanjon elő.
	if player != null and from.distance_to(player.global_position) < 780.0:
		_wait = 0.4
		return
	_goal = room.free_spot(_rng)
	for i in COUNT:
		_at[i] = Vector3(from.x + _rng.randf_range(-40, 40), from.y + _rng.randf_range(-30, 30), _rng.randf_range(-110, -30))
		_speed[i] = Vector3(_rng.randf_range(-40, 40), _rng.randf_range(-20, 20), 0)
	visible = true
	_wait = _rng.randf_range(3.0, 7.0)
