class_name DeepFrog
extends RailEnemy
## Mélységi béka: a barlang nagy termében tanyázó, csontsovány, dülledt szemű lény, félig béka, félig hal.
## Kétféleképp harcolnak (Kind): az egyik hatalmas karmokkal és a fogaival ront rá Lambyre, a másik a hátán hordott tegezből lándzsát húz elő és elhajítja.
## Nem csalnak: csak azt tudják, amit látnak. Sötétben, hínárban és szikla mögött szem elől tévesztik, a gyorsan körülöttük
## mozgót pedig késve követik, ezért mellécéloznak.
## A TODO_ értékek kipróbálható helyőrzők, nem balanszdöntések.

## Nehézség: 0 = könnyű, 1 = normál, 2 = nehéz, 3 = lehetetlen. A beállítások adják meg, menet közben is váltható.
static var level := 1

# A halála: megfeszül, rángatózik, összegömbölyödik, végül füstbe burkolózva eltűnik (mp).
const CRAMPED := 1.7
const CLENCHED := 2.8
const FADED := 3.75

enum Kind { CLAW, SPEAR }
## A fajtája csak a külseje: karmos, lándzsás, kövér varangy, nyúlánk angolna-béka, vén remete. A viselkedését a kind adja;
## a TOAD karmokkal támad, az EEL és a HERMIT tegezt hord.
enum Breed { CLAWED, QUIVERED, TOAD, EEL, HERMIT }
enum Mood { LURK, HUNT, SEARCH, WINDUP, STRIKE, DRAW, AIM, THROW, REST, FETCH, STAGGER, DOWN, COIL, BITE, PRY, WATCH }

const LOOK := preload("res://shaders/deep_frog.gdshader")
const SCALES := preload("res://assets/world/pikkely.png")
const LINE := preload("res://shaders/deep_line.gdshader")
# A tools/szornyek/szobor.py szobrai: egybefüggő test, csontokhoz súlyozva.
const SHAPES: Array[ArrayMesh] = [preload("res://assets/world/melysegi_karmos.res"), preload("res://assets/world/melysegi_landzsas.res"),
	preload("res://assets/world/melysegi_varangy.res"), preload("res://assets/world/melysegi_angolna.res"), preload("res://assets/world/melysegi_ven.res")]
# Ugyanezek ritkább hálóval a körvonalhoz (tools/szornyek/vonal.gd): abból csak a széle látszik.
const EDGES: Array[ArrayMesh] = [preload("res://assets/world/melysegi_karmos_vonal.res"), preload("res://assets/world/melysegi_landzsas_vonal.res"),
	preload("res://assets/world/melysegi_varangy_vonal.res"), preload("res://assets/world/melysegi_angolna_vonal.res"), preload("res://assets/world/melysegi_ven_vonal.res")]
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
@export var TODO_see := 900.0
# Ennyi foknyit tud egy másodperc alatt a célja felé fordulni.
@export var TODO_turn := 105.0
@export var TODO_lunge := 760.0
@export var TODO_throw := 980.0
@export var TODO_spears := 4

var kind := Kind.CLAW
## Melyik szobrot viseli (Breed), és mekkora a többihez képest; a settle() előtt kell megadni. -1: a kind alapfajtája, egyedi árnyalat nélkül.
var variant := -1
var size := 1.0
var room: CaveRoom
var home := Vector2.ZERO
## A területe bal és jobb széle: ezen kívül nem követ senkit.
var den := Vector2(1363, 3872)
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
# Haláltusa: mikor vált a görcs ereje, mekkora lesz és mekkora most, és mennyire gömbölyödött már össze.
var _next_jolt := 0.0
var _jolt := 0.0
var _shock := 0.0
var _balled := 0.0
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
# Mikor fújja ki legközelebb a levegőt.
var _breath := randf_range(0.3, 1.6)
# Pörgő támadás: ennyit fordul még a hossztengelye körül.
var _whirl := 0.0
var _whirls := false
var _glance := Vector2.ZERO
var _glance_wait := 0.0
var _pace := 0.0
var _beat := 0.0
var _fingers := {}
# A karmos támadásai sorban: csapás, harapás, dugóhúzó, harapás.
var _combo := 0
# Rágás: harapás után megrázza, amit elkapott.
var _chew := 0.0
# Nyalás: mennyi idő múlva jön a következő, és hol tart (0..1; 1 fölött nincs).
var _lick_wait := 8.0
var _lick := 2.0
var _eyes := {}
# Bepréselődés: melyik járat útján, hol tart rajta (képpont), és hányszor rontott már neki.
var _path: Array = []
var _deep := 0.0
var _rams := 0
var _hit_rock := false
# Feladta: a járatból kifelé hátrál.
var _backs_out := false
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
# A szobra eltérései az alaptól: hol a szája, hol a tegeze, mennyivel szélesebb a törzse. És milyen gyorsan él, amikor lebeg.
var _mouth := Transform3D.IDENTITY
var _case := CASE
var _girth := 0.0
var _tempo := 1.0
# Melyik csont hol van most a szoborhoz képest.
var _moved := {}
var _in_hand: MeshInstance3D
var _stock: Array[MeshInstance3D] = []
var _look := skin()
var _line: Material
var _rng := RandomNumberGenerator.new()


# A nehézséghez tartozó érték; a nehéz félúton van a normál és a lehetetlen között.
static func _by(easy: float, normal: float, impossible: float) -> float:
	return [easy, normal, lerpf(normal, impossible, 0.5), impossible][level]


## Ennyi találatot bír ki.
static func life() -> int:
	return [6, 10, 13, 16][level]


static func skin() -> ShaderMaterial:
	var look := ShaderMaterial.new()
	look.shader = LOOK
	look.set_shader_parameter("scales", SCALES)
	var line := ShaderMaterial.new()
	line.shader = LINE
	line.set_shader_parameter("width", 0.9)
	look.next_pass = line
	return look


func _init() -> void:
	reach = 38.0
	TODO_respawn_seconds = 40.0


func _ready() -> void:
	add_to_group("enemies")


## Felépíti a figurát (háttérszálon is mehet), és a helyére teszi.
func settle(which: Kind, where: Vector2, number: int) -> void:
	kind = which
	home = where
	_rng.seed = 400 + number
	_build()
	_own_traits(number)
	begin()


# Apró egyedi eltérések: a bőre árnyalata, a lebegése és a lélegzése üteme. Külön véletlenből, hogy a viselkedését ne érintse.
func _own_traits(number: int) -> void:
	if variant < 0:
		return
	var own := RandomNumberGenerator.new()
	own.seed = 77 + number
	_look.set_shader_parameter("tint", Vector3(own.randf_range(0.93, 1.07), own.randf_range(0.95, 1.05), own.randf_range(0.93, 1.07)))
	_tempo = own.randf_range(0.82, 1.2)


## Mindent elölről: a pályára visszatérve a helyén leselkedik.
func begin() -> void:
	position = home
	mood = Mood.LURK
	_t = 0.0
	_speed = Vector2.ZERO
	_hits = 0
	_balled = 0.0
	_quiver = TODO_spears
	sure = 0.0
	mark = home
	_goal = home
	_look.set_shader_parameter("gone", 0.0)
	_body.visible = true
	_body.scale = Vector3.ONE * size
	aim = 0.0 if _rng.randf() < 0.5 else PI
	_whirl = 0.0
	_spine.clear()
	_lick_wait = _rng.randf_range(5.0, 16.0)
	_lick = 2.0
	_chew = 0.0
	_pose(0.0)


func is_alive() -> bool:
	return mood != Mood.DOWN


## Igaz, ha a haláltusája is véget ért.
func is_over() -> bool:
	return mood == Mood.DOWN and _t >= FADED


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
	if _hits >= life():
		_go(Mood.DOWN)
	elif level == 0 or kind == Kind.SPEAR or _hits % [1, 2, 2, 3][level] == 0:
		_go(Mood.STAGGER)
	else:
		# A karmost egy ütés nem állítja meg: azonnal visszatámad.
		_cool = 0.0


## Egy robbanás vízfala kifelé tolja; a pace a perem sebessége.
func shove(at: Vector2, wide: float, pace: float) -> void:
	if wide <= 1.0:
		return
	var gap := position - at
	if gap.length() > wide + 46.0:
		return
	var out := gap.normalized() if gap.length() > 1.0 else Vector2.UP
	if pace > 0.0:
		_speed = _speed.lerp(out * minf(pace, 900.0) * 0.55, 0.5)
		if is_alive() and pace > 260.0 and mood != Mood.STAGGER:
			for i in _whip.size():
				_whip[i] += 7.0 * (1.0 if i % 3 else -1.6)
			_go(Mood.STAGGER)


## A teremből nekiront a szűk járatnak: a path az útja befelé.
func pry(path: Array) -> void:
	_path = path
	_deep = -1.0
	_rams = 0
	_backs_out = false
	_go(Mood.PRY)


func _go(next: Mood) -> void:
	mood = next
	_t = 0.0
	_struck = false
	if next == Mood.DOWN:
		_next_jolt = 0.0
		_shock = 0.0
		_balled = 0.0


func _draw() -> void:
	pass


func _physics_process(delta: float) -> void:
	_time += delta
	# Nehezebb fokozaton a támadásai (és a mozdulataik) gyorsabban peregnek.
	_t += delta * (_by(0.82, 1.0, 1.7) if mood in [Mood.WINDUP, Mood.STRIKE, Mood.COIL, Mood.BITE, Mood.DRAW, Mood.AIM, Mood.THROW] else (_by(0.8, 1.15, 3.2) if mood == Mood.REST else 1.0))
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
	_breathe(player, delta)


# Ugyanúgy szállnak a buborékok a szája elől, mint Lambynek; üldözés közben sűrűbben.
func _breathe(player: PlayerController, delta: float) -> void:
	_breath -= delta * (1.8 if sure > 0.6 else 1.0)
	if _breath > 0.0:
		return
	_breath = randf_range(0.5, 2.2) / _tempo
	if position.distance_to(player.global_position) < 1100.0:
		var nose := position + Vector2.from_angle(aim) * 62.0 + Vector2(0, -12)
		get_tree().call_group("water_fx", "breathe", nose, 1.15)


# Mit lát Lambyből. A sejtése lassan követi a valódi helyét: minél rosszabbul látja, annál lassabban.
func _watch(player: PlayerController, delta: float) -> void:
	var there := player.global_position
	var to := there - position
	var far := to.length()
	var moves := (there - _was) / delta if _was != Vector2.ZERO and there.distance_to(_was) < 80.0 else Vector2.ZERO
	_was = there
	_think -= delta
	if _think <= 0.0:
		_think = _by(0.16, 0.12, 0.04)
		sight = 0.0
		if far < TODO_see and room.in_den(self, there) and room.shape.clear(position, there):
			var tone := room.light_at(Vector3(there.x, -there.y, 0))
			var bright := smoothstep(0.05, 0.32, tone.g)
			sight = lerpf(0.42, 1.0, bright) * (1.0 - 0.88 * room.murk(there)) * (1.0 - 0.45 * smoothstep(320.0, TODO_see, far))
			# Milyen gyorsan kerüli meg: ezt a szeme nem győzi követni.
			var round_ := absf(to.cross(moves)) / maxf(far * far, 900.0)
			sight *= 1.0 - _by(0.85, 0.7, 0.42) * smoothstep(0.7, 2.6, round_)
	if sight > 0.14:
		sure = minf(1.0, sure + delta * sight * _by(1.3, 1.9, 4.5))
		var follow := lerpf(0.9, 5.5, sight * sight) * _by(0.7, 1.0, 2.1)
		mark = mark.lerp(there, 1.0 - exp(-follow * delta))
		_drift = _drift.lerp(moves, 1.0 - exp(-_by(1.6, 2.2, 5.0) * delta))
	else:
		# Szem elől tévesztette: még arra keresi, amerre utoljára mozgott.
		sure = maxf(0.0, sure - delta * 0.22)
		mark += _drift * delta * 0.4
		_drift *= exp(-1.6 * delta)


func _act(player: PlayerController, delta: float) -> void:
	var to := mark - position
	var far := to.length()
	var turn := deg_to_rad(TODO_turn) * _by(0.8, 1.0, 2.0) * delta
	var want := to
	if mood == Mood.AIM:
		# Elé céloz annyival, amennyit a lándzsa repülni fog, de csak a saját, késve érkező becslése szerint.
		# A négyzetes fékezés miatt ennyi ideig ér oda a hegye.
		var flight := (exp(DeepSpear.DRAG_ALONG * maxf(0.0, far - 125.0)) - 1.0) / (DeepSpear.DRAG_ALONG * TODO_throw)
		want += _drift * flight * _by(0.55, 0.75, 0.92) - RELEASE
		# A süllyedését is beleszámítja, ezért kicsit fölé tart.
		want.y -= DeepSpear.WEIGHT * flight * flight * 0.7
	elif mood in [Mood.WINDUP, Mood.COIL]:
		# Minél nehezebb a fokozat, annál jobban elé vág annak, aki kerülgeti.
		want += _drift * _by(0.0, 0.11, 0.24)
	if mood in [Mood.HUNT, Mood.WINDUP, Mood.AIM, Mood.SEARCH, Mood.DRAW, Mood.COIL] and want.length() > 4.0:
		aim = rotate_toward(aim, want.angle(), turn * (1.0 if mood != Mood.HUNT else 2.2))
	match mood:
		Mood.COIL:
			_speed *= exp(-4.0 * delta)
			_speed -= Vector2.from_angle(aim) * 190.0 * delta
			if _t > 0.36:
				_go(Mood.BITE)
				_speed = Vector2.from_angle(aim) * TODO_lunge * _by(0.85, 1.0, 1.4) * 0.92
		Mood.BITE:
			_speed *= exp(-3.4 * delta)
			var teeth := position + Vector2.from_angle(aim) * 66.0
			if not _struck and _t < 0.24 and teeth.distance_to(player.global_position) < 42.0 and room.shape.clear(position, player.global_position):
				_struck = true
				# Megrázza, aztán eldobja.
				if player.strike(Vector2.from_angle(aim + 0.9 * _orbit) * 330.0):
					_chew = 0.55
			if _t > 0.3:
				_cool = _hunger()
				_go(Mood.REST)
		Mood.PRY:
			_force(player, delta)
		Mood.WATCH:
			_look_on(player, delta)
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
				# Egyszerre csak egyikük támad, a többi addig kerülgeti. A hínárba nem megy utána: a széléről leselkedik.
				var hidden := room.out_of_weeds(mark)
				var ready := _cool <= 0.0 and room.may_attack(self) and hidden.length() < 0.55
				var goal := mark if ready else mark - to.normalized().rotated(-0.9 * _orbit) * _by(235.0, 185.0, 150.0)
				if hidden.length() >= 0.3:
					goal = mark + hidden.normalized() * 210.0 + Vector2(60.0 * sin(_time * 0.9), 0)
				_steer(goal, TODO_hunt if hidden.length() < 0.3 else TODO_swim, delta)
				var bites := _combo % 2 == 1
				if ready and sight > 0.2 and far < (165.0 if bites else 185.0):
					_whirls = _combo % 4 == 2
					_combo += 1
					_go(Mood.COIL if bites else Mood.WINDUP)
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
				_speed = Vector2.from_angle(aim) * TODO_lunge * _by(0.85, 1.0, 1.4)
		Mood.STRIKE:
			_speed *= exp(-2.4 * delta)
			var paw := position + Vector2.from_angle(aim) * 54.0
			if not _struck and paw.distance_to(player.global_position) < 50.0 and room.shape.clear(position, player.global_position):
				_struck = true
				player.strike(Vector2.from_angle(aim) * 380.0)
			if _t > 0.36:
				_cool = _hunger()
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
				var way := Vector2.from_angle(aim + _rng.randfn(0.0, lerpf(0.11, 0.012, sight) * _by(1.7, 1.0, 0.8)))
				room.throw_spear(position + way * 62.0 + RELEASE, way, TODO_throw)
				_speed -= way * 90.0
			if _t > 0.34:
				_cool = _rng.randf_range(1.0, 2.0) * _by(1.4, 1.0, 0.35)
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


# Mennyit vár a karmos két támadás között: mindig éhes, ha pedig épp beleharapott valakibe, azonnal csap is.
func _hunger() -> float:
	if _struck:
		return 0.05
	return _rng.randf_range(0.35, 0.9) * _by(2.2, 1.0, 0.18)


# Hol jár a járat útján, away képpontra a kezdetétől.
func _on_path(away: float) -> Vector2:
	var left := away
	for i in _path.size() - 1:
		var long: float = (_path[i] as Vector2).distance_to(_path[i + 1])
		if left <= long or i == _path.size() - 2:
			return (_path[i] as Vector2) + ((_path[i + 1] - _path[i]) as Vector2) / long * left
		left -= long
	return _path[-1]


# Bepréselődik a szűk járatba: nekifut, beszorul, vergődve kapálózik beljebb, kihátrál, és újra nekiront.
func _force(player: PlayerController, delta: float) -> void:
	if _deep < 0.0:
		_steer(_path[0], TODO_hunt * 1.25, delta)
		if position.distance_to(_path[0]) < 80.0 or _t > 3.5:
			_deep = 0.0
			_t = 0.0
		return
	if _backs_out:
		# Morogva, szaggatottan tolat ki, közben még odakap egyet-egyet.
		_deep = maxf(0.0, _deep - (150.0 + 130.0 * sin(_t * 9.0)) * delta)
		var from := position
		position = position.lerp(_on_path(_deep), 1.0 - exp(-14.0 * delta))
		_speed = (position - from) / maxf(delta, 0.001)
		mark = player.global_position
		aim = rotate_toward(aim, (_on_path(_deep + 60.0) - _on_path(_deep)).angle(), 5.0 * delta)
		if _deep <= 0.0:
			room.gave_up(self)
		return
	# Meddig fér be: ahol a járat már szűkebb a vállánál.
	var most := 20.0
	while most < 420.0 and room.shape.at(_on_path(most)) > 47.0:
		most += 10.0
	const BEAT := 1.5
	var t := fposmod(_t, BEAT)
	if t < delta * 1.5 and _t > 0.5:
		_rams += 1
		_hit_rock = false
		if _rams >= 4:
			# Feladja: dühösen kihátrál.
			_backs_out = true
			_hit_rock = false
			_t = 0.0
			return
	var reach := most * (0.78 + 0.075 * _rams)
	var goal: float
	if t < 0.34:
		goal = lerpf(_deep, maxf(0.0, most * 0.32), 0.2)
	elif t < 0.5:
		goal = lerpf(most * 0.32, reach, pow((t - 0.34) / 0.16, 1.6))
	else:
		# Beszorulva apránként vonaglik előre, közben vissza-visszacsúszik.
		var p := (t - 0.5) / (BEAT - 0.5)
		goal = reach + 24.0 * p + 7.0 * sin(_t * 31.0) - 9.0 * absf(sin(_t * 7.0))
		if not _hit_rock:
			_hit_rock = true
			room.slam(_on_path(reach + 34.0), 6.5 + _rams)
			for i in _whip.size():
				_whip[i] += 5.0 * (1.0 if i % 2 else -1.0)
	_deep = goal
	var before := position
	position = position.lerp(_on_path(_deep), 1.0 - exp(-26.0 * delta))
	_speed = ((position - before) / maxf(delta, 0.001)).limit_length(500.0)
	var tangent := (_on_path(_deep + 26.0) - _on_path(_deep)).angle()
	aim = rotate_toward(aim, tangent, 9.0 * delta)
	sure = 1.0
	mark = player.global_position
	# Amit a karmaival elér, azt eléri.
	var paw := position + Vector2.from_angle(aim) * 82.0
	if t > 0.42 and paw.distance_to(player.global_position) < 48.0:
		player.strike(Vector2.from_angle(aim) * 300.0)


# Figyeli, sikerül-e a másiknak: félkörben lebeg, közelebb-közelebb araszol, a döndülésekre hátrahőköl.
func _look_on(player: PlayerController, delta: float) -> void:
	mark = player.global_position
	sure = maxf(sure, 0.6)
	var place := room.watch_place(self)
	_steer(place, TODO_swim * 1.1, delta)
	var one: DeepFrog = room.pryer
	var at := one.position if one != null and one != self else mark
	aim = rotate_toward(aim, (at - position).angle(), 3.4 * delta)
	if room.slammed > 0.0:
		_speed -= Vector2.from_angle(aim) * 520.0 * delta
	elif position.distance_to(place) < 60.0:
		_speed *= exp(-2.4 * delta)


# A lándzsás távol tartja magát, és köröz.
func _keep_away(to: Vector2, far: float, delta: float) -> void:
	var out := -to.normalized()
	_steer(mark + out.rotated(0.75 * _orbit) * 400.0, TODO_hunt if far < 270.0 else TODO_swim * 1.15, delta)


# Arra kanyarodik, amerre menni akar: mindig előre úszik, ezért ívben fordul, és közben enyhén kígyózik.
func _steer(to: Vector2, pace: float, delta: float) -> void:
	pace *= _by(0.82, 1.0, 1.45)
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
	# A hínárost kikerüli, és a társainak is helyet hagy.
	want += room.out_of_weeds(position + (_speed.normalized() if now_moving() else want) * 90.0) * 1.5
	for other in room.frogs:
		if other != self and other.is_alive():
			var gap := position - other.position
			if gap.length() < 260.0:
				want += gap.normalized() * (1.0 - gap.length() / 260.0) * 1.1
	want = want.normalized().rotated(0.2 * sin(_beat * 0.5))
	var now := _speed.length()
	var turn := lerpf(7.5, 4.4, clampf(now / 260.0, 0.0, 1.0)) * _by(0.85, 1.0, 1.7) * delta
	var course := rotate_toward(_speed.angle() if now > 14.0 else _heading.x, want.angle(), turn)
	# Kanyarban lassít, egyenesben ráver; minden farokcsapás lök rajta egyet.
	var straight := 0.45 + 0.55 * maxf(0.0, Vector2.from_angle(course).dot(want))
	var push := 0.86 + 0.28 * absf(sin(_beat))
	var goal := pace * straight * push * smoothstep(6.0, 80.0, way.length())
	now = lerpf(now, goal, 1.0 - exp(-(3.4 if goal > now else 2.0) * _by(0.9, 1.0, 2.2) * delta))
	_speed = Vector2.from_angle(course) * now


func now_moving() -> bool:
	return _speed.length() > 30.0


func _move(delta: float) -> void:
	if mood == Mood.PRY and _deep >= 0.0:
		return
	# Ahonnan kiszorult a víz, ott ő is esik.
	if room.water.hollow(position):
		_speed.y += 620.0 * delta
	for other in room.frogs:
		if other != self and other.is_alive():
			# Mindnek megvan a maga tere: se a testéhez, se a farkához nem ér hozzá a másik.
			for k: int in [0, 3, 6, 9]:
				if k >= other._spine.size():
					break
				var room_ := 165.0 if k == 0 else 118.0
				var gap := position - other._spine[k]
				if gap.length() < room_:
					var press := 1.0 - gap.length() / room_
					_speed += gap.normalized() * press * (1500.0 if mood != Mood.STRIKE else 700.0) * delta
	# Nem úszik bele Lambybe: ütés közben elsuhan mellette, máskor karnyújtásnyira marad.
	var player := room.player()
	if player != null and not mood in [Mood.STRIKE, Mood.DOWN, Mood.BITE]:
		var gap := position - player.global_position
		if gap.length() < 105.0:
			_speed += gap.normalized() * (105.0 - gap.length()) * 22.0 * delta
	var next := position + _speed * delta
	# Ha mégis egymásba sodródnának, szétcsúsznak; a járatban vergődőnek a többi enged utat.
	for other in room.frogs:
		if other != self and other.is_alive():
			var gap := next - other.position
			if gap.length() < 132.0:
				var out := gap.normalized() if gap.length() > 1.0 else Vector2.from_angle(home.x)
				next += out * (132.0 - gap.length()) * (1.0 - exp(-(16.0 if other.mood != Mood.PRY else 34.0) * delta))
				# Egymás felé nem úsznak tovább.
				_speed -= out * minf(0.0, _speed.dot(out)) * (1.0 - exp(-22.0 * delta))
	if not room.in_den(self, next) and (next.x - position.x) * (position.x - (den.x + den.y) * 0.5) > 0.0:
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
	_speed = _speed.lerp(Vector2(0, 12), 1.0 - exp(-9.0 * delta))
	_convulse(delta)
	if room.shape.at(position + Vector2(0, 26)) > 10.0:
		position += _speed * delta
	_look.set_shader_parameter("gone", 0.4 * smoothstep(CLENCHED + 0.1, FADED - 0.3, _t) + 0.6 * smoothstep(FADED - 0.25, FADED, _t))
	if _body.visible and _t >= FADED:
		_body.visible = false
		room.check_cleared.call_deferred()
	_pose(delta)
	# A gombóc alig zsugorodik; mire eltűnik, már eltakarja a füst.
	var left := 1.0 - 0.2 * _smooth(CLENCHED, FADED, _t)
	var middle := Vector2.ZERO
	for one in _spine:
		middle += (one - position) / _spine.size()
	if _t - delta < FADED - 0.3 and _t >= FADED - 0.3:
		room.cloud(position + middle)
	_body.scale = Vector3.ONE * size * left
	_body.position += Vector3(middle.x, -middle.y, 0.0) * size * (1.0 - left)
	if _t > TODO_respawn_seconds and home.distance_to(player) > 800.0 and room.chest == null:
		begin()


# Görcs: egy helyben megfeszül, és sűrűn, aprón remeg, mintha áram rázná. Az ereje szabálytalanul hullámzik, néha egy
# pillanatra elakad; közben az izmai lassan összehúzzák, végül gombócba szorítják, és a remegés elhal benne.
func _convulse(delta: float) -> void:
	if _t >= _next_jolt:
		_next_jolt = _t + _rng.randf_range(0.07, 0.24)
		_jolt = _rng.randf_range(0.65, 1.25) if _rng.randf() > 0.2 else 0.12
	var strong := smoothstep(0.0, 0.08, _t) * lerpf(1.0, 0.3, smoothstep(CRAMPED, CLENCHED, _t)) * (1.0 - smoothstep(CLENCHED - 0.1, CLENCHED + 0.5, _t))
	_shock = lerpf(_shock, _jolt * strong, 1.0 - exp(-32.0 * delta))
	_balled = 0.3 * _smooth(0.15, CRAMPED, _t) + 0.7 * _smooth(CRAMPED, CLENCHED, _t)
	if _rng.randf() < _shock * delta * 5.0:
		room.puff(position + Vector2.from_angle(_heading.x) * 50.0, 1)


# A remegés pillanatnyi kilengése; minden testrésze (k) kicsit máskor rándul.
func _quake(k: float) -> float:
	return _shock * (0.7 * sin(_time * TAU * 13.0 + k * 1.7) + 0.45 * sin(_time * TAU * 8.3 + k * 2.9))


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
	_beat += step * (20.0 if mood == Mood.PRY and _hit_rock else lerpf(2.4, 11.5, minf(1.0, _pace)))
	_bend_spine(step)
	_place_bones(step)
	_arms(step)
	_legs(step)
	var light := room.light_at(Vector3(position.x, -position.y, -14.0))
	_look.set_shader_parameter("light", Vector3(light.r, light.g, light.b))
	_look.set_shader_parameter("flash", _flash / 0.22 * 0.8)
	for i in _stock.size():
		_stock[i].visible = i < _quiver - (1 if _in_hand.visible else 0)


# A fal távolsága és iránya a teste mértékében (az óriás ezt a maga méretéhez igazítja).
func _wall(p: Vector2) -> float:
	return room.shape.at(p)


func _off_wall(p: Vector2) -> Vector2:
	return room.shape.away(p)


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
		Mood.WINDUP, Mood.STRIKE, Mood.AIM, Mood.THROW, Mood.DRAW, Mood.COIL, Mood.BITE:
			return aim
		Mood.PRY:
			# Beszorulva jobbra-balra rángatja magát.
			return aim + (0.3 * sin(_time * 19.0) + 0.14 * sin(_time * 33.0) if _hit_rock else 0.0) if _deep >= 0.0 else _speed.angle()
		Mood.STAGGER:
			return _heading.x
		Mood.DOWN:
			# Lassan átfordul, ahogy süllyed.
			return _heading.x
	return _speed.angle() if _speed.length() > (42.0 if mood != Mood.WATCH else 95.0) else _heading.x + angle_difference(_heading.x, aim) * (0.6 if mood != Mood.WATCH else 0.95)


func _bend_spine(delta: float) -> void:
	# A mellkasa kicsit túlfordul, aztán visszaáll; a feje előbb odanéz, mint ahogy a teste odaér.
	var quick := 2.6 if mood in [Mood.STRIKE, Mood.THROW, Mood.BITE] else 4.6 if mood == Mood.PRY else 1.5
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
	elif mood == Mood.COIL:
		long = lerpf(1.0, 0.86, _smooth(0.0, 0.3, _t))
	elif mood == Mood.BITE:
		long = lerpf(1.24, 1.0, _smooth(0.1, 0.3, _t))
	elif mood == Mood.PRY and _deep >= 0.0:
		long = 1.2 + 0.09 * sin(_time * 13.0) if _hit_rock else 0.92
	elif mood == Mood.THROW:
		long = 1.0 + 0.1 * sin(PI * minf(1.0, _t / 0.34))
	elif mood == Mood.DOWN:
		# Előbb ívbe feszül, aztán zsugorodnak az izmai.
		long = 1.0 - 0.2 * _balled
	_stretch = _spring(_stretch, long, 5.0, 0.5, delta) if delta > 0.0 else Vector2(1, 0)

	# Milyen gyors rugók az izmai (Hz).
	var muscle := 3.6
	match mood:
		Mood.WINDUP: muscle = 2.8
		Mood.STRIKE, Mood.THROW, Mood.BITE: muscle = 6.5
		Mood.PRY: muscle = 5.6
		Mood.STAGGER: muscle = 1.8
		Mood.DOWN: muscle = lerpf(4.4, 6.5, _balled)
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
		var wall := _wall(kept)
		if wall < 14.0 and _balled < 0.5:
			kept += _off_wall(kept) * (14.0 - wall) * minf(1.0, delta * 9.0)
		var along := (_spine[i - 1] - kept).angle()
		# Az izma rugóként húzza a helyére: hátrafelé egyre lustább, és kicsit túllendül.
		if delta > 0.0:
			var w := TAU * muscle * lerpf(1.2, 0.7, s)
			var goal := before + _muscle_bend(i, s, side)
			_whip[i] = (_whip[i] + angle_difference(along, goal) * w * w * delta) / (1.0 + 2.0 * 0.6 * w * delta + w * w * delta * delta)
			along += _whip[i] * delta
		# Egy íz csak ennyire hajolhat.
		var most := lerpf(0.42, 0.72, s) * (1.0 + 0.3 * _balled)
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
		Mood.PRY:
			# Az egész teste csapkod, a farka ostoroz.
			if _hit_rock:
				return (0.12 + 0.44 * s) * sin(_time * 17.0 - i * 0.85) + 0.12 * sin(_time * 29.0 + i)
			return wave
		Mood.COIL:
			return side * _smooth(0.0, 0.3, _t) * (0.3 if i < 4 else -0.34) + wave * 0.3
		Mood.BITE:
			return -side * 0.14 * (1.0 - _smooth(0.1, 0.3, _t)) + wave * 0.4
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
			return wave + side * (1.0 - minf(1.0, _pace * 2.5)) * (0.1 + 0.17 * sin(_time * 0.55 * _tempo + s * 2.6))
		Mood.STAGGER:
			return side * 0.3 * (1.0 - _t / 0.42)
		Mood.DOWN:
			# Hátrafeszülve megmerevedik, aztán a hasa felé csigába tekeredik; a farka a legszorosabb.
			return side * 0.13 * (1.0 - _balled) - side * _smooth(0.0, 1.0, _balled) * lerpf(0.46, 0.9, s)
	return wave


# A lánc ízeire ráülteti a szobor csontjait.
func _place_bones(delta: float) -> void:
	_body.position = Vector3(position.x, -position.y, -14.0)
	var line := _spine
	if mood == Mood.DOWN and _shock > 0.01:
		# A görcs a rugókat megkerülve, közvetlenül rázza a gerincét: ízenként csak pár fok.
		line = _spine.duplicate()
		var turned := 0.0
		for i in LINKS.size():
			turned += 0.075 * _quake(float(i))
			line[i + 1] = line[i] + (_spine[i + 1] - _spine[i]).rotated(turned)
	var count := LINKS.size()
	var thin := 1.0 / sqrt(_stretch.x)
	for i in count + 1:
		var ahead := line[maxi(0, i - 1)] if i > 0 else line[0] + Vector2.from_angle(_heading.x) * 20.0
		var behind := line[mini(count, i + 1)]
		var s := float(i) / count
		# Kicsit a néző felé fordul, a farka vége pedig oldalra is leng.
		var turn := lerpf(0.42, 0.04, minf(1.0, s * 2.2)) + 0.3 * s * sin(_beat * 0.5 - i * 0.45)
		var frame := _frame_at(ahead - behind, _rolls[i].x, turn)
		var spot := line[i] - position
		_hold(CHAIN[i], frame, Vector3(spot.x, -spot.y, 0.0), Vector3(_stretch.x, thin, thin))
	# A feje külön él: hirtelen odakapja, megáll, figyel.
	_glance_wait -= delta
	if _glance_wait <= 0.0:
		_glance_wait = _rng.randf_range(0.5, 1.7)
		_glance = Vector2(_rng.randf_range(-0.55, 0.55), _rng.randf_range(-0.5, 0.35)) if mood in [Mood.LURK, Mood.SEARCH] else Vector2(_rng.randf_range(-0.25, 0.25), 0) if mood == Mood.WATCH else Vector2.ZERO
	# A prédát nézi, akármerre úszik; azt, amelyik épp préselődik, a többi is nézi.
	var watched := (mark - position).angle() if not mood in [Mood.AIM, Mood.DRAW, Mood.THROW, Mood.WINDUP, Mood.STRIKE, Mood.COIL, Mood.BITE, Mood.PRY] else aim
	if mood == Mood.WATCH and room.pryer != null and fposmod(_time * 0.37 + home.x, 1.0) < 0.7:
		watched = (room.pryer.position - position).angle()
	var look := clampf(angle_difference(_heading.x, watched), -1.25, 1.25) if not mood in [Mood.LURK, Mood.DOWN, Mood.STAGGER] else 0.0
	if mood == Mood.COIL:
		# Hátrahúzza a fejét, mint a kígyó.
		look -= cos(_rolls[0].x) * 0.75 * _smooth(0.0, 0.28, _t)
	elif mood == Mood.PRY and _hit_rock:
		look += 0.42 * sin(_time * 27.0)
	if _chew > 0.0:
		_chew -= delta
		look += 0.62 * sin(_time * 38.0) * minf(1.0, _chew * 5.0)
	if mood in [Mood.LURK, Mood.SEARCH]:
		look += _glance.y
	elif mood == Mood.STAGGER:
		look = -cos(_rolls[0].x) * 0.8 * (1.0 - _t / 0.42)
	elif mood == Mood.DOWN:
		look = cos(_rolls[0].x) * (1.15 * _balled - 0.45 * (1.0 - _balled))
	elif mood == Mood.STRIKE:
		look += cos(_rolls[0].x) * 0.3 * sin(PI * minf(1.0, _t / 0.3))
	if delta > 0.0:
		_neck = _spring(_neck, look - 0.4 * minf(1.0, _pace) * 0.34 * cos(_beat + 0.9), 3.4 if not mood in [Mood.BITE, Mood.PRY] and _chew <= 0.0 else 9.0, 0.55, delta)
		_shake = _spring(_shake, _glance.x, 3.8, 0.55, delta)
	var chest: Transform3D = _moved["chest"]
	var throat := chest * (_rest["neck"] as Vector3)
	var nod := 0.13 * _quake(12.0) if mood == Mood.DOWN else 0.0
	var half := _frame_at(Vector2.from_angle(_heading.x + (_neck.x + nod) * 0.5), _rolls[0].x, 0.44 + _shake.x * 0.5)
	_set_moved("neck", Transform3D(half, throat - half * (_rest["neck"] as Vector3)))
	var full := _frame_at(Vector2.from_angle(_heading.x + _neck.x + nod), _rolls[0].x, 0.46 + _shake.x)
	var skull := (_moved["neck"] as Transform3D) * (_rest["head"] as Vector3)
	_set_moved("head", Transform3D(full, skull - full * (_rest["head"] as Vector3)))

	# Szája: liheg, támadáskor kitátja, aztán rácsattan.
	var gape := 0.12 + 0.07 * sin(_time * 2.2 * _tempo)
	match mood:
		Mood.COIL: gape = lerpf(0.2, 1.12, _smooth(0.02, 0.3, _t))
		Mood.BITE: gape = lerpf(1.15, -0.12, _smooth(0.1, 0.17, _t))
		Mood.PRY when _backs_out: gape = 0.55 + 0.4 * sin(_time * 8.0)
		Mood.PRY: gape = (0.95 if sin(_time * 15.0) > -0.1 else 0.0) if _hit_rock else 0.7
		Mood.WATCH: gape = 0.24 + 0.05 * sin(_time * 1.6)
		Mood.WINDUP: gape = lerpf(0.2, 0.95, _smooth(0.05, 0.4, _t))
		Mood.STRIKE: gape = lerpf(1.05, -0.02, _smooth(0.15, 0.22, _t))
		Mood.THROW, Mood.STAGGER: gape = 0.75
		Mood.HUNT: gape = 0.34 + 0.16 * sin(_beat * 0.5)
		Mood.AIM: gape = 0.3
		Mood.DOWN: gape = 0.6 * (1.0 - _balled) + 0.06
	if _chew > 0.0:
		gape = 0.16 + 0.16 * sin(_time * 30.0)
	if _lick < 1.0:
		gape = maxf(gape, 0.42 * sin(PI * _lick))
	_bite = _spring(_bite, gape, 5.5 if not mood in [Mood.BITE, Mood.PRY] else 11.0, 0.5, delta) if delta > 0.0 else Vector2(gape, 0)
	_turn("jaw", _moved["head"], Basis(Vector3.BACK, 0.24 - _bite.x * 0.9 - (0.16 * _quake(16.0) if mood == Mood.DOWN else 0.0)))
	# Fülszerű uszonyai: gyors úszáskor hátrasimulnak, fenyegetéskor szétnyílnak és rezegnek.
	var flare := lerpf(0.0, -0.55, minf(1.0, _pace)) + 0.09 * sin(_time * 3.1)
	if mood in [Mood.WINDUP, Mood.AIM, Mood.STAGGER, Mood.COIL, Mood.PRY] or (mood == Mood.WATCH and room.slammed > 0.0):
		flare = 0.5 + 0.06 * sin(_time * 46.0)
	_flare = _spring(_flare, flare, 4.0, 0.45, delta) if delta > 0.0 else Vector2(flare, 0)
	for one: float in [1.0, -1.0]:
		_turn("ear_n" if one > 0.0 else "ear_f", _moved["head"], Basis(Vector3.UP, one * _flare.x))
	_pack.transform = chest
	_look_at_prey(delta)
	_tongue(delta)


# A szemei külön forognak: a prédát követik, amennyire a szemgödrük engedi; leselkedve ide-oda ugranak.
func _look_at_prey(delta: float) -> void:
	var skull: Transform3D = _moved["head"]
	var at := mark
	if mood == Mood.WATCH and room.pryer != null and fposmod(_time * 0.37 + home.x, 1.0) < 0.7:
		at = room.pryer.position
	var prey := Vector3(at.x - position.x, position.y - at.y, 26.0)
	for one: float in [1.0, -1.0]:
		var bone := "eye_n" if one > 0.0 else "eye_f"
		var seat: Vector3 = _rest[bone]
		var front := Vector3(0.72, -0.02, 0.7 * one)
		var want := Quaternion.IDENTITY
		if mood in [Mood.LURK, Mood.DOWN]:
			want = Quaternion(Vector3.UP, _glance.x * 0.7) * Quaternion(Vector3.BACK, _glance.y * 0.6)
		else:
			var way := (skull.basis.orthonormalized().inverse() * (prey - skull * seat)).normalized()
			want = Quaternion(front.normalized(), way)
			var much := want.get_angle()
			if much > 0.46:
				want = Quaternion.IDENTITY.slerp(want, 0.46 / much)
		var now: Quaternion = _eyes.get(bone, Quaternion.IDENTITY)
		now = now.slerp(want, 1.0 - exp(-19.0 * delta)) if delta > 0.0 else want
		_eyes[bone] = now
		_turn(bone, skull, Basis(now))


# Nyelve: többnyire a szájában fekszik; ritkán kinyújtja, és végignyalja vele a szája szélét.
func _tongue(delta: float) -> void:
	_lick_wait -= delta
	if _lick >= 1.0 and _lick_wait <= 0.0 and mood in [Mood.LURK, Mood.HUNT, Mood.SEARCH, Mood.WATCH, Mood.REST]:
		_lick = 0.0
		_lick_wait = _rng.randf_range(11.0, 26.0)
	_lick = minf(2.0, _lick + delta / 1.5)
	var jaw: Transform3D = _moved["jaw"]
	var skull: Transform3D = _moved["head"]
	var out := sin(PI * clampf(_lick, 0.0, 1.0))
	out = pow(maxf(0.0, out), 0.6)
	# A felső ajak íve: a nyelv hegye az egyik szájzugtól a másikig csúszik rajta.
	var across := lerpf(1.0, -1.0, _smooth(0.16, 0.84, _lick)) * (1.0 if _combo % 2 == 0 else -1.0)
	var bow := across * 1.35
	var lip := Vector3(56.0 + 25.0 * cos(bow), 5.5, 23.5 * sin(bow))
	var away := Vector3(cos(bow), 0, sin(bow))
	var curve: Array[Vector3] = [Vector3(47, -8.6, 0), Vector3(62, -7.5, lip.z * 0.35), lip + away * 10.0 + Vector3(0, -6, 0), lip + away * 2.5 + Vector3(0, 5.5, 0)]
	var spots: Array[Vector3] = []
	for i in 5:
		var t: float = [0.0, 0.32, 0.6, 0.82, 1.0][i]
		var lies := jaw * (_mouth * Vector3(47.0 + 8.0 * i, -8.6 - 1.1 * i, 0))
		var u := 1.0 - t
		var licks := skull * (_mouth * (curve[0] * u * u * u + curve[1] * 3.0 * u * u * t + curve[2] * 3.0 * u * t * t + curve[3] * t * t * t))
		spots.append(lies.lerp(licks, out))
	for i in 4:
		var way := spots[i + 1] - spots[i]
		var up := skull.basis.orthonormalized() * (Vector3.UP.lerp(-away, out * i / 4.0))
		var turn := _axes(way, up) * _axes(Vector3(8, -1.1, 0), Vector3.UP).inverse()
		var base := turn * Basis.from_scale(Vector3(clampf(way.length() / (8.1 * _mouth.basis.x.x), 0.4, 2.6), 1.0, 1.0))
		var joint: Vector3 = _rest["tongue%d" % i]
		_set_moved("tongue%d" % i, Transform3D(base, spots[i] - base * joint))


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
			Mood.COIL:
				to = Vector3(26, 6, one * 36)
				way = Vector3(0.8, -0.2, one * 0.4)
				curl = Vector2(-0.4, 0.3)
			Mood.BITE:
				# Átkarolja, amibe beleharap.
				to = Vector3(76, -4 + 16 * one, one * 12)
				way = Vector3(1, -0.35, -one * 0.6)
				curl = Vector2(-0.3, 0.0).lerp(Vector2(0.7, 0.6), _smooth(0.1, 0.24, _t))
				speed = 8.0
			Mood.PRY:
				if _backs_out:
					# Hátrafelé tolja magát a falon.
					to = Vector3(62 + 14 * sin(_time * 9.0 + one), 26 * one + 6, one * 20)
					way = Vector3(0.9, 0.5 * one, 0)
					curl = Vector2(0.3, 0.2)
					speed = 5.0
				elif _deep >= 0.0:
					# Felváltva kaszál előre a járatba, és a falba kapaszkodva húzza magát.
					var claw := fposmod(_time * 3.1 + (0.0 if one > 0.0 else 0.5), 1.0)
					var pull := _smooth(0.0, 0.22, claw) - _smooth(0.3, 0.95, claw)
					to = Vector3(lerpf(22, 92, pull), lerpf(30, 4, pull) + 15.0 * sin(_time * 23.0 + one), one * lerpf(24, 9, pull))
					way = Vector3(1.0, lerpf(0.75, -0.55, _smooth(0.1, 0.5, claw)), 0)
					curl = Vector2(-0.45, -0.1).lerp(Vector2(0.75, 0.6), _smooth(0.2, 0.5, claw))
					speed = 9.0
			Mood.WATCH:
				# Összefont ujjakkal, izgatottan lebeg.
				to = Vector3(40 + 5 * sin(phase * 1.4), -8 + 6 * sin(_time * 2.6 + one), one * 13)
				way = Vector3(0.7, 0.45, -one * 0.5)
				curl = Vector2(0.45 + 0.3 * sin(_time * 5.0 + one * 1.4), 0.5 + 0.2 * sin(_time * 6.1))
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
				# Megfeszülve reszket, aztán a mellkasára húzza, ökölbe szorult ujjakkal.
				var fist := _smooth(0.0, 1.0, _balled)
				to = Vector3(34, 46, one * 44).lerp(Vector3(30, -14, one * 30), _smooth(0.2, 0.6, _t)).lerp(Vector3(24, -20, one * 13), fist)
				to += Vector3(9.0 * _quake(20.0 + one), 7.0 * _quake(24.0 + one), 3.0 * _quake(28.0)) * (1.0 - 0.5 * fist)
				way = Vector3(0.6, 0.8, one * 0.4).lerp(Vector3(-0.5, -0.7, -one * 0.3), maxf(fist, _smooth(0.3, 0.9, _t) * 0.6))
				curl = Vector2(-0.5, -0.3).lerp(Vector2(1.15, 1.2), maxf(fist, 0.55 * _smooth(0.3, 1.2, _t)))
				speed = 13.0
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
		to.z += one * _girth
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
			Mood.PRY:
				if _deep >= 0.0 and not _backs_out:
					# Vadul rúgja magát előre.
					var kick := sin(_time * 21.0 + (0.0 if one > 0.0 else PI))
					to = Vector3(-76 - 28 * kick, -28 + 14 * kick, one * 22)
					way = Vector3(-1, -0.4 + 0.6 * kick, 0)
					speed = 8.0
			Mood.COIL:
				to = to.lerp(Vector3(-44, -38, one * 30), _smooth(0.0, 0.3, _t))
			Mood.BITE:
				to = Vector3(-104, -10, one * 15)
				way = Vector3(-1, 0.05, 0)
				speed = 7.0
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
				# Kinyújtva reszket, aztán a hasa alá húzza.
				var fold := _smooth(0.0, 1.0, _balled)
				to = Vector3(-104, 4, one * 24).lerp(Vector3(-66, -40, one * 30), _smooth(0.2, 0.6, _t)).lerp(Vector3(-22, -30, one * 15), fold)
				to += Vector3(9.0 * _quake(32.0 + one), 7.0 * _quake(36.0 + one), 0) * (1.0 - 0.5 * fold)
				way = Vector3(-1, -0.2, 0).lerp(Vector3(0.7, -0.5, 0), fold)
				speed = 13.0
		to.z += one * _girth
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
	var breed := variant if variant >= 0 else int(kind)
	var shape := SHAPES[breed]
	_rest = shape.get_meta("joints")
	_mouth = shape.get_meta("mouth", Transform3D.IDENTITY)
	_case = CASE + (shape.get_meta("case", Vector3.ZERO) as Vector3)
	_girth = shape.get_meta("out", 0.0)
	for bone: String in _rest:
		_bones[bone] = _frame.add_bone(bone)
		_frame.set_bone_rest(_bones[bone], Transform3D(Basis.IDENTITY, _rest[bone]))
	_frame.reset_bone_poses()
	_body.add_child(_frame)
	_line = _look.next_pass
	_look.next_pass = null
	for part: Array in [[shape, _look], [EDGES[breed], _line]]:
		var hide := MeshInstance3D.new()
		hide.mesh = part[0]
		hide.material_override = part[1]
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
			one.transform = Transform3D(_axes(CASE_WAY, Vector3.UP).rotated(Vector3.BACK, (i - 1.5) * 0.05).scaled(Vector3.ONE * 0.8), _case + CASE_WAY * (2.0 + (i % 3) * 5.0) + off)
			_stock.append(one)
	_in_hand = _spear_node(_body)
	_in_hand.visible = false


func _spear_node(parent: Node3D) -> MeshInstance3D:
	var node := MeshInstance3D.new()
	node.mesh = DeepSpear.shaft()
	node.material_override = _look
	node.material_overlay = _line
	node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	parent.add_child(node)
	return node
