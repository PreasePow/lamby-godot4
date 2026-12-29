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
		ink.box(at + Vector3(shift * 0.5, h, 1), Vector3(7, roof * 0.55, 4), beam, beam.darkened(0.1), Basis(Vector3.BACK, atan2(-shift * 0.5, roof)))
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
		# A régi tetősorok véletlenszámai: így a falu többi része a helyén marad.
		for i in int(top.distance_to(end) / 26.0):
			rng.randf_range(0.0, 0.1)
			rng.randf_range(0.0, 0.08)
	_ridge(ink, Vector3(top.x, top.y + 10.0, at.z + 25), back - 16, tile, spec.get("fine", true))
	ink.stuff = SolidMesh.Stuff.STONE
	if spec.get("chimney", false):
		var x: float = spec.get("chimney_x", half * 0.45)
		var y := h + roof * (1.0 - absf(x - shift) / (half + absf(shift))) - 26.0
		ink.box(at + Vector3(x, y, -deep * 0.45), Vector3(28, 84, 28), Color(0.66, 0.42, 0.36), Color(0.56, 0.36, 0.32))
		ink.box(at + Vector3(x, y + 82, -deep * 0.45), Vector3(36, 8, 36), STONE.darkened(0.15), STONE.darkened(0.25))
	ink.stuff = SolidMesh.Stuff.SMOOTH


# Deszkaszegély a tető elülső élén.
static func _verge(ink: SolidMesh, top: Vector2, end: Vector2, up: Vector2, z: float) -> void:
	var way := (end - top).normalized()
	var turn := Basis(Vector3(way.x, way.y, 0), Vector3(up.x, up.y, 0), Vector3(way.x, way.y, 0).cross(Vector3(up.x, up.y, 0)))
	var middle := top.lerp(end, 0.5) - up * 5.0
	ink.box(Vector3(middle.x, middle.y, z + 1.5), Vector3(top.distance_to(end) + 6.0, 15, 5), WOOD.lightened(0.05), WOOD.darkened(0.12), turn)


## Hódfarkú cserepek egy tetősíkon, félig eltolt sorokban, egymásra lapolva. A top a gerinc, az end az eresz (x, y),
## a front és a back a tető két vége (z). A fine nélküli cserepek nagyobbak és egyszerűbbek (távoli házakra).
static func tiles(ink: SolidMesh, top: Vector2, end: Vector2, up: Vector2, front: float, back: float, tile: Color, fine := true) -> void:
	var own := RandomNumberGenerator.new()
	own.seed = int(absf(top.x * 7.0 + top.y * 3.0 + end.x))
	ink.stuff = SolidMesh.Stuff.STONE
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
	var arc := 5 if fine else 2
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
			var rim := PackedVector3Array()
			var foot := PackedVector3Array()
			for j in arc + 1:
				var a := PI * j / arc
				var s := to - (half * 0.62) * (1.0 - sin(a)) if fine else to
				rim.append(place.call(s, middle + cos(a) * half, 13.5 + wobble))
				foot.append(place.call(s, middle + cos(a) * half, 9.0))
			var high: Vector3 = place.call(from, z0, 8.5)
			var low: Vector3 = place.call(from, z1, 8.5)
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
	ink.stuff = SolidMesh.Stuff.SMOOTH


# Kúpcserepek a gerincen.
static func _ridge(ink: SolidMesh, at: Vector3, back: float, tile: Color, fine: bool) -> void:
	ink.stuff = SolidMesh.Stuff.STONE
	var parts := maxi(1, roundi((at.z - back) / (28.0 if fine else 90.0)))
	var step := (at.z - back) / parts
	for i in parts:
		var z := at.z - i * step
		var tone := tile.lightened(0.05 + 0.05 * (i % 3))
		ink.tube(PackedVector3Array([Vector3(at.x, at.y - 1.0, z), Vector3(at.x, at.y - 2.0, z - step - 2.0)]), PackedFloat32Array([10.5, 8.6]), tone, tone.darkened(0.06), 8 if fine else 5)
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
	ink.box(at + Vector3(0, 0, 8), Vector3(2.6, h - (3.0 if kind != "gable" else 6.0), 2), frame.darkened(0.2), frame.darkened(0.2))
	var cross := h * (0.45 if kind != "gable" else 0.36)
	ink.box(at + Vector3(0, cross, 8), Vector3(w * (1.0 if kind != "gable" else 0.62), 2.6, 2), frame.darkened(0.2), frame.darkened(0.2))
	if kind != "gable" and kind != "round":
		ink.box(at + Vector3(0, -9, 8), Vector3(w + 14, 5, 12), frame, frame.darkened(0.2))
	ink.stuff = SolidMesh.Stuff.SMOOTH


## Virágláda az ablak alá.
static func flower_box(ink: SolidMesh, rng: RandomNumberGenerator, at: Vector3, w: float) -> void:
	ink.box(at + Vector3(0, -20, 15), Vector3(w, 12, 13), WOOD.lightened(0.05), WOOD.darkened(0.2))
	for i in int(w / 6.0):
		var p := at + Vector3(-w * 0.45 + i * 6.0, -10 + rng.randf_range(0, 4), 15 + rng.randf_range(-4, 5))
		var tone: Color = [Color(0.86, 0.38, 0.36), Color(0.95, 0.9, 0.82), Color(0.42, 0.56, 0.34), Color(0.42, 0.56, 0.34)][rng.randi() % 4]
		ink.rock(p, Vector3(8, 7, 8), tone, rng, 6, 2)


## Erkély korláttal, a ház teljes szélességében.
static func balcony(ink: SolidMesh, at: Vector3, w: float) -> void:
	ink.stuff = SolidMesh.Stuff.WOOD
	ink.box(at + Vector3(0, -8, 20), Vector3(w, 9, 44), WOOD.lightened(0.08), WOOD.darkened(0.15))
	for i in int(w / 13.0) + 1:
		ink.box(at + Vector3(-w * 0.5 + 4 + i * (w - 8) / int(w / 13.0), 0, 39), Vector3(4.6, 32, 4), WOOD.lightened(0.04), WOOD.darkened(0.12))
	ink.box(at + Vector3(0, 31, 39), Vector3(w + 4, 6, 8), WOOD.lightened(0.14), WOOD)
	for x: float in [-0.44, 0.44]:
		ink.box(at + Vector3(w * x, -42, 12), Vector3(7, 40, 7), WOOD, WOOD.darkened(0.2), Basis(Vector3.RIGHT, 0.6))
	ink.stuff = SolidMesh.Stuff.SMOOTH


## Óratorony boszorkánykalap-tetővel. A mutatóit a ClockHands adja, a helyük a clock_face().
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
	# Számlap.
	var face := clock_face(at, tall)
	ink.tube(PackedVector3Array([face, face + Vector3(0, 0, 7)]), PackedFloat32Array([66, 64]), WOOD.darkened(0.1), WOOD.darkened(0.1), 28)
	ink.tube(PackedVector3Array([face + Vector3(0, 0, 7), face + Vector3(0, 0, 9)]), PackedFloat32Array([57, 56]), Color(0.97, 0.93, 0.82), Color(0.97, 0.93, 0.82), 28)
	for i in 12:
		var a := TAU * i / 12.0
		var long := 13.0 if i % 3 == 0 else 8.0
		ink.box(face + Vector3(sin(a) * 47.0, cos(a) * 47.0, 9.4) - Basis(Vector3.BACK, -a) * Vector3(0, long * 0.5, 0), Vector3(4, long, 2), INK, INK, Basis(Vector3.BACK, -a))
	ink.tube(PackedVector3Array([face + Vector3(0, 0, 11), face + Vector3(0, 0, 17)]), PackedFloat32Array([6, 5]), Color(0.8, 0.6, 0.3), Color(0.8, 0.6, 0.3), 10)
	# Kalaptető: széles karima, aztán egyre keskenyebb, a csúcsa elhajlik.
	var tile := Color(0.42, 0.37, 0.52)
	var foot := at + Vector3(0, tall, 0)
	var line := PackedVector3Array()
	var radii := PackedFloat32Array()
	for step: Array in [[0, -6, 126], [0, 6, 122], [2, 26, 96], [6, 70, 74], [4, 130, 55], [-6, 190, 38], [-4, 236, 25], [14, 276, 13], [40, 300, 3]]:
		line.append(foot + Vector3(step[0], step[1], 0))
		radii.append(step[2])
	ink.tube(line, radii, tile.darkened(0.12), tile.lightened(0.16), 14)


## Utcai lámpa.
static func lamp(ink: SolidMesh, at: Vector3) -> void:
	var iron := Color(0.27, 0.27, 0.33)
	ink.tube(PackedVector3Array([at, at + Vector3(0, 10, 0), at + Vector3(0, 14, 0), at + Vector3(0, 138, 0)]), PackedFloat32Array([8, 7, 3.6, 3]), iron, iron.lightened(0.08), 8)
	ink.box(at + Vector3(0, 138, 0), Vector3(19, 4, 19), iron, iron)
	# Egyszerű üveg minden oldalán; sötétedéstől hajnalig ég.
	ink.lights = Vector2(18.3, 29.6)
	ink.box(at + Vector3(0, 142, 0), Vector3(13, 20, 13), iron.lightened(0.12), iron.lightened(0.05))
	ink.pane(PackedVector2Array([Vector2(at.x - 7.5, at.y + 142), Vector2(at.x + 7.5, at.y + 142), Vector2(at.x + 7.5, at.y + 162), Vector2(at.x - 7.5, at.y + 162)]), at.z + 7.5, fposmod(at.x * 0.13, 1.0), 0.0)
	ink.shine(at + Vector3(0, 152, 9), Vector3(78, 0, 0), Vector3(0, 78, 0), 0.62)
	ink.shine(at + Vector3(0, 3.5, 24), Vector3(120, 0, 0), Vector3(0, 2, -66), 0.42)
	ink.tube(PackedVector3Array([at + Vector3(0, 162, 0), at + Vector3(0, 168, 0), at + Vector3(0, 178, 0)]), PackedFloat32Array([14, 9, 1.5]), iron, iron.lightened(0.1), 6)


static func fence(ink: SolidMesh, from: Vector3, to: Vector3) -> void:
	ink.stuff = SolidMesh.Stuff.WOOD
	var parts := maxi(1, int(from.distance_to(to) / 34.0))
	for i in parts + 1:
		ink.box(from.lerp(to, float(i) / parts) + Vector3(0, -4, 0), Vector3(7, 44, 7), WOOD.lightened(0.1), WOOD.darkened(0.15))
	for y: float in [14.0, 31.0]:
		ink.tube(PackedVector3Array([from + Vector3(0, y, 4), to + Vector3(0, y, 4)]), PackedFloat32Array([2.8, 2.8]), WOOD.lightened(0.18), WOOD.lightened(0.12), 5)
	ink.stuff = SolidMesh.Stuff.SMOOTH


## Kút tetővel.
static func well(ink: SolidMesh, rng: RandomNumberGenerator, at: Vector3) -> void:
	for row in 3:
		for k in 11:
			var a := TAU * (k + 0.5 * (row % 2)) / 11.0
			ink.box(at + Vector3(cos(a) * 33, row * 12.0, sin(a) * 33), Vector3(18, 11, 10), STONE.lightened(rng.randf_range(0.0, 0.1)), STONE.darkened(0.08), Basis(Vector3.UP, PI * 0.5 - a))
	ink.stuff = SolidMesh.Stuff.WOOD
	for x: float in [-35.0, 35.0]:
		ink.box(at + Vector3(x, 0, 0), Vector3(7, 104, 7), WOOD, WOOD.darkened(0.2))
	ink.tube(PackedVector3Array([at + Vector3(-37, 78, 0), at + Vector3(37, 78, 0)]), PackedFloat32Array([4.5, 4.5]), WOOD.lightened(0.1), WOOD.lightened(0.1), 8)
	ink.tube(PackedVector3Array([at + Vector3(2, 76, 0), at + Vector3(2, 52, 0)]), PackedFloat32Array([1, 1]), Color(0.8, 0.7, 0.5), Color(0.8, 0.7, 0.5), 4)
	ink.tube(PackedVector3Array([at + Vector3(2, 38, 0), at + Vector3(2, 53, 0)]), PackedFloat32Array([7, 8.5]), WOOD.lightened(0.05), WOOD.lightened(0.12), 9)
	ink.prism(PackedVector2Array([Vector2(at.x - 50, at.y + 98), Vector2(at.x + 50, at.y + 98), Vector2(at.x, at.y + 134)]), at.z + 30, at.z - 30, WOOD.lightened(0.08), WOOD.darkened(0.1))
	for side: float in [-1.0, 1.0]:
		var top := Vector2(at.x, at.y + 130)
		var end := Vector2(at.x + side * 58.0, at.y + 89)
		var up := (end - top).normalized().orthogonal() * -side
		tiles(ink, top, end, up if up.y > 0.0 else -up, at.z + 36, at.z - 36, Color(0.66, 0.4, 0.34))
	_ridge(ink, Vector3(at.x, at.y + 141, at.z + 37), at.z - 37, Color(0.66, 0.4, 0.34), true)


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
				ink.box(at + chip, Vector3(rng.randf_range(12, 20), rng.randf_range(8, 12), 3), stone.lightened(rng.randf_range(0.02, 0.12)), stone, turn)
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
	# A hátsó szárny a falhoz támasztva.
	ink.box(at + Vector3(-52, 2, -88), Vector3(62, 116, 7), WOOD.lightened(0.05), WOOD.darkened(0.15))
	for y: float in [22.0, 92.0]:
		ink.box(at + Vector3(-52, y, -83), Vector3(64, 9, 4), Color(0.32, 0.32, 0.38), Color(0.28, 0.28, 0.34))
	ink.stuff = SolidMesh.Stuff.SMOOTH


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


static func barrel(ink: SolidMesh, at: Vector3, size := 1.0) -> void:
	ink.stuff = SolidMesh.Stuff.WOOD
	ink.tube(PackedVector3Array([at, at + Vector3(0, 20, 0) * size, at + Vector3(0, 40, 0) * size]), PackedFloat32Array([13 * size, 16 * size, 13 * size]), WOOD, WOOD.lightened(0.12), 10)
	for y: float in [8.0, 30.0]:
		ink.tube(PackedVector3Array([at + Vector3(0, y, 0) * size, at + Vector3(0, y + 3, 0) * size]), PackedFloat32Array([16.2 * size, 16.6 * size]), Color(0.35, 0.36, 0.42), Color(0.35, 0.36, 0.42), 10)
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
