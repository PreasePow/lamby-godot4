class_name CaveRubble
extends RailEnemy
## Kőomlás a továbbvezető járat szájában. Karddal és varázslattal is szét lehet verni: minden ütéstől megroggyan,
## a végén a kövek szétrepülnek és a vízben lassan leülepednek. Szétverve marad.

var room: CaveRoom
## Merre vezet a járat.
var way := Vector2.LEFT
var broken := false
var _stones: Array[Dictionary] = []
var _body: StaticBody2D
var _shake := 0.0
var _age := 0.0


func _init() -> void:
	reach = 66.0
	TODO_hits_to_defeat = 4


func _ready() -> void:
	add_to_group("enemies")


func is_alive() -> bool:
	return not broken


## A half a járat fél szélessége ott.
func build(look: Material, line: Material, half: float, tone: Callable) -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 77
	var across := way.orthogonal()
	_body = room.platform(position, 34.0, false, half * 2.0 + 50.0)
	_body.position = position
	_body.rotation = way.angle()
	for i in 24:
		var ink := SolidMesh.new()
		var size := rng.randf_range(20, 46) if i < 17 else 0.0
		var t := (i + 0.5) / 17.0 if i < 17 else rng.randf()
		var spot := position + across * lerpf(-half, half, fposmod(t * 3.0, 1.0)) + way * rng.randf_range(-20, 20)
		var at := Vector3(spot.x, -spot.y, rng.randf_range(-52, 46))
		if i < 17:
			var stone: Color = tone.call(Color(0.46, 0.48, 0.52).darkened(rng.randf_range(0.0, 0.25)), at)
			ForestThings.boulder(ink, rng, Vector3(0, size * 0.5, 0), Vector3(size * 1.25, size, size * 1.1), stone, tone.call(Color(0.4, 0.5, 0.42), at), 9, 0.3)
		elif i < 21:
			# Beszorult gerendák a régi dúcolásból.
			var wood: Color = tone.call(Color(0.52, 0.4, 0.3), at)
			ink.tube(PackedVector3Array([Vector3(-46, 0, 0), Vector3(0, 1, 0), Vector3(44, 0, 0)]), PackedFloat32Array([5.0, 5.6, 4.6]), wood.darkened(0.15), wood, 7)
		else:
			var bone: Color = tone.call(CaveBones.BONE, at)
			ink.tube(PackedVector3Array([Vector3(-17, 0, 0), Vector3(-14, 0, 0), Vector3(14, 0, 0), Vector3(17, 0, 0)]), PackedFloat32Array([3.4, 1.9, 1.9, 3.4]), bone, bone, 7)
		var node := MeshInstance3D.new()
		node.mesh = ink.mesh()
		node.material_override = look
		node.material_overlay = line
		node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		node.position = at
		node.rotation = Vector3(rng.randf_range(-0.4, 0.4), rng.randf_range(-0.8, 0.8), rng.randf_range(-1.4, 1.4))
		room.stage_of(self).add_child(node)
		_stones.append({"node": node, "home": at, "turn": node.rotation, "speed": Vector3.ZERO, "spin": Vector3.ZERO, "loose": false})


func hit() -> void:
	if broken:
		return
	_hits += 1
	_shake = 1.0
	# Minden ütés lelök néhány követ.
	var left := _stones.filter(func(one: Dictionary) -> bool: return not one.loose)
	for i in mini(3, left.size()):
		_fling(left[randi() % left.size()], 130.0)
	room.jolt.emit(5.0)
	room.puff(position, 10)
	if _hits >= TODO_hits_to_defeat:
		_burst()


func _burst() -> void:
	broken = true
	_age = 0.0
	remove_from_group("enemies")
	_body.queue_free()
	for one in _stones:
		if not one.loose:
			_fling(one, 330.0)
	room.jolt.emit(13.0)
	room.puff(position, 34)


func _fling(one: Dictionary, power: float) -> void:
	one.loose = true
	var player := room.player()
	var away := way if player == null else (position - player.global_position).normalized()
	var push := (away * randf_range(0.4, 1.1) + Vector2(randf_range(-0.6, 0.6), randf_range(-0.8, 0.3))) * power
	one.speed = Vector3(push.x, -push.y, randf_range(-60, 90))
	one.spin = Vector3(randf_range(-4, 4), randf_range(-4, 4), randf_range(-7, 7))


func _physics_process(delta: float) -> void:
	_age += delta
	_shake = maxf(0.0, _shake - delta * 3.6)
	for one in _stones:
		var node: Node3D = one.node
		if not one.loose:
			node.position = one.home + Vector3(sin(_age * 71.0 + one.home.x) * 3.0, cos(_age * 63.0 + one.home.y) * 2.4, 0) * _shake
			continue
		if not node.visible:
			continue
		# A víz fékezi, aztán a súlya leviszi.
		one.speed = one.speed * exp(-1.9 * delta) + Vector3(0, -210.0 * delta, 0)
		node.position += one.speed * delta
		node.rotation += (one.spin as Vector3) * delta
		one.spin *= exp(-1.1 * delta)
		var flat := Vector2(node.position.x, -node.position.y)
		if room.shape.at(flat) < 9.0:
			var out := room.shape.away(flat)
			var normal := Vector3(out.x, -out.y, 0)
			node.position += normal * (9.0 - room.shape.at(flat)) * 0.6
			one.speed = (one.speed as Vector3).bounce(normal) * 0.3 if (one.speed as Vector3).dot(normal) < 0.0 else one.speed
			one.spin *= 0.8
		# A letört darabok a lefolyt idővel eltűnnek a törmelékben.
		if broken and _age > 5.0:
			node.scale = Vector3.ONE * maxf(0.01, 1.0 - (_age - 5.0) / 1.4)
			node.visible = _age < 6.3


func _draw() -> void:
	pass
