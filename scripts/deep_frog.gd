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
# A gerinc csontjai a mellkastól hátra, és a köztük lévő távolság.
const CHAIN: Array[String] = ["chest", "waist", "pelvis", "tail", "tail1", "tail2", "tail3", "tail4", "tail5", "tail6", "tail7"]
const LINKS: Array[float] = [24.0, 20.0, 9.0, 23.0, 23.0, 23.0, 23.0, 23.0, 23.0, 23.0]
# A tegez szája és iránya a testén.
# Ilyen magasan engedi el a lándzsát.
const RELEASE := Vector2(0, -16)
const CASE := Vector3(8, 45, 9)
const CASE_WAY := Vector3(0.767, 0.609, -0.09)

@export var TODO_swim := 150.0
@export var TODO_hunt := 265.0
@export var TODO_see := 780.0
# Ennyi foknyit tud egy másodperc alatt a célja felé fordulni.
@export var TODO_turn := 105.0
@export var TODO_lunge := 760.0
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
var _facing := 1.0
var _bite := Vector2.ZERO
# A gerinc ízei (a mellkasától a farka végéig) a pályán, a szögsebességük, és hogy mennyire csavarodott ott a teste.
var _spine := PackedVector2Array()
var _whip := PackedFloat32Array()
var _rolls := PackedVector2Array()
# Rugók (hely, sebesség): a test iránya, a nyak, a fej ingása, a nyúlás, a fülek.
var _heading := Vector2.ZERO
var _neck := Vector2.ZERO
var _shake := Vector2.ZERO
var _stretch := Vector2(1, 0)
var _flare := Vector2.ZERO
var _upside := 0.0
# Pörgő támadás: ennyit fordul még a hossztengelye körül.
var _whirl := 0.0
var _whirls := false
var _glance := Vector2.ZERO
var _glance_wait := 0.0
var _pace := 0.0
var _beat := 0.0
var _fingers := {}
# Merre kerüli Lambyt, és mikor vált oldalt.
var _orbit := 1.0
var _orbit_time := 0.0
var _body := Node3D.new()
var _frame := Skeleton3D.new()
# A csontok ízületei nyugalmi helyzetben, a sorszámuk, és a végtagok vége most (a figurához képest).
var _rest := {}
var _bones := {}
var _ends := {}
var _pack := Node3D.new()
# Melyik csont hol van most a szoborhoz képest.
var _moved := {}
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
	aim = 0.0 if _rng.randf() < 0.5 else PI
	_whirl = 0.0
	_spine.clear()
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
		# Az ütés végigostorozza a testét.
		for i in _whip.size():
			_whip[i] += 9.0 * (1.0 if i % 4 < 2 else -1.0)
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
				# Amíg szusszan, köröz körülötte, mint a cápa; aztán ráfordul.
				_steer(mark if _cool <= 0.0 else mark - to.normalized().rotated(-0.9 * _orbit) * 190.0, TODO_hunt, delta)
				if far < 185.0 and _cool <= 0.0 and sight > 0.2:
					_whirls = not _whirls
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
				# Minden második támadása dugóhúzó: a hossztengelye körül megpördülve vágódik ki.
				if _whirls:
					_whirl += TAU * (1.0 if _whirl <= 0.0 else -1.0)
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
			# A lendülete továbbviszi, és ívben visszakanyarodik.
			_steer(position + _speed.rotated(1.1 * _orbit) * 2.0, TODO_swim, delta)
			if _t > (0.6 if kind == Kind.CLAW else 0.4):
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


# A lándzsás távol tartja magát, és köröz.
func _keep_away(to: Vector2, far: float, delta: float) -> void:
	var out := -to.normalized()
	_steer(mark + out.rotated(0.75 * _orbit) * 400.0, TODO_hunt if far < 270.0 else TODO_swim * 1.15, delta)


# Arra kanyarodik, amerre menni akar: mindig előre úszik, ezért ívben fordul, és közben enyhén kígyózik.
func _steer(to: Vector2, pace: float, delta: float) -> void:
	var way := to - position
	var want := way.normalized()
	_orbit_time -= delta
	if _orbit_time <= 0.0:
		_orbit_time = _rng.randf_range(1.6, 3.4)
		_orbit = -_orbit
	# Sziklát kerülve megy: ha a fal útban van, mellé húz.
	var ahead := position + (_speed.normalized() if _speed.length() > 30.0 else want) * 120.0
	var wall := room.shape.at(ahead)
	if wall < 70.0:
		var free := room.shape.away(ahead)
		var side := want.orthogonal()
		want = (want + (free * 1.1 + side * signf(side.dot(free) + 0.01) * 0.5) * (1.0 - wall / 70.0)).normalized()
	want = want.rotated(0.2 * sin(_beat * 0.5))
	var now := _speed.length()
	var turn := lerpf(7.5, 4.4, clampf(now / 260.0, 0.0, 1.0)) * delta
	var course := rotate_toward(_speed.angle() if now > 14.0 else _heading.x, want.angle(), turn)
	# Kanyarban lassít, egyenesben ráver; minden farokcsapás lök rajta egyet.
	var straight := 0.45 + 0.55 * maxf(0.0, Vector2.from_angle(course).dot(want))
	var push := 0.86 + 0.28 * absf(sin(_beat))
	var goal := pace * straight * push * smoothstep(6.0, 80.0, way.length())
	now = lerpf(now, goal, 1.0 - exp(-(3.4 if goal > now else 2.0) * delta))
	_speed = Vector2.from_angle(course) * now


func _move(delta: float) -> void:
	for other in room.frogs:
		if other != self and other.is_alive():
			var gap := position - other.position
			if gap.length() < 120.0:
				_speed += gap.normalized() * (120.0 - gap.length()) * 6.0 * delta
	# Nem úszik bele Lambybe: ütés közben elsuhan mellette, máskor karnyújtásnyira marad.
	var player := room.player()
	if player != null and not mood in [Mood.STRIKE, Mood.DOWN]:
		var gap := position - player.global_position
		if gap.length() < 105.0:
			_speed += gap.normalized() * (105.0 - gap.length()) * 22.0 * delta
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
# A teste egyetlen hajlékony lánc: a mellkasa vezet, a csípője és a farka a vízben utána kanyarodik. Az izmai hátrafelé
# erősödő hullámot futtatnak végig rajta (így úsznak az angolnák és a gőték), a lendülete pedig túlviszi a mozdulatain.

static func _smooth(from: float, to: float, x: float) -> float:
	return smoothstep(from, to, x)


# Rugó: frequency (Hz) gyorsasággal ér a célhoz; 1-nél kisebb damping esetén túllendül. Visszaadja: hely, sebesség.
static func _spring(now: Vector2, goal: float, frequency: float, damping: float, delta: float) -> Vector2:
	var w := TAU * frequency
	var speed := (now.y + w * w * (goal - now.x) * delta) / (1.0 + 2.0 * damping * w * delta + w * w * delta * delta)
	return Vector2(now.x + speed * delta, speed)


func _pose(delta: float) -> void:
	if _spine.is_empty() or delta <= 0.0:
		_straighten()
	var step := maxf(delta, 0.0)
	_pace = lerpf(_pace, clampf(_speed.length() / 260.0, 0.0, 1.2), 1.0 - exp(-5.0 * step))
	# Az ütem a sebességével gyorsul, a kilengés alig nő: így gyorsítanak az angolnák is.
	_beat += step * lerpf(2.4, 11.5, minf(1.0, _pace))
	_bend_spine(step)
	_place_bones(step)
	_arms(step)
	_legs(step)
	var light := room.light_at(Vector3(position.x, -position.y, -14.0))
	_look.set_shader_parameter("light", Vector3(light.r, light.g, light.b))
	_look.set_shader_parameter("flash", _flash / 0.22 * 0.8)
	for i in _stock.size():
		_stock[i].visible = i < _quiver - (1 if _in_hand.visible else 0)


# Kezdőhelyzet: kinyújtózva, a mostani irányában.
func _straighten() -> void:
	_heading = Vector2(aim, 0.0)
	_neck = Vector2.ZERO
	var roll := 0.0 if cos(aim) >= 0.0 else PI
	_spine.resize(LINKS.size() + 1)
	_whip.resize(LINKS.size() + 1)
	_rolls.resize(LINKS.size() + 1)
	_spine[0] = position
	for i in LINKS.size():
		_spine[i + 1] = _spine[i] - Vector2.from_angle(aim) * LINKS[i]
	for i in _rolls.size():
		_whip[i] = 0.0
		_rolls[i] = Vector2(roll, 0.0)
	_ends.clear()


# Merre forduljon a teste: úszva arra, amerre halad, támadáskor a célra.
func _wanted_heading() -> float:
	match mood:
		Mood.WINDUP, Mood.STRIKE, Mood.AIM, Mood.THROW, Mood.DRAW:
			return aim
		Mood.STAGGER, Mood.DOWN:
			return _heading.x
	return _speed.angle() if _speed.length() > 42.0 else _heading.x + angle_difference(_heading.x, aim) * 0.6


func _bend_spine(delta: float) -> void:
	# A mellkasa kicsit túlfordul, aztán visszaáll; a feje előbb odanéz, mint ahogy a teste odaér.
	var quick := 2.6 if mood in [Mood.STRIKE, Mood.THROW] else 1.5
	var want := _heading.x + angle_difference(_heading.x, _wanted_heading())
	# Célzáskor és dobáskor hátrahajol, aztán előrecsap.
	var side := cos(_rolls[0].x)
	if mood == Mood.AIM:
		want -= side * 0.42 * _smooth(0.0, 0.5, _t)
	elif mood == Mood.THROW:
		want += side * lerpf(-0.42, 0.6, _smooth(0.0, 0.13, _t)) * (1.0 - _smooth(0.2, 0.34, _t))
	elif mood == Mood.WINDUP:
		want -= side * 0.38 * _smooth(0.0, 0.34, _t)
	if delta > 0.0:
		_heading = _spring(_heading, want, quick, 0.62, delta)
	# A test hossza: nekifeszülve összehúzódik, kivágódva megnyúlik.
	var long := 1.0
	if mood == Mood.WINDUP:
		long = lerpf(1.0, 0.84, _smooth(0.0, 0.36, _t))
	elif mood == Mood.STRIKE:
		long = lerpf(1.26, 1.0, _smooth(0.08, 0.36, _t))
	elif mood == Mood.THROW:
		long = 1.0 + 0.1 * sin(PI * minf(1.0, _t / 0.34))
	_stretch = _spring(_stretch, long, 5.0, 0.5, delta) if delta > 0.0 else Vector2(1, 0)

	# Milyen gyors rugók az izmai (Hz).
	var muscle := 3.6
	match mood:
		Mood.WINDUP: muscle = 2.8
		Mood.STRIKE, Mood.THROW: muscle = 6.5
		Mood.STAGGER: muscle = 1.8
		Mood.DOWN: muscle = 0.25
	_spine[0] = position
	# Hasra-hátra fordulás: a feje kezdi, és csavarodva fut végig a testén.
	var level := cos(_heading.x)
	if level > 0.18:
		_upside = 0.0
	elif level < -0.18:
		_upside = PI
	var twist := _upside + _whirl
	if delta > 0.0:
		_rolls[0] = _spring(_rolls[0], twist, 2.1 if mood != Mood.STRIKE else 6.0, 0.7, delta)
	var before := _heading.x
	var count := LINKS.size()
	for i in range(1, count + 1):
		var link := LINKS[i - 1] * _stretch.x
		var s := float(i) / count
		# A víz a helyén tartja, ezért az előtte lévő íz után kanyarodik.
		var kept := _spine[i]
		var wall := room.shape.at(kept)
		if wall < 14.0:
			kept += room.shape.away(kept) * (14.0 - wall) * minf(1.0, delta * 9.0)
		var along := (_spine[i - 1] - kept).angle()
		# Az izma rugóként húzza a helyére: hátrafelé egyre lustább, és kicsit túllendül.
		if delta > 0.0:
			var w := TAU * muscle * lerpf(1.2, 0.7, s)
			var goal := before + _muscle_bend(i, s, side)
			_whip[i] = (_whip[i] + angle_difference(along, goal) * w * w * delta) / (1.0 + 2.0 * 0.6 * w * delta + w * w * delta * delta)
			along += _whip[i] * delta
		# Egy íz csak ennyire hajolhat.
		var most := lerpf(0.42, 0.72, s)
		var bent := angle_difference(before, along)
		if absf(bent) > most:
			_whip[i] *= 0.6
		along = before + clampf(bent, -most, most)
		var now := _spine[i - 1] - Vector2.from_angle(along) * link
		if delta > 0.0:
			_rolls[i] = _spring(_rolls[i], _rolls[i - 1].x, 4.2, 0.75, delta)
		_spine[i] = now
		before = along


# Mennyire akarja behajlítani az izma a gerinc egy ízét. s: 0 = mellkas, 1 = farokvég; side: 1 = háttal fölfelé jobbra néz.
func _muscle_bend(i: int, s: float, side: float) -> float:
	var wave := lerpf(0.13, 0.34, minf(1.0, _pace)) * exp(1.35 * (s - 1.0)) * cos(_beat - i * 0.66)
	match mood:
		Mood.WINDUP:
			# S alakban összehúzza magát, mint egy rugó; a végén remeg a feszültségtől.
			var p := _smooth(0.0, 0.38, _t)
			return side * p * (0.36 if i < 4 else -0.52) + wave * (1.0 - p) + p * 0.02 * sin(_time * 70.0 + i)
		Mood.STRIKE:
			return -side * (0.2 if i < 4 else -0.1) * (1.0 - _smooth(0.12, 0.34, _t))
		Mood.DRAW, Mood.AIM:
			# Fölegyenesedik: a csípője és a farka alálóg, azzal egyensúlyoz.
			var p := _smooth(0.0, 0.5, _t) if mood == Mood.DRAW else 1.0
			return -side * p * (0.34 if i < 4 else -0.12) + wave * 0.8
		Mood.THROW:
			return side * lerpf(-0.34, 0.4, _smooth(0.02, 0.15, _t)) * (1.0 - s * 0.6)
		Mood.LURK:
			# Lustán összetekeredve lebeg.
			return wave + side * (1.0 - minf(1.0, _pace * 2.5)) * (0.1 + 0.17 * sin(_time * 0.55 + s * 2.6))
		Mood.STAGGER:
			return side * 0.3 * (1.0 - _t / 0.42)
	return wave


# A lánc ízeire ráülteti a szobor csontjait.
func _place_bones(delta: float) -> void:
	_body.position = Vector3(position.x, -position.y, -14.0)
	var count := LINKS.size()
	var thin := 1.0 / sqrt(_stretch.x)
	for i in count + 1:
		var ahead := _spine[maxi(0, i - 1)] if i > 0 else _spine[0] + Vector2.from_angle(_heading.x) * 20.0
		var behind := _spine[mini(count, i + 1)]
		var s := float(i) / count
		# Kicsit a néző felé fordul, a farka vége pedig oldalra is leng.
		var turn := lerpf(0.42, 0.04, minf(1.0, s * 2.2)) + 0.3 * s * sin(_beat * 0.5 - i * 0.45)
		var frame := _frame_at(ahead - behind, _rolls[i].x, turn)
		var spot := _spine[i] - position
		_hold(CHAIN[i], frame, Vector3(spot.x, -spot.y, 0.0), Vector3(_stretch.x, thin, thin))
	# A feje külön él: hirtelen odakapja, megáll, figyel.
	_glance_wait -= delta
	if _glance_wait <= 0.0:
		_glance_wait = _rng.randf_range(0.5, 1.7)
		_glance = Vector2(_rng.randf_range(-0.55, 0.55), _rng.randf_range(-0.5, 0.35)) if mood in [Mood.LURK, Mood.SEARCH] else Vector2.ZERO
	var look := clampf(angle_difference(_heading.x, aim), -1.0, 1.0) if not mood in [Mood.LURK, Mood.DOWN, Mood.STAGGER] else 0.0
	if mood in [Mood.LURK, Mood.SEARCH]:
		look += _glance.y
	elif mood == Mood.STAGGER:
		look = -cos(_rolls[0].x) * 0.8 * (1.0 - _t / 0.42)
	elif mood == Mood.STRIKE:
		look += cos(_rolls[0].x) * 0.3 * sin(PI * minf(1.0, _t / 0.3))
	if delta > 0.0:
		_neck = _spring(_neck, look - 0.4 * _pace * 0.34 * cos(_beat + 0.9), 3.4, 0.55, delta)
		_shake = _spring(_shake, _glance.x, 3.8, 0.55, delta)
	var chest: Transform3D = _moved["chest"]
	var throat := chest * (_rest["neck"] as Vector3)
	var half := _frame_at(Vector2.from_angle(_heading.x + _neck.x * 0.5), _rolls[0].x, 0.44 + _shake.x * 0.5)
	_set_moved("neck", Transform3D(half, throat - half * (_rest["neck"] as Vector3)))
	var full := _frame_at(Vector2.from_angle(_heading.x + _neck.x), _rolls[0].x, 0.46 + _shake.x)
	var skull := (_moved["neck"] as Transform3D) * (_rest["head"] as Vector3)
	_set_moved("head", Transform3D(full, skull - full * (_rest["head"] as Vector3)))

	# Szája: liheg, támadáskor kitátja, aztán rácsattan.
	var gape := 0.12 + 0.07 * sin(_time * 2.2)
	match mood:
		Mood.WINDUP: gape = lerpf(0.2, 0.95, _smooth(0.05, 0.4, _t))
		Mood.STRIKE: gape = lerpf(1.05, -0.02, _smooth(0.15, 0.22, _t))
		Mood.THROW, Mood.STAGGER: gape = 0.75
		Mood.HUNT: gape = 0.34 + 0.16 * sin(_beat * 0.5)
		Mood.AIM: gape = 0.3
		Mood.DOWN: gape = 0.5
	_bite = _spring(_bite, gape, 5.5, 0.5, delta) if delta > 0.0 else Vector2(gape, 0)
	_turn("jaw", _moved["head"], Basis(Vector3.BACK, 0.24 - _bite.x * 0.9))
	# Fülszerű uszonyai: gyors úszáskor hátrasimulnak, fenyegetéskor szétnyílnak és rezegnek.
	var flare := lerpf(0.0, -0.55, minf(1.0, _pace)) + 0.09 * sin(_time * 3.1)
	if mood in [Mood.WINDUP, Mood.AIM, Mood.STAGGER]:
		flare = 0.5 + 0.06 * sin(_time * 46.0)
	_flare = _spring(_flare, flare, 4.0, 0.45, delta) if delta > 0.0 else Vector2(flare, 0)
	for one: float in [1.0, -1.0]:
		_turn("ear_n" if one > 0.0 else "ear_f", _moved["head"], Basis(Vector3.UP, one * _flare.x))
	_pack.transform = chest


# A test állása egy ponton: merre fut (2D-s irány), mennyire csavarodott a tengelye körül, és mennyire fordul a néző felé.
static func _frame_at(way: Vector2, roll: float, turn: float) -> Basis:
	var d := Vector3(way.x, -way.y, 0.0).normalized()
	var up := Vector3(-d.y, d.x, 0.0) * cos(roll) + Vector3.BACK * sin(roll)
	d = (d + Vector3.BACK * turn).normalized()
	up = (up - d * up.dot(d)).normalized()
	return Basis(d, up, d.cross(up))


# Egy gerinccsont: a tengelyén lévő pontja a lánc egy ízére kerül.
func _hold(bone: String, frame: Basis, spot: Vector3, size: Vector3) -> void:
	var joint: Vector3 = _rest[bone]
	var base := frame * Basis.from_scale(size)
	_set_moved(bone, Transform3D(base, spot - base * Vector3(joint.x, 5.0, 0.0)))


# Egy csontot az ízülete körül elfordít, a szülője (base) mozgásával együtt.
func _turn(bone: String, base: Transform3D, turn: Basis) -> void:
	var joint: Vector3 = _rest[bone]
	_set_moved(bone, base * Transform3D(turn, joint - turn * joint))


func _set_moved(bone: String, moved: Transform3D) -> void:
	_moved[bone] = moved
	var which: int = _bones[bone]
	_frame.set_bone_pose(which, Transform3D(moved.basis, moved * (_rest[bone] as Vector3)))


# Karok. A helyek a mellkashoz képest értendők; a kezek rugón követik őket, ezért forduláskor lemaradnak és túllendülnek.
func _arms(delta: float) -> void:
	var chest: Transform3D = _moved["chest"]
	var hunting := mood == Mood.HUNT and kind == Kind.CLAW and position.distance_to(mark) < 330.0
	_in_hand.visible = false
	for one: float in [1.0, -1.0]:
		var who := "n" if one > 0.0 else "f"
		var phase := _beat * 0.5 + (0.0 if one > 0.0 else PI)
		# Lebegve evez a vízben: köröz a keze, tenyérrel tolja a vizet.
		var slow := Vector3(44 + 16 * cos(phase), -22 + 15 * sin(phase), one * (30 + 8 * sin(phase)))
		var slow_way := Vector3(0.7 + 0.5 * cos(phase - 0.7), -0.7 + 0.4 * sin(phase - 0.7), one * 0.25)
		# Gyorsan úszva a testéhez simítja, mint a gőte.
		var fast := Vector3(-36, -9 + 3 * sin(_beat + one), one * 25)
		var fast_way := Vector3(-1, -0.12, one * 0.1)
		var tuck := _smooth(0.42, 0.8, _pace) if not hunting else 0.0
		var to := slow.lerp(fast, tuck)
		var way := slow_way.lerp(fast_way, tuck)
		var curl := Vector2(0.15 + 0.2 * sin(phase + 1.0), 0.2 + 0.2 * sin(phase + 0.4)).lerp(Vector2(0.1, 0.05), tuck)
		var speed := 3.2
		if hunting:
			# Felváltva kap Lamby felé, mintha mászna a vízben.
			to = Vector3(58 + 26 * cos(phase), 4 + 26 * sin(phase), one * 24)
			way = Vector3(1.0, 0.5 * sin(phase - 0.9), 0.0)
			curl = Vector2(-0.25 + 0.6 * _smooth(-0.2, 0.9, sin(phase + 2.4)), 0.1)
			speed = 4.6
		match mood:
			Mood.WINDUP:
				# A nagy karját messze hátra-föl rántja, a másikkal egyensúlyoz.
				var p := _smooth(0.0, 0.4, _t)
				to = to.lerp(Vector3(-26, 66, one * 34) if one > 0.0 or _whirls else Vector3(34, 52, one * 40), p)
				way = Vector3(-0.35, 1, one * 0.2)
				curl = Vector2(-0.5, -0.3)
				speed = 3.4
			Mood.STRIKE:
				# Ívben csap: elöl-fönt a leggyorsabb, aztán a hasa alá húzza. A másik keze egy ütemmel később jön.
				var late := 0.0 if one > 0.0 else 0.07
				var a := lerpf(2.2, -1.75, _smooth(late, late + 0.2, _t))
				to = Vector3(17 + cos(a) * 72.0, 14 + sin(a) * 72.0, one * 16)
				way = Vector3(cos(a - 0.55), sin(a - 0.55), 0)
				curl = Vector2(-0.4, -0.2).lerp(Vector2(0.75, 0.7), _smooth(late + 0.1, late + 0.24, _t))
				speed = 9.0
			Mood.STAGGER:
				to = Vector3(12 + 16 * sin(_time * 21.0 + one), 48, one * 46)
				way = Vector3(-0.2, 1, one * 0.5)
				curl = Vector2(-0.4, 0.5)
			Mood.DOWN:
				# Elernyedve a teste fölött lebeg.
				to = Vector3(26, 34 + 8 * sin(_time * 0.9 + one), one * 34)
				way = Vector3(0.5, 0.8, 0)
				curl = Vector2(0.4, 0.5)
				speed = 0.7
		if kind == Kind.SPEAR and one > 0.0:
			match mood:
				Mood.DRAW:
					var p := _smooth(0.0, 0.26, _t)
					var q := _smooth(0.3, 0.6, _t)
					to = to.lerp(Vector3(6, 56, 14), p).lerp(Vector3(-22, 40, 34), q)
					way = Vector3(-0.35, 1, 0.1).lerp(Vector3(0.1, 1, 0.1), q)
					curl = Vector2(1.0, 0.9) if _t > 0.26 else Vector2(-0.3, 0.0)
					_in_hand.visible = _t > 0.3
					speed = 5.0
				Mood.AIM:
					# Vállból hátrahúzza, és a dobás előtt még egyet feszít rajta.
					to = Vector3(-30 - 9 * _smooth(0.55, 0.8, _t), 36, 36)
					way = Vector3(0.15, 1, 0.1)
					curl = Vector2(1.0, 0.9)
					_in_hand.visible = true
					speed = 4.0
				Mood.THROW:
					var a := lerpf(2.1, -1.1, _smooth(0.0, 0.2, _t))
					to = Vector3(17 + cos(a) * 68.0, 14 + sin(a) * 68.0, 20)
					way = Vector3(cos(a - 0.4), sin(a - 0.4), 0)
					curl = Vector2(1.0, 0.9).lerp(Vector2(-0.2, 0.0), _smooth(0.08, 0.13, _t))
					_in_hand.visible = _t < 0.1
					speed = 10.0
		elif kind == Kind.SPEAR and mood in [Mood.AIM, Mood.DRAW]:
			# A másik kezével Lambyre mutat.
			to = Vector3(76, 16, -20)
			way = Vector3(1, 0.1, 0)
			curl = Vector2(-0.1, 0.0)
		_limb(["upper_" + who, "fore_" + who, "hand_" + who], chest, to, Vector3(-0.6, -0.7, 0.6 * one), way, speed, delta)
		# Ujjak: két percben hajlanak, a hegye késve követi a tövét.
		var held: Vector4 = _fingers.get(who, Vector4.ZERO)
		var root := _spring(Vector2(held.x, held.y), curl.x, 5.5, 0.55, delta) if delta > 0.0 else Vector2(curl.x, 0)
		var tip := _spring(Vector2(held.z, held.w), curl.y, 4.2, 0.5, delta) if delta > 0.0 else Vector2(curl.y, 0)
		_fingers[who] = Vector4(root.x, root.y, tip.x, tip.y)
		var axis := (_rest["hand_" + who] - _rest["fore_" + who] as Vector3).normalized().cross(Vector3(0.45, 0.75, 0.5 * one)).normalized()
		_turn("grip_" + who, _moved["hand_" + who], Basis(axis, -root.x))
		_turn("tip_" + who, _moved["grip_" + who], Basis(axis, -tip.x))
	if _in_hand.visible:
		# A lándzsa a célra mutat; elővételkor még a tegez irányában áll.
		var up := 1.0 - _smooth(0.38, 0.62, _t) if mood == Mood.DRAW else 0.0
		var flat := Vector2.from_angle(aim)
		var drawn := chest.basis * CASE_WAY
		var line := Vector3(flat.x, -flat.y, 0.12).lerp(drawn, up).normalized()
		var hold: Vector3 = (_moved["grip_n"] as Transform3D) * (_rest["grip_n"] as Vector3)
		var palm: Vector3 = ((_moved["hand_n"] as Transform3D).basis * Vector3(3, -5, 0))
		_in_hand.transform = Transform3D(_axes(line, Vector3.UP if absf(line.y) < 0.9 else Vector3.RIGHT), hold + palm)


# Lábak: gyorsan úszva hátranyúlnak és a hullámmal lengnek; lebegve felváltva tapossák a vizet; nekirugaszkodáskor
# egyszerre behúzza, aztán kirúgja mindkettőt.
func _legs(delta: float) -> void:
	var hips: Transform3D = _moved["pelvis"]
	for one: float in [1.0, -1.0]:
		var who := "n" if one > 0.0 else "f"
		var phase := _beat * 0.55 + (0.0 if one > 0.0 else PI)
		var slow := Vector3(-66 + 19 * cos(phase), -42 + 12 * sin(phase), one * 28)
		var slow_way := Vector3(-0.7, -0.75 + 0.55 * sin(phase - 0.9), one * 0.2)
		var fast := Vector3(-103, -14 + 7 * sin(_beat - 1.6), one * (15 + 3 * sin(_beat)))
		var fast_way := Vector3(-1, 0.32 * sin(_beat - 2.5), 0)
		var tuck := _smooth(0.3, 0.75, _pace)
		var to := slow.lerp(fast, tuck)
		var way := slow_way.lerp(fast_way, tuck)
		var speed := 3.0
		match mood:
			Mood.WINDUP:
				var p := _smooth(0.0, 0.36, _t)
				to = to.lerp(Vector3(-40, -40, one * 31), p)
				way = Vector3(-0.8, -0.7, one * 0.2)
			Mood.STRIKE:
				to = Vector3(-106, -8, one * (13 + 18 * (1.0 - _smooth(0.05, 0.25, _t))))
				way = Vector3(-1, 0.1, 0)
				speed = 8.0
			Mood.THROW:
				to = Vector3(-84 - 16 * one, -28 * one - 18, one * 24)
				way = Vector3(-1, -0.2, 0)
				speed = 5.0
			Mood.STAGGER:
				to = Vector3(-50, -46, one * 36)
			Mood.DOWN:
				to = Vector3(-84, -30 + 6 * sin(_time + one), one * 26)
				way = Vector3(-0.8, -0.5, 0)
				speed = 0.7
		_limb(["thigh_" + who, "shin_" + who, "foot_" + who], hips, to, Vector3(0.6, -0.6, one * 0.8), way, speed, delta)
		# Az úszóhártyás ujjai a mozgás ellenében hajlanak.
		var end: Dictionary = _ends["foot_" + who]
		var push := clampf((hips.basis.inverse() * (end.speed as Vector3)).y * 0.0022, -0.6, 0.6)
		_turn("toes_" + who, _moved["foot_" + who], Basis(Vector3.BACK, push))


# Két csontból álló végtag: a könyök (térd) a bend irányába hajlik, a vége a toward irányba néz (mind a törzshöz képest).
# A vége a vízhez képest mozog rugón, ezért a teste mögött lemaradva, ívben követi.
func _limb(names: Array, base: Transform3D, to: Vector3, bend: Vector3, toward: Vector3, frequency: float, delta: float) -> void:
	var a: Vector3 = _rest[names[0]]
	var m: Vector3 = _rest[names[1]]
	var e: Vector3 = _rest[names[2]]
	var turned := base.basis.orthonormalized()
	var root := base * a
	var one := a.distance_to(m)
	var two := m.distance_to(e)
	# Hova szeretné: a váll körül, a törzzsel együtt fordulva.
	var goal := root + turned * (to - a)
	var last: Dictionary = _ends.get(names[2], {"at": goal, "speed": Vector3.ZERO, "turn": Quaternion.IDENTITY, "fresh": true, "body": position})
	var at: Vector3 = last.at
	var speed: Vector3 = last.speed
	if delta > 0.0 and not last.has("fresh"):
		# A test elmozdult: a kéz a vízben egy kicsit hátramarad.
		var gone: Vector2 = position - last.body
		at -= Vector3(gone.x, -gone.y, 0.0) * 0.35
		var w := TAU * frequency
		speed = (speed + (goal - at) * w * w * delta) / (1.0 + 2.0 * 0.62 * w * delta + w * w * delta * delta)
		at += speed * delta
	var way := at - root
	var far := clampf(way.length(), absf(one - two) + 9.0, one + two - 0.8)
	way = way.normalized()
	at = root + way * far
	var along := (one * one - two * two + far * far) / (2.0 * far)
	var hinge := turned * bend
	var out := (hinge - way * hinge.dot(way)).normalized()
	var knee := root + way * along + out * sqrt(maxf(0.0, one * one - along * along))
	var rest_out := (m - a) - (e - a).normalized() * (m - a).dot((e - a).normalized())
	var upper := _axes(knee - root, out) * _axes(m - a, rest_out).inverse()
	var fore := _axes(at - knee, out) * _axes(e - m, rest_out).inverse()
	_set_moved(names[0], Transform3D(upper, root - upper * a))
	_set_moved(names[1], Transform3D(fore, knee - fore * m))
	var foot := (names[2] as String).begins_with("foot")
	var rest_way: Vector3 = (_rest[(names[2] as String).replace("foot", "toes")] - e) if foot else e - m
	var one_side := signf(e.z)
	var want := (turned * _axes(toward, Vector3(-toward.y, toward.x, 0.5 * one_side)) * _axes(rest_way, Vector3(-rest_way.y, rest_way.x, 0.5 * one_side)).inverse()).get_rotation_quaternion()
	# A csukló az alkarnál is lustábban fordul.
	var turn: Quaternion = want if last.has("fresh") or delta <= 0.0 else (last.turn as Quaternion).slerp(want, 1.0 - exp(-frequency * 3.6 * delta))
	_ends[names[2]] = {"at": at, "speed": speed, "turn": turn, "body": position}
	var palm := Basis(turn)
	_set_moved(names[2], Transform3D(palm, at - palm * e))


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
	hide.custom_aabb = AABB(Vector3(-300, -300, -140), Vector3(600, 600, 280))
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
