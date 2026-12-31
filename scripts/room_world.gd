class_name RoomWorld
extends Node2D
## A játékvilág: betölti a pályákat, és átviszi közöttük a játékost.
## Az átjáróhoz érve Lamby magától kifut a képből, a kép fekete körré szűkül, a következő pályán
## pedig a széléről befut, miközben a kör kitágul.
## Induláskor minden pályát megépít és egyszer végig is néz, hogy játék közben már semmit ne kelljen betölteni.

const ROOMS := {
	"town": preload("res://scripts/rooms/town_room.gd"),
	"forest": preload("res://scripts/rooms/forest_room.gd"),
	"lake": preload("res://scripts/rooms/lake_room.gd"),
	"shop": preload("res://scripts/rooms/shop_room.gd"),
	"dig": preload("res://scripts/rooms/dig_room.gd"),
}
# Ennyire a pálya szélétől veszi át a futást, és ennyivel a szélén túl tűnik el teljesen a képről.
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

# Betöltéskor ekkora lépésekben néz végig egy pályát.
const LOOK_STEP := 1100.0

enum Stage { PLAY, LEAVING, CLOSING, ENTERING, INSIDE }

@export var first_room := "town"

## Kész minden pálya, elindult a játék.
signal loaded
var loading := true
# A még épülő pályák munkái.
var _works := {}

var room: LevelRoom
var _stage := Stage.PLAY
var _exit := {}
# A közelben lévő tábla, és hogy épp olvassa-e.
var _sign := {}
var _reading := false
# A közelben lévő ajtó, és az, amelyiken bement (ott jön majd ki).
var _door := {}
var _came_from := {}
# Akihez kint hozzá lehet szólni, akivel épp beszél, és hányadik mondatnál tart.
var _person := {}
var _talk := {}
var _line := 0
# A már megépített pályák: visszatéréskor azonnal megvannak.
var _built := {}

@onready var player: PlayerController = $Player
@onready var camera: FollowCamera = $FollowCamera
@onready var stage: LevelStage = $LevelStage
@onready var iris: ScreenIris = $ScreenIris
@onready var hud: PlayerHUD = $PlayerHUD


func _ready() -> void:
	add_to_group("world")
	# A játékos után, a kamera előtt lép.
	process_physics_priority = 5
	process_priority = 90
	camera.target = player
	stage.clock = $DayClock
	stage.weather = $Weather
	stage.show_rig($Player/Rig)
	($WaterFx as WaterFx).player = player
	_load_all()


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
	# Mind egyszerre épül, külön szálakon.
	for which: String in names:
		_built[which] = ROOMS[which].new()
		_works[which] = WorkerThreadPool.add_task((_built[which] as LevelRoom).prepare, true)
	for i in names.size():
		var which: String = names[i]
		# Amíg nincs mit nézni, a takarás mögött ne rajzoljon semmit.
		get_viewport().disable_3d = true
		while not WorkerThreadPool.is_task_completed(_works[which]):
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


func _look() -> void:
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
	stage.set_mood(room.mood)
	stage.area = Rect2(room.bounds.position.x, -room.bounds.end.y, room.bounds.size.x, room.bounds.size.y)
	stage.area = Rect2(stage.area.position * LevelStage.UNIT, stage.area.size * LevelStage.UNIT)
	stage.has_lake = not room.pond.is_empty()
	room.set_raytracing(stage.traced)
	stage.rain.floor_at = room.floor_height
	stage.rain.pond = room.pond
	stage.rain.spouts = room.spouts
	player.water = room.water
	camera.bounds = room.bounds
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
	_mind_signs()
	_mind_folk()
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


# Melyik tábla vagy ajtó van a közelben. Ha olvasás közben elindul, magától visszanagyít.
func _mind_signs() -> void:
	if stage.inside != null:
		return
	var near := {}
	_door = {}
	if _stage == Stage.PLAY and player.is_on_floor():
		for door in room.doors:
			if absf(player.global_position.x - door.x) < DOOR_REACH and absf(player.global_position.y - door.y) < 90.0:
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
	if _sign.is_empty():
		if not _door.is_empty():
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
	await get_tree().physics_frame
	await get_tree().physics_frame
	var side: float = room.exits[_exit.door].side
	player.velocity = Vector2(-side * player.TODO_run_speed, 0)
	_place(room.door_point(_exit.door, GONE + 6.0), -side)
	player.lead(-side)
	player.set_physics_process(true)
	set_physics_process(true)
	# Egy kicsit feketén marad, hogy érezhető legyen a váltás.
	await get_tree().create_timer(0.12).timeout
	iris.open(OPEN_TIME)


## A joystick állása; csak bent számít, kint a jobbra-balra jelek irányítanak.
func steer(pull: Vector2) -> void:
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
	stage.fade = camera.closeness()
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
		hud.offer("BEMEGYEK", stage.on_screen(Vector3(_door.x, _door.high - _door.y, _door.deep)))
	else:
		hud.offer("")
	if _stage == Stage.PLAY and iris.is_open():
		return
	# A kör Lambyt követi, de nem megy ki a képből.
	var size := get_viewport_rect().size
	var at := get_viewport().get_canvas_transform() * (player.global_position - Vector2(0, 6))
	iris.aim(at.clamp(Vector2(0, 40), size - Vector2(0, 40)))
