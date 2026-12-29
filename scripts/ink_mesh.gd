class_name InkMesh
extends RefCounted
## Tájrajzoló: foltokat és tusvonalakat gyűjt, és egyetlen hálóvá rakja össze őket.
## Így egy egész réteg egyszerre rajzolódik ki, és bármekkora képernyőn éles marad.

# A vonalak széle ennyi egységen halványul el, ettől sima.
const SOFT := 0.6

var _points := PackedVector2Array()
var _colors := PackedColorArray()
var _uvs := PackedVector2Array()
var _order := PackedInt32Array()
# Széllengés: a talajtól felfelé ennyi egységet mozdul el a teteje.
var _sway_base := 0.0
var _sway_height := 0.0
var _sway := 0.0
var _phase := 0.0


## A következő foltok a base magasságtól felfelé hajladoznak. sway(0, 0, 0) = mozdulatlan.
func sway(base: float, height: float, amount: float, phase := 0.0) -> void:
	_sway_base = base
	_sway_height = height
	_sway = amount
	_phase = phase


## Kitöltött folt, felülről lefelé átmenő színnel, a szélén vonallal.
func shape(points: PackedVector2Array, top: Color, bottom: Color, line := Color.TRANSPARENT, width := 0.0) -> void:
	var order := Geometry2D.triangulate_polygon(points)
	if order.is_empty():
		return
	var low := INF
	var high := -INF
	for p in points:
		low = minf(low, p.y)
		high = maxf(high, p.y)
	var first := _points.size()
	for p in points:
		_add(p, top.lerp(bottom, (p.y - low) / maxf(1.0, high - low)))
	for i in order:
		_order.append(first + i)
	if width > 0.0:
		stroke(points, width, line, true)
	elif top.a >= 1.0:
		# Vonal nélkül is sima szélt kap.
		stroke(points, 0.4, top.lerp(bottom, 0.5), true)


## Sima szélű vonal. A taper a két végét vékonyítja el, mint az ecset.
func stroke(points: PackedVector2Array, width: float, color: Color, closed := false, taper := false, soft := SOFT) -> void:
	var count := points.size()
	if count < 2:
		return
	var clear := Color(color, 0.0)
	var first := _points.size()
	var rings := count + 1 if closed else count
	for n in rings:
		var i := n % count
		var before := points[(i - 1 + count) % count] if closed or i > 0 else points[i]
		var after := points[(i + 1) % count] if closed or i < count - 1 else points[i]
		var a := (points[i] - before).normalized()
		var b := (after - points[i]).normalized()
		var along := (a + b).normalized() if (a + b).length() > 0.1 else (b if b != Vector2.ZERO else a)
		var out := along.orthogonal()
		# A sarkoknál vastagabb, hogy a vonal ne keskenyedjen el.
		var miter := minf(1.0 / maxf(0.5, absf(out.dot((b if b != Vector2.ZERO else a).orthogonal()))), 2.0)
		var half := width * 0.5 * (sin(PI * (n + 0.6) / (rings + 0.2)) if taper else 1.0)
		var fade := soft if soft == SOFT else soft * half / maxf(0.1, width * 0.5)
		for side: Array in [[-half - fade, clear], [-half, color], [half, color], [half + fade, clear]]:
			_add(points[i] + out * float(side[0]) * miter, side[1])
	for n in rings - 1:
		for k in 3:
			var q := first + n * 4 + k
			_order.append_array([q, q + 1, q + 4, q + 1, q + 5, q + 4])


## Négyszög saroknként megadott színnel, vonal nélkül.
func quad(a: Vector2, b: Vector2, c: Vector2, d: Vector2, ca: Color, cb: Color, cc: Color, cd: Color) -> void:
	var first := _points.size()
	_add(a, ca)
	_add(b, cb)
	_add(c, cc)
	_add(d, cd)
	_order.append_array([first, first + 1, first + 2, first, first + 2, first + 3])


func disc(at: Vector2, radius: float, top: Color, bottom: Color, line := Color.TRANSPARENT, width := 0.0, squash := 1.0) -> void:
	var ring := PackedVector2Array()
	var parts := clampi(int(radius * 1.6), 12, 56)
	for i in parts:
		ring.append(at + Vector2.from_angle(TAU * i / parts) * Vector2(radius, radius * squash))
	shape(ring, top, bottom, line, width)


func mesh() -> ArrayMesh:
	var result := ArrayMesh.new()
	if _order.is_empty():
		return result
	var arrays := []
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX] = _points
	arrays[Mesh.ARRAY_COLOR] = _colors
	arrays[Mesh.ARRAY_TEX_UV] = _uvs
	arrays[Mesh.ARRAY_INDEX] = _order
	result.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays, [], {}, Mesh.ARRAY_FLAG_USE_2D_VERTICES)
	return result


func _add(at: Vector2, color: Color) -> void:
	_points.append(at)
	_colors.append(color)
	var up := clampf((_sway_base - at.y) / _sway_height, 0.0, 1.2) if _sway_height > 0.0 else 0.0
	_uvs.append(Vector2(up * up * _sway, _phase))


## Kézzel húzott hatás: a hosszú éleket feldarabolja, és a pontokat kicsit elmozdítja.
static func wobble(points: PackedVector2Array, amount: float, rng: RandomNumberGenerator, step := 26.0, closed := true) -> PackedVector2Array:
	var result := PackedVector2Array()
	var count := points.size()
	for i in count if closed else count - 1:
		var a := points[i]
		var b := points[(i + 1) % count]
		var parts := maxi(1, int(a.distance_to(b) / step))
		for k in parts:
			var shift := Vector2(rng.randf_range(-amount, amount), rng.randf_range(-amount, amount))
			result.append(a.lerp(b, float(k) / parts) + shift * (0.35 if k == 0 else 1.0))
	if not closed:
		result.append(points[count - 1])
	return result
