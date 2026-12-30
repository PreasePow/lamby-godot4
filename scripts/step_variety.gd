class_name StepVariety
extends RefCounted
## Nincs két egyforma futólépés: mindegyik kicsit máshová ér le, más magasra lendül, és más az üteme.
## A két oldal sem teljesen egyforma, és néha jön egy nagyobb, ruganyosabb lépés.
## A lábra mindig csak levegőben hat, ezért a talajon lévő pata nem csúszik el.

# Mennyit térhet el egy lépés (képpont, illetve szorzó).
const WIDE := 1.1
const REACH := Vector2(-1.5, 2.4)
const HIGH := Vector2(0.8, 1.2)
const RATE := Vector2(0.94, 1.06)
const HOP := Vector2(0.82, 1.18)
const PUMP := Vector2(0.8, 1.06)
# Az egyik oldalával állandóan kicsit nagyobbat lép.
const SIDED: Array[float] = [-0.5, 0.7]
# Átlagosan ennyi lépésenként jön egy nagyobb, de sosem egymás után.
const LEAP_EVERY := 8

# Lábanként (0 = bal, 1 = jobb): hol ért le, hová érkezik legközelebb, milyen magasra lendül, és
# milyen ütemben telik a mostani lépése.
var landed: Array[Vector3] = [Vector3.ZERO, Vector3.ZERO]
var landing: Array[Vector3] = [Vector3.ZERO, Vector3.ZERO]
var high: Array[float] = [1.0, 1.0]
var paced: Array[float] = [1.0, 1.0]
# Karonként a lendítés nagysága.
var pump: Array[float] = [1.0, 1.0]
# A test felrepülése ebben a lépésben, és az egész futás üteme.
var hop := 1.0
var rate := 1.0

var _next_hop := 1.0
var _calm := 0
var _rng := RandomNumberGenerator.new()


## A lépés fázisa before-ról after-re jutott (radián, 0 = a bal láb leér, PI = a jobb).
## Visszaadja, mekkorát dobbant ebben a pillanatban: 0 = most nem ért le láb.
func advance(before: float, after: float, stance: float) -> float:
	var thud := 0.0
	for i in 2:
		if _passed(before, after, PI * i):
			thud = _next_hop
			_new_step(i)
		# A kar a lendítése közepén, a test a legmélyebb pontján vált, így egyik sem ugrik.
		for quarter in 2:
			if _passed(before, after, PI * (i + quarter + 0.5)):
				pump[i] = _rng.randf_range(PUMP.x, PUMP.y)
		if _passed(before, after, PI * (i + stance)):
			hop = _next_hop
	return thud


func _new_step(i: int) -> void:
	landed[i] = landing[i]
	paced[i] = _rng.randf_range(RATE.x, RATE.y)
	rate = paced[i]
	_calm += 1
	var leap := _calm > 3 and _rng.randi() % (LEAP_EVERY - 3) == 0
	if leap:
		_calm = 0
	landing[i] = Vector3(_rng.randf_range(-WIDE, WIDE), 0, REACH.y + 1.0 if leap else _rng.randf_range(REACH.x, REACH.y) + SIDED[i])
	high[i] = 1.3 if leap else _rng.randf_range(HIGH.x, HIGH.y)
	_next_hop = 1.32 if leap else _rng.randf_range(HOP.x, HOP.y) + SIDED[i] * 0.05


func _passed(before: float, after: float, mark: float) -> bool:
	return after > before and floorf((before - mark) / TAU) < floorf((after - mark) / TAU)
