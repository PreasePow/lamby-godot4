class_name YardHen
extends Node3D
## Kapirgáló tyúk: sétál, csipeget, néha kotkodácsol, és arrébb szalad, ha Lamby a közelébe fut.
## Akinek van óla (HenHouse), este sorban megy be, reggel sorban jön ki. Csak látvány.

const CALLS := "res://assets/audio/sfx/tyuk_%02d.ogg"
# Az első hat halk kotyogás, a többi hosszabb kotkodácsolás.
const QUIET := 6
const ALL := 10
# Ekkor térnek nyugovóra, és ekkor kelnek (óra).
const TODO_BED := 19.3
const TODO_WAKE := 5.8

enum Stage { ROAM, TO_LINE, GOING_IN, INSIDE, COMING_OUT, SITTING }

# Egyszerre csak egy tyúk szól: eddig (másodperc) hallgat a többi.
static var _hush := 0.0
static var _calls: Array[AudioStream] = []

# Itt mászkál (x, z), képpontban.
var yard := Rect2(0, 0, 100, 40)
var floor_at: Callable
var coat := Color(0.95, 0.92, 0.86)
var house: HenHouse
# Hol tart az ól útján, a belső végétől mérve.
var path_at := 0.0
# A hangja a pálya síkjában szól, a helye szerint halkul.
var voice := AudioStreamPlayer2D.new()

var _head := MeshInstance3D.new()
var _stage := Stage.ROAM
var _settled := false
var _goal := Vector2.ZERO
var _speed := 0.0
var _timer := 0.0
var _peck := 0.0
var _step := 0.0
var _look := 0.0
var _last_call := -1
var _rng := RandomNumberGenerator.new()


## A törzse és a feje két külön háló, hogy csipegetni tudjon.
func build(look: Material, number: int) -> void:
	_rng.seed = number * 77 + 5
	var body := SolidMesh.new()
	body.rock(Vector3(0, 7, 0), Vector3(27, 19, 18), coat, _rng, 10, 5)
	body.rock(Vector3(-13, 14, 0), Vector3(12, 15, 6), coat.darkened(0.12), _rng, 7, 3)
	for z: float in [-8.0, 8.0]:
		body.rock(Vector3(-2, 11, z), Vector3(17, 10, 4), coat.darkened(0.08), _rng, 7, 3)
	for z: float in [-3.5, 3.5]:
		body.tube(PackedVector3Array([Vector3(1, 8, z), Vector3(2, 0, z)]), PackedFloat32Array([1.1, 0.9]), Color(0.93, 0.66, 0.3), Color(0.93, 0.66, 0.3), 4)
		body.box(Vector3(4, -0.4, z), Vector3(6, 1.2, 4), Color(0.93, 0.66, 0.3), Color(0.93, 0.66, 0.3))
	var trunk := MeshInstance3D.new()
	trunk.mesh = body.mesh()
	trunk.material_override = look
	add_child(trunk)
	var head := SolidMesh.new()
	head.tube(PackedVector3Array([Vector3(0, -3, 0), Vector3(3, 9, 0)]), PackedFloat32Array([5, 3.6]), coat, coat, 7)
	head.rock(Vector3(4, 7, 0), Vector3(9.5, 9, 8.5), coat, _rng, 8, 4)
	head.tube(PackedVector3Array([Vector3(8, 11, 0), Vector3(13, 10, 0)]), PackedFloat32Array([1.8, 0.3]), Color(0.95, 0.68, 0.28), Color(0.95, 0.68, 0.28), 5)
	for k in 3:
		head.rock(Vector3(1.6 + k * 2.4, 14.6, 0), Vector3(3, 4.6 - absf(k - 1.0), 2.2), Color(0.8, 0.22, 0.2), _rng, 6, 2)
	head.rock(Vector3(8, 6, 0), Vector3(2.4, 4, 2.4), Color(0.8, 0.22, 0.2), _rng, 6, 2)
	for z: float in [-3.9, 3.9]:
		head.rock(Vector3(6, 11, z), Vector3(1.7, 1.7, 1.4), Color(0.12, 0.1, 0.12), _rng, 6, 2)
	_head.mesh = head.mesh()
	_head.material_override = look
	_head.position = Vector3(10, 20, 0)
	add_child(_head)
	add_child(ContactShadow.under(20.0, 20.0))
	physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	voice.max_distance = 1000.0
	voice.attenuation = 1.4
	if _calls.is_empty():
		for i in ALL:
			_calls.append(load(CALLS % (i + 1)))


# Amíg a pálya nem látszott, telt az idő: a mostani órának megfelelő helyen folytatja.
func _enter_tree() -> void:
	_settled = false


func _settle(late: bool) -> void:
	_settled = true
	_head.position.y = 20.0
	if house != null and late:
		house.join(self)
		path_at = 0.0
		_stage = Stage.INSIDE
		visible = false
		return
	if house != null:
		house.line.erase(self)
	visible = true
	_stage = Stage.SITTING if late else Stage.ROAM
	position.x = _rng.randf_range(yard.position.x, yard.end.x)
	position.z = _rng.randf_range(yard.position.y, yard.end.y)
	position.y = floor_at.call(position.x, position.z)
	_goal = Vector2(position.x, position.z)


func inside() -> bool:
	return _stage == Stage.INSIDE


# A hang sorszáma 0-tól; ugyanazt kétszer egymás után nem mondja.
func _say(first: int, last: int, loud: float) -> void:
	var pick := _rng.randi_range(first, last)
	if pick == _last_call:
		pick = first + (pick - first + 1) % (last - first + 1)
	_last_call = pick
	voice.stream = _calls[pick]
	voice.volume_db = loud + _rng.randf_range(-2.0, 1.0)
	voice.pitch_scale = _rng.randf_range(0.94, 1.08)
	voice.play()
	_hush = voice.stream.get_length() + _rng.randf_range(1.2, 4.0)


func _process(delta: float) -> void:
	voice.position = Vector2(position.x, -position.y)
	var clock := get_tree().get_first_node_in_group("day_clock") as DayClock
	var late := clock != null and (clock.hour > TODO_BED or clock.hour < TODO_WAKE)
	if not _settled:
		_settle(late)
	_hush -= delta / 7.0
	match _stage:
		Stage.ROAM:
			if late:
				_stage = Stage.TO_LINE if house != null else Stage.SITTING
				return
			_roam(delta)
			_spread(delta)
			# Csipegetéskor lejjebb is ereszkedik, hogy a csőre elérje a földet.
			_head.position.y = 20.0 + minf(0.0, _head.rotation.z) * 4.5
		Stage.SITTING:
			_head.position.y = move_toward(_head.position.y, 13.0, delta * 8.0)
			position.y = move_toward(position.y, floor_at.call(position.x, position.z) - 5.0, delta * 8.0)
			if not late:
				_head.position.y = 20.0
				_stage = Stage.ROAM
		Stage.TO_LINE:
			# A sorban a helye: a rámpa aljától számolva, ahányadiknak érkezett.
			path_at = minf(house.foot + 14.0 + house.join(self) * HenHouse.GAP, house.length())
			var seat := house.at(path_at)
			if _walk(Vector2(seat.x, seat.z), 52.0, delta):
				_stage = Stage.GOING_IN
		Stage.GOING_IN:
			if house.may_enter(self):
				_follow(path_at - 40.0 * delta, -1.0, delta)
			else:
				_idle(delta)
			if path_at <= 0.0:
				_stage = Stage.INSIDE
				visible = false
		Stage.INSIDE:
			_night(late, delta)
		Stage.COMING_OUT:
			_follow(path_at + 40.0 * delta, 1.0, delta)
			if path_at >= house.foot + 26.0:
				_goal = Vector2(_rng.randf_range(yard.position.x, yard.end.x), _rng.randf_range(yard.position.y, yard.end.y))
				_speed = 40.0
				_timer = 3.0
				_stage = Stage.ROAM
				# Az utolsó is kijött: este újra sorba állnak.
				if house.line[house.line.size() - 1] == self:
					house.line.clear()


# Bent: reggel sorra kerül és kijön, éjjel néha kinéz az ajtón.
func _night(late: bool, delta: float) -> void:
	if not late:
		house.seen_enough()
		if house.may_leave(self):
			visible = true
			_look = 0.0
			_stage = Stage.COMING_OUT
			if _hush <= 1.0:
				_say(0, QUIET - 1, -14.0)
		return
	if not house.night(self, delta):
		return
	# Előrejön, amíg a feje kilátszik, körbenéz, aztán visszahúzódik.
	_look += delta
	visible = true
	var out := smoothstep(0.0, 0.9, _look) * (1.0 - smoothstep(3.4, 4.2, _look))
	path_at = HenHouse.PEEK * out
	position = house.at(path_at)
	rotation.y = -PI * 0.5
	_head.rotation = Vector3(0, 0.75 * sin(maxf(0.0, _look - 1.0) * 2.3) * out, 0)
	if _look > 1.4 and _look - delta <= 1.4 and _hush <= 1.0:
		_say(0, QUIET - 1, -20.0)
	if _look > 4.3:
		_look = 0.0
		path_at = 0.0
		visible = false
		_head.rotation = Vector3.ZERO
		house.seen_enough()


# Az ól útján halad; a side mutatja, merre néz (1 = kifelé).
func _follow(to: float, side: float, delta: float) -> void:
	var before := path_at
	path_at = clampf(to, 0.0, house.length())
	_step += absf(path_at - before) * 0.32
	var here := house.at(path_at)
	var ahead := house.at(path_at + 6.0 * side) - house.at(path_at - 6.0 * side)
	position = here + Vector3(0, absf(sin(_step)) * 1.4, 0)
	_face(Vector2(ahead.x, ahead.z), delta, 6.0)
	_head.rotation = Vector3(0, 0, lerpf(_head.rotation.z, 0.14 * sin(_step * 2.0), 1.0 - exp(-18.0 * delta)))


func _idle(delta: float) -> void:
	_head.rotation = Vector3(0, 0.3 * sin(Time.get_ticks_msec() * 0.002 + coat.g * 9.0), lerpf(_head.rotation.z, 0.0, 1.0 - exp(-8.0 * delta)))


func _face(way: Vector2, delta: float, quick := 9.0) -> void:
	if way.length_squared() > 0.0001:
		rotation.y = lerp_angle(rotation.y, atan2(-way.y, way.x), 1.0 - exp(-quick * delta))


# Egyenesen a cél felé lépked. Igaz, ha odaért.
func _walk(to: Vector2, pace: float, delta: float) -> bool:
	var here := Vector2(position.x, position.z)
	var way := to - here
	var go := minf(pace * delta, way.length())
	if way.length() > 0.5:
		here += way.normalized() * go
		_face(way, delta)
	_step += go * 0.32
	position = Vector3(here.x, floor_at.call(here.x, here.y) + absf(sin(_step)) * (1.6 if pace < 100.0 else 4.0), here.y)
	_head.rotation = Vector3(0, 0, lerpf(_head.rotation.z, 0.14 * sin(_step * 2.0), 1.0 - exp(-18.0 * delta)))
	return way.length() < 2.0


func _roam(delta: float) -> void:
	_timer -= delta
	var player := get_tree().get_first_node_in_group("player") as CharacterBody2D
	if player != null:
		var gap := position.x - player.global_position.x
		if absf(gap) < 130.0 and absf(player.velocity.x) > 200.0:
			if _speed < 100.0 and _hush < 1.0:
				_say(QUIET, ALL - 1, -7.0)
			_speed = 150.0
			_timer = 0.5
			_peck = 0.0
			_goal = Vector2(clampf(position.x + 90.0 * (signf(gap) if gap != 0.0 else 1.0), yard.position.x, yard.end.x), clampf(position.z - 14.0, yard.position.y, yard.end.y))
	if _timer <= 0.0:
		_timer = _rng.randf_range(0.7, 2.6)
		var walks := _rng.randf() < 0.66
		_speed = _rng.randf_range(22.0, 44.0) if walks else 0.0
		if _hush <= 0.0:
			var luck := _rng.randf()
			if luck < 0.12:
				_say(QUIET, ALL - 1, -13.0)
			elif luck < 0.6:
				_say(0, QUIET - 1, -16.0)
		if walks:
			_goal = Vector2(clampf(position.x + _rng.randf_range(-110, 110), yard.position.x, yard.end.x), clampf(position.z + _rng.randf_range(-26, 26), yard.position.y, yard.end.y))
			# A rámpától először kisétál az udvarra.
			if position.z < yard.position.y - 4.0:
				_goal.y = yard.position.y + 10.0
		_peck = 0.0 if walks else _timer
	if _speed > 0.0 and _walk(_goal, _speed, delta):
		_speed = 0.0
		_peck = _timer
	# Megállás után nem marad a lépés magasában.
	if _speed <= 0.0:
		position.y = move_toward(position.y, floor_at.call(position.x, position.z), delta * 30.0)
	# Csipegetéskor a feje a földig hajol.
	_peck = maxf(0.0, _peck - delta)
	if _peck > 0.0:
		var bow := -1.5 * smoothstep(0.1, 0.7, 0.5 + 0.5 * sin(_peck * 9.0)) * smoothstep(0.0, 0.25, _peck)
		_head.rotation = Vector3(0, 0, lerpf(_head.rotation.z, bow, 1.0 - exp(-18.0 * delta)))


# Ne lógjanak egymásba: ami túl közel van, attól lassan arrébb húzódik.
func _spread(delta: float) -> void:
	for other in get_parent().get_children():
		if other == self or other is not YardHen or not other.visible:
			continue
		var gap := Vector2(position.x - other.position.x, (position.z - other.position.z) * 1.7)
		if gap.length_squared() >= 30.0 * 30.0:
			continue
		var push := (gap.normalized() if gap != Vector2.ZERO else Vector2.RIGHT) * 26.0 * delta
		position.x = clampf(position.x + push.x, minf(position.x, yard.position.x), maxf(position.x, yard.end.x))
		position.z = clampf(position.z + push.y, minf(position.z, yard.position.y), maxf(position.z, yard.end.y))
		position.y = floor_at.call(position.x, position.z)
