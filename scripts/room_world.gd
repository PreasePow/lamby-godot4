class_name RoomWorld
extends Node2D
## A játékvilág: betölti a pályákat, és átviszi közöttük a játékost.
## Az átjáróhoz érve Lamby magától kifut a képből, a kép fekete körré szűkül, a következő pályán
## pedig a széléről befut, miközben a kör kitágul.
## Induláskor minden pályát megépít és egyszer végig is néz, hogy játék közben már semmit ne kelljen betölteni.

const ROOMS := {
	"town": preload("res://scripts/rooms/town_room.gd"),
	"forest_edge": preload("res://scripts/rooms/forest_edge_room.gd"),
	"forest_deep": preload("res://scripts/rooms/forest_deep_room.gd"),
	"forest": preload("res://scripts/rooms/forest_room.gd"),
	"forest_shore": preload("res://scripts/rooms/forest_shore_room.gd"),
	"lake": preload("res://scripts/rooms/lake_room.gd"),
	"cave": preload("res://scripts/rooms/cave_room.gd"),
	"arena": preload("res://scripts/rooms/arena_room.gd"),
	"shop": preload("res://scripts/rooms/shop_room.gd"),
	"dig": preload("res://scripts/rooms/dig_room.gd"),
}
# Ennyire a pálya szélétől veszi át a futást, és ennyivel a szélén túl tűnik el teljesen a képről.
# Helyőrző, nem eldöntött érték: egy gyógyítás ennyit ad (most egy osztást a csíkon).
const TODO_HEAL := 50.0
# Helyőrző: ilyen gyorsan gyógyul, miután megnyomta (élet másodpercenként).
const TODO_HEAL_PACE := 40.0
# Ennyi ideig látszik kiterülve, mielőtt elsötétül a kép.
const TODO_LIE_SECONDS := 2.2
const REACH := 110.0
const GONE := 62.0
const CLOSE_TIME := 0.5
const OPEN_TIME := 0.6

# Ilyen közel kell állni egy táblához, és ennyire nagyít rá.
const READ_REACH := 74.0
const READ_CLOSE := 6.2
# Ilyen közel kell állni egy ajtóhoz.
const DOOR_REACH := 44.0
# Ennyivel messzebb még tart a beszélgetés, és ilyen messziről figyelnek fel Lambyre a kinti emberek.
const TALK_SLACK := 50.0
const NOTICE := 330.0

# Az ösvényen ennyire megy közelebb hozzá a kép, és ennyivel néz a feje fölé, a domb felé.
const WALK_CLOSE := 1.22
const WALK_VIEW := 96.0

# Betöltéskor ekkora lépésekben néz végig egy pályát.
const LOOK_STEP := 1100.0

enum Stage { PLAY, LEAVING, CLOSING, ENTERING, INSIDE, WALKING, SCENE, FALLEN }

@export var first_room := "town"

## Kész minden pálya, elindult a játék.
signal loaded
var loading := true
# A még épülő pályák munkái.
var _works := {}
# Amelyek még sorra várnak.
var _queue: Array = []

var room: LevelRoom
var _stage := Stage.PLAY
var _exit := {}
# A közelben lévő tábla, és hogy épp olvassa-e.
var _sign := {}
var _reading := false
# A közelben lévő ajtó, és az, amelyiken bement (ott jön majd ki).
var _door := {}
var _came_from := {}
# A közelben lévő megfogható dolog (gomba, láda), és hány gombát gyűjtött eddig Lamby.
var _find := {}
var mushrooms := 0
## Megszerzett kulcsok {név: igaz}.
static var keys := {}
var place_music := PlaceMusic.new()
# Akihez kint hozzá lehet szólni, akivel épp beszél, és hányadik mondatnál tart.
var _person := {}
var _talk := {}
var _line := 0
# Futás a dombra vezető ösvényen; a végén addig marad meg, amíg a kamera vissza nem ér.
var _walk: HillWalk
# A már megépített pályák: visszatéréskor azonnal megvannak.
var _built := {}

@onready var player: PlayerController = $Player
@onready var camera: FollowCamera = $FollowCamera
@onready var stage: LevelStage = $LevelStage
@onready var iris: ScreenIris = $ScreenIris
@onready var hud: PlayerHUD = $PlayerHUD

var health := PlayerHealth.new()
var shield := PlayerShield.new()
var heal_bag := HealBag.new()
# Ennyi gyógyulás van még hátra abból, amit megnyomott.
var _healing := 0.0


func _ready() -> void:
	add_to_group("world")
	keys.clear()
	# A játékos után, a kamera előtt lép.
	process_physics_priority = 5
	process_priority = 90
	camera.target = player
	stage.clock = $DayClock
	stage.weather = $Weather
	stage.show_rig($Player/Rig)
	($WaterFx as WaterFx).player = player
	add_child(health)
	health.changed.connect(hud.set_health)
	hud.set_health(health.current, PlayerHealth.MAXIMUM)
	add_child(shield)
	shield.changed.connect(hud.set_shield)
	add_child(heal_bag)
	hud.bind_heal_bag(heal_bag)
	hud.heal_requested.connect(_on_heal_requested)
	heal_bag.heal_applied.connect(func(amount: float) -> void: _healing += amount)
	player.struck.connect(_on_struck)
	player.drained.connect(_on_drained)
	add_child(place_music)
	_load_all()


# A találatból először a pajzs fog föl, a többi az életéből megy le.
func _on_struck() -> void:
	health.hurt(shield.absorb(PlayerHealth.TODO_HIT))


# Szorítás vagy fulladás: ezt is előbb a pajzs fogja föl, de a végét (INF) már nem.
func _on_drained(amount: float) -> void:
	health.hurt(shield.absorb(amount) if is_finite(amount) else PlayerHealth.MAXIMUM)


# Elfogyott az élete: kiterül, a kép elsötétül, és a pálya elejéről indul újra, teli élettel.
# Helyőrző: hogy pontosan honnan és mennyi élettel, még nincs eldöntve.
func _fall() -> void:
	if loading or _stage != Stage.PLAY:
		return
	_stage = Stage.FALLEN
	_healing = 0.0
	($Player/Rig as PlayerRig3D).hold_attack(false)
	player.release()
	player.calm_down_softly()
	player.fallen = true
	await get_tree().create_timer(TODO_LIE_SECONDS).timeout
	iris.close(0.9)
	while not iris.is_closed():
		await get_tree().process_frame
	var here: String = _built.find_key(room)
	enter(here)
	player.fallen = false
	player.velocity = Vector2.ZERO
	health.current = PlayerHealth.MAXIMUM
	await get_tree().create_timer(0.35).timeout
	_stage = Stage.PLAY
	iris.open(OPEN_TIME)


## Először az élete telik föl; ami fölötte marad, az a pajzsot rakja össze.
func mend(amount: float) -> void:
	shield.charge(health.heal(amount))


# Ha nincs mit tölteni, nem vész kárba a töltet.
func _on_heal_requested() -> void:
	var missing := PlayerHealth.MAXIMUM - health.current + PlayerShield.MAXIMUM - shield.current
	if missing > _healing:
		heal_bag.use_charge(TODO_HEAL)


# A megkezdett gyógyulás lassan ér célba, és telik az idő: előbb a puttony töltődik, és ha az tele van, a pajzs.
func _recover(delta: float) -> void:
	var now := minf(_healing, TODO_HEAL_PACE * delta)
	if now > 0.0:
		_healing -= now
		mend(now)
	var spare := heal_bag.refill(delta, ($Player/Rig as PlayerRig3D).is_fighting())
	shield.charge(spare * PlayerShield.MAXIMUM)
	hud.carry_flask(player.velocity, delta)
	hud.set_shield_filling(spare > 0.0 and shield.current < PlayerShield.MAXIMUM)
	var fights := ($Player/Rig as PlayerRig3D).is_fighting()
	var left := heal_bag.wait(fights)
	var for_shield := left < 0.0 and shield.current < PlayerShield.MAXIMUM
	if for_shield:
		left = (1.0 - shield.current / PlayerShield.MAXIMUM) * (HealBag.FIGHT_TIME if fights else HealBag.CALM_TIME)
	hud.set_countdown(left, not for_shield, fights)
	hud.set_things({"gomba": mushrooms, "kulcs": keys.size()})


# Induláskor: takarásban megépíti a pályákat, és először a géphez is igazítja a beállításokat.
func _load_all() -> void:
	var cover := _cover()
	await _build_all(cover)
	if hud.settings().needs_tuning() and DisplayServer.get_name() != "headless":
		await _tune(cover)
	await _uncover(cover)
	loaded.emit()


## Újra megméri a gépet, és ahhoz állítja be a képet (Beállítás, Teljesítmény).
func tune() -> void:
	if loading or _stage != Stage.PLAY:
		return
	var here: String = _built.find_key(room)
	var place := player.global_position
	var cover := _cover()
	await _tune(cover)
	await _uncover(cover, here)
	player.global_position = place
	player.reset_physics_interpolation()
	camera.snap(1.0)


func _tune(cover: LoadingScreen) -> void:
	cover.run()
	var tuner := SelfTuner.new()
	add_child(tuner)
	hud.settings().tuned(await tuner.tune(self))
	tuner.queue_free()


# Elsötétíti a képet, és addig a játék áll.
func _cover() -> LoadingScreen:
	loading = true
	set_physics_process(false)
	player.set_physics_process(false)
	camera.set_physics_process(false)
	hud.visible = false
	var cover := LoadingScreen.new()
	add_child(cover)
	return cover


func _uncover(cover: LoadingScreen, where := first_room) -> void:
	enter(where)
	await _look()
	hud.visible = true
	camera.set_physics_process(true)
	player.set_physics_process(true)
	set_physics_process(true)
	loading = false
	cover.finish()


# Megépíti és egyszer, takarásban kirajzolja az összes pályát.
func _build_all(cover: LoadingScreen) -> void:
	stage.warming = true
	var names: Array = ROOMS.keys()
	names.erase(first_room)
	names.push_front(first_room)
	for which: String in names:
		_built[which] = ROOMS[which].new()
	_queue = names.duplicate()
	_build_more()
	for i in names.size():
		var which: String = names[i]
		# Amíg nincs mit nézni, a takarás mögött ne rajzoljon semmit.
		get_viewport().disable_3d = true
		while not _works.has(which) or not WorkerThreadPool.is_task_completed(_works[which]):
			_build_more()
			# Az első pálya a leghosszabb; utána már csak a végignézés van hátra.
			cover.expect(0.5 + 0.12 * i)
			await get_tree().process_frame
		WorkerThreadPool.wait_for_task_completion(_works[which])
		_works.erase(which)
		get_viewport().disable_3d = false
		var made: LevelRoom = _built[which]
		enter(which)
		if made is ShopRoom:
			stage.inside = made
			await _look()
			stage.inside = null
			continue
		var x := made.bounds.position.x
		while x < made.bounds.end.x:
			player.global_position = Vector2(x, -made.floor_height(x, 0.0))
			camera.snap(1.0)
			await _look()
			x += LOOK_STEP
	stage.warming = false


# Egyszerre több pálya épül, külön szálakon, de egy szál mindig szabad marad: az építők a kirajzolóra várnak,
# a motor pedig képkocka közben a szálakra, ezért ha mindet elfoglalnák, egymásra várva örökre beragadna a betöltés.
func _build_more() -> void:
	var busy := 0
	for work: int in _works.values():
		busy += int(not WorkerThreadPool.is_task_completed(work))
	while busy < MachineCare.builders(OS.get_processor_count(), MachineCare.free_memory()) and not _queue.is_empty():
		var which: String = _queue.pop_front()
		_works[which] = WorkerThreadPool.add_task((_built[which] as LevelRoom).prepare, true)
		busy += 1


func _look() -> void:
	_build_more()
	await get_tree().process_frame
	await get_tree().process_frame


## A Beállítás mérőgombja: végigméri, mi mennyi időt visz el a mostani képből.
func probe() -> void:
	if loading or has_node("CostProbe"):
		return
	var probe_ := CostProbe.new()
	probe_.name = "CostProbe"
	add_child(probe_)
	probe_.run(self)


func _exit_tree() -> void:
	for work: int in _works.values():
		# Az építő szál a kirajzolóra is várhat, ezért közben azt is léptetni kell, különben kilépéskor beragadna.
		while not WorkerThreadPool.is_task_completed(work):
			RenderingServer.force_sync()
			OS.delay_msec(1)
		WorkerThreadPool.wait_for_task_completion(work)
	for kept: LevelRoom in _built.values():
		if not kept.is_inside_tree():
			kept.free()


## Betölti a pályát. Átjáró nélkül a kezdőhelyére teszi a játékost.
func enter(which: String, door := "") -> void:
	_end_talk()
	if room != null:
		remove_child(room)
	if not _built.has(which):
		_built[which] = ROOMS[which].new()
	room = _built[which]
	add_child(room)
	move_child(room, 0)
	if room is CaveRoom and not (room as CaveRoom).scene.is_connected(_on_scene):
		(room as CaveRoom).scene.connect(_on_scene)
	if room.has_signal("jolt") and not room.is_connected("jolt", camera.jolt):
		room.connect("jolt", camera.jolt)
	stage.set_mood(room.mood)
	get_tree().call_group("machine_care", "new_place")
	stage.area = Rect2(room.bounds.position.x, -room.bounds.end.y, room.bounds.size.x, room.bounds.size.y)
	stage.area = Rect2(stage.area.position * LevelStage.UNIT, stage.area.size * LevelStage.UNIT)
	stage.has_lake = not room.pond.is_empty()
	room.set_raytracing(stage.traced)
	stage.rain.floor_at = room.floor_height
	stage.rain.pond = room.pond
	stage.rain.spouts = room.spouts
	player.water = room.water
	camera.bounds = room.bounds
	camera.wide = room.wide
	if not stage.warming:
		place_music.go_to(which)
	if door == "":
		_place(room.start, 1.0)


func _place(feet: Vector2, side: float) -> void:
	# A test közepe 32 egységgel van a talpa fölött.
	player.global_position = feet - Vector2(0, 34)
	player.velocity = Vector2(player.velocity.x, 0.0)
	player.reset_physics_interpolation()
	camera.snap(side)
	# A kamera ilyenkor elengedi a táblát is, amit épp olvasott.
	_reading = false


func _physics_process(delta: float) -> void:
	stage.sore = player.soreness()
	player.vitality = health.current
	player.burden = 0.0
	camera.wide = room.wide
	hud.set_foe(room.foe())
	camera.company = room.company()
	if health.current <= 0.0 and _stage == Stage.PLAY:
		_fall()
	_recover(delta)
	_mind_signs()
	_mind_folk()
	_mind_finds()
	if stage.inside != null:
		stage.inside.step(delta)
		# A játékos teste a helyén marad: a figura a lépéseihez a sebességet, a sálához a helyét kapja meg.
		player.velocity = Vector2(stage.inside.pace, 0.0)
		var rig: PlayerRig3D = $Player/Rig
		rig.inside_at = stage.inside.stand()
		rig.glance = stage.inside.glance()
	match _stage:
		Stage.PLAY:
			# Ha valahogy kiesne a pályáról, visszakerül az elejére.
			if player.global_position.y > room.bounds.end.y + 300.0:
				_place(room.start, 1.0)
			for gate: Dictionary in room.gates.values():
				if (gate.area as Rect2).has_point(player.global_position):
					_exit = gate
					player.calm_down()
					iris.close(CLOSE_TIME)
					_stage = Stage.CLOSING
					return
			_exit = _near_exit()
			if not _exit.is_empty():
				player.lead(_exit.side)
				_stage = Stage.LEAVING
		Stage.LEAVING:
			if _outside(_exit.side) > GONE:
				iris.close(CLOSE_TIME)
				_stage = Stage.CLOSING
		Stage.CLOSING:
			if iris.is_closed():
				if not _exit.has("inside"):
					_cross()
				elif _exit.inside:
					_go_in()
				else:
					_go_out()
		Stage.ENTERING:
			# Akkor adja vissza az irányítást, amikor már beljebb van, és a kép is kinyílt.
			if _outside(-_exit.side) < -REACH - 20.0:
				player.lead(0.0)
				if iris.is_open():
					_stage = Stage.PLAY
		Stage.WALKING:
			_follow_path(delta)
	if _walk != null and _stage != Stage.WALKING and camera.closeness() <= 0.0:
		_walk = null


# Melyik tábla vagy ajtó van a közelben. Ha olvasás közben elindul, magától visszanagyít.
func _mind_signs() -> void:
	if stage.inside != null:
		return
	var near := {}
	_door = {}
	if _stage == Stage.PLAY and (player.is_on_floor() or player.is_swimming()):
		for door in room.doors:
			if ROOMS.has(door.to) and absf(player.global_position.x - door.x) < DOOR_REACH and absf(player.global_position.y - door.y) < 90.0:
				_door = door
		for post in room.signs:
			if absf(player.global_position.x - post.x) < READ_REACH and absf(player.global_position.y - post.y) < 110.0:
				near = post
	_sign = near
	if _reading and (_sign.is_empty() or absf(player.velocity.x) > 40.0):
		_reading = false
		camera.let_go()


# Ki van a közelben a pálya emberei közül; aki látja Lambyt, az felé fordul. Elsétálva vége a beszélgetésnek.
func _mind_folk() -> void:
	_person = {}
	if stage.inside != null or room.folk.is_empty():
		return
	var here := player.global_position
	for one in room.folk:
		var who: ShopFolk = one.who
		var away := absf(here.x - one.x)
		who.gaze = Vector3(here.x - one.x, 0, -who.position.z)
		who.listening = away < NOTICE
		if _stage == Stage.PLAY and player.is_on_floor() and away < one.reach and absf(here.y - one.y) < 110.0:
			_person = one
	if not _talk.is_empty() and (_stage != Stage.PLAY or absf(here.x - _talk.x) > float(_talk.reach) + TALK_SLACK):
		_end_talk()


# Mi van karnyújtásnyira, amit meg lehet fogni. Úszva is leszedhető.
func _mind_finds() -> void:
	_find = {}
	if stage.inside != null or _stage != Stage.PLAY:
		return
	var near := INF
	for one in room.finds:
		var far := player.global_position.distance_to(one.at)
		if far < one.reach and one.get("first", false) and one.ready.call():
			_find = one
			return
		if far < minf(near, one.reach) and one.ready.call():
			near = far
			_find = one


func _end_talk() -> void:
	if _talk.is_empty():
		return
	(_talk.who as ShopFolk).phrase = -1
	_talk = {}
	hud.say("")


# Megszólítja, aki a közelben van, vagy a következő mondatára lép. Másodszorra már rövidebben felel.
func _talk_on() -> void:
	if _talk.is_empty():
		_talk = {"who": _person.who, "x": _person.x, "reach": _person.reach, "lines": _person.again if _person.has("met") else _person.lines}
		_person.met = true
		_line = 0
	else:
		_line += 1
	if _line >= (_talk.lines as Array).size():
		_end_talk()
	else:
		(_talk.who as ShopFolk).phrase = _line


## A lebegő gomb (vagy az E): beszélget, ajtónál bemegy, táblánál ráközelít vagy vissza.
func act() -> void:
	# Önbeállítás közben is eljut ide a billentyű.
	if loading:
		return
	if _stage == Stage.INSIDE:
		stage.inside.act()
		return
	if not _talk.is_empty() or not _person.is_empty():
		_talk_on()
		return
	if _sign.is_empty() and _door.is_empty() and not _find.is_empty():
		($Player/Rig as PlayerRig3D).reach_out()
		var got: int = _find.use.call(player)
		if got > 0:
			mushrooms += got
			($WaterFx as WaterFx).count_up(got, mushrooms)
		return
	if _sign.is_empty():
		if _door.has("path"):
			_climb(_door)
		elif not _door.is_empty():
			_came_from = _door
			_exit = {"to": _door.to, "inside": true}
			player.set_physics_process(false)
			# Bent nem guggolhat és nem Dashelhet tovább.
			player.calm_down()
			iris.close(CLOSE_TIME)
			_stage = Stage.CLOSING
		return
	_reading = not _reading
	if _reading:
		_walk = null
		camera.look_at_point(stage.aim_at(_sign.board), READ_CLOSE)
	else:
		camera.let_go()


# Az az átjáró, amelyik felé éppen megy, ha már a közelében van.
func _near_exit() -> Dictionary:
	for exit: Dictionary in room.exits.values():
		if _outside(exit.side) > -REACH and player.velocity.x * float(exit.side) > 20.0:
			return exit
	return {}


# Mennyivel van a pálya szélén kívül (negatív = bent).
func _outside(side: float) -> float:
	var x := player.global_position.x
	return room.bounds.position.x - x if side < 0.0 else x - room.bounds.end.x


func _cross() -> void:
	enter(_exit.to, _exit.door)
	# Az új pálya ütközői a következő lépéstől élnek, addig áll.
	_stage = Stage.ENTERING
	set_physics_process(false)
	player.set_physics_process(false)
	if room.gates.has(_exit.door):
		await _surface(room.gates[_exit.door])
		return
	if not room.exits.has(_exit.door):
		_come_down()
		return
	await get_tree().physics_frame
	await get_tree().physics_frame
	var side: float = room.exits[_exit.door].side
	# Az ösvényről érkezve is tudja, merre fut befelé.
	_exit = {"to": _exit.to, "door": _exit.door, "side": -side}
	player.velocity = Vector2(-side * player.TODO_run_speed, 0)
	_place(room.door_point(_exit.door, GONE + 6.0), -side)
	player.lead(-side)
	player.set_physics_process(true)
	set_physics_process(true)
	# Egy kicsit feketén marad, hogy érezhető legyen a váltás.
	await get_tree().create_timer(0.12).timeout
	iris.open(OPEN_TIME)


# Víz alatti nyíláson érkezik: ott lebeg, ahol a nyílás kivezet, és rögtön úszhat tovább.
func _surface(gate: Dictionary) -> void:
	_place(gate.at + Vector2(0, 34), 1.0)
	await _settle()
	_exit = {}
	_stage = Stage.PLAY
	player.set_physics_process(true)
	set_physics_process(true)
	await get_tree().create_timer(0.12).timeout
	iris.open(OPEN_TIME)


# Átvezető a pályán: amíg tart, Lamby vár, fönt és lent fekete sáv csúszik be, a kamera a megadott helyre néz.
func _on_scene(shot: Dictionary) -> void:
	if loading:
		return
	if shot.is_empty():
		camera.let_go()
		_bars(0.0)
		if _stage == Stage.SCENE:
			# Ami közben gyűlt fel (ugrás, Dash), az ne süljön el utána.
			player.lead(0.0)
			player.set_physics_process(true)
			hud.show_all(true)
			_stage = Stage.PLAY
		return
	if _stage == Stage.PLAY:
		_stage = Stage.SCENE
		($Player/Rig as PlayerRig3D).hold_attack(false)
		player.calm_down()
		player.set_physics_process(false)
		hud.show_all(false)
		_bars(1.0)
	if _stage == Stage.SCENE:
		camera.look_at_point(shot.at, shot.close)


# A filmes sávok; a deep 0..1 között mondja meg, mennyire vannak bent.
func _bars(deep: float) -> void:
	var layer: CanvasLayer = get_node_or_null("Bars")
	if layer == null:
		layer = CanvasLayer.new()
		layer.name = "Bars"
		layer.layer = 5
		add_child(layer)
		for i in 2:
			var bar := ColorRect.new()
			bar.color = Color.BLACK
			bar.mouse_filter = Control.MOUSE_FILTER_IGNORE
			bar.set_anchors_preset(Control.PRESET_TOP_WIDE if i == 0 else Control.PRESET_BOTTOM_WIDE)
			layer.add_child(bar)
	var tall := get_viewport_rect().size.y * 0.115 * deep
	var slide := create_tween().set_parallel().set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_CUBIC)
	slide.tween_property(layer.get_child(0), "offset_bottom", tall, 0.6)
	slide.tween_property(layer.get_child(1), "offset_top", -tall, 0.6)


# Elindul az ösvényen a mélybe; fönt a kép bezárul, és a túloldali pályára érkezik.
func _climb(door: Dictionary) -> void:
	_exit = {"to": door.to, "door": door.door}
	($Player/Rig as PlayerRig3D).hold_attack(false)
	player.calm_down()
	player.set_physics_process(false)
	_start_walk(HillWalk.new(door.path, room.floor_height, false, player.global_position.x))


# Az ösvényen érkezik: a domb tetejéről lefut a játék síkjáig, és ott visszakapja az irányítást.
func _come_down() -> void:
	var door: Dictionary = room.doors.filter(func(one: Dictionary) -> bool: return one.get("name", "") == _exit.door)[0]
	player.calm_down()
	_place(Vector2(door.x, door.y), 1.0)
	await _settle()
	_start_walk(HillWalk.new(door.path, room.floor_height, true, door.x))
	_follow_path(0.0, true)
	set_physics_process(true)
	await get_tree().create_timer(0.12).timeout
	iris.open(OPEN_TIME)


func _start_walk(walk: HillWalk) -> void:
	_walk = walk
	_stage = Stage.WALKING
	# Ami a síkban követi (csöpögés, gondolatbuborék), az a mélyben nem lenne a helyén.
	$Player/Rig.visible = false


func _follow_path(delta: float, at_once := false) -> void:
	var rig: PlayerRig3D = $Player/Rig
	_walk.step(delta)
	var at := _walk.at()
	player.global_position = Vector2(at.x, -at.y - 32.0)
	player.velocity = Vector2(_walk.pace * rig.side(), 0.0)
	rig.depth = at.z
	rig.heading = _walk.heading()
	var ends := _walk.left()
	if not _walk.down:
		camera.look_at_point(stage.aim_at(at + Vector3(0, WALK_VIEW, 0)), WALK_CLOSE)
		if ends <= CLOSE_TIME:
			iris.close(CLOSE_TIME)
		if iris.is_closed():
			_end_walk()
			_cross()
		return
	if ends > 0.7:
		camera.look_at_point(stage.aim_at(at + Vector3(0, WALK_VIEW, 0)), WALK_CLOSE, at_once)
	else:
		camera.let_go()
	if ends <= 0.0:
		_end_walk()
		player.velocity = Vector2.ZERO
		player.lead(0.0)
		player.set_physics_process(true)
		_stage = Stage.PLAY


func _end_walk() -> void:
	var rig: PlayerRig3D = $Player/Rig
	rig.heading = NAN
	rig.depth = 0.0
	rig.visible = true


## A joystick állása: bent és a vízben minden iránya számít, kint a jobbra-balra jelek irányítanak.
func steer(pull: Vector2) -> void:
	player.pull = pull if stage.inside == null else Vector2.ZERO
	if stage.inside != null:
		stage.inside.steer(pull)


# Belép a szobába: Lamby figurája egy láthatatlan talajon áll, a szoba mozgatja a képét.
func _go_in() -> void:
	_stage = Stage.ENTERING
	set_physics_process(false)
	enter(_exit.to)
	await _settle()
	var shop := room as ShopRoom
	if not shop.left.is_connected(_on_left):
		shop.left.connect(_on_left)
	var rig: PlayerRig3D = $Player/Rig
	rig.at_ease = true
	rig.visible = false
	hud.set_peaceful(true)
	stage.inside = shop
	shop.run_speed = player.TODO_run_speed
	shop.quickening = player.TODO_acceleration
	shop.arrive()
	_stage = Stage.INSIDE
	set_physics_process(true)
	await get_tree().create_timer(0.12).timeout
	iris.open(OPEN_TIME)


func _on_left() -> void:
	_exit = {"to": "town", "inside": false}
	iris.close(CLOSE_TIME)
	_stage = Stage.CLOSING


# Kilép az ajtó elé, ahol bement.
func _go_out() -> void:
	_stage = Stage.ENTERING
	set_physics_process(false)
	stage.inside = null
	hud.say("")
	hud.set_peaceful(false)
	enter(_exit.to)
	_place(Vector2(_came_from.x, _came_from.y), 1.0)
	await _settle()
	camera.snap(1.0)
	var rig: PlayerRig3D = $Player/Rig
	rig.at_ease = false
	rig.visible = true
	# Ami bent gyűlt fel (koppintás, ugrás), azt elfelejti.
	player.calm_down()
	player.set_physics_process(true)
	_stage = Stage.PLAY
	set_physics_process(true)
	await get_tree().create_timer(0.12).timeout
	iris.open(OPEN_TIME)


# Az új pálya ütközői a következő lépéstől élnek; utána leteszi a talajra.
func _settle() -> void:
	await get_tree().physics_frame
	await get_tree().physics_frame
	for i in 8:
		player.velocity = Vector2(0, 60)
		player.move_and_slide()
	player.velocity = Vector2.ZERO
	player.reset_physics_interpolation()


func _process(_delta: float) -> void:
	# Csak tábla olvasásakor halványul el, az ösvényen futva nem.
	stage.fade = camera.closeness() if _walk == null else 0.0
	if stage.inside != null:
		var speech := stage.inside.speech()
		hud.say(speech.words if not speech.is_empty() else "", stage.on_screen(speech.at) if not speech.is_empty() else Vector2.ZERO)
		var offer := stage.inside.offer() if _stage == Stage.INSIDE else {}
		hud.offer(offer.get("words", ""), stage.on_screen(offer.at) if not offer.is_empty() else Vector2.ZERO)
		if not iris.is_open():
			iris.aim(stage.on_screen(stage.inside.foot() + Vector3(0, 34, 0)))
		return
	if not _talk.is_empty():
		var top := stage.on_screen((_talk.who as ShopFolk).crown())
		hud.say(_talk.lines[_line], top)
		hud.offer("TOVÁBB" if _line < (_talk.lines as Array).size() - 1 else "VISZLÁT", top)
	elif not _person.is_empty():
		hud.offer("BESZÉLGETÉS", stage.on_screen((_person.who as ShopFolk).crown()))
	# Kint a tábla vagy az ajtó fölött lebeg a gomb; olvasás közben a kép alján, hogy ne takarja a betűket.
	elif not _sign.is_empty():
		var size_ := get_viewport_rect().size
		hud.offer("VISSZA" if _reading else "OLVASÁS", Vector2(size_.x * 0.5, size_.y - 40.0) if _reading else stage.on_screen(_sign.board + Vector3(0, 42, 0)))
	elif not _door.is_empty():
		hud.offer(_door.get("words", "BEMEGYEK"), stage.on_screen(Vector3(_door.x, _door.high - _door.y, _door.deep)))
	elif not _find.is_empty():
		hud.offer(_find.words, stage.on_screen(_find.high))
	else:
		hud.offer("")
	if _stage == Stage.PLAY and iris.is_open():
		return
	# A kör Lambyt követi, de nem megy ki a képből.
	var size := get_viewport_rect().size
	var at := get_viewport().get_canvas_transform() * (player.global_position - Vector2(0, 6))
	if _stage == Stage.WALKING:
		at = stage.on_screen(_walk.at() + Vector3(0, 38, 0))
	iris.aim(at.clamp(Vector2(0, 40), size - Vector2(0, 40)))
