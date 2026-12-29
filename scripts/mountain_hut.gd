class_name MountainHut
extends RefCounted
## Menedékház rajza, valódi hegyi házak mintájára: kőből rakott alsó szint, fölötte deszkafal,
## meredek tető, kis ablakok piros spalettával, terasz, és acélsodrony, ami a sziklához köti.

const LINE := Scenery.LINE
const WOOD := Color(0.5, 0.34, 0.24)
const STONE := Color(0.6, 0.58, 0.58)
const ROOF := Color(0.36, 0.36, 0.43)
const LIT := Color(1.0, 0.84, 0.5)


## Az at az alja közepe a párkányon, a rock pedig egy pont a sziklafalon, ahová a sodrony be van kötve.
static func draw(ink: InkMesh, rng: RandomNumberGenerator, at: Vector2, rock: Vector2) -> void:
	var box := func(x: float, y: float, w: float, h: float) -> PackedVector2Array:
		return PackedVector2Array([at + Vector2(x, y), at + Vector2(x + w, y), at + Vector2(x + w, y + h), at + Vector2(x, y + h)])
	# Kémény, mögötte.
	ink.shape(box.call(62, -330, 30, 90), STONE.lightened(0.05), STONE.darkened(0.3), LINE, 2.4)
	ink.shape(box.call(57, -337, 40, 10), STONE.darkened(0.15), STONE.darkened(0.35), LINE, 2.4)
	_smoke(ink, rng, at + Vector2(78, -344))
	# Sodronyok a szikláig és a párkányig.
	_cable(ink, at + Vector2(116, -226), rock, 16.0)
	_cable(ink, at + Vector2(-158, -172), at + Vector2(-262, 0), 5.0)
	ink.shape(PackedVector2Array([at + Vector2(-270, 2), at + Vector2(-266, -10), at + Vector2(-257, -10), at + Vector2(-253, 2)]), Color(0.4, 0.4, 0.46), Color(0.25, 0.25, 0.3), LINE, 1.8)

	# Kőfal: rakott kövek sorokban.
	ink.shape(PackedVector2Array([at + Vector2(-146, 2), at + Vector2(-140, -94), at + Vector2(140, -94), at + Vector2(146, 2)]), STONE.darkened(0.25), STONE.darkened(0.45), LINE, 2.8)
	for row in 5:
		var x := -139.0 + (0.0 if row % 2 == 0 else -9.0)
		while x < 132.0:
			var w := rng.randf_range(20, 40)
			var left := maxf(x, -139.0)
			var right := minf(x + w - 3.0, 139.0)
			if right - left > 7.0:
				var y := -16.0 - row * 18.6
				var tone := STONE.lerp(Color(0.52, 0.55, 0.62), rng.randf()).lightened(rng.randf_range(-0.04, 0.12))
				ink.shape(InkMesh.wobble(PackedVector2Array([at + Vector2(left, y), at + Vector2(right, y), at + Vector2(right, y + 15), at + Vector2(left, y + 15)]), 1.2, rng, 12.0), tone, tone.darkened(0.18), Color(LINE, 0.45), 1.1)
			x += w
	# Deszkafal az emeleten és az oromzaton.
	var gable := PackedVector2Array([at + Vector2(-150, -92), at + Vector2(150, -92), at + Vector2(150, -164), at + Vector2(0, -318), at + Vector2(-150, -164)])
	ink.shape(gable, WOOD.lightened(0.14), WOOD.darkened(0.12), LINE, 2.6)
	for i in range(1, 20):
		var x := -150.0 + i * 15.0
		var roof_y := -164.0 - (150.0 - absf(x)) * 154.0 / 150.0
		ink.stroke(PackedVector2Array([at + Vector2(x, -93), at + Vector2(x, roof_y + 8.0)]), 1.2, Color(WOOD.darkened(0.55), 0.7))
	ink.shape(box.call(-156, -99, 312, 10), WOOD.darkened(0.25), WOOD.darkened(0.4), LINE, 2.2)
	# Meredek tető, a szélén vastag hóréteggel.
	for side: float in [-1.0, 1.0]:
		ink.shape(PackedVector2Array([at + Vector2(0, -350), at + Vector2(0, -322), at + Vector2(172 * side, -146), at + Vector2(184 * side, -158)]), ROOF.lightened(0.12), ROOF.darkened(0.2), LINE, 2.8)
		ink.shape(PackedVector2Array([at + Vector2(0, -356), at + Vector2(0, -346), at + Vector2(52 * side, -292), at + Vector2(74 * side, -276), at + Vector2(96 * side, -248), at + Vector2(104 * side, -250), at + Vector2(86 * side, -270), at + Vector2(48 * side, -308)]),
			Color(0.96, 0.98, 1.0), Color(0.78, 0.85, 0.94), Color(0.42, 0.48, 0.6), 1.4)
	# Ajtó boltíves kőkerettel.
	var arch := func(x: float, y: float, w: float, h: float) -> PackedVector2Array:
		var points := PackedVector2Array([at + Vector2(x + w, y), at + Vector2(x, y)])
		for k in 9:
			points.append(at + Vector2(x + w * 0.5, y - h + w * 0.5) + Vector2.from_angle(PI + PI * k / 8.0) * w * 0.5)
		return points
	ink.shape(arch.call(-37, 2, 62, 90), STONE.lightened(0.1), STONE.darkened(0.2), LINE, 2.4)
	ink.shape(arch.call(-29, 2, 46, 80), WOOD.darkened(0.12), WOOD.darkened(0.4), LINE, 2.2)
	for i in 3:
		ink.stroke(PackedVector2Array([at + Vector2(-17.5 + i * 11.5, 0), at + Vector2(-17.5 + i * 11.5, -68)]), 1.2, Color(LINE, 0.6))
	ink.disc(at + Vector2(11, -34), 2.8, Color(0.85, 0.7, 0.4), Color(0.6, 0.45, 0.25), LINE, 1.2)
	# Lépcső.
	ink.shape(box.call(-44, -7, 76, 9), STONE.lightened(0.12), STONE.darkened(0.12), LINE, 2.0)
	# Ablakok.
	for place: Vector2 in [Vector2(-102, -62), Vector2(84, -62)]:
		_window(ink, at + place, 34, 30)
	for x: float in [-94.0, 0.0, 94.0]:
		_window(ink, at + Vector2(x, -146), 32, 34)
	_window(ink, at + Vector2(0, -232), 26, 30)
	# Lámpa az ajtónál.
	ink.stroke(PackedVector2Array([at + Vector2(40, -78), at + Vector2(50, -78), at + Vector2(50, -70)]), 2.0, LINE)
	for k in 4:
		ink.disc(at + Vector2(50, -62), 26.0 - k * 6.0, Color(1, 0.85, 0.5, 0.1), Color(1, 0.8, 0.45, 0.1))
	ink.shape(box.call(45, -70, 10, 14), LIT.lightened(0.3), LIT, LINE, 1.6)
	_yard(ink, rng, at, box)


# Belógó acélsodrony.
static func _cable(ink: InkMesh, from: Vector2, to: Vector2, sag: float) -> void:
	var points := PackedVector2Array()
	for i in 15:
		var u := i / 14.0
		points.append(from.lerp(to, u) + Vector2(0, sag * 4.0 * u * (1.0 - u)))
	ink.stroke(points, 2.0, Color(0.25, 0.26, 0.32))


static func _window(ink: InkMesh, at: Vector2, w: float, h: float) -> void:
	var half := w * 0.5
	var pane := PackedVector2Array([at + Vector2(-half, -h * 0.5), at + Vector2(half, -h * 0.5), at + Vector2(half, h * 0.5), at + Vector2(-half, h * 0.5)])
	ink.shape(pane, LIT.lightened(0.2), LIT.darkened(0.12), WOOD.darkened(0.45), 3.6)
	ink.stroke(PackedVector2Array([at + Vector2(0, -h * 0.5), at + Vector2(0, h * 0.5)]), 2.0, WOOD.darkened(0.45))
	ink.stroke(PackedVector2Array([at + Vector2(-half, -h * 0.06), at + Vector2(half, -h * 0.06)]), 2.0, WOOD.darkened(0.45))
	# Nyitott spaletták: piros, fehér átlós sávval.
	for side: float in [-1.0, 1.0]:
		var x := at.x + side * (half + 9.0)
		var red := Color(0.68, 0.17, 0.16)
		ink.shape(PackedVector2Array([Vector2(x - 6.5, at.y - h * 0.5 - 2), Vector2(x + 6.5, at.y - h * 0.5 - 2), Vector2(x + 6.5, at.y + h * 0.5 + 2), Vector2(x - 6.5, at.y + h * 0.5 + 2)]), red.lightened(0.08), red.darkened(0.2), LINE, 1.8)
		ink.shape(PackedVector2Array([Vector2(x - 5.6, at.y - 3 + 5 * side), Vector2(x + 5.6, at.y - 3 - 5 * side), Vector2(x + 5.6, at.y + 4 - 5 * side), Vector2(x - 5.6, at.y + 4 + 5 * side)]), Color(0.95, 0.92, 0.86), Color(0.86, 0.82, 0.77))
	ink.shape(PackedVector2Array([at + Vector2(-half - 3, h * 0.5 + 1), at + Vector2(half + 3, h * 0.5 + 1), at + Vector2(half + 3, h * 0.5 + 6), at + Vector2(-half - 3, h * 0.5 + 6)]), WOOD.darkened(0.2), WOOD.darkened(0.4), LINE, 1.4)


# A ház körül: korlát, pad, farakás, jégcsákány, kötél, útjelző, zászló.
static func _yard(ink: InkMesh, rng: RandomNumberGenerator, at: Vector2, box: Callable) -> void:
	# Farakás a fal mellett.
	for row in 4:
		for k in 5 - row % 2:
			var log := at + Vector2(158 + k * 14.0 + (7.0 if row % 2 == 1 else 0.0), -7.0 - row * 12.4)
			ink.disc(log, 7.0, Color(0.86, 0.7, 0.5).darkened(rng.randf_range(0.0, 0.15)), Color(0.7, 0.52, 0.36), LINE, 1.6)
			ink.disc(log, 3.0, Color(0.68, 0.5, 0.34), Color(0.6, 0.42, 0.28))
	ink.shape(PackedVector2Array([at + Vector2(144, -60), at + Vector2(238, -66), at + Vector2(238, -59), at + Vector2(144, -53)]), ROOF, ROOF.darkened(0.25), LINE, 2.0)
	# Pad.
	ink.shape(box.call(-130, -23, 78, 6), WOOD.lightened(0.18), WOOD, LINE, 2.0)
	for x: float in [-122.0, -66.0]:
		ink.shape(box.call(x, -17, 6, 18), WOOD, WOOD.darkened(0.3), LINE, 1.8)
	# Jégcsákány és kötél a falon.
	ink.stroke(PackedVector2Array([at + Vector2(36, -2), at + Vector2(47, -48)]), 3.4, Color(0.72, 0.5, 0.32))
	ink.stroke(PackedVector2Array([at + Vector2(36, -42), at + Vector2(47, -49), at + Vector2(59, -44)]), 3.4, Color(0.42, 0.45, 0.52), false, true)
	for k in 3:
		var loop := PackedVector2Array()
		for i in 18:
			loop.append(at + Vector2(126, -34) + Vector2.from_angle(TAU * i / 18.0) * Vector2(8.0 + k * 1.8, 13.0 + k * 2.0))
		ink.stroke(loop, 1.9, Color(0.86, 0.42, 0.2).darkened(k * 0.12), true)
	# Terasz korlátja a párkány szélén.
	for i in 6:
		ink.shape(box.call(-372 + i * 32, -34, 6, 36), WOOD.lightened(0.05), WOOD.darkened(0.3), LINE, 1.8)
	for y: float in [-31.0, -17.0]:
		ink.shape(box.call(-376, y, 176, 5), WOOD.lightened(0.16), WOOD.darkened(0.1), LINE, 1.8)
	# Sárga útjelző táblák.
	ink.shape(box.call(-196, -112, 6, 114), WOOD.lightened(0.1), WOOD.darkened(0.3), LINE, 2.0)
	for k in 2:
		var y := -108.0 + k * 21.0
		var side := -1.0 if k == 0 else 1.0
		var yellow := Color(0.93, 0.76, 0.27)
		ink.shape(PackedVector2Array([at + Vector2(-193 - 14 * side, y), at + Vector2(-193 + 40 * side, y), at + Vector2(-193 + 50 * side, y + 7.5), at + Vector2(-193 + 40 * side, y + 15), at + Vector2(-193 - 14 * side, y + 15)]), yellow, yellow.darkened(0.12), LINE, 1.8)
		ink.stroke(PackedVector2Array([at + Vector2(-193 - 8 * side, y + 7.5), at + Vector2(-193 + 33 * side, y + 7.5)]), 2.4, Color(0.25, 0.2, 0.16))
	# Zászlórúd, a zászló lobog.
	ink.shape(box.call(-238, -196, 5, 198), Color(0.74, 0.72, 0.7), Color(0.5, 0.49, 0.5), LINE, 1.6)
	ink.sway(at.y - 160, 34, 1.6, 0.4)
	ink.shape(PackedVector2Array([at + Vector2(-233, -194), at + Vector2(-206, -199), at + Vector2(-184, -190), at + Vector2(-190, -180), at + Vector2(-182, -169), at + Vector2(-206, -174), at + Vector2(-233, -168)]), Color(0.72, 0.17, 0.17), Color(0.55, 0.11, 0.13), LINE, 1.8)
	ink.sway(0, 0, 0)
	# Cégér az ajtó fölött; a felirat a sign_text().
	ink.shape(box.call(-60, -116, 120, 22), Color(0.36, 0.24, 0.17), Color(0.28, 0.18, 0.13), LINE, 2.2)


static func _smoke(ink: InkMesh, rng: RandomNumberGenerator, at: Vector2) -> void:
	ink.sway(at.y, 90, 5.0, 1.1)
	for k in 6:
		var spot := at + Vector2(k * 7.0 + rng.randf_range(-3, 3), -k * 17.0)
		ink.disc(spot, 8.0 + k * 3.2, Color(0.95, 0.94, 0.95, 0.42 - k * 0.06), Color(0.85, 0.86, 0.9, 0.34 - k * 0.05))
	ink.sway(0, 0, 0)


## A cégér felirata külön csomópont, hogy lefordítható maradjon.
static func sign_text(at: Vector2) -> Label:
	var text := Label.new()
	text.text = "MENEDÉKHÁZ"
	# Nagyobb méretben rajzolja, hogy 4K-n is éles legyen.
	text.add_theme_font_size_override("font_size", 48)
	text.add_theme_color_override("font_color", Color(0.96, 0.87, 0.66))
	text.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	text.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	text.size = Vector2(480, 88)
	text.scale = Vector2.ONE * 0.25
	text.position = at + Vector2(-60, -116)
	text.mouse_filter = Control.MOUSE_FILTER_IGNORE
	text.z_index = -3
	return text
