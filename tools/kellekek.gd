extends SceneTree
## Lamby kellékei: a nyaka köré tekert sál, a búvármaszk héja és a lencséje.
## Futtatás: godot --headless --path . -s tools/kellekek.gd
## A maszk alakja ugyanaz, mint a shaders/lamby_mask.gdshaderinc rajza (az arc szögeiben); ha az egyik változik, a másik is változzon.
## Maszk: COLOR.r a kopoltyúfedő (lélegzéskor nyílik), COLOR.a a mélyedés.
## Sál: UV.x a hossza mentén, UV.y keresztben (mint a lobogó végein), UV2.x a szabad széle, COLOR.a a redők mélye.

const STEP := 0.032
const LOW := -1.5
const HIGH := 0.64
# Ennyi háromszögre egyszerűsíti őket.
const TRIANGLES := {"mask": 2200, "mask_lens": 320, "scarf": 1300}


func _init() -> void:
	var head: Mesh = load("res://assets/lamby/head.res")
	var skin := head.generate_triangle_mesh()
	var columns := roundi(TAU / STEP)
	var rows := roundi((HIGH - LOW) / STEP)
	var far := PackedFloat32Array()
	for y in rows + 1:
		for x in columns:
			var hit := skin.intersect_ray(Vector3.ZERO, _way(x, y, columns))
			var long: float = (hit.position as Vector3).length() if not hit.is_empty() else 13.0
			far.append(clampf(long, 11.0, 14.7))
	# A tincsek és a fül töve ne látsszon át rajta: elsimítja a fej felszínét.
	for pass_ in 5:
		var before := far.duplicate()
		for y in range(1, rows):
			for x in columns:
				var sum := 0.0
				for k in 9:
					sum += before[(y + k / 3 - 1) * columns + (x + k % 3 - 1 + columns) % columns]
				far[y * columns + x] = maxf(before[y * columns + x] - 0.15, sum / 9.0)
	_save("mask", _shell(far, columns, rows, false), TRIANGLES.mask)
	_save("mask_lens", _shell(far, columns, rows, true), TRIANGLES.mask_lens)
	_save("scarf", _wrap(), TRIANGLES.scarf)
	_save("gills", _combs(far, columns), 0)
	quit()


# Elhagyja a fölösleges csúcsokat; a megmaradók nem mozdulnak el.
func _save(title: String, tool: SurfaceTool, count: int) -> void:
	var arrays := tool.commit_to_arrays()
	var before: int = arrays[Mesh.ARRAY_INDEX].size() / 3
	var kept: PackedInt32Array = tool.generate_lod(1.0, count * 3) if count > 0 else arrays[Mesh.ARRAY_INDEX]
	var moved := {}
	var order := PackedInt32Array()
	var light := []
	light.resize(Mesh.ARRAY_MAX)
	var triangles := PackedInt32Array()
	for old in kept:
		if not moved.has(old):
			moved[old] = order.size()
			order.append(old)
		triangles.append(moved[old])
	for kind: int in [Mesh.ARRAY_VERTEX, Mesh.ARRAY_NORMAL, Mesh.ARRAY_COLOR, Mesh.ARRAY_TEX_UV, Mesh.ARRAY_TEX_UV2]:
		if arrays[kind] == null:
			continue
		var all: Variant = arrays[kind]
		var few: Variant = all.duplicate()
		few.resize(order.size())
		for i in order.size():
			few[i] = all[order[i]]
		light[kind] = few
	light[Mesh.ARRAY_INDEX] = triangles
	var mesh := ArrayMesh.new()
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, light)
	ResourceSaver.save(mesh, "res://assets/lamby/%s.res" % title, ResourceSaver.FLAG_COMPRESS)
	print("%s: %d -> %d háromszög, %d csúcs" % [title, before, triangles.size() / 3, order.size()])


# A kopoltyú puha lemezkéi: mindkét oldalon három sor, a rések mélyéről indulnak, és hátrafelé a maszkhoz simulnak.
func _combs(far: PackedFloat32Array, columns: int) -> SurfaceTool:
	const IN_ROW := 9
	var tool := SurfaceTool.new()
	tool.begin(Mesh.PRIMITIVE_TRIANGLES)
	var count := 0
	for side: float in [-1.0, 1.0]:
		for row in 3:
			for k in IN_ROW:
				var v := lerpf(-0.94, 0.94, k / (IN_ROW - 1.0))
				var at := Shape.slit(row, v)
				# A sor közepén a leghosszabbak, a két végén kicsit legyezőszerűen széttartanak.
				var long_ := (0.185 - 0.045 * v * v) * (1.0 - 0.06 * row)
				var turn := Vector2(1.0, 0.34 * v - 0.12)
				var line: Array[Vector3] = []
				for step: Array in [[0.0, -0.35], [0.72, 1.15], [1.0, 1.0]]:
					var p := at + turn * long_ * (step[0] as float)
					line.append(_spot(Vector2(p.x * side, p.y), far, columns, step[1]))
				var root := line[0]
				var out := line[1].normalized()
				var across := (line[2] - line[0]).cross(out).normalized()
				var corners: Array[Vector3] = []
				for ring in 2:
					var wide := lerpf(0.26, 0.44, ring)
					for way: Vector3 in [across * wide, out * wide * 0.7, -across * wide, -out * wide * 0.5]:
						corners.append(line[ring] + way)
				corners.append(line[2])
				for c in 9:
					tool.set_color(Color([0.0, 0.72, 1.0][c / 4] as float, k / (IN_ROW - 1.0), row * 0.5, 1.0))
					tool.set_uv(Vector2(root.x, root.y))
					tool.set_uv2(Vector2(root.z, 0.0))
					tool.set_normal((corners[c] - line[c / 4]).normalized() if c < 8 else (line[2] - line[1]).normalized())
					tool.add_vertex(corners[c])
				for c in 4:
					var next := (c + 1) % 4
					# A tövük a rés mélyén van, ezért a hátsó lapjukra ott nincs szükség.
					if c < 2:
						_face(tool, count, corners, [c, next, c + 4], line[0].lerp(line[1], 0.5))
						_face(tool, count, corners, [next, next + 4, c + 4], line[0].lerp(line[1], 0.5))
					_face(tool, count, corners, [c + 4, next + 4, 8], line[1])
				count += 9
	return tool


# A maszk felszínének egy pontja az arc szögeiben megadva, a rise egységgel fölötte.
func _spot(p: Vector2, far: PackedFloat32Array, columns: int, rise: float) -> Vector3:
	var x := posmod(roundi((p.x + PI) / TAU * columns), columns)
	var y := clampi(roundi((p.y - LOW) / STEP), 0, far.size() / columns - 1)
	var way := Vector3(sin(p.x) * cos(p.y), sin(p.y), cos(p.x) * cos(p.y))
	return way * (far[y * columns + x] + 1.25 + rise)


# Egy háromszög úgy körbejárva, hogy a megadott belső ponttól kifelé nézzen.
static func _face(tool: SurfaceTool, first: int, points: Array[Vector3], ids: Array, inner: Vector3) -> void:
	var a := points[ids[0]]
	var turn := (points[ids[1]] - a).cross(points[ids[2]] - a)
	if turn.dot((a + points[ids[1]]) * 0.5 - inner) > 0.0:
		ids = [ids[0], ids[2], ids[1]]
	for id: int in ids:
		tool.add_index(first + id)


# A nyaka köré kétszer átvetett, puhán összegyűrt szövet: a felső menet széle ferdén fekszik az alsón,
# a vállán feljebb ül, elöl lejjebb lóg, és körbefutó, egymásba hajló ráncok vannak rajta.
func _wrap() -> SurfaceTool:
	const AROUND := 72
	const ROWS := 15
	var tool := SurfaceTool.new()
	tool.begin(Mesh.PRIMITIVE_TRIANGLES)
	tool.set_smooth_group(0)
	var count := 0
	for layer in 2:
		for x in AROUND + 1:
			var a := TAU * x / AROUND
			for y in ROWS + 1:
				# Az első sor a szövet visszahajló, belső széle.
				var v := maxf(0.0, (y - 1.0) / (ROWS - 1.0))
				var point := _wrapped(a, v, layer)
				if y == 0:
					var flat := Vector3(point.x, 0, point.z).normalized()
					point += -flat * 1.5 + Vector3.UP * 0.9
				tool.set_uv(Vector2((a + layer * TAU) * 9.0 / 28.0, 1.0 - 2.0 * v + layer * 0.37))
				tool.set_uv2(Vector2(pow(1.0 - v, 3.0), a))
				tool.set_color(Color(0, 0, 0, _crease(a, v, layer) * (0.45 + 0.55 * smoothstep(1.0, 0.55, v)) * (1.0 if y > 0 else 0.2)))
				tool.add_vertex(point)
		for x in AROUND:
			for y in ROWS:
				var one := count + x * (ROWS + 1) + y
				var next := one + ROWS + 1
				for corner: int in [one, one + 1, next, one + 1, next + 1, next]:
					tool.add_index(corner)
		count += (AROUND + 1) * (ROWS + 1)
	tool.generate_normals()
	return tool


# Mennyire van a ránc gerincén (1) vagy a két ránc közti hajlatban (0).
static func _crease(a: float, v: float, layer: int) -> float:
	var folds := 2.15 if layer == 0 else 2.4
	var slant := 0.55 * sin(a + 0.9 + layer * 2.1) + 0.3 * sin(2.0 * a - 0.6 + layer) + 0.14 * sin(3.0 * a + 2.0 * layer)
	return pow(absf(sin(PI * (v * folds + slant + 0.45))), 0.62)


static func _wrapped(a: float, v: float, layer: int) -> Vector3:
	var front := cos(a)
	var beside := sin(a) * sin(a)
	# Az alja hullámos, a vállán feljebb ül; a felső menet ferdén keresztezi az alsót.
	var low := -2.9 - 1.1 * front + 2.3 * beside + 0.35 * sin(3.0 * a + 1.0) + 0.22 * sin(5.0 * a)
	var high := 3.4
	var wide := 10.4
	if layer == 1:
		low = 1.5 - 0.5 * front + 1.25 * sin(a + 0.5) + 0.3 * sin(3.0 * a - 0.8)
		high = 6.6
		wide = 9.9
	var bulge := 1.0 - pow(absf(v - 0.28) / 0.78, 2.2) * 0.42
	var out := wide * bulge + 1.25 * (_crease(a, v, layer) - 0.6) * smoothstep(1.0, 0.7, v)
	out += 0.35 * sin(4.0 * a + 0.7 + layer * 2.0) * (1.0 - v)
	if v < 0.12:
		# A széle egy árnyalattal kijjebb pöndörödik.
		out += 0.5 * (1.0 - v / 0.12)
	return Vector3(sin(a) * out, lerpf(low, high, pow(v, 0.9)), cos(a) * out * 0.97 + 0.5)


static func _way(x: int, y: int, columns: int) -> Vector3:
	var p := _angles(x, y, columns)
	return Vector3(sin(p.x) * cos(p.y), sin(p.y), cos(p.x) * cos(p.y))


static func _angles(x: int, y: int, columns: int) -> Vector2:
	return Vector2(-PI + TAU * x / columns, LOW + STEP * y)


func _shell(far: PackedFloat32Array, columns: int, rows: int, lens: bool) -> SurfaceTool:
	var tool := SurfaceTool.new()
	tool.begin(Mesh.PRIMITIVE_TRIANGLES)
	tool.set_smooth_group(0)
	var high := PackedFloat32Array()
	var index := PackedInt32Array()
	index.resize((rows + 1) * columns)
	index.fill(-1)
	for y in rows + 1:
		for x in columns:
			high.append(_lens_height(_angles(x, y, columns)) if lens else _height(_angles(x, y, columns)))
	var count := 0
	var corners := PackedInt32Array()
	for y in rows:
		for x in columns:
			var quad := [y * columns + x, y * columns + (x + 1) % columns, (y + 1) * columns + (x + 1) % columns, (y + 1) * columns + x]
			if quad.all(func(one: int) -> bool: return high[one] < -0.85):
				continue
			for one: int in quad:
				if index[one] >= 0:
					continue
				index[one] = count
				count += 1
				var p := _angles(one % columns, one / columns, columns)
				tool.set_color(Color(0.0 if lens else _flap(p), 0, 0, 1.0 if lens else _open(p)))
				tool.add_vertex(_way(one % columns, one / columns, columns) * (far[one] + high[one]))
			# Az óramutató járása szerint, kívülről nézve.
			corners.append_array([index[quad[0]], index[quad[3]], index[quad[1]], index[quad[1]], index[quad[3]], index[quad[2]]])
	for one in corners:
		tool.add_index(one)
	tool.generate_normals()
	return tool


# Mennyivel áll ki a fejéből (a fej saját egységében).
static func _height(p: Vector2) -> float:
	var edge := Shape.edge(p)
	var base := lerpf(1.25, -1.1, smoothstep(-0.055, 0.03, edge))
	# Vastagabb, legömbölyített szegély.
	base += 0.35 * exp(-pow((edge + 0.075) / 0.035, 2.0))
	var glass := Shape.lens(p)
	if glass < 0.1:
		# A lencse kerete kiemelkedik, belül üres.
		base = lerpf(base, 2.2, smoothstep(0.11, 0.055, glass))
		base = lerpf(base, -1.1, smoothstep(-0.005, -0.05, glass))
	var snout := Vector2(p.x / 0.36, (p.y + 0.5) / 0.3)
	base += 1.5 * exp(-snout.length_squared()) * smoothstep(0.02, 0.12, glass) * smoothstep(0.0, -0.1, edge)
	var valve := Shape.valve(p)
	base += 1.25 * smoothstep(0.03, -0.03, valve) - 0.45 * smoothstep(-0.05, -0.09, valve) + 0.3 * smoothstep(-0.13, -0.16, valve)
	# A kopoltyúfedők pikkelyszerűen egymásra hajlanak, a rések köztük mélyek.
	base += 0.75 * _flap(p) - 0.95 * smoothstep(0.045, 0.01, Shape.gills(p))
	return base


static func _flap(p: Vector2) -> float:
	# A rés elülső széle emelkedik meg, hátrafelé simul el a következőig.
	var ahead := Vector2(absf(p.x) - 0.055, p.y)
	return smoothstep(0.085, 0.02, Shape.gills(Vector2(absf(p.x) + 0.05, p.y))) * smoothstep(0.02, 0.06, Shape.gills(Vector2(absf(p.x), p.y))) * float(ahead.x > 0.0)


static func _open(p: Vector2) -> float:
	var deep := smoothstep(0.0, 0.05, Shape.gills(p))
	deep *= 0.35 + 0.65 * smoothstep(0.0, 0.05, absf(Shape.valve(p)))
	return deep * (0.5 + 0.5 * smoothstep(0.03, 0.09, Shape.lens(p)))


static func _lens_height(p: Vector2) -> float:
	var glass := Shape.lens(p)
	return lerpf(-1.1, 1.45, smoothstep(0.045, 0.0, glass)) + 0.4 * smoothstep(0.0, -0.3, glass)


class Shape:
	static func box(p: Vector2, size: Vector2, radius: float) -> float:
		var q := p.abs() - size
		return q.max(Vector2.ZERO).length() + minf(maxf(q.x, q.y), 0.0) - radius

	static func lens(p: Vector2) -> float:
		return maxf(box(p - Vector2(0, 0.03), Vector2(0.7, 0.23), 0.19), 0.33 - (p - Vector2(0, -0.5)).length())

	static func valve(p: Vector2) -> float:
		return ((Vector2(absf(p.x), p.y) - Vector2(0.5, -0.68)) * Vector2(0.8, 1.0)).length() - 0.2

	static func gills(p: Vector2) -> float:
		var best := 9.0
		for i in 3:
			var q := Vector2(absf(p.x), p.y) - Vector2(0.93 + 0.17 * i, -0.6 - 0.03 * i)
			q.x += 0.9 * q.y * q.y - 0.16 * q.y
			q.y -= clampf(q.y, -0.2 + 0.015 * i, 0.2 - 0.015 * i)
			best = minf(best, (q * Vector2(0.85, 1.0)).length())
		return best

	## Az i. kopoltyúrés egy pontja; a v -1 és 1 között fut végig rajta.
	static func slit(i: int, v: float) -> Vector2:
		var y := (0.2 - 0.015 * i) * v
		return Vector2(0.93 + 0.17 * i - 0.9 * y * y + 0.16 * y, -0.6 - 0.03 * i + y)

	static func edge(p: Vector2) -> float:
		p.x = absf(p.x)
		var chin := p.x * (1.0 + 0.3 * smoothstep(-0.8, -1.35, p.y))
		var low := box(Vector2(chin, p.y) - Vector2(0, -0.76), Vector2(0.92, 0.24), 0.38)
		var a := Vector2(1.15, -0.55)
		var b := Vector2(1.9, -0.72)
		var t := clampf((p - a).dot(b - a) / (b - a).length_squared(), 0.0, 1.0)
		var arm := p.distance_to(a.lerp(b, t)) - lerpf(0.27, 0.16, t)
		arm = minf(arm, maxf(absf(p.y + 0.72) - 0.16, 1.9 - p.x))
		return minf(minf(lens(p) - 0.13, low), arm)
