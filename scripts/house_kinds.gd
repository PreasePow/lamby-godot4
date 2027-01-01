class_name HouseKinds
extends RefCounted
## Házak összerakva részekből: alap, törzs, favázminta, ablakok, padlás, kiegészítő (torony, szárny, erkély...).
## A design() minden házhoz új összeállítást választ, ezért nincs két egyforma forma a faluban.
## Az at mindig az eleje közepének az alja, képpontban.

const STONE := TownHouse.STONE
const WOOD := TownHouse.WOOD

# A választható részek. A nevük az, amit építenek.
const BODIES: Array[String] = ["gable", "long", "jetty", "gable", "gable"]
const TIMBERS: Array[String] = ["none", "grid", "cross", "brace", "studs", "brick"]
const PANES: Array[String] = ["pair", "three", "wide", "floors", "middle", "mixed"]
const ATTICS: Array[String] = ["arch", "gable", "round", "twins", "hatch"]
const EXTRAS: Array[String] = ["none", "tower", "wing", "balcony", "canopy", "stack", "shed", "ivy"]
# A bejárati lépcső szélessége.
const STAIR := 66.0
# A kiugró emeletű házak földszintjének a magassága.
const JETTY := 100.0
const TRIMS: Array[String] = ["none", "shutters", "boxes"]


## Új ház terve. A used a már felhasznált összeállítások, a beside az előző néhány ház terve.
static func design(rng: RandomNumberGenerator, used: Dictionary, beside: Array) -> Dictionary:
	var look := {}
	for attempt in 60:
		look = {
			"body": BODIES[rng.randi() % BODIES.size()], "timber": TIMBERS[rng.randi() % TIMBERS.size()],
			"panes": PANES[rng.randi() % PANES.size()], "attic": ATTICS[rng.randi() % ATTICS.size()],
			"extra": EXTRAS[rng.randi() % EXTRAS.size()], "trim": TRIMS[rng.randi() % TRIMS.size()],
			"base": [0.0, 0.0, 32.0, 46.0, 60.0][rng.randi() % 5], "side": -1.0 if rng.randf() < 0.5 else 1.0,
			"frame": "arch" if rng.randf() < 0.5 else "square", "lean": [-1.0, 0.0, 0.0, 1.0][rng.randi() % 4],
		}
		var key := "%s %s %s %s %s" % [look.body, look.timber, look.panes, look.extra, look.base > 0.0]
		if used.has(key):
			continue
		# A szomszédok törzse és kiegészítője se legyen egyszerre azonos.
		if beside.any(func(other: Dictionary) -> bool: return other.extra == look.extra or (other.body == look.body and other.timber == look.timber)):
			continue
		used[key] = true
		break
	look.w = rng.randf_range(132, 172)
	look.h = rng.randf_range(160, 196) if look.panes == "floors" else rng.randf_range(100, 136)
	look.roof = [rng.randf_range(92, 112), rng.randf_range(124, 146), rng.randf_range(158, 182)][rng.randi() % 3]
	look.shift = look.lean * rng.randf_range(20, 42)
	look.deep = 130.0
	if look.body == "long":
		look.w = rng.randf_range(176, 236)
		look.tall = rng.randf_range(124, 136)
		look.dormers = rng.randi() % 4
	elif look.extra in ["tower", "wing"]:
		look.w = rng.randf_range(124, 142)
	look.chimney = rng.randf() < 0.45 and look.extra != "stack"
	look.chimney_x = look.w * (0.24 if rng.randf() < 0.5 else -0.24)
	return look


## Milyen messzire nyúlik balra (x) és jobbra (y) a közepétől.
static func reach(look: Dictionary) -> Vector2:
	var half: float = look.w * 0.5 + 14.0
	var more: float = {"tower": 46.0, "wing": look.w * 0.56, "stack": 26.0, "shed": 58.0}.get(look.extra, 0.0) if look.body != "long" else 0.0
	return Vector2(half + (more if look.side < 0.0 else 0.0), half + (more if look.side > 0.0 else 0.0))


## Hol van a kémény teteje a ház aljához képest: innen száll a füst.
static func smoke_spot(look: Dictionary) -> Vector3:
	if look.body == "long":
		return Vector3(look.chimney_x, height(look) + 58.0, -75.0)
	return Vector3(look.chimney_x, float(look.base) + (JETTY if look.body == "jetty" else 0.0) + TownHouse.chimney_span(look).y + 12.0, -float(look.deep) * 0.45 + (20.0 if look.body == "jetty" else 0.0))


## Milyen magasan van a gerince az alapja fölött.
static func height(look: Dictionary) -> float:
	return look.base + (float(look.get("tall", 128.0)) + minf(look.roof, 118.0) if look.body == "long" else look.h + look.roof + (JETTY if look.body == "jetty" else 0.0))


static func build(ink: SolidMesh, rng: RandomNumberGenerator, at: Vector3, look: Dictionary) -> void:
	var door_x: float = look.get("door_x", door_at(look))
	var stand := at
	_drain(look, at, door_x)
	if look.base > 0.0:
		_plinth(ink, rng, at, look, door_x)
		stand += Vector3(0, look.base, 0)
	if look.body == "long":
		_long(ink, rng, stand, look, door_x)
		return
	_arrange(look, door_x)
	var wall_at := stand
	if look.body == "jetty":
		wall_at = _ground_floor(ink, rng, stand, look, door_x)
	TownHouse.shell(ink, rng, wall_at, look)
	_timber(ink, wall_at, look)
	_openings(ink, rng, wall_at, look)
	_attic(ink, wall_at, look)
	_extra(ink, rng, at, stand, wall_at, look)


# Merre vezet az ejtőcső a ház sarkán, és melyik ereszen van csatorna.
static func _drain(look: Dictionary, at: Vector3, door_x: float) -> void:
	if look.body == "long":
		return
	var half: float = look.w * 0.5
	var drop: Array[Vector3] = []
	# A kiugró emelet alatt visszakanyarodik a földszint falához.
	var foot := 0.0
	var z := 9.6
	if look.body == "jetty":
		drop = [Vector3(half - 5.0, 12, 12.4), Vector3(half - 5.0, -5, 12.4), Vector3(half - 13.0, -33, -17.6)]
		foot = -JETTY
		z = -17.6
	else:
		drop = [Vector3(half - 5.0, minf(look.h * 0.4, 50.0), z)]
	# A kőalap elé kilép.
	if look.base > 0.0:
		drop.append_array([Vector3(drop[drop.size() - 1].x, foot + 26.0, z), Vector3(half + 1.0, foot + 9.0, z + (11.6 if look.body != "jetty" else 18.8))])
	look.drop = drop
	# A torony, a szárny és a nagy kémény oldalán nincs hely a csatornának.
	look.gutters = [-look.side] if look.extra in ["tower", "wing", "stack"] else [-1.0, 1.0]
	# Egy cső elég; magas alapnál a lépcsővel átellenben, hogy ne menjen bele a korlátfalába.
	look.pipe = look.gutters[0]
	if look.gutters.size() == 2:
		look.pipe = (-1.0 if door_x > 0.0 else 1.0) if look.base > 0.0 else TownHouse.pipe_side(at.x)
	look.pipes = [look.pipe]


## Hol van az ajtó a ház közepéhez képest.
static func door_at(look: Dictionary) -> float:
	if look.body == "long":
		return look.w * 0.14 * look.side
	match look.panes:
		"middle":
			return 0.0
		"wide", "mixed":
			return look.w * 0.28 * look.side
	return look.w * 0.26 * look.side


# Az egy szinten lévő nyílások helye: mindegyik a kívánt helye körül marad, de nem érnek egymáshoz és a fal széléhez.
# A spots elemei: {x, w (a nyílás), rim (a kerete egy oldalon), least}; a fontosabb van elöl, ami nem fér el, kimarad.
static func _line_up(spots: Array, from: float, to: float) -> Array:
	const GAP := 3.0
	var kept := spots.duplicate()
	while not kept.is_empty():
		var fixed := GAP * (kept.size() - 1)
		var loose := 0.0
		for spot: Dictionary in kept:
			fixed += spot.rim * 2.0 + spot.least
			loose += spot.w - spot.least
		var scale := 1.0 if loose <= 0.0 else clampf((to - from - fixed) / loose, 0.0, 1.0)
		if fixed <= to - from:
			for spot: Dictionary in kept:
				spot.w = lerpf(spot.least, spot.w, scale)
			break
		kept.pop_back()
	kept.sort_custom(func(a: Dictionary, b: Dictionary) -> bool: return a.x < b.x)
	var edge := from
	for spot: Dictionary in kept:
		var half: float = spot.w * 0.5 + spot.rim
		spot.x = maxf(spot.x, edge + half)
		edge = spot.x + half + GAP
	edge = to
	for i in range(kept.size() - 1, -1, -1):
		var half: float = kept[i].w * 0.5 + kept[i].rim
		kept[i].x = minf(kept[i].x, edge - half)
		edge = kept[i].x - half - GAP
	return kept


# A homlokzat terve: az ajtó, az ablakok és a padlás helye úgy, hogy semmi ne lógjon össze.
# look.front: a nyílások a fal aljától mérve; look.blocks: a téglalapok, amiket a gerendák kikerülnek.
static func _arrange(look: Dictionary, door_x: float) -> void:
	var w: float = look.w
	var h: float = look.h
	var side: float = look.side
	var half := w * 0.5
	var sill := h * 0.42
	var jetty: bool = look.body == "jetty"
	var from := -half + 11.0
	var to := half - 11.0
	# A saroktorony elfoglalja a fal szélét (a kiugró emelet elé már nem ér).
	if look.extra == "tower" and not jetty:
		if side < 0.0:
			from = -half + 32.0
		else:
			to = half - 32.0
	var rows: Array = []
	var door: Array = []
	if not jetty:
		# A zsúfolt falon keskenyebb az ajtó.
		door = [{"kind": "door", "x": door_x, "w": float(look.get("door_wide", 40.0)), "rim": 8.0, "least": minf(36.0, float(look.get("door_wide", 40.0)))}]
	match look.panes:
		"pair", "three":
			var spread := 0.24 if look.panes == "pair" else 0.3
			var row := door.duplicate()
			for k: float in ([-1.0, 1.0] if look.panes == "pair" else [-1.0, 1.0, 0.0]):
				# Az utcaszinten az egyik ablak helyén az ajtó van.
				if jetty or k != side:
					row.append({"x": w * spread * k, "w": 32.0 if look.panes == "pair" else 23.0, "y": sill, "h": 38.0 if look.panes == "pair" else 44.0})
			rows.append(row)
		"wide":
			rows.append(door + [{"x": -side * w * 0.18, "w": 58.0, "y": sill - 4.0, "h": 40.0, "shape": "square"}])
		"middle":
			rows.append(door + [{"x": w * 0.33 * side, "w": 26.0, "y": sill, "h": 36.0}, {"x": -w * 0.33 * side, "w": 26.0, "y": sill, "h": 36.0}])
		"mixed":
			rows.append(door + [{"x": -side * w * 0.27, "w": 30.0, "y": h * 0.24, "h": 62.0, "shape": "arch"}, {"x": 0.0, "w": 22.0, "y": sill + 8.0, "h": 24.0, "shape": "square"}])
		"floors":
			rows.append(door + [{"x": -side * w * 0.22, "w": 36.0, "y": maxf(h * 0.22, 40.0), "h": 36.0}])
			rows.append([{"x": -w * 0.25, "w": 30.0, "y": h * 0.62, "h": minf(40.0, h * 0.38 - 15.0)}, {"x": w * 0.25, "w": 30.0, "y": h * 0.62, "h": minf(40.0, h * 0.38 - 15.0)}])
	look.front = []
	look.blocks = [] as Array[Rect2]
	for row: Array in rows:
		var used := 3.0 * (row.size() - 1)
		for spot: Dictionary in row:
			if not spot.has("kind"):
				spot.merge({"kind": "pane", "rim": 7.2, "least": 13.0, "shape": look.frame})
			used += spot.w + spot.rim * 2.0
		# Spaletta csak oda kerül, ahol mindegyiknek jut hely.
		var panes := row.filter(func(spot: Dictionary) -> bool: return spot.kind == "pane")
		var shutters: bool = look.trim == "shutters" and used + panes.size() * 21.0 <= to - from
		for spot: Dictionary in panes:
			spot.trim = "shutters" if shutters else ("boxes" if look.trim == "boxes" and spot.y >= 39.0 else "none")
			if shutters:
				spot.rim = 17.8
		look.front.append_array(_line_up(row, from, to))
	for spot: Dictionary in look.front:
		if spot.kind == "door":
			spot.y = 2.0
			spot.h = look.get("door_tall", minf(90.0, h * 0.62 - 22.0 if look.panes == "floors" else h * 0.76))
			look.blocks.append(Rect2(spot.x - spot.w * 0.5 - 7.0, 0, spot.w + 14.0, spot.h + 11.0))
		else:
			look.blocks.append(Rect2(spot.x - spot.w * 0.5 - spot.rim, spot.y - 9.0, spot.w + spot.rim * 2.0, spot.h + 14.0))
	look.top = _attic_fit(look)
	if not look.top.is_empty():
		look.blocks.append(look.top.block)
		# A gerincoszlop a padlásablak tetejétől a gerincig ér.
		look.post_from = Vector2(look.top.x, look.top.block.end.y)


# A tető belső széle y magasságban (az eresz fölött): a bal (x) és a jobb (y) oldalon, a deszkaszegélyen belül.
static func _under_roof(look: Dictionary, y: float, room := 14.0) -> Vector2:
	var half: float = look.w * 0.5
	var roof: float = look.roof
	var shift: float = look.shift
	var left := half + shift
	var right := half - shift
	return Vector2(-half + left * y / roof + room * Vector2(left, roof).length() / roof, half - right * y / roof - room * Vector2(right, roof).length() / roof)


# A padlás nyílása: középre és akkorára, hogy a tető szegélye sehol ne vágjon bele.
static func _attic_fit(look: Dictionary) -> Dictionary:
	var kind: String = look.attic
	var y := 14.0
	var size := Vector2(26, 32)
	var deck: bool = look.extra == "balcony" and look.panes != "floors"
	if deck and kind != "hatch":
		# Az erkélyre ajtó nyílik.
		kind = "arch"
		size = Vector2(27, 40)
		y = 11.0
	match kind:
		"gable":
			y = 12.0
			size = Vector2(44, minf(48.0, float(look.roof) * 0.44))
		"round":
			y = 18.0
			size = Vector2(32, 32)
		"twins":
			size = Vector2(17, 24)
		"hatch":
			y = 10.0
			size = Vector2(44, 44)
	for step in 11:
		var s := 1.0 - step * 0.05
		var wide := size.x * s
		var tall := size.y * s
		# Ellenőrzött szintek: magasság és a fél szélesség ott.
		var marks: Array[Vector2] = []
		match kind:
			"gable":
				marks = [Vector2(-4, wide * 0.5 + 7.0), Vector2(tall + 10.0, 0)]
			"round":
				marks = [Vector2(tall * 0.5, wide * 0.5 + 5.0), Vector2(tall * 0.85 + 4.0, wide * 0.36 + 4.0), Vector2(tall + 5.0, 2)]
			"twins":
				marks = [Vector2(-9, wide + 9.0), Vector2(tall + 4.0, wide + 6.0)]
			"hatch":
				marks = [Vector2(-8, wide * 0.5 + 2.0), Vector2(tall, wide * 0.5)]
			_:
				marks = [Vector2(-9, wide * 0.5 + 7.0), Vector2(tall - wide * 0.5, wide * 0.5 + 4.5), Vector2(tall - wide * 0.14, wide * 0.36 + 3.0), Vector2(tall + 5.0, 2)]
		var low := -1e6
		var high := 1e6
		for mark in marks:
			var free := _under_roof(look, y + mark.x)
			low = maxf(low, free.x + mark.y)
			high = minf(high, free.y - mark.y)
		if low <= high:
			var x := clampf(float(look.shift) * 0.4, low, high)
			var reach := marks[0].y if kind != "round" else wide * 0.5 + 5.0
			var foot := float(look.h) + y
			var under := 9.0 if kind in ["arch", "twins"] else (8.0 if kind == "hatch" else (4.0 if kind == "gable" else 5.0))
			return {"kind": kind, "x": x, "y": foot, "w": wide, "h": tall, "s": s, "block": Rect2(x - reach, foot - under, reach * 2.0, under + marks[-1].x)}
	return {}


# Gerenda a fal síkjában a-tól b-ig; a blocks téglalapjainál megszakad.
static func _stick(ink: SolidMesh, at: Vector3, a: Vector2, b: Vector2, wide: float, z: float, blocks: Array, least := 13.0) -> void:
	var long := a.distance_to(b)
	var cuts: Array[Vector2] = []
	for block: Rect2 in blocks:
		var area := block.grow(wide * 0.5 - 0.6)
		var t := Vector2(0, 1)
		for axis in 2:
			var step := b[axis] - a[axis]
			if absf(step) < 0.01:
				if a[axis] <= area.position[axis] or a[axis] >= area.end[axis]:
					t = Vector2(1, 0)
				continue
			var one := (area.position[axis] - a[axis]) / step
			var two := (area.end[axis] - a[axis]) / step
			t = Vector2(maxf(t.x, minf(one, two)), minf(t.y, maxf(one, two)))
		if t.x < t.y:
			cuts.append(t)
	cuts.sort()
	cuts.append(Vector2(1, 1))
	var beam := WOOD.darkened(0.03)
	var turn := Basis(Vector3.BACK, (b - a).angle() - PI * 0.5)
	var from := 0.0
	for cut in cuts:
		if (cut.x - from) * long >= least:
			var foot := a.lerp(b, from)
			ink.box(at + Vector3(foot.x, foot.y, z), Vector3(wide, (cut.x - from) * long, 4), beam, beam.darkened(0.1), turn)
		from = maxf(from, cut.y)


# Meddig szabad a fal x0 és x1 között az aljától felfelé.
static func _free_top(blocks: Array, x0: float, x1: float, top: float) -> float:
	for block: Rect2 in blocks:
		if block.position.x < x1 and block.end.x > x0:
			top = minf(top, block.position.y)
	return top


# Favázminta a falon; az ajtót és az ablakokat kikerüli.
static func _timber(ink: SolidMesh, at: Vector3, look: Dictionary) -> void:
	var w: float = look.w
	var h: float = look.h
	var half := w * 0.5
	var blocks: Array = look.blocks.duplicate()
	if look.extra == "tower" and look.body != "jetty":
		# A saroktorony mögé nem fut be gerenda.
		blocks.append(Rect2(half - 30.0 if look.side > 0.0 else -half - 20.0, 0, 50, h + float(look.roof)))
	ink.stuff = SolidMesh.Stuff.WOOD
	match look.timber:
		"grid":
			_stick(ink, at, Vector2(-half + 9, h * 0.27 + 3.5), Vector2(half - 9, h * 0.27 + 3.5), 7, 1, blocks)
			for x: float in [-0.41, 0.0, 0.41]:
				# A sarokgerendához túl közel nem kell.
				if absf(w * x) < half - 14.0:
					_stick(ink, at, Vector2(w * x, 14), Vector2(w * x, h - 8), 7, 0.9, blocks)
		"cross":
			for side: float in [-1.0, 1.0]:
				var wide := w * 0.13
				var inner := half - 14.0 - wide
				_stick(ink, at, Vector2(side * inner, 14), Vector2(side * inner, h - 8), 6, 1, blocks)
				# Az András-kereszt az ablak alatt (vagy ha nincs ott ablak, végig a falon).
				var near := minf(side * inner, side * (half - 10.0))
				var top := _free_top(blocks, near, near + wide + 4.0, h - 8.0) - 2.0
				if top > 34.0:
					for lean: float in [-1.0, 1.0]:
						_stick(ink, at, Vector2(side * (inner + 3.0 + wide * (0.5 + lean * 0.42)), 18), Vector2(side * (inner + 3.0 + wide * (0.5 - lean * 0.42)), top), 5, 0.6 + lean * 0.15, [])
		"brace":
			for side: float in [-1.0, 1.0]:
				_stick(ink, at, Vector2(side * (half - 8.0), h * 0.42), Vector2(side * (half - 8.0 - h * 0.29), h * 0.82), 6, 1, blocks, 14.0)
				_stick(ink, at, Vector2(side * w * 0.14, h), Vector2(side * (w * 0.14 - float(look.roof) * 0.24), h + float(look.roof) * 0.44), 6, 0.9 + side * 0.15, blocks, 14.0)
		"studs":
			_stick(ink, at, Vector2(-half + 9, h * 0.36 + 3.5), Vector2(half - 9, h * 0.36 + 3.5), 7, 1, blocks)
			var many := int(w / 17.0)
			for i in range(1, many):
				_stick(ink, at, Vector2(-half + i * w / many, 14), Vector2(-half + i * w / many, h * 0.36 + 1), 5, 0.9, blocks)
		"brick":
			ink.stuff = SolidMesh.Stuff.STONE
			var tall := h * 0.34
			ink.box(at + Vector3(0, 12, 0.6), Vector3(w - 18, tall, 3), Color(0.62, 0.55, 0.5), Color(0.55, 0.48, 0.45))
			for row in int(tall / 8.0):
				var x := -half + 10.0 + (8.0 if row % 2 == 1 else 0.0)
				while x < half - 14.0:
					var wide := minf(14.0, half - 10.0 - x)
					var spot := Rect2(x, 13 + row * 8.0, wide, 6.4)
					# Ami egészen egy ablak vagy az ajtó mögé esne, az nem kell.
					if not blocks.any(func(block: Rect2) -> bool: return block.grow(-4.0).encloses(spot)):
						var tone := Color(0.68, 0.42, 0.34).lerp(Color(0.56, 0.36, 0.33), fposmod(x * 0.37 + row * 0.61, 1.0))
						ink.box(at + Vector3(x + wide * 0.5, 13 + row * 8.0, 2.0), Vector3(wide, 6.4, 2.4), tone, tone.darkened(0.1))
					x += 16.0
	ink.stuff = SolidMesh.Stuff.SMOOTH


# Egy ablak a ház díszeivel: spaletta vagy virágláda.
static func _pane(ink: SolidMesh, rng: RandomNumberGenerator, at: Vector3, wide: float, tall: float, look: Dictionary, trim: String, shape: String, drop := 40.0) -> void:
	TownHouse.window(ink, at, wide, tall, shape)
	if trim == "shutters":
		var tone: Color = look.get("accent", Color(0.42, 0.5, 0.46))
		ink.stuff = SolidMesh.Stuff.WOOD
		for side: float in [-1.0, 1.0]:
			ink.box(at + Vector3(side * (wide * 0.5 + 11.0), -2, 4), Vector3(13, tall * (0.78 if shape == "arch" else 1.0) + 4, 5), tone.lightened(0.08), tone.darkened(0.06))
		ink.stuff = SolidMesh.Stuff.SMOOTH
	elif trim == "boxes" and wide > 20.0:
		TownHouse.flower_box(ink, rng, at, wide + 8.0, look.get("fine", true), drop)


static func _openings(ink: SolidMesh, rng: RandomNumberGenerator, at: Vector3, look: Dictionary) -> void:
	# A virágláda konzolja a lábazat (emeleten a küszöbgerenda) fölött végződik.
	for spot: Dictionary in look.front:
		if spot.kind == "door":
			_door(ink, at, look, spot.x, spot.w, spot.h)
		else:
			_pane(ink, rng, at + Vector3(spot.x, spot.y, 0), spot.w, spot.h, look, spot.trim, spot.shape, minf(40.0, spot.y - 18.5))


static func _door(ink: SolidMesh, at: Vector3, look: Dictionary, x: float, wide: float, tall: float) -> void:
	TownHouse.door(ink, at + Vector3(x, 2, 0), wide, tall, look.get("door", WOOD))


# A padlás: ablak vagy rakodónyílás csigával.
static func _attic(ink: SolidMesh, at: Vector3, look: Dictionary) -> void:
	var top: Dictionary = look.top
	if top.is_empty():
		return
	var seat := at + Vector3(top.x, top.y, 0)
	match top.kind:
		"twins":
			for side: float in [-1.0, 1.0]:
				TownHouse.window(ink, seat + Vector3(side * (top.w * 0.5 + 7.2), 0, 0), top.w, top.h, "square")
		"hatch":
			ink.stuff = SolidMesh.Stuff.WOOD
			# Zárt, kétszárnyú padlásajtó keretben, vaspántokkal.
			var s: float = top.s
			ink.box(seat, Vector3(44 * s, 44 * s, 5), WOOD.lightened(0.06), WOOD.darkened(0.12))
			for x: float in [-9.4, 9.4]:
				for k in 3:
					ink.box(seat + Vector3((x + (k - 1) * 5.8) * s, 0, 2.6), Vector3(5.4 * s, 40 * s, 3), WOOD.darkened(0.1 + 0.07 * (k % 2)), WOOD.darkened(0.22))
				for y: float in [8.0, 30.0]:
					ink.box(seat + Vector3((x + signf(x) * 1.6) * s, y * s, 4.6), Vector3(14 * s, 3.0, 1.2), Color(0.32, 0.32, 0.38), Color(0.28, 0.28, 0.34))
			ink.box(seat + Vector3(0, -4.4, 3), Vector3(44 * s + 4, 4.4, 9), WOOD.lightened(0.1), WOOD)
			ink.stuff = SolidMesh.Stuff.SMOOTH
		_:
			TownHouse.window(ink, seat, top.w, top.h, top.kind)


# A kiegészítő rész. A ground a talaj, a stand a járószint, a wall_at a fal alja.
static func _extra(ink: SolidMesh, rng: RandomNumberGenerator, ground: Vector3, stand: Vector3, wall_at: Vector3, look: Dictionary) -> void:
	var w: float = look.w
	var side: float = look.side
	var edge := side * w * 0.5
	match look.extra:
		"tower":
			_tower(ink, stand + Vector3(edge + side * 6.0, 0, -14), look, wall_at.y - stand.y + float(look.h) + float(look.roof) * rng.randf_range(0.2, 0.55))
		"wing":
			var small := {"w": w * 0.62, "h": float(look.h) * 0.6, "roof": float(look.roof) * 0.58, "deep": 92.0, "eave": 13.0, "wall": look.wall, "tile": look.tile, "frame": rng.randf() < 0.5, "fine": look.get("fine", true), "gutters": [side]}
			# A tetőszegélye is a főfal mögött marad.
			var seat := stand + Vector3(edge + side * w * 0.27, 0, -27)
			ink.stuff = SolidMesh.Stuff.STONE
			ink.box(seat - Vector3(0, 90, 46), Vector3(float(small.w) + 6, 92, 92), STONE.darkened(0.1), STONE.darkened(0.25))
			TownHouse.shell(ink, rng, seat, small)
			_pane(ink, rng, seat + Vector3(0, float(small.h) * 0.4, 0), 32, 28, look, "none" if look.trim == "shutters" and float(small.w) < 96.0 else look.trim, look.frame, minf(40.0, float(small.h) * 0.4 - 18.5))
		"balcony":
			var floors: bool = look.panes == "floors"
			var y := float(look.h) * (0.6 if floors else 0.98)
			var free := Vector2(-w * 0.5 + 17.0, w * 0.5 - 17.0)
			if not floors:
				# A korlátja a tető szegélye alatt marad.
				var roof_at := _under_roof(look, 34.0, 9.0)
				free = Vector2(maxf(free.x, roof_at.x), minf(free.y, roof_at.y))
			var wide := minf(maxf(w * rng.randf_range(0.5, 1.0), 64.0), free.y - free.x)
			var x := clampf(0.0 if look.top.is_empty() or floors else float(look.top.x), free.x + wide * 0.5, free.y - wide * 0.5)
			TownHouse.balcony(ink, wall_at + Vector3(x, y, 0), wide, look.blocks.map(func(block: Rect2) -> Rect2: return Rect2(block.position - Vector2(x, y), block.size)))
		"canopy":
			# A kiugró emelet maga is védi az ajtót, ott nem kell előtető.
			for spot: Dictionary in look.front:
				if spot.kind == "door":
					var roof := Rect2(spot.x - 38.0, float(spot.h) + 10.0, 76, 30)
					if not look.blocks.any(func(block: Rect2) -> bool: return block.intersects(roof)):
						_canopy(ink, stand + Vector3(spot.x, float(spot.h) + 16.0, 0), look)
			# Pad a fal mellett, ha van neki hely.
			var seat_x := -side * (w * 0.5 - 38.0)
			if look.base == 0.0 and look.body != "jetty" and _free_top(look.blocks, seat_x - 26.0, seat_x + 26.0, 99.0) > 20.0:
				ink.stuff = SolidMesh.Stuff.WOOD
				ink.box(stand + Vector3(seat_x, 15, 16), Vector3(52, 5, 15), WOOD.lightened(0.12), WOOD)
				for x: float in [-20.0, 20.0]:
					ink.box(stand + Vector3(seat_x + x, -8, 16), Vector3(5, 23, 12), WOOD, WOOD.darkened(0.2))
				ink.stuff = SolidMesh.Stuff.SMOOTH
		"stack":
			# Nagy kőkémény a ház oldalán, a földtől a tető fölé.
			ink.stuff = SolidMesh.Stuff.STONE
			var tall := wall_at.y - stand.y + float(look.h) + float(look.roof) * 0.78
			var foot := stand + Vector3(edge + side * 11.0, 0, -44)
			ink.box(foot - Vector3(0, 80, 0), Vector3(40, 80 + tall * 0.42, 52), STONE.lightened(0.05), STONE.darkened(0.22))
			ink.box(foot + Vector3(0, tall * 0.42, 0), Vector3(27, tall * 0.62, 36), STONE.lightened(0.08), STONE.darkened(0.06))
			ink.box(foot + Vector3(0, tall * 1.02, 0), Vector3(36, 8, 44), STONE.darkened(0.12), STONE.darkened(0.22))
			ink.stuff = SolidMesh.Stuff.SMOOTH
		"shed":
			_shed(ink, rng, ground + Vector3(edge + side * 30.0, 0, -8), look)
		"ivy":
			_ivy(ink, rng, wall_at + Vector3(edge - side * 6.0, 0, 3), -side, float(look.h))


# Kis cserepes előtető az ajtó fölött, két konzolon.
static func _canopy(ink: SolidMesh, at: Vector3, look: Dictionary) -> void:
	ink.stuff = SolidMesh.Stuff.WOOD
	for x: float in [-27.0, 27.0]:
		ink.box(at + Vector3(x, -26, 13), Vector3(5, 34, 5), WOOD, WOOD.darkened(0.15), Basis(Vector3.RIGHT, 0.75))
	ink.prism(PackedVector2Array([Vector2(at.x - 32, at.y), Vector2(at.x + 32, at.y), Vector2(at.x, at.y + 24)]), at.z + 28, at.z, WOOD.lightened(0.06), WOOD.darkened(0.2))
	for side: float in [-1.0, 1.0]:
		var top := Vector2(at.x, at.y + 22)
		var end := Vector2(at.x + side * 38.0, at.y - 5)
		var up := (end - top).normalized().orthogonal()
		TownHouse.tiles(ink, top, end, up if up.y > 0.0 else -up, at.z + 34, at.z, look.tile)
	ink.stuff = SolidMesh.Stuff.SMOOTH


# Félszer tűzifával: ferde deszkatető két oszlopon.
static func _shed(ink: SolidMesh, rng: RandomNumberGenerator, at: Vector3, look: Dictionary) -> void:
	ink.stuff = SolidMesh.Stuff.WOOD
	for x: float in [-24.0, 24.0]:
		ink.box(at + Vector3(x, -50, 0), Vector3(6, 116 if x * look.side < 0.0 else 100, 6), WOOD, WOOD.darkened(0.2))
	for i in 5:
		ink.box(at + Vector3(-28 + i * 14.0, 58 - look.side * (i - 2) * 3.4, -26), Vector3(13, 4, 66), WOOD.lightened(0.1 + 0.05 * (i % 2)), WOOD.darkened(0.1), Basis(Vector3.BACK, -look.side * 0.24))
	ink.stuff = SolidMesh.Stuff.SMOOTH
	for row in 4:
		for k in 5 - row % 2:
			var log := at + Vector3(-19 + k * 9.6 + (4.8 if row % 2 == 1 else 0.0), row * 8.6 - 2.0, -4)
			var tone := Color(0.86, 0.71, 0.52).darkened(rng.randf_range(0.0, 0.18))
			ink.tube(PackedVector3Array([log, log - Vector3(0, 0, 34)]), PackedFloat32Array([4.7, 4.7]), WOOD.darkened(0.15), WOOD.darkened(0.2), 7)
			ink.tube(PackedVector3Array([log, log + Vector3(0, 0, 1)]), PackedFloat32Array([4.0, 3.8]), tone, tone, 7)


# Borostyán a fal sarkán: alul széles, fölfelé elvékonyodik.
static func _ivy(ink: SolidMesh, rng: RandomNumberGenerator, at: Vector3, inward: float, tall: float) -> void:
	for i in 150:
		var u := pow(rng.randf(), 0.8)
		var y := tall * 1.05 * u
		var wide := lerpf(46.0, 8.0, u) * (0.7 + 0.3 * sin(u * 14.0))
		var spot := at + Vector3(inward * wide * rng.randf(), y, rng.randf_range(0.0, 3.0))
		var tone := Color(0.26, 0.42, 0.26).lerp(Color(0.5, 0.63, 0.34), rng.randf())
		var turn := rng.randf_range(-0.9, 0.9)
		var down := Vector3(sin(turn), -cos(turn), 0.35) * rng.randf_range(7, 11)
		var side := Vector3(cos(turn), sin(turn), 0.1) * rng.randf_range(3.4, 5.0)
		ink.quad(spot, spot + down * 0.5 - side, spot + down, spot + down * 0.5 + side, tone, tone, tone.lightened(0.12), tone)


# Magasított kőalap: pinceablak, és lépcső korláttal az ajtóhoz.
static func _plinth(ink: SolidMesh, rng: RandomNumberGenerator, at: Vector3, spec: Dictionary, door_x: float) -> void:
	var w: float = spec.w
	var deep: float = 150.0 if spec.body == "long" else spec.get("deep", 190.0)
	var tall: float = spec.base
	ink.stuff = SolidMesh.Stuff.STONE
	ink.box(at + Vector3(0, -50, -deep * 0.5), Vector3(w + 12, tall + 50, deep + 12), STONE.darkened(0.12), STONE.darkened(0.3))
	# A tornácos háznál a tornác alatt is alap van: az eleje ennyivel van kijjebb.
	var out := 28.0 if spec.body == "long" else 0.0
	if out > 0.0:
		ink.box(at + Vector3(0, -50, 15), Vector3(w + 11, tall + 49, 38), STONE.darkened(0.12), STONE.darkened(0.3))
	# Rakott kövek az elején.
	var rows := int(tall / 13.0)
	for row in rows:
		var x := -w * 0.5 - 5.0 - (8.0 if row % 2 == 1 else 0.0)
		while x < w * 0.5 + 2.0:
			var wide := rng.randf_range(18, 34)
			var left := maxf(x, -w * 0.5 - 5.0)
			var right := minf(x + wide - 2.0, w * 0.5 + 5.0)
			if right - left > 6.0:
				var tone := STONE.lerp(Color(0.55, 0.52, 0.52), rng.randf()).lightened(rng.randf_range(0.0, 0.1))
				ink.box(at + Vector3((left + right) * 0.5, row * tall / rows, 7 + out), Vector3(right - left, tall / rows - 2.0, rng.randf_range(4, 7)), tone, tone.darkened(0.12))
			x += wide
	ink.box(at + Vector3(0, tall - 3, -deep * 0.5 + 4), Vector3(w + 24, 8, deep + 20), STONE.lightened(0.08), STONE.darkened(0.08))
	# Pinceablak rácson, a lépcső és a fal széle közötti szabad rész közepén.
	var away := -signf(door_x + 0.01)
	var stair_edge := door_x + away * (STAIR * 0.5 + 10.0)
	var room := absf(away * w * 0.5 - stair_edge) - 4.0
	if room > 30.0:
		TownHouse.window(ink, at + Vector3((away * w * 0.5 + stair_edge) * 0.5, tall * 0.28, 9 + out), minf(30.0, room - 16.0), tall * 0.4, "arch", STONE.darkened(0.3))
	# Lépcső az ajtóhoz.
	ink.stuff = SolidMesh.Stuff.STONE
	var steps := maxi(3, int(tall / 11.0))
	# A tornácos háznál a tornác elé kerül.
	var lead := 36.0 if spec.body == "long" else 16.0
	for i in steps:
		var top := tall * (1.0 - float(i) / steps) + 2.0
		ink.box(at + Vector3(door_x, -40, lead + i * 11.0), Vector3(STAIR, top + 40, 14 if i > 0 else 26), STONE.lightened(0.1 - 0.02 * (i % 2)), STONE.darkened(0.16))
	# A lépcső két oldalán lépcsőzetes kőfal; a főutcai házakon ezen áll a korlát.
	for side: float in [-1.0, 1.0]:
		var x := door_x + side * (STAIR * 0.5 + 4.0)
		for i in steps:
			var top := tall * (1.0 - float(i) / steps) + 9.0
			var deep_ := 14.0 if i > 0 else 26.0
			ink.box(at + Vector3(x, -40, lead + i * 11.0), Vector3(9, top + 40, deep_ + 1.0), STONE.lightened(0.03), STONE.darkened(0.2))
			ink.box(at + Vector3(x, top, lead + i * 11.0), Vector3(12, 4, deep_ + 2.0), STONE.lightened(0.16), STONE.lightened(0.02))
		if not spec.get("rails", false):
			continue
		ink.stuff = SolidMesh.Stuff.WOOD
		var from := at + Vector3(x, tall + 12, lead - 6.0)
		var to := at + Vector3(x, tall / steps + 12, lead + (steps - 1) * 11.0)
		for u: float in [0.0, 0.5, 1.0]:
			ink.box(from.lerp(to, u), Vector3(5.4, 31, 5.4), WOOD.lightened(0.04), WOOD.darkened(0.16))
		for y: float in [15.0, 30.0]:
			ink.beam(from + Vector3(0, y, -3), to + Vector3(0, y, 4), 4.4 if y < 20.0 else 6.0, WOOD.lightened(0.16), WOOD.lightened(0.02))
		ink.stuff = SolidMesh.Stuff.STONE
	ink.stuff = SolidMesh.Stuff.SMOOTH


# Az utcával párhuzamos gerincű ház: a cserepes tető a néző felé lejt, előtte oszlopos tornác, rajta tetőablak.
static func _long(ink: SolidMesh, rng: RandomNumberGenerator, at: Vector3, spec: Dictionary, door_x: float) -> void:
	var long: float = spec.w
	# Elég magas, hogy a tornác eresze az ajtó fölé kerüljön.
	var h: float = spec.get("tall", 128.0)
	var thick := 150.0
	var roof := minf(float(spec.roof), 118.0)
	# Elfordítva épül: a háznak itt az oldala néz az utcára.
	var turned := spec.duplicate()
	turned.merge({"w": thick, "deep": long, "h": h, "roof": roof, "shift": 0.0, "eave": 40.0, "frame": true, "chimney": false, "gutters": []}, true)
	ink.place = Transform3D(Basis(Vector3.UP, PI * 0.5), at + Vector3(0, 0, -thick * 0.5))
	TownHouse.shell(ink, rng, Vector3(0, 0, long * 0.5), turned)
	ink.place = Transform3D.IDENTITY
	if spec.get("chimney", false):
		TownHouse.chimney(ink, at + Vector3(float(spec.get("chimney_x", -long * 0.26)), h + roof - 26, -thick * 0.5), 72.0)
	if ink.water != null:
		# Az utca felőli eresz alatt végigfutó csatorna; a cső a szélső oszlop előtt megy le.
		var fall := Vector2(thick * 0.5, roof).normalized()
		var lip := Vector2(fall.x * 45.0 + fall.y * 8.5, h - fall.y * 45.0 + fall.x * 8.5)
		var deep_ := maxf(39.5, lip.x + 1.4)
		RainGutter.trough(ink, at + Vector3(-long * 0.5 - 16.0, lip.y - 3.2, deep_), at + Vector3(long * 0.5 + 24.0, lip.y - 3.2, deep_), Vector3.BACK, spec.get("fine", true))
		var way: float = -signf(door_x + 0.01)
		var hole := at + Vector3(way * (long * 0.5 - 8.0), lip.y - 3.2 - RainGutter.WIDE, deep_)
		RainGutter.pipe(ink, [hole, hole - Vector3(0, 9, 0), Vector3(hole.x, hole.y - 14.0, at.z + 39.0)] as Array[Vector3], way, spec.get("fine", true))
	# Tornác: kőpadló, oszlopok, mellvéd.
	ink.stuff = SolidMesh.Stuff.STONE
	ink.box(at + Vector3(0, -30, 15), Vector3(long - 4, 38, 38), STONE.lightened(0.04), STONE.darkened(0.2))
	ink.stuff = SolidMesh.Stuff.WOOD
	var posts := maxi(3, roundi(long / 58.0))
	var under := h - 34.0
	for i in posts + 1:
		var x := lerpf(-long * 0.5 + 8.0, long * 0.5 - 8.0, float(i) / posts)
		# Az ajtó előtt nem áll oszlop.
		if absf(x - door_x) < 36.0:
			x = door_x + 38.0 * (1.0 if x >= door_x else -1.0)
		ink.box(at + Vector3(x, 6, 28), Vector3(8, under - 6, 8), WOOD.lightened(0.05), WOOD.darkened(0.12))
	ink.box(at + Vector3(0, under - 6, 28), Vector3(long - 4, 9, 10), WOOD, WOOD.darkened(0.12))
	for part: Array in [[-long * 0.5 + 10.0, door_x - 38.0], [door_x + 38.0, long * 0.5 - 10.0]]:
		var wide: float = part[1] - part[0]
		if wide < 20.0:
			continue
		var middle: float = (part[0] + part[1]) * 0.5
		ink.box(at + Vector3(middle, 34, 28), Vector3(wide, 5, 7), WOOD.lightened(0.12), WOOD)
		for k in int(wide / 13.0):
			ink.box(at + Vector3(part[0] + 6.0 + k * 13.0, 8, 28), Vector3(4, 27, 4), WOOD.lightened(0.04), WOOD.darkened(0.1))
	ink.stuff = SolidMesh.Stuff.SMOOTH
	TownHouse.door(ink, at + Vector3(door_x, 6, 0), spec.get("door_wide", 42.0), minf(h - 46.0, 98.0), spec.get("door", WOOD))
	# Az ajtó két oldalán egyenletesen elosztott ablakok.
	var frame: float = float(spec.get("door_wide", 42.0)) * 0.5 + 8.0
	for part: Vector2 in [Vector2(-long * 0.5 + 5.0, door_x - frame), Vector2(door_x + frame, long * 0.5 - 5.0)]:
		var many := int((part.y - part.x) / 43.0) if part.y - part.x > 43.0 else int(part.y - part.x > 30.0)
		for i in many:
			var share := (part.y - part.x) / many
			TownHouse.window(ink, at + Vector3(part.x + share * (i + 0.5), 42, 0), minf(28.0, share - 15.0), 40, spec.frame)
	# Tetőablakok saját kis tetővel; rövid házon keskenyebbek, hogy ne érjenek össze.
	var dormers: Array = [[], [0.05], [-0.22, 0.22], [-0.3, 0.0, 0.3]][spec.get("dormers", 2)]
	var across := minf(46.0, long * 0.3 - 23.0) if dormers.size() == 3 else 46.0
	if dormers.is_empty() and not spec.get("chimney", false):
		_skylight(ink, at + Vector3(-signf(door_x + 0.01) * long * 0.2, h, 0), roof / (thick * 0.5))
	for x: float in dormers:
		# Az eleje a tetősíkból emelkedik ki: a tető magasságából számolja, hol kezdődhet az ablak.
		var slope := roof / (thick * 0.5)
		var front := -11.0
		var skin := h - front * slope + 14.0 * sqrt(1.0 + slope * slope)
		var small := {"w": across, "h": 50, "roof": 24, "deep": 60.0, "eave": 9.0, "wall": spec.wall, "tile": spec.tile, "frame": false, "fine": false, "footing": false, "gutters": []}
		var seat := at + Vector3(long * x, skin - 16.0, front)
		TownHouse.shell(ink, rng, seat, small)
		TownHouse.window(ink, seat + Vector3(0, 25, 0), across - 22.0, 21)
		# Bádogszegély: ráfekszik a cserepekre, és eltakarja, ahol a fal belemegy a tetőbe.
		ink.stuff = SolidMesh.Stuff.SMOOTH
		ink.box(seat + Vector3(0, 13.0, 3.0), Vector3(across + 10.0, 3.2, 17), RainGutter.TIN.lightened(0.05), RainGutter.TIN.darkened(0.2), Basis(Vector3.RIGHT, PI * 0.5 - atan2(1.0, slope)))


# Jetty: kő földszint, fölötte gerendavégeken kiugró emelet. Visszaadja az emelet falának az alját.
static func _ground_floor(ink: SolidMesh, rng: RandomNumberGenerator, at: Vector3, look: Dictionary, door_x: float) -> Vector3:
	var w: float = look.w
	var low := JETTY
	var out := 20.0
	ink.stuff = SolidMesh.Stuff.STONE
	ink.box(at + Vector3(0, -40, -float(look.deep) * 0.5), Vector3(w - 14, low + 40, float(look.deep) - 6), STONE.lightened(0.04), STONE.darkened(0.18))
	ink.stuff = SolidMesh.Stuff.WOOD
	var ends := maxi(4, int(w / 34.0))
	for i in ends:
		var x := lerpf(-w * 0.5 + 10.0, w * 0.5 - 10.0, float(i) / (ends - 1))
		ink.box(at + Vector3(x, low - 11, out * 0.5 - 6), Vector3(10, 12, out + 12), WOOD.lightened(0.08), WOOD.darkened(0.15))
	ink.box(at + Vector3(0, low, out + 2), Vector3(w + 4, 17, 8), WOOD, WOOD.darkened(0.15))
	ink.stuff = SolidMesh.Stuff.SMOOTH
	# Az ajtó és az ablak az ejtőcső és a saroktorony között osztozik a falon.
	var limits := [0.0, 0.0]
	for i in 2:
		var side := i * 2.0 - 1.0
		limits[i] = side * (w * 0.5 - (34.0 if look.extra == "tower" and side == look.side else (20.0 if look.pipe == side else 9.0)))
	var spots := _line_up([{"kind": "door", "x": door_x, "w": 40.0, "rim": 8.0, "least": 36.0}, {"kind": "pane", "x": -signf(door_x + 0.01) * w * 0.2, "w": 40.0, "rim": 7.2, "least": 16.0}], limits[0], limits[1])
	var blocks: Array[Rect2] = []
	for spot: Dictionary in spots:
		if spot.kind == "door":
			_door(ink, at + Vector3(0, -2, -3), look, spot.x, spot.w, 77)
		else:
			TownHouse.window(ink, at + Vector3(spot.x, 36, -3), spot.w, 38, look.frame)
		blocks.append(Rect2(spot.x - spot.w * 0.5 - spot.rim, 0.0 if spot.kind == "door" else 27.0, spot.w + spot.rim * 2.0, 90.0))
	# Néhány kiálló kő a puszta falon.
	ink.stuff = SolidMesh.Stuff.STONE
	ink.casts = false
	for i in 9:
		var stone := Rect2(rng.randf_range(-w * 0.5 + 9.0, w * 0.5 - 30.0), 8.0 + (i % 5) * 15.0, rng.randf_range(13, 20), 9)
		if not blocks.any(func(block: Rect2) -> bool: return block.grow(1.5).intersects(stone)):
			ink.box(at + Vector3(stone.get_center().x, stone.position.y, -2.8), Vector3(stone.size.x, 9, 2.6), STONE.lightened(rng.randf_range(0.08, 0.16)), STONE.darkened(0.04))
	ink.casts = true
	ink.stuff = SolidMesh.Stuff.SMOOTH
	return at + Vector3(0, low, out)


# Kerek saroktorony hegyes cserépsüveggel. A foot az alja közepe, a tall a fala magassága.
static func _tower(ink: SolidMesh, foot: Vector3, spec: Dictionary, tall: float) -> void:
	var r := 34.0
	# A kiugró emelet sarka elől kifelé fordulnak az ablakai.
	var turn := 0.62 * float(spec.side) if spec.body == "jetty" else 0.0
	ink.smooth = true
	ink.stuff = SolidMesh.Stuff.PLASTER
	ink.tube(PackedVector3Array([foot - Vector3(0, 110, 0), foot + Vector3(0, tall, 0)]), PackedFloat32Array([r, r]), (spec.wall as Color).darkened(0.06), spec.wall, 16)
	ink.smooth = false
	ink.stuff = SolidMesh.Stuff.STONE
	ink.tube(PackedVector3Array([foot - Vector3(0, 110, 0), foot + Vector3(0, 20, 0)]), PackedFloat32Array([r + 4, r + 4]), STONE.darkened(0.2), STONE, 16)
	ink.tube(PackedVector3Array([foot + Vector3(0, tall - 8, 0), foot + Vector3(0, tall, 0)]), PackedFloat32Array([r + 3, r + 6]), STONE.lightened(0.06), STONE, 16)
	# Süvegtető egymásra lapolt cserépgyűrűkből.
	var rings := 9 if spec.get("fine", true) else 6
	var high := 104.0
	for i in rings:
		var u := float(i) / rings
		var tone := (spec.tile as Color).lightened(0.03 + 0.05 * (i % 3))
		ink.tube(PackedVector3Array([foot + Vector3(0, tall - 4 + high * u, 0), foot + Vector3(0, tall - 1 + high * (u + 1.25 / rings), 0)]), PackedFloat32Array([(r + 14) * (1.0 - u) + 2.0, maxf(1.0, (r + 14) * (1.0 - u - 1.1 / rings))]), tone, tone.darkened(0.08), 14)
	ink.stuff = SolidMesh.Stuff.SMOOTH
	ink.tube(PackedVector3Array([foot + Vector3(0, tall + high - 4, 0), foot + Vector3(0, tall + high + 20, 0)]), PackedFloat32Array([2.2, 0.8]), Color(0.8, 0.64, 0.34), Color(0.9, 0.76, 0.46), 6)
	# A főtető lelógó eresze alatt vagy fölött van hely az ablakainak.
	var wall: float = spec.h + (JETTY if spec.body == "jetty" else 0.0)
	var steep: float = spec.roof / (float(spec.w) * 0.5 - float(spec.shift) * float(spec.side))
	var spots: Array[float] = [tall - 50.0]
	if tall - 62.0 < wall + steep * 8.0:
		spots = [wall - steep * 24.0 - 62.0]
	if spots[0] > 96.0:
		spots.append(minf(tall * 0.34, spots[0] - 62.0))
	var there := Transform3D(Basis(Vector3.UP, turn), foot)
	ink.place = there
	if ink.glass == null:
		ink.glass = SolidMesh.new()
		ink.halo = SolidMesh.new()
	var panes: Array[SolidMesh] = [ink.glass, ink.halo]
	var before := [ink.glass.points(), ink.halo.points()]
	for y in spots:
		TownHouse.window(ink, Vector3(0, y, r - 3.5), 20, 34, "arch")
	# Az üveg külön hálóban van, azt is a torony köré kell fordítani.
	for i in 2:
		for k in range(before[i], panes[i].points()):
			panes[i]._points[k] = there * panes[i]._points[k]
	ink.place = Transform3D.IDENTITY


# Lapos tetőablak a cserepek között. Az at az eresz éle a fal síkjában, a slope a tető meredeksége.
static func _skylight(ink: SolidMesh, at: Vector3, slope: float) -> void:
	var lean := Basis(Vector3.RIGHT, atan(slope))
	# A tetősík közepe táján, a cserepek fölé emelve.
	var seat := at + Vector3(0, 30.0 * slope, -30.0) + lean * Vector3(0, 11.0, 0)
	ink.stuff = SolidMesh.Stuff.WOOD
	ink.box(seat, Vector3(34, 6, 40), WOOD.darkened(0.1), WOOD.darkened(0.3), lean)
	ink.stuff = SolidMesh.Stuff.SMOOTH
	for x: float in [-7.0, 7.0]:
		ink.box(seat + lean * Vector3(x, 1.0, 0), Vector3(11.6, 6, 32), Color(0.56, 0.66, 0.72), Color(0.42, 0.5, 0.56), lean)
