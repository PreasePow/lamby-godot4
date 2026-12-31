extends OutdoorRoom
## Fenyves a város és a tó között. Itt támadta meg Lambyt régen a barnamedve: a tisztáson
## egy öreg fenyő törzsén még látszik a karmolása.

const EAST := 3700.0


func _build() -> void:
	bounds = Rect2(0, -820, EAST, 1420)
	start = Vector2(200, -40)
	exits = {
		"nyugat": {"side": -1.0, "to": "town", "door": "kelet"},
		"kelet": {"side": 1.0, "to": "lake", "door": "nyugat"},
	}
	mood = {
		"sun_angle": Vector3(-48, -40, 0), "shade": Vector4(0.5, 0.6, 0.67, 0), "sun": Vector4(0.42, 0.4, 0.2, 0),
		"mist": Vector4(0.66, 0.76, 0.75, 0), "mist_range": Vector4(13, 48, 0.95, 0),
		"high": Color(0.47, 0.6, 0.64), "middle": Color(0.66, 0.76, 0.75), "low": Color(0.82, 0.88, 0.8),
		"glow": Color(0.98, 0.94, 0.72, 0.55), "cloud": Color(0.86, 0.92, 0.9, 0.3), "light": Vector2(0.22, 0.2),
	}
	_trodden = 0.5
	_prepare(PackedVector2Array([
		Vector2(-700, -70), Vector2(0, -44), Vector2(300, -20), Vector2(560, 6), Vector2(760, 8), Vector2(900, 40),
		Vector2(1060, 92), Vector2(1240, 116), Vector2(1246, 172), Vector2(1420, 178), Vector2(1700, 176), Vector2(1960, 186), Vector2(2200, 232),
		Vector2(2206, 292), Vector2(2380, 296), Vector2(2540, 262), Vector2(2720, 252), Vector2(2900, 290), Vector2(3160, 330), Vector2(3420, 342), Vector2(3700, 348), Vector2(4400, 352),
	]), 33)
	# Ösvények, amelyek a fák között a mélybe vezetnek.
	_trail_tone = Color(0.66, 0.55, 0.42)
	_clearing = 128.0
	_trail([Vector2(430, 0), Vector2(450, -200), Vector2(560, -520), Vector2(500, -900), Vector2(610, -1350), Vector2(540, -2000), Vector2(640, -2900)], 104.0)
	_trail([Vector2(1880, 0), Vector2(1900, -200), Vector2(2010, -520), Vector2(1930, -900), Vector2(2050, -1350), Vector2(1960, -2000), Vector2(2080, -2900)], 108.0)
	_trail([Vector2(2790, 0), Vector2(2780, -200), Vector2(2670, -520), Vector2(2760, -900), Vector2(2640, -1350), Vector2(2740, -2000), Vector2(2620, -2900)], 104.0)
	_meadow(1300.0, -3200.0, 7400.0, 84)
	_woods(1150, -2600.0, 6800.0, -3900.0, func(x: float, z: float) -> float:
		# Tisztás a pálya közepén.
		if z > -640.0 and absf(x - 1690.0) < 250.0 + z * 0.12:
			return 0.0
		# Elöl ritkább, hogy be lehessen látni a mélyébe.
		if z > -520.0 and _rng.randf() < 0.45:
			return 0.0
		return 1.12, Color(0.16, 0.3, 0.3), Color(0.4, 0.56, 0.43))
	_steps()
	_undergrowth()
	for x: float in [380.0, 860.0, 1560.0, 1760.0, 2060.0, 2660.0, 3180.0, 3500.0]:
		_sunray(x, _rng.randf_range(-330.0, -150.0), _rng.randf_range(90.0, 190.0))


# A fák mögött emelkedik a talaj, így az ösvényeket messzire lehet követni.
func _ground_height(x: float, z: float) -> float:
	return super(x, z) + 330.0 * smoothstep(-330.0, -2100.0, z)


# Ferdén beeső fénysugár.
func _sunray(x: float, z: float, wide: float) -> void:
	var plane := QuadMesh.new()
	plane.size = Vector2(wide, 900.0)
	var look := ShaderMaterial.new()
	look.shader = preload("res://shaders/sunray.gdshader")
	var node := MeshInstance3D.new()
	node.mesh = plane
	node.material_override = look
	node.position = Vector3(x, _land.height_at(x) + 330.0, z)
	node.rotation.z = 0.42
	node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_scene.add_child(node)


# Kidőlt fák és kövek, amikre fel lehet ugrani.
func _steps() -> void:
	var ink := SolidMesh.new()
	var bark := Color(0.47, 0.36, 0.3)
	for part: Array in [[Vector2(1010, 2), 190.0, 15.0], [Vector2(2470, 172), 220.0, 17.0], [Vector2(3080, 214), 170.0, 14.0]]:
		var at: Vector2 = part[0]
		var wide: float = part[1]
		var fat: float = part[2]
		platform(at, wide)
		ink.smooth = true
		ink.tube(PackedVector3Array([Vector3(at.x - wide * 0.56, -at.y - fat - 3, -10), Vector3(at.x - wide * 0.2, -at.y - fat, 0), Vector3(at.x + wide * 0.2, -at.y - fat, 2), Vector3(at.x + wide * 0.56, -at.y - fat - 2, 8)]),
			PackedFloat32Array([fat * 1.05, fat, fat * 0.97, fat * 0.9]), bark, bark.lightened(0.08), 11)
		for end: float in [-1.0, 1.0]:
			var tip := Vector3(at.x + end * (wide * 0.56 + 0.4), -at.y - fat - (3 if end < 0.0 else 2), -10 if end < 0.0 else 8)
			ink.tube(PackedVector3Array([tip, tip + Vector3(end * 1.8, 0, 0)]), PackedFloat32Array([fat * 0.86, fat * 0.84]), Color(0.84, 0.69, 0.5), Color(0.84, 0.69, 0.5), 11)
		ink.smooth = false
		# Moha a tetején, és ágcsonkok.
		for k in 7:
			var x := at.x + _rng.randf_range(-0.48, 0.48) * wide
			ink.rock(Vector3(x, -at.y - 3.4, _rng.randf_range(-9, 9)), Vector3(26, 4.6, 17), MOSS.lerp(GRASS, _rng.randf()), _rng, 8, 2)
		for k in 3:
			var x := at.x + (k - 1) * wide * 0.3
			ink.tube(PackedVector3Array([Vector3(x, -at.y - fat, -fat * 0.6), Vector3(x + 8, -at.y - fat + 10, -fat - 16)]), PackedFloat32Array([4, 2.4]), bark.darkened(0.1), bark, 6)
		# Kövek tartják a két végét.
		for end: float in [-0.44, 0.44]:
			var x := at.x + end * wide
			var floor_y := _land.height_at(x)
			ink.rock(Vector3(x, floor_y - 8, -34), Vector3(70, -at.y - fat * 2.0 - floor_y + 26, 66), ROCK.lightened(0.03), _rng, 9, 5)
	# A két földlépcső oldala kiálló, mohás kövekből van, nem simára vágott gyep.
	var chips := RandomNumberGenerator.new()
	chips.seed = 12
	for edge: Vector3 in [Vector3(1246, -172, 56), Vector3(2206, -292, 60)]:
		for z: float in [84.0, 62.0, 40.0, 24.0, -26.0, -48.0, -72.0, -98.0]:
			var high := edge.z * chips.randf_range(0.62, 0.98)
			var foot := Vector3(edge.x + chips.randf_range(-3, 5), edge.y - 6.0, z)
			ink.rock(foot, Vector3(chips.randf_range(24, 34), high, chips.randf_range(26, 34)), ROCK.lerp(MOSS, chips.randf_range(0.0, 0.3)), chips, 8, 4)
			if chips.randf() < 0.6:
				ink.rock(foot + Vector3(chips.randf_range(12, 22), 0, chips.randf_range(-6, 6)), Vector3(18, high * 0.36, 16), ROCK.lightened(0.05), chips, 7, 3)
	# Az öreg fenyő a tisztáson, a medve karmolásával.
	var trunk := Vector3(1700, _floor(1700, -120) - 8.0, -120)
	var own := RandomNumberGenerator.new()
	own.seed = 8
	SpruceTree.stem(ink, PackedVector3Array([trunk, trunk + Vector3(2, 40, 0), trunk + Vector3(6, 210, 0), trunk + Vector3(2, 700, 0)]), PackedFloat32Array([66, 46, 38, 26]), trunk.y + 330.0, 190, own)
	for k in 4:
		var x := -21.0 + k * 13.0
		var from := trunk + Vector3(x + 13, 176 - k * 4.0, 38.0 - absf(x) * 0.28)
		var to := trunk + Vector3(x - 10, 98 - k * 5.0, 43.0 - absf(x) * 0.28)
		ink.tube(PackedVector3Array([from, from.lerp(to, 0.35) + Vector3(-2, 0, 2.6), from.lerp(to, 0.7) + Vector3(-1, 0, 2.6), to]), PackedFloat32Array([0.6, 3.8, 3.2, 0.5]), Color(0.9, 0.75, 0.55), Color(0.86, 0.68, 0.48), 5)
	# Kis útjelzők, ahol az ösvények befordulnak a fák közé.
	for x: float in [346.0, 1812.0, 2872.0]:
		sign_post(ink, Vector3(x, _floor(x, -74) - 4.0, -74), "Earon völgyéből\nkifele")
	put(ink, true)
	# Sűrű lombja fölül.
	var crown := SolidMesh.new()
	crown.spruce(720.0, Color(0.15, 0.29, 0.29), Color(0.38, 0.54, 0.42), _rng, 0.36, 14)
	var tree: Array[Transform3D] = [Transform3D(Basis.IDENTITY.scaled(Vector3(1.25, 1.0, 1.25)), trunk)]
	_shadows(crown, tree)
	var leaves := SolidMesh.new()
	SpruceTree.grove.lock()
	SpruceTree.grow(leaves, 720.0, Color(0.15, 0.29, 0.29), Color(0.38, 0.54, 0.42), own, 0.44, 0.2)
	scatter(leaves, tree, PackedColorArray(), false, false, SpruceTree.look())
	SpruceTree.grove.unlock()


func _undergrowth() -> void:
	_grass(-600.0, 4300.0, 0.62)
	_sow()
	_far_grass(-300.0, 4000.0, 3600)
	_flowers(100.0, 3650.0, 34)
	_shrubs(60.0, 3650.0, 150)
	# Innen ugyanaz a véletlensor, mint korábban, hogy a páfrányok és gombák a helyükön maradjanak.
	_rng.state = 393655969831186712
	# Páfrányok.
	var fern := SolidMesh.new()
	fern.sway(0.0, 40.0, 2.0)
	for i in 9:
		var a := TAU * i / 9.0 + 0.2
		var out := Vector3(cos(a), 0, sin(a) * 0.8)
		var side := Vector3(-sin(a), 0, cos(a) * 0.8)
		var spine := [Vector3.ZERO, out * 14 + Vector3(0, 21, 0), out * 30 + Vector3(0, 27, 0), out * 45 + Vector3(0, 17, 0)]
		var wide := [1.5, 8.0, 6.5, 0.4]
		for k in 3:
			var low: Vector3 = spine[k]
			var high: Vector3 = spine[k + 1]
			var ca := Color(0.27, 0.44, 0.3).lerp(Color(0.52, 0.68, 0.42), k / 3.0)
			var cb := Color(0.27, 0.44, 0.3).lerp(Color(0.52, 0.68, 0.42), (k + 1) / 3.0)
			fern.quad(low + side * wide[k], low - side * wide[k], high - side * wide[k + 1], high + side * wide[k + 1], ca, ca, cb, cb)
			fern.quad(low - side * wide[k], low + side * wide[k], high + side * wide[k + 1], high - side * wide[k + 1], ca, ca, cb, cb)
	var beds: Array[Transform3D] = []
	for i in 210:
		var x := _rng.randf_range(-400, 4100)
		var z := _rng.randf_range(-420, -58) if i % 4 > 0 else _rng.randf_range(56, 82)
		if _trail_gap(x, z) < 26.0:
			continue
		beds.append(Transform3D(Basis(Vector3.UP, _rng.randf() * TAU).scaled(Vector3.ONE * _rng.randf_range(0.6, 1.25)), Vector3(x, _floor(x, z) - 1.0, z)))
	scatter(fern, beds, PackedColorArray(), false, true)
	var brush := SolidMesh.new()
	_mushrooms(brush, 60, 3600, 46)
	put(brush, true)
	var stones := SolidMesh.new()
	_pebbles(stones, -300.0, 4000.0, 130)
	_trail_stones(stones, 120.0)
	# A két kis letörés sziklás.
	for step: Vector2 in [Vector2(1243, 116), Vector2(2203, 232)]:
		for k in 9:
			var s := _rng.randf_range(24, 46)
			stones.rock(Vector3(step.x - s * 0.55, -step.y - 62, 78 - k * 22.0), Vector3(s, _rng.randf_range(48, 60), s * 0.9), ROCK.lerp(SOIL, 0.25).lightened(_rng.randf_range(0.0, 0.1)), _rng, 9, 4)
	put(stones, true)
