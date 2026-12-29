class_name Landscape
extends RefCounted
## Térbeli talaj a pálya járható vonalából. A vonal pontjai a pálya képpontjai (lefelé nőnek).
## A járható sáv z = -45 és 45 között pontosan a vonalon fut, kijjebb egyre egyenetlenebb.

const FRONT := 90.0
const FLAT := 45.0

var line := PackedVector2Array()
# Milyen színű a felszín egy pontja: (pont, normál) -> Color
var paint: Callable
# Ennyire tolódnak el a sziklalapok sarkai, hogy ne legyen rácsos a fal.
var jitter := 70.0
# Hol legyen szögletes, laponként egyszínű a felszín: (pont) -> bool
var facets := func(_at: Vector3) -> bool: return false
# Hol legyen egyenes az elülső perem: (x) -> 0..1
var calm := func(_x: float) -> float: return 0.0
# Az éppen festett pont mélysége a felszín alatt (csak a talaj elejénél).
var under := 0.0
var _noise := FastNoiseLite.new()


func _init(points: PackedVector2Array, painter: Callable, start := 11) -> void:
	line = points
	paint = painter
	_noise.seed = start
	_noise.frequency = 0.006
	_noise.fractal_octaves = 3


func rough(x: float, y: float, z: float) -> float:
	return _noise.get_noise_3d(x, y, z)


## Hol ér véget elöl a járható sáv: kanyargó, nem egyenes vonal. A calm szerint egyenesedik ki (például a víznél).
func lip(x: float, y: float) -> float:
	return FRONT + (rough(x * 2.2, y * 2.2, 700.0) * 46.0 - 6.0) * (1.0 - float(calm.call(x)))


## A járható vonal kihúzva a mélybe: talaj, lejtő, sziklafal egyben.
func strip(ink: SolidMesh, from: int, to: int, back: float, step := 46.0) -> void:
	var depths := PackedFloat32Array([FRONT, FLAT, 0.0, -FLAT])
	var z := -FLAT
	while z > back + 1.0:
		z = maxf(back, z - 70.0)
		depths.append(z)
	var rows: Array[PackedVector3Array] = []
	for i in range(from, to):
		var a := line[i]
		var b := line[i + 1]
		var parts := maxi(1, int(a.distance_to(b) / step))
		for k in parts + (1 if i == to - 1 else 0):
			var p := a.lerp(b, float(k) / parts)
			var out := (b - a).orthogonal().normalized()
			var row := PackedVector3Array()
			for d in depths:
				var wild := maxf(0.0, absf(d) - FLAT)
				# A két végén pontosan illeszkedik a szomszéd szakaszhoz.
				var last := (i == from and k == 0) or (i == to - 1 and k == parts)
				var shift := rough(p.x, p.y, d) * minf(26.0, wild * 0.22) if d < 0.0 and not last else 0.0
				row.append(Vector3(p.x + out.x * shift, -(p.y + out.y * shift), lip(p.x, p.y) if d == FRONT else d))
			rows.append(row)
	for i in rows.size() - 1:
		for k in depths.size() - 1:
			var a := rows[i][k]
			var b := rows[i + 1][k]
			var c := rows[i + 1][k + 1]
			var d := rows[i][k + 1]
			var normal := (b - a).cross(d - a).normalized()
			under = 0.0
			if facets.call(a):
				var tone: Color = paint.call((a + c) * 0.5, normal)
				ink.quad(a, b, c, d, tone, tone, tone, tone)
			else:
				ink.quad(a, b, c, d, paint.call(a, normal), paint.call(b, normal), paint.call(c, normal), paint.call(d, normal))
	ink.done()


## A talaj elülső oldala: a vonaltól lefelé, a néző felé kidomborodva.
func front(ink: SolidMesh, from: int, to: int, deep: float, bulge: Callable, step := 46.0) -> void:
	var offsets := PackedFloat32Array([0.0, 5.0, 18.0, 44.0, 84.0, 134.0, 194.0, 264.0, 344.0, 434.0, 534.0, 644.0])
	while offsets[offsets.size() - 1] < 5400.0:
		offsets.append(offsets[offsets.size() - 1] + 120.0)
	var before := PackedVector3Array()
	for i in range(from, to):
		var a := line[i]
		var b := line[i + 1]
		if b.x - a.x < 0.5:
			before = PackedVector3Array()
			continue
		# Ugyanott vannak a pontjai, mint a járható sávnak, így nem marad rés köztük.
		var parts := maxi(1, int(a.distance_to(b) / step))
		for k in parts + 1:
			var p := a.lerp(b, float(k) / parts)
			var column := PackedVector3Array()
			for n in offsets.size():
				var y := p.y + offsets[n]
				var ended := y >= deep
				y = minf(y, deep)
				var edge := lip(p.x, p.y)
				var z := edge
				if n > 0:
					z += float(bulge.call(Vector2(p.x, y)))
					z += rough(p.x, y, 400.0) * minf(30.0, (z - edge) * 0.35)
					# Lekerekített szél: a gyep egy kicsit előrebukik, mielőtt lefut.
					z += minf(offsets[n], 10.0) * 0.9 * (1.0 - float(calm.call(p.x)))
				var spread := jitter * smoothstep(100.0, 300.0, offsets[n]) if facets.call(Vector3(p.x, -y, z)) else 0.0
				column.append(Vector3(p.x + rough(p.x * 7.0, y * 7.0, 90.0) * spread, -y + rough(p.x * 7.0, y * 7.0, 190.0) * spread, z))
				if ended:
					break
			if k > 0:
				_sew(ink, before, column, offsets)
			before = column
	ink.done()


# Két szomszédos oszlop között kitölti a felületet.
func _sew(ink: SolidMesh, left: PackedVector3Array, right: PackedVector3Array, offsets: PackedFloat32Array) -> void:
	for n in maxi(left.size(), right.size()) - 1:
		var a := left[mini(n, left.size() - 1)]
		var b := right[mini(n, right.size() - 1)]
		var c := right[mini(n + 1, right.size() - 1)]
		var d := left[mini(n + 1, left.size() - 1)]
		for face: Array in [[a, d, c], [a, c, b]]:
			if facets.call(a):
				# Szikla: laponként egy szín.
				var normal: Vector3 = (face[1] - face[0]).cross(face[2] - face[0]).normalized()
				var tone: Color = paint.call((face[0] + face[1] + face[2]) / 3.0, normal)
				ink.tri(face[0], face[1], face[2], tone, tone, tone)
			else:
				var tones := PackedColorArray()
				for p: Vector3 in face:
					under = offsets[n] if p == a or p == b else offsets[n + 1]
					tones.append(paint.call(p, Vector3.BACK))
				ink.tri(face[0], face[1], face[2], tones[0], tones[1], tones[2])


## Háttér: magasságtérkép a from és to között, z mélységben. A height: (x, z) -> magasság (felfelé pozitív).
func field(ink: SolidMesh, from: float, to: float, near: float, far: float, columns: int, rows: int, height: Callable, squeeze := 1.7) -> void:
	var grid: Array[PackedVector3Array] = []
	for r in rows + 1:
		# Elöl sűrűbb, hátul ritkább.
		var z := lerpf(near, far, pow(float(r) / rows, squeeze))
		var row := PackedVector3Array()
		for c in columns + 1:
			var x := lerpf(from, to, float(c) / columns)
			row.append(Vector3(x, height.call(x, z), z))
		grid.append(row)
	# Lefelé lógó szegély az elején, hogy a járható sávhoz sehol ne maradjon rés.
	for c in columns:
		var a := grid[0][c]
		var b := grid[0][c + 1]
		var tone: Color = paint.call(a, Vector3.UP).darkened(0.12)
		ink.quad(a - Vector3(0, 170, 0), b - Vector3(0, 170, 0), b, a, tone, tone, tone, tone)
	for r in rows:
		for c in columns:
			var a := grid[r][c]
			var b := grid[r][c + 1]
			var d := grid[r + 1][c]
			var e := grid[r + 1][c + 1]
			var normal := (b - a).cross(d - a).normalized()
			ink.quad(a, b, e, d, paint.call(a, normal), paint.call(b, normal), paint.call(e, normal), paint.call(d, normal))
	ink.done()


## Törött sziklaszegély a talaj metszetének a szélén: eltakarja, hogy az egy egyenes vágás.
## A thick a vastagsága. Befelé csak egy-két képpontot lóg, hogy Lamby ne ütközzön láthatatlan falba.
func rim(ink: SolidMesh, from: int, to: int, thick: float, tone: Callable, rng: RandomNumberGenerator) -> void:
	var before := PackedVector3Array()
	for i in range(from, to):
		var a := line[i]
		var b := line[i + 1]
		var along := (b - a).normalized()
		# A föld belseje felé mutat; a sarkoknál a két oldal felezőjében.
		var straight := -along.orthogonal()
		var corner := (straight - (a - line[i - 1]).normalized().orthogonal()).normalized() if i > from else straight
		var walked := 0.0
		var length := a.distance_to(b)
		while walked < length - 12.0 or i == to - 1 and walked < length:
			var inward := corner if walked == 0.0 else straight
			var at := a + along * walked
			var fat := thick * rng.randf_range(0.35, 1.7)
			var row := PackedVector3Array()
			for part: Array in [[-rng.randf_range(0.0, 3.0), -26.0], [-rng.randf_range(0.0, 4.0), 4.0], [fat * rng.randf_range(0.25, 0.45), rng.randf_range(8.0, 26.0)], [fat * rng.randf_range(0.6, 0.85), rng.randf_range(4.0, 18.0)], [fat + 10.0, -8.0]]:
				var p: Vector2 = at + inward * float(part[0]) + along * rng.randf_range(-3.0, 3.0)
				row.append(Vector3(p.x, -p.y, FRONT + float(part[1])))
			if not before.is_empty():
				for k in row.size() - 1:
					var out := k / 3.0
					var color: Color = tone.call(at, out).lightened(rng.randf_range(0.0, 0.1))
					var side: Color = tone.call(at, out).darkened(rng.randf_range(0.0, 0.1))
					ink.tri(before[k], before[k + 1], row[k + 1], color, color, color)
					ink.tri(before[k], row[k + 1], row[k], side, side, side)
			before = row
			walked += rng.randf_range(14.0, 62.0)
	ink.done()


## A vonal magassága egy adott helyen (felfelé pozitív).
func height_at(x: float) -> float:
	for i in line.size() - 1:
		if x <= line[i + 1].x and line[i + 1].x - line[i].x > 0.5:
			return -lerpf(line[i].y, line[i + 1].y, clampf((x - line[i].x) / (line[i + 1].x - line[i].x), 0.0, 1.0))
	return -line[line.size() - 1].y
