class_name TownThings
extends RefCounted
## Az utca és az udvarok tárgyai: lámpa, kút, vödör, hordó, zöldséges láda, kaptár, virágok.
## Az at mindig a tárgy aljának a közepe, képpontban. Lamby 64 magas.

const WOOD := TownHouse.WOOD
const STONE := TownHouse.STONE
const IRON := Color(0.27, 0.27, 0.33)
const CONCRETE := Color(0.7, 0.69, 0.67)
const ROPE := Color(0.8, 0.7, 0.5)
# Ilyen magasan van a kút tekerője, és a kötél teteje.
const WINDLASS := 82.0


## Utcai lámpa betontalpon, fölfelé szélesedő, bordás üvegházzal.
static func lamp(ink: SolidMesh, at: Vector3) -> void:
	# Betonalap: kétlépcsős tömb, félig a földben.
	ink.stuff = SolidMesh.Stuff.PLASTER
	ink.tube(PackedVector3Array([at - Vector3(0, 26, 0), at + Vector3(0, 7, 0), at + Vector3(0, 9, 0)]), PackedFloat32Array([19, 19, 17]), CONCRETE.darkened(0.2), CONCRETE, 8)
	ink.tube(PackedVector3Array([at + Vector3(0, 8, 0), at + Vector3(0, 15, 0), at + Vector3(0, 17, 0)]), PackedFloat32Array([13, 12.4, 10.6]), CONCRETE.darkened(0.08), CONCRETE.lightened(0.08), 8)
	ink.stuff = SolidMesh.Stuff.SMOOTH
	# Négy csavar tartja a talplemezt.
	for k in 4:
		var way := Vector3(cos(PI * 0.25 + PI * 0.5 * k), 0, sin(PI * 0.25 + PI * 0.5 * k)) * 8.4
		ink.tube(PackedVector3Array([at + way + Vector3(0, 16, 0), at + way + Vector3(0, 19.6, 0)]), PackedFloat32Array([1.5, 1.3]), IRON.lightened(0.16), IRON.lightened(0.2), 5)
	var post := PackedVector3Array()
	var radii := PackedFloat32Array()
	for part: Array in [[16, 7.4], [19, 7.4], [22, 5.4], [40, 4.4], [43, 5.6], [47, 5.6], [50, 3.8], [128, 3.0], [131, 4.8], [134, 4.8], [138, 3.4]]:
		post.append(at + Vector3(0, part[0], 0))
		radii.append(part[1])
	ink.tube(post, radii, IRON, IRON.lightened(0.08), 9)
	# Lámpafej: alul keskeny, fölül széles, a sarkain és középen vasbordák.
	var foot := at + Vector3(0, 142, 0)
	var low := 6.6
	var high := 11.4
	var tall := 25.0
	ink.tube(PackedVector3Array([foot - Vector3(0, 5, 0), foot]), PackedFloat32Array([4.0, low * 1.5]), IRON, IRON.lightened(0.06), 4)
	ink.lights = Vector2(18.3, 29.6)
	ink.tube(PackedVector3Array([foot, foot + Vector3(0, tall, 0)]), PackedFloat32Array([low * 1.3, high * 1.3]), IRON.lightened(0.14), IRON.lightened(0.1), 4)
	ink.pane(PackedVector2Array([Vector2(foot.x - low, foot.y), Vector2(foot.x + low, foot.y), Vector2(foot.x + high, foot.y + tall), Vector2(foot.x - high, foot.y + tall)]), foot.z + high * 0.98, fposmod(at.x * 0.13, 1.0), 0.0)
	for x: float in [-1.0, 0.0, 1.0]:
		var bar := PackedVector3Array([foot + Vector3(x * low, 0, high + 0.6), foot + Vector3(x * high, tall, high + 0.6)])
		ink.tube(bar, PackedFloat32Array([1.2, 1.2] if x != 0.0 else [0.8, 0.8]), IRON, IRON.lightened(0.05), 5)
	ink.box(foot + Vector3(0, -1.6, 0), Vector3(low * 2.0 + 5.0, 3.4, high * 2.0 + 4.0), IRON, IRON)
	ink.box(foot + Vector3(0, tall - 1, 0), Vector3(high * 2.0 + 6.0, 3.6, high * 2.0 + 6.0), IRON.lightened(0.05), IRON)
	ink.tube(PackedVector3Array([foot + Vector3(0, tall + 2, 0), foot + Vector3(0, tall + 7, 0), foot + Vector3(0, tall + 15, 0), foot + Vector3(0, tall + 17, 0), foot + Vector3(0, tall + 23, 0)]), PackedFloat32Array([17, 11.5, 4.2, 2.4, 0.8]), IRON, IRON.lightened(0.12), 8)
	ink.shine(foot + Vector3(0, tall * 0.5, high + 3.0), Vector3(82, 0, 0), Vector3(0, 82, 0), 0.62)
	ink.shine(at + Vector3(0, 3.5, 24), Vector3(120, 0, 0), Vector3(0, 2, -66), 0.42)


## Dongás hordó, nyitott peremmel és fedéllel.
static func barrel(ink: SolidMesh, at: Vector3, size := 1.0) -> void:
	ink.stuff = SolidMesh.Stuff.WOOD
	ink.tube(PackedVector3Array([at, at + Vector3(0, 10, 0) * size, at + Vector3(0, 21, 0) * size, at + Vector3(0, 32, 0) * size, at + Vector3(0, 42, 0) * size]), PackedFloat32Array([13 * size, 15.4 * size, 16.4 * size, 15.4 * size, 13 * size]), WOOD.darkened(0.08), WOOD.lightened(0.1), 12)
	ink.tube(PackedVector3Array([at + Vector3(0, 41.9, 0) * size, at + Vector3(0, 42.6, 0) * size]), PackedFloat32Array([11 * size, 11 * size]), WOOD.darkened(0.32), WOOD.darkened(0.28), 12)
	ink.stuff = SolidMesh.Stuff.SMOOTH
	for part: Array in [[3.0, 14.2], [11.0, 16.1], [28.0, 16.4], [36.0, 14.9]]:
		ink.tube(PackedVector3Array([at + Vector3(0, part[0], 0) * size, at + Vector3(0, float(part[0]) + 3.2, 0) * size]), PackedFloat32Array([float(part[1]) * size, float(part[1]) * size]), Color(0.35, 0.36, 0.42), Color(0.4, 0.41, 0.47), 12)


## Dongás favödör: üreges, két vasabronccsal és felhajtott füllel. Az at az alja.
static func bucket(ink: SolidMesh, at: Vector3, size := 1.0) -> void:
	var low := 8.0 * size
	var high := 10.6 * size
	var tall := 19.0 * size
	ink.stuff = SolidMesh.Stuff.WOOD
	const STAVES := 12
	for k in STAVES:
		var a := TAU * k / STAVES
		var b := TAU * (k + 0.94) / STAVES
		var tone := WOOD.lightened(0.1 if k % 2 == 0 else 0.02)
		var out := Vector3(cos((a + b) * 0.5), 0, sin((a + b) * 0.5))
		var rim: Array[Vector3] = []
		for r: Vector2 in [Vector2(low, high), Vector2(low - 1.8 * size, high - 1.8 * size)]:
			rim.append_array([at + Vector3(cos(a) * r.x, 0, sin(a) * r.x), at + Vector3(cos(b) * r.x, 0, sin(b) * r.x), at + Vector3(cos(b) * r.y, tall, sin(b) * r.y), at + Vector3(cos(a) * r.y, tall, sin(a) * r.y)])
		ink.face(rim[0], rim[1], rim[2], rim[3], out, tone.darkened(0.1), tone)
		ink.face(rim[4], rim[5], rim[6], rim[7], -out, tone.darkened(0.5), tone.darkened(0.25))
		ink.face(rim[3], rim[2], rim[6], rim[7], Vector3.UP, tone.lightened(0.14), tone.lightened(0.14))
	ink.done()
	ink.tube(PackedVector3Array([at - Vector3(0, 0.4, 0), at + Vector3(0, 2.4 * size, 0)]), PackedFloat32Array([low - 0.6, low - 0.4]), WOOD.darkened(0.3), WOOD.darkened(0.45), STAVES)
	ink.stuff = SolidMesh.Stuff.SMOOTH
	for y: float in [0.14, 0.7]:
		var r := lerpf(low, high, y) + 0.7
		var ring := PackedVector3Array()
		for k in STAVES + 1:
			ring.append(at + Vector3(cos(TAU * k / STAVES) * r, tall * y, sin(TAU * k / STAVES) * r))
		ink.tube(ring, _same(STAVES + 1, 1.1 * size), IRON.lightened(0.12), IRON.lightened(0.12), 4)
	var bow := PackedVector3Array()
	for k in 9:
		var a := PI * k / 8.0
		bow.append(at + Vector3(cos(a) * high, tall - 2.0 * size + sin(a) * 13.0 * size, 0))
	ink.tube(bow, _same(9, 0.8 * size), IRON.lightened(0.18), IRON.lightened(0.18), 5)


static func _same(count: int, value: float) -> PackedFloat32Array:
	var all := PackedFloat32Array()
	all.resize(count)
	all.fill(value)
	return all


## Kút: kövezett talp, kőgyűrű, két oszlop, cserepes nyeregtető, kézi tekerő kötéllel és vödörrel.
static func well(ink: SolidMesh, rng: RandomNumberGenerator, at: Vector3) -> void:
	ink.stuff = SolidMesh.Stuff.STONE
	# Kövezett talp: a gyűrű ezen áll, így nem süllyed a földbe.
	ink.tube(PackedVector3Array([at - Vector3(0, 40, 0), at + Vector3(0, 4, 0)]), PackedFloat32Array([54, 52]), STONE.darkened(0.3), STONE.darkened(0.12), 16)
	for k in 15:
		var a := TAU * k / 15.0
		ink.box(at + Vector3(cos(a) * 46, 2, sin(a) * 46), Vector3(17.4, 5.4, 13), STONE.lightened(rng.randf_range(-0.04, 0.12)), STONE.darkened(0.12), Basis(Vector3.UP, PI * 0.5 - a))
	# Kőgyűrű négy sorban, fedkövekkel.
	for row in 4:
		for k in 12:
			var a := TAU * (k + 0.5 * (row % 2)) / 12.0
			var tone := STONE.lightened(rng.randf_range(-0.05, 0.1))
			ink.box(at + Vector3(cos(a) * 33, 4 + row * 9.6, sin(a) * 33), Vector3(17.2, 9.0, 10 + rng.randf_range(-0.6, 1.2)), tone, tone.darkened(0.14), Basis(Vector3.UP, PI * 0.5 - a))
	for k in 10:
		var a := TAU * (k + 0.25) / 10.0
		ink.box(at + Vector3(cos(a) * 32.6, 42.4, sin(a) * 32.6), Vector3(20.6, 5.6, 14.5), STONE.lightened(0.12 + 0.05 * (k % 2)), STONE, Basis(Vector3.UP, PI * 0.5 - a))
	# A belseje sötét, lent víz csillan.
	ink.tube(PackedVector3Array([at + Vector3(0, 5, 0), at + Vector3(0, 33, 0)]), PackedFloat32Array([28, 28]), Color(0.12, 0.13, 0.17), Color(0.16, 0.24, 0.32), 14)
	ink.stuff = SolidMesh.Stuff.WOOD
	# Oszlopok talpgerendán, könyökfákkal a tető alatt.
	for x: float in [-41.0, 41.0]:
		ink.box(at + Vector3(x, -10, 0), Vector3(8, 134, 9), WOOD, WOOD.darkened(0.2))
		for side: float in [-1.0, 1.0]:
			ink.beam(at + Vector3(x, 98, side * 3.0), at + Vector3(x, 119, side * 24.0), 5.0, WOOD.lightened(0.04), WOOD.darkened(0.12))
		ink.box(at + Vector3(x, 118, 0), Vector3(7, 7, 62), WOOD.lightened(0.06), WOOD.darkened(0.15))
	_well_roof(ink, at + Vector3(0, 122, 0))
	# Tekerő: henger az oszlopok között, rajta a feltekert kötél, jobbra a hajtókar.
	var axle := at + Vector3(0, WINDLASS, 0)
	ink.stuff = SolidMesh.Stuff.WOOD
	ink.tube(PackedVector3Array([axle - Vector3(36, 0, 0), axle + Vector3(36, 0, 0)]), PackedFloat32Array([6.2, 6.2]), WOOD.lightened(0.12), WOOD.lightened(0.12), 10)
	ink.stuff = SolidMesh.Stuff.SMOOTH
	ink.tube(PackedVector3Array([axle - Vector3(46, 0, 0), axle + Vector3(56, 0, 0)]), PackedFloat32Array([2.0, 2.0]), IRON, IRON, 7)
	for i in 9:
		ink.tube(PackedVector3Array([axle + Vector3(-13 + i * 2.6, 0, 0), axle + Vector3(-10.6 + i * 2.6, 0, 0)]), PackedFloat32Array([7.6, 7.6]), ROPE.darkened(0.1 * (i % 2)), ROPE, 10)
	# A hajtókar két könyökkel, fa markolattal.
	var elbow := axle + Vector3(56, -17, 9)
	ink.tube(PackedVector3Array([axle + Vector3(56, 0, 0), elbow]), PackedFloat32Array([2.2, 2.2]), IRON.lightened(0.08), IRON.lightened(0.08), 7)
	ink.tube(PackedVector3Array([elbow, elbow + Vector3(17, 0, 0)]), PackedFloat32Array([1.8, 1.8]), IRON, IRON, 6)
	ink.stuff = SolidMesh.Stuff.WOOD
	ink.tube(PackedVector3Array([elbow + Vector3(4, 0, 0), elbow + Vector3(10, 0, 0), elbow + Vector3(18, 0, 0)]), PackedFloat32Array([2.6, 3.5, 2.7]), WOOD.lightened(0.2), WOOD.lightened(0.16), 8)
	ink.stuff = SolidMesh.Stuff.SMOOTH
	# Kötél a hengerről a vödör füléig.
	var knot := at + Vector3(2, 72.6, 6.8)
	ink.tube(PackedVector3Array([axle + Vector3(2, 0, 7.0), knot]), PackedFloat32Array([1.1, 1.1]), ROPE, ROPE, 5)
	ink.rock(knot - Vector3(0, 2.6, 0), Vector3(4.6, 4.8, 4.6), ROPE.darkened(0.05), rng, 7, 3)
	bucket(ink, at + Vector3(2, 43, 6.8), 0.98)


# Kis nyeregtető deszkaaljzattal, cserepekkel, szegéllyel és gerinccel. Az at az eresz közepe.
static func _well_roof(ink: SolidMesh, at: Vector3) -> void:
	var tile := Color(0.66, 0.4, 0.34)
	var deep := 36.0
	var top := Vector2(at.x, at.y + 44)
	ink.stuff = SolidMesh.Stuff.WOOD
	for z: float in [-28.0, 28.0]:
		ink.prism(PackedVector2Array([Vector2(at.x - 50, at.y), Vector2(at.x + 50, at.y), Vector2(at.x, at.y + 40)]), at.z + z + 2.5, at.z + z - 2.5, WOOD.lightened(0.08), WOOD.darkened(0.1))
	for side: float in [-1.0, 1.0]:
		var end := Vector2(at.x + side * 63.0, at.y - 9)
		var up := (end - top).normalized().orthogonal()
		up = up if up.y > 0.0 else -up
		ink.stuff = SolidMesh.Stuff.WOOD
		ink.prism(MountainHut._ccw(PackedVector2Array([top - Vector2(0, 2), end, end + up * 5.0, top + Vector2(0, 5)])), at.z + deep, at.z - deep, tile.darkened(0.35), tile.darkened(0.45))
		TownHouse._verge(ink, top, end, up, at.z + deep, 11.0)
		TownHouse.tiles(ink, top, end, up, at.z + deep + 3, at.z - deep - 1, tile, true, 5.0)
	TownHouse._ridge(ink, Vector3(top.x, top.y + 9.0, at.z + deep + 5), at.z - deep - 3, tile, true, 0.86)


## Zöldséges láda: lécekből, réssel; kicsit a néző felé döntve, hogy a belseje is látszódjon. A kind az áru.
static func crate(ink: SolidMesh, rng: RandomNumberGenerator, at: Vector3, kind: int, size := Vector3(36, 17, 30)) -> void:
	var before := ink.place
	var tilt := Basis(Vector3.RIGHT, 0.42)
	# Döntött állvány alatta: két ék alakú láb.
	ink.stuff = SolidMesh.Stuff.WOOD
	for x: float in [-0.34, 0.34]:
		var side := at + Vector3(size.x * x, 0, 0)
		ink.beam(side + Vector3(0, 0, -size.z * 0.42), side + Vector3(0, 17, -size.z * 0.42), 4.4, WOOD.darkened(0.12), WOOD.darkened(0.25))
		ink.beam(side + Vector3(0, 0, size.z * 0.42), side + Vector3(0, 6, size.z * 0.42), 4.4, WOOD.darkened(0.12), WOOD.darkened(0.25))
	ink.place = before * Transform3D(tilt, at + Vector3(0, 11, 0))
	var board := WOOD.lightened(0.24)
	var half := size * 0.5
	# Fenék és a sötét belső.
	ink.box(Vector3.ZERO, Vector3(size.x - 2, 1.8, size.z - 2), WOOD.darkened(0.3), WOOD.darkened(0.4))
	for x: float in [-1.0, 1.0]:
		for z: float in [-1.0, 1.0]:
			ink.box(Vector3(x * (half.x - 2.6), 0, z * (half.z - 2.6)), Vector3(3.4, size.y + 1.4, 3.4), WOOD.lightened(0.08), WOOD)
	for k in 3:
		var y := 1.0 + k * (size.y - 4.6) / 2.0
		var tone := board.darkened(rng.randf_range(0.0, 0.14))
		for z: float in [-1.0, 1.0]:
			ink.box(Vector3(rng.randf_range(-0.4, 0.4), y, z * half.z), Vector3(size.x + 1, 4.6, 1.9), tone, tone.darkened(0.12))
		for x: float in [-1.0, 1.0]:
			ink.box(Vector3(x * half.x, y, 0), Vector3(1.9, 4.6, size.z - 1), tone.darkened(0.08), tone.darkened(0.2))
	# Szegek a léceken.
	ink.stuff = SolidMesh.Stuff.SMOOTH
	for x: float in [-1.0, 1.0]:
		for k in 3:
			ink.box(Vector3(x * (half.x - 2.6), 2.6 + k * (size.y - 4.6) / 2.0, half.z + 1.1), Vector3(1.3, 1.3, 0.7), IRON.lightened(0.25), IRON.lightened(0.2))
	# Szalma, rajta az áru két rétegben.
	ink.box(Vector3(0, size.y * 0.42, 0), Vector3(size.x - 3, 2.6, size.z - 3), Color(0.86, 0.74, 0.47), Color(0.7, 0.58, 0.36))
	for layer in 2:
		var columns := 4 - layer
		var rows := 3 - layer
		for c in columns:
			for r in rows:
				var spot := Vector3((c - (columns - 1) * 0.5) * (size.x - 9) / 3.6, size.y * 0.5 + layer * 5.6, (r - (rows - 1) * 0.5) * (size.z - 9) / 2.6) + Vector3(rng.randf_range(-0.8, 0.8), 0, rng.randf_range(-0.8, 0.8))
				ink.casts = false
				_goods(ink, rng, spot, kind, layer == 0)
				ink.casts = true
	ink.place = before


# Egy darab áru: 0 = alma, 1 = tök, 2 = káposzta.
static func _goods(ink: SolidMesh, rng: RandomNumberGenerator, at: Vector3, kind: int, under: bool) -> void:
	# Az alsó réteget a felső nagyrészt takarja: az egyszerűbb, és a szára sem kell.
	ink.smooth = true
	match kind:
		0:
			var red := Color(0.8, 0.25, 0.2).lerp(Color(0.9, 0.62, 0.28), rng.randf_range(0.0, 0.45))
			ink.ball(at + Vector3(0, 3.6, 0), Vector3(8.4, 7.8, 8.4), red, 6 if under else 7, 3 if under else 4)
			ink.smooth = false
			if under:
				ink.done()
				return
			ink.tube(PackedVector3Array([at + Vector3(0, 6.6, 0), at + Vector3(0.8, 9.6, 0)]), PackedFloat32Array([0.5, 0.4]), WOOD.darkened(0.3), WOOD.darkened(0.3), 4)
			ink.face(at + Vector3(0.6, 8.6, 0), at + Vector3(2.6, 9.6, 1.2), at + Vector3(4.6, 9.0, 0.4), at + Vector3(2.6, 8.4, -0.9), Vector3(0, 1, 0.4), Color(0.42, 0.58, 0.32), Color(0.52, 0.68, 0.38))
		1:
			var gold := Color(0.92, 0.62, 0.25).lerp(Color(0.93, 0.76, 0.36), rng.randf())
			var lobes := 4 if under else 6
			for k in lobes:
				var a := TAU * k / lobes
				ink.ball(at + Vector3(cos(a) * 2.2, 3.4, sin(a) * 2.2), Vector3(5.4, 7.2, 5.4) if not under else Vector3(6.4, 7.2, 6.4), gold.darkened(0.06 * (k % 2)), 5, 3 if under else 4)
			ink.smooth = false
			if under:
				ink.done()
				return
			ink.tube(PackedVector3Array([at + Vector3(0, 6.0, 0), at + Vector3(0.9, 9.8, 0.3)]), PackedFloat32Array([1.0, 0.7]), Color(0.45, 0.52, 0.3), Color(0.4, 0.46, 0.28), 5)
		_:
			var green := Color(0.56, 0.7, 0.42).lerp(Color(0.68, 0.78, 0.5), rng.randf())
			ink.ball(at + Vector3(0, 3.8, 0), Vector3(8.0, 7.6, 8.0), green.lightened(0.12), 7, 4)
			ink.smooth = false
			# Külső levelek.
			for k in 5:
				var a := TAU * k / 5.0 + rng.randf_range(-0.2, 0.2)
				var out := Vector3(cos(a), 0, sin(a))
				var wide := Vector3(-sin(a), 0, cos(a)) * 3.0
				var root := at + out * 2.2 + Vector3(0, 0.6, 0)
				ink.face(root - wide * 0.7, root + wide * 0.7, root + out * 3.2 + wide + Vector3(0, 5.6, 0), root + out * 3.2 - wide + Vector3(0, 5.6, 0), out, green.darkened(0.2), green)
				ink.face(root - wide * 0.7, root + wide * 0.7, root + out * 3.2 + wide + Vector3(0, 5.6, 0), root + out * 3.2 - wide + Vector3(0, 5.6, 0), -out, green.darkened(0.25), green.darkened(0.05))
	ink.smooth = false
	ink.done()


## Muskátli egy tőről: kerek levelek, virággömbök.
static func geranium(ink: SolidMesh, rng: RandomNumberGenerator, at: Vector3, tone: Color, size := 1.0) -> void:
	var green := Color(0.38, 0.53, 0.3)
	for k in 4:
		var a := rng.randf_range(0.0, PI)
		var out := Vector3(cos(a), 0, sin(a) * 0.8)
		var tip := at + (out * rng.randf_range(3.0, 5.6) + Vector3(0, rng.randf_range(2.0, 6.0), 0)) * size
		var wide := Vector3(-out.z, 0.25, out.x).normalized() * 2.5 * size
		var leaf := green.lightened(rng.randf_range(0.0, 0.16))
		ink.face(at, tip - wide, tip + out * 1.6 * size, tip + wide, Vector3(out.x, 0.8, 1), leaf.darkened(0.2), leaf)
	for k in 1 + rng.randi() % 2:
		var head := at + Vector3(rng.randf_range(-3, 3), rng.randf_range(7.5, 11.0), rng.randf_range(0.5, 3.0)) * size
		ink.tube(PackedVector3Array([at, head]), PackedFloat32Array([0.5, 0.4]), green, green, 3)
		ink.ball(head, Vector3(5.6, 4.8, 5.6) * size, tone.lightened(rng.randf_range(0.0, 0.12)), 6, 4)
	ink.done()


## Fakaptár lábakon: festett deszkatest, szegély, kijáró röpdeszkával, lejtős bádogtető.
static func hive(ink: SolidMesh, at: Vector3, paint: Color) -> void:
	var seat := at + Vector3(0, 14, 0)
	ink.stuff = SolidMesh.Stuff.WOOD
	for x: float in [-13.0, 13.0]:
		for z: float in [-10.0, 10.0]:
			ink.box(at + Vector3(x, -8, z), Vector3(4.4, 23, 4.4), WOOD, WOOD.darkened(0.25))
	ink.box(seat, Vector3(37, 4, 33), WOOD.lightened(0.12), WOOD)
	# Két egymásra rakott fiók, köztük réssel.
	for floor_ in 2:
		var y := 4.0 + floor_ * 19.4
		ink.box(seat + Vector3(0, y, 0), Vector3(33, 18.4, 28), paint.lightened(0.05), paint.darkened(0.12))
		for side: float in [-1.0, 1.0]:
			ink.box(seat + Vector3(side * 15.6, y, 14.2), Vector3(3.0, 18.4, 1.4), paint.lightened(0.16), paint.lightened(0.06))
		# Fogantyú.
		ink.box(seat + Vector3(0, y + 9.6, 14.2), Vector3(13, 2.8, 2.6), WOOD.lightened(0.1), WOOD)
	# Kijáró és röpdeszka.
	ink.stuff = SolidMesh.Stuff.SMOOTH
	ink.box(seat + Vector3(0, 4.6, 14.0), Vector3(17, 3.4, 1.0), Color(0.16, 0.11, 0.1), Color(0.14, 0.1, 0.09))
	ink.stuff = SolidMesh.Stuff.WOOD
	ink.box(seat + Vector3(0, 1.4, 19.5), Vector3(24, 2.2, 11), WOOD.lightened(0.22), WOOD.lightened(0.05), Basis(Vector3.RIGHT, 0.16))
	# Tető: kicsit túlnyúlik, előre lejt.
	ink.stuff = SolidMesh.Stuff.SMOOTH
	var tin := Color(0.6, 0.63, 0.67)
	ink.box(seat + Vector3(0, 43.4, 0.8), Vector3(40, 3.6, 36), tin.lightened(0.14), tin.darkened(0.12), Basis(Vector3.RIGHT, 0.09))
	ink.box(seat + Vector3(0, 40.6, 0), Vector3(36, 3.6, 31), WOOD.darkened(0.05), WOOD.darkened(0.2))


## Méhes: kaptárak két sorban, előttük munkaasztal mézesüvegekkel. A floor_at adja a talaj magasságát.
static func apiary(ink: SolidMesh, at: Vector3, floor_at: Callable) -> void:
	var paints := [Color(0.93, 0.8, 0.46), Color(0.55, 0.7, 0.78), Color(0.9, 0.88, 0.8), Color(0.62, 0.73, 0.5), Color(0.86, 0.6, 0.48)]
	for i in 5:
		var spot := at + (Vector3(-56 + i * 56.0, 0, -62) if i < 3 else Vector3(-28 + (i - 3) * 56.0, 0, 0))
		spot.y = floor_at.call(spot.x, spot.z)
		hive(ink, spot, paints[i])
	# Asztal az üvegekkel és egy füstölővel.
	var table := at + Vector3(76, 0, 26)
	table.y = floor_at.call(table.x, table.z)
	ink.stuff = SolidMesh.Stuff.WOOD
	for x: float in [-20.0, 20.0]:
		for z: float in [-8.0, 8.0]:
			ink.box(table + Vector3(x, -6, z), Vector3(4, 38, 4), WOOD, WOOD.darkened(0.2))
	ink.box(table + Vector3(0, 32, 0), Vector3(50, 4, 24), WOOD.lightened(0.18), WOOD.lightened(0.04))
	ink.stuff = SolidMesh.Stuff.SMOOTH
	for i in 3:
		var jar := table + Vector3(-15 + i * 10.0, 36, 2 - 5 * (i % 2))
		var honey := Color(0.93, 0.62, 0.2).lightened(0.1 * i)
		ink.tube(PackedVector3Array([jar, jar + Vector3(0, 7.6, 0), jar + Vector3(0, 9.4, 0)]), PackedFloat32Array([3.6, 3.6, 2.8]), honey.darkened(0.15), honey, 9)
		ink.tube(PackedVector3Array([jar + Vector3(0, 9.4, 0), jar + Vector3(0, 11.6, 0)]), PackedFloat32Array([3.3, 3.3]), Color(0.86, 0.36, 0.3), Color(0.92, 0.5, 0.42), 9)
	var can := table + Vector3(17, 36, 1)
	ink.tube(PackedVector3Array([can, can + Vector3(0, 9, 0), can + Vector3(0, 13, 0), can + Vector3(4, 17, 0)]), PackedFloat32Array([4.4, 4.4, 2.6, 1.3]), Color(0.62, 0.64, 0.68), Color(0.72, 0.74, 0.78), 9)
