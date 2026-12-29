class_name BodySpace
extends RefCounted
## Mennyi hely van a figura körül. A shader ehhez hajlítja a haját és a fülét,
## a PlayerRig3D pedig ehhez húzza be a fejét, hogy semmi ne lógjon bele a pályába.
## Minden érték a figura középpontjához képest, képpontban; a magasság felfelé pozitív.

# A mennyezetet ennyi oszlopban méri a feje fölött; a lépésköz a shaderben is ugyanennyi.
const COLUMNS := 13
const STEP := 4.0
# Szabad oszlop: ennél magasabbra a haja sem ér.
const FREE := 72.0
const WALL_FREE := 200.0
# A haja teteje álló helyzetben.
const HAIR_TOP := 52.0
# Ennyit simul le magától a haja, efölött már a fejét is behúzza.
const SOFT := 3.5
const MAX_DUCK := 14.0
# Ugrás közben a lábát is felhúzza, így jobban össze tud kuporodni.
const MAX_TUCK := 25.0
# Ennyi idővel előre látja a platform szélét, és már előtte behúzza a fejét.
const FORESIGHT := 0.16
# Ennél alacsonyabb "mennyezet" már a fejénél van: éppen átugrik rajta vagy átesik.
const THROUGH := 20.0
# Átugráskor legfeljebb eddig nyomódik le a haja, aztán a feje átbukik a platformon.
const SKULL := 41.0

var roof := PackedFloat32Array()
# Bal és jobb fal: x = balra (negatív), y = jobbra.
var walls := Vector2(-WALL_FREE, WALL_FREE)
var _passing := false
var _coming := FREE
var _in_air := false


func _init() -> void:
	roof.resize(COLUMNS)
	roof.fill(FREE)


# A ducked az a behúzás, amennyivel most lejjebb van a feje.
func sense(body: CharacterBody2D, gravity: float, ducked: float, delta: float) -> void:
	var space := body.get_world_2d().direct_space_state
	var query := PhysicsRayQueryParameters2D.new()
	query.collision_mask = body.collision_mask
	query.exclude = [body.get_rid()]
	var raw := PackedFloat32Array()
	for i in COLUMNS:
		raw.append(_height(space, query, body, (i - COLUMNS / 2) * STEP))

	var lowest := FREE
	for i in range(3, COLUMNS - 3):
		lowest = minf(lowest, raw[i])
	# Alulról átugorva a platformon a feje átbukik rajta; csak akkor számít újra, ha már kiért.
	_foresee(space, query, body, gravity)
	if lowest < THROUGH:
		_passing = true
	elif body.is_on_floor() or (lowest > HAIR_TOP and body.velocity.y > -20.0):
		_passing = false
	for i in COLUMNS:
		# A szomszéd oszlop is számít, hogy a platform sarkánál se lógjon bele.
		var goal := minf(raw[i], minf(raw[maxi(i - 1, 0)], raw[mini(i + 1, COLUMNS - 1)]))
		# Levegőben a feje elöl átbukik a platformon, csak a haja nyomódik le.
		if (_passing or not body.is_on_floor()) and goal < SKULL - ducked:
			goal = FREE
		# Lenyomni azonnal lenyomja, de a haja csak fokozatosan egyenesedik fel.
		roof[i] = goal if goal < roof[i] else move_toward(roof[i], goal, 220.0 * delta)
	_in_air = not body.is_on_floor()

	walls = Vector2(-_wall(space, query, body, -1.0), _wall(space, query, body, 1.0))


# Futás közben a platform széle, ugráskor a pálya teteje: hozzáér-e majd valamihez a feje.
func _foresee(space: PhysicsDirectSpaceState2D, query: PhysicsRayQueryParameters2D, body: CharacterBody2D, gravity: float) -> void:
	_coming = FREE
	var speed := body.velocity
	if body.is_on_floor():
		if absf(speed.x) > 5.0:
			_coming = _height(space, query, body, speed.x * FORESIGHT + 12.0 * signf(speed.x))
	elif speed.y < -20.0:
		var rise := speed.y * speed.y / (2.0 * gravity) + speed.y / 120.0
		var top := FREE + rise
		for x: float in [-10.0, 0.0, 10.0]:
			top = minf(top, _height(space, query, body, x, FREE + rise) - rise)
		# Ha a feje úgyis átbukna, átugrik rajta, különben összekuporodik alatta.
		if top < THROUGH:
			_passing = true
		else:
			_coming = top


# Milyen magasan van fölötte valami, ennyire oldalra a közepétől.
func _height(space: PhysicsDirectSpaceState2D, query: PhysicsRayQueryParameters2D, body: CharacterBody2D, x: float, reach := FREE) -> float:
	query.from = body.global_position + Vector2(x, 0)
	query.to = query.from + Vector2(0, -reach)
	var hit := space.intersect_ray(query)
	return reach if hit.is_empty() else query.from.y - float(hit.position.y)


# A legközelebbi fal ebben az irányban. Az átjárható platformok oldala nem fal.
func _wall(space: PhysicsDirectSpaceState2D, query: PhysicsRayQueryParameters2D, body: CharacterBody2D, side: float) -> float:
	var nearest := WALL_FREE
	for height: float in [38.0, 20.0, 0.0, -20.0]:
		query.from = body.global_position - Vector2(0, height)
		query.to = query.from + Vector2(side * 80.0, 0)
		var hit := space.intersect_ray(query)
		# Az emelkedő talaj sem fal.
		if hit.is_empty() or hit.normal.y < -0.6 or _is_one_way(hit):
			continue
		nearest = minf(nearest, absf(hit.position.x - query.from.x))
	return nearest


func _is_one_way(hit: Dictionary) -> bool:
	var solid := hit.collider as CollisionObject2D
	if solid == null:
		return false
	return solid.is_shape_owner_one_way_collision_enabled(solid.shape_find_owner(hit.shape))


# Van-e a közelben bármi, amihez igazodnia kell.
func is_tight() -> bool:
	if walls.x > -60.0 or walls.y < 60.0:
		return true
	for height in roof:
		if height < FREE:
			return true
	return false


# Ennyivel kell lejjebb húznia a fejét, hogy elférjen.
func duck() -> float:
	if _passing:
		return 0.0
	var lowest := _coming if _coming > THROUGH else FREE
	for i in range(3, COLUMNS - 3):
		lowest = minf(lowest, roof[i])
	return clampf(HAIR_TOP - lowest - SOFT, 0.0, MAX_TUCK if _in_air else MAX_DUCK)


# Mennyire ér hozzá a haja: 0 = sehogy, 1 = teljesen lesimul.
func rubbing() -> float:
	var lowest := FREE
	for height in roof:
		lowest = minf(lowest, height)
	return clampf((HAIR_TOP + 1.0 - lowest) / SOFT, 0.0, 1.0)


# Szabad hely előre (side = 1 jobbra, -1 balra).
func ahead(side: float) -> float:
	return walls.y if side > 0.0 else -walls.x
