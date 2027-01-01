class_name SnareWeed
extends RailEnemy
## Rejtőző hínár: olyan, mint a többi, amíg Lamby a közelébe nem ér. Akkor összehúzza magát, rávágódik, kígyóként köré tekeredik és szorít.
## A szorítás egyre gyorsabban viszi az életét; a szablyával kell levágni. Ha alig maradt élete, a falhoz csapja.
## Mit mutat előre: a levelei összecsukódnak, hátrahajol, az erei fölizzanak, és suhog. A TODO_ értékek helyőrzők, nem balanszdöntések.

enum Mood { HIDE, STIR, LUNGE, MISS, WRAP, SWING, LET_GO, STUB }

const LOOK := preload("res://shaders/snare_weed.gdshader")
const POINTS := 36
# Lamby képe úszás közben ennyivel közelebb van a nézőhöz; a tekeredés ez elé és e mögé kerül.
const FIGURE := 66.0
const TODO_TALL := 250.0
# Ilyen közel ébred föl, ennyi ideig készül, és ilyen messzire ér el.
const TODO_NOTICE := 215.0
const TODO_WARN := 0.75
const TODO_REACH := 285.0
const TODO_LUNGE := 0.3
# Ennyi vágás kell, hogy elengedje.
const TODO_CUTS := 3
# A szorítás másodpercenként ennyit visz el, és 2,3 másodpercenként ennyiszer gyorsabb lesz.
const TODO_SQUEEZE := 14.0
const TODO_FASTER := 1.5
const STEP_SECONDS := 2.3
# Ha az élete a harc elején mértnek ennyi része alá ér, a falhoz csapja.
const LAST_SHARE := 0.2
const TODO_REGROW := 16.0
const TURNS := 2.6
# Szeszély: ekkora eséllyel csak cselez (visszahúzódik, aztán rövidebb jelzéssel csap le). Nem lehet rá számítani.
const TODO_FEINT := 0.35
const TODO_FEINT_WARN := 0.42
## Kikapcsolva kiszámítható (a próbákhoz).
static var fickle := true

var room: CaveRoom
var mood := Mood.HIDE
var root := Vector2.ZERO
var _t := 0.0
var _at: PackedVector2Array = []
var _speed: PackedVector2Array = []
var _near: PackedFloat32Array = []
var _open: PackedFloat32Array = []
var _look := ShaderMaterial.new()
var _body := MeshInstance3D.new()
var _aim := Vector2.ZERO
var _cuts := 0
var _wound := 0.0
var _rage := 0.0
var _whole := 1.0
var _life_before := 0.0
var _squeezed := 0.0
var _creak := 0.0
var _wall := Vector2.ZERO
var _from := Vector2.ZERO
var _phase := 0.0
var _slammed := false
# Most mennyi ideig jelez, és volt-e már csel ebben a támadásban.
var _warn := TODO_WARN
var _feint := false


func _init() -> void:
	reach = 52.0


func _ready() -> void:
	add_to_group("enemies")


func settle(where: Vector2, number: int) -> void:
	root = where
	_phase = number * 2.1
	var dice := RandomNumberGenerator.new()
	dice.seed = 90 + number
	_body.mesh = _mesh(dice)
	_look.shader = LOOK
	_body.material_override = _look
	_body.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	# A pontjait a shader adja, ezért a helye csak a láthatósághoz kell.
	_body.custom_aabb = AABB(Vector3(root.x - 420.0, -root.y - 260.0, -80), Vector3(840, 760, 240))
	room.stage_of(self).add_child(_body)
	var shine := room.light_at(Vector3(root.x, -root.y + 120.0, 0))
	_look.set_shader_parameter("light", Vector3(shine.r, shine.g, shine.b) * 1.25)
	begin()


func begin() -> void:
	mood = Mood.HIDE
	_t = 0.0
	_cuts = 0
	_rage = 0.0
	_whole = 1.0
	_at.resize(POINTS)
	_speed.resize(POINTS)
	_near.resize(POINTS)
	_open.resize(POINTS)
	for i in POINTS:
		_at[i] = _rest(i)
		_speed[i] = Vector2.ZERO
		_near[i] = 8.0
		_open[i] = 1.0
	position = root - Vector2(0, TODO_TALL * 0.5)
	_show()


func is_alive() -> bool:
	return mood != Mood.STUB


func holds() -> bool:
	return mood in [Mood.WRAP, Mood.SWING]


func hit() -> void:
	if mood in [Mood.STUB, Mood.LET_GO] or mood == Mood.SWING and _t > 0.3:
		return
	_wound = 1.0
	_cuts += 1
	CreatureVoice.play(self, "hinar_vagas", position, -2.0)
	_shreds(position, 7)
	for i in POINTS:
		_speed[i] += Vector2(randf_range(-1, 1), randf_range(-1, 1)) * 260.0
	if _cuts >= TODO_CUTS:
		_free()
		_go(Mood.STUB)
	elif mood in [Mood.HIDE, Mood.STIR, Mood.LUNGE]:
		_go(Mood.MISS)


# Elengedi, akit fog.
func _free() -> void:
	var player := room.player()
	if holds() and player != null:
		player.release()


func _go(next: Mood) -> void:
	mood = next
	_t = 0.0
	match next:
		Mood.STIR:
			CreatureVoice.play(self, "hinar_suhog", _at[POINTS - 1], -3.0)
		Mood.WRAP:
			_squeezed = 0.0
			_creak = 0.35
			_life_before = room.player().vitality
			CreatureVoice.play(self, "slime_tapad", position, -2.0, 0.6)


# Nyugalomban így áll: a sodrásban hajladozó szár.
func _rest(i: int) -> Vector2:
	var t := i / float(POINTS - 1)
	var sway := sin(_time * 0.8 + _phase + t * 1.6) * 20.0 * t * t + sin(_time * 1.9 + _phase * 1.7 + t * 3.0) * 6.0 * t
	return root + Vector2(sway + sin(t * 6.0 + _phase) * 9.0 * t, 6.0 - TODO_TALL * t)


func _exit_tree() -> void:
	if holds() and room != null and room.player() != null:
		room.player().release()
		mood = Mood.HIDE


func _physics_process(delta: float) -> void:
	_time += delta
	_t += delta
	_wound = move_toward(_wound, 0.0, delta * 3.0)
	var player := room.player()
	if player == null:
		return
	var there := player.global_position
	var away := there.distance_to(root)
	# Messziről csak a látvány kell, az is ritkán.
	_body.visible = away < 1700.0
	if away > 1700.0:
		return
	match mood:
		Mood.HIDE:
			var near := there.distance_to(root - Vector2(0, TODO_TALL * 0.45))
			if _t > 1.2 and player.is_physics_processing() and near < TODO_NOTICE and player.can_be_held() and room.shape.clear(root - Vector2(0, 40), there):
				_warn = TODO_WARN
				_feint = not fickle or randf() > TODO_FEINT
				_go(Mood.STIR)
		Mood.STIR:
			_aim = there + player.velocity * 0.16
			if _t >= _warn and not _feint:
				# Csel: visszahúzódik, mintha semmi sem történt volna; aztán mégis.
				_feint = true
				_warn = TODO_FEINT_WARN
				_t = -randf_range(0.5, 1.1)
			elif _t >= _warn:
				_go(Mood.LUNGE)
				_aim = root + (_aim - root).limit_length(TODO_REACH)
		Mood.LUNGE:
			if _t < TODO_LUNGE * 0.55:
				_aim = _aim.move_toward(there, 260.0 * delta)
			if _at[POINTS - 1].distance_to(there) < 40.0 and player.can_be_held():
				_go(Mood.WRAP)
				player.hold(there)
			elif _t > TODO_LUNGE + 0.12:
				_go(Mood.MISS)
		Mood.MISS:
			if _t > 1.7:
				_go(Mood.HIDE)
		Mood.WRAP:
			_squeeze(player, delta)
		Mood.SWING:
			_swing(player, delta)
		Mood.LET_GO:
			if _t > 1.6:
				_go(Mood.HIDE)
		Mood.STUB:
			if _t > TODO_REGROW and away > 320.0:
				_cuts = 0
				_go(Mood.HIDE)
	_move(player, delta)
	_show()


func _squeeze(player: PlayerController, delta: float) -> void:
	# Átvezető alatt nem szorít.
	if not player.is_physics_processing():
		return
	if not player.is_held() or player.fallen:
		_go(Mood.LET_GO)
		return
	_squeezed += delta
	if _squeezed > 0.5:
		player.drain(TODO_SQUEEZE * pow(TODO_FASTER, floorf((_squeezed - 0.5) / STEP_SECONDS)) * delta)
	_creak -= delta
	if _creak <= 0.0:
		_creak = maxf(0.7, 1.9 - _squeezed * 0.14)
		CreatureVoice.play(self, "hinar_szorit", player.global_position, -4.0, 1.0 + minf(_squeezed * 0.02, 0.2))
		get_tree().call_group("water_fx", "breathe", player.global_position + Vector2(0, -18), 1.0)
	if player.vitality > 0.0 and player.vitality <= _life_before * LAST_SHARE and _squeezed > 1.0:
		_from = player.global_position
		_wall = _pick_wall(_from)
		_slammed = false
		_go(Mood.SWING)


# A legközelebbi sziklafal, amihez oda lehet csapni; lehetőleg oldalt vagy fölül.
func _pick_wall(from: Vector2) -> Vector2:
	var best := room.shape.reach(from, Vector2.DOWN, 400.0)
	var least := INF
	for i in 12:
		var way := Vector2.from_angle(TAU * i / 12.0)
		var at := room.shape.reach(from, way, 420.0)
		var far := at.distance_to(from)
		var cost := absf(far - 150.0) + (160.0 if way.y > 0.4 else 0.0) + (600.0 if far > 410.0 else 0.0)
		if cost < least:
			least = cost
			best = at
	return best - (best - from).normalized() * 22.0


# Meglendíti, és a falhoz csapja.
func _swing(player: PlayerController, _delta: float) -> void:
	const WIND := 0.42
	const FLY := 0.17
	var way := (_wall - _from).normalized()
	if _t < WIND:
		player.hold(_from - way * 46.0 * smoothstep(0.0, WIND, _t), 16.0)
	elif _t < WIND + FLY:
		var k := (_t - WIND) / FLY
		player.hold((_from - way * 46.0).lerp(_wall, k * k), 60.0)
	elif not _slammed:
		_slammed = true
		player.hold(_wall, 60.0)
		CreatureVoice.play(self, "hinar_csap", _wall, 2.0)
		room.slam(_wall, 1.0)
		_shreds(_wall, 5)
		for i in 5:
			get_tree().call_group("water_fx", "breathe", _wall + Vector2(randf_range(-20, 20), randf_range(-14, 14)), 1.3)
		player.release()
		player.velocity = -way * 60.0
		player.drain(INF)
		_go(Mood.LET_GO)


# Minden pont rugón követi a célját; a hegye felé lazábban, ezért ostorként csap, és késve tekeredik.
func _move(player: PlayerController, delta: float) -> void:
	var there := player.global_position
	var rage := 0.0
	var side := signf(there.x - root.x) if absf(there.x - root.x) > 4.0 else 1.0
	for i in POINTS:
		var t := i / float(POINTS - 1)
		var goal := _rest(i)
		var near := 8.0
		var open := 1.0
		var stiff := 46.0
		var damp := 7.0
		match mood:
			Mood.STIR:
				# Ellenkező irányba húzódik, S alakban megfeszül, remeg.
				var k := smoothstep(0.0, _warn * 0.8, _t)
				var coiled := root + Vector2(-side * 74.0 * sin(t * PI * 0.62) + side * 34.0 * t * t, 6.0 - TODO_TALL * (0.72 * t))
				coiled.x += side * 30.0 * sin(t * TAU * 1.2) * t + sin(_time * 46.0 + i) * 1.8 * k * t
				goal = goal.lerp(coiled, k)
				open = lerpf(1.0, 0.25, k)
				stiff = 120.0
				damp = 13.0
				rage = k
			Mood.LUNGE:
				var k := clampf(_t / TODO_LUNGE, 0.0, 1.0)
				var bow := root.lerp(_aim, t) + Vector2(-side * 46.0 * sin(t * PI) * (1.0 - k), -70.0 * sin(t * PI) * (1.0 - 0.6 * k))
				goal = bow
				near = lerpf(8.0, FIGURE + 20.0, t * k)
				open = 0.2
				stiff = lerpf(900.0, 420.0, t)
				damp = 26.0
				rage = 1.0
			Mood.MISS:
				var k := smoothstep(1.7, 0.5, _t)
				goal += Vector2(side * 60.0 * sin(t * PI * 0.9), TODO_TALL * 0.35 * t * t) * k
				stiff = 24.0
				damp = 4.0
				open = 1.0 - 0.5 * k
				rage = 0.3 * k
			Mood.WRAP, Mood.SWING:
				goal = _coil(i, t, there, side)
				near = _near[i]
				open = 0.35
				stiff = 1500.0 if mood == Mood.SWING else 700.0
				damp = 44.0 if mood == Mood.SWING else 34.0
				rage = 0.75 + 0.25 * sin(_time * 7.0)
			Mood.LET_GO:
				stiff = 16.0
				damp = 4.5
			Mood.STUB:
				goal = root + Vector2(sin(_time + t * 3.0) * 3.0, 6.0 - TODO_TALL * t * 0.9)
				stiff = 40.0
		if i == 0:
			goal = root + Vector2(0, 8)
			stiff = 2000.0
			damp = 60.0
		if not mood in [Mood.WRAP, Mood.SWING]:
			_near[i] = lerpf(_near[i], near, 1.0 - exp(-delta * 9.0))
		_open[i] = lerpf(_open[i], open, 1.0 - exp(-delta * 8.0))
		for k in 2:
			_speed[i] += ((goal - _at[i]) * stiff - _speed[i] * damp) * delta * 0.5
			_at[i] += _speed[i] * delta * 0.5
	_rage = lerpf(_rage, rage, 1.0 - exp(-delta * 10.0))
	_whole = move_toward(_whole, 0.22 if mood == Mood.STUB else 1.0, delta * (2.4 if mood == Mood.STUB else 0.35))
	position = there if holds() else _at[POINTS / 2] if mood != Mood.LUNGE else _at[POINTS * 3 / 4]


# A tekeredés: a szár a testéig ér, onnan csavarvonalban köré fut. Lassan körbekúszik, és lüktetve szorul.
func _coil(i: int, t: float, there: Vector2, side: float) -> Vector2:
	const MEET := 0.36
	var wrapped := smoothstep(0.0, 0.55, _t) if mood == Mood.WRAP else 1.0
	var beat := pow(0.5 + 0.5 * sin(_squeezed * TAU / 1.15), 2.0)
	var wide := lerpf(30.0, 20.5, minf(1.0, _squeezed / 3.0)) - 3.2 * beat * minf(1.0, _squeezed)
	wide += 9.0 * _wound
	if t < MEET:
		var k := t / MEET
		var foot := there + Vector2(-side * wide, 24.0)
		var middle := root.lerp(foot, 0.5) + Vector2(-side * 34.0 + sin(_time * 2.0) * 6.0, 10.0)
		_near[i] = lerpf(8.0, FIGURE - 20.0, k * k)
		return root.lerp(middle, k).lerp(middle.lerp(foot, k), k)
	var u := (t - MEET) / (1.0 - MEET)
	var turn := PI * (1.0 if side > 0.0 else 0.0) - side * TAU * TURNS * u * lerpf(0.35, 1.0, wrapped) - side * _squeezed * 0.35
	_near[i] = FIGURE + (wide + 8.0) * sin(turn) * 1.15
	# A vége a nyaka köré ér, és a hegye elemelkedik.
	var high := lerpf(25.0, -17.0, pow(u, 0.9))
	return there + Vector2(cos(turn) * wide * lerpf(1.25, 0.82, u), high - 5.0 * sin(turn))


func _show() -> void:
	var spine := PackedVector4Array()
	for i in POINTS:
		spine.append(Vector4(_at[i].x, -_at[i].y, _near[i], _open[i]))
	_look.set_shader_parameter("spine", spine)
	_look.set_shader_parameter("rage", _rage)
	_look.set_shader_parameter("flash", _wound * _wound)
	_look.set_shader_parameter("whole", _whole)


# Levágott levéldarabok.
func _shreds(at: Vector2, count: int) -> void:
	for i in count:
		room.shred(at + Vector2(randf_range(-22, 22), randf_range(-26, 26)))


func _draw() -> void:
	pass


# Egyenes szár három összefonódó ágból, körülötte levelek. VERTEX.xz = mennyire áll ki, VERTEX.y = mennyire előre, UV = (hol tart, levél-e).
# COLOR.a = 0: ér, ami támadáskor izzik.
static func _mesh(dice: RandomNumberGenerator) -> ArrayMesh:
	var tool := SurfaceTool.new()
	tool.begin(Mesh.PRIMITIVE_TRIANGLES)
	const ROWS := 110
	const SIDES := 6
	for strand in 3:
		for r in ROWS:
			for s in SIDES:
				var quad: Array[Vector4] = []
				for c: Vector2i in [Vector2i(0, 0), Vector2i(0, 1), Vector2i(1, 1), Vector2i(1, 0)]:
					var t := (r + c.x) / float(ROWS)
					var round_ := TAU * (s + c.y) / SIDES
					var thick := lerpf(4.1, 1.5, pow(t, 0.8)) * (1.0 + 0.16 * sin(t * 90.0 + strand))
					var twine := TAU * strand / 3.0 + t * 30.0
					var middle := Vector2(cos(twine), sin(twine)) * lerpf(3.2, 0.9, t)
					var at := middle + Vector2(cos(round_), sin(round_)) * thick
					quad.append(Vector4(at.x, at.y, t, 0.0))
				var tone := Color(0.24, 0.31, 0.13).lerp(Color(0.44, 0.50, 0.22), r / float(ROWS))
				tone = tone.darkened(0.16 * strand)
				# Az egyik ágon fut végig az ér.
				tone.a = 0.0 if strand == 1 and s < 2 else 1.0
				_quad(tool, quad, tone, tone)
	for i in 46:
		var t := 0.05 + 0.93 * i / 46.0
		var turn := i * 2.4 + dice.randf_range(-0.4, 0.4)
		var out := Vector2(cos(turn), sin(turn))
		var long := lerpf(46.0, 25.0, t) * dice.randf_range(0.8, 1.2)
		var wide := lerpf(8.5, 5.0, t)
		var dark := Color(0.20, 0.30, 0.12).lerp(Color(0.30, 0.36, 0.12), dice.randf())
		var tip := Color(0.56, 0.62, 0.28).lerp(Color(0.62, 0.44, 0.26), dice.randf() * 0.6)
		const PARTS := 6
		for k in PARTS:
			var quad: Array[Vector4] = []
			var lift: Array[float] = []
			for c: Vector2i in [Vector2i(0, 0), Vector2i(0, 1), Vector2i(1, 1), Vector2i(1, 0)]:
				var u := (k + c.x) / float(PARTS)
				var half := wide * pow(sin(PI * clampf(u * 0.88 + 0.08, 0.0, 1.0)), 0.7) * (1.0 + 0.2 * sin(u * 17.0 + i))
				var s := -1.0 if c.y == 0 else 1.0
				var at := out * (3.0 + long * u) + Vector2(-out.y, out.x) * 0.0
				quad.append(Vector4(at.x, at.y, t + s * half / 250.0, 1.0))
				lift.append(long * 0.42 * u * u)
			_quad(tool, quad, dark.lerp(tip, k / float(PARTS)), dark.lerp(tip, (k + 1) / float(PARTS)), lift)
			# A levél középere.
			var vein: Array[Vector4] = []
			for c: Vector2i in [Vector2i(0, 0), Vector2i(0, 1), Vector2i(1, 1), Vector2i(1, 0)]:
				var u := (k + c.x) / float(PARTS)
				var s := (-1.0 if c.y == 0 else 1.0) * (1.0 - u)
				var at := out * (3.6 + long * u)
				vein.append(Vector4(at.x * 1.01, at.y * 1.01 + 0.5, t + s * 1.1 / 250.0, 1.0))
			var line := Color(0.34, 0.36, 0.18, 0.0)
			_quad(tool, vein, line, line, lift)
	return tool.commit()


static func _quad(tool: SurfaceTool, quad: Array[Vector4], from: Color, to: Color, lift: Array[float] = [0.0, 0.0, 0.0, 0.0]) -> void:
	for k: int in [0, 1, 2, 0, 2, 3]:
		tool.set_color(from if k < 2 else to)
		tool.set_uv(Vector2(clampf(quad[k].z, 0.0, 1.0), quad[k].w))
		tool.add_vertex(Vector3(quad[k].x, lift[k], quad[k].y))
