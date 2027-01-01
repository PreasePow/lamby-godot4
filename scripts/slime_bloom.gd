class_name SlimeBloom
extends RailEnemy
## Két vízi virág egymás mellett, mindegyiknek három hajtása van, és mindegyiken egy kis slime nő. Ha Lamby közel megy, követik és rátapadnak; ha öten rajta vannak, fölmásznak a fejére,
## és egy nagy slime-má olvadnak. Attól fogy a levegője: a felénél már sebződik, és ha elfogy, meghal.
## Védekezés: a szablya kettőt pukkaszt egy vágással, a Dash lerázza őket, a nagyot négy vágás szedi szét. A TODO_ értékek helyőrzők.

const COUNT := 6
# A hajtások végei a virág tövéhez képest.
const SHOOTS: Array[Vector2] = [Vector2(-50, -74), Vector2(5, -112), Vector2(54, -82)]
const TODO_MERGE := 5
const TODO_NOTICE := 190.0
const TODO_LEAVE := 620.0
const TODO_BIG_HITS := 4
# Ennyi másodpercre elég a levegője, innen sebződik, és másodpercenként ennyit.
const TODO_AIR := 11.0
const TODO_HURT_FROM := 0.5
const TODO_CHOKE := 16.0
const TODO_BACK := 30.0
const BIG := 23.0
const BUBBLES := 7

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
		slime.settle(i, feet[i / 3] + shoots(room.shape, feet[i / 3])[i % 3] - Vector2(0, Slime.SIZE * 0.8), _light, scene)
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
		if there.distance_to(foot - Vector2(0, 70)) > TODO_NOTICE or player.fallen or not room.shape.clear(foot - Vector2(0, 60), there):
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
	# A levegője: buborékok a feje fölött, sorban pukkannak ki.
	var left := air * BUBBLES
	for i in BUBBLES:
		var arc := lerpf(-0.95, 0.95, i / float(BUBBLES - 1))
		var at := _head + Vector2(sin(arc) * 58.0, -cos(arc) * 58.0 + 6.0 + sin(_time * 2.6 + i) * 1.4)
		var full := clampf(left - i, 0.0, 1.0)
		var size := 5.4 * (0.5 + 0.5 * full)
		if full <= 0.0:
			draw_arc(at, 2.4, 0, TAU, 12, Color(0.7, 0.85, 0.95, 0.22), 1.0, true)
			continue
		var low := air < TODO_HURT_FROM
		var tint := Color(1.0, 0.55, 0.55) if low and fposmod(_time, 0.5) < 0.25 else Color(0.78, 0.93, 1.0)
		draw_circle(at, size, Color(tint.r, tint.g, tint.b, 0.30), true, -1.0, true)
		draw_arc(at, size, 0, TAU, 20, Color(tint.r, tint.g, tint.b, 0.95), 1.3, true)
		draw_arc(at, size * 0.62, PI * 1.05, PI * 1.5, 8, Color(1, 1, 1, 0.95), 1.3, true)


# Lejtőn a domb felőli hajtás meredekebben nő, hogy a talaj ne takarja el a szárát.
static func shoots(shape: CaveShape, foot: Vector2) -> Array[Vector2]:
	var out: Array[Vector2] = []
	for one in SHOOTS:
		var hill := foot.y - shape.reach(foot + Vector2(one.x, -150.0), Vector2.DOWN, 300.0).y
		var steep := smoothstep(10.0, 46.0, hill)
		out.append(Vector2(one.x * lerpf(1.0, 0.42, steep), one.y - 34.0 * steep))
	return out


# A virág a fenéken: kétsoros, áttetszőn derengő szirmok, közepén pollenes bibék.
static func flower(ink: SolidMesh, at: Vector3, paint: Callable, dice: RandomNumberGenerator, stalks: Array[Vector2]) -> void:
	ink.smooth = true
	ink.stuff = SolidMesh.Stuff.SMOOTH
	var green := Color(0.22, 0.42, 0.26)
	ink.tube(PackedVector3Array([at + Vector3(4, -8, 0), at + Vector3(-3, 12, 2), at + Vector3(0, 30, 0)]), PackedFloat32Array([6.0, 4.6, 6.5]), paint.call(green, at), paint.call(green.lightened(0.2), at), 9)
	for ring in 2:
		var count := 9 if ring == 0 else 7
		for k in count:
			var a := TAU * (k + ring * 0.5) / count + dice.randf_range(-0.08, 0.08)
			var out := Vector3(cos(a), 0, sin(a) * 0.72)
			var side := Vector3(-sin(a), 0, cos(a) * 0.72)
			var long := 46.0 if ring == 0 else 31.0
			var rise := 8.0 if ring == 0 else 25.0
			var dark := Color(0.55, 0.24, 0.52) if ring == 0 else Color(0.80, 0.42, 0.66)
			var pale := Color(0.96, 0.72, 0.86) if ring == 0 else Color(1.0, 0.90, 0.88)
			var before: Array[Vector3] = []
			for i in 7:
				var t := i / 6.0
				var half := (11.5 if ring == 0 else 8.5) * pow(sin(PI * clampf(t * 0.82 + 0.12, 0.0, 1.0)), 0.75)
				var mid := at + Vector3(0, 29, 0) + out * long * t + Vector3(0, rise * t + 13.0 * t * t, 0)
				var row: Array[Vector3] = [mid - side * half + Vector3(0, 2.6 * (1.0 - t), 0), mid - Vector3(0, 1.8, 0), mid + side * half + Vector3(0, 2.6 * (1.0 - t), 0)]
				if i > 0:
					var c: Color = paint.call(dark.lerp(pale, (i - 1) / 6.0), at)
					var d: Color = paint.call(dark.lerp(pale, t), at)
					for s in 2:
						ink.quad(before[s], before[s + 1], row[s + 1], row[s], c, c.darkened(0.12), d.darkened(0.08), d)
						ink.quad(row[s], row[s + 1], before[s + 1], before[s], d.darkened(0.3), d.darkened(0.3), c.darkened(0.35), c.darkened(0.35))
				before = row
	for i in 13:
		var a := i * 2.4
		var r := 1.9 * sqrt(float(i))
		var foot := at + Vector3(cos(a) * r, 30, sin(a) * r)
		var tip := foot + Vector3(cos(a) * r * 0.7, 13.0 - r * 0.5, sin(a) * r * 0.7)
		ink.tube(PackedVector3Array([foot, tip]), PackedFloat32Array([0.9, 0.7]), paint.call(Color(0.9, 0.7, 0.4), at), paint.call(Color(1.0, 0.85, 0.5), at), 4)
		# A pora magától világít.
		ink.ball(tip, Vector3(2.1, 2.1, 2.1), Color(1.0, 0.86, 0.42, 0.0), 6, 4)
	# Három kunkorodó hajtás, a végükön kis kehely: ezeken nőnek a slime-ok.
	for shoot in stalks:
		var tip := at + Vector3(shoot.x, -shoot.y, 10.0)
		var bow := signf(shoot.x) * 16.0
		var line := PackedVector3Array()
		var fat := PackedFloat32Array()
		for i in 13:
			var t := i / 12.0
			var mid := at.lerp(tip, t) + Vector3(bow * sin(t * PI) + 4.0 * sin(t * 9.0), 6.0 * sin(t * PI), 8.0 * sin(t * PI))
			line.append(mid)
			fat.append(lerpf(3.4, 2.0, t))
		ink.tube(line, fat, paint.call(green, at), paint.call(Color(0.46, 0.72, 0.42), at), 8)
		for k in 6:
			var a := TAU * k / 6.0 + 0.3
			var out := Vector3(cos(a), 0, sin(a))
			var side := Vector3(-sin(a), 0, cos(a)) * 3.6
			var inner: Color = paint.call(Color(0.62, 0.86, 0.50), at)
			var outer: Color = paint.call(Color(0.98, 0.80, 0.90), at)
			var end := tip + out * 10.0 + Vector3(0, 6.5, 0)
			ink.tri(tip - side * 0.6, tip + side * 0.6, tip + out * 6.0 + side + Vector3(0, 2.0, 0), inner, inner, outer)
			ink.tri(tip - side * 0.6, tip + out * 6.0 + side + Vector3(0, 2.0, 0), tip + out * 6.0 - side + Vector3(0, 2.0, 0), inner, outer, outer)
			ink.tri(tip + out * 6.0 - side + Vector3(0, 2.0, 0), tip + out * 6.0 + side + Vector3(0, 2.0, 0), end, outer, outer, outer.lightened(0.15))
			ink.tri(end, tip + out * 6.0 + side + Vector3(0, 2.0, 0), tip + out * 6.0 - side + Vector3(0, 2.0, 0), outer, outer.darkened(0.2), outer.darkened(0.2))
		# Egy-egy levélke a szárán.
		var leaf := line[6]
		var way := Vector3(-signf(shoot.x + 0.1), 0.5, 0.3).normalized()
		var across := way.cross(Vector3.BACK).normalized() * 3.4
		for face: float in [1.0, -1.0]:
			ink.quad(leaf, leaf + way * 8.0 + across * face, leaf + way * 18.0, leaf + way * 8.0 - across * face, paint.call(green, at), paint.call(green.lightened(0.15), at), paint.call(green.lightened(0.35), at), paint.call(green.lightened(0.15), at))
