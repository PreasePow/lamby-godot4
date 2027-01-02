class_name Crablet
extends RailEnemy
## A páncélos rákszörny kicsinye: kirepül az anyja alól, oldalazva Lambyhez rohan, ráugrik, belecsípődik és rágja.
## Egy vágás elintézi (egy suhintás legfeljebb kettőt), a Dash mindet lerázza. A TODO_ értékek helyőrzők, nem balanszdöntések.

enum Mood { FLY, RUN, CROUCH, LEAP, CLING, DIZZY, FLEE, GONE }

const SHAPE := preload("res://assets/world/rak_kicsi.res")
const EDGE := preload("res://assets/world/rak_kicsi_vonal.res")
const SIDES: Array[String] = ["r", "l"]
const BIG := 2.0
# Hova csípődik Lamby testén, és merre áll rajta.
const SEATS: Array[Vector3] = [Vector3(-22, -4, 1.2), Vector3(21, 9, -1.0), Vector3(-14, 22, 2.3), Vector3(17, -20, -0.6), Vector3(-4, 6, 0.1), Vector3(-10, -30, 0.5)]
const WEIGHT := 620.0
const TODO_RUN := 265.0
const TODO_LEAP := 560.0
const TODO_GNAW := 4.5

var giant: CrabGiant
var mood := Mood.FLY
var seat := 0
var speed := Vector2.ZERO
var _t := 0.0
var _wait := 0.0
var _side := 1.0
var _spin := 0.0
var _turn := Vector2.ZERO
var _squash := Vector2.ZERO
var _bite := 0.0
var _body := Node3D.new()
var _frame := Skeleton3D.new()
var _bones := {}
var _rest := {}
# Egy suhintás legfeljebb kettőt vág szét.
static var _slash_at := -1000
static var _slashed_now := 0


func _init() -> void:
	reach = 24.0


func _ready() -> void:
	add_to_group("enemies")


func hatch(mother: CrabGiant, where: Vector2, way: Vector2, number: int, look: ShaderMaterial) -> void:
	giant = mother
	position = where
	speed = way
	seat = number % SEATS.size()
	_side = signf(way.x + 0.01)
	_time = number * 1.7
	_spin = randf_range(-7.0, 7.0)
	_rest = SHAPE.get_meta("joints")
	for bone: String in _rest:
		_bones[bone] = _frame.add_bone(bone)
		_frame.set_bone_rest(_bones[bone], Transform3D(Basis.IDENTITY, _rest[bone]))
	_frame.reset_bone_poses()
	_body.add_child(_frame)
	for part: Array in [[SHAPE, look], [EDGE, look.get_meta("line")]]:
		var hide := MeshInstance3D.new()
		hide.mesh = part[0]
		hide.material_override = part[1]
		hide.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		hide.custom_aabb = AABB(Vector3(-60, -30, -40), Vector3(120, 90, 80))
		_frame.add_child(hide)
		hide.skeleton = NodePath("..")
	giant.room.stage_of(self).add_child(_body)
	_pose(0.0)
	_body.reset_physics_interpolation()
	CreatureVoice.play(giant, "slime_kicsi", position, -7.0, 1.5)


func is_alive() -> bool:
	return not mood in [Mood.GONE, Mood.FLEE]


func clings() -> bool:
	return mood == Mood.CLING


func hit() -> void:
	if not is_alive():
		return
	var now := Engine.get_physics_frames()
	if now - _slash_at > 14:
		_slash_at = now
		_slashed_now = 0
	_slashed_now += 1
	if _slashed_now <= 2:
		burst()
	elif not clings():
		fling(Vector2(signf(position.x - giant.position.x), -0.6))


## Szétpukkan: páncéldarabok és buborékok.
func burst() -> void:
	CreatureVoice.play(giant, "slime_pukkan", position, -2.0, 1.5)
	giant.room.puff(position, 7)
	for i in 4:
		giant.room.shred(position + Vector2(randf_range(-10, 10), randf_range(-8, 8)))
	leave()


func leave() -> void:
	mood = Mood.GONE
	_body.queue_free()
	queue_free()


## Az anyja elmenekült: ők is beássák magukat.
func flee() -> void:
	if is_alive():
		_go(Mood.FLEE)


func fling(way: Vector2) -> void:
	speed = way * 430.0
	_spin = signf(way.x) * 11.0
	_go(Mood.DIZZY)


func _go(next: Mood) -> void:
	mood = next
	_t = 0.0


func _physics_process(delta: float) -> void:
	if mood == Mood.GONE:
		return
	_time += delta
	_t += delta
	var room := giant.room
	var player := room.player()
	if player == null or not player.is_physics_processing():
		# Átvezető alatt megmerevednek.
		return
	var there := player.global_position
	var floor_at := room.shape.at(position + Vector2(0, 20)) < 7.0
	match mood:
		Mood.FLY, Mood.DIZZY:
			speed.y += WEIGHT * delta
			speed *= exp(-0.7 * delta)
			if floor_at and speed.y > 0.0:
				speed = Vector2(speed.x * 0.5, -speed.y * 0.3)
				_squash.y -= 5.0
				_spin *= 0.4
				if absf(speed.y) < 60.0 and _t > (0.3 if mood == Mood.FLY else 1.3):
					_wait = randf_range(0.0, 0.5)
					_go(Mood.RUN)
		Mood.RUN:
			_side = signf(there.x - position.x + 0.01)
			var far := absf(there.x - position.x)
			speed.x = move_toward(speed.x, _side * TODO_RUN * (1.0 if far > 70.0 else 0.25), 1300.0 * delta)
			speed.y += WEIGHT * delta
			if floor_at:
				speed.y = minf(speed.y, 0.0)
				if _t > 0.5 + _wait and far < 300.0 and position.distance_to(there) < 620.0 and not player.fallen:
					_go(Mood.CROUCH)
		Mood.CROUCH:
			# Összehúzza magát, és csattogtat: most fog ugrani.
			speed.x *= exp(-9.0 * delta)
			_squash.x = lerpf(_squash.x, -0.35, 1.0 - exp(-12.0 * delta))
			if _t > 0.34:
				var to := there + player.velocity * 0.25 - position
				var flies := clampf(to.length() / TODO_LEAP, 0.28, 0.95)
				speed = to / flies - Vector2(0, 0.5 * WEIGHT * flies)
				speed = speed.limit_length(820.0)
				_squash.y += 9.0
				_spin = _side * 3.0
				CreatureVoice.play(giant, "slime_ugras", position, -9.0, 1.7)
				_go(Mood.LEAP)
		Mood.LEAP:
			speed.y += WEIGHT * delta
			if position.distance_to(there) < 40.0 and not player.fallen and not player.is_dashing():
				CreatureVoice.play(giant, "slime_tapad", position, -6.0, 1.5)
				_bite = 1.0
				_go(Mood.CLING)
			elif floor_at and speed.y > 0.0:
				_wait = randf_range(0.1, 0.7)
				_go(Mood.RUN)
		Mood.CLING:
			if player.is_dashing():
				fling(Vector2(-signf(player.velocity.x + 0.01) * randf_range(0.5, 1.1), randf_range(-1.0, -0.3)))
			elif player.fallen:
				fling(Vector2(randf_range(-0.6, 0.6), -0.5))
			else:
				position = there + Vector2(SEATS[seat].x, SEATS[seat].y) + Vector2(sin(_time * 23.0), cos(_time * 19.0)) * 1.6
				player.drain(TODO_GNAW * delta)
				_bite -= delta
				if _bite <= 0.0:
					_bite = randf_range(0.5, 0.9)
					_squash.y += 3.0
					CreatureVoice.play(giant, "lanc", position, -14.0, 2.1)
		Mood.FLEE:
			speed = Vector2(0, 34)
			if _t > 1.3:
				leave()
				return
	if mood != Mood.CLING:
		var next := position + speed * delta
		if mood != Mood.FLEE:
			var gap := room.shape.at(next)
			if gap < 20.0:
				var out := room.shape.away(next)
				next += out * (20.0 - gap)
				speed -= out * minf(0.0, speed.dot(out))
		position = next
	_pose(delta)


func _pose(delta: float) -> void:
	_squash = DeepFrog._spring(_squash, 0.0, 4.0, 0.35, delta) if delta > 0.0 else _squash
	var want := 0.0
	match mood:
		Mood.FLY, Mood.DIZZY, Mood.LEAP:
			_turn.x += _spin * delta
		Mood.CLING:
			want = SEATS[seat].z + 0.16 * sin(_time * 13.0)
			_turn = DeepFrog._spring(_turn, want, 5.0, 0.5, delta)
		_:
			_turn.x = wrapf(_turn.x, -PI, PI)
			_turn = DeepFrog._spring(_turn, 0.10 * sin(_time * 21.0) * minf(1.0, absf(speed.x) / 200.0), 4.0, 0.6, delta)
	var tall := 1.0 + clampf(_squash.x, -0.5, 0.6)
	var base := Basis(Vector3.BACK, _turn.x) * Basis(Vector3.UP, 0.35 * clampf(speed.x / 260.0, -1.0, 1.0) if mood == Mood.RUN else 0.0) * Basis.from_scale(Vector3(2.0 - tall, tall, 1.0) * BIG)
	_body.transform = Transform3D(base, Vector3(position.x, -position.y, 96.0 if mood == Mood.CLING else 62.0) - base * Vector3(0, 10, 0))
	var fast := 26.0 if mood in [Mood.RUN, Mood.FLY, Mood.LEAP] else 15.0 if mood == Mood.CLING else 8.0
	for side in 2:
		var s := 1.0 if side == 0 else -1.0
		for i in 4:
			var beat := _time * fast + i * 2.1 + side * PI
			_bend("leg%d_%s" % [i, SIDES[side]], Basis.from_euler(Vector3(0, 0.35 * sin(beat), s * (0.30 * maxf(0.0, cos(beat)) + (0.5 if mood in [Mood.FLY, Mood.LEAP, Mood.DIZZY] else 0.0)))))
		var snap := absf(sin(_time * (19.0 if mood in [Mood.CROUCH, Mood.CLING] else 5.0) + side * 1.4))
		var up := 0.9 if mood in [Mood.CROUCH, Mood.LEAP] else 0.35 if mood == Mood.RUN else -0.5 if mood == Mood.CLING else 0.2
		_bend("claw_" + SIDES[side], Basis.from_euler(Vector3(0, -s * (0.25 + 0.3 * snap), s * (up + 0.25 * snap))))


func _bend(bone: String, turn: Basis) -> void:
	_frame.set_bone_pose(_bones[bone], Transform3D(turn, _rest[bone]))


func _draw() -> void:
	pass
