class_name PlayerRig
extends Node2D
## Csak látvány: fej, test, karok, lábak rugós utánlengéssel.
## A szülő CharacterBody2D mozgását olvassa, a játékmenetet nem befolyásolja.

const WOOL := Color(0.96, 0.94, 0.9)
const SKIN := Color(0.36, 0.28, 0.3)
const SKIN_BACK := Color(0.24, 0.19, 0.21)
const LINE := Color(0.17, 0.13, 0.15)

@export var stiffness := 260.0
@export var damping := 18.0
@export var inertia := 0.6
@export var bob_height := 4.0
@export var lean_angle := 0.22
@export var squash_amount := 0.28

# Pontok a test közepéhez képest: fej, két kéz, két lábfej.
var _pos := {}
var _vel := {}
var _prev_velocity := Vector2.ZERO
var _phase := 0.0
var _facing := 1.0
# Törzs: összenyomódás (+) / nyúlás (-) rugóval, dőlés, ringás.
var _squash := 0.0
var _squash_vel := 0.0
var _lean := 0.0
var _time := 0.0
var _was_on_floor := true
var _torso := Transform2D.IDENTITY
var _look := 1.0
var _dust := 0.0

@onready var _body: CharacterBody2D = get_parent()


func _ready() -> void:
	var targets := _targets()
	for key: String in targets:
		_pos[key] = targets[key]
		_vel[key] = Vector2.ZERO


func _physics_process(delta: float) -> void:
	var velocity := _body.velocity
	if absf(velocity.x) > 5.0:
		_facing = signf(velocity.x)
	if _body.is_on_floor():
		_phase = fmod(_phase + absf(velocity.x) * delta * 0.07, TAU)

	_animate_torso(velocity, delta)

	# A test hirtelen sebességváltása ellentétes lökést ad a végtagoknak.
	var kick := (velocity - _prev_velocity) * inertia
	_prev_velocity = velocity

	# A fej és a szem nem ugrik át, hanem átfordul.
	_look = move_toward(_look, _facing, delta * 12.0)
	_dust = maxf(0.0, _dust - delta * 3.0)

	var targets := _targets()
	for key: String in targets:
		var target: Vector2 = targets[key]
		var v: Vector2 = _vel[key] - kick
		v += ((target - _pos[key]) * stiffness - v * damping) * delta
		var p: Vector2 = _pos[key] + v * delta
		# Ne szakadjanak el a testtől.
		p = target + (p - target).limit_length(12.0)
		# A lábfej nem süllyedhet a talajba.
		if key.begins_with("foot") and _body.is_on_floor() and p.y > 30.0:
			p.y = 30.0
			v.y = minf(v.y, 0.0)
		_pos[key] = p
		_vel[key] = v
	queue_redraw()


func _animate_torso(velocity: Vector2, delta: float) -> void:
	_time += delta
	var on_floor := _body.is_on_floor()
	if on_floor and not _was_on_floor:
		# Érkezés: minél gyorsabban esett, annál jobban összenyomódik.
		_dust = 1.0
		_squash_vel += squash_amount * 14.0 * clampf(_prev_velocity.y / 520.0, 0.3, 1.0)
	elif _was_on_floor and not on_floor and velocity.y < 0.0:
		_squash_vel -= squash_amount * 12.0
	_was_on_floor = on_floor

	_squash_vel += (-_squash * 220.0 - _squash_vel * 14.0) * delta
	_squash = clampf(_squash + _squash_vel * delta, -squash_amount, squash_amount)

	var run := clampf(absf(velocity.x) / 260.0, 0.0, 1.0)
	_lean = lerp_angle(_lean, lean_angle * velocity.x / 260.0, 1.0 - exp(-10.0 * delta))

	var bob := 0.0
	var breath := 0.0
	if on_floor:
		bob = -absf(sin(_phase)) * bob_height * run
		breath = sin(_time * 3.0) * 0.045 * (1.0 - run)

	# A csípő körül forgat és méretez, így a lábak a talajon maradnak.
	var hip := Vector2(0, 16)
	var size := Vector2(1.0 + _squash - breath * 0.5, 1.0 - _squash + breath)
	_torso = (
		Transform2D(0.0, hip + Vector2(0, bob))
		* Transform2D(_lean, Vector2.ZERO)
		* Transform2D(0.0, size, 0.0, Vector2.ZERO)
		* Transform2D(0.0, -hip)
	)


func _targets() -> Dictionary:
	var run := clampf(absf(_body.velocity.x) / 260.0, 0.0, 1.0)
	var air := not _body.is_on_floor()
	var t := {"head": _torso * Vector2(5.0 * _look, -22.0), "tail": _torso * Vector2(-15.0 * _look, 7.0)}
	for side: float in [-1.0, 1.0]:
		var s := "l" if side < 0.0 else "r"
		var step := _phase + (0.0 if side < 0.0 else PI)
		var swing := sin(step) * run
		# Csak az előrelendülő láb emelkedik fel.
		var lift := maxf(0.0, cos(step) * _facing) * run
		var foot := Vector2(7.0 * side + 11.0 * swing, 30.0 - 9.0 * lift)
		var hand := Vector2(22.0 * side - 9.0 * swing, 12.0)
		if air:
			foot = Vector2(8.0 * side, 26.0)
			hand = Vector2(24.0 * side, -4.0 if _body.velocity.y < 0.0 else -12.0)
		t["foot_" + s] = foot
		t["hand_" + s] = _torso * hand
	return t


func _draw() -> void:
	if _pos.is_empty():
		return
	_draw_dust()
	# A nézési iránytól távolabbi végtagok sötétebbek és a test mögött vannak.
	var back := "l" if _facing > 0.0 else "r"
	var front := "r" if _facing > 0.0 else "l"
	_arm(back, SKIN_BACK)
	_leg(back, SKIN_BACK)
	_leg(front, SKIN)
	_neck()
	_wool()
	_arm(front, SKIN)
	_head()


func _arm(side: String, color: Color) -> void:
	var x := -10.0 if side == "l" else 10.0
	_limb(_torso * Vector2(x, 1), _pos["hand_" + side], signf(x), color)


func _leg(side: String, color: Color) -> void:
	var x := -6.0 if side == "l" else 6.0
	_limb(_torso * Vector2(x, 14), _pos["foot_" + side], _facing, color)


func _wool() -> void:
	var puffs: Array[Vector2] = []
	for i in 8:
		puffs.append(_torso * (Vector2(0, 5) + Vector2.from_angle(TAU * i / 8.0) * 9.0))
	var tail: Vector2 = _pos["tail"]
	# Előbb a körvonal, utána a kitöltés, így csak a külső szél látszik.
	_dot(tail, 7.0, LINE)
	for puff in puffs:
		_dot(puff, 8.5, LINE)
	_dot(tail, 5.5, WOOL)
	for puff in puffs:
		_dot(puff, 7.0, WOOL)
	_dot(_torso * Vector2(0, 5), 11.0, WOOL)


# A törzstől a fejig nyúlik, így a fej lengését is követi.
func _neck() -> void:
	var base := _torso * Vector2(3.0 * _look, -1)
	var top: Vector2 = _pos["head"] + Vector2(-1.5 * _look, 4)
	draw_line(base, top, LINE, 10.0, true)
	draw_line(base, top, SKIN, 7.0, true)


func _head() -> void:
	var head: Vector2 = _pos["head"]
	# A fülek a fej függőleges mozgásával lebbennek.
	var flop := clampf(-_vel["head"].y * 0.03 - _body.velocity.y * 0.012, -7.0, 7.0)
	for side: float in [-1.0, 1.0]:
		var tip := head + Vector2(18.0 * side, 2.0 + flop)
		draw_line(head + Vector2(9.0 * side, -3), tip, LINE, 8.0, true)
		draw_line(head + Vector2(9.0 * side, -3), tip, SKIN, 6.0, true)
		_dot(tip, 3.0, SKIN)
	_dot(head, 13.0, LINE)
	_dot(head, 11.5, SKIN)
	for x: float in [-6.0, 0.0, 6.0]:
		_dot(head + Vector2(x, -10), 6.5, LINE)
	for x: float in [-6.0, 0.0, 6.0]:
		_dot(head + Vector2(x, -10), 5.0, WOOL)
	var blinking := fmod(_time, 3.2) > 3.05
	for x: float in [-4.0, 4.0]:
		var eye := head + Vector2(x + 3.0 * _look, -1)
		if blinking:
			draw_line(eye + Vector2(-2.5, 0), eye + Vector2(2.5, 0), LINE, 1.5, true)
		else:
			_dot(eye, 2.8, Color.WHITE)
			_dot(eye + Vector2(_look, 0), 1.4, Color.BLACK)
	_dot(head + Vector2(5.0 * _look, 5), 1.6, Color(0.93, 0.6, 0.63))


func _draw_dust() -> void:
	if _dust <= 0.0:
		return
	var spread := 12.0 + (1.0 - _dust) * 22.0
	for side: float in [-1.0, 1.0]:
		var color := Color(0.85, 0.85, 0.85, _dust * 0.6)
		_dot(Vector2(side * spread, 30), 5.0 * _dust, color)
		_dot(Vector2(side * spread * 0.6, 27), 3.5 * _dust, color)


func _dot(at: Vector2, radius: float, color: Color) -> void:
	draw_circle(at, radius, color, true, -1.0, true)


# Kétszakaszos végtag: a hajlat a megadott oldalra tér ki.
func _limb(from: Vector2, to: Vector2, bend: float, color: Color) -> void:
	var normal := (to - from).orthogonal().normalized()
	if normal.x * bend < 0.0:
		normal = -normal
	var joint := (from + to) * 0.5 + normal * 4.0
	var points := PackedVector2Array([from, joint, to])
	draw_polyline(points, LINE, 7.0, true)
	_dot(to, 4.5, LINE)
	_dot(from, 3.5, LINE)
	draw_polyline(points, color, 5.0, true)
	_dot(from, 2.5, color)
	_dot(joint, 2.5, color)
	_dot(to, 3.5, color)
