extends WoodlandRoom
## Fenyves a falu és a tó között, a harmadik szoba. Itt támadta meg Lambyt régen a barnamedve: a tisztáson
## egy öreg fenyő törzsén még látszik a karmolása. A fa mellől ösvény visz föl a dombra.

# Az ösvény torkolata és a domb teteje.
const MOUTH := 3060.0
const CREST := -960.0


func _build() -> void:
	_ways("forest_deep", "kelet", "forest_shore", "nyugat")
	mood = {
		"sun_angle": Vector3(-48, -40, 0), "shade": Vector4(0.5, 0.6, 0.67, 0), "sun": Vector4(0.42, 0.4, 0.2, 0),
		"mist": Vector4(0.66, 0.76, 0.75, 0), "mist_range": Vector4(13, 48, 0.95, 0),
		"high": Color(0.47, 0.6, 0.64), "middle": Color(0.66, 0.76, 0.75), "low": Color(0.82, 0.88, 0.8),
		"glow": Color(0.98, 0.94, 0.72, 0.55), "cloud": Color(0.86, 0.92, 0.9, 0.3), "light": Vector2(0.22, 0.2),
	}
	_chance.seed = 12
	_prepare(PackedVector2Array([
		Vector2(-700, -70), Vector2(0, -44), Vector2(300, -20), Vector2(560, 6), Vector2(760, 8), Vector2(900, 40),
		Vector2(1060, 92), Vector2(1240, 116), Vector2(1246, 172), Vector2(1420, 178), Vector2(1700, 176), Vector2(1960, 186), Vector2(2200, 232),
		Vector2(2206, 292), Vector2(2380, 296), Vector2(2540, 280), Vector2(2720, 270), Vector2(2900, 272), Vector2(3200, 274), Vector2(3340, 286), Vector2(3500, 304), Vector2(3700, 312), Vector2(4400, 320),
	]), 33)
	_trail_tone = Color(0.66, 0.55, 0.42)
	_clearing = 128.0
	var way: Array[Vector2] = [Vector2(MOUTH, 0), Vector2(MOUTH + 6, -170), Vector2(MOUTH + 78, -400), Vector2(MOUTH + 16, -640), Vector2(MOUTH + 62, -860), Vector2(MOUTH + 40, -1050), Vector2(MOUTH + 90, -1500)]
	_trail(way, 104.0)
	var path := PackedVector2Array()
	for spot in _trails[0]:
		if spot.y > CREST:
			path.append(spot)
	doors.append({"x": MOUTH, "y": 273.0, "name": "osveny", "to": "dig", "door": "nyugat", "words": "FÖLMEGYEK", "path": path, "high": 104.0, "deep": -20.0})
	_detailed = Rect2(2640, -1360, 900, 1040)
	_meadow(1300.0, -3200.0, 7400.0, 84)
	_crags()
	for step: Array in [[Vector2(1010, 2), 190.0, 15.0], [Vector2(2470, 194), 220.0, 17.0], [Vector2(3500, 230), 180.0, 14.0]]:
		_log(step[0], step[1], step[2])
	sign_post(_things, Vector3(400, _floor(400, -74) - 4.0, -74), "A tó\nfelé")
	_take(400, -74, 60)
	_rocks(1700, -150, 140, 5)
	_fallen(Vector2(1880, -200), Vector2(2130, -150), 20)
	_stump(1500, -120, 28, 42, false)
	_rocks(2620, -260, 130, 4)
	_rocks(3290, -330, 110, 4)
	_old_pine(2884.0)
	_young([Vector3(1930, -245, 84), Vector3(2040, -225, 110), Vector3(1570, -190, 96), Vector3(3230, -150, 92), Vector3(3270, -205, 130)] as Array[Vector3])
	_trees(1050, func(x: float, z: float) -> float:
		# Tisztás az öreg fenyő és az ösvény torkolata körül.
		if z > -700.0 and absf(x - 3000.0) < 270.0 + z * 0.16:
			return 0.0
		# Elöl ritkább, hogy be lehessen látni a mélyébe.
		if z > -520.0 and _rng.randf() < 0.42 or z < CREST and z > -2300.0 and _trail_gap(x, z) < 190.0:
			return 0.0
		return 1.12)
	_sunrays([380.0, 860.0, 1560.0, 2560.0, 3130.0] as Array[float])
	_finish({"grass": 0.6, "far": 2700, "flowers": 26, "shrubs": 120, "ferns": 190, "mushrooms": 40, "stones": 110})


# Az ösvény dombja: a torkolat mögött emelkedik, a tetején túl visszalejt.
func _ground_height(x: float, z: float) -> float:
	var wide := exp(-pow((x - MOUTH - 40.0) / 820.0, 2.0))
	return super(x, z) + 215.0 * wide * smoothstep(-330.0, CREST, z) * (1.0 - 0.8 * smoothstep(CREST - 60.0, -1700.0, z))


# Az öreg fenyő a tisztáson, a medve karmolásával.
func _old_pine(x: float) -> void:
	var trunk := Vector3(x, _floor(x, -120) - 8.0, -120)
	_take(x, -120, 96)
	var own := RandomNumberGenerator.new()
	own.seed = 8
	SpruceTree.stem(_things, PackedVector3Array([trunk, trunk + Vector3(2, 40, 0), trunk + Vector3(6, 210, 0), trunk + Vector3(2, 700, 0)]), PackedFloat32Array([66, 46, 38, 26]), trunk.y + 330.0, 190, own)
	for k in 4:
		var side := -21.0 + k * 13.0
		var from := trunk + Vector3(side + 13, 176 - k * 4.0, 38.0 - absf(side) * 0.28)
		var to := trunk + Vector3(side - 10, 98 - k * 5.0, 43.0 - absf(side) * 0.28)
		_things.tube(PackedVector3Array([from, from.lerp(to, 0.35) + Vector3(-2, 0, 2.6), from.lerp(to, 0.7) + Vector3(-1, 0, 2.6), to]), PackedFloat32Array([0.6, 3.8, 3.2, 0.5]), Color(0.9, 0.75, 0.55), Color(0.86, 0.68, 0.48), 5)
	# Sűrű lombja fölül.
	var crown := SolidMesh.new()
	crown.spruce(720.0, DARK, LIGHT, _rng, 0.36, 9, 9)
	var tree: Array[Transform3D] = [Transform3D(Basis.IDENTITY.scaled(Vector3(1.25, 1.0, 1.25)), trunk)]
	_shadows(crown, tree)
	var leaves := SolidMesh.new()
	SpruceTree.grove.lock()
	SpruceTree.grow(leaves, 720.0, DARK, LIGHT, own, 0.44, 0.2)
	scatter(leaves, tree, PackedColorArray(), false, false, SpruceTree.look())
	SpruceTree.grove.unlock()
