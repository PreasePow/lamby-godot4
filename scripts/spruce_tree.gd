class_name SpruceTree
extends RefCounted
## Lucfenyő, az igazi fa felépítését követve: örvökben álló, közel vízszintes ágak felkunkorodó véggel,
## róluk függönyként lógnak a hajtások; a felső ágak a csúcs felé törnek, köztük hosszú, lelógó tobozok.
## A lomb rajzolt ágakból áll (assets/world/fenyo_ag.png), a törzs valódi forma pikkelyes kéreggel.

const NEEDLES := preload("res://shaders/needles.gdshader")
const SHEET := preload("res://assets/world/fenyo_ag.png")
const BARK := Color(0.41, 0.3, 0.25)
const CONE := Color(0.6, 0.41, 0.28)
# A lap teli foltja: ezt kapják a rajz nélküli részek.
const PLAIN := Vector2(0.06, 0.94)

# A kész formák; a pályák közösen használják őket.
static var _made := {}
static var _look: ShaderMaterial


static func look() -> ShaderMaterial:
	if _look == null:
		_look = ShaderMaterial.new()
		_look.shader = NEEDLES
		_look.set_shader_parameter("sheet", SHEET)
	return _look


## A lomb. A fine a részletesség: 2 = közeli, 1 = távolabbi, 0 = a messzeségben. A which a változat száma.
static func leaves(which: int, dark: Color, light: Color, fine: int) -> SolidMesh:
	var key := [which, dark, light, fine]
	if not _made.has(key):
		var rng := RandomNumberGenerator.new()
		rng.seed = 90 + which
		var ink := SolidMesh.new()
		grow(ink, tall(which), dark, light, rng, 0.15, [0.215, 0.185, 0.225, 0.2, 0.175][which % 5], fine)
		if fine < 2:
			_plain_trunk(ink, tall(which))
		_made[key] = ink
	return _made[key]


## A közeli fák törzse.
static func trunk(which: int) -> SolidMesh:
	if not _made.has(which):
		var rng := RandomNumberGenerator.new()
		rng.seed = 40 + which
		var ink := SolidMesh.new()
		var fat := tall(which) * 0.03
		ink.sway(0.0, tall(which), tall(which) * 0.014)
		stem(ink, PackedVector3Array([Vector3(0, -12, 0), Vector3(0, 16, 0), Vector3(1, 90, 0), Vector3(0, tall(which) * 0.9, 0)]),
			PackedFloat32Array([fat * 1.5, fat, fat * 0.86, fat * 0.16]), 120.0, 46, rng)
		ink.done()
		_made[which] = ink
	return _made[which]


static func tall(which: int) -> float:
	return 400.0 + which * 22.0


## Törzs gyökérfőkkel, a tövétől a to magasságig vékony, pikkelyes kéreglapokkal.
static func stem(ink: SolidMesh, line: PackedVector3Array, radii: PackedFloat32Array, to: float, plates: int, rng: RandomNumberGenerator) -> void:
	ink.smooth = true
	ink.tube(line, radii, BARK.darkened(0.3), BARK.darkened(0.22), 11)
	for k in 6:
		var a := TAU * k / 6.0 + rng.randf_range(-0.25, 0.25)
		var out := Vector3(cos(a), 0, sin(a))
		var fat := radii[1]
		ink.tube(PackedVector3Array([line[1] + out * fat * 0.45, line[0] + out * fat * 1.25 + Vector3(0, 13, 0), line[0] + out * fat * rng.randf_range(2.1, 2.9) + Vector3(0, 1, 0)]), PackedFloat32Array([fat * 0.4, fat * 0.36, fat * 0.12]), BARK.darkened(0.1), BARK.darkened(0.25), 6)
	ink.smooth = false
	for i in plates:
		# Csak a látható, elülső oldalon.
		var a := rng.randf_range(-1.45, 1.45)
		var y := line[0].y + 10.0 + (to - line[0].y) * rng.randf()
		var at := Vector3.ZERO
		var fat := 0.0
		for n in line.size() - 1:
			if y >= line[n].y and y <= line[n + 1].y:
				var f := (y - line[n].y) / (line[n + 1].y - line[n].y)
				at = line[n].lerp(line[n + 1], f)
				fat = lerpf(radii[n], radii[n + 1], f)
		var wide := fat * rng.randf_range(0.2, 0.34)
		var long := wide * rng.randf_range(1.9, 3.4)
		var tone := BARK.lerp(Color(0.5, 0.41, 0.37), rng.randf()).darkened(rng.randf_range(0.0, 0.1))
		_plate(ink, at, a, fat, wide, long, tone, rng)


# Egy kéregpikkely: szabálytalan, a törzsre simuló hatszög, az alja kicsit eláll.
static func _plate(ink: SolidMesh, at: Vector3, turn: float, fat: float, wide: float, long: float, tone: Color, rng: RandomNumberGenerator) -> void:
	var ring := PackedVector3Array()
	var foot := PackedVector3Array()
	for k in 6:
		var a := TAU * k / 6.0 + rng.randf_range(-0.2, 0.2)
		var x := cos(a) * wide * 0.5 * rng.randf_range(0.85, 1.15)
		var y := sin(a) * long * 0.5 * rng.randf_range(0.85, 1.1)
		var b := turn + x / maxf(fat, 1.0)
		var lift := fat * (1.035 - 0.022 * signf(y))
		ring.append(at + Vector3(sin(b) * lift, y, cos(b) * lift))
		foot.append(at + Vector3(sin(b) * fat * 0.96, y, cos(b) * fat * 0.96))
	for k in 6:
		var n := (k + 1) % 6
		if k > 0 and k < 5:
			ink.tri(ring[0], ring[k], ring[n], tone, tone, tone.lightened(0.06))
		ink.quad(foot[k], foot[n], ring[n], ring[k], tone.darkened(0.35), tone.darkened(0.35), tone.darkened(0.14), tone.darkened(0.14))


static func _plain_trunk(ink: SolidMesh, height: float) -> void:
	ink.cell(PLAIN)
	ink.tube(PackedVector3Array([Vector3(0, -12, 0), Vector3(0, height * 0.3, 0)]), PackedFloat32Array([height * 0.034, height * 0.022]), BARK.darkened(0.2), BARK.darkened(0.3), 6)
	ink.done()


## A lomb egy adott magasságú fára. A bare a lombtalan alsó rész, a wide a félszélessége a magassághoz képest.
static func grow(ink: SolidMesh, height: float, dark: Color, light: Color, rng: RandomNumberGenerator, bare: float, wide: float, fine := 2) -> void:
	ink.sway(0.0, height, height * 0.014)
	# Sötét mag az ágak között, hogy ne lehessen átlátni a lombon.
	ink.cell(PLAIN)
	var line := PackedVector3Array()
	var radii := PackedFloat32Array()
	for step: Vector2 in [Vector2(0.03, 0.08), Vector2(0.09, 0.2), Vector2(0.4, 0.14), Vector2(0.75, 0.055), Vector2(0.99, 0.01)]:
		line.append(Vector3(0, height * lerpf(bare, 0.97, step.x), 0))
		radii.append(height * wide * step.y)
	ink.tube(line, radii, dark.darkened(0.45), dark.darkened(0.3), 7 if fine == 2 else 5)
	var tiers := int(height / [36.0, 30.0, 31.0][fine])
	var spin := rng.randf() * TAU
	for i in tiers:
		var t := float(i) / (tiers - 1)
		var y := height * lerpf(bare, 0.955, pow(t, 0.86))
		var reach := height * (wide * pow(1.0 - t, 0.82) * 1.12 + 0.024)
		var many := roundi(lerpf([5.0, 6.0, 7.0][fine], [3.0, 4.0, 4.0][fine], t))
		spin += 1.1
		_inner(ink, y, reach, minf(height * 0.13, height * (1.0 - bare) / tiers * 2.1), dark, t, spin, fine)
		for k in many:
			var long := reach * rng.randf_range(0.84, 1.14)
			var turn := spin + TAU * (k + rng.randf_range(-0.22, 0.22)) / many
			var tone := dark.lerp(light, clampf(0.72 + 0.3 * t + rng.randf_range(-0.12, 0.12), 0.0, 1.1))
			_branch(ink, Vector3(0, y + rng.randf_range(-6, 6), 0), turn, long, t, tone, dark, fine, rng)
	# A csúcs hajtása.
	ink.cell(PLAIN)
	var top := Vector3(0, height * 0.95, 0)
	ink.tube(PackedVector3Array([top, top + Vector3(0, height * 0.03, 0), top + Vector3(0.5, height * 0.075, 0)]), PackedFloat32Array([3.4, 2.6, 0.4]), light.darkened(0.1), light, 5)
	ink.done()
	ink.puff(0, 0.92)
	ink.sway(0, 0, 0)
	ink.cell(Vector2.ZERO)


# Az ágak töve közötti sűrű, sötét hajtások: ezek takarják a törzset.
static func _inner(ink: SolidMesh, y: float, reach: float, tall: float, dark: Color, t: float, spin: float, fine: int) -> void:
	var sides := 6 if fine == 2 else 4
	var near := reach * lerpf(0.42, 0.34, t)
	var tone := dark.darkened(0.12)
	for k in sides:
		var a := spin + TAU * k / sides
		var b := spin + TAU * (k + 1) / sides
		var from := Vector3(cos(b) * near * 0.7, y + tall * 0.24, sin(b) * near * 0.7)
		var to := Vector3(cos(a) * near * 0.7, y + tall * 0.24, sin(a) * near * 0.7)
		var u := 0.5 * (k % 2) + 0.13
		ink.card(from, to, Vector3(cos(a) * near * 1.25, y - tall * 0.76, sin(a) * near * 1.25), Vector3(cos(b) * near * 1.25, y - tall * 0.76, sin(b) * near * 1.25), tone, tone, Vector2(u, 0.424), Vector2(u + 0.25, 0.74), 0.8)


# Egy ág: fölül a lapja, alatta kétoldalt a lelógó hajtások.
static func _branch(ink: SolidMesh, root: Vector3, turn: float, long: float, t: float, tone: Color, dark: Color, fine: int, rng: RandomNumberGenerator) -> void:
	var out := Vector3(cos(turn), 0, sin(turn))
	var side := Vector3(-out.z, 0, out.x)
	# Alul vízszintes, kissé megereszkedő ágak; fölfelé egyre meredekebbek.
	var rise := lerpf(-0.12, 0.75, smoothstep(0.25, 1.0, t))
	var sag := lerpf(0.42, 0.1, t)
	var parts := 3 if fine == 2 else 2
	var half := long * lerpf(0.4, 0.34, t)
	var roof := lerpf(0.5, 0.3, t)
	var pick := 0.5 * (rng.randi() % 2)
	var spine := PackedVector3Array()
	for s in parts + 1:
		var u := float(s) / parts
		spine.append(root + out * long * u + Vector3(0, long * (rise * u - sag * u * u + 0.3 * u * u * u), 0))
	for s in parts:
		var u0 := float(s) / parts
		var u1 := float(s + 1) / parts
		var a := spine[s]
		var b := spine[s + 1]
		var ca := dark.lerp(tone, 0.35 + 0.65 * u0)
		var cb := dark.lerp(tone, 0.35 + 0.65 * u1)
		ink.flutter(u0 * 1.4, u1 * 1.4)
		for way: float in [-1.0, 1.0]:
			var low := side * half * way - Vector3(0, half * roof, 0)
			ink.card(a, b, b + low, a + low, ca, cb, Vector2(pick + u0 * 0.5, 0.1953), Vector2(pick + u1 * 0.5, 0.1953 + way * 0.1953))
	ink.flutter(0.0, 0.0)
	# A lelógó hajtások függönye; a csúcs felé eltűnik.
	var hang := long * lerpf(0.4, 0.3, t)
	if t > 0.9:
		return
	var other := 0.5 - pick
	var shade := dark.lerp(tone, 0.6)
	for way: float in ([-1.0, 1.0] if fine == 2 and t < 0.5 else [0.0]):
		var shift := side * way * half * 0.34 - Vector3(0, half * roof * 0.3 * absf(way), 0)
		var lean := side * way * hang * 0.22
		for s in parts:
			var u0 := float(s) / parts
			var u1 := float(s + 1) / parts
			ink.card(spine[s] + shift, spine[s + 1] + shift, spine[s + 1] + shift + lean - Vector3(0, hang, 0), spine[s] + shift + lean - Vector3(0, hang, 0), shade, shade, Vector2(other + u0 * 0.5, 0.424), Vector2(other + u1 * 0.5, 0.8), 0.62)
	if fine < 2:
		return
	# Keresztben is, hogy a néző felé álló ágról is lógjanak hajtások.
	for u: float in ([0.55, 0.9] if t < 0.45 else [0.72]):
		var at := root + out * long * u + Vector3(0, long * (rise * u - sag * u * u + 0.3 * u * u * u), 0)
		var broad := side * half * (0.9 if u < 0.8 else 0.55)
		var from := rng.randf_range(0.0, 0.12)
		var drop := hang * (0.7 if u < 0.8 else 0.42)
		ink.card(at - broad, at + broad, at + broad * 1.1 - Vector3(0, half * roof + drop, 0), at - broad * 1.1 - Vector3(0, half * roof + drop, 0), shade, shade, Vector2(other + from, 0.43), Vector2(other + from + 0.3, 0.8), 0.62)
	# Lelógó, hosszúkás tobozok a felső ágak végén.
	if t > 0.42 and t < 0.86 and rng.randf() < 0.24:
		ink.cell(PLAIN)
		var tip := spine[2] - Vector3(0, half * 0.2, 0)
		ink.tube(PackedVector3Array([tip, tip - Vector3(0, 4, 0), tip - Vector3(0, 14, 0), tip - Vector3(0, 19, 0)]), PackedFloat32Array([1.0, 3.1, 2.7, 0.8]), CONE.lightened(0.1), CONE.darkened(0.12), 6)
