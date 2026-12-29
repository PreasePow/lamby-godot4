class_name FarmYard
extends RefCounted
## A házak mögötti élet: tyúkól, pajta, veteményes, szárítókötél, méhkasok, szélmalom.
## Az at mindig az eleje közepének az alja, képpontban.

const WOOD := TownHouse.WOOD
const STRAW := Color(0.88, 0.75, 0.46)


## Lábakon álló tyúkól rámpával, kerek bejárattal.
static func coop(ink: SolidMesh, rng: RandomNumberGenerator, at: Vector3) -> void:
	var plank := Color(0.76, 0.42, 0.34)
	for x: float in [-52.0, 52.0]:
		for z: float in [-8.0, -72.0]:
			ink.box(at + Vector3(x, -8, z), Vector3(8, 40, 8), WOOD, WOOD.darkened(0.25))
	ink.box(at + Vector3(0, 28, -40), Vector3(130, 7, 88), WOOD.lightened(0.1), WOOD.darkened(0.1))
	var wall := PackedVector2Array([Vector2(at.x - 58, at.y + 34), Vector2(at.x + 58, at.y + 34), Vector2(at.x + 58, at.y + 92), Vector2(at.x, at.y + 132), Vector2(at.x - 58, at.y + 92)])
	ink.stuff = SolidMesh.Stuff.WOOD
	ink.prism(wall, at.z - 2, at.z - 78, plank, plank.darkened(0.12))
	ink.stuff = SolidMesh.Stuff.SMOOTH
	for i in range(1, 8):
		var x := -58.0 + i * 14.5
		ink.box(at + Vector3(x, 35, -1.4), Vector3(1.8, 56 + (58.0 - absf(x)) * 0.66, 1.6), plank.darkened(0.32), plank.darkened(0.32))
	for side: float in [-1.0, 1.0]:
		var top := Vector2(at.x, at.y + 134)
		var end := Vector2(at.x + 74 * side, at.y + 80)
		ink.prism(MountainHut._ccw(PackedVector2Array([top, end, end + Vector2(3 * side, 8), top + Vector2(0, 10)])), at.z + 10, at.z - 88, STRAW.darkened(0.12), STRAW.darkened(0.2))
	# Kerek bejárat és fészekablak.
	var hole := at + Vector3(-22, 62, 0)
	ink.tube(PackedVector3Array([hole, hole + Vector3(0, 0, 2.4)]), PackedFloat32Array([21, 21]), Color(0.93, 0.88, 0.78), Color(0.93, 0.88, 0.78), 16)
	ink.tube(PackedVector3Array([hole + Vector3(0, 0, 2.4), hole + Vector3(0, 0, 3.2)]), PackedFloat32Array([16.5, 16.5]), Color(0.2, 0.14, 0.14), Color(0.2, 0.14, 0.14), 16)
	TownHouse.window(ink, at + Vector3(27, 52, -2), 28, 24)
	# Rámpa lécekkel.
	var from := at + Vector3(-22, 36, 2)
	var to := at + Vector3(-64, -4, 50)
	var way := (to - from).normalized()
	var turn := Basis(way.cross(Vector3.UP).normalized(), way.cross(Vector3.UP).normalized().cross(way) * -1.0, -way)
	for i in 9:
		ink.box(from.lerp(to, i / 8.0), Vector3(24, 2.6, 7.4), WOOD.lightened(0.2 if i % 2 == 0 else 0.1), WOOD, turn)
	for k in 9:
		ink.rock(at + Vector3(rng.randf_range(-70, 80), -3, rng.randf_range(-20, 46)), Vector3(rng.randf_range(14, 26), 5, rng.randf_range(12, 20)), STRAW.lightened(rng.randf_range(0.0, 0.1)), rng, 7, 2)
	# Itató.
	ink.box(at + Vector3(66, -2, 30), Vector3(40, 10, 15), WOOD.lightened(0.08), WOOD.darkened(0.15))
	ink.box(at + Vector3(66, 7, 30), Vector3(34, 1.6, 10), Color(0.55, 0.75, 0.82), Color(0.55, 0.75, 0.82))


## Nagy pajta, nyitott kapuval, benne széna.
static func barn(ink: SolidMesh, rng: RandomNumberGenerator, at: Vector3) -> void:
	var red := Color(0.66, 0.33, 0.29)
	var trim := Color(0.93, 0.89, 0.8)
	var face := PackedVector2Array([Vector2(at.x - 130, at.y - 4), Vector2(at.x + 130, at.y - 4), Vector2(at.x + 130, at.y + 128), Vector2(at.x + 86, at.y + 206), Vector2(at.x, at.y + 246), Vector2(at.x - 86, at.y + 206), Vector2(at.x - 130, at.y + 128)])
	ink.stuff = SolidMesh.Stuff.WOOD
	ink.prism(face, at.z, at.z - 230, red, red.darkened(0.12))
	ink.stuff = SolidMesh.Stuff.SMOOTH
	for i in range(1, 15):
		var x := -130.0 + i * 17.4
		var tall := 128.0 + (78.0 * (130.0 - absf(x)) / 44.0 if absf(x) > 86.0 else 78.0 + 40.0 * (86.0 - absf(x)) / 86.0)
		ink.box(at + Vector3(x, 0, 0.6), Vector3(1.8, tall - 3.0, 1.6), red.darkened(0.25), red.darkened(0.25))
	# Töröttvonalú tető.
	var tile := Color(0.43, 0.41, 0.47)
	for side: float in [-1.0, 1.0]:
		for part: Array in [[Vector2(0, 247), Vector2(88, 206)], [Vector2(86, 207), Vector2(142, 112)]]:
			var a := Vector2(at.x + part[0].x * side, at.y + part[0].y)
			var b := Vector2(at.x + part[1].x * side, at.y + part[1].y)
			var up := (b - a).normalized().orthogonal()
			up = up if up.y > 0.0 else -up
			ink.stuff = SolidMesh.Stuff.WOOD
			ink.prism(MountainHut._ccw(PackedVector2Array([a, b, b + up * 8.0, a + up * 8.0])), at.z + 14, at.z - 240, tile.darkened(0.2), tile.darkened(0.35))
			TownHouse.tiles(ink, a, b, up, at.z + 17, at.z - 241, tile.lightened(0.04), false)
	TownHouse._ridge(ink, Vector3(at.x, at.y + 257, at.z + 18), at.z - 242, tile, false)
	# Kapu: sötét belső, széna, fehér keret.
	ink.box(at + Vector3(0, -2, 0), Vector3(116, 116, 3), Color(0.24, 0.17, 0.17), Color(0.2, 0.14, 0.15))
	for i in 9:
		ink.rock(at + Vector3(rng.randf_range(-42, 42), -4, 4), Vector3(rng.randf_range(34, 56), rng.randf_range(20, 48), 14), STRAW.lightened(rng.randf_range(0.0, 0.1)), rng, 9, 4)
	for x: float in [-60.0, 60.0]:
		ink.box(at + Vector3(x, -2, 2), Vector3(8, 120, 6), trim, trim.darkened(0.08))
	ink.box(at + Vector3(0, 114, 2), Vector3(128, 8, 6), trim, trim.darkened(0.08))
	for side: float in [-1.0, 1.0]:
		var leaf := at + Vector3(side * 92, -2, 5)
		ink.box(leaf, Vector3(58, 112, 4), red.lightened(0.08), red)
		for tilt: float in [-0.46, 0.46]:
			ink.box(leaf + Vector3(sin(tilt) * 52, 5, 2.6), Vector3(5, 114, 2), trim, trim, Basis(Vector3.BACK, tilt))
	TownHouse.window(ink, at + Vector3(0, 158, 0), 36, 36, "arch", trim.darkened(0.2))


static func haystack(ink: SolidMesh, rng: RandomNumberGenerator, at: Vector3, size: float) -> void:
	ink.rock(at - Vector3(0, 6, 0), Vector3(82, 78, 72) * size, STRAW, rng, 13, 7)
	ink.tube(PackedVector3Array([at + Vector3(0, 66, 0) * size, at + Vector3(2, 92, 0) * size]), PackedFloat32Array([2.4, 1.8]), WOOD, WOOD, 5)
	for i in 12:
		var a := TAU * i / 12.0
		var foot := at + Vector3(cos(a) * 42, rng.randf_range(2, 26), sin(a) * 37) * size
		ink.tube(PackedVector3Array([foot, foot + Vector3(cos(a) * 9, -9, sin(a) * 8)]), PackedFloat32Array([1.6, 0.5]), STRAW.lightened(0.1), STRAW, 4)


## Veteményes: ágyások káposztával, répával, tökkel, és egy madárijesztő.
static func garden(ink: SolidMesh, rng: RandomNumberGenerator, at: Vector3, wide: float) -> void:
	for row in 3:
		var z := at.z - row * 34.0
		var y := at.y + row * 2.5
		ink.box(Vector3(at.x, y - 5, z), Vector3(wide, 11, 24), Color(0.5, 0.38, 0.32), Color(0.42, 0.32, 0.28))
		for i in int(wide / 24.0):
			var p := Vector3(at.x - wide * 0.5 + 13 + i * 24.0, y + 5, z + rng.randf_range(-3, 3))
			match row:
				0:
					ink.rock(p, Vector3(18, 13, 18), Color(0.56, 0.72, 0.46).lightened(rng.randf_range(0.0, 0.1)), rng, 9, 3)
				1:
					for k in 3:
						ink.tube(PackedVector3Array([p, p + Vector3((k - 1) * 6, 17, 0)]), PackedFloat32Array([1.6, 0.8]), Color(0.36, 0.56, 0.32), Color(0.55, 0.74, 0.4), 4)
					ink.rock(p - Vector3(0, 1, 0), Vector3(7, 5, 7), Color(0.92, 0.55, 0.28), rng, 7, 2)
				_:
					if i % 2 == 0:
						ink.rock(p, Vector3(23, 16, 21), Color(0.92, 0.6, 0.28).darkened(rng.randf_range(0.0, 0.1)), rng, 10, 4)
						ink.tube(PackedVector3Array([p + Vector3(0, 14, 0), p + Vector3(2, 21, 0)]), PackedFloat32Array([1.8, 1.2]), Color(0.4, 0.52, 0.3), Color(0.4, 0.52, 0.3), 5)
	# Madárijesztő kalappal.
	var crow := at + Vector3(wide * 0.3, 6, -86)
	ink.box(crow, Vector3(6, 84, 6), WOOD, WOOD.darkened(0.2))
	ink.tube(PackedVector3Array([crow + Vector3(-36, 60, 0), crow + Vector3(36, 60, 0)]), PackedFloat32Array([6, 6]), Color(0.45, 0.55, 0.66), Color(0.45, 0.55, 0.66), 7)
	ink.tube(PackedVector3Array([crow + Vector3(0, 28, 0), crow + Vector3(0, 66, 0)]), PackedFloat32Array([15, 11]), Color(0.45, 0.55, 0.66), Color(0.5, 0.6, 0.7), 8)
	ink.rock(crow + Vector3(0, 66, 0), Vector3(21, 21, 21), STRAW.lightened(0.1), rng, 9, 5)
	ink.tube(PackedVector3Array([crow + Vector3(0, 82, 0), crow + Vector3(0, 85, 0), crow + Vector3(0, 86, 0), crow + Vector3(3, 104, 0)]), PackedFloat32Array([20, 19, 10, 3]), Color(0.45, 0.34, 0.28), Color(0.52, 0.4, 0.32), 10)


## Szárítókötél; a ruhák lengenek a szélben.
static func washing(ink: SolidMesh, rng: RandomNumberGenerator, from: Vector3, to: Vector3) -> void:
	for p: Vector3 in [from, to]:
		ink.tube(PackedVector3Array([p - Vector3(0, 6, 0), p + Vector3(0, 98, 0)]), PackedFloat32Array([3.4, 2.6]), WOOD, WOOD.lightened(0.1), 6)
	var line := PackedVector3Array()
	for i in 9:
		var u := i / 8.0
		line.append(from.lerp(to, u) + Vector3(0, 94.0 - 34.0 * u * (1.0 - u), 0))
	var thin := PackedFloat32Array()
	thin.resize(9)
	thin.fill(0.8)
	ink.tube(line, thin, Color(0.9, 0.86, 0.76), Color(0.9, 0.86, 0.76), 4)
	var tones := [Color(0.93, 0.91, 0.86), Color(0.72, 0.34, 0.31), Color(0.56, 0.68, 0.76), Color(0.93, 0.8, 0.5), Color(0.68, 0.76, 0.6)]
	var count := int(from.distance_to(to) / 34.0) - 1
	for i in count:
		var u := (i + 1.0) / (count + 1.0)
		var top := from.lerp(to, u) + Vector3(0, 94.0 - 34.0 * u * (1.0 - u), 0)
		var tall := rng.randf_range(26, 46)
		var half := rng.randf_range(10, 14)
		var tone: Color = tones[(i + rng.randi() % 2) % tones.size()]
		# Fejjel lefelé leng: a felső széle fix.
		ink.sway(top.y, -46.0, 2.4)
		ink.quad(top + Vector3(-half, -tall, 3), top + Vector3(half, -tall, 3), top + Vector3(half, 0, 0), top + Vector3(-half, 0, 0), tone.darkened(0.06), tone.darkened(0.06), tone, tone)
		ink.quad(top + Vector3(half, -tall, 2), top + Vector3(-half, -tall, 2), top + Vector3(-half, 0, -1), top + Vector3(half, 0, -1), tone.darkened(0.15), tone.darkened(0.15), tone, tone)
		ink.done()
	ink.sway(0, 0, 0)


## Szalmából font méhkasok polcon.
static func hives(ink: SolidMesh, at: Vector3) -> void:
	ink.box(at + Vector3(0, 14, 0), Vector3(120, 6, 30), WOOD.lightened(0.08), WOOD.darkened(0.1))
	for x: float in [-52.0, 52.0]:
		ink.box(at + Vector3(x, -6, 0), Vector3(7, 22, 24), WOOD, WOOD.darkened(0.2))
	for i in 3:
		var foot := at + Vector3((i - 1) * 39.0, 20, 0)
		for ring in 6:
			var r: float = [15.0, 16.0, 15.4, 13.4, 10.0, 5.4][ring]
			ink.tube(PackedVector3Array([foot + Vector3(0, ring * 5.4, 0), foot + Vector3(0, ring * 5.4 + 2.7, 0), foot + Vector3(0, ring * 5.4 + 5.4, 0)]), PackedFloat32Array([r - 1.4, r, r - 1.6]), STRAW.darkened(0.05 * (ring % 2)), STRAW, 11)
		ink.tube(PackedVector3Array([foot + Vector3(0, 7, 14.6), foot + Vector3(0, 7, 16.6)]), PackedFloat32Array([4, 4]), Color(0.24, 0.17, 0.14), Color(0.24, 0.17, 0.14), 9)


## Szélmalom törzse; a vitorláját külön, forgó csomópont adja (mill_sails).
static func mill(ink: SolidMesh, at: Vector3) -> void:
	ink.stuff = SolidMesh.Stuff.PLASTER
	ink.tube(PackedVector3Array([at - Vector3(0, 14, 0), at + Vector3(0, 60, 0), at + Vector3(0, 250, 0)]), PackedFloat32Array([82, 74, 50]), Color(0.86, 0.8, 0.7), Color(0.92, 0.87, 0.78), 14)
	ink.stuff = SolidMesh.Stuff.SMOOTH
	ink.tube(PackedVector3Array([at + Vector3(0, 58, 0), at + Vector3(0, 66, 0)]), PackedFloat32Array([80, 79]), WOOD, WOOD, 14)
	ink.tube(PackedVector3Array([at + Vector3(0, 248, 0), at + Vector3(0, 258, 0), at + Vector3(0, 296, 0), at + Vector3(0, 322, 0)]), PackedFloat32Array([60, 60, 34, 3]), Color(0.6, 0.36, 0.32), Color(0.7, 0.44, 0.37), 14)
	ink.tube(PackedVector3Array([at + Vector3(0, 238, 30), at + Vector3(0, 238, 74)]), PackedFloat32Array([8, 7]), WOOD, WOOD, 9)
	TownHouse.door(ink, at + Vector3(0, 0, 78), 40, 74)
	TownHouse.window(ink, at + Vector3(0, 128, 66), 30, 34, "arch")


static func mill_sails(ink: SolidMesh) -> void:
	for i in 4:
		var turn := Basis(Vector3.BACK, TAU * i / 4.0)
		ink.box(turn * Vector3(0, 4, 0), Vector3(6, 176, 5), WOOD, WOOD.darkened(0.1), turn)
		ink.box(turn * Vector3(17, 40, 0), Vector3(30, 130, 2.4), Color(0.95, 0.92, 0.84), Color(0.9, 0.86, 0.77), turn)
		for k in 6:
			ink.box(turn * Vector3(15, 40 + k * 25.0, 1.6), Vector3(36, 3, 3), WOOD.lightened(0.1), WOOD, turn)
	ink.tube(PackedVector3Array([Vector3(0, 0, -2), Vector3(0, 0, 8)]), PackedFloat32Array([11, 9]), WOOD.darkened(0.1), WOOD.darkened(0.1), 10)
