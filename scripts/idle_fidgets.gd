class_name IdleFidgets
extends RefCounted
## Mit csinál Lamby, ha egy ideje nem irányítják: játszik a fülével, megnézi a lábát,
## vagy elábrándozik. Csak a pózokat adja, a mozgatást a PlayerRig3D végzi.

enum Kind { NONE, EAR, FOOT, DREAM }

# Látványidőzítések, másodpercben.
const FIRST_AFTER := 3.5
const PAUSE := Vector2(2.5, 4.5)
const LENGTH := {Kind.EAR: 4.2, Kind.FOOT: 4.0, Kind.DREAM: 7.0}

var kind := Kind.NONE
var _last := Kind.NONE
var _t := 0.0
var _wait := FIRST_AFTER
# 0 = semmi, 1 = teljesen felvette a pózt.
var _weight := 0.0
# Félbehagyáskor ennek a póznak a maradékából tér vissza.
var _shown := Kind.NONE


# Az idle azt mutatja, mióta áll nyugodtan; mozgásra vagy harcra nullázódik.
func update(idle: float, delta: float) -> void:
	if idle <= 0.0:
		kind = Kind.NONE
		_wait = FIRST_AFTER
	elif kind == Kind.NONE:
		_wait -= delta
		if _wait <= 0.0:
			_begin()
	else:
		_t += delta
		if _t >= LENGTH[kind]:
			kind = Kind.NONE
			_wait = randf_range(PAUSE.x, PAUSE.y)
	# Lassan veszi fel a pózt, de irányításra azonnal elengedi.
	var speed := 3.0 if kind != Kind.NONE else (3.5 if idle > 0.0 else 12.0)
	_weight = move_toward(_weight, float(kind != Kind.NONE), delta * speed)


func _begin() -> void:
	var choices := LENGTH.keys().filter(func(one: Kind) -> bool: return one != _last)
	kind = choices.pick_random()
	_last = kind
	_shown = kind
	_t = 0.0


func weight(of: Kind) -> float:
	return smoothstep(0.0, 1.0, _weight) if _shown == of else 0.0


func any_weight() -> float:
	return smoothstep(0.0, 1.0, _weight)


# Kétszer finoman meghúzza a fülét, közben morzsolgatja.
func ear_pull() -> float:
	var tug := smoothstep(0.9, 1.3, _t) - smoothstep(1.5, 1.8, _t) + smoothstep(2.3, 2.7, _t) - smoothstep(3.0, 3.3, _t)
	return tug + 0.12 * sin(_t * 9.0)


# A megemelt lábát forgatja, mintha nézegetné a patáját.
func foot(side: float, rest: Vector3, facing: float) -> Vector3:
	var w := weight(Kind.FOOT)
	if w <= 0.0:
		return rest
	if side != facing:
		return rest.lerp(Vector3(3.0 * side, -28.0, -1.0), w)
	var turn := _t * 3.4
	return rest.lerp(Vector3((7.0 + 2.2 * sin(turn)) * side, -17.5 + 1.8 * cos(turn), 14.0), w)


func hand(side: float, rest: Vector3, facing: float) -> Vector3:
	# Egyensúlyoz, amíg fél lábon áll.
	var balance := Vector3(20.0 * side, -3.0 + 1.6 * sin(_t * 3.4 + side), 1.0)
	rest = rest.lerp(balance, weight(Kind.FOOT))
	# Ábrándozás közben a mellkasához emeli a kezét.
	return rest.lerp(Vector3(5.5 * side, -4.5 + 0.8 * sin(_t * 2.2), 11.5), weight(Kind.DREAM))


# Merre néz: x = oldalra, y = felfelé.
func look(free: Vector2, facing: float) -> Vector2:
	free = free.lerp(Vector2(0.16 * facing, -0.12), weight(Kind.EAR))
	free = free.lerp(Vector2(0.10 * facing + 0.10 * sin(_t * 1.7), -0.42), weight(Kind.FOOT))
	return free.lerp(Vector2(0.22 * facing, 0.24), weight(Kind.DREAM))


# A fej oldalra billenése, radiánban.
func roll(facing: float) -> float:
	return -facing * 0.24 * weight(Kind.EAR) + facing * (0.10 + 0.07 * sin(_t * 2.2)) * weight(Kind.DREAM)


# Ábrándozva időnként behunyja a szemét.
func eyes_closed() -> float:
	var dozing := smoothstep(2.0, 2.2, _t) - smoothstep(4.6, 4.8, _t)
	return clampf(dozing, 0.0, 1.0) * weight(Kind.DREAM)
