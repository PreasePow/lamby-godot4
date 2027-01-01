class_name MountainHut
extends RefCounted
## Menedékház, valódi hegyi házak mintájára: kőből rakott alsó szint, fölötte deszkafal,
## meredek tető, kis ablakok piros spalettával, terasz, és acélsodrony, ami a sziklához köti.

const WOOD := Color(0.67, 0.51, 0.39)
const STONE := Color(0.72, 0.7, 0.7)
const ROOF := Color(0.5, 0.51, 0.59)
const RED := Color(0.78, 0.3, 0.27)
const DEEP := 210.0


## Az at az eleje közepének az alja, a rock egy pont a sziklafalon, ahová a sodrony be van kötve.
static func build(ink: SolidMesh, rng: RandomNumberGenerator, at: Vector3, rock: Vector3) -> void:
	var back := at.z - DEEP
	# Rakott kőfal.
	ink.stuff = SolidMesh.Stuff.STONE
	ink.box(at + Vector3(0, -4, -DEEP * 0.5), Vector3(284, 100, DEEP), STONE.darkened(0.2), STONE.darkened(0.35))
	for row in 5:
		var x := -141.0 - (0.0 if row % 2 == 0 else 14.0)
		while x < 138.0:
			var w := rng.randf_range(22, 42)
			var left := maxf(x, -141.0)
			var right := minf(x + w - 2.5, 141.0)
			if right - left > 8.0:
				var tone := STONE.lerp(Color(0.52, 0.55, 0.63), rng.randf()).lightened(rng.randf_range(0.0, 0.14))
				ink.box(at + Vector3((left + right) * 0.5, row * 19.0, 1.0), Vector3(right - left, 17.0, rng.randf_range(5, 9)), tone, tone.darkened(0.1))
			x += w
	# Deszkás emelet az oromfallal.
	ink.stuff = SolidMesh.Stuff.WOOD
	var wall := PackedVector2Array([Vector2(at.x - 150, at.y + 96), Vector2(at.x + 150, at.y + 96), Vector2(at.x + 150, at.y + 166), Vector2(at.x, at.y + 320), Vector2(at.x - 150, at.y + 166)])
	ink.prism(wall, at.z + 4, back, WOOD, WOOD.darkened(0.15))
	for i in range(1, 20):
		var x := -150.0 + i * 15.0
		var tall := 70.0 + (150.0 - absf(x)) * 154.0 / 150.0 - 10.0
		ink.box(at + Vector3(x, 98, 4.6), Vector3(1.8, tall, 1.6), WOOD.darkened(0.35), WOOD.darkened(0.4))
	ink.box(at + Vector3(0, 92, -DEEP * 0.5 + 6), Vector3(312, 11, DEEP + 14), WOOD.darkened(0.2), WOOD.darkened(0.3))
	# Meredek tető, a gerincén hóval.
	ink.stuff = SolidMesh.Stuff.SMOOTH
	for side: float in [-1.0, 1.0]:
		var plate := PackedVector2Array([Vector2(at.x, at.y + 322), Vector2(at.x + 178 * side, at.y + 142), Vector2(at.x + 190 * side, at.y + 153), Vector2(at.x, at.y + 346)])
		if side < 0.0:
			plate.reverse()
		plate.reverse()
		ink.prism(_ccw(plate), at.z + 34, back - 16, ROOF.lightened(0.06), ROOF)
		var snow := PackedVector2Array([Vector2(at.x, at.y + 344), Vector2(at.x + 104 * side, at.y + 239), Vector2(at.x + 112 * side, at.y + 242), Vector2(at.x + 62 * side, at.y + 304), Vector2(at.x, at.y + 358)])
		ink.prism(_ccw(snow), at.z + 37, back - 18, Color(0.95, 0.97, 1.0), Color(0.88, 0.92, 0.98))
	# Kémény.
	ink.stuff = SolidMesh.Stuff.STONE
	ink.box(at + Vector3(80, 236, -110), Vector3(34, 106, 34), STONE.lightened(0.06), STONE.darkened(0.15))
	ink.box(at + Vector3(80, 340, -110), Vector3(44, 9, 44), STONE.darkened(0.1), STONE.darkened(0.2))
	# Ajtó kőkerettel; Lambyhez méretezve.
	ink.prism(_arch(at + Vector3(-6, 0, 0), 62, 92), at.z + 13, at.z, STONE.lightened(0.12), STONE)
	ink.stuff = SolidMesh.Stuff.WOOD
	ink.prism(_arch(at + Vector3(-6, 0, 0), 46, 82), at.z + 15, at.z, WOOD.darkened(0.2), WOOD.darkened(0.4))
	for i in 3:
		ink.box(at + Vector3(-17.5 + i * 11.5, 2, 15.4), Vector3(1.6, 68, 1.4), WOOD.darkened(0.5), WOOD.darkened(0.5))
	ink.box(at + Vector3(10, 33, 16.5), Vector3(5, 5, 5), Color(0.87, 0.72, 0.4), Color(0.7, 0.55, 0.3))
	ink.box(at + Vector3(-6, 0, 24), Vector3(80, 7, 24), STONE.lightened(0.14), STONE)
	# Ablakok; a menedékházban korán fekszenek.
	ink.lights = Vector2(18.5, 22.0)
	for x: float in [-98.0, 86.0]:
		_window(ink, at + Vector3(x, 46, 6), 34, 32)
	for x: float in [-94.0, 0.0, 94.0]:
		_window(ink, at + Vector3(x, 130, 5), 32, 34)
	_window(ink, at + Vector3(0, 218, 5), 26, 30)
	ink.stuff = SolidMesh.Stuff.SMOOTH
	# Lámpa.
	ink.box(at + Vector3(36, 76, 14), Vector3(3, 3, 16), Color(0.2, 0.2, 0.25), Color(0.2, 0.2, 0.25))
	var lamp := at + Vector3(36, 60, 20)
	ink.box(lamp, Vector3(9, 15, 9), Color(0.3, 0.3, 0.36), Color(0.25, 0.25, 0.3))
	# Egész éjjel ég, hogy az eltévedt mászók is odataláljanak.
	ink.lights = Vector2(18.0, 30.4)
	ink.pane(PackedVector2Array([Vector2(lamp.x - 5.5, lamp.y), Vector2(lamp.x + 5.5, lamp.y), Vector2(lamp.x + 5.5, lamp.y + 15), Vector2(lamp.x - 5.5, lamp.y + 15)]), lamp.z + 5.5, 0.4, 0.0)
	ink.shine(lamp + Vector3(0, 8, 7), Vector3(70, 0, 0), Vector3(0, 70, 0), 0.55)
	ink.shine(lamp + Vector3(0, -58, 10), Vector3(100, 0, 0), Vector3(0, 0, -34), 0.4)
	# Cégér; a felirata a sign_text().
	ink.box(at + Vector3(0, 98, 16), Vector3(124, 21, 6), Color(0.46, 0.33, 0.26), Color(0.4, 0.28, 0.22))
	_cable(ink, at + Vector3(120, 226, -60), rock, 14.0)
	# A sziklába vert vaskarika, ami a kötelet tartja.
	var iron := Color(0.3, 0.31, 0.37)
	ink.box(rock + Vector3(2, -8, -2), Vector3(5, 16, 14), iron.lightened(0.15), iron)
	ink.ball(rock - Vector3(0, 3.5, 3.5), Vector3(7, 7, 7), iron.lightened(0.1), 8, 5)
	_cable(ink, at + Vector3(-156, 170, -70), at + Vector3(-250, 0, -96), 5.0)
	_yard(ink, rng, at)


# A sokszög pontjait az óramutatóval ellentétes sorrendbe teszi.
static func _ccw(points: PackedVector2Array) -> PackedVector2Array:
	var area := 0.0
	for i in points.size():
		area += points[i].cross(points[(i + 1) % points.size()])
	if area < 0.0:
		points.reverse()
	return points


static func _arch(at: Vector3, wide: float, tall: float) -> PackedVector2Array:
	var points := PackedVector2Array([Vector2(at.x - wide * 0.5, at.y), Vector2(at.x + wide * 0.5, at.y)])
	for k in 9:
		points.append(Vector2(at.x, at.y + tall - wide * 0.5) + Vector2.from_angle(PI * k / 8.0) * wide * 0.5)
	return points


static func _window(ink: SolidMesh, at: Vector3, w: float, h: float) -> void:
	var frame := WOOD.darkened(0.35)
	ink.box(at + Vector3(0, 0, 0), Vector3(w + 7, h + 7, 6), frame, frame)
	ink.pane(PackedVector2Array([Vector2(at.x - w * 0.5, at.y + 3.5), Vector2(at.x + w * 0.5, at.y + 3.5), Vector2(at.x + w * 0.5, at.y + h + 3.5), Vector2(at.x - w * 0.5, at.y + h + 3.5)]), at.z + 4.0, fposmod(at.x * 0.0731 + at.y * 0.0417, 1.0))
	ink.box(at + Vector3(0, 3.5, 4.6), Vector3(2.4, h, 1.6), frame, frame)
	ink.box(at + Vector3(0, 3.5 + h * 0.52, 4.6), Vector3(w, 2.4, 1.6), frame, frame)
	for side: float in [-1.0, 1.0]:
		# Nyitott spaletták: piros, fehér átlós sávval.
		var x := side * (w * 0.5 + 11.0)
		ink.box(at + Vector3(x, 0, 2), Vector3(14, h + 7, 4), RED.lightened(0.05), RED.darkened(0.1))
		var tilt := Basis(Vector3.BACK, 0.75 * side)
		ink.box(at + Vector3(x, h * 0.5, 4.2), Vector3(12.4, 5, 1.4), Color(0.95, 0.92, 0.86), Color(0.92, 0.88, 0.82), tilt)
	ink.box(at + Vector3(0, -5, 6), Vector3(w + 12, 5, 12), WOOD.darkened(0.15), WOOD.darkened(0.3))


# Belógó acélsodrony.
static func _cable(ink: SolidMesh, from: Vector3, to: Vector3, sag: float) -> void:
	var points := PackedVector3Array()
	var radii := PackedFloat32Array()
	for i in 10:
		var u := i / 9.0
		points.append(from.lerp(to, u) - Vector3(0, sag * 4.0 * u * (1.0 - u), 0))
		radii.append(1.1)
	ink.tube(points, radii, Color(0.3, 0.31, 0.37), Color(0.3, 0.31, 0.37), 5)


# A ház körül: korlát, pad, farakás, jégcsákány, kötél, útjelző, zászló.
static func _yard(ink: SolidMesh, rng: RandomNumberGenerator, at: Vector3) -> void:
	for row in 4:
		for k in 5 - row % 2:
			var log := at + Vector3(160 + k * 14.6 + (7.3 if row % 2 == 1 else 0.0), 7.0 + row * 12.6, -8)
			var tone := Color(0.87, 0.72, 0.52).darkened(rng.randf_range(0.0, 0.14))
			ink.tube(PackedVector3Array([log + Vector3(0, 0, 14), log + Vector3(0, 0, -44)]), PackedFloat32Array([7.0, 7.0]), WOOD.darkened(0.2), WOOD.darkened(0.2), 9)
			ink.tube(PackedVector3Array([log + Vector3(0, 0, 14.2), log + Vector3(0, 0, 15.6)]), PackedFloat32Array([6.0, 5.8]), tone, tone, 9)
	ink.box(at + Vector3(192, 60, -14), Vector3(98, 6, 74), ROOF.lightened(0.05), ROOF.darkened(0.1), Basis(Vector3.BACK, -0.06))
	ink.stuff = SolidMesh.Stuff.WOOD
	# A farakás tetejét a külső oldalán két oszlop tartja.
	for z: float in [16.0, -44.0]:
		ink.box(at + Vector3(234, -6, z), Vector3(6, 65, 6), WOOD.lightened(0.05), WOOD.darkened(0.25))
	# Pad.
	ink.box(at + Vector3(-92, 17, 26), Vector3(80, 5, 20), WOOD.lightened(0.16), WOOD)
	for x: float in [-122.0, -62.0]:
		ink.box(at + Vector3(x, 0, 26), Vector3(6, 17, 16), WOOD.darkened(0.1), WOOD.darkened(0.3))
	ink.stuff = SolidMesh.Stuff.SMOOTH
	# Jégcsákány és kötéltekercs a falon.
	ink.tube(PackedVector3Array([at + Vector3(128, 4, 16), at + Vector3(133, 54, 12)]), PackedFloat32Array([1.8, 1.8]), Color(0.78, 0.55, 0.35), Color(0.78, 0.55, 0.35), 6)
	ink.tube(PackedVector3Array([at + Vector3(120, 50, 13), at + Vector3(133, 56, 12), at + Vector3(146, 49, 13)]), PackedFloat32Array([0.6, 2.4, 0.8]), Color(0.5, 0.53, 0.6), Color(0.6, 0.63, 0.7), 6)
	# Terasz korlátja a párkány szélén.
	for i in 6:
		ink.box(at + Vector3(-368 + i * 33, 0, -40), Vector3(7, 40, 7), WOOD.lightened(0.08), WOOD.darkened(0.2))
	for y: float in [16.0, 32.0]:
		ink.box(at + Vector3(-285, y, -40), Vector3(178, 5, 4), WOOD.lightened(0.18), WOOD)
	# Sárga útjelző táblák.
	ink.box(at + Vector3(-196, 0, 6), Vector3(7, 118, 7), WOOD.lightened(0.05), WOOD.darkened(0.25))
	for k in 2:
		var y := 92.0 - k * 22.0
		var side := -1.0 if k == 0 else 1.0
		var yellow := Color(0.95, 0.78, 0.28)
		var arrow := PackedVector2Array([Vector2(-14 * side, 0), Vector2(40 * side, 0), Vector2(51 * side, 8), Vector2(40 * side, 16), Vector2(-14 * side, 16)])
		for i in arrow.size():
			arrow[i] += Vector2(at.x - 196, at.y + y)
		ink.prism(_ccw(arrow), at.z + 13, at.z + 9, yellow, yellow.darkened(0.25))
		ink.box(at + Vector3(-196 + 12 * side, y + 6.6, 13.4), Vector3(38, 2.8, 0.8), Color(0.25, 0.2, 0.16), Color(0.25, 0.2, 0.16))
	# Zászló.
	ink.tube(PackedVector3Array([at + Vector3(-292, 0, -60), at + Vector3(-292, 206, -60)]), PackedFloat32Array([2.6, 1.8]), Color(0.6, 0.59, 0.6), Color(0.8, 0.79, 0.78), 7)
	ink.sway(at.y + 150.0, 50.0, 1.6)
	ink.prism(_ccw(PackedVector2Array([Vector2(at.x - 290, at.y + 204), Vector2(at.x - 262, at.y + 199), Vector2(at.x - 234, at.y + 205), Vector2(at.x - 242, at.y + 190), Vector2(at.x - 232, at.y + 176), Vector2(at.x - 262, at.y + 171), Vector2(at.x - 290, at.y + 176)])), at.z - 59, at.z - 61, RED, RED.darkened(0.15))
	ink.sway(0, 0, 0)


## A cégér felirata külön csomópont, hogy lefordítható maradjon.
static func sign_text(at: Vector3) -> Label3D:
	var text := Label3D.new()
	text.text = "MENEDÉKHÁZ"
	text.font_size = 64
	text.pixel_size = 0.21
	text.outline_size = 0
	text.modulate = TownHouse.SIGN
	text.add_to_group("signs")
	text.position = at + Vector3(0, 108.5, 20)
	return text
