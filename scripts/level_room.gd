class_name LevelRoom
extends Node2D
## Egy pálya: a területe, a talaja, a platformjai (síkban) és a látványa (térben).
## A leszármazottak a _build() függvényben rakják össze.

const LAND := preload("res://shaders/land.gdshader")
const OUTLINE := preload("res://shaders/land_outline.gdshader")
# Ilyen széles szeletekben kerülnek ki a fák és a füvek.
const SLICE := 700.0
# A kamera távolsága a játék síkjától (LevelStage.distance), képpontban.
const AWAY := 1200.0
# A sokszorozott dolgok mélységi sávjai: mindegyikben legfeljebb ennyiszer szélesebb a látómező, mint az elején.
const DEEPER := 1.6
# Körülbelül ennyi háromszög jusson egy cellára: kevesebbért nem éri meg külön rajzolni.
const CELL_LOAD := 2200.0
const GLASS := preload("res://shaders/glass.gdshader")
const HALO := preload("res://shaders/halo.gdshader")
const SURFACES := preload("res://assets/world/feluletek.png")
const EARTH := preload("res://assets/world/talaj.png")
const NOISE := preload("res://assets/world/zaj.png")
const SMOKE := preload("res://shaders/smoke.gdshader")

# Ezen kívülre a kamera nem lát ki.
var bounds := Rect2(0, 0, 1152, 648)
# Itt kezd Lamby, ha nem átjárón érkezik (a talpa helye).
var start := Vector2(200, 0)
# Átjárók: név -> {side: melyik széle, to: melyik pálya, door: ott melyik átjárónál jön ki}.
var exits := {}
# Átjárók a pálya belsejében: név -> {area: ide érve megy át, at: itt jön ki (a teste közepe), to: melyik pálya, door: ott melyiknél}.
var gates := {}
# A pálya vize, ha van.
var water: WaterZone
# A víz felszíne az esőcseppeknek: {from, to, level} képpontban, felfelé; üres, ha nincs.
var pond := {}
# Ahol az ereszcsatornákból a földre ömlik az esővíz (képpont, felfelé pozitív magassággal).
var spouts: Array[Vector3] = []
# Fény, pára, ég: a LevelStage.set_mood() olvassa.
var mood := {}

static var _glass: ShaderMaterial

# Ajtók, amiken be lehet menni: {x, y: hol áll előttük Lamby talpa, to: melyik szoba,
# high, deep: milyen magasan és mélyen lebeg fölötte a gomb}. Ösvénynél még: name: ezen a néven lehet ide érkezni,
# door: ott melyik átjárónál jön ki, words: a gomb felirata, path: az út (x, z) pontjai a mélybe.
var doors: Array[Dictionary] = []

# Amit meg lehet fogni: {at: hol (2D), reach: ilyen közelről, high: ide kerül a gomb (3D), words: a felirata,
# ready: elérhető-e még, use(ki) -> hány gombát ad}.
var finds: Array[Dictionary] = []
## Milyen messziről nézzen a kamera (1 = megszokott; kisebb = távolabbról).
var wide := 1.0

# Olvasható táblák: {x: hol kell megállni, board: a tábla közepe (képpont), words: a felirata}.
var signs: Array[Dictionary] = []

# Akikkel kint beszélni lehet: {who: a figura (ShopFolk), x, y: a talpa helye, reach: ilyen közelről szólítható meg,
# lines: a mondatai, again: a mondatai másodszorra}.
var folk: Array[Dictionary] = []

var _scene := Node3D.new()
var _made := false
# Ezt a pályát mindig szemből nézi a kamera (kint igen, a boltban nem).
var _facing := false
var _plain: ShaderMaterial
var _inked: ShaderMaterial
# Vékonyabb körvonal a sűrű formáknak (fák, nád).
var _fine: ShaderMaterial


func _ready() -> void:
	prepare()


## Megépíti a pályát. Háttérszálon is futhat, amíg a pálya nincs a fában; másodszorra nem csinál semmit.
func prepare() -> void:
	if _made:
		return
	_made = true
	_plain = ShaderMaterial.new()
	_plain.shader = LAND
	_plain.set_shader_parameter("surfaces", SURFACES)
	_plain.set_shader_parameter("earth", EARTH)
	_plain.set_shader_parameter("noise_map", NOISE)
	_inked = _with_line(1.3)
	_fine = _with_line(0.7)
	# A térbeli formák is képpontban vannak megadva.
	_scene.scale = Vector3.ONE * LevelStage.UNIT
	add_to_group("raytracing")
	_scene.physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	add_child(_scene)
	_build()


func _with_line(width: float) -> ShaderMaterial:
	var look := ShaderMaterial.new()
	look.shader = LAND
	look.set_shader_parameter("surfaces", SURFACES)
	look.set_shader_parameter("earth", EARTH)
	look.set_shader_parameter("noise_map", NOISE)
	var line := ShaderMaterial.new()
	line.shader = OUTLINE
	line.set_shader_parameter("width", width)
	look.next_pass = line
	return look


func _build() -> void:
	pass


## A talaj látható magassága egy (x, z) helyen, képpontban, felfelé.
func floor_height(_x: float, _z: float) -> float:
	return 0.0


## A beállítások hívják; csak annak a pályának van vele dolga, ahol víz is van.
func set_raytracing(_on: bool) -> void:
	pass


## Járható talaj vagy sziklafal: egy törtvonal, balról jobbra megadva a felszín van fölül.
func ground(line: PackedVector2Array) -> StaticBody2D:
	var pairs := PackedVector2Array()
	for i in line.size() - 1:
		pairs.append_array([line[i], line[i + 1]])
	var shape := ConcavePolygonShape2D.new()
	shape.segments = pairs
	return _solid(shape, Vector2.ZERO, false)


## Platform; az at a felszínének a közepe. Az átjárhatóra alulról fel lehet ugrani.
func platform(at: Vector2, width: float, one_way := true, thick := 16.0) -> StaticBody2D:
	var shape := RectangleShape2D.new()
	shape.size = Vector2(width, thick)
	return _solid(shape, at + Vector2(0, thick * 0.5), one_way)


func _solid(shape: Shape2D, at: Vector2, one_way: bool) -> StaticBody2D:
	var body := StaticBody2D.new()
	body.position = at
	var part := CollisionShape2D.new()
	part.shape = shape
	part.one_way_collision = one_way
	body.add_child(part)
	add_child(body)
	return body


## Hol a talaj egy átjárónál (a talpa helye), kifelé out képponttal a pálya szélén túl.
func door_point(door: String, out: float) -> Vector2:
	var side: float = exits[door].side
	var x := bounds.position.x - out if side < 0.0 else bounds.end.x + out
	var query := PhysicsRayQueryParameters2D.create(Vector2(x, bounds.position.y), Vector2(x, bounds.end.y))
	var hit := get_world_2d().direct_space_state.intersect_ray(query)
	return hit.position if not hit.is_empty() else Vector2(x, start.y)


## Kéményfüst: lassan felszálló, szétterülő pamacsok. Az at a kémény teteje.
func _smoke(at: Vector3) -> void:
	var puff := SolidMesh.new()
	var rng := RandomNumberGenerator.new()
	rng.seed = 5
	puff.smooth = true
	puff.rock(Vector3(0, -1, 0), Vector3(2, 2, 2), Color.WHITE, rng, 9, 5)
	var many := MultiMesh.new()
	many.transform_format = MultiMesh.TRANSFORM_3D
	# A túloldaluk sosem látszik.
	many.mesh = puff.front(0.0)
	many.instance_count = 9
	for i in 9:
		many.set_instance_transform(i, Transform3D(Basis.IDENTITY, Vector3(i / 9.0, 0, 0)))
	many.custom_aabb = AABB(Vector3(-20, 0, -40), Vector3(120, 220, 80))
	var node := MultiMeshInstance3D.new()
	node.multimesh = many
	var look := ShaderMaterial.new()
	look.shader = SMOKE
	node.material_override = look
	node.position = at
	node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_scene.add_child(node)


## Útjelző tábla (WoodSign); közelről a játékos elolvashatja. A foot az oszlop alja.
func sign_post(ink: SolidMesh, foot: Vector3, words: String) -> void:
	var letters := SolidMesh.new()
	var number := signs.size()
	var board := WoodSign.build(ink, letters, foot, tr(words).split("\n"), number)
	signs.append({"x": foot.x, "y": -foot.y, "board": board, "words": words, "foot": foot, "node": put(letters), "shown": tr(words)})


# Nyelvváltáskor (vagy ha közben máshol volt a játékos) újrafaragja a táblák betűit.
func _notification(what: int) -> void:
	if (what != NOTIFICATION_TRANSLATION_CHANGED and what != NOTIFICATION_ENTER_TREE) or signs.is_empty():
		return
	for number in signs.size():
		var post := signs[number]
		if post.shown == tr(post.words):
			continue
		post.shown = tr(post.words)
		var letters := SolidMesh.new()
		WoodSign.build(SolidMesh.new(), letters, post.foot, post.shown.split("\n"), number)
		# A régi betűk több darabból állnak: mind menjen, különben a két nyelv egymásra kerül.
		(post.node as Node3D).hide()
		(post.node as Node3D).queue_free()
		post.node = put(letters)


# Hol kezdődik és hol ér véget, amit z mélységben a kamera valaha is láthat: (bal, jobb, alja), képpontban.
# A kamera a pálya szélén megáll; a legszélesebb (21:9) és a legmagasabb (4:3) kijelzővel számol.
func _reach(z: float) -> Vector3:
	var more := -z / AWAY
	var side := (800.0 if z < 0.0 else 576.0) * more
	return Vector3(bounds.position.x - side - 60.0, bounds.end.x + side + 60.0, -bounds.end.y - (602.0 if z < 0.0 else 494.0) * more - 60.0)


# Sehonnan nem látszik-e ez a háromszög, mert kilóg a kamera által bejárható részből.
func _unseen(a: Vector3, b: Vector3, c: Vector3) -> bool:
	var back := _reach(minf(a.z, minf(b.z, c.z)))
	var front := _reach(maxf(a.z, maxf(b.z, c.z)))
	return (maxf(a.x, maxf(b.x, c.x)) < minf(back.x, front.x) or minf(a.x, minf(b.x, c.x)) > maxf(back.y, front.y)
		or maxf(a.y, maxf(b.y, c.y)) < minf(back.z, front.z))


## Kitesz egy hálót a színpadra. Az inked körvonalat is kap (a line a sajátja); a look saját anyagot ad neki.
func put(ink: SolidMesh, inked := false, shadow := true, look: Material = null, line: Material = null) -> MeshInstance3D:
	var node := MeshInstance3D.new()
	if _facing:
		# Külön háló a képhez, a körvonalhoz és az árnyékhoz: mindegyikbe csak az kerül, ami ott látszhat.
		for part: Array in ink.slices(SLICE, true, _unseen):
			_piece(node, part[0], look if look != null else _plain)
			if inked and look == null:
				_piece(node, part[1], line if line != null else _inked.next_pass)
			if shadow:
				_piece(node, part[2], ShadeMap.look())
	else:
		node.mesh = ink.mesh()
		node.material_override = look if look != null else (_inked if inked else _plain)
		node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON if shadow else GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_scene.add_child(node)
	if ink.glass != null and ink.glass.points() > 0:
		put(ink.glass, false, false, glass_look())
	if ink.water != null and not ink.water.is_empty():
		var film := MeshInstance3D.new()
		film.mesh = ink.water.mesh()
		var wet := ShaderMaterial.new()
		wet.shader = RoofWater.LOOK
		film.material_override = wet
		film.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		# Szárazban nem kell kirajzolni; a LevelStage kapcsolja.
		film.add_to_group("rain_only")
		_scene.add_child(film)
		spouts.append_array(ink.water.outlets)
	if ink.halo != null and ink.halo.points() > 0:
		var glow := ShaderMaterial.new()
		glow.shader = HALO
		# Csak sötétben kell kirajzolni; a LevelStage kapcsolja.
		put(ink.halo, false, false, glow).add_to_group("night_only")
	return node


func _piece(node: Node3D, mesh: ArrayMesh, look: Material) -> void:
	if mesh == null:
		return
	var piece := MeshInstance3D.new()
	piece.mesh = mesh
	piece.material_override = look
	_flat(piece)
	node.add_child(piece)


# Kint a megjelenítő saját árnyékait semmi nem használja; az árnyékvetőket csak az árnyéktérkép kamerája látja.
static func _flat(node: GeometryInstance3D) -> void:
	node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	if node.material_override == ShadeMap.look():
		node.layers = ShadeMap.LAYER


## Az ablakok közös anyaga; a tükröződő ég színeit a LevelStage adja meg.
static func glass_look() -> ShaderMaterial:
	if _glass == null:
		_glass = ShaderMaterial.new()
		_glass.shader = GLASS
	return _glass


## Ugyanaz a forma sok helyen (fák, füvek). Cellákra bontja, így csak a képernyőn látszó rész rajzolódik ki.
func scatter(ink: SolidMesh, places: Array[Transform3D], tints := PackedColorArray(), inked := false, shadow := true, look: Material = null) -> Array[MultiMeshInstance3D]:
	var made: Array[MultiMeshInstance3D] = []
	if places.is_empty():
		return made
	var turn := 0.0
	for spot in places:
		var way := spot.basis.get_euler()
		turn = maxf(turn, absf(way.y) + absf(way.x) + absf(way.z))
	# Az alig elfordított dolgoknak (fű, virág, bokor) a háta sosem látszik, a körvonalukhoz viszont csak az kell.
	var halved := _facing and look == null and turn < 0.75
	var mesh := ink.front(turn) if halved else ink.mesh()
	var line := ink.front(turn, true) if halved and inked else null
	var box := ink.box_around()
	for cell: PackedInt32Array in _cells(places, box, ink.count(), look == ShadeMap.look()):
		var many := _many(mesh, cell, places, tints)
		if halved:
			made.append(_stand(many, _plain))
			if line != null:
				made.append(_stand(_many(line, cell, places, PackedColorArray()), _fine.next_pass))
		else:
			made.append(_stand(many, look if look != null else (_fine if inked else _plain)))
	if shadow:
		var whole := ink.mesh() if halved else mesh
		for cell: PackedInt32Array in _cells(places, box, ink.count(), true):
			_stand(_many(whole, cell, places, PackedColorArray()), ShadeMap.look())
	return made


# Milyen csoportokban kerüljön ki sok egyforma dolog. Mélységi sávonként a látómezővel együtt szélesednek a cellák, és
# annál keskenyebbek, minél több háromszög jut rájuk. Amit sehonnan nem látni, kimarad. Árnyékhoz csak széltében oszt.
func _cells(places: Array[Transform3D], box: AABB, weight: int, shade: bool) -> Array:
	var bands := {}
	for i in places.size():
		var at := places[i].origin
		var band := 0
		if _facing and not shade:
			var own := places[i] * box
			var middle := own.get_center()
			var half := own.size * 0.5
			if _unseen(middle - Vector3(half.x, -half.y, half.z), middle + half, middle):
				continue
			band = maxi(0, floori(log(1.0 - at.z / AWAY) / log(DEEPER)))
		if not bands.has(band):
			bands[band] = PackedInt32Array()
		bands[band].append(i)
	var made := []
	for band: int in bands:
		var all: PackedInt32Array = bands[band]
		var width := SLICE
		if _facing and not shade:
			var from := INF
			var to := -INF
			for i in all:
				from = minf(from, places[i].origin.x)
				to = maxf(to, places[i].origin.x)
			width = clampf(CELL_LOAD * (to - from + 1.0) / (all.size() * weight), 320.0, 1400.0) * pow(DEEPER, band)
		var cells := {}
		for i in all:
			var key := floori(places[i].origin.x / width)
			if not cells.has(key):
				cells[key] = PackedInt32Array()
			cells[key].append(i)
		made.append_array(cells.values())
	return made


static func _many(mesh: ArrayMesh, cell: PackedInt32Array, places: Array[Transform3D], tints: PackedColorArray) -> MultiMesh:
	var many := MultiMesh.new()
	many.transform_format = MultiMesh.TRANSFORM_3D
	many.use_colors = not tints.is_empty()
	many.mesh = mesh
	many.instance_count = cell.size()
	for n in cell.size():
		many.set_instance_transform(n, places[cell[n]])
		if many.use_colors:
			many.set_instance_color(n, tints[cell[n]])
	return many


func _stand(many: MultiMesh, look: Material) -> MultiMeshInstance3D:
	var node := MultiMeshInstance3D.new()
	node.multimesh = many
	node.material_override = look
	_flat(node)
	_scene.add_child(node)
	return node


## A pálya főnökének állapota a kijelzőnek; üres, ha épp nincs harc.
func foe() -> Dictionary:
	return {}


## Kit tartson a kamera a képen Lamby mellett (x a helye, y a talaja); végtelen, ha senkit.
func company() -> Vector2:
	return Vector2.INF
