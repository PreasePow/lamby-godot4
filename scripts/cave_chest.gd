class_name CaveChest
extends Node3D
## A láda, ami a barlang legyőzött lakói után a mennyezetről lezuhan. Pattan egyet-kettőt, aztán ki lehet nyitni.
## Hogy mi legyen benne, az még nyitott: egyelőre a TODO_mushrooms darab gomba van benne.

const WOOD := Color(0.56, 0.36, 0.22)
const IRON := Color(0.88, 0.68, 0.3)

var TODO_mushrooms := 5
var room: CaveRoom
var landed := false
var opened := false
## Hol áll Lamby előtte (2D).
var spot := Vector2.ZERO
var _foot := 0.0
var _fall := 0.0
var _lid := Node3D.new()
var _open := Vector2.ZERO
var _squash := Vector2(1, 0)
var _age := 0.0
var _beam: MeshInstance3D
var _bounces := 0
var _cap: Mesh
var _look: Material
var _line: Material


## A foot a talaj magassága (fölfelé pozitív), ahová esik.
func build(where: CaveRoom, at: Vector2, foot: float, look: ShaderMaterial, line: Material, cap: Mesh) -> void:
	_cap = cap
	_look = look
	_line = line
	room = where
	_foot = foot
	spot = Vector2(at.x, -foot)
	position = Vector3(at.x, -at.y, -34)
	var light := room.light_at(Vector3(at.x, foot + 30.0, -30))
	var tone := func(color: Color) -> Color: 
		# A láda a saját színét is megtartja, hogy a kék derengésben is meleg maradjon.
		var glow := 0.5 + 0.5 * maxf(light.r, maxf(light.g, light.b))
		return color * glow * Color(1.12, 1.0, 0.86)
	var ink := SolidMesh.new()
	var wood: Color = tone.call(WOOD)
	var iron: Color = tone.call(IRON)
	# Deszkás oldal, vasalt sarkok és abroncsok.
	for i in 4:
		ink.box(Vector3(0, 5 + i * 9, 0), Vector3(74, 8.4, 46), wood.lightened(0.05 * (i % 2)), wood.darkened(0.2))
	for x: float in [-38.0, 0.0, 38.0]:
		ink.box(Vector3(x, 18, 0), Vector3(8 if x != 0.0 else 6, 38, 50), iron, iron.darkened(0.3))
	ink.box(Vector3(0, 1.5, 0), Vector3(82, 5, 52), iron.darkened(0.1), iron.darkened(0.4))
	ink.box(Vector3(0, 35, 0), Vector3(82, 4.6, 52), iron, iron.darkened(0.3))
	ink.box(Vector3(0, 28, 25.6), Vector3(17, 19, 4), iron.lightened(0.15), iron)
	ink.box(Vector3(0, 25, 27.8), Vector3(4, 8, 1.4), Color(0.05, 0.04, 0.05), Color(0.05, 0.04, 0.05))
	ink.box(Vector3(0, 37.4, 0), Vector3(66, 0.8, 38), Color(1.0, 0.86, 0.45, 0.0), Color(1.0, 0.86, 0.45, 0.0))
	_part(ink, self, look, line)
	# Domború fedél; a hátsó élén fordul.
	var top := SolidMesh.new()
	for k in 7:
		var a := PI * (k + 0.5) / 7.0
		top.box(Vector3(0, sin(a) * 19.0, 23.0 + cos(a) * 21.0), Vector3(74, 10.6, 5.0), wood.lightened(0.06 * (k % 2)), wood.darkened(0.1), Basis(Vector3.RIGHT, -a))
		for x: float in [-38.0, 0.0, 38.0]:
			top.box(Vector3(x, sin(a) * 20.4, 23.0 + cos(a) * 22.6), Vector3(8 if x != 0.0 else 6, 11.4, 5.4), iron, iron.darkened(0.2), Basis(Vector3.RIGHT, -a))
	for x: float in [-37.0, 37.0]:
		top.prism(PackedVector2Array([Vector2(-1, 0), Vector2(1, 0), Vector2(1, 17), Vector2(-1, 17)]), 38.0, 8.0, wood.darkened(0.2), wood)
	_lid.position = Vector3(0, 37.5, -23)
	add_child(_lid)
	_part(top, _lid, look, line)
	# Fénynyaláb, ami nyitáskor kicsap belőle.
	var ray := SolidMesh.new()
	for k in 9:
		var a := lerpf(-0.62, 0.62, k / 8.0)
		var tip := Vector3(sin(a) * 190, 37 + cos(a) * 190, -4)
		var root := Vector3(sin(a) * 26, 40, 0)
		var side := Vector3(cos(a), -sin(a), 0) * (5.0 + 4.0 * (k % 2))
		ray.tri(root - side * 0.4, tip, root + side * 0.4, Color(1, 0.86, 0.46, 0.55), Color(1, 0.9, 0.6, 0.0), Color(1, 0.86, 0.46, 0.55))
	_beam = MeshInstance3D.new()
	_beam.mesh = ray.mesh()
	var shine := StandardMaterial3D.new()
	shine.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	shine.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	shine.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	shine.cull_mode = BaseMaterial3D.CULL_DISABLED
	shine.vertex_color_use_as_albedo = true
	_beam.material_override = shine
	_beam.visible = false
	add_child(_beam)


func _part(ink: SolidMesh, parent: Node3D, look: Material, line: Material) -> void:
	var node := MeshInstance3D.new()
	node.mesh = ink.mesh()
	node.material_override = look
	node.material_overlay = line
	node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	parent.add_child(node)


func open(who: PlayerController) -> int:
	if opened or not landed:
		return 0
	opened = true
	_age = 0.0
	_beam.visible = true
	room.puff(spot - Vector2(0, 50), 26)
	room.jolt.emit(3.0)
	# A gombák kipattannak belőle, és Lambyhez úsznak.
	var caps: Array[Dictionary] = []
	for i in TODO_mushrooms:
		caps.append({"at": position + Vector3((i - (TODO_mushrooms - 1) * 0.5) * 12.0, 40.0, 4.0), "mesh": _cap})
	var bunch := GlowMushroom.new()
	bunch.build(caps, _look, _line, CaveRoom.TEAL)
	bunch.slow = 0.9
	get_parent().add_child(bunch)
	bunch.pick(who)
	return TODO_mushrooms


func _physics_process(delta: float) -> void:
	_age += delta
	if not landed:
		# Súlyosan zuhan, a víz csak kicsit fogja.
		_fall += (1150.0 - _fall * 1.1) * delta
		position.y -= _fall * delta
		rotation.z = 0.1 * sin(_age * 5.0) * float(_bounces == 0)
		if position.y <= _foot:
			position.y = _foot
			_bounces += 1
			room.jolt.emit(minf(12.0, _fall * 0.016))
			room.puff(spot, 22 if _bounces == 1 else 8)
			_squash = Vector2(1.0, -_fall * 0.012)
			_fall *= -0.36
			landed = absf(_fall) < 60.0 or _bounces > 3
	# Földet éréskor összelapul, aztán visszarugózik.
	_squash = DeepFrog._spring(_squash, 1.0, 6.0, 0.28, delta)
	var tall := clampf(_squash.x, 0.6, 1.3)
	scale = Vector3(1.0 / sqrt(tall), tall, 1.0 / sqrt(tall))
	_open = DeepFrog._spring(_open, 1.0 if opened else 0.0, 2.2, 0.32, delta)
	_lid.rotation.x = -1.95 * _open.x
	if _beam.visible:
		_beam.scale = Vector3(1, clampf(_open.x, 0.05, 1.3), 1) * (0.94 + 0.06 * sin(_age * 7.0))
		_beam.transparency = clampf(1.0 - _open.x, 0.0, 1.0) * 0.5 + 0.35 * smoothstep(2.0, 6.0, _age)
