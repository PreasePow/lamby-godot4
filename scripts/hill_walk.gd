class_name HillWalk
extends RefCounted
## Futás egy ösvényen a játék síkjából a mélybe (vagy onnan vissza): hol tart, milyen gyorsan, és merre néz.
## A RoomWorld lépteti; a talajt a pálya floor_height() függvénye adja.

const PACE := 335.0
const STEP := 14.0

## Milyen gyorsan fut éppen (képpont/másodperc); a lépések üteme ehhez igazodik.
var pace := 0.0
var down := false
var _gone := 0.0
var _line := PackedVector3Array()


## A path pontjai (x, z), a játék síkjától befelé. A from: honnan indul fölfelé (x).
func _init(path: PackedVector2Array, floor_at: Callable, back: bool, from: float) -> void:
	down = back
	var flat := PackedVector2Array()
	for spot in path:
		# A torkolatig egyenletesen tér rá az ösvény közepére.
		flat.append(spot + Vector2((from - path[0].x) * (1.0 - smoothstep(0.0, 240.0, -spot.y)), 0))
	if down:
		flat.reverse()
	# Egyenletes közökre osztja, és a talajra teszi.
	var left := 0.0
	for i in flat.size() - 1:
		var long := flat[i].distance_to(flat[i + 1])
		while left < long:
			var at := flat[i].lerp(flat[i + 1], left / long)
			_line.append(Vector3(at.x, floor_at.call(at.x, at.y), at.y))
			left += STEP
		left -= long
	var last := flat[flat.size() - 1]
	_line.append(Vector3(last.x, floor_at.call(last.x, last.y), last.y))
	# A háló töréseit nem követi hajszálra.
	for n in 2:
		var soft := _line.duplicate()
		for i in range(1, _line.size() - 1):
			soft[i].y = (_line[i - 1].y + _line[i].y + _line[i + 1].y) / 3.0
		_line = soft
	pace = PACE if down else 0.0


func step(delta: float) -> void:
	var goal := PACE
	if down:
		# A torkolatnál lefékez.
		goal = clampf(sqrt(2.0 * 900.0 * maxf(0.0, _length() - _gone)), 40.0, PACE)
	pace = move_toward(pace, goal, 1100.0 * delta)
	_gone = minf(_gone + pace * delta, _length())


func _length() -> float:
	return (_line.size() - 1) * STEP


## A talpa helye.
func at() -> Vector3:
	var i := clampi(int(_gone / STEP), 0, _line.size() - 2)
	return _line[i].lerp(_line[i + 1], _gone / STEP - i)


## Merre néz: 0 = a néző felé, PI = háttal.
func heading() -> float:
	var i := clampi(int(_gone / STEP), 0, _line.size() - 2)
	var way := _line[mini(i + 5, _line.size() - 1)] - _line[maxi(i - 2, 0)]
	return atan2(way.x, way.z)


## Még ennyi ideig tart.
func left() -> float:
	return (_length() - _gone) / PACE
