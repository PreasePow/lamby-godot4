class_name SpruceTree
extends RefCounted
## Lucfenyő, az igazi fa felépítését követve: örvökben álló, közel vízszintes ágak felkunkorodó véggel
## és rövid, előreálló hajtásokkal, az örvök között kisebb ágak; a felső ágak a csúcs felé törnek.
## A lomb rajzolt ágakból áll (assets/world/fenyo_ag.png), a törzs valódi forma pikkelyes kéreggel.

const NEEDLES := preload("res://shaders/needles.gdshader")
const SHEET := preload("res://assets/world/fenyo_ag.png")
const BARK := Color(0.41, 0.3, 0.25)
# Az öt alkat: félszélesség a magassághoz képest, mennyire lógnak az alsó ágak, mennyire szabálytalan, mennyire hiányos.
const SHAPES := [[0.225, 0.22, 0.5, 0.06], [0.185, 0.05, 0.7, 0.12], [0.25, 0.3, 0.6, 0.08], [0.205, 0.14, 1.0, 0.2], [0.17, 0.0, 0.8, 0.1]]
const CONE := Color(0.6, 0.41, 0.28)
# A lap teli foltja: ezt kapják a rajz nélküli részek.
const PLAIN := Vector2(0.06, 0.94)
# A közeli fák azon lapjai (háromszögenként egy bit), amiket az elülső ágak minden nézetből eltakarnak. A tools/fenyolap/takaras.gd
# méri ki; ha az ágak felépítése változik, újra kell mérni.
const COVERED: Array[String] = [
	"/B8PwAPwAP8/AgCAAgCMiwguIiwAAgCAAgAAAIAuAjgqgJoogAAqACAqMCDij/IrsIoKIAAKAAAqIAAKACAugCgAAAAqAAAKAAAKgAAOgLgggCjAIKgAAqgAADAAALgA4gIAoAAAoAKIowADAACAAgCAAwCOAgCAAgAIAAAKAKD/5QO/+v8KIAAKAAAKAAAOADAAwCiAiigAgCgAACgAALgAAAIAsAAqoAAAoAAA8F8M8K//DwiAAgDAXzPAr/6/AgCAAgDAf/nAr/4/ACgAACqAAKgAICoAgACAAgCgAgji//nAv/+/CqCAAqiIAoAAALgAqysACigAACoAAACAAqiACrgAAPiSC/38Ay78Dw==",
	"PwAPwAP4AP//AqjCAgyAAgCAAiA+AgAAAAAKsAAKsAAIACAKADAChKzAACAAACgAACgA4rgA4gIAogAAoAAAoAAAogCJoAAAAACAAgCACwCuAgigAgiAAgAAAgAOgKAqsAgKAAAKAAAKAKAIACjAKigAACgAALgI4AAAoAALoAACgAAAoAAAogAAAgAIogAAoAAAsgAiAACKAgCIAgCIAgAAAKzCqyoAgCoAACAAACgAgAKAAgCoAqCAAgCKAoDoXzXAr/6/AgAoAiiACigAACgAACoAoDsAoAOACqiqAuiIAgCqgyg6AKiACiiAAgCICv//iz/gwv8=",
	"/z8PwALwAP+/CgCICyDuD6yoCgiACgjAD/zgCqyACgCACgCACgiACgAIqrqqIAAIAAAIAAAuALgjIAIqAAArMIIKIAAIAAirAAAKAAAIAAAKAAAOgKgKkAoAgAAAoAAAsAAIoAAAAACAAgCICyCoAgCAAgCAAgAAAAAKACoKAAAIAAAKAKD/xQf/+v8CACjACijAACgAACgAwCiAyAqAoAAgoAAAoAAAoAAC+l888P//DwAAAgCACgjqf/nA//+/AoAAAAAKAAAKAAAKIAAKAAAAACiAwCoAyCoAACgAAACAAoCAAoCAAgCIArDq//nBv/4/gCiACigAACgAICqACiiACgCKCqmwCjDgwv8=",
	"fAAPwAP8AP+/AsDuO6zqC6yqAgAAAgCAAgCAADAAAgwACgAACiAKACIKAAArsAIqAAAKAAAMALgCgKAAADAAoAAAogAAgAAAoAALACAAAgAAAiCiAgwgIAAIAAAKAAArICAAoAICoAAAgAAA4ACIqyCAiAAKIAB//QC//v8KAAAIAAAKAAAAACgAgCAAACAAAACAgACA+18+8K//jwAA+v/88K//rwAjoAAqAACAAgCAAgyAAqjAXz/Ar/6/AgCAACiACCiAACgAACoAgAKACoiIAoCAAoygAgDIf/HAr/4/CigAiuoAiP7Vi//6/ysAAPzXD/zq/ysAAACAAiiACqwAgCgAALj6j/sQAy78Dw==",
	"PAAPwAL4AP//AqyIAgiIAgiAAyAOAACACgCIAgAMAwCOSzjuAqyCCggAwAiAAgCICyDuAoiCCgyACgCACgAAAAAq8AIKAAAKsAIMgDgCACiAACgAACgIgKgAgCgAIAIAoAAAoAAAoAAAgACAAACAAgCACgCIAgCAAwCuAqwAAAAKACAKAAAKgCAKAAAKAAAAACgAgCiAACgAACgAAAAAsAI4oAAioAACoAAAoAAA8F8+8K//LwCAAojAXz/w//+/AgjAXzHAr/6/AgCIAgDoACAKAAAKoAIKAAAKoLAKgCgAACgAgCgAgCoACAgAoAACoAAAqwAq8NcP8Pv/rwAgCgCAA4CqAoCAAgAAAAAKgAIKAAIOIP4KAKAAqAAKoAAAowAOAgAq5Moq7IEL/wM=",
]

# A kész formák; a pályák közösen használják őket.
static var _made := {}
# Egyszerre csak egy pálya nyúlhat hozzájuk.
static var grove := Mutex.new()
static var _look: ShaderMaterial
# A közeli fák mindig nagyjából ugyanazzal az oldalukkal néznek a kamerára; a hátsó ágaik kimaradnak.
static var _facing := false


static func look() -> ShaderMaterial:
	if _look == null:
		_look = ShaderMaterial.new()
		_look.shader = NEEDLES
		_look.set_shader_parameter("sheet", SHEET)
		# Az átlátszó szélű ágak a tömör dolgok után jönnek, így a takarásban lévő részük nem kerül semmibe.
		_look.render_priority = 1
	return _look


## A lomb. A fine a részletesség: 2 = közeli, 1 = távolabbi, 0 = a messzeségben. A which a változat száma.
static func leaves(which: int, dark: Color, light: Color, fine: int) -> SolidMesh:
	var key := [which, dark, light, fine]
	if not _made.has(key):
		var ink := grown(which, dark, light, fine)
		if fine == 2:
			ink.drop(Marshalls.base64_to_raw(COVERED[which % 5]))
		_made[key] = ink
	return _made[key]


## A teljes lomb, a takart lapjaival együtt.
static func grown(which: int, dark: Color, light: Color, fine: int) -> SolidMesh:
	var rng := RandomNumberGenerator.new()
	rng.seed = 90 + which
	var ink := SolidMesh.new()
	var shape: Array = SHAPES[which % 5]
	_facing = fine == 2
	grow(ink, tall(which), dark, light, rng, 0.15 if fine == 2 else 0.1, shape[0] * (1.0 if fine == 2 else 1.16), fine, shape[1], shape[2], shape[3])
	_facing = false
	if fine < 2:
		_plain_trunk(ink, tall(which))
	return ink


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


## Csak a törzs alja, a lapra rajzolt fák alá.
static func foot(which: int) -> SolidMesh:
	if not _made.has(which + 100):
		var rng := RandomNumberGenerator.new()
		rng.seed = 40 + which
		var ink := SolidMesh.new()
		var fat := tall(which) * 0.03
		stem(ink, PackedVector3Array([Vector3(0, -12, 0), Vector3(0, 16, 0), Vector3(0.5, 52, 0)]), PackedFloat32Array([fat * 1.5, fat, fat * 0.92]), 48.0, 16, rng)
		ink.done()
		_made[which + 100] = ink
	return _made[which + 100]


## Törzs gyökérfőkkel, a tövétől a to magasságig vékony, pikkelyes kéreglapokkal.
static func stem(ink: SolidMesh, line: PackedVector3Array, radii: PackedFloat32Array, to: float, plates: int, rng: RandomNumberGenerator) -> void:
	ink.smooth = true
	ink.tube(line, radii, BARK.darkened(0.3), BARK.darkened(0.22), 11)
	for k in 6:
		var a := TAU * k / 6.0 + rng.randf_range(-0.25, 0.25)
		var out := Vector3(cos(a), 0, sin(a))
		var fat := radii[1]
		ink.caps = Vector2i.ZERO
		ink.tube(PackedVector3Array([line[1] + out * fat * 0.45, line[0] + out * fat * 1.25 + Vector3(0, 13, 0), line[0] + out * fat * rng.randf_range(2.1, 2.9) + Vector3(0, 1, 0)]), PackedFloat32Array([fat * 0.4, fat * 0.36, fat * 0.12]), BARK.darkened(0.1), BARK.darkened(0.25), 6)
	ink.caps = Vector2i.ONE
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
		# A vékony törzsek kérge alig egy képpont vastag: a széle csak a körvonalhoz kell.
		ink.outline_only = fat < 20.0
		ink.quad(foot[k], foot[n], ring[n], ring[k], tone.darkened(0.35), tone.darkened(0.35), tone.darkened(0.14), tone.darkened(0.14))
		ink.outline_only = false


static func _plain_trunk(ink: SolidMesh, height: float) -> void:
	ink.cell(PLAIN)
	ink.tube(PackedVector3Array([Vector3(0, -12, 0), Vector3(0, height * 0.3, 0)]), PackedFloat32Array([height * 0.034, height * 0.022]), Color(0.3, 0.25, 0.22), Color(0.24, 0.2, 0.19), 6)
	ink.done()


## A lomb egy adott magasságú fára. A bare a lombtalan alsó rész, a wide a félszélessége a magassághoz képest,
## a sag az alsó ágak lógása, a wild a szabálytalansága, a holes a hiányzó ágak aránya.
static func grow(ink: SolidMesh, height: float, dark: Color, light: Color, rng: RandomNumberGenerator, bare: float, wide: float, fine := 2, sag := 0.15, wild := 0.6, holes := 0.08) -> void:
	ink.sway(0.0, height, height * 0.014)
	# Sötét mag az ágak között, hogy ne lehessen átlátni a lombon.
	ink.cell(PLAIN)
	var line := PackedVector3Array()
	var radii := PackedFloat32Array()
	for step: Vector2 in [Vector2(0.03, 0.08), Vector2(0.09, 0.2), Vector2(0.4, 0.14), Vector2(0.75, 0.055), Vector2(0.99, 0.01)]:
		line.append(Vector3(0, height * lerpf(bare, 0.97, step.x), 0))
		radii.append(height * wide * step.y)
	ink.tube(line, radii, dark.darkened(0.45), dark.darkened(0.3), 7 if fine == 2 else 5)
	var tiers := int(height / [31.0, 27.0, 25.0][fine])
	var spin := rng.randf() * TAU
	# Az egyik oldala kicsit dúsabb, mint az igazi fáké, amelyik a fény felé nő.
	var sunny := rng.randf() * TAU
	for i in tiers:
		var t := float(i) / (tiers - 1)
		var y := height * lerpf(bare, 0.955, pow(t, 0.86))
		# Alul rövidebb, elöregedett ágak, a legszélesebb része kicsit följebb van.
		var reach := height * (wide * pow(1.0 - t, 0.82) * 1.12 * (0.8 + 0.2 * smoothstep(0.0, 0.12, t)) + 0.026)
		var many := roundi(lerpf([6.0, 7.0, 8.0][fine], [4.0, 4.0, 5.0][fine], t))
		var step := height * 0.86 / tiers
		spin += 1.1
		for k in many:
			if rng.randf() < holes * (1.0 - 0.6 * t):
				continue
			var turn := spin + TAU * (k + rng.randf_range(-0.34, 0.34)) / many
			var long := reach * rng.randf_range(1.0 - 0.3 * wild, 1.0 + 0.2 * wild) * (1.0 + 0.1 * cos(turn - sunny))
			var tone := dark.lerp(light, clampf(0.7 + 0.3 * t + rng.randf_range(-0.16, 0.14), 0.0, 1.1))
			var tilt := -sag * (1.0 - smoothstep(0.0, 0.55, t)) + rng.randf_range(-0.13, 0.13) * wild
			_branch(ink, Vector3(0, y + rng.randf_range(-0.42, 0.42) * step * wild, 0), turn, long, t, tilt, tone, dark, fine, true, rng)
		# Az örvök közötti kisebb, árnyékosabb ágak.
		if i < tiers - 1:
			var few := maxi(4, many - (1 if fine == 2 else 3))
			for k in few:
				_branch(ink, Vector3(0, y + step * rng.randf_range(0.3, 0.7), 0), spin + 0.6 + TAU * (k + rng.randf_range(-0.2, 0.2)) / few, reach * rng.randf_range(0.5, 0.82), t, -sag * 0.6 * (1.0 - t), dark.lerp(light, rng.randf_range(0.2, 0.42)), dark.darkened(0.14), mini(fine, 1), false, rng)
	# A csúcs hajtása.
	ink.cell(PLAIN)
	var top := Vector3(0, height * 0.95, 0)
	ink.tube(PackedVector3Array([top, top + Vector3(0, height * 0.03, 0), top + Vector3(0.5, height * 0.075, 0)]), PackedFloat32Array([3.4, 2.6, 0.4]), light.darkened(0.1), light, 5)
	ink.done()
	ink.puff(0, 0.92)
	ink.sway(0, 0, 0)
	ink.cell(Vector2.ZERO)


# Egy ág: ívelt főág, és kétoldalt előreálló oldalágak, hogy szemből nézve is teljes legyen.
static func _branch(ink: SolidMesh, root: Vector3, turn: float, long: float, t: float, tilt: float, tone: Color, dark: Color, fine: int, outer: bool, rng: RandomNumberGenerator) -> void:
	# Alul közel vízszintes ágak, a végük felfelé hajlik; fölfelé egyre meredekebbek.
	var rise := lerpf(0.0, 0.8, smoothstep(0.25, 1.0, t)) + tilt
	var sag := lerpf(0.42, 0.1, t)
	var lift := lerpf(0.34, 0.2, t)
	# Ami a fa túloldalán nő, azt az elülső ágak eltakarják. Szélen kicsit hátrébbról is kell, az adja a körvonalát.
	if _facing and sin(turn) < (-0.5 if outer else 0.0):
		return
	# Messziről a főág íve már nem látszik, ott egy darab is elég.
	var parts: int = [1, 2 if outer else 1, 2 if outer else 1][fine]
	var spine := _spray(ink, root, turn, long, Vector3(rise, sag, lift), parts, lerpf(0.42, 0.34, t), lerpf(0.42, 0.28, t), dark, dark, tone, rng)
	if t < 0.88 and outer:
		for way: float in [-1.0, 1.0]:
			var u := rng.randf_range(0.26, 0.42)
			var from := root + Vector3(cos(turn), 0, sin(turn)) * long * u + Vector3(0, long * (rise * u - sag * u * u + lift * u * u * u), 0)
			_spray(ink, from, turn + way * rng.randf_range(0.6, 0.85), long * rng.randf_range(0.5, 0.62), Vector3(rise - 0.16, sag * 0.4, lift * 0.6), 1, 0.4, 0.4, dark, dark.lerp(tone, 0.4), tone, rng)
	# Tobozok a felső ágak végén.
	if outer and fine == 2 and t > 0.42 and t < 0.86 and rng.randf() < 0.16:
		ink.cell(PLAIN)
		var tip := spine[-2].lerp(spine[-1], 0.33) - Vector3(0, long * 0.08, 0)
		ink.tube(PackedVector3Array([tip, tip - Vector3(0, 4, 0), tip - Vector3(0, 14, 0), tip - Vector3(0, 19, 0)]), PackedFloat32Array([1.0, 3.1, 2.7, 0.8]), CONE.lightened(0.1), CONE.darkened(0.12), 6)


# Egy ágdarab két rajzolt nézetből: fölülről lapos háztetőként, oldalról a gerincén álló lapként.
# A bend: emelkedés, megereszkedés, a végének a felhajlása.
static func _spray(ink: SolidMesh, root: Vector3, turn: float, long: float, bend: Vector3, parts: int, wide: float, roof: float, dark: Color, near: Color, tone: Color, rng: RandomNumberGenerator) -> PackedVector3Array:
	var out := Vector3(cos(turn), 0, sin(turn))
	var half := long * wide
	var side := Vector3(-out.z, 0, out.x) * half
	var pick := 0.5 * (rng.randi() % 2)
	var row := 0.4063 if rng.randf() < 0.5 else 0.6406
	var up := Vector3(0, long * 0.178, 0)
	var down := Vector3(0, long * 0.26, 0)
	var spine := PackedVector3Array()
	for s in parts + 1:
		var u := float(s) / parts
		spine.append(root + out * long * u + Vector3(0, long * (bend.x * u - bend.y * u * u + bend.z * u * u * u), 0))
	for s in parts:
		var u0 := float(s) / parts
		var u1 := float(s + 1) / parts
		var ca := near.lerp(tone, 0.3 + 0.7 * u0)
		var cb := near.lerp(tone, 0.3 + 0.7 * u1)
		ink.flutter(u0 * 1.2, u1 * 1.2)
		for way: float in [-1.0, 1.0]:
			var low := side * way - Vector3(0, half * roof, 0)
			ink.card(spine[s], spine[s + 1], spine[s + 1] + low, spine[s] + low, ca, cb, Vector2(pick + u0 * 0.5, 0.1953), Vector2(pick + u1 * 0.5, 0.1953 + way * 0.1953))
		ink.card(spine[s] + up, spine[s + 1] + up, spine[s + 1] - down, spine[s] - down, dark.lerp(ca, 0.75), dark.lerp(cb, 0.85), Vector2(pick + u0 * 0.5, row), Vector2(pick + u1 * 0.5, row + 0.2187), 0.8)
	ink.flutter(0.0, 0.0)
	return spine
