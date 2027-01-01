class_name ChargeMark
extends Control
## A gyógyító töltetek nagy, rajzolt száma a flaska mellett: 0X–3X. Kicsiben, pajzsként, a pajzscsík végénél is ez látszik, amíg a pajzs tölt.
## Csak azt rajzolja, amit a PlayerHUD mond neki.

const INK := Color(0.10, 0.05, 0.07)
const LIGHT := Color(1.0, 0.95, 0.84)
const SHADE := Color(0.86, 0.68, 0.46)
# Üresen: a sima pirosnál halványabb.
const EMPTY_LIGHT := Color(0.93, 0.50, 0.47, 0.86)
const EMPTY_SHADE := Color(0.76, 0.33, 0.33, 0.86)
# Ecsetvonások egy 60 × 92-es dobozban; a harmadik szám a vastagság.
const STROKES := {
	"0": [[Vector3(33, 7, 7), Vector3(13, 20, 9), Vector3(7, 48, 10.5), Vector3(14, 76, 9.5), Vector3(31, 86, 8), Vector3(48, 75, 9), Vector3(54, 46, 10), Vector3(47, 18, 8.5), Vector3(30, 8, 6)]],
	"1": [[Vector3(14, 25, 5), Vector3(25, 17, 7), Vector3(35, 6, 8), Vector3(34, 34, 10), Vector3(33, 62, 10.5), Vector3(34, 86, 9)], [Vector3(17, 87, 6), Vector3(34, 85, 8), Vector3(53, 87, 5.5)]],
	"2": [[Vector3(8, 25, 7), Vector3(17, 10, 8), Vector3(35, 7, 9), Vector3(50, 20, 10), Vector3(46, 41, 10), Vector3(27, 61, 9), Vector3(9, 83, 8)], [Vector3(9, 84, 8), Vector3(30, 81, 9.5), Vector3(55, 85, 6)]],
	"3": [[Vector3(10, 18, 6), Vector3(23, 7, 8), Vector3(42, 10, 9), Vector3(48, 25, 9.5), Vector3(40, 39, 8.5), Vector3(25, 44, 6)], [Vector3(26, 43, 6), Vector3(45, 49, 9), Vector3(53, 65, 10.5), Vector3(43, 82, 9.5), Vector3(24, 87, 8), Vector3(7, 76, 6)]],
	"4": [[Vector3(38, 6, 6), Vector3(22, 30, 8), Vector3(6, 58, 8.5), Vector3(30, 58, 8.5), Vector3(56, 56, 6)], [Vector3(40, 34, 7), Vector3(41, 60, 10), Vector3(39, 88, 8)]],
	"5": [[Vector3(50, 8, 6), Vector3(32, 8, 8.5), Vector3(14, 10, 8), Vector3(11, 38, 8)], [Vector3(12, 40, 7), Vector3(32, 36, 9), Vector3(50, 50, 10.5), Vector3(48, 74, 10), Vector3(28, 87, 8.5), Vector3(8, 79, 6)]],
	"6": [[Vector3(46, 8, 6), Vector3(24, 20, 8.5), Vector3(9, 50, 10), Vector3(14, 78, 9.5), Vector3(32, 87, 8.5), Vector3(50, 72, 9.5), Vector3(44, 50, 8.5), Vector3(26, 46, 7), Vector3(11, 60, 5)]],
	"7": [[Vector3(7, 9, 6.5), Vector3(28, 9, 8.5), Vector3(53, 8, 8), Vector3(40, 38, 9.5), Vector3(29, 64, 10), Vector3(24, 88, 8)]],
	"8": [[Vector3(46, 18, 6.5), Vector3(30, 6, 8), Vector3(13, 19, 8.5), Vector3(25, 40, 9), Vector3(46, 58, 9.5), Vector3(46, 79, 9), Vector3(28, 87, 8.5), Vector3(10, 76, 9), Vector3(16, 54, 8.5), Vector3(38, 38, 8), Vector3(47, 20, 6)]],
	"9": [[Vector3(48, 28, 6), Vector3(36, 9, 8), Vector3(16, 14, 9), Vector3(10, 34, 9.5), Vector3(26, 48, 8.5), Vector3(44, 38, 7.5), Vector3(50, 22, 7), Vector3(48, 52, 10), Vector3(36, 86, 8)]],
	"X": [[Vector3(7, 40, 6), Vector3(22, 59, 8.5), Vector3(43, 86, 6.5)], [Vector3(43, 39, 6.5), Vector3(26, 60, 8.5), Vector3(7, 87, 6)]],
}
const FEATHER := 1.1

## Ekkora az eredetihez képest.
var small := 1.0
var _count := 0
var _filling := false
# Visszaszámlálóként: a kiírt idő, és hogy a flaskára (csepp) vonatkozik-e, vagy a pajzsra.
var _clock := ""
var _drop := false
var _share := 0.0
var _pop := 0.0
var _mesh := ArrayMesh.new()
var _points := PackedVector2Array()
var _tones := PackedColorArray()


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	pivot_offset = size * 0.5 if small == 1.0 else Vector2.ZERO
	scale = Vector2.ONE * small
	set_process(false)
	_redo()


## Ennyi töltet van.
func show_count(count: int) -> void:
	if count == _count:
		return
	_count = count
	_jump()


## Visszaszámláló másodpercben (harcban 80-ról, nyugalomban 40-ről): ennyi van hátra (negatív = nincs mit mutatni). Harcba lépve vagy kilépve a jump rándít rajta egyet.
func show_time(seconds: float, drop: bool, jump: bool) -> void:
	var whole := ceili(seconds)
	var words := "" if seconds < 0.0 else str(whole)
	if words != _clock or drop != _drop:
		_clock = words
		_drop = drop
		_redo()
	visible = words != ""
	if jump:
		_jump()


func count() -> int:
	return _count


## Épp a pajzs tölt-e, és hol tart (0..1).
func show_shield(filling: bool, share: float) -> void:
	# Fél százalékonként elég újrarajzolni.
	var step := snappedf(share, 0.005)
	if filling != _filling:
		_filling = filling
		_share = step
		_jump()
	elif filling and step != _share:
		_share = step
		_redo()


func _jump() -> void:
	_pop = 1.0
	_redo()
	set_process(true)


func _process(delta: float) -> void:
	_pop = move_toward(_pop, 0.0, delta * 2.6)
	scale = Vector2.ONE * small * (1.0 + 0.28 * _pop * _pop * cos((1.0 - _pop) * 9.0))
	if _pop == 0.0:
		scale = Vector2.ONE * small
		set_process(false)


func _draw() -> void:
	if _mesh.get_surface_count() > 0:
		draw_mesh(_mesh, null)


func _redo() -> void:
	_points.clear()
	_tones.clear()
	if _clock != "":
		_time()
	elif _filling:
		_shield()
	else:
		var empty := _count <= 0
		for pass_ in 2:
			_sign(str(clampi(_count, 0, 3)), Vector2(4, 8), 1.0, pass_ == 0, empty)
			_sign("X", Vector2(70, 8), 1.0, pass_ == 0, empty)
	_mesh.clear_surfaces()
	var arrays := []
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX] = _points
	arrays[Mesh.ARRAY_COLOR] = _tones
	_mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
	queue_redraw()


func _sign(what: String, at: Vector2, big: float, ink: bool, empty: bool) -> void:
	for stroke: Array in STROKES[what]:
		var line := PackedVector3Array()
		for i in stroke.size() - 1:
			var a: Vector3 = stroke[maxi(i - 1, 0)]
			var b: Vector3 = stroke[i]
			var c: Vector3 = stroke[i + 1]
			var d: Vector3 = stroke[mini(i + 2, stroke.size() - 1)]
			for k in 8:
				line.append(b.cubic_interpolate(c, a, d, k / 8.0))
		line.append(stroke[-1])
		for i in line.size():
			line[i] = Vector3(at.x + line[i].x * big, at.y + line[i].y * big, line[i].z * big * 0.5 + (4.0 if ink else 0.0))
		if ink:
			_ribbon(line, Color(INK, 0.8 if empty else 1.0), Color(INK, 0.8 if empty else 1.0), at.y, 92.0 * big)
		else:
			_ribbon(line, EMPTY_LIGHT if empty else LIGHT, EMPTY_SHADE if empty else SHADE, at.y, 92.0 * big)


# Az idő, előtte egy vércsepp, ha a flaska töltődik.
func _time() -> void:
	for pass_ in 2:
		var x := 0.0
		if _drop:
			var tear := PackedVector2Array()
			var grow := 4.5 if pass_ == 0 else 0.0
			for i in 24:
				var a := TAU * i / 24.0
				var narrow := pow(0.5 - 0.5 * cos(a), 0.62)
				tear.append(Vector2(26.0 + sin(a) * (21.0 + grow) * narrow, 54.0 - cos(a) * (33.0 + grow)))
			if pass_ == 0:
				_fill(tear, INK, INK, 0.0, 100.0)
			else:
				_fill(tear, Color(0.86, 0.12, 0.13), Color(0.46, 0.02, 0.05), 20.0, 68.0)
				_disc(Vector2(19, 66), 4.0, Color(1.0, 0.62, 0.58, 0.9))
			x = 62.0
		for letter in _clock:
			_sign(letter, Vector2(x, 8), 1.0, pass_ == 0, false)
			x += 62.0


# Változó vastagságú ecsetvonás, lágy széllel és kerek végekkel; fentről lefelé sötétedik.
func _ribbon(line: PackedVector3Array, top: Color, low: Color, from: float, tall: float) -> void:
	var rows: Array[PackedVector2Array] = []
	var last := line.size() - 1
	for i in line.size():
		var p := Vector2(line[i].x, line[i].y)
		var way := (Vector2(line[mini(i + 1, last)].x, line[mini(i + 1, last)].y) - Vector2(line[maxi(i - 1, 0)].x, line[maxi(i - 1, 0)].y)).normalized().orthogonal()
		var half := line[i].z
		rows.append(PackedVector2Array([p - way * (half + FEATHER), p - way * half, p + way * half, p + way * (half + FEATHER)]))
	var tone := func(p: Vector2) -> Color: return top.lerp(low, clampf((p.y - from) / tall, 0.0, 1.0))
	for i in last:
		for k in 3:
			var q := [rows[i][k], rows[i][k + 1], rows[i + 1][k + 1], rows[i + 1][k]]
			var soft := [k == 0, k == 2, k == 2, k == 0]
			for j: int in [0, 1, 2, 0, 2, 3]:
				var c: Color = tone.call(q[j])
				_dot(q[j], Color(c, 0.0) if soft[j] else c)
	for end: int in [0, last]:
		var p := Vector2(line[end].x, line[end].y)
		_disc(p, line[end].z, tone.call(p))


func _dot(p: Vector2, c: Color) -> void:
	_points.append(p)
	_tones.append(c)


func _disc(at: Vector2, r: float, c: Color) -> void:
	for i in 14:
		var a := Vector2.from_angle(i * TAU / 14.0)
		var b := Vector2.from_angle((i + 1) * TAU / 14.0)
		for p: Array in [[at, 1], [at + a * r, 1], [at + b * r, 1], [at + a * r, 1], [at + a * (r + FEATHER), 0], [at + b * (r + FEATHER), 0], [at + a * r, 1], [at + b * (r + FEATHER), 0], [at + b * r, 1]]:
			_dot(p[0], c if p[1] == 1 else Color(c, 0.0))


func _fill(shape: PackedVector2Array, top: Color, low: Color, from: float, tall: float) -> void:
	for i in Geometry2D.triangulate_polygon(shape):
		_dot(shape[i], top.lerp(low, clampf((shape[i].y - from) / tall, 0.0, 1.0)))


# Nagyobb a számnál: kovácsolt keretű tükörpajzs, amiben alulról emelkedik a kék fény.
func _shield() -> void:
	var half: Array[Vector3] = [Vector3(0, 8, 0), Vector3(20, 14, 0), Vector3(42, 11, 0), Vector3(45, 40, 0), Vector3(39, 72, 0), Vector3(21, 97, 0), Vector3(0, 112, 0)]
	var right := PackedVector2Array()
	for i in half.size() - 1:
		for k in 8:
			var p := half[i].cubic_interpolate(half[i + 1], half[maxi(i - 1, 0)], half[mini(i + 2, half.size() - 1)], k / 8.0)
			right.append(Vector2(p.x, p.y))
	right.append(Vector2(0, 112))
	var middle := size.x * 0.5
	var shape := PackedVector2Array()
	for p in right:
		shape.append(Vector2(middle + p.x, p.y))
	for i in range(right.size() - 2, 0, -1):
		shape.append(Vector2(middle - right[i].x, right[i].y))
	_fill(shape, Color(0.20, 0.27, 0.36), Color(0.10, 0.13, 0.20), 8.0, 104.0)
	var level := lerpf(112.0, 8.0, _share)
	for part in Geometry2D.intersect_polygons(shape, PackedVector2Array([Vector2(0, level), Vector2(size.x, level), Vector2(size.x, 130), Vector2(0, 130)])):
		_fill(part, Color(0.70, 0.90, 1.0), Color(0.20, 0.46, 0.80), 8.0, 104.0)
	# Törésvonalak: fölfelé haladva forrnak be.
	for crack: Array in [[Vector2(-4, 42), Vector2(-20, 26), Vector2(-40, 20)], [Vector2(-4, 42), Vector2(14, 30), Vector2(22, 12)], [Vector2(-4, 42), Vector2(18, 50), Vector2(43, 46)], [Vector2(-4, 42), Vector2(-16, 62), Vector2(-38, 70)], [Vector2(-4, 42), Vector2(4, 72), Vector2(-3, 108)], [Vector2(4, 72), Vector2(20, 78), Vector2(30, 86)]]:
		var line := PackedVector3Array()
		for p: Vector2 in crack:
			line.append(Vector3(middle + p.x, p.y, 1.0))
		var healed: bool = crack[1].y > level
		_ribbon(line, Color(1, 1, 1, 0.55) if healed else Color(0.03, 0.05, 0.09), Color(1, 1, 1, 0.35) if healed else Color(0.03, 0.05, 0.09), 0.0, 112.0)
	# Ferde csillanás a tükrön.
	for glint: Array in [[-30.0, 7.0], [-17.0, 3.0]]:
		for part in Geometry2D.intersect_polygons(shape, PackedVector2Array([Vector2(middle + glint[0], 0), Vector2(middle + glint[0] + glint[1], 0), Vector2(middle + glint[0] + glint[1] - 34.0, 120), Vector2(middle + glint[0] - 34.0, 120)])):
			_fill(part, Color(1, 1, 1, 0.26), Color(1, 1, 1, 0.04), 8.0, 104.0)
	var rim := PackedVector3Array()
	for i in shape.size() + 1:
		rim.append(Vector3(shape[i % shape.size()].x, shape[i % shape.size()].y, 6.5))
	_ribbon(rim, INK, INK, 0.0, 112.0)
	for i in rim.size():
		rim[i].z = 3.4
	_ribbon(rim, Color(0.86, 0.68, 0.38), Color(0.44, 0.29, 0.17), 8.0, 104.0)
