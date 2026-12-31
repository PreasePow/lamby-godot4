class_name WindowModes
extends Node
## A játék ablaka számítógépen: teljes kijelző, dedikált (keret nélkül kitölti a kijelzőt) vagy ablak.
## Windowson a dedikált módban a kép alján tartott egér előhozza a tálcát.

enum { FULL, BORDERLESS, WINDOW }

# Először ekkora részét foglalja el az ablak a tálca nélküli kijelzőnek.
const LARGE := 0.88
# Ennyi ideig kell a kijelző szélén tartani az egeret, hogy előjöjjön a tálca (másodperc).
const DWELL := 0.35
# Ha a tálca magától elrejtőzik, nem tudni, mekkora; ennyivel számol (képpont).
const BAR := 60

## Az ablak utoljára beállított helye és mérete; üres, amíg nem volt ablakban.
var kept := Rect2i()
var kept_maximized := false
var which := FULL
var _peeking := false
var _dwell := 0.0


func _init() -> void:
	process_mode = PROCESS_MODE_ALWAYS


func choose(mode: int) -> void:
	remember()
	which = mode
	_peeking = false
	var window := get_window()
	match mode:
		FULL:
			window.mode = Window.MODE_EXCLUSIVE_FULLSCREEN
		BORDERLESS:
			if OS.get_name() == "Windows":
				# A Godot saját keret nélküli módja egy képpontnyi csíkot hagy a szélén.
				window.mode = Window.MODE_WINDOWED
				await _cover()
			else:
				window.mode = Window.MODE_FULLSCREEN
		WINDOW:
			window.mode = Window.MODE_WINDOWED
			window.borderless = false
			var place := kept if _fits(kept) else _large()
			window.size = place.size
			window.position = place.position
			await get_tree().process_frame
			if which != WINDOW:
				return
			# A kijelzőmód váltása után az első méretet a rendszer még felülírhatja.
			window.size = place.size
			window.position = place.position
			if kept_maximized:
				window.mode = Window.MODE_MAXIMIZED


func _cover() -> void:
	var window := get_window()
	for i in 2:
		window.borderless = true
		window.position = DisplayServer.screen_get_position(window.current_screen)
		window.size = DisplayServer.screen_get_size(window.current_screen)
		await get_tree().process_frame
		if which != BORDERLESS:
			return


## Másik monitorra viszi a játékot, a mostani móddal.
func move_to(screen: int) -> void:
	kept = Rect2i()
	var window := get_window()
	window.mode = Window.MODE_WINDOWED
	window.current_screen = screen
	choose(which)


## Eltárolja az ablak mostani helyét, hogy legközelebb ugyanott nyíljon.
func remember() -> void:
	var window := get_window()
	if which != WINDOW or window.borderless:
		return
	kept_maximized = window.mode == Window.MODE_MAXIMIZED
	if window.mode == Window.MODE_WINDOWED:
		kept = Rect2i(window.position, window.size)


func _large() -> Rect2i:
	var room := DisplayServer.screen_get_usable_rect(get_window().current_screen)
	# A címsor az ablak fölött van, annak is hely kell.
	var size := Vector2i(Vector2(room.size) * LARGE)
	return Rect2i(room.position + (room.size - size) / 2 + Vector2i(0, 12), size)


# Rajta van-e még valamelyik kijelzőn (közben lehúzhattak egy monitort).
func _fits(place: Rect2i) -> bool:
	if place.size.x < 480 or place.size.y < 270:
		return false
	for i in DisplayServer.get_screen_count():
		if DisplayServer.screen_get_usable_rect(i).intersects(Rect2i(place.position + Vector2i(place.size.x / 2 - 40, 0), Vector2i(80, 40))):
			return true
	return false


# Amíg a keret nélküli ablak pontosan akkora, mint a kijelző, a Windows a tálcát mögé teszi.
# Ha egy képponttal feljebb csúszik, már nem számít teljes képernyősnek, és a tálca előjön.
func _process(delta: float) -> void:
	if which != BORDERLESS or OS.get_name() != "Windows":
		return
	var window := get_window()
	if not window.has_focus():
		return
	var area := Rect2i(DisplayServer.screen_get_position(window.current_screen), DisplayServer.screen_get_size(window.current_screen))
	var mouse := DisplayServer.mouse_get_position()
	if not _peeking:
		_dwell = _dwell + delta if area.has_point(mouse) and mouse.y >= area.end.y - 2 else 0.0
		if _dwell > DWELL:
			_peeking = true
			_dwell = 0.0
			window.position = area.position - Vector2i(0, 1)
		return
	var bar := maxi(area.end.y - DisplayServer.screen_get_usable_rect(window.current_screen).end.y, BAR) + 12
	if mouse.y < area.end.y - bar:
		_peeking = false
		window.position = area.position
