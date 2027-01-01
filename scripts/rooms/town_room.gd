extends OutdoorRoom
## Lamby városa: békés kisváros óratoronnyal, bolttal és gyakorlótérrel, körülötte alacsony kőfal.
## Jobbra, a falukapun túl az erdőbe vezet az út.

const EAST := 3300.0
# Mikor ég a lámpa a boltban (óra). Ideiglenes próbaérték.
const TODO_SHOP_LIGHTS := Vector2(17.9, 21.0)

# A falu kőfala (x, z).
const RING: Array[Vector2] = [Vector2(40, -120), Vector2(-60, -420), Vector2(-240, -900), Vector2(-120, -1420), Vector2(300, -1790), Vector2(900, -1880), Vector2(1500, -1840), Vector2(2100, -1880), Vector2(2700, -1760), Vector2(3080, -1420), Vector2(3260, -960), Vector2(3340, -480), Vector2(3240, -120)]
const MILL := Vector2(2560, -1400)
const COOP := Vector2(2836, -236)
# Hol járhat a kamera a térben (x és y, képpont): a pálya szélén megáll, és sosem megy a föld közelébe.
const LENS_X := Vector2(440, EAST - 440)
const LENS_Y := Vector2(40, 1100)
const LENS_Z := 1200.0
# Fél képszélesség a játék síkjában, a legszélesebb (32:9-es) kijelzőn is bőven.
const LENS_REACH := 1250.0

const CREAM := Color(0.91, 0.85, 0.74)
const ROSE := Color(0.88, 0.75, 0.67)
const SAGE := Color(0.76, 0.79, 0.68)
const RED := Color(0.68, 0.38, 0.32)
const SLATE := Color(0.45, 0.48, 0.58)
const BROWN := Color(0.55, 0.41, 0.34)

# Amit épület, udvar vagy bejárat foglal el (x, z): ide nem nő semmi.
var _plots: Array[Rect2] = []
# Vízszintesre egyengetett helyek a domboldalon: {area, level}. A házak ezeken állnak.
var _terraces: Array[Dictionary] = []
# A hátsó házak terve: {look, at (x, z), number}.
var _homes: Array[Dictionary] = []


# A falu a pálya szélei között csak bizonyos irányokból látszik: ami onnan mindig háttal áll, azt ki sem rajzolja.
func put(ink: SolidMesh, inked := false, shadow := true, look: Material = null, line: Material = null) -> MeshInstance3D:
	if look == null:
		_trim(ink)
	return super(ink, inked, shadow, look, line)


# Kiveszi a képből azokat a lapokat, amiket a kamera a saját járható területéről soha nem láthat.
static func _trim(ink: SolidMesh) -> void:
	ink.done()
	var points := ink._points
	var kinds := ink._kinds
	for i in kinds.size():
		var a := points[i * 3]
		var out := (points[i * 3 + 2] - a).cross(points[i * 3 + 1] - a)
		if ink._uvs[i * 3].x + ink._uvs[i * 3 + 1].x + ink._uvs[i * 3 + 2].x != 0.0:
			# Ami a szélben mozog, elfordulhat.
			continue
		var far := LENS_Z - a.z
		var reach := LENS_REACH * far / LENS_Z
		# A kamera helye a laphoz képest; csak addig számít, amíg a lap a képen van.
		var left := maxf(LENS_X.x - a.x, -reach)
		var right := minf(LENS_X.y - a.x, reach)
		var most := maxf(left * out.x, right * out.x) + maxf((LENS_Y.x - a.y) * out.y, (LENS_Y.y - a.y) * out.y) + far * out.z
		var least := minf(left * out.x, right * out.x) + minf((LENS_Y.x - a.y) * out.y, (LENS_Y.y - a.y) * out.y) + far * out.z
		# Kis ráhagyás: a körvonal kicsit kijjebb tolja a sarkokat.
		var slack := out.length() * far * 0.04
		if most < 0.0:
			kinds[i] &= ~SolidMesh.FRONT
		if least > slack:
			kinds[i] &= ~SolidMesh.BACK
	ink._kinds = kinds


func _build() -> void:
	bounds = Rect2(0, -760, EAST, 1100)
	start = Vector2(620, 0)
	exits = {"kelet": {"side": 1.0, "to": "forest_edge", "door": "nyugat"}}
	mood = {
		"sun_angle": Vector3(-36, -38, 0), "shade": Vector4(0.62, 0.65, 0.76, 0), "sun": Vector4(0.45, 0.35, 0.18, 0),
		"mist": Vector4(0.88, 0.83, 0.77, 0), "mist_range": Vector4(15, 86, 0.9, 0),
		"high": Color(0.42, 0.57, 0.74), "middle": Color(0.82, 0.84, 0.83), "low": Color(1.0, 0.86, 0.68),
		"glow": Color(1.0, 0.88, 0.64, 0.7), "cloud": Color(1.0, 0.97, 0.93, 0.8), "light": Vector2(0.14, 0.4),
		# A városban nincsenek a levegőben lebegő szemek.
		"flecks": 0.0,
	}
	_trodden = 0.95
	_prepare(PackedVector2Array([Vector2(-700, 4), Vector2(0, 4), Vector2(420, 0), Vector2(1500, 0), Vector2(2350, 8), Vector2(2800, 26), Vector2(3300, 56), Vector2(4000, 98)]), 21)
	# Balra a városkapu zárja le.
	ground(PackedVector2Array([Vector2(96, -700), Vector2(96, 10)]))
	# Utcák a házak között, fel a dombra.
	_trail([Vector2(1075, 0), Vector2(1080, -260), Vector2(1040, -470), Vector2(900, -780), Vector2(1060, -1140), Vector2(880, -1500), Vector2(960, -2000)], 54.0)
	_trail([Vector2(842, 0), Vector2(842, -240), Vector2(820, -440)], 34.0)
	_trail([Vector2(1776, 0), Vector2(1772, -260), Vector2(1830, -500), Vector2(1980, -790), Vector2(1830, -1150), Vector2(2020, -1520), Vector2(1900, -2050)], 54.0)
	_trail([Vector2(2330, 0), Vector2(2352, -220), Vector2(2330, -510)], 60.0)
	_trail([Vector2(2690, 0), Vector2(2686, -240), Vector2(2650, -450), Vector2(2480, -790), Vector2(2640, -1090), Vector2(MILL.x + 2, -1230)], 44.0)
	_trail([Vector2(-300, -470), Vector2(400, -480), Vector2(1040, -470), Vector2(1450, -540), Vector2(1830, -500), Vector2(2250, -486), Vector2(2650, -450)], 50.0)
	_trail([Vector2(-200, -850), Vector2(450, -820), Vector2(900, -780), Vector2(1450, -830), Vector2(1980, -790), Vector2(2480, -790)], 44.0)
	_plan()
	_detailed = Rect2(-420, -1980, 3980, 1660)
	_meadow(900.0, -3400.0, 7000.0, 80)
	_peaks(-7000.0, 11000.0)
	_woods(430, -3000.0, 6400.0, -4200.0, func(x: float, z: float) -> float:
		if x > -330.0 and x < 3420.0 and z > -1960.0:
			# A falu helye.
			return 0.0
		return 0.9)
	_houses()
	_yards()
	_street()


# Kijelöli a házak helyét, még a talaj előtt: így a domboldal minden háznál vízszintes, és egyiket sem takarja be.
func _plan() -> void:
	# Az első házsor, az óratorony, a pajta, a tyúkudvar, a veteményes, a méhes, a kút és a szárítókötelek helye.
	_plots.append_array([Rect2(212, -290, 238, 262), Rect2(566, -290, 248, 240), Rect2(852, -250, 178, 200), Rect2(1116, -290, 250, 240), Rect2(1510, -500, 200, 420),
		Rect2(1814, -300, 432, 250), Rect2(2436, -262, 248, 226), Rect2(2180, -790, 300, 330), Rect2(2690, -360, 372, 300), Rect2(3076, -330, 210, 260), Rect2(428, -300, 160, 130),
		Rect2(MILL.x - 130, MILL.y - 130, 260, 290), Rect2(1366, -316, 190, 60), Rect2(96, -130, 104, 60), Rect2(1548, -210, 126, 126), Rect2(2206, -400, 100, 110), Rect2(2388, -440, 106, 110), Rect2(504, -86, 62, 50)])
	_level(Rect2(MILL.x - 120, MILL.y - 120, 240, 260), MILL)
	_level(Rect2(2196, -770, 270, 310), Vector2(2330, -500))
	_level(Rect2(1520, -490, 180, 180), Vector2(1610, -330))
	var chance := RandomNumberGenerator.new()
	chance.seed = 57
	var walls := [CREAM, ROSE, SAGE]
	var tiles := [RED, SLATE, BROWN]
	var doors := [TownHouse.WOOD, Color(0.42, 0.5, 0.44), Color(0.6, 0.35, 0.3), Color(0.4, 0.46, 0.58)]
	var accents := [Color(0.42, 0.5, 0.44), Color(0.62, 0.34, 0.3), Color(0.4, 0.47, 0.6), Color(0.72, 0.6, 0.36)]
	var used := {}
	# A házsorok: mélység, hol kezdődik, hol végződik.
	for street: Array in [[-600.0, 30.0, 2960.0], [-970.0, -40.0, 2960.0], [-1350.0, 40.0, 2720.0]]:
		var beside: Array = []
		var x: float = street[1]
		while x < street[2]:
			var look := HouseKinds.design(chance, used, beside)
			var sides := HouseKinds.reach(look)
			var back: float = street[0] + chance.randf_range(-50, 50)
			var here := x + sides.x
			# Az utcák, az óratorony, a pajta és a szélmalom helye szabad: addig csúszik jobbra, amíg elfér.
			var tries := 0
			while tries < 60 and _is_taken(here - sides.x, here + sides.y, back):
				here += 14.0
				tries += 1
			if tries == 60 or here > street[2]:
				break
			x = here + sides.y + chance.randf_range(16, 62)
			look.merge({"wall": walls[chance.randi() % 3], "tile": tiles[chance.randi() % 3], "door": doors[chance.randi() % 4], "accent": accents[chance.randi() % 4], "fine": back > -760.0})
			look.frame_beam = look.timber == "none"
			_homes.append({"look": look, "at": Vector2(here, back), "number": _homes.size() + 1})
			# A háznak és a lépcsőjének a helye; a szintje az eleje előtt lévő talajé.
			var front := 104.0 if look.base > 0.0 else 52.0
			_plots.append(Rect2(here - sides.x - 8.0, back - 146.0, sides.x + sides.y + 16.0, 146.0 + front))
			_level(Rect2(here - sides.x - 4.0, back - 140.0, sides.x + sides.y + 8.0, 140.0 + front), Vector2(here, back + 26.0))
			beside.append(look)
			if beside.size() > 3:
				beside.pop_front()
	# Minden ajtótól kitaposott út vezet a ház elé.
	for home in _homes:
		var look: Dictionary = home.look
		var door: float = home.at.x + HouseKinds.door_at(look)
		_trail([Vector2(door, home.at.y + (60.0 if look.base > 0.0 else 8.0)), Vector2(door + 6.0, home.at.y + 90.0), Vector2(door - 4.0, home.at.y + 150.0)], 32.0)


func _level(area: Rect2, by: Vector2) -> void:
	_terraces.append({"area": area, "level": _slope(by.x, by.y)})


# A domb természetes lejtője: a falu mögött emelkedik, ezért a hátsó házsorok is kilátszanak az elsők fölött.
func _slope(x: float, z: float) -> float:
	var away := maxf(0.0, -z + BACK)
	# A faluban simább, kívül hepehupás.
	var calm := smoothstep(-420.0, -160.0, x) * (1.0 - smoothstep(3300.0, 3560.0, x)) * (1.0 - smoothstep(1700.0, 2000.0, -z))
	var bumps := (_spot.get_noise_2d(x * 0.35, z * 0.35) + 0.25) * minf(220.0, away * 0.16) * lerpf(1.0, 0.3, calm)
	return _land.height_at(x) + away * 0.045 + bumps - 5.0 + 262.0 * smoothstep(-400.0, -1750.0, z) * smoothstep(3900.0, 2700.0, x)


func _ground_height(x: float, z: float) -> float:
	var high := _slope(x, z)
	for terrace in _terraces:
		var area: Rect2 = terrace.area
		if x < area.position.x - 80.0 or x > area.end.x + 80.0 or z < area.position.y - 80.0 or z > area.end.y + 80.0:
			continue
		var out := Vector2(maxf(maxf(area.position.x - x, x - area.end.x), 0.0), maxf(maxf(area.position.y - z, z - area.end.y), 0.0)).length()
		high = lerpf(terrace.level, high, smoothstep(6.0, 80.0, out))
	return high


# Szabad-e a hely: legalább room távolságra van minden épülettől, udvartól és a falu falától.
func _is_free(x: float, z: float, room := 8.0) -> bool:
	for plot in _plots:
		if plot.grow(room).has_point(Vector2(x, z)):
			return false
	for i in RING.size() - 1:
		if Geometry2D.get_closest_point_to_segment(Vector2(x, z), RING[i], RING[i + 1]).distance_to(Vector2(x, z)) < 22.0 + room:
			return false
	return true


# Útba esne-e egy from és to közé, back mélységbe épített ház.
func _is_taken(from: float, to: float, back: float) -> bool:
	for block: Rect2 in [Rect2(1500, -800, 220, 700), Rect2(2170, -800, 320, 700), Rect2(MILL.x - 150, -1580, 300, 460)]:
		if from < block.end.x and to > block.position.x and back > block.position.y and back < block.end.y:
			return true
	for i in 5:
		for z: float in [back - 130.0, back - 60.0, back + 10.0]:
			if _trail_gap(lerpf(from, to, i / 4.0), z) < 14.0:
				return true
	return false


func _houses() -> void:
	_rng.seed = 91
	var ink := SolidMesh.new()
	ink.water = RoofWater.new(_floor)
	var z := -78.0
	# 1. Ház magasított kőalapon, korlátos lépcsővel.
	ink.lights = Vector2(18.6, 22.2)
	var a := Vector3(330, _floor(330, z), z)
	var first := {"body": "gable", "timber": "none", "panes": "wide", "attic": "arch", "extra": "none", "trim": "boxes", "side": 1.0, "frame": "arch", "lean": 0.0, "w": 210.0, "h": 134.0, "roof": 128.0, "shift": 0.0, "deep": 190.0, "base": 50.0, "wall": CREAM, "tile": RED, "chimney": true, "chimney_x": -52.0, "rails": true, "door_wide": 48.0, "door_tall": 100.0}
	HouseKinds.build(ink, _rng, a, first)
	# 2. Félretolt gerincű ház, az emeleten kis erkéllyel.
	ink.lights = Vector2(18.9, 23.4)
	var b := Vector3(690, _floor(690, z), z - 6)
	TownHouse.shell(ink, _rng, b, {"w": 226, "h": 226, "roof": 172, "shift": 78, "wall": SAGE, "tile": BROWN, "frame": false})
	ink.stuff = SolidMesh.Stuff.WOOD
	ink.box(b + Vector3(0, 118, 2), Vector3(226, 9, 6), TownHouse.WOOD, TownHouse.WOOD.darkened(0.1))
	TownHouse.door(ink, b + Vector3(50, 2, 0), 48, 98, Color(0.42, 0.5, 0.44))
	TownHouse.window(ink, b + Vector3(-52, 48, 0), 42, 44)
	TownHouse.window(ink, b + Vector3(44, 134, 0), 40, 72, "arch")
	TownHouse.balcony(ink, b + Vector3(44, 136, 0), 112)
	TownHouse.window(ink, b + Vector3(-60, 150, 0), 34, 40)
	# A magas oromfalon padlásablak, tőle gerinctartó oszlop, a hosszú oldalon még egy.
	TownHouse.window(ink, b + Vector3(52, 262, 0), 30, 30, "round")
	ink.stuff = SolidMesh.Stuff.WOOD
	HouseKinds._stick(ink, b, Vector2(56, 297), Vector2(77, 390), 7, 1, [])
	HouseKinds._stick(ink, b, Vector2(-30, 227), Vector2(-30, 292), 7, 1, [])
	ink.stuff = SolidMesh.Stuff.SMOOTH
	TownHouse.wall_lamp(ink, b + Vector3(6, 84, 0))
	# 3. Pici ház nagyon meredek tetővel.
	ink.lights = Vector2(18.4, 21.6)
	var c := Vector3(940, _floor(940, z), z + 6)
	TownHouse.shell(ink, _rng, c, {"w": 150, "h": 116, "roof": 130, "wall": ROSE, "tile": SLATE, "eave": 18.0, "deep": 150.0, "frame": false})
	TownHouse.door(ink, c + Vector3(-32, 2, 0), 46, 98, Color(0.6, 0.35, 0.3))
	TownHouse.window(ink, c + Vector3(35, 44, 0), 34, 38, "arch")
	TownHouse.window(ink, c + Vector3(0, 142, 0), 24, 30, "arch")
	TownHouse.wall_lamp(ink, c + Vector3(7, 88, 0))
	# 4. Magas ház, az emeletén végig erkéllyel.
	ink.lights = Vector2(18.7, 24.5)
	var d := Vector3(1240, _floor(1240, z), z - 4)
	var fourth := {"w": 214, "h": 252, "roof": 148, "wall": CREAM, "tile": RED, "frame": false, "chimney": true, "chimney_x": 58}
	TownHouse.shell(ink, _rng, d, fourth)
	TownHouse.door(ink, d + Vector3(50, 2, 0), 50, 100)
	TownHouse.window(ink, d + Vector3(-50, 54, 0), 44, 44)
	TownHouse.flower_box(ink, _rng, d + Vector3(-50, 54, 0), 54)
	for x: float in [-54.0, 54.0]:
		TownHouse.window(ink, d + Vector3(x, 146, 0), 40, 74, "arch")
	TownHouse.balcony(ink, d + Vector3(0, 148, 0), 184)
	TownHouse.window(ink, d + Vector3(0, 274, 0), 44, 62, "gable")
	TownHouse.wall_lamp(ink, d + Vector3(6, 84, 0))
	# 5. Széles, elnyúló tetejű ház: a bolt.
	var e := Vector3(2030, _floor(2030, z), z)
	var shop := {"w": 400, "h": 148, "roof": 148, "shift": -86, "wall": ROSE, "tile": SLATE, "frame": false, "chimney": true, "chimney_x": -146}
	TownHouse.shell(ink, _rng, e, shop)
	# A bolt sötétedéskor még nyitva van, de késő este már nem ég benne a lámpa.
	ink.lights = Vector2(TODO_SHOP_LIGHTS.x, TODO_SHOP_LIGHTS.y)
	TownHouse.door(ink, e + Vector3(-34, 2, 0), 56, 100, Color(0.42, 0.5, 0.44))
	TownHouse.window(ink, e + Vector3(-134, 40, 0), 62, 66, "arch")
	TownHouse.window(ink, e + Vector3(94, 46, 0), 92, 54)
	# Fölötte a boltos lakik, ő később fekszik.
	ink.lights = Vector2(18.9, 22.6)
	TownHouse.window(ink, e + Vector3(-86, 174, 0), 40, 46, "arch")
	_shop_front(ink, e)
	doors.append({"x": e.x - 34.0, "y": -_floor(e.x - 34.0, 0.0), "to": "shop", "high": 150.0, "deep": e.z})
	# 6. Az utolsó ház az erdő szélén: tornácos parasztház.
	ink.lights = Vector2(18.8, 22.8)
	var f := Vector3(2560, _floor(2560, z), z - 10)
	var last := {"body": "long", "side": 1.0, "frame": "square", "w": 224.0, "tall": 160.0, "h": 160.0, "roof": 112.0, "base": 0.0, "dormers": 2, "wall": CREAM.lightened(0.3), "tile": Color(0.66, 0.4, 0.31), "chimney": true, "chimney_x": -58.0, "door": Color(0.36, 0.48, 0.42), "door_wide": 50.0}
	HouseKinds.build(ink, _rng, f, last)
	put(ink, true)
	_smoke(a + HouseKinds.smoke_spot(first))
	_smoke(d + Vector3(58, TownHouse.chimney_span(fourth).y + 12.0, -86))
	_smoke(e + Vector3(-146, TownHouse.chimney_span(shop).y + 12.0, -86))
	_smoke(f + HouseKinds.smoke_spot(last))

	var tower := SolidMesh.new()
	var foot := Vector3(1610, _floor(1610, -400) - 4.0, -400)
	TownHouse.clock_tower(tower, foot, 560)
	put(tower, true)
	var hands := ClockHands.new()
	hands.position = TownHouse.clock_face(foot, 560) + Vector3(0, 0, 11)
	hands.build(_plain)
	_scene.add_child(hands)
	# Hátsó házsorok a domboldalon, egyszerűbben.
	var row := SolidMesh.new()
	row.water = RoofWater.new(_floor)
	for home in _homes:
		var number: int = home.number
		# Házanként máskor gyújtanak lámpát és fekszenek le.
		row.lights = Vector2(18.3 + fposmod(number * 0.37, 1.3), 21.4 + fposmod(number * 0.83, 4.2))
		var at := Vector3(home.at.x, _floor(home.at.x, home.at.y + 20.0) - 2.0, home.at.y)
		# Mindegyiknek saját véletlenje van: ha az egyiken változik valami, a többi marad.
		var own := RandomNumberGenerator.new()
		own.seed = 910 + number
		HouseKinds.build(row, own, at, home.look)
		if home.look.chimney and number % 2 == 0:
			_smoke(at + HouseKinds.smoke_spot(home.look))
	put(row)


# A házak közötti és mögötti udvarok.
func _yards() -> void:
	_rng.seed = 92
	var ink := SolidMesh.new()
	# Tyúkudvar az utolsó ház után, a kerítés mögött.
	var home := Vector3(COOP.x, _floor(COOP.x, COOP.y) + 2.0, COOP.y)
	# A tyúkok korán fekszenek, a pajtában pedig csak etetéskor ég a lámpa.
	ink.lights = Vector2(18.2, 19.6)
	FarmYard.coop(ink, _rng, home)
	# Pajta és szénaboglyák a bolt és az utolsó ház közötti résben.
	FarmYard.barn(ink, _rng, Vector3(2330, _floor(2330, -500) - 2.0, -520))
	FarmYard.haystack(ink, _rng, Vector3(2256, _floor(2256, -340) - 2.0, -340), 0.8)
	FarmYard.haystack(ink, _rng, Vector3(2440, _floor(2440, -380) - 2.0, -380), 1.0)
	# Veteményes az első két ház között, a kapunál pedig a méhes.
	FarmYard.garden(ink, _rng, Vector3(508, _floor(508, -190), -190), 134)
	TownThings.apiary(ink, Vector3(3118, 0, -178), _floor)
	# Az udvar körbe van kerítve, hogy a tyúkok ne szökjenek el.
	var pen := [Vector2(2712, -84), Vector2(2712, -340), Vector2(3044, -340), Vector2(3044, -84), Vector2(2712, -84)]
	for i in 4:
		var one: Vector2 = pen[i]
		var two: Vector2 = pen[i + 1]
		TownHouse.fence(ink, Vector3(one.x, _floor(one.x, one.y), one.y), Vector3(two.x, _floor(two.x, two.y), two.y))
	put(ink, true)

	# A falu alacsony kőfala körben, az erdő felé nyitott kapuval.
	var walls := SolidMesh.new()
	TownHouse.wall(walls, _rng, PackedVector2Array(RING), 78.0, _floor)
	TownHouse.gate(walls, Vector3(3240, _floor(3240, 0) - 2.0, 0))
	put(walls, true)

	# Szélmalom a domb tetején, forgó vitorlával.
	var hill := Vector3(MILL.x, _floor(MILL.x, MILL.y), MILL.y)
	var tower := SolidMesh.new()
	FarmYard.mill(tower, hill)
	put(tower, true)
	var sails := SolidMesh.new()
	FarmYard.mill_sails(sails)
	var wheel := TurningPart.new()
	wheel.mesh = sails.mesh()
	wheel.material_override = _inked
	wheel.position = hill + FarmYard.MILL_HUB
	_scene.add_child(wheel)

	# Ruhaszárítók: a kötél és a ruhák igazi fizikával lengenek a szélben.
	for span: Array in [[Vector2(1366, -288), Vector2(1534, -288), ["ing", "nadrag", "kocka", "zokni"]], [Vector2(440, -326), Vector2(574, -326), ["lepedo", "torolkozo", "ing_kek"]]]:
		var line := WashingLine.new()
		line.build(Vector3(span[0].x, _floor(span[0].x, span[0].y), span[0].y), Vector3(span[1].x, _floor(span[1].x, span[1].y), span[1].y), span[2])
		_scene.add_child(line)
		var poles := SolidMesh.new()
		line.poles(poles)
		put(poles, true)

	var coats := [Color(0.95, 0.92, 0.86), Color(0.72, 0.45, 0.32), Color(0.95, 0.92, 0.86), Color(0.44, 0.37, 0.38), Color(0.84, 0.6, 0.38), Color(0.95, 0.92, 0.86), Color(0.72, 0.45, 0.32)]
	var house := HenHouse.new(home, _floor)
	for i in coats.size():
		var hen := YardHen.new()
		hen.coat = coats[i]
		hen.floor_at = _floor
		# Kettő a kút környékén kószál, a többi a tyúkudvarban lakik.
		if i >= 5:
			hen.yard = Rect2(1520, -262, 170, 34)
		else:
			hen.yard = Rect2(2742, -182, 270, 76)
			hen.house = house
		hen.build(_fine, i)
		add_child(hen.voice)
		_scene.add_child(hen)


# A bolt cégére, ponyvája és a kirakott áru.
func _shop_front(ink: SolidMesh, at: Vector3) -> void:
	for i in 7:
		var stripe := Color(0.72, 0.3, 0.27) if i % 2 == 0 else Color(0.95, 0.91, 0.83)
		ink.prism(PackedVector2Array([Vector2(at.x + 38 + i * 16.0, at.y + 116), Vector2(at.x + 54 + i * 16.0, at.y + 116), Vector2(at.x + 54 + i * 16.0, at.y + 120), Vector2(at.x + 38 + i * 16.0, at.y + 120)]), at.z + 46, at.z, stripe, stripe.darkened(0.08))
		ink.prism(PackedVector2Array([Vector2(at.x + 38 + i * 16.0, at.y + 106), Vector2(at.x + 46 + i * 16.0, at.y + 101), Vector2(at.x + 54 + i * 16.0, at.y + 106), Vector2(at.x + 54 + i * 16.0, at.y + 117), Vector2(at.x + 38 + i * 16.0, at.y + 117)]), at.z + 47, at.z + 44, stripe, stripe.darkened(0.08))
	ink.box(at + Vector3(-34, 119, 8), Vector3(92, 26, 7), Color(0.4, 0.28, 0.21), Color(0.33, 0.22, 0.17))
	_scene.add_child(TownHouse.sign_text(at + Vector3(-34, 132, 12.4), "BOLT", 0.3))
	# Kirakott áru döntött ládákban: alma, tök, káposzta.
	for i in 3:
		TownThings.crate(ink, _rng, at + Vector3(56 + i * 43.0, -1, 34), i)
	# Hordó a ház jobb sarkánál, az ejtőcső mellett; az ajtó előtt szabad az út.
	TownThings.barrel(ink, at + Vector3(227, -2, 24), 1.1)


# Városkapu a bal szélen: két kőtorony, köztük bezárt, vasalt fakapu, fölötte pártázat.
func _city_gate(ink: SolidMesh) -> void:
	var stone := TownHouse.STONE
	ink.stuff = SolidMesh.Stuff.STONE
	for z: float in [-96.0, 96.0]:
		ink.box(Vector3(40, -190, z), Vector3(92, 512, 66), stone.darkened(0.02), stone.darkened(0.2))
		ink.box(Vector3(40, -190, z), Vector3(104, 214, 78), stone.darkened(0.06), stone.darkened(0.24))
		# Kváderek az elején és az utca felőli oldalán, soronként eltolva.
		for row in 13:
			for k in 3:
				var tone := stone.lightened(0.02 + 0.1 * fposmod(row * 0.37 + k * 0.61, 1.0))
				var shift := (k - 1) * 30.0 + (7.0 if row % 2 == 0 else -7.0)
				ink.box(Vector3(40 + shift, 28 + row * 22.0, z + 33), Vector3(27, 19.6, 3.4), tone, tone.darkened(0.08))
				if k < 2:
					ink.box(Vector3(86, 28 + row * 22.0, z + (k - 0.5) * 30.0 + (4.0 if row % 2 == 0 else -4.0)), Vector3(3.4, 19.6, 27), tone.darkened(0.03), tone.darkened(0.12))
	ink.box(Vector3(40, 236, 0), Vector3(92, 88, 160), stone, stone.darkened(0.12))
	ink.box(Vector3(40, 316, 0), Vector3(108, 10, 276), stone.lightened(0.1), stone.darkened(0.04))
	for i in 4:
		for z: float in [-104.0, 0.0, 104.0]:
			ink.box(Vector3(2 + i * 25.0, 325, z), Vector3(15, 22, 62), stone.lightened(0.06), stone.darkened(0.06))
	# A kapu lapja az utca felé néz.
	ink.place = Transform3D(Basis(Vector3.UP, PI * 0.5), Vector3(60, 0, 0))
	for side: float in [-1.0, 1.0]:
		ink.place = Transform3D(Basis(Vector3.UP, PI * 0.5) * Basis.from_scale(Vector3(side, 1, 1)), Vector3(60, -4, -side * 32.0))
		TownHouse.gate_leaf(ink, Vector3.ZERO, 62.0, 236.0)
	ink.place = Transform3D.IDENTITY
	ink.stuff = SolidMesh.Stuff.SMOOTH


func _street() -> void:
	_rng.seed = 93
	var ink := SolidMesh.new()
	# Városkapu a bal szélen.
	_city_gate(ink)
	# Az utcai lámpák a házak sarkánál, az utak mellett állnak.
	for x: float in [494.0, 1074.0, 1398.0, 1708.0, 2392.0]:
		TownThings.lamp(ink, Vector3(x, _floor(x, -58), -58))
	TownThings.well(ink, _rng, Vector3(1610, _floor(1610, -150) + 3.0, -150))
	# Gyakorlótér a szalmabábukkal, a városkapu mellett.
	for x: float in [122.0, 176.0]:
		TownHouse.dummy(ink, _rng, Vector3(x, _floor(x, -96), -96))
	# Az ajtótól arrébb, a ház bal sarkánál, a veteményes előtt.
	TownThings.barrel(ink, Vector3(548, _floor(548, -64) - 2, -64))
	TownThings.barrel(ink, Vector3(521, _floor(521, -54) - 2, -54), 0.8)
	put(ink, true)

	# Macskaköves utca.
	var cobble := SolidMesh.new()
	# Az egyes kövek földszintje: {eddig a háromszögig, milyen magasan}.
	var levels: Array[Vector2] = []
	for i in 1150:
		var x := _rng.randf_range(100, 2420)
		var z := _rng.randf_range(-60, 78)
		var s := _rng.randf_range(9, 17)
		cobble.rock(Vector3(x, _floor(x, z) - 2.6, z), Vector3(s * 1.25, 4.4, s), Color(0.67, 0.62, 0.58).lightened(_rng.randf_range(-0.06, 0.1)), _rng, 6, 2)
		levels.append(Vector2(cobble.count(), _floor(x, z)))
		# Hogy a többi dolog a helyén maradjon: a hetedik oldal ennyi véletlenszámot kért.
		for n in 6:
			_rng.randf()
	# A kövek földbe süllyedt alját nem kell kirajzolni.
	var kinds := cobble._kinds
	var which := 0
	for i in kinds.size():
		if i >= levels[which].x:
			which += 1
		if maxf(maxf(cobble._points[i * 3].y, cobble._points[i * 3 + 1].y), cobble._points[i * 3 + 2].y) < levels[which].y - 0.1:
			kinds[i] = 0
	cobble._kinds = kinds
	put(cobble, false, false)
	var stones := SolidMesh.new()
	_pebbles(stones, 200.0, 3400.0, 60, func(x: float, z: float) -> bool: return z > 40.0 or (_is_free(x, z, 26.0) and _trail_gap(x, z) > 24.0))
	put(stones, true)
	for i in 1500:
		var x := _rng.randf_range(100.0, 3900.0)
		var z := _rng.randf_range(-430.0, 100.0)
		# A macskaköves részen nincs fű.
		if (z > -84.0 and z < 84.0 and x < 2430.0) or (absf(z) < 40.0 and _rng.randf() < 0.8):
			continue
		if _trail_gap(x, z) < 4.0 or not _is_free(x, z, 14.0):
			continue
		if z > 84.0:
			z = _land.lip(x, -_land.height_at(x)) - _rng.randf_range(-3, 8)
		_tuft(Vector3(x, _floor(x, z) - 1.0, z), _rng.randf_range(0.45, 1.05))
	for i in 1300:
		_tuft(_bank(_rng.randf_range(-100.0, 3900.0), _rng.randf_range(6.0, 215.0)), _rng.randf_range(0.5, 1.2))
	_sow()
	_far_grass(-200.0, 3700.0, 5600, _is_free.bind(24.0))
	_flowers(120.0, 3280.0, 46, _is_free.bind(16.0))
	_shrubs(120.0, 3280.0, 150, _is_free.bind(46.0))
