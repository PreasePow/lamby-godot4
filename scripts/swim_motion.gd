class_name SwimMotion
extends RefCounted
## Lamby úszómozdulatai: mit csinál a törzse, a karja és a lába a víz alatt. A figurát a PlayerRig3D mozgatja, innen csak a számokat kéri.
## Kétféle úszása van, a beállításokban váltható. A TODO_ értékek kipróbálható helyőrzők.

## FLUTTER: a lábai folyamatosan, felváltva pörögnek, és időnként egyet mellúszik. WAVE: delfinként az egész teste egyetlen hullám.
enum Style { FLUTTER, WAVE }

static var style := Style.FLUTTER

## Két mellúszó karcsapás között ennyi idő telik el nagyjából, és egy ennyi ideig tart (mp).
const TODO_breast_every := 2.4
const TODO_breast_time := 1.55
const BONE := 9.5
# Karcsapás delfinezve, a törzséhez képest: az álla alatt nyújtózik, megfogja a vizet, húz, hátratol, a csípője mellett
# túllendül, ott kivárva siklik, aztán a mellkasához simítva hozza előre. A siklás alatt sem áll meg egészen.
const WAVE_PATH: Array[Vector3] = [Vector3(7, 12, 15), Vector3(14, 9, 17), Vector3(16, -4, 17), Vector3(13, -16, 9), Vector3(12, -20.5, -1), Vector3(13, -20.3, -4), Vector3(12.5, -20.5, -2), Vector3(10, -11, 7), Vector3(7, 2, 15)]
const WAVE_TIMES: Array[float] = [0.0, 0.1, 0.2, 0.29, 0.38, 0.5, 0.64, 0.78, 0.9]
# Egy mellúszó tempó: a teste mellől előrecsúsztatja a kezét, kinyújtózik, kifelé söpör, húz, és visszasimul a csípőjéhez.
const BREAST_PATH: Array[Vector3] = [Vector3(12.5, -20.5, -2), Vector3(10, -13, 6), Vector3(7, 0, 14), Vector3(6.5, 12, 15), Vector3(9.5, 13.5, 15), Vector3(17, 7, 17), Vector3(17, -5, 17), Vector3(13.5, -16, 9), Vector3(12, -20.8, 0), Vector3(13, -20.3, -4.5)]
const BREAST_TIMES: Array[float] = [0.0, 0.1, 0.2, 0.3, 0.39, 0.48, 0.56, 0.63, 0.7, 0.82]
# Delfinezve az emelkedő-süllyedő ív és a testhullám fázisa a karcsapáshoz képest.
const RISE := 1.2
const BEAT := 0.9

# Lábtempó közben is lágyan ringatózik a teste: ilyen gyorsan (rad/mp).
const GENTLE := 2.7

## Mennyire halad: 0 = egy helyben lebeg, 1 = teljes tempó.
var flow := 0.0
## A delfinező karcsapás üteme (0..TAU).
var beat := 0.0
## Igaz abban a pillanatban, amikor húzni kezd: ilyenkor szól a karcsapás hangja.
var pulled := false
# A lábtempó üteme; a mellúszó tempó hol tart (1 fölött épp nincs), és mikor jön a következő.
var _kick := 0.0
var _breast := 2.0
var _wait := 1.0
var _calm := 0.0
var _pull_was := 0.0


## quiet: nyugodtan úszik, nem pördül és nem vág, tehát kezdhet új mellúszó tempót.
func advance(speed: float, swims: bool, quiet: bool, delta: float) -> void:
	_calm += delta
	if swims and flow < 0.2 and speed > 0.3:
		# Indulásnál rögtön húzással kezd.
		beat = TAU * 0.12
		_breast = 0.36
	flow = lerpf(flow, smoothstep(0.12, 0.7, speed), 1.0 - exp(-3.2 * delta))
	beat = fposmod(beat + delta * lerpf(2.4, 5.6, speed) * lerpf(0.92, 1.14, pulling()), TAU)
	_kick = fposmod(_kick + delta * lerpf(8.0, 17.5, speed), TAU)
	if _breast < 1.0:
		_breast += delta / TODO_breast_time
	elif flow > 0.6 and quiet:
		_wait -= delta
		if _wait <= 0.0:
			_breast = 0.0
			_wait = randf_range(0.75, 1.3) * TODO_breast_every
	var now := pulling()
	pulled = swims and now > 0.5 and _pull_was <= 0.5
	_pull_was = now


## Mennyire húz épp a karjával (0..1).
func pulling() -> float:
	if style == Style.WAVE:
		return smoothstep(0.08, 0.2, beat / TAU) * (1.0 - smoothstep(0.42, 0.56, beat / TAU))
	return _step(0.42, 0.5) * (1.0 - _step(0.62, 0.7))


# Hol tart a mellúszó tempó két pontja között; amikor épp nincs, nulla.
func _step(from: float, to: float) -> float:
	return smoothstep(from, to, _breast) if _breast < 1.0 else 0.0


# Lágy púp a mellúszó tempó egy pontja körül.
func _hump(at: float, wide: float) -> float:
	return exp(-pow((_breast - at) / wide, 2.0)) if _breast < 1.0 else 0.0


func _mix(still: float, moving: float) -> float:
	return lerpf(still, moving, flow)


## Mennyivel billen az egész teste előre. Az orra mindig arra néz, amerre épp halad: emelkedéskor föl, süllyedéskor le.
func lean() -> float:
	return _mix(0.022 * sin(_calm * 0.9), -0.075 * cos(beat - RISE) if style == Style.WAVE else 0.11 * _hump(0.26, 0.12) - 0.13 * _hump(0.54, 0.12) - 0.035 * cos(_calm * GENTLE))


## A törzse elfordulása.
func trunk() -> Vector3:
	# Egy helyben lebegve a törzse nyugodt, csak a karja és a lába dolgozik.
	var still := Vector3(0.018 * sin(_calm * 0.9 + 0.8), 0.07 * sin(_calm * 0.8), 0.012 * sin(_calm * 0.7))
	if style == Style.WAVE:
		# A testhullám két pontját köti össze: a vállát és a csípőjét. Nyújtózáskor a mellkasa kicsit lebukik, húzáskor megemelkedik.
		return still.lerp(Vector3(atan((_ripple(2.0) - _ripple(-12.0)) / 14.0) + 0.07 * cos(beat + 0.3), 0.0, 0.0), flow)
	# A felváltva rúgó lábai a csípőjét finoman csavarják; tempózáskor a mellkasa lebukik, aztán a húzástól fölemelkedik.
	return still.lerp(Vector3(0.12 * _hump(0.29, 0.1) - 0.22 * _hump(0.54, 0.1) + 0.045 * sin(_calm * GENTLE - 0.9), 0.13 * sin(_kick - 0.4), 0.0), flow)


## Mennyivel tolódik a törzse a hasa felé.
func shift() -> float:
	return (_ripple(2.0) * 12.0 + _ripple(-12.0) * 2.0) / 14.0 * flow if style == Style.WAVE else 0.0


func head_shift() -> float:
	return _ripple(21.0) if style == Style.WAVE else 0.0


## Mennyivel nyúlik meg, amikor kinyújtózik.
func stretch() -> float:
	return flow * (0.03 * cos(beat - 0.2) if style == Style.WAVE else 0.06 * _hump(0.36, 0.1))


## A feje bólintása: majdnem nyugodt, a teste mozog alatta.
func nod() -> float:
	return flow * (0.06 * cos(beat - RISE - 0.3) if style == Style.WAVE else 0.06 * _hump(0.28, 0.12) - 0.1 * _hump(0.56, 0.13))


## Mennyivel jár a menetiránya mentén előrébb, és mennyivel fölötte: a lökésektől meglódul, aztán kisiklik belőlük.
func drift() -> Vector2:
	if style == Style.WAVE:
		return Vector2(3.6 * sin(beat - 2.4), 4.0 * sin(beat - RISE)) * flow
	return Vector2(4.0 * (_step(0.24, 0.42) - _step(0.5, 1.0)) + 4.5 * (_step(0.46, 0.68) - _step(0.7, 1.0)) - 2.0 * (_step(0.0, 0.14) - _step(0.2, 0.34)),
			2.2 * sin(_calm * GENTLE) + 5.5 * (_step(0.46, 0.68) - _step(0.7, 1.0)) - 2.5 * (_step(0.12, 0.32) - _step(0.42, 0.56))) * flow


# A testhullám: mennyivel tér ki a teste előre (a hasa felé) a hossztengelyétől az y magasságban. A fejénél szinte áll,
# a lábujja felé egyre nagyobb, és egyre később ér oda. Minden testrész ebből számol, ezért nem eshet szét a mozgás.
func _ripple(y: float, late := 0.0) -> float:
	var f := clampf((21.0 - y) / 57.0, 0.0, 1.05)
	# Egy karcsapásra két rúgás jut; a nagyobbik a kinyújtózáskor.
	var power := 0.9 + 0.1 * cos(beat - 0.4)
	return (0.6 + 2.0 * f + 11.0 * pow(f, 2.6)) * power * sin(beat * 2.0 + BEAT - 3.9 * f - late)


# Lábtempó: ugyanez csak a csípőjétől lefelé, a két lábán ellentétesen. Gyors, de kicsi: a lába a teste vonalában marad.
func _flutter(y: float, side: float) -> float:
	var f := clampf((-12.0 - y) / 24.0, 0.0, 1.0)
	return (0.3 + 1.9 * f + 3.5 * pow(f, 1.6)) * sin(_kick + (0.0 if side < 0.0 else PI) - 1.8 * f)


# A combja, a lábszára és a lábfeje szöge (0 = a törzse meghosszabbítása, + = előre). A csípője vált irányt először,
# a térde csak utána; visszafelé nem törik. A trail a kanyarban lemaradó láb.
func _leg(side: float, facing: float, trail: float) -> Vector3:
	var wave := func(y: float) -> float: return _ripple(y, 0.09 * (1.0 + side * facing)) if style == Style.WAVE else _flutter(y, side)
	var hip: float = wave.call(-12.0)
	var knee: float = wave.call(-21.5)
	var ankle: float = wave.call(-31.0)
	var toe: float = wave.call(-36.0)
	var thigh := asin(clampf((knee - hip) / BONE, -0.9, 0.9)) + trail
	var shin := asin(clampf((ankle - knee) / BONE, -0.9, 0.9)) + trail * 1.7
	var bent := thigh - shin
	bent = 0.5 * (bent + 0.07 + sqrt((bent - 0.07) * (bent - 0.07) + 0.03))
	var leg := Vector3(thigh, thigh - minf(bent, 1.0), asin(clampf((toe - ankle) / 5.0, -0.95, 0.95)))
	if style == Style.FLUTTER and _breast < 1.0:
		# Mellúszó lábtempó: maga alá húzza a lábát, széthúzva kirúgja, aztán összezárva siklik, amíg a karja húz.
		var tuck := _tuck()
		var glide := Vector3(-0.06, -0.12, -0.1) + Vector3.ONE * trail
		var folded := glide.lerp(Vector3(0.62, -0.72, -0.6), tuck)
		leg = leg.lerp(folded, _step(0.0, 0.1) * (1.0 - _step(0.56, 0.78)))
	return leg


func _tuck() -> float:
	return _step(0.03, 0.2) * (1.0 - _step(0.22, 0.36))


## A lábfeje helye a hip csípőponthoz képest.
func foot(side: float, facing: float, hip: Vector3, trail: float) -> Vector3:
	var leg := _leg(side, facing, trail)
	var open := 3.2 * _step(0.1, 0.24) * (1.0 - _step(0.28, 0.4)) if style == Style.FLUTTER else 0.0
	var kicks := Vector3((4.9 + open) * side, hip.y - BONE * (cos(leg.x) + cos(leg.y)) - 2.2, hip.z + BONE * (sin(leg.x) + sin(leg.y)))
	# Egy helyben lebegve nem fut a vízben: széttárt, hajlított térddel, felváltva köröz a lábszára, majdnem vízszintesen.
	var slow := _calm * 1.7 + (0.0 if side < 0.0 else PI)
	return Vector3((8.4 + 2.6 * cos(slow)) * side, -26.4 + 0.6 * sin(slow), -2.2 + 3.4 * sin(slow)).lerp(kicks, flow)


## Mennyire feszíti le a lábfejét: siklás közben spiccel, csapáskor a hullám végeként utánalendül.
func point(side: float, facing: float, trail: float) -> float:
	var leg := _leg(side, facing, trail)
	var moving := 1.05 - clampf(leg.z - leg.y, -0.5, 0.5)
	if style == Style.FLUTTER:
		moving = lerpf(moving, 0.1, _tuck())
	return _mix(0.45 + 0.18 * sin(_calm * 1.7 + (0.0 if side < 0.0 else PI) - 0.8), moving)


## A keze helye a törzséhez képest. Egy helyben lebegve mellmagasságban, lefelé néző tenyérrel vízszintes nyolcasokat ír le.
func hand(side: float, facing: float) -> Vector3:
	var to: Vector3
	if style == Style.WAVE:
		to = _along(WAVE_PATH, WAVE_TIMES, fposmod(beat / TAU - 0.025 * side * facing, 1.0))
	else:
		to = _along(BREAST_PATH, BREAST_TIMES, clampf(_breast - 0.012 * (1.0 + side * facing), 0.0, 0.9999) if _breast < 1.0 else 0.0)
		# A teste mellett sem merev: a keze finoman lapátol, a könyöke lazán követi.
		var loose := 1.0 - _step(0.0, 0.08) * (1.0 - _step(0.86, 1.0))
		to += Vector3(0.7 * sin(_calm * 2.3 + side), 0.5 * sin(_calm * 1.7), 1.5 * sin(_calm * 2.9 + 1.4 * side)) * loose
	var slow := _calm * 1.5 + 0.12 * side
	var at := Vector3(18.6 + 3.6 * sin(slow), -5.0 + 0.4 * sin(slow * 2.0 + 0.6), 8.5 + 2.8 * sin(slow * 2.0)).lerp(to, flow)
	return Vector3(at.x * side, at.y, at.z)


## A sálja hullámzása: a teste ütemét viszi tovább hátrafelé.
func scarf(link: int, tail: int) -> float:
	var moving := sin(beat * 2.0 + BEAT - 2.0 - link * 0.42 + tail * 0.7) * 62.0 if style == Style.WAVE else sin(_calm * 7.0 - link * 0.48 + tail * 0.7) * 58.0
	return _mix(sin(_calm * 1.6 - link * 0.5 + tail * 1.3) * 16.0, moving)


# Körbeérő, sima görbe a megadott pontokon át, a hozzájuk tartozó időpontokkal.
static func _along(path: Array[Vector3], times: Array[float], u: float) -> Vector3:
	var count := path.size()
	var i := count - 1
	while times[i] > u:
		i -= 1
	var when := func(k: int) -> float: return times[posmod(k, count)] + floorf(float(k) / count)
	var from: float = when.call(i)
	var span: float = when.call(i + 1) - from
	return path[i].cubic_interpolate_in_time(path[(i + 1) % count], path[posmod(i - 1, count)], path[(i + 2) % count],
			(u - from) / span, span, when.call(i - 1) - from, when.call(i + 2) - from)
