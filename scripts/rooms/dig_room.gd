extends OutdoorRoom
## Dombtető az erdő fölött. Az út egy mély horhosba megy le, amit egy beszorult, óriási szikla zár el.
## Itt vár a vakondember a papírokra, addig nem kezdhet neki a munkának.

const EAST := 2240.0
# Az árok alja (képpont, lefelé), és hol kezdődik a szikla.
const FLOOR := 210.0
const STONE_AT := Vector3(1806, -FLOOR + 104.0, 34)
const STONE_SIZE := Vector3(250, 216, 186)
# Hol kezd mélyülni az út, és milyen messze van tőle hátrafelé az árok fala.
const CUT := 770.0
const WALL := 112.0
# Milyen mélyen van a völgy a domb alatt, és hol a tó benne.
const VALLEY := 900.0
const LAKE := Vector2(700, -5150)
const LAKE_LEVEL := 78.0 - VALLEY + 62.0
const MOLE := Vector3(1508, -FLOOR, -62)
const TIMBER := Color(0.7, 0.53, 0.36)
const OLD_TIMBER := Color(0.5, 0.39, 0.31)
const IRON := Color(0.32, 0.32, 0.37)
const RED := Color(0.78, 0.25, 0.2)
const PALE := Color(0.93, 0.9, 0.83)
# A földrétegek alsó határa a gyeptől mérve, és a színük.
const LAYERS: Array = [
	[34.0, Color(0.33, 0.25, 0.21)], [104.0, Color(0.6, 0.44, 0.31)], [134.0, Color(0.68, 0.59, 0.47)],
	[226.0, Color(0.55, 0.37, 0.27)], [262.0, Color(0.63, 0.51, 0.4)], [420.0, Color(0.42, 0.34, 0.32)],
]

# A járható út, és a domb eredeti felszíne, mielőtt az út belevágódott.
var _walk: Landscape
var _hill: Landscape
# A szikla lapjai: (kifelé mutató irány, távolság).
var _sides: Array[Vector4] = []
# Fűcsomók a sziklafal repedéseiben.
var _ledge_tufts: Array[Transform3D] = []


func _build() -> void:
	bounds = Rect2(0, -820, EAST, 1420)
	start = Vector2(200, -80)
	exits = {"nyugat": {"side": -1.0, "to": "forest", "door": "osveny"}}
	mood = {
		"sun_angle": Vector3(-44, -38, 0), "shade": Vector4(0.55, 0.62, 0.73, 0), "sun": Vector4(0.46, 0.4, 0.23, 0),
		"mist": Vector4(0.74, 0.81, 0.85, 0), "mist_range": Vector4(20, 125, 0.88, 0),
		"high": Color(0.36, 0.53, 0.72), "middle": Color(0.68, 0.79, 0.85), "low": Color(0.96, 0.9, 0.78),
		"glow": Color(1.0, 0.92, 0.72, 0.5), "cloud": Color(1.0, 0.98, 0.95, 0.6), "light": Vector2(0.2, 0.3),
	}
	var way := PackedVector2Array([
		Vector2(-700, -36), Vector2(0, -62), Vector2(260, -84), Vector2(520, -84), Vector2(700, -66), Vector2(860, -20),
		Vector2(1000, 50), Vector2(1130, 124), Vector2(1240, 178), Vector2(1340, 204), Vector2(1450, FLOOR), Vector2(1700, FLOOR),
	])
	_hill = Landscape.new(PackedVector2Array([Vector2(-700, -36), Vector2(0, -62), Vector2(260, -84), Vector2(520, -84), Vector2(790, -92), Vector2(834, -150), Vector2(872, -236), Vector2(960, -268), Vector2(1240, -262), Vector2(1500, -252), Vector2(1900, -246), Vector2(2300, -262), Vector2(3000, -256)]), _paint)
	_prepare(way + PackedVector2Array([Vector2(3000, FLOOR)]), 57)
	_walk = _land
	# Elöl jobbra is meredek földfal emelkedik: a szikla a két fal közé szorult, sem elöl, sem oldalt nem lehet megkerülni.
	_land = Landscape.new(way + PackedVector2Array([Vector2(1840, FLOOR - 16), Vector2(1916, 84), Vector2(1968, -70), Vector2(2024, -186), Vector2(2110, -236), Vector2(2300, -254), Vector2(3000, -250)]), _paint)
	_land.jitter = 0.0
	_shape_stone()
	_block()
	_terrain()
	_valley()
	_plants()
	_stone()
	_wall_details()
	_shoring()
	_works()
	_things()
	_mole()


# ---- Domborzat

# Milyen mélyen van az út az eredeti felszín alatt.
func _cut(x: float) -> float:
	return maxf(0.0, _hill.height_at(x) - _walk.height_at(x)) if x > CUT else 0.0


# Az árok fala ennyit dől hátra.
func _batter(x: float) -> float:
	return 8.0 + 0.1 * _cut(x)


# A fal tövének és a peremének a mélysége; nem egyenes vonalban fut.
func _foot(x: float) -> float:
	return -WALL - _land.rough(x * 1.6, 0, 60.0) * 22.0


func _floor(x: float, z: float) -> float:
	if x > 1700.0 and z > 40.0:
		return _land.height_at(x)
	if z > _foot(x):
		return _walk.height_at(x)
	if z < BACK:
		return _ground_height(x, z)
	var up := clampf((_foot(x) - z) / _batter(x), 0.0, 1.0)
	return lerpf(_walk.height_at(x), _brow(x, z), up)


# A domb felszíne a perem mögött.
func _brow(x: float, z: float) -> float:
	return _hill.height_at(x) + _land.rough(x, 0, z) * minf(26.0, maxf(0.0, -z - 45.0) * 0.2)


# A domb mögött széles völgy, az alján tó, a túloldalán újra emelkedik az erdő.
func _ground_height(x: float, z: float) -> float:
	var away := -z + BACK
	var fall := VALLEY * smoothstep(-500.0, 3400.0, away) - VALLEY * smoothstep(-500.0, 3400.0, 0.0)
	var bumps := _spot.get_noise_2d(x * 0.35, z * 0.35) * minf(130.0, away * 0.1)
	var beyond := 1150.0 * smoothstep(5200.0, 9000.0, away) * (0.8 + _spot.get_noise_2d(x * 0.14, 9.0) * 1.2)
	var high := _brow(x, maxf(z, BACK)) - fall + bumps + beyond - 4.0
	# A tó medre.
	var shore := ((Vector2(x, z) - LAKE) / Vector2(1500, 560)).length() + _spot.get_noise_2d(x * 0.5, z * 0.5) * 0.5
	return lerpf(minf(high, LAKE_LEVEL - 40.0), high, smoothstep(0.75, 1.15, shore))


# Az ároknál csupasz a part eleje: ami oda nőne, a dombtető elejére kerül.
func _bank(x: float, down: float) -> Vector3:
	return super(x if x < 760.0 or x > 2300.0 else fposmod(x * 7.3, 760.0), down)


# Az árokban nem nő fű és fa.
func _trail_gap(x: float, z: float) -> float:
	if _cut(x) > 14.0 and z > _foot(x) - _batter(x) - 6.0:
		return -20.0
	return super(x, z)


func _tuft(at: Vector3, size: float) -> void:
	if at.z > 40.0 and _hill.height_at(at.x) - _land.height_at(at.x) > 40.0 and at.x < 2090.0:
		return
	super(at, size)


func _earth_color(at: Vector3, normal: Vector3, spot: float) -> Color:
	if at.z < BACK:
		return MOSS.lerp(GRASS, 0.4 + spot)
	var deep := _hill.height_at(at.x) - at.y
	var dug := smoothstep(6.0, 46.0, _cut(at.x))
	if normal.y > 0.55 and at.z > _foot(at.x) + 2.0 and (at.x < 1700.0 or at.z < 40.0):
		# Lent letaposott föld, fönt füves dombtető ösvénnyel.
		return super(at, normal, spot).lerp(Color(0.58, 0.45, 0.33).lightened(maxf(0.0, spot) * 0.3), dug)
	var color := _layer(deep + spot * 34.0 + _spot.get_noise_2d(at.x * 3.0, at.y) * 12.0)
	if at.z > 40.0:
		# A part eleje: fönt a gyep lóg le róla, az ároknál csupasz föld.
		var raw := smoothstep(20.0, 70.0, _hill.height_at(at.x) - _land.height_at(at.x)) * (1.0 - smoothstep(2200.0, 2500.0, at.x))
		return color.lerp(MOSS.lerp(GRASS, 0.35 + spot), _turf(at, _land.under if normal.y < 0.55 else 0.0, spot) * (1.0 - raw))
	return color.lerp(MOSS.lerp(GRASS, 0.4 + spot), maxf(1.0 - dug, 1.0 - smoothstep(2.0, 15.0, deep)))


# Milyen föld van ennyivel a gyep alatt.
func _layer(deep: float) -> Color:
	for i in LAYERS.size() - 1:
		if deep < float(LAYERS[i][0]) + 5.0:
			return (LAYERS[i][1] as Color).lerp(LAYERS[i + 1][1], smoothstep(-5.0, 5.0, deep - float(LAYERS[i][0])))
	return (LAYERS[-1][1] as Color).lerp(DEEP, smoothstep(420.0, 800.0, deep))


# A dombtető, az út, az árok hátsó fala egy hálóban, és a part eleje.
func _terrain() -> void:
	var ink := SolidMesh.new()
	ink.stuff = SolidMesh.Stuff.GROUND
	ink.smooth = true
	var before := PackedVector3Array()
	var line := _walk.line
	for i in line.size() - 1:
		var a := line[i]
		var b := line[i + 1]
		var parts := maxi(1, int(a.distance_to(b) / 30.0))
		for k in parts + (1 if i == line.size() - 2 else 0):
			var x := lerpf(a.x, b.x, float(k) / parts)
			if x > EAST + 260.0:
				break
			var row := _section(x)
			if not before.is_empty():
				# Ahol nincs árok, ott a fal tizenkét sora egy keskeny sávvá lapul: egyetlen lap elég belőle.
				var flat := _cut(x) <= 0.5 and _cut(before[0].x) <= 0.5
				var n := 0
				while n < row.size() - 1:
					var next := 17 if flat and n == 5 else n + 1
					var normal := (row[n] - before[n]).cross(before[next] - before[n]).normalized()
					var tones := PackedColorArray()
					for p: Vector3 in [before[n], row[n], row[next], before[next]]:
						tones.append(_paint(p, normal))
					ink.quad(before[n], row[n], row[next], before[next], tones[0], tones[1], tones[2], tones[3])
					n = next
			before = row
	ink.done()
	_land.front(ink, 0, _land.line.size() - 1, 620.0, _bulge, 30.0)
	# A szikla melletti part teteje.
	var last := PackedVector3Array()
	var x := 1700.0
	while x < EAST + 280.0:
		var h := _land.height_at(x)
		var row := PackedVector3Array([Vector3(x, h, _land.lip(x, -h)), Vector3(x, h + 3.0, 62), Vector3(x, h - 2.0, 38), Vector3(x, minf(h - 40.0, -FLOOR), 26)])
		if not last.is_empty():
			for n in 3:
				var tones := PackedColorArray()
				for p: Vector3 in [last[n], row[n], row[n + 1], last[n + 1]]:
					tones.append(_grain(_earth_color(p, Vector3.UP, 0.0), p))
				ink.quad(last[n], row[n], row[n + 1], last[n + 1], tones[0], tones[1], tones[2], tones[3])
		last = row
		x += 30.0
	put(ink, false, true, _ground_material(-2600.0, 5200.0))


# A terep egy metszete elölről hátrafelé.
func _section(x: float) -> PackedVector3Array:
	var low := _walk.height_at(x)
	var foot := _foot(x)
	var back := _batter(x)
	var row := PackedVector3Array([Vector3(x, low, _land.lip(x, -low) if x < 1701.0 else 45.0), Vector3(x, low, 40), Vector3(x, low, 0), Vector3(x, low, -45), Vector3(x, low, -80)])
	var cut := _cut(x)
	var top := _brow(x, foot - back)
	for n in 13:
		var t := n / 12.0
		# Egyenetlen, kicsit teknős fal; a gyep a peremén kijjebb lóg.
		var wild := sin(PI * t) * (_land.rough(x * 2.4, t * cut * 2.4, 300.0) * 34.0 + _land.rough(x * 7.0, t * cut * 7.0, 500.0) * 16.0) * smoothstep(0.0, 120.0, cut)
		var z := foot - back * t + wild + (5.0 if n == 11 and cut > 30.0 else 0.0) * minf(1.0, cut / 90.0)
		row.append(Vector3(x, lerpf(low, top, t) if cut > 0.5 else _brow(x, foot - back * t) if n > 0 else low, z))
	for z: float in [-205.0, -245.0, -285.0, BACK - 6.0]:
		z = minf(z, foot - back - 4.0) if z > BACK else z
		row.append(Vector3(x, _brow(x, z), z))
	return row


func _valley() -> void:
	var hills := SolidMesh.new()
	hills.stuff = SolidMesh.Stuff.GROUND
	hills.smooth = true
	_land.field(hills, -5200.0, 7600.0, BACK + 4.0, -9600.0, 84, 36, _ground_height)
	put(hills, false, false, _ground_material(-2600.0, 5200.0))
	# A tó tükre: innen csak egy világos folt.
	var lake := SolidMesh.new()
	var near := Color(0.6, 0.74, 0.83)
	var far := Color(0.84, 0.91, 0.93)
	lake.quad(Vector3(LAKE.x - 2100, LAKE_LEVEL, LAKE.y + 800), Vector3(LAKE.x + 2100, LAKE_LEVEL, LAKE.y + 800), Vector3(LAKE.x + 2100, LAKE_LEVEL, LAKE.y - 800), Vector3(LAKE.x - 2100, LAKE_LEVEL, LAKE.y - 800), near, near, far, far)
	put(lake, false, false)
	# Két egymás mögötti, távoli hegylánc.
	var peaks := SolidMesh.new()
	for range_: Array in [[-10200.0, 640.0, 760.0, Color(0.42, 0.53, 0.6), 3.0], [-12600.0, 1150.0, 1350.0, Color(0.47, 0.55, 0.68), 40.0]]:
		var before := PackedVector3Array()
		for k in 61:
			var x := lerpf(-8600.0, 11000.0, k / 60.0)
			var tall: float = range_[1] + float(range_[2]) * (_spot.get_noise_2d(x * 0.11, range_[4]) + 0.5 * _spot.get_noise_2d(x * 0.36, range_[4]) + 0.22 * _spot.get_noise_2d(x * 1.1, range_[4]))
			var row := PackedVector3Array()
			for n in 5:
				var u := n / 4.0
				row.append(Vector3(x + _spot.get_noise_2d(x * 0.6, u * 900.0) * 260.0 * (1.0 - u), lerpf(-900.0, tall, u), float(range_[0]) + 900.0 * (1.0 - u) + _spot.get_noise_2d(x * 0.9, u * 700.0 + 300.0) * 700.0 * (1.0 - u)))
			if not before.is_empty():
				for n in 4:
					for face_: Array in [[before[n], row[n], row[n + 1]], [before[n], row[n + 1], before[n + 1]]]:
						var middle: Vector3 = (face_[0] + face_[1] + face_[2]) / 3.0
						var snow := smoothstep(1150.0, 1500.0, middle.y + _spot.get_noise_2d(middle.x, middle.y) * 500.0)
						var tone := (range_[3] as Color).lerp(WHITE, snow * 0.85)
						peaks.tri(face_[0], face_[1], face_[2], tone, tone, tone)
			before = row
	put(peaks, false, false)


# ---- Növényzet

func _plants() -> void:
	_woods(1150, -4600.0, 7000.0, -9000.0, func(x: float, z: float) -> float:
		# A dombtetőről ki kell látni a völgybe; az árok fölött csak néhány fa áll.
		if z > -1500.0:
			return 0.0
		if z < -4300.0 and z > -6100.0 and _ground_height(x, z) < LAKE_LEVEL + 14.0:
			return 0.0
		return 1.0 if _spot.get_noise_2d(x * 0.5, z * 0.5) > -0.22 else 0.0, Color(0.17, 0.32, 0.31), Color(0.42, 0.58, 0.45))
	_lone_trees([Vector3(-60, -520, 1.0), Vector3(1010, -470, 0.9), Vector3(1118, -300, 0.72), Vector3(1890, -262, 1.05), Vector3(2250, -290, 1.1), Vector3(1420, -760, 1.0)])
	_grass(-600.0, 2500.0, 0.45)
	# A peremen lelóg a fű az árok fölé.
	var x := CUT + 40.0
	while x < EAST + 200.0:
		var z := _foot(x) - _batter(x)
		_tufts.append(Transform3D(Basis(Vector3.UP, _rng.randf_range(-0.5, 0.5)).scaled(Vector3.ONE * _rng.randf_range(0.6, 1.1)), Vector3(x, _brow(x, z) - 3.0, z + _rng.randf_range(-7, 1))))
		x += _rng.randf_range(9, 24)
	_sow()
	_far_grass(-300.0, 2600.0, 1500)
	_flowers(60.0, EAST, 15)
	_shrubs(40.0, EAST + 100.0, 36, func(at: float, z: float) -> bool: return z < -205.0 or at < 700.0)
	var stones := SolidMesh.new()
	_pebbles(stones, -300.0, EAST + 100.0, 80, func(at: float, z: float) -> bool: return _trail_gap(at, z) > 0.0)
	put(stones, true, false)


# Kézzel elhelyezett fenyők a dombtetőn: (x, z, méret).
func _lone_trees(spots: Array[Vector3]) -> void:
	var dark := Color(0.17, 0.32, 0.31)
	var light := Color(0.42, 0.58, 0.45)
	var kinds: Array = [[], [], [], [], []]
	var plain := SolidMesh.new()
	plain.spruce(420.0, dark, light, _rng, 0.14, 6, 8)
	var all: Array[Transform3D] = []
	for i in spots.size():
		var spot := spots[i]
		var place := Transform3D(Basis(Vector3.UP, 0.3 * sin(i * 2.1)).scaled(Vector3(spot.z, spot.z * (1.0 + 0.08 * sin(i * 3.7)), spot.z)), Vector3(spot.x, _floor(spot.x, spot.y) - 6.0, spot.y))
		kinds[i % 5].append(place)
		all.append(place)
	SpruceTree.grove.lock()
	for i in 5:
		var places: Array[Transform3D] = []
		places.assign(kinds[i])
		scatter(SpruceTree.leaves(i, dark, light, 2), places, PackedColorArray(), false, false, SpruceTree.look())
		scatter(SpruceTree.trunk(i), places, PackedColorArray(), true, true)
	SpruceTree.grove.unlock()
	_shadows(plain, all)


# ---- A szikla

func _shape_stone() -> void:
	var own := RandomNumberGenerator.new()
	own.seed = 5
	for i in 15:
		var up := lerpf(-0.9, 0.95, (i + 0.5) / 15.0)
		var a := i * 2.39996 + own.randf_range(-0.3, 0.3)
		var flat := sqrt(1.0 - up * up)
		_sides.append(Vector4(cos(a) * flat, up, sin(a) * flat, own.randf_range(0.78, 1.0)))
	# A két árokfal közé szorult lapjai, és a szabálytalan teteje.
	for side: Vector4 in [Vector4(-0.985, 0.17, 0.05, 0.9), Vector4(-0.42, 0.62, 0.66, 0.86), Vector4(0.25, 0.3, 0.92, 0.86), Vector4(0.3, 0.95, 0.1, 0.95)]:
		var way := Vector3(side.x, side.y, side.z).normalized()
		_sides.append(Vector4(way.x, way.y, way.z, side.w))


# Milyen messze van a felszíne a közepétől ebbe az irányba (a mérete egységében): lekerekített élű, lapos oldalú tömb.
func _stone_reach(way: Vector3) -> float:
	var sum := 0.0
	for side in _sides:
		sum += pow(maxf(0.0, way.x * side.x + way.y * side.y + way.z * side.z) / side.w, 44.0)
	var bump := _spot.get_noise_3d(way.x * 420.0, way.y * 420.0, way.z * 420.0) * 0.07 + _spot.get_noise_3d(way.x * 1500.0, way.y * 1500.0, way.z * 1500.0) * 0.035
	return pow(sum, -1.0 / 44.0) * (1.0 + bump)


## A szikla bal széle ebben a magasságban és mélységben (képpont).
func stone_left(y: float, z: float) -> float:
	var x := STONE_AT.x - STONE_SIZE.x * 1.3
	while x < STONE_AT.x:
		var at := (Vector3(x, y, z) - STONE_AT) / STONE_SIZE
		if at.length() <= _stone_reach(at.normalized()):
			return x
		x += 1.0
	return STONE_AT.x


# Az ütközője: Lamby magasságáig függőleges, fölötte a szikla körvonalát követi. A teteje a pálya jobb széléig zár.
func _block() -> void:
	var left := INF
	for y in range(0, 140, 14):
		for z: float in [-14.0, 10.0, 34.0, 58.0]:
			left = minf(left, stone_left(-FLOOR + y, z))
	var shape := ConvexPolygonShape2D.new()
	var high := FLOOR - 230.0
	shape.points = PackedVector2Array([Vector2(left, FLOOR + 60), Vector2(left, FLOOR - 130), Vector2(maxf(left, stone_left(-high, 0.0)), high), Vector2(STONE_AT.x, FLOOR - 310), Vector2(EAST + 200, FLOOR - 310), Vector2(EAST + 200, FLOOR + 60)])
	_solid(shape, Vector2.ZERO, false)


func _stone() -> void:
	const SIDES := 52
	const ROWS := 28
	var ink := SolidMesh.new()
	ink.stuff = SolidMesh.Stuff.CRAG
	ink.smooth = true
	var grid: Array[PackedVector3Array] = []
	for r in ROWS + 1:
		var row := PackedVector3Array()
		var lift := lerpf(-0.42, 0.5, float(r) / ROWS) * PI
		for k in SIDES:
			var a := TAU * k / SIDES
			var way := Vector3(cos(a) * cos(lift), sin(lift), sin(a) * cos(lift))
			row.append(STONE_AT + way * _stone_reach(way) * STONE_SIZE)
		grid.append(row)
	for r in ROWS:
		for k in SIDES:
			var n := (k + 1) % SIDES
			# Ami a földben van, az nem látszik.
			if maxf(maxf(grid[r][n].y, grid[r][k].y), maxf(grid[r + 1][k].y, grid[r + 1][n].y)) < -FLOOR - 24.0:
				continue
			var tones := PackedColorArray()
			var normal := (grid[r][k] - grid[r][n]).cross(grid[r + 1][n] - grid[r][n]).normalized()
			for p: Vector3 in [grid[r][n], grid[r][k], grid[r + 1][k], grid[r + 1][n]]:
				tones.append(_stone_tone(p, normal))
			ink.quad(grid[r][n], grid[r][k], grid[r + 1][k], grid[r + 1][n], tones[0], tones[1], tones[2], tones[3])
	ink.done()
	put(ink, true)
	_cracks()
	_rubble()


# Repedések: a felszínbe simuló, elvékonyodó sötét erek. Egy-egy sora: (szög, emelkedés, irány, hossz).
func _cracks() -> void:
	var ink := SolidMesh.new()
	var own := RandomNumberGenerator.new()
	own.seed = 14
	for crack: Array in [[1.9, 0.75, -1.25, 11], [2.05, 0.38, -0.5, 6], [1.15, 0.3, -1.9, 9], [2.62, 0.1, -1.0, 6], [1.32, -0.05, -0.3, 5]]:
		var a: float = crack[0]
		var lift: float = crack[1]
		var way: float = crack[2]
		var line := PackedVector3Array()
		var radii := PackedFloat32Array()
		for k in int(crack[3]) + 1:
			var out := Vector3(cos(a) * cos(lift), sin(lift), sin(a) * cos(lift))
			line.append(STONE_AT + out * (_stone_reach(out) - 0.002) * STONE_SIZE)
			radii.append(lerpf(1.7, 0.25, float(k) / int(crack[3])))
			var turn := way + own.randf_range(-0.85, 0.85)
			a += cos(turn) * 0.085
			lift += sin(turn) * 0.085
		ink.tube(line, radii, Color(0.29, 0.26, 0.27), Color(0.42, 0.39, 0.38), 4)
	put(ink, false, false)


func _stone_tone(at: Vector3, normal: Vector3) -> Color:
	var spot := _spot.get_noise_3d(at.x * 2.0, at.y * 2.0, at.z * 2.0)
	var color := Color(0.55, 0.53, 0.53).lerp(Color(0.66, 0.61, 0.55), clampf(0.5 + spot * 1.4, 0.0, 1.0))
	# Ferde rétegek a kőben, alul földes, fölül zuzmós és mohás.
	color = color.darkened(0.13 * smoothstep(0.55, 0.95, sin((at.y + at.x * 0.34) * 0.075 + spot * 3.0)))
	color = color.lerp(Color(0.5, 0.39, 0.3), 0.75 * (1.0 - smoothstep(6.0, 70.0, at.y + FLOOR + spot * 60.0)))
	return color.lerp(MOSS.lerp(GRASS, 0.3 + spot), smoothstep(0.5, 0.85, normal.y + spot * 0.8) * smoothstep(120.0, 220.0, at.y + FLOOR))


# Amit maga előtt tolt: kövek, feltúrt föld a tövében és ahol a falba szorult.
func _rubble() -> void:
	var own := RandomNumberGenerator.new()
	own.seed = 31
	var ink := SolidMesh.new()
	for i in 20:
		var z := own.randf_range(74, 108) if i % 2 != 0 else own.randf_range(-104, -78)
		var s := 8.0 + 26.0 * pow(own.randf(), 2.2)
		var x := stone_left(-FLOOR + 6.0, z) + own.randf_range(-6, 22) - s * 0.2 if i % 2 == 0 else 1552.0 + i * 11.0 + own.randf_range(-16, 16)
		ink.rock(Vector3(x, -FLOOR + (3.0 if z > 0.0 else -s * 0.18), z), Vector3(s * 1.3, s * 0.85, s * 1.1), Color(0.56, 0.52, 0.5).lerp(LAYERS[4][1], own.randf_range(0.0, 0.7)), own, 8, 3)
	put(ink, true)
	var soil := SolidMesh.new()
	soil.stuff = SolidMesh.Stuff.GROUND
	soil.smooth = true
	# A fal mellé fölgyűrt föld.
	for heap: Array in [[Vector3(1600, -FLOOR - 6, -122), Vector3(120, 60, 74)], [Vector3(1660, -FLOOR - 9, 86), Vector3(150, 25, 40)], [Vector3(1732, -FLOOR - 9, 92), Vector3(130, 33, 46)]]:
		soil.rock(heap[0], heap[1], LAYERS[4][1], own, 18, 6)
	put(soil)


# ---- Az árok fala

# A fal egy pontja: t = 0 a tövében, 1 a peremén, out képponttal kijjebb.
func _on_wall(x: float, t: float, out := 0.0) -> Vector3:
	return Vector3(x, lerpf(_walk.height_at(x), _hill.height_at(x), t), _foot(x) - _batter(x) * t + out)


# Kövek és gyökerek a falban.
func _wall_details() -> void:
	var own := RandomNumberGenerator.new()
	own.seed = 12
	var ink := SolidMesh.new()
	for i in 120:
		var x := own.randf_range(930, EAST + 120)
		var cut := _cut(x)
		# A legtöbb a kavicsos rétegekben ül.
		var deep := (119.0 if i % 2 == 0 else 244.0) + own.randfn(0.0, 9.0) if i % 5 > 0 else own.randf_range(50, 300)
		if deep > cut - 8.0:
			continue
		var s := own.randf_range(7, 17) * (1.7 if i % 5 == 0 else 1.0)
		ink.rock(_on_wall(x, 1.0 - deep / cut, -s * 0.12) - Vector3(0, s * 0.35, 0), Vector3(s * 1.4, s * 0.9, s), ROCK.lerp(LAYERS[2][1], own.randf_range(0.1, 0.8)), own, 7, 3)
	_outcrop(ink)
	put(ink, true)
	var grass := SolidMesh.new()
	grass.tuft(30.0, 7, Color(0.63, 0.73, 0.44), Color(0.36, 0.5, 0.32), own, 1.2)
	scatter(grass, _ledge_tufts, PackedColorArray(), false, false)
	var roots := SolidMesh.new()
	roots.smooth = true
	var bark := Color(0.43, 0.32, 0.25)
	for i in 46:
		var x := own.randf_range(900, EAST + 100)
		var cut := _cut(x)
		if cut < 70.0 or (x > 1140.0 and x < 1440.0):
			continue
		var at := _on_wall(x, 1.0 - 14.0 / cut, 0.0)
		var long := own.randf_range(26, 92)
		var side := own.randf_range(-0.7, 0.7)
		var fat := own.randf_range(1.5, 3.4)
		var line := PackedVector3Array([at - Vector3(0, 0, 7)])
		var radii := PackedFloat32Array([fat * 1.2])
		for k in range(1, 5):
			var u := k / 4.0
			line.append(at + Vector3(side * long * u + sin(u * 5.0 + i) * 4.0, -long * u * u - 3.0, 7.0 + sin(u * 3.0) * 5.0 - long * u * 0.1))
			radii.append(fat * (1.0 - 0.85 * u))
		roots.tube(line, radii, bark.lightened(0.05), bark.lightened(0.2), 4 if fat < 2.4 else 5)
	put(roots, false, false)


# A perem bal vége réteges sziklafal: a rét felől sem lehet fölsétálni az árok tetejére. A rétegek sorai eltolt
# tömbökből állnak, alig ugranak ki egymásból (nincs lépcső), jobbra pedig szabálytalanul a földbe vesznek.
func _outcrop(ink: SolidMesh) -> void:
	var own := RandomNumberGenerator.new()
	own.seed = 46
	var y := 44.0
	var high := _hill.height_at(900)
	var layer := 0
	while y < high - 8.0:
		var tall := own.randf_range(34, 56)
		if high - y - tall < 26.0:
			tall = high - y + own.randf_range(-2, 5)
		var last := y + tall > high - 9.0
		# Rétegenként más árnyalat: hol szürkébb, hol homokosabb.
		var bed := ROCK.lerp([Color(0.6, 0.55, 0.5), Color(0.5, 0.5, 0.55), Color(0.66, 0.59, 0.5)][layer % 3], 0.6).darkened(0.1 * (1.0 - (y - 44.0) / (high - 44.0)))
		var corner := Vector2(838.0 + layer * 5.0 + own.randf_range(-5, 5), -102.0 - layer * 3.5 + own.randf_range(-4, 4))
		# Mögötte tömör, sötét szikla, hogy a hézagokon ne lehessen átlátni.
		ink.stuff = SolidMesh.Stuff.CRAG
		ink.box(Vector3(corner.x + 44, y - 5.0, corner.y - 140), Vector3(66, tall + 2.0, 232), bed.darkened(0.5), bed.darkened(0.6))
		ink.stuff = SolidMesh.Stuff.SMOOTH
		# Elöl a sarokkőtől jobbra, aztán a bal oldalán befelé.
		var x := corner.x - own.randf_range(0, 8)
		var to := corner.x + own.randf_range(104, 176)
		while x < to:
			var wide := own.randf_range(34, 78)
			_block_of(ink, own, Vector3(x + wide * 0.5, y + tall, corner.y - 26.0), Vector3(wide * 1.22, tall + 12.0, 70), bed, last)
			x += wide
		var z := corner.y - 58.0
		while z > -338.0:
			var deep := own.randf_range(38, 80)
			_block_of(ink, own, Vector3(corner.x + 26.0, y + tall, z - deep * 0.5), Vector3(70, tall + 9.0, deep * 1.1), bed, last)
			z -= deep
		# A réteg peremén megül a föld, abból nő ki egy-egy fűcsomó.
		for k in 5:
			var spot := Vector3(corner.x + own.randf_range(6, 120), y + tall - 3.0, corner.y + own.randf_range(-3, 5)) if k < 3 else Vector3(corner.x - own.randf_range(-3, 6), y + tall - 3.0, own.randf_range(-300, -130))
			if own.randf() < (0.95 if last else 0.6):
				_ledge_tufts.append(Transform3D(Basis(Vector3.UP, own.randf_range(-0.6, 0.6)).scaled(Vector3.ONE * own.randf_range(0.4, 0.85)), spot))
		y += tall
		layer += 1
	# Lehullott darabok a tövében.
	for i in 9:
		var s := own.randf_range(8, 19)
		var x := own.randf_range(800, 940)
		ForestThings.boulder(ink, own, Vector3(x, _walk.height_at(x) + s * 0.55, own.randf_range(-98, -84)), Vector3(s * 1.5, s, s * 1.2), ROCK.lerp(Color(0.62, 0.56, 0.49), 0.5), MOSS.lerp(GRASS, own.randf()), 7, 0.4)


# Egy tömb a sziklafalban; a top a tetejének a közepe. A legfelső réteg tetejét benőtte a gyep.
func _block_of(ink: SolidMesh, own: RandomNumberGenerator, top: Vector3, size: Vector3, bed: Color, grassy: bool) -> void:
	var tone := bed.lightened(own.randf_range(0.0, 0.1)).darkened(own.randf_range(0.0, 0.1))
	var cap := MOSS.lerp(GRASS, own.randf_range(0.3, 0.9)) if grassy or own.randf() < 0.3 else tone.lightened(0.12)
	var out := Vector3(own.randf_range(-6, 4), 0, own.randf_range(-6, 6))
	ForestThings.boulder(ink, own, top + out, size, tone, cap, 10, own.randf_range(0.0, 0.07))


# Dúcolás: álló pallók a fal előtt, két hevederfa, és ferde támaszok a földbe vert cövekekhez.
func _shoring() -> void:
	var own := RandomNumberGenerator.new()
	own.seed = 21
	var ink := SolidMesh.new()
	ink.stuff = SolidMesh.Stuff.WOOD
	var from := 1166.0
	var to := 1432.0
	# Az állvány egyetlen síkban dől, a fal kiálló részei előtt.
	var lean := Basis(Vector3.RIGHT, -0.1)
	var plane := func(x: float, up: float, out: float) -> Vector3:
		return Vector3(x, -FLOOR, -92) + lean * Vector3(0, up, out)
	var x := from
	while x < to:
		var wide := own.randf_range(19, 25)
		var low := _walk.height_at(x) + FLOOR - 8.0
		var high := 330.0 + own.randf_range(-34, 6)
		if own.randf() < 0.86:
			var tone := OLD_TIMBER.lerp(TIMBER, own.randf_range(0.0, 0.75))
			ink.box(plane.call(x + wide * 0.5, low, 0.0), Vector3(wide - 1.6, high - low, 5), tone.lightened(0.06), tone.darkened(0.14), lean * Basis(Vector3.BACK, own.randf_range(-0.012, 0.012)))
		x += wide + own.randf_range(0.5, 5.0)
	for up: float in [104.0, 214.0, 296.0]:
		var tone := TIMBER.darkened(0.06)
		ink.box(plane.call((from + to) * 0.5 + 3.0, up, 9.5), Vector3(to - from + 26.0, 13, 12), tone.lightened(0.08), tone.darkened(0.12), lean)
	for spot: float in [1212.0, 1306.0, 1400.0]:
		var ground := _walk.height_at(spot)
		var head: Vector3 = plane.call(spot, 98.0, 21.0)
		var toe := Vector3(spot, ground + 4.0, -58)
		if head.y - toe.y < 40.0:
			continue
		ink.beam(toe, head, 10.0, TIMBER.lightened(0.08), TIMBER.darkened(0.12))
		# Talpfa, amibe a támasz beül, és a cövek, ami megfogja.
		ink.box(Vector3(spot, ground - 3.0, -62), Vector3(26, 8, 28), OLD_TIMBER.lightened(0.04), OLD_TIMBER.darkened(0.16))
		ink.box(Vector3(spot, ground - 6.0, -45.5), Vector3(7, 19, 5), TIMBER, OLD_TIMBER, Basis(Vector3.RIGHT, -0.12))
	# A szikla által kettétört palló, a darabjai a tövében.
	for part: Array in [[Vector3(1570, -FLOOR + 3, -103), Vector3(1549, -FLOOR + 92, -118)], [Vector3(1520, -FLOOR + 3, 78), Vector3(1604, -FLOOR + 17, 88)]]:
		ink.beam(part[0], part[1], 9.0, TIMBER, OLD_TIMBER)
		var end: Vector3 = part[1]
		var way := (end - (part[0] as Vector3)).normalized()
		for k in 4:
			var off := Vector3(own.randf_range(-2.6, 2.6), own.randf_range(-2.6, 2.6), own.randf_range(-2.6, 2.6))
			ink.tube(PackedVector3Array([end + off - way * 3.0, end + off + way * own.randf_range(6, 15)]), PackedFloat32Array([1.9, 0.2]), TIMBER.lightened(0.16), TIMBER.lightened(0.26), 4)
	ink.stuff = SolidMesh.Stuff.SMOOTH
	_lantern(ink, plane.call(1420.0, 104.0, 24.0))
	put(ink, true)


# Viharlámpa egy kampón. Az at a kampó hegye.
func _lantern(ink: SolidMesh, at: Vector3) -> void:
	ink.smooth = true
	ink.tube(PackedVector3Array([at + Vector3(0, 7, -9), at + Vector3(0, 7, -1), at + Vector3(0, 2, 1), at + Vector3(0, 0, -2)]), PackedFloat32Array([1.1, 1.1, 1.0, 0.7]), IRON, IRON, 5)
	var foot := at - Vector3(0, 32, 0)
	for side: float in [-1.0, 1.0]:
		ink.tube(PackedVector3Array([foot + Vector3(side * 6.4, 2, 0), foot + Vector3(side * 7.4, 13, 0), foot + Vector3(side * 5.4, 24, 0), foot + Vector3(0, 32.6, 0)]), PackedFloat32Array([0.8, 0.8, 0.8, 0.8]), RED.darkened(0.2), RED.darkened(0.1), 5)
	ink.tube(PackedVector3Array([foot, foot + Vector3(0, 1, 0), foot + Vector3(0, 5, 0), foot + Vector3(0, 7, 0)]), PackedFloat32Array([6.4, 7.2, 6.6, 3.8]), RED.darkened(0.15), RED, 12)
	ink.tube(PackedVector3Array([foot + Vector3(0, 18, 0), foot + Vector3(0, 20, 0), foot + Vector3(0, 24, 0), foot + Vector3(0, 26, 0)]), PackedFloat32Array([4.6, 6.0, 3.4, 2.2]), RED, RED.darkened(0.1), 12)
	ink.smooth = false
	ink.lights = Vector2(17.6, 31.0)
	ink.pane(PackedVector2Array([Vector2(foot.x - 3.4, foot.y + 6.6), Vector2(foot.x + 3.4, foot.y + 6.6), Vector2(foot.x + 4.8, foot.y + 12), Vector2(foot.x + 3.6, foot.y + 18.4), Vector2(foot.x - 3.6, foot.y + 18.4), Vector2(foot.x - 4.8, foot.y + 12)]), foot.z + 4.6, 0.4, 0.0)
	ink.shine(foot + Vector3(0, 12, 9), Vector3(96, 0, 0), Vector3(0, 96, 0), 0.6)
	ink.shine(Vector3(foot.x + 30, -FLOOR + 1.5, -30), Vector3(150, 0, 0), Vector3(0, 0, -60), 0.34)


# ---- Munkaterület

func _works() -> void:
	var own := RandomNumberGenerator.new()
	own.seed = 77
	var ink := SolidMesh.new()
	# Kötélkorlát az árok peremén, szalagokkal.
	var stakes := PackedVector3Array()
	for i in 13:
		var x := 846.0 + i * 98.0
		if x > 1640.0 and x < 1860.0:
			# Itt dőlt be a szikla: a karókat magával vitte.
			_fence(ink, stakes)
			stakes = PackedVector3Array()
			continue
		var z := _foot(x) - _batter(x) - 13.0
		var foot := Vector3(x, _brow(x, z) - 5.0, z)
		var lean := Vector3(own.randf_range(-3, 3), 47, own.randf_range(-2, 2))
		ink.stuff = SolidMesh.Stuff.WOOD
		ink.tube(PackedVector3Array([foot, foot + lean]), PackedFloat32Array([3.0, 2.5]), OLD_TIMBER, TIMBER, 7)
		stakes.append(foot + lean * 0.86 + Vector3(0, 0, 2.4))
	_fence(ink, stakes)
	# Lezáró bak a lejárat elején.
	_trestle(ink, Vector3(742, _walk.height_at(742), -66))
	_board(ink, Vector3(906, _walk.height_at(906), -74), own)
	_barrow(ink, Vector3(1078, _walk.height_at(1078), -72))
	put(ink, true)
	# Kidobott föld az árok szélén és a talicska mellett.
	var soil := SolidMesh.new()
	soil.stuff = SolidMesh.Stuff.GROUND
	soil.smooth = true
	for heap: Array in [[Vector3(1010, 0, -226), Vector3(190, 62, 90), 1], [Vector3(1180, 0, -240), Vector3(150, 46, 80), 1], [Vector3(560, 0, -140), Vector3(140, 44, 76), 3], [Vector3(640, 0, -168), Vector3(120, 36, 66), 2]]:
		var at: Vector3 = heap[0]
		at.y = _floor(at.x, at.z) - 8.0
		soil.rock(at, heap[1], LAYERS[heap[2]][1], own, 16, 6)
	put(soil)


# Belógó kötél a karók között, rajta piros-fehér szalagok.
func _fence(ink: SolidMesh, stakes: PackedVector3Array) -> void:
	ink.stuff = SolidMesh.Stuff.SMOOTH
	for i in stakes.size() - 1:
		var line := PackedVector3Array()
		for k in 6:
			var u := k / 5.0
			line.append(stakes[i].lerp(stakes[i + 1], u) - Vector3(0, 28.0 * u * (1.0 - u), 0))
		ink.tube(line, PackedFloat32Array([0.9, 0.9, 0.9, 0.9, 0.9, 0.9]), WoodSign.ROPE, WoodSign.ROPE, 4)
		for k in 4:
			var at := line[k + 1] + Vector3(6, 0, 0)
			var tone := RED if (i + k) % 2 == 0 else PALE
			ink.quad(at + Vector3(-2.6, -13, 1.4), at + Vector3(2.4, -14.5, 1.4), at + Vector3(2.2, 0, 1.2), at + Vector3(-2.2, 0, 1.2), tone.darkened(0.08), tone.darkened(0.08), tone, tone)
	ink.done()


# Fabak piros-fehér csíkos deszkákkal. Az at a két láb között a föld.
func _trestle(ink: SolidMesh, at: Vector3) -> void:
	ink.stuff = SolidMesh.Stuff.WOOD
	for side: float in [-1.0, 1.0]:
		var x := at.x + side * 30.0
		var ground := _walk.height_at(x)
		for lean: float in [-1.0, 1.0]:
			ink.beam(Vector3(x, ground - 1.0, at.z + lean * 13.0), Vector3(x, at.y + 45.0, at.z + lean * 2.6), 4.6, TIMBER, OLD_TIMBER)
	for up: float in [18.0, 34.0]:
		for k in 6:
			var tone := RED if k % 2 == 0 else PALE
			ink.box(at + Vector3(-37.5 + k * 15.0, up, 11.6 - up * 0.14), Vector3(15, 10, 2.6), tone, tone.darkened(0.1), Basis(Vector3.RIGHT, -0.22))
	ink.stuff = SolidMesh.Stuff.SMOOTH


# Hirdetőtábla az engedélynek: üres, csak a szögek és egy letépett papírsarok van rajta.
func _board(ink: SolidMesh, foot: Vector3, own: RandomNumberGenerator) -> void:
	ink.stuff = SolidMesh.Stuff.WOOD
	for side: float in [-1.0, 1.0]:
		var x := foot.x + side * 25.0
		var ground := _walk.height_at(x)
		ink.box(Vector3(x, ground - 6.0, foot.z), Vector3(6, foot.y + 92.0 - ground + 6.0, 6), OLD_TIMBER.lightened(0.06), OLD_TIMBER.darkened(0.2))
	for k in 4:
		var tone := TIMBER.darkened(own.randf_range(0.0, 0.12))
		ink.box(foot + Vector3(0, 41 + k * 11.6, 4.4), Vector3(64, 11.0, 3), tone.lightened(0.05), tone.darkened(0.05))
	for side: float in [-1.0, 1.0]:
		ink.box(foot + Vector3(side * 17.5, 87.6 + 4.6, 5), Vector3(43, 3.4, 20), OLD_TIMBER.lightened(0.05), OLD_TIMBER.darkened(0.2), Basis(Vector3.BACK, -side * 0.3))
	ink.stuff = SolidMesh.Stuff.SMOOTH
	for corner: Vector2 in [Vector2(-17, 79), Vector2(17, 79), Vector2(-17, 47), Vector2(17, 47)]:
		ink.ball(foot + Vector3(corner.x, corner.y, 6.4), Vector3(2.4, 2.4, 2.0), IRON, 6, 4)
	# A papír helye világosabb maradt a fán.
	ink.casts = false
	ink.quad(foot + Vector3(-19, 45, 6.06), foot + Vector3(19, 45, 6.06), foot + Vector3(19, 81, 6.06), foot + Vector3(-19, 81, 6.06), TIMBER.lightened(0.24), TIMBER.lightened(0.2), TIMBER.lightened(0.26), TIMBER.lightened(0.22))
	ink.tri(foot + Vector3(9.5, 82, 6.5), foot + Vector3(15.0, 75.6, 7.4), foot + Vector3(19.5, 82, 6.5), PALE, PALE.lightened(0.3), PALE)
	ink.tri(foot + Vector3(15.0, 75.6, 7.4), foot + Vector3(19.8, 71.5, 6.7), foot + Vector3(19.5, 82, 6.5), PALE, PALE, PALE)
	ink.casts = true
	ink.done()


# Fatalicska földdel: elöl a kereke, hátul két láb és két fogantyú. Az at a kereke alatt a föld; lejtőn áll, fölfelé nézve.
func _barrow(ink: SolidMesh, at: Vector3) -> void:
	var slope := atan2(_walk.height_at(at.x + 40.0) - _walk.height_at(at.x - 20.0), 60.0)
	ink.place = Transform3D(Basis(Vector3.BACK, slope), at)
	ink.stuff = SolidMesh.Stuff.SMOOTH
	var rim := PackedVector3Array()
	for k in 17:
		rim.append(Vector3(cos(TAU * k / 16.0) * 10.5, 11.5 + sin(TAU * k / 16.0) * 10.5, 0))
	for k in 16:
		ink.beam(rim[k], rim[k + 1], 3.4, IRON.lightened(0.05), IRON)
	for k in 4:
		var way := Vector3(cos(PI * k / 4.0 + 0.3), sin(PI * k / 4.0 + 0.3), 0) * 9.8
		ink.tube(PackedVector3Array([Vector3(0, 11.5, 0) - way, Vector3(0, 11.5, 0) + way]), PackedFloat32Array([1.1, 1.1]), OLD_TIMBER, OLD_TIMBER, 5)
	ink.tube(PackedVector3Array([Vector3(0, 11.5, -9), Vector3(0, 11.5, 9)]), PackedFloat32Array([1.8, 1.8]), IRON, IRON, 7)
	ink.stuff = SolidMesh.Stuff.WOOD
	for side: float in [-1.0, 1.0]:
		ink.beam(Vector3(-3, 11.2, side * 8.6), Vector3(74, 25, side * 13.5), 3.6, TIMBER, OLD_TIMBER)
		ink.beam(Vector3(47, -0.5, side * 15.4), Vector3(42, 23, side * 13.4), 3.8, TIMBER, OLD_TIMBER)
	# A láda: kifelé dőlő oldalak.
	var low: Array[Vector3] = [Vector3(13, 20, 10), Vector3(47, 23, 12), Vector3(47, 23, -12), Vector3(13, 20, -10)]
	var high: Array[Vector3] = [Vector3(4, 37, 16), Vector3(55, 40, 18), Vector3(55, 40, -18), Vector3(4, 37, -16)]
	for k in 4:
		var n := (k + 1) % 4
		var out := (low[k] + low[n]) * 0.5 - Vector3(30, 22, 0)
		var tone := TIMBER.darkened(0.05 * (k % 2))
		ink.face(low[k], low[n], high[n], high[k], out, tone.darkened(0.16), tone)
		ink.beam(high[k], high[n], 2.8, TIMBER.lightened(0.1), TIMBER)
	ink.done()
	ink.stuff = SolidMesh.Stuff.GROUND
	var own := RandomNumberGenerator.new()
	own.seed = 3
	ink.rock(Vector3(29.5, 30, 0), Vector3(47, 19, 31), LAYERS[1][1], own, 12, 4)
	ink.stuff = SolidMesh.Stuff.SMOOTH
	ink.place = Transform3D.IDENTITY


# Lapát a földkupacban, gerendarakás, vödör.
func _things() -> void:
	var own := RandomNumberGenerator.new()
	own.seed = 8
	var ink := SolidMesh.new()
	_shovel(ink, Vector3(566, _floor(566, -112) + 12.0, -108), 0.2)
	ink.stuff = SolidMesh.Stuff.WOOD
	for row in 2:
		for k in 3 - row:
			var at := Vector3(430, _floor(430, -110) - 1.0 + row * 9.4, -128 + k * 11.5 + row * 5.8)
			var tone := TIMBER.lerp(OLD_TIMBER, own.randf_range(0.0, 0.4))
			ink.box(at + Vector3(own.randf_range(-7, 7), 0, 0), Vector3(132, 9, 10.5), tone.lightened(0.08), tone.darkened(0.1))
	ink.stuff = SolidMesh.Stuff.SMOOTH
	TownThings.bucket(ink, Vector3(1452, -FLOOR, -84), 0.8)
	put(ink, true)


# Ásólapát a földbe szúrva: nyél, fokos markolat, vaslap. Az at a lap hegye.
func _shovel(ink: SolidMesh, at: Vector3, lean: float) -> void:
	ink.place = Transform3D(Basis(Vector3.BACK, lean) * Basis(Vector3.RIGHT, -0.16), at)
	ink.stuff = SolidMesh.Stuff.WOOD
	ink.tube(PackedVector3Array([Vector3(0, 17, 0), Vector3(0, 66, 0)]), PackedFloat32Array([1.7, 1.5]), TIMBER.darkened(0.1), TIMBER, 7)
	ink.tube(PackedVector3Array([Vector3(-6.4, 67, 0), Vector3(6.4, 67, 0)]), PackedFloat32Array([1.6, 1.6]), TIMBER, TIMBER, 7)
	ink.stuff = SolidMesh.Stuff.SMOOTH
	ink.tube(PackedVector3Array([Vector3(0, 12, 1.4), Vector3(0, 25, 0)]), PackedFloat32Array([2.5, 2.1]), IRON, IRON, 7)
	ink.prism(PackedVector2Array([Vector2(-1, -10), Vector2(6, -4), Vector2(8, 4), Vector2(8, 16), Vector2(-8, 16), Vector2(-8, 4), Vector2(-6, -4)]), 1.2, -0.4, IRON.lightened(0.24), IRON.lightened(0.05))
	ink.place = Transform3D.IDENTITY


# ---- A vakondember

func _mole() -> void:
	var mole := MoleMan.new(_inked, _plain)
	# A szikla legkiállóbb pontjáig ér a keze, hogy elölről nézve se tűnjön el mögötte.
	var near := INF
	for z in range(-60, 50, 10):
		near = minf(near, stone_left(-FLOOR + 47.0, z))
	mole.stand(near + 2.0 - MOLE.x)
	mole.position = MOLE
	_scene.add_child(mole)
	mole.add_child(ContactShadow.under(88.0, 58.0))
	folk.append({
		"who": mole, "x": MOLE.x, "y": FLOOR, "reach": 104.0,
		"lines": ["Hát, fiam, erre aztán nem mész el.", "A munkálatokba bele se tudok kezdeni, mert a polgármester egyszerűen eltűnt.", "Papírok nélkül lószart se tudok kezdeni ezzel a kővel."],
		"again": ["Mondtam már, fiam: papírok nélkül ez a kő itt marad."],
	})
