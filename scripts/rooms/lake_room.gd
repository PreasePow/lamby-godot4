extends OutdoorRoom
## Tavas pálya: part az erdő szélén, hosszú, nagyon mély tó úszó rönkökkel (felülről nem látszik az alja),
## a túlsó oldalon egy hatalmas hegy, félúton menedékházzal. Itt lakik majd a durbincs.
## A hegyre sima ugrással nem lehet feljutni: a pici platformjai ahhoz túl messze vannak egymástól.
## Egy későbbi eszköz kell majd hozzá, amivel Lamby magasabbra ugrik.

const WATER_TOP := preload("res://shaders/water_top.gdshader")
const WATER_TRACED := preload("res://shaders/water_top_traced.gdshader")
const WATER_CUT := preload("res://shaders/water_cut.gdshader")
const LEVEL := 22.0
const EAST := 8000.0
const TOP := -4200.0
# A menedékház párkánya, félúton.
const HUT := -2050.0
# E fölött havas a hegy.
const SNOW := -2650.0
# A hegy vonala a tövétől a csúcsáig.
const SLOPE: Array[Vector2] = [
	Vector2(5190, -8), Vector2(5340, -400), Vector2(5510, -860), Vector2(5650, -1200), Vector2(5790, -1560),
	Vector2(5835, -1700), Vector2(5900, HUT), Vector2(6630, HUT), Vector2(6680, -2300), Vector2(6830, -2760),
	Vector2(7000, -3180), Vector2(7060, -3420), Vector2(7110, -3700), Vector2(7230, -3990), Vector2(7330, TOP),
]
# Kipróbálható helyőrző: ekkora magasságkülönbségekkel jönnek a pici platformok (sima ugrással 96 érhető el).
const TODO_STEP := 162.0
# A meder: a parttól lankásan indul, aztán leszakad a mélybe.
const BED: Array[Vector2] = [
	Vector2(1640, 46), Vector2(1820, 130), Vector2(1980, 250), Vector2(2120, 440), Vector2(2260, 690), Vector2(2430, 940), Vector2(2640, 1180),
	Vector2(2900, 1360), Vector2(3200, 1450), Vector2(3500, 1470), Vector2(3800, 1420), Vector2(4040, 1260), Vector2(4230, 1020), Vector2(4380, 760),
	Vector2(4500, 520), Vector2(4620, 310), Vector2(4760, 160), Vector2(4900, 70), Vector2(4980, 30),
]
# A barlang a tó fenekén: szűk hasadék, abból jobbra egy járat, kis kamra, a végén pedig a nagy barlangba vezető nyílás. A CAVE az alja, a ROOF a mennyezete.
# (Az utolsó fala majdnem függőleges: fél képpontnál szélesebb lejtőn a földmetszet csíkja átütne az üledéken.)
const CAVE: Array[Vector2] = [
	Vector2(3418, 1469), Vector2(3426, 1640), Vector2(3452, 1800), Vector2(3540, 1836), Vector2(3680, 1828), Vector2(3800, 1852),
	Vector2(3950, 1866), Vector2(4050, 1852), Vector2(4170, 1884), Vector2(4330, 1916), Vector2(4330.4, 836),
]
const ROOF: Array[Vector2] = [
	Vector2(3570, 1466), Vector2(3548, 1520), Vector2(3562, 1590), Vector2(3545, 1628), Vector2(3582, 1672), Vector2(3690, 1676), Vector2(3772, 1602), Vector2(3880, 1520),
	Vector2(3990, 1508), Vector2(4070, 1596), Vector2(4150, 1722), Vector2(4336, 1766),
]
# A ROOF ennyi első szakasza a hasadék jobb fala; utána kezdődik a mennyezet.
const MOUTH := 4
# A mennyezet hátrafelé ennyivel lejt: az eleje följebb van, hogy ne takarja el Lambyt.
const SAG := 38.0
const WATER_BACK := preload("res://shaders/water_back.gdshader")

var _surfaces: Array[ShaderMaterial] = []


func _build() -> void:
	exits = {"nyugat": {"side": -1.0, "to": "forest_shore", "door": "kelet"}}
	gates = {"barlang": {"area": Rect2(4210, 1740, 200, 260), "at": Vector2(4090, 1780), "to": "cave", "door": "fel"}}
	bounds = Rect2(0, TOP - 560, EAST, 2010 - TOP + 560)
	start = Vector2(260, -34)
	_rng.seed = 7
	_bare_front = true
	mood = {
		"sun_angle": Vector3(-40, -34, 0), "shade": Vector4(0.58, 0.65, 0.78, 0), "sun": Vector4(0.44, 0.35, 0.19, 0),
		"mist": Vector4(0.79, 0.81, 0.83, 0), "mist_range": Vector4(14, 84, 0.92, 0),
		"high": Color(0.36, 0.5, 0.68), "middle": Color(0.72, 0.77, 0.81), "low": Color(0.98, 0.85, 0.71),
		"snow_line": 25.0, "glow": Color(1.0, 0.88, 0.68, 0.65), "cloud": Color(1.0, 0.97, 0.94, 0.75), "light": Vector2(0.12, 0.34),
	}
	var shore := PackedVector2Array([Vector2(-900, -64), Vector2(0, -60), Vector2(260, -46), Vector2(560, -16), Vector2(860, 0), Vector2(1500, 0)])
	var line := shore + PackedVector2Array()
	# A meder, benne a barlang aljával; ami fölötte van, az külön szikla (_cave).
	for p in BED:
		if p.x > CAVE[0].x and line[-1].x < CAVE[0].x:
			line.append_array(PackedVector2Array(CAVE))
		if p.x < CAVE[0].x or p.x > CAVE[-1].x:
			line.append(p)
	line.append(Vector2(5060, 0))
	var well := line.size() - 1
	line.append_array(_cliff())
	line.append(Vector2(EAST + 700, TOP))
	_prepare(line, 7)
	# Jobbra a szikla zárja le a pályát, balra az erdőbe vezet az út.
	ground(PackedVector2Array([Vector2(EAST - 120, TOP - 500), Vector2(EAST - 120, TOP)]))

	# A tónál a perem egyenes, mert ott a víz metszete simul hozzá.
	_land.calm = func(x: float) -> float: return smoothstep(1300.0, 1480.0, x) * (1.0 - smoothstep(5080.0, 5200.0, x))
	_land.facets = func(at: Vector3) -> bool: return at.x > 5062.0
	_terrain(well)
	_mountain()
	_far_lands()
	_forest()
	_deep_ledges()
	_cave()
	_logs()
	_perches()
	_growth()
	_water()
	var hut := SolidMesh.new()
	MountainHut.build(hut, _rng, Vector3(6290, -HUT, -70), Vector3(6655, -HUT + 190, -120))
	put(hut, true)
	_smoke(Vector3(6370, -HUT + 352, -180))
	_scene.add_child(MountainHut.sign_text(Vector3(6290, -HUT, -70)))
	CaveBands.split(_scene)


# A hegy vonala kicsit egyenetlenül; a menedékház párkánya sík marad.
func _cliff() -> PackedVector2Array:
	var line := PackedVector2Array()
	for i in SLOPE.size() - 1:
		var a := SLOPE[i]
		var b := SLOPE[i + 1]
		line.append(a)
		if a.y == b.y:
			continue
		var parts := int(a.distance_to(b) / 44.0)
		for k in range(1, parts):
			line.append(a.lerp(b, float(k) / parts) + Vector2(_rng.randf_range(-6, 6), _rng.randf_range(-4, 4)))
	line.append(SLOPE[SLOPE.size() - 1])
	return line


func _slope_at(y: float) -> float:
	for i in SLOPE.size() - 1:
		if y <= SLOPE[i].y and y > SLOPE[i + 1].y and SLOPE[i].y != SLOPE[i + 1].y:
			return lerpf(SLOPE[i].x, SLOPE[i + 1].x, (y - SLOPE[i].y) / (SLOPE[i + 1].y - SLOPE[i].y))
	return SLOPE[0].x if y > TOP else SLOPE[SLOPE.size() - 1].x


func _paint(at: Vector3, normal: Vector3) -> Color:
	var spot := _spot.get_noise_3d(at.x, at.y, at.z)
	var color: Color
	if at.x > 5090.0 + spot * 40.0:
		color = _rock_color(at, normal, spot)
	elif at.y < -LEVEL + 6.0 and at.x > 1500.0 and at.z < Landscape.FRONT - 1.0:
		# Víz alatt: homok, lefelé egyre sötétebb.
		color = SAND.lerp(Color(0.5, 0.57, 0.6), smoothstep(-10.0, -260.0, at.y))
		if at.y < -240.0:
			color = Color(0.48, 0.54, 0.59).lerp(Color(0.34, 0.4, 0.47), smoothstep(-240.0, -1300.0, at.y))
	else:
		color = _earth_color(at, normal, spot)
		if at.z < BACK:
			color = color.lerp(SAND, smoothstep(2.0 + spot * 24.0, -18.0, at.y) * float(at.x > 1300.0))
		elif at.x > 1500.0:
			# A tó mellett a földrétegek vízszintesek, nem a lejtőt követik.
			var down := -at.y
			var layered := SOIL.lerp(DEEP, smoothstep(40.0, 700.0, down + spot * 90.0)).darkened(0.07 * smoothstep(0.1, 0.9, sin(down * 0.019 + spot * 3.0)))
			color = color.lerp(layered, smoothstep(1500.0, 1640.0, at.x))
			# A mély víz mellett a föld metszete is sötétbe vész.
			color = color.lerp(Color(0.045, 0.042, 0.06), smoothstep(-120.0, -1000.0, at.y))
	return _grain(color, at)


# A vízhez közel a part eleje már föld.
func _turf(at: Vector3, depth: float, spot: float) -> float:
	return (1.0 - smoothstep(90.0, 230.0, depth + spot * 120.0)) * (1.0 - smoothstep(1330.0, 1520.0, at.x))


func _rock_color(at: Vector3, normal: Vector3, spot: float) -> Color:
	var high := smoothstep(-200.0, 3600.0, at.y)
	var color := ROCK.darkened(0.12).lerp(ROCK.lightened(0.1), high)
	# Vízszintes kőrétegek.
	color = color.darkened(0.08 * smoothstep(0.2, 0.8, sin(at.y * 0.021 + spot * 5.0)))
	var snowy := smoothstep(-SNOW - 260.0, -SNOW + 500.0, at.y + spot * 420.0)
	if normal.y > 0.55:
		var green := MOSS.lerp(GRASS, 0.5 + spot)
		color = color.lerp(green, 0.75 * (1.0 - smoothstep(1900.0, 2500.0, at.y)))
		color = color.lerp(WHITE, smoothstep(0.05, 0.3, snowy))
	elif snowy > 0.0 and spot + normal.y * 0.5 > 0.42 - snowy * 0.62:
		color = WHITE.darkened(0.05)
	return color


func _terrain(well: int) -> void:
	var ground_mesh := SolidMesh.new()
	ground_mesh.stuff = SolidMesh.Stuff.GROUND
	ground_mesh.smooth = true
	_land.strip(ground_mesh, 0, well, -330.0)
	put(ground_mesh)
	var cliff := SolidMesh.new()
	cliff.stuff = SolidMesh.Stuff.CRAG
	_land.strip(cliff, well, _land.line.size() - 1, -330.0)
	_land.front(cliff, well, _land.line.size() - 1, 1500.0, _bulge)
	put(cliff)
	# A part földes metszete.
	var bank := SolidMesh.new()
	bank.stuff = SolidMesh.Stuff.GROUND
	_land.front(bank, 0, well, 2200.0, _bulge)
	put(bank)


# Mennyire domborodik ki a talaj elülső oldala: a széleitől befelé egyre jobban.
func _bulge(at: Vector2) -> float:
	# A tó partja és a hegy közt lágyan megy át.
	var rocky := smoothstep(4940.0, 5190.0, at.x)
	if rocky >= 1.0:
		return _crag(at)
	var inside := maxf(0.0, at.y + _land.height_at(at.x))
	var soft := 70.0 * (1.0 - exp(-inside / 160.0)) if at.x > 1500.0 else super(at) * (1.0 - 0.67 * smoothstep(1250.0, 1500.0, at.x))
	return lerpf(soft, _crag(at), rocky) if rocky > 0.0 else soft


func _crag(at: Vector2) -> float:
	var inside := INF
	for i in SLOPE.size() - 1:
		inside = minf(inside, Geometry2D.get_closest_point_to_segment(at, SLOPE[i], SLOPE[i + 1]).distance_to(at))
	if at.x > SLOPE[SLOPE.size() - 1].x:
		inside = minf(inside, at.y - TOP)
	# Nagy kőtömbök a hegy oldalán.
	var block := _spot.get_noise_2d(at.x * 1.7 + 900.0, at.y * 1.3)
	return (230.0 + block * 190.0) * (1.0 - exp(-inside / 230.0))


# A hegy térben: a járható fal mögött a néző felé forduló, hatalmas sziklaoldal.
func _mountain() -> void:
	var ink := SolidMesh.new()
	ink.stuff = SolidMesh.Stuff.CRAG
	var spine := PackedVector2Array(SLOPE)
	spine.append_array([Vector2(7460, TOP - 120), Vector2(7660, TOP - 230), Vector2(7920, TOP - 330), Vector2(8200, TOP - 210), Vector2(8600, TOP - 90), Vector2(9700, TOP - 20)])
	var points := PackedVector2Array([Vector2(5160, 260)])
	for i in spine.size() - 1:
		var parts := maxi(1, int(spine[i].distance_to(spine[i + 1]) / 72.0))
		for k in parts:
			points.append(spine[i].lerp(spine[i + 1], float(k) / parts))
	points.append(spine[spine.size() - 1])
	# Az első sáv a járható fal mögé nyúlik be, hogy ferdén nézve se maradjon rés.
	var depths := [-236.0, -250.0, -330.0, -400.0, -470.0, -550.0, -640.0, -740.0, -850.0, -970.0, -1100.0, -1240.0, -1390.0, -1560.0, -1750.0, -1980.0, -2300.0, -2750.0, -3300.0]
	var rows: Array[PackedVector3Array] = []
	for p in points:
		var row := PackedVector3Array()
		var over := maxf(0.0, TOP - p.y)
		for z: float in depths:
			var out := smoothstep(-300.0, -1700.0, z)
			var shift := (-24.0 - 120.0 * smoothstep(-250.0, -430.0, z) if p.y != HUT else 0.0) - 760.0 * out + 1500.0 * smoothstep(-1900.0, -3300.0, z)
			if z == -236.0:
				shift = 420.0
			var wild := smoothstep(-300.0, -560.0, z)
			var crag := _spot.get_noise_3d(p.x * 0.6, p.y * 1.5, z * 1.7) * 300.0 + _spot.get_noise_3d(p.x * 2.6, p.y * 2.6, z * 2.6) * 130.0 + _spot.get_noise_3d(p.x * 9.0, p.y * 9.0, z * 9.0) * 34.0
			# A csúcs csak hátrébb emelkedik a járható tető fölé.
			var lift := over * smoothstep(-330.0, -1000.0, z)
			row.append(Vector3(p.x + shift + crag * wild, -minf(p.y + over, 1e6) + lift + crag * 0.25 * wild - (5.0 if p.y == HUT else 0.0), z + _spot.get_noise_3d(p.x * 8.0, p.y * 8.0, z * 8.0) * 60.0 * wild))
		rows.append(row)
	for i in rows.size() - 1:
		for k in depths.size() - 1:
			var a := rows[i][k]
			var b := rows[i + 1][k]
			var c := rows[i + 1][k + 1]
			var d := rows[i][k + 1]
			for face: Array in [[a, b, c], [a, c, d]]:
				var normal: Vector3 = (face[1] - face[0]).cross(face[2] - face[0]).normalized()
				var tone := _rock_color((face[0] + face[1] + face[2]) / 3.0, normal, _spot.get_noise_3d(face[0].x, face[0].y, face[0].z))
				ink.tri(face[0], face[1], face[2], tone, tone, tone)
	put(ink)


func _ground_height(x: float, z: float) -> float:
	var left := _land.height_at(clampf(x, -900.0, 1500.0))
	var away := maxf(0.0, -z - 330.0)
	var hills := away * 0.045 + (_spot.get_noise_2d(x * 0.35, z * 0.35) + 0.25) * minf(220.0, away * 0.16)
	var land := left + hills
	var bend := _spot.get_noise_2d(z * 0.8, 40.0) * 170.0 * smoothstep(330.0, 700.0, -z)
	var lake := smoothstep(1470.0 + bend, 1720.0 + bend, x) * (1.0 - smoothstep(-1280.0, -1560.0, z))
	var bed := _land.height_at(clampf(x, 1500.0, 5060.0)) - 4.0
	return lerpf(land, minf(bed, land), lake) - 5.0


# A mély víz alatti földfalon nem nő semmi: ami oda kerülne, a bal parton lesz.
func _bank(x: float, down: float) -> Vector3:
	return super(x if x < 1460.0 or x > 5060.0 else fposmod(x * 3.7, 1400.0), down)


func _far_lands() -> void:
	var near := SolidMesh.new()
	near.stuff = SolidMesh.Stuff.GROUND
	near.smooth = true
	_land.field(near, -3200.0, 7700.0, -320.0, -4600.0, 126, 40, _ground_height)
	put(near)
	_peaks(-9000.0, 16500.0)


func _forest() -> void:
	_woods(740, -2600.0, 6700.0, -3720.0, func(x: float, z: float) -> float:
		if z > -1500.0:
			# A közeli erdő a pálya bal szélén áll, a tó felé ritkul.
			if x > 960.0 + z * 0.12 or _rng.randf() < smoothstep(300.0, 1000.0, x) * 0.75:
				return 0.0
		elif x > 1300.0 and _floor(x, z) < 4.0:
			return 0.0
		return 1.12 if x < 500.0 else 0.85)


# Havasi virágok a menedékház párkányán.
func _ledge_flowers() -> void:
	var gentian := SolidMesh.new()
	gentian.bloom(0, Color(0.4, 0.48, 0.85), Color(0.95, 0.93, 0.8), 19.0, _rng)
	var edelweiss := SolidMesh.new()
	edelweiss.bloom(0, Color(0.96, 0.95, 0.9), Color(0.9, 0.82, 0.5), 17.0, _rng)
	for ink: SolidMesh in [gentian, edelweiss]:
		var places: Array[Transform3D] = []
		for i in 46:
			var z := _rng.randf_range(-56, -46) if i % 3 == 0 else _rng.randf_range(48, 84)
			places.append(Transform3D(Basis.IDENTITY.scaled(Vector3.ONE * _rng.randf_range(0.7, 1.1)), Vector3(_rng.randf_range(5910, 6610), -HUT, z)))
		scatter(ink, places, PackedColorArray(), false, false)


# A túlpart: sűrű fű egészen a vízig, kövek és nád a víz szélén, tavirózsák.
func _far_shore() -> void:
	var own := RandomNumberGenerator.new()
	own.seed = 91
	# Hol ér véget a víz: minden x-hez a túlpart mélysége.
	var edge := func(x: float) -> float:
		var z := -1240.0
		while z > -1760.0 and _ground_height(x, z) < -LEVEL + 1.0:
			z -= 6.0
		return z
	var tuft := _distant_tuft(own)
	var places: Array[Transform3D] = []
	var tints := PackedColorArray()
	var stones := SolidMesh.new()
	var dice := RandomNumberGenerator.new()
	var x := 1420.0
	while x < 5220.0:
		var shore: float = edge.call(x)
		# Kövek félig a vízben, csoportokban.
		if own.randf() < 0.62:
			for k in own.randi_range(1, 4):
				var s := own.randf_range(14, 46)
				var at := Vector2(x + own.randf_range(-40, 40), shore + own.randf_range(-16, 26))
				var tone := ROCK.lerp(SOIL, own.randf_range(0.0, 0.25)).lightened(own.randf_range(-0.04, 0.12))
				# Messze van: kevés lap is elég. A régi, sűrűbb forma 108 véletlenszáma kell, hogy minden a helyén maradjon.
				dice.seed = own.seed + places.size() + k
				stones.rock(Vector3(at.x, _ground_height(at.x, at.y) - s * 0.28, at.y), Vector3(s * 1.4, s * 0.85, s), tone, dice, 6 if s < 26.0 else 7, 2 if s < 26.0 else 3)
				for n in 108:
					own.randf()
		for k in 30:
			var z := shore - 4.0 - 620.0 * pow(own.randf(), 1.7)
			var here := x + own.randf_range(-14, 14)
			var size := own.randf_range(0.9, 1.7) * lerpf(1.0, 1.35, clampf((shore - z) / 500.0, 0.0, 1.0))
			places.append(Transform3D(Basis(Vector3.UP, own.randf_range(-0.6, 0.6)).scaled(Vector3.ONE * size), Vector3(here, _ground_height(here, z) - 1.5, z)))
			var t := own.randf_range(0.82, 1.1)
			tints.append(Color(t * own.randf_range(0.95, 1.08), t, t * 0.94))
		x += 22.0
	scatter(tuft, places, tints, false, false)
	put(stones, true)
	# Tavirózsák a csendesebb öblökben.
	var lily := SolidMesh.new()
	for leaf: Array in [[Vector2(0, 0), 15.0], [Vector2(24, 7), 11.0], [Vector2(-19, 11), 12.0], [Vector2(6, -17), 9.0]]:
		var middle := Vector3(leaf[0].x, 1.6, leaf[0].y)
		var cut := own.randf() * TAU
		for k in 11:
			var a := cut + 0.35 + (TAU - 0.7) * k / 11.0
			var b := cut + 0.35 + (TAU - 0.7) * (k + 1) / 11.0
			var r: float = leaf[1]
			lily.tri(middle, middle + Vector3(cos(b) * r, 0.5, sin(b) * r), middle + Vector3(cos(a) * r, 0.5, sin(a) * r), Color(0.36, 0.55, 0.34), Color(0.5, 0.68, 0.42), Color(0.5, 0.68, 0.42))
	for ring: Array in [[7, 9.0, 3.0, Color(0.97, 0.86, 0.9)], [6, 6.0, 6.5, Color(0.99, 0.94, 0.95)]]:
		for k in int(ring[0]):
			var a: float = TAU * k / float(ring[0]) + float(ring[2])
			var out := Vector3(cos(a), 0, sin(a))
			var side := Vector3(-out.z, 0, out.x) * 2.6
			var root := Vector3(2, 2.4, 1)
			var tip := root + out * float(ring[1]) + Vector3(0, ring[2], 0)
			var bend := root.lerp(tip, 0.55) - Vector3(0, 0.8, 0)
			lily.quad(root, bend + side, tip, bend - side, ring[3], ring[3], (ring[3] as Color).lightened(0.3), ring[3])
			lily.quad(root, bend - side, tip, bend + side, ring[3], ring[3], (ring[3] as Color).lightened(0.3), ring[3])
	lily.rock(Vector3(2, 3, 1), Vector3(5, 4, 5), Color(0.97, 0.8, 0.36), own, 7, 3)
	var pads: Array[Transform3D] = []
	for group: Vector2 in [Vector2(1840, -330), Vector2(2330, -700), Vector2(3130, -420), Vector2(2760, -980), Vector2(3300, -760), Vector2(4120, -380), Vector2(4560, -640)]:
		for k in own.randi_range(4, 7):
			pads.append(Transform3D(Basis(Vector3.UP, own.randf() * TAU).scaled(Vector3.ONE * own.randf_range(0.8, 1.35)), Vector3(group.x + own.randfn(0.0, 62.0), -LEVEL + 1.5, group.y + own.randfn(0.0, 42.0))))
	scatter(lily, pads, PackedColorArray(), false, false)


# A túlpart fűcsomója: olyan, mint a SolidMesh.tuft(), de innen egy-egy szála alig képpontnyi, ezért egy-egy háromszög.
func _distant_tuft(dice: RandomNumberGenerator) -> SolidMesh:
	const TALL := 34.0
	var ink := SolidMesh.new()
	ink.sway(0.0, TALL, TALL * 0.1)
	var dark := Color(0.38, 0.52, 0.34)
	for i in 7:
		var a := dice.randf() * TAU
		var out := Vector3(cos(a), 0, sin(a)) * TALL
		var root := out * dice.randf_range(0.02, 0.16)
		var tip := root + out * dice.randf_range(0.12, 0.5) + Vector3(0, TALL * dice.randf_range(0.6, 1.0), 0)
		var tone := dark.lerp(Color(0.63, 0.73, 0.44), dice.randf_range(0.4, 1.0))
		var half := Vector3(TALL * 0.12, 0, 0)
		ink.tri(root - half, root + half, tip + Vector3(0, TALL * 0.05, 0), dark.lerp(tone, 0.25), dark.lerp(tone, 0.25), tone.lightened(0.1))
	ink.done()
	return ink


# A part, a meder és az akna pereme: homokos üledék, ami lefelé földbe olvad.
func _edging() -> void:
	var line := _land.line
	var last := 0
	while line[last].x < 5060.0:
		last += 1
	var silt := SolidMesh.new()
	silt.stuff = SolidMesh.Stuff.GROUND
	silt.smooth = true
	_land.rim(silt, 4, last, 64.0, _silt, _bulge, func(x: float) -> float: return smoothstep(1400.0, 1620.0, x) * (1.0 - smoothstep(4960.0, 5056.0, x)) * float(absf(x - CAVE[-1].x) > 1.0))
	put(silt, false, false)


# Az üledék színe: fölül világos homok, lefelé egyre nedvesebb, végül pont olyan, mint mellette a föld.
func _silt(at: Vector2, depth: float, out: float) -> Color:
	var spot := _spot.get_noise_2d(at.x * 2.3, at.y * 2.3)
	var top := SAND.lightened(0.08 + 0.08 * spot)
	var high := at.y - depth
	top = top.lerp(SOIL.lerp(GRASS, 0.42), smoothstep(34.0, 4.0, high) * 0.8)
	top = top.lerp(Color(0.50, 0.57, 0.60), smoothstep(120.0, 420.0, high)).lerp(Color(0.13, 0.16, 0.22), smoothstep(380.0, 1150.0, high))
	_land.under = depth
	var soil := _paint(Vector3(at.x, -at.y, Landscape.FRONT + 12.0), Vector3.BACK)
	return top.lerp(soil, smoothstep(0.16, 0.92, out + spot * 0.22 * (1.0 - out)))


func _growth() -> void:
	_grass(-700.0, 1510.0, 0.75)
	# A menedékház párkánya, a széle sűrűbben, hogy ne legyen egyenes vágás.
	for i in 230:
		var x := _rng.randf_range(5904.0, 6624.0)
		var z := _rng.randf_range(-330.0, 60.0) if i % 2 == 0 else _land.lip(x, HUT) - _rng.randf_range(-4, 12)
		_tuft(Vector3(x, -HUT - 1.0, z), _rng.randf_range(0.45, 1.0))
	_sow()
	# A túlparton is, csak a vízben nem.
	_far_grass(-300.0, 5200.0, 5800, func(x: float, z: float) -> bool: return x < 1250.0 or _floor(x, z) > 12.0)
	var dry := func(x: float, z: float) -> bool: return x < 1300.0 or _floor(x, z) > 14.0
	_flowers(-60.0, 1440.0, 26, dry)
	_shrubs(-100.0, 1440.0, 60, dry)
	# A túlparton és a menedékház körül is.
	_flowers(1500.0, 5100.0, 24, func(x: float, z: float) -> bool: return z < -900.0 and _floor(x, z) > 14.0)
	_far_shore()
	_ledge_flowers()
	var brush := SolidMesh.new()
	_bushes(brush, [[90, -150, 46], [470, -128, 34], [620, -210, 50], [930, -230, 40], [1210, -150, 36], [1330, -260, 52], [1420, -110, 24]])
	_mushrooms(brush, 40, 620, 14)
	put(brush, true)

	var stones := SolidMesh.new()
	stones.rock(Vector3(1015, -6, -118), Vector3(136, 70, 110), ROCK.lightened(0.06), _rng, 11, 5)
	stones.rock(Vector3(1102, -6, -92), Vector3(72, 40, 62), ROCK.lightened(0.12), _rng, 9)
	stones.stuff = SolidMesh.Stuff.CRAG
	stones.rock(Vector3(EAST - 30, -TOP - 12, -75), Vector3(270, 230, 260), ROCK.lightened(0.18), _rng, 12, 6)
	# A csúcson hósipka ül a nagy sziklán, és a tövében is hó gyűlt össze.
	var frost := RandomNumberGenerator.new()
	frost.seed = 3
	stones.rock(Vector3(EAST - 32, -TOP + 128, -75), Vector3(226, 104, 214), WHITE.lightened(0.25), frost, 12, 5)
	stones.rock(Vector3(EAST - 150, -TOP - 14, -20), Vector3(130, 40, 90), WHITE.lightened(0.2), frost, 10, 4)
	stones.stuff = SolidMesh.Stuff.SMOOTH
	_pebbles(stones, -200.0, 1460.0, 90)
	put(stones, true)
	_edging()

	# A közeli nád és a túlparti, ami kevesebb oldallal is ugyanolyan.
	var reeds := SolidMesh.new()
	var far_reeds := SolidMesh.new()
	for i in 9:
		var x := _rng.randf_range(-30, 30)
		var z := _rng.randf_range(-24, 24)
		var tall := _rng.randf_range(70, 118)
		var bend := _rng.randf_range(-30, 30)
		var stem := Color(0.6, 0.67, 0.44)
		for ink: SolidMesh in [reeds, far_reeds]:
			var near := ink == reeds
			ink.sway(0.0, 110.0, 5.0)
			_stalk(ink, PackedVector3Array([Vector3(x, -10, z), Vector3(x + bend * 0.4, tall * 0.5, z), Vector3(x + bend, tall, z)]), PackedFloat32Array([1.9, 1.6, 1.0]), stem.darkened(0.3), stem, 4 if near else 3)
			if i % 3 == 0:
				ink.tube(PackedVector3Array([Vector3(x + bend, tall - 3, z), Vector3(x + bend * 1.05, tall + 7, z), Vector3(x + bend * 1.1, tall + 20, z)]), PackedFloat32Array([3.4, 4.2, 3.2]), Color(0.5, 0.35, 0.26), Color(0.58, 0.42, 0.3), 6 if near else 4)
	var spots: Array[Transform3D] = []
	var far_spots: Array[Transform3D] = []
	for i in 34:
		var x := 1535.0 + _rng.randf_range(-24, 70) if i % 4 > 0 else _rng.randf_range(4920, 5040)
		var z := _rng.randf_range(-900, -60)
		x += _spot.get_noise_2d(z * 0.8, 40.0) * 170.0 * smoothstep(330.0, 700.0, -z) if i % 4 > 0 else 0.0
		spots.append(Transform3D(Basis(Vector3.UP, _rng.randf() * TAU).scaled(Vector3.ONE * _rng.randf_range(0.7, 1.05)), Vector3(x, maxf(-60.0, _land.height_at(clampf(x, 1500, 5060))), z)))
	for i in 64:
		var x := 1600.0 + 460.0 * (i % 8) + _rng.randfn(0.0, 46.0)
		var z := -1240.0
		while z > -1760.0 and _ground_height(x, z) < -LEVEL - 16.0:
			z -= 6.0
		far_spots.append(Transform3D(Basis(Vector3.UP, _rng.randf() * TAU).scaled(Vector3.ONE * _rng.randf_range(0.8, 1.2)), Vector3(x, -LEVEL - 16.0, z + _rng.randf_range(-6, 30))))
	scatter(reeds, spots, PackedColorArray(), true, true)
	scatter(far_reeds, far_spots, PackedColorArray(), true, true)

	# Hínár a fenéken.
	var weed := SolidMesh.new()
	weed.tuft(90.0, 7, Color(0.36, 0.56, 0.44), Color(0.17, 0.33, 0.3), _rng, 0.6)
	var beds: Array[Transform3D] = []
	for i in 170:
		# Csak ott nő, ahová lejut a fény.
		var x := _rng.randf_range(1720, 2260) if i % 2 == 0 else _rng.randf_range(4400, 4880)
		var z := _rng.randf_range(-310, -50) if i % 5 > 0 else _rng.randf_range(50, 80)
		var place := Transform3D(Basis(Vector3.UP, _rng.randf_range(-0.7, 0.7)).scaled(Vector3.ONE * _rng.randf_range(0.5, 1.3)), Vector3(x, _land.height_at(x) - 3.0, z))
		if z > 0.0:
			# Az elülsők laposabbak, hogy a víz metszetén ne nyúljanak át.
			place.basis = Basis.from_scale(Vector3(1, 1, 0.35)) * place.basis
			place.origin.z = z - 26.0
		beds.append(place)
	scatter(weed, beds, PackedColorArray(), false, false)


# Nyitott végű szár: az alja a földben van, a teteje egy-két képpont.
func _stalk(ink: SolidMesh, line: PackedVector3Array, radii: PackedFloat32Array, from: Color, to: Color, sides: int) -> void:
	var last := line.size() - 1
	for i in last:
		for k in sides:
			var a := Vector3(cos(TAU * k / sides), 0, sin(TAU * k / sides))
			var b := Vector3(cos(TAU * (k + 1) / sides), 0, sin(TAU * (k + 1) / sides))
			ink.face(line[i] + a * radii[i], line[i] + b * radii[i], line[i + 1] + b * radii[i + 1], line[i + 1] + a * radii[i + 1], a + b, from.lerp(to, float(i) / last), from.lerp(to, float(i + 1) / last))
	ink.done()


# A meder a barlang fölött is: itt a sziklatömb teteje.
func _bed(x: float) -> float:
	for i in BED.size() - 1:
		if x <= BED[i + 1].x:
			return remap(x, BED[i].x, BED[i + 1].x, BED[i].y, BED[i + 1].y)
	return 0.0


# A barlang mennyezete: sziklatömb a tófenék és a járat között, a barlang hátfala, és cseppkövek.
func _cave() -> void:
	# A szikla eleje közelebb van a nézőhöz, ezért kicsit eltakarja, ami mögötte van: Lamby ennyivel hamarabb ütközik neki.
	var loop := PackedVector2Array()
	for i in ROOF.size():
		loop.append(ROOF[i] + (Vector2(-9, 0) if i < MOUTH else Vector2(-6, 34) if i == MOUTH else Vector2(0, SAG + 16.0)))
	var top := PackedVector2Array([ROOF[0]])
	for p in BED:
		if p.x > ROOF[0].x and p.x < ROOF[-1].x:
			top.append(p)
	top.append(CAVE[-1])
	ground(loop)
	ground(top)
	var dark := Color(0.2, 0.21, 0.26)
	var stone := Color(0.36, 0.38, 0.45)
	var ink := SolidMesh.new()
	ink.stuff = SolidMesh.Stuff.CRAG
	# A tömb metszete, teteje és alja: oszloponként a tófenéktől a mennyezetig.
	var under := func(x: float) -> float:
		for i in range(MOUTH, ROOF.size() - 1):
			if x <= ROOF[i + 1].x:
				return remap(x, ROOF[i].x, ROOF[i + 1].x, ROOF[i].y, ROOF[i + 1].y)
		return ROOF[-1].y
	# Az oszlopok a meder és a mennyezet töréspontjain is átmennek, így pontosan addig ér, ameddig a víz.
	var columns := PackedFloat32Array()
	for c in 17:
		columns.append(lerpf(ROOF[0].x, ROOF[-1].x, c / 16.0))
	for p: Vector2 in ROOF.slice(MOUTH) + BED:
		if p.x > ROOF[0].x and p.x < ROOF[-1].x:
			columns.append(p.x)
	columns.sort()
	# A bal széle a hasadék vonalát követi.
	var left := func(y: float) -> float:
		for i in MOUTH:
			if y > -ROOF[i + 1].y or i == MOUTH - 1:
				return lerpf(ROOF[i].x, ROOF[i + 1].x, clampf(inverse_lerp(-ROOF[i].y, -ROOF[i + 1].y, y), 0.0, 1.0))
		return ROOF[MOUTH].x
	# Ennyi véletlenszámot használt el a régi forma; így a pályán minden a helyén marad.
	for i in 176:
		_rng.randf()
	var dice := RandomNumberGenerator.new()
	dice.seed = 29
	var before := PackedVector3Array()
	for c in columns.size():
		var x := columns[c]
		if c > 0 and x - columns[c - 1] < 1.0:
			continue
		var high := -_bed(x)
		var low: float = -under.call(x) if c > 0 else -ROOF[MOUTH].y
		# A széle egy hajszállal túllóg a víz metszetének szélén, a jobb vége pedig simán a földfalba fut.
		var ends := smoothstep(ROOF[-1].x, ROOF[-1].x - 90.0, x)
		# A hasadéknál simán indul, nem lépcsővel.
		var sag := SAG * smoothstep(ROOF[MOUTH].x, ROOF[MOUTH].x + 90.0, x)
		var row := PackedVector3Array([Vector3(x, high, -330), Vector3(x, high + _land.rough(x, high, -100.0) * 5.0, -80), Vector3(x, high + 2.0, Landscape.FRONT - 2.5)])
		for k in range(1, 6):
			var t := k / 6.0
			var y := lerpf(high, low, t)
			var at: float = x + _land.rough(x, low * t, 60.0) * 10.0 * ends if c > 0 else left.call(y) - 2.0
			row.append(Vector3(at, y, Landscape.FRONT - 3.0 * (1.0 - ends) + (46.0 * sin(PI * t) * (1.0 if c > 0 else 0.3) + _land.rough(x * 2.0, high * t * 2.0, 90.0) * 14.0) * ends))
		row.append_array([Vector3(x, low - 2.0, Landscape.FRONT - 2.5), Vector3(x, low - sag, 0), Vector3(x, low - sag - 8.0, -110), Vector3(x, low - sag - 30.0, -230)])
		if c > 0:
			for k in row.size() - 1:
				var tone := (stone if k < 2 else dark).darkened(dice.randf_range(0.0, 0.16))
				# A metszet a földfallal együtt sötétbe vész.
				if k >= 2 and k < 8:
					tone = Color(0.05, 0.048, 0.066).lerp(tone, 0.1)
				# Az eleje ugyanolyan puha földfal, mint a hasadék másik oldalán: azt a _soil_face() rajzolja.
				if k < 1 or k >= 8:
					ink.quad(before[k + 1], row[k + 1], row[k], before[k], tone, tone, tone, tone)
		else:
			# A hasadék felőli oldala.
			for k in range(1, 6):
				var a := lerpf(high, low, (k - 1) / 5.0)
				var b := lerpf(high, low, k / 5.0)
				ink.quad(Vector3(left.call(b), b, -230), Vector3(left.call(b) - 2.0, b, row[2 + k].z), Vector3(left.call(a) - 2.0, a, row[1 + k].z), Vector3(left.call(a), a, -230), dark, dark.darkened(0.75), dark.darkened(0.75), stone)
		before = row
	# A függőleges falnál a földmetszet két darabja közt hajszálnyi hézag marad: mögötte ugyanolyan sötét föld van.
	var soil := Color(0.045, 0.042, 0.06)
	ink.quad(Vector3(4300, -2300, 84), Vector3(4390, -2300, 84), Vector3(4390, -870, 84), Vector3(4300, -900, 84), soil, soil, soil, soil)
	_soil_face(top)
	# A barlang hátfala: egyenetlen, sötét szikla.
	var back: Array[PackedVector3Array] = []
	for n in 9:
		var row := PackedVector3Array()
		for c in 15:
			row.append(Vector3(lerpf(3380.0, 4380.0, c / 14.0) + _rng.randf_range(-14, 14), -lerpf(1452.0, 1900.0, n / 8.0), -214.0 + (_rng.randf_range(0, 62) if n > 0 else 0.0)))
		back.append(row)
	for n in 8:
		for c in 14:
			var tone := stone.lerp(dark, n / 8.0).lightened(_rng.randf_range(0.0, 0.1))
			ink.quad(back[n + 1][c], back[n + 1][c + 1], back[n][c + 1], back[n][c], tone, tone, tone, tone)
	put(ink)
	# Cseppkövek a mennyezeten és az aljzaton, kövek a hasadék peremén.
	var drips := SolidMesh.new()
	for i in 26:
		var x := _rng.randf_range(3600.0, 4080.0)
		var z := _rng.randf_range(-190.0, -46.0)
		var hangs := i % 5 < 3
		var y: float = -under.call(x) - SAG + 6.0 if hangs else _land.height_at(x) - 5.0
		var long := _rng.randf_range(22, 78) * (1.0 if hangs else 0.6)
		var fat := long * _rng.randf_range(0.16, 0.24)
		var tip := Vector3(x + _rng.randf_range(-4, 4), y - long if hangs else y + long, z)
		drips.tube(PackedVector3Array([Vector3(x, y, z), Vector3(x, y, z).lerp(tip, 0.45), tip]), PackedFloat32Array([fat, fat * 0.55, 0.6]), stone.lightened(0.05), stone.lightened(0.16), 7)
	for side: float in [-1.0, 1.0]:
		var edge := CAVE[0] if side < 0.0 else ROOF[0]
		for z: float in [-170.0, -96.0]:
			var s := _rng.randf_range(34, 64)
			drips.rock(Vector3(edge.x + side * s * 0.62, -edge.y - s * 0.24, z), Vector3(s * 1.3, s, s), stone.lightened(0.08), _rng, 8, 4)
	# A nyílás vége koromsötét: onnan már a másik pálya jön.
	for k in 5:
		drips.box(Vector3(4300 + k * 10, -1850, -70 + k * 2), Vector3(12, 170, 300), Color(0.02, 0.022, 0.035), Color(0.02, 0.022, 0.035))
	put(drips, true)


# A barlang fölötti tömb eleje: kidomborodó sötét föld, körben puha üledékszegéllyel, pont mint a hasadék bal oldalán.
func _soil_face(top: PackedVector2Array) -> void:
	# Körbejárva, hogy a föld mindig jobb kézre essen: a mennyezet visszafelé, a hasadék fala föl, aztán a meder.
	var edge := PackedVector2Array(ROOF)
	edge.reverse()
	edge.append_array(top.slice(1))
	edge[-1] = Vector2(ROOF[-1].x, _bed(ROOF[-1].x))
	var inside := func(at: Vector2) -> float:
		var far := INF
		for i in edge.size() - 1:
			far = minf(far, Geometry2D.get_closest_point_to_segment(at, edge[i], edge[i + 1]).distance_to(at))
		return far
	# A jobb széle belefut a mögötte lévő földbe.
	var bulge := func(at: Vector2) -> float: return lerpf(70.0 * (1.0 - exp(-float(inside.call(at)) / 160.0)), 70.0 * (1.0 - exp(-maxf(0.0, at.y - _bed(at.x)) / 160.0)), smoothstep(ROOF[-1].x - 130.0, ROOF[-1].x, at.x))
	var face := SolidMesh.new()
	face.stuff = SolidMesh.Stuff.GROUND
	face.smooth = true
	const STEP := 30.0
	var shape := edge + PackedVector2Array()
	var from := Vector2(ROOF[1].x - 30.0, _bed(ROOF[-1].x) - 30.0)
	for r in ceili((1830.0 - from.y) / STEP):
		for c in ceili((ROOF[-1].x + 10.0 - from.x) / STEP):
			var at := from + Vector2(c, r) * STEP
			var cell := PackedVector2Array([at, at + Vector2(STEP, 0), at + Vector2(STEP, STEP), at + Vector2(0, STEP)])
			for part in Geometry2D.intersect_polygons(cell, shape):
				var points := PackedVector3Array()
				var tones := PackedColorArray()
				for p in part:
					var spot := Vector3(p.x, -p.y, Landscape.FRONT + float(bulge.call(p)) - 2.0)
					_land.under = p.y - _bed(p.x)
					points.append(spot)
					tones.append(_paint(spot, Vector3.BACK))
				var order := Geometry2D.triangulate_polygon(part)
				for i in range(0, order.size(), 3):
					var a := points[order[i]]
					var b := points[order[i + 1]]
					var d := points[order[i + 2]]
					if (b - a).cross(d - a).z > 0.0:
						face.tri(a, b, d, tones[order[i]], tones[order[i + 1]], tones[order[i + 2]])
					else:
						face.tri(a, d, b, tones[order[i]], tones[order[i + 2]], tones[order[i + 1]])
	face.done()
	put(face, false, false)
	var silt := SolidMesh.new()
	silt.stuff = SolidMesh.Stuff.GROUND
	silt.smooth = true
	var whole := _land.line
	_land.line = edge
	var tint := func(at: Vector2, depth: float, out: float) -> Color:
		var color := _silt(at, depth, out)
		return color
	_land.rim(silt, 0, edge.size() - 1, 64.0, tint, bulge, func(_x: float) -> float: return 1.0)
	_land.line = whole
	put(silt, false, false)


# Kiálló sziklák a leszakadó meder két oldalán: ezeken meg lehet pihenni a mélyben.
func _deep_ledges() -> void:
	var ledges := SolidMesh.new()
	for spot: Vector2 in [Vector2(-1, 400), Vector2(1, 470), Vector2(-1, 700), Vector2(1, 800), Vector2(-1, 980), Vector2(1, 1110)]:
		# A meder széle ebben a mélységben.
		var x := 3300.0
		while _bed(x) > spot.y:
			x += 6.0 * spot.x
		var at := Vector2(x - spot.x * 62.0, spot.y)
		platform(at, 180)
		var dim := smoothstep(300.0, 1200.0, at.y)
		var stone := Color(0.55, 0.6, 0.64).lerp(Color(0.42, 0.47, 0.54), dim)
		# Az eleje is a víz metszete mögött marad, különben a kiálló csücske szárazon világítana.
		ledges.ledge(Vector3(at.x + spot.x * 6.0, -at.y, -52), Vector3(196, 96, 226), Vector3(spot.x * 84.0, 0, 0), stone, Color(0.56, 0.67, 0.58).lerp(Color(0.5, 0.58, 0.62), dim), _rng, 20)
	# Nagy, sötét sziklák a fenéken.
	for i in 16:
		var x := lerpf(2560.0, 4240.0, i / 15.0) + _rng.randf_range(-40, 40)
		if x > 3280.0 and x < 3700.0:
			continue
		var s := _rng.randf_range(50, 150)
		# Egy nagy tömb, és a tövében kisebbek; iszap és alga üli meg a tetejüket.
		var z := _rng.randf_range(-250, -130)
		for part: Vector3 in [Vector3(0, 1.0, 0), Vector3(-0.72, 0.52, 0.3), Vector3(0.66, 0.4, 0.42)]:
			var big := s * part.y
			ForestThings.boulder(ledges, _rng, Vector3(x + part.x * s, -_bed(x + part.x * s) + big * 0.78, z + part.z * s * 0.6), Vector3(big * 1.35, big, big), Color(0.42, 0.47, 0.54).darkened(_rng.randf_range(0.0, 0.14)), Color(0.3, 0.42, 0.38), 10, _rng.randf_range(0.15, 0.45))
	put(ledges, true)


func _logs() -> void:
	var logs := SolidMesh.new()
	logs.smooth = true
	var bark := Color(0.53, 0.4, 0.31)
	for i in 14:
		var at := Vector2(1690.0 + i * 245.0, 6.0 if i % 2 == 0 else 2.0)
		var width := 138.0 if i % 3 != 1 else 116.0
		platform(at, width)
		# Három összekötött rönk.
		for k in 3:
			var z := (k - 1) * 24.0
			var half := width * 0.5 + _rng.randf_range(-6, 5)
			var tone := bark.lightened(_rng.randf_range(0.0, 0.12))
			_log(logs, Vector3(at.x, -at.y - 12, z), half, tone)
		for x: float in [-0.3, 0.3]:
			logs.box(Vector3(at.x + x * width, -at.y - 1.6, 0), Vector3(5, 3.4, 74), Color(0.8, 0.7, 0.5), Color(0.62, 0.52, 0.36))
	put(logs, true)


# Egy rönk: hordósan vastagodó törzs, a két vágott végén világos bütü évgyűrűvel.
func _log(ink: SolidMesh, at: Vector3, half: float, tone: Color) -> void:
	var pale := Color(0.86, 0.71, 0.51)
	var heart := Color(0.67, 0.49, 0.33)
	var bark := tone.darkened(0.08)
	_hoop(ink, at, [-half, 12.0], [0.0, 12.5], tone, tone.lerp(bark, 0.5), 0.0)
	_hoop(ink, at, [0.0, 12.5], [half, 11.5], tone.lerp(bark, 0.5), bark, 0.0)
	ink.done()
	for end: float in [-1.0, 1.0]:
		# A pereme alig szűkül, ezért elölről is világos csíknak látszik.
		_hoop(ink, at, [end * (half + 0.2), 11.4], [end * (half + 1.6), 10.2], pale, pale, 0.0)
		ink.done()
		_hoop(ink, at, [end * (half + 1.6), 10.2], [end * (half + 1.7), 5.0], pale, pale, end)
		_hoop(ink, at, [end * (half + 1.7), 5.0], [end * (half + 1.8), 0.0], heart, heart, end)
		ink.done()


# Egy gyűrű az x tengely körül {távolság, sugár} és {távolság, sugár} között; az end merre néz, ha lapos (-1, 1), különben 0.
func _hoop(ink: SolidMesh, at: Vector3, a: Array, b: Array, from: Color, to: Color, end: float) -> void:
	const SIDES := 10
	var near := at + Vector3(a[0], 0, 0)
	var next := at + Vector3(b[0], 0, 0)
	for k in SIDES:
		var u := Vector3(0, cos(TAU * k / SIDES), sin(TAU * k / SIDES))
		var v := Vector3(0, cos(TAU * (k + 1) / SIDES), sin(TAU * (k + 1) / SIDES))
		ink.face(near + u * float(a[1]), near + v * float(a[1]), next + v * float(b[1]), next + u * float(b[1]), (u + v) * (1.0 - absf(end)) + Vector3(end, 0, 0), from, to)


# A hegy pici platformjai.
func _perches() -> void:
	var rocks := SolidMesh.new()
	var y := -TODO_STEP
	var i := 0
	while y > TOP + 60.0:
		# A menedékház párkánya környékén nem kell.
		if y < HUT + 60.0 and y > HUT - 100.0:
			y -= 40.0
			continue
		var wide := 58.0 if i % 2 == 0 else 48.0
		var wall := _slope_at(y)
		var at := Vector2(wall - wide * 0.5 + 4.0 - (34.0 if i % 2 == 1 else 0.0), y)
		platform(at, wide)
		var snowy := y < SNOW
		# Kiálló szikladarab, ami lefelé belesimul a hegybe.
		rocks.ledge(Vector3(at.x, -y, -4), Vector3(wide, 66, 92), Vector3(wall - at.x + 34.0, 0, -14), ROCK.lightened(0.05), WHITE if snowy else GRASS.lerp(ROCK, 0.2), _rng, 14)
		_perch_tufts(at, wide, snowy)
		if snowy:
			_icicles(rocks, at, wide, i)
		y -= TODO_STEP
		i += 1
	put(rocks, true)


# Jégcsapok egy havas szikla peremén.
func _icicles(ink: SolidMesh, at: Vector2, wide: float, number: int) -> void:
	for k in 4:
		var root := Vector3(at.x + (k / 3.0 - 0.5) * wide * 0.7 + 3.0 * sin(number * 3.1 + k * 2.3), -at.y - 5.0, 34.0 - 5.0 * absf(k - 1.5))
		var long := 11.0 + 8.0 * absf(sin(number * 1.7 + k * 4.1))
		for n in 3:
			var a := Vector3(sin(TAU * n / 3.0), 0, cos(TAU * n / 3.0)) * 2.3
			var b := Vector3(sin(TAU * (n + 1) / 3.0), 0, cos(TAU * (n + 1) / 3.0)) * 2.3
			ink.tri(root + b, root + a, root - Vector3(0, long, 0), Color(0.86, 0.94, 1.0), Color(0.86, 0.94, 1.0), Color(0.66, 0.84, 0.96))
	ink.done()


func _perch_tufts(at: Vector2, wide: float, snowy: bool) -> void:
	for k in 5:
		var spot := Vector3(at.x + _rng.randf_range(-0.42, 0.42) * wide, -at.y - 1.0, _rng.randf_range(-40, -14) if k % 2 == 0 else _rng.randf_range(16, 36))
		if snowy:
			_drifts.append(Transform3D(Basis.IDENTITY.scaled(Vector3(1.0, 0.7, 1.0) * _rng.randf_range(0.45, 0.8)), spot))
		else:
			_tuft(spot, _rng.randf_range(0.4, 0.75))


func _water() -> void:
	# A felszín két részben: a hátsó Lamby mögött, az elülső előtte.
	for part: Array in [[-Landscape.FLAT * 0.0, -1540.0, 22, -1], [Landscape.FRONT - 2.0, 0.0, 2, 1]]:
		var arrays := []
		arrays.resize(Mesh.ARRAY_MAX)
		var points := PackedVector3Array()
		var order := PackedInt32Array()
		var columns := 96
		var rows: int = part[2]
		for r in rows + 1:
			for c in columns + 1:
				points.append(Vector3(lerpf(1350.0 if part[3] < 0 else 1560.0, 5260.0 if part[3] < 0 else 5000.0, float(c) / columns), -LEVEL, lerpf(part[0], part[1], pow(float(r) / rows, 1.5))))
		for r in rows:
			for c in columns:
				var n := r * (columns + 1) + c
				order.append_array([n, n + columns + 1, n + 1, n + 1, n + columns + 1, n + columns + 2])
		arrays[Mesh.ARRAY_VERTEX] = points
		arrays[Mesh.ARRAY_INDEX] = order
		_water_part(arrays, WATER_TOP, part[3])
	# A víz elülső metszete: ezen át látszik, ami a tóban van.
	var outline := PackedVector2Array([Vector2(1540, LEVEL - 12), Vector2(5010, LEVEL - 12), Vector2(4994, LEVEL)])
	# Jobbról balra: a meder, a barlang mennyezete és alja, aztán a meder többi része.
	for i in range(BED.size() - 1, -1, -1):
		if BED[i].x < ROOF[0].x and outline[-1].x > ROOF[0].x:
			outline.append_array(PackedVector2Array(ROOF))
			for k in range(CAVE.size() - 2, -1, -1):
				outline.append(CAVE[k])
		if BED[i].x < CAVE[0].x or BED[i].x > ROOF[0].x:
			outline.append(BED[i])
	outline.append(Vector2(1567, LEVEL))
	# Az átlátszó perem fölötti sáv nem számít víznek.
	pond = {"from": 1560.0, "to": 5000.0, "level": -LEVEL}
	water = WaterZone.new(PackedVector2Array([Vector2(1540, LEVEL)]) + outline.slice(2, -1), LEVEL)
	var cut := []
	cut.resize(Mesh.ARRAY_MAX)
	var face := PackedVector3Array()
	var uvs := PackedVector2Array()
	for p in outline:
		face.append(Vector3(p.x, -p.y, Landscape.FRONT - 1.0))
		uvs.append(Vector2(p.x, p.y - LEVEL))
	cut[Mesh.ARRAY_VERTEX] = face
	cut[Mesh.ARRAY_TEX_UV] = uvs
	cut[Mesh.ARRAY_INDEX] = Geometry2D.triangulate_polygon(outline)
	_water_part(cut, WATER_CUT, 2)
	# A nyílt víz a meder mögött: eltakarja a tó túlsó oldalát, lefelé elsötétül.
	var back := MeshInstance3D.new()
	var wall := QuadMesh.new()
	wall.size = Vector2(3700, 1900)
	wall.center_offset = Vector3(3300, -LEVEL - 950, -324)
	back.mesh = wall
	var haze := ShaderMaterial.new()
	haze.shader = WATER_BACK
	back.material_override = haze
	back.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_scene.add_child(back)


## Raytracing be- és kikapcsolása: a tó felszíne kap sugárkövetett tükörképet.
func set_raytracing(on: bool) -> void:
	for look in _surfaces:
		look.shader = WATER_TRACED if on else WATER_TOP


func _water_part(arrays: Array, shader: Shader, order: int) -> void:
	var mesh := ArrayMesh.new()
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
	var look := ShaderMaterial.new()
	look.shader = shader
	look.render_priority = order
	if shader == WATER_TOP:
		_surfaces.append(look)
	var node := MeshInstance3D.new()
	node.mesh = mesh
	node.material_override = look
	node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_scene.add_child(node)
