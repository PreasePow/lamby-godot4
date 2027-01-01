class_name ForestThings
extends RefCounted
## Az erdő tárgyai: sziklatömbök, letörések, kidőlt fák gyökértányérral, tuskók, holt fa, farakás.
## Mind közös hálóba kerül (SolidMesh), és csak annyi lapból áll, amennyi a képen számít.

const ROCK := Color(0.56, 0.56, 0.62)
const MOSS := Color(0.4, 0.53, 0.33)
const EARTH := Color(0.36, 0.28, 0.24)
const LOG := Color(0.47, 0.36, 0.3)
const CUT := Color(0.84, 0.69, 0.5)


## Szögletes sziklatömb mohás tetővel. A top a tetejének a közepe. A slant szerint a teteje ferde és sarkosabb;
## 0 = vízszintes, rá lehet állni.
static func boulder(ink: SolidMesh, rng: RandomNumberGenerator, top: Vector3, size: Vector3, color := ROCK, cap := MOSS, sides := 11, slant := 0.0) -> void:
	var before := ink.stuff
	ink.stuff = SolidMesh.Stuff.CRAG
	var shape := PackedFloat32Array()
	for k in sides:
		shape.append(rng.randf_range(0.8, 1.12))
	var spin := rng.randf() * TAU / sides
	var lean := Vector2.from_angle(rng.randf() * TAU) * slant
	# Lépcsős törések: a derekánál néhol beugrik, a lába szélesebb.
	var grid: Array[PackedVector3Array] = []
	for level: Vector2 in [Vector2(0.0, 0.8 - 0.3 * slant), Vector2(0.12, 0.98), Vector2(0.5, 1.05), Vector2(1.0, 1.2)]:
		var ring := PackedVector3Array()
		for k in sides:
			var a := spin + TAU * (k + rng.randf_range(-0.24, 0.24)) / sides
			var way := Vector2(cos(a), sin(a))
			way /= pow(pow(absf(way.x), 2.8) + pow(absf(way.y), 2.8), 1.0 / 2.8)
			# A járható oldalán a széle a helyén marad, elöl és hátul szabálytalan.
			var wild := lerpf(1.0, shape[k], 1.0 if slant > 0.0 or level.x > 0.2 else smoothstep(0.1, 0.6, absf(sin(a))))
			var rough := rng.randf_range(0.9, 1.08) if level.x > 0.2 else 1.0
			var drop := size.y * level.x * (rng.randf_range(0.6, 1.35) if level.x > 0.05 and level.x < 0.9 else 1.0)
			var tip := size.y * maxf(0.0, 0.5 - lean.dot(way)) * slant * (1.0 - level.x)
			ring.append(top + Vector3(way.x * size.x * 0.5 * level.y * wild * rough, -drop - tip, way.y * size.z * 0.5 * level.y * wild * rough))
		grid.append(ring)
	var middle := top + Vector3(0, 1.5 - slant * size.y * 0.2, 0)
	for k in sides:
		var n := (k + 1) % sides
		var tone := cap.darkened(rng.randf_range(0.0, 0.1))
		ink.tri(middle, grid[0][n], grid[0][k], cap, tone, tone)
	for r in 3:
		for k in sides:
			var n := (k + 1) % sides
			var tone := color.darkened(0.1 * r).lightened(rng.randf_range(0.0, 0.16))
			# A moha a pereméről csipkésen csorog le: csak a felső sarkok zöldek.
			var ca := cap.darkened(0.08) if r == 0 else tone
			var cb := cap.darkened(0.12) if r == 0 and rng.randf() < 0.6 else tone
			ink.tri(grid[r][k], grid[r][n], grid[r + 1][n], ca, ca, tone.darkened(0.1))
			ink.tri(grid[r][k], grid[r + 1][n], grid[r + 1][k], ca, tone.darkened(0.1), cb.darkened(0.1))
	ink.done()
	ink.stuff = before


## Sziklás letörés a járható vonal egy lépcsőjénél. A side az alacsonyabb oldal iránya (1 = jobbra).
## Lamby síkjában alig áll ki a peremből, előtte és mögötte viszont tömbökben omlik le.
static func crag(ink: SolidMesh, rng: RandomNumberGenerator, x: float, high: float, low: float, side: float) -> void:
	var tall := high - low
	var z := 92.0
	while z > -330.0:
		var deep := rng.randf_range(48.0, 78.0) * (1.0 if z > -130.0 else 1.4)
		var middle := z - deep * 0.5
		var away := smoothstep(26.0, 80.0, absf(middle))
		var wide := rng.randf_range(44.0, 62.0)
		# Elöl nem áll ki, hogy ne takarja el a tövében állót.
		var out := lerpf(5.0, rng.randf_range(9.0, 30.0), away) if middle < 0.0 else 4.0
		var top := high - 1.5 + (rng.randf_range(-13.0, 9.0) if away > 0.3 else -1.0)
		var tone := ROCK.lerp(EARTH, rng.randf_range(0.0, 0.16)).lightened(rng.randf_range(0.0, 0.07))
		boulder(ink, rng, Vector3(x + side * (out - wide * 0.5), top, middle), Vector3(wide, top - low + 16.0, deep * 1.16), tone, MOSS.lerp(Color(0.53, 0.63, 0.38), rng.randf_range(0.2, 0.7)), 9)
		# Alacsonyabb tömb előtte, a lábánál, és leomlott kövek; a járható sávot szabadon hagyják.
		if middle < -44.0:
			if rng.randf() < 0.75:
				var step := rng.randf_range(0.34, 0.6) * tall
				var broad := rng.randf_range(32.0, 48.0)
				boulder(ink, rng, Vector3(x + side * (out + broad * 0.3), low + step, middle + rng.randf_range(-6, 6)), Vector3(broad, step + 14.0, deep * 0.9), tone.darkened(0.04), MOSS, 8)
			if rng.randf() < 0.7:
				var s := rng.randf_range(13.0, 27.0)
				ink.rock(Vector3(x + side * (out + rng.randf_range(34.0, 66.0)), low - 5.0, middle + rng.randf_range(-12, 12)), Vector3(s * 1.3, s * 0.85, s), tone.lightened(0.05), rng, 7, 3)
		z -= deep


## Kidőlt fatörzs a földön vagy két kövön: mohás, letört ágcsonkokkal, a végein látszik a fa bele.
static func trunk(ink: SolidMesh, rng: RandomNumberGenerator, from: Vector3, to: Vector3, fat: float, moss := 7, cut := true) -> void:
	var along := (to - from).normalized()
	ink.smooth = true
	ink.tube(PackedVector3Array([from, from.lerp(to, 0.35) + Vector3(0, fat * 0.06, 0), to]), PackedFloat32Array([fat * 1.05, fat, fat * 0.84]), LOG, LOG.lightened(0.08), 10)
	if cut:
		for end: Array in [[from, -along, fat * 0.88], [to, along, fat * 0.7]]:
			ink.tube(PackedVector3Array([end[0], end[0] + end[1] * 1.8]), PackedFloat32Array([end[2], end[2] * 0.97]), CUT, CUT, 10)
	ink.smooth = false
	for k in moss:
		var at := from.lerp(to, rng.randf_range(0.05, 0.95))
		ink.rock(at + Vector3(0, fat * 0.72, rng.randf_range(-0.4, 0.4) * fat), Vector3(rng.randf_range(20, 32), fat * 0.38, fat * 1.05), MOSS.lerp(Color(0.53, 0.63, 0.38), rng.randf()), rng, 7, 2)
	for k in 3:
		var at := from.lerp(to, 0.2 + 0.3 * k + rng.randf_range(-0.08, 0.08))
		var out := Vector3(rng.randf_range(-0.3, 0.6), rng.randf_range(0.3, 1.0), -1.0 if k == 1 else rng.randf_range(-0.6, -0.1)).normalized()
		ink.tube(PackedVector3Array([at + out * fat * 0.5, at + out * (fat + rng.randf_range(9, 22))]), PackedFloat32Array([fat * 0.24, fat * 0.12]), LOG.darkened(0.12), CUT.darkened(0.15), 5)
	# Két lépcsőben nőtt taplógomba az elülső oldalán.
	for k in 2:
		var at := from.lerp(to, 0.62 + 0.07 * k) + Vector3(0, fat * (0.28 - 0.5 * k), fat * (0.86 - 0.08 * k))
		shelf(ink, at, fat * (0.5 - 0.12 * k))


## Taplógomba: félkör alakú polc, a néző felé áll ki a fából.
static func shelf(ink: SolidMesh, at: Vector3, wide: float) -> void:
	var tone := Color(0.72, 0.5, 0.33)
	var rim := PackedVector3Array()
	for k in 6:
		var a := PI * k / 5.0
		rim.append(at + Vector3(cos(a) * wide, 0, sin(a) * wide * 0.8))
	var under := at - Vector3(0, wide * 0.42, 0)
	for k in 5:
		ink.tri(at + Vector3(0, wide * 0.3, 0), rim[k + 1], rim[k], tone.darkened(0.25), tone, tone)
		ink.tri(under, rim[k], rim[k + 1], tone.darkened(0.2), CUT, CUT)
	ink.done()


## Viharban kidőlt fenyő: a gyökere kifordult a földből, és felállított tányérként áll a törzs végén.
## A foot a tányér alja, a tip a törzs vége; a tányér a törzzsel ellentétes oldalra néz.
static func uprooted(ink: SolidMesh, rng: RandomNumberGenerator, foot: Vector3, tip: Vector3, wide: float) -> void:
	var fat := wide * 0.3
	var middle := foot + Vector3(0, wide * 0.62, 0)
	trunk(ink, rng, middle + (tip - middle).normalized() * 6.0, tip, fat, 9, false)
	ink.tube(PackedVector3Array([tip, tip + (tip - middle).normalized() * 1.5]), PackedFloat32Array([fat * 0.72, fat * 0.7]), CUT.darkened(0.1), CUT, 9)
	var out := (middle - tip) * Vector3(1, 0.2, 1)
	out = out.normalized()
	var side := Vector3.UP.cross(out).normalized()
	ink.place = Transform3D(Basis(side, out.cross(side), out), middle)
	const PARTS := 13
	var rim := PackedVector3Array()
	var inner := PackedVector3Array()
	for k in PARTS:
		var a := TAU * k / PARTS
		var r := wide * rng.randf_range(0.74, 1.04)
		rim.append(Vector3(cos(a) * r, sin(a) * r, rng.randf_range(-6, 4)))
		inner.append(Vector3(cos(a) * r * 0.52, sin(a) * r * 0.52, wide * rng.randf_range(0.1, 0.24)))
	for k in PARTS:
		var n := (k + 1) % PARTS
		var tone := EARTH.lightened(rng.randf_range(0.0, 0.14))
		ink.tri(Vector3(0, 0, wide * 0.24), inner[k], inner[n], tone, tone, tone)
		ink.quad(rim[k], rim[n], inner[n], inner[k], tone.darkened(0.2), tone.darkened(0.2), tone, tone)
		var back := EARTH.darkened(0.25)
		ink.tri(Vector3(0, 0, -wide * 0.36), rim[n], rim[k], back, MOSS.darkened(0.2), MOSS.darkened(0.2))
	# Gyökerek: a közepéből kifelé kígyóznak, és túllógnak a föld peremén.
	for k in 13:
		var a := TAU * k / 13.0 + rng.randf_range(-0.34, 0.34)
		var way := Vector3(cos(a), sin(a), 0)
		var bend := Vector3(-way.y, way.x, 0) * rng.randf_range(-0.42, 0.42) * wide
		var long := wide * rng.randf_range(0.7, 1.4)
		var thick := wide * rng.randf_range(0.055, 0.1)
		ink.tube(PackedVector3Array([way * wide * 0.1 + Vector3(0, 0, wide * 0.24), way * long * 0.45 + bend * 0.6 + Vector3(0, 0, wide * 0.25), way * long * 0.78 + bend + Vector3(0, 0, wide * 0.1), way * long + bend * 0.5 + Vector3(0, -wide * 0.08, rng.randf_range(-0.1, 0.12) * wide)]),
			PackedFloat32Array([thick * 1.2, thick, thick * 0.6, thick * 0.16]), LOG.darkened(0.08), LOG.lightened(0.1), 5)
	# Kövek, amiket a gyökerek magukkal emeltek.
	for k in 4:
		var a := rng.randf() * TAU
		ink.rock(Vector3(cos(a), sin(a), 0) * wide * rng.randf_range(0.3, 0.65) + Vector3(0, -5, wide * 0.12), Vector3(1, 0.9, 0.9) * rng.randf_range(11, 20), ROCK.lerp(EARTH, 0.25), rng, 7, 3)
	ink.place = Transform3D.IDENTITY
	# A felszakadt gödör pereme.
	for k in 5:
		var at := foot + out * rng.randf_range(4, 26) + side * (k - 2) * wide * 0.42
		ink.rock(at - Vector3(0, 5, 0), Vector3(rng.randf_range(30, 46), rng.randf_range(10, 17), 24), EARTH.lightened(rng.randf_range(0.0, 0.12)), rng, 7, 2)


## Tuskó gyökérfőkkel. A sawn = fűrészelt, különben szálkásan letört.
static func stump(ink: SolidMesh, rng: RandomNumberGenerator, foot: Vector3, fat: float, tall: float, sawn := true) -> void:
	SpruceTree.stem(ink, PackedVector3Array([foot - Vector3(0, 8, 0), foot + Vector3(0, tall * 0.3, 0), foot + Vector3(0, tall, 0)]), PackedFloat32Array([fat * 1.4, fat, fat * 0.9]), foot.y + tall - 6.0, 9, rng)
	var top := foot + Vector3(0, tall, 0)
	if sawn:
		ink.tube(PackedVector3Array([top - Vector3(0, 1, 0), top + Vector3(0, 1.6, 0)]), PackedFloat32Array([fat * 0.93, fat * 0.88]), CUT.darkened(0.12), CUT, 11)
		ink.tube(PackedVector3Array([top + Vector3(0, 1, 0), top + Vector3(0, 2.2, 0)]), PackedFloat32Array([fat * 0.55, fat * 0.5]), CUT.darkened(0.1), CUT.darkened(0.06), 9)
	else:
		for k in 7:
			var a := TAU * k / 7.0
			var at := top + Vector3(cos(a), 0, sin(a)) * fat * 0.62
			ink.tube(PackedVector3Array([at - Vector3(0, 8, 0), at + Vector3(cos(a) * 2, fat * rng.randf_range(0.5, 1.7), 0)]), PackedFloat32Array([fat * 0.34, 0.6]), LOG.darkened(0.1), CUT.darkened(0.12), 5)
	ink.rock(foot + Vector3(-fat * 0.8, -3, fat * 0.8), Vector3(fat * 1.3, fat * 0.6, fat * 0.8), MOSS, rng, 7, 2)


## Kiszáradt, derékba tört fenyő: csupasz törzs ágcsonkokkal.
static func snag(ink: SolidMesh, rng: RandomNumberGenerator, foot: Vector3, fat: float, tall: float) -> void:
	stump(ink, rng, foot, fat, tall * 0.14, false)
	ink.smooth = true
	var lean := Vector3(tall * 0.05, 0, 0)
	ink.tube(PackedVector3Array([foot + Vector3(0, tall * 0.08, 0), foot + Vector3(0, tall * 0.5, 0) + lean * 0.4, foot + Vector3(0, tall, 0) + lean]), PackedFloat32Array([fat * 0.94, fat * 0.72, fat * 0.4]), LOG.lerp(ROCK, 0.3), LOG.lerp(ROCK, 0.5).lightened(0.12), 9)
	ink.smooth = false
	for k in 4:
		var a := TAU * k / 4.0
		var at := foot + Vector3(0, tall - 4.0, 0) + lean + Vector3(cos(a), 0, sin(a)) * fat * 0.2
		ink.tube(PackedVector3Array([at, at + Vector3(cos(a) * 3, fat * rng.randf_range(0.7, 2.2), 0)]), PackedFloat32Array([fat * 0.22, 0.5]), LOG, CUT, 5)
	for k in 11:
		var t := 0.3 + 0.06 * k
		var a := k * 2.4
		var out := Vector3(cos(a), rng.randf_range(-0.25, 0.2), sin(a) * 0.7)
		var at := foot + Vector3(0, tall * t, 0) + lean * t
		var long := fat * rng.randf_range(1.6, 4.4) * (1.2 - t * 0.6)
		ink.tube(PackedVector3Array([at, at + out * long * 0.6, at + out * long + Vector3(0, -long * 0.12, 0)]), PackedFloat32Array([fat * 0.17, fat * 0.1, 0.7]), LOG.lerp(ROCK, 0.25), LOG.lerp(ROCK, 0.5), 4)


## Farakás: egymásra rakott, hosszúra vágott rönkök, a bütüjükkel a néző felé.
static func woodpile(ink: SolidMesh, rng: RandomNumberGenerator, foot: Vector3, rows: int) -> void:
	for row in rows:
		for k in rows + 1 - row:
			var fat := rng.randf_range(12.0, 14.0)
			var at := foot + Vector3((k - (rows - row) * 0.5) * 28.0, 12.0 + row * 23.5, rng.randf_range(-5, 5))
			ink.smooth = true
			ink.tube(PackedVector3Array([at - Vector3(0, 0, 62), at]), PackedFloat32Array([fat, fat]), LOG.darkened(rng.randf_range(0.0, 0.12)), LOG, 9)
			ink.smooth = false
			ink.tube(PackedVector3Array([at, at + Vector3(0, 0, 1.4)]), PackedFloat32Array([fat * 0.88, fat * 0.86]), CUT.darkened(rng.randf_range(0.0, 0.1)), CUT, 9)
			ink.tube(PackedVector3Array([at + Vector3(1, 0, 1), at + Vector3(1, 0, 2.2)]), PackedFloat32Array([fat * 0.42, fat * 0.38]), CUT.darkened(0.16), CUT.darkened(0.12), 7)
	# Két-két cövek tartja a szélét.
	for side: float in [-1.0, 1.0]:
		var x := foot.x + side * (rows * 14.0 + 19.0)
		ink.tube(PackedVector3Array([Vector3(x, foot.y - 8, foot.z - 14), Vector3(x + side * 3, foot.y + 46, foot.z - 14)]), PackedFloat32Array([3.6, 3.0]), LOG.darkened(0.15), LOG.lightened(0.1), 6)
