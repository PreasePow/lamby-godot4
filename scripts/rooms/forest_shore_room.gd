extends WoodlandRoom
## A tó felőli erdőszél, a negyedik szoba: ritkuló fák, nagy sziklák, a végén kinyílik az ég a hegyek fölött.


func _build() -> void:
	_east = 3300.0
	_ways("forest", "kelet", "lake", "nyugat")
	mood = {
		"sun_angle": Vector3(-43, -36, 0), "shade": Vector4(0.55, 0.63, 0.74, 0), "sun": Vector4(0.44, 0.37, 0.19, 0),
		"mist": Vector4(0.75, 0.8, 0.81, 0), "mist_range": Vector4(13.6, 70, 0.93, 0),
		"high": Color(0.39, 0.53, 0.68), "middle": Color(0.7, 0.77, 0.8), "low": Color(0.94, 0.87, 0.74),
		"glow": Color(1.0, 0.9, 0.7, 0.62), "cloud": Color(0.97, 0.96, 0.94, 0.65), "light": Vector2(0.14, 0.3),
	}
	_rise = Vector2(330, 60)
	_wear = Vector2(0.5, 0.62)
	_chance.seed = 23
	_prepare(PackedVector2Array([
		Vector2(-700, -44), Vector2(0, -26), Vector2(220, -12), Vector2(420, 16), Vector2(560, 52), Vector2(566, 114), Vector2(820, 130), Vector2(1040, 118), Vector2(1240, 96),
		Vector2(1420, 90), Vector2(1426, 30), Vector2(1620, 20), Vector2(1800, 32), Vector2(1980, 66), Vector2(2130, 84), Vector2(2136, 142), Vector2(2360, 150), Vector2(2600, 140),
		Vector2(2900, 128), Vector2(3300, 142), Vector2(4000, 164),
	]), 63)
	_meadow(1300.0, -3200.0, 7000.0, 84)
	_peaks(-6000.0, 12000.0)
	_crags()
	sign_post(_things, Vector3(330, _floor(330, -76) - 4.0, -76), "A tó\nfelé")
	_take(330, -76, 60)
	_perch(930, 62, 118)
	_perch(1112, 22, 128)
	_rocks(760, -240, 210, 6)
	_uprooted(Vector2(1730, -126), Vector2(1470, -300), 70)
	_log(Vector2(2440, 70), 210.0, 16.0)
	ForestThings.snag(_things, _chance, Vector3(2010, _floor(2010, -170) - 6.0, -170), 27, 290)
	_take(2010, -170, 46)
	_stump(2290, -130, 26, 40, false)
	_fallen(Vector2(2620, -240), Vector2(2860, -200), 19, Vector2(-45, 0))
	_rocks(2960, -150, 130, 5)
	_rocks(2560, -620, 220, 5)
	_thicket(Vector2(2720, -400), Vector2(240, 90), 18, 130)
	_trees(720, func(x: float, z: float) -> float:
		# Jobbra ritkul: csoportok maradnak, köztük kilátni a hegyekre.
		var thin := smoothstep(900.0, 2500.0, x)
		if z > -520.0 and _rng.randf() < 0.4 or _rng.randf() < thin * 0.45:
			return 0.0
		if thin > 0.0 and _spot.get_noise_2d(x * 1.2, z * 1.2) < lerpf(-0.6, 0.16, thin):
			return 0.0
		return lerpf(1.14, 0.9, thin))
	_sunrays([420.0, 1330.0, 1900.0] as Array[float])
	_finish({"grass": 0.66, "far": 2800, "flowers": 38, "shrubs": 130, "ferns": 100, "mushrooms": 18, "stones": 150})
