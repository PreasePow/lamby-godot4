class_name FarmYard
extends RefCounted
## A házak mögötti élet: tyúkól, pajta, veteményes, szélmalom.
## Az at mindig az eleje közepének az alja, képpontban.

const WOOD := TownHouse.WOOD
const STRAW := Color(0.88, 0.75, 0.46)


# A tyúkok útja az ólból az udvarra, az ól at pontjához képest: belül, küszöb, pihenő, rámpa teteje és alja.
const HEN_PATH: Array[Vector3] = [Vector3(24, 38, -40), Vector3(24, 38, 6), Vector3(26, 38, 17), Vector3(56, 38, 18), Vector3(132, 1, 18)]


## Lábakon álló tyúkól: elöl pihenő, onnan jobbra a homlokfallal párhuzamos, egyenes rámpa vezet le.
static func coop(ink: SolidMesh, rng: RandomNumberGenerator, at: Vector3) -> void:
	var plank := Color(0.76, 0.42, 0.34)
	ink.stuff = SolidMesh.Stuff.WOOD
	for x: float in [-52.0, 52.0]:
		for z: float in [-4.0, -72.0]:
			ink.box(at + Vector3(x, -10, z), Vector3(8, 42, 8), WOOD, WOOD.darkened(0.25))
		ink.beam(at + Vector3(x, 8, -8), at + Vector3(x, 30, -34), 5.0, WOOD, WOOD.darkened(0.2))
	ink.box(at + Vector3(0, 28, -40), Vector3(130, 7, 84), WOOD.lightened(0.1), WOOD.darkened(0.1))
	var wall := PackedVector2Array([Vector2(at.x - 58, at.y + 34), Vector2(at.x + 58, at.y + 34), Vector2(at.x + 58, at.y + 92), Vector2(at.x, at.y + 132), Vector2(at.x - 58, at.y + 92)])
	ink.prism(wall, at.z - 2, at.z - 78, plank, plank.darkened(0.12))
	ink.stuff = SolidMesh.Stuff.SMOOTH
	for i in range(1, 8):
		var x := -58.0 + i * 14.5
		ink.box(at + Vector3(x, 35, -1.4), Vector3(1.8, 56 + (58.0 - absf(x)) * 0.66, 1.6), plank.darkened(0.32), plank.darkened(0.32))
	# Zsindelytető lécenként, gerincdeszkával.
	ink.stuff = SolidMesh.Stuff.WOOD
	for side: float in [-1.0, 1.0]:
		var top := Vector2(at.x, at.y + 134)
		var end := Vector2(at.x + 76 * side, at.y + 80)
		var way := (end - top) / 6.0
		var up := way.normalized().orthogonal() * -side
		up = up if up.y > 0.0 else -up
		for k in 6:
			var a := top + way * k
			var b := top + way * (k + 1.18)
			var tone := STRAW.darkened(0.1 + 0.05 * (k % 2))
			ink.prism(MountainHut._ccw(PackedVector2Array([a, b, b + up * 9.0, a + up * 4.5])), at.z + 13, at.z - 90, tone, tone.darkened(0.16))
		TownHouse._verge(ink, top, end, up, at.z + 13, 10.0)
	ink.box(at + Vector3(0, 134, -38), Vector3(13, 8, 108), WOOD.lightened(0.1), WOOD.darkened(0.05))
	# Bejárat: keretes, sötét nyílás, fölötte a felhúzott csapóajtó.
	var door := at + Vector3(HEN_PATH[0].x, 35, 0)
	ink.box(door + Vector3(0, 0, -1), Vector3(42, 50, 3.4), Color(0.93, 0.88, 0.78), Color(0.86, 0.8, 0.7))
	ink.stuff = SolidMesh.Stuff.SMOOTH
	ink.box(door + Vector3(0, 0, 0.4), Vector3(34, 44, 2.4), Color(0.15, 0.1, 0.11), Color(0.12, 0.08, 0.09))
	ink.stuff = SolidMesh.Stuff.WOOD
	ink.box(door + Vector3(0, 50, 2.6), Vector3(36, 15, 2.6), WOOD.lightened(0.12), WOOD)
	TownHouse.window(ink, at + Vector3(-27, 52, -2), 28, 24)
	# Pihenő két lábon, aztán a rámpa keresztlécekkel.
	ink.stuff = SolidMesh.Stuff.WOOD
	var rest := at + Vector3(24, 33, 18)
	ink.box(rest, Vector3(66, 4.4, 28), WOOD.lightened(0.16), WOOD.darkened(0.04))
	for x: float in [-28.0, 28.0]:
		ink.box(rest + Vector3(x, -44, 9), Vector3(5, 45, 5), WOOD, WOOD.darkened(0.2))
	var from := at + HEN_PATH[3] - Vector3(1, 3, 0)
	var to := at + HEN_PATH[4] - Vector3(-6, 4, 0)
	var way_ := (to - from).normalized()
	var up_ := Vector3(-way_.y, way_.x, 0)
	var turn := Basis(way_, up_, way_.cross(up_))
	ink.box((from + to) * 0.5 - up_ * 2.6, Vector3(from.distance_to(to), 3.2, 25), WOOD.lightened(0.18), WOOD.darkened(0.05), turn)
	for i in 8:
		ink.box(from.lerp(to, (i + 0.5) / 8.0), Vector3(2.8, 2.2, 23), WOOD.lightened(0.28), WOOD.lightened(0.1), turn)
	ink.stuff = SolidMesh.Stuff.SMOOTH
	for k in 9:
		ink.rock(at + Vector3(rng.randf_range(-70, 80), -3, rng.randf_range(-20, 46)), Vector3(rng.randf_range(14, 26), 5, rng.randf_range(12, 20)), STRAW.lightened(rng.randf_range(0.0, 0.1)), rng, 7, 2)
	# Itató: vályú vízzel.
	ink.stuff = SolidMesh.Stuff.WOOD
	for z: float in [-7.0, 7.0]:
		ink.box(at + Vector3(-64, -2, 32 + z), Vector3(42, 11, 2.6), WOOD.lightened(0.1), WOOD.darkened(0.12))
	for x: float in [-20.0, 20.0]:
		ink.box(at + Vector3(-64 + x, -4, 32), Vector3(3, 14, 17), WOOD.lightened(0.04), WOOD.darkened(0.15))
	ink.stuff = SolidMesh.Stuff.SMOOTH
	ink.box(at + Vector3(-64, 0, 32), Vector3(38, 6, 12), Color(0.55, 0.75, 0.82), Color(0.4, 0.55, 0.62))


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
	# Gombszeme és varrott szája, a karja végén kilógó szalma.
	for side: float in [-1.0, 1.0]:
		ink.box(crow + Vector3(side * 4.2, 75, 10.4), Vector3(3.0, 3.4, 1.4), Color(0.18, 0.13, 0.12), Color(0.18, 0.13, 0.12))
		for k in 3:
			var root := crow + Vector3(side * 35, 60, 0)
			ink.tube(PackedVector3Array([root, root + Vector3(side * (9 - absf(k - 1.0) * 2.0), (k - 1) * 5.5 - 1.5, 2)]), PackedFloat32Array([2.0, 0.4]), STRAW, STRAW.lightened(0.12), 3)
	ink.box(crow + Vector3(0, 70.5, 10.4), Vector3(7.0, 1.2, 1.4), Color(0.3, 0.2, 0.16), Color(0.3, 0.2, 0.16))
	ink.tube(PackedVector3Array([crow + Vector3(0, 82, 0), crow + Vector3(0, 85, 0), crow + Vector3(0, 86, 0), crow + Vector3(3, 104, 0)]), PackedFloat32Array([20, 19, 10, 3]), Color(0.45, 0.34, 0.28), Color(0.52, 0.4, 0.32), 10)


# A malom vitorlájának a tengelye a malom aljához képest. A vitorla így az ajtó előteteje fölött jár körbe.
const MILL_HUB := Vector3(0, 312, 92)
const MILL_SAIL := 176.0


## Szélmalom kőalapon; a vitorláját külön, forgó csomópont adja (mill_sails).
static func mill(ink: SolidMesh, at: Vector3) -> void:
	# Széles kőalap, mélyen a földben, hogy lejtőn se maradjon alatta rés.
	ink.stuff = SolidMesh.Stuff.STONE
	ink.tube(PackedVector3Array([at - Vector3(0, 90, 0), at + Vector3(0, 5, 0)]), PackedFloat32Array([104, 100]), TownHouse.STONE.darkened(0.3), TownHouse.STONE.darkened(0.06), 18)
	ink.tube(PackedVector3Array([at + Vector3(0, 4, 0), at + Vector3(0, 30, 0), at + Vector3(0, 34, 0)]), PackedFloat32Array([88, 85, 82]), TownHouse.STONE.darkened(0.12), TownHouse.STONE.lightened(0.06), 18)
	ink.stuff = SolidMesh.Stuff.PLASTER
	ink.tube(PackedVector3Array([at + Vector3(0, 32, 0), at + Vector3(0, 120, 0), at + Vector3(0, 318, 0)]), PackedFloat32Array([81, 74, 54]), Color(0.86, 0.8, 0.7), Color(0.92, 0.87, 0.78), 18)
	ink.stuff = SolidMesh.Stuff.WOOD
	ink.tube(PackedVector3Array([at + Vector3(0, 316, 0), at + Vector3(0, 326, 0)]), PackedFloat32Array([62, 63]), WOOD, WOOD.lightened(0.06), 18)
	ink.stuff = SolidMesh.Stuff.STONE
	for i in 6:
		var u := i / 6.0
		var tone := Color(0.6, 0.36, 0.32).lightened(0.04 + 0.05 * (i % 2))
		ink.tube(PackedVector3Array([at + Vector3(0, 324 + 78 * u, 0), at + Vector3(0, 326 + 78 * (u + 0.2), 0)]), PackedFloat32Array([66 * cos(u * 1.4) + 1.0, 66 * cos((u + 0.19) * 1.4) + 1.0]), tone, tone.darkened(0.06), 16)
	ink.stuff = SolidMesh.Stuff.WOOD
	# Tengely a süvegből a vitorláig.
	ink.tube(PackedVector3Array([at + Vector3(0, MILL_HUB.y, 20), at + MILL_HUB - Vector3(0, 0, 2)]), PackedFloat32Array([9, 8]), WOOD, WOOD.lightened(0.08), 10)
	# Előtér az ajtóval: egyenes homlokfal, saját kis tetővel, a talpa a kőalapon.
	var porch := at + Vector3(0, 4, 90)
	ink.stuff = SolidMesh.Stuff.PLASTER
	ink.prism(PackedVector2Array([Vector2(porch.x - 36, porch.y - 40), Vector2(porch.x + 36, porch.y - 40), Vector2(porch.x + 36, porch.y + 84), Vector2(porch.x, porch.y + 112), Vector2(porch.x - 36, porch.y + 84)]), porch.z, at.z + 40, Color(0.9, 0.84, 0.74), Color(0.8, 0.74, 0.66))
	for side: float in [-1.0, 1.0]:
		var top := Vector2(porch.x, porch.y + 114)
		var end := Vector2(porch.x + side * 47.0, porch.y + 77)
		var up := (end - top).normalized().orthogonal()
		up = up if up.y > 0.0 else -up
		ink.stuff = SolidMesh.Stuff.WOOD
		ink.prism(MountainHut._ccw(PackedVector2Array([top, end, end + up * 4.0, top + Vector2(0, 5)])), porch.z + 9, at.z + 48, Color(0.4, 0.26, 0.23), Color(0.34, 0.22, 0.2))
		TownHouse._verge(ink, top, end, up, porch.z + 9, 9.0)
		TownHouse.tiles(ink, top, end, up, porch.z + 12, at.z + 48, Color(0.62, 0.38, 0.33), false, 4.0)
	TownHouse._ridge(ink, Vector3(porch.x, porch.y + 120, porch.z + 14), at.z + 50, Color(0.62, 0.38, 0.33), false, 0.7)
	TownHouse.door(ink, porch, 42, 80)
	# Lépcsők az ajtó előtt.
	ink.stuff = SolidMesh.Stuff.STONE
	for i in 3:
		ink.box(porch + Vector3(0, -60, 18 + i * 12.0), Vector3(66 + i * 8.0, 57 - i * 8.0, 14), TownHouse.STONE.lightened(0.08), TownHouse.STONE.darkened(0.18))
	ink.stuff = SolidMesh.Stuff.SMOOTH
	TownHouse.window(ink, at + Vector3(0, 172, 69), 28, 34, "arch")


## Vitorla: négy szárny; mindegyik egy gerenda, mellette léckeret és rajta vászon.
static func mill_sails(ink: SolidMesh) -> void:
	for i in 4:
		var turn := Basis(Vector3.BACK, TAU * i / 4.0)
		ink.stuff = SolidMesh.Stuff.WOOD
		ink.box(turn * Vector3(0, 2, 0), Vector3(7, MILL_SAIL, 6), WOOD.lightened(0.04), WOOD.darkened(0.1), turn)
		for x: float in [6.0, 33.0]:
			ink.box(turn * Vector3(x, 40, 1), Vector3(2.6, MILL_SAIL - 42.0, 2.6), WOOD.lightened(0.1), WOOD, turn)
		for k in 7:
			ink.box(turn * Vector3(17, 40 + k * 21.8, 1), Vector3(36, 2.6, 2.6), WOOD.lightened(0.12), WOOD, turn)
		ink.stuff = SolidMesh.Stuff.PLASTER
		ink.box(turn * Vector3(19.5, 42, 3.2), Vector3(26, MILL_SAIL - 46.0, 1.0), Color(0.95, 0.92, 0.84), Color(0.9, 0.86, 0.77), turn)
	ink.stuff = SolidMesh.Stuff.SMOOTH
	ink.tube(PackedVector3Array([Vector3(0, 0, -6), Vector3(0, 0, 7), Vector3(0, 0, 12)]), PackedFloat32Array([13, 12, 6]), WOOD.darkened(0.1), WOOD.lightened(0.05), 12)
