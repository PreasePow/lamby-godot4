class_name OutdoorRoom
extends LevelRoom
## Szabadtéri pálya: füves talaj ösvénnyel, dombok, erdő, növényzet. A város, az erdő és a tó is erre épül.

const GRASS := Color(0.53, 0.63, 0.38)
const MOSS := Color(0.36, 0.49, 0.34)
const PATH := Color(0.69, 0.58, 0.44)
const SOIL := Color(0.47, 0.37, 0.32)
const DEEP := Color(0.22, 0.2, 0.25)
const SAND := Color(0.73, 0.65, 0.51)
const ROCK := Color(0.56, 0.56, 0.62)
const WHITE := Color(0.88, 0.92, 0.98)

# Ennél távolabb a fenyők lapra rajzolva állnak (SpruceCard).
const CARDS_FROM := -300.0
# Ennél távolabb a fűszálak és a virágok egyszerűbbek (itt kezdődik a _cells() második sávja).
const SKETCH_FROM := -720.0
# Ennél távolabb a lapra rajzolt fák egyetlen darabból állnak (a _cells() harmadik sávja).
const HULLS_FROM := -1872.0
# A járható sáv mögött itt kezdődik a háttér.
const BACK := -330.0

var _land: Landscape
var _rng := RandomNumberGenerator.new()
var _spot := FastNoiseLite.new()
# A növények és a hókupacok helye; egyszerre kerülnek ki.
var _tufts: Array[Transform3D] = []
var _drifts: Array[Transform3D] = []
# Mennyire kitaposott az ösvény.
var _trodden := 0.62
# A talaj elülső, meredek oldalán csak fű nő: se virág, se bokor, se kő.
var _bare_front := false
# A háttérbe vezető ösvények (x, z) pontjai, és a fél szélességük.
var _trails: Array[PackedVector2Array] = []
var _trail_half: Array[float] = []
var _ground_look: ShaderMaterial
var _trail_tone := PATH
# A járható vonal meredek fokai (a szakaszok sorszáma).
var _drops := PackedInt32Array()
# Ilyen közel az ösvényhez nem nő fa.
var _clearing := 88.0
# Itt (x, z) sűrűbb a talaj hálója, hogy a rajta álló dolgok ne süllyedjenek el és ne lebegjenek.
var _detailed := Rect2()
static var _hull: ArrayMesh


func _prepare(line: PackedVector2Array, start_from: int) -> void:
	_facing = true
	_rng.seed = start_from
	_spot.seed = start_from
	_spot.frequency = 0.004
	ground(line)
	_land = Landscape.new(line, _paint)
	_drops.clear()
	for i in line.size() - 1:
		var way := line[i + 1] - line[i]
		if absf(way.y) > 20.0 and absf(way.y) > way.x * 2.0:
			_drops.append(i)


# A felszín színe a helye és a dőlése szerint.
func _paint(at: Vector3, normal: Vector3) -> Color:
	var spot := _spot.get_noise_3d(at.x, at.y, at.z)
	return _grain(_earth_color(at, normal, spot), at)


func _grain(color: Color, at: Vector3) -> Color:
	var fine := _spot.get_noise_3d(at.x * 5.0, at.y * 5.0, at.z * 5.0) * 0.1
	return color.lightened(fine) if fine > 0.0 else color.darkened(-fine)


func _earth_color(at: Vector3, normal: Vector3, spot: float) -> Color:
	if at.z < BACK:
		return MOSS.lerp(GRASS, 0.4 + spot)
	if normal.y > 0.55:
		var color := MOSS.lerp(GRASS, smoothstep(-0.45, 0.3, spot))
		# Kitaposott ösvény ott, ahol Lamby jár.
		return color.lerp(PATH, _trodden * smoothstep(-0.5, 0.35, spot + 0.15) * (1.0 - smoothstep(40.0, 72.0, absf(at.z))))
	var depth := _land.under
	var color := SOIL.lerp(DEEP, smoothstep(20.0, 620.0, depth + spot * 90.0))
	# Földrétegek.
	color = color.darkened(0.12 * smoothstep(0.1, 0.9, sin(depth * 0.05 + spot * 5.0)))
	return color.lerp(MOSS.lerp(GRASS, 0.35 + spot), _turf(at, depth, spot))


# Meddig nyúlik le a gyep a part elején: 1 = füves, 0 = föld.
func _turf(_at: Vector3, depth: float, spot: float) -> float:
	return 1.0 - smoothstep(110.0, 260.0, depth + spot * 120.0)


# Mennyire domborodik ki a talaj elülső oldala: a széleitől befelé egyre jobban.
func _bulge(at: Vector2) -> float:
	var inside := at.y + _land.height_at(at.x)
	# A lépcsőknél a fok felé ellaposodik, így elöl lankásan megy át egyik szintből a másikba, nem sarkosan.
	for i in _drops:
		var near := Geometry2D.get_closest_point_to_segment(at, _land.line[i], _land.line[i + 1])
		inside = minf(inside, ((at - near) * Vector2(0.45, 1.0)).length())
	return 210.0 * (1.0 - exp(-inside / 190.0))


# A háttér dombjai a járható sáv mögött.
func _ground_height(x: float, z: float) -> float:
	var away := maxf(0.0, -z + BACK)
	return _land.height_at(x) + away * 0.045 + (_spot.get_noise_2d(x * 0.35, z * 0.35) + 0.25) * minf(220.0, away * 0.16) - 5.0


func floor_height(x: float, z: float) -> float:
	return _floor(x, z)


# A talaj magassága a járható sávon és mögötte.
func _floor(x: float, z: float) -> float:
	if z < BACK:
		return _ground_height(x, z)
	var line := _land.height_at(x)
	return line + (_land.rough(x, -line, z) * minf(26.0, maxf(0.0, -z - 45.0) * 0.22))


# A part elejének egy pontja, down képponttal a pereme alatt.
func _bank(x: float, down: float) -> Vector3:
	var y := -_land.height_at(x) + down
	var edge := _land.lip(x, y - down)
	var z := edge + _bulge(Vector2(x, y))
	z += _land.rough(x, y, 400.0) * minf(30.0, (z - edge) * 0.35) + minf(down, 10.0) * 0.9
	return Vector3(x, -y - 1.5, z - 1.0)


## Ösvény a háttérbe. A pontok (x, z): a z = 0 a játék síkja, a negatív a mélybe visz.
func _trail(points: Array[Vector2], wide := 46.0) -> void:
	_trails.append(_round(PackedVector2Array(points), 3))
	_trail_half.append(wide * 0.5)


static func _round(points: PackedVector2Array, passes: int) -> PackedVector2Array:
	for n in passes:
		var result := PackedVector2Array([points[0]])
		for i in points.size() - 1:
			result.append(points[i].lerp(points[i + 1], 0.25))
			result.append(points[i].lerp(points[i + 1], 0.75))
		result.append(points[points.size() - 1])
		points = result
	return points


## Milyen messze van ez a hely a legközelebbi ösvény szélétől (0 alatt rajta van).
func _trail_gap(x: float, z: float) -> float:
	var at := Vector2(x, z)
	var best := INF
	for n in _trails.size():
		var line := _trails[n]
		for i in line.size() - 1:
			# Gyors kizárás: a távoli szakaszokkal nem számol.
			if minf(absf(line[i].x - x), absf(line[i + 1].x - x)) - best - absf(line[i].x - line[i + 1].x) > 60.0:
				continue
			best = minf(best, Geometry2D.get_closest_point_to_segment(at, line[i], line[i + 1]).distance_to(at) - _trail_half[n])
	return best


## A talaj anyaga, rajta az ösvények térképével. A _trail() hívások után kell kérni.
func _ground_material(from: float, to: float, tone := PATH) -> ShaderMaterial:
	if _ground_look != null:
		return _ground_look
	_ground_look = ShaderMaterial.new()
	_ground_look.shader = LAND
	_ground_look.set_shader_parameter("noise_map", NOISE)
	_ground_look.set_shader_parameter("earth", EARTH)
	if _trails.is_empty():
		return _ground_look
	const WIDE := 1024
	const HIGH := 384
	var area := Rect2(from, -3000.0, to - from, 3110.0)
	var map := Image.create_empty(WIDE, HIGH, false, Image.FORMAT_R8)
	var cell := area.size / Vector2(WIDE, HIGH)
	for n in _trails.size():
		var line := _trails[n]
		var reach := _trail_half[n] * 1.7
		for i in line.size() - 1:
			var low := ((line[i].min(line[i + 1]) - Vector2.ONE * reach - area.position) / cell).floor()
			var high := ((line[i].max(line[i + 1]) + Vector2.ONE * reach - area.position) / cell).ceil()
			for py in range(maxi(0, int(low.y)), mini(HIGH, int(high.y) + 1)):
				for px in range(maxi(0, int(low.x)), mini(WIDE, int(high.x) + 1)):
					var at := area.position + (Vector2(px, py) + Vector2.ONE * 0.5) * cell
					var away := Geometry2D.get_closest_point_to_segment(at, line[i], line[i + 1]).distance_to(at)
					var value := clampf(1.0 - away / reach, 0.0, 1.0)
					if value > map.get_pixel(px, py).r:
						map.set_pixel(px, py, Color(value, 0, 0))
	_ground_look.set_shader_parameter("trails", true)
	_ground_look.set_shader_parameter("trail_map", ImageTexture.create_from_image(map))
	_ground_look.set_shader_parameter("trail_area", Vector4(area.position.x, area.position.y, area.size.x, area.size.y))
	_ground_look.set_shader_parameter("trail_tone", Vector3(tone.r, tone.g, tone.b))
	return _ground_look


## Kövek az ösvények mentén, elszórva.
func _trail_stones(ink: SolidMesh, every := 150.0) -> void:
	for n in _trails.size():
		var walked := 0.0
		var line := _trails[n]
		for i in line.size() - 1:
			walked += line[i].distance_to(line[i + 1])
			if walked < every or line[i].y > -120.0:
				continue
			walked = 0.0
			var side := (line[i + 1] - line[i]).normalized().orthogonal() * (_trail_half[n] + _rng.randf_range(4, 18)) * (1.0 if _rng.randf() < 0.5 else -1.0)
			var at := line[i] + side
			var s := _rng.randf_range(13, 30)
			ink.rock(Vector3(at.x, _floor(at.x, at.y) - s * 0.2, at.y), Vector3(s * 1.3, s * 0.8, s), ROCK.lightened(_rng.randf_range(0.0, 0.14)), _rng, 8, 3)


## A járható talaj, az eleje és a mögötte lévő dombok.
func _meadow(deep: float, from: float, to: float, columns: int) -> void:
	var near := SolidMesh.new()
	near.stuff = SolidMesh.Stuff.GROUND
	near.smooth = true
	_land.strip(near, 0, _land.line.size() - 1, BACK)
	_land.front(near, 0, _land.line.size() - 1, deep, _bulge)
	var look := _ground_material(from, to, _trail_tone)
	put(near, false, true, look)
	var hills := SolidMesh.new()
	hills.stuff = SolidMesh.Stuff.GROUND
	hills.smooth = true
	var rough := _ground_height
	if _detailed.has_area():
		# A sűrű hálóval borított részen a ritka háló lejjebb kerül, hogy ne bukkanjon elő.
		rough = func(x: float, z: float) -> float:
			var inside := _detailed.has_point(Vector2(x, z))
			var deep_in := _detailed.grow_individual(-150, -230, -150, 0).has_point(Vector2(x, z))
			return _ground_height(x, z) - (70.0 if deep_in else (7.0 if inside else 0.0))
		# Ahol a sűrű háló teljesen eltakarja, ott a ritka nem is kell.
		_land.hole = _detailed.grow_individual(-150, -230, -150, 0)
	_land.field(hills, from, to, BACK + 10.0, -4600.0, columns, 26, rough)
	_land.hole = Rect2()
	put(hills, false, true, look)
	if _detailed.has_area():
		var close := SolidMesh.new()
		close.stuff = SolidMesh.Stuff.GROUND
		close.smooth = true
		_land.field(close, _detailed.position.x, _detailed.end.x, _detailed.end.y, _detailed.position.y, int(_detailed.size.x / 40.0), int(_detailed.size.y / 36.0), _ground_height, 1.0)
		put(close, false, true, look)


## Távoli, havas hegylánc.
func _peaks(from: float, to: float) -> void:
	var before := _land.paint
	_land.paint = func(at: Vector3, normal: Vector3) -> Color:
		var snow := smoothstep(620.0, 900.0, at.y + _spot.get_noise_2d(at.x, at.y) * 260.0)
		return Color(0.46, 0.53, 0.64).lerp(WHITE, snow * (0.9 if normal.y > 0.3 else 0.35))
	var far := SolidMesh.new()
	_land.field(far, from, to, -5200.0, -8200.0, int((to - from) / 280.0), 9, func(x: float, z: float) -> float:
		var crest := sin(PI * clampf((-z - 5200.0) / 3000.0, 0.0, 1.0))
		var tall := absf(_spot.get_noise_2d(x * 0.16, 7.0)) * 1.7 + absf(_spot.get_noise_2d(x * 0.5, z * 0.4)) * 0.55
		return -200.0 + crest * (260.0 + 1500.0 * tall), 1.0)
	put(far, false, false)
	_land.paint = before


## Fenyők. A place(x, z) megmondja, mekkora fa állhat ott (0 = semmi).
func _woods(count: int, from: float, to: float, far: float, place: Callable, dark := Color(0.19, 0.33, 0.33), light := Color(0.43, 0.59, 0.46)) -> void:
	# Az egyszerű formák csak árnyékot vetnek; a lombot és a törzset a SpruceTree adja.
	var kinds: Array[SolidMesh] = []
	for i in 5:
		# A növények helye ebből a véletlensorból jön, ezért ennek a hossza nem változhat.
		SolidMesh.spruce_dice(400.0 + i * 22.0, _rng)
		# Az árnyékhoz elég egy jóval egyszerűbb fa.
		var plain := SolidMesh.new()
		var own := RandomNumberGenerator.new()
		own.seed = 70 + i
		plain.spruce(400.0 + i * 22.0, dark, light, own, 0.14, 6, 8, true)
		kinds.append(plain)
	for i in 5:
		SolidMesh.spruce_dice(400.0 + i * 22.0, _rng, 7, 8)
	var cards: Array[Transform3D] = []
	var tones := PackedColorArray()
	var which := PackedInt32Array()
	# A lapra rajzolt közelebbi fák törzsének az alja, egy hálóban.
	var feet := SolidMesh.new()
	# A lapok az alapszínekkel készültek, a sötétebb erdő ennyivel tér el tőlük.
	var cast := Color((dark.r + light.r) / 0.62, (dark.g + light.g) / 0.92, (dark.b + light.b) / 0.79)
	var near: Array = [[], [], [], [], []]
	var distant: Array = [[], [], [], [], []]
	for i in count:
		var z := -120.0 + (far + 120.0) * pow(_rng.randf(), 1.35)
		var x := _rng.randf_range(from, to)
		var size: float = place.call(x, z)
		# Az ösvények előtt és mellett nem áll fa, hogy be lehessen látni rajtuk.
		if size <= 0.0 or _trail_gap(x, z) < _clearing * size:
			continue
		size *= _rng.randf_range(0.8, 1.5)
		var turn := Basis(Vector3.UP, _rng.randf() * TAU).scaled(Vector3(size, size * _rng.randf_range(0.92, 1.12), size))
		(near if z > -620.0 else distant)[_rng.randi() % 5].append(Transform3D(turn, Vector3(x, _floor(x, z) - 6.0, z)))
	# A kész fákat a pályák közösen használják, és a pályák egyszerre is épülhetnek.
	SpruceTree.grove.lock()
	for i in 5:
		for group: Array in [[near[i], true], [distant[i], false]]:
			var places: Array[Transform3D] = []
			places.assign(group[0])
			var tints := PackedColorArray()
			for p in places:
				var t := _rng.randf_range(0.86, 1.08)
				tints.append(Color(t, t * _rng.randf_range(0.97, 1.03), t))
			if group[1]:
				# A közeliek részletesek, és csak kicsit fordulnak el, mert a hátsó ágaik hiányoznak.
				var close: Array[Transform3D] = []
				var close_tints := PackedColorArray()
				for n in places.size():
					if places[n].origin.z > CARDS_FROM:
						var size := places[n].basis.get_scale()
						close.append(Transform3D(Basis(Vector3.UP, places[n].basis.get_euler().y * 0.14).scaled(size), places[n].origin))
						close_tints.append(tints[n])
					else:
						if not _unseen(places[n].origin, places[n].origin, places[n].origin):
							# Fölfelé hátradől, a lap mögé: így a rajzolt lomb takarja a tetejét, nem áll elé levágott csonkként.
							var lean := Basis(Vector3.RIGHT, Vector3(0, 1, -0.42), Vector3.BACK)
							feet.copy(SpruceTree.foot(i), Transform3D(lean * places[n].basis, places[n].origin))
						_card(cards, tones, which, places[n], tints[n] * cast, i)
				scatter(SpruceTree.leaves(i, dark, light, 2), close, close_tints, false, false, SpruceTree.look())
				scatter(SpruceTree.trunk(i), close, close_tints, true, true)
				_shadows(kinds[i], places)
				continue
			for n in places.size():
				_card(cards, tones, which, places[n], tints[n] * cast, i)
	SpruceTree.grove.unlock()
	_plant(cards, tones, which)
	put(feet, true, false, null, _with_line(0.9).next_pass)


# Kiteszi a lapra rajzolt fákat, cellánként: a képen kívüliek így nem kerülnek semmibe.
func _plant(cards: Array[Transform3D], tones: PackedColorArray, which: PackedInt32Array) -> void:
	for cell: PackedInt32Array in _cells(cards, AABB(Vector3(-SpruceCard.WIDE * 0.5, SpruceCard.LOW, 0), Vector3(SpruceCard.WIDE, SpruceCard.HIGH, 0)), 46, false):
		var some: Array[Transform3D] = []
		var some_tones := PackedColorArray()
		var some_which := PackedInt32Array()
		for i in cell:
			some.append(cards[i])
			some_tones.append(tones[i])
			some_which.append(which[i])
		var trees := SpruceCard.forest(some, some_tones, some_which)
		if some[0].origin.z < HULLS_FROM:
			# A messzi fák kicsik: ott nem kell külön a tömör belsejük, elég a körvonaluk.
			if _hull == null:
				_hull = _tree_hull()
			trees.get_child(0).free()
			(trees.get_child(0) as MultiMeshInstance3D).multimesh.mesh = _hull
		_scene.add_child(trees)


# A lapra rajzolt fa három sávból, a belső sorok nélkül.
static func _tree_hull() -> ArrayMesh:
	var corners := []
	for i in SpruceCard.HULL.size() - 1:
		for at: Vector2 in [Vector2(i, -1), Vector2(i, 1), Vector2(i + 1, 1), Vector2(i + 1, -1)]:
			corners.append(Vector3(SpruceCard.HULL[int(at.x)].x, at.y, 0))
	return SpruceCard._card(corners)


# Egy lapra rajzolt fa. A lap nem fordulhat el: helyette kétféle nézet közül választ, és tükröződhet.
static func _card(cards: Array[Transform3D], tones: PackedColorArray, which: PackedInt32Array, place: Transform3D, tone: Color, kind: int) -> void:
	var turn := posmod(floori(place.basis.get_euler().y / TAU * 40.0), 4)
	var size := place.basis.get_scale()
	cards.append(Transform3D(Basis.from_scale(Vector3(size.x * (1.0 if turn % 2 == 0 else -1.0), size.y, size.z)), place.origin))
	tones.append(tone)
	which.append(kind + 5 * (turn / 2))


# Csak árnyékot vető, kicsit karcsúbb fák.
func _shadows(shape: SolidMesh, places: Array[Transform3D]) -> void:
	var slim: Array[Transform3D] = []
	for place in places:
		slim.append(Transform3D(place.basis * Basis.from_scale(Vector3(0.84, 1.0, 0.84)), place.origin))
	scatter(shape, slim, PackedColorArray(), false, false, ShadeMap.look())


## Fűcsomók: az ösvény mellett, a peremen és a part elején.
func _grass(from: float, to: float, density: float) -> void:
	for i in int((to - from) * density):
		var x := _rng.randf_range(from, to)
		var z := _rng.randf_range(-430.0, 100.0)
		# Az ösvényen ritkább.
		if (absf(z) < 38.0 and _rng.randf() < 0.82) or _trail_gap(x, z) < 4.0:
			continue
		if z > 74.0:
			z = _land.lip(x, -_land.height_at(x)) - _rng.randf_range(-3, 10)
		_tuft(Vector3(x, _floor(x, z) - 1.0, z), _rng.randf_range(0.45, 1.15))
	for i in int((to - from) * density * 0.55):
		_tuft(_bank(_rng.randf_range(from, to), _rng.randf_range(6.0, 215.0)), _rng.randf_range(0.5, 1.2))


## Fű a háttérben is, a házak mögött és a dombokon. A place(x, z) megmondja, nőhet-e ott.
func _far_grass(from: float, to: float, count: int, place := func(_x: float, _z: float) -> bool: return true) -> void:
	var dice := _rng.state
	var tuft := SolidMesh.new()
	tuft.tuft(34.0, 7, Color(0.63, 0.73, 0.44), Color(0.38, 0.52, 0.34), _rng, 1.5)
	var sketch := SolidMesh.new()
	sketch.tuft(34.0, 7, Color(0.63, 0.73, 0.44), Color(0.38, 0.52, 0.34), _again(dice), 1.5, true)
	var places: Array[Transform3D] = []
	var tints := PackedColorArray()
	for i in count:
		# Elöl sűrűbb; távolabb nagyobb csomók, hogy onnan is látszódjanak.
		var z := -425.0 - 2300.0 * pow(_rng.randf(), 1.5)
		var x := _rng.randf_range(from + z * 0.5, to - z * 0.5)
		if _trail_gap(x, z) < 6.0 or not place.call(x, z):
			continue
		var size := _rng.randf_range(0.7, 1.35) * lerpf(1.0, 1.7, smoothstep(-500.0, -2400.0, z))
		places.append(Transform3D(Basis(Vector3.UP, _rng.randf_range(-0.6, 0.6)).scaled(Vector3.ONE * size), Vector3(x, _floor(x, z) - 1.5, z)))
		var t := _rng.randf_range(0.84, 1.1)
		tints.append(Color(t * _rng.randf_range(0.95, 1.06), t, t * 0.95))
	_near_and_far(tuft, sketch, places, tints)


# Ugyanazok a véletlenszámok még egyszer, onnan, ahol a sor a dice állapotnál tartott.
static func _again(dice: int) -> RandomNumberGenerator:
	var same := RandomNumberGenerator.new()
	same.state = dice
	return same


# Apró növények: közel a részletes (fine), a távolban az egyszerű (sketch) formájuk áll.
func _near_and_far(fine: SolidMesh, sketch: SolidMesh, places: Array[Transform3D], tints := PackedColorArray()) -> void:
	for far: bool in [false, true]:
		var some: Array[Transform3D] = []
		var some_tints := PackedColorArray()
		for i in places.size():
			if (places[i].origin.z < SKETCH_FROM) == far:
				some.append(places[i])
				if not tints.is_empty():
					some_tints.append(tints[i])
		scatter(sketch if far else fine, some, some_tints, false, false)


func _tuft(at: Vector3, size: float) -> void:
	_tufts.append(Transform3D(Basis(Vector3.UP, _rng.randf_range(-0.6, 0.6)).scaled(Vector3.ONE * size), at))


## Kirakja az összegyűjtött füvet és hókupacokat.
func _sow() -> void:
	var tuft := SolidMesh.new()
	# A hátoldala sosem látszik, mert a fűcsomók alig vannak elfordítva.
	tuft.tuft(26.0, 8, Color(0.66, 0.76, 0.46), Color(0.36, 0.5, 0.32), _rng, 1.0)
	var tints := PackedColorArray()
	for i in _tufts.size():
		var t := _rng.randf_range(0.82, 1.1)
		tints.append(Color(t * _rng.randf_range(0.94, 1.08), t, t * 0.95))
	scatter(tuft, _tufts, tints, false, false)
	var drift := SolidMesh.new()
	drift.rock(Vector3.ZERO, Vector3(26, 11, 22), WHITE, _rng, 9, 3)
	scatter(drift, _drifts, PackedColorArray(), false, false)


## Virágok csoportokban: az ösvény mellett, a part elején és messze a háttérben is.
func _flowers(from: float, to: float, groups: int, place := func(_x: float, _z: float) -> bool: return true) -> void:
	var kinds: Array = [
		[0, Color(0.97, 0.95, 0.89), Color(0.96, 0.78, 0.33)], [0, Color(0.98, 0.83, 0.42), Color(0.78, 0.5, 0.26)],
		[1, Color(0.6, 0.55, 0.86), Color.WHITE], [2, Color(0.88, 0.33, 0.28), Color(0.2, 0.16, 0.18)],
		[0, Color(0.93, 0.63, 0.7), Color(0.98, 0.88, 0.55)], [1, Color(0.9, 0.58, 0.66), Color.WHITE],
	]
	for kind: Array in kinds:
		var dice := _rng.state
		var flower := SolidMesh.new()
		flower.bloom(kind[0], kind[1], kind[2], 23.0, _rng)
		var sketch := SolidMesh.new()
		sketch.bloom(kind[0], kind[1], kind[2], 23.0, _again(dice), true)
		var beds: Array[Transform3D] = []
		for group in groups:
			if group % 5 == 2 and _bare_front:
				continue
			var center := Vector2(_rng.randf_range(from, to), 0.0)
			match group % 5:
				0, 1:
					center.y = _rng.randf_range(-260, -62)
				2:
					center.y = 200.0
				_:
					center.y = -300.0 - 1700.0 * pow(_rng.randf(), 1.4)
					center.x = _rng.randf_range(from + center.y * 0.5, to - center.y * 0.5)
			for i in _rng.randi_range(6, 13):
				var x := center.x + _rng.randfn(0.0, 34.0)
				var size := _rng.randf_range(0.75, 1.25)
				var spot: Vector3
				if group % 5 == 2:
					spot = _bank(x, _rng.randf_range(10.0, 190.0))
				else:
					var z := center.y + _rng.randfn(0.0, 20.0)
					if (z > -46.0 and z < 46.0) or _trail_gap(x, z) < 5.0 or not place.call(x, z):
						continue
					# Távolabb nagyobb, hogy onnan is látszódjon a színe.
					size *= lerpf(1.0, 2.1, smoothstep(-300.0, -1900.0, z))
					spot = Vector3(x, _floor(x, z), z)
				beds.append(Transform3D(Basis(Vector3.UP, _rng.randf_range(-0.5, 0.5)).scaled(Vector3.ONE * size), spot))
		_near_and_far(flower, sketch, beds)


## Bokrok szétszórva, egymástól távolabb: a legtöbb zöld, néhány virágzik, bogyós csak elvétve akad.
func _shrubs(from: float, to: float, count: int, place := func(_x: float, _z: float) -> bool: return true) -> void:
	# Saját véletlensor, így a bokrok átalakítása nem mozdít el mást a pályán.
	var own := RandomNumberGenerator.new()
	own.seed = _rng.seed + 5
	var kinds: Array[SolidMesh] = []
	for i in 5:
		var ink := SolidMesh.new()
		ink.shrub(34.0, Color(0.27, 0.43, 0.3).lerp(Color(0.35, 0.46, 0.27), i * 0.2), Color(0.47, 0.62, 0.38).lerp(Color(0.56, 0.64, 0.36), i * 0.2), ["", "", "", "flower", "berry"][i], own)
		kinds.append(ink)
	var near: Array = [[], [], [], [], []]
	var far: Array = [[], [], [], [], []]
	var taken: Array[Vector3] = []
	var special := {3: PackedVector3Array(), 4: PackedVector3Array()}
	for i in count:
		var spot: Vector3
		var size := own.randf_range(0.6, 1.25)
		if i % 9 == 0 and _bare_front:
			continue
		if i % 9 == 0:
			# A part elején, Lamby lába alatt; kicsik, hogy ne takarják el.
			size *= 0.7
			spot = _bank(own.randf_range(from, to), own.randf_range(80.0, 200.0))
		else:
			var z := -96.0 - 1800.0 * pow(own.randf(), 1.5)
			var x := own.randf_range(from + z * 0.5, to - z * 0.5)
			if _trail_gap(x, z) < 34.0 * size + 8.0 or not place.call(x, z):
				continue
			size *= lerpf(1.0, 1.5, smoothstep(-500.0, -1800.0, z))
			spot = Vector3(x, _floor(x, z), z)
		if taken.any(func(other: Vector3) -> bool: return other.distance_to(spot) < 105.0 * size):
			continue
		taken.append(spot)
		var kind := own.randi() % 3
		var luck := own.randf()
		var wish := 4 if luck < 0.12 else (3 if luck < 0.32 else kind)
		if wish > 2 and not Array(special[wish]).any(func(other: Vector3) -> bool: return other.distance_to(spot) < (900.0 if wish == 4 else 420.0)):
			kind = wish
			special[wish].append(spot)
		(near if spot.z > -620.0 else far)[kind].append(Transform3D(Basis(Vector3.UP, own.randf_range(-0.6, 0.6)).scaled(Vector3(size * own.randf_range(0.95, 1.25), size, size)), spot))
	for i in 5:
		for group: Array in [[near[i], true], [far[i], false]]:
			var places: Array[Transform3D] = []
			places.assign(group[0])
			scatter(kinds[i], places, PackedColorArray(), group[1], group[1])


func _bushes(ink: SolidMesh, places: Array) -> void:
	for place: Array in places:
		if _trail_gap(place[0], place[1]) < float(place[2]):
			continue
		ink.place = Transform3D(Basis.IDENTITY, Vector3(place[0], _floor(place[0], place[1]) - 2.0, place[1]))
		ink.shrub(place[2], Color(0.28, 0.43, 0.3), Color(0.5, 0.63, 0.38), "", _rng)
	ink.place = Transform3D.IDENTITY


func _mushrooms(into: SolidMesh, from: float, to: float, count: int, place := func(_x: float, _z: float) -> bool: return true) -> void:
	# Ahol nem nőhet (kőben, tuskóban, vízben), ott csak a véletlenszámokat használja el.
	var nowhere := SolidMesh.new()
	for i in count:
		var x := _rng.randf_range(from, to)
		var z := _rng.randf_range(-120, -58)
		var size := _rng.randf_range(0.7, 1.4)
		var h := _floor(x, z)
		var ink := into if place.call(x, z) else nowhere
		ink.tube(PackedVector3Array([Vector3(x, h - 2, z), Vector3(x, h + 8 * size, z)]), PackedFloat32Array([2.4 * size, 1.8 * size]), Color(0.93, 0.89, 0.8), Color(0.93, 0.89, 0.8), 6)
		ink.rock(Vector3(x, h + 7 * size, z), Vector3(13, 7, 13) * size, Color(0.76, 0.36, 0.28), _rng, 8, 3)


## Kövek az ösvény mellett és a part elején.
func _pebbles(ink: SolidMesh, from: float, to: float, count: int, place := func(_x: float, _z: float) -> bool: return true) -> void:
	for i in count:
		var x := _rng.randf_range(from, to)
		var s := _rng.randf_range(9, 32)
		var tone := ROCK.lightened(_rng.randf_range(0.0, 0.14))
		if i % 3 == 0 and _bare_front:
			continue
		if i % 3 == 0:
			ink.rock(_bank(x, _rng.randf_range(24, 200)) - Vector3(0, s * 0.3, s * 0.2), Vector3(s * 1.4, s * 0.8, s * 1.1), tone, _rng, 8, 3)
			continue
		var z := _rng.randf_range(-400, -56) if i % 3 == 1 else _rng.randf_range(54, 84)
		if not place.call(x, z):
			continue
		ink.rock(Vector3(x, _floor(x, z) - s * 0.2, z), Vector3(s * 1.3, s * 0.8, s * 1.1), tone, _rng, 8, 3)
