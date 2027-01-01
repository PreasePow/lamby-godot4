class_name Slime
extends RailEnemy
## Kis, lágy slime macifülekkel: egy vízi virág hajtásán nő, és ha Lamby közel megy, vidáman utánaszökdécsel és rátapad.
## A virágja (SlimeBloom) fogja össze őket.

enum Mood { SIT, CHASE, STUCK, CLIMB, MERGED, HOME, GONE }

const LOOK := preload("res://shaders/slime.gdshader")
const TONES: Array[Color] = [Color(0.42, 0.95, 0.78), Color(0.98, 0.60, 0.78), Color(0.55, 0.78, 1.0), Color(0.99, 0.84, 0.45), Color(0.72, 0.62, 1.0), Color(0.60, 0.95, 0.52)]
const SIZE := 9.0
# Hol ülnek meg rajta (képpont a teste közepétől).
const SEATS: Array[Vector2] = [Vector2(12, 3), Vector2(-11, -3), Vector2(6, 16), Vector2(-9, 13), Vector2(13, -11), Vector2(-2, 2)]
const TODO_HOP := 300.0
const TODO_HOP_SECONDS := 0.5
const TODO_STICK := 26.0

var bloom: SlimeBloom
var mood := Mood.SIT
var seat := 0
var home := Vector2.ZERO
var _t := 0.0
var _speed := Vector2.ZERO
var _hop := 0.0
var _squash := 0.0
var _squash_speed := 0.0
var _dizzy := 0.0
var _blink := 0.0
var _gaze := Vector2.ZERO
var _from := Vector2.ZERO
var _hue := 0.0
# Mekkorára nőtt a hajtásán (0..1).
var _grown := 1.0
var _look := ShaderMaterial.new()
var _ball := MeshInstance3D.new()


func _init() -> void:
	reach = 30.0


func _ready() -> void:
	add_to_group("enemies")


static func ball(look: ShaderMaterial) -> MeshInstance3D:
	var node := MeshInstance3D.new()
	node.mesh = _bear()
	look.shader = LOOK
	# Lamby képe is áttetsző lap: utána kell rajzolódnia, hogy előtte látsszon.
	look.render_priority = 2
	node.material_override = look
	node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	return node


# Egyetlen háló: gömbölyű test, két kerek macifül, két pici mancs és két talp. COLOR.r = 1 a füleken, COLOR.g = 1 a mancsokon.
static var _shape: ArrayMesh


static func _bear() -> ArrayMesh:
	if _shape != null:
		return _shape
	var tool := SurfaceTool.new()
	tool.begin(Mesh.PRIMITIVE_TRIANGLES)
	_bubble(tool, Vector3.ZERO, Vector3.ONE, 30, 18, Color(0, 0, 0))
	for side: float in [-1.0, 1.0]:
		_bubble(tool, Vector3(0.66 * side, 0.80, 0.0), Vector3(0.40, 0.40, 0.26), 16, 10, Color(1, 0, 0))
		_bubble(tool, Vector3(0.90 * side, -0.22, 0.34), Vector3(0.24, 0.19, 0.22), 12, 8, Color(0, 1, 0))
		_bubble(tool, Vector3(0.44 * side, -0.88, 0.36), Vector3(0.29, 0.20, 0.30), 12, 8, Color(0, 1, 0))
	_shape = tool.commit()
	return _shape


static func _bubble(tool: SurfaceTool, at: Vector3, size: Vector3, around: int, rings: int, mark: Color) -> void:
	for r in rings:
		for s in around:
			var quad: Array[Vector3] = []
			for c: Vector2i in [Vector2i(0, 0), Vector2i(1, 0), Vector2i(1, 1), Vector2i(0, 1)]:
				var up := PI * (r + c.y) / rings
				var turn := TAU * (s + c.x) / around
				quad.append(Vector3(sin(up) * sin(turn), cos(up), sin(up) * cos(turn)))
			for k: int in [0, 1, 2, 0, 2, 3]:
				tool.set_color(mark)
				tool.set_normal(quad[k])
				tool.add_vertex(at + quad[k] * size)


func settle(which: int, where: Vector2, light: Color, scene: Node3D) -> void:
	seat = which
	home = where
	_hue = which * 1.7
	_ball = ball(_look)
	scene.add_child(_ball)
	var tone := TONES[which % TONES.size()]
	_look.set_shader_parameter("tone", Vector3(tone.r, tone.g, tone.b))
	_look.set_shader_parameter("light", Vector3(light.r, light.g, light.b))
	_look.set_shader_parameter("seed", which * 0.37)
	begin()


## Újra nőni kezd a hajtásán; új pályán már készen ül.
func begin(grown := 1.0) -> void:
	mood = Mood.SIT
	_grown = grown
	position = home
	_speed = Vector2.ZERO
	_t = 0.0
	_show(1.0, 30.0)


func is_alive() -> bool:
	return mood != Mood.GONE and mood != Mood.MERGED


func hit() -> void:
	if not is_alive() or not bloom.may_pop():
		return
	pop()


func pop() -> void:
	mood = Mood.GONE
	_t = 0.0
	_ball.visible = false
	CreatureVoice.play(bloom, "slime_pukkan", position, -3.0)
	bloom.splash(position, TONES[seat % TONES.size()], 9)


func wake(wait: float) -> void:
	mood = Mood.CHASE
	_t = -wait
	_hop = 0.0


func shake_off(way: Vector2) -> void:
	mood = Mood.CHASE
	_t = 0.0
	_dizzy = 1.1
	_speed = way * 420.0
	CreatureVoice.play(bloom, "slime_ugras", position, -4.0, 0.85)


func climb() -> void:
	mood = Mood.CLIMB
	_t = -seat * 0.09
	_from = position


func step(player: PlayerController, head: Vector2, delta: float) -> void:
	_time += delta
	_t += delta
	_blink -= delta
	if _blink < -0.12:
		_blink = randf_range(1.2, 4.0)
	_squash_speed += (-_squash * 190.0 - _squash_speed * 9.0) * delta
	_squash += _squash_speed * delta
	var there := player.global_position
	var size := 1.0
	var near := 62.0
	match mood:
		Mood.SIT:
			position = home + Vector2(0, sin(_time * 2.1 + _hue) * 1.6)
			_squash = 0.06 * sin(_time * 2.1 + _hue)
			near = 30.0
			_grown = minf(1.0, _grown + delta / 9.0)
			size = 0.35 + 0.65 * smoothstep(0.0, 1.0, _grown)
			if _grown >= 1.0 and randf() < delta * 0.12 and there.distance_to(position) < 520.0:
				# Magában dudorászik.
				_squash_speed += 3.0
				CreatureVoice.play(bloom, "slime_kicsi", position, 2.0, 1.12)
		Mood.CHASE:
			_chase(there, delta)
		Mood.STUCK:
			# Zselésen himbálózik rajta.
			var lag := player.velocity * -0.018
			position = position.lerp(there + SEATS[seat % SEATS.size()] + lag + Vector2(sin(_time * 3.0 + _hue), cos(_time * 2.3 + _hue)) * 1.5, 1.0 - exp(-26.0 * delta))
			near = 96.0
		Mood.CLIMB:
			var k := smoothstep(0.0, 0.75, _t)
			var side := Vector2(sin(k * PI) * (14.0 if seat % 2 == 0 else -14.0), 0)
			position = _from.lerp(head, k) + side + (there - _from) * 0.0
			_from = _from.lerp(there + SEATS[seat % SEATS.size()], 1.0 - exp(-20.0 * delta))
			near = 98.0
			size = 1.0 - 0.25 * k
			if k >= 1.0:
				mood = Mood.MERGED
				_ball.visible = false
				return
		Mood.HOME:
			_speed = _speed.lerp((home - position).limit_length(1.0) * 90.0, 1.0 - exp(-3.0 * delta))
			position += _speed * delta
			if position.distance_to(home) < 8.0:
				mood = Mood.SIT
		_:
			return
	_gaze = _gaze.lerp(((there - position) / 90.0).limit_length(1.0) * Vector2(1, -1) if mood != Mood.STUCK else Vector2(sin(_time + _hue) * 0.5, 0.3), 1.0 - exp(-7.0 * delta))
	_show(size, near)


# Ütemesen szökdécsel: összehúzza magát, kilő, megnyúlik, aztán lefékezi a víz.
func _chase(there: Vector2, delta: float) -> void:
	# Ha a többiek már összeolvadtak, körülöttük szökdécsel.
	if not bloom.may_stick():
		there += Vector2.from_angle(_time * 1.3 + _hue) * 88.0
	if _t < 0.0:
		_squash = -0.10 * sin(_t * 30.0)
		return
	_dizzy = maxf(0.0, _dizzy - delta)
	_speed *= exp(-3.4 * delta)
	_hop -= delta
	if _hop < 0.12 and _hop + delta >= 0.12:
		_squash_speed -= 5.0
	if _hop <= 0.0 and _dizzy <= 0.0:
		_hop = TODO_HOP_SECONDS * randf_range(0.85, 1.25)
		var way := (there - position).normalized().rotated(randf_range(-0.35, 0.35))
		_speed = way * TODO_HOP * (1.25 if position.distance_to(there) < 90.0 else 1.0)
		_squash_speed += 8.0
		if randf() < 0.45:
			CreatureVoice.play(bloom, "slime_ugras", position, -3.0, 1.1)
		elif randf() < 0.55:
			CreatureVoice.play(bloom, "slime_kicsi", position, 5.0, 1.12)
	var next := position + _speed * delta
	var wall := bloom.room.shape.at(next)
	if wall < SIZE:
		var out := bloom.room.shape.away(next)
		next += out * (SIZE - wall)
		_speed = _speed.bounce(out) * 0.6 if _speed.dot(out) < 0.0 else _speed
	position = next
	if _dizzy <= 0.0 and position.distance_to(there) < TODO_STICK and bloom.may_stick():
		mood = Mood.STUCK
		_squash_speed -= 9.0
		CreatureVoice.play(bloom, "slime_tapad", position, -4.0)


func _show(size: float, near: float) -> void:
	_ball.visible = true
	var wide := SIZE * size * LevelStage.UNIT
	var tall := clampf(1.0 + _squash, 0.55, 1.6)
	var angle := 0.0
	if mood == Mood.CHASE and _speed.length() > 60.0:
		angle = -_speed.angle() - PI * 0.5
		angle = wrapf(angle, -PI, PI)
		# Az arca ne forduljon fejjel lefelé, csak dőljön.
		angle = clampf(angle, -0.5, 0.5) if absf(angle) < PI * 0.5 else clampf(wrapf(angle + PI, -PI, PI), -0.5, 0.5)
	_ball.global_transform = Transform3D(Basis(Vector3.BACK, angle).scaled_local(Vector3(wide / sqrt(tall), wide * tall, wide / sqrt(tall))), Vector3(position.x, -position.y, 0.0) * LevelStage.UNIT)
	_look.set_shader_parameter("near_px", near)
	_look.set_shader_parameter("gaze", _gaze)
	_look.set_shader_parameter("blink", 1.0 if _blink < 0.0 else 0.0)
	_look.set_shader_parameter("wobble", clampf(absf(_squash_speed) * 0.08, 0.0, 1.0))


func _physics_process(_delta: float) -> void:
	pass


func _draw() -> void:
	pass
