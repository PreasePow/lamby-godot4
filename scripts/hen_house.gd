class_name HenHouse
extends RefCounted
## A tyúkól rendje: reggel egyenként, sorban jönnek ki a rámpán, este ugyanígy mennek be.
## Éjjel néha az egyik kidugja a fejét az ajtón.

# Ekkora hely marad két tyúk között a sorban (képpont).
const GAP := 40.0
# Ennyire jön előre, amikor csak a fejét dugja ki.
const PEEK := 27.0

# A belülről az udvarig vezető út pontjai és a hosszuk az elejétől mérve.
var _path := PackedVector3Array()
var _along := PackedFloat32Array([0.0])
# Hol ér a földre a rámpa.
var foot := 0.0
# A sorrend: elöl az, aki először ment be, és reggel először jön ki.
var line: Array[YardHen] = []
var _rng := RandomNumberGenerator.new()
var _wait := 8.0
var _curious: YardHen


## A home a tyúkól alja (FarmYard.coop), a floor_at a talaj magassága.
func _init(home: Vector3, floor_at: Callable) -> void:
	_rng.seed = 11
	for step in FarmYard.HEN_PATH:
		_path.append(home + step)
	foot = 0.0
	for i in range(1, _path.size()):
		foot += _path[i - 1].distance_to(_path[i])
	# Az út az udvaron folytatódik: itt áll sorba, aki bemenne.
	for spot: Vector2 in [Vector2(156, 22), Vector2(170, 52), Vector2(140, 78), Vector2(60, 84), Vector2(-60, 86)]:
		var at := Vector3(home.x + spot.x, 0, home.z + spot.y)
		at.y = floor_at.call(at.x, at.z)
		_path.append(at)
	for i in range(1, _path.size()):
		_along.append(_along[i - 1] + _path[i - 1].distance_to(_path[i]))


## Az út egy pontja, s képpontra a belső végétől.
func at(s: float) -> Vector3:
	for i in range(1, _path.size()):
		if s <= _along[i]:
			return _path[i - 1].lerp(_path[i], clampf((s - _along[i - 1]) / (_along[i] - _along[i - 1]), 0.0, 1.0))
	return _path[_path.size() - 1]


func length() -> float:
	return _along[_along.size() - 1]


## Beáll a sor végére, és megmondja, hányadik.
func join(hen: YardHen) -> int:
	if not line.has(hen):
		line.append(hen)
	return line.find(hen)


## Mehet-e tovább befelé: az előtte lévő már elég messze jár, vagy bent van.
func may_enter(hen: YardHen) -> bool:
	var place := line.find(hen)
	return place <= 0 or line[place - 1].inside() or line[place - 1].path_at < hen.path_at - GAP


## Indulhat-e kifelé: csak ha az előtte lévő már leért a pihenőről.
func may_leave(hen: YardHen) -> bool:
	var place := line.find(hen)
	return place <= 0 or not is_instance_valid(line[place - 1]) or line[place - 1].path_at > hen.path_at + GAP * 1.5


## Éjjel ezt hívja minden bent lévő tyúk; néha rákerül valamelyikre a sor.
func night(hen: YardHen, delta: float) -> bool:
	if _curious == hen:
		return true
	if _curious == null and hen == line[0]:
		_wait -= delta
		if _wait <= 0.0 and line.all(func(one: YardHen) -> bool: return one.inside()):
			_wait = _rng.randf_range(16.0, 44.0)
			_curious = line[_rng.randi() % line.size()]
	return false


func seen_enough() -> void:
	_curious = null
