class_name CrabGiant
extends RailEnemy
## A páncélos rákszörny, az óriási terem főnöke. Szembenéz velünk, és oldalazva jár; a hátán romokkal benőtt kőpáncél, a száján a templom kulcsa lóg.
## Erős, de balga: oldalazó rohamában nem néz a lába elé, ezért bele lehet csalni a durranógubókba, amik a hátára fordítják.
## A hínár és a slime-ok nem segítenek ellene: azok csak Lambyt bántják.
## Ahol megsebezhető, ott izzik:
##  - a hasán ülő mag mindig az: aki alá mer úszni, kivághatja, de ha ott marad, ráül; fölfordulva a mag fölülre kerül, és a legtöbbet sebzi;
##  - az ollója, ha mellécsap, és a homokba szorul;
##  - a feje kábultan és pihenés közben, beásva pedig a kilógó szeme.
## Öt életcsíkja van, és mindegyikben más harcmodorral rukkol elő, amit másképp kell legyőzni; a csíkok közt letörik a páncélja egy
## darabja, és hosszan megnyugszik:
##  0. kőpáncél: lesújt és végigrohan – térj ki, vágd a beszorult ollóját, vagy csald a terem szélén növő gubókba, hogy a hátára essen;
##  1. ollók: akkorát csattint, hogy vízlökést lő ki, két oldalról összecsap, és megragad – kitérve kifárad vagy összeakad az ollója;
##  2. fiókák: hátraágaskodik, és kicsinyeket ont magából – közben a hasa alatt védtelen a mag;
##  3. homok: beássa magát, púposodó homok alatt követ, és alulról robban elő – a kilógó szemét kell megvágni;
##  4. őrjöngés: ledobta a páncélját, izzik, váltott ollóval csapkodva nyomul, és ráveti magát Lambyre – elvétve féloldalra dől.
## Nem hal meg: a végén lehull a kulcs, ő pedig szégyenkezve beássa magát. A TODO_ értékek helyőrzők, nem balanszdöntések.

enum Act { SLEEP, WAKE, STALK, RAISE, SLAM, STUCK, SQUASH, BRACE, CHARGE, REACH, GRAB, SNAP, SPENT, CLASP, LOCKED, SCUTTLE, FLIPPED, DAZED, CALM, DIG, UNDER, ERUPT, BROOD, FRENZY, POUNCE, SPRAWL, LEAVE, GONE }

const SHAPE := preload("res://assets/world/rak.res")
const EDGE := preload("res://assets/world/rak_vonal.res")
const PLATES: Array[ArrayMesh] = [preload("res://assets/world/rak_pancel0.res"), preload("res://assets/world/rak_pancel1.res"), preload("res://assets/world/rak_pancel2.res")]
const PLATE_EDGES: Array[ArrayMesh] = [preload("res://assets/world/rak_pancel0_vonal.res"), preload("res://assets/world/rak_pancel1_vonal.res"), preload("res://assets/world/rak_pancel2_vonal.res")]
const BIG := 3.0
# A teste mélysége, és hogy mennyire lapított a kép mélységében (különben kilógna a falon és Lamby elé).
const SKIN := preload("res://shaders/crab.gdshader")
const COLORS := preload("res://assets/world/rak_szin.webp")
const RELIEF := preload("res://assets/world/rak_felszin.webp")
const DEPTH := -150.0
const FLAT := 0.6
const MIDDLE := Vector3(0, 74, 0)
# Az ollók közepe a csuklótól, és a két olló mérete (jobb, bal), ahogy a rak.py-ban.
const PALM := 74.0
const GIRTH: Array[float] = [1.18, 0.96]
const SIDES: Array[String] = ["r", "l"]

## Ennyi életcsíkja van, és egy csíkban ennyi élet.
const BARS := 5
const TODO_LIFE := 100.0
const TODO_CUT := 4.0
const TODO_CORE := 5.0
# Fölfordulva ennyiszer többet ér a magra mért vágás.
const TODO_BARED := 1.4
const TODO_POD := 16.0
const TODO_PRIED := 12.0
const TODO_EYE := 14.0
const TODO_BROOD := 5
const TODO_BROOD_MOST := 7
const TODO_SNAP := 1.0
const TODO_SPENT := 1.9
const TODO_CLASP := 0.95
const TODO_LOCKED := 2.7
const TODO_SCUTTLE := 640.0
# Őrjöngve ennyit csap egymás után, és egy csapás ennyi ideig tart.
const TODO_BLOWS := 6
const TODO_BLOW := 0.66
const TODO_CROUCH := 0.95
const TODO_SPRAWL := 4.6
const TODO_DIG := 1.95
const TODO_NOTICE := 1000.0
const TODO_WALK := 175.0
const TODO_CHARGE := 760.0
const TODO_RAISE := 0.95
const TODO_STUCK := 2.3
# Ennyi ideig tűri meg maga alatt Lambyt.
const TODO_UNDERFOOT := 1.2
const TODO_BRACE := 1.3
const TODO_REACH := 0.9
# Egy nyomás ennyit feszít az ollón, másodpercenként ennyit zár vissza, és ennyi idő után vágja a földhöz.
const TODO_TAP := 0.085
const TODO_CLAMP := 0.15
const TODO_HOLD := 6.0
const TODO_SQUEEZE := 13.0
const TODO_CRUNCH := 75.0
const TODO_FLIPPED := 5.0
const TODO_CALM := 4.5
const TODO_LONG_CALM := 8.0
const TODO_UNDER := 3.9
# Ilyen mélyen alszik, és ennyi látszik ki belőle a föld alatt.
const ASLEEP := -262.0
const BURIED := -212.0
# A fölötte púposodó homok magassága és félszélessége.
const HEAP := 122.0
const HEAP_WIDE := 335.0

var room: ArenaRoom
var act := Act.SLEEP
var life := TODO_LIFE
var stage := 0
var home := 0.0
## Legyőzve: a kulcs ott hever, amíg Lamby föl nem veszi.
var beaten := false
var key: Node3D
var key_at := Vector2.ZERO
var face := Spot.new()
var core := Spot.new()
var pincer := Spot.new()
## Mennyire feszítette szét Lamby az ollóját (0..1).
var pried := 0.0
## Mennyivel van a teste a talaj fölött (negatív: beásva).
var lift := 0.0

var _a := 0.0
var _seen := false
var _struck := false
var _pace := 0.0
var _rise := 0.0
var _side := 1.0
var _hand := 0
var _mark := Vector2.ZERO
var _cool := 1.0
var _since_rest := 0
var _plan := 0
var _lasts := 0.0
var _ran := 0.0
var _ground := 0.0
var _breath := 0.5
var _key_speed := 0.0
var _rng := RandomNumberGenerator.new()
var _shed: Array[Dictionary] = []
# Rugók (hely, sebesség): dőlés, rogyás, az inga, a rágók.
var _roll := Vector2.ZERO
var _squat := Vector2.ZERO
var _swing := Vector2.ZERO
var _tip := Vector2.ZERO
var _under := 0.0
var _jaw := Vector2.ZERO
# Ollónként: a közepe (a testéhez képest), a sebessége, az iránya és a nyitása.
var _claws: Array[Dictionary] = []
# Lábanként: hol áll a világban, honnan hova lép, és hol tart a lépésben.
var _feet: Array[Dictionary] = []
var _awake := 0.0
var _body := Node3D.new()
var _frame := Skeleton3D.new()
var _bones := {}
var _rest := {}
var _moved := {}
var _look: ShaderMaterial
var _plates: Array[Node3D] = []
var _hang := Node3D.new()
var _glint: SoftGlow
var _ember: SoftGlow


# Amit a szablya elér: a feje (beásva a szeme), a hasán a mag, és a beszorult ollója.
class Spot extends RailEnemy:
	var live := Callable()
	var struck := Callable()

	func _ready() -> void:
		add_to_group("enemies")

	func is_alive() -> bool:
		return live.is_valid() and live.call()

	func hit() -> void:
		if is_alive():
			struck.call()

	func _physics_process(_delta: float) -> void:
		pass

	func _draw() -> void:
		pass


func _ready() -> void:
	if is_in_group("enemies"):
		remove_from_group("enemies")


func settle(x: float) -> void:
	home = x
	_rng.seed = 905
	_build()
	begin()


## Mindent elölről: beásva alszik, teli élettel, ép páncéllal.
func begin() -> void:
	position = Vector2(home, _floor(home))
	_ground = position.y
	act = Act.SLEEP
	_a = 0.0
	life = TODO_LIFE
	stage = 0
	lift = ASLEEP
	_pace = 0.0
	_rise = 0.0
	_roll = Vector2.ZERO
	_since_rest = 0
	_plan = 0
	_awake = 0.0
	room.sand.begin()
	room.spray.begin()
	for one in brood:
		if is_instance_valid(one):
			one.leave()
	brood.clear()
	_yaw = Vector2.ZERO
	_stretch = Vector2.ZERO
	_lids = [0.0, 0.0]
	for one in _shed:
		(one.node as Node3D).queue_free()
	_shed.clear()
	for plate in _plates:
		plate.visible = true
	_hang.visible = not beaten
	_body.visible = not beaten
	if beaten:
		act = Act.GONE
	_claws = [{"at": Vector3(150, 60, 50), "speed": Vector3.ZERO, "way": Vector3.RIGHT, "open": 0.2}, {"at": Vector3(-150, 60, 50), "speed": Vector3.ZERO, "way": Vector3.LEFT, "open": 0.2}]
	_feet.clear()
	for side in 2:
		for i in 4:
			var spot := _foot_home(side, i)
			_feet.append({"side": side, "i": i, "at": spot, "from": spot, "to": spot, "t": 1.0})
	_pose(0.0)
	for i in 30:
		_pose(1.0 / 60.0)


func is_awake() -> bool:
	return not act in [Act.SLEEP, Act.WAKE, Act.LEAVE, Act.GONE]


func is_alive() -> bool:
	return is_awake()


func hit() -> void:
	pass


## Most fogja-e a penge.
func is_open() -> bool:
	return act in [Act.FLIPPED, Act.SPRAWL, Act.STUCK, Act.SPENT, Act.LOCKED, Act.DAZED, Act.CALM]


## Ennyit mutat belőle a kijelző: az élete, a szakaszhatárok, és ha épp fogja Lambyt, mennyire van szétfeszítve az ollója (különben -1).
func status() -> Dictionary:
	if not is_awake():
		return {}
	return {"life": life / TODO_LIFE, "left": BARS - 1 - stage, "of": BARS, "open": is_open(), "pried": pried if act == Act.GRAB else -1.0}


func _haste() -> float:
	return (1.0 + 0.06 * stage) * ([0.85, 1.0, 1.15, 1.3][DeepFrog.level] as float)


# ------------------------------------------------------------------ sebzés

func _cut() -> void:
	if act == Act.UNDER:
		# Eltalálta a homokból kilógó szemét: fájdalmában kiugrik.
		_roar(1.0, 1.4)
		_flash = 0.3
		_rise = 620.0
		room.sand.dent(position.x, 280.0, 50.0)
		for i in 5:
			_burst_sand(position.x + (i - 2) * 110.0, 9, 420.0)
		_daze(3.8)
		_lose(TODO_EYE)
		return
	if not act in [Act.DAZED, Act.CALM]:
		# A páncélról lepattan.
		CreatureVoice.play(self, "lanc", face.position, -6.0, 1.5)
		return
	_wound(face.position, TODO_CUT)


# A mag: alulról mindig elérhető, fölfordulva teljesen védtelen.
func _cut_core() -> void:
	_core_hurt = 1.0
	_wound(core.position, TODO_CORE * (TODO_BARED if act in [Act.FLIPPED, Act.SPRAWL] else 1.0))
	room.jolt.emit(3.0)


func _cut_pincer() -> void:
	_wound(pincer.position, TODO_CUT)


func _wound(at: Vector2, amount: float) -> void:
	CreatureVoice.play(self, "hinar_vagas", at, -3.0, 0.75)
	room.puff(at, 6)
	_flash = 0.18
	# Összerándul, a szemét behúzza.
	_wince = 1.0
	_squat.y -= 1.6
	_roll.y += 1.3 * signf(position.x - at.x + 0.1)
	var rested := act == Act.CALM
	var was := stage
	_lose(amount)
	if rested and stage == was and act == Act.CALM:
		# Fölverték a pihenéséből.
		_roar(-2.0, 1.25)
		_cool = 0.5
		_do(Act.STALK)


func _lose(amount: float) -> void:
	life = maxf(0.0, life - amount)
	if life > 0.0:
		return
	_free_lamby()
	if stage >= BARS - 1:
		for one in brood:
			if is_instance_valid(one):
				one.flee()
		_do(Act.LEAVE)
		return
	# Elfogyott egy csík: letörik egy darab a páncéljából, nagyot bömböl, és egy jó ideig békén hagyja Lambyt.
	if stage < 3:
		_break_plate([0, 1, 2][stage])
	else:
		room.jolt.emit(12.0)
		room.puff(face.position, 26)
	stage += 1
	life = TODO_LIFE
	_plan = 0
	_roar(3.0, 0.75)
	# Elmenekül a terem egy másik részébe, és ott nyalogatja a sebeit: a harc vándorol a teremben.
	var away := signf(position.x - room.player().global_position.x) if room.player() != null else 1.0
	if position.x + away * 1100.0 > ArenaRoom.RIGHT - 500.0 or position.x + away * 1100.0 < ArenaRoom.LEFT + 500.0:
		away = -away
	_run_to(position.x + away * 1500.0, true)


# Oldalazva átszalad máshová; utána megpihen vagy tovább támad.
func _run_to(x: float, rests: bool) -> void:
	_goal = clampf(x, ArenaRoom.LEFT + 420.0, ArenaRoom.RIGHT - 420.0)
	_rests = rests
	_side = signf(_goal - position.x + 0.1)
	_do(Act.SCUTTLE)


# A kőlemez leválik, pörögve elrepül, és a földön szétporlad.
func _break_plate(which: int) -> void:
	var plate := _plates[which]
	if not plate.visible:
		return
	plate.visible = false
	var piece := plate.duplicate() as Node3D
	room.stage_of(self).add_child(piece)
	piece.visible = true
	piece.transform = _body.transform * (_moved["body"] as Transform3D)
	_shed.append({"node": piece, "speed": Vector3([-260.0, 260.0, 60.0][which], 430, 60), "spin": Vector3(0.6, 0.4, [2.4, -2.4, 1.2][which]), "age": 0.0})
	room.jolt.emit(11.0)
	room.puff(_spot_of(Vector3([-50.0, 50.0, 0.0][which], 118, 0)), 18)
	CreatureVoice.play(self, "hinar_csap", position, 4.0, 0.45)


## Felrobbant a közelében egy gubó: ha épp rohan vagy jár, a hátára fordítja.
func blasted(at: Vector2) -> void:
	if not is_awake() or act in [Act.DIG, Act.UNDER, Act.ERUPT, Act.FLIPPED, Act.SPRAWL] or absf(position.x - at.x) > 380.0:
		return
	_free_lamby()
	_flash = 0.3
	_roar(1.0, 1.4)
	_rise = 760.0
	_pace = signf(position.x - at.x) * 150.0
	_side = signf(position.x - at.x)
	_do(Act.FLIPPED)
	_lasts = TODO_FLIPPED
	_lose(TODO_POD)


func _daze(seconds: float) -> void:
	_do(Act.DAZED)
	_lasts = seconds


func _free_lamby() -> void:
	if act == Act.GRAB and room.player() != null:
		room.player().release()


func _do(next: Act) -> void:
	act = next
	_a = 0.0
	_struck = false
	match next:
		Act.RAISE:
			_roar(-7.0, 1.3)
		Act.BRACE:
			_roar(-3.0, 1.0)
		Act.CHARGE:
			_ran = 0.0
			_pace = _side * TODO_CHARGE * sqrt(_haste())
			room.jolt.emit(3.5)
		Act.GRAB:
			pried = 0.0
		Act.BROOD:
			_hatched = -1
			_roar(-2.0, 1.15)
		Act.SNAP:
			_roar(-8.0, 1.45)
		Act.CLASP:
			_roar(-4.0, 1.2)
		Act.FRENZY:
			_blow = -1
			_roar(2.0, 1.05)
		Act.POUNCE:
			_roar(-2.0, 0.9)
		Act.SPENT:
			_lasts = TODO_SPENT / _haste()
		Act.LOCKED:
			_lasts = TODO_LOCKED / _haste()
		Act.CALM:
			_since_rest = 0
			_lasts = TODO_CALM
		Act.DIG:
			_dug_at = position.x
			_roar(-4.0, 0.8)


func _roar(loud: float, pitch: float) -> void:
	CreatureVoice.play(self, "orias", face.position, loud, pitch)


# ------------------------------------------------------------------ viselkedés

func _floor(x: float) -> float:
	return room.shape.reach(Vector2(x, 1450), Vector2.DOWN).y


## A testének egy pontja a pályán (a szobor egységében megadva).
func _spot_of(at: Vector3) -> Vector2:
	var p := _body.transform * ((_moved["body"] as Transform3D) * at)
	return Vector2(p.x, -p.y)


## Az olló közepe a pályán.
func claw(which: int) -> Vector2:
	var p := _body.transform * (_claws[which].at as Vector3)
	return Vector2(p.x, -p.y)


## Az olló hegye a pályán.
func claw_tip(which: int) -> Vector2:
	var hand: Dictionary = _claws[which]
	var p := _body.transform * ((hand.at as Vector3) + (hand.way as Vector3) * 52.0 * GIRTH[which])
	return Vector2(p.x, -p.y)


func _to_body(at: Vector2, z := 55.0) -> Vector3:
	var p := _body.transform.affine_inverse() * Vector3(at.x, -at.y, _body.position.z)
	p.z = z
	return p


func _physics_process(delta: float) -> void:
	_time += delta
	_a += delta
	_flash = maxf(0.0, _flash - delta)
	_cool = maxf(0.0, _cool - delta)
	_sink_key(delta)
	_fly_plates(delta)
	var player := room.player()
	# Betöltéskor a pálya takarásban egyszer megjelenik: olyankor még alszik.
	var world := get_tree().get_first_node_in_group("world") as RoomWorld
	if player == null or act == Act.GONE or world != null and world.loading:
		return
	var there := player.global_position
	_core_hurt = move_toward(_core_hurt, 0.0, delta * 3.0)
	_wince = move_toward(_wince, 0.0, delta * 2.6)
	_under = _under + delta if absf(there.x - position.x) < 190.0 and there.y > _ground - 200.0 and not act in [Act.FLIPPED, Act.DAZED, Act.STUCK, Act.SPRAWL, Act.LOCKED, Act.SPENT] else maxf(0.0, _under - delta * 2.0)
	match act:
		Act.SLEEP:
			if not player.fallen and absf(there.x - position.x) < TODO_NOTICE and there.y > 700.0:
				_do(Act.WAKE)
		Act.WAKE:
			_wake(delta)
		Act.STALK:
			_stalk(player, delta)
		Act.RAISE:
			_raise(there, delta)
		Act.SLAM:
			_slam(player)
		Act.STUCK:
			_pace *= exp(-5.0 * delta)
			# Nekiveselkedve rángatja kifelé.
			if fposmod(_a, 0.62) < delta and _a > 0.3:
				room.spray.fling(_floor_at(claw(_hand).x), 7, Vector3(0, 260, 0), 110.0, 14.0)
				_roll.y += 1.5 * (1.0 if _hand == 0 else -1.0)
				_squat.y += 2.2
				room.jolt.emit(1.6)
			if _a > TODO_STUCK / _haste():
				_burst_sand(claw(_hand).x, 14, 300.0)
				_cool = 0.5
				_do(Act.STALK)
		Act.SQUASH:
			_squash(player, delta)
		Act.BRACE:
			_brace(there, delta)
		Act.CHARGE:
			_charge(player, delta)
		Act.REACH:
			_reach(player, delta)
		Act.GRAB:
			_squeeze(player, delta)
		Act.SNAP:
			_snap(there, delta)
		Act.SPENT, Act.LOCKED:
			_pace *= exp(-4.0 * delta)
			if act == Act.LOCKED and fposmod(_a, 0.5) < delta:
				# Cibálja szét az ollóit.
				_roll.y += 1.5 * (1.0 if fposmod(_a, 1.0) < 0.5 else -1.0)
				CreatureVoice.play(self, "lanc", claw(_hand), -9.0, 0.9)
			if fposmod(_a, 0.16) < delta:
				get_tree().call_group("water_fx", "breathe", claw(_hand) + Vector2(_rng.randf_range(-40, 40), -30), 1.2)
			if _a > _lasts:
				if act == Act.LOCKED:
					room.jolt.emit(4.0)
					CreatureVoice.play(self, "hinar_csap", claw(_hand), -3.0, 1.1)
				_cool = 0.6
				_do(Act.STALK)
		Act.CLASP:
			_clasp(player, delta)
		Act.SCUTTLE:
			_scuttle(delta)
		Act.FLIPPED, Act.DAZED, Act.SPRAWL:
			_pace *= exp(-2.4 * delta)
			if _a > _lasts:
				_cool = 0.8
				if act in [Act.FLIPPED, Act.SPRAWL]:
					_rise = 420.0
				_do(Act.STALK)
		Act.CALM:
			_rest_a_while(there, delta)
		Act.DIG:
			_pace *= exp(-5.0 * delta)
			_burrow(_a / TODO_DIG, BURIED)
			if _a > TODO_DIG + 0.25:
				_do(Act.UNDER)
		Act.UNDER:
			_tunnel(there, delta)
		Act.ERUPT:
			_erupt(player, delta)
		Act.BROOD:
			_spawn(delta)
		Act.FRENZY:
			_frenzy(player, delta)
		Act.POUNCE:
			_pounce(player, delta)
		Act.LEAVE:
			_leave(there, delta)
	if not act in [Act.SLEEP, Act.WAKE, Act.DIG, Act.UNDER, Act.LEAVE]:
		# Ha már kint van, a halom és a járat összeomlik.
		room.sand.heap.z = move_toward(room.sand.heap.z, 0.0, 700.0 * delta)
		room.sand.track.z = move_toward(room.sand.track.z, 0.0, 14.0 * delta)
	_step(delta)
	_pose(delta)
	_bubbles(there, delta)


func _wake(delta: float) -> void:
	# Először végignézzük; ha egyszer már fölébredt, utána gyorsan megy.
	var t := _a * (1.0 if not _seen else 1.9) - (1.1 if not _seen else 0.0)
	# Előbb az egyik szeme pattan ki, körülnéz, aztán a másik.
	_awake = smoothstep(0.0, 0.35, t)
	_lids = [smoothstep(0.0, 0.3, t), smoothstep(0.75, 0.95, t)]
	# Három nekifeszüléssel emelkedik ki; minden lökésnél ömlik le róla a homok.
	var heave := (smoothstep(1.25, 1.55, t) + smoothstep(1.75, 2.05, t) + smoothstep(2.25, 2.65, t)) / 3.0
	lift = lerpf(ASLEEP, 0.0, heave)
	room.sand.heap = Vector4(position.x, HEAP_WIDE * 1.05, 92.0 * (1.0 - heave) + 26.0 * smoothstep(0.9, 1.3, t) * (1.0 - heave), smoothstep(0.3, 1.2, t) * (1.0 - heave))
	if t > 0.5 and t < 1.25:
		room.jolt.emit(1.0 + 1.6 * t)
		_trickle(1)
	for push: float in [1.25, 1.75, 2.25]:
		if t > push and t < push + 0.3:
			room.jolt.emit(5.0)
			_trickle(3)
			_dig_spray(1, 0.8)
	# Lerázza magáról a maradékot, mint egy kutya.
	if t > 2.75 and t < 3.35:
		_roll.y += 26.0 * sin((t - 2.75) * 42.0) * delta * 9.0 * (1.0 - (t - 2.75) / 0.6)
		_trickle(4)
	if t > 3.5 and not _struck:
		_struck = true
		_roar(5.0, 0.85)
	if t > 3.5 and t < 5.0:
		room.jolt.emit(4.5)
	if not _seen:
		var back := smoothstep(1.2, 2.9, t)
		room.scene.emit({"at": Vector2(position.x, lerpf(_ground - 110.0, _ground - 330.0, back)), "close": lerpf(1.35, 0.8, back)})
	if t > 5.5:
		if not _seen:
			room.scene.emit({})
		_seen = true
		_cool = 1.0
		lift = 0.0
		_lids = [1.0, 1.0]
		room.sand.heap.z = 0.0
		_do(Act.STALK)


# Oldalazva közelít vagy távolodik, és két-három támadás után megpihen.
func _stalk(player: PlayerController, delta: float) -> void:
	var there := player.global_position
	var to := there.x - position.x
	var gap := 400.0
	if absf(to) > 40.0:
		_side = signf(to)
	_walk(signf(absf(to) - gap) * _side * TODO_WALK * _haste() * smoothstep(20.0, 120.0, absf(absf(to) - gap)) * (1.0 + 1.2 * smoothstep(700.0, 1400.0, absf(to))), 3.0, delta)
	if _under > TODO_UNDERFOOT:
		_under = 0.0
		_do(Act.SQUASH)
		return
	if player.fallen or player.is_held() or _cool > 0.0 or _under > 0.0:
		return
	if _since_rest >= [3, 3, 3, 3, 2][stage]:
		_do(Act.CALM)
		return
	_hand = 0 if to > 0.0 else 1
	var near := _shoulder(_hand).distance_to(there) < 640.0
	if not near and absf(to) < 900.0 and _a < 2.5:
		return
	_since_rest += 1
	_plan += 1
	# Néhány támadás után helyet változtat: átszalad Lamby másik oldalára.
	if _plan % 4 == 0 and not _moved_on:
		_moved_on = true
		_plan -= 1
		_since_rest -= 1
		_run_to(there.x + signf(to) * _rng.randf_range(560.0, 860.0), false)
		return
	_moved_on = false
	var close := absf(to) < 760.0
	match stage:
		0:
			_do(Act.RAISE if _plan % 2 == 1 and near else Act.BRACE)
		1:
			_do([Act.REACH if near else Act.SNAP, Act.SNAP, Act.CLASP if close else Act.SNAP][_plan % 3])
		2:
			_do([Act.RAISE if near else Act.BRACE, Act.BROOD, Act.REACH if near else Act.SNAP][_plan % 3])
		3:
			_do([Act.RAISE if near else Act.BRACE, Act.DIG][_plan % 2])
		_:
			_do([Act.BROOD, Act.FRENZY, Act.POUNCE, Act.POUNCE][_plan % 4])


func _walk(want: float, quick: float, delta: float) -> void:
	_pace = lerpf(_pace, want, 1.0 - exp(-quick * delta))


func _shoulder(which: int) -> Vector2:
	return _spot_of(_rest["upper_" + SIDES[which]])


# Fölemeli az ollóját, és követi vele Lambyt; az utolsó pillanatban már nem.
func _raise(there: Vector2, delta: float) -> void:
	var k := _a / (TODO_RAISE / _haste())
	_walk(0.0, 4.0, delta)
	if k < 0.74:
		_mark = there
	else:
		_warn(k, 0.74)
	if k >= 1.0:
		_do(Act.SLAM)


func _slam(player: PlayerController) -> void:
	var at := claw(_hand)
	if _a < 0.34 and not _struck and at.distance_to(player.global_position) < 125.0:
		_struck = true
		player.strike((_mark - _shoulder(_hand)).normalized() * 620.0)
	if _a > 0.26 and not _stomped:
		_stomped = true
		room.slam(at, 7.0)
		room.sand.dent(at.x, 120.0, 40.0)
		_burst_sand(at.x, 22, 380.0)
		_squat.y -= 2.4
		CreatureVoice.play(self, "hinar_csap", at, 2.0, 0.65)
	if _a > 0.42:
		_stomped = false
		if _struck:
			_cool = 1.0 / _haste()
			_do(Act.STALK)
		else:
			# Mellécsapott: a hegye a homokba szorult.
			CreatureVoice.play(self, "lanc", at, -4.0, 0.7)
			_do(Act.STUCK)


# Megemelkedik, aztán ráül arra, aki alatta matat.
func _squash(player: PlayerController, delta: float) -> void:
	_walk(0.0, 6.0, delta)
	var there := player.global_position
	if _a < 0.8:
		_warn(_a / 0.8, 0.55)
	elif not _stomped:
		if _squat.x < -1.1:
			_stomped = true
			room.slam(Vector2(position.x, _ground - 20.0), 9.0)
			room.sand.dent(position.x, 250.0, 44.0)
			for side: float in [-1.0, 1.0]:
				_burst_sand(position.x + side * 230.0, 16, 300.0)
			CreatureVoice.play(self, "hinar_csap", position, 3.0, 0.5)
			if absf(there.x - position.x) < 290.0 and there.y > _ground - 230.0:
				player.strike(Vector2(signf(there.x - position.x + 0.1) * 680.0, -160.0))
	if _a > 1.7:
		_stomped = false
		_cool = 0.9
		_do(Act.STALK)


var _stomped := false
var _core_hurt := 0.0
var brood: Array[Crablet] = []
var _hatched := -1
# További rugók: fordulás a függőleges tengelye körül, megnyúlás.
var _yaw := Vector2.ZERO
var _stretch := Vector2.ZERO
var _wince := 0.0
# Melyik szeme van nyitva ébredéskor.
var _lids := [1.0, 1.0]
var _goal := 0.0
var _rests := false
var _moved_on := false
var _blow := -1
var _leapt := false
var _dug_at := 0.0
var _gait := 0.0
var _rage := 0.0
var _small_look: ShaderMaterial


# Az utolsó pillanat előtt megvillan: ekkor kell elugrani.
func _warn(k: float, from: float) -> void:
	_flash = maxf(_flash, 0.07 * (1.0 - (k - from) / (1.0 - from)) + 0.02)


# Leguggol, és megfeszül, mielőtt végigrohan a fenéken.
func _brace(there: Vector2, delta: float) -> void:
	var k := _a / (TODO_BRACE / _haste())
	if k < 0.6:
		_side = signf(there.x - position.x) if absf(there.x - position.x) > 10.0 else _side
	_walk(-_side * 60.0, 4.0, delta)
	# Kapar a hátsó lábaival, mint a bika.
	if Engine.get_physics_frames() % 8 == 0:
		room.spray.fling(_floor_at(position.x - _side * _rng.randf_range(210, 300)), 4, Vector3(-_side * 240.0, 230, 0), 60.0, 14.0)
	if k > 0.76:
		_warn(k, 0.76)
	if k >= 1.0:
		_do(Act.CHARGE)


# Oldalazva végigrohan: fölötte át lehet úszni, és ami a fenéken van, annak nekimegy.
func _charge(player: PlayerController, delta: float) -> void:
	_ran += absf(_pace) * delta
	var there := player.global_position
	if Engine.get_physics_frames() % 4 == 0:
		room.spray.fling(_floor_at(position.x - _side * _rng.randf_range(160, 300)), 3, Vector3(-_side * 120.0, 250, 0), 80.0, 15.0)
		room.spray.haze(_floor_at(position.x - _side * 260.0), 1, 40.0, 70.0)
		room.jolt.emit(2.0)
	if not _struck and absf(there.x - position.x) < 300.0 and there.y > _ground - 400.0:
		_struck = true
		player.strike(Vector2(_side * 640.0, -380.0))
	for pod in room.pods:
		if pod.is_ripe() and absf(pod.root.x - position.x) < 250.0:
			pod.burst()
			return
	var wall := position.x + _side * 340.0
	if wall < ArenaRoom.LEFT - 200.0 or wall > ArenaRoom.RIGHT + 200.0:
		# Nekiszalad a sziklának (vagy a templom lépcsőjének), és elszédül.
		room.slam(Vector2(wall, _ground - 200.0), 11.0)
		CreatureVoice.play(self, "hinar_csap", Vector2(wall, _ground - 200.0), 4.0, 0.5)
		_pace = -_side * 240.0
		_flash = 0.2
		_roar(-1.0, 1.4)
		_daze(3.0)
		return
	if _ran > 2300.0:
		# Csúszva fékez, és maga előtt tolja a homokot.
		_pace *= exp(-3.2 * delta)
		if Engine.get_physics_frames() % 3 == 0:
			room.spray.fling(_floor_at(position.x + _side * 290.0), 3, Vector3(_side * 260.0, 190, 0), 60.0, 16.0)
		if absf(_pace) < 160.0:
			_cool = 1.2 / _haste()
			_do(Act.STALK)


# Nyitott ollóval utánakap; aki a szárai közé kerül, azt megfogja.
func _reach(player: PlayerController, delta: float) -> void:
	var k := _a / (TODO_REACH / _haste())
	var there := player.global_position
	_walk(0.0, 4.0, delta)
	if k < 1.0:
		_mark = _mark.lerp(there, 1.0) if k < 0.8 else _mark
		if fposmod(_a, 0.3) < delta:
			CreatureVoice.play(self, "lanc", claw(_hand), -8.0, 0.8)
		if k > 0.8:
			_warn(k, 0.8)
	elif k < 1.5 and claw(_hand).distance_to(there) < 105.0 and player.can_be_held():
		CreatureVoice.play(self, "hinar_csap", claw(_hand), 1.0, 0.9)
		room.jolt.emit(5.0)
		_do(Act.GRAB)
	elif k > 2.0:
		_cool = 0.9 / _haste()
		_do(Act.STALK)


# Az ollójában tartja és szorítja. Minden gombnyomás feszít rajta egyet; ha Lamby nem bírja szét, a földhöz vágja.
func _squeeze(player: PlayerController, delta: float) -> void:
	_walk(0.0, 4.0, delta)
	if player.fallen:
		player.release()
		_do(Act.CALM)
		return
	player.hold(claw(_hand) + Vector2(4.0 * sin(_time * 27.0), 3.0 * sin(_time * 33.0)) * (0.4 + pried), 22.0)
	pried = maxf(0.0, pried - TODO_CLAMP * _haste() * delta)
	if _a > 0.5:
		player.drain(TODO_SQUEEZE * delta)
	if fposmod(_a, 0.9) < delta:
		CreatureVoice.play(self, "hinar_szorit", claw(_hand), -4.0, 0.8)
	if _a > TODO_HOLD:
		_burst_sand(claw(_hand).x, 20, 360.0)
		room.sand.dent(claw(_hand).x, 120.0, 36.0)
		player.release()
		player.drain(TODO_CRUNCH)
		player.velocity = Vector2(_side * 380.0, 520.0)
		CreatureVoice.play(self, "hinar_csap", claw(_hand), 3.0, 0.7)
		room.jolt.emit(8.0)
		room.puff(claw(_hand), 12)
		_do(Act.CALM)


func _input(event: InputEvent) -> void:
	if act != Act.GRAB or event.is_echo() or not event.is_pressed() or event.device == InputEvent.DEVICE_ID_EMULATION:
		return
	if event is InputEventKey or event is InputEventScreenTouch or event is InputEventJoypadButton or event is InputEventMouseButton:
		press()


## Egy nyomás az ollóján.
func press() -> void:
	if act != Act.GRAB or _a < 0.25:
		return
	pried += TODO_TAP
	_roll.y += 0.5 * (1.0 if _rng.randf() < 0.5 else -1.0)
	room.jolt.emit(1.6)
	if pried >= 1.0:
		var player := room.player()
		player.release()
		player.velocity = Vector2(_side * 260.0, -420.0)
		room.puff(claw(_hand), 14)
		CreatureVoice.play(self, "lanc", claw(_hand), -2.0, 0.6)
		_roar(-1.0, 1.4)
		_daze(3.6)
		_lose(TODO_PRIED)


# Csattintás: nagyra tárja az ollóját, megfeszül, beszívja maga elé a vizet, aztán akkorát csattint, hogy a lökés végigvág a termen.
func _snap(there: Vector2, delta: float) -> void:
	var k := _a / (TODO_SNAP / _haste())
	_walk(0.0, 4.0, delta)
	if k < 0.80:
		_mark = there
		_side = signf(there.x - position.x + 0.1)
	if k > 0.25 and k < 0.95 and Engine.get_physics_frames() % 2 == 0:
		var tip := claw_tip(_hand)
		room.sip(tip + Vector2.from_angle(_rng.randf() * TAU) * _rng.randf_range(120, 260), tip, 0.7 + 0.6 * k)
	if k > 0.80:
		_warn(minf(k, 1.0), 0.80)
	if k >= 1.0 and not _struck:
		_struck = true
		var tip := claw_tip(_hand)
		var way := (_mark - tip).normalized()
		var jet := ClawJet.new()
		room.add_child(jet)
		jet.fire(room, tip, way)
		CreatureVoice.play(self, "hinar_csap", tip, 5.0, 1.5)
		CreatureVoice.play(self, "lanc", tip, 0.0, 0.5)
		room.jolt.emit(8.0)
		for i in 10:
			get_tree().call_group("water_fx", "trail", tip, way.rotated(_rng.randf_range(-0.9, 0.9)) * _rng.randf_range(120, 420))
		# Visszarúg, mint egy ágyú: az egész teste hátracsúszik.
		_pace = -signf(way.x) * 330.0
		_roll.y -= 2.4 * signf(way.x)
		_squat.y -= 2.0
		(_claws[_hand] as Dictionary).speed -= Vector3(way.x, -way.y, 0) * 900.0
		room.spray.fling(_floor_at(position.x + signf(way.x) * 240.0), 9, Vector3(signf(way.x) * 120.0, 200, 0), 90.0, 15.0)
	if _struck and k > 1.45:
		_do(Act.SPENT)


# Ollócsapda: kitárja mindkét karját, Lamby mögé kerül velük, és összecsapja. Ha üresen csattan, a fűrészes szárak egymásba akadnak.
func _clasp(player: PlayerController, delta: float) -> void:
	var k := _a / (TODO_CLASP / _haste())
	var there := player.global_position
	if k < 0.84:
		_side = signf(there.x - position.x + 0.1)
		_walk(clampf((there.x - position.x) * 2.2, -460.0, 460.0) * _haste(), 5.0, delta)
		_mark = Vector2(clampf(there.x, position.x - 210.0, position.x + 210.0), clampf(there.y, _ground - 590.0, _ground - 150.0))
	else:
		_walk(0.0, 9.0, delta)
		if k < 1.0:
			_warn(k, 0.84)
	if k < 1.0 or _struck:
		if _struck and _a > 0.55 + TODO_CLASP / _haste():
			_cool = 0.9
			_do(Act.STALK)
		return
	if claw(0).distance_to(claw(1)) < 330.0 or k > 1.35:
		room.jolt.emit(9.0)
		CreatureVoice.play(self, "hinar_csap", _mark, 4.0, 0.8)
		CreatureVoice.play(self, "lanc", _mark, 1.0, 0.6)
		for i in 14:
			get_tree().call_group("water_fx", "trail", _mark, Vector2.from_angle(_rng.randf() * TAU) * _rng.randf_range(80, 340))
		if there.distance_to(_mark) < 135.0 and player.strike(Vector2(0, -640)):
			_struck = true
		else:
			_mark -= position
			_do(Act.LOCKED)


# Oldalazva iszkol; a végén csúszva megáll.
func _scuttle(delta: float) -> void:
	var left := _goal - position.x
	_walk(signf(left) * TODO_SCUTTLE * _haste() * smoothstep(0.0, 0.25, _a) * smoothstep(20.0, 260.0, absf(left)), 4.5, delta)
	if absf(_pace) > 300.0 and Engine.get_physics_frames() % 6 == 0:
		room.spray.fling(_floor_at(position.x - signf(_pace) * _rng.randf_range(150, 280)), 3, Vector3(-signf(_pace) * 90.0, 190, 0), 70.0, 13.0)
	if absf(left) < 90.0 or _a > 4.5:
		if _rests:
			_do(Act.CALM)
			_lasts = TODO_LONG_CALM
		else:
			_cool = 0.35
			_do(Act.STALK)


# Megnyugszik: összehúzza magát, rágcsál, buborékol. Ha nem bántják, ilyenkor Lamby is szusszanhat.
func _rest_a_while(there: Vector2, delta: float) -> void:
	var away := signf(position.x - there.x) if position.x != there.x else 1.0
	_walk(away * 110.0 if _lasts > TODO_CALM and _a > 1.2 and absf(position.x - there.x) < 800.0 else 0.0, 2.0, delta)
	if _a > _lasts:
		_cool = 0.7
		_do(Act.STALK)


# Beássa magát: a hátsójával előre, billegve tolja magát a homokba, a lábai kihányják maga alól; a végén az ollóit is behúzza.
func _burrow(k: float, deep: float) -> void:
	var sunk := (smoothstep(0.16, 0.36, k) + smoothstep(0.44, 0.64, k) + smoothstep(0.72, 1.0, k)) / 3.0
	lift = deep * sunk
	var high := HEAP * (0.25 * smoothstep(0.1, 0.3, k) + 0.75 * sunk)
	room.sand.heap = Vector4(position.x, HEAP_WIDE * lerpf(1.18, 1.0, sunk), high, 1.0 - smoothstep(0.9, 1.1, k))
	room.sand.track = Vector4(position.x, position.x, 0, 0)
	for push: float in [0.16, 0.44, 0.72]:
		if k > push and k < push + 0.2:
			_dig_spray(2, 1.0)
			room.jolt.emit(2.6)
	if k > 0.1 and k < 1.0 and Engine.get_physics_frames() % 7 == 0:
		room.spray.haze(_floor_at(position.x + _rng.randf_range(-300, 300)), 1, 40.0, 90.0)


# A homok alatt követi Lambyt: fölötte púposodik a homok, csak a hátának a romjai, a két szeme és a csápjai látszanak ki.
# A végén a szemét is behúzza, megáll, és fölforr fölötte a homok.
func _tunnel(there: Vector2, delta: float) -> void:
	var left := TODO_UNDER / _haste() - _a
	var gone := smoothstep(0.95, 0.55, left)
	lift = BURIED + 9.0 * sin(_time * 2.6) - 150.0 * gone
	if left > 0.95:
		_walk(clampf((there.x - position.x) * 3.0, -470.0, 470.0) * _haste(), 3.0, delta)
		if absf(_pace) > 60.0 and Engine.get_physics_frames() % 5 == 0:
			room.spray.fling(_floor_at(position.x + signf(_pace) * _rng.randf_range(170, 300), 50.0), 2, Vector3(signf(_pace) * 90.0, 130, 0), 50.0, 12.0)
			_trickle(1)
	else:
		_walk(0.0, 12.0, delta)
		room.jolt.emit(2.0 + 3.0 * gone)
		if Engine.get_physics_frames() % 3 == 0:
			room.spray.fling(_floor_at(position.x + _rng.randf_range(-240, 240), 110.0), 2, Vector3(0, 200, 0), 60.0, 12.0)
			get_tree().call_group("water_fx", "breathe", Vector2(position.x + _rng.randf_range(-200, 200), _ground - 120.0), 1.5)
	room.sand.heap = Vector4(position.x + 20.0 * clampf(_pace / 400.0, -1, 1), HEAP_WIDE * (1.0 - 0.12 * gone), HEAP * (1.0 + 0.42 * gone), 0.25 * minf(1.0, absf(_pace) / 300.0) + 1.3 * gone)
	# A járata mögötte marad, és lassan beomlik.
	_dug_at = move_toward(_dug_at, position.x, maxf(0.0, absf(_dug_at - position.x) - 900.0))
	room.sand.track = Vector4(_dug_at, position.x, 26.0, 0)
	if left <= 0.0:
		_rise = 1480.0
		_roar(3.0, 1.1)
		room.jolt.emit(10.0)
		room.sand.heap.z = 0.0
		room.sand.dent(position.x, 300.0, 74.0)
		for i in 7:
			_burst_sand(position.x + (i - 3) * 90.0, 13, 720.0 - 110.0 * absf(i - 3))
		room.spray.haze(_floor_at(position.x), 16, 260.0, 130.0, 90.0)
		_do(Act.ERUPT)


func _erupt(player: PlayerController, delta: float) -> void:
	_pace = 0.0
	var there := player.global_position
	var middle := _ground - lift - 220.0
	if not _struck and _rise > 0.0 and absf(there.x - position.x) < 300.0 and there.y > middle - 340.0 and there.y < middle + 230.0:
		_struck = true
		player.strike(Vector2(signf(there.x - position.x + 0.1) * 380.0, -620.0))
	if lift > 20.0 and _a < 0.9:
		# Ömlik le róla a homok.
		_trickle(3)
	if _a > 0.25 and lift <= 0.0 and _rise <= 0.0:
		_land(300.0)
		_daze(2.4)


# Teljes súllyal lezuhan: kráter, homokfal kétoldalt, a teste összenyomódik.
func _land(wide: float) -> void:
	room.slam(Vector2(position.x, _ground - 30.0), 13.0)
	room.sand.dent(position.x, wide, 64.0)
	CreatureVoice.play(self, "hinar_csap", position, 5.0, 0.45)
	for side: float in [-1.0, 1.0]:
		for i in 3:
			room.spray.fling(_floor_at(position.x + side * (170.0 + 70.0 * i)), 9, Vector3(side * (210.0 + 60.0 * i), 330.0 - 60.0 * i, 0), 90.0, 18.0)
	room.spray.haze(_floor_at(position.x), 12, 320.0, 120.0, 40.0)
	_squat.y -= 7.0
	_stretch.y -= 1.9


func _floor_at(x: float, up := 24.0) -> Vector3:
	return Vector3(x, -_floor(x) + up, _rng.randf_range(-90, 10))


func _burst_sand(x: float, count: int, power: float) -> void:
	# Elöl, a rák előtt csap föl, hogy látszódjon.
	var foot := _floor_at(x)
	foot.z = _rng.randf_range(-10, 44)
	room.spray.fling(foot, count, Vector3(0, power, 0), 60.0 + power * 0.32, 20.0 + power * 0.014)
	room.spray.haze(_floor_at(x), 1 + count / 6, 50.0, 90.0)


# A lábai két oldalra hányják a homokot.
func _dig_spray(count: int, power: float) -> void:
	if Engine.get_physics_frames() % 2 == 0:
		var side := 1.0 if _rng.randf() < 0.5 else -1.0
		room.spray.fling(_floor_at(position.x + side * _rng.randf_range(120, 300)), count, Vector3(side * 230.0, 360.0, 0) * power, 90.0, 16.0)


# Pereg le a hátáról a homok.
func _trickle(count: int) -> void:
	for i in count:
		if _rng.randf() < 0.6:
			var at := _spot_of(Vector3(_rng.randf_range(-62, 62), _rng.randf_range(100, 126), 30))
			room.spray.fling(Vector3(at.x, -at.y, -40), 1, Vector3(_pace * 0.3, 20, 0), 34.0, 13.0)


# Hátraágaskodik, hogy látszik a hasa, a mag lüktet, és kicsinyeket ont magából. Közben a mag szabadon van: be lehet úszni alá.
func _spawn(delta: float) -> void:
	_walk(0.0, 5.0, delta)
	for i in range(brood.size() - 1, -1, -1):
		if not is_instance_valid(brood[i]) or not brood[i].is_alive():
			brood.remove_at(i)
	var due := int((_a - 1.1) / 0.28) if _a > 1.1 else -1
	if due >= 0 and due > _hatched and _hatched < TODO_BROOD - 1 and brood.size() < TODO_BROOD_MOST:
		_hatched = due
		var side := 1.0 if due % 2 else -1.0
		var child := Crablet.new()
		room.add_child(child)
		child.hatch(self, core.position + Vector2(side * 26.0, 10.0), Vector2(side * _rng.randf_range(160, 420), _rng.randf_range(-260, -40)), due + brood.size(), _small_look)
		brood.append(child)
		_core_hurt = 0.7
		room.puff(core.position, 5)
		room.jolt.emit(2.2)
	if _a > 3.9:
		_cool = 1.2
		_do(Act.STALK)


# Tombol: váltott ollóval csapkod maga előtt, és egyre közelebb nyomul. A végén kifullad.
func _frenzy(player: PlayerController, delta: float) -> void:
	var beat := TODO_BLOW / _haste()
	var n := int(_a / beat)
	var k := fposmod(_a, beat) / beat
	var there := player.global_position
	if n != _blow:
		_blow = n
		_struck = false
		_stomped = false
		_hand = n % 2
		if n >= TODO_BLOWS:
			_roar(-3.0, 1.35)
			_daze(2.6)
			return
		CreatureVoice.play(self, "hinar_suhog", claw(_hand), -2.0, 0.7)
	_side = signf(there.x - position.x + 0.1)
	_walk(clampf(there.x - position.x, -1.0, 1.0) * (360.0 if k < 0.5 else 90.0) * smoothstep(60.0, 260.0, absf(there.x - position.x)), 6.0, delta)
	if k < 0.46:
		_mark = Vector2(clampf(there.x, position.x - 390.0, position.x + 390.0), there.y)
	elif k < 0.56:
		_warn(k, 0.46)
	else:
		var at := claw(_hand)
		if not _struck and at.distance_to(there) < 120.0:
			_struck = player.strike(Vector2(signf(there.x - position.x + 0.1) * 420.0, -260.0))
		if k > 0.74 and not _stomped:
			_stomped = true
			room.slam(at, 6.0)
			room.sand.dent(at.x, 110.0, 34.0)
			_burst_sand(at.x, 15, 330.0)
			_squat.y -= 1.8
			CreatureVoice.play(self, "hinar_csap", at, 1.0, 0.75)


# Ráveti magát: összehúzza a lábait, elrugaszkodik, és teljes súlyával Lambyre zuhan. Ha elvéti, megbillen, és féloldalra dőlve kapálózik.
func _pounce(player: PlayerController, delta: float) -> void:
	var there := player.global_position
	var ready := TODO_CROUCH / _haste()
	if _a < ready:
		_walk(0.0, 7.0, delta)
		_side = signf(there.x - position.x + 0.1)
		if _a > ready * 0.74:
			_warn(_a / ready, 0.74)
		if Engine.get_physics_frames() % 9 == 0:
			room.spray.fling(_floor_at(position.x + _rng.randf_range(-280, 280)), 2, Vector3(0, 120, 0), 60.0, 12.0)
		return
	if not _leapt:
		_leapt = true
		_struck = false
		_rise = 1400.0
		_pace = clampf((there.x + player.velocity.x * 0.35 - position.x) / 1.2, -920.0, 920.0)
		_stretch.y += 1.7
		_roar(3.0, 1.15)
		room.jolt.emit(7.0)
		room.sand.dent(position.x, 260.0, 40.0)
		for side: float in [-1.0, 1.0]:
			_burst_sand(position.x + side * 240.0, 18, 420.0)
		return
	var middle := _ground - lift - 200.0
	if not _struck and absf(there.x - position.x) < 290.0 and absf(there.y - middle) < 250.0:
		_struck = player.strike(Vector2(signf(there.x - position.x + 0.1) * 560.0, 260.0))
	for pod in room.pods:
		if lift < 160.0 and _rise < 0.0 and pod.is_ripe() and absf(pod.root.x - position.x) < 260.0:
			_leapt = false
			pod.burst()
			return
	if lift <= 0.0 and _rise <= 0.0:
		_leapt = false
		_land(330.0)
		if not _struck and absf(there.x - position.x) < 330.0 and there.y > _ground - 190.0:
			_struck = player.strike(Vector2(signf(there.x - position.x + 0.1) * 640.0, -360.0))
		_pace = signf(_pace + 0.1) * 130.0
		if _struck:
			_daze(1.3)
		else:
			_side = signf(_pace)
			_roar(1.0, 1.45)
			_do(Act.SPRAWL)
			_lasts = TODO_SPRAWL


func _throw_sand(count: int) -> void:
	if Engine.get_physics_frames() % 5 == 0:
		_burst_sand(position.x + _rng.randf_range(-260, 260), count, 220.0)


# ------------------------------------------------------------------ leszakadt páncél

func _fly_plates(delta: float) -> void:
	for one in _shed.duplicate():
		one.age += delta
		one.speed.y -= 760.0 * delta
		var node: Node3D = one.node
		node.position += one.speed * delta
		node.rotation += one.spin * delta
		if one.age > 0.4 and -node.position.y - 200.0 > _ground:
			var at := Vector2(node.position.x, _ground - 30.0)
			room.slam(at, 7.0)
			room.sand.dent(at.x, 130.0, 34.0)
			_burst_sand(at.x, 24, 300.0)
			node.queue_free()
			_shed.erase(one)


# ------------------------------------------------------------------ a vége és a kulcs

func _leave(there: Vector2, delta: float) -> void:
	_pace *= exp(-4.0 * delta)
	if _hang.visible and _a > 0.7:
		_drop_key()
	if _a > 4.4:
		# Szégyenkezve beássa magát.
		_burrow((_a - 4.4) / 2.3, -470.0)
	_mark = key_at if _a < 2.8 else there
	if _a < 7.2:
		var at := Vector2(position.x, _ground - 300.0)
		if key != null:
			at = at.lerp(key_at, smoothstep(0.8, 1.7, _a) * (1.0 - smoothstep(2.6, 3.4, _a)))
		room.scene.emit({"at": at, "close": 0.84})
	else:
		beaten = true
		_body.visible = false
		room.sand.heap.z = 0.0
		room.scene.emit({})
		_do(Act.GONE)


func _drop_key() -> void:
	_hang.visible = false
	CreatureVoice.play(self, "lanc", face.position, 0.0, 1.2)
	key = key_model()
	key.scale = Vector3.ONE * 1.5
	room.stage_of(self).add_child(key)
	key_at = Vector2(position.x, _ground - 250.0)
	_key_speed = -140.0
	key.position = Vector3(key_at.x, -key_at.y, 50)
	key.reset_physics_interpolation()
	room.finds.append({"at": key_at, "high": Vector3(key_at.x, -key_at.y + 80.0, 0), "reach": 120.0, "first": true, "words": "FELVESZEM",
		"ready": func() -> bool: return key != null and key.visible and beaten, "use": func(_who: PlayerController) -> int:
			key.visible = false
			RoomWorld.keys["viztemplom"] = true
			CreatureVoice.play(self, "lanc", key_at, -2.0, 1.7)
			return 0})


# A kulcs imbolyogva lesüllyed a homokig, és ott kicsit lebegve csillog.
func _sink_key(delta: float) -> void:
	if key == null or not key.visible:
		return
	_key_speed = move_toward(_key_speed, 120.0, 170.0 * delta)
	if room.shape.at(key_at + Vector2(0, 62)) > 8.0:
		key_at += Vector2(26.0 * sin(_time * 3.4), _key_speed) * delta
	key.position = Vector3(key_at.x, -key_at.y + 4.0 * sin(_time * 3.0), 50)
	key.rotation = Vector3(0, 0.75 * sin(_time * 1.7), 0.2 * sin(_time * 2.3))
	var find: Dictionary = room.finds.back()
	find.at = key_at
	find.high = Vector3(key_at.x, -key_at.y + 80.0, 0)


# ------------------------------------------------------------------ mozgás

func _step(delta: float) -> void:
	position.x = clampf(position.x + _pace * delta, ArenaRoom.LEFT, ArenaRoom.RIGHT)
	_ground = lerpf(_ground, _floor(position.x), 1.0 - exp(-10.0 * delta))
	position.y = _ground
	# A robbanás vagy az ugrás után leesik.
	if not (act in [Act.SLEEP, Act.WAKE, Act.DIG, Act.UNDER] or act == Act.LEAVE and _a > 4.4) and (lift != 0.0 or _rise > 0.0):
		_rise -= 2300.0 * delta
		lift += _rise * delta
		if lift <= 0.0 and _rise < 0.0 and (act != Act.ERUPT or _a > 0.25):
			if _rise < -300.0:
				room.jolt.emit(7.0)
				_squat.y -= 4.0
				_throw_sand(8)
			lift = 0.0
			_rise = 0.0


func _bubbles(there: Vector2, delta: float) -> void:
	_breath -= delta
	if _breath > 0.0 or not _body.visible or position.distance_to(there) > 1700.0:
		return
	# Pihenés közben habzik a szája.
	_breath = randf_range(0.5, 1.4) * (1.6 if act == Act.SLEEP else 0.22 if act in [Act.CALM, Act.DAZED, Act.FLIPPED, Act.SPRAWL] else 1.0)
	for i in 3:
		get_tree().call_group("water_fx", "breathe", _spot_of(Vector3(randf_range(-14, 14), 64, 70)), 1.4)


# ------------------------------------------------------------------ mozdulatok
# A teste rugón dől és rogy, a lábai a talajon állnak és felváltva lépnek, az ollói rugón követik, amit el akarnak érni.

func _foot_home(side: int, i: int) -> Vector3:
	var spot: Vector3 = _rest["foot%d_%s" % [i, SIDES[side]]]
	var x := position.x + spot.x * BIG * (1.06 if act != Act.BRACE else 1.16)
	return Vector3(x, -_floor(x), DEPTH + spot.z * BIG * FLAT)


# A testtartása: merre dől (lean), mennyire ül le (squat), merre billen előre-hátra (tip), merre fordul (turn) és mennyire nyúlik meg (long).
# Minden támadásnak van nekikészülése, kitartása, csapása és kifutása; a rugók teszik hozzá a súlyát.
func _pose(delta: float) -> void:
	var run := minf(1.0, absf(_pace) / 420.0)
	_gait += absf(_pace) * delta * 0.021
	# Lépés közben ring és biccen, a mozgása felé fordulva.
	var lean := clampf(_pace / 760.0, -1.0, 1.0) * -0.09 + 0.02 * sin(_time * 1.3) + 0.035 * run * sin(_gait)
	var squat := -0.20 * run + 0.24 * run * absf(sin(_gait))
	var tip := 0.02 * sin(_time * 0.9) - 0.04 * run
	var turn := clampf(_pace / 500.0, -1.0, 1.0) * 0.26 + 0.10 * _side * (1.0 - run)
	var long := 0.010 * sin(_time * 1.7)
	# A rugók sebessége: dőlés, rogyás, billenés, fordulás.
	var fast := Vector4(1.5, 2.4, 1.5, 1.6)
	var s := 1.0 if _hand == 0 else -1.0
	match act:
		Act.SLEEP, Act.UNDER:
			squat = 0.10 * sin(_time * 1.1)
			lean = 0.03 * sin(_time * 0.8) - clampf(_pace / 470.0, -1, 1) * 0.07
			turn = clampf(_pace / 470.0, -1, 1) * 0.2
		Act.BRACE:
			var k := _a / (TODO_BRACE / _haste())
			# Hátrahúzódik, leül, remeg a feszültségtől.
			squat = -0.9 * smoothstep(0.0, 0.5, k) + 0.07 * sin(_time * 38.0) * smoothstep(0.5, 1.0, k)
			lean = _side * 0.15 * smoothstep(0.2, 0.9, k)
			turn = _side * 0.34
			long = -0.05 * smoothstep(0.4, 1.0, k)
		Act.CHARGE:
			squat = -0.35 + 0.30 * absf(sin(_gait * 1.1))
			lean = -_side * (0.16 if _ran < 2300.0 else -0.20)
			turn = _side * 0.42
			long = 0.03
		Act.SCUTTLE:
			turn = clampf(_pace / 500.0, -1.0, 1.0) * 0.38
		Act.RAISE:
			var k := smoothstep(0.0, 0.6, _a / TODO_RAISE)
			squat = 0.75 * k
			lean = s * 0.17 * k
			tip = -0.24 * k
			turn = -s * 0.20 * k
			long = 0.05 * k
		Act.SLAM:
			squat = -1.1
			lean = -s * 0.25
			tip = 0.20
			turn = s * 0.24
			fast = Vector4(3.4, 3.6, 3.4, 3.0)
		Act.STUCK:
			# Húzza, pihen, húzza: minden nekifeszülésnél hátradől.
			var pull := pow(maxf(0.0, sin(_a * TAU / 0.62 - 1.2)), 1.5)
			squat = -0.7 + 0.9 * pull
			lean = -s * 0.20 + s * 0.20 * pull
			tip = 0.14 - 0.24 * pull
			turn = s * 0.20
			fast = Vector4(2.6, 2.8, 2.6, 2.0)
		Act.SNAP:
			var k := _a / (TODO_SNAP / _haste())
			if not _struck:
				squat = -0.55 * smoothstep(0.0, 0.5, k) + 0.05 * sin(_time * 44.0) * smoothstep(0.5, 1.0, k)
				lean = s * 0.11 * smoothstep(0.1, 0.8, k)
				turn = s * 0.34 * smoothstep(0.0, 0.5, k)
				long = -0.03 * k
			else:
				squat = -0.5
				lean = s * 0.20
				turn = s * 0.12
				tip = -0.10
			fast = Vector4(2.0, 2.4, 2.0, 2.2)
		Act.SPENT:
			squat = -0.7 + 0.12 * sin(_time * 5.2)
			lean = -s * 0.13 + 0.02 * sin(_time * 5.2)
			tip = 0.08
			long = 0.018 * sin(_time * 5.2)
		Act.CLASP:
			var k := _a / (TODO_CLASP / _haste())
			if k < 1.0:
				squat = 0.35 * smoothstep(0.1, 0.8, k)
				tip = -0.26 * smoothstep(0.1, 0.8, k)
				long = 0.04 * k
			else:
				squat = -0.5
				tip = 0.24
				fast = Vector4(2.6, 3.4, 3.8, 2.6)
		Act.LOCKED:
			squat = -0.5 + 0.12 * sin(_time * 12.0)
			tip = 0.10
			lean = 0.11 * sin(_time * 6.3)
			turn = 0.20 * sin(_time * 6.3)
			fast = Vector4(2.4, 2.4, 2.0, 2.2)
		Act.BROOD:
			# Összehúzódások futnak végig rajta, mindegyiknél kilök egyet.
			var ache := pow(maxf(0.0, sin((_a - 1.1) * TAU / 0.56)), 2.0) if _a > 1.0 and _a < 3.2 else 0.0
			squat = 1.35 + 0.35 * ache
			tip = -0.85 * smoothstep(0.0, 0.7, _a) * (1.0 - smoothstep(3.3, 3.9, _a))
			long = 0.05 * ache
			turn = 0.0
		Act.SQUASH:
			squat = 1.3 if _a < 0.8 else -2.1 if _a < 1.3 else -0.6
			long = 0.06 if _a < 0.8 else 0.0
			fast.y = 2.4 if _a < 0.8 else 5.5
		Act.REACH:
			var out := _a > TODO_REACH / _haste()
			squat = 0.5 if not out else 0.1
			lean = s * (0.12 if not out else -0.20)
			tip = -0.12 if not out else 0.12
			turn = s * (-0.12 if not out else 0.38)
			fast = Vector4(1.8, 2.4, 1.8, 2.4)
		Act.GRAB:
			squat = 0.25 + 0.10 * sin(_time * 7.0)
			lean = s * 0.10 + 0.05 * sin(_time * 6.1) * (0.4 + pried)
			tip = -0.14
			turn = s * 0.16
			if _a > TODO_HOLD - 0.18:
				squat = -1.0
				lean = -s * 0.24
				tip = 0.2
				fast = Vector4(4, 4, 4, 3)
		Act.CALM:
			squat = -1.0 + 0.16 * sin(_time * 1.8)
			long = 0.022 * sin(_time * 1.8)
			lean = 0.03 * sin(_time * 0.9)
			turn = 0.14 * sin(_time * 0.55)
		Act.DAZED:
			# Körbe-körbe inog, mint aki mindjárt eldől.
			squat = -0.9 + 0.22 * sin(_time * 5.2)
			lean = 0.13 * sin(_time * 2.6)
			tip = 0.12 * cos(_time * 2.6)
			turn = 0.16 * sin(_time * 2.6 + 0.8)
		Act.FLIPPED:
			# Átfordul a hátára, és billeg rajta; a végén visszalendül.
			lean = _side * -PI * (1.0 - smoothstep(_lasts - 1.0, _lasts - 0.3, _a)) + 0.13 * sin(_time * 4.0) * smoothstep(0.5, 1.0, _a)
			tip = 0.72 * (1.0 - smoothstep(_lasts - 1.1, _lasts - 0.4, _a))
			turn = 0.10 * sin(_time * 2.1)
			squat = 0.0
			fast = Vector4(1.1, 2.4, 1.4, 1.2)
		Act.SPRAWL:
			# Féloldalra dőlt: próbál fölbillenni, de visszahuppan; a végén sikerül.
			var held := 1.0 - smoothstep(_lasts - 0.7, _lasts - 0.1, _a)
			var tries := pow(maxf(0.0, sin(_a * 2.9 - 0.6)), 3.0)
			lean = -_side * (0.66 - 0.20 * tries) * held
			tip = -0.62 * held
			squat = (-0.9 + 0.5 * tries) * held
			turn = -_side * 0.16 * held
			fast = Vector4(1.7, 2.4, 1.7, 1.6)
		Act.DIG, Act.LEAVE:
			var k := _a / TODO_DIG if act == Act.DIG else (_a - 4.4) / 2.3
			if k > 0.0:
				# A hátsójával előre, ide-oda billegve fúrja be magát.
				var wriggle := smoothstep(0.02, 0.2, k) * (1.0 - smoothstep(0.85, 1.05, k))
				lean = 0.19 * sin(_a * 9.5) * wriggle
				tip = -0.22 * wriggle
				turn = 0.20 * cos(_a * 9.5) * wriggle
				squat = -0.3 * wriggle
			else:
				# Szégyelli magát: összehúzódik, és elfordul.
				squat = -0.6 + 0.10 * sin(_time * 3.4)
				turn = -_side * 0.30 * smoothstep(2.4, 3.2, _a)
				tip = 0.14
			fast = Vector4(2.6, 2.4, 2.0, 2.6)
		Act.ERUPT:
			long = 0.10 if _rise > 0.0 else 0.0
			tip = -0.22 if _rise > 0.0 else 0.06
			lean = 0.05 * sin(_time * 9.0)
			turn = 0.0
		Act.FRENZY:
			var k := fposmod(_a, TODO_BLOW / _haste()) / (TODO_BLOW / _haste())
			var back := k < 0.5
			squat = 0.45 if back else -0.9
			lean = s * (0.20 if back else -0.24)
			tip = -0.18 if back else 0.18
			turn = s * (-0.26 if back else 0.34)
			fast = Vector4(3.2, 3.2, 3.0, 3.2)
		Act.POUNCE:
			var k := _a / (TODO_CROUCH / _haste())
			if not _leapt:
				squat = -1.9 * smoothstep(0.0, 0.7, k) + 0.09 * sin(_time * 40.0) * smoothstep(0.6, 1.0, k)
				tip = 0.10
				long = -0.10 * smoothstep(0.2, 0.9, k)
				turn = _side * 0.16
			else:
				squat = 0.0
				tip = -0.34 if _rise > 0.0 else 0.10
				lean = -signf(_pace) * 0.12
				long = 0.05 if _rise > 0.0 else 0.0
				turn = signf(_pace) * 0.22
		Act.WAKE:
			squat = 0.55 if _struck else -0.2
			tip = -0.30 if _struck else -0.10
			long = 0.04 if _struck else 0.0
			turn = 0.0
			lean = 0.02 * sin(_time * 1.3) + (0.03 * sin(_time * 50.0) if _struck and _a < 9.0 else 0.0)
	# Az utolsó csíkban, a vége felé már látszik rajta a fáradtság.
	if weary():
		squat -= 0.35
		lean += 0.05 * sin(_time * 3.1)
	if delta > 0.0:
		_roll = DeepFrog._spring(_roll, lean, fast.x, 0.55, delta)
		_squat = DeepFrog._spring(_squat, squat, fast.y, 0.45, delta)
		_tip = DeepFrog._spring(_tip, tip, fast.z, 0.6, delta)
		_yaw = DeepFrog._spring(_yaw, turn, fast.w, 0.65, delta)
		_stretch = DeepFrog._spring(_stretch, long, 3.0, 0.30, delta)
		_swing = DeepFrog._spring(_swing, clampf(-_pace * 0.0009, -0.8, 0.8) - _roll.x, 1.1, 0.2, delta)
	if is_awake():
		_awake = move_toward(_awake, 1.0, delta * 2.0)
		_lids = [1.0, 1.0]
	var up := lift + _squat.x * 42.0 + (2.5 * sin(_time * 1.7) if act != Act.FLIPPED else 0.0)
	_rage = move_toward(_rage, 1.0 if stage >= BARS - 1 and act != Act.LEAVE else 0.0, delta * 0.4)
	# A közepe körül dől; fölfordulva a háta ér le.
	var turned := Basis(Vector3.UP, _yaw.x) * Basis(Vector3.RIGHT, _tip.x) * Basis(Vector3.BACK, _roll.x)
	var tall := clampf(_stretch.x, -0.22, 0.22)
	var base := Basis.from_scale(Vector3(1, 1, FLAT)) * turned * Basis.from_scale(Vector3(1.0 - 0.55 * tall, 1.0 + tall, 1.0) * BIG)
	_body.transform = Transform3D(base, Vector3(position.x, -_ground + up + 74.0 * BIG, DEPTH) - base * MIDDLE)
	_set_moved("body", Transform3D.IDENTITY)
	_arms(delta)
	_legs(delta)
	_face(delta)
	for i in _plates.size():
		_plates[i].transform = Transform3D.IDENTITY
	_hang.position = Vector3(0, 84, 74)
	_hang.rotation = Vector3(0, 0, _swing.x if act != Act.FLIPPED else PI - 0.2 * sin(_time * 3.0))
	face.position = _spot_of(Vector3(0, 84, 40) if act != Act.UNDER else Vector3(0, 112, 60))
	core.position = _spot_of(Vector3(0, 34, 6))
	pincer.position = claw(_hand)
	# Ahol épp a legjobban fogja a penge, ott izzik.
	_glint.visible = (is_open() or act == Act.UNDER) and _body.visible
	match act:
		Act.FLIPPED, Act.SPRAWL:
			_glint.position = Vector3(0, 30, 30)
		Act.STUCK, Act.SPENT, Act.LOCKED:
			_glint.position = (_claws[_hand].at as Vector3) + Vector3(0, 0, 40)
		Act.UNDER:
			_glint.position = Vector3(0, 112, 92)
		_:
			_glint.position = Vector3(0, 86, 92)
	_glint.scale = Vector3.ONE * (74.0 + 12.0 * sin(_time * 10.0)) * (1.5 if act in [Act.FLIPPED, Act.SPRAWL] else 1.0)
	_ember.position = Vector3(0, 30, 14)
	_ember.scale = Vector3.ONE * (62.0 + 7.0 * sin(_time * 4.4) + 40.0 * _core_hurt)
	_ember.visible = _awake > 0.5 and _body.visible and lift > -60.0
	var light := room.light_at(Vector3(position.x, -_ground + 200.0, 0.0))
	room.spray.lit(room.light_at(Vector3(position.x, -_ground + 60.0, 0.0)))
	room.sand.ember = Vector4(core.position.x, -core.position.y, (0.75 + 0.5 * _core_hurt + 0.5 * _rage) if _ember.visible else 0.0, 0)
	_look.set_shader_parameter("light", Vector3(maxf(light.r, 0.46), maxf(light.g, 0.50), maxf(light.b, 0.56)))
	_look.set_shader_parameter("flash", minf(0.8, _flash / 0.22 * 0.7))
	_look.set_shader_parameter("awake", _awake)
	_look.set_shader_parameter("rage", _rage * (0.8 + 0.2 * sin(_time * 7.0)))
	_small_look.set_shader_parameter("light", Vector3(maxf(light.r, 0.50), maxf(light.g, 0.54), maxf(light.b, 0.58)))
	# A mag lüktet; ha bántják, összerándul.
	var beat := pow(0.5 + 0.5 * sin(_time * 4.4), 3.0)
	_turned("core", Basis.from_scale(Vector3.ONE * (1.0 + 0.09 * beat * _awake - 0.22 * _core_hurt)))


## Az utolsó csík vége felé már alig vonszolja magát.
func weary() -> bool:
	return stage >= BARS - 1 and life < TODO_LIFE * 0.45 and is_awake()


func _set_moved(bone: String, moved: Transform3D) -> void:
	_moved[bone] = moved
	var which: int = _bones[bone]
	_frame.set_bone_pose(which, Transform3D(moved.basis, moved * (_rest[bone] as Vector3)))


func _turned(bone: String, turn: Basis) -> void:
	var joint: Vector3 = _rest[bone]
	_set_moved(bone, Transform3D(turn, joint - turn * joint))


# Két csont a és e között; a hajlata a bend irányába áll. Visszaadja, hová ért a vége.
func _reach_out(first: String, second: String, last: Vector3, to: Vector3, bend: Vector3) -> Vector3:
	var a: Vector3 = _rest[first]
	var m: Vector3 = _rest[second]
	var one := a.distance_to(m)
	var two := m.distance_to(last)
	var way := to - a
	var far := clampf(way.length(), absf(one - two) + 4.0, one + two - 0.6)
	way = way.normalized()
	var at := a + way * far
	var along := (one * one - two * two + far * far) / (2.0 * far)
	var out := (bend - way * bend.dot(way)).normalized()
	var knee := a + way * along + out * sqrt(maxf(0.0, one * one - along * along))
	var rest_out := (m - a) - (last - a).normalized() * (m - a).dot((last - a).normalized())
	var upper := DeepFrog._axes(knee - a, out) * DeepFrog._axes(m - a, rest_out).inverse()
	var fore := DeepFrog._axes(at - knee, out) * DeepFrog._axes(last - m, rest_out).inverse()
	_set_moved(first, Transform3D(upper, a - upper * a))
	_set_moved(second, Transform3D(fore, knee - fore * m))
	return at


func _arms(delta: float) -> void:
	for which in 2:
		var s := 1.0 if which == 0 else -1.0
		var who := SIDES[which]
		var g := GIRTH[which]
		var busy := which == _hand
		var sway := _time * 1.5 + which * 1.9
		# Nyugalomban maga előtt tartja őket, mint egy bokszoló.
		var to := Vector3(s * (150 + 6 * sin(sway)), 96 + 9 * sin(sway * 0.8), 56)
		var way := Vector3(s * 0.45, 0.9, 0.0)
		var open := 0.25 + 0.15 * sin(sway * 1.3)
		var quick := 1.7
		if weary() and which == 1:
			# A bal ollóját már csak húzza maga után.
			to = Vector3(s * 158, 14 + 3 * sin(sway), 56)
			way = Vector3(s * 0.8, -0.6, 0)
			open = 0.35
		if absf(_pace) > 260.0:
			# Futás közben lengenek, kicsit lemaradva.
			to += Vector3(-_pace * 0.02, 10.0 * sin(_gait + which * PI), 0)
		match act:
			Act.SLEEP:
				to = Vector3(s * 62, -70, 8)
				way = Vector3(-s * 0.1, -1, 0)
				open = -0.1
			Act.WAKE, Act.ERUPT:
				# Égnek emeli mindkettőt; kiásás közben rájuk támaszkodva tolja föl magát.
				var up := _struck or act == Act.ERUPT and _rise > -300.0
				to = Vector3(s * (128 + 8 * sin(_time * 21.0 + which)), 176 + 6 * sin(_time * 17.0 + which), 46) if up else Vector3(s * 150, 26 - lift * 0.10, 40)
				way = Vector3(s * 0.28, 1, 0) if up else Vector3(s * 0.55, -0.85, 0)
				open = (0.75 + 0.45 * sin(_time * 19.0 + which * 2.0)) if up else 0.1
				quick = 3.2
				# Amíg a homok alatt van, nem lóg ki; az első lökésnél töri át.
				var out := smoothstep(ASLEEP + 2.0, ASLEEP + 60.0, lift)
				if act == Act.WAKE and out < 1.0:
					to = Vector3(s * 62, -70, 8).lerp(to, out)
					way = Vector3(-s * 0.1, -1, 0).lerp(way, out)
			Act.RAISE:
				if busy:
					# Magasra húzza, hátrafeszíti, és a csúcson megremeg.
					var k := _a / (TODO_RAISE / _haste())
					to = Vector3(s * lerpf(128, 84, smoothstep(0.0, 0.7, k)), 186 + 2.5 * sin(_time * 46.0) * smoothstep(0.6, 1.0, k), 44)
					way = Vector3(s * 0.25, 1, 0).lerp(Vector3(-s * 0.42, 1, 0), smoothstep(0.2, 0.8, k))
					open = lerpf(1.0, -0.1, smoothstep(0.45, 0.75, k))
					quick = 2.6
				else:
					# A másikkal megtámaszkodik.
					to = Vector3(s * 166, 30, 56)
					way = Vector3(s * 0.7, -0.7, 0)
			Act.SLAM, Act.STUCK:
				if busy:
					# Lambyn át ívben le, a homokba.
					var down := Vector2(_mark.x, _ground - 46.0)
					to = _to_body(_mark.lerp(down, smoothstep(0.08, 0.24, _a)) if act == Act.SLAM else down)
					way = Vector3(s * 0.55, 0.3, 0).lerp(Vector3(s * 0.38, -1, 0), smoothstep(0.03, 0.2, _a) if act == Act.SLAM else 1.0)
					open = -0.12
					quick = 7.0
			Act.REACH:
				if busy:
					var k := _a / (TODO_REACH / _haste())
					to = Vector3(s * 168, 118, 56).lerp(_to_body(_mark), 0.3) if k < 1.0 else _to_body(_mark)
					way = _to_body(_mark) - (_rest["upper_" + who] as Vector3)
					open = (1.15 + 0.25 * sin(_time * 24.0)) if k < 1.35 else -0.1
					quick = 2.6 if k < 1.0 else 6.4
			Act.GRAB:
				if busy:
					# Magasra tartja, és rázza.
					to = Vector3(s * (150 + 10 * sin(_time * 6.0)), 168 + 6 * sin(_time * 7.3), 50)
					way = Vector3(s * 0.5, 0.9, 0)
					open = 0.20 + 0.85 * pried + 0.05 * sin(_time * 40.0) * pried
					quick = 2.2
					if _a > TODO_HOLD - 0.55:
						# Meglendíti, aztán a földhöz vágja.
						var down := _a > TODO_HOLD - 0.18
						to = Vector3(s * 176, 8, 56) if down else Vector3(s * 92, 190, 46)
						way = Vector3(s * 0.5, -1, 0) if down else Vector3(-s * 0.2, 1, 0)
						quick = 7.0 if down else 3.0
				else:
					to = Vector3(s * 164, 40 + 8 * sin(_time * 5.0), 56)
					way = Vector3(s * 0.9, -0.2, 0)
					open = 0.5 + 0.5 * sin(_time * 11.0)
			Act.SNAP:
				var k := _a / (TODO_SNAP / _haste())
				var from: Vector3 = _rest["upper_" + who]
				if busy:
					var aim_at := (_to_body(_mark) - from) * Vector3(1, 1, 0)
					aim_at = aim_at.normalized()
					# Nyugtában kinyúl, hátrahúzza magához, és remegve feszíti; lövéskor előrelök, aztán visszapattan.
					var pulled := 128.0 - 42.0 * smoothstep(0.35, 0.95, k) if not _struck else 150.0
					to = from + aim_at * pulled + Vector3(0, 14, 0)
					to.z = 56
					to += Vector3(sin(_time * 53.0), cos(_time * 47.0), 0) * 2.2 * smoothstep(0.5, 1.0, k) * (0.0 if _struck else 1.0)
					way = aim_at
					open = 1.55 * smoothstep(0.05, 0.45, k) if not _struck else -0.14
					quick = 3.0 if not _struck else 9.0
				else:
					to = Vector3(s * 160, 22, 56)
					way = Vector3(s * 0.6, -0.8, 0)
			Act.SPENT:
				if busy:
					# Kifáradt: lóg, remeg, és buborékol.
					to = Vector3(s * 172, 24 + 4 * sin(_time * 5.2), 58)
					way = Vector3(s * 0.85, -0.55, 0)
					open = 0.45 + 0.07 * sin(_time * 27.0)
					quick = 1.5
			Act.CLASP:
				var k := _a / (TODO_CLASP / _haste())
				var spot := _to_body(_mark)
				if k < 1.0:
					# Kitárja mindkettőt Lamby két oldalán.
					var wide := lerpf(70.0, 142.0, smoothstep(0.1, 0.7, k))
					to = Vector3(spot.x + s * wide, spot.y + 6.0 * sin(_time * 30.0 + which) * smoothstep(0.6, 1.0, k), 56)
					way = Vector3(s * 0.15, 1, 0).lerp(Vector3(-s, 0.25, 0), smoothstep(0.3, 0.85, k))
					open = 1.25
					quick = 2.8
				else:
					to = Vector3(spot.x + s * 40.0, spot.y, 56)
					way = Vector3(-s, 0.05, 0)
					open = 0.1
					quick = 7.5
			Act.LOCKED:
				var spot := _to_body(_mark + position)
				var tug := 7.0 * sin(_time * 12.6) + 5.0 * sin(_time * 31.0)
				to = Vector3(spot.x + s * 44.0 + tug, lerpf(spot.y, 62.0, smoothstep(0.0, 1.2, _a)) + 4.0 * sin(_time * 12.6 + which * PI), 58)
				way = Vector3(-s, 0.10 * s, 0)
				open = 0.18
				quick = 5.0
				if _a > _lasts - 0.22:
					to.x += s * 70.0
					open = 0.8
			Act.BRACE, Act.CHARGE:
				# Az elöl lévő ollóját pajzsnak tartja maga elé.
				var leads := s == _side
				to = Vector3(s * (176 if leads else 120), 66 if leads else 104, 56)
				way = Vector3(s, 0.35 if leads else 1.1, 0)
				open = 0.05
			Act.BROOD:
				to = Vector3(s * 168, 40 + 5 * sin(_time * 11.0), 58)
				way = Vector3(s * 0.5, -0.85, 0)
				open = 0.3
				quick = 2.4
			Act.FRENZY:
				var k := fposmod(_a, TODO_BLOW / _haste()) / (TODO_BLOW / _haste())
				if busy:
					if k < 0.5:
						to = Vector3(s * 92, 188, 50)
						way = Vector3(-s * 0.35, 1, 0)
						open = 0.9 * (1.0 - smoothstep(0.2, 0.45, k))
						quick = 4.4
					else:
						var down := Vector2(_mark.x, _ground - 50.0)
						to = _to_body(_mark.lerp(down, smoothstep(0.56, 0.74, k)))
						way = Vector3(s * 0.5, 0.3, 0).lerp(Vector3(s * 0.3, -1, 0), smoothstep(0.50, 0.70, k))
						open = -0.1
						quick = 7.5
				else:
					to = Vector3(s * 150, 60, 56)
					way = Vector3(s * 0.8, 0.2, 0)
					quick = 3.0
			Act.POUNCE:
				if not _leapt:
					# Maga mellé szorítja, és a földre támaszkodik.
					to = Vector3(s * 138, 34, 56)
					way = Vector3(s * 0.35, -0.9, 0)
					open = 0.0
				else:
					to = Vector3(s * (120 if _rise > 0.0 else 170), 178 if _rise > 0.0 else 120, 50)
					way = Vector3(s * 0.4, 1, 0) if _rise > 0.0 else Vector3(s, 0.5, 0)
					open = 1.2
					quick = 3.4
			Act.SPRAWL:
				if s == _side:
					# Ezzel próbálja föltolni magát.
					var tries := pow(maxf(0.0, sin(_a * 2.9 - 0.6)), 3.0)
					to = _to_body(Vector2(position.x + s * (370.0 + 40.0 * tries), _ground - 40.0))
					way = Vector3(s * 0.9, 0.35, 0)
					open = 0.1
					quick = 2.4
				else:
					to = Vector3(s * (150 + 22 * sin(_time * 5.3)), 130 + 26 * sin(_time * 4.1), 56)
					way = Vector3(s, 0.6 * sin(_time * 5.3), 0)
					open = 0.5 + 0.5 * sin(_time * 9.0)
			Act.SQUASH:
				to = Vector3(s * 168, 60 if _a < 0.8 else 120, 56)
				way = Vector3(s, 0.3, 0)
				open = 0.6
			Act.FLIPPED:
				to = Vector3(s * (150 + 16 * sin(_time * 7.0 + which)), 120 + 24 * sin(_time * 5.0 + which * 2.0), 56)
				way = Vector3(s, 0.5 * sin(_time * 5.0 + which), 0)
				open = 0.5 + 0.5 * sin(_time * 9.0 + which)
			Act.DAZED:
				to = Vector3(s * 150 + 12 * sin(_time * 2.6), 24 + 7 * sin(_time * 2.6 + which * 2.0), 58)
				way = Vector3(s * 0.9, -0.5 + 0.15 * sin(_time * 2.6), 0)
				open = 0.5 + 0.1 * sin(_time * 5.2 + which)
				quick = 1.3
			Act.CALM:
				# A balja falatokat emelget a szájához; a jobbja hol letámaszkodik, hol megtörli vele a szemét.
				if which == 1:
					var bites := pow(maxf(0.0, sin(_time * 2.6)), 0.7)
					to = Vector3(s * lerpf(116, 58, bites), lerpf(30, 60, bites), 76)
					way = Vector3(-s, 0.25 - 0.5 * (1.0 - bites), 0)
					open = 0.30 * (1.0 - bites) + 0.10 * absf(sin(_time * 9.0)) * bites
				else:
					var wipes := smoothstep(0.35, 0.6, sin(_time * 0.9))
					to = Vector3(s * 138, 26, 60).lerp(Vector3(s * (72 + 9 * sin(_time * 7.0)), 96 + 7 * cos(_time * 7.0), 84), wipes)
					way = Vector3(s * 0.5, -0.8, 0).lerp(Vector3(-s, 0.35, 0), wipes)
					open = 0.1
			Act.DIG:
				# Lapátol velük, aztán a végén ezeket is behúzza a homok alá.
				var k := _a / TODO_DIG
				to = Vector3(s * (142 + 24 * sin(_time * 12.0 + which * PI)), 24 + 22 * cos(_time * 12.0 + which * PI) - lift * 0.18, 50)
				way = Vector3(s * 0.5, -1, 0)
				open = 0.5
				quick = 4.0
				if k > 0.66:
					to = Vector3(s * 62, -70, 8)
					way = Vector3(-s * 0.1, -1, 0)
					open = 0.0
					quick = 2.6
			Act.UNDER:
				to = Vector3(s * 62, -70, 6)
				way = Vector3(-s * 0.1, -1, 0)
				open = 0.0
			Act.LEAVE:
				# Eltakarja magát.
				to = Vector3(s * 60, 66, 84)
				way = Vector3(-s, 0.35, 0)
				open = 0.0
				if _a > 5.6:
					to = Vector3(s * 60, -60, 10)
					way = Vector3(0, -1, 0)
		var hand: Dictionary = _claws[which]
		if delta > 0.0:
			var w := TAU * quick
			hand.speed = (hand.speed + (to - hand.at) * w * w * delta) / (1.0 + 2.0 * 0.7 * w * delta + w * w * delta * delta)
			hand.at += hand.speed * delta
			hand.way = (hand.way as Vector3).slerp(way.normalized(), 1.0 - exp(-quick * 3.0 * delta)) if (hand.way as Vector3).dot(way.normalized()) > -0.99 else way.normalized()
			hand.open = lerpf(hand.open, open, 1.0 - exp(-quick * 5.0 * delta))
		var aim: Vector3 = hand.way
		var wrist := _reach_out("upper_" + who, "fore_" + who, _rest["palm_" + who], hand.at - aim * PALM * g, Vector3(s * 0.9, -0.5 if aim.y > 0.0 else 0.8, 0.5))
		# Ahová a karja elér; a tényleges közepe ehhez igazodik.
		hand.at = wrist + aim * PALM * g
		var up_ := Vector3(-aim.y, aim.x, 0.0) * s
		var turn := DeepFrog._axes(aim, up_) * DeepFrog._axes(Vector3(s, 0, 0), Vector3.UP).inverse()
		_set_moved("palm_" + who, Transform3D(turn, wrist - turn * (_rest["palm_" + who] as Vector3)))
		var joint: Vector3 = _rest["claw_" + who]
		var wide := Basis(Vector3.BACK, s * (0.62 * (hand.open as float) - 0.10))
		_set_moved("claw_" + who, (_moved["palm_" + who] as Transform3D) * Transform3D(wide, joint - wide * joint))


func _legs(delta: float) -> void:
	var inside := _body.transform.affine_inverse()
	var loose := act == Act.FLIPPED or lift > 30.0
	# Beásva a lábai laposan a teste alá húzódnak; ásás közben körözve lapátolnak.
	var tuck := smoothstep(-70.0, -185.0, lift) if not loose else 0.0
	var digs := act == Act.DIG and _a < TODO_DIG or act == Act.LEAVE and _a > 4.4 and _a < 6.5 or act == Act.WAKE and lift < -4.0 and lift > ASLEEP + 4.0
	for one in _feet:
		var side: int = one.side
		var i: int = one.i
		var s := 1.0 if side == 0 else -1.0
		var who := SIDES[side]
		var at: Vector3
		var bend := Vector3(s * 0.35, 1, 0)
		var spot: Vector3 = _rest["foot%d_%s" % [i, who]]
		var up_side := act == Act.SPRAWL and s != _side
		if act in [Act.POUNCE, Act.ERUPT] and lift > 30.0:
			# Ugrás: elrugaszkodva kinyúlnak utána, esés közben szétterülve készülnek a földet érésre.
			var rising := smoothstep(-200.0, 500.0, _rise)
			at = spot + Vector3(s * 24, 20 + 5 * sin(_time * 11.0 + i), 0).lerp(Vector3(-s * 34, -30 - 5 * i, 0), rising)
			one.at = _body.transform * at
			one.t = 1.0
		elif loose or up_side:
			# A levegőben kalimpál; hol vadabbul, hol kifáradva.
			var mad := 0.45 + 0.55 * absf(sin(_time * 1.3))
			var beat := _time * 9.0 + i * 1.1 + side * 2.0
			at = spot + Vector3(s * 18 * sin(beat) * mad, 26 + 24 * cos(beat) * mad, 0)
			one.at = _body.transform * at
			one.t = 1.0
		else:
			# Lép, ha a helye nagyon elmaradt; a szomszédja addig áll. Az elöl lévő oldal messzebbre nyúl és húz, a hátsó tol.
			var leads := signf(_pace) == s and absf(_pace) > 60.0
			var goal := _foot_home(side, i) + Vector3(_pace * (0.17 if leads else 0.11), 0, 0)
			var wait := 46.0 + 9.0 * ((i * 2 + side) % 4)
			if one.t >= 1.0 and absf(goal.x - (one.at as Vector3).x) > wait and not _feet.any(func(other: Dictionary) -> bool: return other.t < 0.55 and (other.side == side and absi(other.i - i) == 1 or other.side != side and other.i == i)):
				one.from = one.at
				one.to = goal
				one.t = 0.0
			if one.t < 1.0:
				one.t = minf(1.0, one.t + delta * lerpf(4.2, 11.0, minf(1.0, absf(_pace) / 700.0)))
				one.to = goal
				# Gyorsan fölkapja, ívben viszi, és határozottan leteszi.
				var go := smoothstep(0.08, 0.92, one.t)
				one.at = (one.from as Vector3).lerp(one.to, go) + Vector3(0, lerpf(44.0, 66.0, minf(1.0, absf(_pace) / 500.0)) * sin(PI * pow(one.t, 0.8)), 0)
				if one.t >= 1.0:
					if absf(_pace) > 300.0:
						room.jolt.emit(1.2)
					if absf(_pace) > 120.0:
						room.spray.fling((one.at as Vector3) + Vector3(0, 16, 0), 1, Vector3(-signf(_pace) * 30.0, 90, 0), 36.0, 10.0)
			at = inside * (one.at as Vector3)
			if digs:
				var beat := _time * 13.0 + i * 1.7 + side * PI
				at = at.lerp(spot + Vector3(s * (6 + 22 * sin(beat)), 10 + 20 * cos(beat), 0), 0.75)
				one.at = _foot_home(side, i)
				one.t = 1.0
			if tuck > 0.0:
				at = at.lerp(Vector3(s * (78 + 4 * i), -95, spot.z * 0.6), tuck)
				bend = bend.lerp(Vector3(s * 0.4, -0.6, 0), tuck)
				one.at = _foot_home(side, i)
				one.t = 1.0
		_reach_out("hip%d_%s" % [i, who], "knee%d_%s" % [i, who], _rest["foot%d_%s" % [i, who]], at, bend)


func _face(delta: float) -> void:
	# A szemei külön-külön figyelik Lambyt; kábultan karikáznak. Alvás közben lesimulnak.
	var player := room.player()
	var gaze := Vector2.ZERO
	if player != null:
		gaze = (player.global_position - _spot_of(Vector3(0, 110, 50))).limit_length(700.0) / 700.0
	for side in 2:
		var s := 1.0 if side == 0 else -1.0
		var turn := Vector3(0.25 * gaze.y, 0.45 * gaze.x, -0.28 * gaze.x + 0.05 * sin(_time * 2.1 + side))
		if act in [Act.DAZED, Act.FLIPPED, Act.SPRAWL]:
			turn = Vector3(0.35 * sin(_time * 6.0 + side * 2.0), 0.3 * cos(_time * 6.0), 0.4 * cos(_time * 6.0 + side * 2.0))
		elif act == Act.BRACE:
			turn.x += 0.35
		elif act == Act.UNDER:
			# Periszkóp: fölnyújtja, és körbejár vele.
			turn = Vector3(-0.35 + 0.2 * gaze.y, 0.8 * gaze.x + 0.3 * sin(_time * 2.3 + side * 1.7), -0.2 * gaze.x + s * 0.10 * sin(_time * 1.9 + side))
		elif act == Act.WAKE and not _struck:
			# Fölébredve előbb körülnéz.
			turn = Vector3(-0.1, 0.9 * sin(_time * 3.4 + side * 1.2), 0.2 * sin(_time * 3.4))
		turn.x += 1.2 * _wince
		turn = turn.lerp(Vector3(0.9, 0, -s * 0.5), 1.0 - minf(_awake, _lids[side]))
		_turned("eye_" + SIDES[side], Basis.from_euler(turn))
	# A csápjai tapogatóznak: minden íz késve követi az előzőt.
	for side in 2:
		var s := 1.0 if side == 0 else -1.0
		var base: Transform3D = _moved["body"]
		for i in 3:
			var bone := "horn%d_%s" % [i, SIDES[side]]
			var late := _time * 1.7 - i * 0.8 + side * 1.3
			var joint: Vector3 = _rest[bone]
			var bend := Basis.from_euler(Vector3(0.16 * sin(late * 0.8), 0, s * (0.14 * sin(late) - 0.05 * i) + _pace * 0.00035 - _roll.y * 0.02 + (0.5 * s if act in [Act.BRACE, Act.CHARGE] and i == 0 else 0.0) * -1.0))
			base = base * Transform3D(bend, joint - bend * joint)
			_set_moved(bone, base)
	var chews := 0.10 * sin(_time * 3.0)
	match act:
		Act.CALM:
			chews = 0.34 * sin(_time * 9.0)
		Act.WAKE:
			chews = 0.7 + 0.1 * sin(_time * 40.0) if _struck else 0.0
		Act.RAISE, Act.BRACE, Act.REACH, Act.ERUPT, Act.DAZED, Act.FLIPPED, Act.SNAP, Act.CLASP, Act.FRENZY, Act.POUNCE, Act.SPRAWL, Act.SPENT:
			chews = 0.55 + 0.08 * sin(_time * 30.0)
	_jaw = DeepFrog._spring(_jaw, chews, 5.0, 0.5, delta) if delta > 0.0 else Vector2(chews, 0)
	for side in 2:
		_turned("jaw_" + SIDES[side], Basis(Vector3.BACK, (1.0 if side == 0 else -1.0) * _jaw.x) * Basis(Vector3.UP, (1.0 if side == 0 else -1.0) * _jaw.x * 0.5))


func _build() -> void:
	room.stage_of(self).add_child(_body)
	_look = ShaderMaterial.new()
	_look.shader = SKIN
	_look.set_shader_parameter("skin", COLORS)
	_look.set_shader_parameter("relief", RELIEF)
	var ink_line := ShaderMaterial.new()
	ink_line.shader = DeepFrog.LINE
	ink_line.set_shader_parameter("width", 0.6)
	_look.set_meta("line", ink_line)
	# A kicsinyek ugyanazt a festést viselik, de nem villannak föl vele együtt.
	_small_look = _look.duplicate()
	var thin := ink_line.duplicate() as ShaderMaterial
	thin.set_shader_parameter("width", 0.28)
	_small_look.set_meta("line", thin)
	_rest = SHAPE.get_meta("joints")
	for bone: String in _rest:
		_bones[bone] = _frame.add_bone(bone)
		_frame.set_bone_rest(_bones[bone], Transform3D(Basis.IDENTITY, _rest[bone]))
	_frame.reset_bone_poses()
	_body.add_child(_frame)
	for part: Array in [[SHAPE, _look], [EDGE, _look.get_meta("line")]]:
		var hide := MeshInstance3D.new()
		hide.mesh = part[0]
		hide.material_override = part[1]
		hide.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		hide.custom_aabb = AABB(Vector3(-340, -120, -160), Vector3(680, 480, 320))
		_frame.add_child(hide)
		hide.skeleton = NodePath("..")
	for i in 3:
		var plate := Node3D.new()
		for part: Array in [[PLATES[i], _look], [PLATE_EDGES[i], _look.get_meta("line")]]:
			var stone := MeshInstance3D.new()
			stone.mesh = _unboned(part[0])
			stone.material_override = part[1]
			stone.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			plate.add_child(stone)
		_body.add_child(plate)
		_plates.append(plate)
	_body.add_child(_hang)
	# A lánc, amin a kulcs lóg.
	var ink := SolidMesh.new()
	ink.smooth = true
	for k in 5:
		var line := PackedVector3Array()
		var fat := PackedFloat32Array()
		var flat := Vector3.RIGHT if k % 2 else Vector3(0.25, 0, 0.97)
		for q in 11:
			var a := TAU * q / 10.0
			line.append(Vector3(0, -2.0 - k * 5.2 + cos(a) * 3.8, 0) + flat * sin(a) * 2.3)
			fat.append(1.0)
		ink.tube(line, fat, Color(0.62, 0.50, 0.34), Color(0.80, 0.68, 0.48), 5)
	_piece(ink, _hang, _shiny(Vector3(0.7, 0.7, 0.68)))
	var toy := key_model()
	toy.scale = Vector3.ONE * 0.62
	toy.position = Vector3(0, -46, 0)
	_hang.add_child(toy)
	_glint = SoftGlow.new(Color(1.0, 0.70, 0.32), 70.0, 0.8)
	_body.add_child(_glint)
	_ember = SoftGlow.new(Color(1.0, 0.36, 0.10), 60.0, 0.9)
	_body.add_child(_ember)
	face.reach = 140.0
	face.live = func() -> bool: return is_awake() and not act in [Act.FLIPPED, Act.DIG, Act.SPRAWL, Act.LOCKED] and lift > BURIED - 60.0
	face.struck = _cut
	core.reach = 84.0
	core.live = func() -> bool: return is_awake() and not act in [Act.DIG, Act.UNDER, Act.SCUTTLE, Act.DAZED, Act.CALM]
	core.struck = _cut_core
	pincer.reach = 120.0
	pincer.live = func() -> bool: return act in [Act.STUCK, Act.SPENT, Act.LOCKED]
	pincer.struck = _cut_pincer
	for one: Spot in [face, core, pincer]:
		room.add_child(one)


# A páncél nem hajlik: a csontsúlyok nélkül használja.
static func _unboned(mesh: ArrayMesh) -> ArrayMesh:
	var parts := mesh.surface_get_arrays(0)
	parts[Mesh.ARRAY_BONES] = null
	parts[Mesh.ARRAY_WEIGHTS] = null
	var plain := ArrayMesh.new()
	plain.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, parts, [], {}, Mesh.ARRAY_CUSTOM_RGB_FLOAT << Mesh.ARRAY_FORMAT_CUSTOM0_SHIFT if parts[Mesh.ARRAY_CUSTOM0] != null else 0)
	return plain


static func _piece(ink: SolidMesh, parent: Node3D, look: ShaderMaterial) -> void:
	var node := MeshInstance3D.new()
	node.mesh = ink.mesh()
	node.material_override = look
	node.material_overlay = look.get_meta("line")
	node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	parent.add_child(node)


static func _shiny(light: Vector3) -> ShaderMaterial:
	var look := DeepFrog.skin()
	look.set_meta("line", look.next_pass)
	look.next_pass = null
	look.set_shader_parameter("light", light)
	return look


## A víztemplom kulcsa: aranyozott szár, csepp alakú fej, benne kék kő.
static func key_model() -> Node3D:
	var all := Node3D.new()
	var gold := Color(0.95, 0.70, 0.26)
	var ink := SolidMesh.new()
	ink.smooth = true
	var bow := PackedVector3Array()
	var fat := PackedFloat32Array()
	for i in 25:
		var a := TAU * i / 24.0
		bow.append(Vector3(sin(a) * 13.0 * pow(0.5 - 0.5 * cos(a), 0.55), 20.0 + cos(a) * 17.0, 0))
		fat.append(2.6)
	ink.tube(bow, fat, gold, gold, 8)
	ink.tube(PackedVector3Array([Vector3(0, 4, 0), Vector3(0, -30, 0)]), PackedFloat32Array([2.9, 2.5]), gold, gold.darkened(0.12), 9)
	for y: float in [3.0, -3.0, -31.0]:
		ink.ball(Vector3(0, y, 0), Vector3(4.6, 2.6, 4.6), gold.lightened(0.12), 10, 6)
	for one: Vector3 in [Vector3(-14, 12, 5), Vector3(-21, 8, 4), Vector3(-27, 13, 5)]:
		ink.box(Vector3(one.y * 0.5, one.x - one.z * 0.5, 0), Vector3(one.y, one.z, 3.6), gold, gold.darkened(0.15))
	ink.ball(Vector3(0, 15.5, 0), Vector3(6.0, 7.5, 4.0), Color(0.30, 0.86, 1.0, 0.0), 12, 8)
	_piece(ink, all, _shiny(Vector3(0.78, 0.74, 0.62)))
	var glow := SoftGlow.new(Color(0.45, 0.88, 1.0), 120.0, 0.55)
	glow.position = Vector3(0, 10, -6)
	all.add_child(glow)
	return all
