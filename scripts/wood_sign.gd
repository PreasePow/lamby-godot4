class_name WoodSign
extends RefCounted
## Mesebeli útjelző: rönk oszlop, rajta vastag, domború deszkák kiemelkedő betűkkel, az oszlopon kötéltekercs.
## A deszkák erezete, csomói és görcsei valódi formák, ezért közelről nézve árnyékot is kapnak.

const FONT := preload("res://assets/fonts/EaronMese.ttf")
const BOARD := Color(0.66, 0.46, 0.3)
const LETTER := Color(0.99, 0.87, 0.58)
const ROPE := Color(0.84, 0.72, 0.5)


## A foot az oszlop alja, a lines a táblák felirata fölülről lefelé. A betűk a words hálóba kerülnek,
## mert azok nem kapnak rajzolt körvonalat. Visszaadja a táblák közepét.
static func build(ink: SolidMesh, words: SolidMesh, foot: Vector3, lines: PackedStringArray, number: int) -> Vector3:
	var rng := RandomNumberGenerator.new()
	rng.seed = 60 + number
	_post(ink, foot, rng)
	var size := Vector2(112, 25)
	for i in lines.size():
		# A felső tábla széles, az alsó rövidebb nyíl; kicsit másfelé dőlnek.
		var last := i == lines.size() - 1
		var wide := size.x if not last else 88.0
		var middle := foot + Vector3(2.0 if not last else 8.0, 84.0 - i * 27.0, 11.0)
		ink.place = Transform3D(Basis(Vector3.BACK, 0.035 if i % 2 == 0 else -0.045), middle)
		_plank(ink, Vector2(wide, size.y if not last else 22.0), last, rng)
		words.place = ink.place
		_letters(words, lines[i], Vector2(wide - (18.0 if not last else 36.0), 15.0 if not last else 13.0), Vector3(0 if not last else -5, 0, 4.6))
		_nails(ink, size.y * 0.5 if not last else 11.0)
	ink.place = Transform3D.IDENTITY
	_winding(ink, foot + Vector3(-0.3, 98.5, 0), 3)
	_winding(ink, foot + Vector3(1, 38, 0), 4)
	return foot + Vector3(3, 70.5, 14)


# Kérges rönk, ferdén levágott, világos tetővel és mohasapkával.
static func _post(ink: SolidMesh, foot: Vector3, rng: RandomNumberGenerator) -> void:
	ink.smooth = true
	ink.stuff = SolidMesh.Stuff.WOOD
	ink.tube(PackedVector3Array([foot - Vector3(0, 10, 0), foot + Vector3(0, 6, 0), foot + Vector3(1, 50, 0), foot + Vector3(-0.5, 108, 0)]), PackedFloat32Array([9.5, 6.6, 5.6, 5.2]), Color(0.4, 0.29, 0.23), Color(0.47, 0.35, 0.27), 12)
	ink.smooth = false
	ink.tube(PackedVector3Array([foot + Vector3(-0.5, 107.5, 0), foot + Vector3(-0.2, 109.6, 0)]), PackedFloat32Array([5.4, 4.7]), Color(0.86, 0.7, 0.5), Color(0.9, 0.75, 0.55), 12)
	ink.stuff = SolidMesh.Stuff.SMOOTH
	# Letört ágcsonk.
	ink.tube(PackedVector3Array([foot + Vector3(-4, 30, 1), foot + Vector3(-12, 37, 3)]), PackedFloat32Array([2.6, 1.5]), Color(0.42, 0.31, 0.25), Color(0.8, 0.64, 0.46), 7)
	for k in 7:
		var a := TAU * k / 7.0
		ink.rock(foot + Vector3(cos(a) * 6.0, rng.randf_range(-4, 5), sin(a) * 6.0), Vector3(8, 7, 7), Color(0.4, 0.54, 0.31).lightened(rng.randf_range(0.0, 0.12)), rng, 7, 3)


# Vastag deszka szabálytalan szélekkel; az elülső lapja az erezet és a csomók szerint domborodik.
static func _plank(ink: SolidMesh, size: Vector2, arrow: bool, rng: RandomNumberGenerator) -> void:
	var grain := FastNoiseLite.new()
	grain.seed = rng.randi() % 9999
	grain.frequency = 0.05
	var knots: Array[Vector2] = [Vector2(rng.randf_range(-0.46, -0.4) * size.x, rng.randf_range(-0.2, 0.2) * size.y), Vector2(rng.randf_range(0.36, 0.42) * size.x, rng.randf_range(-0.25, 0.25) * size.y)]
	var columns := int(size.x / 2.0)
	var rows := 26
	# A felső és az alsó széle hullámzik, a két vége kicsit ferde, a nyíl jobbra hegyesedik.
	var spot := func(c: int, r: int) -> Vector2:
		var u := float(c) / columns
		var v := float(r) / rows - 0.5
		var x := (u - 0.5) * size.x
		var half := size.y * 0.5 * (1.0 + 0.09 * grain.get_noise_2d(x * 0.9, 40.0 * signf(v)))
		if arrow:
			half *= clampf((1.0 - u) / 0.17, 0.04, 1.0) if u > 0.83 else 1.0
			half += 3.2 * smoothstep(0.76, 0.83, u) * (1.0 - smoothstep(0.83, 0.9, u))
		if u <= 0.0 or u >= 1.0:
			x += grain.get_noise_2d(v * 60.0, 7.0) * 5.0
		return Vector2(x, v * 2.0 * half)
	var relief := func(p: Vector2, r: int) -> float:
		var bend := p.y
		var bump := 0.0
		for knot in knots:
			var away := p - knot
			var near := exp(-(away.x * away.x) / 60.0 - (away.y * away.y) / 16.0)
			bend += signf(away.y) * 2.6 * near
			var ring := Vector2(away.x * 0.6, away.y).length()
			bump += 1.5 * exp(-ring * ring / 5.0) + 0.35 * cos(ring * 2.6) * exp(-ring * ring / 22.0)
		# Hosszú, egyenetlen barázdák.
		var line := 1.25 * grain.get_noise_2d(p.x * 0.2, bend * 6.5) + 0.7 * grain.get_noise_2d(p.x * 0.35 + 90.0, bend * 13.0)
		var edge := minf(r, rows - r)
		# Domború: a szélei felé lekerekedik.
		return 3.4 + line * 1.9 + bump - (2.6 if edge == 0 else (1.2 if edge == 1 else (0.4 if edge == 2 else 0.0)))
	ink.smooth = true
	var front: Array[PackedVector3Array] = []
	for r in rows + 1:
		var row := PackedVector3Array()
		for c in columns + 1:
			var p: Vector2 = spot.call(c, r)
			var z: float = relief.call(p, r)
			row.append(Vector3(p.x, p.y, z - (1.8 if c == 0 or c == columns else 0.0)))
		front.append(row)
	var tone := func(at: Vector3) -> Color:
		# A barázdák mélye sötétebb, a domborulatok kopottabbak, világosabbak.
		return BOARD.darkened(clampf((3.3 - at.z) * 0.34, 0.0, 0.62)) if at.z < 3.3 else BOARD.lightened(clampf((at.z - 3.3) * 0.17, 0.0, 0.34))
	for r in rows:
		for c in columns:
			var a := front[r][c]
			var b := front[r][c + 1]
			var d := front[r + 1][c]
			var e := front[r + 1][c + 1]
			ink.quad(a, b, e, d, tone.call(a), tone.call(b), tone.call(e), tone.call(d))
	# Oldala és hátulja.
	var loop := PackedVector3Array()
	for c in columns + 1:
		loop.append(front[0][c])
	for r in range(1, rows + 1):
		loop.append(front[r][columns])
	for c in range(columns - 1, -1, -1):
		loop.append(front[rows][c])
	for r in range(rows - 1, 0, -1):
		loop.append(front[r][0])
	var side := BOARD.darkened(0.42)
	for i in loop.size():
		var a := loop[i]
		var b := loop[(i + 1) % loop.size()]
		ink.quad(b, a, Vector3(a.x, a.y, -3.5), Vector3(b.x, b.y, -3.5), side, side, side.darkened(0.2), side.darkened(0.2))
	# Együtt lezárva: így az éle lekerekített, és a körvonal is pontosan követi.
	ink.done()
	ink.smooth = false
	# Moha a felső élén.
	if not arrow:
		for k in 9:
			var x := rng.randf_range(-0.48, 0.48) * size.x
			ink.rock(Vector3(x, size.y * 0.5 - 1.6, rng.randf_range(-2, 2)), Vector3(rng.randf_range(6, 14), 3.4, 6), Color(0.42, 0.56, 0.32).lightened(rng.randf_range(0.0, 0.14)), rng, 8, 2)


# Kiemelkedő betűk. A space a rendelkezésre álló hely, az at a felirat közepe.
static func _letters(ink: SolidMesh, words: String, space: Vector2, at: Vector3) -> void:
	var text := TextMesh.new()
	text.font = FONT
	text.text = words
	text.font_size = 64
	text.pixel_size = 0.25
	text.depth = 0.0
	text.curve_step = 1.2
	var bounds := text.get_aabb()
	var grow := minf(space.x / bounds.size.x, space.y * 1.35 / bounds.size.y)
	var middle := bounds.get_center()
	var arrays := text.get_mesh_arrays()
	var points: PackedVector3Array = arrays[Mesh.ARRAY_VERTEX]
	var order: PackedInt32Array = arrays[Mesh.ARRAY_INDEX]
	var edges := {}
	for i in range(0, order.size(), 3):
		var a := points[order[i]]
		var b := points[order[i + 1]]
		var c := points[order[i + 2]]
		if (b - a).cross(c - a).z < 0.0:
			var swap := b
			b = c
			c = swap
		var trio: Array[Vector3] = []
		for p: Vector3 in [a, b, c]:
			trio.append(at + Vector3((p.x - middle.x) * grow, (p.y - middle.y) * grow, 1.9))
		# Fölül világosabb, lefelé melegebb arany.
		var tones := trio.map(func(p: Vector3) -> Color: return LETTER.lerp(Color(0.93, 0.62, 0.3), clampf(0.5 - (p.y - at.y) / space.y, 0.0, 1.0)))
		ink.tri(trio[0], trio[1], trio[2], tones[0], tones[1], tones[2])
		for k in 3:
			var one := trio[k]
			var two := trio[(k + 1) % 3]
			var back := [Vector3i((two * 50.0).round()), Vector3i((one * 50.0).round())]
			if edges.has(back):
				edges.erase(back)
			else:
				edges[[Vector3i((one * 50.0).round()), Vector3i((two * 50.0).round())]] = [one, two]
	# A betűk pereme: csak a körvonal élein.
	var dark := Color(0.4, 0.23, 0.12)
	for pair: Array in edges.values():
		var one: Vector3 = pair[0]
		var two: Vector3 = pair[1]
		var down := Vector3(0, 0, 3.4)
		ink.quad(two, one, one - down, two - down, dark.lightened(0.12), dark.lightened(0.12), dark, dark)
	ink.done()


# Kovácsolt szögek a deszka két élénél, az oszlop fölött. A half a deszka fél magassága.
static func _nails(ink: SolidMesh, half: float) -> void:
	for spot: Vector2 in [Vector2(-2.6, half - 3.6), Vector2(2.8, -half + 3.6)]:
		var at := Vector3(spot.x, spot.y, 4.6)
		ink.tube(PackedVector3Array([at, at + Vector3(0, 0, 0.9), at + Vector3(0, 0, 1.7)]), PackedFloat32Array([1.7, 1.6, 0.5]), Color(0.3, 0.3, 0.34), Color(0.56, 0.56, 0.6), 6)


# Az oszlop köré tekert kötél: egymáson fekvő, kissé ferde menetek. Az at a legalsó menet közepe.
static func _winding(ink: SolidMesh, at: Vector3, turns: int) -> void:
	ink.smooth = true
	for i in turns:
		var line := PackedVector3Array()
		var radii := PackedFloat32Array()
		for k in 15:
			var a := TAU * k / 14.0
			line.append(at + Vector3(cos(a) * 6.9, i * 2.3 + sin(a * 0.5 + i) * 0.7 + cos(a) * 0.9, sin(a) * 6.9))
			radii.append(1.25)
		var tone := ROPE.darkened(0.07 * (i % 2))
		ink.tube(line, radii, tone, tone.lightened(0.05), 7)
	ink.smooth = false
