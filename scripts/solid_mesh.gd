class_name SolidMesh
extends RefCounted
## Térbeli formákat gyűjt egyetlen hálóba: dobozt, csövet, sziklát, talajt.
## Mértékegység: a pálya képpontja, felfelé pozitív magassággal, a néző felé pozitív mélységgel.
## A csúcsok színe a felület színe; az UV.x a széllengés mértéke.

# A sarkoknál is folytonos normál: ezzel nő ki a körvonal a formából.
# Ennyi sarokpont alatt nem éri meg szeletelni.
const SLICED_FROM := 9000
# Ennyi háromszög fölött képpontonként már sűrűbben szeletel.
const DENSE := 3.0
# A háromszögek fajtái: szemből látszhat, hátulról látszhat (a körvonalhoz), árnyékot vet.
const FRONT := 1
const BACK := 2
const CASTS := 4
# Csak a körvonalhoz és az árnyékhoz kell, a képen nem.
const UNSEEN := 8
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
# Háromszögenként: FRONT, BACK, CASTS.
var _kinds := PackedByteArray()
# A következő formák vetnek-e árnyékot. Az apró, felületre simuló részletekhez nem kell.
var casts := true
# A következő lapok csak a körvonalhoz kellenek.
var outline_only := false
# Kell-e fedél a következő csövek elejére és végére; ami földben vagy törzsben végződik, annak nem.
var caps := Vector2i.ONE
var _cell := Vector2.ZERO
var _flutter := Vector2.ZERO

# A következő formák felülete; a rajzát a land.gdshader teszi rá (assets/world/feluletek.png).
# A GROUND és a CRAG a helyéből számolja a rajzát, ezeknek nem kell hely a lapon.
enum Stuff { SMOOTH, PLASTER, WOOD, STONE, GROUND, CRAG }
var stuff := Stuff.SMOOTH
# A következő formák ezzel elmozdítva és elfordítva kerülnek a helyükre.
var place := Transform3D.IDENTITY:
	set(value):
		place = value
		_mirrored = value.basis.determinant() < 0.0
# Tükrözött helyen a háromszögek körüljárása is megfordul.
var _mirrored := false
# Merre fut a fa erezete.
var _grain := Vector3.UP

# Az ablakok üvege és a fényudvarok külön hálóba kerülnek, mert más anyaguk van; put() teszi ki őket.
var glass: SolidMesh
var halo: SolidMesh
# A rajta lefolyó esővíz; ha nincs, a házak nem kapnak ereszcsatornát.
var water: RoofWater
# A következő ablakok mikor gyulladnak ki és alszanak el (óra, déltől számolva: 12..36).
var lights := Vector2(18.8, 23.0)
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
	var turned := place.basis * normal
	_kinds.append((_kind(turned) & ~FRONT | UNSEEN if outline_only else _kind(turned)) | (CASTS if casts else 0))
	for pair: Array in ([[a, ca], [b, cb], [c, cc]] if _mirrored else [[a, ca], [c, cc], [b, cb]]):
		var at: Vector3 = pair[0]
		_points.append(place * at)
		_colors.append(pair[1])
		_normals.append(turned)
		_outs.append(turned)
		var up := clampf((at.y - _sway_base) / _sway_height, 0.0, 1.2) if _sway_height > 0.0 else 0.0
		_uvs.append(Vector2(up * up * _sway, stuff))
		_cells.append(_cell if stuff == Stuff.SMOOTH or stuff >= Stuff.GROUND else _on_surface(at, normal))


# Szemből, hátulról vagy mindkettőről látszhat-e egy lap. A kamera mindig szemből néz; a képernyő legszélén is
# legfeljebb ennyire látszik oldalról (a 21:9-es kijelzőn is), fölülről és alulról.
static func _kind(normal: Vector3) -> int:
	var side := absf(normal.x) * 0.76
	return ((FRONT if normal.z + side + maxf(normal.y * 0.5, normal.y * -0.22) > 0.0 else 0)
		| (BACK if -normal.z + side + maxf(normal.y * -0.5, normal.y * 0.22) > 0.0 else 0))


# Hol van a pont a felület rajzán, képpontban: fánál az erezet mentén, egyébként a lap síkjában.
func _on_surface(at: Vector3, normal: Vector3) -> Vector2:
	if stuff == Stuff.WOOD:
		var along := _grain
		if absf(normal.dot(along)) > 0.9:
			# Bütü: a végén nincs hosszanti erezet.
			along = normal.cross(Vector3.UP if absf(normal.y) < 0.9 else Vector3.RIGHT).normalized()
		return Vector2(at.dot(along), at.dot(along.cross(normal).normalized()))
	if absf(normal.x) > absf(normal.z) and absf(normal.x) > absf(normal.y):
		return Vector2(at.z, at.y)
	return Vector2(at.x, at.y) if absf(normal.z) >= absf(normal.y) else Vector2(at.x, at.z)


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


## Négyszög, amelyik biztosan az out felé néz, bármilyen sorrendben jönnek a sarkai körben. A from az a-b él, a to a c-d él színe.
func face(a: Vector3, b: Vector3, c: Vector3, d: Vector3, out: Vector3, from: Color, to: Color) -> void:
	if (b - a).cross(c - a).dot(out) + (c - a).cross(d - a).dot(out) >= 0.0:
		quad(a, b, c, d, from, from, to, to)
	else:
		quad(b, a, d, c, from, from, to, to)


## Négyszögletes gerenda két pont között, bármilyen irányban.
func beam(from: Vector3, to: Vector3, thick: float, top: Color, bottom: Color) -> void:
	var along := (to - from).normalized()
	var side := along.cross(Vector3.BACK if absf(along.z) < 0.9 else Vector3.UP).normalized()
	box(from, Vector3(thick, from.distance_to(to), thick), top, bottom, Basis(side, along, side.cross(along)))


## Lezárja az eddigi formát: a közös pontjaiban kiszámolja a folytonos normálokat.
func done() -> void:
	var sums := {}
	# Mely sarkokhoz ér olyan lap, ami szemből látszhat.
	var shown := {}
	var known := _kinds.size() * 3 == _points.size()
	var keys: Array[Vector3i] = []
	keys.resize(_points.size() - _part)
	for i in keys.size():
		var key := Vector3i((_points[_part + i] * 8.0).round())
		keys[i] = key
		sums[key] = sums.get(key, Vector3.ZERO) + _normals[_part + i]
		if known and _kinds[(_part + i) / 3] & FRONT:
			shown[key] = true
	for i in keys.size():
		var at := _part + i
		var normal: Vector3 = sums[keys[i]]
		normal = normal.normalized() if normal.length_squared() > 0.0001 else _normals[at]
		_outs[at] = normal
		if smooth:
			_normals[at] = normal
	# A körvonal a hátsó lapokból nő ki, de csak a forma szélén látszik: ami a háta közepén van, azt a teste eltakarja.
	if known:
		for i in range(0, keys.size(), 3):
			if not (shown.has(keys[i]) or shown.has(keys[i + 1]) or shown.has(keys[i + 2])):
				_kinds[(_part + i) / 3] &= ~BACK
	_part = _points.size()


## Doboz: az at az alja közepe, a size (szélesség, magasság, mélység). A top és a bottom a felső és alsó színe.
func box(at: Vector3, size: Vector3, top: Color, bottom: Color, turn := Basis.IDENTITY) -> void:
	var p: Array[Vector3] = []
	_grain = (turn.x if size.x >= maxf(size.y, size.z) else (turn.y if size.y >= size.z else turn.z)).normalized()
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
	_grain = Vector3.UP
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
	_grain = (line[last] - line[0]).normalized()
	for i in last:
		var ca := from.lerp(to, float(i) / last)
		var cb := from.lerp(to, float(i + 1) / last)
		for k in sides:
			var n := (k + 1) % sides
			quad(rings[i][k], rings[i][n], rings[i + 1][n], rings[i + 1][k], ca, ca, cb, cb)
	for k in sides:
		var n := (k + 1) % sides
		if caps.x:
			tri(line[0], rings[0][n], rings[0][k], from, from, from)
		if caps.y:
			tri(line[last], rings[last][k], rings[last][n], to, to, to)
	done()


## Gömbölyded forma. Az at a közepe.
func ball(at: Vector3, size: Vector3, color: Color, sides := 8, rows := 5) -> void:
	var dark := color.darkened(0.22)
	var light := color.lightened(0.08)
	for r in rows:
		for k in sides:
			var corners: Array[Vector3] = []
			for part: Vector2 in [Vector2(k, r), Vector2(k + 1, r), Vector2(k + 1, r + 1), Vector2(k, r + 1)]:
				var a := TAU * part.x / sides
				var b := PI * part.y / rows
				corners.append(at + Vector3(cos(a) * sin(b) * size.x, -cos(b) * size.y, sin(a) * sin(b) * size.z) * 0.5)
			var low := dark.lerp(light, float(r) / rows)
			var high := dark.lerp(light, float(r + 1) / rows)
			tri(corners[0], corners[2], corners[1], low, high, low)
			tri(corners[0], corners[3], corners[2], low, high, high)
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


## Leveles bokor a (0, 0, 0) pontból. A bears: "" = csak zöld, "flower" = néhány virág, "berry" = pár apró bogyócsomó.
func shrub(size: float, dark: Color, light: Color, bears: String, rng: RandomNumberGenerator) -> void:
	sway(0.0, size * 1.6, 1.0)
	var lumps: Array = []
	for i in 6:
		var a := TAU * i / 6.0 + rng.randf_range(-0.3, 0.3)
		var away := Vector3(cos(a) * 0.52, rng.randf_range(0.16, 0.4), sin(a) * 0.4) if i > 0 else Vector3(0, 0.55, 0)
		lumps.append([away * size, size * rng.randf_range(0.4, 0.52)])
	for lump: Array in lumps:
		var r: float = lump[1] * 0.86
		rock((lump[0] as Vector3) - Vector3(0, r * 0.8, 0), Vector3(r * 2.0, r * 1.8, r * 2.0), dark, rng, 6, 2)
	# Kis hegyes levelek a gömbökön, a tetején világosabbak.
	var skin: Array = []
	for i in 120:
		var lump: Array = lumps[i % lumps.size()]
		var a := rng.randf_range(-0.5, PI + 0.5)
		var lift := rng.randf_range(-0.35, 1.35)
		var out := Vector3(cos(a) * cos(lift), sin(lift), sin(a) * cos(lift))
		var at: Vector3 = lump[0] + out * float(lump[1]) * 0.9
		if at.y < 1.0:
			continue
		var hidden := false
		for other: Array in lumps:
			hidden = hidden or (other != lump and at.distance_to(other[0]) < float(other[1]) * 0.84)
		if hidden:
			continue
		skin.append([at, out])
		var along := (out * 0.55 + Vector3(rng.randf_range(-0.7, 0.7), rng.randf_range(-0.5, 0.5), rng.randf_range(-0.2, 0.5))).normalized()
		var side := along.cross(out).normalized() * size * 0.1
		var long := along * size * rng.randf_range(0.26, 0.36)
		var tone := dark.lerp(light, clampf(0.35 + 0.6 * at.y / size + rng.randf_range(-0.15, 0.15), 0.0, 1.1))
		var middle := at + long * 0.45 + out * size * 0.05
		for flip: float in [1.0, -1.0]:
			tri(at, middle + side * flip, at + long, tone.darkened(0.18), tone, tone.lightened(0.1))
			tri(at, at + long, middle - side * flip, tone.darkened(0.18), tone.lightened(0.1), tone)
	if bears == "flower":
		for i in 7:
			var seat: Array = skin[(i * 13 + 5) % skin.size()]
			var out: Vector3 = seat[1]
			if out.z < 0.1:
				continue
			var x := out.cross(Vector3.UP).normalized()
			var y := x.cross(out)
			var at: Vector3 = seat[0] + out * size * 0.14
			for k in 5:
				var a := TAU * k / 5.0
				var way := x * cos(a) + y * sin(a)
				var wide := (x * -sin(a) + y * cos(a)) * size * 0.05
				quad(at, at + way * size * 0.08 + wide, at + way * size * 0.15, at + way * size * 0.08 - wide, Color(0.93, 0.78, 0.8), Color(0.97, 0.9, 0.9), Color(0.98, 0.94, 0.93), Color(0.97, 0.9, 0.9))
			rock(at + out * size * 0.02 - Vector3(0, size * 0.03, 0), Vector3.ONE * size * 0.065, Color(0.96, 0.8, 0.42), rng, 5, 2)
	elif bears == "berry":
		for i in 4:
			var seat: Array = skin[(i * 17 + 3) % skin.size()]
			for k in 3:
				var at: Vector3 = seat[0] + (seat[1] as Vector3) * size * 0.12 + Vector3(cos(k * 2.1) * 0.07, sin(k * 2.1) * 0.06 - 0.06, 0.03) * size
				rock(at, Vector3.ONE * size * 0.085, Color(0.74, 0.24, 0.24), rng, 6, 2)
	done()
	sway(0, 0, 0)


## Virág a (0, 0, 0) pontból. A kind a formája: 0 = margaréta, 1 = harangvirág-füzér, 2 = pipacs.
func bloom(kind: int, petal: Color, heart: Color, tall: float, rng: RandomNumberGenerator, far := false) -> void:
	sway(0.0, tall, tall * 0.08)
	var green := Color(0.4, 0.55, 0.33)
	var tip := Vector3(rng.randf_range(-2, 2), tall, 0)
	# A szár és a levelek szemből nézve laposak is lehetnek: a kamera sosem kerül mögéjük.
	face(Vector3(-0.9, -3, 0), Vector3(0.9, -3, 0), tip + Vector3(0.6, 0, 0), tip - Vector3(0.6, 0, 0), Vector3.BACK, green.darkened(0.15), green)
	for side: float in ([] if far else [-1.0, 1.0]):
		var root := Vector3(0, tall * 0.18, 0)
		quad(root, root + Vector3(side * 5, 4, 2), root + Vector3(side * 9, 9, 0), root + Vector3(side * 3, 6, -1), green, green, green.lightened(0.12), green)
	match kind:
		0:
			for k in 7:
				var a := TAU * k / 7.0
				var out := Vector3(cos(a), sin(a) * 0.9, 0.28)
				var wide := Vector3(-sin(a), cos(a) * 0.9, 0) * 1.7
				quad(tip, tip + out * 3.6 - wide, tip + out * 6.4, tip + out * 3.6 + wide, petal.darkened(0.08), petal, petal, petal)
			_heart(tip + Vector3(0, 0, 1.6), 2.0, heart, rng, 0.8, far)
		1:
			for k in 6:
				var y := tall * (0.42 + 0.1 * k)
				var side := -1.0 if k % 2 == 0 else 1.0
				var size := 4.8 - k * 0.5
				_heart(Vector3(tip.x * y / tall + side * 2.6, y - 1.5 + size * 0.6, 2.4), size * 0.56, petal.lightened(0.05 * (k % 3)), rng, 1.25, far)
		_:
			for k in 4:
				var a := TAU * k / 4.0 + 0.5
				var out := Vector3(cos(a), 0.55, sin(a) * 0.7 + 0.25)
				var wide := Vector3(-sin(a), 0.2, cos(a) * 0.7) * 3.6
				quad(tip, tip + out * 4.4 - wide, tip + out * 6.6, tip + out * 4.4 + wide, petal.darkened(0.2), petal, petal.lightened(0.08), petal)
				quad(tip, tip + out * 4.4 + wide, tip + out * 6.6, tip + out * 4.4 - wide, petal.darkened(0.25), petal.darkened(0.1), petal, petal.darkened(0.1))
			_heart(tip + Vector3(0, 1.7, 1.4), 1.4, heart, rng, 0.8, far)
	done()
	sway(0, 0, 0)


# Kis domború, szembenéző ötszög (virág közepe, harang): alul sötétebb, a közepe előreáll.
func _heart(at: Vector3, size: float, color: Color, rng: RandomNumberGenerator, tall := 0.8, far := false) -> void:
	# Ennyi véletlenszámot használt el a régi, kidolgozott forma; így a pályán minden a helyén marad.
	for i in 36:
		rng.randf()
	if far:
		# Messziről pár képpont: egy csúcsára állított rombusz.
		var side := Vector3(size * 1.1, 0, 0)
		var up := Vector3(0, size * tall * 1.1, 0)
		quad(at - up, at + side, at + up, at - side, color.darkened(0.32), color.darkened(0.12), color.darkened(0.02), color.darkened(0.12))
		return
	var middle := at + Vector3(0, 0, size * 0.7)
	for k in 5:
		var a := TAU * k / 5.0 + 0.3
		var b := TAU * (k + 1) / 5.0 + 0.3
		var low := at + Vector3(cos(a) * size, sin(a) * size * tall, 0)
		var next := at + Vector3(cos(b) * size, sin(b) * size * tall, 0)
		tri(middle, low, next, color.lightened(0.08), color.darkened(0.2 - 0.18 * sin(a)), color.darkened(0.2 - 0.18 * sin(b)))


## Fenyő a (0, 0, 0) ponttól felfelé, rojtos szélű ágsorokkal. A height a magassága. A shade_only csak árnyékot vet:
## annak nem kell alja, mert a nap mindig fölülről süt.
func spruce(height: float, dark: Color, light: Color, rng: RandomNumberGenerator, bare := 0.14, sides := 12, most := 13, shade_only := false) -> void:
	sway(0.0, height, height * 0.014)
	var bark := Color(0.27, 0.19, 0.16)
	tube(PackedVector3Array([Vector3(0, -10, 0), Vector3(0, height * 0.06, 0), Vector3(0, height * 0.9, 0)]),
		PackedFloat32Array([height * 0.036, height * 0.024, height * 0.006]), bark.darkened(0.25), bark, 7)
	var wide := height * rng.randf_range(0.2, 0.25)
	var tiers := _tiers(height, most)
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
			if not shade_only:
				tri(Vector3(0, y + tall * 0.05, 0), rim[k], rim[n], dark.darkened(0.45), dark.darkened(0.2), dark.darkened(0.2))
		done()
	sway(0, 0, 0)


static func _tiers(height: float, most: int) -> int:
	return clampi(int(height / 30.0), mini(7, most), most)


## Annyi véletlenszámot húz, amennyit a spruce() kérne, de nem épít semmit.
static func spruce_dice(height: float, rng: RandomNumberGenerator, sides := 12, most := 13) -> void:
	rng.randf_range(0.2, 0.25)
	for i in _tiers(height, most):
		rng.randf()
		for k in sides * 3:
			rng.randf_range(0.0, 1.0)


## Fűcsomó a (0, 0, 0) pontból. A far = messziről látszik: a szálai egyetlen háromszögből állnak.
func tuft(tall: float, blades: int, light: Color, dark: Color, rng: RandomNumberGenerator, thin := 1.0, far := false) -> void:
	sway(0.0, tall, tall * 0.1)
	for i in blades:
		var a := rng.randf() * TAU
		var out := Vector3(cos(a), 0, sin(a))
		var root := out * tall * rng.randf_range(0.02, 0.16)
		var tip := root + out * tall * rng.randf_range(0.12, 0.5) + Vector3(0, tall * rng.randf_range(0.6, 1.0), 0)
		var half := Vector3(tall * 0.055 * thin, 0, 0)
		var bend := root.lerp(tip, 0.55) + Vector3(0, tall * 0.1, 0)
		var tone := dark.lerp(light, rng.randf_range(0.4, 1.0))
		if far:
			tri(root - half * 1.2, root + half * 1.2, tip + half * (-0.25 if out.x > 0.0 else 0.25), dark, dark, light)
			continue
		# A hajlás felé eső élén törik meg, így két háromszög is íves szálat ad.
		if out.x > 0.0:
			tri(root - half * 1.2, root + half * 1.2, bend - half * 0.9, dark, dark, tone)
			tri(root + half * 1.2, tip, bend - half * 0.9, dark, light, tone)
		else:
			tri(root - half * 1.2, root + half * 1.2, bend + half * 0.9, dark, dark, tone)
			tri(root - half * 1.2, bend + half * 0.9, tip, dark, tone, light)
	done()
	sway(0, 0, 0)


## Üvegtábla egy domború sokszögből, a z síkban. A glow a fényudvar ereje, 0 = nincs.
func pane(face: PackedVector2Array, z: float, own: float, glow := 0.3) -> void:
	if glass == null:
		glass = SolidMesh.new()
		halo = SolidMesh.new()
	var low := face[0]
	var high := face[0]
	for p in face:
		low = low.min(p)
		high = high.max(p)
	var size := high - low
	var tone := Color(lights.x / 48.0, lights.y / 48.0, own)
	for i in range(1, face.size() - 1):
		for p: Vector2 in [face[0], face[i + 1], face[i]]:
			var at := (p - low) / size
			glass._corner(Vector3(p.x, p.y, z), tone, at, Vector3(size.x, size.y, 0))
	if glow > 0.0:
		var middle := (low + high) * 0.5
		var reach := size * 0.5 + Vector2.ONE * 34.0
		shine(Vector3(middle.x, middle.y, z + 5.0), Vector3(reach.x, 0, 0), Vector3(0, reach.y, 0), glow)


## Fényfolt az at körül, a két féltengelye a side és az up.
func shine(at: Vector3, side: Vector3, up: Vector3, glow: float) -> void:
	if halo == null:
		glass = SolidMesh.new()
		halo = SolidMesh.new()
	var tone := Color(lights.x / 48.0, lights.y / 48.0, glow)
	for p: Vector2 in [Vector2(-1, -1), Vector2(1, 1), Vector2(1, -1), Vector2(-1, -1), Vector2(-1, 1), Vector2(1, 1)]:
		halo._corner(at + side * p.x + up * p.y, tone, p * 0.5 + Vector2(0.5, 0.5), Vector3.ZERO)


func _corner(at: Vector3, tone: Color, where: Vector2, extra: Vector3) -> void:
	_points.append(at)
	_colors.append(tone)
	_normals.append(Vector3.BACK)
	_outs.append(extra)
	_uvs.append(Vector2.ZERO)
	_cells.append(where)
	_part = _points.size()


func count() -> int:
	return _points.size() / 3


## A befoglaló doboza.
func box_around() -> AABB:
	var low := _points[0]
	var high := low
	for p in _points:
		low = low.min(p)
		high = high.max(p)
	return AABB(low, high - low)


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
	return _surface(_arrays())


## Ugyanaz a háló függőleges szeletekre bontva, hogy a képernyőn kívüli részt ne kelljen kirajzolni. A width a
## szeletek szélessége; a sűrű hálóké feleakkora. Szeletenként három háló: [ami szemből látszhat, ami a körvonalhoz kell,
## ami árnyékot vet]. Ahol a kamera mindig szemből néz (facing), ott kimarad, ami sosem fordulhat felé, és amit a
## hidden(pont) szerint sehonnan nem látni; a kép így is ugyanaz.
func slices(width: float, facing: bool, hidden := Callable()) -> Array[Array]:
	done()
	var arrays := _arrays()
	var count := _points.size() / 3
	var known := _kinds.size() == count
	var parts := {}
	var whole := _points.size() < SLICED_FROM
	if not whole:
		var from := INF
		var to := -INF
		for i in range(0, _points.size(), 30):
			from = minf(from, _points[i].x)
			to = maxf(to, _points[i].x)
		if count > DENSE * (to - from):
			width *= 0.5
	for i in count:
		var a := _points[i * 3]
		var b := _points[i * 3 + 1]
		var c := _points[i * 3 + 2]
		var key := 0 if whole else floori((a.x + b.x + c.x) / 3.0 / width)
		if not parts.has(key):
			parts[key] = [PackedInt32Array(), PackedInt32Array(), PackedInt32Array()]
		var kind: int = _kinds[i] if known else FRONT | BACK | CASTS
		if not facing:
			kind |= FRONT | BACK
		elif hidden.is_valid() and kind & (FRONT | BACK) and hidden.call(a, b, c):
			kind &= CASTS
		var lists: Array = parts[key]
		for which in 3:
			if kind & (1 << which):
				lists[which].append(i)
	var made: Array[Array] = []
	for lists: Array in parts.values():
		made.append([_picked(arrays, lists[0]), _picked(arrays, lists[1]), _picked(arrays, lists[2])])
	return made


## Csak azok a lapok, amik legfeljebb turn szöggel elfordítva is látszhatnak szemből. A line = a körvonalé: amik hátulról.
func front(turn: float, line := false) -> ArrayMesh:
	done()
	# A képernyő szélén ennyire oldalról látszanak a dolgok.
	var side := tan(minf(turn + 0.65, 1.5))
	var steep := 1.0 + side * 0.4
	var known := _kinds.size() * 3 == _points.size()
	var kept := PackedInt32Array()
	# Mely sarkokhoz ér olyan lap, ami szemből látszhat: a körvonal csak ezek mellett bújik elő.
	var shown := {}
	for i in _points.size() / 3:
		var normal := (_points[i * 3 + 2] - _points[i * 3]).cross(_points[i * 3 + 1] - _points[i * 3]).normalized()
		if line:
			if normal.z + absf(normal.x) * side + maxf(normal.y * 0.5, normal.y * -0.22) * steep > 0.0:
				for k in 3:
					shown[Vector3i((_points[i * 3 + k] * 8.0).round())] = true
			normal = -normal
		elif known and _kinds[i] & UNSEEN:
			continue
		if normal.z + absf(normal.x) * side + maxf(normal.y * 0.5, normal.y * -0.22) * steep > 0.0:
			kept.append(i)
	if line:
		kept = PackedInt32Array(Array(kept).filter(func(i: int) -> bool:
			return range(3).any(func(k: int) -> bool: return shown.has(Vector3i((_points[i * 3 + k] * 8.0).round())))))
	var some := _picked(_arrays(), kept)
	return some if some != null else ArrayMesh.new()


## Kiveszi a megjelölt (háromszögenként egy bit) háromszögeket egy rajzolt lapokból álló hálóból.
func drop(marks: PackedByteArray) -> void:
	var count := _points.size() / 3
	if marks.size() != (count + 7) / 8:
		return
	var kept := 0
	for i in count:
		if marks[i / 8] & (1 << (i % 8)):
			continue
		if kept < i:
			for k in 3:
				_points[kept * 3 + k] = _points[i * 3 + k]
				_normals[kept * 3 + k] = _normals[i * 3 + k]
				_colors[kept * 3 + k] = _colors[i * 3 + k]
				_uvs[kept * 3 + k] = _uvs[i * 3 + k]
				_outs[kept * 3 + k] = _outs[i * 3 + k]
				_cells[kept * 3 + k] = _cells[i * 3 + k]
		kept += 1
	for list: Variant in [_points, _normals, _colors, _uvs, _outs, _cells]:
		list.resize(kept * 3)
	_kinds.clear()
	_part = kept * 3


## Hozzáteszi egy másik háló másolatát a megadott helyen. Csak mozdulatlan, rajzlap nélküli formákhoz.
func copy(other: SolidMesh, at: Transform3D) -> void:
	other.done()
	done()
	var from := _points.size()
	_points.append_array(at * other._points)
	_colors.append_array(other._colors)
	_uvs.append_array(other._uvs)
	_cells.append_array(other._cells)
	var turn := Transform3D(at.basis.inverse().transposed(), Vector3.ZERO)
	_normals.append_array(turn * other._normals)
	_outs.append_array(turn * other._outs)
	var shown := {}
	for i in range(from, _points.size(), 3):
		var kind := _kind((_points[i + 2] - _points[i]).cross(_points[i + 1] - _points[i]).normalized())
		var own := other._kinds[(i - from) / 3] & UNSEEN
		_kinds.append((kind & ~FRONT if own else kind) | own | (CASTS if casts else 0))
		for k in 3:
			_normals[i + k] = _normals[i + k].normalized()
			if kind & FRONT:
				shown[Vector3i((_points[i + k] * 8.0).round())] = true
	for i in range(from, _points.size(), 3):
		if not range(3).any(func(k: int) -> bool: return shown.has(Vector3i((_points[i + k] * 8.0).round()))):
			_kinds[i / 3] &= ~BACK
	_part = _points.size()


# A felsorolt háromszögekből álló háló.
static func _picked(arrays: Array, which: PackedInt32Array) -> ArrayMesh:
	if which.is_empty():
		return null
	var some := []
	some.resize(Mesh.ARRAY_MAX)
	for kind in arrays.size():
		if arrays[kind] != null:
			some[kind] = arrays[kind].slice(0, 0)
	# Az egymás utáni háromszögeket egyben másolja.
	var begun := 0
	for i in range(1, which.size() + 1):
		if i < which.size() and which[i] == which[i - 1] + 1:
			continue
		for kind in arrays.size():
			if arrays[kind] != null:
				var step := 9 if kind == Mesh.ARRAY_CUSTOM0 else 3
				some[kind].append_array(arrays[kind].slice(which[begun] * step, (which[i - 1] + 1) * step))
		begun = i
	return _surface(some)


# Az egyforma sarokpontokat összevonja, így a videókártyának kevesebbet kell számolnia; a kép nem változik.
static func _surface(arrays: Array) -> ArrayMesh:
	var result := ArrayMesh.new()
	if arrays[Mesh.ARRAY_VERTEX] == null or arrays[Mesh.ARRAY_VERTEX].is_empty():
		return result
	var tool := SurfaceTool.new()
	tool.create_from_arrays(arrays, Mesh.PRIMITIVE_TRIANGLES)
	tool.index()
	tool.optimize_indices_for_cache()
	result.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, tool.commit_to_arrays(), [], {}, OUT)
	return result


func _arrays() -> Array:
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
	return arrays
