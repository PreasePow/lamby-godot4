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
@export var lean_angle := 0.22
@export var bob_height := 3.0
@export var squash_amount := 0.25

var _wool := _material(Color(0.96, 0.94, 0.9))
var _skin := _material(Color(0.4, 0.31, 0.33))
var _white := _material(Color.WHITE, false)
var _black := _material(Color(0.05, 0.04, 0.05), false)
var _pink := _material(Color(0.93, 0.6, 0.63), false)

var _model := Node3D.new()
var _torso := Node3D.new()
var _head := Node3D.new()
var _neck: MeshInstance3D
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
var _sabre_angle := 35.0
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
	_ball(_torso, Vector3(0, -5, 0), 12.0, _wool)
	for i in 8:
		var a := TAU * i / 8.0
		_puffs.append(_ball(_torso, Vector3(cos(a) * 8.0, -5 + sin(a) * 7.0, 0), 7.0, _wool))
		_puffs.append(_ball(_torso, Vector3(cos(a) * 7.0, -5, sin(a) * 8.0), 7.0, _wool))
	for puff in _puffs:
		_puff_home.append(puff.position)
	_tail = _ball(_torso, Vector3(0, -3, -15), 5.0, _wool)

	_neck = _capsule(3.5, _skin)
	_model.add_child(_head)
	_ball(_head, Vector3.ZERO, 11.5, _skin)
	for x: float in [-6.0, 0.0, 6.0]:
		_ball(_head, Vector3(x, 10, 0), 5.5, _wool)
	for side: float in [-1.0, 1.0]:
		var ear := Node3D.new()
		ear.position = Vector3(9.0 * side, 3, -1)
		_head.add_child(ear)
		var flap := _ball(ear, Vector3(6.0 * side, -2, 0), 4.0, _skin)
		flap.scale = Vector3(1.9, 0.8, 0.7)
		_ears.append(ear)
		var eye := Node3D.new()
		eye.position = Vector3(4.2 * side, 1.5, 10.3)
		_head.add_child(eye)
		_ball(eye, Vector3.ZERO, 3.0, _white)
		_ball(eye, Vector3(0, 0, 2.4), 1.5, _black)
		_eyes.append(eye)
	_ball(_head, Vector3(0, -4.5, 11), 1.8, _pink)

	for key: String in ["hand_l", "hand_r", "foot_l", "foot_r"]:
		_limbs[key] = _capsule(3.0, _skin)
		_ends[key] = _ball(_model, Vector3.ZERO, 4.0, _skin)
	_build_sabre()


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
	var goal := 55.0 if _combat > 0.0 else 35.0
	if _action == SABRE:
		var t := _action_t / TODO_SLASH_TIME
		# Lendítés hátra, gyors vágás le, majd vissza.
		if t < 0.3:
			goal = lerpf(55.0, 140.0, t / 0.3)
		elif t < 0.6:
			goal = lerpf(140.0, -60.0, (t - 0.3) / 0.3)
		else:
			goal = lerpf(-60.0, 55.0, (t - 0.6) / 0.4)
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


func _box(parent: Node3D, at: Vector3, size: Vector3, material: Material) -> MeshInstance3D:
	var mesh := BoxMesh.new()
	mesh.size = size
	var node := MeshInstance3D.new()
	node.mesh = mesh
	node.material_override = material
	node.position = at
	parent.add_child(node)
	return node


func _targets() -> Dictionary:
	var run := clampf(absf(_body.velocity.x) / 260.0, 0.0, 1.0)
	var air := not _body.is_on_floor()
	var t := {"head": _torso.transform * Vector3(0, 19, 4)}
	for side: float in [-1.0, 1.0]:
		var s := "l" if side < 0.0 else "r"
		var step := _phase + (0.0 if side < 0.0 else PI)
		var swing := sin(step) * run
		var foot := Vector3(6.0 * side, -28.0 + 9.0 * maxf(0.0, cos(step)) * run, 12.0 * swing)
		var hand := Vector3(19.0 * side, -12.0, -10.0 * swing)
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

	var grip := "hand_l" if _facing > 0.0 else "hand_r"
	_sabre.position = _pos[grip]
	_sabre.rotation.x = -deg_to_rad(_sabre_angle)

	var flop := clampf(_body.velocity.y * 0.0012 - _vel["head"].y * 0.004, -0.7, 0.7)
	for i in 2:
		var side := -1.0 if i == 0 else 1.0
		var twitch := sin(_twitch * 18.0) * _twitch * 0.5 if i == _twitch_ear else 0.0
		_ears[i].rotation.z = (flop + twitch) * side
		_eyes[i].scale.y = 0.15 if _blink_timer <= 0.0 else 1.0


func _between(limb: MeshInstance3D, from: Vector3, to: Vector3) -> void:
	var axis := to - from
	var length := maxf(axis.length(), 0.1)
	(limb.mesh as CapsuleMesh).height = length + 2.0 * (limb.mesh as CapsuleMesh).radius
	limb.position = (from + to) * 0.5
	limb.quaternion = Quaternion(Vector3.UP, axis / length)


func _capsule(radius: float, material: Material) -> MeshInstance3D:
	var mesh := CapsuleMesh.new()
	mesh.radius = radius
	var node := MeshInstance3D.new()
	node.mesh = mesh
	node.material_override = material
	_model.add_child(node)
	return node


func _ball(parent: Node3D, at: Vector3, radius: float, material: Material) -> MeshInstance3D:
	var mesh := SphereMesh.new()
	mesh.radius = radius
	mesh.height = radius * 2.0
	var node := MeshInstance3D.new()
	node.mesh = mesh
	node.material_override = material
	node.position = at
	parent.add_child(node)
	return node


# Rajzfilmes árnyalás, körvonallal.
func _material(color: Color, outline := true, width := 1.1) -> StandardMaterial3D:
	var material := StandardMaterial3D.new()
	material.albedo_color = color
	material.roughness = 1.0
	material.diffuse_mode = BaseMaterial3D.DIFFUSE_TOON
	material.specular_mode = BaseMaterial3D.SPECULAR_DISABLED
	if outline:
		var line := StandardMaterial3D.new()
		line.albedo_color = Color(0.17, 0.13, 0.15)
		line.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		line.cull_mode = BaseMaterial3D.CULL_FRONT
		line.grow = true
		line.grow_amount = width
		material.next_pass = line
	return material

