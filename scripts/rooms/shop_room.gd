class_name ShopRoom
extends LevelRoom
## A bolt belseje. Itt Lamby nem oldalnézetben fut, hanem ferdén fölülről látszik, és a padlón
## minden irányba járhat. Elöl az eladónő árul, a boltív mögött a férje kovácsol a bolt zenéjére.
## Méret: képpont, 64 = Lamby magassága. Az x jobbra, a z a néző felé nő; az ajtó elöl van.

const LOOK := preload("res://shaders/room.gdshader")
const LOOK_THROUGH := preload("res://shaders/room_see_through.gdshader")
const MUSIC := preload("res://assets/audio/music/bolt.ogg")
const WOOD := TownHouse.WOOD
const STONE := TownHouse.STONE
const IRON := TownThings.IRON

# A kamera iránya (balról, fölülről), látószöge, és hogy álló helyzetben milyen magas részt mutat.
const TURN := deg_to_rad(-16.0)
const LIFT := deg_to_rad(42.0)
const FOV := 26.0
const SEEN := 6.4 * 64.0
# Beszélgetéskor ennyivel jön közelebb.
const TALK_CLOSE := 0.8
const CAMERA_PACE := 6.0
const RADIUS := 13.0
# A zene hangereje: a bolt.ogg már -16 LUFS-ra van masterelve. Beszélgetés közben halkabb.
const MUSIC_DB := 0.0
const TALK_DB := -6.0
# Az ütemek eleje a zenében (másodperc); a kovács minden ütem elején és közepén üt.
const BARS: Array[float] = [
	0.9, 2.84, 4.76, 6.7, 8.63, 10.58, 12.51, 14.44, 16.36, 18.27, 20.2, 22.13, 24.06, 25.99, 27.91,
	29.82, 31.74, 33.66, 35.57, 37.49, 39.41, 41.34, 43.28, 45.2, 47.13, 49.06, 50.98, 52.9, 54.84, 56.77,
	58.71, 60.64, 62.58, 64.5, 66.43, 68.38, 70.33, 72.28, 74.21, 76.14, 78.07, 79.98, 81.9, 83.84, 85.78,
	87.73, 89.66, 91.6, 93.53, 95.45, 97.39, 99.33, 101.26, 103.19, 105.11, 107.04, 108.97, 110.89,
	112.81, 114.74, 116.68, 118.6, 120.53, 122.45, 124.38, 126.29, 128.21, 130.13, 132.05, 133.97, 135.88,
	137.8, 139.72, 141.63, 143.55, 145.48, 147.41, 149.33, 151.29, 153.3, 155.42, 157.69
]

# Ahol járhat: a bolt, a műhely, és köztük a boltív.
const OPEN: Array[Rect2] = [Rect2(-397, 20, 791, 226), Rect2(-381, -214, 295, 186), Rect2(-352, -32, 230, 60)]
# Ami útban van: pult és mögötte minden, ládák, tökök, hordó, pad, kohó, kovács az üllővel, vödör.
const FULL: Array[Rect2] = [
	Rect2(-3, 0, 400, 134), Rect2(323, 51, 80, 186), Rect2(240, 198, 77, 46), Rect2(-400, 19, 54, 56), Rect2(-416, 102, 38, 110),
	Rect2(-80, 19, 77, 48), Rect2(-381, -218, 192, 71), Rect2(-230, -166, 48, 112), Rect2(-131, -99, 45, 45), Rect2(-126, -228, 52, 44),
]
const DOOR_X := Vector2(-86, -29)
const DOOR_Z := 256.0
const STEP := 9.6
# Hol áll az üllő; a falak színe és magassága.
const ANVIL := Vector3(-206, 0, -76)
const PLASTER := Color(0.9, 0.79, 0.66)
const SOOTY := Color(0.62, 0.52, 0.47)
const TALL := 300.0
# A polcra kerülő tárgyak szélessége, fajtánként: üveg, csupor, könyvek, üveg, fazék, gyertyák, sajt.
const SHELF_WIDTHS: Array[float] = [15.0, 20.0, 31.0, 15.0, 25.0, 27.0, 23.0]

signal left

# Hol áll (x, z), milyen magasan a talpa, merre néz (0 = a néző felé), és milyen gyorsan megy most.
var spot := Vector2(-57, 200)
var lift := 0.0
var heading := PI
var pace := 0.0
# Két lépés között ezekből számolja a köztes helyét és irányát: a gyorsabb kijelzőn is simán mozog.
var _spot_before := spot
var _heading_before := heading
var _lift_before := 0.0
# Az ajtón kifelé vagy befelé tart, ilyenkor magától megy.
var leaving := false
var _came_in := false

# Bent is ugyanúgy fut, mint kint: a RoomWorld a játékos saját futósebességét és gyorsulását adja át.
var run_speed := 260.0
var quickening := 2200.0

var _pull := Vector2.ZERO
var _going := Vector2.ZERO
var _path := PackedVector2Array()
var _stuck := 0.0
var _goal := {}
var _talk := {}
var _line := 0
var _folk: Array[Dictionary] = []
var _smith: ShopFolk
var _grid := AStarGrid2D.new()
var _middle := Vector3.ZERO
var _seen := SEEN
var _music := AudioStreamPlayer.new()
var _duck := 0.0
var _loud := 0.0
var _beat := 1.0
var _looks: Array[ShaderMaterial] = []
var _arch: MeshInstance3D
var _arch_solid: ShaderMaterial
var _arch_clear: ShaderMaterial
var _clear := 1.0
var _night := 0.0
var _sparks: MultiMesh
var _flames: Array[MeshInstance3D] = []
var _time := 0.0
var _rng := RandomNumberGenerator.new()


func _build() -> void:
	bounds = Rect2(-2000, -600, 4000, 1000)
	start = Vector2.ZERO
	# Csak azért kell, hogy a figura talajon álljon; a szobában a padló számít.
	ground(PackedVector2Array([Vector2(-4000, 0), Vector2(4000, 0)]))
	mood = {
		"sun_angle": Vector3(-46, 21, 0), "shade": Vector4(0.6, 0.55, 0.56, 0), "sun": Vector4(0.42, 0.35, 0.25, 0),
		"mist": Vector4.ZERO, "mist_range": Vector4(500, 900, 0, 0), "high": Color.BLACK, "middle": Color.BLACK, "low": Color.BLACK,
		"glow": Color.BLACK, "cloud": Color.BLACK, "light": Vector2.ZERO, "flecks": 0.0, "night": 0.0, "overcast": 0.0, "day_tint": Color.WHITE,
	}
	for look: ShaderMaterial in [_plain, _inked, _fine]:
		look.shader = LOOK
		_looks.append(look)
	_arch_solid = _own_look(LOOK)
	_arch_clear = _own_look(LOOK_THROUGH)
	_rng.seed = 12
	_shell()
	_workshop()
	_counter()
	_goods()
	_floor_things()
	_people()
	_map()
	_music.stream = MUSIC
	_music.volume_db = -60.0
	add_child(_music)


func _own_look(shader: Shader) -> ShaderMaterial:
	var look := ShaderMaterial.new()
	look.shader = shader
	look.set_shader_parameter("surfaces", SURFACES)
	_looks.append(look)
	return look


## Belépéskor hívja a RoomWorld: az ajtóból befut, és elölről indul a zene (az elején szól a csengő).
func arrive() -> void:
	spot = Vector2((DOOR_X.x + DOOR_X.y) * 0.5, DOOR_Z + 30.0)
	heading = PI
	lift = 0.0
	pace = 0.0
	_going = Vector2.ZERO
	_spot_before = spot
	_heading_before = heading
	_lift_before = lift
	leaving = false
	_came_in = false
	_pull = Vector2.ZERO
	_talk = {}
	_goal = {}
	_path = PackedVector2Array([Vector2(spot.x, 188.0)])
	_stuck = 0.0
	_middle = _aim()
	_seen = SEEN
	_loud = 1.0
	_duck = 0.0
	_music.volume_db = MUSIC_DB
	_music.bus = &"Music"
	_music.play()


## A joystick vagy a billentyűk állása: x jobbra, y lefelé (a néző felé).
func steer(pull: Vector2) -> void:
	_pull = pull


## Mit tehet most, és hol lebegjen a gomb: {words, at (képpont)}; üres, ha semmit.
func offer() -> Dictionary:
	if not _talk.is_empty():
		return {"words": "TOVÁBB" if _line < (_talk.lines as Array).size() - 1 else "VISZLÁT", "at": (_talk.who as ShopFolk).crown()}
	var who := _near()
	if who.is_empty() or leaving or not _goal.is_empty():
		return {}
	return {"words": "MEGSZÓLÍTOM", "at": (who.who as ShopFolk).crown()}


## A gomb: megszólítja, aki a közelben van, vagy továbblép a beszélgetésben.
func act() -> void:
	if not _talk.is_empty():
		_line += 1
		if _line >= (_talk.lines as Array).size():
			_talk = {}
		return
	var who := _near()
	if who.is_empty() or not _goal.is_empty() or leaving:
		return
	_goal = who
	_walk_to(who.at)


## Aki épp beszél, annak a mondata és a feje teteje (képpont); üres, ha senki.
func speech() -> Dictionary:
	return {} if _talk.is_empty() else {"words": _talk.lines[_line], "at": (_talk.who as ShopFolk).crown()}


func _near() -> Dictionary:
	for one in _folk:
		if spot.distance_to(one.at) < float(one.reach):
			return one
	return {}


## Hová néz a kamera (képpont), és milyen messziről.
func view() -> Dictionary:
	return {"middle": _middle, "away": _seen * 0.5 / tan(deg_to_rad(FOV * 0.5))}


## A talpa helye a térben (képpont).
func foot() -> Vector3:
	var part := Engine.get_physics_interpolation_fraction()
	var at := _spot_before.lerp(spot, part)
	return Vector3(at.x, lerpf(_lift_before, lift, part), at.y)


## Merre néz most, két lépés között simítva.
func shown_heading() -> float:
	return lerp_angle(_heading_before, heading, Engine.get_physics_interpolation_fraction())


## Hol áll és merre fordul ebben a lépésben: a figura +x tengelye néz előre, a teste közepe 32 képponttal van a talpa fölött.
func stand() -> Transform3D:
	return Transform3D(Basis(Vector3.UP, heading - PI * 0.5), Vector3(spot.x, lift + 32.0, spot.y))


## Oldalra futva mennyire fordítsa a fejét a kamera felé (radián, + = jobbra); szemből és hátulról nem kell.
func glance() -> float:
	var off := angle_difference(TURN, heading)
	var turn := clampf(absf(off) - deg_to_rad(60.0), 0.0, 0.45)
	return turn * signf(off) * (1.0 - smoothstep(deg_to_rad(125.0), deg_to_rad(165.0), absf(off)))


## Milyen fény esik Lambyre: nappal kintről, este a lámpáktól, a kohó közelében a tűztől.
func light_on_figure() -> Dictionary:
	var at := foot() + Vector3(0, 40, 0)
	var fire := Vector3(-300, 92, -128) - at
	var near := 1.0 - smoothstep(70.0, 330.0, fire.length())
	var key := Color(0.8, 0.76, 0.7).lerp(Color(0.8, 0.62, 0.42), _night).lerp(Color(1.08, 0.82, 0.58), near)
	var fill := Color(0.45, 0.43, 0.43).lerp(Color(0.34, 0.29, 0.3), _night).lerp(Color(0.43, 0.37, 0.36), near)
	return {"way": Vector3(0.3, 0.75, 0.6).lerp(fire.normalized() + Vector3(0, 0.45, 0), near * 0.85).normalized(), "key": key, "fill": fill}


# ---- Mozgás

func step(delta: float) -> void:
	var before := spot
	_spot_before = spot
	_heading_before = heading
	_lift_before = lift
	var move := Vector2.ZERO
	var fastest := run_speed
	if leaving:
		move = Vector2(clampf(((DOOR_X.x + DOOR_X.y) * 0.5 - spot.x) / 30.0, -0.7, 0.7), 1.0).normalized()
	# Befutás közben még nem irányítható: az ajtónyílásból oldalra a falon át jutna ki.
	elif (_came_in or _path.is_empty()) and _talk.is_empty() and _pull.length() > 0.3:
		_path = PackedVector2Array()
		_goal = {}
		# A joystick a képernyőhöz igazodik, a szoba pedig el van fordulva. Akármennyire tolja, fut.
		var way := _pull.normalized()
		move = Vector2(cos(TURN), -sin(TURN)) * way.x + Vector2(sin(TURN), cos(TURN)) * way.y
	elif not _path.is_empty():
		move = _follow_path(delta)
		# Az út végén időben lassít, hogy ne szaladjon túl rajta.
		if _path.size() == 1:
			fastest = minf(run_speed, sqrt(2.0 * quickening * 0.7 * spot.distance_to(_path[0])))
	if not _path.is_empty():
		_going = move * minf(fastest, _going.length() + quickening * delta)
	else:
		_going = _going.move_toward(_free_way(move) * fastest, quickening * delta)
	for axis: Vector2 in [Vector2(_going.x, 0), Vector2(0, _going.y)]:
		if leaving or _path.size() > 0 or _is_free(spot + axis * delta) or not _is_free(spot):
			spot += axis * delta
		else:
			_going -= axis
	pace = spot.distance_to(before) / maxf(delta, 0.0001)
	if move.length() > 0.05:
		heading = lerp_angle(heading, atan2(move.x, move.y), 1.0 - exp(-13.0 * delta))
	elif not _talk.is_empty():
		var who: ShopFolk = _talk.who
		heading = lerp_angle(heading, atan2(who.position.x - spot.x, who.position.z - spot.y), 1.0 - exp(-10.0 * delta))
	lift = lerpf(lift, _height(spot), 1.0 - exp(-14.0 * delta))
	# Csak akkor megy ki, ha már bent járt: a belépéskor nyomva tartott irány ne dobja rögtön vissza.
	if spot.y < DOOR_Z - 40.0:
		_came_in = true
	if not leaving and _came_in and _path.is_empty() and spot.y > DOOR_Z - 14.0 and spot.x > DOOR_X.x and spot.x < DOOR_X.y:
		leaving = true
		_goal = {}
		left.emit()


# Falnak vagy bútornak futva nem csoszog: ha ferdén éri, végigfut mellette, ha szemből, megáll.
func _free_way(move: Vector2) -> Vector2:
	if leaving or move == Vector2.ZERO or not _is_free(spot):
		return move
	const NEAR := 5.0
	var way := move
	if move.x != 0.0 and not _is_free(spot + Vector2(signf(move.x) * NEAR, 0)):
		way.x = 0.0
	if move.y != 0.0 and not _is_free(spot + Vector2(0, signf(move.y) * NEAR)):
		way.y = 0.0
	if way == move:
		return move
	return way.normalized() if way.length() > 0.35 else Vector2.ZERO


func _follow_path(delta: float) -> Vector2:
	_stuck += delta
	while not _path.is_empty():
		var way := _path[0] - spot
		if way.length() > 5.0 and _stuck < 4.0:
			return way.normalized()
		_stuck = 0.0
		_path.remove_at(0)
	if not _goal.is_empty():
		_talk = _goal
		_goal = {}
		_line = 0
	return Vector2.ZERO


func _is_free(at: Vector2) -> bool:
	if at.y > 240.0 and at.x > DOOR_X.x + 8.0 and at.x < DOOR_X.y - 8.0 and at.y < DOOR_Z:
		return true
	var inside := OPEN.any(func(area: Rect2) -> bool: return area.has_point(at))
	return inside and not FULL.any(func(thing: Rect2) -> bool: return thing.grow(RADIUS).has_point(at))


# A pult előtti lépcsőre fellép.
func _height(at: Vector2) -> float:
	return 15.0 if at.x > 65.0 and at.x < 114.0 and at.y > 128.0 and at.y < 168.0 else 0.0


# Sűrű rács az útkereséshez: kikerüli a bútorokat, és a boltíven át is odatalál.
func _map() -> void:
	_grid.region = Rect2i(-42, -23, 84, 50)
	_grid.cell_size = Vector2.ONE * STEP
	_grid.diagonal_mode = AStarGrid2D.DIAGONAL_MODE_ONLY_IF_NO_OBSTACLES
	_grid.update()
	for x in range(_grid.region.position.x, _grid.region.end.x):
		for y in range(_grid.region.position.y, _grid.region.end.y):
			_grid.set_point_solid(Vector2i(x, y), not _is_free(Vector2(x, y) * STEP))


func _cell(at: Vector2) -> Vector2i:
	var best := Vector2i.ZERO
	var near := INF
	for x in range(_grid.region.position.x, _grid.region.end.x):
		for y in range(_grid.region.position.y, _grid.region.end.y):
			var gap := (Vector2(x, y) * STEP).distance_squared_to(at)
			if gap < near and not _grid.is_point_solid(Vector2i(x, y)):
				near = gap
				best = Vector2i(x, y)
	return best


func _walk_to(at: Vector2) -> void:
	var raw := _grid.get_point_path(_cell(spot), _cell(at))
	_path = PackedVector2Array()
	_stuck = 0.0
	# Kiegyenesíti: mindig a legtávolabbi pontra megy, amit akadály nélkül elér.
	var here := 0
	while here < raw.size() - 1:
		var next := raw.size() - 1
		while next > here + 1 and not _is_clear(raw[here], raw[next]):
			next -= 1
		_path.append(raw[next])
		here = next
	_path.append(at)


func _is_clear(from: Vector2, to: Vector2) -> bool:
	var count := ceili(from.distance_to(to) / 4.0)
	for i in count + 1:
		if not _is_free(from.lerp(to, float(i) / maxi(count, 1))):
			return false
	return true


# ---- Kép és hang

func _aim() -> Vector3:
	var here := foot()
	var at := Vector2(here.x, here.z)
	var up := 38.0
	if not _talk.is_empty():
		var who: ShopFolk = _talk.who
		at = (at + Vector2(who.position.x, who.position.z)) * 0.5
		up = 78.0
	# A széleken megáll, hogy ne a ház melletti sötétet mutassa.
	return Vector3(clampf(at.x, -270.0, 262.0), up, clampf(at.y, -128.0, 122.0))


func _process(delta: float) -> void:
	if not visible or not is_inside_tree():
		return
	_time += delta
	var part := 1.0 - exp(-CAMERA_PACE * delta)
	_middle = _middle.lerp(_aim(), part)
	_seen = lerpf(_seen, SEEN * (TALK_CLOSE if not _talk.is_empty() else 1.0), part)
	_light()
	_play(delta)
	for one in _folk:
		var who: ShopFolk = one.who
		who.listening = not _talk.is_empty() and _talk.who == who
		who.gaze = foot() - who.position
	_smith_works()
	# A boltíves fal áttűnik, ha Lamby mögötte van, különben eltakarná a kovácsot.
	var goal := 0.1 if spot.y < -6.0 or (not _talk.is_empty() and _talk.who == _smith) else 1.0
	_clear = move_toward(_clear, goal, delta * 2.6)
	_arch.material_override = _arch_solid if _clear > 0.995 else _arch_clear
	_arch_clear.set_shader_parameter("solid", _clear)


func _play(delta: float) -> void:
	_duck = move_toward(_duck, 1.0 if not _talk.is_empty() else 0.0, delta / (0.3 if not _talk.is_empty() else 1.1))
	_loud = move_toward(_loud, 0.0 if leaving else 1.0, delta / 0.5)
	_music.volume_db = MUSIC_DB + TALK_DB * _duck + linear_to_db(maxf(_loud, 0.001))


# Hol tart két kalapácsütés között: 0 = épp lecsap, 1 = a következő.
func _beat_now() -> float:
	var now := _music.get_playback_position() + AudioServer.get_time_since_last_mix() - AudioServer.get_output_latency()
	var length := MUSIC.get_length()
	var i := BARS.bsearch(now, false) - 1
	var from := BARS[i] if i >= 0 else BARS[-1] - length
	var to := BARS[i + 1] if i + 1 < BARS.size() else length + BARS[0]
	return fposmod((now - from) / (to - from) * 2.0, 1.0)


func _smith_works() -> void:
	var beat := _beat_now()
	if _smith.listening:
		# Befejezi az ütést, aztán a vason hagyja a kalapácsot.
		_beat = beat if beat > _beat and _beat > 0.02 else 0.0
	elif _beat > 0.0 or beat < 0.08:
		_beat = beat
	_smith.swing(_beat)
	var fresh := _beat > 0.0 and _beat < 0.55
	var age := _beat * 0.967
	for i in _sparks.instance_count:
		var a := i * 2.4 + floorf(_time / 0.967)
		var push := 34.0 + (i % 5) * 16.0
		var at := Vector3(cos(a) * push * age, 47.0 + (78.0 + (i % 3) * 34.0) * age - 230.0 * age * age, sin(a) * push * age)
		var size := maxf(0.0, 1.0 - age / (0.3 + (i % 4) * 0.07)) if fresh and at.y > 1.0 else 0.0
		_sparks.set_instance_transform(i, Transform3D(Basis.from_scale(Vector3.ONE * size), ANVIL + at))


# Nappal kintről is jön fény, este a lámpák és a kohó világítanak.
func _light() -> void:
	var clock := get_tree().get_first_node_in_group("day_clock") as DayClock
	var night := clock.night() if clock != null else 0.0
	_night = night
	var flicker := 1.0 + 0.05 * sin(_time * 11.0) + 0.035 * sin(_time * 17.3) + 0.03 * sin(_time * 5.1)
	for k in _flames.size():
		var wave := sin(_time * (7.0 + k * 1.3) + k * 2.1) * 0.5 + sin(_time * (12.7 - k) + k) * 0.5
		_flames[k].scale = Vector3(1.0 - 0.1 * wave, 1.0 + 0.24 * wave, 1.0 - 0.1 * wave)
		_flames[k].rotation.z = 0.12 * sin(_time * (4.1 + k * 0.7) + k * 1.7)
	var spots: Array[Vector4] = [Vector4(-300, 92, -128, 350), Vector4(-78, 214, 64, 470), Vector4(344, 214, 64, 470), Vector4(120, 150, 230, 430)]
	var fire := Vector4(1.05, 0.46, 0.16, 0) * flicker * lerpf(0.9, 1.05, night)
	var lamp := Vector4(0.92, 0.62, 0.3, 0) * lerpf(0.3, 1.0, night)
	var tones: Array[Vector4] = [fire, lamp, lamp, lamp * lerpf(0.2, 0.62, night)]
	var shade := Vector4(0.6, 0.55, 0.56, 0).lerp(Vector4(0.42, 0.37, 0.43, 0), night)
	var sun := Vector4(0.42, 0.35, 0.25, 0).lerp(Vector4(0.13, 0.13, 0.17, 0), night)
	var window := Vector4(0.84, 0.93, 1.0, 1).lerp(Vector4(0.2, 0.27, 0.45, 1), night)
	for look in _looks:
		look.set_shader_parameter("lamp_spot", spots)
		look.set_shader_parameter("lamp_tone", tones)
		look.set_shader_parameter("shade", shade)
		look.set_shader_parameter("sun", sun)
		look.set_shader_parameter("window_tone", window)


# ---- Emberek

func _people() -> void:
	_smith = ShopFolk.new(_inked, _plain)
	_smith.be_smith()
	_smith.position = Vector3(-208, 0, -134)
	_scene.add_child(_smith)
	var seller := ShopFolk.new(_inked, _plain)
	seller.be_seller()
	seller.position = Vector3(102, 0, 74)
	_scene.add_child(seller)
	_folk = [
		{"who": seller, "at": Vector2(90, 150), "reach": 122.0, "lines": ["Szia! Állj csak fel a lépcsőre, úgy jobban látlak.", "Nézz körül nyugodtan.", "A férjem hátul van, a boltív mögött. Menj be hozzá bátran!"]},
		{"who": _smith, "at": Vector2(-264, -90), "reach": 134.0, "lines": ["Hm? Várj, leteszem a kalapácsot.", "Na, most már rád nézek. Mondjad!", "Ha végeztünk, ütöm tovább, mert kihűl."]},
	]
	var bit := SolidMesh.new()
	bit.ball(Vector3.ZERO, Vector3(2.6, 2.6, 2.6), Color(1.0, 0.8, 0.42, 0.0), 6, 4)
	_sparks = MultiMesh.new()
	_sparks.transform_format = MultiMesh.TRANSFORM_3D
	_sparks.mesh = bit.mesh()
	_sparks.instance_count = 16
	_sparks.custom_aabb = AABB(ANVIL - Vector3(150, 20, 150), Vector3(300, 200, 300))
	var node := MultiMeshInstance3D.new()
	node.multimesh = _sparks
	node.material_override = _plain
	node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_scene.add_child(node)


# ---- Berendezés

# Padló, falak, gerendák.
func _shell() -> void:
	var flat := SolidMesh.new()
	flat.stuff = SolidMesh.Stuff.WOOD
	for row in 12:
		var x := -416.0 - fposmod(row * 71.0, 120.0)
		while x < 416.0:
			var from := maxf(x, -416.0)
			var to := minf(x + 166.0, 416.0)
			x += 166.0
			if to - from < 6.0:
				continue
			var tone := WOOD.lightened(_rng.randf_range(0.02, 0.2))
			flat.box(Vector3((from + to) * 0.5, -8, 10.7 + row * 21.35), Vector3(to - from - 1.2, 8, 20.3), tone, tone.darkened(0.5))
	flat.stuff = SolidMesh.Stuff.SMOOTH
	flat.box(Vector3(0, -12, 128), Vector3(832, 5, 256), Color(0.2, 0.14, 0.12), Color(0.2, 0.14, 0.12))
	flat.box(Vector3(-234, -12, -128), Vector3(340, 5, 232), Color(0.22, 0.2, 0.21), Color(0.22, 0.2, 0.21))
	# A műhely kőlapjai.
	flat.stuff = SolidMesh.Stuff.STONE
	for row in 7:
		var x := -403.0 - _rng.randf_range(0, 40)
		while x < -66.0:
			var wide := _rng.randf_range(44, 74)
			var from := maxf(x, -403.0)
			var to := minf(x + wide, -64.0)
			x += wide
			if to - from < 5.0:
				continue
			var tone := STONE.darkened(_rng.randf_range(0.0, 0.16))
			flat.box(Vector3((from + to) * 0.5, -8, -227 + row * 32.8), Vector3(to - from - 1.8, 8, 31), tone, tone.darkened(0.5))
	flat.box(Vector3(-237, -8, -6), Vector3(286, 8.6, 15), STONE.lightened(0.16), STONE)
	# Falak: egyoldalas lapok, ezért kívülről, ferdén nézve átlátni rajtuk.
	flat.stuff = SolidMesh.Stuff.PLASTER
	flat.prism(PackedVector2Array([Vector2(-77, 0), Vector2(416, 0), Vector2(416, TALL), Vector2(-77, TALL)]), 0, -13, PLASTER, PLASTER.darkened(0.2))
	flat.face(Vector3(-416, 0, 0), Vector3(-416, 0, 256), Vector3(-416, TALL, 256), Vector3(-416, TALL, 0), Vector3.RIGHT, PLASTER.darkened(0.12), PLASTER.darkened(0.06))
	flat.face(Vector3(416, 0, 0), Vector3(416, 0, 256), Vector3(416, TALL, 256), Vector3(416, TALL, 0), Vector3.LEFT, PLASTER.darkened(0.12), PLASTER.darkened(0.06))
	flat.face(Vector3(-403, 0, -243), Vector3(-64, 0, -243), Vector3(-64, TALL, -243), Vector3(-403, TALL, -243), Vector3.BACK, SOOTY.darkened(0.08), SOOTY)
	flat.face(Vector3(-403, 0, -243), Vector3(-403, 0, -13), Vector3(-403, TALL, -13), Vector3(-403, TALL, -243), Vector3.RIGHT, SOOTY.darkened(0.14), SOOTY.darkened(0.06))
	flat.face(Vector3(-64, 0, -243), Vector3(-64, 0, -13), Vector3(-64, TALL, -13), Vector3(-64, TALL, -243), Vector3.LEFT, SOOTY.darkened(0.14), SOOTY.darkened(0.06))
	flat.done()
	put(flat)
	# Boltíves fal; külön háló, mert áttűnhet.
	var wall := SolidMesh.new()
	var shape := PackedVector2Array([Vector2(-416, 0), Vector2(-378, 0), Vector2(-378, 122)])
	for k in range(1, 16):
		var a := PI - PI * k / 16.0
		shape.append(Vector2(-237 + cos(a) * 141, 122 + sin(a) * 86))
	shape.append_array([Vector2(-96, 122), Vector2(-96, 0), Vector2(-77, 0), Vector2(-77, TALL), Vector2(-416, TALL)])
	wall.stuff = SolidMesh.Stuff.PLASTER
	wall.prism(shape, 0, -13, PLASTER, PLASTER.darkened(0.16))
	# Faragott kövek az ív mentén.
	wall.stuff = SolidMesh.Stuff.STONE
	for k in 17:
		var a := PI - PI * k / 16.0
		var out := Vector2(cos(a) * 141, sin(a) * 86)
		var across := Vector2(-sin(a) * 141, cos(a) * 86).angle()
		var tone := STONE.lightened(0.18 if k % 2 == 0 else 0.08)
		wall.box(Vector3(-237 + out.x, 122 + out.y, -6) + Vector3(0, -8 if k == 8 else 0, 0), Vector3(23, 17 if k != 8 else 25, 18), tone, tone.darkened(0.1), Basis(Vector3.BACK, across - PI if k != 8 else 0.0))
	for x: float in [-378.0, -96.0]:
		for k in 5:
			var tone := STONE.lightened(0.16 if k % 2 == 0 else 0.07)
			wall.box(Vector3(x, k * 24.0, -6), Vector3(19 if k % 2 == 0 else 15, 23, 18), tone, tone.darkened(0.1))
	_arch = put(wall, false, true, _arch_solid)

	var ink := SolidMesh.new()
	var beam := WOOD.darkened(0.12)
	ink.stuff = SolidMesh.Stuff.WOOD
	for x: float in [-409.0, -78.0, 344.0, 409.0]:
		ink.box(Vector3(x, 0, 3), Vector3(14, TALL, 9), beam, beam.darkened(0.12))
	ink.box(Vector3(0, 280, 4), Vector3(832, 14, 11), beam.lightened(0.04), beam.darkened(0.1))
	ink.beam(Vector3(-72, 214, 3), Vector3(-18, 281, 3), 9, beam, beam.darkened(0.08))
	for z: float in [6.0, 250.0]:
		ink.box(Vector3(411, 0, z), Vector3(9, TALL, 13), beam, beam.darkened(0.12))
	# Alacsony mellvéd elöl: innen látunk be; középen az ajtó, két oszloppal és küszöbbel.
	for part: Vector2 in [Vector2(-416, -92), Vector2(-23, 416)]:
		var middle := (part.x + part.y) * 0.5
		ink.stuff = SolidMesh.Stuff.PLASTER
		ink.box(Vector3(middle, -12, 263), Vector3(part.y - part.x, 22, 13), PLASTER.darkened(0.04), PLASTER.darkened(0.3))
		ink.stuff = SolidMesh.Stuff.WOOD
		ink.box(Vector3(middle, 10, 263), Vector3(part.y - part.x, 4, 16), WOOD.lightened(0.06), WOOD)
	for x: float in [-90.0, -25.0]:
		ink.box(Vector3(x, -12, 263), Vector3(11, 46, 17), WOOD.lightened(0.1), WOOD.darkened(0.12))
	ink.stuff = SolidMesh.Stuff.STONE
	ink.box(Vector3(-57.5, -10, 264), Vector3(56, 9.4, 18), STONE.lightened(0.12), STONE.darkened(0.2))
	# Ablak a jobb falon, párkánnyal.
	ink.stuff = SolidMesh.Stuff.SMOOTH
	for pane: Vector2 in [Vector2(118, 116), Vector2(118, 150), Vector2(156, 116), Vector2(156, 150)]:
		ink.box(Vector3(414.6, pane.y, pane.x), Vector3(3, 31, 34), Color(1, 1, 1, 0.5), Color(0.94, 0.97, 1, 0.5))
	ink.stuff = SolidMesh.Stuff.WOOD
	for z: float in [97.0, 137.0, 177.0]:
		ink.box(Vector3(412.5, 110, z), Vector3(7, 76, 6), WOOD.lightened(0.14), WOOD)
	for y: float in [110.0, 146.0, 182.0]:
		ink.box(Vector3(412.5, y, 137), Vector3(7, 5, 86), WOOD.lightened(0.14), WOOD)
	ink.box(Vector3(405, 105, 137), Vector3(22, 5, 96), WOOD.lightened(0.2), WOOD.lightened(0.05))
	for z: float in [112.0, 140.0, 164.0]:
		TownThings.geranium(ink, _rng, Vector3(404, 120, z), Color(0.82, 0.32, 0.3), 1.1)
		ink.tube(PackedVector3Array([Vector3(404, 110, z), Vector3(404, 121, z)]), PackedFloat32Array([5.0, 7.0]), Color(0.68, 0.4, 0.3), Color(0.76, 0.47, 0.36), 10)
	put(ink, true)


# Kohó, fújtató, üllő, szerszámok.
func _workshop() -> void:
	var ink := SolidMesh.new()
	var base := Vector3(-314, 0, -190)
	ink.stuff = SolidMesh.Stuff.STONE
	for row in 4:
		for k in 5:
			var tone := STONE.darkened(_rng.randf_range(0.0, 0.18))
			ink.box(base + Vector3(-43.5 + k * 21.8 + (3.0 if row % 2 == 0 else -3.0), row * 12.2, 0), Vector3(21.2, 11.8, 70 + 2 * ((k + row) % 2)), tone, tone.darkened(0.1))
	ink.box(base + Vector3(0, 48.6, 0), Vector3(118, 6, 78), STONE.lightened(0.14), STONE)
	# Perem a parázs körül.
	# A jobb oldalán rés van benne, ott jön be a fújtató csöve.
	for part: Vector3 in [Vector3(-50, 0, 70), Vector3(50, -23, 24), Vector3(50, 20.5, 29)]:
		ink.box(base + Vector3(part.x, 54.6, part.y), Vector3(9, 7, part.z), STONE.lightened(0.06), STONE.darkened(0.1))
	ink.box(base + Vector3(0, 54.6, -34.6), Vector3(90, 60, 8), STONE.darkened(0.3), STONE.darkened(0.45))
	ink.stuff = SolidMesh.Stuff.SMOOTH
	ink.box(base + Vector3(0, 54, 0), Vector3(90, 3, 66), Color(0.62, 0.16, 0.07, 0.0), Color(0.5, 0.12, 0.06, 0.0))
	ink.smooth = true
	for i in 62:
		var a := i * 2.4
		var r := sqrt(i / 62.0)
		var hot := i % 5 != 3 and _rng.randf() > r * r * 0.5
		var tone := Color(0.97, 0.36, 0.1, 0.0).lerp(Color(1.0, 0.74, 0.3, 0.0), clampf(1.1 - r + _rng.randf_range(-0.3, 0.2), 0.0, 1.0)) if hot else Color(0.24, 0.19, 0.2)
		ink.ball(base + Vector3(cos(a) * 41 * r, 58.0 + (1.0 - r) * 9.0, sin(a) * 27 * r + 3), Vector3(12, 10, 12) * _rng.randf_range(0.8, 1.2), tone, 8, 4)
	ink.smooth = false
	# Füstfogó és kémény.
	var low := Vector2(64, 42)
	var high := Vector2(20, 20)
	var hood := Color(0.42, 0.36, 0.36)
	var bottom := base + Vector3(0, 122, -2)
	var top := base + Vector3(0, 184, -14)
	for k in 4:
		var way: Vector2 = [Vector2(0, 1), Vector2(1, 0), Vector2(0, -1), Vector2(-1, 0)][k]
		var side := Vector2(way.y, -way.x)
		var a := bottom + Vector3((way.x - side.x) * low.x, 0, (way.y - side.y) * low.y)
		var b := bottom + Vector3((way.x + side.x) * low.x, 0, (way.y + side.y) * low.y)
		var c := top + Vector3((way.x + side.x) * high.x, 0, (way.y + side.y) * high.y)
		var d := top + Vector3((way.x - side.x) * high.x, 0, (way.y - side.y) * high.y)
		ink.face(a, b, c, d, Vector3(way.x, 0.3, way.y), hood.darkened(0.2), hood)
	ink.done()
	for side: Vector4 in [Vector4(0, 42, 132, 5), Vector4(0, -42, 132, 5), Vector4(64, 0, 5, 88), Vector4(-64, 0, 5, 88)]:
		ink.box(bottom + Vector3(side.x, -4, side.y), Vector3(side.z, 8, side.w), IRON.lightened(0.12), IRON)
	for x: float in [-57.0, 57.0]:
		ink.stuff = SolidMesh.Stuff.STONE
		ink.box(base + Vector3(x * 0.9, 54.6, -34), Vector3(11, 68, 10), STONE.darkened(0.1), STONE.darkened(0.25))
	for row in 10:
		for k in 2:
			var tone := Color(0.62, 0.36, 0.3).darkened(_rng.randf_range(0.0, 0.16))
			ink.box(top + Vector3(-10 + 20 * k + (2.0 if row % 2 == 0 else -2.0), row * 12.0, 0), Vector3(20, 11.4, 40), tone, tone.darkened(0.12))
	# Fújtató: két deszka között ráncos bőrzsák, cső a tűzbe, húzókar.
	var bag := Vector3(-222, 52, -197)
	ink.stuff = SolidMesh.Stuff.WOOD
	for x: float in [-12.0, 18.0]:
		ink.box(Vector3(bag.x + x, 0, bag.z - 20), Vector3(6, 80, 6), WOOD, WOOD.darkened(0.25))
	ink.box(bag + Vector3(4, -6, 2), Vector3(52, 5, 34), WOOD.lightened(0.08), WOOD.darkened(0.1))
	ink.box(bag + Vector3(5, 20, 2), Vector3(52, 5, 34), WOOD.lightened(0.14), WOOD, Basis(Vector3.BACK, 0.14))
	ink.stuff = SolidMesh.Stuff.SMOOTH
	ink.smooth = true
	for k in 3:
		ink.ball(bag + Vector3(4, 3 + k * 7.0, 2), Vector3(50 - k * 2, 11, 33), Color(0.46, 0.28, 0.2).lightened(0.05 * k), 12, 6)
	ink.smooth = false
	ink.box(Vector3(bag.x + 3, 72, bag.z - 20), Vector3(48, 5, 7), WOOD.lightened(0.05), WOOD.darkened(0.1))
	ink.tube(PackedVector3Array([bag + Vector3(-20, 7, 1), bag + Vector3(-34, 7.6, 0), bag + Vector3(-46, 7.6, 0)]), PackedFloat32Array([6.4, 3.4, 2.8]), IRON, IRON.lightened(0.1), 10)
	# Üllő tuskón, rajta az izzó vas.
	ink.stuff = SolidMesh.Stuff.WOOD
	ink.tube(PackedVector3Array([ANVIL, ANVIL + Vector3(0, 3, 0), ANVIL + Vector3(0, 25, 0)]), PackedFloat32Array([18.5, 17.5, 15.5]), WOOD.darkened(0.2), WOOD, 14)
	ink.stuff = SolidMesh.Stuff.SMOOTH
	ink.tube(PackedVector3Array([ANVIL + Vector3(0, 17, 0), ANVIL + Vector3(0, 21, 0)]), PackedFloat32Array([17.2, 16.8]), IRON.lightened(0.1), IRON.lightened(0.14), 14)
	var steel := Color(0.36, 0.37, 0.43)
	ink.box(ANVIL + Vector3(0, 25, 0), Vector3(24, 4.5, 15), steel, steel.darkened(0.2))
	ink.box(ANVIL + Vector3(0, 29.5, 0), Vector3(13, 5, 9), steel, steel.darkened(0.1))
	ink.box(ANVIL + Vector3(2, 34.5, 0), Vector3(32, 9, 14), steel.lightened(0.18), steel)
	ink.tube(PackedVector3Array([ANVIL + Vector3(-13, 39.6, 0), ANVIL + Vector3(-22, 40.4, 0), ANVIL + Vector3(-33, 41.6, 0)]), PackedFloat32Array([5.2, 3.9, 0.7]), steel.lightened(0.05), steel.lightened(0.2), 12)
	ink.box(ANVIL + Vector3(1, 43.6, 1), Vector3(27, 3.4, 5.4), Color(1.0, 0.68, 0.24, 0.0), Color(0.98, 0.44, 0.12, 0.0))
	# Szerszámtartó a hátsó falon: kalapácsok, fogók, patkók.
	ink.stuff = SolidMesh.Stuff.WOOD
	ink.box(Vector3(-136, 168, -239), Vector3(116, 7, 6), WOOD, WOOD.darkened(0.15))
	ink.stuff = SolidMesh.Stuff.SMOOTH
	for i in 6:
		var hang := Vector3(-184 + i * 19.0, 169, -234)
		if i % 3 == 2:
			_horseshoe(ink, hang + Vector3(0, -13, 0), 8.5)
			continue
		var long := 40.0 + (i * 7) % 5 * 3.0
		ink.stuff = SolidMesh.Stuff.WOOD if i % 3 == 0 else SolidMesh.Stuff.SMOOTH
		ink.tube(PackedVector3Array([hang, hang - Vector3(0, long, 0)]), PackedFloat32Array([1.5, 1.6]), WOOD.lightened(0.12) if i % 3 == 0 else IRON.lightened(0.1), WOOD if i % 3 == 0 else IRON, 7)
		ink.stuff = SolidMesh.Stuff.SMOOTH
		if i % 3 == 0:
			ink.box(hang - Vector3(0, long + 4, 0), Vector3(17, 8, 8), IRON.lightened(0.2), IRON)
		else:
			for side: float in [-1.0, 1.0]:
				ink.tube(PackedVector3Array([hang - Vector3(0, long - 2, 0), hang + Vector3(side * 5, -long - 6, 0), hang + Vector3(side * 0.8, -long - 14, 0)]), PackedFloat32Array([1.5, 1.8, 1.0]), IRON.lightened(0.1), IRON.lightened(0.2), 6)
	# Hűtővödör és faszenes láda.
	TownThings.bucket(ink, Vector3(-108, 0, -78), 1.25)
	ink.stuff = SolidMesh.Stuff.SMOOTH
	ink.tube(PackedVector3Array([Vector3(-108, 17, -78), Vector3(-108, 18, -78)]), PackedFloat32Array([11.6, 11.8]), Color(0.3, 0.45, 0.52), Color(0.42, 0.58, 0.64), 12)
	_box_crate(ink, Vector3(-100, 0, -206), Vector3(48, 24, 40), 0.0, true)
	ink.stuff = SolidMesh.Stuff.SMOOTH
	for i in 14:
		ink.rock(Vector3(-100 + _rng.randf_range(-17, 17), 20, -206 + _rng.randf_range(-13, 13)), Vector3(12, 10, 11), Color(0.22, 0.2, 0.23), _rng, 6, 3)
	put(ink, true)
	# Lángok a parázs fölött: kívül narancs, belül sárga nyelvek, a _light() lobogtatja őket.
	for k in 7:
		var tongue := SolidMesh.new()
		tongue.smooth = true
		var size := [1.0, 0.72, 0.8, 0.55, 0.62, 0.46, 0.5][k] as float
		for layer: Array in [[1.0, Color(0.98, 0.42, 0.1, 0.0), Color(1.0, 0.62, 0.2, 0.0)], [0.56, Color(1.0, 0.8, 0.36, 0.0), Color(1.0, 0.95, 0.7, 0.0)]]:
			var part: float = layer[0] * size
			var near := Vector3(0, 0, 4.0 * size if layer[0] < 1.0 else 0.0)
			tongue.tube(PackedVector3Array([near, near + Vector3(0, 7, 0) * part, near + Vector3(-1.4, 17, 0) * part, near + Vector3(0.8, 29, 0) * part, near + Vector3(2.6, 41, 0) * part]), PackedFloat32Array([5.0 * part, 8.4 * part, 7.2 * part, 3.8 * part, 0.2]), layer[1], layer[2], 8)
		var flame := put(tongue, false, false)
		flame.position = base + Vector3([0, -17, 18, -30, 31, 8, -8][k], 60, [0, 5, 3, -2, 0, 13, -12][k])
		_flames.append(flame)


func _horseshoe(ink: SolidMesh, at: Vector3, size: float) -> void:
	var line := PackedVector3Array()
	for k in 12:
		var a := -0.9 + (PI + 1.8) * k / 11.0
		line.append(at + Vector3(cos(a) * size * 0.86, sin(a) * size, 0))
	ink.tube(line, TownThings._same(12, size * 0.2), IRON.lightened(0.25), IRON.lightened(0.25), 6)


# Pult, fiókos fal, polcok.
func _counter() -> void:
	var ink := SolidMesh.new()
	var front := WOOD.lightened(0.1)
	ink.stuff = SolidMesh.Stuff.WOOD
	ink.box(Vector3(166, 0, 112), Vector3(318, 41, 30), front, front.darkened(0.14))
	for k in 8:
		var x := 7.0 + 318.0 / 8 * (k + 0.5)
		ink.box(Vector3(x, 6, 127.4), Vector3(31, 29, 2.4), front.lightened(0.12), front.lightened(0.04))
		ink.box(Vector3(x, 10, 128.8), Vector3(23, 21, 1.6), front.darkened(0.02), front.darkened(0.08))
	ink.box(Vector3(166, 0, 128.2), Vector3(322, 5, 3), WOOD.darkened(0.2), WOOD.darkened(0.25))
	ink.box(Vector3(166, 41, 112), Vector3(332, 5.4, 42), WOOD.lightened(0.02), WOOD.darkened(0.16))
	# Fiókos szekrény, 13 × 5 fiókkal.
	ink.box(Vector3(166, 0, 13), Vector3(286, 112, 24), WOOD.darkened(0.1), WOOD.darkened(0.2))
	ink.box(Vector3(166, 112, 14), Vector3(296, 5, 32), WOOD.lightened(0.08), WOOD.darkened(0.08))
	for column in 13:
		for row in 5:
			var at := Vector3(166 - 136.5 + 21.0 * (column + 0.5), 4 + row * 21.4, 25.4)
			var tone := WOOD.lightened(0.24 if (column * 3 + row) % 4 != 0 else 0.32)
			ink.stuff = SolidMesh.Stuff.WOOD
			ink.box(at, Vector3(19, 19.2, 2.6), tone, tone.darkened(0.08))
			ink.stuff = SolidMesh.Stuff.SMOOTH
			ink.box(at + Vector3(0, 11.6, 1.6), Vector3(9.5, 4.6, 0.8), Color(0.95, 0.9, 0.78), Color(0.9, 0.84, 0.7))
			ink.ball(at + Vector3(0, 6.6, 2.4), Vector3(4, 4, 4), Color(0.86, 0.66, 0.3), 6, 4)
	# Két hosszú polc, konzolokon.
	ink.stuff = SolidMesh.Stuff.WOOD
	for y: float in [152.0, 206.0]:
		ink.box(Vector3(166, y - 4, 12), Vector3(330, 4, 24), WOOD.lightened(0.1), WOOD.darkened(0.12))
		for x: float in [12.0, 114.0, 218.0, 320.0]:
			ink.beam(Vector3(x, y - 24, 2.5), Vector3(x, y - 4.5, 19), 4.4, WOOD, WOOD.darkened(0.16))
	# Lépcső a kicsiknek.
	ink.box(Vector3(90, 0, 148), Vector3(44, 11.4, 25), WOOD.lightened(0.04), WOOD.darkened(0.16))
	ink.box(Vector3(90, 11.4, 148), Vector3(49, 3.6, 29), WOOD.lightened(0.2), WOOD.lightened(0.04))
	put(ink, true)


# Áru a polcokon és a pulton.
func _goods() -> void:
	var ink := SolidMesh.new()
	for shelf: Array in [[152.0, 0, 1], [206.0, 40, 3]]:
		var x := 12.0
		var kind: int = shelf[1]
		while x < 312.0:
			var wide: float = SHELF_WIDTHS[kind % 7]
			if x + wide <= 328.0:
				_shelf_thing(ink, Vector3(x, shelf[0], 12), kind)
				x += wide
			kind += shelf[2] as int
	# A pulton: sajt a ládában, pénz, mérleg, nagy üveg, könyv.
	_box_crate(ink, Vector3(40, 46.4, 110), Vector3(34, 10, 24), 0.1, true)
	for k in 3:
		_cheese(ink, Vector3([33.0, 46.8, 40.0][k], 51.0 if k < 2 else 57.2, 110), 0.5 + k * 1.1)
	for k in 5:
		var high := [5, 3, 7, 2, 4][k] as int
		for n in high:
			ink.tube(PackedVector3Array([Vector3(144 + k * 5.6, 46.4 + n * 1.5, 116 - (k % 2) * 6), Vector3(144 + k * 5.6, 47.6 + n * 1.5, 116 - (k % 2) * 6)]), PackedFloat32Array([2.9, 2.9]), Color(0.88, 0.66, 0.28), Color(0.95, 0.76, 0.36), 8)
	_scales(ink, Vector3(212, 46.4, 108))
	_jar(ink, Vector3(258, 46.4, 108), 9.5, 22, Color(0.86, 0.55, 0.5), Color(0.66, 0.3, 0.28))
	_jar(ink, Vector3(282, 46.4, 114), 7.5, 16, Color(0.92, 0.7, 0.32), Color(0.62, 0.5, 0.36))
	ink.stuff = SolidMesh.Stuff.SMOOTH
	ink.box(Vector3(310, 46.4, 112), Vector3(21, 4.4, 16), Color(0.94, 0.9, 0.8), Color(0.86, 0.8, 0.68), Basis(Vector3.UP, 0.22))
	ink.box(Vector3(310, 50.8, 112), Vector3(22, 1.2, 17), Color(0.42, 0.28, 0.42), Color(0.36, 0.22, 0.36), Basis(Vector3.UP, 0.22))
	put(ink, true)


# Egy tárgy a polcra; hogy mennyi helyet foglal, azt a SHELF_WIDTHS mondja meg.
func _shelf_thing(ink: SolidMesh, at: Vector3, kind: int) -> void:
	var tones: Array[Color] = [Color(0.42, 0.62, 0.5), Color(0.72, 0.42, 0.28), Color(0.45, 0.55, 0.72), Color(0.82, 0.62, 0.32), Color(0.6, 0.42, 0.6)]
	var tone := tones[kind % tones.size()]
	match kind % 7:
		0, 3:
			_bottle(ink, at + Vector3(7, 0, _rng.randf_range(-2, 2)), 5.4, 15 + kind % 3 * 3, tone)
		1:
			_jar(ink, at + Vector3(9, 0, 0), 7.6, 15, tone.lightened(0.2), Color(0.62, 0.44, 0.32))
		2:
			# Könyvek, az utolsó megdőlve.
			for k in 4:
				var cover := tones[(kind + k) % tones.size()].darkened(0.12)
				var tall := 19.0 + (k * 5) % 7
				ink.box(at + Vector3(3 + k * 5.4 + (4.4 if k == 3 else 0.0), 0, 0), Vector3(4.8, tall, 14), cover.lightened(0.06), cover, Basis(Vector3.BACK, 0.2 if k == 3 else 0.0))
		4:
			_pot(ink, at + Vector3(11, 0, 0), tone)
		5:
			# Gyertyák.
			for k in 3:
				var tall := [13.0, 17.0, 10.0][k] as float
				ink.tube(PackedVector3Array([at + Vector3(5 + k * 7.0, 0, k % 2 * 4), at + Vector3(5 + k * 7.0, tall, k % 2 * 4)]), PackedFloat32Array([2.8, 2.6]), Color(0.93, 0.87, 0.74), Color(0.98, 0.95, 0.86), 7)
				ink.tube(PackedVector3Array([at + Vector3(5 + k * 7.0, tall, k % 2 * 4), at + Vector3(5.5 + k * 7.0, tall + 2.4, k % 2 * 4)]), PackedFloat32Array([0.4, 0.3]), Color(0.25, 0.2, 0.2), Color(0.25, 0.2, 0.2), 4)
		_:
			_cheese(ink, at + Vector3(10, 0, 0), kind * 0.7, 1.5)


func _bottle(ink: SolidMesh, at: Vector3, r: float, tall: float, tone: Color) -> void:
	ink.smooth = true
	ink.tube(PackedVector3Array([at, at + Vector3(0, 1, 0), at + Vector3(0, tall * 0.55, 0), at + Vector3(0, tall * 0.78, 0), at + Vector3(0, tall, 0), at + Vector3(0, tall + 3, 0)]), PackedFloat32Array([r * 0.9, r, r, r * 0.42, r * 0.36, r * 0.42]), tone.darkened(0.2), tone.lightened(0.2), 9)
	ink.smooth = false
	ink.tube(PackedVector3Array([at + Vector3(0, tall + 2.4, 0), at + Vector3(0, tall + 5.4, 0)]), PackedFloat32Array([r * 0.36, r * 0.4]), Color(0.7, 0.52, 0.36), Color(0.78, 0.6, 0.44), 6)
	ink.tube(PackedVector3Array([at + Vector3(0, tall * 0.18, 0), at + Vector3(0, tall * 0.46, 0)]), PackedFloat32Array([r + 0.35, r + 0.35]), Color(0.93, 0.88, 0.74), Color(0.96, 0.92, 0.8), 9)


func _jar(ink: SolidMesh, at: Vector3, r: float, tall: float, tone: Color, lid: Color) -> void:
	ink.smooth = true
	ink.tube(PackedVector3Array([at, at + Vector3(0, 1.4, 0), at + Vector3(0, tall * 0.8, 0), at + Vector3(0, tall, 0)]), PackedFloat32Array([r * 0.88, r, r, r * 0.76]), tone.darkened(0.14), tone.lightened(0.12), 11)
	ink.smooth = false
	ink.tube(PackedVector3Array([at + Vector3(0, tall, 0), at + Vector3(0, tall + 4, 0)]), PackedFloat32Array([r * 0.9, r * 0.9]), lid, lid.lightened(0.1), 10)
	ink.ball(at + Vector3(0, tall + 5.4, 0), Vector3(4, 4, 4), lid.lightened(0.14), 6, 4)


func _pot(ink: SolidMesh, at: Vector3, tone: Color) -> void:
	ink.smooth = true
	ink.tube(PackedVector3Array([at, at + Vector3(0, 3, 0), at + Vector3(0, 9, 0), at + Vector3(0, 16, 0), at + Vector3(0, 19, 0), at + Vector3(0, 21, 0)]), PackedFloat32Array([5.6, 8.0, 10.4, 8.4, 6.6, 7.8]), tone.darkened(0.16), tone.lightened(0.1), 11)
	ink.smooth = false
	ink.tube(PackedVector3Array([at + Vector3(0, 20.8, 0), at + Vector3(0, 21.3, 0)]), PackedFloat32Array([6, 6]), Color(0.2, 0.15, 0.15), Color(0.2, 0.15, 0.15), 11)


# Sajtkorong, kivágott szelettel.
func _cheese(ink: SolidMesh, at: Vector3, turn: float, size := 1.0) -> void:
	var gold := Color(0.95, 0.76, 0.36)
	var shape := PackedVector2Array([Vector2.ZERO])
	for k in 13:
		var a := turn + (TAU - 0.9) * k / 12.0
		shape.append(Vector2(cos(a), sin(a)) * 6.4 * size)
	var before := ink.place
	ink.place = before * Transform3D(Basis(Vector3.RIGHT, -PI * 0.5), at)
	ink.prism(shape, 6.0 * size, 0, gold.lightened(0.06), gold.darkened(0.08))
	ink.place = before


func _scales(ink: SolidMesh, at: Vector3) -> void:
	var brass := Color(0.8, 0.6, 0.3)
	ink.stuff = SolidMesh.Stuff.WOOD
	ink.box(at, Vector3(34, 3.4, 13), WOOD.darkened(0.05), WOOD.darkened(0.2))
	ink.stuff = SolidMesh.Stuff.SMOOTH
	ink.tube(PackedVector3Array([at + Vector3(0, 3, 0), at + Vector3(0, 6, 0), at + Vector3(0, 25, 0), at + Vector3(0, 27, 0)]), PackedFloat32Array([4.4, 1.7, 1.4, 2.2]), brass.darkened(0.12), brass.lightened(0.1), 9)
	ink.beam(at + Vector3(-16, 25.4, 0), at + Vector3(16, 23.2, 0), 1.8, brass, brass.darkened(0.1))
	for side: float in [-1.0, 1.0]:
		var end := at + Vector3(side * 16, 24.3 - side * 1.1, 0)
		var pan := end - Vector3(0, 14, 0)
		for k in 3:
			var a := TAU * k / 3.0
			ink.tube(PackedVector3Array([end, pan + Vector3(cos(a) * 7, 1.6, sin(a) * 7)]), PackedFloat32Array([0.4, 0.4]), brass.darkened(0.2), brass.darkened(0.2), 4)
		ink.tube(PackedVector3Array([pan - Vector3(0, 1.4, 0), pan, pan + Vector3(0, 1.6, 0)]), PackedFloat32Array([3.0, 6.4, 7.6]), brass.darkened(0.08), brass.lightened(0.12), 12)


# Deszkaláda; nyitva (open) a belseje sötét, abba kerül az áru.
func _box_crate(ink: SolidMesh, at: Vector3, size: Vector3, turn: float, open := false) -> void:
	var before := ink.place
	ink.place = before * Transform3D(Basis(Vector3.UP, turn), at)
	ink.stuff = SolidMesh.Stuff.WOOD
	var tone := WOOD.lightened(0.2)
	var rows := maxi(2, roundi(size.y / 9.0))
	ink.box(Vector3.ZERO, size - Vector3(4, 4 if open else 1, 4), tone.darkened(0.55 if open else 0.1), tone.darkened(0.5))
	for k in rows:
		var y := k * size.y / rows
		var board := tone.darkened(_rng.randf_range(0.0, 0.14))
		for side: float in [-1.0, 1.0]:
			ink.box(Vector3(0, y, side * (size.z * 0.5 - 1)), Vector3(size.x, size.y / rows - 0.8, 2.4), board, board.darkened(0.1))
			ink.box(Vector3(side * (size.x * 0.5 - 1), y, 0), Vector3(2.4, size.y / rows - 0.8, size.z - 2), board.darkened(0.05), board.darkened(0.14))
	for x: float in [-1.0, 1.0]:
		for z: float in [-1.0, 1.0]:
			ink.box(Vector3(x * (size.x * 0.5 - 0.6), 0, z * (size.z * 0.5 - 0.6)), Vector3(4.4, size.y + 1, 4.4), WOOD.lightened(0.04), WOOD.darkened(0.1))
	if not open:
		for k in 4:
			ink.box(Vector3(0, size.y, (k - 1.5) * size.z / 4.0), Vector3(size.x + 1, 2, size.z / 4.0 - 0.8), tone.lightened(0.05 * (k % 2)), tone.darkened(0.1))
	ink.place = before


# Zsák, a nyakán megkötve.
func _sack(ink: SolidMesh, at: Vector3, size: float) -> void:
	var jute := Color(0.84, 0.72, 0.52)
	ink.stuff = SolidMesh.Stuff.SMOOTH
	ink.smooth = true
	ink.tube(PackedVector3Array([at, at + Vector3(0, 3, 0) * size, at + Vector3(0, 13, 0) * size, at + Vector3(0, 23, 0) * size, at + Vector3(0, 28, 0) * size, at + Vector3(1, 31, 0) * size, at + Vector3(2, 37, 1) * size]), PackedFloat32Array([10 * size, 14 * size, 15.5 * size, 12.5 * size, 6 * size, 3.6 * size, 7.4 * size]), jute.darkened(0.16), jute.lightened(0.06), 14)
	ink.smooth = false
	ink.tube(PackedVector3Array([at + Vector3(0.6, 29.4, 0) * size, at + Vector3(1.2, 32, 0) * size]), PackedFloat32Array([4.8 * size, 4.8 * size]), Color(0.62, 0.42, 0.26), Color(0.62, 0.42, 0.26), 10)


func _pumpkin(ink: SolidMesh, at: Vector3, r: float, tone: Color) -> void:
	ink.stuff = SolidMesh.Stuff.SMOOTH
	ink.smooth = true
	for k in 9:
		var a := TAU * k / 9.0
		ink.ball(at + Vector3(cos(a) * r * 0.46, r * 0.66, sin(a) * r * 0.46), Vector3(r * 1.02, r * 1.34, r * 1.02), tone.darkened(0.05 * (k % 2)), 9, 7)
	ink.smooth = false
	ink.tube(PackedVector3Array([at + Vector3(0, r * 1.18, 0), at + Vector3(r * 0.1, r * 1.5, 0), at + Vector3(r * 0.34, r * 1.72, r * 0.1)]), PackedFloat32Array([r * 0.19, r * 0.12, r * 0.13]), Color(0.42, 0.5, 0.28), Color(0.5, 0.56, 0.34), 7)


# A padlón: szőnyeg, lábtörlő, pad a falnál, hordó, ládák, zöldség, zsákok, és a két lámpa.
func _floor_things() -> void:
	var cloth := SolidMesh.new()
	_rug(cloth, Vector3(-230, 0, 100), Vector2(212, 112))
	cloth.box(Vector3(-57.5, 0, 226), Vector3(50, 1.6, 32), Color(0.74, 0.6, 0.38), Color(0.6, 0.47, 0.3))
	for k in 5:
		cloth.box(Vector3(-57.5 + (k - 2) * 9.6, 1.6, 226), Vector3(3.4, 0.5, 29), Color(0.55, 0.42, 0.28), Color(0.55, 0.42, 0.28))
	put(cloth)
	var ink := SolidMesh.new()
	# Pad a bal falnál a várakozóknak.
	ink.stuff = SolidMesh.Stuff.WOOD
	var seat := Vector3(-397, 0, 157)
	for z: float in [-36.0, 36.0]:
		for x: float in [-10.0, 10.0]:
			ink.beam(seat + Vector3(x * 1.2, 0, z * 1.06), seat + Vector3(x, 25, z), 5, WOOD.darkened(0.06), WOOD.darkened(0.2))
		ink.box(seat + Vector3(0, 21, z), Vector3(28, 4, 5), WOOD, WOOD.darkened(0.12))
	for x: float in [-7.6, 7.6]:
		ink.box(seat + Vector3(x, 25, 0), Vector3(14.4, 4.2, 100), WOOD.lightened(0.16), WOOD.lightened(0.02))
	TownThings.barrel(ink, Vector3(-373, 0, 47), 1.35)
	# Ládák és zsákok a boltív és a pult között.
	_box_crate(ink, Vector3(-55, 0, 36), Vector3(40, 28, 32), 0.06)
	_box_crate(ink, Vector3(-57, 30, 34), Vector3(32, 22, 27), -0.16)
	_sack(ink, Vector3(-19, 0, 51), 0.82)
	for k in 3:
		TownThings.crate(ink, _rng, Vector3(362, 0, 76 + k * 54.0), [0, 2, 1][k], Vector3(56, 19, 38))
	_pumpkin(ink, Vector3(294, 0, 220), 15, Color(0.9, 0.52, 0.2))
	_pumpkin(ink, Vector3(262, 0, 227), 10, Color(0.93, 0.74, 0.34))
	_sack(ink, Vector3(394, 0, 30), 1.1)
	_sack(ink, Vector3(361, 0, 27), 0.95)
	for x: float in [-78.0, 344.0]:
		_lamp(ink, Vector3(x, 0, 6))
	# Fokhagyma- és paprikafüzér a gerendán.
	ink.smooth = true
	for k in 7:
		ink.ball(Vector3(-12 + sin(k * 2.0) * 2.4, 268 - k * 8.4, 13 + cos(k * 2.6) * 2.0), Vector3(8.6, 9.4, 8.6), Color(0.94, 0.9, 0.82), 7, 5)
		ink.ball(Vector3(4 + sin(k * 2.4) * 3.0, 268 - k * 7.2, 13 + cos(k * 2.0) * 2.4), Vector3(5.0, 10.4, 5.0), Color(0.74, 0.2, 0.17).lightened(0.05 * (k % 2)), 6, 4)
	ink.smooth = false
	# A füzérek zsinórja a gerendáról, és egy feltekert kötél a szögön.
	var cord := Color(0.7, 0.57, 0.38)
	ink.tube(PackedVector3Array([Vector3(-12, 282, 11), Vector3(-12, 271, 13)]), PackedFloat32Array([0.9, 0.9]), cord, cord, 4)
	ink.tube(PackedVector3Array([Vector3(4, 282, 11), Vector3(4, 272, 13)]), PackedFloat32Array([0.9, 0.9]), cord, cord, 4)
	ink.box(Vector3(-16, 150, 4), Vector3(4, 4, 9), WOOD, WOOD.darkened(0.2))
	for ring: float in [13.0, 11.0]:
		var coil := PackedVector3Array()
		for k in 13:
			var a := TAU * k / 12.0
			coil.append(Vector3(-16 + sin(a) * ring * 0.8 + (13.0 - ring) * 0.6, 152 - ring + cos(a) * ring, 7.0 + (13.0 - ring) * 0.7))
		ink.tube(coil, TownThings._same(13, 1.6), cord.darkened(0.12), cord, 5)
	put(ink, true)


# Falikaros lámpás: vaskar, lánc, üvegház; a fényét a _light() adja.
func _lamp(ink: SolidMesh, at: Vector3) -> void:
	ink.stuff = SolidMesh.Stuff.SMOOTH
	ink.box(at + Vector3(0, 226, 2), Vector3(9, 26, 4), IRON.lightened(0.05), IRON)
	ink.tube(PackedVector3Array([at + Vector3(0, 246, 3), at + Vector3(0, 252, 24), at + Vector3(0, 248, 42)]), PackedFloat32Array([2.0, 1.8, 1.5]), IRON, IRON.lightened(0.1), 7)
	ink.tube(PackedVector3Array([at + Vector3(0, 229, 3), at + Vector3(0, 240, 14), at + Vector3(0, 250, 25)]), PackedFloat32Array([1.4, 1.4, 1.4]), IRON, IRON, 6)
	var hook := at + Vector3(0, 248, 42)
	ink.tube(PackedVector3Array([hook, hook - Vector3(0, 9, 0)]), PackedFloat32Array([0.9, 0.9]), IRON.lightened(0.2), IRON.lightened(0.2), 5)
	var top := hook - Vector3(0, 9, 0)
	ink.tube(PackedVector3Array([top, top - Vector3(0, 4, 0), top - Vector3(0, 9, 0)]), PackedFloat32Array([1.6, 6, 11.5]), IRON.lightened(0.06), IRON, 6)
	ink.tube(PackedVector3Array([top - Vector3(0, 28, 0), top - Vector3(0, 9, 0)]), PackedFloat32Array([6.6, 9.2]), Color(1.0, 0.78, 0.42, 0.0), Color(1.0, 0.9, 0.62, 0.0), 6)
	for k in 6:
		var a := TAU * k / 6.0
		ink.tube(PackedVector3Array([top + Vector3(cos(a) * 6.9, -28, sin(a) * 6.9), top + Vector3(cos(a) * 9.6, -9, sin(a) * 9.6)]), PackedFloat32Array([0.8, 0.8]), IRON, IRON, 4)
	ink.tube(PackedVector3Array([top - Vector3(0, 32, 0), top - Vector3(0, 28, 0)]), PackedFloat32Array([5, 8]), IRON, IRON.lightened(0.08), 6)


# Szőttes szőnyeg: bordó alap, szegélyek, középen rombuszsor, a két végén rojt.
func _rug(ink: SolidMesh, at: Vector3, size: Vector2) -> void:
	var red := Color(0.6, 0.23, 0.21)
	var cream := Color(0.93, 0.86, 0.74)
	var gold := Color(0.86, 0.64, 0.3)
	var blue := Color(0.32, 0.38, 0.5)
	var y := 2.0
	ink.box(at, Vector3(size.x, y, size.y), red.darkened(0.12), red.darkened(0.3))
	for band: Array in [[0.0, cream], [5.0, red], [8.5, gold], [11.0, red], [14.0, blue], [19.0, red]]:
		y += 0.12
		var half := Vector2(size.x * 0.5 - 3.0 - band[0], size.y * 0.5 - 3.0 - band[0])
		ink.face(at + Vector3(-half.x, y, -half.y), at + Vector3(half.x, y, -half.y), at + Vector3(half.x, y, half.y), at + Vector3(-half.x, y, half.y), Vector3.UP, band[1], (band[1] as Color).lightened(0.03))
	var step_ := (size.x - 60.0) / 5.0
	for k in 5:
		var middle := at + Vector3((k - 2) * step_, 0, 0)
		var up := y
		for part: Array in [[0.47, 27.0, cream], [0.37, 21.0, blue], [0.24, 13.6, gold], [0.11, 6.2, red]]:
			up += 0.12
			_diamond(ink, middle + Vector3(0, up, 0), step_ * float(part[0]), part[1], part[2])
		if k > 0:
			for side: float in [-1.0, 1.0]:
				_diamond(ink, middle + Vector3(-step_ * 0.5, y + 0.12, side * 20.0), 5.4, 5.4, gold)
	for side: float in [-1.0, 1.0]:
		for k in 24:
			var z := (k + 0.5) / 24.0 * size.y - size.y * 0.5
			ink.box(at + Vector3(side * (size.x * 0.5 + 3.0), 0, z), Vector3(7, 1.2, 1.7), cream, cream.darkened(0.12), Basis(Vector3.UP, 0.2 * sin(k * 2.7)))
	ink.done()


func _diamond(ink: SolidMesh, at: Vector3, wide: float, deep: float, tone: Color) -> void:
	ink.face(at + Vector3(-wide, 0, 0), at + Vector3(0, 0, -deep), at + Vector3(wide, 0, 0), at + Vector3(0, 0, deep), Vector3.UP, tone, tone)
