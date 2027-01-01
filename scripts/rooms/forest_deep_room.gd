extends WoodlandRoom
## Az erdő sűrűje, a második szoba: hatalmas öreg fenyők, köd, mohás sziklák, és egy patak, amin kőhíd visz át.

# A patak medre a járható vonalon (x), és a vize a meder fölött.
const BED := Vector2(1668, 1836)
const WATER := 13.0


func _build() -> void:
	_east = 3700.0
	_ways("forest_edge", "kelet", "forest", "nyugat")
	mood = {
		"sun_angle": Vector3(-54, -40, 0), "shade": Vector4(0.42, 0.52, 0.6, 0), "sun": Vector4(0.38, 0.38, 0.2, 0),
		"mist": Vector4(0.56, 0.68, 0.68, 0), "mist_range": Vector4(12.6, 38, 0.97, 0),
		"high": Color(0.42, 0.55, 0.59), "middle": Color(0.56, 0.68, 0.68), "low": Color(0.68, 0.78, 0.72),
		"glow": Color(0.86, 0.9, 0.7, 0.4), "cloud": Color(0.8, 0.88, 0.86, 0.2), "light": Vector2(0.24, 0.14),
	}
	_rise = Vector2(330, 460)
	_wear = Vector2(0.5, 0.34)
	_chance.seed = 77
	_prepare(PackedVector2Array([
		Vector2(-700, -52), Vector2(0, -32), Vector2(260, -16), Vector2(500, 8), Vector2(506, 72), Vector2(700, 84), Vector2(900, 80), Vector2(906, 18),
		Vector2(1080, 10), Vector2(1260, 24), Vector2(1420, 62), Vector2(1560, 98), Vector2(1640, 118), Vector2(1682, 196), Vector2(1720, 206), Vector2(1784, 206), Vector2(1820, 196), Vector2(1862, 118),
		Vector2(1980, 102), Vector2(2220, 84), Vector2(2226, 22), Vector2(2420, 12), Vector2(2610, 18), Vector2(2616, -42), Vector2(2780, -52), Vector2(2930, -46), Vector2(2936, 16),
		Vector2(3120, 32), Vector2(3320, 22), Vector2(3700, 34), Vector2(4400, 44),
	]), 87)
	# A meder partja lankás, nem letörés; fölötte a híd a járható felszín.
	_drops = PackedInt32Array(Array(_drops).filter(func(i: int) -> bool: return _land.line[i].x < 1600.0 or _land.line[i].x > 1900.0))
	ground(PackedVector2Array([Vector2(1640, 118), Vector2(1862, 118)]))
	_detailed = Rect2(1250, -1500, 1000, 1180)
	_meadow(1300.0, -3200.0, 7400.0, 84)
	_crags()
	_brook()
	_perch(715, 18, 100)
	_uprooted(Vector2(1240, -140), Vector2(1010, -350), 84)
	_rocks(360, -170, 150, 5)
	_rocks(2090, -190, 170, 6)
	_rocks(2480, -330, 200, 5)
	_fallen(Vector2(2700, -190), Vector2(2380, -210), 24, Vector2(0, 45))
	_log(Vector2(3180, -44), 210.0, 17.0)
	_stump(150, -150, 30, 60, false)
	_stump(3010, -120, 34, 46, false)
	ForestThings.snag(_things, _chance, Vector3(3440, _floor(3440, -150) - 6.0, -150), 30, 330)
	_take(3440, -150, 50)
	# A holt törzsön és a tuskók mellett új fenyők kelnek.
	_young([Vector3(2430, -262, 90), Vector3(2520, -258, 64), Vector3(2640, -262, 104), Vector3(3080, -170, 88), Vector3(980, -230, 96), Vector3(890, -190, 62)] as Array[Vector3])
	_trees(1300, func(x: float, z: float) -> float:
		if absf(x - _bend(z) - 1750.0) < 150.0 or z > -520.0 and _rng.randf() < 0.36:
			return 0.0
		# Néhány óriás a sűrűben.
		return 1.5 if _rng.randf() < 0.22 else 1.14)
	_sunrays([620.0, 1700.0, 1800.0, 2850.0] as Array[float])
	_finish({"grass": 0.5, "far": 2300, "flowers": 8, "shrubs": 90, "ferns": 300, "mushrooms": 70, "stones": 110})


# A patak kanyarog a mélyben: ennyivel tolódik el a medre oldalra.
func _bend(z: float) -> float:
	var away := maxf(0.0, -z + BACK)
	return sin(away * 0.0052) * minf(130.0, away * 0.22) + away * 0.1


func _ground_height(x: float, z: float) -> float:
	# A járható vonal hátrafelé is folytatódik; a patak környékén a kanyarral együtt tolódik.
	var near := 1.0 - smoothstep(180.0, 420.0, absf(x - _bend(z) - 1750.0))
	return super(x, z) + near * (_land.height_at(x - _bend(z)) - _land.height_at(x))


func _brook() -> void:
	# Kőhíd: két hosszú lap, középen egy kőpilléren.
	for part: Array in [[1696.0, 122.0], [1808.0, 122.0]]:
		ForestThings.boulder(_things, _chance, Vector3(part[0], -118.0, -4), Vector3(part[1], 21, 118), ROCK.lightened(0.05), MOSS.lerp(ROCK, 0.35), 12)
	ForestThings.boulder(_things, _chance, Vector3(1752, -136.0, -6), Vector3(34, 84, 92), ROCK.darkened(0.04), ROCK, 9)
	# Víz: a mélyből a híd alatt át a szoba elejéig, ott lezúdul a parton.
	var tool := SurfaceTool.new()
	tool.begin(Mesh.PRIMITIVE_TRIANGLES)
	var rows: Array = []
	var walked := 0.0
	var z := -1500.0
	while z < 86.0:
		var shift := _bend(z) if z < BACK else 0.0
		var level := (_ground_height(1750.0 + shift, z) if z < BACK else -206.0) + WATER
		rows.append([Vector3(BED.x + shift, level, z), Vector3(BED.y + shift, level, z), 0.12 + 0.5 * smoothstep(-500.0, -900.0, z)])
		z += 58.0
	for down: float in [2.0, 14.0, 30.0, 60.0, 100.0, 150.0, 210.0, 280.0, 360.0, 450.0]:
		var left := _bank(1712.0, down)
		var right := _bank(1792.0, down)
		var fat := 5.0 + WATER * exp(-down * 0.05)
		var level := minf(left.y, right.y) + fat
		var out := maxf(left.z, right.z) + 5.0
		var thin := lerpf(0.0, 26.0, minf(1.0, down / 60.0))
		rows.append([Vector3(BED.x + thin, level, out), Vector3(BED.y - thin, level, out), minf(1.0, 0.3 + down * 0.012)])
	for i in rows.size():
		if i > 0:
			walked += (rows[i][0] as Vector3).distance_to(rows[i - 1][0])
		for k in 3:
			tool.set_uv(Vector2(k - 1.0, walked))
			tool.set_uv2(Vector2(rows[i][2], 0))
			tool.add_vertex((rows[i][0] as Vector3).lerp(rows[i][1], k * 0.5))
	for i in rows.size() - 1:
		for k in 2:
			var a := i * 3 + k
			for n: int in [a, a + 1, a + 4, a, a + 4, a + 3]:
				tool.add_index(n)
	var look := ShaderMaterial.new()
	look.shader = BROOK
	look.set_shader_parameter("noise_map", NOISE)
	var node := MeshInstance3D.new()
	node.mesh = tool.commit()
	node.material_override = look
	node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_scene.add_child(node)
	# Kövek a mederben és a két partján.
	for i in 44:
		var deep := 70.0 - 1250.0 * pow(i / 43.0, 1.3)
		var side := -1.0 if i % 2 == 0 else 1.0
		var middle := 1752.0 + (_bend(deep) if deep < BACK else 0.0)
		var s := _chance.randf_range(18, 40) * (1.0 if deep > -400.0 else 1.5)
		var x := middle + side * (_chance.randf_range(62, 92) if i % 5 > 0 else _chance.randf_range(10, 34))
		var low := _floor(x, deep)
		if absf(deep) < 75.0 and i % 5 == 0:
			continue
		_things.rock(Vector3(x, low - s * 0.25, deep), Vector3(s * 1.3, s * 0.95, s), ROCK.lerp(MOSS, _chance.randf_range(0.0, 0.35)), _chance, 8, 3)
	for down: float in [40.0, 95.0, 165.0, 240.0]:
		for side: float in [-1.0, 1.0]:
			var s := _chance.randf_range(24, 44)
			_things.rock(_bank(1752.0 + side * (_chance.randf_range(50, 66)), down) - Vector3(0, s * 0.4, s * 0.25), Vector3(s * 1.3, s, s), ROCK.lerp(MOSS, _chance.randf_range(0.0, 0.3)), _chance, 8, 3)
	for deep in range(100, -1500, -90):
		_take(1752.0 + (_bend(deep) if deep < BACK else 0.0), deep, 92.0)


# A híd fölött a teteje a talaj.
func floor_height(x: float, z: float) -> float:
	return -118.0 if absf(z) < 56.0 and x > 1640.0 and x < 1862.0 else super(x, z)
