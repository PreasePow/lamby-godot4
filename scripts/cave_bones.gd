class_name CaveBones
extends RefCounted
## A barlang csontjai: halak csontváza (mind más fajta és méret), emberi csontok, csigakövek. (Az ősi hüllő domborművét a tools/szornyek/osleny.py készíti.)
## Minden forma az ink pillanatnyi helyére (place) kerül; a tone(szín, hely) a barlang fényét adja rá.

const BONE := Color(0.9, 0.86, 0.72)
const OLD := Color(0.7, 0.62, 0.5)
const HOLE := Color(0.05, 0.05, 0.07)

var ink: SolidMesh
var rng: RandomNumberGenerator
var tone: Callable


func _init(where: SolidMesh, dice: RandomNumberGenerator, light: Callable) -> void:
	ink = where
	rng = dice
	tone = light


func _shade(color: Color, at: Vector3) -> Color:
	return tone.call(color, ink.place * at)


func _rod(points: Array, radii: Array, color := BONE, sides := 6) -> void:
	# A vékony csontoknak kevesebb oldal is elég: ennyi képpont vastagon már nem látszik a különbség.
	var fat: float = (radii.max() as float) * ink.place.basis.x.length()
	sides = mini(sides, 3 if fat < 1.3 else 4 if fat < 2.2 else 5 if fat < 3.6 else 6 if fat < 5.0 else 99)
	ink.tube(PackedVector3Array(points), PackedFloat32Array(radii), _shade(color.darkened(0.12), points[0]), _shade(color, points[-1]), sides)


func _ball(at: Vector3, size: Vector3, color := BONE, sides := 9) -> void:
	var wide := maxf(size.x, maxf(size.y, size.z)) * ink.place.basis.x.length()
	var rows := 3 if wide < 6.0 else 4 if wide < 11.0 else 6
	ink.ball(at, size, _shade(color, at), mini(sides, 5 if wide < 6.0 else 7 if wide < 11.0 else 99), rows)


# Hosszú csont két bütyökkel.
func _long(a: Vector3, b: Vector3, fat: float, color := BONE) -> void:
	_rod([a, a.lerp(b, 0.12), a.lerp(b, 0.5), a.lerp(b, 0.88), b], [fat * 1.5, fat, fat * 0.8, fat, fat * 1.45], color, 7)
	var side := (b - a).normalized().cross(Vector3.BACK).normalized() * fat * 0.8
	for end: Vector3 in [a, b]:
		_ball(end + side, Vector3.ONE * fat * 2.4, color, 7)
		_ball(end - side, Vector3.ONE * fat * 2.2, color, 7)


# Hol fut a gerinc t-nél (0 = farok, 1 = fej).
func _along(line: Array, t: float) -> Vector3:
	var s := clampf(t, 0.0, 1.0) * (line.size() - 1)
	var i := mini(int(s), line.size() - 2)
	return (line[i] as Vector3).lerp(line[i + 1], s - i)


## Halcsontváz. kind: 0 = karcsú, 1 = magas hátú, 2 = angolna, 3 = nagyfejű ragadozó, 4 = lapos fejű harcsa, 5 = törött.
func fish(at: Vector3, size: float, kind: int, turn: Basis) -> void:
	ink.place = Transform3D(turn.scaled(Vector3.ONE * size), at)
	var color := BONE.lerp(OLD, rng.randf()).lerp(Color(0.72, 0.78, 0.6), rng.randf() * 0.35)
	var long: float = [62.0, 50.0, 118.0, 70.0, 80.0, 40.0][kind]
	var tall: float = [9.0, 24.0, 5.0, 15.0, 10.0, 13.0][kind]
	var ribs: int = [13, 11, 26, 10, 14, 6][kind]
	var curl: float = rng.randf_range(-7, 7) * (3.4 if kind == 2 else 1.0)
	var line: Array = []
	for i in 9:
		var t := i / 8.0
		line.append(Vector3(-long * (1.0 - t), sin(t * PI) * curl + (sin(t * 11.0) * 7.0 if kind == 2 else 0.0), sin(t * 5.0) * 2.0))
	var fat: Array = []
	for i in 9:
		fat.append(lerpf(0.7, 1.9, i / 8.0))
	_rod(line, fat, color)
	for i in ribs:
		var t := (i + 1.0) / (ribs + 1.0)
		var p := _along(line, t)
		_ball(p, Vector3(2.6, 3.6, 3.4) * lerpf(0.6, 1.1, t), color, 6)
		# Néhány borda már hiányzik.
		if rng.randf() < 0.14:
			continue
		var reach := tall * pow(sin(PI * clampf(t * 0.86 + 0.14, 0.0, 1.0)), 0.8) * rng.randf_range(0.82, 1.12)
		var lean := rng.randf_range(3.0, 6.5)
		_rod([p, p + Vector3(-lean * 0.4, reach * 0.6, 1.5), p + Vector3(-lean, reach, 0)], [0.9, 0.7, 0.25], color, 5)
		if t > 0.32:
			for side: float in [-1.0, 1.0]:
				_rod([p, p + Vector3(-lean * 0.3, -reach * 0.55, side * reach * 0.42), p + Vector3(-lean, -reach, side * reach * 0.2)], [1.0, 0.8, 0.25], color, 5)
		else:
			_rod([p, p + Vector3(-lean, -reach, 0)], [0.8, 0.25], color, 5)
	# Farokuszony: villás, legyező vagy hegyes.
	if kind != 5:
		var rays: int = [6, 7, 3, 8, 7, 0][kind]
		for i in rays:
			var a := lerpf(-1.0, 1.0, i / maxf(1.0, rays - 1.0))
			var reach := lerpf(9, 17, absf(a)) if kind in [0, 3] else lerpf(15, 10, absf(a))
			_rod([line[0], line[0] + Vector3(-reach, a * reach * 0.85, 0) * (tall / 14.0 + 0.45)], [0.8, 0.2], color, 5)
	var head: Vector3 = line[8]
	match kind:
		0:
			_skull(head, 19.0, 12.0, 0.3, 5, color)
		1:
			_skull(head, 15.0, 21.0, 0.16, 0, color)
			for i in 7:
				# Hátúszó sugarai.
				var p := _along(line, 0.3 + i * 0.09)
				_rod([p + Vector3(-2, tall * 0.9, 0), p + Vector3(-9, tall * 0.9 + 15.0 - absf(i - 4.0) * 2.0, 0)], [0.8, 0.2], color, 5)
		2:
			_skull(head, 17.0, 8.0, 0.34, 6, color)
		3:
			_skull(head, 38.0, 26.0, 0.5, 9, color)
		4:
			_skull(head, 27.0, 11.0, 0.24, 0, color)
			for side: float in [-1.0, 1.0]:
				_rod([head + Vector3(20, -2, side * 5), head + Vector3(33, -8, side * 12), head + Vector3(38, -10, side * 24)], [0.8, 0.6, 0.2], color, 5)
		5:
			if rng.randf() < 0.5:
				_skull(head + Vector3(rng.randf_range(9, 16), -3, 6), 20.0, 14.0, 0.45, 5, color)
	ink.place = Transform3D.IDENTITY


# Halkoponya: homlok, szemüreg, kopoltyúfedő, nyitott állkapocs; teeth: ennyi foga van.
func _skull(at: Vector3, long: float, high: float, gape: float, teeth: int, color: Color) -> void:
	_ball(at + Vector3(long * 0.3, high * 0.1, 0), Vector3(long * 0.85, high, high * 0.62), color, 11)
	var snout := at + Vector3(long, -high * 0.02, 0)
	_rod([at + Vector3(long * 0.35, high * 0.16, 0), at + Vector3(long * 0.75, high * 0.12, 0), snout], [high * 0.3, high * 0.2, high * 0.07], color, 8)
	var hinge := at + Vector3(long * 0.22, -high * 0.34, 0)
	var chin := hinge + Vector3(cos(gape), -sin(gape), 0) * long * 0.78
	for side: float in [-1.0, 1.0]:
		_rod([hinge + Vector3(0, 0, side * high * 0.24), chin + Vector3(0, 0, side * high * 0.06)], [high * 0.09, high * 0.05], color, 6)
		_ball(at + Vector3(long * 0.44, high * 0.16, side * high * 0.26), Vector3(high * 0.36, high * 0.36, high * 0.2), HOLE, 9)
		_rod([at + Vector3(long * 0.08, high * 0.36, side * high * 0.3), at + Vector3(-long * 0.06, 0, side * high * 0.36), at + Vector3(long * 0.12, -high * 0.4, side * high * 0.28)], [high * 0.05, high * 0.09, high * 0.05], color, 6)
	for i in teeth:
		var t := (i + 1.0) / (teeth + 0.5)
		var up := (at + Vector3(long * 0.4, -high * 0.06, 0)).lerp(snout, t)
		var low := hinge.lerp(chin, 0.25 + 0.75 * t)
		var tall := high * rng.randf_range(0.14, 0.26)
		_rod([up, up - Vector3(0, tall, 0)], [tall * 0.2, 0.1], color.lightened(0.2), 4)
		_rod([low, low + Vector3(sin(gape), cos(gape), 0) * tall], [tall * 0.2, 0.1], color.lightened(0.2), 4)


## Emberi koponya, az at a közepe; a néző és jobbra felé néz.
func human_skull(at: Vector3, turn: Basis, size := 1.0, jaw := true) -> void:
	ink.place = Transform3D(turn.scaled(Vector3.ONE * size), at)
	var color := BONE.lerp(OLD, rng.randf() * 0.7)
	# Hosszúkás agykoponya, alatta keskenyebb arc; a homlok és a járom csontja keretezi a szemüregeket.
	_ball(Vector3(0, 4.2, -2.5), Vector3(16.5, 15.5, 20), color, 12)
	_ball(Vector3(0, -2.2, 4.6), Vector3(12.6, 12.5, 11.5), color, 11)
	for side: float in [-1.0, 1.0]:
		_ball(Vector3(side * 3.5, 0.9, 8.9), Vector3(5.2, 5.4, 4.4), HOLE, 11)
		_rod([Vector3(side * 0.6, 3.1, 10.2), Vector3(side * 3.6, 4.5, 9.8), Vector3(side * 6.7, 2.4, 7.0)], [0.9, 1.2, 1.0], color, 6)
		_rod([Vector3(side * 7.4, 0.2, 2.5), Vector3(side * 6.6, -2.4, 7.2), Vector3(side * 3.6, -3.6, 9.4)], [0.9, 1.3, 0.9], color, 6)
	_ball(Vector3(0, -2.9, 10.0), Vector3(2.4, 3.6, 2.2), HOLE, 7)
	# A fogsor egyetlen világos ív: a külön fogakat a körvonal fekete kusza foltba mosná.
	_rod([Vector3(-4.2, -6.6, 6.8), Vector3(-2.2, -7.2, 9.3), Vector3(2.2, -7.2, 9.3), Vector3(4.2, -6.6, 6.8)], [1.2, 1.5, 1.5, 1.2], color.lightened(0.15), 6)
	if jaw:
		_rod([Vector3(-6.4, -3.5, 0), Vector3(-5.6, -9.8, 3.6), Vector3(-2.4, -11.6, 8.4), Vector3(2.4, -11.6, 8.4), Vector3(5.6, -9.8, 3.6), Vector3(6.4, -3.5, 0)], [1.1, 1.5, 1.7, 1.7, 1.5, 1.1], color, 7)
	ink.place = Transform3D.IDENTITY


## Félig betemetett emberi csontváz: hátával a falnak ülve vagy szétszóródva.
func human(at: Vector3, turn: Basis, sits: bool) -> void:
	var color := BONE.lerp(OLD, 0.3 + rng.randf() * 0.5)
	if not sits:
		human_skull(at + turn * Vector3(-26, 8, 6), turn * Basis(Vector3.UP, 0.7) * Basis(Vector3.BACK, 0.4), 1.0, rng.randf() < 0.5)
		ink.place = Transform3D(turn, at)
		for i in 5:
			var a := rng.randf_range(-0.5, 0.5)
			var p := Vector3(rng.randf_range(-12, 46), 3 + rng.randf_range(0, 5), rng.randf_range(-12, 16))
			var reach := rng.randf_range(12, 21)
			_long(p - Vector3(cos(a), sin(a) * 0.4, sin(a)) * reach, p + Vector3(cos(a), sin(a) * 0.4, sin(a)) * reach, rng.randf_range(1.5, 2.3), color)
		_cage(Vector3(24, 8, -8), Basis(Vector3.BACK, 1.3), 5, color)
		ink.place = Transform3D.IDENTITY
		return
	# A feje kicsit félrebillen, de az arca látszik.
	human_skull(at + turn * Vector3(4, 62, 4), turn * Basis(Vector3.UP, 0.75) * Basis(Vector3.BACK, -0.16) * Basis(Vector3.RIGHT, -0.05))
	ink.place = Transform3D(turn, at)
	_rod([Vector3(-4, 4, -2), Vector3(-7, 22, -5), Vector3(-3, 40, -3), Vector3(2, 52, 3)], [2.6, 2.3, 2.1, 1.8], color, 7)
	for i in 10:
		_ball(Vector3(-5.4 + 2.0 * cos(i * 0.6), 6 + i * 4.8, -3), Vector3(5.4, 3.2, 5.4), color, 7)
	_cage(Vector3(-4, 36, 0), Basis.IDENTITY, 7, color)
	for side: float in [-1.0, 1.0]:
		_rod([Vector3(-3, 7, side * 2), Vector3(-8, 12, side * 8), Vector3(-1, 5, side * 11), Vector3(3, 2, side * 5)], [2.0, 2.6, 2.4, 1.6], color, 7)
		var knee := Vector3(28, 20 + side * 5, side * 13)
		_long(Vector3(0, 4, side * 9), knee, 2.2, color)
		_long(knee, Vector3(45, 1, side * 12), 1.8, color)
		for k in 4:
			_rod([Vector3(46, 1, side * 12 - 2 + k * 1.4), Vector3(55 - absf(k - 1.0), 1.4, side * 13 - 4 + k * 2.6)], [1.0, 0.7], color, 5)
		var elbow := Vector3(6 + side * 5, 24, side * 21)
		_rod([Vector3(0, 49, side * 3), Vector3(-1, 49, side * 14)], [1.1, 1.4], color, 6)
		_long(Vector3(-1, 47, side * 15), elbow, 1.7, color)
		_long(elbow, Vector3(21, 9, side * 18), 1.4, color)
		for k in 4:
			_rod([Vector3(22, 8, side * 18 - 2 + k * 1.3), Vector3(28, 6.4, side * 18 - 4 + k * 2.4), Vector3(32, 3, side * 18 - 5 + k * 3.0)], [0.8, 0.7, 0.4], color, 5)
	ink.place = Transform3D.IDENTITY


func _cage(at: Vector3, turn: Basis, ribs: int, color: Color) -> void:
	for i in ribs:
		var y := (i - ribs * 0.5) * 3.6
		var wide := 10.5 - absf(i - ribs * 0.45) * 0.9
		for side: float in [-1.0, 1.0]:
			_rod([at + turn * Vector3(-2, y + 2, 0), at + turn * Vector3(1, y + 1.5, side * wide), at + turn * Vector3(9, y - 1.5, side * wide * 0.8), at + turn * Vector3(12, y - 2.5, side * 2)], [0.9, 1.2, 1.0, 0.6], color, 5)
	_rod([at + turn * Vector3(12.5, ribs * 1.3, 0), at + turn * Vector3(12.5, -ribs * 1.4, 0)], [1.5, 0.9], color, 6)


## Csigakő (ammonitesz) a falban.
func ammonite(at: Vector3, size: float) -> void:
	var line: Array = []
	var fat: Array = []
	var spin := rng.randf() * TAU
	for i in 34:
		var a := i * 0.52
		var out := size * exp(a * 0.135) * 0.1
		line.append(at + Vector3(cos(a + spin) * out, sin(a + spin) * out, -out * 0.1))
		fat.append(out * (0.38 + 0.05 * (i % 2)))
	_rod(line, fat, OLD.lerp(Color(0.5, 0.56, 0.6), rng.randf()), 7)
