class_name TownHouse
extends RefCounted
## A város házai: vakolt fal favázzal, meredek tető, boltíves ajtó, kis ablakok.
## Az at mindig az eleje közepének az alja; a méretek képpontban, Lambyhez mérve (ő 64 magas).

const WOOD := Color(0.52, 0.37, 0.28)
const STONE := Color(0.66, 0.64, 0.64)
const INK := Color(0.2, 0.17, 0.19)
const SIGN := Color(0.97, 0.88, 0.66)


## Egy ház. A spec kulcsai: w, h (fal), roof (tetőmagasság), shift (a gerinc eltolása oldalra), deep,
## wall és tile (színek), eave (a tető túlnyúlása).
static func shell(ink: SolidMesh, rng: RandomNumberGenerator, at: Vector3, spec: Dictionary) -> void:
	var w: float = spec.w
	var h: float = spec.h
	var roof: float = spec.roof
	var shift: float = spec.get("shift", 0.0)
	var deep: float = spec.get("deep", 190.0)
	var eave: float = spec.get("eave", 24.0)
	var wall: Color = spec.wall
	var tile: Color = spec.tile
	var half := w * 0.5
	var back := at.z - deep
	# Kő lábazat.
	ink.stuff = SolidMesh.Stuff.STONE
	if spec.get("footing", true) and spec.get("body", "") != "jetty":
		ink.box(at + Vector3(0, -6, -deep * 0.5), Vector3(w + 10, 24, deep + 10), STONE.darkened(0.1), STONE.darkened(0.25))
	var front := PackedVector2Array([Vector2(at.x - half, at.y), Vector2(at.x + half, at.y), Vector2(at.x + half, at.y + h), Vector2(at.x + shift, at.y + h + roof), Vector2(at.x - half, at.y + h)])
	ink.stuff = SolidMesh.Stuff.PLASTER
	ink.prism(front, at.z, back, wall, wall.darkened(0.08))
	# Favázas gerendák.
	ink.stuff = SolidMesh.Stuff.WOOD
	var beam := WOOD.darkened(0.04)
	for x: float in [-half + 5, half - 5]:
		ink.box(at + Vector3(x, 16, 1), Vector3(10, h - 14, 5), beam, beam.darkened(0.1))
	ink.box(at + Vector3(0, h - 8, 1.5), Vector3(w, 10, 5), beam, beam.darkened(0.1))
	if spec.get("frame_beam", spec.get("frame", true) is bool and spec.get("frame", true)):
		# Gerincoszlop: a padlásablak tetejétől (ha nincs, az eresz gerendájától) a gerincig.
		var post: Vector2 = spec.get("post_from", Vector2(0, h))
		var up_to := Vector2(shift, h + roof - 6.0) - post
		# Ha az ablak nem a gerinc alatt van, a ferde oszlop furcsa lenne: inkább elmarad.
		if up_to.y > 12.0 and absf(up_to.x) < 6.0:
			ink.box(at + Vector3(post.x, post.y, 1), Vector3(7, up_to.length(), 4), beam, beam.darkened(0.1), Basis(Vector3.BACK, -atan2(up_to.x, up_to.y)))
	# Melyik oldalán van ereszcsatorna: alapból mindkettőn.
	var gutters: Array = spec.get("gutters", [-1.0, 1.0]) if ink.water != null else []
	# Elöl csak az egyik sarkán fut le ejtőcső (hogy melyiken, a ház helye dönti el); a nagy háznak kettő kell.
	var pipes: Array = spec.get("pipes", gutters if gutters.size() < 2 or w > 300.0 else [pipe_side(at.x)])
	# Tető két síkból: sötét aljzat, rajta egyenként a cserepek, elöl deszkaszegély, a gerincen kúpcserepek.
	var top := Vector2(at.x + shift, at.y + h + roof)
	for side: float in [-1.0, 1.0]:
		var foot := Vector2(at.x + half * side, at.y + h)
		var way := (foot - top).normalized()
		var end := foot + way * eave
		var up := way.orthogonal() * -side
		if up.y < 0.0:
			up = -up
		ink.stuff = SolidMesh.Stuff.WOOD
		ink.prism(MountainHut._ccw(PackedVector2Array([top + Vector2(0, 2), end, end + up * 8.0, top + Vector2(0, 10)])), at.z + 20, back - 14, tile.darkened(0.35), tile.darkened(0.45))
		_verge(ink, top, end, up, at.z + 20)
		tiles(ink, top, end, up, at.z + 23, back - 15, tile, spec.get("fine", true))
		if ink.water != null:
			_wash(ink, top, end, up, at.z + 23, back - 15)
		if gutters.has(side):
			# A cső a ház sarkán fut le; a drop pontjai a falhoz képest vannak megadva, a jobb oldalra.
			var drop: Array = []
			for point: Vector3 in spec.get("drop", []):
				drop.append(at + point * Vector3(side, 1, 1))
			RainGutter.gable(ink, end + way * 5.0 + up * 8.5, side, at.z + 26, back - 16, at + Vector3(side * (half - 5.0), 0, 9.6), drop, spec.get("fine", true), pipes.has(side) and spec.get("fine", true))
			if pipes.has(side) and not spec.get("fine", true):
				var hole := end + way * 5.0 + up * 8.5
				_far_pipe(ink, Vector3(hole.x + side * 1.4, hole.y - 4.2 - RainGutter.WIDE, at.z + 9.6), at.x + side * (half - 5.0), drop, side)
		# A régi tetősorok véletlenszámai: így a falu többi része a helyén marad.
		for i in int(top.distance_to(end) / 26.0):
			rng.randf_range(0.0, 0.1)
			rng.randf_range(0.0, 0.08)
	_ridge(ink, Vector3(top.x, top.y + 10.0, at.z + 25), back - 16, tile, spec.get("fine", true))
	ink.stuff = SolidMesh.Stuff.STONE
	if spec.get("chimney", false):
		var span := chimney_span(spec)
		chimney(ink, at + Vector3(float(spec.get("chimney_x", half * 0.45)), span.x, -deep * 0.45), span.y - span.x)
	ink.stuff = SolidMesh.Stuff.SMOOTH


## Melyik sarkán fut le az ejtőcső annak a háznak, amelyiknek mindegy.
static func pipe_side(x: float) -> float:
	return 1.0 if posmod(int(absf(x)) / 7, 2) == 0 else -1.0


## Hol lép ki a kémény a tetőből (x) és meddig ér (y), a ház aljától mérve. A tető azon oldalával számol, ahol áll.
static func chimney_span(spec: Dictionary) -> Vector2:
	var half := float(spec.w) * 0.5
	var shift: float = spec.get("shift", 0.0)
	var x: float = spec.get("chimney_x", half * 0.45)
	var side := 1.0 if x >= shift else -1.0
	var edge := half * side
	# A tető síkja a kémény lejtő felőli sarkánál: onnan indul, hogy sehol ne lebegjen.
	var low := clampf((edge - (x + 16.0 * side)) / (edge - shift), 0.0, 1.0)
	var middle := clampf((edge - x) / (edge - shift), 0.0, 1.0)
	return Vector2(float(spec.h) + float(spec.roof) * low - 6.0, float(spec.h) + maxf(float(spec.roof) * middle + 58.0, float(spec.roof) + 16.0))


## Téglakémény: bádogszoknya nélkül is a tetőn ül, a tetején párkány, fedkő és két cserépcső.
static func chimney(ink: SolidMesh, at: Vector3, tall: float) -> void:
	var brick := Color(0.66, 0.42, 0.36)
	ink.stuff = SolidMesh.Stuff.STONE
	ink.box(at, Vector3(28, tall, 28), brick, brick.darkened(0.16))
	# Néhány téglasor az elején.
	for row in int((tall - 14.0) / 9.0):
		for k in 2:
			var tone := brick.lightened(0.05 + 0.07 * fposmod(row * 0.37 + k * 0.6, 1.0))
			ink.box(at + Vector3((k - 0.5) * 13.4 + (3.2 if row % 2 == 0 else -3.2), 3 + row * 9.0, 14.2), Vector3(12.2, 7.4, 1.6), tone, tone.darkened(0.1))
	ink.box(at + Vector3(0, tall - 9, 0), Vector3(32, 5, 32), brick.lightened(0.08), brick.darkened(0.05))
	ink.box(at + Vector3(0, tall - 4, 0), Vector3(37, 6, 37), STONE.darkened(0.08), STONE.darkened(0.22))
	for x: float in [-7.0, 7.0]:
		ink.tube(PackedVector3Array([at + Vector3(x, tall + 1, 0), at + Vector3(x, tall + 12, 0), at + Vector3(x, tall + 14, 0)]), PackedFloat32Array([5.4, 4.6, 5.6]), Color(0.74, 0.46, 0.36), Color(0.78, 0.52, 0.42), 9)
	ink.stuff = SolidMesh.Stuff.SMOOTH


# Távoli ház ejtőcsöve: ugyanott fut, mint a RainGutter.gable() csöve, de bilincsek és kerekítés nélkül.
static func _far_pipe(ink: SolidMesh, hole: Vector3, corner_x: float, drop: Array, side: float) -> void:
	ink.stuff = SolidMesh.Stuff.SMOOTH
	var tin := RainGutter.TIN.lightened(0.06)
	var line := PackedVector3Array([hole + Vector3(0, 2.4, 0), hole - Vector3(0, 9, 0), Vector3(corner_x, hole.y - 9.0 - absf(hole.x - corner_x) * 0.85, hole.z)])
	for point: Vector3 in drop:
		line.append(point)
	var last := line[line.size() - 1]
	var ground: float = ink.water.floor_at.call(last.x, last.z + 10.0)
	var mouth := Vector3(last.x + side * 2.4, ground + 9.0, last.z + 11.0)
	line.append(Vector3(last.x, ground + 17.0, last.z))
	line.append(mouth)
	var radii := PackedFloat32Array()
	for i in line.size():
		radii.append(RainGutter.PIPE if i > 0 else RainGutter.PIPE + 1.8)
	ink.tube(line, radii, tin, tin, 5)
	ink.stuff = SolidMesh.Stuff.STONE
	ink.box(Vector3(mouth.x + side * 0.6, ground - 4.0, mouth.z + 11.0), Vector3(20, 6.4, 32), STONE.lightened(0.02), STONE.darkened(0.2))
	ink.stuff = SolidMesh.Stuff.SMOOTH
	ink.water.pour(mouth, Vector2(side * 0.12, 1.0).normalized(), 58.0)


# Deszkaszegély a tető elülső élén.
static func _verge(ink: SolidMesh, top: Vector2, end: Vector2, up: Vector2, z: float, wide := 15.0) -> void:
	var way := (end - top).normalized()
	var turn := Basis(Vector3(way.x, way.y, 0), Vector3(up.x, up.y, 0), Vector3(way.x, way.y, 0).cross(Vector3(up.x, up.y, 0)))
	var middle := top.lerp(end, 0.5) - up * wide * 0.34
	ink.box(Vector3(middle.x, middle.y, z + 1.5), Vector3(top.distance_to(end) + 6.0, wide, 5), WOOD.lightened(0.05), WOOD.darkened(0.12), turn)


## Hódfarkú cserepek egy tetősíkon, félig eltolt sorokban, egymásra lapolva. A top a gerinc, az end az eresz (x, y),
## a front és a back a tető két vége (z). A fine nélküli cserepek nagyobbak és egyszerűbbek (távoli házakra).
static func tiles(ink: SolidMesh, top: Vector2, end: Vector2, up: Vector2, front: float, back: float, tile: Color, fine := true, seat := 8.5) -> void:
	var own := RandomNumberGenerator.new()
	own.seed = int(absf(top.x * 7.0 + top.y * 3.0 + end.x))
	ink.stuff = SolidMesh.Stuff.STONE
	# A cserepek alatt ott a tető sima síkja, az árnyékhoz az is elég.
	ink.casts = false
	var way := (end - top).normalized()
	var long := top.distance_to(end)
	var rows := maxi(3, roundi(long / (19.0 if fine else 30.0)))
	var step := long / rows
	var many := maxi(3, roundi((front - back) / (21.0 if fine else 34.0)))
	var wide := (front - back) / many
	var place := func(s: float, z: float, lift: float) -> Vector3:
		return Vector3(top.x + way.x * s + up.x * lift, top.y + way.y * s + up.y * lift, z)
	# Merre van a felső oldala: ettől függ a háromszögek körüljárása.
	var flip := Vector3(way.x, way.y, 0).cross(Vector3.BACK).dot(Vector3(up.x, up.y, 0)) < 0.0
	for r in rows:
		var from := r * step - 2.0
		var to := (r + 1) * step + (5.0 if fine else 4.0)
		var odd := r % 2
		for k in many + odd:
			var z0 := front - (k - odd * 0.5) * wide
			var z1 := z0 - wide + 1.4
			z0 = minf(z0, front)
			z1 = maxf(z1, back)
			if z0 - z1 < 3.0:
				continue
			var middle := (z0 + z1) * 0.5
			var half := (z0 - z1) * 0.5
			var tone := tile.lerp(Color(0.8, 0.5, 0.38) if own.randf() < 0.5 else Color(0.38, 0.3, 0.32), own.randf_range(0.0, 0.2)).lightened(own.randf_range(0.0, 0.1))
			var wobble := own.randf_range(-0.8, 0.8)
			# A tető elejétől távolabb a cserepek élükről látszanak, ott kevesebb töréssel is ugyanolyanok.
			var arc := (5 if k < 2 else 3) if fine else 1
			var rim := PackedVector3Array()
			var foot := PackedVector3Array()
			for j in arc + 1:
				var a := PI * j / arc
				var s := to - (half * 0.62) * (1.0 - sin(a)) if fine else to
				rim.append(place.call(s, middle + cos(a) * half, seat + 5.0 + wobble))
				foot.append(place.call(s, middle + cos(a) * half, seat + 0.5))
			var high: Vector3 = place.call(from, z0, seat)
			var low: Vector3 = place.call(from, z1, seat)
			var edge := tone.lightened(0.1)
			var dark := tone.darkened(0.12)
			var shade := tone.darkened(0.42)
			for j in arc:
				var a := low if j >= arc / 2 else high
				if flip:
					ink.tri(a, rim[j], rim[j + 1], dark, edge, edge)
					ink.quad(rim[j], foot[j], foot[j + 1], rim[j + 1], shade, shade, shade, shade)
				else:
					ink.tri(a, rim[j + 1], rim[j], dark, edge, edge)
					ink.quad(rim[j + 1], foot[j + 1], foot[j], rim[j], shade, shade, shade, shade)
			var peak := rim[arc / 2]
			if flip:
				ink.tri(high, peak, low, dark, edge, dark)
			else:
				ink.tri(high, low, peak, dark, dark, edge)
	ink.done()
	ink.casts = true
	ink.stuff = SolidMesh.Stuff.SMOOTH


# A tetősíkon lefutó esővíz.
static func _wash(ink: SolidMesh, top: Vector2, end: Vector2, up: Vector2, front: float, back: float) -> void:
	var a := top + up * 15.5
	var d := end + (end - top).normalized() * 5.0 + up * 15.5
	ink.water.roof(ink.place * Vector3(a.x, a.y, front), ink.place * Vector3(a.x, a.y, back), ink.place * Vector3(d.x, d.y, back), ink.place * Vector3(d.x, d.y, front))


# Kúpcserepek a gerincen: félcső alakú, egymásra csúsztatott cserepek, elöl habarccsal kikenve.
static func _ridge(ink: SolidMesh, at: Vector3, back: float, tile: Color, fine: bool, size := 1.0) -> void:
	ink.stuff = SolidMesh.Stuff.STONE
	var parts := maxi(1, roundi((at.z - back) / (25.0 if fine else 62.0)))
	var step := (at.z - back) / parts
	var arc := 8 if fine else 5
	var center := at - Vector3(0, 6.5 * size, 0)
	# A keresztmetszete: fent kerek, a két alsó széle ráfekszik a tetősíkokra.
	var around := func(k: int, r: float, z: float) -> Vector3:
		var a := lerpf(-1.92, 1.92, float(k) / arc)
		return Vector3(center.x + sin(a) * r, center.y + cos(a) * r, z)
	for i in parts:
		var z := at.z - i * step
		var tone := tile.lightened(0.03 + 0.06 * (i % 3))
		var low := tone.darkened(0.14)
		var front := 13.6 * size
		var end := 11.0 * size
		var lip := 3.6 if fine else 6.0
		for k in arc:
			var out: Vector3 = (around.call(k, 1.0, 0.0) + around.call(k + 1, 1.0, 0.0)) * 0.5 - Vector3(center.x, center.y, 0)
			# Vastagabb perem elöl, aztán a hátrafelé szűkülő félcső, ami a következő alá csúszik.
			ink.face(around.call(k, front + 1.5, z), around.call(k + 1, front + 1.5, z), around.call(k + 1, front + 1.5, z - lip), around.call(k, front + 1.5, z - lip), out, tone.lightened(0.08), tone)
			ink.face(around.call(k, front, z - lip), around.call(k + 1, front, z - lip), around.call(k + 1, end, z - step - 5.0), around.call(k, end, z - step - 5.0), out, tone, low)
			# A homlokéle: látszik, hogy vékony cserép, nem tömör rönk.
			ink.face(around.call(k, front + 1.5, z), around.call(k + 1, front + 1.5, z), around.call(k + 1, front - 2.0, z), around.call(k, front - 2.0, z), Vector3.BACK, tone.lightened(0.14), tone.lightened(0.05))
			if i == 0:
				ink.face(around.call(k, front - 2.0, z), around.call(k + 1, front - 2.0, z), around.call(k + 1, front - 2.0, z - 5.0), around.call(k, front - 2.0, z - 5.0), -out, low.darkened(0.25), low.darkened(0.45))
	# Habarcs a legelső cserép alatt, kicsit beljebb.
	var fill := PackedVector2Array()
	for k in arc + 1:
		var p: Vector3 = around.call(k, 11.8 * size, 0.0)
		fill.append(Vector2(p.x, p.y))
	ink.stuff = SolidMesh.Stuff.PLASTER
	ink.prism(MountainHut._ccw(fill), at.z - 3.6, at.z - 12.0, Color(0.7, 0.66, 0.61), Color(0.6, 0.56, 0.52))
	ink.stuff = SolidMesh.Stuff.SMOOTH


static func door(ink: SolidMesh, at: Vector3, wide := 44.0, tall := 86.0, color := WOOD) -> void:
	ink.stuff = SolidMesh.Stuff.STONE
	ink.prism(MountainHut._arch(at, wide + 14, tall + 9), at.z + 6, at.z, STONE.lightened(0.05), STONE.darkened(0.1))
	ink.stuff = SolidMesh.Stuff.WOOD
	ink.prism(MountainHut._arch(at, wide, tall), at.z + 8, at.z, color, color.darkened(0.3))
	for i in 3:
		ink.box(at + Vector3((i - 1) * wide * 0.25, 4, 8.4), Vector3(1.6, tall - wide * 0.4, 1.4), color.darkened(0.4), color.darkened(0.4))
	ink.box(at + Vector3(wide * 0.32, tall * 0.4, 9.5), Vector3(5, 5, 5), Color(0.87, 0.72, 0.4), Color(0.7, 0.55, 0.3))
	ink.stuff = SolidMesh.Stuff.STONE
	ink.box(at + Vector3(0, -3, 14), Vector3(wide + 18, 8, 20), STONE.lightened(0.1), STONE)
	ink.stuff = SolidMesh.Stuff.SMOOTH


## Négyosztatú ablak; a kind: "square", "arch" vagy "gable" (háromszög alakú padlásablak).
static func window(ink: SolidMesh, at: Vector3, w: float, h: float, kind := "square", frame := WOOD) -> void:
	ink.stuff = SolidMesh.Stuff.WOOD
	var outer: PackedVector2Array
	var inner: PackedVector2Array
	match kind:
		"arch":
			outer = MountainHut._arch(at - Vector3(0, 4, 0), w + 9, h + 9)
			inner = MountainHut._arch(at, w, h)
		"round":
			outer = PackedVector2Array()
			inner = PackedVector2Array()
			for k in 14:
				var way := Vector2.from_angle(TAU * k / 14.0)
				outer.append(Vector2(at.x, at.y + h * 0.5) + way * (w * 0.5 + 5.0))
				inner.append(Vector2(at.x, at.y + h * 0.5) + way * w * 0.5)
		"gable":
			outer = PackedVector2Array([Vector2(at.x - w * 0.5 - 7, at.y - 4), Vector2(at.x + w * 0.5 + 7, at.y - 4), Vector2(at.x, at.y + h + 10)])
			inner = PackedVector2Array([Vector2(at.x - w * 0.5, at.y), Vector2(at.x + w * 0.5, at.y), Vector2(at.x, at.y + h)])
		_:
			outer = PackedVector2Array([Vector2(at.x - w * 0.5 - 4, at.y - 4), Vector2(at.x + w * 0.5 + 4, at.y - 4), Vector2(at.x + w * 0.5 + 4, at.y + h + 4), Vector2(at.x - w * 0.5 - 4, at.y + h + 4)])
			inner = PackedVector2Array([Vector2(at.x - w * 0.5, at.y), Vector2(at.x + w * 0.5, at.y), Vector2(at.x + w * 0.5, at.y + h), Vector2(at.x - w * 0.5, at.y + h)])
	ink.prism(outer, at.z + 6, at.z - 1, frame.darkened(0.15), frame.darkened(0.3))
	ink.pane(inner, at.z + 7.4, fposmod(at.x * 0.0731 + at.y * 0.0417, 1.0))
	ink.box(at + Vector3(0, 0, 8), Vector3(2.6, h - (0.0 if kind == "square" else (0.6 if kind != "gable" else 6.0)), 2), frame.darkened(0.2), frame.darkened(0.2))
	var cross := h * (0.45 if kind != "gable" else 0.36)
	ink.box(at + Vector3(0, cross, 8), Vector3(w * (1.0 if kind != "gable" else 0.62), 2.6, 2), frame.darkened(0.2), frame.darkened(0.2))
	if kind != "gable" and kind != "round":
		ink.box(at + Vector3(0, -9, 8), Vector3(w + 14, 5, 12), frame, frame.darkened(0.2))
	ink.stuff = SolidMesh.Stuff.SMOOTH


## Virágláda az ablak alá, két falhoz csavarozott konzolon, muskátlikkal.
static func flower_box(ink: SolidMesh, rng: RandomNumberGenerator, at: Vector3, w: float, fine := true, drop := 40.0) -> void:
	ink.stuff = SolidMesh.Stuff.WOOD
	for x: float in [-0.34, 0.34]:
		var seat := at + Vector3(w * x, 0, 0)
		if drop > 24.0:
			ink.box(seat + Vector3(0, -drop, 2), Vector3(4.6, drop - 19.0, 3.4), WOOD.darkened(0.08), WOOD.darkened(0.22))
		ink.box(seat + Vector3(0, -24, 10.5), Vector3(4.2, 3.6, 20), WOOD.darkened(0.02), WOOD.darkened(0.2))
		if drop >= 30.0:
			ink.beam(seat + Vector3(0, 2.0 - drop, 3), seat + Vector3(0, -23, 18), 3.4, WOOD.darkened(0.04), WOOD.darkened(0.2))
	# A láda két deszkából, peremmel, benne föld.
	ink.box(at + Vector3(0, -20.6, 13), Vector3(w, 6.0, 16), WOOD.lightened(0.02), WOOD.darkened(0.18))
	ink.box(at + Vector3(0, -14.2, 13), Vector3(w, 6.0, 16), WOOD.lightened(0.1), WOOD.darkened(0.06))
	for x: float in [-1.0, 1.0]:
		ink.box(at + Vector3(x * (w * 0.5 - 1.4), -21, 13), Vector3(3.4, 13.6, 17.6), WOOD.lightened(0.14), WOOD.darkened(0.08))
	ink.stuff = SolidMesh.Stuff.SMOOTH
	ink.box(at + Vector3(0, -8.6, 13), Vector3(w - 4, 1.4, 13), Color(0.36, 0.27, 0.22), Color(0.3, 0.22, 0.18))
	var tones := [Color(0.86, 0.32, 0.32), Color(0.94, 0.55, 0.6), Color(0.96, 0.92, 0.86)]
	var many := maxi(3, int(w / 9.0))
	var first := rng.randi() % 3
	if not fine:
		_far_flowers(ink, rng, at + Vector3(0, -8, 13), w - 6.0, tones, first)
		return
	for i in many:
		TownThings.geranium(ink, rng, at + Vector3((i - (many - 1) * 0.5) * (w - 9.0) / many, -8, 13 + rng.randf_range(-3, 3)), tones[(first + i / 2) % 3], rng.randf_range(0.85, 1.1))


# Messziről nézve ennyi látszik a muskátlikból: egy levélsáv és fölötte színes, gömbölyded fejek.
static func _far_flowers(ink: SolidMesh, rng: RandomNumberGenerator, at: Vector3, w: float, tones: Array, first: int) -> void:
	var many := maxi(3, int(w / 7.0))
	var green := Color(0.42, 0.56, 0.33)
	for i in many:
		var spot := at + Vector3((i - (many - 1) * 0.5) * w / many, 0, rng.randf_range(-2, 3))
		ink.tri(spot + Vector3(-4.6, 0, 2), spot + Vector3(4.6, 0, 2), spot + Vector3(rng.randf_range(-3, 3), 7.5, 3), green.darkened(0.16), green.darkened(0.16), green.lightened(0.1))
		ink.ball(spot + Vector3(rng.randf_range(-1.5, 1.5), rng.randf_range(6.5, 9.5), 2), Vector3(6.4, 5.4, 5), tones[(first + i / 2) % 3], 5, 3)
	ink.done()


## Erkély: falba kötött gerendák és könyökfák tartják, a korlátja három oldalon körbefut. Az at a padló szintje a falnál.
## A blocks az ablakok és ajtók téglalapjai az at-hoz képest: a könyökfák nem lógnak beléjük.
static func balcony(ink: SolidMesh, at: Vector3, w: float, blocks: Array = []) -> void:
	ink.stuff = SolidMesh.Stuff.WOOD
	var deep := 40.0
	var half := w * 0.5
	var rail := WOOD.lightened(0.14)
	# Tartók: a fal mellett oszlopfa, a padló alatt gerenda, köztük ferde könyökfa.
	var braces := maxi(2, roundi(w / 100.0) + 1)
	for i in braces:
		var x := lerpf(-half + 7.0, half - 7.0, float(i) / (braces - 1))
		var hang := 54.0
		for block: Rect2 in blocks:
			if block.position.x < x + 5.0 and block.end.x > x - 5.0 and block.position.y < -14.0:
				hang = minf(hang, -block.end.y - 2.0)
		ink.box(at + Vector3(x, -14, deep * 0.5 - 1), Vector3(8, 7, deep + 2), WOOD.lightened(0.02), WOOD.darkened(0.2))
		if hang < 26.0:
			continue
		ink.box(at + Vector3(x, -hang, 3), Vector3(8, hang - 8.0, 6), WOOD.lightened(0.02), WOOD.darkened(0.2))
		ink.beam(at + Vector3(x, 8.0 - hang, 4), at + Vector3(x, -10, deep - 7), 6.4, WOOD.lightened(0.05), WOOD.darkened(0.16))
	ink.box(at + Vector3(0, -15, deep - 2), Vector3(w, 7, 6), WOOD, WOOD.darkened(0.2))
	# Padló deszkánként.
	var planks := maxi(3, roundi(w / 14.0))
	for i in planks:
		ink.box(at + Vector3(lerpf(-half, half, (i + 0.5) / planks), -7, deep * 0.5 + 1), Vector3(w / planks - 0.8, 4.6, deep + 5), WOOD.lightened(0.08 + 0.05 * (i % 2)), WOOD.darkened(0.12))
	# Korlát: sarokoszlopok, elöl és a két oldalán is végigfutó kapaszkodó és pálcák.
	var front := deep
	for x: float in [-half + 3.0, half - 3.0]:
		for z: float in [3.0, front]:
			ink.box(at + Vector3(x, -3, z), Vector3(6, 41, 6), WOOD.lightened(0.06), WOOD.darkened(0.1))
			ink.box(at + Vector3(x, 38, z), Vector3(7.6, 2.6, 7.6), rail, WOOD)
		for y: float in [2.0, 32.0]:
			ink.box(at + Vector3(x, y, (front + 3.0) * 0.5), Vector3(4.6, 4.2, front - 3.0), rail, WOOD.darkened(0.04))
		for k in 3:
			ink.box(at + Vector3(x, 4, lerpf(3.0, front, (k + 1) / 4.0)), Vector3(3.4, 30, 3.4), WOOD.lightened(0.04), WOOD.darkened(0.12))
	for y: float in [2.0, 32.0]:
		ink.box(at + Vector3(0, y, front), Vector3(w - 6, 4.2 if y < 10.0 else 5.2, 5.4), rail, WOOD.darkened(0.04))
	var bars := maxi(3, roundi(w / 13.0))
	for i in range(1, bars):
		ink.box(at + Vector3(lerpf(-half + 3.0, half - 3.0, float(i) / bars), 4, front), Vector3(4.2, 30, 3.6), WOOD.lightened(0.04), WOOD.darkened(0.12))
	ink.stuff = SolidMesh.Stuff.SMOOTH


## Kis vaslámpás a falon, kovácsolt karon. Az at a kar töve a falon.
static func wall_lamp(ink: SolidMesh, at: Vector3) -> void:
	var iron := Color(0.27, 0.27, 0.33)
	ink.box(at + Vector3(0, -6, 1), Vector3(5, 14, 2.4), iron, iron)
	ink.box(at + Vector3(0, 2, 8), Vector3(2.4, 2.4, 14), iron, iron)
	var seat := at + Vector3(0, -14, 14)
	ink.box(seat, Vector3(8, 12, 8), iron.lightened(0.06), iron)
	ink.box(seat + Vector3(0, 12, 0), Vector3(11, 2.4, 11), iron.lightened(0.14), iron)
	ink.pane(PackedVector2Array([Vector2(seat.x - 3, seat.y + 1.6), Vector2(seat.x + 3, seat.y + 1.6), Vector2(seat.x + 3, seat.y + 10.6), Vector2(seat.x - 3, seat.y + 10.6)]), seat.z + 4.7, 0.4, 0.2)


## Óratorony zsindelyes toronysisakkal. A mutatóit a ClockHands adja, a helyük a clock_face().
static func clock_face(at: Vector3, tall: float) -> Vector3:
	return at + Vector3(0, tall - 92, 76)


static func clock_tower(ink: SolidMesh, at: Vector3, tall: float) -> void:
	var wall := Color(0.78, 0.71, 0.63)
	ink.stuff = SolidMesh.Stuff.PLASTER
	ink.box(at + Vector3(0, -10, 0), Vector3(150, tall, 150), wall, wall.darkened(0.12))
	ink.stuff = SolidMesh.Stuff.STONE
	for side: float in [-1.0, 1.0]:
		for i in int(tall / 34.0):
			ink.box(at + Vector3(side * 70, i * 34.0, 72), Vector3(22 if i % 2 == 0 else 15, 30, 14), STONE.lightened(0.04 * (i % 3)), STONE.darkened(0.06))
	ink.box(at + Vector3(0, tall - 178, 4), Vector3(172, 10, 172), STONE.darkened(0.05), STONE.darkened(0.2))
	ink.box(at + Vector3(0, tall - 12, 4), Vector3(178, 14, 178), STONE.darkened(0.05), STONE.darkened(0.2))
	ink.stuff = SolidMesh.Stuff.SMOOTH
	# Lépcsőházi résablakok és a toronyőr ajtaja.
	for y: float in [tall - 262.0, tall - 372.0]:
		window(ink, at + Vector3(0, y, 75), 20, 46, "arch", STONE.darkened(0.3))
	door(ink, at + Vector3(0, 4, 75), 46, 88, WOOD.darkened(0.1))
	# Falkötő vasak.
	for x: float in [-44.0, 44.0]:
		for lean: float in [-0.7, 0.7]:
			ink.box(at + Vector3(x + lean * 11.0, tall - 222.0, 75.5), Vector3(3.4, 22, 2.4), INK.lightened(0.12), INK, Basis(Vector3.BACK, lean))
	# Számlap.
	var face := clock_face(at, tall)
	ink.tube(PackedVector3Array([face, face + Vector3(0, 0, 7)]), PackedFloat32Array([66, 64]), WOOD.darkened(0.1), WOOD.darkened(0.1), 28)
	ink.tube(PackedVector3Array([face + Vector3(0, 0, 7), face + Vector3(0, 0, 9)]), PackedFloat32Array([57, 56]), Color(0.97, 0.93, 0.82), Color(0.97, 0.93, 0.82), 28)
	for i in 12:
		var a := TAU * i / 12.0
		var long := 13.0 if i % 3 == 0 else 8.0
		ink.box(face + Vector3(sin(a) * 47.0, cos(a) * 47.0, 9.4) - Basis(Vector3.BACK, -a) * Vector3(0, long * 0.5, 0), Vector3(4, long, 2), INK, INK, Basis(Vector3.BACK, -a))
	ink.tube(PackedVector3Array([face + Vector3(0, 0, 11), face + Vector3(0, 0, 17)]), PackedFloat32Array([6, 5]), Color(0.8, 0.6, 0.3), Color(0.8, 0.6, 0.3), 10)
	spire(ink, at + Vector3(0, tall + 2.0, 4), Color(0.42, 0.37, 0.52))


## Toronysisak: négyoldalú, meredek zsindelytető, az eresznél kicsit kihajlik. A csúcsán réz gomb és tüske.
static func spire(ink: SolidMesh, at: Vector3, tile: Color, wide := 106.0, tall := 262.0) -> void:
	# A felület a csúcstól lefelé: magasság és félszélesség.
	var shape := [Vector2(tall, 3), Vector2(46, wide * 0.72), Vector2(16, wide * 0.87), Vector2(0, wide)]
	ink.stuff = SolidMesh.Stuff.WOOD
	ink.box(at + Vector3(0, -7, 0), Vector3(wide * 1.93, 8, wide * 1.93), WOOD, WOOD.darkened(0.2))
	ink.stuff = SolidMesh.Stuff.STONE
	var own := RandomNumberGenerator.new()
	own.seed = 16
	for turn in 4:
		var way := Basis(Vector3.UP, turn * PI * 0.5)
		# A zsindelyek alatt sötétebb sík; hátul ennyi is elég.
		for i in shape.size() - 1:
			var up: Vector2 = shape[i]
			var low: Vector2 = shape[i + 1]
			ink.face(at + way * Vector3(-up.y, up.x, up.y), at + way * Vector3(up.y, up.x, up.y), at + way * Vector3(low.y, low.x, low.y), at + way * Vector3(-low.y, low.x, low.y), way * Vector3(0, 0.3, 1), tile.darkened(0.3), tile.darkened(0.34))
		if turn != 2:
			_shingles(ink, at, way, shape, tile, own)
	ink.done()
	# Élcserepek a négy sarkon.
	for corner: Vector3 in [Vector3(-1, 0, 1), Vector3(1, 0, 1), Vector3(1, 0, -1), Vector3(-1, 0, -1)]:
		var line := PackedVector3Array()
		var radii := PackedFloat32Array()
		for spot: Vector2 in shape:
			line.append(at + corner * (spot.y + 1.0) + Vector3(0, spot.x + 1.5, 0))
			radii.append(lerpf(6.0, 3.0, spot.x / tall))
		ink.tube(line, radii, tile.darkened(0.16), tile.darkened(0.24), 6)
	ink.stuff = SolidMesh.Stuff.SMOOTH
	var copper := Color(0.8, 0.6, 0.3)
	var top := at + Vector3(0, tall, 0)
	ink.tube(PackedVector3Array([top - Vector3(0, 12, 0), top + Vector3(0, 6, 0)]), PackedFloat32Array([11, 5]), tile.darkened(0.3), tile.darkened(0.2), 10)
	ink.ball(top + Vector3(0, 14, 0), Vector3(20, 20, 20), copper, 12, 7)
	ink.tube(PackedVector3Array([top + Vector3(0, 20, 0), top + Vector3(0, 60, 0)]), PackedFloat32Array([2.6, 0.9]), copper, copper.lightened(0.15), 6)


# Félig eltolt sorokban fekvő, levágott sarkú zsindelyek egy oldalon.
static func _shingles(ink: SolidMesh, at: Vector3, way: Basis, shape: Array, tile: Color, rng: RandomNumberGenerator) -> void:
	var half := func(y: float) -> float:
		for i in shape.size() - 1:
			if y >= shape[i + 1].x:
				return remap(y, shape[i + 1].x, shape[i].x, shape[i + 1].y, shape[i].y)
		return shape[-1].y
	var tall: float = shape[0].x
	var rows := 14
	for r in rows:
		# Alul nagyobb, fölfelé egyre kisebb sorok.
		var low := tall * 0.94 * pow(float(r) / rows, 0.94)
		var high := tall * 0.94 * pow(float(r + 1) / rows, 0.94) + 4.0
		var reach: float = half.call(low)
		var many := maxi(2, roundi(reach * 2.0 / 25.0))
		var part := reach * 2.0 / many
		for k in many + r % 2:
			var from := -reach + part * (k - 0.5 * (r % 2))
			var left := maxf(from + 0.7, -reach)
			var right := minf(from + part - 0.7, reach)
			if right - left < 3.0:
				continue
			var tone := tile.lightened(rng.randf_range(0.0, 0.13)) if rng.randf() < 0.7 else tile.darkened(rng.randf_range(0.0, 0.1))
			# Fölfelé a sorral együtt keskenyedik.
			var thin: float = float(half.call(high)) / reach
			var bend := low + (high - low) * 0.3
			var spot := func(x: float, y: float, lift: float) -> Vector3:
				return at + way * Vector3(x, y, float(half.call(y)) + lift)
			var cut := (right - left) * 0.24
			var squeeze := lerpf(1.0, thin, 0.3)
			ink.face(spot.call(left * thin, high, 0.6), spot.call(right * thin, high, 0.6), spot.call(right * squeeze, bend, 3.8), spot.call(left * squeeze, bend, 3.8), way * Vector3(0, 0.3, 1), tone.darkened(0.12), tone)
			ink.face(spot.call(left * squeeze, bend, 3.8), spot.call(right * squeeze, bend, 3.8), spot.call(right - cut, low, 5.0), spot.call(left + cut, low, 5.0), way * Vector3(0, 0.3, 1), tone, tone.lightened(0.05))
			# Az alsó éle vastagságot mutat.
			ink.face(spot.call(left + cut, low, 5.0), spot.call(right - cut, low, 5.0), spot.call(right - cut, low, 0.8), spot.call(left + cut, low, 0.8), way * Vector3(0, -1, 0.2), tone.darkened(0.3), tone.darkened(0.36))


static func fence(ink: SolidMesh, from: Vector3, to: Vector3) -> void:
	ink.stuff = SolidMesh.Stuff.WOOD
	var parts := maxi(1, int(from.distance_to(to) / 34.0))
	for i in parts + 1:
		ink.box(from.lerp(to, float(i) / parts) + Vector3(0, -4, 0), Vector3(7, 44, 7), WOOD.lightened(0.1), WOOD.darkened(0.15))
	for y: float in [14.0, 31.0]:
		ink.tube(PackedVector3Array([from + Vector3(0, y, 4), to + Vector3(0, y, 4)]), PackedFloat32Array([2.8, 2.8]), WOOD.lightened(0.18), WOOD.lightened(0.12), 5)
	ink.stuff = SolidMesh.Stuff.SMOOTH


## Alacsony kőfal a (x, z) pontok mentén, a talajt követve. A floor_at adja a talaj magasságát.
static func wall(ink: SolidMesh, rng: RandomNumberGenerator, line: PackedVector2Array, tall: float, floor_at: Callable) -> void:
	ink.stuff = SolidMesh.Stuff.STONE
	var stone := STONE.darkened(0.04)
	for i in line.size() - 1:
		var a := line[i]
		var b := line[i + 1]
		var along := (b - a).normalized()
		var turn := Basis(Vector3.UP, -atan2(along.y, along.x))
		var parts := maxi(1, int(a.distance_to(b) / 46.0))
		var step := a.distance_to(b) / parts
		for k in parts:
			var p := a.lerp(b, (k + 0.5) / parts)
			var y: float = floor_at.call(p.x, p.y)
			var at := Vector3(p.x, y, p.y)
			var tone := stone.darkened(rng.randf_range(0.0, 0.08))
			ink.box(at - Vector3(0, 40, 0), Vector3(step + 1.5, tall + 40, 24), tone, tone.darkened(0.2), turn)
			# Néhány kiálló kő az oldalán.
			for n in 3:
				var chip := turn * Vector3(rng.randf_range(-step * 0.4, step * 0.4), 0, 12.5) + Vector3(0, rng.randf_range(6, tall - 16), 0)
				var size := Vector3(rng.randf_range(12, 20), rng.randf_range(8, 12), 3)
				var tint := stone.lightened(rng.randf_range(0.02, 0.12))
				if at.z > -800.0:
					ink.box(at + chip, size, tint, stone, turn)
				else:
					# Messziről a vastagsága egy képpont sincs: elég az eleje.
					var left := at + chip + turn * Vector3(-size.x * 0.5, 0, 1.5)
					var right := at + chip + turn * Vector3(size.x * 0.5, 0, 1.5)
					ink.casts = false
					ink.quad(left, right, right + Vector3(0, size.y, 0), left + Vector3(0, size.y, 0), stone, stone, tint, tint)
					ink.casts = true
			# Fedkő és minden második helyen egy kis orom.
			ink.box(at + Vector3(0, tall, 0), Vector3(step + 3, 8, 32), stone.lightened(0.1), stone, turn)
			if k % 2 == 0:
				ink.box(at + Vector3(0, tall + 8, 0), Vector3(step * 0.56, 15, 24), stone.lightened(0.06), stone.darkened(0.08), turn)
		# Oszlop a töréspontokon.
		if i > 0:
			post(ink, Vector3(a.x, floor_at.call(a.x, a.y), a.y), tall + 30.0)
	ink.stuff = SolidMesh.Stuff.SMOOTH


static func post(ink: SolidMesh, at: Vector3, tall: float, wide := 44.0) -> void:
	ink.stuff = SolidMesh.Stuff.STONE
	ink.box(at - Vector3(0, 190, 0), Vector3(wide, tall + 190, wide), STONE.darkened(0.04), STONE.darkened(0.22))
	# Rakott kövek az élein.
	for row in int(tall / 24.0):
		for side: float in [-1.0, 1.0]:
			var long := wide * (0.42 if (row + int(side > 0.0)) % 2 == 0 else 0.28)
			ink.box(at + Vector3(side * (wide - long) * 0.5, row * 24.0 + 1.0, wide * 0.5), Vector3(long, 21, 4), STONE.lightened(0.05 + 0.05 * (row % 3)), STONE)
	ink.box(at + Vector3(0, tall, 0), Vector3(wide + 12, 9, wide + 12), STONE.lightened(0.12), STONE)
	ink.prism(PackedVector2Array([Vector2(at.x - wide * 0.55, at.y + tall + 9), Vector2(at.x + wide * 0.55, at.y + tall + 9), Vector2(at.x, at.y + tall + 34)]), at.z + wide * 0.5, at.z - wide * 0.5, Color(0.6, 0.38, 0.34), Color(0.68, 0.43, 0.37))
	ink.stuff = SolidMesh.Stuff.SMOOTH


## Nyitott falukapu az út fölött: két oszlop, gerenda, kitárt faszárnyak.
static func gate(ink: SolidMesh, at: Vector3, tall := 178.0) -> void:
	ink.stuff = SolidMesh.Stuff.WOOD
	for z: float in [-98.0, 104.0]:
		post(ink, at + Vector3(0, 0, z), tall, 52.0)
	# A gerendák a mélység felé futnak, Lamby alattuk megy át.
	ink.box(at + Vector3(0, tall - 34, 3), Vector3(20, 22, 156), WOOD.lightened(0.04), WOOD.darkened(0.2))
	ink.box(at + Vector3(0, tall - 6, 3), Vector3(30, 10, 176), WOOD.lightened(0.14), WOOD)
	# A szárnya kifelé, az erdő felé nyílik.
	ink.place = Transform3D(Basis.from_scale(Vector3(-1, 1, 1)), at + Vector3(56, 2, -84))
	gate_leaf(ink, Vector3.ZERO, 66.0, 122.0)
	ink.place = Transform3D.IDENTITY
	ink.stuff = SolidMesh.Stuff.SMOOTH


## Kapuszárny: íves tetejű deszkák kereten, átlós merevítővel, kovácsolt pántokkal és karikával.
static func gate_leaf(ink: SolidMesh, at: Vector3, wide: float, tall: float) -> void:
	var iron := TownThings.IRON
	ink.stuff = SolidMesh.Stuff.WOOD
	const PLANKS := 6
	for i in PLANKS:
		var u := (i + 0.5) / PLANKS
		var tone := WOOD.lightened(0.03 + 0.08 * fposmod(i * 0.62, 1.0))
		ink.box(at + Vector3((u - 0.5) * wide, 0, 0), Vector3(wide / PLANKS - 1.0, tall - 16.0 + 16.0 * sin(u * PI * 0.5), 5), tone, tone.darkened(0.16))
	for y: float in [9.0, tall * 0.44, tall - 30.0]:
		ink.box(at + Vector3(0, y, 4), Vector3(wide - 2, 9, 4), WOOD.lightened(0.14), WOOD.darkened(0.04))
	ink.beam(at + Vector3(-wide * 0.43, 16, 4), at + Vector3(wide * 0.43, tall * 0.44, 4), 6.0, WOOD.lightened(0.12), WOOD.darkened(0.04))
	ink.beam(at + Vector3(-wide * 0.43, tall * 0.44 + 8, 4), at + Vector3(wide * 0.43, tall - 30, 4), 6.0, WOOD.lightened(0.12), WOOD.darkened(0.04))
	ink.stuff = SolidMesh.Stuff.SMOOTH
	# Hosszú, hegyes pántok szegekkel, a zsanér az oszlop felől.
	for y: float in [11.0, tall - 28.0]:
		ink.tube(PackedVector3Array([at + Vector3(wide * 0.5 + 3, y - 1, 4), at + Vector3(wide * 0.5 + 3, y + 8, 4)]), PackedFloat32Array([3.0, 3.0]), iron, iron.lightened(0.1), 8)
		ink.box(at + Vector3(wide * 0.16, y + 1.4, 6.6), Vector3(wide * 0.68, 4.4, 1.6), iron.lightened(0.1), iron)
		ink.box(at + Vector3(-wide * 0.22, y + 0.6, 6.6), Vector3(7, 6, 1.6), iron.lightened(0.1), iron)
		for k in 4:
			ink.ball(at + Vector3(-wide * 0.2 + k * wide * 0.2, y + 3.6, 7.8), Vector3(2.4, 2.4, 1.6), iron.lightened(0.28), 6, 4)
	var ring := PackedVector3Array()
	for k in 13:
		ring.append(at + Vector3(-wide * 0.36 + cos(TAU * k / 12.0) * 5.2, tall * 0.44 + 18.0 + sin(TAU * k / 12.0) * 5.2, 5.0))
	ink.tube(ring, TownThings._same(13, 1.1), iron.lightened(0.15), iron.lightened(0.15), 5)
	ink.ball(at + Vector3(-wide * 0.36, tall * 0.44 + 23.4, 4.6), Vector3(4, 4, 3.4), iron.lightened(0.1), 7, 4)


## Szalmabábu a kardforgatás gyakorlásához.
static func dummy(ink: SolidMesh, rng: RandomNumberGenerator, at: Vector3) -> void:
	ink.stuff = SolidMesh.Stuff.WOOD
	var straw := Color(0.86, 0.73, 0.45)
	ink.box(at + Vector3(0, -4, 0), Vector3(7, 60, 7), WOOD, WOOD.darkened(0.2))
	ink.box(at + Vector3(0, -3, 0), Vector3(44, 6, 7), WOOD, WOOD.darkened(0.2))
	ink.tube(PackedVector3Array([at + Vector3(0, 24, 0), at + Vector3(0, 32, 0), at + Vector3(0, 60, 0), at + Vector3(0, 68, 0)]), PackedFloat32Array([11, 14, 13, 6]), straw.darkened(0.1), straw, 9)
	ink.tube(PackedVector3Array([at + Vector3(-33, 57, 0), at + Vector3(33, 57, 0)]), PackedFloat32Array([4.5, 4.5]), straw, straw, 7)
	ink.rock(at + Vector3(0, 66, 0), Vector3(23, 25, 23), straw.lightened(0.08), rng, 9, 5)
	for y: float in [38.0, 50.0]:
		ink.tube(PackedVector3Array([at + Vector3(0, y, 0), at + Vector3(0, y + 3.5, 0)]), PackedFloat32Array([14.8, 14.8]), Color(0.66, 0.24, 0.21), Color(0.66, 0.24, 0.21), 9)
	ink.stuff = SolidMesh.Stuff.SMOOTH


static func sign_text(at: Vector3, words: String, size := 0.24) -> Label3D:
	var text := Label3D.new()
	text.text = words
	text.font_size = 64
	text.pixel_size = size
	text.outline_size = 0
	text.modulate = SIGN
	text.add_to_group("signs")
	text.position = at
	return text
