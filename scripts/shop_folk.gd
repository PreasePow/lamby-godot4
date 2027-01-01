class_name ShopFolk
extends Node3D
## A bolt két embere: az eladónő és a férje, a dagi kovács. Csak látvány.
## Akivel Lamby beszél, az felé fordítja a fejét; a kovács addig a vason hagyja a kalapácsot.
## Méret: képpont, Lamby 64 magas. A talpuk a (0, 0, 0) pontban van, a néző felé fordulva.

const SKIN := Color(0.93, 0.74, 0.6)
const RUDDY := Color(0.9, 0.64, 0.5)
const EYE := Color(0.13, 0.1, 0.13)
const LEATHER := Color(0.45, 0.28, 0.2)
const IRON := Color(0.3, 0.3, 0.36)
# Eddig fordul el a feje a testéhez képest.
const TURN := 1.25

# Merre van, akire néz (a saját helyéhez képest, képpont), és mennyire figyel rá (0..1).
var gaze := Vector3.ZERO
var heed := 0.0
var listening := false
# Hányadik mondatát mondja épp (-1 = hallgat); a kinti emberek ehhez gesztikulálnak.
var phrase := -1

var _head := Node3D.new()
var _eyes := MeshInstance3D.new()
var _trunk := MeshInstance3D.new()
var _shoulder: Node3D
var _elbow: Node3D
var _wrist: Node3D
var _inked: Material
var _plain: Material
var _head_at := Vector3.ZERO
var _time := 0.0
var _blink := 2.0
var _seed := 0.0
# A feje magassága a nyakától.
var _tall := 26.0


func _init(inked: Material, plain: Material) -> void:
	_inked = inked
	_plain = plain


## Hol a feje teteje: ide kerül a szövegbuborék.
func crown() -> Vector3:
	return position + _head_at + Vector3(0, _tall, 0)


func _process(delta: float) -> void:
	_time += delta
	heed = lerpf(heed, 1.0 if listening else 0.0, 1.0 - exp(-5.0 * delta))
	var side := clampf(wrapf(atan2(gaze.x, gaze.z), -PI, PI), -TURN, TURN)
	var idle := Vector3(sin(_time * 1.7 + _seed) * 0.035, sin(_time * 0.6 + _seed) * 0.22 + sin(_time * 0.23) * 0.12, 0)
	if _shoulder != null:
		# Munka közben a vasat nézi.
		idle = Vector3(0.24, 0.03 * sin(_time * 0.7), 0)
	rotation.y = side * (0.1 if _shoulder != null else 0.28) * heed
	# Lamby kisebb nála, ezért kicsit le is néz rá; de csak annyira, hogy fölülről nézve is látsszon az arca.
	var down := atan2(_head_at.y - 46.0, maxf(30.0, Vector2(gaze.x, gaze.z).length())) * 0.22
	_head.rotation = idle.lerp(Vector3(down, side - rotation.y, 0), heed)
	# Lélegzik.
	var breath := sin(_time * 2.1 + _seed)
	_trunk.scale = Vector3(1.0 + 0.006 * breath, 1.0 + 0.008 * breath, 1.0 + 0.012 * breath)
	_head.position = _head_at + Vector3(0, 0.55 * breath, 0)
	_blink -= delta
	if _blink < 0.0:
		_blink = randf_range(1.8, 5.0)
	_eyes.scale.y = clampf(absf(_blink - 0.07) / 0.07, 0.08, 1.0) if _blink < 0.14 else 1.0


## A kalapáló karja. A beat két ütés közötti idő: 0 = épp lecsap, 0,6 körül = fent van, 1 = megint lecsap.
func swing(beat: float) -> void:
	var lift := smoothstep(0.04, 0.56, beat) * (1.0 - pow(smoothstep(0.66, 1.0, beat), 1.6))
	_shoulder.rotation = Vector3(lerpf(-0.08, -1.08, lift), lerpf(0.5, 0.24, lift), 0)
	_elbow.rotation = Vector3(lerpf(0.56, 0.2, lift), 0, 0)
	# A csuklója késve követi a karját, a végén csap le.
	_wrist.rotation.x = lerpf(1.0, -0.16, smoothstep(0.0, 0.15, beat) * (1.0 - smoothstep(0.88, 1.0, beat)))
	_trunk.position.y = -1.1 * maxf(0.0, 1.0 - beat * 7.0)


# A turn: ennyire fordulhat el a szembenézéstől; 1 alatt a sosem látszó hátulja kimarad.
func _part(ink: SolidMesh, parent: Node3D, inked := true, turn := 1.0) -> MeshInstance3D:
	var node := MeshInstance3D.new()
	node.mesh = ink.front(turn) if turn < 1.0 else ink.mesh()
	node.material_override = _inked if inked else _plain
	parent.add_child(node)
	return node


# Esztergált test: a rows sorai (magasság, sugár, szín), alulról fölfelé.
func _turned(ink: SolidMesh, at: Vector3, rows: Array, deep := 1.0, sides := 22) -> void:
	var before := ink.place
	ink.place = before * Transform3D(Basis.from_scale(Vector3(1, 1, deep)), at)
	for i in rows.size() - 1:
		for k in sides:
			var a := TAU * k / sides
			var b := TAU * (k + 1) / sides
			var low: Array = rows[i]
			var high: Array = rows[i + 1]
			ink.quad(Vector3(sin(a) * low[1], low[0], cos(a) * low[1]), Vector3(sin(b) * low[1], low[0], cos(b) * low[1]),
				Vector3(sin(b) * high[1], high[0], cos(b) * high[1]), Vector3(sin(a) * high[1], high[0], cos(a) * high[1]), low[2], low[2], high[2], high[2])
	ink.place = before
	ink.done()


# Egy kötény: a test elejére simuló lap. A rows sorai (magasság, a test sugara ott, fél szélesség szögben).
func _apron(ink: SolidMesh, rows: Array, deep: float, color: Color, off := 1.4) -> void:
	var before := ink.place
	ink.place = before * Transform3D(Basis.from_scale(Vector3(1, 1, deep)), Vector3.ZERO)
	const COLUMNS := 14
	for i in rows.size() - 1:
		for k in COLUMNS:
			var corners: Array[Vector3] = []
			for part: Array in [[rows[i], k], [rows[i], k + 1], [rows[i + 1], k + 1], [rows[i + 1], k]]:
				var row: Array = part[0]
				var a: float = lerpf(-row[2], row[2], float(part[1]) / COLUMNS)
				corners.append(Vector3(sin(a) * (row[1] + off), row[0], cos(a) * (row[1] + off)))
			var edge := k == 0 or k == COLUMNS - 1
			var tone := color.darkened(0.16 if edge else 0.0)
			ink.quad(corners[0], corners[1], corners[2], corners[3], tone.darkened(0.1), tone.darkened(0.1), tone, tone)
	ink.place = before
	ink.done()


func _rod(ink: SolidMesh, points: Array, radii: Array, from: Color, to: Color, sides := 12) -> void:
	ink.tube(PackedVector3Array(points), PackedFloat32Array(radii), from, to, sides)


# Lapos folt a fej felszínére simítva (pír, korom), hogy oldalról se lebegjen előtte.
func _patch(ink: SolidMesh, at: Vector3, size: Vector3, yaw: float, pitch: float, color: Color) -> void:
	ink.place = Transform3D(Basis(Vector3.UP, yaw) * Basis(Vector3.RIGHT, pitch), at)
	ink.ball(Vector3.ZERO, size, color, 10, 6)
	ink.place = Transform3D.IDENTITY


# Két szem fehér csillanással; külön háló, hogy pislogni tudjon.
func _face_eyes(wide: float, up: float, front: float, size: float) -> void:
	var ink := SolidMesh.new()
	ink.smooth = true
	for side: float in [-1.0, 1.0]:
		var at := Vector3(side * wide, 0, front)
		ink.ball(at, Vector3(3.3, 5.0, 2.0) * size, EYE, 12, 8)
		ink.ball(at + Vector3(0.7, 1.2, 0.85) * size, Vector3(1.3, 1.5, 0.8) * size, Color(1, 1, 1, 0), 8, 6)
	_eyes = _part(ink, _head, false)
	_eyes.position.y = up


## Az eladónő: zöld szoknya, fehér blúz és kötény, kontyba tűzött barna haj.
func be_seller() -> void:
	_seed = 1.7
	_tall = 36.0
	var body := SolidMesh.new()
	body.smooth = true
	var skirt := Color(0.36, 0.5, 0.44)
	var white := Color(0.96, 0.92, 0.85)
	var linen := Color(0.9, 0.85, 0.76)
	_turned(body, Vector3.ZERO, [[0.0, 0.0, skirt.darkened(0.3)], [0.5, 22.0, skirt.darkened(0.25)], [3.0, 23.0, skirt.darkened(0.18)], [18.0, 19.5, skirt], [34.0, 14.5, skirt.lightened(0.05)], [44.0, 11.2, skirt.lightened(0.08)], [47.0, 11.0, skirt]], 0.86)
	_turned(body, Vector3.ZERO, [[45.0, 10.4, linen], [51.0, 12.4, linen], [58.0, 14.2, linen.lightened(0.1)], [65.0, 13.2, linen.lightened(0.16)], [70.0, 8.0, linen.lightened(0.16)], [73.0, 5.0, linen], [74.0, 0.0, linen]], 0.8)
	_rod(body, [Vector3(0, 70, 0), Vector3(0, 80, 1)], [4.6, 4.2], SKIN.darkened(0.1), SKIN)
	# Kötény mellrésszel, pánttal, derékszalaggal.
	_apron(body, [[4.0, 22.8, 0.95], [18.0, 19.5, 0.9], [34.0, 14.5, 0.95], [45.5, 11.3, 1.05]], 0.86, white)
	_apron(body, [[46.0, 11.2, 0.72], [55.0, 13.6, 0.55], [62.0, 14.0, 0.5]], 0.82, white)
	_turned(body, Vector3.ZERO, [[44.0, 11.6, white.darkened(0.1)], [44.4, 12.4, white.darkened(0.06)], [47.6, 12.2, white], [48.0, 11.2, white]], 0.86)
	for side: float in [-1.0, 1.0]:
		_rod(body, [Vector3(side * 6.6, 61, 10.2), Vector3(side * 7.4, 68, 6.4), Vector3(side * 6.4, 71, 0), Vector3(side * 5, 66, -8)], [1.2, 1.2, 1.2, 1.2], white, white, 8)
		# Masni a hátán.
		body.ball(Vector3(side * 5.5, 46, -11.5), Vector3(11, 6, 4), white, 12, 8)
		# Buggyos ujj, könyökben hajlított kar; a keze a pulton.
		body.ball(Vector3(side * 14.2, 63, 0.5), Vector3(12.5, 13, 12.5), linen.lightened(0.12), 16, 10)
		_rod(body, [Vector3(side * 15.6, 60, 1), Vector3(side * 18.4, 52, 5), Vector3(side * 17.4, 49, 9.5)], [4.6, 4.3, 4.0], linen, linen.lightened(0.1))
		_rod(body, [Vector3(side * 17.4, 49.2, 9.5), Vector3(side * 11, 49.4, 18), Vector3(side * 6.6, 49.6, 21.6)], [3.0, 2.6, 2.3], SKIN.darkened(0.04), SKIN)
		body.ball(Vector3(side * 5.0, 49.8, 22.6), Vector3(6.2, 5.0, 6.0), SKIN, 12, 8)
	# Piros kendő a nyakában.
	_turned(body, Vector3.ZERO, [[66.5, 9.6, Color(0.66, 0.24, 0.22)], [68.0, 10.4, Color(0.74, 0.28, 0.25)], [71.5, 7.6, Color(0.78, 0.32, 0.28)], [73.0, 5.0, Color(0.74, 0.28, 0.25)]], 0.86)
	_trunk = _part(body, self, true, 0.45)
	_head_at = Vector3(0, 85, 2)
	add_child(_head)
	var head := SolidMesh.new()
	head.smooth = true
	var hair := Color(0.46, 0.26, 0.17)
	head.ball(Vector3(0, 8.5, 0), Vector3(27, 26, 25), SKIN, 22, 14)
	# Haj: hátul és fölül, középen elválasztva, két oldalt a fül elé fésülve, kontyban.
	head.ball(Vector3(0, 11.2, -2.6), Vector3(29.6, 26.4, 25.4), hair, 22, 14)
	for side: float in [-1.0, 1.0]:
		_rod(head, [Vector3(side * 0.6, 21.4, 7.0), Vector3(side * 6.4, 19.2, 10.2), Vector3(side * 11.4, 13.4, 8.4), Vector3(side * 13.2, 6.6, 4.0)], [2.6, 4.2, 3.7, 1.8], hair.lightened(0.05), hair, 12)
		head.ball(Vector3(side * 13.4, 6.4, 1.4), Vector3(3.6, 6.0, 4.4), SKIN.darkened(0.05), 10, 8)
		head.ball(Vector3(side * 13.9, 2.6, 2.2), Vector3(2.0, 2.4, 2.0), Color(0.9, 0.7, 0.32), 8, 6)
	head.ball(Vector3(0, 25.6, -5.6), Vector3(14.5, 12.5, 14.0), hair.lightened(0.04), 16, 10)
	_turned(head, Vector3(0, 0, -4.4), [[20.6, 5.6, Color(0.66, 0.24, 0.22)], [21.2, 6.6, Color(0.74, 0.28, 0.25)], [22.6, 6.6, Color(0.74, 0.28, 0.25)], [23.2, 5.6, Color(0.66, 0.24, 0.22)]])
	head.ball(Vector3(0, 6.0, 12.9), Vector3(3.2, 2.8, 3.2), SKIN.lerp(Color(0.92, 0.56, 0.46), 0.35), 10, 8)
	_part(head, _head)
	var marks := SolidMesh.new()
	marks.smooth = true
	for side: float in [-1.0, 1.0]:
		_patch(marks, Vector3(side * 7.8, 4.4, 9.4), Vector3(5.4, 3.4, 1.6), side * 0.62, 0.0, Color(0.95, 0.6, 0.5))
		# Szemöldök és szempilla.
		_rod(marks, [Vector3(side * 3.0, 14.2, 11.3), Vector3(side * 5.6, 15.1, 10.4), Vector3(side * 8.0, 14.2, 9.0)], [0.5, 0.75, 0.4], hair, hair, 6)
		_rod(marks, [Vector3(side * 6.4, 11.4, 11.0), Vector3(side * 8.6, 12.6, 9.9)], [0.55, 0.2], EYE, EYE, 6)
	_rod(marks, [Vector3(-2.7, 1.5, 11.6), Vector3(-1.2, 0.6, 12.2), Vector3(1.2, 0.6, 12.2), Vector3(2.7, 1.5, 11.6)], [0.4, 0.6, 0.6, 0.4], Color(0.68, 0.28, 0.27), Color(0.68, 0.28, 0.27), 6)
	_part(marks, _head, false)
	_face_eyes(5.2, 9.2, 11.6, 1.0)


## A kovács: hordó alakú, kopasz, nagy bajuszú, bőrkötényben. A jobb karja külön mozog, a balja a fogót tartja.
func be_smith() -> void:
	var body := SolidMesh.new()
	body.smooth = true
	var shirt := Color(0.8, 0.7, 0.55)
	var cloth := Color(0.33, 0.3, 0.36)
	for side: float in [-1.0, 1.0]:
		body.ball(Vector3(side * 13.5, 5.0, 4.0), Vector3(17, 13, 27), Color(0.25, 0.19, 0.18), 16, 10)
		_rod(body, [Vector3(side * 13, 8, 0), Vector3(side * 12, 26, 0)], [9.0, 11.0], cloth.darkened(0.2), cloth)
	# A hordónyi test.
	_turned(body, Vector3.ZERO, [[17.0, 0.0, cloth], [19.0, 18.0, cloth], [25.0, 26.5, cloth.lightened(0.05)], [31.0, 30.5, cloth.lightened(0.05)]], 0.94)
	_turned(body, Vector3.ZERO, [[30.0, 30.0, shirt.darkened(0.2)], [38.0, 33.2, shirt.darkened(0.08)], [48.0, 34.4, shirt], [58.0, 32.6, shirt.lightened(0.04)], [67.0, 27.0, shirt.lightened(0.08)], [74.0, 18.0, shirt.lightened(0.08)], [78.0, 9.0, shirt], [79.0, 0.0, shirt]], 0.94)
	_apron(body, [[12.0, 27.5, 0.92], [22.0, 28.5, 1.0], [32.0, 31.2, 1.06], [44.0, 34.0, 1.02], [56.0, 33.2, 0.8], [66.0, 28.0, 0.6]], 0.95, LEATHER, 1.8)
	# Zseb, öv csattal, pántok.
	_apron(body, [[26.0, 31.4, 0.42], [27.0, 31.6, 0.44], [38.6, 33.6, 0.42], [39.6, 33.8, 0.41]], 0.95, LEATHER.lightened(0.1), 3.0)
	_turned(body, Vector3.ZERO, [[40.8, 33.6, LEATHER.darkened(0.4)], [41.4, 36.6, LEATHER.darkened(0.36)], [46.6, 37.0, LEATHER.darkened(0.3)], [47.2, 34.4, LEATHER.darkened(0.36)]], 0.95)
	for side: float in [-1.0, 1.0]:
		_rod(body, [Vector3(side * 14.4, 65, 23.4), Vector3(side * 13.6, 73.5, 14), Vector3(side * 11, 77, 3), Vector3(side * 6, 72, -14)], [1.9, 1.9, 1.9, 1.9], LEATHER.darkened(0.2), LEATHER.darkened(0.1), 8)
		body.ball(Vector3(side * 27.5, 62.5, 2.0), Vector3(21, 20, 20), shirt.lightened(0.05), 18, 12)
	# A bal karja: feltűrt ujj, izmos alkar, kesztyűs kézben a fogó.
	_rod(body, [Vector3(28, 61, 4), Vector3(32.5, 52, 15), Vector3(31.5, 48, 22)], [8.2, 8.0, 7.6], shirt, shirt.lightened(0.04))
	_rod(body, [Vector3(31.5, 48.2, 22), Vector3(24, 47, 34), Vector3(15.5, 47.6, 41)], [6.2, 6.0, 4.8], RUDDY.darkened(0.06), RUDDY)
	body.ball(Vector3(13.6, 47.8, 42), Vector3(11, 10, 11), LEATHER.lightened(0.12), 14, 10)
	body.smooth = false
	for lean: float in [-1.0, 1.0]:
		_rod(body, [Vector3(15, 48 + lean, 41), Vector3(8, 47.4 - lean * 0.6, 50), Vector3(3.4, 47.0 - lean * 0.9, 56)], [1.0, 1.0, 1.0], IRON, IRON.lightened(0.1), 6)
	_trunk = _part(body, self, true, 0.45)
	_head_at = Vector3(0, 82, 5)
	add_child(_head)
	var head := SolidMesh.new()
	head.smooth = true
	var hair := Color(0.42, 0.25, 0.18)
	_rod(head, [Vector3(0, -8, -2), Vector3(0, 2, -1)], [11.5, 11.0], RUDDY.darkened(0.12), RUDDY.darkened(0.04), 16)
	head.ball(Vector3(0, 8.5, 0), Vector3(30, 29, 28), RUDDY, 22, 14)
	# Hátul hajkoszorú, két oldalt a füle fölött.
	for k in 11:
		var a := PI * (0.06 + 0.88 * k / 10.0)
		head.ball(Vector3(cos(a) * 13.6, 7.4 + 1.6 * sin(k * 2.3), -sin(a) * 12.4 - 1.0), Vector3(9.0, 11.5, 9.0), hair.darkened(0.06 * (k % 2)), 12, 8)
	for side: float in [-1.0, 1.0]:
		head.ball(Vector3(side * 15.0, 7.0, 2.0), Vector3(4.6, 8.0, 6.0), RUDDY.darkened(0.06), 12, 8)
		# Vastag szemöldök és kétfelé álló bajusz.
		_rod(head, [Vector3(side * 2.4, 14.4, 13.0), Vector3(side * 6.2, 16.4, 12.4), Vector3(side * 10.2, 14.6, 9.8)], [1.3, 2.0, 0.9], hair, hair, 8)
		_rod(head, [Vector3(side * 0.6, 3.2, 14.6), Vector3(side * 5.0, 1.8, 15.0), Vector3(side * 10.2, -0.8, 12.4), Vector3(side * 14.2, 2.4, 9.0), Vector3(side * 15.2, 5.6, 7.6)], [2.8, 4.0, 3.2, 1.7, 0.5], hair.lightened(0.05), hair.lightened(0.1), 12)
	head.ball(Vector3(0, 6.6, 15.4), Vector3(8.0, 7.0, 7.4), RUDDY.lerp(Color(0.9, 0.45, 0.36), 0.35), 14, 10)
	head.ball(Vector3(0, -3.4, 10.6), Vector3(11, 7, 8), RUDDY.darkened(0.03), 14, 10)
	_part(head, _head)
	var marks := SolidMesh.new()
	marks.smooth = true
	for side: float in [-1.0, 1.0]:
		_patch(marks, Vector3(side * 9.0, 5.4, 10.8), Vector3(6.6, 4.4, 2.0), side * 0.64, 0.0, Color(0.93, 0.5, 0.4))
	# Koromfolt a homlokán.
	_patch(marks, Vector3(5.4, 18.6, 8.7), Vector3(5.4, 2.6, 1.4), 0.5, -0.74, Color(0.45, 0.33, 0.3))
	_part(marks, _head, false)
	_face_eyes(5.6, 10.4, 12.7, 1.0)
	_build_arm(shirt)


# A jobb karja: váll, könyök, csukló; a csuklóban a kalapács.
func _build_arm(shirt: Color) -> void:
	_shoulder = Node3D.new()
	_shoulder.position = Vector3(-27, 61, 4)
	add_child(_shoulder)
	var upper := SolidMesh.new()
	upper.smooth = true
	_rod(upper, [Vector3(0, 0, -2), Vector3(0, 0, 9), Vector3(0, -1, 17)], [8.0, 8.4, 7.8], shirt, shirt.lightened(0.05))
	_rod(upper, [Vector3(0, -0.8, 15), Vector3(0, -1.2, 23)], [6.4, 6.2], RUDDY.darkened(0.05), RUDDY)
	_part(upper, _shoulder)
	_elbow = Node3D.new()
	_elbow.position = Vector3(0, -1.2, 22)
	_shoulder.add_child(_elbow)
	var fore := SolidMesh.new()
	fore.smooth = true
	fore.ball(Vector3.ZERO, Vector3(12.6, 12.6, 12.6), RUDDY, 14, 10)
	_rod(fore, [Vector3.ZERO, Vector3(3, 0.4, 9), Vector3(6, 0, 19)], [6.2, 6.6, 4.8], RUDDY, RUDDY)
	_part(fore, _elbow)
	_wrist = Node3D.new()
	_wrist.position = Vector3(6.4, 0, 20.5)
	_elbow.add_child(_wrist)
	var tool := SolidMesh.new()
	tool.smooth = true
	tool.ball(Vector3.ZERO, Vector3(11.5, 11, 11.5), LEATHER.lightened(0.12), 14, 10)
	tool.smooth = false
	tool.stuff = SolidMesh.Stuff.WOOD
	_rod(tool, [Vector3(0, -8, 0), Vector3(0, 21, 0)], [1.8, 1.7], Color(0.62, 0.44, 0.3), Color(0.68, 0.5, 0.35), 8)
	tool.stuff = SolidMesh.Stuff.SMOOTH
	tool.box(Vector3(0, 18, -1), Vector3(9.5, 9.5, 18), IRON.lightened(0.16), IRON)
	tool.box(Vector3(0, 17.4, 8.4), Vector3(10.7, 10.7, 3.4), IRON.lightened(0.3), IRON.lightened(0.12))
	_part(tool, _wrist)
	swing(0.0)
