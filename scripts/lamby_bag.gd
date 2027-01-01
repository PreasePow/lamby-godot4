class_name LambyBag
extends Node3D
## Lamby hátizsákja: bőr zsák csapott fedéllel, középen széles szíjjal és csattal, oldalzsebekkel, elöl két vállpánttal.
## A törzsén ül, és puha rugón mozog: induláskor lemarad, leérkezéskor rázkódik egyet.

const LEATHER := Color(0.52, 0.31, 0.17)
const FLAP := Color(0.63, 0.39, 0.21)
const STRAP := Color(0.34, 0.20, 0.12)
const BRASS := Color(0.86, 0.68, 0.25)
const SEAT := Vector3(0, -2.6, -14.6)
# A szablya hüvelye ilyen messze lóg a közepétől oldalt, és forduláskor ennyivel a táska mögött megy át.
const DEEP := 11.0
const BESIDE := 13.6

var _sack := Node3D.new()
var _off := Vector3.ZERO
var _speed := Vector3.ZERO


## A paint a figura festését adja egy színhez (szín, körvonal vastagsága).
func build(paint: Callable) -> void:
	add_child(_sack)
	_sack.position = SEAT
	var leather: Material = paint.call(LEATHER, 0.8)
	var flap: Material = paint.call(FLAP, 0.6)
	var strap: Material = paint.call(STRAP, 0.5)
	var brass: Material = paint.call(BRASS, 0.45)
	_part(_sack, _pillow(Vector3(8.8, 8.4, 5.9), 3.2), Vector3(0, -0.6, 0), leather)
	# A fedél a tetején áthajlik, és a hátoldal feléig ér.
	_part(_sack, _pillow(Vector3(9.3, 4.4, 6.4), 3.4), Vector3(0, 4.2, -0.35), flap)
	_part(_sack, _pillow(Vector3(5.8, 3.2, 1.8), 3.0), Vector3(0, -4.6, -5.7), flap)
	# Varrott szegély a fedél alján, rajta a szíj, a rézcsat és a nyelve.
	_part(_sack, _pillow(Vector3(9.45, 0.55, 6.5), 3.4), Vector3(0, 1.3, -0.35), strap)
	_part(_sack, _pillow(Vector3(1.35, 4.6, 0.6), 4.0), Vector3(0, -0.2, -6.85), strap)
	for edge: Array in [[Vector3(2.1, 0.42, 0.55), Vector3(0, 1.0, 0)], [Vector3(2.1, 0.42, 0.55), Vector3(0, -1.5, 0)], [Vector3(0.42, 1.5, 0.55), Vector3(-1.8, -0.25, 0)], [Vector3(0.42, 1.5, 0.55), Vector3(1.8, -0.25, 0)], [Vector3(0.3, 1.2, 0.5), Vector3(0, -0.2, -0.2)]]:
		_part(_sack, _pillow(edge[0], 4.0), Vector3(0, -0.6, -7.5) + edge[1], brass)
	for side: float in [-1.0, 1.0]:
		_part(_sack, _pillow(Vector3(1.7, 3.3, 3.0), 2.8), Vector3(9.3 * side, -3.4, 0), flap)
		# Vállpánt: a hátától a vállán át a hóna alá.
		_part(self, _band(PackedVector3Array([
			Vector3(4.6 * side, 4.0, -9.4), Vector3(5.6 * side, 6.6, -5.0), Vector3(6.1 * side, 6.9, 0.5), Vector3(6.3 * side, 4.6, 5.8),
			Vector3(6.9 * side, 0.2, 8.0), Vector3(8.4 * side, -4.6, 6.4), Vector3(9.4 * side, -7.4, 1.0), Vector3(8.2 * side, -7.6, -6.0), Vector3(5.6 * side, -7.0, -9.8)]), 1.25, 0.55), Vector3.ZERO, strap)

## Egy lépés: a push a törzs gyorsulása a saját terében.
func carry(push: Vector3, delta: float) -> void:
	_speed -= push.limit_length(260.0) * 0.16
	_speed += (-_off * 260.0 - _speed * 15.0) * delta
	_off = (_off + _speed * delta).limit_length(1.7)
	_sack.position = SEAT + _off * Vector3(0.6, 1.0, 0.45)
	_sack.rotation = Vector3(-_off.y * 0.05 + _off.z * 0.03, 0, _off.x * 0.07)


## A zsák vastag rúdként, hogy a kézben tartott penge és a sál kikerülje.
func rod(frame: Transform3D) -> PackedVector3Array:
	return PackedVector3Array([frame * (SEAT + Vector3(0, 4.0, -0.5)), frame * (SEAT + Vector3(0, -4.5, -0.5))])


func _part(parent: Node3D, mesh: Mesh, at: Vector3, look: Material) -> void:
	var node := MeshInstance3D.new()
	node.mesh = mesh
	node.position = at
	node.material_override = look
	parent.add_child(node)


# Lekerekített, kitömött doboz; a square minél nagyobb, annál szögletesebb.
static func _pillow(half: Vector3, square: float) -> ArrayMesh:
	const AROUND := 20
	const ROWS := 12
	return _wrap(AROUND, ROWS, func(u: float, v: float) -> Vector3:
		var up := PI * v
		var turn := TAU * u
		var p := Vector3(sin(up) * sin(turn), cos(up), sin(up) * cos(turn))
		var far := pow(pow(absf(p.x), square) + pow(absf(p.y), square) + pow(absf(p.z), square), 1.0 / square)
		return p / far * half)


static func _wrap(around: int, rows: int, place: Callable) -> ArrayMesh:
	var tool := SurfaceTool.new()
	tool.begin(Mesh.PRIMITIVE_TRIANGLES)
	tool.set_smooth_group(0)
	for r in rows + 1:
		for s in around:
			tool.add_vertex(place.call(s / float(around), r / float(rows)))
	for r in rows:
		for s in around:
			var a := r * around + s
			var b := r * around + (s + 1) % around
			for k: int in [a, b, b + around, a, b + around, a + around]:
				tool.add_index(k)
	tool.generate_normals()
	return tool.commit()


# Lapos szíj egy görbe mentén; a lapja kifelé, a test tengelyétől elfelé néz.
static func _band(line: PackedVector3Array, half: float, thick: float) -> ArrayMesh:
	var smooth := PackedVector3Array()
	for i in line.size() - 1:
		for k in 4:
			smooth.append(line[i].cubic_interpolate(line[i + 1], line[maxi(i - 1, 0)], line[mini(i + 2, line.size() - 1)], k / 4.0))
	smooth.append(line[-1])
	var tool := SurfaceTool.new()
	tool.begin(Mesh.PRIMITIVE_TRIANGLES)
	const RING := 8
	for i in smooth.size():
		var p := smooth[i]
		var way := (smooth[mini(i + 1, smooth.size() - 1)] - smooth[maxi(i - 1, 0)]).normalized()
		var out := (p - Vector3(0, clampf(p.y, -8.0, 1.0), 0)).slide(way).normalized()
		var side := way.cross(out).normalized()
		for k in RING:
			var a := TAU * k / RING
			tool.set_normal((side * cos(a) * 0.5 + out * sin(a)).normalized())
			tool.add_vertex(p + side * cos(a) * half + out * sin(a) * thick)
	for i in smooth.size() - 1:
		for k in RING:
			var a := i * RING + k
			var b := i * RING + (k + 1) % RING
			for c: int in [a, b + RING, b, a, a + RING, b + RING]:
				tool.add_index(c)
	return tool.commit()
