class_name RainGutter
extends RefCounted
## Ereszcsatorna: félkör alakú bádogvályú az eresz alatt, tölcsér, falhoz bilincselt ejtőcső,
## a végén könyök, alatta kőlap. A vízről a RoofWater gondoskodik.

const TIN := Color(0.47, 0.51, 0.57)
# A vályú és a cső sugara (képpont).
const WIDE := 7.0
const PIPE := 3.6


## Nyeregtető egyik ereszén. A lip az utolsó cserép széle elölnézetben, a side merre lejt a tető (-1 vagy 1),
## a front és a back a tető két vége. A corner a falsarok, ahol a cső lefut; a drop további töréspontok lefelé, ha a fal nem egyenes.
## Ha a pipe_here hamis, a cső a ház hátsó sarkán megy le, ami sosem látszik.
static func gable(ink: SolidMesh, lip: Vector2, side: float, front: float, back: float, corner: Vector3, drop: Array, fine: bool, pipe_here := true) -> void:
	var middle := lip + Vector2(side * 1.4, -3.2)
	trough(ink, Vector3(middle.x, middle.y - 1.5, front), Vector3(middle.x, middle.y, back), Vector3(side, 0, 0), fine)
	if not pipe_here:
		return
	var hole := Vector3(middle.x, middle.y - 1.0 - WIDE, corner.z)
	var line: Array[Vector3] = [hole, hole - Vector3(0, 9, 0)]
	line.append(Vector3(corner.x, line[1].y - absf(middle.x - corner.x) * 0.85, corner.z))
	for point: Vector3 in drop:
		line.append(point)
	pipe(ink, line, side, fine)


## A vályú két pont között; az out vízszintesen kifelé mutat a háztól.
static func trough(ink: SolidMesh, from: Vector3, to: Vector3, out: Vector3, fine := true) -> void:
	ink.stuff = SolidMesh.Stuff.SMOOTH
	var arc := 6 if fine else 4
	var rim := func(k: int, r: float) -> Vector3:
		var a := PI + PI * k / arc
		return out * cos(a) * r + Vector3(0, sin(a) * r, 0)
	var inside := TIN.darkened(0.42)
	for k in arc:
		var middle: Vector3 = rim.call(k, 1.0) + rim.call(k + 1, 1.0)
		# Lentről fölfelé világosodik, mint a hajlított bádog.
		var low := TIN.lerp(TIN.lightened(0.3), absf(middle.y + 1.0) * 0.5)
		ink.face(from + rim.call(k, WIDE), from + rim.call(k + 1, WIDE), to + rim.call(k + 1, WIDE), to + rim.call(k, WIDE), middle, low, low)
		ink.face(from + rim.call(k, WIDE - 1.1), from + rim.call(k + 1, WIDE - 1.1), to + rim.call(k + 1, WIDE - 1.1), to + rim.call(k, WIDE - 1.1), -middle, inside, inside)
	for end: Vector3 in [from, to]:
		var away := (from - to).normalized() * (1.0 if end == from else -1.0)
		for k in arc:
			ink.face(end, end + rim.call(k, WIDE), end + rim.call(k + 1, WIDE), end, away, TIN.lightened(0.1), TIN.lightened(0.1))
			ink.face(end - away * 1.2, end - away * 1.2 + rim.call(k, WIDE), end - away * 1.2 + rim.call(k + 1, WIDE), end - away * 1.2, -away, inside, inside)
	ink.done()
	if not fine:
		return
	# Visszahajtott perem a külső szélén, és kampók, amik tartják.
	ink.tube(PackedVector3Array([from + out * WIDE, to + out * WIDE]), PackedFloat32Array([1.5, 1.5]), TIN.lightened(0.24), TIN.lightened(0.24), 4)
	ink.casts = false
	var hooks := maxi(2, roundi(from.distance_to(to) / 48.0))
	for i in hooks:
		var at := from.lerp(to, (i + 0.5) / hooks)
		var strap := PackedVector3Array()
		for k in arc + 1:
			strap.append(at + rim.call(k, WIDE + 0.7))
		ink.tube(strap, TownThings._same(strap.size(), 1.1), TIN.darkened(0.3), TIN.darkened(0.3), 3)
	ink.casts = true


## Ejtőcső a megadott töréspontokon át, az utolsótól egyenesen le a talajig. A side oldal felé fordul ki a vége.
static func pipe(ink: SolidMesh, line: Array[Vector3], side: float, fine := true, long := 58.0) -> void:
	ink.stuff = SolidMesh.Stuff.SMOOTH
	var last: Vector3 = line[line.size() - 1]
	var floor_at := ink.water.floor_at
	var ground: float = floor_at.call(last.x, last.z + 10.0)
	line.append(Vector3(last.x, ground + 17.0, last.z))
	var mouth := Vector3(last.x + side * 2.4, ground + 9.0, last.z + 11.0)
	line.append(mouth)
	var smooth := _rounded(line, 7.0)
	ink.tube(smooth, TownThings._same(smooth.size(), PIPE), TIN.lightened(0.08), TIN.lightened(0.04), 7 if fine else 5)
	# Sötét nyílás a végén.
	ink.casts = false
	var way := (smooth[smooth.size() - 1] - smooth[smooth.size() - 2]).normalized()
	ink.tube(PackedVector3Array([mouth, mouth + way * 0.6]), PackedFloat32Array([PIPE * 0.74, PIPE * 0.74]), TIN.darkened(0.7), TIN.darkened(0.7), 6)
	# Tölcsér a vályú alatt.
	ink.tube(PackedVector3Array([line[0] + Vector3(0, 2.4, 0), line[0] - Vector3(0, 7, 0)]), PackedFloat32Array([6.0, PIPE + 0.5]), TIN.lightened(0.16), TIN, 7 if fine else 5)
	# Bilincsek a függőleges szakaszokon.
	for i in line.size() - 1:
		var a := line[i]
		var b := line[i + 1]
		if absf(a.x - b.x) + absf(a.z - b.z) > 1.0 or a.y - b.y < 34.0:
			continue
		var many := maxi(1, roundi((a.y - b.y) / 62.0))
		for k in many:
			var at := a.lerp(b, (k + 0.5) / many)
			ink.tube(PackedVector3Array([at, at - Vector3(0, 3.4, 0)]), PackedFloat32Array([PIPE + 1.1, PIPE + 1.1]), TIN.darkened(0.24), TIN.darkened(0.3), 7 if fine else 5)
			ink.box(at + Vector3(0, -3.4, -PIPE - 1.6), Vector3(3.2, 3.4, 5.0), TIN.darkened(0.24), TIN.darkened(0.34))
	ink.casts = true
	# Vájt kőlap, ami elvezeti a vizet a faltól.
	ink.stuff = SolidMesh.Stuff.STONE
	var slab := Vector3(mouth.x + side * 0.6, ground - 4.0, mouth.z + 11.0)
	ink.box(slab, Vector3(20, 5.4, 32), TownHouse.STONE.darkened(0.06), TownHouse.STONE.darkened(0.24))
	for edge: float in [-1.0, 1.0]:
		ink.box(slab + Vector3(edge * 8.2, 5.0, 0), Vector3(3.6, 3.2, 32), TownHouse.STONE.lightened(0.1), TownHouse.STONE.darkened(0.08))
	ink.stuff = SolidMesh.Stuff.SMOOTH
	ink.water.pour(mouth, Vector2(side * 0.12, 1.0).normalized(), long)


# Lekerekíti a törtvonal sarkait.
static func _rounded(line: Array[Vector3], reach: float) -> PackedVector3Array:
	var result := PackedVector3Array([line[0]])
	for i in range(1, line.size() - 1):
		var here := line[i]
		var before := here + (line[i - 1] - here).limit_length(minf(reach, here.distance_to(line[i - 1]) * 0.48))
		var after := here + (line[i + 1] - here).limit_length(minf(reach, here.distance_to(line[i + 1]) * 0.48))
		for k in 4:
			var t := k / 3.0
			result.append(before.lerp(here, t).lerp(here.lerp(after, t), t))
	result.append(line[line.size() - 1])
	return result
