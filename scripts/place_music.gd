class_name PlaceMusic
extends AudioStreamPlayer
## A szabadtéri pályák zenéje. Elhagyáskor elhalkul és megáll, visszatéréskor onnan folytatja, ahol abbamaradt.
## A bolt és a víz alatti világ a saját zenéjét játssza (ShopRoom, WaterSound).

const TUNES := {"town": preload("res://assets/audio/music/varos.ogg")}
# A varos.ogg -18 LUFS: ennyivel halkabban szól, hogy a léptek és az eső is hallatsszon.
const LOUD := -3.0
const QUIET := -60.0
# Ennyi másodperc alatt úszik be, illetve halkul el.
const RISE := 3.0
const FALL := 1.2

var _wanted := false


func _init() -> void:
	bus = &"Music"
	volume_db = QUIET
	set_process(false)


func go_to(place: String) -> void:
	_wanted = TUNES.has(place)
	if _wanted and stream != TUNES[place]:
		stream = TUNES[place]
		volume_db = QUIET
		play()
	elif _wanted and not playing and not stream_paused:
		play()
	stream_paused = stream_paused and not _wanted
	set_process(stream != null)


func _process(delta: float) -> void:
	var loud := move_toward(db_to_linear(volume_db), db_to_linear(LOUD) if _wanted else 0.0, delta * db_to_linear(LOUD) / (RISE if _wanted else FALL))
	volume_db = linear_to_db(maxf(loud, db_to_linear(QUIET)))
	if not _wanted and loud <= db_to_linear(QUIET):
		stream_paused = true
		set_process(false)
	elif _wanted and is_equal_approx(loud, db_to_linear(LOUD)):
		set_process(false)
