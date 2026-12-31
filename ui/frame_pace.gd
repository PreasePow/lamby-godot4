class_name FramePace
extends Node
## A képek egyenletes ütemezése. Androidon a beállított FPS-hez illő frissítést kér a kijelzőtől: ha a 120 Hz-es
## kijelző 60 FPS-nél is 120-szal járna, a képek hol 8, hol 25 ezredmásodpercig látszanának, és akadozna a mozgás.
## Ha a kijelző átállt, ő ütemez; ha nem, marad a motor saját korlátja.

# Ennyit vár a kijelző átállására (másodperc), és ennyiszer néz rá.
const WAIT := 0.5
const TRIES := 4

var _limit := 60
var _asked := 0


## A játékos által kért legnagyobb FPS; 0 = nincs korlát.
func choose(limit: int) -> void:
	_limit = limit
	Engine.max_fps = limit
	if not Engine.has_singleton("AndroidRuntime") or not is_inside_tree():
		return
	_asked += 1
	var mine := _asked
	_ask(float(limit))
	for i in TRIES:
		await get_tree().create_timer(WAIT, true, false, true).timeout
		if mine != _asked:
			return
		var rate := DisplayServer.screen_get_refresh_rate()
		if limit > 0 and absf(rate - limit) < 2.0:
			Engine.max_fps = 0
			return


## Visszatéréskor új felület készül, annak újra szólni kell.
func again() -> void:
	choose(_limit)


# A játék felületének a kért frissítés; a rendszer dönti el, melyik kijelzőmód illik hozzá.
static func _ask(rate: float) -> void:
	var activity: Variant = Engine.get_singleton("AndroidRuntime").getActivity()
	if activity == null or OS.get_version().to_int() < 11:
		return
	var view: Variant = _surface_view(activity.getWindow().getDecorView(), 0)
	if view == null:
		return
	var surface: Variant = view.getHolder().getSurface()
	if surface != null and surface.isValid():
		surface.setFrameRate(rate, 0)


# Megkeresi a játék rajzfelületét az ablak nézetei között.
static func _surface_view(view: Variant, depth: int) -> Variant:
	if view == null or depth > 12:
		return null
	if view.has_method("getHolder"):
		return view
	if not view.has_method("getChildCount"):
		return null
	for i in int(view.getChildCount()):
		var found: Variant = _surface_view(view.getChildAt(i), depth + 1)
		if found != null:
			return found
	return null
