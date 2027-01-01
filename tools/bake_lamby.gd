extends SceneTree
## Lamby testrészeinek elkészítése egybefüggő, összeolvasztott felületként.
## Futtatás: godot --headless --path . -s tools/bake_lamby.gd
## Az eredmény az assets/lamby mappába kerül, a játék csak azt tölti be. A sálat és a maszkot a tools/kellekek.gd készíti.
##
## A csúcsok színe maszk: R = bunda, G = fülsúly, B = fül belseje, A = mélyedés.

const EPS := 0.12
# Ennyi háromszögre egyszerűsíti a részeket: a sima felületek ritkulnak, a tincsek és élek maradnak.
const TRIANGLES := {"head": 13000, "torso": 3000, "foot": 1000, "hand": 900, "tail": 1000}

var _part := ""
# [középpont, sugár]
var _puffs: Array[Vector4] = [
	Vector4(0, 10.2, 4.6, 4.2), Vector4(-4.6, 9.6, 4.4, 3.9), Vector4(4.6, 9.6, 4.4, 3.9),
	Vector4(-8.4, 7.4, 1.4, 3.7), Vector4(8.4, 7.4, 1.4, 3.7), Vector4(-3.4, 12.4, -0.5, 4.4),
	Vector4(3.4, 12.4, -0.5, 4.3), Vector4(-7.4, 9.6, -4, 4.3), Vector4(7.4, 9.6, -4, 4.3),
	Vector4(0, 10, -7, 5.0), Vector4(-6, 5, -8.4, 4.6), Vector4(6, 5, -8.4, 4.6),
	Vector4(0, 1, -10, 4.8), Vector4(-5.4, -1, -8.6, 4.0), Vector4(5.4, -1, -8.6, 4.0),
]
# [tő, hegy, tősugár]: ívelt tincsek, a hegyük felfelé kunkorodik.
var _tufts: Array = [
	[Vector3(-2.2, 14.6, 1), Vector3(-0.6, 18.8, 2.2), 2.2], [Vector3(1.0, 14.8, 0.5), Vector3(5.6, 20.4, 1.0), 2.5],
	[Vector3(4.6, 13.8, 0), Vector3(10.0, 16.8, 0.2), 2.1], [Vector3(-5.2, 13.2, 0.5), Vector3(-9.0, 16.4, 1.2), 2.1],
	[Vector3(8.4, 10.0, 0), Vector3(13.2, 10.6, -1.0), 1.9], [Vector3(-8.4, 9.8, 0), Vector3(-13.0, 9.8, -1.0), 1.9],
	[Vector3(0.8, 10.6, 7.4), Vector3(3.2, 7.8, 10.0), 2.2], [Vector3(-3.8, 10.2, 7.2), Vector3(-2.2, 7.6, 9.8), 2.1],
	[Vector3(0, 12.0, -8), Vector3(0, 15.6, -12.6), 1.8],
]


func _initialize() -> void:
	DirAccess.make_dir_recursive_absolute("res://assets/lamby")
	_bake("head", AABB(Vector3(-25, -15, -17), Vector3(50, 39, 33)), 0.5)
	_bake("torso", AABB(Vector3(-15, -22, -14), Vector3(30, 28, 28)), 0.6)
	_bake("foot", AABB(Vector3(-7, -7, -8), Vector3(14, 18, 18)), 0.4)
	_bake("hand", AABB(Vector3(-7, -7, -7), Vector3(14, 17, 14)), 0.5)
	_bake("tail", AABB(Vector3(-8, -8, -8), Vector3(16, 16, 16)), 0.5)
	quit()


# A felület előjeles távolsága: negatív belül, pozitív kívül.
func _sdf(p: Vector3) -> float:
	match _part:
		"head":
			var skin := _skin(p)
			var d := _smin(skin, _hair(p), 1.1)
			return _smin(d, _ear(p), 2.2)
		"torso":
			var q := Vector3(p.x, p.y, p.z * 1.12)
			var d := _cone(q, Vector3(0, -1.5, 0), Vector3(0, -8.5, 0), 7.4, 10.3)
			d = _smin(d, _cone(q, Vector3(-5.5, -12.6, 0), Vector3(5.5, -12.6, 0), 5.6, 5.6), 2.5)
			for side: float in [-1.0, 1.0]:
				d = _smin(d, p.distance_to(Vector3(8.4 * side, -1.8, 0)) - 4.0, 2.5)
			# Alul egyenes szegély, hogy a nadrágszárak simán induljanak alóla.
			return -_smin(-d, p.y + 15.9, 1.6)
		"foot":
			# Vékony boka a nadrágszárban, körülötte gyapjúgallér, alatta hasított pata két hegyes körömmel.
			var d := _cone(p, Vector3(0, 4.4, 0), Vector3(0, -1.0, 0.2), 2.7, 2.4)
			for i in 9:
				var a := TAU * i / 9.0
				d = _smin(d, p.distance_to(Vector3(cos(a) * 2.25, 0.35 + 0.35 * sin(a * 4.0), sin(a) * 2.25 - 0.1)) - 1.35, 0.5)
			var hoof := INF
			for side: float in [-1.0, 1.0]:
				hoof = minf(hoof, _cone(p, Vector3(1.55 * side, -2.3, -0.5), Vector3(1.35 * side, -3.0, 4.3), 2.35, 1.15))
			hoof = maxf(hoof, -4.4 - p.y)
			return _smin(d, hoof, 0.35)
		"hand":
			var d := _cone(p, Vector3(0, 4.4, 0), Vector3(0, 2, 0), 2.8, 2.9)
			d = _smin(d, (Vector3(p.x / 3.7, (p.y + 0.6) / 4.2, p.z / 4.0).length() - 1.0) * 3.7, 0.8)
			return _smin(d, _cone(p, Vector3(0, 0.2, 2.4), Vector3(0, -1.0, 3.9), 1.6, 1.2), 1.6)
	# Farok: gyapjúpamacs.
	var tail := p.length() - 4.2
	for i in 9:
		var a := TAU * i / 9.0
		tail = _smin(tail, p.distance_to(Vector3(cos(a) * 2.6, sin(a) * 2.6, 1.6 * sin(a * 3.0))) - 2.6, 0.9)
	return tail


func _skin(p: Vector3) -> float:
	var d := p.length() - 11.5
	d = _smin(d, p.distance_to(Vector3(0, -4.0, 3.0)) - 8.8, 5.0)
	for side: float in [-1.0, 1.0]:
		d = _smin(d, p.distance_to(Vector3(4.8 * side, -4.8, 2.8)) - 6.4, 5.0)
	# Apró orr, ami belesimul az arcba.
	d = _smin(d, p.distance_to(Vector3(0, -3.3, 12.0)) - 0.7, 1.4)
	# A tapasz párnája kissé kiemelkedik; a széle a shader rajzával egyezik.
	if p.z > 0.0:
		var face := Vector2(atan2(p.x, p.z), atan2(p.y, Vector2(p.x, p.z).length()))
		var q := (face - Vector2(-0.45, 0.08)).abs() - Vector2(0.27, 0.2)
		var edge := q.max(Vector2.ZERO).length() + minf(maxf(q.x, q.y), 0.0) - 0.07
		d -= 0.55 * smoothstep(0.03, -0.07, edge)
	return d


func _hair(p: Vector3) -> float:
	var d := 1000.0
	for puff in _puffs:
		d = _smin(d, p.distance_to(Vector3(puff.x, puff.y, puff.z)) - puff.w, 1.5)
	for tuft: Array in _tufts:
		var root: Vector3 = tuft[0]
		var tip: Vector3 = tuft[1]
		var radius: float = tuft[2]
		var middle := (root + tip) * 0.5 + Vector3((tip.x - root.x) * 0.24, -0.9, 0)
		var strand := minf(_cone(p, root, middle, radius, radius * 0.6), _cone(p, middle, tip, radius * 0.6, 0.15))
		d = _smin(d, strand, 1.6)
	return d


# A fül a fej oldalán hátrébb ül, a hegye pedig hátrafelé hajlik, így oldalról nézve
# a túlsó fülnek csak a hegye látszik ki a fej mögül.
const EAR_ROOT := Vector3(7.8, 0, -3.2)
const EAR_SWEEP := 0.28


func _to_ear(p: Vector3) -> Vector3:
	var q := (Vector3(absf(p.x), p.y, p.z) - EAR_ROOT).rotated(Vector3.UP, -EAR_SWEEP)
	return q + Vector3(9.0, 0, -1.0)


func _ear(p: Vector3) -> float:
	# Puha, lelógó, lekerekített bárányfül, elöl homorú.
	var q := _to_ear(p)
	q.z = (q.z + 1.0) * 1.7
	var d := _cone(q, Vector3(9.0, 1.4, 0), Vector3(15.2, -0.2, 0), 2.9, 4.9)
	d = _smin(d, _cone(q, Vector3(15.2, -0.2, 0), Vector3(21.4, -4.4, 0), 4.9, 2.3), 2.0) * 0.66
	return -_smin(-d, _ear_hollow(p), 1.0)


func _ear_hollow(p: Vector3) -> float:
	var q := _to_ear(p)
	return _cone(q, Vector3(13.4, -0.6, 3.6), Vector3(20.6, -4.2, 1.6), 3.1, 1.5)


func _mask(p: Vector3, normal: Vector3) -> Color:
	var hollow := clampf(_sdf(p + normal * 2.2) / 2.2, 0.0, 1.0)
	if _part != "head":
		return Color(0, 0, 0, hollow)
	return Color(
		clampf(0.5 + (minf(_skin(p), 20.0) - _hair(p)) / 1.8, 0.0, 1.0),
		smoothstep(10.0, 14.5, _to_ear(p).x) * clampf(0.5 + (_skin(p) - _ear(p)) / 3.0, 0.0, 1.0) * (1.0 if p.y < 8.0 else 0.0),
		clampf(0.75 - _ear_hollow(p) / 1.3, 0.0, 1.0) if _to_ear(p).x > 9.5 else 0.0,
		hollow
	)


func _smin(a: float, b: float, k: float) -> float:
	var h := maxf(k - absf(a - b), 0.0) / k
	return minf(a, b) - h * h * k * 0.25


func _cone(p: Vector3, a: Vector3, b: Vector3, ra: float, rb: float) -> float:
	var axis := b - a
	var h := clampf((p - a).dot(axis) / axis.length_squared(), 0.0, 1.0)
	return p.distance_to(a + axis * h) - lerpf(ra, rb, h)


func _normal(p: Vector3) -> Vector3:
	return Vector3(
		_sdf(p + Vector3(EPS, 0, 0)) - _sdf(p - Vector3(EPS, 0, 0)),
		_sdf(p + Vector3(0, EPS, 0)) - _sdf(p - Vector3(0, EPS, 0)),
		_sdf(p + Vector3(0, 0, EPS)) - _sdf(p - Vector3(0, 0, EPS))
	)


# "Surface nets": rácsonként egy csúcs, így sima, egybefüggő háló lesz.
func _bake(part: String, box: AABB, step: float) -> void:
	# Ha van megadva név (-- foot), csak azt süti újra.
	var only := OS.get_cmdline_user_args()
	if not only.is_empty() and part not in only:
		return
	_part = part
	var start := Time.get_ticks_msec()
	var nx := ceili(box.size.x / step) + 1
	var ny := ceili(box.size.y / step) + 1
	var nz := ceili(box.size.z / step) + 1
	var field := PackedFloat32Array()
	field.resize(nx * ny * nz)
	# Durva blokkokban átugorja a felülettől távoli részeket.
	const BLOCK := 4
	for bz in range(0, nz, BLOCK):
		for by in range(0, ny, BLOCK):
			for bx in range(0, nx, BLOCK):
				var center := box.position + Vector3(bx + 1.5, by + 1.5, bz + 1.5) * step
				var far := _sdf(center)
				var near_surface := absf(far) < step * BLOCK * 1.8
				for z in range(bz, mini(bz + BLOCK, nz)):
					for y in range(by, mini(by + BLOCK, ny)):
						for x in range(bx, mini(bx + BLOCK, nx)):
							field[x + nx * (y + ny * z)] = _sdf(box.position + Vector3(x, y, z) * step) if near_surface else far

	var index := {}
	var points := PackedVector3Array()
	var normals := PackedVector3Array()
	var colors := PackedColorArray()
	for z in nz - 1:
		for y in ny - 1:
			for x in nx - 1:
				var id := x + nx * (y + ny * z)
				var sum := Vector3.ZERO
				var count := 0
				for edge: Array in EDGES:
					var a: Vector3i = edge[0]
					var b: Vector3i = edge[1]
					var da := field[id + a.x + nx * (a.y + ny * a.z)]
					var db := field[id + b.x + nx * (b.y + ny * b.z)]
					if (da < 0.0) != (db < 0.0):
						sum += Vector3(a).lerp(Vector3(b), da / (da - db))
						count += 1
				if count == 0:
					continue
				var p := box.position + (Vector3(x, y, z) + sum / count) * step
				var gradient := Vector3.UP
				for i in 3:
					gradient = _normal(p) / (2.0 * EPS)
					p -= gradient * clampf(_sdf(p) / maxf(gradient.length_squared(), 0.2), -step, step) * 0.8
				var normal := gradient.normalized()
				index[id] = points.size()
				points.append(p)
				normals.append(normal)
				colors.append(_mask(p, normal))

	var triangles := PackedInt32Array()
	var strides := [1, nx, nx * ny]
	for z in range(1, nz - 1):
		for y in range(1, ny - 1):
			for x in range(1, nx - 1):
				var id := x + nx * (y + ny * z)
				for axis in 3:
					var inside := field[id] < 0.0
					if inside == (field[id + strides[axis]] < 0.0):
						continue
					var u: int = strides[(axis + 1) % 3]
					var v: int = strides[(axis + 2) % 3]
					var quad := [index[id], index[id - u], index[id - u - v], index[id - v]]
					if inside:
						quad.reverse()
					for corner: int in [0, 1, 2, 0, 2, 3]:
						triangles.append(quad[corner])

	var arrays := []
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX] = points
	arrays[Mesh.ARRAY_NORMAL] = normals
	arrays[Mesh.ARRAY_COLOR] = colors
	arrays[Mesh.ARRAY_INDEX] = triangles
	var mesh := _lighten(arrays, TRIANGLES[part])
	ResourceSaver.save(mesh, "res://assets/lamby/%s.res" % part, ResourceSaver.FLAG_COMPRESS)
	print("%s: %d csúcs, %d háromszög, %d ms" % [part, mesh.surface_get_array_len(0), mesh.surface_get_array_index_len(0) / 3, Time.get_ticks_msec() - start])


# Elhagyja a fölösleges csúcsokat. A megmaradók helye, normálja és maszkja nem változik,
# ezért az árnyékolás és a rajzolt minták ugyanolyan simák maradnak.
func _lighten(arrays: Array, count: int) -> ArrayMesh:
	var full := ArrayMesh.new()
	full.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
	var tool := SurfaceTool.new()
	tool.create_from(full, 0)
	var kept := tool.generate_lod(1.0, count * 3)
	var moved := {}
	var points := PackedVector3Array()
	var normals := PackedVector3Array()
	var colors := PackedColorArray()
	var triangles := PackedInt32Array()
	for old in kept:
		if not moved.has(old):
			moved[old] = points.size()
			points.append(arrays[Mesh.ARRAY_VERTEX][old])
			normals.append(arrays[Mesh.ARRAY_NORMAL][old])
			colors.append(arrays[Mesh.ARRAY_COLOR][old])
		triangles.append(moved[old])
	var light := []
	light.resize(Mesh.ARRAY_MAX)
	light[Mesh.ARRAY_VERTEX] = points
	light[Mesh.ARRAY_NORMAL] = normals
	light[Mesh.ARRAY_COLOR] = colors
	light[Mesh.ARRAY_INDEX] = triangles
	var mesh := ArrayMesh.new()
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, light)
	return mesh


const EDGES := [
	[Vector3i(0, 0, 0), Vector3i(1, 0, 0)], [Vector3i(0, 1, 0), Vector3i(1, 1, 0)],
	[Vector3i(0, 0, 1), Vector3i(1, 0, 1)], [Vector3i(0, 1, 1), Vector3i(1, 1, 1)],
	[Vector3i(0, 0, 0), Vector3i(0, 1, 0)], [Vector3i(1, 0, 0), Vector3i(1, 1, 0)],
	[Vector3i(0, 0, 1), Vector3i(0, 1, 1)], [Vector3i(1, 0, 1), Vector3i(1, 1, 1)],
	[Vector3i(0, 0, 0), Vector3i(0, 0, 1)], [Vector3i(1, 0, 0), Vector3i(1, 0, 1)],
	[Vector3i(0, 1, 0), Vector3i(0, 1, 1)], [Vector3i(1, 1, 0), Vector3i(1, 1, 1)],
]
