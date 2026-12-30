class_name FpsMeter
extends Control
## Képkockaszámláló a HUD-on. Egyszerű módban csak az FPS-t írja ki, részletesben a képidőt,
## a leglassabb képkockákat, a videókártya idejét, a processzor és a videókártya nevét, és a képidő grafikonját is.
## A SettingsMenu kapcsolja a show_level() hívásával (az "fps_meter" csoporton át).

enum Level { OFF, SIMPLE, DETAILED }

# Ennyi képkockából számolja a leglassabb 1%-ot.
const HISTORY := 1000
# Ennyi látszik a grafikonon.
const GRAPH_FRAMES := 120
# A grafikon teteje ezredmásodpercben. A vékony vonal rajta a 16,7 ms, vagyis a 60 FPS.
const GRAPH_MS := 40.0
# Ilyen gyakran írja át a számokat, hogy olvashatók maradjanak.
const REFRESH_SECONDS := 0.5
const WIDTH := 156.0
const ROW := 20.0
const PAD := 8.0
const GRAPH_HEIGHT := 34.0
const FONT_SIZE := 16
# A gép nevei hosszúak, kisebb betűvel férnek ki.
const NAME_SIZE := 13
const NAME_ROW := 17.0
const BACK := Color(0.03, 0.03, 0.05, 0.62)
const LABEL := Color(1.0, 0.62, 0.25)
const VALUE := Color(0.96, 0.96, 0.94)
const GOOD := Color(0.45, 0.95, 0.5)
const FAIR := Color(1.0, 0.85, 0.3)
const BAD := Color(1.0, 0.4, 0.35)

var level := Level.OFF
var _shown := false
# Az utolsó képkockák ideje ezredmásodpercben, körkörösen írva.
var _times := PackedFloat32Array()
var _next := 0
var _last_tick := 0
var _since := 0.0
var _frames := 0
var _gpu := 0.0
# Soronként: felirat, érték, szín.
var _rows: Array[Array] = []
# A processzor és a videókártya: felirat, név.
var _machine: Array[Array] = []
var _graph := Control.new()


func _init() -> void:
	add_to_group("fps_meter")
	mouse_filter = MOUSE_FILTER_IGNORE
	# Nyitott menü és megállított játék mellett is mér.
	process_mode = PROCESS_MODE_ALWAYS
	_graph.mouse_filter = MOUSE_FILTER_IGNORE
	_graph.draw.connect(_draw_graph)
	add_child(_graph)


func _ready() -> void:
	_machine = [["CPU", neat(OS.get_processor_name())], ["GPU", neat(RenderingServer.get_video_adapter_name())]]
	_machine = _machine.filter(func(part: Array) -> bool: return part[1] != "")
	show_level(level)


## A gyári nevekből kihagyja a jelölések, órajel és meghajtó zaját.
static func neat(name_: String) -> String:
	# Az "AMD … w/ Radeon" alakot a perjel előtt kell elvágni.
	name_ = name_.split(" w/")[0]
	for noise: String in ["(R)", "(r)", "(TM)", "(tm)", "®", "™", " CPU", " Processor", " Graphics"]:
		name_ = name_.replace(noise, "")
	name_ = name_.split(" @ ")[0].split("/")[0].split(" with ")[0]
	name_ = name_.trim_prefix("Qualcomm Technologies, Inc ").replace("  ", " ")
	var cores := RegEx.create_from_string(" (\\d+|Quad|Six|Eight|Twelve|Sixteen)-Core$")
	return cores.sub(name_.strip_edges(), "").strip_edges()


func _notification(what: int) -> void:
	# A háttérben töltött idő nem számít lassú képkockának.
	if what == NOTIFICATION_APPLICATION_RESUMED or what == NOTIFICATION_APPLICATION_FOCUS_IN:
		_last_tick = 0


func show_level(value: int) -> void:
	# A menü minden állításnál szól; ha itt nem változott semmi, a mérés fut tovább.
	if value == level and _shown:
		return
	_shown = true
	level = clampi(value, Level.OFF, Level.DETAILED) as Level
	visible = level != Level.OFF
	set_process(visible)
	_graph.visible = level == Level.DETAILED
	_times.clear()
	_next = 0
	_last_tick = 0
	_since = 0.0
	_frames = 0
	_gpu = 0.0
	_rows = [["FPS", "–", VALUE]]
	if is_inside_tree():
		RenderingServer.viewport_set_measure_render_time(get_viewport().get_viewport_rid(), level == Level.DETAILED)
	_fit()


func _process(_delta: float) -> void:
	# A _delta simított és korlátos, ezért a valódi órát nézi.
	var now := Time.get_ticks_usec()
	var before := _last_tick
	_last_tick = now
	if before == 0:
		return
	var spent := (now - before) / 1000.0
	if _times.size() < HISTORY:
		_times.append(spent)
	else:
		_times[_next] = spent
	_next = (_next + 1) % HISTORY
	_since += spent / 1000.0
	_frames += 1
	if level == Level.DETAILED:
		_gpu += RenderingServer.viewport_get_measured_render_time_gpu(get_viewport().get_viewport_rid())
		_graph.queue_redraw()
	if _since >= REFRESH_SECONDS:
		_write()
		_since = 0.0
		_frames = 0
		_gpu = 0.0


## A leglassabb 1% képkocka átlagából számolt FPS (0, amíg nincs legalább 100 képkocka).
static func low(times: PackedFloat32Array) -> float:
	var count := times.size() / 100
	if count == 0:
		return 0.0
	var sorted := times.duplicate()
	sorted.sort()
	var total := 0.0
	for i in count:
		total += sorted[sorted.size() - 1 - i]
	return 1000.0 * count / total if total > 0.0 else 0.0


func _write() -> void:
	var fps := _frames / _since
	_rows = [["FPS", str(roundi(fps)), _tone(fps)]]
	if level == Level.DETAILED:
		_rows.append([tr("Képidő"), "%.1f ms" % (_since * 1000.0 / _frames), VALUE])
		var slowest := low(_times)
		_rows.append(["1% low", str(roundi(slowest)) if slowest > 0.0 else "–", _tone(slowest) if slowest > 0.0 else VALUE])
		# Ahol a meghajtó nem méri (OpenGL ES), ott ez a sor kimarad.
		if _gpu > 0.0:
			_rows.append([tr("GPU-idő"), "%.1f ms" % (_gpu / _frames), VALUE])
	_fit()


func _tone(fps: float) -> Color:
	return GOOD if fps >= 55.0 else FAIR if fps >= 30.0 else BAD


func _fit() -> void:
	var high := PAD + ROW * _rows.size()
	var wide := 88.0
	if level == Level.DETAILED:
		wide = WIDTH
		for part in _machine:
			wide = maxf(wide, PAD * 2.0 + 34.0 + ThemeDB.fallback_font.get_string_size(part[1], HORIZONTAL_ALIGNMENT_LEFT, -1, NAME_SIZE).x)
		high += NAME_ROW * _machine.size() + 2.0
	_graph.position = Vector2(PAD, high + 2.0)
	_graph.size = Vector2(wide - PAD * 2.0, GRAPH_HEIGHT)
	if level == Level.DETAILED:
		high += GRAPH_HEIGHT + 4.0
	size = Vector2(wide, high + PAD * 0.6)
	queue_redraw()


func _draw() -> void:
	draw_rect(Rect2(Vector2.ZERO, size), BACK)
	var font := ThemeDB.fallback_font
	for i in _rows.size():
		var base := Vector2(PAD, PAD + ROW * i + FONT_SIZE - 1.0)
		draw_string(font, base, _rows[i][0], HORIZONTAL_ALIGNMENT_LEFT, -1, FONT_SIZE, LABEL)
		draw_string(font, base, _rows[i][1], HORIZONTAL_ALIGNMENT_RIGHT, size.x - PAD * 2.0, FONT_SIZE, _rows[i][2])
	if level != Level.DETAILED:
		return
	for i in _machine.size():
		var base := Vector2(PAD, PAD + ROW * _rows.size() + NAME_ROW * i + NAME_SIZE)
		draw_string(font, base, _machine[i][0], HORIZONTAL_ALIGNMENT_LEFT, -1, NAME_SIZE, LABEL)
		draw_string(font, base + Vector2(34, 0), _machine[i][1], HORIZONTAL_ALIGNMENT_LEFT, -1, NAME_SIZE, VALUE)


func _draw_graph() -> void:
	var area := _graph.size
	var sixty := area.y * (1.0 - 1000.0 / 60.0 / GRAPH_MS)
	_graph.draw_line(Vector2(0, sixty), Vector2(area.x, sixty), Color(1, 1, 1, 0.22), 1.0)
	var shown := mini(GRAPH_FRAMES, _times.size())
	if shown < 2:
		return
	var line := PackedVector2Array()
	line.resize(shown)
	for i in shown:
		var spent := _times[posmod(_next - shown + i, _times.size())]
		line[i] = Vector2(area.x * (GRAPH_FRAMES - shown + i) / (GRAPH_FRAMES - 1.0), area.y * (1.0 - minf(spent / GRAPH_MS, 1.0)))
	_graph.draw_polyline(line, GOOD, 1.5)
