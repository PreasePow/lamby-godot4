class_name CaveRoom
extends LevelRoom
## Víz alatti barlang a falu alatt; a tó fenekéről vezet ide az út, és a falu kútjának az aljánál ér véget. Kacskaringós járatok, hol alig fér át rajtuk Lamby, hol hatalmas teremmé tágulnak.
## A nagy teremben tanyáznak a mélységi békák (DeepFrog). Fényt csak a gombák és a kristályok adnak.

const LOOK := preload("res://shaders/cave.gdshader")
const AREA := Vector2(7250, 2560)
const FRONT := 74.0
const STONE := Color(0.4, 0.45, 0.52)
# A járatok: {x, y, sugár} pontok sorban.
# A falu kútja: itt jön le az aknája, és ilyen mélyen zárja el a rács.
const WELL := 580.0
const GRATE := 900.0
const WAYS: Array[Array] = [
	# A tóból jövet lefelé kanyarogva, egy kisebb termen át a nagy terembe.
	[Vector3(6916, 174, 62), Vector3(6902, 478, 60), Vector3(6568, 609, 54), Vector3(6293, 478, 56), Vector3(6090, 682, 47), Vector3(6250, 1015, 48), Vector3(6554, 1160, 66), Vector3(6496, 1508, 60), Vector3(6148, 1638, 120), Vector3(5829, 1566, 166), Vector3(5524, 1392, 60), Vector3(5481, 1073, 46), Vector3(5290, 860, 120), Vector3(4900, 850, 178), Vector3(4810, 1130, 52), Vector3(4620, 1330, 120), Vector3(4330, 1320, 186), Vector3(4075, 1363, 50), Vector3(3930, 1363, 70)],
	# A leső terméből egy alsó, szűk járat is visz a nagy terembe.
	[Vector3(4340, 1480, 60), Vector3(4300, 1760, 47), Vector3(4190, 1936, 45), Vector3(3828, 1842, 117)],
	# A nagy termen túl a falu kútjának az alja.
	[Vector3(1392, 1131, 104), Vector3(1160, 942, 50), Vector3(1015, 1189, 48), Vector3(928, 1537, 104), Vector3(754, 1696, 169), Vector3(580, 1711, 164)],
	[Vector3(WELL, 1640, 72), Vector3(WELL, 60, 62)],
	# A kúttól tovább, az óriási terem felé.
	[Vector3(540, 1730, 120), Vector3(300, 1750, 74), Vector3(90, 1760, 68)],
]
const HALL: Array[Dictionary] = [
	{"from": Vector2(3335, 1305), "to": Vector2(1885, 1276), "a": 638.0, "b": 667.0, "flat": 1.08},
	{"from": Vector2(3538, 1668), "to": Vector2(1668, 1711), "a": 362.0, "b": 319.0},
]
# Sziklák a teremben: mögéjük el lehet bújni.
const ROCKS: Array[Dictionary] = [
	{"from": Vector2(3393, 2146), "to": Vector2(3292, 1638), "a": 144.0, "b": 53.0},
	{"from": Vector2(3090, 551), "to": Vector2(3030, 1020), "a": 156.0, "b": 41.0},
	{"from": Vector2(2262, 1464), "to": Vector2(2059, 1392), "a": 79.0, "b": 60.0},
	{"from": Vector2(1653, 2146), "to": Vector2(1740, 1754), "a": 132.0, "b": 48.0},
]
# Hínárosok a teremben {x, félszélesség, magasság}: ezekben alig látnak a békák.
const THICKETS: Array[Vector3] = [Vector3(3740, 95, 350), Vector3(2930, 140, 480), Vector3(1960, 125, 420)]
# Hol bújik meg hínár, és hol nyílik slime-os virág {x: ilyen magasról keresi a talajt}.
const TODO_WEEDS := {6150.0: 1600.0, 2960.0: 1450.0, 860.0: 1560.0}
const TODO_BLOOMS := {5010.0: 850.0, 2480.0: 1450.0}
# A leső: egyetlen béka a maga termében, mielőtt a nagyban többen is jönnének {fajta, hely, tőle balra és jobbra eddig mozog}.
const LONER: Array = [DeepFrog.Kind.SPEAR, Vector2(4260, 1270), Vector2(4110, 4700), DeepFrog.Breed.HERMIT, 1.05]
const FOSSIL := preload("res://assets/world/oslenylelet.res")
const TEAL := Color(0.2, 0.75, 0.68)
const VIOLET := Color(0.55, 0.35, 0.95)
const SICK := Color(0.5, 0.75, 0.2)
const ICE := Color(0.3, 0.55, 1.0)
const ROSE := Color(0.95, 0.35, 0.7)

signal jolt(power: float)
## Átvezető: hová nézzen a kamera (at) és mekkora nagyítással (close); üres = vége.
signal scene(shot: Dictionary)

# Egy pálya leírása; az óriási terem (ArenaRoom) ugyanebből a sziklából épül, más adatokkal.
var area := AREA
var ways: Array = WAYS
var hall: Array = HALL
var rocks: Array = ROCKS
var thickets: Array = THICKETS
var weed_spots: Dictionary = TODO_WEEDS
var bloom_spots: Dictionary = TODO_BLOOMS
var wall_gems: Array = WALL_GEMS
# A nagy terem bal és jobb széle, és hogy legfeljebb hány világító csoport legyen.
var hall_span := Vector2(1363, 3872)
var glows := 27
## Aki külön él, nem a nagy terem falkájában.
var loners: Array[DeepFrog] = []
## A durranógubók, és hogy hol teremnek {x: innen lefelé keresi a talajt}.
var pods: Array[BurstPod] = []
var pod_spots: Dictionary = {4520.0: 1330.0}

var shape: CaveShape
var rubble: CaveRubble
var chest: CaveChest
var _sample_cap: Mesh
# A láda érkezésének átvezetője: mióta tart (negatív = nincs), és hol szakad be a mennyezet.
var _drop_time := -1.0
var _drop_from := Vector2.ZERO
var _drop_foot := Vector2.ZERO
var _shot := Vector2.ZERO
var _landed_at := -1.0
var _cracks: Array[PackedVector2Array] = []
var shoals: Array[FishShoal] = []
# A békák és a halrajok helye a hínárnak, hogy elhajoljon előlük.
var _beds: Array[float] = []
var _puffs: Array[Dictionary] = []
var _haze := _wisp()
var frogs: Array[DeepFrog] = []
var lurkers: Array[RailEnemy] = []
## A próbák kikapcsolhatják velük a rejtőző lényeket.
static var calm := false
var _rng := RandomNumberGenerator.new()
var _bump := FastNoiseLite.new()
# A világító dolgok: {at: Vector3, tone: Color, wide}.
var _lights: Array[Dictionary] = []
var _look: ShaderMaterial
var _deep_look: ShaderMaterial
# A kristályok adatai és csúcsai, amíg össze nem állnak egyetlen hálóvá.
var _gems: Array[Dictionary] = []
var _shards := PackedVector3Array()
var _owners := PackedVector2Array()
# A falak pontjai: {at, out: a szabad víz felé}.
var _walls: Array[Dictionary] = []


# Az adatok, mielőtt épülni kezd.
func _plan() -> void:
	start = Vector2(6905, 520)
	gates = {
		"fel": {"area": Rect2(6800, -40, 230, 300), "at": Vector2(6905, 450), "to": "lake", "door": "barlang"},
		"terem": {"area": Rect2(0, 1640, 120, 240), "at": Vector2(330, 1745), "to": "arena", "door": "barlang"},
	}


func _build() -> void:
	_plan()
	_facing = true
	_rng.seed = 21
	_bump.seed = 5
	_bump.frequency = 0.006
	bounds = Rect2(Vector2.ZERO, area)
	# Zárt hely: itt nem számít a napszak és az idő.
	mood = {
		"closed": true, "sun_angle": Vector3(-60, 10, 0), "shade": Vector4(0.7, 0.8, 0.9, 0), "sun": Vector4.ZERO,
		"mist": Vector4.ZERO, "mist_range": Vector4(500, 900, 0, 0), "high": Color.BLACK, "middle": Color.BLACK, "low": Color.BLACK,
		"glow": Color.BLACK, "cloud": Color.BLACK, "light": Vector2.ZERO, "flecks": 0.0, "night": 0.0, "overcast": 0.0, "day_tint": Color(0.72, 0.84, 0.92),
	}
	var holes: Array = hall.duplicate()
	for way: Array in ways:
		for i in way.size() - 1:
			var a: Vector3 = way[i]
			var b: Vector3 = way[i + 1]
			holes.append({"from": Vector2(a.x, a.y), "to": Vector2(b.x, b.y), "a": a.z, "b": b.z})
	shape = CaveShape.new(area, holes, rocks, _bump)
	water = CaveWater.new(shape)
	_look = _cave_look(0.0)
	_deep_look = _cave_look(1.0)
	_collect_walls()
	_place_lights()
	_rock()
	_things()
	_weeds()
	_landmarks()
	_floor_bits()
	CaveBands.split(_scene)
	_obstacles()
	_frogs()
	_fish()
	_lurkers()


# Ami csak ezen a pályán van: a kút és a falu alja.
func _landmarks() -> void:
	_village()


func _obstacles() -> void:
	_blockage()


func _cave_look(specks: float) -> ShaderMaterial:
	var look := ShaderMaterial.new()
	look.shader = LOOK
	look.set_shader_parameter("rock", preload("res://assets/world/barlang_szikla.png"))
	look.set_shader_parameter("specks", specks)
	return look


func floor_height(_x: float, _z: float) -> float:
	return -1305.0


## Mennyire takarja el a hínár, ami ezen a helyen van (0..1).
func murk(p: Vector2) -> float:
	var most := 0.0
	for i in thickets.size():
		var one: Vector3 = thickets[i]
		if _beds.size() <= i:
			_beds.append(shape.reach(Vector2(one.x, 1450), Vector2.DOWN).y)
		# A széle felé és a teteje fölött egyre kevésbé takar.
		var top := _beds[i] - one.z * 0.86
		most = maxf(most, (1.0 - smoothstep(one.y * 0.7, one.y * 1.15, absf(p.x - one.x))) * smoothstep(top - 60.0, top + 20.0, p.y))
	return most


## Merre van kifelé a legközelebbi hínárosból, a mélységével szorozva (nulla, ha szabad vízben van).
func out_of_weeds(p: Vector2) -> Vector2:
	var deep := murk(p)
	if deep <= 0.0:
		return Vector2.ZERO
	var near: Vector3 = thickets[0]
	for one: Vector3 in thickets:
		if absf(p.x - one.x) < absf(p.x - near.x):
			near = one
	return Vector2(signf(p.x - near.x) * 0.8, -0.8).normalized() * deep


## A terem szűk kijáratai: útpontok a teremből befelé. A karmosok ide próbálnak bepréselődni Lamby után.
const MOUTHS: Array[Array] = [
	[Vector2(3770, 1348), Vector2(4002, 1363), Vector2(4241, 1340), Vector2(4470, 1330)],
	[Vector2(3625, 1784), Vector2(3828, 1842), Vector2(4190, 1936), Vector2(4300, 1760)],
	[Vector2(1580, 1232), Vector2(1392, 1131), Vector2(1160, 942), Vector2(1015, 1189)],
]


## A nagy terem: a békák ezt nem hagyják el.
func in_hall(p: Vector2) -> bool:
	return p.x > hall_span.x and p.x < hall_span.y


## Ott van-e, ahol ez a béka él: a falka a nagy teremben, a leső a maga termében.
func in_den(who: DeepFrog, p: Vector2) -> bool:
	return p.x > who.den.x and p.x < who.den.y


## Mennyi fény éri ezt a helyet (a hidegen derengő alapfénnyel együtt).
func light_at(p: Vector3) -> Color:
	var open := smoothstep(60.0, 300.0, shape.at(Vector2(p.x, -p.y)))
	var sum := Color(0.075, 0.105, 0.155).lerp(Color(0.042, 0.066, 0.102), open)
	# Fölülről még leszűrődik egy kis fény a tóból.
	sum += Color(0.16, 0.28, 0.33) * smoothstep(520.0, 0.0, p.distance_to(Vector3(6910, -40, 0)))
	# A kút aknáján a napvilág süt le.
	if _has_well() and p.x < 900.0:
		sum += Color(0.46, 0.45, 0.36) * exp(-absf(p.x - WELL) / 130.0) * smoothstep(-1750.0, -200.0, p.y)
	for one in _lights:
		var far: float = (p - one.at).length() / float(one.wide)
		if far < 2.2:
			# Közel erős, de gyorsan elnyeli a sötét víz.
			sum += (one.get("cast", one.tone) as Color) * (0.72 * exp(-far * far * 2.6) + 0.2 * exp(-far * far))
	return sum


func _has_well() -> bool:
	return true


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


# Kristályok a hátfalban, az ősi csontváz körül: a mellette lévő sziklát is megmutatják {hely, szín, méret}.
const WALL_GEMS: Array[Array] = [[Vector2(2290, 1010), 0, 40.0], [Vector2(2700, 1240), 1, 34.0], [Vector2(2960, 1120), 0, 38.0], [Vector2(1950, 1200), 1, 30.0]]


# Hol legyenek a világító csoportok: a falak mentén, egymástól távol; a teremben beteges zöld is.
func _place_lights() -> void:
	for one: Array in wall_gems:
		var p: Vector2 = one[0]
		_lights.append({"at": Vector3(p.x, -p.y, _wall_z(p) + 70.0), "tone": ([ICE, VIOLET][one[1]] as Color) * 0.33, "wide": 235.0, "gem": true})
	var tries := 0
	while _lights.size() < glows and tries < 6000:
		tries += 1
		var wall := _walls[_rng.randi() % _walls.size()]
		var p: Vector2 = wall.at
		var hall := in_hall(p)
		# A kútnál a napfény világít.
		if _has_well() and p.x < 780.0 and p.y < 1450.0:
			continue
		if _lights.any(func(one: Dictionary) -> bool: return not one.has("gem") and Vector2(one.at.x, -one.at.y).distance_to(p) < (470.0 if hall else 430.0)):
			continue
		# Többnyire kristály; a gomba ritkább, a teremben beteges zöld is akad.
		var kind := 1 if _rng.randf() < 0.62 else (2 if hall and _rng.randf() < 0.5 else 0)
		_lights.append({"at": Vector3(p.x + wall.out.x * 30.0, -p.y - wall.out.y * 30.0, -30.0), "tone": [TEAL, [VIOLET, ICE, VIOLET.lerp(ROSE, 0.6), ICE.lerp(TEAL, 0.5)][_rng.randi() % 4], SICK][kind], "wide": _rng.randf_range(210, 300) if hall else _rng.randf_range(130, 190), "wall": wall, "kind": kind})
		# A gomba alig világítja meg a falat: inkább maga dereng (SoftGlow).
		if kind != 1:
			_lights[-1].cast = (_lights[-1].tone as Color) * 0.34
			_lights[-1].wide *= 0.72


# Milyen mélyen van a barlang hátfala: a szélénél közel, a közepén messze.
func _depth(p: Vector2) -> float:
	var open := maxf(0.0, shape.at(p))
	var deep := 330.0 * (1.0 - exp(-open / 74.0))
	# Rétegek és kiugrások a hátfalon.
	var rough := _bump.get_noise_2d(p.x * 1.3 + 700.0, p.y * 2.4) * 120.0 + _bump.get_noise_2d(p.x * 4.0, p.y * 6.0) * 46.0
	# Kőpadok: a rétegek lépcsősen ugranak ki; néhol fülkék nyílnak a sötétbe.
	var bench := fposmod(p.y + _bump.get_noise_2d(p.x * 0.9, p.y * 0.4) * 90.0, 86.0) / 86.0
	rough += (bench * bench - 0.33) * 44.0
	rough += 150.0 * smoothstep(0.2, 0.42, _bump.get_noise_2d(p.x * 0.75 - 300.0, p.y * 1.1 + 900.0))
	# Ahol az ősi csontváz fekszik, simább a fal.
	var bed := smoothstep(660.0, 520.0, absf(p.x - 2420.0)) * smoothstep(400.0, 300.0, absf(p.y - 1190.0))
	rough = lerpf(rough, rough * 0.2 - 20.0, bed)
	return -46.0 - maxf(0.0, deep + rough * smoothstep(0.0, 120.0, open))


# (A járat széle mögött árnyékos: oda az elülső szikla vet árnyékot.)
# A hátfal színe egy ponton: rétegenként más árnyalat, a mélyén és a fülkékben elsötétül.
func _wall_tone(p: Vector2, z: float) -> Color:
	return _lit(STONE.lightened(0.1 * _bump.get_noise_2d(p.x * 3.0, p.y * 9.0)), Vector3(p.x, -p.y, z + 24.0), lerpf(1.0, 0.72, smoothstep(-60.0, -330.0, z)) * (1.0 - 0.25 * smoothstep(-360.0, -520.0, z)) * (1.0 - 0.72 * smoothstep(58.0, 4.0, shape.at(p))))


func _rock() -> void:
	var back := SolidMesh.new()
	back.stuff = SolidMesh.Stuff.CRAG
	var front := SolidMesh.new()
	front.stuff = SolidMesh.Stuff.CRAG
	const C := CaveShape.CELL
	var plain := _plain_rock(front)
	for y in shape.size.y - 1:
		for x in shape.size.x - 1:
			if plain[y * shape.size.x + x] == 1:
				continue
			for hollow: bool in [true, false]:
				var spots: PackedVector2Array = shape.piece(x, y, hollow).spots
				if spots.size() < 3:
					continue
				var points := PackedVector3Array()
				var tones := PackedColorArray()
				for p in spots:
					points.append(_rock_at(p, hollow))
					tones.append(_rock_tone(p, points[-1], hollow))
				var ink := back if hollow else front
				var n := points.size()
				var s := _flattest(points)
				for i in range(s + 1, s + n - 1):
					ink.tri(points[s], points[(i + 1) % n], points[i % n], tones[s], tones[(i + 1) % n], tones[i % n])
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
	_lip(front)
	# A lapok hézagain se látszódjon át az ég.
	var night := Color(0.02, 0.03, 0.045)
	back.quad(Vector3(-900, -area.y - 900, -640), Vector3(area.x + 900, -area.y - 900, -640), Vector3(area.x + 900, 900, -640), Vector3(-900, 900, -640), night, night, night, night)
	put(back, false, false, _deep_look)
	put(front, false, false, _look)


# Az elülső szikla pereme: vékony tusvonal, mögötte megvilágított él, ami befelé elhalványul. Ez választja el a háttértől.
func _lip(ink: SolidMesh) -> void:
	const STEPS: Array[float] = [-1.5, 2.6, 3.4, 11.0, 30.0]
	for wall in _walls:
		var rows: Array[Array] = []
		for p: Vector2 in [wall.a, wall.b]:
			var into := -shape.away(p).normalized()
			var line := []
			for i in STEPS.size():
				var q := p + into * STEPS[i]
				line.append(Vector3(q.x, -q.y, FRONT + 2.5 + 40.0 * smoothstep(0.0, 90.0, maxf(STEPS[i], 0.0))))
			rows.append(line)
		var edge: Vector2 = (wall.a + wall.b) * 0.5
		# Fölülről jön a fény: a padlók éle világos, a mennyezeteké alig.
		var up := 0.5 - 0.5 * (wall.out as Vector2).normalized().y
		var tones: Array[Color] = []
		var at := Vector3(edge.x, -edge.y, FRONT)
		for share: float in [0.05, 0.05, lerpf(1.0, 2.1, up), lerpf(0.8, 1.35, up)]:
			tones.append(_lit(STONE, at, share) + (Color(0.012, 0.018, 0.026, 0.0) if share > 0.1 else Color(0, 0, 0, 0)))
		tones.append(_front_tone(edge - (wall.out as Vector2).normalized() * 30.0))
		for i in STEPS.size() - 1:
			var a: Vector3 = rows[0][i]
			var b: Vector3 = rows[1][i]
			ink.face(a, b, rows[1][i + 1], rows[0][i + 1], Vector3.BACK, tones[i], tones[i + 1])


# A szikla felszínének egy pontja: a hátfal (hollow) vagy az elülső metszet.
func _rock_at(p: Vector2, hollow: bool) -> Vector3:
	return Vector3(p.x, -p.y, _depth(p) if hollow else FRONT + 40.0 * smoothstep(0.0, -90.0, shape.at(p)))


func _rock_tone(p: Vector2, at: Vector3, hollow: bool) -> Color:
	return _wall_tone(p, at.z) if hollow else _front_tone(p)


# Melyik sarkából szétnyitva a legsimább a lap: a rossz irányú átlók fűrészfogas éleket rajzolnának a fal tövébe.
static func _flattest(points: PackedVector3Array) -> int:
	var best := 0
	var least := INF
	var n := points.size()
	for s in n:
		var sum := 0.0
		for i in range(2, n - 1):
			sum += absf(points[s].z - points[(s + i) % n].z)
		if sum < least - 0.01:
			least = sum
			best = s
	return best


# A fal messzi belseje teljesen sík és egyszínű: nagy téglalapokban teszi ki. Visszaadja, melyik rácsnégyzetek vannak így meg.
func _plain_rock(front: SolidMesh) -> PackedByteArray:
	const C := CaveShape.CELL
	var wide := shape.size.x
	var left := PackedByteArray()
	left.resize(wide * shape.size.y)
	for y in shape.size.y - 1:
		for x in wide - 1:
			left[y * wide + x] = int(maxf(maxf(shape.corner(x, y), shape.corner(x + 1, y)), maxf(shape.corner(x, y + 1), shape.corner(x + 1, y + 1))) < -91.0)
	var plain := left.duplicate()
	for y in shape.size.y - 1:
		for x in wide - 1:
			if left[y * wide + x] == 0:
				continue
			var to := x
			while left[y * wide + to] == 1:
				to += 1
			var row := left.slice(y * wide + x, y * wide + to)
			var down := y
			while left.slice(down * wide + x, down * wide + to) == row:
				for k in range(x, to):
					left[down * wide + k] = 0
				down += 1
			var tone := _front_tone(Vector2(x, y) * C)
			front.quad(Vector3(x * C, -down * C, FRONT + 40.0), Vector3(to * C, -down * C, FRONT + 40.0), Vector3(to * C, -y * C, FRONT + 40.0), Vector3(x * C, -y * C, FRONT + 40.0), tone, tone, tone, tone)
	return plain


# Az elülső metszet: a járat peremén még dereng, befelé koromsötét.
func _front_tone(p: Vector2) -> Color:
	var inside := -shape.at(p)
	var edge := _lit(STONE, Vector3(p.x, -p.y, FRONT), 0.62)
	return edge.lerp(Color(0.03, 0.034, 0.05), smoothstep(0.0, 84.0, inside))


# Gombák, kristályok, cseppkövek, kövek és halcsontok.
func _things() -> void:
	var ink := SolidMesh.new()
	var collars := SolidMesh.new()
	var overlay := _look.duplicate() as ShaderMaterial
	for one in _lights:
		if one.has("gem"):
			continue
		var wall: Dictionary = one.wall
		var out := Vector3(wall.out.x, -wall.out.y, 0.35).normalized()
		var side := out.cross(Vector3.BACK).normalized()
		var tone: Color = one.tone
		var caps: Array[Dictionary] = []
		if one.kind == 1:
			_crystals(Vector3(wall.at.x, -wall.at.y, 0), out, side, tone)
			_collar(collars, out, side)
			continue
		for k in _rng.randi_range(3, 5):
			var at := Vector3(wall.at.x, -wall.at.y, 0) + side * _rng.randf_range(-46, 46) + Vector3(0, 0, _rng.randf_range(-44, -8) if k % 3 else _rng.randf_range(34, 60)) - out * 8.0
			var tall := _rng.randf_range(18, 46)
			# Gomba: hajlott szár, fénylő kalap pöttyökkel, alatta lemezek. A kalap külön van, mert le lehet szedni.
			var tip := at + (out * 1.0 + Vector3(0, 0.55, 0) + side * _rng.randf_range(-0.4, 0.4)).normalized() * tall
			ink.tube(PackedVector3Array([at, at.lerp(tip, 0.5) + side * 3.0, tip]), PackedFloat32Array([tall * 0.07, tall * 0.05, tall * 0.045]), _glow(tone.darkened(0.6)), _glow(tone.darkened(0.2)), 6)
			var cap := SolidMesh.new()
			cap.smooth = true
			var wide := tall * 0.33
			var rows: Array = [[-0.1, 0.25], [-0.02, 1.0], [0.18, 1.04], [0.5, 0.82], [0.74, 0.45], [0.82, 0.05]]
			for n in rows.size() - 1:
				for q in 9:
					var a := TAU * q / 9.0
					var b := TAU * (q + 1) / 9.0
					var low := _glow(tone.darkened(0.62) if n == 0 else tone.darkened(0.34 - 0.07 * n))
					var high := _glow(tone.darkened(0.27 - 0.07 * n))
					cap.quad(Vector3(sin(a) * rows[n][1], rows[n][0], cos(a) * rows[n][1]) * wide, Vector3(sin(b) * rows[n][1], rows[n][0], cos(b) * rows[n][1]) * wide,
						Vector3(sin(b) * rows[n + 1][1], rows[n + 1][0], cos(b) * rows[n + 1][1]) * wide, Vector3(sin(a) * rows[n + 1][1], rows[n + 1][0], cos(a) * rows[n + 1][1]) * wide, low, low, high, high)
			for q in 5:
				var a := q * 1.7 + tall
				cap.ball(Vector3(sin(a) * 0.62, 0.58, cos(a) * 0.62) * wide, Vector3.ONE * wide * 0.24, _glow(tone.lightened(0.5)), 5, 2)
			caps.append({"at": tip, "mesh": cap.mesh()})
			_sample_cap = caps[-1].mesh
		if not caps.is_empty():
			var bunch := GlowMushroom.new()
			bunch.build(caps, overlay, _inked.next_pass, tone)
			_scene.add_child(bunch)
			finds.append({"at": wall.at + wall.out * 44.0, "high": Vector3(wall.at.x + wall.out.x * 30.0, -wall.at.y - wall.out.y * 30.0 + 46.0, 20.0), "reach": 82.0, "words": "LESZEDEM",
				"ready": func() -> bool: return not bunch.picked, "use": func(who: PlayerController) -> int: return bunch.pick(who)})
	_dripstone(ink)
	_bones(ink)
	put(ink, true, false, null)
	put(collars, false, false, _look)
	_own_look()
	for one: Array in wall_gems:
		var p: Vector2 = one[0]
		var tone: Color = [ICE, VIOLET][one[1]]
		for k in 6:
			var tall: float = one[2] * (1.0 if k == 0 else _rng.randf_range(0.3, 0.6))
			var big: float = one[2]
			var q: Vector2 = p + (Vector2.ZERO if k == 0 else Vector2.from_angle(k * 1.26 + p.x) * big * _rng.randf_range(0.25, 0.5))
			var way := Vector3((q.x - p.x) / big + 0.12, -(q.y - p.y) / big + 0.35, 0.75).normalized()
			_crystal(Vector3(q.x, -q.y, _wall_z(q)) - way * tall * 0.2, way, tall, tall * _rng.randf_range(0.14, 0.2), tone.darkened(0.3), -1 - wall_gems.find(one))
	_set_shards()
	if _has_well():
		_fossil(Vector2(2420, 1130))


# Kristálycsoport: középen egy nagy, a tövében kifelé dőlő kisebbek és szilánkok. Kisebb helyen kisebb a nagy is.
func _crystals(at: Vector3, out: Vector3, side: Vector3, tone: Color) -> void:
	var space := shape.reach(Vector2(at.x, -at.y) + Vector2(out.x, -out.y) * 14.0, Vector2(out.x, -out.y).normalized(), 420.0).distance_to(Vector2(at.x, -at.y))
	var big := clampf(space * 0.55, 48.0, _rng.randf_range(150, 250))
	# Annyival hátrébb áll, hogy Lamby előtte ússzon el, ne rajta keresztül.
	var depth := -30.0 - big * 0.2
	var bunch := 0 if _gems.is_empty() else int(_gems[-1].bunch) + 1
	_crystal(at + Vector3(0, 0, depth) - out * big * 0.12, (out + side * _rng.randf_range(-0.22, 0.22)).normalized(), big, big * _rng.randf_range(0.14, 0.175), tone, bunch)
	for k in _rng.randi_range(4, 6):
		var a := lerpf(-1.0, 1.0, _rng.randf())
		var small := big * _rng.randf_range(0.2, 0.56) * (1.0 - 0.3 * absf(a))
		var root := at + side * a * big * 0.44 + Vector3(0, 0, depth + _rng.randf_range(-16, 26)) - out * small * 0.14
		_crystal(root, (out + side * (a * 0.95 + _rng.randf_range(-0.2, 0.2)) + Vector3(0, 0, _rng.randf_range(-0.1, 0.35))).normalized(), small, small * _rng.randf_range(0.12, 0.19), tone.lerp(Color.WHITE, 0.12 * _rng.randf()).darkened(0.25 * _rng.randf()), bunch)


# Kövek a legutóbbi csokor nagy kristályának tövénél: így a sziklából nő ki, nem levágottan áll rajta.
func _collar(ink: SolidMesh, out: Vector3, side: Vector3) -> void:
	var last: int = _gems[-1].bunch
	var heart: Dictionary = _gems.filter(func(one: Dictionary) -> bool: return one.bunch == last)[0]
	var dice := RandomNumberGenerator.new()
	dice.seed = 90 + last
	var fat: float = heart.fat
	for k in 7:
		var a := lerpf(-1.0, 1.0, k / 6.0) + dice.randf_range(-0.1, 0.1)
		var from: Vector3 = heart.root + side * a * fat * 1.9
		# A szikla valódi felszínén ül, a kristály előtt.
		var foot := shape.reach(Vector2(from.x, -from.y) + Vector2(out.x, -out.y) * fat * 1.6, -Vector2(out.x, -out.y).normalized(), fat * 5.0)
		var size := fat * dice.randf_range(0.42, 0.78) * (1.15 - 0.45 * absf(a))
		var at := Vector3(foot.x, -foot.y, float(heart.root.z) + fat * (1.75 - 0.9 * absf(a)))
		ink.rock(at, Vector3(size * 1.25, size, size), _lit(STONE.darkened(dice.randf() * 0.15), at + out * size), dice, 7, 3)


# Hatszögletű kristály ferdén csiszolt heggyel. A képét a crystal.gdshader sugárkövetéssel számolja, ezért a pontos alakja
# egy kis táblázatba (_table) is bekerül; a háló csak azt jelöli ki, hol kell számolni. A bunch az egész csokor sorszáma.
func _crystal(root: Vector3, way: Vector3, tall: float, fat: float, tone: Color, bunch: int) -> void:
	var x := way.cross(Vector3.BACK).normalized().rotated(way, _rng.randf() * TAU)
	var y := way.cross(x)
	var lean := _rng.randf_range(-0.35, 0.35)
	var shoulder := tall * _rng.randf_range(0.68, 0.8)
	var tip := root + way * tall + x * fat * lean
	_gems.append({"root": root, "fat": fat, "way": way, "tall": tall / fat, "x": x, "shoulder": shoulder / fat, "tone": tone, "lean": lean, "bunch": bunch})
	var which := float(_gems.size() - 1)
	for k in 6:
		var a := TAU * k / 6.0
		var b := TAU * (k + 1) / 6.0
		var from := (x * cos(a) + y * sin(a)) * fat
		var to := (x * cos(b) + y * sin(b)) * fat
		var high_a := root + way * shoulder + from
		var high_b := root + way * shoulder + to
		_facet([root + from, root + to, high_b], from + to, which)
		_facet([root + from, high_b, high_a], from + to, which)
		_facet([high_a, high_b, tip], from + to, which)


# Egy lap a kristályok közös hálójába.
func _facet(at: Array[Vector3], out: Vector3, which: float) -> void:
	# A Godot az óramutató járása szerinti lapokat rajzolja ki.
	if (at[1] - at[0]).cross(at[2] - at[0]).dot(out) > 0.0:
		at.reverse()
	for one in at:
		_shards.append(one)
		_owners.append(Vector2(which, 0))


# Az összes kristály egyetlen hálóként. A táblázat soronként egy kristály, négy képponttal: tő és vastagság; tengely és
# magasság; oldalirány és a váll magassága; szín és a hegy ferdesége; ötödikként a csokra (első, darab) és a fénye helye.
func _set_shards() -> void:
	var table := Image.create_empty(6, _gems.size(), false, Image.FORMAT_RGBAF)
	for i in _gems.size():
		var one: Dictionary = _gems[i]
		var first := i
		while first > 0 and _gems[first - 1].bunch == one.bunch:
			first -= 1
		var last := i
		while last < _gems.size() - 1 and _gems[last + 1].bunch == one.bunch:
			last += 1
		var heart: Dictionary = _gems[first]
		var row: Array[Color] = [Color(one.root.x, one.root.y, one.root.z, one.fat), Color(one.way.x, one.way.y, one.way.z, one.tall),
				Color(one.x.x, one.x.y, one.x.z, one.shoulder), Color(one.tone, one.lean),
				Color(first, last - first + 1, float(heart.tall) * float(heart.fat), 0), Color(heart.way.x, heart.way.y, heart.way.z, 0)]
		for k in row.size():
			table.set_pixel(k, i, row[k])
	var arrays := []
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX] = _shards
	arrays[Mesh.ARRAY_TEX_UV] = _owners
	var node := MeshInstance3D.new()
	var mesh := ArrayMesh.new()
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
	node.mesh = mesh
	var look := ShaderMaterial.new()
	look.shader = preload("res://shaders/crystal.gdshader")
	look.set_shader_parameter("earth", EARTH)
	look.set_shader_parameter("table", ImageTexture.create_from_image(table))
	node.material_override = look
	node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_scene.add_child(node)
	_gems.clear()
	_shards.clear()
	_owners.clear()


static func _glow(tone: Color) -> Color:
	return Color(tone.r, tone.g, tone.b, 0.0)


# Cseppkövek: fürtökben függő, sima oldalú csapok, alattuk zömök párjuk; a teremben padlótól mennyezetig érő oszlopok.
func _dripstone(ink: SolidMesh) -> void:
	var far := SolidMesh.new()
	for wall in _walls:
		var up: float = wall.out.y
		if absf(up) < 0.7 or _rng.randf() > 0.2:
			continue
		var open := shape.at(wall.at + wall.out * 60.0)
		var hangs := up > 0.0
		var big := smoothstep(50.0, 220.0, open)
		for k in _rng.randi_range(1, 3 if big < 0.3 else 5):
			var long := _rng.randf_range(18, 52) * (1.0 + 2.8 * big * _rng.randf()) * (1.0 if hangs else 0.55)
			var z := _rng.randf_range(-90, -34) if open > 40.0 else _rng.randf_range(-60, -36)
			_drip(ink, Vector3(wall.at.x + _rng.randf_range(-15, 15), -wall.at.y + signf(up) * 26.0, z), -signf(up) * long, long * _rng.randf_range(0.1, 0.17))
	# Sötét cseppkövek egészen elöl: keretet adnak a képnek, de az utat nem takarják.
	for i in 10:
		var wall := _walls[_rng.randi() % _walls.size()]
		if wall.out.y < 0.8 or in_hall(wall.at) or shape.at(wall.at + wall.out * 90.0) < 80.0:
			continue
		# A töve jóval a sziklában van, hogy oldalról nézve se váljon el tőle.
		var long := 60.0 + _rng.randf_range(24, 70) * (1.0 if wall.out.y > 0.0 else 0.5)
		var at := Vector3(wall.at.x, -wall.at.y + signf(wall.out.y) * 70.0, 80)
		ink.tube(PackedVector3Array([at, at + Vector3(2, -signf(wall.out.y) * long * 0.5, 0), at + Vector3(0, -signf(wall.out.y) * long, 0)]), PackedFloat32Array([long * 0.13, long * 0.08, 0.6]), Color(0.03, 0.036, 0.055), Color(0.05, 0.07, 0.1), 7)
	for x: float in [1600.0, 3240.0]:
		var top := shape.reach(Vector2(x, 1305), Vector2.UP)
		var foot := shape.reach(Vector2(x, 1305), Vector2.DOWN)
		var line := PackedVector3Array()
		var fat := PackedFloat32Array()
		var thick := _rng.randf_range(36, 52)
		for k in 27:
			var t := k / 26.0
			var waist := 0.42 + 1.5 * pow(absf(t - 0.54) * 2.0, 2.6) + 0.13 * sin(t * 21.0 + x)
			line.append(Vector3(x + sin(t * 5.0 + x) * 11.0, lerpf(-top.y - 34.0, -foot.y + 58.0, t), -216.0))
			fat.append(thick * waist * (1.0 + 0.16 * (k % 2)))
		far.stuff = SolidMesh.Stuff.CRAG
		# Gyűrűnként és oldalanként más fényt kap, hogy gömbölyűnek és nyirkosnak látsszon.
		var rings: Array[Array] = []
		for k in line.size():
			var ring: Array = []
			for q in 15:
				var a := TAU * q / 14.0
				var out := Vector3(cos(a), 0, sin(a))
				var ridge := 1.0 + 0.1 * sin(a * 5.0 + k * 0.35) + 0.05 * sin(a * 11.0)
				var at := line[k] + out * fat[k] * ridge
				var face := 0.34 + 0.62 * maxf(0.0, out.z) * (0.8 + 0.4 * ridge - 0.4) + 0.2 * absf(out.x) * maxf(0.0, out.z)
				ring.append([at, _lit(STONE.lightened(0.12 * (k % 2)), at, face)])
			rings.append(ring)
		for k in rings.size() - 1:
			for q in 14:
				var a: Array = rings[k][q]
				var b: Array = rings[k][q + 1]
				var c: Array = rings[k + 1][q + 1]
				var d: Array = rings[k + 1][q]
				far.face(a[0], b[0], c[0], d[0], (a[0] + b[0]) * 0.5 - line[k], a[1], c[1])
		far.stuff = SolidMesh.Stuff.SMOOTH
	put(far, false, false, _deep_look)
	# Törmelék és kövek a terem alján.
	for i in 58:
		var x := _rng.randf_range(1400, 3830) if i % 4 else _rng.randf_range(5690, 6000)
		if shape.at(Vector2(x, 1508)) < 0.0:
			continue
		var foot := shape.reach(Vector2(x, 1508), Vector2.DOWN)
		var s := _rng.randf_range(7, 24) if i % 3 else _rng.randf_range(30, 72)
		var at := Vector3(x, -foot.y + s * 0.42, _rng.randf_range(-200, -64) if s > 28.0 else _rng.randf_range(-150, 30))
		# Meredek lejtőn vagy egy szikla csúcsán félig a levegőben lógna: ott kimarad (a véletlen sora ettől nem csúszik el).
		var lower := maxf(shape.reach(Vector2(x - s * 0.6, 1508), Vector2.DOWN).y, shape.reach(Vector2(x + s * 0.6, 1508), Vector2.DOWN).y)
		# A csontvázon se feküdjön át kő.
		var begun := ink.points()
		ForestThings.boulder(ink if lower - foot.y < s * 0.55 and absf(x - 5800.0) > 80.0 else SolidMesh.new(), _rng, at, Vector3(s * 1.4, s, s * 1.1), STONE.darkened(_rng.randf() * 0.2), Color(0.36, 0.5, 0.42), 8, _rng.randf_range(0.1, 0.5))
		# A fényt utólag kapja: a tömb a lapjait világosítja, és a sötét színből kirívó, fehér foltok lennének.
		for n in range(begun, ink.points()):
			ink._colors[n] = _lit(ink._colors[n], ink._points[n])


# Egy cseppkő: gyűrűs, a tövénél kiszélesedő csap, a végén csillanó vízcseppel.
func _drip(ink: SolidMesh, at: Vector3, long: float, fat: float) -> void:
	var line := PackedVector3Array()
	var thick := PackedFloat32Array()
	var lean := Vector3(_rng.randf_range(-0.07, 0.07), 0, 0)
	for i in 6:
		var t := i / 5.0
		line.append(at + (Vector3.UP + lean) * long * t)
		thick.append(fat * (0.34 + 1.05 * pow(1.0 - t, 2.4) + 0.05 * (i % 2)) * (1.0 - 0.72 * t) + 0.5)
	_spike(ink, line, thick, _lit(STONE.darkened(0.1), at), _lit(STONE.lightened(0.34), line[5]), [0, 1, 2, 5] if fat < 4.5 else [0, 1, 2, 3, 5], 5 if fat < 4.5 else 7)


# Hegyes cső a megadott gyűrűkkel: a töve a sziklában van, ezért nincs fedele, a vége pedig egyetlen pont.
func _spike(ink: SolidMesh, line: PackedVector3Array, thick: PackedFloat32Array, from: Color, to: Color, rings: Array, sides: int) -> void:
	var last: int = rings[-1]
	for n in rings.size() - 1:
		var i: int = rings[n]
		var j: int = rings[n + 1]
		var low := from.lerp(to, float(i) / last)
		var high := from.lerp(to, float(j) / last)
		for k in sides:
			var a := Vector3(cos(TAU * k / sides), 0, sin(TAU * k / sides))
			var b := Vector3(cos(TAU * (k + 1) / sides), 0, sin(TAU * (k + 1) / sides))
			if j < last:
				ink.face(line[i] + a * thick[i], line[i] + b * thick[i], line[j] + b * thick[j], line[j] + a * thick[j], a + b, low, high)
			elif line[last].y > line[0].y:
				ink.tri(line[i] + b * thick[i], line[i] + a * thick[i], line[j], low, low, high)
			else:
				ink.tri(line[i] + a * thick[i], line[i] + b * thick[i], line[j], low, low, high)
	ink.done()


# Csontok: ahány hal, annyiféle; emberek maradványai, a falban pedig egy ősi ragadozó hüllő és csigakövek.
func _bones(ink: SolidMesh) -> void:
	var bones := CaveBones.new(ink, _rng, func(color: Color, at: Vector3) -> Color: return _lit(color, at, 1.12))
	#               x, nagyítás, fajta, dőlés, irány
	for one: Array in [[3600, 0.8, 0, 0.08, 1], [3080, 1.9, 3, -0.1, -1], [2590, 1.25, 1, 0.5, 1], [2380, 2.6, 4, -0.06, 1], [1880, 0.9, 1, -0.4, -1],
			[1590, 1.4, 2, 0.12, -1], [5880, 0.9, 5, 0.1, 1], [900, 1.1, 1, 0.2, -1]]:
		var from := Vector2(one[0], 1700 if one[0] < 4000 and one[0] > 1360 else 1640)
		if shape.at(from) < 0.0:
			continue
		var foot := shape.reach(from, Vector2.DOWN)
		var slope := (shape.reach(from + Vector2(30, 0), Vector2.DOWN).y - shape.reach(from - Vector2(30, 0), Vector2.DOWN).y) / 60.0
		var turn := Basis(Vector3.BACK, -atan(slope) + float(one[3]) * 0.5) * Basis(Vector3.UP, 0.0 if one[4] > 0 else PI) * Basis(Vector3.UP, _rng.randf_range(-0.4, 0.4)) * Basis(Vector3.RIGHT, _rng.randf_range(-0.5, 0.3))
		bones.fish(Vector3(one[0], -foot.y + 7.0 + 5.0 * float(one[1]), _rng.randf_range(-72, 6)), one[1], one[2], turn)
	# Emberek: egy a falnak dőlve ül, a többiből csak szétszórt csontok maradtak.
	for one: Array in [[1530, true, 1], [3340, false, 1], [5838, false, 1], [690, true, 1]]:
		var from := Vector2(one[0], 1700 if one[0] > 1360 and one[0] < 4000 else 1655)
		if shape.at(from) < 0.0:
			continue
		var foot := shape.reach(from, Vector2.DOWN)
		bones.human(Vector3(one[0], -foot.y + 1.0, -58.0), Basis(Vector3.UP, -0.35 if one[2] > 0 else PI + 0.5), one[1])
	for x: float in [2760, 960]:
		var from := Vector2(x, 1668)
		if shape.at(from) > 0.0:
			bones.human_skull(Vector3(x, -shape.reach(from, Vector2.DOWN).y + 8.0, _rng.randf_range(-40, 20)), Basis(Vector3.UP, _rng.randf_range(-0.8, 0.8)) * Basis(Vector3.BACK, _rng.randf_range(-0.6, 0.6)), 0.95, false)
	# Ami a falban van, annak nincs körvonala: így a háttér része marad.
	var wall_ink := SolidMesh.new()
	var stony := CaveBones.new(wall_ink, _rng, func(color: Color, at: Vector3) -> Color: return _lit(color.lerp(STONE, 0.5), at, 0.62))
	for one: Array in [[6460, 480, 30], [5720, 1450, 46], [3600, 930, 58], [1710, 1390, 40]]:
		var p := Vector2(one[0], one[1])
		if shape.at(p) > 6.0:
			stony.ammonite(Vector3(p.x, -p.y, _wall_z(p) - one[2] * 0.05), one[2])
	put(wall_ink, false, false, _deep_look)


# A hátfal kirajzolt felszíne egy ponton: ugyanazok a háromszögek, mint a _rock() hálójában, így ami ráfekszik, nem lebeg.
func _wall_z(p: Vector2) -> float:
	const C := CaveShape.CELL
	var cell := (p / C).floor()
	var f := p / C - cell
	var z := func(x: float, y: float) -> float: return _depth((cell + Vector2(x, y)) * C)
	var a: float = z.call(0, 0)
	var b: float = z.call(1, 0)
	var c: float = z.call(1, 1)
	var d: float = z.call(0, 1)
	# Az átló ugyanarra fut, mint amit a _flattest() választ.
	if absf(b - d) < absf(a - c) - 0.01:
		if f.x + f.y <= 1.0:
			return a + (b - a) * f.x + (d - a) * f.y
		return c + (d - c) * (1.0 - f.x) + (b - c) * (1.0 - f.y)
	if f.x >= f.y:
		return a + (b - a) * f.x + (c - b) * f.y
	return a + (d - a) * f.y + (c - d) * f.x


# Az ősi hüllő maradványa: a dombormű minden pontja a hátfalra simul, a kőzet része a fal színét kapja.
func _fossil(at: Vector2) -> void:
	var arrays := FOSSIL.surface_get_arrays(0)
	var points: PackedVector3Array = arrays[Mesh.ARRAY_VERTEX]
	var tones: PackedColorArray = arrays[Mesh.ARRAY_COLOR]
	var hollow: PackedVector2Array = arrays[Mesh.ARRAY_TEX_UV]
	var stuff := PackedVector2Array()
	stuff.resize(points.size())
	var buried := PackedByteArray()
	buried.resize(points.size())
	for i in points.size():
		var p := points[i]
		var flat := at + Vector2(p.x, -p.y)
		var wall := _wall_z(flat)
		var rise := p.z
		# A széle a fal alá bukik, hogy ne legyen pereme.
		if shape.at(flat) < 26.0:
			rise = minf(rise, -9.0)
		points[i] = Vector3(flat.x, -flat.y, wall + rise)
		var tone := tones[i]
		var stone := _wall_tone(flat, wall)
		var light := light_at(points[i]) + Color(0.05, 0.055, 0.06)
		var bone := Color(tone.r * light.r, tone.g * light.g, tone.b * light.b) * 1.02
		var shade := lerpf(1.0, hollow[i].x, 0.75)
		tones[i] = Color((stone * shade).lerp(bone, tone.a * 0.92), 1.0)
		stuff[i] = Vector2(0.0, float(SolidMesh.Stuff.CRAG))
		buried[i] = int(rise < -2.0)
	# Ami a falban marad, vagy sosem fordul a kamera felé, az kimarad.
	var order: PackedInt32Array = arrays[Mesh.ARRAY_INDEX]
	var seen := PackedInt32Array()
	for i in range(0, order.size(), 3):
		var a := points[order[i]]
		var out := (points[order[i + 2]] - a).cross(points[order[i + 1]] - a).normalized()
		if buried[order[i]] + buried[order[i + 1]] + buried[order[i + 2]] < 3 and out.z + absf(out.x) + absf(out.y) * 0.6 > 0.0:
			seen.append_array(order.slice(i, i + 3))
	arrays[Mesh.ARRAY_INDEX] = seen
	arrays[Mesh.ARRAY_VERTEX] = points
	arrays[Mesh.ARRAY_COLOR] = tones
	arrays[Mesh.ARRAY_TEX_UV] = stuff
	var mesh := ArrayMesh.new()
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
	var node := MeshInstance3D.new()
	node.mesh = mesh
	node.material_override = _deep_look
	node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_scene.add_child(node)


# Hínárosok: leveles óriásmoszat, fodros szalagok és vörösmoszat vegyesen, egy részük Lamby előtt; és a falak apró hajtásai.
func _weeds() -> void:
	var kinds: Array[SolidMesh] = [CavePlants.kelp(_rng), CavePlants.kelp(_rng), CavePlants.ribbon(_rng), CavePlants.ribbon(_rng), CavePlants.feather(_rng)]
	var places: Array[Array] = [[], [], [], [], []]
	var tints: Array[PackedColorArray] = [PackedColorArray(), PackedColorArray(), PackedColorArray(), PackedColorArray(), PackedColorArray()]
	for one: Vector3 in thickets:
		for i in int(one.y * 0.34):
			var x := one.x + _rng.randfn(0.0, one.y * 0.52)
			if absf(x - one.x) > one.y * 1.2:
				continue
			var foot := shape.reach(Vector2(x, 1450), Vector2.DOWN)
			var kind := _rng.randi_range(0, 1) if i % 5 < 2 else (_rng.randi_range(2, 3) if i % 5 < 4 else 4)
			var front := i % 4 == 0
			var z := _rng.randf_range(44, 66) if front else _rng.randf_range(-170, -34)
			var tall := one.z / (300.0 if kind < 2 else 215.0 if kind < 4 else 150.0) * _rng.randf_range(0.66, 1.05) * (1.0 - 0.35 * smoothstep(0.6, 1.2, absf(x - one.x) / one.y))
			var at := Vector3(x, -foot.y - 5.0, z)
			var light := light_at(at + Vector3(0, one.z * 0.4, 0))
			places[kind].append(Transform3D(Basis(Vector3.UP, _rng.randf_range(-0.9, 0.9) + (PI if kind < 2 and not front else 0.0)).scaled(Vector3(tall, tall, tall)), at))
			# (A levelek egyoldalasak: a moszaté a túloldaláról látszik, azért van megfordítva. Elöl kopasz
			# marad, hogy ne takarja el Lambyt.) Az elülsők sötétek; a fényesek se világítsanak ki a barlangból.
			var bright := maxf(light.r, maxf(light.g, light.b))
			var dim := (0.34 if front else 0.86) * minf(1.0, 0.72 / bright) * lerpf(1.0, 1.5, smoothstep(0.5, 0.2, bright))
			tints[kind].append(Color(light.lerp(Color(bright, bright, bright), 0.45) * dim, 1.0))
	for kind in kinds.size():
		var spots: Array[Transform3D] = []
		spots.assign(places[kind])
		scatter(kinds[kind], spots, tints[kind], false, false, _look)
	# Hajtások, elszórtan mindenhol.
	var shoots: Array[Transform3D] = []
	var tones := PackedColorArray()
	for wall in _walls:
		if _rng.randf() > 0.06:
			continue
		var out := Vector3(wall.out.x, -wall.out.y, 0.0).normalized()
		var at := Vector3(wall.at.x, -wall.at.y, _rng.randf_range(-44, 56)) - out * 2.0
		var side := out.cross(Vector3.BACK)
		shoots.append(Transform3D(Basis(side, out, side.cross(out)).scaled(Vector3.ONE * _rng.randf_range(0.6, 1.25)), at))
		var light := light_at(at)
		tones.append(Color(light.r * 1.3, light.g * 1.3, light.b * 1.3, 1.0))
	scatter(CavePlants.sprout(_rng), shoots, tones, false, false, _look)


# Ami a faluból lelátszik: a házak cölöpei és gyökerek a terem fölött, a végén a kút kővel kirakott aknája a ráccsal.
func _village() -> void:
	var ink := SolidMesh.new()
	var wood := Color(0.5, 0.39, 0.3)
	for x: float in [1700, 1800, 2230, 2320, 3480, 3570]:
		var top := shape.reach(Vector2(x, 1305), Vector2.UP)
		if shape.at(Vector2(x, 1305)) < 0.0:
			continue
		var long := _rng.randf_range(70, 190)
		var at := Vector3(x, -top.y + 20.0, _rng.randf_range(-130, -60))
		var tip := at + Vector3(_rng.randf_range(-9, 9), -long, 0)
		ink.stuff = SolidMesh.Stuff.SMOOTH
		ink.tube(PackedVector3Array([at, at.lerp(tip, 0.55), at.lerp(tip, 0.86), tip]), PackedFloat32Array([13, 12, 10, 1.5]), _lit(wood, at), _lit(wood.darkened(0.2), tip), 9)
		ink.tube(PackedVector3Array([at.lerp(tip, 0.3), at.lerp(tip, 0.37)]), PackedFloat32Array([14.2, 14.2]), _lit(Color(0.42, 0.36, 0.34), at), _lit(Color(0.42, 0.36, 0.34), at), 9)
	# Gyökerek.
	for i in 26:
		var x := _rng.randf_range(1520, 3710)
		# A lógó sziklán nincs mibe kapaszkodniuk.
		if absf(x - 3060.0) < 170.0 or shape.at(Vector2(x, 1305)) < 0.0:
			continue
		var top := shape.reach(Vector2(x, 1305), Vector2.UP)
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
	# Ahonnan egy kő kiesett, ott az alatta lévőknek sincs mibe kapaszkodniuk: így nem lebeg egy sem.
	var fallen := PackedByteArray()
	fallen.resize(18)
	while y < 1560.0:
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
			var half := 2 * k + row % 2
			if y > 1370.0 and _rng.randf() < (y - 1370.0) / 200.0:
				fallen[half] = 1
				fallen[mini(half + 1, 17)] = 1
			if fallen[half] + fallen[mini(half + 1, 17)] > (1 if row % 2 else 0):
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
	var rope := _lit(Color(0.8, 0.7, 0.5), Vector3(WELL, -700, 0))
	ink.tube(PackedVector3Array([Vector3(WELL + 8, -20, -20), Vector3(WELL + 6, -728, -20)]), PackedFloat32Array([1.5, 1.5]), rope, rope, 5)
	_bucket(ink, Vector3(WELL + 6, -760, -20), 0.0)
	var foot := shape.reach(Vector2(788, 1660), Vector2.DOWN)
	_bucket(ink, Vector3(788, -foot.y + 13.0, -36), 1.25)
	put(ink, true, false)
	_own_look()


# Apró kavicsok és csigaházak a járatok és a terem alján. Saját véletlennel, hogy semmi más ne mozduljon el.
func _floor_bits() -> void:
	var dice := RandomNumberGenerator.new()
	dice.seed = 64
	var pebbles := SolidMesh.new()
	pebbles.smooth = true
	for one: Vector4 in [Vector4(0, 0, 0, 9), Vector4(9, 0, 5, 5.5), Vector4(-8, 0, 3, 4.5)]:
		pebbles.rock(Vector3(one.x, -one.w * 0.3, one.z), Vector3(one.w * 1.3, one.w * 0.85, one.w), STONE.lightened(0.25), dice, 6, 2)
	# Csavart csigaház: egyre szűkülő menetek, a szája elöl.
	var shell := SolidMesh.new()
	shell.smooth = true
	var line := PackedVector3Array()
	var fat := PackedFloat32Array()
	for i in 9:
		var left := 1.0 - i / 8.5
		line.append(Vector3(i * 0.95 - 3.0 + cos(i * 1.7) * 2.2 * left, 2.6 + sin(i * 1.7) * 2.2 * left, 0.6 * cos(i * 1.7 + 1.5)))
		fat.append(2.6 * left + 0.2)
	shell.tube(line, fat, Color(0.86, 0.76, 0.62), Color(0.6, 0.45, 0.4), 5)
	var spots: Array = [[] as Array[Transform3D], [] as Array[Transform3D]]
	var tones: Array[PackedColorArray] = [PackedColorArray(), PackedColorArray()]
	for wall in _walls:
		if wall.out.y > -0.8 or dice.randf() > 0.3 or (wall.at.x < 780.0 and wall.at.y < 1400.0):
			continue
		var which := int(dice.randf() < 0.3)
		var at := Vector3(wall.at.x, -wall.at.y, dice.randf_range(-40, 52))
		var size := dice.randf_range(0.6, 1.25)
		var turn := Basis(Vector3.BACK, -atan2(wall.out.x, -wall.out.y)) * Basis(Vector3.UP, dice.randf_range(-0.7, 0.7))
		spots[which].append(Transform3D(turn.scaled(Vector3.ONE * size), at))
		tones[which].append(_lit(Color(1.25, 1.25, 1.25), at))
	scatter(pebbles, spots[0], tones[0], false, false, _look)
	scatter(shell, spots[1], tones[1], false, false, _look)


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
	for one: Array in [[DeepFrog.Kind.CLAW, 3330, 1460, DeepFrog.Breed.TOAD, 1.08], [DeepFrog.Kind.SPEAR, 2800, 1640, DeepFrog.Breed.EEL, 1.04], [DeepFrog.Kind.CLAW, 2290, 1000, DeepFrog.Breed.CLAWED, 0.97], [DeepFrog.Kind.SPEAR, 1740, 1390, DeepFrog.Breed.QUIVERED, 0.93]]:
		var frog := DeepFrog.new()
		frog.room = self
		add_child(frog)
		frog.den = hall_span
		frog.variant = one[3]
		frog.size = one[4]
		frog.settle(one[0], Vector2(one[1], one[2]), number)
		frogs.append(frog)
		number += 1
	var loner := DeepFrog.new()
	loner.room = self
	add_child(loner)
	loner.den = LONER[2]
	loner.variant = LONER[3]
	loner.size = LONER[4]
	loner.settle(LONER[0], LONER[1], number)
	loners.append(loner)


# A rejtőző hínár és a slime-os virágok. Helyőrző helyek.
func _lurkers() -> void:
	for x: float in pod_spots:
		var pod := BurstPod.new()
		pod.room = self
		add_child(pod)
		pod.settle(shape.reach(Vector2(x, pod_spots[x]), Vector2.DOWN), pods.size())
		pods.append(pod)
	if calm:
		return
	var number := 0
	for x: float in weed_spots:
		var weed := SnareWeed.new()
		weed.room = self
		add_child(weed)
		weed.settle(shape.reach(Vector2(x, weed_spots[x]), Vector2.DOWN), number)
		lurkers.append(weed)
		number += 1
	var garden := SlimePlant.new()
	for x: float in bloom_spots:
		var bloom := SlimeBloom.new()
		bloom.room = self
		add_child(bloom)
		var feet: Array[Vector2] = []
		for off: float in [-88.0, 88.0]:
			var foot := shape.reach(Vector2(x + off, bloom_spots[x]), Vector2.DOWN)
			garden.add(Vector3(foot.x, -foot.y + 5.0, 82.0), SlimeBloom.lean(shape, foot), _plant_light)
			feet.append(foot)
		bloom.settle(feet, number)
		lurkers.append(bloom)
		number += 1
	var plants := MeshInstance3D.new()
	plants.mesh = garden.mesh()
	var look := ShaderMaterial.new()
	look.shader = SlimePlant.LOOK
	plants.material_override = look
	plants.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_scene.add_child(plants)


# Ugyanaz a tompított fény, mint a hínárosoké; csak annyival több, hogy a sötétben is kivehető legyen az alakja.
func _plant_light(at: Vector3) -> Color:
	var light := light_at(at + Vector3(0, 30, 0))
	var bright := maxf(light.r, maxf(light.g, light.b))
	return light.lerp(Color(bright, bright, bright), 0.45) * minf(1.0, 0.80 / bright) * lerpf(1.45, 2.2, smoothstep(0.5, 0.2, bright))


## Fölrobbant itt egy gubó; az óriási teremben ezt a főnök is megérzi.
func blasted(_at: Vector2) -> void:
	pass


## Egy csík víz, amit valami magába szív.
func sip(from: Vector2, to: Vector2, power: float) -> void:
	var way := to - from
	_puffs.append({"at": from, "speed": way.normalized() * 620.0 * power, "size": randf_range(2.5, 7.0), "age": 0.0, "last": minf(1.1, way.length() / 620.0), "bubble": randi() % 3 != 0, "sip": true})


## Egy levágott levéldarab, ami lassan lesüllyed.
func shred(at: Vector2) -> void:
	_puffs.append({"at": at, "speed": Vector2(randf_range(-120, 120), randf_range(-110, 50)), "size": randf_range(5, 11), "age": 0.0, "last": randf_range(0.9, 1.9), "bubble": false, "leaf": randf() * TAU})


func _notification(what: int) -> void:
	# Visszatérve mindenki újra a helyén van, és a szétszórt lándzsák is eltűnnek.
	if what == NOTIFICATION_ENTER_TREE and _made:
		for spear in _spears():
			spear.queue_free()
		for shoal in shoals:
			shoal.begin()
		for frog: DeepFrog in frogs + loners:
			frog.begin()
		for one in lurkers:
			one.begin()
		for pod in pods:
			pod.begin()


# A továbbvezető járat szája kőomlással van eltorlaszolva.
func _blockage() -> void:
	rubble = CaveRubble.new()
	rubble.room = self
	rubble.position = Vector2(1250, 1016)
	rubble.way = Vector2(-0.776, -0.63)
	add_child(rubble)
	rubble.build(_look, _inked.next_pass, 74.0, func(color: Color, at: Vector3) -> Color: return _lit(color, at, 1.1))


func _fish() -> void:
	for i in 2:
		var shoal := FishShoal.new()
		_scene.add_child(shoal)
		shoal.build(self, _look, 31 + i)
		shoal.begin()
		shoals.append(shoal)


## Egy véletlen szabad hely valahol a barlangban, többnyire a teremben.
func free_spot(rng: RandomNumberGenerator) -> Vector2:
	for i in 30:
		var p := Vector2(rng.randf_range(1450, 3800), rng.randf_range(810, 1880)) if rng.randf() < 0.8 else Vector2(rng.randf_range(5580, 6160), rng.randf_range(1420, 1680))
		if shape.at(p) > 60.0:
			return p
	return Vector2(2610, 1305)


## Robbanás a vízben: a vízfal mindent kifelé tol, ami a peremén van. A pace a perem sebessége (visszaroppanáskor negatív).
func blow(at: Vector2, wide: float, pace: float) -> void:
	for frog: DeepFrog in frogs + loners:
		frog.shove(at, wide, pace)
	for spear in _spears():
		var gap := spear.position - at
		if gap.length() < wide + 40.0 and pace > 0.0:
			spear.resting = false
			spear.speed += gap.normalized() * pace * 0.08


# Ha mind legyőzve hever, megszakad a mennyezet, és lezuhan egy láda; onnantól nem térnek vissza, amíg Lamby el nem hagyja a barlangot.
func check_cleared() -> void:
	if chest != null or _drop_time >= 0.0 or frogs.is_empty() or frogs.any(func(frog: DeepFrog) -> bool: return not frog.is_over()):
		return
	var here := player()
	var x := clampf(here.global_position.x + 120.0 if here != null else 2610.0, 1710.0, 3450.0)
	while shape.at(Vector2(x, 1305)) < 90.0 or murk(Vector2(x, shape.reach(Vector2(x, 1305), Vector2.DOWN).y - 40.0)) > 0.02 or finds.any(func(one: Dictionary) -> bool: return Vector2(x, shape.reach(Vector2(x, 1305), Vector2.DOWN).y - 30.0).distance_to(one.at) < 95.0):
		# Körbejár a teremben: oda-vissza lépkedve egy rossz hely fölött örökké ott ragadna.
		x = x + 20.0 if x < 3450.0 else 1710.0
	_drop_from = shape.reach(Vector2(x, 1305), Vector2.UP)
	_drop_foot = shape.reach(Vector2(x, 1305), Vector2.DOWN)
	_drop_time = 0.0
	_landed_at = -1.0
	_cracks.clear()
	for k in 7:
		var way := Vector2.from_angle(lerpf(-0.25, PI + 0.25, k / 6.0))
		var line := PackedVector2Array([_drop_from + Vector2(0, -6)])
		for n in 6:
			line.append(line[-1] + way.rotated(randf_range(-0.7, 0.7)) * randf_range(9, 21))
		_cracks.append(line)


# Az átvezető: kivár, amíg az utolsó béka lesüllyed; a kamera fölnéz, a mennyezet megrepedezik és morajlik, beszakad,
# a láda lezuhan, a kamera követi, aztán visszatér Lambyhez.
func _stage_drop(delta: float) -> void:
	# Biztosíték: ha az utolsó béka eltűnésekor valamiért elmaradt, itt akkor is elindul.
	if _drop_time < 0.0 and chest == null and Engine.get_physics_frames() % 60 == 0:
		check_cleared()
	if _drop_time < 0.0:
		return
	var before := _drop_time
	_drop_time += delta
	var t := _drop_time - 1.5
	if t < 0.0:
		return
	if before - 1.5 < 0.0:
		_shot = player().global_position if player() != null else _drop_from
	var goal := _drop_from + Vector2(0, 120)
	if t < 2.2:
		# Egyre erősebb morajlás, közben por és kavics pereg.
		var worse := smoothstep(0.7, 2.2, t)
		if worse > 0.0 and Engine.get_physics_frames() % 7 == 0:
			jolt.emit(1.0 + 5.0 * worse)
			_puffs.append({"at": _drop_from + Vector2(randf_range(-70, 70), 4), "speed": Vector2(randf_range(-12, 12), randf_range(30, 90)), "size": randf_range(2.0, 3.0 + 5.0 * worse), "age": 0.0, "last": randf_range(0.9, 1.6), "bubble": false, "stone": true})
			if randf() < 0.5:
				puff(_drop_from + Vector2(randf_range(-50, 50), 10), 1)
	elif chest == null:
		jolt.emit(12.0)
		puff(_drop_from + Vector2(0, 20), 30)
		slam(_drop_from + Vector2(0, 30), 9.0)
		chest = CaveChest.new()
		_scene.add_child(chest)
		chest.build(self, _drop_from + Vector2(0, -20), -_drop_foot.y, _look, _inked.next_pass, _sample_cap)
		finds.append({"at": _drop_foot - Vector2(0, 34), "high": Vector3(_drop_foot.x, -_drop_foot.y + 104.0, 0), "reach": 92.0, "first": true, "words": "KINYITOM",
			"ready": func() -> bool: return _drop_time < 0.0 and chest.landed and not chest.opened, "use": func(who: PlayerController) -> int: return chest.open(who)})
	if chest != null:
		goal = Vector2(_drop_foot.x, minf(-chest.position.y - 40.0, _drop_foot.y - 110.0))
		if chest.landed and _landed_at < 0.0:
			_landed_at = t
	_shot = _shot.lerp(goal, 1.0 - exp(-(3.2 if chest == null else 9.0) * delta))
	if _landed_at >= 0.0 and t > _landed_at + 1.5:
		_drop_time = -1.0
		scene.emit({})
		return
	scene.emit({"at": _shot, "close": 1.0 + 0.35 * smoothstep(0.0, 1.4, t) + (0.25 * smoothstep(_landed_at, _landed_at + 0.9, t) if _landed_at >= 0.0 else 0.0)})


## Kavargó iszap és buborék egy helyen.
func puff(at: Vector2, count: int) -> void:
	for i in count:
		_puffs.append({"at": at + Vector2(randf_range(-34, 34), randf_range(-24, 24)), "speed": Vector2(randf_range(-90, 90), randf_range(-70, 20)), "size": randf_range(7, 24), "age": 0.0, "last": randf_range(0.7, 1.7), "bubble": i % 3 == 0})


# Rajzolt füstpamacs: néhány összeérő kör, sima széllel, két árnyalattal; fölülről kap fényt.
static func _wisp() -> ImageTexture:
	const SIZE := 128
	var picture := Image.create_empty(SIZE, SIZE, true, Image.FORMAT_RGBA8)
	var lobes: Array[Vector3] = [Vector3(0, 0, 0.56)]
	for k in 7:
		var out := Vector2.from_angle(TAU * k / 7.0 + 0.3) * 0.55
		lobes.append(Vector3(out.x, out.y, 0.27 + 0.1 * (k * 3 % 4) / 3.0))
	for y in SIZE:
		for x in SIZE:
			var at := (Vector2(x, y) + Vector2(0.5, 0.5)) / (SIZE * 0.5) - Vector2.ONE
			var edge := INF
			var lit := INF
			for one in lobes:
				edge = minf(edge, at.distance_to(Vector2(one.x, one.y)) - one.z)
				lit = minf(lit, at.distance_to(Vector2(one.x, one.y - 0.12)) - one.z * 0.82)
			var light := lerpf(1.0, 0.72, smoothstep(-0.04, 0.04, lit))
			picture.set_pixel(x, y, Color(light, light, light, smoothstep(0.02, -0.03, edge)))
	picture.generate_mipmaps()
	return ImageTexture.create_from_image(picture)


## Gomolygó füstfelhő, ami egy pillanatra egészen eltakarja, ami benne van (egy legyőzött béka tűnik el alatta).
func cloud(at: Vector2) -> void:
	for i in 13:
		# Napraforgó-mintában szétosztva, hogy sehol ne maradjon rajta lyuk.
		var out := Vector2.from_angle(i * 2.39996 + randf_range(-0.3, 0.3)) * sqrt((i + 0.5) / 13.0)
		_puffs.append({"at": at + out * 28.0, "speed": out * randf_range(15, 55) + Vector2(0, -12), "size": randf_range(22, 33), "age": 0.0, "last": randf_range(0.8, 1.5), "bubble": false, "thick": true})
	# Közéjük kerek, tömörebb pamacsok és buborékok: ezek pöffennek ki belőle.
	for i in 14:
		var out := Vector2.from_angle(randf() * TAU)
		_puffs.append({"at": at + out * randf_range(8, 40), "speed": out * randf_range(50, 130) + Vector2(0, -20), "size": randf_range(8, 21), "age": 0.0, "last": randf_range(0.7, 1.4), "bubble": i % 4 == 0, "round": true})


## Egyszerre csak egy karmos támad.
func may_attack(who: DeepFrog) -> bool:
	# Nehéz fokozaton ketten is rárontanak egyszerre.
	if DeepFrog.level >= 2:
		return true
	return not frogs.any(func(one: DeepFrog) -> bool: return one != who and one.kind == DeepFrog.Kind.CLAW and one.mood in [DeepFrog.Mood.WINDUP, DeepFrog.Mood.STRIKE, DeepFrog.Mood.COIL, DeepFrog.Mood.BITE])


# Ostrom: ha Lamby egy szűk járatba menekül a teremből, az egyik karmos utána préselődik, a többi figyeli.
var pryer: DeepFrog
## Ennyi ideje döndült meg a szikla (másodperc, visszafelé).
var slammed := 0.0
var _mouth: Array = []
var _tries := 0
var _bored := 0.0
var _seen := 0.0


func _siege(delta: float) -> void:
	slammed = maxf(0.0, slammed - delta)
	_bored = maxf(0.0, _bored - delta)
	var lamby := player()
	if lamby == null:
		return
	var here := lamby.global_position
	_seen = 5.0 if frogs.any(func(one: DeepFrog) -> bool: return one.is_alive() and one.sure > 0.6 and one.mood != DeepFrog.Mood.WATCH and one.mood != DeepFrog.Mood.PRY) else maxf(0.0, _seen - delta)
	# Merre bújt: a legközelebbi olyan kijárat, aminek már beljebb van.
	var mouth: Array = []
	for i in MOUTHS.size():
		var one := MOUTHS[i]
		var inside: Vector2 = one[1]
		var way: Vector2 = (one[2] - one[1]).normalized()
		if (i == 2 and not rubble.broken) or here.distance_to(inside) > 760.0:
			continue
		if (here - inside).dot(way) > -10.0 and shape.at(here) > 0.0 and (here.x > 3915.0 if i < 2 else here.x < 1400.0):
			if mouth.is_empty() or here.distance_to(inside) < here.distance_to(mouth[1]):
				mouth = one
	if mouth.is_empty() or _bored > 0.0 or (_mouth.is_empty() and _seen <= 0.0):
		if not _mouth.is_empty():
			_lift()
		return
	if _mouth != mouth:
		_mouth = mouth
		_tries = 0
		pryer = null
	for one in frogs:
		if one.is_alive() and not one.mood in [DeepFrog.Mood.PRY, DeepFrog.Mood.WATCH, DeepFrog.Mood.STAGGER, DeepFrog.Mood.STRIKE, DeepFrog.Mood.BITE, DeepFrog.Mood.THROW]:
			one._go(DeepFrog.Mood.WATCH)
	if pryer != null and (not pryer.is_alive() or pryer.mood == DeepFrog.Mood.WATCH and pryer._t > 2.0):
		pryer = null
	if pryer == null:
		if _tries >= 3:
			_bored = 9.0
			return
		var best: DeepFrog = null
		for one in frogs:
			if one.kind == DeepFrog.Kind.CLAW and one.mood == DeepFrog.Mood.WATCH and one._t > (0.2 if _tries == 0 else 1.6) and in_hall(one.position):
				if best == null or (one != _last_pryer and best == _last_pryer) or one.position.distance_to(mouth[0]) < best.position.distance_to(mouth[0]) and best != _last_pryer and one != _last_pryer:
					best = one
		if best != null:
			pryer = best
			_last_pryer = best
			_tries += 1
			best.pry(mouth)


var _last_pryer: DeepFrog


# Vége: visszajött, elment vagy meghaltak; mindenki megy a dolgára.
func _lift() -> void:
	_mouth = []
	pryer = null
	for one in frogs:
		if one.mood in [DeepFrog.Mood.WATCH, DeepFrog.Mood.PRY]:
			one.sure = 0.3 if _bored > 0.0 else 0.8
			one._go(DeepFrog.Mood.LURK if _bored > 0.0 else DeepFrog.Mood.HUNT)


func gave_up(who: DeepFrog) -> void:
	who._go(DeepFrog.Mood.WATCH)
	if pryer == who:
		pryer = null


## Hol lebegjen, aki csak nézi: félkörben a járat szája körül.
func watch_place(who: DeepFrog) -> Vector2:
	if _mouth.is_empty():
		return who.position
	var spot: Vector2 = _mouth[0]
	var back := ((_mouth[0] - _mouth[1]) as Vector2).normalized()
	var place := 0
	for one in frogs:
		if one == who:
			break
		if one != pryer and one.is_alive():
			place += 1
	var place_: Vector2 = spot + back.rotated([-0.75, 0.7, 0.0, -1.3][place % 4]) * float([260.0, 270.0, 420.0, 360.0][place % 4])
	# Minél tovább tart, annál közelebb merészkedik.
	place_ -= back * 34.0 * (0.5 + 0.5 * sin(who._time * 0.8 + place))
	return place_ if shape.at(place_) > 60.0 else place_ + shape.away(place_) * (60.0 - shape.at(place_))


## A sziklának csapódott: megremeg a kép, por és kövek hullanak.
func slam(at: Vector2, power: float) -> void:
	slammed = 0.32
	jolt.emit(power)
	puff(at, 9)
	for i in 5:
		var up := shape.reach(at + Vector2(randf_range(-30, 30), 0), Vector2.UP, 160.0)
		_puffs.append({"at": up, "speed": Vector2(randf_range(-20, 20), randf_range(40, 120)), "size": randf_range(2.5, 6.0), "age": 0.0, "last": randf_range(0.8, 1.4), "bubble": false, "stone": true})


func _physics_process(delta: float) -> void:
	_siege(delta)
	_stage_drop(delta)
	if _drop_time >= 0.0 or chest != null:
		queue_redraw()
	# A hínár elhajol a közelében úszók elől.
	for i in 4:
		var p := frogs[i].position if i < frogs.size() else Vector2.ZERO
		_look.set_shader_parameter("mover%d" % i, Vector2(p.x, -p.y))
	if _puffs.is_empty():
		return
	for one in _puffs:
		one.age += delta
		one.speed = one.speed * (exp(-2.0 * delta) if not one.has("sip") else 1.0) + Vector2(0, -60.0 if one.bubble else 260.0 if one.has("stone") else 34.0 if one.has("leaf") else 6.0) * delta
		one.at += one.speed * delta
	_puffs = _puffs.filter(func(one: Dictionary) -> bool: return one.age < one.last)
	queue_redraw()


# Egy gomoly: mindegyik a maga irányába, lassan forogva.
func _draw_wisp(one: Dictionary, big: float, tone: Color) -> void:
	var spin: float = sin(one.size * 2.4) * 0.5 + one.age * (0.3 if fposmod(one.size, 2.0) < 1.0 else -0.3)
	draw_set_transform(one.at, spin)
	draw_texture_rect(_haze, Rect2(-big, -big, big * 2.0, big * 2.0), false, tone)


func _draw() -> void:
	# Repedések a mennyezeten: előbb csak hajszálak, aztán fény tör át rajtuk.
	var broke := clampf((_drop_time - 2.1) / 1.6, 0.0, 1.0)
	if chest != null:
		broke *= clampf(1.0 - (_drop_time - 3.7) / 0.7, 0.0, 1.0)
	if _drop_time >= 0.0 and broke > 0.0:
		for line in _cracks:
			var shown := line.slice(0, 2 + int(broke * 5.0))
			draw_polyline(shown, Color(1.0, 0.86, 0.5, 0.35 * broke), 7.0 * broke + 1.0, true)
			draw_polyline(shown, Color(1.0, 0.95, 0.78, broke), 2.0, true)
	# Csillogás a láda körül, amíg ki nem nyitják.
	if chest != null and chest.landed and not chest.opened:
		var now := Time.get_ticks_msec() * 0.001
		for i in 9:
			var life := fposmod(now * 0.7 + i * 0.381, 1.0)
			var at := _drop_foot + Vector2(sin(i * 2.7) * 52.0, -14.0 - fposmod(i * 23.0, 62.0) - 12.0 * life)
			var big := 5.5 * sin(PI * life)
			for way: Vector2 in [Vector2.RIGHT, Vector2.UP]:
				draw_line(at - way * big, at + way * big, Color(1.0, 0.93, 0.66, 0.9 * sin(PI * life)), 1.4, true)
	for one in _puffs:
		var t: float = one.age / one.last
		draw_set_transform_matrix(Transform2D.IDENTITY)
		if one.has("leaf"):
			draw_set_transform(one.at, one.leaf + one.age * 2.2, Vector2(1.0, 0.42 + 0.25 * sin(one.age * 6.0 + one.leaf)))
			draw_circle(Vector2.ZERO, one.size, Color(0.25, 0.36, 0.16, 1.0 - t * t), true, -1.0, true)
			draw_line(Vector2(-one.size, 0), Vector2(one.size, 0), Color(0.5, 0.56, 0.26, 1.0 - t * t), 1.2, true)
		elif one.has("stone"):
			draw_circle(one.at, one.size, Color(0.2, 0.23, 0.27, 1.0 - t * t), true, -1.0, true)
		elif one.has("thick"):
			var tone := Color(0.17, 0.215, 0.255).lerp(Color(0.27, 0.33, 0.38), fposmod(one.size * 0.37, 1.0))
			# Kipukkan, aztán nem elhalványul, hanem összemegy, mint a rajzfilmekben.
			_draw_wisp(one, one.size * (0.45 + 0.85 * smoothstep(0.0, 0.25, t)) * (1.0 - pow(t, 2.6)), Color(tone, 0.8 * smoothstep(0.0, 0.1, t) * (1.0 - 0.5 * t)))
		elif one.has("round") and not one.bubble:
			draw_circle(one.at, one.size * (0.5 + t), Color(0.36, 0.42, 0.45, 0.3 * smoothstep(0.0, 0.1, t) * (1.0 - t)), true, -1.0, true)
		elif one.bubble:
			draw_arc(one.at, one.size * 0.17, 0.0, TAU, 10, Color(0.9, 0.98, 1.0, 0.7 * (1.0 - t)), 0.9, true)
		else:
			draw_circle(one.at, one.size * (0.5 + t), Color(0.36, 0.42, 0.45, 0.2 * (1.0 - t)), true, -1.0, true)
	draw_set_transform_matrix(Transform2D.IDENTITY)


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
		return -INF if hollow(at) else at.y - level

	func holds(at: Vector2) -> bool:
		return _shape.at(at) > 2.0 and not hollow(at)
