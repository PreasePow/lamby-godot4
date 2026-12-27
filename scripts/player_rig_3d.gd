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
@export var lean_angle := 0.2
@export var bob_height := 8.0
@export var squash_amount := 0.25

const PAINT := preload("res://shaders/lamby.gdshader")
const OUTLINE := preload("res://shaders/lamby_outline.gdshader")
const HEAD_MESH := preload("res://assets/lamby/head.res")
const TORSO_MESH := preload("res://assets/lamby/torso.res")
const SCARF_MESH := preload("res://assets/lamby/scarf.res")
const FOOT_MESH := preload("res://assets/lamby/foot.res")
const HAND_MESH := preload("res://assets/lamby/hand.res")
const TAIL_MESH := preload("res://assets/lamby/tail.res")
# A festő shader "part" értékei.
enum Paint { HEAD, TORSO, FOOT, HAND, PLAIN, LEG, ARM }
# A comb és a lábszár, illetve a felkar és az alkar hossza.
const LEG_BONE := 9.5
const ARM_BONE := 8.4
# Ennyivel áll magasabban a test, hogy a lábnak legyen helye behajlani.
const STAND := 4.5
# Futáskor egy láb a lépés ekkora részében van a talajon; a két láb között repül.
const STANCE := 0.24
# A kamera ennyivel néz feljebb, hogy a feje ugrálás közben se vágódjon le.
const LOOK_UP := 14.0

const SKIN := Color(0.82, 0.745, 0.665)
const CLOTH := Color(0.15, 0.15, 0.17)
const SCARF := Color(0.6, 0.05, 0.08)

var _model := Node3D.new()
var _torso := Node3D.new()
var _head := MeshInstance3D.new()
var _neck: MeshInstance3D
var _scarf := MeshInstance3D.new()
var _scarf_mesh := ArrayMesh.new()
var _limbs := {}
var _ends := {}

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
# Fülfizika fülenként (0 = bal, 1 = jobb): x = emelkedés, y = hátrahajlás.
var _ear_angle: Array[Vector2] = [Vector2.ZERO, Vector2.ZERO]
var _ear_speed: Array[Vector2] = [Vector2.ZERO, Vector2.ZERO]
var _ear_tip: Array[Vector2] = [Vector2.ZERO, Vector2.ZERO]
var _ear_tip_speed: Array[Vector2] = [Vector2.ZERO, Vector2.ZERO]
var _ear_drive := Vector3.ZERO
var _ear_turn := 0.0
var _jiggle := Vector3.ZERO
var _jiggle_vel := Vector3.ZERO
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
	camera.position = Vector3(0, LOOK_UP, 200)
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
	_dash_fx.setup(view, VIEW, LOOK_UP)
	add_child(_dash_fx)
	_sprite.texture = view.get_texture()
	_sprite.scale = Vector2.ONE * VIEW / PIXELS
	_sprite.offset.y = -LOOK_UP * PIXELS / VIEW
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
	_sprite.offset.y = -LOOK_UP * _pixels / VIEW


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
	_mesh_node(_torso, TORSO_MESH, Vector3.ZERO, _paint(Paint.TORSO))
	_mesh_node(_torso, SCARF_MESH, Vector3.ZERO, _paint(Paint.PLAIN, SCARF))
	_tail = _mesh_node(_torso, TAIL_MESH, Vector3(0, -6, -13), _paint(Paint.PLAIN))
	_neck = _capsule(3.6, _paint(Paint.PLAIN, SKIN))

	_scarf.mesh = _scarf_mesh
	_scarf.material_override = _paint(Paint.PLAIN, SCARF)
	_model.add_child(_scarf)

	# A fej, a fülek, az üstök és az arc egyetlen háló; az arcot a shader festi rá.
	_head.mesh = HEAD_MESH
	_head.scale = Vector3.ONE * 1.36
	_head.material_override = _paint(Paint.HEAD)
	_head.material_override.next_pass.set_shader_parameter("push", 4.0)
	_model.add_child(_head)

	for key: String in ["hand_l", "hand_r", "foot_l", "foot_r"]:
		var side := -1.0 if key.ends_with("l") else 1.0
		if key.begins_with("foot"):
			_limbs[key] = _limb(Vector2(4.6, 4.0), _paint(Paint.LEG, CLOTH, side))
			_ends[key] = _mesh_node(_model, FOOT_MESH, Vector3.ZERO, _paint(Paint.FOOT, CLOTH, side))
		else:
			_limbs[key] = _limb(Vector2(3.8, 3.5), _paint(Paint.ARM, CLOTH))
			_ends[key] = _mesh_node(_model, HAND_MESH, Vector3.ZERO, _paint(Paint.HAND))
	_build_sabre()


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
	# A lépés hossza a megtett úthoz igazodik, ezért a pata nem csúszkál a talajon.
	if on_floor:
		_phase = fmod(_phase + absf(velocity.x) * delta * 0.052, TAU)

	if on_floor and not _was_on_floor:
		_squash_vel += squash_amount * 14.0 * clampf(_prev_velocity.y / 520.0, 0.3, 1.0)
	elif _was_on_floor and not on_floor and velocity.y < 0.0:
		_squash_vel -= squash_amount * 12.0
	_was_on_floor = on_floor
	_squash_vel += (-_squash * 220.0 - _squash_vel * 14.0) * delta
	_squash = clampf(_squash + _squash_vel * delta, -squash_amount, squash_amount)

	_live(velocity, on_floor, delta)

	# Ha egy ideje áll, kicsit a néző felé fordul.
	var turn := turn_angle - 22.0 * smoothstep(1.0, 2.5, _idle) + 10.0 * clampf(absf(velocity.x) / 260.0, 0.0, 1.0)
	_model.rotation.y = rotate_toward(
		_model.rotation.y, deg_to_rad(turn) * _facing, delta * 12.0
	)

	var run := clampf(absf(velocity.x) / 260.0, 0.0, 1.0)
	var breath := sin(_breath_phase) * (0.05 + 0.04 * _tired)
	# Futás: a talajon belerugózik a lépésbe, aztán a két láb között felrepül.
	_torso.position.y = STAND - _squash * 16.0
	var twist := 0.0
	if on_floor:
		var bounce := 0.5 - 0.5 * cos(2.0 * (_phase - STANCE * PI))
		_torso.position.y += (bounce - 0.4) * bob_height * run
		twist = -0.22 * cos(_phase) * run
	_torso.rotation.y = lerpf(_torso.rotation.y, twist, 1.0 - exp(-20.0 * delta))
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
		# Akció közben a kéz, futáskor a fej és a kéz is feszesebben követi a célt.
		var stiff := 900.0 if _action != -1 and key.begins_with("hand") else lerpf(260.0, 800.0, run)
		if key.begins_with("foot") and on_floor:
			var step: Vector3 = _pos[key].lerp(target, 1.0 - exp(-40.0 * delta))
			_vel[key] = ((step - _pos[key]) / delta).limit_length(200.0)
			_pos[key] = step
			continue
		# Futáskor a fej nem válik el a rugózó testtől, így nem nyúlik meg a nyaka.
		var slack := lerpf(10.0, 1.5, run) if key == "head" else 10.0
		v += ((target - _pos[key]) * stiff - v * sqrt(stiff) * 1.2) * delta
		var p: Vector3 = target + (_pos[key] + v * delta - target).limit_length(slack)
		_pos[key] = p
		_vel[key] = v
	_swing_ears(velocity, delta)
	_pose()


# A fülek rugón lógnak: a légellenállás hátra- vagy felfújja, a fej gyorsulása és
# elfordulása meglendíti őket. A hegyük lazább rugóval, késve követi a tövüket.
func _swing_ears(velocity: Vector2, delta: float) -> void:
	var drive: Vector3 = _model.basis.inverse() * Vector3(velocity.x, -velocity.y, 0) + _vel["head"]
	var jerk := drive - _ear_drive
	_ear_drive = drive
	var facing := _model.rotation.y + _head.rotation.y
	var turned := angle_difference(_ear_turn, facing)
	_ear_turn = facing
	var wind := Vector2(
		-0.12 + clampf(-drive.y * 0.0016, -0.3, 0.75),
		clampf(drive.z * 0.0026, -0.25, 0.75)
	)
	for i in 2:
		var side := -1.0 if i == 0 else 1.0
		# A két fül kicsit eltérő ütemben leng, így nem tükörképei egymásnak.
		var stiff := 150.0 if i == 0 else 175.0
		var speed := _ear_speed[i] + Vector2(-jerk.y * 0.016, jerk.z * 0.014)
		speed.y -= turned * side * 9.0
		speed += ((wind - _ear_angle[i]) * stiff - speed * 5.5) * delta
		_ear_angle[i] += speed * delta
		_ear_speed[i] = _limit_swing(_ear_angle, i, speed, Vector2(-0.5, -0.12), Vector2(0.95, 1.0))

		var tip := _ear_tip_speed[i]
		tip += ((_ear_angle[i] - _ear_tip[i]) * 95.0 + (speed - tip) * 4.0) * delta
		_ear_tip[i] += tip * delta
		var home := _ear_angle[i]
		_ear_tip_speed[i] = _limit_swing(_ear_tip, i, tip, home - Vector2(0.4, 0.15), home + Vector2(0.6, 0.5))


# A határon megállítja a lengést, hogy a fül ne forduljon bele a fejbe.
func _limit_swing(angles: Array[Vector2], i: int, speed: Vector2, low: Vector2, high: Vector2) -> Vector2:
	var limited := angles[i].clamp(low, high)
	if limited.x != angles[i].x:
		speed.x *= -0.2
	if limited.y != angles[i].y:
		speed.y *= -0.2
	angles[i] = limited
	return speed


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
		# Fülrándítás: egy kis lökés, a többit a rugó intézi.
		_ear_speed[randi() % 2].x += 7.0

	var change := velocity - _prev_velocity
	var push := Vector3(change.x, -change.y, 0) * 0.35
	_jiggle_vel -= _model.basis.inverse() * push
	_jiggle_vel += (-_jiggle * 320.0 - _jiggle_vel * 9.0) * delta
	_jiggle = (_jiggle + _jiggle_vel * delta).limit_length(3.0)


func _advance_action(delta: float) -> void:
	# Vágáson kívül a hegye lefelé néz, harcban csak egy kicsit emeli meg.
	var goal := -36.0 if _combat > 0.0 else -42.0
	var rest := goal
	if _action == SABRE:
		var t := _action_t / TODO_SLASH_TIME
		# Lendítés hátra, gyors vágás le, majd vissza.
		if t < 0.3:
			goal = lerpf(rest, 140.0, t / 0.3)
		elif t < 0.6:
			goal = lerpf(140.0, -60.0, (t - 0.3) / 0.3)
		else:
			goal = lerpf(-60.0, rest, (t - 0.6) / 0.4)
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
	var steel := _material(Color(0.82, 0.86, 0.92), 0.55)
	var brass := _material(Color(0.86, 0.68, 0.25), 0.55)
	var leather := _material(Color(0.35, 0.12, 0.1), 0.55)
	_model.add_child(_sabre)
	_box(_sabre, Vector3(0, 0, -1), Vector3(2.6, 2.6, 9), leather)
	_box(_sabre, Vector3(0, -1.0, -6.5), Vector3(3.2, 4.2, 2.4), brass)
	_box(_sabre, Vector3(0, 0, 4.2), Vector3(2.4, 11, 1.8), brass)
	_box(_sabre, Vector3(0, 0, 6.5), Vector3(2.8, 1.4, 5), brass)
	_mesh_node(_sabre, _blade_mesh(), Vector3.ZERO, steel)


# Egyetlen, ívelt és hegyes penge.
func _blade_mesh() -> ArrayMesh:
	const STEPS := 16
	var tool := SurfaceTool.new()
	tool.begin(Mesh.PRIMITIVE_TRIANGLES)
	for i in STEPS + 1:
		var f := i / float(STEPS)
		var middle := Vector3(0, 9.0 * f * f, 4 + 32.0 * f)
		var across := Vector3(0, 32.0, -18.0 * f).normalized()
		var width := 2.1 * sqrt(clampf((1.0 - f) / 0.3, 0.0, 1.0)) + 0.05
		for corner: Vector3 in [across * width, Vector3(0.75, 0, 0), -across * width, Vector3(-0.75, 0, 0)]:
			tool.set_normal(corner.normalized())
			tool.add_vertex(middle + corner * (1.0 if f < 1.0 else 0.1))
	for i in STEPS:
		for k in 4:
			var a := i * 4 + k
			var b := i * 4 + (k + 1) % 4
			for corner: int in [a, b, a + 4, b, b + 4, a + 4]:
				tool.add_index(corner)
	return tool.commit()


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
	# A fej a test fölött marad, a dőlést csak kicsit követi.
	var upright := Basis.from_euler(_torso.rotation * Vector3(0.35, 1, 1))
	var t := {"head": _torso.position + upright * Vector3(0, 21.0 * _torso.scale.y, 1.8)}
	for side: float in [-1.0, 1.0]:
		var s := "l" if side < 0.0 else "r"
		var step := _phase + (0.0 if side < 0.0 else PI)
		var foot := Vector3(6.0 * side, -28, 0) + _stride(step) * run
		# Behajlított könyökkel pumpál, mindig az ellenkező lábával együtt.
		var pump := Vector3(16.5 * side, -8, -11).lerp(Vector3(13.0 * side, 1, 14), 0.5 - 0.5 * cos(step))
		var hand := Vector3(19.0 * side, -12, 0).lerp(pump, run)
		if _combat > 0.0 and run < 0.05:
			# Harcállás: terpesz, egyik láb elöl, a szabad kéz védésben.
			foot = Vector3(9.0 * side, -28.0, -7.0 * side * _facing)
			hand = Vector3(17.0 * side, -3.0, 9.0)
		if air:
			# Felfelé az egyik térdét felhúzza, esés közben a talajért nyúl.
			var rising := clampf(-_body.velocity.y / 300.0, 0.0, 1.0)
			var tucked := Vector3(6.5 * side, -19, 7) if side > 0.0 else Vector3(6.5 * side, -25, -8)
			foot = Vector3(7.0 * side, -26, 3.0 * side).lerp(tucked, rising)
			hand = Vector3(22.0 * side, 4.0 if _body.velocity.y < 0.0 else 10.0, 0.0)
		t["foot_" + s] = foot
		if not air:
			hand.y += sin(_breath_phase - 0.8) * (1.0 - run)
		if _slot == SABRE and side == -_facing:
			# A szablyát csípőmagasságban viszi, csak vágáskor emeli fel.
			var carried := Vector3(19.0 * side, -12, 3)
			carried = carried.lerp(Vector3(20.5 * side, -11, lerpf(-3.0, 8.0, 0.5 - 0.5 * cos(step))), run)
			if _combat > 0.0 and run < 0.05:
				carried = Vector3(18.0 * side, -9, 9)
			if air:
				carried = Vector3(21.0 * side, -8, 2)
			hand = carried
			if not air:
				hand.y += sin(_breath_phase - 0.8) * (1.0 - run)
		if _action != -1:
			hand = _action_hand(side, hand)
		t["hand_" + s] = _torso.transform * hand
	return t


# Egy láb útja futás közben: rövid elrugaszkodás a talajon, aztán a sarka
# felcsapódik, magas térddel előrelendül, és előrenyúlva érkezik.
const SWING_TIMES: Array[float] = [0.0, 0.24, 0.5, 0.74, 0.92, 1.0]
const SWING_PATH: Array[Vector3] = [
	Vector3(0, 0, -17), Vector3(0, 12, -20), Vector3(0, 16, -4),
	Vector3(0, 13, 13), Vector3(0, 6, 18), Vector3(0, 0, 14),
]


func _stride(step: float) -> Vector3:
	var cycle := fposmod(step, TAU) / TAU
	if cycle < STANCE:
		return Vector3(0, 0, lerpf(14.0, -17.0, cycle / STANCE))
	var t := (cycle - STANCE) / (1.0 - STANCE)
	var i := 0
	while i < SWING_TIMES.size() - 2 and t > SWING_TIMES[i + 1]:
		i += 1
	var a := SWING_TIMES[i]
	var b := SWING_TIMES[i + 1]
	var before := maxi(i - 1, 0)
	var after := mini(i + 2, SWING_PATH.size() - 1)
	return SWING_PATH[i].cubic_interpolate_in_time(
		SWING_PATH[i + 1], SWING_PATH[before], SWING_PATH[after], (t - a) / (b - a),
		b - a, SWING_TIMES[before] - a if before < i else -0.1, SWING_TIMES[after] - a if after > i + 1 else b - a + 0.1
	)


func _pose() -> void:
	var head: Vector3 = _pos["head"]
	_head.position = head
	# Futás közben az arcát kicsit a néző felé tartja.
	var show := 0.24 * clampf(absf(_body.velocity.x) / 260.0, 0.0, 1.0) * _facing
	_head.rotation = Vector3(-_look.y, _look.x - show, _look.x * 0.2)
	var wag := sin(_time * 14.0) * maxf(0.0, sin(_time * 1.7)) * 3.0
	_tail.position = Vector3(wag, -6, -13) + _jiggle * 1.5
	_between(_neck, _torso.transform * Vector3(0, 4, 2), head + Vector3(0, -6, -1))
	for key: String in ["hand_l", "hand_r", "foot_l", "foot_r"]:
		var side := -1.0 if key.ends_with("l") else 1.0
		var target: Vector3 = _pos[key]
		var limb: MeshInstance3D = _limbs[key]
		var end: MeshInstance3D = _ends[key]
		if key.begins_with("foot"):
			var hip: Vector3 = _torso.transform * Vector3(6.0 * side, -12, 0)
			# Ha a láb nem éri el a talajt, a pata elemelkedik: ettől valódi az elrugaszkodás.
			var ankle := hip + (target + Vector3(0, 2.2, 0) - hip).limit_length(LEG_BONE * 2.15)
			target = ankle - Vector3(0, 2.2, 0)
			var knee := _joint(hip, ankle, LEG_BONE, Vector3(0.12 * side, 0, 1))
			# A szár a passzé fölött ér véget, hogy ne takarja el.
			_bend(limb, hip, knee, ankle + (knee - ankle).normalized() * 2.4)
			# A talajon laposan áll, a levegőben a lábszárral együtt billen.
			var planted := smoothstep(-24.0, -27.0, target.y) if _body.is_on_floor() else 0.0
			var up := (knee - ankle).normalized().lerp(Vector3.UP, 0.15 + 0.8 * planted)
			end.transform = Transform3D(_limb_basis(up), target)
		else:
			var shoulder: Vector3 = _torso.transform * Vector3(9.0 * side, -2, 0)
			var elbow := _joint(shoulder, target, ARM_BONE, Vector3(0.5 * side, -0.4, -1))
			var up := (elbow - target).normalized()
			_bend(limb, shoulder, elbow, target + up * 6.2)
			end.transform = Transform3D(_limb_basis(up), target)

	# Töltés közben a figura megemelkedik a földről.
	var lifting := _action == MAGIC and _action_t < MagicBurst.CHARGE_TIME
	_model.position.y = move_toward(_model.position.y, 7.0 if lifting else 0.0, 0.6)

	_pose_scarf()

	var grip := "hand_l" if _facing > 0.0 else "hand_r"
	_sabre.position = _pos[grip]
	_sabre.rotation.x = -deg_to_rad(_sabre_angle)

	var paint: ShaderMaterial = _head.material_override
	for i in 2:
		# Az első kettő a fül tövének, a második kettő a hegyének a szöge.
		var bend := _ear_tip[i] - _ear_angle[i]
		var angles := Vector4(_ear_angle[i].x, _ear_angle[i].y, bend.x, bend.y)
		if i == 0:
			angles = -angles
		for mat: ShaderMaterial in [paint, paint.next_pass]:
			mat.set_shader_parameter("ear_left" if i == 0 else "ear_right", angles)
	paint.set_shader_parameter("blink", sin(PI * clampf(-_blink_timer / 0.12, 0.0, 1.0)))


# Két sálvég: állva lelóg, futás és ugrás közben hátrafelé lobog.
# Végenként egyetlen, elvékonyodó szalag, hogy ne látszódjanak illesztések.
func _pose_scarf() -> void:
	const STEPS := 13
	const RING := 10
	var speed := clampf(_body.velocity.length() / 260.0, 0.0, 1.0)
	var points := PackedVector3Array()
	var normals := PackedVector3Array()
	var triangles := PackedInt32Array()
	for tail in 2:
		var line := PackedVector3Array()
		line.append(_torso.transform * Vector3(-5.0 + 3.0 * tail, 1.5, -5.0))
		for i in range(1, STEPS):
			var wave := sin(_time * (5.0 + 8.0 * speed) - i * 0.5 + tail * 1.8) * (0.15 + 0.1 * i * speed)
			line.append(line[i - 1] + Vector3(
				lerpf(-1.35, -0.75, speed) + 0.45 * tail,
				lerpf(-1.2, 0.3 - 0.7 * tail, speed) + wave,
				lerpf(-0.75, -2.35, speed)
			))
		var first := points.size()
		for i in STEPS:
			var f := i / (STEPS - 1.0)
			var axis := (line[mini(i + 1, STEPS - 1)] - line[maxi(i - 1, 0)]).normalized()
			var across := axis.cross(Vector3.RIGHT).normalized()
			var out := across.cross(axis)
			# Lapos szalag, a közepén a legszélesebb, a vége lekerekítve.
			var round_end := sqrt(1.0 - pow(maxf(0.0, (f - 0.78) / 0.23), 2.0))
			var width := lerpf(2.2, 4.0, sqrt(f)) * round_end
			var thick := lerpf(0.5, 1.4, round_end)
			for k in RING:
				var a := TAU * k / RING
				points.append(line[i] + across * cos(a) * width + out * sin(a) * thick)
				normals.append((across * cos(a) / width + out * sin(a) / thick).normalized())
		for i in STEPS - 1:
			for k in RING:
				var a := first + i * RING + k
				var b := first + i * RING + (k + 1) % RING
				for corner: int in [a, b, a + RING, b, b + RING, a + RING]:
					triangles.append(corner)
		for k in range(1, RING - 1):
			var last := first + (STEPS - 1) * RING
			for corner: int in [last, last + k, last + k + 1]:
				triangles.append(corner)
	var arrays := []
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX] = points
	arrays[Mesh.ARRAY_NORMAL] = normals
	arrays[Mesh.ARRAY_INDEX] = triangles
	_scarf_mesh.clear_surfaces()
	_scarf_mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)


# Függőleges tengelye az "up" irány, az eleje előrefelé marad.
func _limb_basis(up: Vector3) -> Basis:
	var y := up.normalized()
	var z := Vector3.RIGHT.cross(y).normalized()
	return Basis(y.cross(z), y, z)


# Kétcsontos végtag: hol van a térd vagy a könyök, ha a két vége adott.
func _joint(from: Vector3, to: Vector3, bone: float, pole: Vector3) -> Vector3:
	var axis := to - from
	var half := axis.length() * 0.5
	var direction := axis.normalized()
	var out := (pole - direction * pole.dot(direction)).normalized()
	return from + axis * 0.5 + out * sqrt(maxf(0.0, bone * bone - half * half))


func _bend(limb: MeshInstance3D, from: Vector3, joint: Vector3, to: Vector3) -> void:
	var mat: ShaderMaterial = limb.material_override
	for layer: ShaderMaterial in [mat, mat.next_pass]:
		layer.set_shader_parameter("limb_from", from)
		layer.set_shader_parameter("limb_joint", joint)
		layer.set_shader_parameter("limb_to", to)


func _limb(radius: Vector2, mat: ShaderMaterial) -> MeshInstance3D:
	mat.set_shader_parameter("limb_radius", radius)
	var outline: ShaderMaterial = mat.next_pass
	outline.set_shader_parameter("limb_radius", radius)
	outline.set_shader_parameter("limb", true)
	return _mesh_node(_model, _limb_mesh(), Vector3.ZERO, mat)


# Lekerekített végű egységcső; a hajlítást a shader végzi.
func _limb_mesh() -> ArrayMesh:
	const SIDES := 20
	const CAP := 4
	const RINGS := 22
	var tool := SurfaceTool.new()
	tool.begin(Mesh.PRIMITIVE_TRIANGLES)
	var rows := RINGS + 2 * CAP + 1
	for row in rows:
		var t := clampf((row - CAP) / float(RINGS), 0.0, 1.0)
		var over := (row - CAP if row < CAP else maxi(0, row - CAP - RINGS)) / float(CAP)
		var cap := sin(over * PI / 2.0)
		var width := cos(over * PI / 2.0)
		for k in SIDES + 1:
			var a := TAU * k / SIDES
			tool.set_uv(Vector2(t, cap))
			tool.set_normal(Vector3(cos(a), 0, sin(a)))
			tool.add_vertex(Vector3(cos(a) * width, 0, sin(a) * width))
	for row in rows - 1:
		for k in SIDES:
			var a := row * (SIDES + 1) + k
			var b := a + SIDES + 1
			for corner: int in [a, b, a + 1, a + 1, b, b + 1]:
				tool.add_index(corner)
	var mesh := tool.commit()
	# A shader mozgatja a csúcsokat, ezért a látható tartományt kézzel adjuk meg.
	mesh.custom_aabb = AABB(Vector3.ONE * -80.0, Vector3.ONE * 160.0)
	return mesh


func _between(limb: MeshInstance3D, from: Vector3, to: Vector3) -> void:
	var axis := to - from
	var length := maxf(axis.length(), 0.1)
	(limb.mesh as CapsuleMesh).height = length + 2.0 * (limb.mesh as CapsuleMesh).radius
	limb.transform = Transform3D(_limb_basis(-axis), (from + to) * 0.5)


func _capsule(radius: float, mat: Material) -> MeshInstance3D:
	var mesh := CapsuleMesh.new()
	mesh.radius = radius
	var node := MeshInstance3D.new()
	node.mesh = mesh
	node.material_override = mat
	_model.add_child(node)
	return node


func _paint(part: Paint, plain := Color(0.8, 0.78, 0.76), side := 1.0) -> ShaderMaterial:
	var mat := ShaderMaterial.new()
	mat.shader = PAINT
	mat.set_shader_parameter("part", part)
	mat.set_shader_parameter("plain", plain)
	mat.set_shader_parameter("side", side)
	mat.next_pass = _outline(0.9)
	return mat


func _outline(width: float) -> ShaderMaterial:
	var mat := ShaderMaterial.new()
	mat.shader = OUTLINE
	mat.set_shader_parameter("width", width)
	return mat


# Rajzfilmes árnyalás a szablyához.
func _material(color: Color, width := 1.1) -> StandardMaterial3D:
	var mat := StandardMaterial3D.new()
	mat.albedo_color = color
	mat.roughness = 1.0
	mat.diffuse_mode = BaseMaterial3D.DIFFUSE_TOON
	mat.specular_mode = BaseMaterial3D.SPECULAR_DISABLED
	mat.next_pass = _outline(width)
	return mat

