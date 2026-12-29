class_name RoomWorld
extends Node2D
## A játékvilág: betölti a pályákat, és átviszi közöttük a játékost.
## Az átjáróhoz érve Lamby magától kifut a képből, a kép fekete körré szűkül, a következő pályán
## pedig a széléről befut, miközben a kör kitágul.

const ROOMS := {
	"town": preload("res://scripts/rooms/town_room.gd"),
	"forest": preload("res://scripts/rooms/forest_room.gd"),
	"lake": preload("res://scripts/rooms/lake_room.gd"),
}
# Ennyire a pálya szélétől veszi át a futást, és ennyivel a szélén túl tűnik el teljesen a képről.
const REACH := 110.0
const GONE := 62.0
const CLOSE_TIME := 0.5
const OPEN_TIME := 0.6

# Ilyen közel kell állni egy táblához, és ennyire nagyít rá.
const READ_REACH := 74.0
const READ_CLOSE := 6.2

enum Stage { PLAY, LEAVING, CLOSING, ENTERING }

@export var first_room := "town"

var room: LevelRoom
var _stage := Stage.PLAY
var _exit := {}
# A közelben lévő tábla, és hogy épp olvassa-e.
var _sign := {}
var _reading := false
# A már megépített pályák: visszatéréskor azonnal megvannak.
var _built := {}

@onready var player: PlayerController = $Player
@onready var camera: FollowCamera = $FollowCamera
@onready var stage: LevelStage = $LevelStage
@onready var iris: ScreenIris = $ScreenIris
@onready var hud: PlayerHUD = $PlayerHUD


func _ready() -> void:
	# A játékos után, a kamera előtt lép.
	process_physics_priority = 5
	process_priority = 90
	camera.target = player
	stage.clock = $DayClock
	stage.weather = $Weather
	stage.show_rig($Player/Rig)
	($WaterFx as WaterFx).player = player
	enter(first_room)


func _exit_tree() -> void:
	for kept: LevelRoom in _built.values():
		if not kept.is_inside_tree():
			kept.queue_free()


## Betölti a pályát. Átjáró nélkül a kezdőhelyére teszi a játékost.
func enter(which: String, door := "") -> void:
	if room != null:
		remove_child(room)
	if not _built.has(which):
		_built[which] = ROOMS[which].new()
	room = _built[which]
	add_child(room)
	move_child(room, 0)
	stage.set_mood(room.mood)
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


func _physics_process(_delta: float) -> void:
	_mind_signs()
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
				_cross()
		Stage.ENTERING:
			# Akkor adja vissza az irányítást, amikor már beljebb van, és a kép is kinyílt.
			if _outside(-_exit.side) < -REACH - 20.0:
				player.lead(0.0)
				if iris.is_open():
					_stage = Stage.PLAY


# Tábla közelében felkínálja az olvasást. Ha közben elindul, magától visszanagyít.
func _mind_signs() -> void:
	var near := {}
	if _stage == Stage.PLAY and player.is_on_floor():
		for post in room.signs:
			if absf(player.global_position.x - post.x) < READ_REACH and absf(player.global_position.y - post.y) < 110.0:
				near = post
	_sign = near
	if _reading and (_sign.is_empty() or absf(player.velocity.x) > 40.0):
		_reading = false
		camera.let_go()
	hud.offer_read(not _sign.is_empty(), _reading)


## A HUD gombja: ráközelít a táblára, vagy vissza.
func toggle_reading() -> void:
	if _sign.is_empty():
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


func _process(_delta: float) -> void:
	stage.fade = camera.closeness()
	if _stage == Stage.PLAY and iris.is_open():
		return
	# A kör Lambyt követi, de nem megy ki a képből.
	var size := get_viewport_rect().size
	var at := get_viewport().get_canvas_transform() * (player.global_position - Vector2(0, 6))
	iris.aim(at.clamp(Vector2(0, 40), size - Vector2(0, 40)))
