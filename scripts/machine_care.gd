class_name MachineCare
extends Node
## Játék közben figyeli a gépet, és a térbeli kép felbontását ahhoz igazítja, amennyit a videókártya épp bír: ha késik a kép,
## kicsit kisebben rajzol, ha van tartalék, visszanő. Ha nem a videókártya a szűk hely, nem rontja a képet hiába.
## A döntés a judge()-ban van, gép nélkül is próbálható. A SettingsMenu kezeli; a LevelStage.set_lines() rajzol.

# A beállított felbontás alatt ekkora részein lépked, fölötte ekkora szorzókkal nő a kijelzőéig.
const BELOW: Array[float] = [0.6, 0.7, 0.8, 0.9]
const ABOVE := 1.15
# Ennyi másodpercet néz egyszerre; váltás után egyet kihagy, mert akkor új képtárak készülnek.
const WINDOW := 1.0
# Ennyivel lehet hosszabb egy kép a célnál, mielőtt késésnek számít.
const LATE := 1.07
# A videókártya idejének legfeljebb ekkora része lehet a célnak a nagyobb felbontással.
const ROOMY := 0.82
# Ennyi nyugodt másodperc után próbál nagyobbat; ha nem bírta, kétszer annyit vár, legfeljebb a másikig.
const PATIENCE := 8.0
const LONGEST := 120.0
# Ha a kisebb kép ennyit sem segített, nem a videókártya a lassú, és ennyi ideig békén hagyja.
const HELPED := 0.96
const SPARED := 30.0
# Az Android hőfokozata: 2 = közepes. Innen már nem kér többet a géptől.
const WARM := 2

# A választható sorok száma növekvő sorrendben, és hogy most melyiken áll.
var ladder: Array[float] = [1080.0]
var step := 0
var _on := true
var _tier := 1
var _target := 60
var _late := 0
var _calm := 0.0
var _patience := PATIENCE
var _spare := 0.0
var _skip := true
# A legutóbbi lépés iránya és az előtte mért képidő.
var _moved := 0
var _before := 0.0
var _last := 0
var _since := 0.0
var _frames := 0
var _gpu := 0.0
var _heat := 0
var _heat_wait := 0.0


func _init() -> void:
	add_to_group("machine_care")


func _ready() -> void:
	get_window().size_changed.connect(func() -> void:
		_climbs()
		new_place()
		_show())


## Hány pálya épüljön egyszerre: a magok számából, egy szabadon hagyva; kevés szabad memóriánál kevesebb.
static func builders(cores: int, free_mb: float) -> int:
	var by_cores := maxi(1, cores - 1)
	# Egy épülő pálya átmenetileg legfeljebb nagyjából 100 MB-ot kér.
	return by_cores if free_mb <= 0.0 else clampi(int(free_mb / 100.0), 1, by_cores)


static func free_memory() -> float:
	return OS.get_memory_info().get("available", -1) / 1048576.0


## A Beállítás szól: be van-e kapcsolva, melyik felbontás van kiválasztva, és mennyi az FPS-limit (0 = nincs).
func manage(on: bool, tier: int, limit: int) -> void:
	_on = on
	_tier = tier
	_target = limit
	_climbs()
	new_place()
	_show()


## Új helyszín: más a terhelés, újra érdemes próbálkozni.
func new_place() -> void:
	_late = 0
	_calm = 0.0
	_patience = PATIENCE
	_spare = 0.0
	_moved = 0
	_forget()


## Ennyi sorban rajzolna most.
func lines() -> float:
	return ladder[step]


# Számítógépen a kijelző teljes felbontásáig mehet. Telefonon a beállított a legtöbb: a nagyobb csak melegítene.
func _climbs() -> void:
	var chosen := PlayerRig3D.TIERS[_tier]
	var most := minf(get_window().size.y, PlayerRig3D.TIERS[-1]) if OS.has_feature("pc") and is_inside_tree() else chosen
	set_ladder(chosen, most)


## A lépcsők a beállított felbontás körül; a beállítottról indul.
func set_ladder(chosen: float, most: float) -> void:
	ladder.clear()
	for part in BELOW:
		ladder.append(roundf(chosen * part / 2.0) * 2.0)
	step = ladder.size()
	ladder.append(chosen)
	while ladder[-1] * 1.05 < most:
		ladder.append(minf(roundf(ladder[-1] * ABOVE / 2.0) * 2.0, most))


func _show() -> void:
	get_tree().call_group("graphics", "set_lines", lines() if _on else 0.0)


func _forget() -> void:
	_skip = true
	_last = 0
	_since = 0.0
	_frames = 0
	_gpu = 0.0


func _notification(what: int) -> void:
	if what == NOTIFICATION_APPLICATION_RESUMED or what == NOTIFICATION_APPLICATION_FOCUS_IN or what == NOTIFICATION_UNPAUSED:
		_forget()


func _process(_delta: float) -> void:
	if not _on:
		return
	# Betöltés és a gép első bemérése közben nem szól bele.
	var world := get_tree().get_first_node_in_group("world") as RoomWorld
	if world != null and world.loading:
		_forget()
		return
	# A _delta simított, ezért a valódi órát nézi.
	var now := Time.get_ticks_usec()
	var spent := (now - _last) / 1000000.0
	var first := _last == 0
	_last = now
	if first:
		RenderingServer.viewport_set_measure_render_time(get_viewport().get_viewport_rid(), true)
		return
	# Egyszeri megakadás (betöltés, mentés) nem a felbontáson múlik.
	if spent > 0.25:
		return
	_since += spent
	_frames += 1
	_gpu += RenderingServer.viewport_get_measured_render_time_gpu(get_viewport().get_viewport_rid())
	if _since < WINDOW:
		return
	var skipped := _skip
	var mean := _since * 1000.0 / _frames
	var drawn := _gpu / _frames
	_feel_heat(_since)
	var length := _since
	_since = 0.0
	_frames = 0
	_gpu = 0.0
	_skip = false
	if skipped:
		return
	if judge(mean, drawn, goal(), length, _heat):
		_forget()
		_show()


## Ennyi ideig tarthat egy kép (ezredmásodperc).
func goal() -> float:
	var rate := DisplayServer.screen_get_refresh_rate()
	if rate <= 0.0:
		rate = 60.0
	return 1000.0 / (rate if _target <= 0 else minf(_target, rate))


## Egy mérés (átlagos képidő, a videókártya ideje vagy 0, a cél) után dönt; igaz, ha változott a lépcső.
func judge(mean: float, drawn: float, aim: float, length: float, heat := 0) -> bool:
	_spare = maxf(0.0, _spare - length)
	var late := mean > aim * LATE
	if _moved < 0:
		_moved = 0
		if late and mean > _before * HELPED:
			# Nem segített: a processzor vagy más a lassú. Vissza, és egy ideig nem bántja.
			step += 1
			_spare = SPARED
			_late = 0
			return true
	if late:
		_calm = 0.0
		if _moved > 0:
			# Az imént nőtt, és nem bírta.
			_patience = minf(_patience * 2.0, LONGEST)
			return _go(-1, mean)
		_late += 1
		if _late >= 2 and step > 0 and _spare <= 0.0:
			return _go(-1, mean)
		return false
	_late = 0
	_calm += length
	if _moved > 0 and _calm >= 3.0:
		_moved = 0
	if step == ladder.size() - 1 or _calm < _patience or heat >= WARM:
		return false
	var growth := ladder[step + 1] / ladder[step]
	if drawn > 0.0 and drawn * growth * growth > aim * ROOMY:
		return false
	return _go(1, mean)


func _go(way: int, mean: float) -> bool:
	step = clampi(step + way, 0, ladder.size() - 1)
	_moved = way
	_before = mean
	_late = 0
	_calm = 0.0
	return true


# Lassítja-e már a rendszer a telefont a meleg miatt.
func _feel_heat(length: float) -> void:
	_heat_wait -= length
	if _heat_wait > 0.0 or not Engine.has_singleton("AndroidRuntime") or OS.get_version().to_int() < 10:
		return
	_heat_wait = 5.0
	var context: Variant = Engine.get_singleton("AndroidRuntime").getApplicationContext()
	var power: Variant = context.getSystemService("power") if context != null else null
	if power != null:
		_heat = power.getCurrentThermalStatus()
