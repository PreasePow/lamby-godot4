class_name WoodlandRoom
extends OutdoorRoom
## Az erdei szobák közös alapja: fák, aljnövényzet, páfrány, patak, sziklás letörések.
## Négy szoba követi egymást a falu és a tó között: forest_edge, forest_deep, forest, forest_shore.

const BROOK := preload("res://shaders/brook.gdshader")
const SUNRAY := preload("res://shaders/sunray.gdshader")
# A négy szoba ugyanazokat a fákat használja, ezért a színük közös.
const DARK := Color(0.16, 0.3, 0.3)
const LIGHT := Color(0.4, 0.56, 0.43)
const BARK := Color(0.47, 0.36, 0.3)

# Meddig tart jobbra a szoba.
var _east := 3700.0
# A tárgyak helye (x, z, sugár): ide nem nő sem fa, sem bokor, sem fű.
var _taken: Array[Vector3] = []
# A hátsó domb magassága a szoba bal és jobb végén.
var _rise := Vector2(330, 330)
# Mennyire járt az út a szoba bal és jobb végén (0..1).
var _wear := Vector2(0.5, 0.5)
# A tereptárgyak hálója; a _finish() teszi ki.
var _things := SolidMesh.new()
var _chance := RandomNumberGenerator.new()


func _ways(west: String, west_door: String, east: String, east_door: String) -> void:
	bounds = Rect2(0, -820, _east, 1420)
	start = Vector2(200, -40)
	exits = {
		"nyugat": {"side": -1.0, "to": west, "door": west_door},
		"kelet": {"side": 1.0, "to": east, "door": east_door},
	}


func _earth_color(at: Vector3, normal: Vector3, spot: float) -> Color:
	_trodden = lerpf(_wear.x, _wear.y, clampf(at.x / _east, 0.0, 1.0))
	return super(at, normal, spot)


# A fák mögött emelkedik a talaj.
func _ground_height(x: float, z: float) -> float:
	return super(x, z) + lerpf(_rise.x, _rise.y, smoothstep(0.1, 0.9, x / _east)) * smoothstep(-330.0, -2100.0, z)


func _take(x: float, z: float, room: float) -> void:
	_taken.append(Vector3(x, z, room))


func _is_open(x: float, z: float, room := 0.0) -> bool:
	for spot in _taken:
		if Vector2(spot.x - x, spot.y - z).length() < spot.z + room:
			return false
	return true


## Fák. A crowd(x, z) mondja meg a méretüket (0 = nincs). Ahová a kamera sosem lát be, oda nem kerül.
func _trees(count: int, crowd: Callable) -> void:
	_woods(count, -2700.0, _east + 2700.0, -3900.0, func(x: float, z: float) -> float:
		var size: float = crowd.call(x, z)
		var seen := 280.0 - z * 0.65
		if x < -seen or x > _east + seen or not _is_open(x, z, 82.0 if z > -620.0 else 10.0):
			return 0.0
		return size, DARK, LIGHT)


## Fiatal fenyők, egyenként (x, z, magasság). Lapra rajzoltak, mint a távoli fák.
func _young(places: Array[Vector3]) -> void:
	var cards: Array[Transform3D] = []
	var tones := PackedColorArray()
	var which := PackedInt32Array()
	var shades: Array[Transform3D] = []
	for spot in places:
		var size := spot.z / 450.0
		var tone := _chance.randf_range(1.0, 1.16)
		var place := Transform3D(Basis(Vector3.UP, _chance.randf() * TAU).scaled(Vector3(size * 1.12, size, size)), Vector3(spot.x, _floor(spot.x, spot.y) - 2.0 - 30.0 * size, spot.y))
		_card(cards, tones, which, place, Color(tone * 0.93, tone * 0.98, tone * 0.84), _chance.randi() % 5)
		shades.append(place)
	_plant(cards, tones, which)
	var plain := SolidMesh.new()
	plain.spruce(450.0, DARK, LIGHT, _chance, 0.1, 5, 5, true)
	_shadows(plain, shades)


## Fiatalos: sok kis fenyő egy ovális folton, a széle felé egyre kisebbek.
func _thicket(center: Vector2, reach: Vector2, count: int, tall: float) -> void:
	var places: Array[Vector3] = []
	for i in count * 3:
		var a := _chance.randf() * TAU
		var r := sqrt(_chance.randf())
		var at := center + Vector2(cos(a), sin(a)) * r * reach
		if at.y > -74.0 or places.size() >= count or not _is_open(at.x, at.y, 14.0) or places.any(func(other: Vector3) -> bool: return Vector2(other.x, other.y).distance_to(at) < 34.0):
			continue
		places.append(Vector3(at.x, at.y, tall * lerpf(1.0, 0.5, r) * _chance.randf_range(0.75, 1.2)))
	for spot in places:
		_take(spot.x, spot.y, 12.0)
	_young(places)


## Kidőlt törzs két kövön, amire fel lehet ugrani. Az at a tetejének a közepe a játék síkjában.
func _log(at: Vector2, wide: float, fat: float) -> void:
	platform(at, wide)
	ForestThings.trunk(_things, _chance, Vector3(at.x - wide * 0.56, -at.y - fat - 2, -14), Vector3(at.x + wide * 0.56, -at.y - fat - 1, -6), fat)
	for end: float in [-0.42, 0.42]:
		var x := at.x + end * wide
		var low := _land.height_at(x) - 10.0
		var top := -at.y - fat * 1.8
		if top - low > 14.0:
			ForestThings.boulder(_things, _chance, Vector3(x, top, -42), Vector3(58, top - low, 58), ROCK, MOSS, 9)
		_take(x, -42.0, 34.0)


## Lapos tetejű szikla az út mellett, amire fel lehet ugrani; elé lehet állni.
func _perch(x: float, top: float, wide: float) -> void:
	platform(Vector2(x, top), wide * 0.92)
	ForestThings.boulder(_things, _chance, Vector3(x, -top, -52), Vector3(wide, -top - _land.height_at(x) + 22.0, 82), ROCK.lightened(0.03), MOSS.lerp(GRASS, 0.35), 13)
	_take(x, -52.0, wide * 0.55)


## Háttérbeli mohás sziklák csoportja.
func _rocks(x: float, z: float, size: float, count := 4) -> void:
	for i in count:
		var s := size * (1.0 if i == 0 else _chance.randf_range(0.3, 0.62))
		var a := i * 2.4 + 0.6
		var at := Vector2(x, z) + (Vector2.ZERO if i == 0 else Vector2(cos(a) * (size + s) * 0.52, sin(a) * (size + s) * 0.3))
		at.y = minf(at.y, -50.0 - s * 0.5)
		var low := _floor(at.x, at.y)
		var tall := s * _chance.randf_range(0.55, 0.8)
		ForestThings.boulder(_things, _chance, Vector3(at.x, low + tall, at.y), Vector3(s, tall + 26.0, s * 0.8), ROCK.lightened(_chance.randf_range(0.0, 0.06)), MOSS.lerp(GRASS, _chance.randf_range(0.0, 0.5)), 11 if i == 0 else 8, _chance.randf_range(0.25, 0.5))
	_take(x, z, size * 0.85)


func _stump(x: float, z: float, fat: float, tall: float, sawn := true) -> void:
	ForestThings.stump(_things, _chance, Vector3(x, _floor(x, z), z), fat, tall, sawn)
	_take(x, z, fat * 2.0)


## Holt törzs a földön, a talajt követve. A shift csak magát a törzset tolja arrébb, a növényektől elvett helyet nem.
func _fallen(from: Vector2, to: Vector2, fat: float, shift := Vector2.ZERO) -> void:
	from += shift
	to += shift
	ForestThings.trunk(_things, _chance, Vector3(from.x, _floor(from.x, from.y) + fat * 0.7, from.y), Vector3(to.x, _floor(to.x, to.y) + fat * 0.6, to.y), fat, 6)
	for i in 5:
		var at := from.lerp(to, i / 4.0) - shift
		_take(at.x, at.y, from.distance_to(to) * 0.13 + fat)


func _uprooted(foot: Vector2, tip: Vector2, wide: float, shift := Vector2.ZERO) -> void:
	foot += shift
	tip += shift
	ForestThings.uprooted(_things, _chance, Vector3(foot.x, _floor(foot.x, foot.y) - 6.0, foot.y), Vector3(tip.x, _floor(tip.x, tip.y) + wide * 0.24, tip.y), wide)
	_take(foot.x - shift.x, foot.y - shift.y, wide * 1.15)
	for i in 5:
		var at := foot.lerp(tip, (i + 1) / 5.0) - shift
		_take(at.x, at.y, 46.0)


## A járható vonal összes meredek foka sziklás letörést kap.
func _crags() -> void:
	for i in _drops:
		var a := _land.line[i]
		var b := _land.line[i + 1]
		var side := 1.0 if b.y > a.y else -1.0
		ForestThings.crag(_things, _chance, b.x if side > 0.0 else a.x, -minf(a.y, b.y), -maxf(a.y, b.y), side)
		# A part elején is kövek fogják meg a fokot, így ott sem látszik vágott él.
		var x := b.x if side > 0.0 else a.x
		var tall := absf(b.y - a.y)
		var down := 0.0
		while down < tall + 64.0:
			var low := down > tall - 12.0
			var s := _chance.randf_range(40.0, 58.0) if low else _chance.randf_range(34.0, 44.0)
			var at := _bank(x - side * 9.0, down)
			at.z = maxf(maxf(at.z, _bank(x - side * 34.0, down).z), _bank(x + side * 6.0, maxf(0.0, down - tall)).z if low else at.z)
			ForestThings.boulder(_things, _chance, Vector3(x + side * ((s * 0.1 if low else 8.0 - s * 0.5) + _chance.randf_range(-2.0, 1.0)), at.y + 5.0, at.z + s * 0.14), Vector3(s, s * 1.15, s * 0.9), ROCK.lightened(_chance.randf_range(0.0, 0.07)), MOSS.lerp(GRASS, 0.5), 8, 0.0 if down == 0.0 else 0.3)
			down += s * 0.62
		for z: float in [-60.0, -150.0, -250.0]:
			_take(a.x + side * 12.0, z, 46.0)


## Ferdén beeső fénysugarak.
func _sunrays(places: Array[float]) -> void:
	var look := ShaderMaterial.new()
	look.shader = SUNRAY
	for x in places:
		var plane := QuadMesh.new()
		plane.size = Vector2(_chance.randf_range(90.0, 190.0), 900.0)
		var node := MeshInstance3D.new()
		node.mesh = plane
		node.material_override = look
		node.position = Vector3(x, _land.height_at(x) + 330.0, _chance.randf_range(-330.0, -150.0))
		node.rotation.z = 0.42
		node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		_scene.add_child(node)


## Fű, virág, bokor, páfrány, gomba, kövek; a darabszámok szobánként mások. Végül kiteszi a tereptárgyakat is.
func _finish(lush: Dictionary) -> void:
	_litter(44)
	put(_things, true)
	var open := func(x: float, z: float) -> bool: return _is_open(x, z, 6.0)
	_grass(-260.0, _east + 260.0, lush.grass)
	var kept: Array[Transform3D] = []
	for tuft in _tufts:
		if tuft.origin.z > 60.0 or _is_open(tuft.origin.x, tuft.origin.z, -4.0):
			kept.append(tuft)
	_tufts = kept
	_sow()
	_far_grass(-200.0, _east + 200.0, lush.far, open)
	_flowers(60.0, _east - 60.0, lush.flowers, open)
	_shrubs(0.0, _east, lush.shrubs, func(x: float, z: float) -> bool: return _is_open(x, z, 24.0))
	_ferns(lush.ferns)
	var small := SolidMesh.new()
	_mushrooms(small, 60, _east - 60.0, lush.mushrooms, func(x: float, z: float) -> bool: return _is_open(x, z, -12.0))
	put(small, true, false)
	var stones := SolidMesh.new()
	_pebbles(stones, -200.0, _east + 200.0, lush.stones, open)
	_trail_stones(stones, 120.0)
	put(stones, true)


## Lehullott tobozok és gallyak az út két oldalán. Saját véletlensora van, így semmi mást nem mozdít el.
func _litter(count: int) -> void:
	var own := RandomNumberGenerator.new()
	own.seed = _rng.seed + 9
	for i in count:
		var x := own.randf_range(-40.0, _east + 40.0)
		var z := own.randf_range(-170.0, -50.0) if i % 3 > 0 else own.randf_range(48.0, 74.0)
		var turn := own.randf_range(-0.7, 0.7)
		var size := own.randf_range(0.8, 1.25)
		if not _is_open(x, z, 8.0) or _trail_gap(x, z) < 4.0:
			continue
		var along := Vector3(cos(turn), 0, sin(turn)) * size
		var tip := along * (9.0 if i % 4 > 0 else 34.0)
		var at := Vector3(x, _floor(x, z), z)
		var end := Vector3(at.x + tip.x, _floor(x + tip.x, z + tip.z), at.z + tip.z)
		if i % 4 > 0:
			at.y += 2.4 * size
			end.y += 2.0 * size
			_things.tube(PackedVector3Array([at, at.lerp(end, 0.35), end]), PackedFloat32Array([1.4 * size, 3.3 * size, 0.8 * size]), SpruceTree.CONE.darkened(0.25), SpruceTree.CONE, 5)
			continue
		# Gally, egy oldalággal.
		_things.caps = Vector2i.ZERO
		at.y += 1.2
		end.y += 2.6
		_things.tube(PackedVector3Array([at, end]), PackedFloat32Array([1.7 * size, 0.6]), BARK.darkened(0.2), BARK, 4)
		var fork := at.lerp(end, 0.45)
		_things.tube(PackedVector3Array([fork, fork + Vector3(along.x * 9.0, 7.0 * size, along.z * 9.0 - 6.0)]), PackedFloat32Array([1.1 * size, 0.4]), BARK.darkened(0.15), BARK.lightened(0.05), 4)
		_things.caps = Vector2i.ONE


func _ferns(count: int) -> void:
	var fern := SolidMesh.new()
	fern.sway(0.0, 40.0, 2.0)
	for i in 9:
		var a := TAU * i / 9.0 + 0.2
		var out := Vector3(cos(a), 0, sin(a) * 0.8)
		var side := Vector3(-sin(a), 0, cos(a) * 0.8)
		var spine := [Vector3.ZERO, out * 14 + Vector3(0, 21, 0), out * 30 + Vector3(0, 27, 0), out * 45 + Vector3(0, 17, 0)]
		var wide := [1.5, 8.0, 6.5, 0.4]
		for k in 3:
			var low: Vector3 = spine[k]
			var high: Vector3 = spine[k + 1]
			var ca := Color(0.27, 0.44, 0.3).lerp(Color(0.52, 0.68, 0.42), k / 3.0)
			var cb := Color(0.27, 0.44, 0.3).lerp(Color(0.52, 0.68, 0.42), (k + 1) / 3.0)
			fern.quad(low + side * wide[k], low - side * wide[k], high - side * wide[k + 1], high + side * wide[k + 1], ca, ca, cb, cb)
			fern.quad(low - side * wide[k], low + side * wide[k], high + side * wide[k + 1], high - side * wide[k + 1], ca, ca, cb, cb)
	var beds: Array[Transform3D] = []
	var center := Vector2.ZERO
	for i in count:
		# Foltokban nő, mint az igazi erdőben.
		if i % 6 == 0:
			center = Vector2(_rng.randf_range(-160.0, _east + 160.0), _rng.randf_range(-400.0, -70.0) if i % 24 > 0 else 70.0)
		var x := center.x + _rng.randfn(0.0, 60.0)
		var z := minf(center.y + _rng.randfn(0.0, 34.0), -58.0) if center.y < 0.0 else _rng.randf_range(58.0, 82.0)
		if _trail_gap(x, z) < 26.0 or not _is_open(x, z, 12.0):
			continue
		beds.append(Transform3D(Basis(Vector3.UP, _rng.randf() * TAU).scaled(Vector3.ONE * _rng.randf_range(0.6, 1.25)), Vector3(x, _floor(x, z) - 1.0, z)))
	scatter(fern, beds, PackedColorArray(), false, true)
