class_name DiveSense
extends RefCounted
## Ugrásfigyelő: Lamby mozgásából kiszámolja, hogy vízbe fog-e csobbanni, és ha igen, mennyi idő múlva.
## Így még a levegőben föl tudja kapni a maszkját. A pálya alakját a watch() gyűjti össze, a számolás (look) tiszta függvény.

# Ennyi oszlopban nézi előre a talajt, és ekkora közökkel (képpont).
const COLUMNS := 18
const GAP := 24.0
# Ennyi másodpercre lát előre, ekkora lépésekben.
const AHEAD := 1.1
const STEP := 1.0 / 60.0
# A talajt ennyivel lejjebb is követi, mielőtt leesne róla (ugyanannyi, mint a PlayerControlleré).
const SNAP := 14.0

## Ennyi idő múlva ér vizet (másodperc), vagy -1, ha nem oda tart.
var left := -1.0
## Ekkora sebességgel csapódik majd be.
var speed := 0.0


## Minden lépésben: hová tart a player. A want a játékos szándéka: -1 balra, 1 jobbra, 0 sehová.
func watch(player: PlayerController, want: float) -> void:
	left = -1.0
	var water := player.water
	if water == null or player.is_wet() or player.is_swimming():
		return
	var at := player.global_position
	# Ilyen messziről még egy magas ugrással sem ér oda.
	if at.y < water.level - 900.0 or at.y > water.level + 60.0:
		return
	var side := signf(player.velocity.x) if absf(player.velocity.x) > 5.0 else signf(want)
	var near := false
	var wet := PackedByteArray()
	wet.resize(COLUMNS)
	for k in COLUMNS:
		wet[k] = int(water.depth(Vector2(at.x + side * GAP * k, water.level + 3.0)) > 0.0)
		near = near or wet[k] == 1
	if not near:
		return
	var space := player.get_world_2d().direct_space_state
	var ground := PackedFloat32Array()
	ground.resize(COLUMNS)
	for k in COLUMNS:
		var x := at.x + side * GAP * k
		var ray := PhysicsRayQueryParameters2D.create(Vector2(x, at.y), Vector2(x, water.level + 140.0), player.collision_mask, [player.get_rid()])
		var hit := space.intersect_ray(ray)
		ground[k] = hit.position.y if not hit.is_empty() else INF
	var found := look(at, player.velocity, want, side, player.is_on_floor(), player.half_height(), player.TODO_gravity, player.TODO_run_speed, player.TODO_acceleration, water.level, ground, wet)
	left = found.x
	speed = found.y


## Lejátssza előre a mozgást: esik, a talajon fut, a peremről lelép. x = mikor csobban (vagy -1), y = milyen gyorsan.
static func look(at: Vector2, velocity: Vector2, want: float, side: float, grounded: bool, half: float, gravity: float, run: float, push: float, level: float, ground: PackedFloat32Array, wet: PackedByteArray) -> Vector2:
	var go := velocity
	var far := 0.0
	var y := at.y
	var time := 0.0
	while time < AHEAD:
		time += STEP
		go.x = move_toward(go.x, want * run, push * STEP)
		far += go.x * side * STEP
		var k := roundi(far / GAP)
		if k < 0 or k >= ground.size():
			return Vector2(-1, 0)
		var floor_ := ground[k] - half
		if grounded and floor_ - y <= SNAP:
			y = floor_
		else:
			grounded = false
			go.y += gravity * STEP
			y += go.y * STEP
			if go.y >= 0.0 and y >= floor_:
				y = floor_
				go.y = 0.0
				grounded = true
		if wet[k] == 1 and y >= level:
			return Vector2(time, go.length())
	return Vector2(-1, 0)
