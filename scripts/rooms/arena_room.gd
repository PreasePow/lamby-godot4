class_name ArenaRoom
extends CaveRoom
## Az óriási terem a barlang végén: itt él a páncélos rákszörny (CrabGiant), nála van a víztemplom kulcsa. A templom a terem túlsó végében áll.
## A sziklája, a fénye és a hínárja ugyanaz, mint a barlangé, csak az adatai mások.

# A templom közepe; a küszöb magasságát a talaj adja.
const TEMPLE := 1130.0
# Eddig jár a páncélos rákszörny balra és jobbra.
const LEFT := 2120.0
const RIGHT := 8760.0

var temple: WaterTemple
var giant: CrabGiant
var sand := SandBed.new()
var spray := SandSpray.new()


func _plan() -> void:
	area = Vector2(10200, 2160)
	ways = [[Vector3(10160, 1640, 68), Vector3(9840, 1620, 80), Vector3(9500, 1420, 260)]]
	hall = [
		{"from": Vector2(9000, 1040), "to": Vector2(960, 1040), "a": 760.0, "b": 850.0, "flat": 1.02},
		{"from": Vector2(9200, 1480), "to": Vector2(700, 1480), "a": 420.0, "b": 420.0},
	]
	# Az aljáról csak a két végén nő ki szikla; középen végig szabad a talaj. A mennyezetről lelógók mutatják, mennyit haladt az ember.
	rocks = [
		{"from": Vector2(9210, 2160), "to": Vector2(9160, 1800), "a": 150.0, "b": 60.0},
		{"from": Vector2(8060, 80), "to": Vector2(8010, 500), "a": 230.0, "b": 46.0},
		{"from": Vector2(6900, 80), "to": Vector2(6960, 360), "a": 180.0, "b": 40.0},
		{"from": Vector2(5680, 80), "to": Vector2(5620, 590), "a": 260.0, "b": 52.0},
		{"from": Vector2(4300, 80), "to": Vector2(4350, 400), "a": 190.0, "b": 44.0},
		{"from": Vector2(2980, 80), "to": Vector2(3030, 520), "a": 220.0, "b": 50.0},
	]
	thickets = [Vector3(8930, 80, 330)]
	weed_spots = {8500.0: 1600.0, 2460.0: 1600.0}
	bloom_spots = {8060.0: 1600.0}
	# A gubók a terem két szélén nőnek, a harc útjából: oda kell csalni a rákot.
	pod_spots = {2230.0: 1600.0, 2640.0: 1600.0, 8280.0: 1600.0, 8680.0: 1600.0}
	wall_gems = [[Vector2(8700, 1060), 0, 46.0], [Vector2(7560, 760), 1, 52.0], [Vector2(6350, 1020), 0, 48.0], [Vector2(5060, 780), 1, 54.0], [Vector2(3700, 1040), 0, 46.0], [Vector2(2300, 900), 1, 44.0]]
	hall_span = Vector2(60, 9760)
	glows = 46
	start = Vector2(9760, 1650)
	gates = {"barlang": {"area": Rect2(10080, 1540, 130, 220), "at": Vector2(9840, 1625), "to": "cave", "door": "terem"}}


func _has_well() -> bool:
	return false


func _place_lights() -> void:
	_lights.append_array(ArenaRuins.lights(self))
	super()
	# A harc útjában a talajon ne álljon nagy kristály: eltakarná a rákot.
	_lights = _lights.filter(func(one: Dictionary) -> bool: return one.has("gem") or one.kind != 1 or one.wall.out.y > -0.4 or one.at.x < 2000.0 or one.at.x > 8900.0)


func _landmarks() -> void:
	ArenaRuins.build(self, _scene, func(ink: SolidMesh) -> void:
		var stones := MeshInstance3D.new()
		stones.mesh = ink.mesh()
		stones.material_override = _look
		stones.material_overlay = _inked.next_pass
		stones.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		_scene.add_child(stones))
	_scene.add_child(sand)
	sand.build(self, 1790.0, 8960.0)
	_scene.add_child(spray)
	temple = WaterTemple.new()
	temple.room = self
	_scene.add_child(temple)
	var foot := shape.reach(Vector2(TEMPLE, 1500), Vector2.DOWN)
	temple.build(Vector2(TEMPLE, foot.y - 4.0), _look, _inked)
	finds.append(temple.offer())


func _obstacles() -> void:
	pass


func _frogs() -> void:
	wide = 0.8
	giant = CrabGiant.new()
	giant.room = self
	add_child(giant)
	giant.settle(6300.0)


func _siege(delta: float) -> void:
	slammed = maxf(0.0, slammed - delta)
	# Harc közben kicsit messzebbről látszik, hogy elférjen a képen.
	wide = 0.66 if giant.is_awake() else 0.8


func _notification(what: int) -> void:
	if what == NOTIFICATION_ENTER_TREE and giant != null and _made:
		giant.begin()


func foe() -> Dictionary:
	return giant.status()


func blasted(at: Vector2) -> void:
	giant.blasted(at)


func company() -> Vector2:
	return giant.position if giant.is_awake() else Vector2.INF
