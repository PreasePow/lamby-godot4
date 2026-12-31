class_name DeepFrog
extends RailEnemy
## Mélységi béka: a barlang nagy termében tanyázó, csontsovány, dülledt szemű lény, félig béka, félig hal.
## Kétféle van: az egyik hatalmas karmokkal ront rá Lambyre, a másik a hátán hordott tegezből lándzsát húz elő és elhajítja.
## Nem csalnak: csak azt tudják, amit látnak. Sötétben, hínárban és szikla mögött szem elől tévesztik, a gyorsan körülöttük
## mozgót pedig késve követik, ezért mellécéloznak.
## A TODO_ értékek kipróbálható helyőrzők, nem balanszdöntések.

enum Kind { CLAW, SPEAR }
enum Mood { LURK, HUNT, SEARCH, WINDUP, STRIKE, DRAW, AIM, THROW, REST, FETCH, STAGGER, DOWN }

const LOOK := preload("res://shaders/deep_frog.gdshader")
const LINE := preload("res://shaders/deep_line.gdshader")
# A tools/szornyek/szobor.py szobrai: egybefüggő test, csontokhoz súlyozva.
const SHAPES: Array[ArrayMesh] = [preload("res://assets/world/melysegi_karmos.res"), preload("res://assets/world/melysegi_landzsas.res")]
# A tegez szája és iránya a testén.
# Ilyen magasan engedi el a lándzsát.
const RELEASE := Vector2(0, -16)
const CASE := Vector3(8, 45, 9)
const CASE_WAY := Vector3(0.767, 0.609, -0.09)

@export var TODO_swim := 150.0
@export var TODO_hunt := 215.0
@export var TODO_see := 780.0
# Ennyi foknyit tud egy másodperc alatt a célja felé fordulni.
@export var TODO_turn := 105.0
@export var TODO_lunge := 640.0
@export var TODO_throw := 980.0
@export var TODO_spears := 4

var kind := Kind.CLAW
var room: CaveRoom
var home := Vector2.ZERO
var mood := Mood.LURK
## Mennyire biztos benne, hol van Lamby (0..1), és milyen jól látja épp.
var sure := 0.0
var sight := 0.0
## Hol sejti Lambyt, és merre céloz.
var mark := Vector2.ZERO
var aim := 0.0

var _speed := Vector2.ZERO
var _drift := Vector2.ZERO
var _was := Vector2.ZERO
var _t := 0.0
var _cool := 1.0
var _goal := Vector2.ZERO
var _think := 0.0
var _struck := false
var _quiver := 4
var _kick := 0.0
var _facing := 1.0
var _turned := 0.0
var _tilt := 0.0
var _bite := 0.0
var _body := Node3D.new()
var _frame := Skeleton3D.new()
# A csontok ízületei nyugalmi helyzetben, a sorszámuk, és a végtagok vége most (a figurához képest).
var _rest := {}
var _bones := {}
var _ends := {}
var _pack := Node3D.new()
var _nod := 0.0
var _gaze := 0.0
var _curl := 0.0
# A farkának ízületenkénti hajlása (oldalra, föl-le): a tövénél kormányoz, a mozdulat onnan fut hátra.
var _swing := PackedVector2Array()
var _was_tilt := 0.0
var _was_turned := 0.0
var _in_hand: MeshInstance3D
var _stock: Array[MeshInstance3D] = []
var _look := skin()
var _rng := RandomNumberGenerator.new()


static func skin() -> ShaderMaterial:
	var look := ShaderMaterial.new()
	look.shader = LOOK
	var line := ShaderMaterial.new()
	line.shader = LINE
	line.set_shader_parameter("width", 0.9)
	look.next_pass = line
	return look


func _init() -> void:
	reach = 38.0
	TODO_hits_to_defeat = 5
	TODO_respawn_seconds = 40.0


func _ready() -> void:
	add_to_group("enemies")


## Felépíti a figurát (háttérszálon is mehet), és a helyére teszi.
func settle(which: Kind, where: Vector2, number: int) -> void:
	kind = which
	home = where
	_rng.seed = 400 + number
	_build()
	begin()


## Mindent elölről: a pályára visszatérve a helyén leselkedik.
func begin() -> void:
	position = home
	mood = Mood.LURK
	_t = 0.0
	_speed = Vector2.ZERO
	_hits = 0
	_quiver = TODO_spears
	sure = 0.0
	mark = home
	_goal = home
	_look.set_shader_parameter("gone", 0.0)
	_body.visible = true
	_pose(0.0)


func is_alive() -> bool:
	return mood != Mood.DOWN


func hit() -> void:
	if not is_alive():
		return
	_hits += 1
	_flash = 0.22
	# Aki megüti, azt biztosan észreveszi.
	sure = 1.0
	var player := room.player()
	if player != null:
		mark = player.global_position
		_speed = (position - mark).normalized() * 260.0
	_go(Mood.DOWN if _hits >= TODO_hits_to_defeat else Mood.STAGGER)


func _go(next: Mood) -> void:
	mood = next
	_t = 0.0
	_struck = false


func _draw() -> void:
	pass


func _physics_process(delta: float) -> void:
	_time += delta
	_t += delta
	_flash = maxf(0.0, _flash - delta)
	_cool = maxf(0.0, _cool - delta)
	var player := room.player()
	if player == null:
		return
	if mood == Mood.DOWN:
		_sink(delta, player.global_position)
		return
	_watch(player, delta)
	_act(player, delta)
	_move(delta)
	_pose(delta)


# Mit lát Lambyből. A sejtése lassan követi a valódi helyét: minél rosszabbul látja, annál lassabban.
func _watch(player: PlayerController, delta: float) -> void:
	var there := player.global_position
	var to := there - position
	var far := to.length()
	var moves := (there - _was) / delta if _was != Vector2.ZERO and there.distance_to(_was) < 80.0 else Vector2.ZERO
	_was = there
	_think -= delta
	if _think <= 0.0:
		_think = 0.12
		sight = 0.0
		if far < TODO_see and room.in_hall(there) and room.shape.clear(position, there):
			var tone := room.light_at(Vector3(there.x, -there.y, 0))
			var bright := smoothstep(0.24, 0.6, tone.g)
			sight = lerpf(0.42, 1.0, bright) * (1.0 - 0.88 * room.murk(there)) * (1.0 - 0.45 * smoothstep(320.0, TODO_see, far))
			# Milyen gyorsan kerüli meg: ezt a szeme nem győzi követni.
			var round_ := absf(to.cross(moves)) / maxf(far * far, 900.0)
			sight *= 1.0 - 0.7 * smoothstep(0.7, 2.6, round_)
	if sight > 0.14:
		sure = minf(1.0, sure + delta * sight * 1.7)
		var follow := lerpf(0.9, 5.5, sight * sight)
		mark = mark.lerp(there, 1.0 - exp(-follow * delta))
		_drift = _drift.lerp(moves, 1.0 - exp(-2.2 * delta))
	else:
		# Szem elől tévesztette: még arra keresi, amerre utoljára mozgott.
		sure = maxf(0.0, sure - delta * 0.22)
		mark += _drift * delta * 0.4
		_drift *= exp(-1.6 * delta)


func _act(player: PlayerController, delta: float) -> void:
	var to := mark - position
	var far := to.length()
	var turn := deg_to_rad(TODO_turn) * delta
	var want := to
	if mood == Mood.AIM:
		# Elé céloz annyival, amennyit a lándzsa repülni fog, de csak a saját, késve érkező becslése szerint.
		# A négyzetes fékezés miatt ennyi ideig ér oda a hegye.
		var flight := (exp(DeepSpear.DRAG_ALONG * maxf(0.0, far - 125.0)) - 1.0) / (DeepSpear.DRAG_ALONG * TODO_throw)
		want += _drift * flight * 0.75 - RELEASE
		# A süllyedését is beleszámítja, ezért kicsit fölé tart.
		want.y -= DeepSpear.WEIGHT * flight * flight * 0.7
	if mood in [Mood.HUNT, Mood.WINDUP, Mood.AIM, Mood.SEARCH, Mood.DRAW] and want.length() > 4.0:
		aim = rotate_toward(aim, want.angle(), turn * (1.0 if mood != Mood.HUNT else 2.2))
	match mood:
		Mood.LURK:
			if _t > 2.4 or position.distance_to(_goal) < 40.0:
				_t = 0.0
				_goal = home + Vector2(_rng.randf_range(-220, 220), _rng.randf_range(-130, 130))
			_steer(_goal, TODO_swim * 0.5, delta)
			if _speed.length() > 12.0:
				aim = rotate_toward(aim, _speed.angle(), turn)
			if sure > 0.55:
				_go(Mood.HUNT)
		Mood.HUNT:
			if sight <= 0.14 and sure < 0.75:
				_go(Mood.SEARCH)
			elif kind == Kind.CLAW:
				_steer(mark, TODO_hunt, delta)
				if far < 165.0 and _cool <= 0.0 and sight > 0.2:
					_go(Mood.WINDUP)
			else:
				_keep_away(to, far, delta)
				if _quiver <= 0:
					_go(Mood.FETCH)
				elif _cool <= 0.0 and sight > 0.22 and far > 120.0 and far < 720.0:
					_go(Mood.DRAW)
		Mood.SEARCH:
			# Odaúszik, ahol utoljára látta, és körbenéz.
			_steer(mark + Vector2.from_angle(_time * 1.3) * 90.0, TODO_swim, delta)
			if sight > 0.2 and sure > 0.6:
				_go(Mood.HUNT)
			elif sure <= 0.0:
				_go(Mood.LURK)
		Mood.WINDUP:
			_speed *= exp(-3.0 * delta)
			_speed -= Vector2.from_angle(aim) * 130.0 * delta
			if _t > 0.52:
				_go(Mood.STRIKE)
				_speed = Vector2.from_angle(aim) * TODO_lunge
		Mood.STRIKE:
			_speed *= exp(-2.4 * delta)
			var paw := position + Vector2.from_angle(aim) * 54.0
			if not _struck and paw.distance_to(player.global_position) < 50.0 and room.shape.clear(position, player.global_position):
				_struck = true
				player.strike(Vector2.from_angle(aim) * 380.0)
			if _t > 0.36:
				_cool = _rng.randf_range(0.9, 1.7)
				_go(Mood.REST)
		Mood.DRAW:
			_speed *= exp(-2.0 * delta)
			if _t > 0.62:
				_go(Mood.AIM)
		Mood.AIM:
			_speed *= exp(-2.6 * delta)
			if sight <= 0.14 and _t > 0.5 and sure < 0.6:
				# Nincs mire dobnia: visszateszi.
				_cool = 0.7
				_go(Mood.SEARCH)
			elif _t > 0.8:
				_go(Mood.THROW)
		Mood.THROW:
			_speed *= exp(-3.0 * delta)
			if not _struck and _t > 0.1:
				_struck = true
				_quiver -= 1
				var way := Vector2.from_angle(aim + _rng.randfn(0.0, lerpf(0.11, 0.012, sight)))
				room.throw_spear(position + way * 62.0 + RELEASE, way, TODO_throw)
				_speed -= way * 90.0
			if _t > 0.34:
				_cool = _rng.randf_range(1.0, 2.0)
				_go(Mood.REST)
		Mood.REST:
			_speed *= exp(-1.6 * delta)
			if _t > (0.75 if kind == Kind.CLAW else 0.45):
				_go(Mood.HUNT)
		Mood.FETCH:
			var spear := room.loose_spear(position)
			if spear != null:
				_steer(spear.position, TODO_hunt, delta)
				if position.distance_to(spear.position) < 76.0:
					spear.queue_free()
					_quiver += 1
					_t = 0.0
					if _quiver >= 2:
						_go(Mood.HUNT)
			elif _quiver > 0:
				_go(Mood.HUNT)
			if _t > 9.0:
				# Nem fér hozzá egyikhez sem: a tartalékából pótolja.
				_quiver = maxi(_quiver, 1)
				_go(Mood.HUNT)
		Mood.STAGGER:
			_speed *= exp(-2.2 * delta)
			if _t > 0.42:
				_go(Mood.HUNT)


# A lándzsás távol tartja magát, és lassan kering.
func _keep_away(to: Vector2, far: float, delta: float) -> void:
	var out := -to.normalized()
	var place := mark + out.rotated(0.45 * _facing) * 430.0
	_steer(place, TODO_hunt if far < 260.0 else TODO_swim, delta)


# Békatempó: a lábával lök egyet, aztán siklik.
func _steer(to: Vector2, pace: float, delta: float) -> void:
	var way := to - position
	var want := way.normalized() * pace * smoothstep(10.0, 90.0, way.length())
	# Sziklát kerülve megy: ha a fal útban van, mellé húz.
	var ahead := position + way.normalized() * 95.0
	if room.shape.at(ahead) < 46.0:
		var free := room.shape.away(ahead)
		var side := way.normalized().orthogonal()
		want = (want * 0.5 + free * pace * 0.7 + side * signf(side.dot(free) + 0.01) * pace * 0.6).limit_length(pace)
	_kick += delta * lerpf(1.4, 4.6, clampf(pace / 215.0, 0.0, 1.0))
	var push := 0.5 + 1.1 * pow(maxf(0.0, sin(_kick)), 2.0)
	_speed = _speed.lerp(want * push, 1.0 - exp(-3.2 * delta))


func _move(delta: float) -> void:
	for other in room.frogs:
		if other != self and other.is_alive():
			var gap := position - other.position
			if gap.length() < 120.0:
				_speed += gap.normalized() * (120.0 - gap.length()) * 6.0 * delta
	var next := position + _speed * delta
	if not room.in_hall(next):
		next.x = position.x
		_speed.x *= 0.5
	var far := room.shape.at(next)
	if far < 54.0:
		var out := room.shape.away(next)
		next += out * (54.0 - far)
		_speed -= out * minf(0.0, _speed.dot(out))
	position = next


# Legyőzve elernyed, lesüllyed és elnyeli a sötét; később, ha Lamby messze jár, visszatér.
func _sink(delta: float, player: Vector2) -> void:
	_speed = _speed.lerp(Vector2(0, 46), 1.0 - exp(-1.8 * delta))
	if room.shape.at(position + Vector2(0, 26)) > 10.0:
		position += _speed * delta
	_look.set_shader_parameter("gone", smoothstep(1.2, 3.2, _t))
	_body.visible = _t < 3.4
	_pose(delta)
	if _t > TODO_respawn_seconds and home.distance_to(player) > 640.0:
		begin()


# ------------------------------------------------------------------ mozdulatok

static func _smooth(from: float, to: float, x: float) -> float:
	return smoothstep(from, to, x)


func _pose(delta: float) -> void:
	var soft := 1.0 - exp(-9.0 * delta) if delta > 0.0 else 1.0
	var way := Vector2.from_angle(aim)
	if absf(way.x) > 0.2:
		_facing = signf(way.x)
	_turned = move_toward(_turned, 0.0 if _facing > 0.0 else 1.0, delta * 4.5 if delta > 0.0 else 1.0)
	# Föl-le dőlés a maga irányában.
	var lean := clampf(-asin(clampf(way.y, -1.0, 1.0)), -0.95, 0.95) * (0.8 if mood != Mood.LURK else 0.4)
	if mood == Mood.DOWN:
		lean = 1.2 * _smooth(0.0, 1.6, _t)
	_tilt = lerpf(_tilt, lean, soft)
	var yaw := lerpf(-0.5, -PI + 0.5, smoothstep(0.0, 1.0, _turned))
	_body.transform = Transform3D(Basis(Vector3.BACK, _tilt * lerpf(1.0, -1.0, _turned)) * Basis(Vector3.UP, yaw), Vector3(position.x, -position.y + sin(_time * 1.7) * 4.0, -14.0))
	var light := room.light_at(_body.position)
	_look.set_shader_parameter("light", Vector3(light.r, light.g, light.b))
	_look.set_shader_parameter("flash", _flash / 0.22 * 0.8)

	# Szája: vicsorog, támadáskor kitátja.
	var gape := 0.12 + 0.05 * sin(_time * 2.2)
	match mood:
		Mood.WINDUP: gape = lerpf(0.2, 0.85, _smooth(0.0, 0.4, _t))
		Mood.STRIKE: gape = lerpf(0.95, 0.05, _smooth(0.12, 0.26, _t))
		Mood.THROW, Mood.STAGGER: gape = 0.7
		Mood.AIM, Mood.HUNT: gape = 0.3 + 0.08 * sin(_time * 5.0)
		Mood.DOWN: gape = 0.5
	_bite = lerpf(_bite, gape, minf(1.0, soft * 2.0))
	_nod = lerpf(_nod, _bite * 0.3 - _tilt * 0.3, soft)
	_gaze = lerpf(_gaze, 0.45 * sin(_time * 1.1) if mood in [Mood.LURK, Mood.SEARCH] else 0.0, soft)
	# A gerince lélegzik és hullámzik; ütésnél összehúzódik, aztán kivágódik.
	var arch := 0.05 * sin(_time * 1.9) + 0.07 * sin(_kick)
	if mood == Mood.WINDUP:
		arch += 0.3 * _smooth(0.0, 0.4, _t)
	elif mood == Mood.STRIKE:
		arch -= 0.32 * _smooth(0.0, 0.16, _t) * (1.0 - _smooth(0.22, 0.36, _t))
	elif mood == Mood.AIM:
		arch += 0.16
	elif mood == Mood.THROW:
		arch -= 0.26 * _smooth(0.0, 0.12, _t)
	var waist := _turn("waist", Transform3D.IDENTITY, Basis(Vector3.BACK, arch * 0.4))
	var chest := _turn("chest", waist, Basis(Vector3.BACK, arch * 0.6))
	var neck := _turn("neck", chest, Basis(Vector3.BACK, _nod * 0.5) * Basis(Vector3.UP, _gaze * 0.4))
	var head := _turn("head", neck, Basis(Vector3.UP, _gaze * 0.6) * Basis(Vector3.BACK, _nod * 0.5))
	# A szobor szája félig nyitva van: innen csukódik vagy tátul tovább.
	_turn("jaw", head, Basis(Vector3.BACK, 0.24 - _bite * 0.9))
	var hips := _turn("pelvis", Transform3D.IDENTITY, Basis(Vector3.BACK, -arch * 0.4))
	_tail(hips, delta)
	_pack.transform = chest

	# Lábak: behúzza, rúg, siklik.
	var beat := fposmod(_kick, TAU)
	var out := _smooth(0.0, 1.1, beat) * (1.0 - _smooth(3.0, 5.9, beat))
	if mood == Mood.STRIKE:
		out = 1.0
	elif mood in [Mood.WINDUP, Mood.AIM]:
		out = 0.12
	elif mood == Mood.DOWN:
		out = 0.7
	for side: float in [-1.0, 1.0]:
		var who := "n" if side > 0.0 else "f"
		var foot := Vector3(lerpf(-46, -100, out), lerpf(-46, -20, out) + 4.0 * side, side * (12 + 22.0 * sin(PI * out)))
		_limb(["thigh_" + who, "shin_" + who, "foot_" + who], hips, foot, Vector3(0.7, -0.5, side * 0.8), Vector3(-1, lerpf(-0.9, -0.05, out), 0), soft)
		var ankle := _frame.get_bone_global_pose(_bones["foot_" + who])
		_turn("toes_" + who, ankle * Transform3D(Basis.IDENTITY, -_rest["foot_" + who]), Basis(Vector3.BACK, lerpf(-0.5, 0.35, out) * (1.0 - 0.6 * sin(PI * out))))

	_arms(chest, soft)
	for i in _stock.size():
		_stock[i].visible = i < _quiver - (1 if _in_hand.visible else 0)


# A farka hajtja és kormányozza: úszás közben hullámzik, kanyarban ellenkező irányba csap, célzáskor lassan egyensúlyoz,
# ütés előtt fölcsavarja, ütéskor kivágja. Minden íze az előtte lévőt követi, egy kis késéssel.
func _tail(hips: Transform3D, delta: float) -> void:
	if _swing.is_empty():
		_swing.resize(8)
	var pace := clampf(_speed.length() / 215.0, 0.0, 1.0)
	var step := maxf(delta, 0.0001)
	var steer := Vector2(clampf((_turned - _was_turned) / step * 0.11, -0.5, 0.5), clampf((_tilt - _was_tilt) / step * 0.2, -0.34, 0.34))
	_was_turned = _turned
	_was_tilt = _tilt
	var beat := _time * lerpf(1.7, 5.4, pace)
	var goal := steer + Vector2(lerpf(0.13, 0.2, pace) * sin(beat), lerpf(0.09, 0.13, pace) * sin(beat * 0.5 + 0.8) - 0.05 * (1.0 - pace))
	var sharp := 11.0
	match mood:
		Mood.WINDUP:
			goal = Vector2(0.1, -0.34 * _smooth(0.0, 0.4, _t))
		Mood.STRIKE:
			goal = Vector2(0.0, 0.2 * (1.0 - _smooth(0.1, 0.36, _t)))
			sharp = 24.0
		Mood.THROW:
			goal = Vector2(0.12, 0.22)
			sharp = 22.0
		Mood.AIM:
			goal = Vector2(0.17 * sin(_time * 1.6), -0.1 + 0.06 * sin(_time * 2.3))
		Mood.DOWN:
			goal = Vector2(0.04, 0.05)
			sharp = 2.0
	var base := hips
	for i in 8:
		var before := goal if i == 0 else _swing[i - 1]
		_swing[i] = _swing[i].lerp(before, 1.0 - exp(-sharp * delta)) if delta > 0.0 else goal
		# A vége vékonyabb és hajlékonyabb.
		var give := lerpf(0.8, 1.5, i / 7.0)
		base = _turn("tail" if i == 0 else "tail%d" % i, base, Basis(Vector3.UP, _swing[i].x * give) * Basis(Vector3.BACK, _swing[i].y * give))


# Egy csontot az ízülete körül elfordít, a szülője (base) mozgásával együtt; visszaadja, hová viszi, ami rajta van.
func _turn(bone: String, base: Transform3D, turn: Basis) -> Transform3D:
	var joint: Vector3 = _rest[bone]
	var moved := base * Transform3D(turn, joint - turn * joint)
	_set_bone(bone, moved)
	return moved


func _set_bone(bone: String, moved: Transform3D) -> void:
	var which: int = _bones[bone]
	_frame.set_bone_pose_position(which, moved * (_rest[bone] as Vector3))
	_frame.set_bone_pose_rotation(which, moved.basis.get_rotation_quaternion())


func _arms(chest: Transform3D, soft: float) -> void:
	var sway := 5.0 * sin(_time * 1.9)
	# Alaphelyzet: behajlítva, maga előtt lógatja.
	var near := Vector3(44, -14 + sway, 20)
	var far := Vector3(40, -18 - sway, -20)
	var near_way := Vector3(0.8, -0.55, 0)
	var far_way := Vector3(0.8, -0.6, 0)
	var quick := soft
	_in_hand.visible = false
	if kind == Kind.CLAW:
		if mood == Mood.HUNT:
			near = Vector3(48, 2 + sway * 2.0, 22)
			far = Vector3(44, -8 - sway * 2.0, -22)
			near_way = Vector3(1, -0.1, 0)
			far_way = Vector3(1, -0.2, 0)
		elif mood == Mood.WINDUP:
			var p := _smooth(0.0, 0.42, _t)
			near = near.lerp(Vector3(-6, 50, 26), p)
			far = far.lerp(Vector3(6, 46, -26), p)
			near_way = Vector3(0.25, 1, 0)
			far_way = near_way
			quick = minf(1.0, soft * 1.6)
		elif mood == Mood.STRIKE:
			var p := _smooth(0.0, 0.16, _t)
			near = Vector3(-6, 50, 26).lerp(Vector3(56, 10, 12), p).lerp(Vector3(34, -40, 6), _smooth(0.14, 0.3, _t))
			far = Vector3(6, 46, -26).lerp(Vector3(58, 4, -10), p).lerp(Vector3(40, -36, -6), _smooth(0.17, 0.33, _t))
			near_way = Vector3(0.25, 1, 0).lerp(Vector3(1, -0.4, 0), p).lerp(Vector3(-0.1, -1, 0), _smooth(0.14, 0.3, _t))
			far_way = near_way
			quick = 1.0
	elif mood == Mood.DRAW:
		# Hátranyúl a tegezhez, és előhúzza.
		var p := _smooth(0.0, 0.28, _t)
		var q := _smooth(0.3, 0.6, _t)
		near = near.lerp(Vector3(-14, 36, 6), p).lerp(Vector3(-6, 30, 22), q)
		near_way = Vector3(-0.3, 1, 0)
		_in_hand.visible = _t > 0.28
		quick = minf(1.0, soft * 1.8)
	elif mood == Mood.AIM:
		var p := _smooth(0.0, 0.5, _t)
		near = Vector3(-6, 30, 22).lerp(Vector3(-16, 26, 22), p)
		near_way = Vector3(0.2, 1, 0)
		# A másik kezével Lambyre mutat.
		far = Vector3(60, 8, -14)
		far_way = Vector3(1, 0.1, 0)
		_in_hand.visible = true
	elif mood == Mood.THROW:
		var p := _smooth(0.0, 0.12, _t)
		near = Vector3(-16, 26, 22).lerp(Vector3(62, 18, 12), p).lerp(Vector3(44, -22, 8), _smooth(0.14, 0.3, _t))
		near_way = Vector3(1, 0.2, 0)
		_in_hand.visible = _t < 0.1
		quick = 1.0
	if mood in [Mood.STAGGER, Mood.DOWN]:
		near = Vector3(20, 44, 26)
		far = Vector3(8, 40, -26)
		near_way = Vector3(0.2, 1, 0)
		far_way = near_way
	# Ujjak: lendítéskor szétnyílik, csapáskor és a lándzsán összezárul.
	var curl := 0.12 * sin(_time * 2.1)
	if mood == Mood.WINDUP:
		curl = -0.4
	elif mood == Mood.STRIKE:
		curl = lerpf(-0.4, 0.6, _smooth(0.08, 0.26, _t))
	_curl = lerpf(_curl, curl, minf(1.0, soft * 2.0))
	for side: float in [1.0, -1.0]:
		var who := "n" if side > 0.0 else "f"
		var shoulder: Vector3 = _rest["upper_" + who]
		# A mozdulatok rövidebb karra vannak megadva: a vállához mérve nyújtja meg őket.
		var to := shoulder + ((near if side > 0.0 else far) - Vector3(15, 6, 14 * side)) * 1.3
		_limb(["upper_" + who, "fore_" + who, "hand_" + who], chest, to, Vector3(-0.5, -0.8, 0.5 * side), near_way if side > 0.0 else far_way, quick)
		var palm := _frame.get_bone_global_pose(_bones["hand_" + who])
		var axis := (_rest["hand_" + who] - _rest["fore_" + who] as Vector3).normalized().cross(Vector3(0.45, 0.75, 0.5 * side)).normalized()
		var grip := _curl if side < 0.0 or not _in_hand.visible else 1.15
		_turn("grip_" + who, palm * Transform3D(Basis.IDENTITY, -_rest["hand_" + who]), Basis(axis, -grip))
	if _in_hand.visible:
		# A lándzsa a célra mutat; elővételkor még fölfelé áll.
		var up := 1.0 - _smooth(0.42, 0.62, _t) if mood == Mood.DRAW else 0.0
		var hold := _frame.get_bone_global_pose(_bones["grip_n"])
		_in_hand.transform = Transform3D(Basis(Vector3.UP, 0.12) * Basis(Vector3.BACK, 1.9 * up), hold.origin + hold.basis * Vector3(4, -4, 0))


# Két csontból álló végtag: a könyök (térd) a bend irányába hajlik, a vége a toward irányba néz.
# A szobor nyugalmi tartásához képest fordítja el a csontokat, így a bőre velük nyúlik.
func _limb(names: Array, base: Transform3D, to: Vector3, bend: Vector3, toward: Vector3, soft: float) -> void:
	var a: Vector3 = _rest[names[0]]
	var m: Vector3 = _rest[names[1]]
	var e: Vector3 = _rest[names[2]]
	var last: Transform3D = _ends.get(names[2], Transform3D(Basis.IDENTITY, to))
	var root := base * a
	var way := last.origin.lerp(to, soft) - root
	var one := a.distance_to(m)
	var two := m.distance_to(e)
	var far := clampf(way.length(), absf(one - two) + 8.0, one + two - 0.8)
	way = way.normalized()
	var end := root + way * far
	var along := (one * one - two * two + far * far) / (2.0 * far)
	var out := (bend - way * bend.dot(way)).normalized()
	var knee := root + way * along + out * sqrt(maxf(0.0, one * one - along * along))
	var rest_out := (m - a) - (e - a).normalized() * (m - a).dot((e - a).normalized())
	var upper := _axes(knee - root, out) * _axes(m - a, rest_out).inverse()
	var fore := _axes(end - knee, out) * _axes(e - m, rest_out).inverse()
	_set_bone(names[0], Transform3D(upper, root - upper * a))
	_set_bone(names[1], Transform3D(fore, knee - fore * m))
	# A kéz (láb) merre néz; a tenyere a mozdulat felé fordul.
	var rest_way := e - m
	if (names[2] as String).begins_with("foot"):
		rest_way = _rest[(names[2] as String).replace("foot", "toes")] - e
	var side := signf(e.z)
	var want := _axes(toward, Vector3(-toward.y, toward.x, 0.5 * side)) * _axes(rest_way, Vector3(-rest_way.y, rest_way.x, 0.5 * side)).inverse()
	var turn := Basis(last.basis.get_rotation_quaternion().slerp(want.get_rotation_quaternion(), soft))
	_ends[names[2]] = Transform3D(turn, end)
	_set_bone(names[2], Transform3D(turn, end - turn * e))


static func _axes(way: Vector3, near: Vector3) -> Basis:
	var x := way.normalized()
	var y := (near - x * near.dot(x)).normalized()
	return Basis(x, y, x.cross(y))


# ------------------------------------------------------------------ a figura

func _build() -> void:
	room.stage_of(self).add_child(_body)
	var shape := SHAPES[kind]
	_rest = shape.get_meta("joints")
	for bone: String in _rest:
		_bones[bone] = _frame.add_bone(bone)
		_frame.set_bone_rest(_bones[bone], Transform3D(Basis.IDENTITY, _rest[bone]))
	_frame.reset_bone_poses()
	_body.add_child(_frame)
	var hide := MeshInstance3D.new()
	hide.mesh = shape
	hide.material_override = _look
	hide.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	# Széttárt karral és rúgó lábbal is a képen maradjon.
	hide.custom_aabb = AABB(Vector3(-270, -210, -120), Vector3(410, 420, 240))
	_frame.add_child(hide)
	hide.skeleton = NodePath("..")
	_body.add_child(_pack)
	if kind == Kind.SPEAR:
		for i in TODO_spears:
			var one := _spear_node(_pack)
			var off := Vector3((i % 2) * 5 - 2.5, 0, (i / 2) * 5 - 2.5)
			one.transform = Transform3D(_axes(CASE_WAY, Vector3.UP).rotated(Vector3.BACK, (i - 1.5) * 0.05).scaled(Vector3.ONE * 0.8), CASE + CASE_WAY * (2.0 + (i % 3) * 5.0) + off)
			_stock.append(one)
	_in_hand = _spear_node(_body)
	_in_hand.visible = false


func _spear_node(parent: Node3D) -> MeshInstance3D:
	var node := MeshInstance3D.new()
	node.mesh = DeepSpear.shaft()
	node.material_override = _look
	node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	parent.add_child(node)
	return node
