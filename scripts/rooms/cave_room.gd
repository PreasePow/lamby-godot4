class_name CaveRoom
extends LevelRoom
## Víz alatti barlang a falu alatt; a tó fenekéről vezet ide az út, és a falu kútjának az aljánál ér véget. Kacskaringós járatok, hol alig fér át rajtuk Lamby, hol hatalmas teremmé tágulnak.
## A nagy teremben tanyáznak a mélységi békák (DeepFrog). Fényt csak a gombák és a kristályok adnak.

const LOOK := preload("res://shaders/cave.gdshader")
const AREA := Vector2(5000, 1800)
const FRONT := 74.0
const STONE := Color(0.4, 0.45, 0.52)
# A járatok: {x, y, sugár} pontok sorban.
# A falu kútja: itt jön le az aknája, és ilyen mélyen zárja el a rács.
const WELL := 400.0
const GRATE := 420.0
const WAYS: Array[Array] = [
	# A tóból jövet lefelé kanyarogva, egy kisebb termen át a nagy terembe.
	[Vector3(4770, 120, 62), Vector3(4760, 330, 60), Vector3(4530, 420, 54), Vector3(4340, 330, 56), Vector3(4200, 470, 47), Vector3(4310, 700, 48), Vector3(4520, 800, 66), Vector3(4480, 1040, 60), Vector3(4240, 1130, 92), Vector3(4020, 1080, 128), Vector3(3810, 960, 60), Vector3(3780, 740, 46), Vector3(3600, 560, 47), Vector3(3360, 600, 74), Vector3(3280, 800, 48), Vector3(3110, 950, 47), Vector3(2910, 900, 60), Vector3(2760, 940, 100)],
	# Alsó kerülő út: végig szűk.
	[Vector3(3970, 1180, 60), Vector3(3840, 1390, 48), Vector3(3580, 1470, 58), Vector3(3340, 1360, 46), Vector3(3100, 1430, 47), Vector3(2880, 1330, 56), Vector3(2640, 1270, 90)],
	# A nagy termen túl a falu kútjának az alja.
	[Vector3(960, 780, 80), Vector3(800, 650, 50), Vector3(700, 820, 48), Vector3(640, 1060, 80), Vector3(520, 1170, 130), Vector3(400, 1180, 126)],
	[Vector3(WELL, 1120, 72), Vector3(WELL, 60, 62)],
]
const HALL: Array[Dictionary] = [
	{"from": Vector2(2300, 900), "to": Vector2(1300, 880), "a": 440.0, "b": 460.0, "flat": 1.08},
	{"from": Vector2(2440, 1150), "to": Vector2(1150, 1180), "a": 250.0, "b": 220.0},
]
# Sziklák a teremben: mögéjük el lehet bújni.
const ROCKS: Array[Dictionary] = [
	{"from": Vector2(2340, 1480), "to": Vector2(2270, 1130), "a": 120.0, "b": 44.0},
	{"from": Vector2(1920, 380), "to": Vector2(1880, 720), "a": 130.0, "b": 34.0},
	{"from": Vector2(1560, 1010), "to": Vector2(1420, 960), "a": 66.0, "b": 50.0},
	{"from": Vector2(1140, 1480), "to": Vector2(1200, 1210), "a": 110.0, "b": 40.0},
]
# Hínárosok a teremben {x, félszélesség, magasság}: ezekben alig látnak a békák.
const THICKETS: Array[Vector3] = [Vector3(2570, 80, 300), Vector3(2020, 120, 400), Vector3(1360, 110, 360)]
const TEAL := Color(0.2, 0.75, 0.68)
const VIOLET := Color(0.55, 0.35, 0.95)
const SICK := Color(0.5, 0.75, 0.2)

var shape: CaveShape
var frogs: Array[DeepFrog] = []
var _rng := RandomNumberGenerator.new()
var _bump := FastNoiseLite.new()
# A világító dolgok: {at: Vector3, tone: Color, wide}.
var _lights: Array[Dictionary] = []
var _look: ShaderMaterial
var _deep_look: ShaderMaterial
# A falak pontjai: {at, out: a szabad víz felé}.
var _walls: Array[Dictionary] = []


func _build() -> void:
	_facing = true
	_rng.seed = 21
	_bump.seed = 5
	_bump.frequency = 0.006
	bounds = Rect2(Vector2.ZERO, AREA)
	start = Vector2(4760, 360)
	gates = {"fel": {"area": Rect2(4650, -40, 220, 230), "at": Vector2(4755, 330), "to": "lake", "door": "barlang"}}
	# Zárt hely: itt nem számít a napszak és az idő.
	mood = {
		"closed": true, "sun_angle": Vector3(-60, 10, 0), "shade": Vector4(0.7, 0.8, 0.9, 0), "sun": Vector4.ZERO,
		"mist": Vector4.ZERO, "mist_range": Vector4(500, 900, 0, 0), "high": Color.BLACK, "middle": Color.BLACK, "low": Color.BLACK,
		"glow": Color.BLACK, "cloud": Color.BLACK, "light": Vector2.ZERO, "flecks": 0.0, "night": 0.0, "overcast": 0.0, "day_tint": Color(0.72, 0.84, 0.92),
	}
	var holes: Array = HALL.duplicate()
	for way in WAYS:
		for i in way.size() - 1:
			var a: Vector3 = way[i]
			var b: Vector3 = way[i + 1]
			holes.append({"from": Vector2(a.x, a.y), "to": Vector2(b.x, b.y), "a": a.z, "b": b.z})
	shape = CaveShape.new(AREA, holes, ROCKS, _bump)
	water = CaveWater.new(shape)
	_look = _cave_look(0.0)
	_deep_look = _cave_look(1.0)
	_collect_walls()
	_place_lights()
	_rock()
	_things()
	_weeds()
	_village()
	_frogs()


func _cave_look(specks: float) -> ShaderMaterial:
	var look := ShaderMaterial.new()
	look.shader = LOOK
	look.set_shader_parameter("earth", EARTH)
	look.set_shader_parameter("specks", specks)
	return look


func floor_height(_x: float, _z: float) -> float:
	return -900.0


## Mennyire takarja el a hínár, ami ezen a helyen van (0..1).
func murk(p: Vector2) -> float:
	var most := 0.0
	for one in THICKETS:
		var floor_ := shape.reach(Vector2(one.x, 1000), Vector2.DOWN).y
		if p.y > floor_ - one.z - 30.0:
			most = maxf(most, 1.0 - smoothstep(one.y * 0.75, one.y * 1.25, absf(p.x - one.x)))
	return most


## A nagy terem: a békák ezt nem hagyják el.
func in_hall(p: Vector2) -> bool:
	return p.x > 940.0 and p.x < 2670.0


## Mennyi fény éri ezt a helyet (a hidegen derengő alapfénnyel együtt).
func light_at(p: Vector3) -> Color:
	var open := smoothstep(60.0, 300.0, shape.at(Vector2(p.x, -p.y)))
	var sum := Color(0.22, 0.29, 0.39).lerp(Color(0.12, 0.18, 0.26), open)
	# Fölülről még leszűrődik egy kis fény a tóból.
	sum += Color(0.25, 0.42, 0.48) * smoothstep(420.0, 0.0, p.distance_to(Vector3(4765, -60, 0)))
	# A kút aknáján a napvilág süt le.
	if p.x < 640.0:
		sum += Color(0.86, 0.84, 0.66) * exp(-absf(p.x - WELL) / 130.0) * smoothstep(-1330.0, -120.0, p.y)
	for one in _lights:
		var far: float = (p - one.at).length() / float(one.wide)
		if far < 2.2:
			sum += (one.tone as Color) * exp(-far * far) * 0.95
	return sum


func _lit(tone: Color, p: Vector3, share := 1.0) -> Color:
	var light := light_at(p)
	return Color(tone.r * light.r * share, tone.g * light.g * share, tone.b * light.b * share, 1.0)


func _collect_walls() -> void:
	var pairs := PackedVector2Array()
	for y in shape.size.y - 1:
		for x in shape.size.x - 1:
			var edge: PackedVector2Array = shape.piece(x, y, true).edge
			for i in range(0, edge.size() - 1, 2):
				pairs.append_array([edge[i], edge[i + 1]])
				var middle := (edge[i] + edge[i + 1]) * 0.5
				_walls.append({"at": middle, "out": shape.away(middle), "a": edge[i], "b": edge[i + 1]})
	var solid := ConcavePolygonShape2D.new()
	solid.segments = pairs
	_solid(solid, Vector2.ZERO, false)


# Hol legyenek a világító csoportok: a falak mentén, egymástól távol; a teremben beteges zöld is.
func _place_lights() -> void:
	var tries := 0
	while _lights.size() < 30 and tries < 4000:
		tries += 1
		var wall := _walls[_rng.randi() % _walls.size()]
		var p: Vector2 = wall.at
		var hall := in_hall(p)
		# A kútnál a napfény világít.
		if p.x < 540.0 and p.y < 1000.0:
			continue
		if _lights.any(func(one: Dictionary) -> bool: return Vector2(one.at.x, -one.at.y).distance_to(p) < (330.0 if hall else 290.0)):
			continue
		var kind := _rng.randi_range(0, 2) if hall else _rng.randi_range(0, 1)
		_lights.append({"at": Vector3(p.x + wall.out.x * 30.0, -p.y - wall.out.y * 30.0, -30.0), "tone": [TEAL, VIOLET, SICK][kind], "wide": _rng.randf_range(210, 300) if hall else _rng.randf_range(130, 190), "wall": wall, "kind": kind})


# Milyen mélyen van a barlang hátfala: a szélénél közel, a közepén messze.
func _depth(p: Vector2) -> float:
	var open := maxf(0.0, shape.at(p))
	var deep := 330.0 * (1.0 - exp(-open / 74.0))
	# Rétegek és kiugrások a hátfalon.
	var rough := _bump.get_noise_2d(p.x * 1.3 + 700.0, p.y * 2.4) * 120.0 + _bump.get_noise_2d(p.x * 4.0, p.y * 6.0) * 46.0
	return -46.0 - maxf(0.0, deep + rough * smoothstep(0.0, 120.0, open))


func _rock() -> void:
	var back := SolidMesh.new()
	back.stuff = SolidMesh.Stuff.CRAG
	var front := SolidMesh.new()
	front.stuff = SolidMesh.Stuff.CRAG
	const C := CaveShape.CELL
	for y in shape.size.y - 1:
		var run := -1
		for x in shape.size.x:
			# A fal messzi belseje sávonként egyetlen lap.
			var far := x < shape.size.x - 1 and maxf(maxf(shape.corner(x, y), shape.corner(x + 1, y)), maxf(shape.corner(x, y + 1), shape.corner(x + 1, y + 1))) < -150.0
			if far:
				if run < 0:
					run = x
				continue
			if run >= 0:
				var tone := _front_tone(Vector2(run, y) * C)
				front.quad(Vector3(run * C, -(y + 1) * C, FRONT + 40.0), Vector3(x * C, -(y + 1) * C, FRONT + 40.0), Vector3(x * C, -y * C, FRONT + 40.0), Vector3(run * C, -y * C, FRONT + 40.0), tone, tone, tone, tone)
				run = -1
			if x == shape.size.x - 1:
				continue
			for hollow: bool in [true, false]:
				var spots: PackedVector2Array = shape.piece(x, y, hollow).spots
				if spots.size() < 3:
					continue
				var points := PackedVector3Array()
				var tones := PackedColorArray()
				for p in spots:
					if hollow:
						var at := Vector3(p.x, -p.y, _depth(p))
						points.append(at)
						tones.append(_lit(STONE.lightened(0.1 * _bump.get_noise_2d(p.x * 3.0, p.y * 9.0)), at + Vector3(0, 0, 24), lerpf(1.0, 0.62, smoothstep(-60.0, -330.0, at.z))))
					else:
						points.append(Vector3(p.x, -p.y, FRONT + 40.0 * smoothstep(0.0, -90.0, shape.at(p))))
						tones.append(_front_tone(p))
				var ink := back if hollow else front
				for i in range(1, points.size() - 1):
					ink.tri(points[0], points[i + 1], points[i], tones[0], tones[i + 1], tones[i])
	# A járatok fala: elölről a játék síkja mögé.
	for wall in _walls:
		var a: Vector2 = wall.a
		var b: Vector2 = wall.b
		var before: Array = []
		for z: float in [FRONT, 14.0, -46.0]:
			var row: Array = []
			for p: Vector2 in [a, b]:
				var shift := shape.away(p) * (_bump.get_noise_3d(p.x * 5.0, p.y * 5.0, z * 4.0) * 16.0 if z == 14.0 else 0.0)
				row.append(Vector3(p.x + shift.x, -p.y - shift.y, z))
			if not before.is_empty():
				back.face(before[0], before[1], row[1], row[0], Vector3(wall.out.x, -wall.out.y, 0.2), _lit(STONE, before[0], 0.75 if z == 14.0 else 1.0), _lit(STONE, row[0]))
			before = row
	# A lapok hézagain se látszódjon át az ég.
	var night := Color(0.02, 0.03, 0.045)
	back.quad(Vector3(-900, -AREA.y - 900, -640), Vector3(AREA.x + 900, -AREA.y - 900, -640), Vector3(AREA.x + 900, 900, -640), Vector3(-900, 900, -640), night, night, night, night)
	put(back, false, false, _deep_look)
	put(front, false, false, _look)


# Az elülső metszet: a járat peremén még dereng, befelé koromsötét.
func _front_tone(p: Vector2) -> Color:
	var inside := -shape.at(p)
	var edge := _lit(STONE, Vector3(p.x, -p.y, FRONT), 0.62)
	return edge.lerp(Color(0.03, 0.034, 0.05), smoothstep(0.0, 84.0, inside))


# Gombák, kristályok, cseppkövek, kövek és halcsontok.
func _things() -> void:
	var ink := SolidMesh.new()
	for one in _lights:
		var wall: Dictionary = one.wall
		var out := Vector3(wall.out.x, -wall.out.y, 0.35).normalized()
		var side := out.cross(Vector3.BACK).normalized()
		var tone: Color = one.tone
		for k in _rng.randi_range(4, 7):
			var at := Vector3(wall.at.x, -wall.at.y, 0) + side * _rng.randf_range(-46, 46) + Vector3(0, 0, _rng.randf_range(-44, -8) if k % 3 else _rng.randf_range(34, 60)) - out * 8.0
			var tall := _rng.randf_range(18, 52)
			if one.kind == 1:
				# Kristály.
				var tip := at + (out + side * _rng.randf_range(-0.5, 0.5)).normalized() * tall * 1.3
				var fat := tall * 0.16
				ink.tube(PackedVector3Array([at, at.lerp(tip, 0.72), tip]), PackedFloat32Array([fat, fat * 1.1, 0.4]), _glow(tone.darkened(0.45)), _glow(tone.lightened(0.5)), 5)
			else:
				# Gomba: hajlott szár, fénylő kalap.
				var tip := at + (out * 1.0 + Vector3(0, 0.55, 0) + side * _rng.randf_range(-0.4, 0.4)).normalized() * tall
				ink.tube(PackedVector3Array([at, at.lerp(tip, 0.5) + side * 3.0, tip]), PackedFloat32Array([tall * 0.07, tall * 0.05, tall * 0.045]), _glow(tone.darkened(0.6)), _glow(tone.darkened(0.2)), 6)
				ink.ball(tip, Vector3(tall * 0.62, tall * 0.4, tall * 0.62), _glow(tone.lightened(0.25)), 10, 6)
	# Cseppkövek a mennyezeten és az aljzaton.
	for wall in _walls:
		var up: float = wall.out.y
		if absf(up) < 0.75 or _rng.randf() > 0.3:
			continue
		var room := shape.at(wall.at + wall.out * 60.0)
		var long := _rng.randf_range(26, 58) * (1.0 + 2.4 * smoothstep(50.0, 200.0, room)) * (1.0 if up > 0.0 else 0.6)
		var z := _rng.randf_range(-120, -30) if room > 40.0 else -40.0
		var at := Vector3(wall.at.x, -wall.at.y + signf(up) * 8.0, z)
		var tip := at + Vector3(_rng.randf_range(-6, 6), -signf(up) * long, 0)
		var fat := long * _rng.randf_range(0.13, 0.2)
		ink.tube(PackedVector3Array([at, at.lerp(tip, 0.4), tip]), PackedFloat32Array([fat, fat * 0.6, 0.6]), _lit(STONE, at), _lit(STONE.lightened(0.2), tip), 7)
	# Kövek a terem alján.
	for i in 34:
		var x := _rng.randf_range(960, 2640) if i % 4 else _rng.randf_range(3920, 4140)
		var foot := shape.reach(Vector2(x, 1040), Vector2.DOWN)
		if shape.at(Vector2(x, 1040)) < 0.0:
			continue
		var s := _rng.randf_range(16, 66)
		var at := Vector3(x, -foot.y + s * 0.5, _rng.randf_range(-190, -70))
		ForestThings.boulder(ink, _rng, at, Vector3(s * 1.4, s, s * 1.1), _lit(STONE, at), _lit(Color(0.36, 0.5, 0.42), at), 9, _rng.randf_range(0.1, 0.4))
	# Lerágott halak csontváza a teremben.
	for x: float in [2480, 2110, 1810, 1620, 1270, 1040]:
		var foot := shape.reach(Vector2(x, 1190), Vector2.DOWN)
		_fishbones(ink, Vector3(x, -foot.y + 9.0, _rng.randf_range(-62, -34)), _rng.randf_range(0.8, 1.7), _rng.randf_range(-0.2, 0.2))
	put(ink, true, false, null)
	_own_look()


static func _glow(tone: Color) -> Color:
	return Color(tone.r, tone.g, tone.b, 0.0)


func _fishbones(ink: SolidMesh, at: Vector3, size: float, tilt: float) -> void:
	ink.place = Transform3D(Basis(Vector3.BACK, tilt).scaled(Vector3.ONE * size), at)
	var bone := _lit(Color(0.92, 0.9, 0.8), at)
	ink.tube(PackedVector3Array([Vector3(-34, 0, 0), Vector3(0, 3, 0), Vector3(30, 1, 0)]), PackedFloat32Array([1.2, 2.0, 1.6]), bone, bone, 6)
	for i in 8:
		var x := -26.0 + i * 6.2
		var long := 12.0 - absf(i - 5.0) * 1.7
		for side: float in [-1.0, 1.0]:
			ink.tube(PackedVector3Array([Vector3(x, 2, 0), Vector3(x - 3, 2 + side * long * 0.6, 4), Vector3(x - 7, 2 + side * long, 5)]), PackedFloat32Array([1.0, 0.8, 0.3]), bone, bone, 5)
		if i == 7:
			ink.ball(Vector3(37, 3, 0), Vector3(20, 15, 9), bone, 10, 6)
			ink.ball(Vector3(40, 5, 4), Vector3(5, 5, 3), Color(0.03, 0.03, 0.05), 8, 5)
	for side: float in [-1.0, 1.0]:
		ink.tube(PackedVector3Array([Vector3(-34, 0, 0), Vector3(-46, side * 11, 0)]), PackedFloat32Array([1.2, 0.4]), bone, bone, 5)
	ink.place = Transform3D.IDENTITY


# Sűrű hínár: egy része Lamby elé is benyúlik, hogy el lehessen bújni benne.
func _weeds() -> void:
	var ink := SolidMesh.new()
	ink.smooth = true
	for one in THICKETS:
		for i in int(one.y * 0.5):
			var x := one.x + _rng.randf_range(-one.y, one.y)
			var foot := shape.reach(Vector2(x, 1000), Vector2.DOWN)
			var tall := one.z * _rng.randf_range(0.55, 1.0)
			var z := _rng.randf_range(-150, -40) if i % 3 else _rng.randf_range(50, 64)
			ink.sway(-foot.y, tall, 16.0)
			var last := Vector3.ZERO
			var wide := _rng.randf_range(6, 11)
			var lean := _rng.randf_range(-20, 20)
			for k in 11:
				var t := k / 10.0
				var at := Vector3(x + lean * t + sin(t * 9.0 + i) * 9.0, -foot.y - 6.0 + tall * t, z)
				if k > 0:
					var half := wide * (1.0 - 0.8 * t * t) * (1.0 + 0.16 * sin(k * 2.1))
					var was := wide * (1.0 - 0.8 * pow(t - 0.1, 2.0)) * (1.0 + 0.16 * sin((k - 1) * 2.1))
					var ca := _lit(Color(0.16, 0.3, 0.27) if i % 3 else Color(0.09, 0.19, 0.18), last)
					var cb := _lit(Color(0.27, 0.44, 0.33) if i % 3 else Color(0.12, 0.25, 0.22), at)
					ink.quad(last + Vector3(-was, 0, 0), last + Vector3(was, 0, 3), at + Vector3(half, 0, 3), at + Vector3(-half, 0, 0), ca, ca, cb, cb)
				last = at
	put(ink, false, false, _look)


# Ami a faluból lelátszik: a házak cölöpei és gyökerek a terem fölött, a végén a kút kővel kirakott aknája a ráccsal.
func _village() -> void:
	var ink := SolidMesh.new()
	var wood := Color(0.5, 0.39, 0.3)
	for x: float in [1130, 1215, 1430, 1505, 1680, 1770, 2030, 2120, 2330, 2400]:
		var top := shape.reach(Vector2(x, 900), Vector2.UP)
		if shape.at(Vector2(x, 900)) < 0.0:
			continue
		var long := _rng.randf_range(70, 190)
		var at := Vector3(x, -top.y + 20.0, _rng.randf_range(-130, -60))
		var tip := at + Vector3(_rng.randf_range(-9, 9), -long, 0)
		ink.stuff = SolidMesh.Stuff.SMOOTH
		ink.tube(PackedVector3Array([at, at.lerp(tip, 0.55), at.lerp(tip, 0.86), tip]), PackedFloat32Array([13, 12, 10, 1.5]), _lit(wood, at), _lit(wood.darkened(0.2), tip), 9)
		ink.tube(PackedVector3Array([at.lerp(tip, 0.3), at.lerp(tip, 0.37)]), PackedFloat32Array([14.2, 14.2]), _lit(Color(0.42, 0.36, 0.34), at), _lit(Color(0.42, 0.36, 0.34), at), 9)
	# Gyökerek.
	for i in 46:
		var x := _rng.randf_range(1050, 2560)
		if shape.at(Vector2(x, 900)) < 0.0:
			continue
		var top := shape.reach(Vector2(x, 900), Vector2.UP)
		var long := _rng.randf_range(40, 170)
		var line := PackedVector3Array()
		var fat := PackedFloat32Array()
		var z := _rng.randf_range(-150, -20)
		for k in 7:
			var t := k / 6.0
			line.append(Vector3(x + sin(t * 7.0 + i) * 12.0 * t + _rng.randf_range(-4, 4), -top.y + 10.0 - long * t, z))
			fat.append(lerpf(3.6, 0.5, t))
		ink.tube(line, fat, _lit(wood.darkened(0.1), line[0]), _lit(wood.lightened(0.1), line[6]), 6)
	# A kút aknája: sorban rakott kövek félkörben, a széle nyitva, hogy belássunk.
	var row := 0
	var y := 70.0
	while y < 1040.0:
		var tall := 25.0
		for k in 9:
			var a := PI + PI * (k + (0.5 if row % 2 else 0.0)) / 9.0
			var b := a + PI / 9.0
			if b > TAU + 0.01:
				b = TAU
			var stone := Color(0.66, 0.64, 0.6).darkened(_rng.randf_range(0.0, 0.22)).lerp(Color(0.4, 0.52, 0.36), 0.3 * _rng.randf())
			var r := 76.0 - _rng.randf_range(0, 4)
			var gap := 0.018
			var p := Vector3(WELL + cos(a + gap) * r, -y, sin(a + gap) * r - 8.0)
			var q := Vector3(WELL + cos(b - gap) * r, -y, sin(b - gap) * r - 8.0)
			var down := Vector3(0, -tall + 2.0, 0)
			var middle := (p + q) * 0.5 + down * 0.5
			# Néhol már kiestek a kövek.
			if y > 860.0 and _rng.randf() < (y - 860.0) / 200.0:
				continue
			ink.face(p, q, q + down, p + down, Vector3(WELL, middle.y, 60) - middle, _lit(stone, p), _lit(stone.darkened(0.08), p + down))
		y += tall
		row += 1
	ink.done()
	# Rozsdás rács: erre fölfelé nincs út.
	var iron := Color(0.5, 0.33, 0.25)
	for k in 5:
		var x := WELL - 48.0 + k * 24.0
		var at := Vector3(x, -GRATE, 0)
		ink.tube(PackedVector3Array([Vector3(x, -GRATE, -60), Vector3(x, -GRATE, 40)]), PackedFloat32Array([3.4, 3.4]), _lit(iron, at), _lit(iron, at), 7)
	for z: float in [-40.0, 0.0, 36.0]:
		ink.tube(PackedVector3Array([Vector3(WELL - 74, -GRATE, z), Vector3(WELL + 74, -GRATE, z)]), PackedFloat32Array([3.8, 3.8]), _lit(iron, Vector3(WELL, -GRATE, z)), _lit(iron, Vector3(WELL, -GRATE, z)), 7)
	platform(Vector2(WELL, GRATE - 5.0), 190.0, false, 10.0)
	# A fölötte lógó vödör kötele, lent egy leszakadt vödör.
	var rope := _lit(Color(0.8, 0.7, 0.5), Vector3(WELL, -250, 0))
	ink.tube(PackedVector3Array([Vector3(WELL + 8, -20, -20), Vector3(WELL + 6, -268, -20)]), PackedFloat32Array([1.5, 1.5]), rope, rope, 5)
	_bucket(ink, Vector3(WELL + 6, -300, -20), 0.0)
	var foot := shape.reach(Vector2(500, 1150), Vector2.DOWN)
	_bucket(ink, Vector3(500, -foot.y + 14.0, -36), 1.25)
	put(ink, true, false)
	_own_look()


func _bucket(ink: SolidMesh, at: Vector3, tilt: float) -> void:
	ink.place = Transform3D(Basis(Vector3.BACK, tilt), at)
	var wood := _lit(Color(0.66, 0.5, 0.34), at)
	ink.tube(PackedVector3Array([Vector3(0, -15, 0), Vector3(0, 14, 0)]), PackedFloat32Array([11, 15]), wood.darkened(0.15), wood, 12)
	for y: float in [-9.0, 8.0]:
		ink.tube(PackedVector3Array([Vector3(0, y - 1.6, 0), Vector3(0, y + 1.6, 0)]), PackedFloat32Array([13.4 + y * 0.13, 13.8 + y * 0.13]), _lit(Color(0.4, 0.38, 0.4), at), _lit(Color(0.4, 0.38, 0.4), at), 12)
	ink.tube(PackedVector3Array([Vector3(-14, 13, 0), Vector3(-10, 26, 0), Vector3(0, 32, 0), Vector3(10, 26, 0), Vector3(14, 13, 0)]), PackedFloat32Array([1.2, 1.2, 1.2, 1.2, 1.2]), wood, wood, 5)
	ink.place = Transform3D.IDENTITY


# A körvonalas dolgok is a barlang fényét kapják.
func _own_look() -> void:
	for piece: MeshInstance3D in _scene.get_child(-1).get_children():
		if piece.material_override == _plain:
			piece.material_override = _look


func _frogs() -> void:
	var number := 0
	for one: Array in [[DeepFrog.Kind.CLAW, 2300, 1010], [DeepFrog.Kind.SPEAR, 1990, 1190], [DeepFrog.Kind.CLAW, 1580, 760], [DeepFrog.Kind.SPEAR, 1260, 960]]:
		var frog := DeepFrog.new()
		frog.room = self
		add_child(frog)
		frog.settle(one[0], Vector2(one[1], one[2]), number)
		frogs.append(frog)
		number += 1


func _notification(what: int) -> void:
	# Visszatérve mindenki újra a helyén van, és a szétszórt lándzsák is eltűnnek.
	if what == NOTIFICATION_ENTER_TREE and _made:
		for spear in _spears():
			spear.queue_free()
		for frog in frogs:
			frog.begin()


func _spears() -> Array[DeepSpear]:
	var found: Array[DeepSpear] = []
	for node in get_children():
		if node is DeepSpear and not node.is_queued_for_deletion():
			found.append(node)
	return found


## Lamby, ha épp ezen a pályán van.
func player() -> PlayerController:
	return get_tree().get_first_node_in_group("player") if is_inside_tree() else null


## Ahová a lakók térbeli alakja kerül.
func stage_of(_who: Node) -> Node3D:
	return _scene


func throw_spear(from: Vector2, way: Vector2, pace: float) -> void:
	var spear := DeepSpear.new()
	spear.room = self
	add_child(spear)
	spear.launch(from, way, pace)


## A legközelebbi elhajított lándzsa, amihez egy béka odafér.
func loose_spear(near: Vector2) -> DeepSpear:
	var best: DeepSpear = null
	for spear in _spears():
		if spear.resting and in_hall(spear.position) and (best == null or spear.position.distance_to(near) < best.position.distance_to(near)):
			best = spear
	return best


## A barlangban mindenhol víz van, a felszíne messze fönt.
class CaveWater extends WaterZone:
	var _shape: CaveShape

	func _init(shape: CaveShape) -> void:
		_shape = shape
		level = -900.0

	func depth(at: Vector2) -> float:
		return at.y - level

	func holds(at: Vector2) -> bool:
		return _shape.at(at) > 2.0
