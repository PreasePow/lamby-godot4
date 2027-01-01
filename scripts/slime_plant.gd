class_name SlimePlant
extends RefCounted
## A slime-ok növénye PreasePow rajza szerint: két nagy, erezett levél, három hajló szár, a végükön hegyes levélgallér
## és apró, derengő bibék. Az ereket, az átvilágítást és a tusvonalat a shader festi, ezért közelről is éles.

const LOOK := preload("res://shaders/slime_plant.gdshader")
enum Part { LEAF, STEM, COLLAR, POLLEN }

# Levél: tő, hajlítás, hegy, fölső és alsó szélesség, mélység.
const LEAVES: Array[Array] = [
	[Vector2(-4, 3), Vector2(-34, -6), Vector2(-44, -56), 15.0, 18.0, -6.0],
	[Vector2(4, 3), Vector2(38, 4), Vector2(80, -27), 22.0, 13.0, 14.0],
]

var _at := PackedVector3Array()
var _out := PackedVector3Array()
var _light := PackedColorArray()
var _uv := PackedVector2Array()
var _kind := PackedVector2Array()
var _index := PackedInt32Array()
var _spin := Transform3D()
var _lamp := Callable()
var _seed := 0.0


## Egy növény: a tövének helye, a talaj dőlése, és a lamp(pont) -> Color, ami megmondja, mennyi fény éri.
func add(at: Vector3, turn: float, lamp: Callable) -> void:
	_spin = Transform3D(Basis(Vector3.BACK, -turn), at)
	_lamp = lamp
	_seed += 0.37
	_leaf(LEAVES[0], 0)
	for k in SlimeBloom.STEMS.size():
		_stem(SlimeBloom.STEMS[k], k)
	_leaf(LEAVES[1], 1)


func mesh() -> ArrayMesh:
	var arrays := []
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX] = _at
	arrays[Mesh.ARRAY_NORMAL] = _out
	arrays[Mesh.ARRAY_COLOR] = _light
	arrays[Mesh.ARRAY_TEX_UV] = _uv
	arrays[Mesh.ARRAY_TEX_UV2] = _kind
	arrays[Mesh.ARRAY_INDEX] = _index
	var out := ArrayMesh.new()
	out.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
	return out


func _point(p: Vector3, normal: Vector3, uv: Vector2, part: Part) -> void:
	var at := _spin * p
	var lamp: Color = _lamp.call(at)
	# Az alfa a hajladozás mértéke: a tövénél nulla.
	_at.append(at)
	_out.append((_spin.basis * normal).normalized())
	_light.append(Color(lamp.r, lamp.g, lamp.b, clampf(p.y / 90.0, 0.0, 1.0)))
	_uv.append(uv)
	_kind.append(Vector2(part, _seed))


# Rácsból felület: wide oszlop, tall sor; a place(u 0..1, t 0..1) adja a pontot, a normált maga számolja.
func _sheet(wide: int, tall: int, part: Part, place: Callable, about: Callable) -> void:
	var first := _at.size()
	for r in tall + 1:
		var t := r / float(tall)
		for c in wide + 1:
			var u := c / float(wide)
			var p: Vector3 = place.call(u, t)
			var across: Vector3 = place.call(minf(u + 0.02, 1.0), t) - place.call(maxf(u - 0.02, 0.0), t)
			var along: Vector3 = place.call(u, minf(t + 0.02, 1.0)) - place.call(u, maxf(t - 0.02, 0.0))
			var normal := across.cross(along)
			if normal.length_squared() < 0.000001:
				normal = Vector3.BACK
			elif normal.z < 0.0 and part != Part.STEM:
				normal = -normal
			_point(p, normal.normalized(), about.call(u, t), part)
	for r in tall:
		for c in wide:
			var a := first + r * (wide + 1) + c
			var b := a + wide + 1
			_index.append_array([a, a + 1, b + 1, a, b + 1, b])


func _leaf(leaf: Array, which: int) -> void:
	var root: Vector2 = leaf[0]
	var bend: Vector2 = leaf[1]
	var tip: Vector2 = leaf[2]
	var from_ := root.lerp(bend, 0.82)
	var to_ := tip.lerp(bend, 0.82)
	var place := func(u: float, t: float) -> Vector3:
		var v := u * 2.0 - 1.0
		var p := root.bezier_interpolate(from_, to_, tip, t)
		var way := (root.bezier_interpolate(from_, to_, tip, minf(t + 0.16, 1.0)) - root.bezier_interpolate(from_, to_, tip, maxf(t - 0.16, 0.0))).normalized()
		# A legszélesebb a harmadánál, a hegye hosszan elvékonyodik; a széle az oldalereknél kicsit kiöblösödik.
		var full := pow(sin(PI * clampf(pow(t, 0.74) * 0.985 + 0.015, 0.0, 1.0)), 0.86)
		full *= 1.0 + 0.022 * sin(t * 44.0 - absf(v) * 2.0) * smoothstep(0.05, 0.2, t) * (1.0 - t)
		var half: float = (leaf[3] if v < 0.0 else leaf[4]) * full * absf(v)
		var side := way.orthogonal() * (1.0 if v < 0.0 else -1.0)
		p += side * half
		# Keresztben V alakban nyílik, a széle visszahajlik, hosszában pedig ívelt.
		var fold := 9.0 * full * (absf(v) - 0.72 * v * v) + sin(t * 15.0 + v * 2.0) * 1.3 * full * absf(v)
		return Vector3(p.x, -p.y, float(leaf[5]) + 7.0 * sin(t * PI) + fold)
	_sheet(14, 30, Part.LEAF, place, func(u: float, t: float) -> Vector2: return Vector2(u * 2.0 - 1.0, t + which * 2.0))


func _stem(stem: Array, k: int) -> void:
	const SIDES := 12
	var p := func(t: float) -> Vector3:
		var q: Vector2 = (stem[0] as Vector2).bezier_interpolate(stem[1], stem[2], stem[3], t)
		return Vector3(q.x, -q.y, 2.0 + 3.0 * k + 5.0 * sin(t * PI))
	var place := func(u: float, t: float) -> Vector3:
		var way: Vector3 = (p.call(minf(t + 0.02, 1.0)) - p.call(maxf(t - 0.02, 0.0))).normalized()
		var side := way.cross(Vector3.BACK).normalized()
		var fat := lerpf(4.2, 2.0, pow(t, 0.7)) + 1.3 * smoothstep(0.86, 1.0, t)
		var a := TAU * u
		return p.call(t) + (side * cos(a) + Vector3.BACK * sin(a)) * fat
	_sheet(SIDES, 22, Part.STEM, place, func(u: float, t: float) -> Vector2: return Vector2(u, t + k * 2.0))
	var tip: Vector3 = p.call(1.0)
	var along: Vector3 = (tip - p.call(0.96)).normalized()
	along.z = 0.0
	# Gallér két sorban: hátul hosszabb, elöl rövidebb, kifelé kunkorodó levélkék; köztük a bibék.
	for row: Array in [[[-1.75, -0.95, -0.15, 0.7, 1.55], 17.5, 4.6, -3.5], [[-1.35, -0.5, 0.35, 1.15], 11.5, 3.7, 1.5]]:
		for spread: float in row[0]:
			_petal(tip + Vector3(0, 0, row[3]), along.rotated(Vector3.BACK, spread), float(row[1]) * (1.0 + 0.10 * sin(spread * 7.0 + k)), row[2], 0.42 * signf(spread), spread)
	for i in 5:
		var spread := (i - 2) * 0.75
		var way := along.rotated(Vector3.BACK, spread)
		var end := tip + way * (4.6 + 1.6 * cos(i * 2.1)) + Vector3(0, 0, 5.5)
		_bead(end, 1.25 + 0.3 * (i % 2), i)


func _petal(root: Vector3, way: Vector3, long: float, wide: float, bend: float, seed_: float) -> void:
	var side := way.cross(Vector3.BACK).normalized()
	var place := func(u: float, t: float) -> Vector3:
		var v := u * 2.0 - 1.0
		var half := wide * pow(sin(PI * clampf(pow(t, 0.70) * 0.96 + 0.04, 0.0, 1.0)), 0.9)
		return root + way * long * t - side * bend * long * t * t + side * half * v + Vector3(0, 0, 4.5 * sin(t * PI * 0.8) + 1.8 * absf(v) * half / wide)
	_sheet(6, 10, Part.COLLAR, place, func(u: float, t: float) -> Vector2: return Vector2(u * 2.0 - 1.0, t + floorf(absf(seed_) * 10.0) * 2.0))


func _bead(at: Vector3, size: float, which: int) -> void:
	var place := func(u: float, t: float) -> Vector3:
		var a := TAU * u
		var b := PI * t
		return at + Vector3(sin(b) * cos(a), cos(b), sin(b) * sin(a)) * size
	_sheet(8, 6, Part.POLLEN, place, func(u: float, t: float) -> Vector2: return Vector2(u, which + t * 0.99))
