class_name SabreGuard
extends RefCounted
## A szablya szilárd tárgyként viselkedik: a penge kikerüli a figura testét,
## a puha füleket pedig eltolja az útjából. Csak számol, a mozgatást a PlayerRig3D végzi.

# A markolat vége és kupakja, a keresztvas két vége és a penge pontjai a szablya saját terében.
const HILT: Array[Vector3] = [Vector3(0, 0, -8), Vector3(0, -2.2, -6.8), Vector3(0, 5.5, 4.2), Vector3(0, -5.5, 4.2)]
const STEPS := 7
const PASSES := 20
# A fül közepe négy ponton, és a szakaszok fél szélessége, a fül saját terében (a tools/bake_lamby.gd szerint).
const EAR: Array[Vector3] = [Vector3(2.4, 1.0, 0), Vector3(4.6, 0.3, 0), Vector3(8.0, -1.5, 0), Vector3(12.4, -4.4, 0)]
const EAR_THICK: Array[float] = [4.7, 5.3, 4.6]
# A töve kevésbé mozdul, mint a hegye.
const EAR_BEND: Array[float] = [0.4, 0.9, 1.0]
const EAR_BASE := Vector3(7.8, 0, -3.2)
const EAR_PIVOT := Vector3(8.3, 1.5, -3.2)
const EAR_SWEEP := 0.28
# A fül lapos: erre a tengelyre ennyiszer vékonyabb.
const EAR_FLAT := 1.7
const HEAD_SCALE := 1.36

var _from := PackedVector3Array()
var _to := PackedVector3Array()
var _radius := PackedFloat32Array()


func clear() -> void:
	_from.clear()
	_to.clear()
	_radius.clear()


# Lekerekített rúd, amin a szablya nem mehet át.
func add(from: Vector3, to: Vector3, radius: float) -> void:
	_from.append(from)
	_to.append(to)
	_radius.append(radius)


# A markolat körül elfordítja, a markolatnál kicsit el is tolja a szablyát, amíg semmibe nem ér bele.
# away = merre térjen ki, low = ennél lejjebb nem mehet, wall = a fal síkja (normál, távolság),
# thick = ennyivel vastagabb a pengénél (a hüvely).
func settle(held: Transform3D, blade: float, away: Vector3, low: float, wall: Plane, thick := 0.0) -> Transform3D:
	var points := HILT.duplicate()
	var width := PackedFloat32Array([1.6, 1.8, 1.0, 1.0])
	for i in range(1, STEPS + 1):
		width.append(0.9)
		var f := i / float(STEPS)
		points.append(Vector3(0, 10.0 * f * f, 4.0 + 44.0 * f) * Vector3(1, blade, blade))
	for step in PASSES:
		var turn := Vector3.ZERO
		var shift := Vector3.ZERO
		var hits := 0
		for k in points.size():
			var at: Vector3 = held * points[k]
			var arm := at - held.origin
			var push := Vector3.ZERO
			for i in _from.size():
				var out := at - Geometry3D.get_closest_point_to_segment(at, _from[i], _to[i])
				var deep := _radius[i] + thick + width[k] - out.length()
				if deep <= 0.0:
					continue
				var normal := out.normalized()
				if normal.dot(away) < 0.4:
					normal = (normal + away * (0.7 - normal.dot(away))).normalized()
				push += normal * (deep + 0.2)
			if at.y < low:
				push.y += low - at.y
			var over := -wall.distance_to(at)
			if over > 0.0:
				push += wall.normal * over
			if push == Vector3.ZERO:
				continue
			hits += 1
			if arm.length() < 9.0:
				shift += push * 0.6
			else:
				turn += arm.cross(push) / arm.length_squared()
				# Ha elölről és hátulról is nyomja valami, a fordulás kevés: a keze is kijjebb megy.
				shift += push * 0.2
		if hits == 0:
			break
		held.origin += shift / hits
		turn = (turn / hits * 1.8).limit_length(0.5)
		if turn.length() > 0.0001:
			held.basis = (Basis(turn.normalized(), turn.length()) * held.basis).orthonormalized()
	return held


# A fül új szöge (emelkedés, hátrahajlás): a legkisebb elmozdulás, amivel semmi nem megy át rajta.
# rods = kezdőpont, végpont, sugár hármasok a modell terében; before = az előző eltolás iránya.
static func clear_ear(head: Transform3D, side: float, angle: Vector2, before: Vector2, rods: Array) -> Vector2:
	var local := _ear_rods(head, side, rods)
	if _ear_depth(local, angle) <= 0.0:
		return angle
	var best := angle
	var least := INF
	var start := before.angle() if before.length() > 0.02 else PI * 0.5
	# Amíg el van tolva, csak arrafelé térhet ki tovább, nem vált át a másik oldalra.
	var ways := 5 if before.length() > 0.02 else 8
	for ring in range(1, 14):
		var size := ring * 0.12
		for i in ways:
			# Előbb arra keres, amerre legutóbb is kitért, így nem ugrál.
			var way := Vector2.from_angle(start + (PI / 4.0) * ((i + 1) / 2) * (1.0 if i % 2 == 0 else -1.0))
			var tried := (angle + way * size).clamp(Vector2(-1.1, -1.2), Vector2(1.25, 1.2))
			var deep := _ear_depth(local, tried)
			if deep <= 0.0:
				# Felezéssel pontosít, hogy a fül ne lépcsőzve mozogjon.
				var near := size - 0.12
				var far := size
				for half in 4:
					var middle := (near + far) * 0.5
					if _ear_depth(local, (angle + way * middle).clamp(Vector2(-1.1, -1.2), Vector2(1.25, 1.2))) <= 0.0:
						far = middle
					else:
						near = middle
				return (angle + way * far).clamp(Vector2(-1.1, -1.2), Vector2(1.25, 1.2))
			if deep < least:
				least = deep
				best = tried
	return best


# Így állva nem ér semmihez a fül.
static func ear_free(head: Transform3D, side: float, angle: Vector2, rods: Array) -> bool:
	return _ear_depth(_ear_rods(head, side, rods), angle) <= 0.0


static func _ear_rods(head: Transform3D, side: float, rods: Array) -> Array:
	var inverse := head.affine_inverse()
	var local := []
	for rod: Array in rods:
		local.append([_mirror(inverse * (rod[0] as Vector3), side), _mirror(inverse * (rod[1] as Vector3), side),
			float(rod[2]) / HEAD_SCALE])
	return local


static func _mirror(point: Vector3, side: float) -> Vector3:
	return Vector3(point.x * side, point.y, point.z)


# Milyen mélyen ér bele bármi a fülbe, ha így áll.
static func _ear_depth(rods: Array, angle: Vector2) -> float:
	var rest := Basis(Vector3.UP, -EAR_SWEEP) * (EAR_PIVOT - EAR_BASE)
	var flat := Vector3(1, 1, EAR_FLAT)
	var deepest := -INF
	for i in EAR_THICK.size():
		var turn := Basis(Vector3.UP, angle.y * EAR_BEND[i]) * Basis(Vector3.BACK, angle.x * EAR_BEND[i])
		var back := Basis(Vector3.UP, -EAR_SWEEP) * turn.transposed()
		for rod: Array in rods:
			var a := (back * ((rod[0] as Vector3) - EAR_PIVOT) + rest) * flat
			var b := (back * ((rod[1] as Vector3) - EAR_PIVOT) + rest) * flat
			var near := Geometry3D.get_closest_points_between_segments(a, b, EAR[i], EAR[i + 1])
			var reach := EAR_THICK[i] + float(rod[2]) * 1.3
			deepest = maxf(deepest, reach - near[0].distance_to(near[1]))
	return deepest


# A sál egy pontja kitér a szablya elől.
static func clear_point(point: Vector3, from: Vector3, to: Vector3, radius: float) -> Vector3:
	var near := Geometry3D.get_closest_point_to_segment(point, from, to)
	var out := point - near
	var far := out.length()
	return point if far >= radius or far < 0.001 else near + out * (radius / far)
