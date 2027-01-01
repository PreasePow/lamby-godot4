class_name SlimeBloom
extends RailEnemy
## Két vízi virág egymás mellett, mindegyiknek három hajtása van, és mindegyiken egy kis slime nő. Ha Lamby közel megy, követik és rátapadnak; ha öten rajta vannak, fölmásznak a fejére,
## és egy nagy slime-má olvadnak. Attól fogy a levegője: a felénél már sebződik, és ha elfogy, meghal.
## Védekezés: a szablya kettőt pukkaszt egy vágással, a Dash lerázza őket, a nagyot négy vágás szedi szét. A TODO_ értékek helyőrzők.

const COUNT := 6
# A három szár íve a tőtől a gallérig, a fejek közepe és dőlése; y lefelé (képpont). PreasePow rajza szerint.
const STEMS: Array[Array] = [
	[Vector2(-3, 2), Vector2(-3, -44), Vector2(-16, -60), Vector2(-32, -65)],
	[Vector2(0, 2), Vector2(1, -36), Vector2(8, -58), Vector2(22, -66)],
	[Vector2(4, 2), Vector2(9, -38), Vector2(34, -62), Vector2(60, -47)],
]
const HEADS: Array[Vector2] = [Vector2(-42, -71), Vector2(32, -73), Vector2(69, -39)]
const TILTS: Array[float] = [0.06, -0.10, -0.42]
# A levelek: tő, hajlítás, hegy, a két oldal szélessége, mélység.
const LEAVES: Array[Array] = [
	[Vector2(-4, 3), Vector2(-34, -6), Vector2(-42, -53), 14.0, 17.0, -6.0],
	[Vector2(4, 3), Vector2(38, 4), Vector2(78, -25), 21.0, 12.0, 14.0],
]
const TODO_MERGE := 5
const TODO_NOTICE := 215.0
const TODO_LEAVE := 620.0
const TODO_BIG_HITS := 4
# Ennyi másodpercre elég a levegője, innen sebződik, és másodpercenként ennyit.
const TODO_AIR := 11.0
const TODO_HURT_FROM := 0.5
const TODO_CHOKE := 16.0
const TODO_BACK := 30.0
const BIG := 23.0
const BUBBLES := 34
const AIR_INK := Color(0.05, 0.04, 0.08)
const AIR_BRASS := Color(0.80, 0.60, 0.27)

var room: CaveRoom
var slimes: Array[Slime] = []
var air := 1.0
# A virág helye; a position a nagy slime-mal megy, mert azt éri a penge.
var root := Vector2.ZERO
var feet: Array[Vector2] = []
var _big: MeshInstance3D
var _big_look := ShaderMaterial.new()
var _grown := 0.0
var _hits_big := 0
var _wound := 0.0
var _pops := 0
var _pop_wait := 0.0
var _growl := 0.0
var _dashed := false
var _drops: Array[Dictionary] = []
var _light := Color.WHITE


func _init() -> void:
	reach = 34.0


func _ready() -> void:
	add_to_group("enemies")


func settle(where: Array[Vector2], number: int) -> void:
	feet = where
	root = (where[0] + where[1]) * 0.5
	position = root
	var scene := room.stage_of(self)
	_light = room.light_at(Vector3(root.x, -root.y + 50.0, 0))
	_light = Color(_light.r + 0.12, _light.g + 0.16, _light.b + 0.18)
	for i in COUNT:
		var slime := Slime.new()
		slime.bloom = self
		room.add_child(slime)
		var turn := lean(room.shape, feet[i / 3])
		slime.tilt = TILTS[i % 3] - turn
		slime.settle(i, feet[i / 3] + HEADS[i % 3].rotated(turn), _light, scene)
		slimes.append(slime)
	_big = Slime.ball(_big_look)
	_big_look.set_shader_parameter("tone", Vector3(0.50, 0.92, 0.80))
	_big_look.set_shader_parameter("light", Vector3(_light.r, _light.g, _light.b))
	_big_look.set_shader_parameter("mean", 1.0)
	_big_look.set_shader_parameter("seed", 0.6 + number)
	scene.add_child(_big)
	begin()


func begin() -> void:
	air = 1.0
	_grown = 0.0
	_hits_big = 0
	_drops.clear()
	_big.visible = false
	for slime in slimes:
		slime.begin()
	queue_redraw()


func is_big() -> bool:
	return _grown > 0.0


func is_alive() -> bool:
	return is_big()


# A nagy slime-ot éri a vágás.
func hit() -> void:
	if not is_big():
		return
	_hits_big += 1
	_wound = 1.0
	splash(_head, Slime.TONES[_hits_big % 6], 8)
	CreatureVoice.play(self, "slime_tapad", _head, -2.0, 0.7)
	if _hits_big >= TODO_BIG_HITS:
		_grown = 0.0
		_big.visible = false
		CreatureVoice.play(self, "slime_pukkan", _head, 2.0, 0.6)
		for i in 6:
			splash(_head, Slime.TONES[i], 6)
		for slime in slimes:
			if slime.mood == Slime.Mood.MERGED:
				slime.mood = Slime.Mood.GONE
				slime._t = 0.0


var _head := Vector2.ZERO


func stuck() -> int:
	return slimes.filter(func(one: Slime) -> bool: return one.mood == Slime.Mood.STUCK).size()


# Amíg a nagy a fején van, újak már nem tapadnak rá.
func may_stick() -> bool:
	return not is_big() and not slimes.any(func(one: Slime) -> bool: return one.mood == Slime.Mood.CLIMB)


# Egy vágás legfeljebb kettőt pukkaszt ki.
func may_pop() -> bool:
	if _pop_wait <= 0.0:
		_pops = 0
		_pop_wait = 0.3
	_pops += 1
	return _pops <= 2


func splash(at: Vector2, tone: Color, count: int) -> void:
	for i in count:
		_drops.append({"at": at, "speed": Vector2.from_angle(randf() * TAU) * randf_range(40, 190), "size": randf_range(1.6, 4.6), "age": 0.0, "last": randf_range(0.35, 0.9), "tone": tone})


func _physics_process(delta: float) -> void:
	_time += delta
	_pop_wait -= delta
	_wound = move_toward(_wound, 0.0, delta * 3.5)
	var player := room.player()
	if player == null:
		return
	var there := player.global_position
	var away := there.distance_to(root)
	var busy := is_big() or slimes.any(func(one: Slime) -> bool: return one.mood in [Slime.Mood.CHASE, Slime.Mood.STUCK, Slime.Mood.CLIMB])
	if away > 1700.0 and not busy and _drops.is_empty():
		for slime in slimes:
			slime._ball.visible = false
		return
	var rig := player.get_node("Rig") as PlayerRig3D
	_head = rig.head_at()
	# Mindegyik virág külön ébred föl.
	for flower_ in 2:
		var foot := feet[flower_]
		if there.distance_to(foot - Vector2(0, 70)) > TODO_NOTICE or player.fallen or not (room.shape.clear(foot - Vector2(0, 60), there) or room.shape.clear(foot - Vector2(0, 110), there)):
			continue
		var order := 0
		for slime: Slime in slimes.slice(flower_ * 3, flower_ * 3 + 3):
			if slime.mood in [Slime.Mood.SIT, Slime.Mood.HOME] and slime._grown >= 1.0:
				slime.wake(0.15 + order * 0.28)
				order += 1
		if order > 0:
			CreatureVoice.play(self, "slime_kicsi", foot - Vector2(0, 90), 6.0, 1.12)
	# Dashkor a fele lerepül róla.
	if player.is_dashing() and not _dashed:
		var thrown := 0
		for slime in slimes:
			if slime.mood == Slime.Mood.STUCK and thrown < 3:
				slime.shake_off(Vector2(-signf(player.velocity.x), randf_range(-0.8, 0.5)).normalized())
				thrown += 1
	_dashed = player.is_dashing()
	for slime in slimes:
		if slime.mood == Slime.Mood.GONE and slime._t > TODO_BACK and away > 500.0:
			slime.begin(0.0)
		elif slime.mood == Slime.Mood.GONE:
			slime._t += delta
		if slime.mood == Slime.Mood.CHASE and slime.position.distance_to(home_of(slime)) > TODO_LEAVE or player.fallen and slime.mood in [Slime.Mood.CHASE, Slime.Mood.STUCK]:
			slime.mood = Slime.Mood.HOME
		slime.step(player, _head, delta)
	if stuck() >= TODO_MERGE:
		for slime in slimes:
			if slime.mood == Slime.Mood.STUCK:
				slime.climb()
		_hits_big = 0
		CreatureVoice.play(self, "slime_nagy", _head, 0.0)
	_smother(player, delta)
	player.burden = maxf(player.burden, minf(1.0, stuck() * 0.17 + (0.55 if is_big() else 0.0)))
	for drop in _drops:
		drop.age += delta
		drop.speed = drop.speed * exp(-4.0 * delta) + Vector2(0, 46.0 * delta)
		drop.at += drop.speed * delta
	_drops = _drops.filter(func(one: Dictionary) -> bool: return one.age < one.last)
	queue_redraw()


func home_of(slime: Slime) -> Vector2:
	return slime.home


# A nagy slime a fején: fogy a levegő.
func _smother(player: PlayerController, delta: float) -> void:
	var merged := slimes.filter(func(one: Slime) -> bool: return one.mood == Slime.Mood.MERGED).size()
	if merged > 0 and not player.fallen:
		_grown = move_toward(_grown, 1.0, delta * 1.6)
		var before := air
		air = maxf(0.0, air - delta / TODO_AIR)
		# Ahogy egy-egy buborék elfogy, az fölszáll a szájából.
		if floorf(before * BUBBLES) != floorf(air * BUBBLES):
			get_tree().call_group("water_fx", "breathe", _head + Vector2(0, -14), 1.2)
		_growl -= delta
		if _growl <= 0.0:
			_growl = randf_range(2.2, 3.4)
			CreatureVoice.play(self, "slime_nagy", _head, -2.0)
		if air < TODO_HURT_FROM and air > 0.0:
			player.drain(TODO_CHOKE * (1.0 + 2.0 * (1.0 - air / TODO_HURT_FROM)) * delta)
		elif air <= 0.0:
			player.drain(INF)
	else:
		air = minf(1.0, air + delta / 2.0)
		if player.fallen and merged > 0:
			_grown = move_toward(_grown, 0.001, delta * 0.5)
	_big.visible = is_big()
	position = _head if is_big() else root
	if not is_big():
		return
	var breath := sin(_time * 3.4)
	var size := BIG * smoothstep(0.0, 1.0, _grown) * (1.0 - 0.09 * _hits_big) * LevelStage.UNIT
	var squash := 1.0 + 0.06 * breath + 0.22 * _wound * sin(_time * 40.0)
	_big.global_transform = Transform3D(Basis(Vector3.BACK, 0.06 * sin(_time * 2.1)).scaled_local(Vector3(size / squash, size * squash, size)), Vector3(_head.x, -_head.y, 0.0) * LevelStage.UNIT)
	_big_look.set_shader_parameter("near_px", 112.0)
	_big_look.set_shader_parameter("flash", _wound)
	_big_look.set_shader_parameter("wobble", 0.5 + _wound)
	_big_look.set_shader_parameter("blink", 1.0 if fposmod(_time, 3.1) < 0.1 else 0.0)
	_big_look.set_shader_parameter("gaze", Vector2(sin(_time * 0.9) * 0.5, -0.2))


func _draw() -> void:
	draw_set_transform(-position)
	for drop in _drops:
		var k: float = 1.0 - drop.age / drop.last
		var tone: Color = drop.tone
		draw_circle(drop.at, drop.size * k + 0.6, Color(tone.r, tone.g, tone.b, 0.75 * k), true, -1.0, true)
		draw_circle(drop.at + Vector2(-0.3, -0.3) * drop.size * k, drop.size * k * 0.3, Color(1, 1, 1, 0.8 * k), true, -1.0, true)
	if air >= 1.0:
		return
	_draw_air()


# A levegője: ívelt üvegcső a feje fölött, tele apró buborékkal; ahogy fogy, jobbról balra sorban kipukkannak.
func _draw_air() -> void:
	const PARTS := 24
	draw_set_transform(_head - position + Vector2(0, -27.0 + sin(_time * 2.2) * 0.6))
	var low := air < TODO_HURT_FROM
	var alarm := 0.5 + 0.5 * sin(_time * 9.0) if low else 0.0
	var glass := Color(0.74, 0.95, 1.0).lerp(Color(1.0, 0.45, 0.42), alarm)
	var body := PackedVector2Array()
	var deep := PackedColorArray()
	for i in PARTS + 1:
		body.append(_tube(i / float(PARTS), 1.0))
		deep.append(Color(0.10, 0.34, 0.46, 0.62))
	for i in PARTS + 1:
		body.append(_tube(1.0 - i / float(PARTS), -1.0))
		deep.append(Color(0.02, 0.07, 0.15, 0.78))
	var loop := body.duplicate()
	loop.append(body[0])
	draw_polyline(loop, AIR_INK, 2.6, true)
	draw_polygon(body, deep)
	# A levegő: buborékok, amik sorban kipukkannak.
	var left := air * BUBBLES
	for i in BUBBLES:
		var size := 0.85 + 0.85 * fposmod(i * 0.618, 1.0)
		var at := _tube(lerpf(0.03, 0.97, (i + 0.5) / BUBBLES) + sin(_time * 1.7 + i) * 0.004, sin(i * 2.4) * 0.5 + 0.12 * sin(_time * 2.6 + i * 1.9))
		var gone := i + 1.0 - left
		if gone <= 0.0:
			draw_circle(at, size, Color(glass, 0.42), true, -1.0, true)
			draw_arc(at, size, 0, TAU, 12, Color(glass, 0.95), 0.45, true)
			draw_circle(at + Vector2(-0.3, -0.35) * size, size * 0.3, Color.WHITE, true, -1.0, true)
		elif gone < 1.6:
			# Kipukkan: szétnyíló karika és apró szikrák.
			var k := gone / 1.6
			draw_arc(at, size + 3.4 * k, 0, TAU, 14, Color(glass, 1.0 - k), 0.8 - 0.5 * k, true)
			for s in 5:
				var way := Vector2.from_angle(TAU * s / 5.0 + i)
				draw_line(at + way * (size + 1.5 * k), at + way * (size + 1.5 * k + 2.0 * (1.0 - k)), Color(1, 1, 1, 1.0 - k), 0.6, true)
	# Az üveg két fala és a csillanás rajta.
	for wall: Array in [[1.0, 0, PARTS, 0.95, 0.7], [-1.0, 0, PARTS, 0.5, 0.5], [0.62, 4, 11, 0.75, 0.8], [0.62, 13, 15, 0.6, 0.8]]:
		var line := PackedVector2Array()
		for i in range(wall[1], wall[2] + 1):
			line.append(_tube(i / float(PARTS), wall[0]))
		draw_polyline(line, Color(glass if absf(wall[0]) == 1.0 else Color.WHITE, wall[3]), wall[4], true)
	# Rézfoglalatok: egy-egy a végeken, kunkorodó heggyel, és egy karcsú a közepén, kis gyönggyel.
	for side: float in [-1.0, 1.0]:
		var tip := _tube(0.5 + 0.5 * side, 0.0)
		var way := (tip - _tube(0.5 + 0.47 * side, 0.0)).normalized()
		_ring(tip - way * 0.6, way, 3.9, 1.5)
		_ring(tip + way * 1.8, way, 2.7, 1.1)
		var curl := PackedVector2Array()
		var fat := PackedFloat32Array()
		for i in 13:
			var t := i / 12.0
			curl.append(tip + way * 2.6 + way.rotated(-side * 2.6 * t) * 5.2 * sin(t * 2.0) + way.orthogonal() * side * -1.2 * t)
			fat.append(lerpf(1.5, 0.45, t))
		for i in 12:
			draw_line(curl[i], curl[i + 1], AIR_INK, fat[i] * 2.0 + 1.3, true)
		for i in 12:
			draw_line(curl[i], curl[i + 1], AIR_BRASS, fat[i] * 2.0, true)
		draw_circle(curl[-1], 1.5, AIR_INK, true, -1.0, true)
		draw_circle(curl[-1], 1.0, AIR_BRASS.lightened(0.35), true, -1.0, true)
	var top := _tube(0.5, 1.0)
	_ring(_tube(0.5, 0.0), Vector2.RIGHT, 5.0, 0.9)
	draw_circle(top + Vector2(0, -2.4), 2.5, AIR_INK, true, -1.0, true)
	draw_circle(top + Vector2(0, -2.4), 1.8, glass.darkened(0.18), true, -1.0, true)
	draw_circle(top + Vector2(-0.6, -3.0), 0.6, Color.WHITE, true, -1.0, true)


# Rézgyűrű a csövön: alul sötét, felül fényes.
func _ring(at: Vector2, way: Vector2, tall: float, wide: float) -> void:
	var up := way.orthogonal()
	if up.y > 0.0:
		up = -up
	draw_line(at - up * (tall + 0.7), at + up * (tall + 0.7), AIR_INK, wide * 2.0 + 1.4, true)
	draw_line(at - up * tall, at + up * tall, AIR_BRASS.darkened(0.25), wide * 2.0, true)
	draw_line(at - up * tall * 0.1, at + up * tall, AIR_BRASS, wide * 2.0, true)
	draw_line(at + up * tall * 0.35, at + up * tall * 0.85, AIR_BRASS.lightened(0.55), wide * 0.8, true)


# Az ívelt cső egy pontja: t a bal végétől a jobbig, off a közepétől a felső (1) vagy alsó (-1) faláig.
static func _tube(t: float, off: float) -> Vector2:
	var x := lerpf(-1.0, 1.0, t)
	var half := lerpf(2.5, 3.9, 1.0 - x * x)
	var out := Vector2(x * 0.62, -1.0).normalized()
	return Vector2(x * 33.0, -15.0 * (1.0 - x * x)) + out * half * off


# A növény a talaj lejtésével együtt dől, hogy a levelei ráfeküdjenek.
static func lean(shape: CaveShape, foot: Vector2) -> float:
	var left := shape.reach(foot + Vector2(-34, -60), Vector2.DOWN, 200.0)
	var right := shape.reach(foot + Vector2(34, -60), Vector2.DOWN, 200.0)
	return clampf((right - left).angle(), -0.75, 0.75) * 0.8


# A fenéken: két nagy, erezett levél, köztük három hajló szár, a végükön gallérlevelek; ezekben ül egy-egy slime.
static func plant(ink: SolidMesh, at: Vector3, paint: Callable, turn: float) -> void:
	ink.smooth = true
	ink.stuff = SolidMesh.Stuff.SMOOTH
	# A pontokat itt fordítja el, hogy a lapok iránya is a helyén legyen.
	var spin := Transform3D(Basis(Vector3.BACK, -turn), at)
	var green := Color(0.30, 0.56, 0.32)
	var tone := func(color: Color) -> Color: return paint.call(color, at)
	for k in STEMS.size():
		var stem: Array = STEMS[k]
		var line := PackedVector3Array()
		var fat := PackedFloat32Array()
		for i in 15:
			var t := i / 14.0
			var p: Vector2 = (stem[0] as Vector2).bezier_interpolate(stem[1], stem[2], stem[3], t)
			line.append(spin * Vector3(p.x, -p.y, 4.0 + 3.0 * k + 5.0 * sin(t * PI)))
			fat.append(lerpf(3.3, 2.1, t))
		ink.tube(line, fat, tone.call(green.darkened(0.18)), tone.call(green.lightened(0.18)), 9)
		# Gallér: hegyes levélkék a fej mögött, kifelé hajolva.
		var tip := line[-1]
		var along := (line[-1] - line[-2]).normalized()
		for spread: float in [-1.45, -0.65, 0.75, 1.5]:
			var way := Vector3(along.x, along.y, 0).normalized().rotated(Vector3.BACK, spread)
			_blade(ink, tip + Vector3(0, 0, -2.0), way, 15.5, 3.5, 0.35 * signf(spread), tone.call(green), tone.call(green.lightened(0.34)), 6)
	# A két levél: a bal meredeken áll, a jobb szélesen elterül.
	for leaf: Array in LEAVES:
		_leaf(ink, spin, leaf, tone.call(green.darkened(0.10)), tone.call(green.lightened(0.20)), tone.call(green.darkened(0.42)))


# Kis hegyes levél egy irányba; a bend oldalra hajlítja a hegyét.
static func _blade(ink: SolidMesh, root: Vector3, way: Vector3, long: float, wide: float, bend: float, dark: Color, light: Color, parts: int) -> void:
	var side := way.cross(Vector3.BACK).normalized()
	var before: Array[Vector3] = []
	for i in parts + 1:
		var t := i / float(parts)
		var half := wide * sin(PI * pow(t, 0.72)) + 0.4 * (1.0 - t)
		var mid := root + way * long * t + side * bend * long * t * t + Vector3(0, 0, 3.0 * sin(t * PI))
		var row: Array[Vector3] = [mid + side * half, mid + Vector3(0, 0, 0.8), mid - side * half]
		if i > 0:
			_strip(ink, before, row, dark.lerp(light, (i - 1.0) / parts), dark.lerp(light, t))
		before = row


static func _strip(ink: SolidMesh, before: Array[Vector3], row: Array[Vector3], a: Color, b: Color) -> void:
	for s in 2:
		ink.face(before[s], before[s + 1], row[s + 1], row[s], Vector3.BACK, a.darkened(0.10 * s), b.darkened(0.10 * s))


# Nagy levél a középerével és az oldalereivel. A leaf: {tő, hajlítás, hegy, fölső és alsó szélesség}.
static func _leaf(ink: SolidMesh, spin: Transform3D, leaf: Array, dark: Color, light: Color, vein: Color) -> void:
	const PARTS := 16
	var before: Array[Vector3] = []
	var spine := PackedVector3Array()
	var ribs: Array[PackedVector3Array] = []
	for i in PARTS + 1:
		var t := i / float(PARTS)
		var p := (leaf[0] as Vector2).bezier_interpolate(leaf[1], leaf[1], leaf[2], t)
		var q := (leaf[0] as Vector2).bezier_interpolate(leaf[1], leaf[1], leaf[2], minf(t + 0.02, 1.0)) - (leaf[0] as Vector2).bezier_interpolate(leaf[1], leaf[1], leaf[2], maxf(t - 0.02, 0.0))
		var side := q.normalized().orthogonal()
		var full := pow(sin(PI * clampf(pow(t, 0.80) * 0.97 + 0.03, 0.0, 1.0)), 0.80)
		var deep: float = leaf[5]
		var mid := Vector3(p.x, -p.y, deep + 7.0 * sin(t * PI))
		var up: Vector2 = side * float(leaf[3]) * full
		var low: Vector2 = -side * float(leaf[4]) * full
		var wave := sin(t * 15.0) * 1.2 * full
		var row: Array[Vector3] = [spin * (mid + Vector3(up.x, -up.y, 4.5 * full + wave)), spin * mid, spin * (mid + Vector3(low.x, -low.y, 5.5 * full - wave))]
		var way := spin.basis * Vector3(q.x, -q.y, 0).normalized()
		mid = spin * mid
		if i > 0:
			_strip(ink, before, row, dark.lerp(light, (i - 1.0) / PARTS), dark.lerp(light, t))
		before = row
		spine.append(mid + Vector3(0, 0, 1.0))
		if i in [4, 7, 10]:
			for edge: Vector3 in [row[0], row[2]]:
				var ahead := way * 7.0
				ribs.append(PackedVector3Array([mid + Vector3(0, 0, 1.0), mid.lerp(edge, 0.42) + ahead * 0.5 + Vector3(0, 0, 1.4), mid.lerp(edge, 0.76) + ahead + Vector3(0, 0, 1.6)]))
	var fat := PackedFloat32Array()
	for i in spine.size():
		fat.append(lerpf(1.3, 0.35, i / float(PARTS)))
	ink.tube(spine, fat, vein, vein, 5)
	for rib in ribs:
		ink.tube(rib, PackedFloat32Array([0.8, 0.7, 0.25]), vein, vein, 4)
