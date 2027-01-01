extends WoodlandRoom
## Az erdő széle, a falu felől az első szoba: világos, füves, tuskókkal, farakással és egy fiatalossal.


func _build() -> void:
	_east = 3500.0
	_ways("town", "kelet", "forest_deep", "nyugat")
	mood = {
		"sun_angle": Vector3(-42, -39, 0), "shade": Vector4(0.57, 0.64, 0.72, 0), "sun": Vector4(0.45, 0.39, 0.2, 0),
		"mist": Vector4(0.78, 0.82, 0.78, 0), "mist_range": Vector4(14, 66, 0.92, 0),
		"high": Color(0.44, 0.59, 0.7), "middle": Color(0.75, 0.81, 0.8), "low": Color(0.92, 0.88, 0.75),
		"glow": Color(0.99, 0.91, 0.68, 0.62), "cloud": Color(0.95, 0.95, 0.92, 0.55), "light": Vector2(0.18, 0.32),
	}
	_rise = Vector2(170, 330)
	_wear = Vector2(0.88, 0.5)
	_chance.seed = 41
	_prepare(PackedVector2Array([
		Vector2(-700, -66), Vector2(0, -24), Vector2(340, -4), Vector2(620, 14), Vector2(860, 16), Vector2(1010, -8), Vector2(1180, -38), Vector2(1350, -44),
		Vector2(1356, 20), Vector2(1560, 32), Vector2(1800, 20), Vector2(2060, 26), Vector2(2066, -36), Vector2(2260, -46), Vector2(2480, -40), Vector2(2700, -10),
		Vector2(2900, 24), Vector2(3160, 44), Vector2(3500, 50), Vector2(4200, 62),
	]), 51)
	_meadow(1300.0, -3200.0, 7200.0, 84)
	_peaks(-7000.0, 7000.0)
	_crags()
	# A falu felől még kerítés kíséri az utat.
	var fence := [Vector2(-420, -84), Vector2(-150, -88), Vector2(120, -92), Vector2(330, -118)]
	for i in fence.size() - 1:
		var a: Vector2 = fence[i]
		var b: Vector2 = fence[i + 1]
		TownHouse.fence(_things, Vector3(a.x, _floor(a.x, a.y), a.y), Vector3(b.x, _floor(b.x, b.y), b.y))
		for k in 5:
			var at := a.lerp(b, k / 4.0)
			_take(at.x, at.y, 26.0)
	sign_post(_things, Vector3(500, _floor(500, -74) - 4.0, -74), "Earon völgyéből\nkifele")
	_take(500, -74, 60)
	# Irtás: fűrészelt tuskók és farakás.
	ForestThings.woodpile(_things, _chance, Vector3(980, _floor(980, -120) - 4.0, -104), 3)
	_take(980, -140, 84)
	_stump(745, -96, 21, 30)
	_stump(1165, -118, 25, 34)
	_stump(1262, -240, 22, 28)
	_stump(820, -300, 24, 32)
	_fallen(Vector2(560, -330), Vector2(730, -390), 15)
	_perch(1720, -46, 108)
	_rocks(2170, -170, 120, 5)
	_rocks(3330, -150, 150, 6)
	_log(Vector2(2860, -52), 200.0, 15.0)
	_uprooted(Vector2(2520, -128), Vector2(2800, -330), 58, Vector2(75, 0))
	_thicket(Vector2(1890, -190), Vector2(300, 130), 34, 150)
	_thicket(Vector2(1480, -330), Vector2(150, 110), 14, 120)
	_trees(760, func(x: float, z: float) -> float:
		# A falu felől ritkás rét, befelé sűrűsödik; a fiatalos fölött nyitott az ég.
		var dense := smoothstep(200.0, 3000.0, x - z * 0.2)
		if z > -560.0 and (x < 1420.0 or absf(x - 1860.0) < 380.0) or _rng.randf() > 0.3 + 0.7 * dense:
			return 0.0
		if _spot.get_noise_2d(x * 1.3, z * 1.3) < lerpf(0.1, -0.4, dense):
			return 0.0
		return lerpf(0.86, 1.12, dense))
	_sunrays([1500.0, 2420.0, 3060.0] as Array[float])
	_finish({"grass": 0.66, "far": 2700, "flowers": 44, "shrubs": 120, "ferns": 90, "mushrooms": 16, "stones": 90})
