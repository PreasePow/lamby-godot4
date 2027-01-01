class_name FollowCamera
extends Camera2D
## A játékost követő kamera.
## Oldalra kicsit előrenéz, hogy látsszon, mi jön. Függőlegesen a talajhoz igazodik, amin áll,
## ezért ugráskor nem ugrál. Eséskor lefelé néz és gyorsan követ. A pálya szélén megáll.
## Az értékek a látványt hangolják, nem a harcot.

# Ennyivel néz előre, és ennyi megtett út után fordul át a másik irányba.
@export var look_ahead := 120.0
@export var turn_distance := 40.0
# Hol álljon a talaj a képernyőn: 0 = a tetején, 1 = az alján.
@export var ground_line := 0.7
# Ilyen magasra ugorhat a talaj fölé, mielőtt a kamera utánamenne.
@export var jump_room := 190.0
# Eséskor ennyivel lát többet maga alá.
@export var fall_look := 150.0
# Kb. ennyi idő alatt éri utol a célját.
@export var side_time := 0.12
@export var lead_time := 0.45
@export var height_time := 0.3
@export var fall_time := 0.1

var target: CharacterBody2D
# A pálya területe; ezen kívülre nem lát ki.
var bounds := Rect2()

## Nagy teremben távolabbról néz (1 = megszokott távolság).
var wide := 1.0
var _wide := 1.0
## Kit tartson még a képen Lamby mellett: x a helye, y a talaj, amin áll (végtelen: senkit).
var company := Vector2.INF
var _with := Vector2.ZERO

var _lead := 0.0
var _lead_vel := 0.0
var _side := 1.0
var _turn_from := 0.0
var _ground := 0.0
var _vel := Vector2.ZERO
# Ráközelítés egy táblára: hová, mekkora nagyítással, és épp mennyire (0..1).
var _focus := Vector2.ZERO
var _close := 1.0
var _reading := false
var _near := 0.0
var _here := Vector2.ZERO
# Rázkódás ereje (képpont), magától elhal.
var _jolt := 0.0
var _jolt_time := 0.0


func _ready() -> void:
	# A játékos után lép, így nem marad le egy lépéssel.
	process_physics_priority = 10
	process_callback = CAMERA2D_PROCESS_PHYSICS
	ignore_rotation = true


## Azonnal a játékosra áll, úszás nélkül (pályaváltáskor és áthelyezéskor).
func snap(side := 0.0) -> void:
	if side != 0.0:
		_side = side
	_wide = wide
	_with = Vector2.ZERO
	_lead = look_ahead * _side
	_lead_vel = 0.0
	_vel = Vector2.ZERO
	_turn_from = target.global_position.x
	_ground = target.global_position.y
	_here = _inside(_goal())
	_near = 0.0
	_reading = false
	zoom = Vector2.ONE * _wide
	global_position = _here
	reset_physics_interpolation()


## Ráközelít egy pontra; a let_go() után visszatér a játékoshoz. Az at_once azonnal ott van.
func look_at_point(at: Vector2, close: float, at_once := false) -> void:
	_focus = at
	_close = close
	_reading = true
	if at_once:
		_near = 1.0


## Megrázza a képet: nagy ütésekhez, robbanáshoz.
func jolt(power: float) -> void:
	_jolt = maxf(_jolt, power)


func let_go() -> void:
	_reading = false


## 0 = a játékost követi, 1 = teljesen ráközelített.
func closeness() -> float:
	return smoothstep(0.0, 1.0, _near)


func _physics_process(delta: float) -> void:
	if target == null:
		return
	_turn(target.global_position.x)
	var lead := _damp(_lead, look_ahead * _side, _lead_vel, lead_time, delta)
	_lead = lead.x
	_lead_vel = lead.y

	var here := target.global_position.y
	var falling := here > _ground + 6.0
	var swims := target is PlayerController and (target as PlayerController).is_swimming()
	if target.is_on_floor() or falling or swims:
		_ground = here
	else:
		_ground = minf(_ground, here + jump_room)
	_mind_company(delta)
	var goal := _inside(_goal())
	var fast := falling and target.velocity.y > 400.0
	var x := _damp(_here.x, goal.x, _vel.x, side_time, delta)
	var y := _damp(_here.y, goal.y, _vel.y, fall_time if fast else height_time, delta)
	_vel = Vector2(x.y, y.y)
	_here = Vector2(x.x, y.x)
	_near = move_toward(_near, 1.0 if _reading else 0.0, delta / 0.75)
	var close := closeness()
	_wide = lerpf(_wide, wide, 1.0 - exp(-1.3 * delta))
	# Az átvezető a megszokott távolsághoz képest közelít.
	var nearer := pow(_close, close)
	zoom = Vector2.ONE * nearer * lerpf(_wide, 1.0, close)
	# Nagyítás közben úgy mozdul, hogy a kép egyenletesen siklik a táblára.
	var slide := (1.0 - 1.0 / nearer) / (1.0 - 1.0 / _close) if _close > 1.001 else close
	_jolt = move_toward(_jolt, 0.0, delta * (4.0 + _jolt * 4.5))
	_jolt_time += delta
	var shake := Vector2(sin(_jolt_time * 61.0) + 0.5 * sin(_jolt_time * 97.0), cos(_jolt_time * 53.0) + 0.5 * sin(_jolt_time * 83.0)) * _jolt * 0.6
	global_position = _here.lerp(_focus, slide if _near > 0.0 else 0.0) + shake


func _goal() -> Vector2:
	var view := get_viewport_rect().size / _wide
	var down := fall_look * smoothstep(400.0, 1000.0, target.velocity.y)
	return Vector2(target.global_position.x + _lead, _ground + view.y * (0.5 - ground_line) + down) + _with


# Egy nagy ellenfélnél oldalra kicsit felé húz, lefelé pedig annyira, hogy a talaj is látsszon; de Lamby a képen marad.
func _mind_company(delta: float) -> void:
	var want := Vector2.ZERO
	if company.is_finite():
		var view := get_viewport_rect().size / _wide
		var here := target.global_position
		want.x = clampf((company.x - here.x) * 0.5, -view.x * 0.24, view.x * 0.24) - _lead * 0.6
		var low := company.y + 70.0 - view.y * 0.5
		want.y = maxf(0.0, minf(low, here.y + view.y * 0.34) - (_ground + view.y * (0.5 - ground_line)))
	_with = _with.lerp(want, 1.0 - exp(-2.2 * delta))


# Csak akkor fordul át, ha tényleg elindult a másik irányba, egy apró visszalépésre nem.
func _turn(x: float) -> void:
	if (x - _turn_from) * _side > 0.0:
		_turn_from = x
	elif absf(x - _turn_from) > turn_distance:
		_side = -_side
		_turn_from = x


func _inside(at: Vector2) -> Vector2:
	if not bounds.has_area():
		return at
	var half := get_viewport_rect().size * 0.5 / _wide
	for axis in 2:
		var low := bounds.position[axis] + half[axis]
		var high := bounds.end[axis] - half[axis]
		# Ha a pálya keskenyebb a képernyőnél, középen marad.
		at[axis] = clampf(at[axis], low, high) if low < high else (low + high) * 0.5
	return at


# Túllendülés nélküli rugó. Visszaadja az új helyet (x) és sebességet (y).
func _damp(from: float, to: float, speed: float, time: float, delta: float) -> Vector2:
	var omega := 2.0 / time
	var decay := exp(-omega * delta)
	var gap := from - to
	var push := (speed + omega * gap) * delta
	return Vector2(to + (gap + push) * decay, (speed - omega * push) * decay)
