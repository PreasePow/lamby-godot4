class_name Scenery
extends RefCounted
## A pályák közös rajzai: fenyő, talaj, szikla, fű, nád, hegyek. Mind egy InkMesh-be rajzol.

const LINE := Color(0.1, 0.1, 0.14)


## Fenyő hosszú, vízszintesen seprő ágakkal. A base a törzs töve.
static func spruce(ink: InkMesh, rng: RandomNumberGenerator, base: Vector2, height: float, dark: Color, light: Color, line := 0.0, bare := 0.16) -> void:
	ink.sway(base.y, height, height * 0.012, base.x * 0.013)
	var wide := height * rng.randf_range(0.21, 0.27)
	var lean := rng.randf_range(-0.02, 0.02) * height
	var top := base + Vector2(lean, -height)
	var trunk := height * 0.018 + 1.5
	var bark := dark.lerp(Color(0.24, 0.17, 0.15), 0.55)
	ink.shape(PackedVector2Array([base + Vector2(-trunk * 1.5, 4), base + Vector2(-trunk, -height * 0.05),
		base.lerp(top, 0.6) + Vector2(-trunk * 0.4, 0), base.lerp(top, 0.6) + Vector2(trunk * 0.4, 0),
		base + Vector2(trunk, -height * 0.05), base + Vector2(trunk * 1.5, 4)]), bark.lightened(0.05), bark.darkened(0.3), LINE, line)
	var tiers := clampi(int(height / 26.0), 7, 17)
	for i in tiers:
		var t := float(i) / (tiers - 1)
		var middle := base.lerp(top, lerpf(bare, 0.93, pow(t, 0.92)))
		var half := wide * pow(1.0 - t, 0.85) * rng.randf_range(0.82, 1.12) + height * 0.022
		var tall := height * (1.0 - bare) / tiers * lerpf(2.1, 1.7, t)
		_bough(ink, rng, middle, half, tall, dark.lerp(light, 0.18 + 0.62 * t + rng.randf_range(-0.08, 0.08)), dark, line)
	# A csúcsa.
	ink.stroke(PackedVector2Array([base.lerp(top, 0.9), top + Vector2(rng.randf_range(-3, 3), -height * 0.02)]), maxf(1.4, height * 0.007), dark.lerp(light, 0.5), false, true)
	ink.sway(0, 0, 0)


static func _bough(ink: InkMesh, rng: RandomNumberGenerator, at: Vector2, half: float, tall: float, light: Color, dark: Color, line: float) -> void:
	var points := PackedVector2Array([at + Vector2(0, -tall * 0.72)])
	var right := half * rng.randf_range(0.88, 1.1)
	var left := half * rng.randf_range(0.88, 1.1)
	points.append(at + Vector2(right * 0.38, -tall * 0.22))
	points.append(at + Vector2(right, tall * rng.randf_range(0.1, 0.26)))
	# Rojtos alsó szél: a lelógó tűlevelek.
	var teeth := clampi(int(half / 7.0), 4, 13)
	for k in range(1, teeth * 2):
		var u := float(k) / (teeth * 2)
		var x := lerpf(right, -left, u)
		var bow := 1.0 - absf(u * 2.0 - 1.0)
		points.append(at + Vector2(x, tall * ((0.16 + 0.12 * bow) if k % 2 == 1 else (0.3 + 0.22 * bow)) * rng.randf_range(0.8, 1.2)))
	points.append(at + Vector2(-left, tall * rng.randf_range(0.1, 0.26)))
	points.append(at + Vector2(-left * 0.38, -tall * 0.22))
	ink.shape(points, light, dark.lerp(light, 0.25), dark.darkened(0.35), line)
	# Hosszú, seprő ecsetvonások az ágakon.
	if half > 14.0:
		for k in 2:
			var from := rng.randf_range(-0.7, 0.2)
			var y := rng.randf_range(-0.12, 0.12) * tall
			ink.stroke(PackedVector2Array([at + Vector2(from * left, y), at + Vector2((from + 0.35) * half, y + tall * 0.07), at + Vector2((from + 0.7) * half * 0.95, y + tall * 0.09)]),
				maxf(0.9, tall * 0.045), dark.lerp(light, 0.05 if k == 0 else 1.25), false, true)


## Hegy- vagy dombvonal a from és to között; lefelé a mist színébe vész.
static func ridge(ink: InkMesh, rng: RandomNumberGenerator, from: float, to: float, level: float, rise: float, step: float, color: Color, mist: Color, floor_y: float, sharp := true) -> void:
	var points := PackedVector2Array()
	var x := from
	var up := true
	while x < to:
		var y := level - (rng.randf_range(0.55, 1.0) if up else rng.randf_range(0.05, 0.4)) * rise
		points.append(Vector2(x, y))
		x += step * rng.randf_range(0.6, 1.4)
		up = not up
	points.append(Vector2(to, level))
	if not sharp:
		points = _round(points, 3)
	else:
		points = InkMesh.wobble(points, rise * 0.035, rng, step * 0.22, false)
	var crest := points.duplicate()
	points.append(Vector2(to, floor_y))
	points.append(Vector2(from, floor_y))
	ink.shape(points, color, mist)
	ink.stroke(crest, 1.2, color.darkened(0.12))


static func _round(points: PackedVector2Array, passes: int) -> PackedVector2Array:
	for n in passes:
		var result := PackedVector2Array([points[0]])
		for i in points.size() - 1:
			result.append(points[i].lerp(points[i + 1], 0.25))
			result.append(points[i].lerp(points[i + 1], 0.75))
		result.append(points[points.size() - 1])
		points = result
	return points


## Föld a felszín alatt. A line a járható vonal, balról jobbra; a deep a rajz alja.
## A színe a magasságtól függ: high fölött top, low alatt bottom.
static func soil(ink: InkMesh, line: PackedVector2Array, deep: float, top: Color, bottom: Color, high := -60.0, low := 620.0) -> void:
	for i in line.size() - 1:
		var a := line[i]
		var b := line[i + 1]
		if b.x - a.x < 0.5:
			continue
		var shade := func(y: float) -> Color: return top.lerp(bottom, smoothstep(high, low, y))
		var rows := [0.0, 90.0, 200.0, 330.0, 480.0, 650.0, 850.0, 1100.0]
		for k in rows.size():
			var next := float(rows[k + 1]) if k + 1 < rows.size() else INF
			var a0 := minf(a.y + rows[k], deep)
			var b0 := minf(b.y + rows[k], deep)
			var a1 := minf(a.y + next, deep)
			var b1 := minf(b.y + next, deep)
			ink.quad(Vector2(a.x, a0), Vector2(b.x, b0), Vector2(b.x, b1), Vector2(a.x, a1), shade.call(a0), shade.call(b0), shade.call(b1), shade.call(a1))


## Kövek és rétegvonalak a földben.
static func stones(ink: InkMesh, rng: RandomNumberGenerator, area: Rect2, count: int, color: Color, inside: Callable) -> void:
	for i in count:
		var at := area.position + Vector2(rng.randf(), rng.randf()) * area.size
		var r := rng.randf_range(4.0, 17.0)
		if not inside.call(at, r + 8.0):
			continue
		if rng.randf() < 0.35:
			var long := rng.randf_range(18, 60)
			ink.stroke(PackedVector2Array([at - Vector2(long, 2), at + Vector2(0, 2), at + Vector2(long, -1)]), 1.6, Color(color.darkened(0.45), 0.6), false, true)
			continue
		var ring := PackedVector2Array()
		for k in 8:
			ring.append(at + Vector2.from_angle(TAU * k / 8.0 + 0.2) * Vector2(r * 1.25, r * 0.85) * rng.randf_range(0.8, 1.1))
		ink.shape(ring, Color(color.lightened(0.08), 0.75), Color(color.darkened(0.25), 0.75), Color(LINE, 0.5), 1.2)


## Füves perem a járható vonal mentén, rojtos aljjal, és a talaj tusvonala.
static func turf(ink: InkMesh, rng: RandomNumberGenerator, line: PackedVector2Array, light: Color, dark: Color, thick := 13.0) -> void:
	var points := line.duplicate()
	for i in range(line.size() - 1, 0, -1):
		var a := line[i]
		var b := line[i - 1]
		var parts := maxi(2, int(a.distance_to(b) / 9.0))
		for k in parts:
			points.append(a.lerp(b, float(k) / parts) + Vector2(0, thick * (rng.randf_range(0.5, 0.8) if k % 2 == 0 else rng.randf_range(1.0, 1.7))))
	points.append(line[0] + Vector2(0, thick))
	# Kis darabokban, hogy a lejtőn is egyforma legyen a színe.
	ink.shape(points, light, dark, dark.darkened(0.45), 1.4)
	edge(ink, line)


## A járható felszín vonala.
static func edge(ink: InkMesh, line: PackedVector2Array, width := 2.6) -> void:
	var lowered := PackedVector2Array()
	for p in line:
		lowered.append(p + Vector2(0, 0.8))
	ink.stroke(lowered, width, LINE)


static func tuft(ink: InkMesh, rng: RandomNumberGenerator, at: Vector2, tall: float, light: Color, dark: Color) -> void:
	ink.sway(at.y, tall, tall * 0.09, at.x * 0.02)
	for k in rng.randi_range(4, 7):
		var x := rng.randf_range(-0.45, 0.45) * tall
		var tip := at + Vector2(x * 1.9, -tall * rng.randf_range(0.6, 1.0))
		ink.stroke(PackedVector2Array([at + Vector2(x * 0.6, 3), at + Vector2(x * 0.95, -tall * 0.4), tip]), rng.randf_range(2.0, 3.4), dark.lerp(light, rng.randf()), false, true)
	ink.sway(0, 0, 0)


## Nád; a heads kapcsolja a buzogányokat (víz alatt csak hínár).
static func reeds(ink: InkMesh, rng: RandomNumberGenerator, at: Vector2, tall: float, count: int, light: Color, dark: Color, heads := true) -> void:
	ink.sway(at.y, tall, tall * 0.05, at.x * 0.02)
	for k in count:
		var x := rng.randf_range(-0.5, 0.5) * count * 7.0
		var high := tall * rng.randf_range(0.55, 1.0)
		var bend := rng.randf_range(-0.16, 0.16) * high
		var foot := at + Vector2(x, 6)
		var tip := foot + Vector2(bend, -high)
		var color := dark.lerp(light, rng.randf())
		ink.stroke(PackedVector2Array([foot, foot.lerp(tip, 0.5) + Vector2(-bend * 0.25, 0), tip]), 2.6, color)
		if heads and k % 3 == 0:
			ink.stroke(PackedVector2Array([tip + Vector2(0, 2), tip - Vector2(-bend * 0.06, 22)]), 8.0, Color(0.36, 0.22, 0.15))
			ink.stroke(PackedVector2Array([tip - Vector2(-bend * 0.06, 22), tip - Vector2(-bend * 0.1, 32)]), 1.6, color)
		else:
			var side := -1.0 if rng.randf() < 0.5 else 1.0
			var from := foot.lerp(tip, rng.randf_range(0.2, 0.5))
			ink.stroke(PackedVector2Array([from, from + Vector2(9 * side, -high * 0.24), from + Vector2(24 * side, -high * 0.3)]), 3.6, color.lightened(0.05), false, true)
	ink.sway(0, 0, 0)


## Hosszú, elmosódott fátyolfelhő.
static func cloud(ink: InkMesh, rng: RandomNumberGenerator, at: Vector2, long: float, color: Color) -> void:
	for k in 4:
		var from := at + Vector2(rng.randf_range(-0.35, 0.1) * long, k * 7.0 - 10.0)
		var points := PackedVector2Array()
		for i in 9:
			points.append(from + Vector2(long * (1.0 - 0.14 * k) * i / 8.0, 3.0 * sin(i * 0.9 + k)))
		ink.stroke(points, rng.randf_range(4.0, 9.0), color, false, true, rng.randf_range(12.0, 20.0))


## Szikladarab; az at az alja közepe.
static func boulder(ink: InkMesh, rng: RandomNumberGenerator, at: Vector2, size: Vector2, color: Color, line := 2.4) -> void:
	var points := PackedVector2Array()
	for k in 11:
		var a := PI * k / 10.0
		points.append(at + Vector2(-cos(a) * size.x * 0.5, -sin(a) * size.y) * rng.randf_range(0.9, 1.06))
	points.append(at + Vector2(size.x * 0.46, 6))
	points.append(at + Vector2(-size.x * 0.46, 6))
	ink.shape(points, color.lightened(0.18), color.darkened(0.35), LINE, line)
	# Törésvonalak és egy világosabb lap.
	var crown := at + Vector2(-size.x * 0.1, -size.y * 0.78)
	ink.shape(PackedVector2Array([crown + Vector2(-size.x * 0.22, size.y * 0.16), crown, crown + Vector2(size.x * 0.24, size.y * 0.08), crown + Vector2(size.x * 0.1, size.y * 0.3)]),
		Color(color.lightened(0.32), 0.7), Color(color.lightened(0.1), 0.3))
	for k in 3:
		var from := at + Vector2(rng.randf_range(-0.3, 0.3) * size.x, -size.y * rng.randf_range(0.35, 0.7))
		ink.stroke(PackedVector2Array([from, from + Vector2(rng.randf_range(-8, 8), size.y * 0.14), from + Vector2(rng.randf_range(-16, 16), size.y * 0.3)]), 1.6, Color(LINE, 0.55), false, true)


## Úszó farönk; az at a felszínének a közepe.
static func log_float(ink: InkMesh, rng: RandomNumberGenerator, at: Vector2, width: float, thick := 20.0) -> void:
	var half := width * 0.5
	var bark := Color(0.45, 0.33, 0.26)
	var body := InkMesh.wobble(PackedVector2Array([at + Vector2(-half, 1), at + Vector2(half - 4, 0), at + Vector2(half - 4, thick), at + Vector2(-half, thick)]), 0.8, rng, 22.0)
	ink.shape(body, bark.lightened(0.16), bark.darkened(0.45), LINE, 2.4)
	for k in 5:
		var x := rng.randf_range(-0.85, 0.5) * half
		var y := rng.randf_range(5, thick - 4)
		ink.stroke(PackedVector2Array([at + Vector2(x, y), at + Vector2(x + rng.randf_range(14, 40), y + 0.8)]), 1.5, Color(LINE, 0.6), false, true)
	var cut := at + Vector2(half - 3, thick * 0.5)
	var ring := PackedVector2Array()
	for k in 16:
		ring.append(cut + Vector2.from_angle(TAU * k / 16.0) * Vector2(thick * 0.28, thick * 0.5))
	ink.shape(ring, Color(0.83, 0.68, 0.5), Color(0.7, 0.53, 0.38), LINE, 2.0)
	var core := PackedVector2Array()
	for k in 12:
		core.append(cut + Vector2.from_angle(TAU * k / 12.0) * Vector2(thick * 0.13, thick * 0.26))
	ink.stroke(core, 1.2, Color(0.5, 0.34, 0.24), true)


## Kőpárkány, amire fel lehet ugrani; az at a felszínének a közepe.
static func shelf(ink: InkMesh, rng: RandomNumberGenerator, at: Vector2, width: float, color: Color, thick := 24.0) -> void:
	var half := width * 0.5
	var points := PackedVector2Array([at + Vector2(-half, 0), at + Vector2(half, 0), at + Vector2(half - 4, thick * 0.45)])
	var parts := int(width / 16.0)
	for k in range(1, parts):
		points.append(at + Vector2(lerpf(half, -half, float(k) / parts), thick * rng.randf_range(0.65, 1.15)))
	points.append(at + Vector2(-half + 4, thick * 0.45))
	ink.shape(points, color.lightened(0.14), color.darkened(0.4), LINE, 2.4)
