class_name PlayerRig3D
extends Node2D
## 3D-s Lamby a 2D játékban: a modell egy SubViewportban renderelődik.
## Csak látvány, a játékmenetet nem befolyásolja. 1 egység = 1 2D pixel.

const VIEW := 144.0
const PIXELS := 576
const SABRE := 0
const MAGIC := 1
# Látványidőzítések, nem harci balanszértékek.
# Harci készenlét: ennyi ideig az utolsó támadás után, vagy ha ellenfél van a közelben.
const COMBAT_HOLD := 2.5
const ALERT_RADIUS := 220.0
const TODO_SLASH_TIME := 0.38
const TODO_CAST_TIME := MagicBurst.CHARGE_TIME + 0.2

@export var turn_angle := 55.0
@export var lean_angle := 0.34
@export var bob_height := 3.0
@export var squash_amount := 0.25

var _wool := _material(Color(0.82, 0.8, 0.78))
var _skin := _material(Color(0.8, 0.73, 0.65))
var _hair := _material(Color(0.87, 0.82, 0.71), true, 0.35)
var _ear_inner := _material(Color(0.79, 0.64, 0.4), false)
var _patch := _material(Color(0.6, 0.61, 0.68), true, 0.45)
var _strap := _material(Color(0.16, 0.14, 0.15), false)
var _blood := _material(Color(0.5, 0.04, 0.04), false)
var _nose := _material(Color(0.1, 0.07, 0.13), false)
var _blush := _material(Color(0.93, 0.63, 0.6), false)
var _iris := _material(Color(0.2, 0.12, 0.3), false)
var _hoof := _material(Color(0.36, 0.26, 0.27))
var _robe := _material(Color(0.6, 0.05, 0.08))
var _robe_dark := _material(Color(0.36, 0.02, 0.06))
var _gold := _material(Color(0.88, 0.68, 0.25), false)
var _mouth := _material(Color(0.45, 0.14, 0.17), false)
var _denim := _material(Color(0.14, 0.14, 0.16))
var _denim_dark := _material(Color(0.42, 0.43, 0.46))
var _white := _material(Color.WHITE, false)
var _black := _material(Color(0.05, 0.04, 0.05), false)

var _model := Node3D.new()
var _torso := Node3D.new()
var _head := Node3D.new()
var _neck: MeshInstance3D
var _scarf: Array[MeshInstance3D] = []
var _limbs := {}
var _ends := {}
var _eyes: Array[Node3D] = []
var _ears: Array[Node3D] = []

var _pos := {}
var _vel := {}
var _prev_velocity := Vector2.ZERO
var _phase := 0.0
var _time := 0.0
var _squash := 0.0
var _squash_vel := 0.0
var _facing := 1.0
var _aim := Vector2.RIGHT
var _aim_preview := Vector2.ZERO
var _was_on_floor := true
# Életjelek: légzés, nézelődés, fülrándítás, gyapjúrezgés.
var _breath_phase := 0.0
var _tired := 0.0
var _idle := 0.0
var _combat := 0.0
var _look := Vector2.ZERO
var _look_target := Vector2.ZERO
var _look_timer := 1.0
var _blink_timer := 2.0
var _twitch_timer := 1.5
var _twitch := 0.0
var _twitch_ear := 0
var _jiggle := Vector3.ZERO
var _jiggle_vel := Vector3.ZERO
var _puffs: Array[Node3D] = []
var _puff_home: Array[Vector3] = []
var _tail: Node3D
var _slot := SABRE
var _action := -1
var _action_t := 0.0
var _sabre := Node3D.new()
var _sabre_angle := -25.0
var _slashed: Array[RailEnemy] = []
var _trail := Node2D.new()
var _sprite := Sprite2D.new()
var _view := SubViewport.new()
var _pixels := PIXELS
var _dash_fx := DashFx.new()

@onready var _body: CharacterBody2D = get_parent()


func _ready() -> void:
	add_to_group("graphics")
	var view := _view
	view.size = Vector2i(PIXELS, PIXELS)
	view.transparent_bg = true
	view.own_world_3d = true
	view.msaa_3d = Viewport.MSAA_4X
	view.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	add_child(view)

	var camera := Camera3D.new()
	camera.projection = Camera3D.PROJECTION_ORTHOGONAL
	camera.size = VIEW
	camera.position = Vector3(0, 0, 200)
	view.add_child(camera)

	var sun := DirectionalLight3D.new()
	sun.rotation_degrees = Vector3(-40, -35, 0)
	sun.light_energy = 0.9
	view.add_child(sun)
	var environment := Environment.new()
	environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	environment.ambient_light_color = Color.WHITE
	environment.ambient_light_energy = 0.45
	var world := WorldEnvironment.new()
	world.environment = environment
	view.add_child(world)

	view.add_child(_model)
	_build()

	# A sprite elé kerül a fában, így mögötte rajzolódik ki.
	_dash_fx.setup(view, VIEW)
	add_child(_dash_fx)
	_sprite.texture = view.get_texture()
	_sprite.scale = Vector2.ONE * VIEW / PIXELS
	add_child(_sprite)

	add_child(_trail)
	_trail.draw.connect(_draw_trail)

	var targets := _targets()
	for key: String in targets:
		_pos[key] = targets[key]
		_vel[key] = Vector3.ZERO


## 0 = alacsony, 1 = közepes, 2 = magas. Csak a figura renderelését érinti.
func set_quality(level: int) -> void:
	_pixels = [288, 432, PIXELS][level]
	_view.size = Vector2i(_pixels, _pixels)
	_view.msaa_3d = [Viewport.MSAA_DISABLED, Viewport.MSAA_2X, Viewport.MSAA_4X][level]
	_sprite.scale = Vector2.ONE * VIEW / _pixels


func select_slot(slot_index: int) -> void:
	_slot = slot_index
	_sabre.visible = slot_index == SABRE


# Közös akcióváz: a szablya és a varázslat ugyanazt az időzítőt használja.
func preview_aim(direction: Vector2) -> void:
	_aim_preview = direction
	_trail.queue_redraw()


# Nulla irány = vízszintesen arra, amerre néz.
func attack(direction := Vector2.ZERO) -> void:
	if _action != -1:
		return
	_aim = direction.normalized() if direction != Vector2.ZERO else Vector2(_facing, 0)
	if absf(_aim.x) > 0.15:
		_facing = signf(_aim.x)
	_action = _slot
	_action_t = 0.0
	_combat = COMBAT_HOLD
	_slashed.clear()
	if _action == MAGIC:
		var burst := MagicBurst.new()
		burst.caster = _body
		burst.aim = _aim
		add_child(burst)


func _build() -> void:
	_model.add_child(_torso)
	_ball(_torso, Vector3(0, -7, 0), 10.0, _wool)
	for i in 8:
		var a := TAU * i / 8.0
		_puffs.append(_ball(_torso, Vector3(cos(a) * 6.2, -7 + sin(a) * 5.0, 0), 5.6, _wool))
		_puffs.append(_ball(_torso, Vector3(cos(a) * 5.4, -7, sin(a) * 6.2), 5.6, _wool))
	for puff in _puffs:
		_puff_home.append(puff.position)
	_tail = _ball(_torso, Vector3(0, -3, -15), 5.0, _wool)

	# Gyapjas gallér a nyak tövében.
	for i in 9:
		var a := TAU * i / 9.0
		_ball(_torso, Vector3(cos(a) * 4.6, 4.0, sin(a) * 4.6 + 1.0), 3.0, _wool)
	_build_overall()
	_neck = _capsule(3.6, _skin)
	_model.add_child(_head)
	_build_head()

	for key: String in ["hand_l", "hand_r", "foot_l", "foot_r"]:
		# A lábakon bő nadrágszár van.
		_limbs[key] = _capsule(3.0 if key.begins_with("hand") else 4.4 if key.begins_with("foot") else 3.8, _denim)
		_ends[key] = _ball(_model, Vector3.ZERO, 4.0, _skin)
		var end: MeshInstance3D = _ends[key]
		if key.begins_with("foot"):
			# Kis pata és gyapjas bokapamacs.
			_ball(end, Vector3(0, -1.6, 0.8), 3.8, _hoof).scale = Vector3(1.1, 0.75, 1.25)
			_frustum(end, Vector3(0, 2.8, 0), 4.7, 4.9, 2.4, _denim_dark)
		else:
			_ball(end, Vector3(0, 2.4, -0.6), 3.5, _wool).scale = Vector3(1.05, 0.65, 1.05)
	_build_sabre()


# Lamby feje a rajz alapján: kócos világos bunda, jobb szemén tapasz, alóla vércsík,
# a másik szeme nagy és csillogó, sötét háromszög orr.
func _build_head() -> void:
	# Nagy, gömbölyű fej pufók pofival: ettől babásabb.
	_head.scale = Vector3.ONE * 1.36
	_ball(_head, Vector3.ZERO, 11.5, _skin)
	_ball(_head, Vector3(0, -3.6, 3.2), 8.8, _skin)
	for side: float in [-1.0, 1.0]:
		_ball(_head, Vector3(5.0 * side, -4.6, 3.6), 6.0, _skin)

	# Puha, kócos üstök: gömbök, a szélén pár kunkori tinccsel.
	for puff: Array in [[0, 10.5, 3, 4.6], [-4.5, 10, 3.5, 4.0], [4.5, 10, 3.5, 4.0], [-8, 7.5, 1, 3.6],
			[8, 7.5, 1, 3.6], [-3, 12.5, -1, 4.4], [3, 12.5, -1, 4.2], [-7, 10, -4, 4.2], [7, 10, -4, 4.2],
			[0, 10, -7, 5.0], [-5, 5, -9, 4.6], [5, 5, -9, 4.6], [0, 0, -10, 4.8]]:
		_ball(_head, Vector3(puff[0], puff[1], puff[2]), puff[3], _hair)
	for tuft: Array in [[-10.5, 10.5, 1, 1.0], [-5, 15.5, 0, 0.5], [0.5, 16.8, 1, -0.1], [5.5, 15.5, -1, -0.6],
			[10.8, 10, 0, -1.1], [-1.5, 13.0, 6.5, 0.7]]:
		var spike := _cone(_head, Vector3(tuft[0], tuft[1], tuft[2]), 1.6, 4.0, _hair)
		spike.rotation.z = tuft[3]

	for side: float in [-1.0, 1.0]:
		var ear := Node3D.new()
		ear.position = Vector3(10.0 * side, 1.5, -1)
		_head.add_child(ear)
		var flap := _ball(ear, Vector3(6.0 * side, -1.5, 0), 4.6, _skin)
		flap.scale = Vector3(1.75, 1.0, 0.6)
		var inner := _ball(ear, Vector3(6.4 * side, -1.8, 1.9), 3.2, _ear_inner)
		inner.scale = Vector3(1.7, 0.85, 0.35)
		_ears.append(ear)

	# Nagy, csillogó szem hosszú pillákkal; csak ez tud pislogni.
	var eye := Node3D.new()
	eye.position = _on_face(4.8, -0.4, 11.2)
	eye.rotation.y = 0.4
	_head.add_child(eye)
	_ball(eye, Vector3.ZERO, 4.4, _black).scale = Vector3(0.98, 1.14, 0.4)
	_ball(eye, Vector3(0, -1.6, 0.95), 2.9, _iris).scale = Vector3(1.05, 0.8, 0.35)
	_sparkle(eye, Vector3(-1.3, 1.5, 2.1), 1.8)
	_sparkle(eye, Vector3(1.6, -1.1, 2.1), 1.1)
	_ball(eye, Vector3(1.7, 2.2, 1.8), 0.75, _white)
	_ball(eye, Vector3(-1.5, -2.2, 1.6), 0.45, _white)
	_segment(eye, Vector3(-3.6, 2.7, 1.0), Vector3(0.0, 4.3, 1.4), 0.65, _black)
	_segment(eye, Vector3(0.0, 4.3, 1.4), Vector3(3.7, 2.9, 0.8), 0.65, _black)
	for lash: Array in [[2.2, 3.7, 3.6, 5.4], [3.4, 3.0, 5.4, 4.1]]:
		_segment(eye, Vector3(lash[0], lash[1], 1.1), Vector3(lash[2], lash[3], 0.6), 0.4, _black)
	_eyes.append(eye)
	_segment(_head, _on_face(2.8, 7.4, 11.9), _on_face(6.4, 6.2, 11.9), 0.38, _black)

	# Pirospozsgás arc.
	for side: float in [-1.0, 1.0]:
		var cheek := _ball(_head, _front(8.4 * side if side < 0.0 else 7.4, -6.4, 0.0), 1.9 if side < 0.0 else 2.1, _blush)
		cheek.scale = Vector3(1.3, 0.75, 0.35)
		cheek.rotation.y = 0.65 * side

	_build_patch()

	# Könnycseppszerű vércsíkok a tapasz alól.
	for drip: Array in [[-6.4, 1.8], [-5.0, 4.2], [-3.6, 2.2]]:
		var x: float = drip[0]
		var length: float = drip[1]
		var previous := _front(x, -2.0, 0.35)
		for i in range(1, 5):
			var point := _front(x - 0.2 * i * length / 5.0, -2.0 - length * i / 4.0, 0.35)
			_segment(_head, previous, point, 0.42, _blood)
			previous = point
		_ball(_head, previous, 0.75, _blood)

	# A száj sima, egyenes csík.
	_segment(_head, _front(-1.4, -6.7, 0.25), _front(0.2, -6.7, 0.25), 0.34, _black)
	_segment(_head, _front(0.2, -6.7, 0.25), _front(1.8, -6.7, 0.25), 0.34, _black)

	# Apró orr.
	var nose := _ball(_head, _front(0.2, -3.4, 0.3), 1.5, _nose)
	nose.scale = Vector3(1.1, 0.75, 0.6)


# Laza melegítő: fekete felső és nadrág, szürke derékrész, cipzár és oldalcsíkok.
func _build_overall() -> void:
	# A testgyapjút a ruha takarja, csak a gallér és a farok látszik ki.
	_torso.get_child(0).visible = false
	for puff in _puffs:
		puff.visible = false
	_frustum(_torso, Vector3(0, -3.5, 0), 7.8, 11.8, 11.0, _denim)
	_frustum(_torso, Vector3(0, -13.0, 0), 11.8, 10.4, 8.0, _denim)
	_frustum(_torso, Vector3(0, -9.6, 0), 12.0, 12.0, 2.6, _denim_dark)
	_segment(_torso, Vector3(0, 0.0, 9.6), Vector3(0, -7.6, 11.8), 0.45, _denim_dark)
	for side: float in [-1.0, 1.0]:
		_segment(_torso, Vector3(8.4 * side, -0.5, 1.0), Vector3(11.9 * side, -8.0, 1.0), 0.9, _denim_dark)
	_frustum(_torso, Vector3(0, 1.8, 1.0), 7.6, 10.2, 4.6, _robe)
	for i in 12:
		_scarf.append(_capsule(3.2 if i % 6 < 4 else 2.6, _robe))


func _frustum(parent: Node3D, at: Vector3, top: float, bottom: float, height: float, mat: Material) -> MeshInstance3D:
	var mesh := CylinderMesh.new()
	mesh.top_radius = top
	mesh.bottom_radius = bottom
	mesh.height = height
	return _mesh_node(parent, mesh, at, mat)


# Lekerekített tapasz varrással és pántokkal.
func _build_patch() -> void:
	var patch := Node3D.new()
	patch.position = _on_face(-5.0, 1.0, 12.1)
	patch.rotation = Vector3(-0.05, -0.42, 0.05)
	_head.add_child(patch)
	_box(patch, Vector3.ZERO, Vector3(5.4, 6.0, 1.2), _patch)
	_box(patch, Vector3.ZERO, Vector3(7.6, 3.8, 1.2), _patch)
	for x: float in [-2.7, 2.7]:
		for y: float in [-1.9, 1.9]:
			var corner := _cylinder(patch, Vector3(x, y, 0), 1.1, 1.2, _patch)
			corner.rotation.x = PI / 2.0
	for x: float in [-1.8, 0.0, 1.8]:
		_box(patch, Vector3(x, 2.0, 0.75), Vector3(0.9, 0.3, 0.2), _strap)
		_box(patch, Vector3(x, -2.0, 0.75), Vector3(0.9, 0.3, 0.2), _strap)
	_strap_line(Vector3(-4.8, 3.8, 12.0), Vector3(6.0, 10.5, 5.0), _strap)
	_strap_line(Vector3(6.0, 10.5, 5.0), Vector3(9.0, 8.0, -6.0), _strap)
	_strap_line(Vector3(-8.2, 2.6, 8.8), Vector3(-9.0, 4.0, -7.0), _patch)
	_strap_line(Vector3(-2.2, -1.6, 12.0), Vector3(10.5, -5.0, 2.0), _patch)


func _cylinder(parent: Node3D, at: Vector3, radius: float, height: float, mat: Material) -> MeshInstance3D:
	var mesh := CylinderMesh.new()
	mesh.top_radius = radius
	mesh.bottom_radius = radius
	mesh.height = height
	return _mesh_node(parent, mesh, at, mat)


# Az arc legelső pontja az adott helyen (fej, pofa és pufók orcák együtt).
func _front(x: float, y: float, lift := 0.15) -> Vector3:
	var z := 0.0
	for ball: Array in [[Vector3.ZERO, 11.5], [Vector3(0, -3.6, 3.2), 8.8],
			[Vector3(5.0, -4.6, 3.6), 6.0], [Vector3(-5.0, -4.6, 3.6), 6.0]]:
		var center: Vector3 = ball[0]
		var square: float = ball[1] * ball[1] - (x - center.x) ** 2 - (y - center.y) ** 2
		if square > 0.0:
			z = maxf(z, center.z + sqrt(square))
	return Vector3(x, y, z + lift)


# A megadott irányba eső pont a fej felszínén.
func _on_face(x: float, y: float, radius: float) -> Vector3:
	var z := sqrt(maxf(1.0, radius * radius - x * x - y * y))
	return Vector3(x, y, z)


func _strap_line(from: Vector3, to: Vector3, mat: Material) -> void:
	var previous := from.normalized() * 12.0
	for i in range(1, 9):
		var point := from.normalized().slerp(to.normalized(), i / 8.0) * 12.0
		_segment(_head, previous, point, 0.55, mat)
		previous = point


func _segment(parent: Node3D, from: Vector3, to: Vector3, radius: float, mat: Material) -> void:
	var mesh := CapsuleMesh.new()
	mesh.radius = radius
	mesh.height = from.distance_to(to) + 2.0 * radius
	var node := _mesh_node(parent, mesh, (from + to) * 0.5, mat)
	node.quaternion = Quaternion(Vector3.UP, (to - from).normalized())


func _sparkle(parent: Node3D, at: Vector3, size: float) -> void:
	_box(parent, at, Vector3(size * 0.35, size * 2.0, 0.3), _white)
	_box(parent, at, Vector3(size * 2.0, size * 0.35, 0.3), _white)
	_box(parent, at, Vector3(size * 0.7, size * 0.7, 0.3), _white).rotation.z = PI / 4.0


func _cone(parent: Node3D, at: Vector3, radius: float, height: float, mat: Material) -> MeshInstance3D:
	var mesh := CylinderMesh.new()
	mesh.top_radius = 0.0
	mesh.bottom_radius = radius
	mesh.height = height
	return _mesh_node(parent, mesh, at, mat)


func _mesh_node(parent: Node3D, mesh: Mesh, at: Vector3, mat: Material) -> MeshInstance3D:
	var node := MeshInstance3D.new()
	node.mesh = mesh
	node.material_override = mat
	node.position = at
	parent.add_child(node)
	return node


func _physics_process(delta: float) -> void:
	_animate_dash(delta)
	_time += delta
	_advance_action(delta)
	var velocity := _body.velocity
	var on_floor := _body.is_on_floor()
	if _action == -1 and absf(velocity.x) > 5.0:
		_facing = signf(velocity.x)
	if on_floor:
		_phase = fmod(_phase + absf(velocity.x) * delta * 0.07, TAU)

	if on_floor and not _was_on_floor:
		_squash_vel += squash_amount * 14.0 * clampf(_prev_velocity.y / 520.0, 0.3, 1.0)
	elif _was_on_floor and not on_floor and velocity.y < 0.0:
		_squash_vel -= squash_amount * 12.0
	_was_on_floor = on_floor
	_squash_vel += (-_squash * 220.0 - _squash_vel * 14.0) * delta
	_squash = clampf(_squash + _squash_vel * delta, -squash_amount, squash_amount)

	_live(velocity, on_floor, delta)

	# Ha egy ideje áll, kicsit a néző felé fordul.
	var turn := turn_angle - 22.0 * smoothstep(1.0, 2.5, _idle)
	_model.rotation.y = rotate_toward(
		_model.rotation.y, deg_to_rad(turn) * _facing, delta * 12.0
	)

	var run := clampf(absf(velocity.x) / 260.0, 0.0, 1.0)
	var breath := sin(_breath_phase) * (0.05 + 0.04 * _tired)
	_torso.position.y = absf(sin(_phase)) * bob_height * run if on_floor else 0.0
	_torso.rotation.x = lerpf(_torso.rotation.x, maxf(lean_angle * run, 0.14 if _combat > 0.0 else 0.0), 1.0 - exp(-10.0 * delta))
	# Belégzéskor a mellkas előre és felfelé tágul.
	var wide := 1.0 + _squash
	_torso.scale = Vector3(
		wide + breath * 0.3, 1.0 - _squash + breath * 0.7, wide + breath
	)
	# Álló helyzetben lassan áthelyezi a súlyát egyik lábáról a másikra.
	var sway := sin(_time * 1.1) * smoothstep(0.3, 1.5, _idle)
	_torso.position.x = sway * 1.6
	_torso.rotation.z = -sway * 0.05

	# Sebességváltáskor a fej és a végtagok késve követik a testet.
	var change := velocity - _prev_velocity
	_prev_velocity = velocity
	var kick := _model.basis.inverse() * Vector3(change.x, -change.y, 0) * 0.5

	var targets := _targets()
	for key: String in targets:
		var target: Vector3 = targets[key]
		var v: Vector3 = _vel[key] - kick
		# Akció közben a kéz feszesebben követi a célt.
		var stiff := 900.0 if _action != -1 and key.begins_with("hand") else 260.0
		v += ((target - _pos[key]) * stiff - v * sqrt(stiff) * 1.2) * delta
		var p: Vector3 = target + (_pos[key] + v * delta - target).limit_length(10.0)
		if key.begins_with("foot") and on_floor and p.y < -28.0:
			p.y = -28.0
			v.y = maxf(v.y, 0.0)
		_pos[key] = p
		_vel[key] = v
	_pose()


func _animate_dash(delta: float) -> void:
	var player := _body as PlayerController
	if player == null:
		return
	var dashing := player.is_dashing()
	_dash_fx.update(dashing, signf(player.velocity.x), player.is_on_floor(), delta)
	# Megnyúlik Dash közben, utána rugalmasan visszaáll.
	var stretch := Vector2(1.35, 0.78) if dashing else Vector2.ONE
	_sprite.scale = _sprite.scale.lerp(stretch * VIEW / _pixels, minf(1.0, delta * 22.0))


func _live(velocity: Vector2, on_floor: bool, delta: float) -> void:
	var still := on_floor and absf(velocity.x) < 5.0
	_combat = maxf(0.0, _combat - delta)
	if _action != -1:
		_combat = COMBAT_HOLD
	for enemy: RailEnemy in get_tree().get_nodes_in_group("enemies"):
		if enemy.is_alive() and _body.global_position.distance_to(enemy.global_position) < ALERT_RADIUS:
			_combat = maxf(_combat, 0.5)
	# Harc közben nincs nézelődés, hintázás és kifelé fordulás.
	_idle = _idle + delta if still and _combat <= 0.0 else 0.0
	# Futás közben kifullad, állva lassan megnyugszik.
	var effort := 0.0 if still else 1.0
	_tired = move_toward(_tired, effort, delta * (0.6 if effort > _tired else 0.3))
	_breath_phase += delta * lerpf(2.6, 8.0, _tired)

	_look_timer -= delta
	if _look_timer <= 0.0:
		_look_timer = randf_range(0.9, 2.4)
		_look_target = Vector2(randf_range(-0.6, 0.6), randf_range(-0.2, 0.25))
	var goal := _look_target if _idle > 0.6 else Vector2.ZERO
	_look = _look.lerp(goal, 1.0 - exp(-7.0 * delta))

	_blink_timer -= delta
	if _blink_timer < -0.12:
		# Néha kettőt pislog egymás után.
		_blink_timer = 0.18 if randf() < 0.2 else randf_range(1.8, 4.0)

	_twitch_timer -= delta
	if _twitch_timer <= 0.0:
		_twitch_timer = randf_range(1.0, 3.0)
		_twitch = 1.0
		_twitch_ear = randi() % 2
	_twitch = maxf(0.0, _twitch - delta * 3.0)

	var change := velocity - _prev_velocity
	var push := Vector3(change.x, -change.y, 0) * 0.35
	_jiggle_vel -= _model.basis.inverse() * push
	_jiggle_vel += (-_jiggle * 320.0 - _jiggle_vel * 9.0) * delta
	_jiggle = (_jiggle + _jiggle_vel * delta).limit_length(3.0)


func _advance_action(delta: float) -> void:
	var goal := 20.0 if _combat > 0.0 else -25.0
	if _action == SABRE:
		var t := _action_t / TODO_SLASH_TIME
		# Lendítés hátra, gyors vágás le, majd vissza.
		if t < 0.3:
			goal = lerpf(20.0, 140.0, t / 0.3)
		elif t < 0.6:
			goal = lerpf(140.0, -60.0, (t - 0.3) / 0.3)
		else:
			goal = lerpf(-60.0, 20.0, (t - 0.6) / 0.4)
		# A vágás íve a célzás magassága felé billen.
		_sabre_angle = goal + rad_to_deg(_elevation()) * sin(PI * clampf(t, 0.0, 1.0))
		if t >= 0.3 and t <= 0.65:
			_slash_hits()
	else:
		_sabre_angle = lerpf(_sabre_angle, goal, 1.0 - exp(-12.0 * delta))
	if _action == -1:
		_trail.queue_redraw()
		return
	_action_t += delta
	if _action_t >= (TODO_SLASH_TIME if _action == SABRE else TODO_CAST_TIME):
		_action = -1
	_trail.queue_redraw()


# Vágás közben az előtte lévő, elérhető célpontot egyszer találja el.
func _slash_hits() -> void:
	for enemy: RailEnemy in get_tree().get_nodes_in_group("enemies"):
		var to := enemy.global_position - _body.global_position
		if enemy not in _slashed and to.length() < 64.0 and to.normalized().dot(_aim) > 0.2:
			_slashed.append(enemy)
			enemy.hit()


func _action_hand(side: float, rest: Vector3) -> Vector3:
	# A kamerához közelebbi kéz fogja a szablyát és lövi a varázslatot.
	if _action == MAGIC:
		# Töltéskor mindkét kéz a magasban, kilövéskor előrecsap.
		if _action_t < MagicBurst.CHARGE_TIME:
			return Vector3(17.0 * side, 22.0 + sin(_time * 40.0), 6.0)
		return Vector3(10.0 * side, 0.0, 22.0)
	if side != -_facing:
		return rest
	var a := deg_to_rad(_sabre_angle)
	return Vector3(17.0 * side, -4.0 + sin(a) * 11.0, 6.0 + cos(a) * 9.0)


# A célzás szöge a vízszinteshez képest, felfelé pozitív.
func _elevation() -> float:
	return atan2(-_aim.y, absf(_aim.x))


func _draw_trail() -> void:
	if _aim_preview != Vector2.ZERO:
		for i in range(2, 12):
			_trail.draw_circle(_aim_preview * i * 17.0, 2.5, Color(1, 1, 1, 0.75 - i * 0.05))
	if _action == SABRE:
		var t := _action_t / TODO_SLASH_TIME
		if t < 0.32 or t > 0.75:
			return
		var alpha := 1.0 - clampf((t - 0.55) / 0.2, 0.0, 1.0)
		var tip := -PI * 0.6 + PI * 0.95 * clampf((t - 0.3) / 0.3, 0.0, 1.0)
		for i in 4:
			var from := maxf(-PI * 0.6, tip - 1.4 + i * 0.3)
			var color := Color(0.85, 0.93, 1.0, alpha * (0.15 + 0.2 * i))
			_trail.draw_set_transform(Vector2(6.0 * _facing, 2), -_elevation() * _facing, Vector2(_facing, 1))
			_trail.draw_arc(Vector2.ZERO, 40.0, from, tip, 24, color, 2.0 + i, true)


# Magyar szabja: ívelt penge, egyenes keresztvas pengenyelvekkel, markolatkupak.
func _build_sabre() -> void:
	var steel := _material(Color(0.82, 0.86, 0.92), true, 0.55)
	var brass := _material(Color(0.86, 0.68, 0.25), true, 0.55)
	var leather := _material(Color(0.35, 0.12, 0.1), true, 0.55)
	_model.add_child(_sabre)
	_box(_sabre, Vector3(0, 0, -1), Vector3(2.6, 2.6, 9), leather)
	_box(_sabre, Vector3(0, -1.0, -6.5), Vector3(3.2, 4.2, 2.4), brass)
	_box(_sabre, Vector3(0, 0, 4.2), Vector3(2.4, 11, 1.8), brass)
	_box(_sabre, Vector3(0, 0, 6.5), Vector3(2.8, 1.4, 5), brass)
	var previous := Vector3(0, 0, 4)
	for i in range(1, 9):
		var f := i / 8.0
		var point := Vector3(0, 9.0 * f * f, 4 + 32.0 * f)
		var piece := _box(
			_sabre, (previous + point) * 0.5,
			Vector3(1.4, 3.8 if i < 8 else 2.2, previous.distance_to(point) + 0.8), steel
		)
		piece.rotation.x = -atan2(point.y - previous.y, point.z - previous.z)
		previous = point


func _box(parent: Node3D, at: Vector3, size: Vector3, mat: Material) -> MeshInstance3D:
	var mesh := BoxMesh.new()
	mesh.size = size
	var node := MeshInstance3D.new()
	node.mesh = mesh
	node.material_override = mat
	node.position = at
	parent.add_child(node)
	return node


func _targets() -> Dictionary:
	var run := clampf(absf(_body.velocity.x) / 260.0, 0.0, 1.0)
	var air := not _body.is_on_floor()
	var t := {"head": _torso.transform * Vector3(0, 21, 4)}
	for side: float in [-1.0, 1.0]:
		var s := "l" if side < 0.0 else "r"
		var step := _phase + (0.0 if side < 0.0 else PI)
		var swing := sin(step) * run
		var foot := Vector3(6.0 * side, -28.0 + 11.0 * maxf(0.0, cos(step)) * run, 15.0 * swing)
		var hand := Vector3(19.0 * side, -12.0 + 4.0 * run, -15.0 * swing)
		if _combat > 0.0 and run < 0.05:
			# Harcállás: terpesz, egyik láb elöl, a szabad kéz védésben.
			foot = Vector3(9.0 * side, -28.0, -7.0 * side * _facing)
			hand = Vector3(17.0 * side, -3.0, 9.0)
		if air:
			foot = Vector3(7.0 * side, -25.0, 2.0)
			hand = Vector3(22.0 * side, 4.0 if _body.velocity.y < 0.0 else 10.0, 0.0)
		t["foot_" + s] = foot
		if not air:
			hand.y += sin(_breath_phase - 0.8) * (1.0 - run)
		if _action != -1:
			hand = _action_hand(side, hand)
		t["hand_" + s] = _torso.transform * hand
	return t


func _pose() -> void:
	var head: Vector3 = _pos["head"]
	_head.position = head
	_head.rotation = Vector3(_torso.rotation.x * 0.3 - _look.y, _look.x, _look.x * 0.2)
	for i in _puffs.size():
		# A gyapjúcsomók kicsit eltérő ütemben követik a testet.
		var wobble := 1.0 + 0.3 * sin(_time * 9.0 + i * 1.7)
		_puffs[i].position = _puff_home[i] + _jiggle * wobble
	var wag := sin(_time * 14.0) * maxf(0.0, sin(_time * 1.7)) * 3.0
	_tail.position = Vector3(wag, -3, -15) + _jiggle * 1.5
	_between(_neck, _torso.transform * Vector3(0, 4, 2), head + Vector3(0, -6, -1))
	for key: String in ["hand_l", "hand_r", "foot_l", "foot_r"]:
		var side := -1.0 if key.ends_with("l") else 1.0
		var root := Vector3(10.0 * side, -2, 0) if key.begins_with("hand") else Vector3(6.0 * side, -12, 0)
		var end: Vector3 = _pos[key]
		_between(_limbs[key], _torso.transform * root, end)
		_ends[key].position = end

	# Töltés közben a figura megemelkedik a földről.
	var lifting := _action == MAGIC and _action_t < MagicBurst.CHARGE_TIME
	_model.position.y = move_toward(_model.position.y, 7.0 if lifting else 0.0, 0.6)

	_pose_scarf()

	var grip := "hand_l" if _facing > 0.0 else "hand_r"
	_sabre.position = _pos[grip]
	_sabre.rotation.x = -deg_to_rad(_sabre_angle)

	var flop := clampf(_body.velocity.y * 0.0012 - _vel["head"].y * 0.004, -0.7, 0.7)
	for i in 2:
		var side := -1.0 if i == 0 else 1.0
		var twitch := sin(_twitch * 18.0) * _twitch * 0.5 if i == _twitch_ear else 0.0
		var rush := clampf(absf(_body.velocity.x) / 260.0, 0.0, 1.0)
		_ears[i].rotation.z = (flop + twitch - 0.18 + 0.22 * rush) * side
		_ears[i].rotation.y = 0.65 * rush * side
	for eye in _eyes:
		eye.scale.y = 0.15 if _blink_timer <= 0.0 else 1.0


# Két sálvég: állva lelóg, futás és ugrás közben hátrafelé lobog.
func _pose_scarf() -> void:
	var speed := clampf(_body.velocity.length() / 260.0, 0.0, 1.0)
	for tail in 2:
		var previous: Vector3 = _torso.transform * Vector3(-6.0 + 3.0 * tail, 2.0, -7.0)
		for i in range(1, 7):
			var wave := sin(_time * (5.0 + 8.0 * speed) - i * 0.9 + tail * 1.8) * (0.3 + 0.35 * i * speed)
			var step := Vector3(
				lerpf(-3.0, -1.6, speed) + 1.1 * tail,
				lerpf(-2.6, 0.7 - 1.6 * tail, speed) + wave,
				lerpf(-1.6, -5.2, speed)
			)
			var point := previous + step
			_between(_scarf[tail * 6 + i - 1], previous, point)
			previous = point


func _between(limb: MeshInstance3D, from: Vector3, to: Vector3) -> void:
	var axis := to - from
	var length := maxf(axis.length(), 0.1)
	(limb.mesh as CapsuleMesh).height = length + 2.0 * (limb.mesh as CapsuleMesh).radius
	limb.position = (from + to) * 0.5
	limb.quaternion = Quaternion(Vector3.UP, axis / length)


func _capsule(radius: float, mat: Material) -> MeshInstance3D:
	var mesh := CapsuleMesh.new()
	mesh.radius = radius
	var node := MeshInstance3D.new()
	node.mesh = mesh
	node.material_override = mat
	_model.add_child(node)
	return node


func _ball(parent: Node3D, at: Vector3, radius: float, mat: Material) -> MeshInstance3D:
	var mesh := SphereMesh.new()
	mesh.radius = radius
	mesh.height = radius * 2.0
	var node := MeshInstance3D.new()
	node.mesh = mesh
	node.material_override = mat
	node.position = at
	parent.add_child(node)
	return node


# Rajzfilmes árnyalás, körvonallal.
func _material(color: Color, outline := true, width := 1.1) -> StandardMaterial3D:
	var mat := StandardMaterial3D.new()
	mat.albedo_color = color
	mat.roughness = 1.0
	mat.diffuse_mode = BaseMaterial3D.DIFFUSE_TOON
	mat.specular_mode = BaseMaterial3D.SPECULAR_DISABLED
	if outline:
		var line := StandardMaterial3D.new()
		line.albedo_color = Color(0.3, 0.2, 0.2)
		line.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		line.cull_mode = BaseMaterial3D.CULL_FRONT
		line.grow = true
		line.grow_amount = width
		mat.next_pass = line
	return mat

