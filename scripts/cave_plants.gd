class_name CavePlants
extends RefCounted
## A barlang növényei: háromféle hínár (leveles óriásmoszat léghólyagokkal, fodros szalag, tollas vörösmoszat) és
## a falakból kinövő, begöndörödött hajtások. Az UV.x a sodrásban hajladozás mértéke.

const LEAF := Color(0.3, 0.42, 0.17)
const TIP := Color(0.62, 0.66, 0.3)


# Egy levél: középen ere van, a széle hullámos, a hegye fölfelé kunkorodik.
static func _leaf(ink: SolidMesh, root: Vector3, way: Vector3, long: float, wide: float, dark: Color, light: Color, wave: float) -> void:
	var side := way.cross(Vector3.BACK).normalized()
	var before: Array[Vector3] = []
	const PARTS := 4
	for i in PARTS + 1:
		var t := i / float(PARTS)
		var half := wide * pow(sin(PI * clampf(t * 0.86 + 0.1, 0.0, 1.0)), 0.75) * (1.0 - 0.25 * t)
		var ruffle := sin(t * 13.0 + wave) * wide * 0.2
		var at := root + way * long * t + Vector3(0, long * 0.24 * t * t, sin(t * 3.0 + wave) * wide * 0.3)
		var row: Array[Vector3] = [at + side * (half + ruffle), at + Vector3(0, 0, -wide * 0.16), at - side * (half - ruffle)]
		if i > 0:
			var a := dark.lerp(light, (i - 1.0) / PARTS)
			var b := dark.lerp(light, t)
			ink.quad(before[0], before[1], row[1], row[0], a.lightened(0.1), a.darkened(0.3), b.darkened(0.25), b.lightened(0.12))
			ink.quad(before[1], before[2], row[2], row[1], a.darkened(0.3), a, b, b.darkened(0.25))
		before = row


## Óriásmoszat: csavarodó szár, váltakozó levelek, a tövükben léghólyag.
static func kelp(rng: RandomNumberGenerator) -> SolidMesh:
	var ink := SolidMesh.new()
	ink.smooth = true
	const TALL := 300.0
	ink.sway(0.0, TALL, 20.0)
	var line := PackedVector3Array()
	var fat := PackedFloat32Array()
	for i in 15:
		var t := i / 14.0
		line.append(Vector3(sin(t * 6.0) * 9.0 * t, t * TALL, cos(t * 5.0) * 6.0 * t))
		fat.append(lerpf(3.1, 1.0, t))
	ink.tube(line, fat, Color(0.24, 0.27, 0.12), Color(0.46, 0.5, 0.22), 5)
	for i in 21:
		var t := 0.07 + 0.92 * i / 20.0
		var s := t * 14.0
		var k := mini(int(s), 13)
		var root := line[k].lerp(line[k + 1], s - k)
		var left := 1.0 if i % 2 == 0 else -1.0
		var way := Vector3(left * rng.randf_range(0.7, 1.0), rng.randf_range(0.25, 0.75), rng.randf_range(-0.5, 0.6)).normalized()
		var size := lerpf(1.1, 0.62, t) * rng.randf_range(0.85, 1.2)
		ink.ball(root + way * 5.5 * size, Vector3(6.4, 8.6, 6.4) * size, Color(0.58, 0.6, 0.27), 5, 3)
		_leaf(ink, root + way * 9.0 * size, way, 58.0 * size, 9.5 * size, LEAF.darkened(0.12 * rng.randf()), TIP.darkened(0.2 * rng.randf()), rng.randf() * 6.0)
	for i in 3:
		_leaf(ink, line[14], Vector3(rng.randf_range(-0.5, 0.5), 1, rng.randf_range(-0.3, 0.3)).normalized(), 46.0, 7.0, LEAF, TIP, i * 2.0)
	# Kapaszkodó gyökerek a tövén.
	ink.sway(0, 0, 0)
	for i in 7:
		var a := TAU * i / 7.0
		ink.tube(PackedVector3Array([Vector3(0, 9, 0), Vector3(cos(a) * 7, 4, sin(a) * 7), Vector3(cos(a) * 14, -5, sin(a) * 12)]), PackedFloat32Array([2.2, 1.7, 0.8]), Color(0.3, 0.26, 0.14), Color(0.22, 0.18, 0.12), 5)
	return ink


## Fodros szalaghínár: egy tőből több széles, hullámos szélű szalag.
static func ribbon(rng: RandomNumberGenerator) -> SolidMesh:
	var ink := SolidMesh.new()
	ink.smooth = true
	for b in 5:
		var tall := rng.randf_range(130, 235)
		ink.sway(0.0, tall, 15.0)
		var wide := rng.randf_range(6.0, 9.5)
		var lean := rng.randf_range(-46, 46)
		var deep := rng.randf_range(-16, 16)
		var phase := rng.randf() * 6.0
		var dark := Color(0.09, 0.24, 0.19).lerp(Color(0.2, 0.3, 0.12), rng.randf())
		var light := Color(0.3, 0.58, 0.36).lerp(Color(0.55, 0.62, 0.28), rng.randf())
		var before: Array[Vector3] = []
		for i in 17:
			var t := i / 16.0
			var half := wide * (0.5 + 0.7 * sin(PI * minf(1.0, t * 1.12))) * (1.0 - pow(t, 5.0))
			var at := Vector3(lean * t * t + sin(t * 5.0 + phase) * 8.0 * t, tall * t, deep * t)
			# A szalag csavarodik, a széle fodros.
			var turn := sin(t * 4.0 + phase) * 0.7
			var side := Vector3(cos(turn), 0, sin(turn))
			var frill := sin(t * 34.0 + phase) * 2.6 * t
			var row: Array[Vector3] = [at - side * (half + frill * 0.5) + Vector3(0, 0, frill), at + Vector3(0, 0, -1.6), at + side * (half - frill * 0.5) + Vector3(0, 0, -frill)]
			if i > 0:
				var a := dark.lerp(light, pow((i - 1) / 16.0, 0.8))
				var c := dark.lerp(light, pow(t, 0.8))
				ink.quad(before[0], before[1], row[1], row[0], a.lightened(0.14), a.darkened(0.22), c.darkened(0.2), c.lightened(0.16))
				ink.quad(before[1], before[2], row[2], row[1], a.darkened(0.22), a.lightened(0.05), c.lightened(0.08), c.darkened(0.2))
			before = row
	return ink


## Tollas vörösmoszat: alacsony, sokágú bokor.
static func feather(rng: RandomNumberGenerator) -> SolidMesh:
	var ink := SolidMesh.new()
	ink.smooth = true
	ink.sway(0.0, 70.0, 6.0)
	for b in 7:
		var way := Vector3(rng.randf_range(-0.7, 0.7), 1, rng.randf_range(-0.5, 0.5)).normalized()
		var tall := rng.randf_range(34, 72)
		var tip := way * tall
		var dark := Color(0.36, 0.1, 0.16)
		var light := Color(0.86, 0.38, 0.4).lerp(Color(0.8, 0.46, 0.7), rng.randf())
		ink.tube(PackedVector3Array([Vector3.ZERO, tip * 0.5 + Vector3(0, 2, 0), tip]), PackedFloat32Array([1.5, 1.0, 0.4]), dark, light, 5)
		var side := way.cross(Vector3.BACK).normalized()
		for i in 9:
			var t := 0.2 + 0.08 * i
			for s: float in [-1.0, 1.0]:
				var root := tip * t
				var end := root + (side * s + way * 0.8).normalized() * (17.0 * (1.1 - t))
				ink.tri(root - way * 1.4, end, root + way * 1.8, dark.lerp(light, t), light.lightened(0.15), dark.lerp(light, t))
				ink.tri(root - way * 1.4, root + way * 1.8, end, dark.lerp(light, t), dark.lerp(light, t), light.lightened(0.15))
	return ink


## Begöndörödött hajtás: vékony szár, a vége csigában, apró levelekkel. Fölfelé (+y) nő.
static func sprout(rng: RandomNumberGenerator) -> SolidMesh:
	var ink := SolidMesh.new()
	ink.smooth = true
	ink.sway(0.0, 34.0, 2.2)
	for b in 3:
		var tall := rng.randf_range(14, 32)
		var lean := rng.randf_range(-9, 9)
		var line := PackedVector3Array([Vector3(b * 3 - 3, -3, 0), Vector3(b * 3 - 3 + lean * 0.3, tall * 0.5, 0)])
		var fat := PackedFloat32Array([1.5, 1.1])
		var hand := signf(lean + 0.01)
		for i in 7:
			var a := i * 0.8
			var out := 5.2 * exp(-i * 0.21)
			line.append(Vector3(b * 3 - 3 + lean * 0.6 + hand * (out * sin(a)), tall + out * cos(a) - 5.0, 0))
			fat.append(lerpf(1.0, 0.45, i / 6.0))
		ink.tube(line, fat, Color(0.2, 0.3, 0.2), Color(0.66, 0.78, 0.44), 3)
		_leaf(ink, line[1], Vector3(-hand, 0.7, 0.2).normalized(), 9.0, 2.1, Color(0.24, 0.36, 0.2), Color(0.6, 0.72, 0.4), b)
	return ink
