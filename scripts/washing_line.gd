class_name WashingLine
extends Node3D
## Ruhaszárító igazi fizikával: a kötél és a ruhák pontokból állnak, amiket a gravitáció húz és a szél fúj,
## és a hosszuk tartja össze őket (Verlet-lépés, utána távolsági kényszerek).
## A szél laponként hat: annyira nyomja a szövetet, amennyire szembe áll vele, ezért magától libeg és hullámzik.
## A kötél és a ruhák közös pontokon csíptetve vannak össze, így a ruha a kötelet is kilengeti.
## A számolás külön szálon fut, a főszál csak a kész hálót teszi ki.

const CLOTH := preload("res://shaders/cloth.gdshader")
const DRAWING := preload("res://assets/world/ruhak.png")
const STEP := 1.0 / 60.0
const GRAVITY := 980.0
# Ennyiszer igazítja vissza a hosszakat egy lépésben.
const PASSES := 4
const TALL := 132.0
# Ennyivel hosszabb a kötél a két oszlop távolságánál.
const SLACK := 1.012
# A szövet légellenállása a tömegéhez képest: 0,5 · levegő sűrűsége · alaki tényező / (kg/m²), cm-ben.
const DRAG := 0.032
const COLUMNS := 6
const ROWS := 8

# A ruhák: hely a rajzon (négyzetrács 4×2), szélesség, hosszúság, tömeg (kg/m² arányosan), melyik oszlopát
# tartja csipesz, és mekkora helyet foglal a kötélen, ha az kisebb a rajznál (az ing lelógó ujjai miatt).
const KINDS := {
	"ing": [Vector2(0, 0), 66.0, 58.0, 1.0, [2, 4], 32.0], "nadrag": [Vector2(1, 0), 30.0, 52.0, 1.5, [0, 3, 6]], "torolkozo": [Vector2(2, 0), 26.0, 44.0, 1.6, [0, 3, 6]],
	"kocka": [Vector2(3, 0), 40.0, 40.0, 1.0, [0, 3, 6]], "lepedo": [Vector2(0, 1), 44.0, 48.0, 0.85, [0, 3, 6]], "ing_kek": [Vector2(1, 1), 66.0, 58.0, 1.0, [2, 4], 32.0],
	"zokni": [Vector2(2, 1), 24.0, 25.0, 1.2, [1, 4]],
}

var _from: Vector3
var _to: Vector3
var _at := PackedVector3Array()
var _old := PackedVector3Array()
# 1 / tömeg; a rögzített pontoké 0.
var _light := PackedFloat32Array()
# Kényszerek: a két pont sorszáma és a nyugalmi távolságuk.
var _a := PackedInt32Array()
var _b := PackedInt32Array()
var _long := PackedFloat32Array()
# Hajlítási merevség: minden második pont lazán tartja a távolságát, ettől nem gyűrődik össze a ruha.
var _bend_a := PackedInt32Array()
var _bend_b := PackedInt32Array()
var _bend_long := PackedFloat32Array()
var _rope := PackedInt32Array()
# A kötél pontjainak helye a kötél mentén; ennél messzebb egyik végétől sem kerülhet, így nem nyúlik meg.
var _stops := PackedFloat32Array()
# Ruhánként a pontok sorszáma soronként, és a rajz sarka.
var _grids: Array[PackedInt32Array] = []
var _cells: Array[Vector2] = []
var _pegs := PackedInt32Array()

var _mesh := ArrayMesh.new()
var _look := ShaderMaterial.new()
var _clock := 0.0
var _task := -1
var _arrays := []
var _uvs := PackedVector2Array()
var _index := PackedInt32Array()


## A két oszlop alja és a kiakasztott ruhák neve (KINDS).
func build(from: Vector3, to: Vector3, clothes: Array) -> void:
	_from = from + Vector3(0, TALL - 6.0, 0)
	_to = to + Vector3(0, TALL - 6.0, 0)
	var span := _from.distance_to(_to)
	# Hol lógnak a ruhák: egyenlő közökkel elosztva.
	var total := 0.0
	for kind: String in clothes:
		total += _room(kind)
	var gap := (span - total) / (clothes.size() + 1)
	# A kötél pontjai: a végek, a ruhák közei és minden csipesz helye.
	var stops := PackedFloat32Array([0.0])
	var held: Array[PackedInt32Array] = []
	var x := gap
	for kind: String in clothes:
		var wide: float = KINDS[kind][1]
		var room := _room(kind)
		stops.append(x - gap * 0.5)
		var pins := PackedInt32Array()
		for column: int in KINDS[kind][4]:
			pins.append(stops.size())
			stops.append(x + (room - wide) * 0.5 + wide * column / COLUMNS)
		held.append(pins)
		x += room + gap
	stops.append(span - gap * 0.5)
	stops.append(span)
	_stops = stops
	for stop in stops:
		var u := stop / span
		_rope.append(_point(_from.lerp(_to, u) - Vector3(0, 34.0 * u * (1.0 - u), 0), 0.0 if stop <= 0.0 or stop >= span else 0.3))
	for i in stops.size() - 1:
		_tie(_rope[i], _rope[i + 1], (stops[i + 1] - stops[i]) * SLACK)
	for n in clothes.size():
		_hang(KINDS[clothes[n]], held[n])
	_old = _at.duplicate()
	_topology()
	# Megnyugszik, mielőtt először látszik.
	for i in 150:
		_advance(0.9, i * STEP)
	_look.shader = CLOTH
	_look.set_shader_parameter("drawing", DRAWING)
	var node := MeshInstance3D.new()
	node.mesh = _mesh
	node.material_override = _look
	node.custom_aabb = AABB(_from - Vector3(60, 140, 90), Vector3(span + 120, 220, 180))
	add_child(node)
	var caster := MeshInstance3D.new()
	caster.mesh = _mesh
	caster.custom_aabb = node.custom_aabb
	caster.material_override = ShadeMap.look()
	caster.layers = ShadeMap.LAYER
	caster.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(caster)
	_weave()
	_show()


func _room(kind: String) -> float:
	return KINDS[kind][5] if KINDS[kind].size() > 5 else KINDS[kind][1]


# Ruha a kötélen: a felső sorában a csipeszek pontjai egyben a kötél pontjai is.
func _hang(kind: Array, pins: PackedInt32Array) -> void:
	var wide: float = kind[1]
	var tall: float = kind[2]
	var grid := PackedInt32Array()
	var columns: Array = kind[4]
	var one := _at[pins[0]]
	var across := (_at[pins[pins.size() - 1]] - one) / float(columns[columns.size() - 1] - columns[0])
	for r in ROWS:
		for c in COLUMNS + 1:
			if r == 0 and c in columns:
				var pin := pins[columns.find(c)]
				grid.append(pin)
				_pegs.append(pin)
				continue
			grid.append(_point(one + across * (c - float(columns[0])) - Vector3(0, tall * r / (ROWS - 1.0), 0) + Vector3(0, 0, 0.6 * sin(c * 1.9 + r)), 1.0 / float(kind[3])))
	var dx := wide / COLUMNS
	var dy := tall / (ROWS - 1.0)
	for r in ROWS:
		for c in COLUMNS + 1:
			var i := r * (COLUMNS + 1) + c
			if c < COLUMNS:
				_tie(grid[i], grid[i + 1], dx * (1.02 if r == 0 else 1.0))
			if r < ROWS - 1:
				_tie(grid[i], grid[i + COLUMNS + 1], dy)
				# Átlós szálak a nyírás ellen, váltakozva.
				if c < COLUMNS and (r + c) % 2 == 0:
					_tie(grid[i], grid[i + COLUMNS + 2], sqrt(dx * dx + dy * dy))
				elif c > 0 and (r + c) % 2 == 0:
					_tie(grid[i], grid[i + COLUMNS], sqrt(dx * dx + dy * dy))
	for r in range(1, ROWS):
		for c in COLUMNS - 1:
			_bend(grid[r * (COLUMNS + 1) + c], grid[r * (COLUMNS + 1) + c + 2], dx * 2.0)
	for r in ROWS - 2:
		for c in range(0, COLUMNS + 1, 2):
			_bend(grid[r * (COLUMNS + 1) + c], grid[(r + 2) * (COLUMNS + 1) + c], dy * 2.0)
	_grids.append(grid)
	_cells.append(kind[0])


func _point(at: Vector3, light: float) -> int:
	_at.append(at)
	_light.append(light)
	return _at.size() - 1


func _bend(a: int, b: int, length: float) -> void:
	_bend_a.append(a)
	_bend_b.append(b)
	_bend_long.append(length)


func _tie(a: int, b: int, length: float) -> void:
	_a.append(a)
	_b.append(b)
	_long.append(length)


## A két oszlop, keresztfával és földbe ásott talppal.
func poles(ink: SolidMesh) -> void:
	ink.stuff = SolidMesh.Stuff.WOOD
	for part: Array in [[_from, -1.0], [_to, 1.0]]:
		var top: Vector3 = part[0]
		ink.box(top - Vector3(float(part[1]) * -4.0, TALL + 4.0, 0), Vector3(7, TALL + 8.0, 7), TownHouse.WOOD.lightened(0.08), TownHouse.WOOD.darkened(0.18))
		ink.box(top + Vector3(float(part[1]) * 4.0, -8, 0), Vector3(6, 6, 34), TownHouse.WOOD.lightened(0.14), TownHouse.WOOD)
		ink.beam(top + Vector3(float(part[1]) * 32.0, -TALL + 4.0, 0), top + Vector3(float(part[1]) * 5.0, -52, 0), 4.6, TownHouse.WOOD, TownHouse.WOOD.darkened(0.15))
	ink.stuff = SolidMesh.Stuff.SMOOTH


func _exit_tree() -> void:
	_wait()


func _wait() -> void:
	if _task >= 0:
		WorkerThreadPool.wait_for_task_completion(_task)
		_task = -1


func _process(delta: float) -> void:
	var world := get_tree().get_first_node_in_group("world") as RoomWorld
	var camera := world.stage.sharp.active().get_camera_3d() if world != null else get_viewport().get_camera_3d()
	if camera == null:
		return
	# A képernyőn kívül nem számol.
	if absf(camera.global_position.x / LevelStage.UNIT - (_from.x + _to.x) * 0.5) > 1050.0:
		return
	_clock = minf(_clock + delta, STEP * 3.0)
	if _clock >= STEP and (_task < 0 or WorkerThreadPool.is_task_completed(_task)):
		_wait()
		_show()
		var steps := int(_clock / STEP)
		_clock -= steps * STEP
		var weather := get_tree().get_first_node_in_group("weather") as Weather
		var strength := weather.wind if weather != null else 0.9
		var time := weather._time if weather != null else Time.get_ticks_msec() / 1000.0
		_task = WorkerThreadPool.add_task(func() -> void:
			for i in steps:
				_advance(strength, time - (steps - 1 - i) * STEP)
			_weave())
	# Két számolt állapot között simán halad, bármekkora is a képfrissítés.
	_look.set_shader_parameter("blend", clampf(_clock / STEP, 0.0, 1.0))


# Egy lépés: szél laponként, Verlet-mozgás, aztán a hosszak visszaigazítása.
func _advance(strength: float, time: float) -> void:
	var count := _at.size()
	var push := PackedVector3Array()
	push.resize(count)
	var breeze := Weather.blow(strength, time, _from.x) * 100.0
	for grid in _grids:
		# Minden ruhát kicsit más örvény ér.
		var own := breeze * (1.0 + 0.22 * sin(time * 3.1 + _at[grid[0]].x * 0.09)) + Vector3(0, 0, sin(time * 2.2 + _at[grid[0]].x * 0.05) * strength * 26.0)
		for r in ROWS - 1:
			for c in COLUMNS:
				var i := r * (COLUMNS + 1) + c
				var p := grid[i]
				var q := grid[i + 1]
				var s := grid[i + COLUMNS + 2]
				var t := grid[i + COLUMNS + 1]
				var normal := (_at[s] - _at[p]).cross(_at[q] - _at[t])
				var size := normal.length()
				if size < 0.001:
					continue
				normal /= size
				# A levegő sebessége a szövethez képest; ebből csak a lapra merőleges rész nyom.
				var drift := (_at[p] - _old[p] + _at[s] - _old[s]) * (0.5 / STEP)
				var hit := (own - drift).dot(normal)
				var force := normal * hit * absf(hit) * DRAG
				push[p] += force
				push[q] += force
				push[s] += force
				push[t] += force
	var fall := Vector3(0, -GRAVITY, 0)
	for i in count:
		var light := _light[i]
		if light == 0.0:
			continue
		var now := _at[i]
		var pace := (now - _old[i]) * 0.992
		_old[i] = now
		_at[i] = now + pace + (fall + push[i] * 0.25 * light) * STEP * STEP
	for k in _bend_a.size():
		var way := _at[_bend_b[k]] - _at[_bend_a[k]]
		var length := way.length()
		if length < _bend_long[k] and length > 0.0001:
			way *= (length - _bend_long[k]) / length * 0.09
			_at[_bend_a[k]] += way * _light[_bend_a[k]]
			_at[_bend_b[k]] -= way * _light[_bend_b[k]]
	var last := _stops[_stops.size() - 1]
	for turn in PASSES:
		for k in _rope.size():
			var i := _rope[k]
			for end: Array in [[_from, _stops[k] * SLACK], [_to, (last - _stops[k]) * SLACK]]:
				var way: Vector3 = _at[i] - end[0]
				if way.length() > float(end[1]):
					_at[i] = end[0] + way.normalized() * float(end[1])
		for k in _a.size():
			var a := _a[k]
			var b := _b[k]
			var way := _at[b] - _at[a]
			var length := way.length()
			var share := _light[a] + _light[b]
			if share == 0.0 or length < 0.0001:
				continue
			# A fonál húzásra feszes, összenyomva enged: ettől vet ráncot.
			var miss := length - _long[k]
			if miss < 0.0:
				miss *= 0.35
			way *= miss / (length * share)
			_at[a] += way * _light[a]
			_at[b] -= way * _light[b]


# Ami sosem változik: a rajz helye pontonként és a háromszögek.
func _topology() -> void:
	for n in _grids.size():
		var base := n * (COLUMNS + 1) * ROWS
		for r in ROWS:
			for c in COLUMNS + 1:
				_uvs.append((_cells[n] + Vector2(lerpf(0.02, 0.98, float(c) / COLUMNS), lerpf(0.02, 0.98, r / (ROWS - 1.0)))) * Vector2(0.25, 0.5))
		for r in ROWS - 1:
			for c in COLUMNS:
				var i := base + r * (COLUMNS + 1) + c
				_index.append_array([i, i + 1, i + COLUMNS + 2, i, i + COLUMNS + 2, i + COLUMNS + 1])
	# A kötél szalagja, aztán a csipeszek; mindkettő a rajz utolsó mezőjéből kap színt.
	var from := _uvs.size()
	for i in _rope.size():
		_uvs.append_array([Vector2(0.76 + 0.2 * (i % 2), 0.52), Vector2(0.76 + 0.2 * (i % 2), 0.6)])
		if i > 0:
			var k := from + i * 2
			_index.append_array([k - 2, k, k + 1, k - 2, k + 1, k - 1])
	for i in _pegs.size():
		var k := _uvs.size()
		_uvs.append_array([Vector2(0.77, 0.66), Vector2(0.81, 0.66), Vector2(0.81, 0.98), Vector2(0.77, 0.98)])
		_index.append_array([k, k + 1, k + 2, k, k + 2, k + 3])


# A pontokból hálót sző: helyek, normálok, és az előző lépés helyei az átmenethez.
func _weave() -> void:
	var spots := PackedVector3Array()
	var normals := PackedVector3Array()
	var before := PackedFloat32Array()
	for grid in _grids:
		for r in ROWS:
			for c in COLUMNS + 1:
				var i := r * (COLUMNS + 1) + c
				var left := _at[grid[i - 1 if c > 0 else i]]
				var right := _at[grid[i + 1 if c < COLUMNS else i]]
				var up := _at[grid[i - COLUMNS - 1 if r > 0 else i]]
				var down := _at[grid[i + COLUMNS + 1 if r < ROWS - 1 else i]]
				var now := _at[grid[i]]
				var past := _old[grid[i]]
				spots.append(now)
				normals.append((right - left).cross(up - down).normalized())
				before.append_array([past.x, past.y, past.z])
	for part: Array in [[_rope, Vector3(0, 1.0, 1.5), Vector3(0, -1.0, 1.5)]]:
		for i: int in part[0]:
			for shift: Vector3 in [part[1], part[2]]:
				var past := _old[i] + shift
				spots.append(_at[i] + shift)
				normals.append(Vector3.BACK)
				before.append_array([past.x, past.y, past.z])
	for i in _pegs:
		for shift: Vector3 in [Vector3(-1.5, 3.6, 2.4), Vector3(1.5, 3.6, 2.4), Vector3(1.5, -5.0, 2.4), Vector3(-1.5, -5.0, 2.4)]:
			var past := _old[i] + shift
			spots.append(_at[i] + shift)
			normals.append(Vector3.BACK)
			before.append_array([past.x, past.y, past.z])
	var arrays := []
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX] = spots
	arrays[Mesh.ARRAY_NORMAL] = normals
	arrays[Mesh.ARRAY_TEX_UV] = _uvs
	arrays[Mesh.ARRAY_CUSTOM0] = before
	arrays[Mesh.ARRAY_INDEX] = _index
	_arrays = arrays


func _show() -> void:
	_mesh.clear_surfaces()
	_mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, _arrays, [], {}, SolidMesh.OUT)
