class_name ArenaRoom
extends CaveRoom
## Az óriási terem a barlang végén: itt él a páncélos rákszörny (CrabGiant), nála van a víztemplom kulcsa. A templom a terem túlsó végében áll.
## A sziklája, a fénye és a hínárja ugyanaz, mint a barlangé, csak az adatai mások.

# A templom közepe; a küszöb magasságát a talaj adja.
const TEMPLE := 1130.0
# Eddig jár a páncélos rákszörny balra és jobbra.
const LEFT := 2120.0
const RIGHT := 4560.0

var temple: WaterTemple
var giant: CrabGiant


func _plan() -> void:
	area = Vector2(6000, 2160)
	ways = [[Vector3(5960, 1640, 68), Vector3(5640, 1620, 80), Vector3(5300, 1420, 260)]]
	hall = [
		{"from": Vector2(4900, 1130), "to": Vector2(960, 1130), "a": 760.0, "b": 770.0, "flat": 1.02},
		{"from": Vector2(5000, 1480), "to": Vector2(700, 1480), "a": 420.0, "b": 420.0},
	]
	rocks = [
		{"from": Vector2(5010, 2160), "to": Vector2(4960, 1800), "a": 150.0, "b": 60.0},
		{"from": Vector2(4080, 200), "to": Vector2(4040, 620), "a": 200.0, "b": 46.0},
		{"from": Vector2(2680, 200), "to": Vector2(2730, 540), "a": 190.0, "b": 50.0},
	]
	thickets = [Vector3(4640, 80, 330)]
	weed_spots = {4060.0: 1600.0, 2540.0: 1600.0}
	bloom_spots = {3450.0: 1600.0}
	pod_spots = {2330.0: 1600.0, 3130.0: 1600.0, 3780.0: 1600.0, 4400.0: 1600.0}
	wall_gems = [[Vector2(4500, 1060), 0, 46.0], [Vector2(3560, 820), 1, 52.0], [Vector2(2300, 1000), 0, 44.0]]
	hall_span = Vector2(60, 5560)
	glows = 24
	start = Vector2(5560, 1650)
	gates = {"barlang": {"area": Rect2(5880, 1540, 130, 220), "at": Vector2(5640, 1625), "to": "cave", "door": "terem"}}


func _has_well() -> bool:
	return false


func _landmarks() -> void:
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
	giant.settle(2740.0)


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
