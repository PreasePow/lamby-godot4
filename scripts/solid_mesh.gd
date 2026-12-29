class_name SolidMesh
extends RefCounted
## Térbeli formákat gyűjt egyetlen hálóba: dobozt, csövet, sziklát, talajt.
## Mértékegység: a pálya képpontja, felfelé pozitív magassággal, a néző felé pozitív mélységgel.
## A csúcsok színe a felület színe; az UV.x a széllengés mértéke.

# A sarkoknál is folytonos normál: ezzel nő ki a körvonal a formából.
const OUT := Mesh.ARRAY_CUSTOM_RGB_FLOAT << Mesh.ARRAY_FORMAT_CUSTOM0_SHIFT

# Sima felület (igaz) vagy szögletes lapok (hamis).
var smooth := false

var _points := PackedVector3Array()
var _normals := PackedVector3Array()
var _colors := PackedColorArray()
var _uvs := PackedVector2Array()
var _outs := PackedVector3Array()
# Hely a rajzlapon (UV2); csak a rajzolt lomb használja.
var _cells := PackedVector2Array()
var _cell := Vector2.ZERO
var _flutter := Vector2.ZERO
var _part := 0
var _sway_base := 0.0
var _sway_height := 0.0
var _sway := 0.0


## A következő formák a base magasságtól felfelé hajladoznak. sway(0, 0, 0) = mozdulatlan.
func sway(base: float, height: float, amount: float) -> void:
	_sway_base = base
	_sway_height = height
	_sway = amount


## Háromszög; kívülről nézve az óramutató járásával ellentétes sorrendben.
func tri(a: Vector3, b: Vector3, c: Vector3, ca: Color, cb: Color, cc: Color) -> void:
	var normal := (b - a).cross(c - a)
	if normal.length_squared() < 0.0001:
		return
	normal = normal.normalized()
	for pair: Array in [[a, ca], [c, cc], [b, cb]]:
		var at: Vector3 = pair[0]
		_points.append(at)
		_colors.append(pair[1])
		_normals.append(normal)
		_outs.append(normal)
		var up := clampf((at.y - _sway_base) / _sway_height, 0.0, 1.2) if _sway_height > 0.0 else 0.0
		_uvs.append(Vector2(up * up * _sway, 0))
		_cells.append(_cell)


## A következő formák a rajzlap at pontjának a színét kapják.
func cell(at: Vector2) -> void:
	_cell = at


## A következő lapok két végének a libegése.
func flutter(from: float, to: float) -> void:
	_flutter = Vector2(from, to)


## Rajzolt lap négy sarokkal (a, b fölül, c, d alul). Az uv0 az a, az uv1 a c sarok helye a rajzlapon,
## a low az alsó szélének a világossága.
func card(a: Vector3, b: Vector3, c: Vector3, d: Vector3, from: Color, to: Color, uv0: Vector2, uv1: Vector2, low := 1.0) -> void:
	var normal := (b - a).cross(c - a)
	if normal.length_squared() < 0.0001:
		return
	normal = normal.normalized()
	for corner: Array in [[a, from, uv0, _flutter.x], [b, to, Vector2(uv1.x, uv0.y), _flutter.y], [c, to * low, uv1, _flutter.y], [a, from, uv0, _flutter.x], [c, to * low, uv1, _flutter.y], [d, from * low, Vector2(uv0.x, uv1.y), _flutter.x]]:
		var at: Vector3 = corner[0]
		_points.append(at)
		_colors.append(corner[1])
		_normals.append(normal)
		_outs.append(normal)
		_cells.append(corner[2])
		var up := clampf((at.y - _sway_base) / _sway_height, 0.0, 1.2) if _sway_height > 0.0 else 0.0
		_uvs.append(Vector2(up * up * _sway, corner[3]))


func quad(a: Vector3, b: Vector3, c: Vector3, d: Vector3, ca: Color, cb: Color, cc: Color, cd: Color) -> void:
	tri(a, b, c, ca, cb, cc)
	tri(a, c, d, ca, cc, cd)


## Lezárja az eddigi formát: a közös pontjaiban kiszámolja a folytonos normálokat.
func done() -> void:
	var sums := {}
	for i in range(_part, _points.size()):
		var key := Vector3i((_points[i] * 8.0).round())
		sums[key] = sums.get(key, Vector3.ZERO) + _normals[i]
	for i in range(_part, _points.size()):
		var normal: Vector3 = sums[Vector3i((_points[i] * 8.0).round())]
		normal = normal.normalized() if normal.length_squared() > 0.0001 else _normals[i]
		_outs[i] = normal
		if smooth:
			_normals[i] = normal
	_part = _points.size()


## Doboz: az at az alja közepe, a size (szélesség, magasság, mélység). A top és a bottom a felső és alsó színe.
func box(at: Vector3, size: Vector3, top: Color, bottom: Color, turn := Basis.IDENTITY) -> void:
	var p: Array[Vector3] = []
	for y: float in [0.0, size.y]:
		for corner: Vector2 in [Vector2(-1, 1), Vector2(1, 1), Vector2(1, -1), Vector2(-1, -1)]:
			p.append(at + turn * Vector3(corner.x * size.x * 0.5, y, corner.y * size.z * 0.5))
	for i in 4:
		var n := (i + 1) % 4
		quad(p[i], p[n], p[n + 4], p[i + 4], bottom, bottom, top, top)
	quad(p[4], p[5], p[6], p[7], top, top, top, top)
	quad(p[3], p[2], p[1], p[0], bottom, bottom, bottom, bottom)
	done()


## Szembenéző sokszög, hátrafelé kihúzva (például egy oromfal). A pontok az óramutatóval ellentétesen jönnek.
func prism(face: PackedVector2Array, front: float, back: float, color: Color, side: Color) -> void:
	var order := Geometry2D.triangulate_polygon(face)
	for i in range(0, order.size(), 3):
		var a := face[order[i]]
		var b := face[order[i + 1]]
		var c := face[order[i + 2]]
		if (b - a).cross(c - a) < 0.0:
			var swap := b
			b = c
			c = swap
		tri(Vector3(a.x, a.y, front), Vector3(b.x, b.y, front), Vector3(c.x, c.y, front), color, color, color)
		tri(Vector3(a.x, a.y, back), Vector3(c.x, c.y, back), Vector3(b.x, b.y, back), side, side, side)
	var count := face.size()
	for i in count:
		var a := face[i]
		var b := face[(i + 1) % count]
		quad(Vector3(a.x, a.y, front), Vector3(a.x, a.y, back), Vector3(b.x, b.y, back), Vector3(b.x, b.y, front), side, side, side, side)
	done()


## Cső a pontok mentén, pontonként megadott sugárral. A végei zártak.
func tube(line: PackedVector3Array, radii: PackedFloat32Array, from: Color, to: Color, sides := 8) -> void:
	var rings: Array[PackedVector3Array] = []
	for i in line.size():
		var along := (line[mini(i + 1, line.size() - 1)] - line[maxi(i - 1, 0)]).normalized()
		var side := along.cross(Vector3.BACK if absf(along.z) < 0.9 else Vector3.RIGHT).normalized()
		var up := along.cross(side)
		var ring := PackedVector3Array()
		for k in sides:
			var a := TAU * k / sides
			ring.append(line[i] + (side * cos(a) + up * sin(a)) * radii[i])
		rings.append(ring)
	var last := line.size() - 1
	for i in last:
		var ca := from.lerp(to, float(i) / last)
		var cb := from.lerp(to, float(i + 1) / last)
		for k in sides:
			var n := (k + 1) % sides
			quad(rings[i][k], rings[i][n], rings[i + 1][n], rings[i + 1][k], ca, ca, cb, cb)
	for k in sides:
		var n := (k + 1) % sides
		tri(line[0], rings[0][n], rings[0][k], from, from, from)
		tri(line[last], rings[last][k], rings[last][n], to, to, to)
	done()


## Szögletes szikla. Az at az alja közepe.
func rock(at: Vector3, size: Vector3, color: Color, rng: RandomNumberGenerator, sides := 8, rows := 4) -> void:
	var grid: Array[PackedVector3Array] = []
	for r in rows + 1:
		var t := float(r) / rows
		var wide := sqrt(maxf(0.0, 1.0 - pow(t, 2.4)))
		var ring := PackedVector3Array()
		for k in sides:
			var a := TAU * (k + 0.5 * (r % 2)) / sides
			var rough := rng.randf_range(0.82, 1.12)
			ring.append(at + Vector3(cos(a) * size.x * 0.5 * wide * rough, size.y * t * (rng.randf_range(0.9, 1.06) if r > 0 and r < rows else 1.0), sin(a) * size.z * 0.5 * wide * rough))
		grid.append(ring)
	var dark := color.darkened(0.35)
	for r in rows:
		var ca := dark.lerp(color.lightened(0.1), float(r) / rows)
		var cb := dark.lerp(color.lightened(0.1), float(r + 1) / rows)
		for k in sides:
			var n := (k + 1) % sides
			var tone := rng.randf_range(-0.05, 0.05)
			var c0 := ca.lightened(tone) if tone > 0.0 else ca.darkened(-tone)
			quad(grid[r][n], grid[r][k], grid[r + 1][k], grid[r + 1][n], c0, c0, cb, cb)
	done()


## Természetes szikladarab, amire rá lehet állni: a teteje sík, az oldala szabálytalan, alul elkeskenyedik.
## A top a felszín közepe. A lean az aljának az eltolódása (a sziklafal felé). A teteje a játék síkjában pontosan size.x széles.
func ledge(top: Vector3, size: Vector3, lean: Vector3, color: Color, cap: Color, rng: RandomNumberGenerator, sides := 16) -> void:
	var shape := PackedFloat32Array()
	for k in sides:
		shape.append(rng.randf_range(0.86, 1.12))
	var levels := [[0.0, 0.97], [0.07, 1.04], [0.24, 1.0], [0.45, 0.82], [0.7, 0.55], [1.0, 0.18]]
	var grid: Array[PackedVector3Array] = []
	for level: Array in levels:
		var t: float = level[0]
		var ring := PackedVector3Array()
		for k in sides:
			var a := TAU * k / sides
			var way := Vector2(cos(a), sin(a))
			# Lekerekített téglalap, hogy a végéig rá lehessen állni.
			way /= pow(pow(absf(way.x), 4.0) + pow(absf(way.y), 4.0), 0.25)
			# A játék síkjában a széle a helyén marad, elöl és hátul szabálytalan.
			var wild := lerpf(1.0, shape[k], smoothstep(0.12, 0.6, absf(sin(a))) if t < 0.1 else 1.0)
			var rough := rng.randf_range(0.9, 1.1) if t > 0.1 else 1.0
			var drop := size.y * t * rng.randf_range(0.8, 1.15) if t > 0.1 else size.y * t
			ring.append(top + lean * t * t + Vector3(way.x * size.x * 0.5 * level[1] * wild * rough, -drop, way.y * size.z * 0.5 * level[1] * wild * rough))
		grid.append(ring)
	for r in levels.size() - 1:
		for k in sides:
			var n := (k + 1) % sides
			var tone := color.darkened(0.3 * float(levels[r][0])).lightened(rng.randf_range(0.0, 0.09))
			if r == 0:
				tone = cap.darkened(rng.randf_range(0.04, 0.12))
			elif r == 1 and rng.randf() < 0.55:
				# Itt-ott rácsordul a moha vagy a hó.
				tone = cap.darkened(rng.randf_range(0.08, 0.16))
			quad(grid[r + 1][n], grid[r + 1][k], grid[r][k], grid[r][n], tone, tone, tone, tone)
	for k in sides:
		var n := (k + 1) % sides
		tri(top, grid[0][n], grid[0][k], cap, cap, cap)
	done()


## Gömbölyded bokor. Az at az alja közepe.
func bush(at: Vector3, size: float, dark: Color, light: Color, rng: RandomNumberGenerator) -> void:
	for i in 5:
		var away := Vector3(rng.randf_range(-0.55, 0.55), rng.randf_range(0.0, 0.3), rng.randf_range(-0.4, 0.4)) * size
		var r := size * rng.randf_range(0.34, 0.52)
		rock(at + away, Vector3(r * 2.0, r * 1.7, r * 2.0), dark.lerp(light, rng.randf_range(0.3, 0.9)), rng, 9, 4)


## Virág a (0, 0, 0) pontból. A kind a formája: 0 = margaréta, 1 = harangvirág-füzér, 2 = pipacs.
func bloom(kind: int, petal: Color, heart: Color, tall: float, rng: RandomNumberGenerator) -> void:
	sway(0.0, tall, tall * 0.08)
	var green := Color(0.4, 0.55, 0.33)
	var tip := Vector3(rng.randf_range(-2, 2), tall, 0)
	tube(PackedVector3Array([Vector3(0, -3, 0), Vector3(tip.x * 0.3, tall * 0.5, 0), tip]), PackedFloat32Array([0.9, 0.8, 0.6]), green.darkened(0.15), green, 3)
	for side: float in [-1.0, 1.0]:
		var root := Vector3(0, tall * 0.18, 0)
		quad(root, root + Vector3(side * 5, 4, 2), root + Vector3(side * 9, 9, 0), root + Vector3(side * 3, 6, -1), green, green, green.lightened(0.12), green)
		quad(root + Vector3(side * 3, 6, -1), root + Vector3(side * 9, 9, 0), root + Vector3(side * 5, 4, 2), root, green, green.lightened(0.12), green, green)
	match kind:
		0:
			for k in 7:
				var a := TAU * k / 7.0
				var out := Vector3(cos(a), sin(a) * 0.9, 0.28)
				var wide := Vector3(-sin(a), cos(a) * 0.9, 0) * 1.7
				quad(tip, tip + out * 3.6 - wide, tip + out * 6.4, tip + out * 3.6 + wide, petal.darkened(0.08), petal, petal, petal)
			rock(tip + Vector3(0, -1.6, 0.8), Vector3(4, 3.2, 3), heart, rng, 6, 2)
		1:
			for k in 6:
				var y := tall * (0.42 + 0.1 * k)
				var side := -1.0 if k % 2 == 0 else 1.0
				var size := 4.8 - k * 0.5
				rock(Vector3(tip.x * y / tall + side * 2.6, y - 1.5, 1.2), Vector3(size, size * 1.25, size), petal.lightened(0.05 * (k % 3)), rng, 6, 2)
		_:
			for k in 4:
				var a := TAU * k / 4.0 + 0.5
				var out := Vector3(cos(a), 0.55, sin(a) * 0.7 + 0.25)
				var wide := Vector3(-sin(a), 0.2, cos(a) * 0.7) * 3.6
				quad(tip, tip + out * 4.4 - wide, tip + out * 6.6, tip + out * 4.4 + wide, petal.darkened(0.2), petal, petal.lightened(0.08), petal)
				quad(tip, tip + out * 4.4 + wide, tip + out * 6.6, tip + out * 4.4 - wide, petal.darkened(0.25), petal.darkened(0.1), petal, petal.darkened(0.1))
			rock(tip + Vector3(0, 0.4, 0), Vector3(2.8, 2.6, 2.8), heart, rng, 6, 2)
	done()
	sway(0, 0, 0)


## Fenyő a (0, 0, 0) ponttól felfelé, rojtos szélű ágsorokkal. A height a magassága.
func spruce(height: float, dark: Color, light: Color, rng: RandomNumberGenerator, bare := 0.14, sides := 12, most := 13) -> void:
	sway(0.0, height, height * 0.014)
	var bark := Color(0.27, 0.19, 0.16)
	tube(PackedVector3Array([Vector3(0, -10, 0), Vector3(0, height * 0.06, 0), Vector3(0, height * 0.9, 0)]),
		PackedFloat32Array([height * 0.036, height * 0.024, height * 0.006]), bark.darkened(0.25), bark, 7)
	var wide := height * rng.randf_range(0.2, 0.25)
	var tiers := clampi(int(height / 30.0), mini(7, most), most)
	for i in tiers:
		var t := float(i) / (tiers - 1)
		var y := height * lerpf(bare, 0.92, pow(t, 0.95))
		var reach := wide * pow(1.0 - t, 0.85) + height * 0.02
		var tall := height * (1.0 - bare) / tiers * lerpf(1.9, 1.5, t)
		var top := Vector3(0, y + tall * 0.75, 0)
		var spin := rng.randf() * TAU
		var glow := dark.lerp(light, 0.15 + 0.6 * t)
		var rim := PackedVector3Array()
		var middle := PackedVector3Array()
		for k in sides * 2:
			var a := spin + TAU * k / (sides * 2)
			# Minden második pont egy ág hegye, a köztes pontok beljebb és feljebb vannak.
			var tip := k % 2 == 0
			var r := reach * (rng.randf_range(0.88, 1.14) if tip else rng.randf_range(0.62, 0.74))
			rim.append(Vector3(cos(a) * r, y - tall * (rng.randf_range(0.16, 0.34) if tip else 0.02), sin(a) * r))
			middle.append(Vector3(cos(a) * r * 0.45, y + tall * 0.22, sin(a) * r * 0.45))
		for k in sides * 2:
			var n := (k + 1) % (sides * 2)
			var edge := glow.lightened(0.12) if k % 2 == 0 else glow
			tri(top, middle[n], middle[k], glow, glow, glow)
			quad(middle[k], middle[n], rim[n], rim[k], glow, glow, edge, edge)
			tri(Vector3(0, y + tall * 0.05, 0), rim[k], rim[n], dark.darkened(0.45), dark.darkened(0.2), dark.darkened(0.2))
		done()
	sway(0, 0, 0)


## Fűcsomó a (0, 0, 0) pontból.
func tuft(tall: float, blades: int, light: Color, dark: Color, rng: RandomNumberGenerator, thin := 1.0, both := true) -> void:
	sway(0.0, tall, tall * 0.1)
	for i in blades:
		var a := rng.randf() * TAU
		var out := Vector3(cos(a), 0, sin(a))
		var root := out * tall * rng.randf_range(0.02, 0.16)
		var tip := root + out * tall * rng.randf_range(0.12, 0.5) + Vector3(0, tall * rng.randf_range(0.6, 1.0), 0)
		var half := Vector3(tall * 0.055 * thin, 0, 0)
		var bend := root.lerp(tip, 0.55) + Vector3(0, tall * 0.1, 0)
		var tone := dark.lerp(light, rng.randf_range(0.4, 1.0))
		quad(root - half * 1.2, root + half * 1.2, bend + half, bend - half, dark, dark, tone, tone)
		tri(bend - half, bend + half, tip, tone, tone, light)
		if not both:
			continue
		# Hátulról is látszik.
		quad(root + half * 1.2, root - half * 1.2, bend - half, bend + half, dark, dark, tone, tone)
		tri(bend + half, bend - half, tip, tone, tone, light)
	done()
	sway(0, 0, 0)


func count() -> int:
	return _points.size() / 3


## Hol tart a pontlista; a puff() innen indulhat.
func points() -> int:
	return _points.size()


## Lomb: a from ponttól a normálokat a függőleges tengelytől kifelé fordítja, így az egész egy tömegnek látszik.
func puff(from: int, amount: float) -> void:
	for i in range(from, _points.size()):
		var out := Vector3(_points[i].x, 0, _points[i].z).normalized() * 0.8 + Vector3(0, 0.6, 0)
		_normals[i] = _normals[i].lerp(out, amount).normalized()


func mesh() -> ArrayMesh:
	done()
	var result := ArrayMesh.new()
	if _points.is_empty():
		return result
	var arrays := []
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX] = _points
	arrays[Mesh.ARRAY_NORMAL] = _normals
	arrays[Mesh.ARRAY_COLOR] = _colors
	arrays[Mesh.ARRAY_TEX_UV] = _uvs
	arrays[Mesh.ARRAY_TEX_UV2] = _cells
	var outs := PackedFloat32Array()
	outs.resize(_outs.size() * 3)
	for i in _outs.size():
		outs[i * 3] = _outs[i].x
		outs[i * 3 + 1] = _outs[i].y
		outs[i * 3 + 2] = _outs[i].z
	arrays[Mesh.ARRAY_CUSTOM0] = outs
	result.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays, [], {}, OUT)
	return result
