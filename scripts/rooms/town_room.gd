extends OutdoorRoom
## Lamby városa: békés kisváros óratoronnyal, bolttal és gyakorlótérrel, körülötte alacsony kőfal.
## Jobbra, a falukapun túl az erdőbe vezet az út.

const EAST := 3300.0
# Mikor ég a lámpa a boltban (óra). Ideiglenes próbaérték.
const TODO_SHOP_LIGHTS := Vector2(17.9, 21.0)

# A házak alapterülete (x, z), hogy ne nőjön beléjük semmi.
var _plots: Array[Rect2] = []


func _build() -> void:
	bounds = Rect2(0, -760, EAST, 1100)
	start = Vector2(620, 0)
	exits = {"kelet": {"side": 1.0, "to": "forest", "door": "nyugat"}}
	mood = {
		"sun_angle": Vector3(-36, -38, 0), "shade": Vector4(0.62, 0.65, 0.76, 0), "sun": Vector4(0.45, 0.35, 0.18, 0),
		"mist": Vector4(0.88, 0.83, 0.77, 0), "mist_range": Vector4(15, 86, 0.9, 0),
		"high": Color(0.42, 0.57, 0.74), "middle": Color(0.82, 0.84, 0.83), "low": Color(1.0, 0.86, 0.68),
		"glow": Color(1.0, 0.88, 0.64, 0.7), "cloud": Color(1.0, 0.97, 0.93, 0.8), "light": Vector2(0.14, 0.4),
	}
	_trodden = 0.95
	_prepare(PackedVector2Array([Vector2(-700, 4), Vector2(0, 4), Vector2(420, 0), Vector2(1500, 0), Vector2(2350, 8), Vector2(2800, 26), Vector2(3300, 56), Vector2(4000, 98)]), 21)
	# Balra a városkapu zárja le.
	ground(PackedVector2Array([Vector2(96, -700), Vector2(96, 10)]))
	# Utcák a házak között, fel a dombra.
	_trail([Vector2(1075, 0), Vector2(1080, -260), Vector2(1040, -470), Vector2(900, -780), Vector2(1060, -1140), Vector2(880, -1500), Vector2(960, -2000)], 54.0)
	_trail([Vector2(836, 0), Vector2(836, -240), Vector2(820, -440)], 40.0)
	_trail([Vector2(1776, 0), Vector2(1772, -260), Vector2(1830, -500), Vector2(1980, -790), Vector2(1830, -1150), Vector2(2020, -1520), Vector2(1900, -2050)], 54.0)
	_trail([Vector2(2330, 0), Vector2(2352, -220), Vector2(2330, -510)], 60.0)
	_trail([Vector2(2676, 0), Vector2(2670, -240), Vector2(2650, -450), Vector2(2480, -790), Vector2(2640, -1090), Vector2(2562, -1300)], 44.0)
	_trail([Vector2(-300, -470), Vector2(400, -480), Vector2(1040, -470), Vector2(1450, -540), Vector2(1830, -500), Vector2(2250, -486), Vector2(2650, -450)], 50.0)
	_trail([Vector2(-200, -850), Vector2(450, -820), Vector2(900, -780), Vector2(1450, -830), Vector2(1980, -790), Vector2(2480, -790)], 44.0)
	_meadow(900.0, -3400.0, 7000.0, 80)
	_peaks(-7000.0, 11000.0)
	_woods(430, -3000.0, 6400.0, -4200.0, func(x: float, z: float) -> float:
		if x > -330.0 and x < 3420.0 and z > -1960.0:
			# A falu helye.
			return 0.0
		return 0.9)
	_houses()
	_street()


# A falu mögött emelkedik a domb, ezért a hátsó házsorok is kilátszanak az elsők fölött.
func _ground_height(x: float, z: float) -> float:
	return super(x, z) + 250.0 * smoothstep(-420.0, -1750.0, z) * smoothstep(3900.0, 2700.0, x)


# Nem áll ott ház, pajta, torony vagy udvar.
func _is_free(x: float, z: float) -> bool:
	for plot in _plots:
		if plot.has_point(Vector2(x, z)):
			return false
	return true


func _houses() -> void:
	# Az első házsor, az óratorony, a pajta, a tyúkudvar, a veteményesek, a kút és a malom helye.
	_plots.append_array([Rect2(200, -300, 260, 240), Rect2(556, -300, 268, 240), Rect2(846, -260, 180, 220), Rect2(1100, -300, 280, 250), Rect2(1510, -500, 200, 420),
		Rect2(1800, -310, 440, 260), Rect2(2440, -310, 220, 260), Rect2(2180, -780, 300, 480), Rect2(2680, -370, 380, 310), Rect2(3030, -350, 200, 130), Rect2(420, -310, 180, 150), Rect2(2460, -1500, 200, 220), Rect2(1360, -140, 150, 60)])
	var ink := SolidMesh.new()
	var cream := Color(0.91, 0.85, 0.74)
	var rose := Color(0.88, 0.75, 0.67)
	var sage := Color(0.76, 0.79, 0.68)
	var red := Color(0.68, 0.38, 0.32)
	var slate := Color(0.45, 0.48, 0.58)
	var brown := Color(0.55, 0.41, 0.34)
	var z := -78.0
	# 1. Ház magasított kőalapon, lépcsővel.
	ink.lights = Vector2(18.6, 22.2)
	var a := Vector3(330, _floor(330, z), z)
	HouseKinds.build(ink, _rng, a, {"body": "gable", "timber": "none", "panes": "wide", "attic": "arch", "extra": "none", "trim": "boxes", "side": 1.0, "frame": "arch", "lean": 0.0, "w": 204.0, "h": 116.0, "roof": 128.0, "shift": 0.0, "deep": 190.0, "base": 50.0, "wall": cream, "tile": red, "chimney": true, "chimney_x": -52.0})
	# 2. Félretolt gerincű ház, az emeleten kis erkéllyel.
	ink.lights = Vector2(18.9, 23.4)
	var b := Vector3(690, _floor(690, z), z - 6)
	TownHouse.shell(ink, _rng, b, {"w": 226, "h": 216, "roof": 176, "shift": 78, "wall": sage, "tile": brown, "frame": false})
	ink.box(b + Vector3(0, 112, 2), Vector3(226, 9, 6), TownHouse.WOOD, TownHouse.WOOD.darkened(0.1))
	TownHouse.door(ink, b + Vector3(52, 2, 0), 40, 82, Color(0.42, 0.5, 0.44))
	TownHouse.window(ink, b + Vector3(-52, 46, 0), 40, 42)
	TownHouse.window(ink, b + Vector3(44, 126, 0), 40, 66, "arch")
	TownHouse.balcony(ink, b + Vector3(44, 122, 0), 92)
	TownHouse.window(ink, b + Vector3(-56, 142, 0), 34, 38)
	# 3. Pici ház nagyon meredek tetővel.
	ink.lights = Vector2(18.4, 21.6)
	var c := Vector3(940, _floor(940, z), z + 6)
	TownHouse.shell(ink, _rng, c, {"w": 146, "h": 92, "roof": 134, "wall": rose, "tile": slate, "eave": 20.0, "deep": 150.0, "frame": false})
	TownHouse.door(ink, c + Vector3(36, 2, 0), 38, 72, Color(0.6, 0.35, 0.3))
	TownHouse.window(ink, c + Vector3(-30, 36, 0), 34, 34, "arch")
	TownHouse.window(ink, c + Vector3(0, 122, 0), 24, 30, "arch")
	# 4. Magas ház körbefutó erkéllyel.
	ink.lights = Vector2(18.7, 24.5)
	var d := Vector3(1240, _floor(1240, z), z - 4)
	TownHouse.shell(ink, _rng, d, {"w": 214, "h": 246, "roof": 150, "wall": cream, "tile": red, "frame": false, "chimney": true, "chimney_x": 58})
	TownHouse.balcony(ink, d + Vector3(0, 124, 0), 262)
	TownHouse.door(ink, d + Vector3(54, 2, 0), 44, 88)
	TownHouse.window(ink, d + Vector3(-50, 44, 0), 44, 44)
	TownHouse.flower_box(ink, _rng, d + Vector3(-50, 44, 0), 54)
	TownHouse.window(ink, d + Vector3(-54, 156, 0), 38, 50, "arch")
	TownHouse.window(ink, d + Vector3(54, 156, 0), 38, 50, "arch")
	TownHouse.window(ink, d + Vector3(0, 268, 0), 44, 62, "gable")
	# 5. Széles, elnyúló tetejű ház: a bolt.
	var e := Vector3(2030, _floor(2030, z), z)
	TownHouse.shell(ink, _rng, e, {"w": 400, "h": 132, "roof": 152, "shift": -86, "wall": rose, "tile": slate, "frame": false, "chimney": true, "chimney_x": -150})
	# A bolt sötétedéskor még nyitva van, de késő este már nem ég benne a lámpa.
	ink.lights = Vector2(TODO_SHOP_LIGHTS.x, TODO_SHOP_LIGHTS.y)
	TownHouse.door(ink, e + Vector3(-34, 2, 0), 52, 92, Color(0.42, 0.5, 0.44))
	TownHouse.window(ink, e + Vector3(-134, 36, 0), 62, 62, "arch")
	TownHouse.window(ink, e + Vector3(94, 40, 0), 92, 52)
	# Fölötte a boltos lakik, ő később fekszik.
	ink.lights = Vector2(18.9, 22.6)
	TownHouse.window(ink, e + Vector3(-86, 158, 0), 40, 46, "arch")
	_shop_front(ink, e)
	# 6. Az utolsó ház az erdő szélén: tornácos parasztház.
	ink.lights = Vector2(18.8, 22.8)
	var f := Vector3(2560, _floor(2560, z), z - 10)
	HouseKinds.build(ink, _rng, f, {"body": "long", "side": 1.0, "frame": "square", "w": 221.0, "h": 112.0, "roof": 116.0, "base": 0.0, "dormers": 2, "wall": cream.lightened(0.3), "tile": Color(0.66, 0.4, 0.31), "chimney": true, "chimney_x": -58.0, "door": Color(0.36, 0.48, 0.42)})
	_smoke(f + Vector3(-58, 276, -75))
	put(ink, true)
	_smoke(a + Vector3(-52, 310, -86))
	_smoke(e + Vector3(-150, 292, -86))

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
	var walls := [cream, rose, sage]
	var tiles := [red, slate, brown]
	var doors := [TownHouse.WOOD, Color(0.42, 0.5, 0.44), Color(0.6, 0.35, 0.3), Color(0.4, 0.46, 0.58)]
	var accents := [Color(0.42, 0.5, 0.44), Color(0.62, 0.34, 0.3), Color(0.4, 0.47, 0.6), Color(0.72, 0.6, 0.36)]
	var used := {}
	var number := 0
	# A házsorok: mélység, hol kezdődik, hol végződik.
	for street: Array in [[-590.0, 30.0, 2960.0], [-960.0, -40.0, 2960.0], [-1340.0, 40.0, 2720.0]]:
		var beside: Array = []
		var x: float = street[1]
		while x < street[2]:
			var look := HouseKinds.design(_rng, used, beside)
			var sides := HouseKinds.reach(look)
			var back: float = street[0] + _rng.randf_range(-60, 60)
			var here := x + sides.x
			# Az utcák, az óratorony, a pajta és a szélmalom helye szabad: addig csúszik jobbra, amíg elfér.
			var tries := 0
			while tries < 60 and _is_taken(here - sides.x, here + sides.y, back):
				here += 14.0
				tries += 1
			if tries == 60 or here > street[2]:
				break
			x = here + sides.y + _rng.randf_range(10, 58)
			number += 1
			_plots.append(Rect2(here - sides.x, back - 150.0, sides.x + sides.y, 190.0))
			look.merge({"wall": walls[_rng.randi() % 3], "tile": tiles[_rng.randi() % 3], "door": doors[_rng.randi() % 4], "accent": accents[_rng.randi() % 4], "fine": back > -760.0, "frame_beam": false})
			look.frame_beam = look.timber == "none"
			# Házanként máskor gyújtanak lámpát és fekszenek le.
			row.lights = Vector2(18.3 + fposmod(number * 0.37, 1.3), 21.4 + fposmod(number * 0.83, 4.2))
			var at := Vector3(here, _floor(here, back) - 8.0, back)
			HouseKinds.build(row, _rng, at, look)
			if look.chimney and number % 2 == 0:
				_smoke(at + Vector3(look.chimney_x, HouseKinds.height(look) - 2.0, -60))
			beside.append(look)
			if beside.size() > 3:
				beside.pop_front()
	put(row)
	_yards()


# Útba esne-e egy from és to közé, back mélységbe épített ház.
func _is_taken(from: float, to: float, back: float) -> bool:
	for block: Rect2 in [Rect2(1500, -800, 220, 700), Rect2(2170, -800, 320, 700), Rect2(2440, -1560, 250, 420)]:
		if from < block.end.x and to > block.position.x and back > block.position.y and back < block.end.y:
			return true
	for i in 5:
		if _trail_gap(lerpf(from, to, i / 4.0), back - 60.0) < 14.0 or _trail_gap(lerpf(from, to, i / 4.0), back) < 14.0:
			return true
	return false


# A házak közötti és mögötti udvarok.
func _yards() -> void:
	var ink := SolidMesh.new()
	# Tyúkudvar az utolsó ház után, a kerítés mögött.
	var home := Vector3(2850, _floor(2850, -236) - 2.0, -236)
	# A tyúkok korán fekszenek, a pajtában pedig csak etetéskor ég a lámpa.
	ink.lights = Vector2(18.2, 19.6)
	FarmYard.coop(ink, _rng, home)
	# Pajta és szénaboglyák a bolt és az utolsó ház közötti résben.
	FarmYard.barn(ink, _rng, Vector3(2330, _floor(2330, -520) - 4.0, -520))
	FarmYard.haystack(ink, _rng, Vector3(2256, _floor(2256, -340) - 2.0, -340), 0.8)
	FarmYard.haystack(ink, _rng, Vector3(2440, _floor(2440, -380) - 2.0, -380), 1.0)
	# Veteményes és szárítókötél a házak közötti résekben.
	FarmYard.garden(ink, _rng, Vector3(508, _floor(508, -190), -190), 150)
	FarmYard.washing(ink, _rng, Vector3(1140, _floor(1140, -340), -340), Vector3(1290, _floor(1290, -350), -350))
	FarmYard.hives(ink, Vector3(222, _floor(222, -330), -330) + Vector3(-60, 0, 0))
	FarmYard.garden(ink, _rng, Vector3(3130, _floor(3130, -250), -250), 170)
	FarmYard.washing(ink, _rng, Vector3(1430, _floor(1430, -330), -330), Vector3(1530, _floor(1530, -340), -340))
	# Az udvar körbe van kerítve, hogy a tyúkok ne szökjenek el.
	var pen := [Vector2(2712, -84), Vector2(2712, -340), Vector2(3036, -340), Vector2(3036, -84), Vector2(2712, -84)]
	for i in 4:
		var one: Vector2 = pen[i]
		var two: Vector2 = pen[i + 1]
		TownHouse.fence(ink, Vector3(one.x, _floor(one.x, one.y), one.y), Vector3(two.x, _floor(two.x, two.y), two.y))
	TownHouse.fence(ink, Vector3(430, _floor(430, -300), -300), Vector3(600, _floor(600, -300), -300))
	put(ink, true)

	# A falu alacsony kőfala körben, az erdő felé nyitott kapuval.
	var walls := SolidMesh.new()
	var ring := PackedVector2Array([Vector2(40, -120), Vector2(-60, -420), Vector2(-240, -900), Vector2(-120, -1420), Vector2(300, -1790), Vector2(900, -1880), Vector2(1500, -1840), Vector2(2100, -1880), Vector2(2700, -1760), Vector2(3080, -1420), Vector2(3260, -960), Vector2(3340, -480), Vector2(3240, -120)])
	TownHouse.wall(walls, _rng, ring, 78.0, _floor)
	TownHouse.gate(walls, Vector3(3240, _floor(3240, 0) - 2.0, 0))
	put(walls, true)

	# Szélmalom a domb tetején, forgó vitorlával.
	var hill := Vector3(2560, _floor(2560, -1400) - 10.0, -1400)
	var tower := SolidMesh.new()
	FarmYard.mill(tower, hill)
	put(tower, true)
	var sails := SolidMesh.new()
	FarmYard.mill_sails(sails)
	var wheel := TurningPart.new()
	wheel.mesh = sails.mesh()
	wheel.material_override = _inked
	wheel.position = hill + Vector3(0, 238, 78)
	_scene.add_child(wheel)

	var coats := [Color(0.95, 0.92, 0.86), Color(0.72, 0.45, 0.32), Color(0.95, 0.92, 0.86), Color(0.44, 0.37, 0.38), Color(0.84, 0.6, 0.38), Color(0.95, 0.92, 0.86), Color(0.72, 0.45, 0.32)]
	for i in coats.size():
		var hen := YardHen.new()
		hen.coat = coats[i]
		hen.floor_at = _floor
		# Kettő a kút környékén kószál, a többi a tyúkudvarban.
		var loose := i >= 5
		hen.from = 1500.0 if loose else 2710.0
		hen.to = 1760.0 if loose else 3012.0
		hen.home = NAN if loose else 2800.0
		hen.position = Vector3(_rng.randf_range(hen.from, hen.to), 0, _rng.randf_range(-250, -210) if loose else -122.0 - i * 17.0)
		hen.build(_fine, i)
		add_child(hen.voice)
		_scene.add_child(hen)


# A bolt cégére, ponyvája és a kirakott áru.
func _shop_front(ink: SolidMesh, at: Vector3) -> void:
	for i in 7:
		var stripe := Color(0.72, 0.3, 0.27) if i % 2 == 0 else Color(0.95, 0.91, 0.83)
		ink.prism(PackedVector2Array([Vector2(at.x + 38 + i * 16.0, at.y + 106), Vector2(at.x + 54 + i * 16.0, at.y + 106), Vector2(at.x + 54 + i * 16.0, at.y + 110), Vector2(at.x + 38 + i * 16.0, at.y + 110)]), at.z + 46, at.z, stripe, stripe.darkened(0.08))
		ink.prism(PackedVector2Array([Vector2(at.x + 38 + i * 16.0, at.y + 96), Vector2(at.x + 46 + i * 16.0, at.y + 91), Vector2(at.x + 54 + i * 16.0, at.y + 96), Vector2(at.x + 54 + i * 16.0, at.y + 107), Vector2(at.x + 38 + i * 16.0, at.y + 107)]), at.z + 47, at.z + 44, stripe, stripe.darkened(0.08))
	ink.box(at + Vector3(-34, 104, 8), Vector3(92, 26, 7), Color(0.4, 0.28, 0.21), Color(0.33, 0.22, 0.17))
	_scene.add_child(TownHouse.sign_text(at + Vector3(-34, 117, 12.4), "BOLT", 0.3))
	for i in 3:
		var crate := at + Vector3(66 + i * 38.0, -2, 30)
		ink.box(crate, Vector3(33, 22, 26), TownHouse.WOOD.lightened(0.14), TownHouse.WOOD)
		for k in 7:
			var tone: Color = [Color(0.8, 0.29, 0.24), Color(0.9, 0.68, 0.3), Color(0.5, 0.63, 0.34)][i]
			ink.rock(crate + Vector3(_rng.randf_range(-11, 11), 18, _rng.randf_range(-8, 8)), Vector3(11, 10, 11), tone, _rng, 7, 3)
	TownHouse.barrel(ink, at + Vector3(-92, -2, 22))
	TownHouse.barrel(ink, at + Vector3(-212, -2, 14), 1.15)


func _street() -> void:
	var ink := SolidMesh.new()
	# Városkapu a bal szélen.
	var stone := TownHouse.STONE
	for part: Array in [[-60.0, 96.0], [60.0, -96.0]]:
		ink.box(Vector3(40, -8, part[0]), Vector3(92, 330, 62), stone.darkened(0.02), stone.darkened(0.16))
	for i in 4:
		ink.box(Vector3(8 + i * 22.0, 322, 0), Vector3(12, 22, 186), stone.lightened(0.04), stone.darkened(0.08))
	ink.box(Vector3(40, 236, 0), Vector3(92, 88, 160), stone, stone.darkened(0.12))
	for y: float in [40.0, 130.0, 214.0]:
		ink.box(Vector3(62, y, 0), Vector3(10, 12, 64), TownHouse.WOOD.darkened(0.3), TownHouse.WOOD.darkened(0.4))
	ink.box(Vector3(56, -6, 0), Vector3(12, 244, 62), TownHouse.WOOD.darkened(0.08), TownHouse.WOOD.darkened(0.25))
	for x: float in [520.0, 1080.0, 1440.0, 1800.0, 2380.0]:
		TownHouse.lamp(ink, Vector3(x, _floor(x, -58), -58))
	TownHouse.well(ink, _rng, Vector3(1610, _floor(1610, -150) - 2.0, -150))
	# Gyakorlótér a szalmabábukkal, az óratorony mellett.
	for x: float in [1392.0, 1466.0]:
		TownHouse.dummy(ink, _rng, Vector3(x, _floor(x, -112), -112))
	TownHouse.fence(ink, Vector3(1690, _floor(1690, -120), -120), Vector3(1744, _floor(1744, -120), -120))
	TownHouse.fence(ink, Vector3(160, _floor(160, -88), -88), Vector3(216, _floor(216, -88), -88))
	TownHouse.barrel(ink, Vector3(776, _floor(776, -62) - 2, -62))
	TownHouse.barrel(ink, Vector3(806, _floor(806, -52) - 2, -52), 0.8)
	_bushes(ink, [[450, -96, 30], [812, -120, 34], [1062, -110, 26], [1376, -190, 34], [1880, -170, 40], [2290, -104, 30], [2452, -116, 34]])
	put(ink, true)

	# Macskaköves utca.
	var cobble := SolidMesh.new()
	for i in 1150:
		var x := _rng.randf_range(100, 2420)
		var z := _rng.randf_range(-60, 78)
		var s := _rng.randf_range(9, 17)
		cobble.rock(Vector3(x, _floor(x, z) - 2.6, z), Vector3(s * 1.25, 4.4, s), Color(0.67, 0.62, 0.58).lightened(_rng.randf_range(-0.06, 0.1)), _rng, 7, 2)
	put(cobble)
	var stones := SolidMesh.new()
	_pebbles(stones, 200.0, 3400.0, 60)
	_trail_stones(stones)
	put(stones, true)
	for i in 1500:
		var x := _rng.randf_range(100.0, 3900.0)
		var z := _rng.randf_range(-430.0, 100.0)
		# A macskaköves részen nincs fű.
		if (z > -84.0 and z < 84.0 and x < 2430.0) or (absf(z) < 40.0 and _rng.randf() < 0.8):
			continue
		if _trail_gap(x, z) < 4.0:
			continue
		if z > 84.0:
			z = _land.lip(x, -_land.height_at(x)) - _rng.randf_range(-3, 8)
		_tuft(Vector3(x, _floor(x, z) - 1.0, z), _rng.randf_range(0.45, 1.05))
	for i in 1300:
		_tuft(_bank(_rng.randf_range(-100.0, 3900.0), _rng.randf_range(6.0, 215.0)), _rng.randf_range(0.5, 1.2))
	_sow()
	_far_grass(-200.0, 3700.0, 5200)
	_flowers(120.0, 3280.0, 46, _is_free)
	_shrubs(120.0, 3280.0, 130, _is_free)
