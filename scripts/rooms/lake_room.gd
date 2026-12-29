extends LevelRoom
## Tavas pálya: part az erdő szélén, hosszú tó úszó rönkökkel, alatta egy lefelé vezető akna,
## a túlsó oldalon meredek hegy. Itt lakik majd a durbincs.
## A hegyre sima ugrással nem lehet feljutni: a pici platformjai ahhoz túl messze vannak egymástól.
## Egy későbbi eszköz kell majd hozzá, amivel Lamby magasabbra ugrik.

const WATER := preload("res://shaders/water.gdshader")
const LEVEL := 22.0
const EAST := 6500.0
const TOP := -4200.0
# A menedékház párkánya, félúton.
const HUT := -2050.0
# E fölött havas a hegy.
const SNOW := -2650.0
# A hegy vonala a tövétől a csúcsáig.
const SLOPE: Array[Vector2] = [
	Vector2(3690, -8), Vector2(3840, -400), Vector2(4010, -860), Vector2(4150, -1200), Vector2(4290, -1560),
	Vector2(4335, -1700), Vector2(4400, HUT), Vector2(5130, HUT), Vector2(5180, -2300), Vector2(5330, -2760),
	Vector2(5500, -3180), Vector2(5560, -3420), Vector2(5610, -3700), Vector2(5730, -3990), Vector2(5830, TOP),
]
# Kipróbálható helyőrző: ekkora magasságkülönbségekkel jönnek a pici platformok (sima ugrással 96 érhető el).
const TODO_STEP := 162.0

var _cliff := PackedVector2Array()
var _bed := PackedVector2Array()


func _build() -> void:
	bounds = Rect2(0, TOP - 560, EAST, 1160 - TOP + 560)
	start = Vector2(260, -34)
	anchor = Vector2(700, -130)
	var rng := RandomNumberGenerator.new()
	rng.seed = 7

	var shore := PackedVector2Array([Vector2(-700, -62), Vector2(0, -60), Vector2(260, -46), Vector2(560, -16), Vector2(860, 0), Vector2(1500, 0)])
	var bed_left := PackedVector2Array([Vector2(1500, 0), Vector2(1640, 46), Vector2(1840, 122), Vector2(2060, 196), Vector2(2200, 226), Vector2(2300, 232)])
	var bed_right := PackedVector2Array([Vector2(2760, 232), Vector2(2880, 224), Vector2(3060, 176), Vector2(3260, 104), Vector2(3440, 40), Vector2(3560, 0)])
	var shaft := PackedVector2Array([Vector2(2300, 232), Vector2(2300, 1000), Vector2(2760, 1000), Vector2(2760, 232)])
	_cliff = PackedVector2Array([Vector2(3560, 0)])
	for i in SLOPE.size() - 1:
		# A menedékház párkánya sík marad.
		if SLOPE[i].y == SLOPE[i + 1].y:
			_cliff.append(SLOPE[i])
		else:
			var part := InkMesh.wobble(PackedVector2Array([SLOPE[i], SLOPE[i + 1]]), 5.0, rng, 42.0, false)
			part[0] = SLOPE[i]
			_cliff.append_array(part.slice(0, -1))
	_cliff.append(SLOPE[SLOPE.size() - 1])
	_cliff.append(Vector2(EAST + 500, TOP))
	var whole := shore + bed_left.slice(1) + shaft.slice(1) + bed_right.slice(1) + _cliff.slice(1)
	_bed = PackedVector2Array([Vector2(0, 0)]) + bed_left + bed_right
	ground(whole)
	# A pálya két vége: balra az erdő sűrűje, jobbra a szikla zárja le.
	ground(PackedVector2Array([Vector2(0, -900), Vector2(0, -40)]))
	ground(PackedVector2Array([Vector2(EAST - 120, TOP - 500), Vector2(EAST - 120, TOP)]))

	sky(Color(0.3, 0.4, 0.55), Color(0.72, 0.74, 0.76), Color(0.99, 0.84, 0.7), Color(1.0, 0.9, 0.74, 0.55), Vector2(0.66, 0.2), 0.05)
	_far(rng)
	_cave(rng, shaft)
	_land(rng, shore, bed_left, bed_right, shaft)
	_logs(rng)
	_perches(rng)
	_hut(rng)
	_plants(rng, shore)
	_water()


func _far(rng: RandomNumberGenerator) -> void:
	var clouds := InkMesh.new()
	for i in 15:
		Scenery.cloud(clouds, rng, Vector2(-500.0 + i * 190.0 + rng.randf_range(-60, 60), rng.randf_range(-600, -270)), rng.randf_range(200, 460), Color(1, 0.93, 0.87, 0.2))
	layer(clouds, -50, Vector2(0.06, 0.05))
	# Felhőtenger: a hegyen félúton átér rajta, onnan már lenéz rá.
	var sea := InkMesh.new()
	for i in 26:
		Scenery.cloud(sea, rng, Vector2(-500.0 + i * 120.0 + rng.randf_range(-50, 50), -470.0 + rng.randf_range(-46, 46)), rng.randf_range(260, 520), Color(1, 0.96, 0.93, 0.34))
	var far := InkMesh.new()
	Scenery.ridge(far, rng, -500, 2700, -110, 270, 190, Color(0.55, 0.62, 0.72), Color(0.85, 0.8, 0.77), 700)
	layer(far, -45, Vector2(0.12, 0.1))
	layer(sea, -44, Vector2(0.15, 0.155))
	var hills := InkMesh.new()
	Scenery.ridge(hills, rng, -600, 3300, -70, 130, 230, Color(0.48, 0.58, 0.64), Color(0.76, 0.78, 0.77), 700, false)
	for i in 95:
		var x := -560.0 + i * 40.0 + rng.randf_range(-14, 14)
		Scenery.spruce(hills, rng, Vector2(x, -46 + rng.randf_range(-12, 16)), rng.randf_range(60, 125), Color(0.42, 0.53, 0.59), Color(0.56, 0.66, 0.69), 0.0, 0.05)
	layer(hills, -40, Vector2(0.24, 0.2))
	var mist := InkMesh.new()
	mist.quad(Vector2(-900, -190), Vector2(5200, -190), Vector2(5200, 20), Vector2(-900, 20), Color(0.9, 0.86, 0.82, 0.0), Color(0.9, 0.86, 0.82, 0.0), Color(0.88, 0.87, 0.85, 0.62), Color(0.88, 0.87, 0.85, 0.62))
	mist.quad(Vector2(-900, 20), Vector2(5200, 20), Vector2(5200, 900), Vector2(-900, 900), Color(0.88, 0.87, 0.85, 0.62), Color(0.88, 0.87, 0.85, 0.62), Color(0.7, 0.76, 0.78, 0.9), Color(0.7, 0.76, 0.78, 0.9))
	layer(mist, -35, Vector2(0.3, 0.26))
	# Az erdő a túlparton és a bal szélen, közelebb.
	var wood := InkMesh.new()
	for i in 78:
		var x := -700.0 + i * 52.0 + rng.randf_range(-20, 20)
		Scenery.spruce(wood, rng, Vector2(x, 6 + rng.randf_range(-10, 24)), rng.randf_range(120, 260) * (1.25 if x < 500.0 else 0.85), Color(0.27, 0.39, 0.44), Color(0.43, 0.56, 0.56), 0.0, 0.07)
	Scenery.ridge(wood, rng, -900, 3900, 6, 26, 90, Color(0.27, 0.39, 0.42), Color(0.21, 0.31, 0.36), 900, false)
	layer(wood, -30, Vector2(0.46, 0.42))


# A meder és az akna hátsó fala: ez látszik a víz mögött.
func _cave(rng: RandomNumberGenerator, shaft: PackedVector2Array) -> void:
	var wall := InkMesh.new()
	var pool := PackedVector2Array([Vector2(1500, LEVEL), Vector2(3560, LEVEL), Vector2(3440, 60), Vector2(2880, 240), Vector2(2790, 260), Vector2(2270, 260), Vector2(2060, 210)])
	wall.shape(pool, Color(0.33, 0.5, 0.55), Color(0.16, 0.27, 0.34))
	wall.quad(Vector2(2296, 236), Vector2(2764, 236), Vector2(2764, 1010), Vector2(2296, 1010), Color(0.16, 0.27, 0.34), Color(0.16, 0.27, 0.34), Color(0.09, 0.16, 0.23), Color(0.09, 0.16, 0.23))
	for i in 46:
		var at := Vector2(rng.randf_range(2310, 2750), rng.randf_range(250, 990))
		var r := rng.randf_range(16, 52)
		var dim := 1.0 - (at.y - 250.0) / 900.0
		var ring := PackedVector2Array()
		for k in 7:
			ring.append(at + Vector2.from_angle(TAU * k / 7.0) * Vector2(r, r * 0.62) * rng.randf_range(0.75, 1.1))
		wall.shape(ring, Color(0.27, 0.38, 0.44, 0.34 * dim), Color(0.08, 0.13, 0.18, 0.4 * dim), Color(0.03, 0.05, 0.09, 0.5 * dim), 1.6)
	for i in 26:
		var x := rng.randf_range(1700, 3400)
		if x > 2270.0 and x < 2790.0:
			continue
		Scenery.reeds(wall, rng, Vector2(x, 240), rng.randf_range(60, 130), 5, Color(0.27, 0.46, 0.42), Color(0.14, 0.29, 0.31), false)
	layer(wall, -12)
	var ledges := InkMesh.new()
	for i in 9:
		var y := 312.0 + i * 78.0
		var x := shaft[0].x + 95.0 if i % 2 == 0 else shaft[2].x - 95.0
		platform(Vector2(x, y), 190)
		Scenery.shelf(ledges, rng, Vector2(x, y), 190, Color(0.46, 0.54, 0.58))
	# Fölül mindkét oldalon van párkány, így mindkét partra ki lehet jutni.
	platform(Vector2(shaft[2].x - 95.0, 312), 190)
	Scenery.shelf(ledges, rng, Vector2(shaft[2].x - 95.0, 312), 190, Color(0.46, 0.54, 0.58))
	layer(ledges, -4)


func _land(rng: RandomNumberGenerator, shore: PackedVector2Array, left: PackedVector2Array, right: PackedVector2Array, shaft: PackedVector2Array) -> void:
	var land := InkMesh.new()
	var top := Color(0.38, 0.3, 0.28)
	var deep := Color(0.11, 0.1, 0.14)
	Scenery.soil(land, shore, 1700, top, deep)
	Scenery.soil(land, left, 1700, top, deep)
	Scenery.soil(land, PackedVector2Array([shaft[1], shaft[2]]), 1700, Color(0.13, 0.13, 0.17), deep)
	Scenery.soil(land, right, 1700, top, deep)
	var rock := Color(0.47, 0.47, 0.53)
	Scenery.soil(land, _cliff, 1700, rock.lightened(0.12), Color(0.17, 0.16, 0.21), -2600.0, 1300.0)
	# A szikla töve egyenetlenül nyúlik bele a földbe.
	var root := PackedVector2Array([Vector2(3562, 2), Vector2(3562, 1700)])
	var foot := 1700.0
	while foot > 40.0:
		root.append(Vector2(3562 - rng.randf_range(6, 74) * smoothstep(0.0, 260.0, foot), foot))
		foot -= rng.randf_range(26, 70)
	land.shape(root, rock.lightened(0.12).lerp(Color(0.17, 0.16, 0.21), smoothstep(-2600.0, 1300.0, 0.0)), Color(0.17, 0.16, 0.21))
	Scenery.stones(land, rng, Rect2(-600, 30, 5600, 1150), 420, Color(0.36, 0.32, 0.33), _is_earth)
	Scenery.stones(land, rng, Rect2(3700, TOP, EAST - 3300, -TOP), 760, Color(0.5, 0.5, 0.57), _is_earth)
	# Repedések a sziklán.
	for i in 260:
		var at := Vector2(rng.randf_range(3760, EAST), rng.randf_range(TOP, 40))
		if not _is_earth(at, 34.0):
			continue
		land.stroke(PackedVector2Array([at, at + Vector2(rng.randf_range(-12, 12), 24), at + Vector2(rng.randf_range(-6, 20), 48), at + Vector2(rng.randf_range(0, 34), 86)]), 2.2, Color(Scenery.LINE, 0.45), false, true)
	var grass := Color(0.5, 0.62, 0.38)
	var moss := Color(0.25, 0.37, 0.28)
	Scenery.turf(land, rng, shore, grass, moss)
	Scenery.turf(land, rng, PackedVector2Array([SLOPE[6], SLOPE[7]]), grass, moss, 9.0)
	var sand := Color(0.62, 0.54, 0.43)
	Scenery.turf(land, rng, left, sand, sand.darkened(0.45), 9.0)
	Scenery.turf(land, rng, right, sand, sand.darkened(0.45), 9.0)
	Scenery.edge(land, shaft)
	Scenery.edge(land, _cliff)
	_snow(land, rng)
	layer(land, -3)


func _is_earth(at: Vector2, margin: float) -> bool:
	if at.x > 3560.0:
		return at.y > TOP + margin and at.x - margin > _slope_at(at.y - margin) and absf(at.y - HUT - 6.0) > margin and at.y < 1160.0
	if at.x > 1500.0 - margin:
		if at.x > 2300.0 - margin and at.x < 2760.0 + margin:
			return at.y > 1000.0 + margin
		return at.y > 250.0 + margin
	return at.y > 20.0 + margin


func _logs(rng: RandomNumberGenerator) -> void:
	var logs := InkMesh.new()
	for i in 8:
		var at := Vector2(1690.0 + i * 236.0, 6.0 if i % 2 == 0 else 2.0)
		var width := 138.0 if i % 3 != 1 else 116.0
		platform(at, width)
		Scenery.log_float(logs, rng, at, width)
	layer(logs, -2)


# Hó a hegy felső részén: vastag sapka a csúcson, foltok az oldalán.
func _snow(land: InkMesh, rng: RandomNumberGenerator) -> void:
	var white := Color(0.95, 0.97, 1.0)
	var shade := Color(0.7, 0.78, 0.9)
	for i in 34:
		var y := lerpf(SNOW, TOP + 90.0, pow(float(i) / 33.0, 0.8)) + rng.randf_range(-20, 20)
		var tall := rng.randf_range(34, 92)
		var wide := rng.randf_range(24, 110)
		var points := PackedVector2Array([Vector2(_slope_at(y), y)])
		points.append(Vector2(_slope_at(y) + wide * 0.6, y - tall * 0.1))
		points.append(Vector2(_slope_at(y) + wide, y + tall * 0.24))
		for k in 5:
			var u := (k + 1) / 5.0
			points.append(Vector2(lerpf(_slope_at(y) + wide, _slope_at(y + tall), u) + 2.0, lerpf(y + tall * 0.24, y + tall, u) + (9.0 if k % 2 == 0 else -5.0)))
		land.shape(points, white, shade, Color(0.42, 0.48, 0.6), 1.2)
	Scenery.turf(land, rng, PackedVector2Array([SLOPE[SLOPE.size() - 1], Vector2(EAST + 500, TOP)]), white, shade, 26.0)


# A hegy pici platformjai.
func _perches(rng: RandomNumberGenerator) -> void:
	var rocks := InkMesh.new()
	var y := -TODO_STEP
	var i := 0
	while y > TOP + 60.0:
		# A párkány környékén nem kell.
		if y < HUT + 60.0 and y > HUT - 100.0:
			y -= 40.0
			continue
		var wide := 58.0 if i % 2 == 0 else 48.0
		# A hegy oldala ezen a magasságon.
		var wall := _slope_at(y)
		var at := Vector2(wall - wide * 0.5 + 4.0 - (34.0 if i % 2 == 1 else 0.0), y)
		platform(at, wide)
		# Kőtalp, amivel a hegyhez kapcsolódik.
		var color := Color(0.52, 0.52, 0.58)
		rocks.shape(PackedVector2Array([at + Vector2(-wide * 0.42, 8), Vector2(wall + 14, y + 6), Vector2(_slope_at(y + 44) + 14, y + 46), Vector2(_slope_at(y + 36) - 2, y + 36)]),
			color.darkened(0.1), color.darkened(0.45), Scenery.LINE, 2.2)
		Scenery.shelf(rocks, rng, at, wide, color, 16.0)
		var snowy := y < SNOW
		Scenery.turf(rocks, rng, PackedVector2Array([at - Vector2(wide * 0.5, 0), at + Vector2(wide * 0.5, 0)]),
			Color(0.95, 0.97, 1.0) if snowy else Color(0.55, 0.64, 0.45), Color(0.7, 0.78, 0.9) if snowy else Color(0.3, 0.39, 0.32), 6.0 if snowy else 5.0)
		y -= TODO_STEP
		i += 1
	layer(rocks, -2)


# Menedékház hegymászóknak, a hegy párkányán.
func _hut(rng: RandomNumberGenerator) -> void:
	var hut := InkMesh.new()
	MountainHut.draw(hut, rng, Vector2(4790, HUT), Vector2(5150, HUT - 190))
	layer(hut, -4)
	add_child(MountainHut.sign_text(Vector2(4790, HUT)))


func _slope_at(y: float) -> float:
	for i in SLOPE.size() - 1:
		if y <= SLOPE[i].y and y > SLOPE[i + 1].y and SLOPE[i].y != SLOPE[i + 1].y:
			return lerpf(SLOPE[i].x, SLOPE[i + 1].x, (y - SLOPE[i].y) / (SLOPE[i + 1].y - SLOPE[i].y))
	return SLOPE[0].x if y > TOP else SLOPE[SLOPE.size() - 1].x


func _plants(rng: RandomNumberGenerator, shore: PackedVector2Array) -> void:
	var back := InkMesh.new()
	# Az erdő széle.
	for i in 13:
		var x := -260.0 + i * 74.0 + rng.randf_range(-26, 26)
		var tall := lerpf(560, 250, clampf(x / 760.0, 0.0, 1.0)) * rng.randf_range(0.85, 1.12)
		Scenery.spruce(back, rng, Vector2(x, _shore_height(shore, x) + 6), tall, Color(0.13, 0.24, 0.26), Color(0.31, 0.47, 0.43), 1.6)
	Scenery.boulder(back, rng, Vector2(1010, 0), Vector2(120, 58), Color(0.5, 0.5, 0.56))
	Scenery.boulder(back, rng, Vector2(1090, 0), Vector2(66, 32), Color(0.54, 0.53, 0.58))
	Scenery.boulder(back, rng, Vector2(EAST - 40, TOP), Vector2(250, 210), Color(0.6, 0.63, 0.7))
	for i in 60:
		var x := rng.randf_range(0, 1470)
		Scenery.tuft(back, rng, Vector2(x, _shore_height(shore, x)), rng.randf_range(10, 24), Color(0.56, 0.68, 0.4), Color(0.27, 0.42, 0.29))
	for i in 24:
		var x := rng.randf_range(SLOPE[6].x + 20.0, SLOPE[7].x)
		Scenery.tuft(back, rng, Vector2(x, HUT), rng.randf_range(10, 22), Color(0.56, 0.68, 0.4), Color(0.27, 0.42, 0.29))
	for x: float in [1466.0, 1548.0, 3526.0]:
		Scenery.reeds(back, rng, Vector2(x, _shore_height(_bed, x) + 4), 112, 9, Color(0.56, 0.62, 0.38), Color(0.29, 0.4, 0.28))
	layer(back, -5)
	# Elöl, Lamby előtt.
	var front := InkMesh.new()
	for x: float in [1622.0, 3452.0]:
		Scenery.reeds(front, rng, Vector2(x, _shore_height(_bed, x) + 6), 96, 5, Color(0.42, 0.5, 0.32), Color(0.2, 0.31, 0.24))
	for i in 24:
		var x := rng.randf_range(20, 1440)
		Scenery.tuft(front, rng, Vector2(x, _shore_height(shore, x) + 9), rng.randf_range(12, 19), Color(0.38, 0.52, 0.32), Color(0.2, 0.33, 0.24))
	layer(front, 8)


func _shore_height(line: PackedVector2Array, x: float) -> float:
	for i in line.size() - 1:
		if x <= line[i + 1].x:
			return lerpf(line[i].y, line[i + 1].y, clampf((x - line[i].x) / (line[i + 1].x - line[i].x), 0.0, 1.0))
	return line[line.size() - 1].y


func _water() -> void:
	var water := WaterArea.new()
	# A meder alakját követi, hogy a víz ne lógjon rá a földre.
	water.outline = PackedVector2Array([Vector2(1540, LEVEL - 12), Vector2(3510, LEVEL - 12), Vector2(3494, LEVEL), Vector2(3440, 40), Vector2(3260, 104), Vector2(3060, 176), Vector2(2880, 224), Vector2(2760, 232), Vector2(2760, 1000),
		Vector2(2300, 1000), Vector2(2300, 232), Vector2(2200, 226), Vector2(2060, 196), Vector2(1840, 122), Vector2(1640, 46), Vector2(1567, LEVEL)])
	water.level = LEVEL
	water.z_index = 6
	var look := ShaderMaterial.new()
	look.shader = WATER
	look.set_shader_parameter("shallow", Color(0.42, 0.66, 0.7, 0.34))
	look.set_shader_parameter("deep", Color(0.08, 0.2, 0.3, 0.44))
	look.set_shader_parameter("foam", Color(0.93, 0.98, 0.97, 0.85))
	water.material = look
	add_child(water)
