class_name MagicBurst
extends Node2D
## Látványos varázslat: töltés, repülés, robbanás. Amíg a támadás gomb nyomva van,
## a gömb a feje fölött várakozik. Az időzítések látványértékek, nem harci balansz.

const CHARGE_TIME := 0.7
const FLY_TIME := 0.8
const BLAST_TIME := 0.7
const SPEED := 480.0
# Ennyi részt fordul a célpont iránya felé: 0 = egyenes, 1 = teljes követés.
const HOMING := 0.18
const HIT_RADIUS := 34.0
const BLAST_RADIUS := 90.0
const BLUE := Color(0.25, 0.65, 1.0)
const VIOLET := Color(0.65, 0.35, 1.0)
const CORE := Color(0.9, 0.98, 1.0)

var caster: CharacterBody2D
var aim := Vector2.RIGHT
# Amíg igaz, feltöltve sem lő.
var held := false

enum State { CHARGE, FLY, BLAST }
var _state := State.CHARGE
var _t := 0.0
var _orb := Vector2.ZERO
var _heading := Vector2.RIGHT


func _ready() -> void:
	top_level = true
	z_index = 5
	var glow := CanvasItemMaterial.new()
	glow.blend_mode = CanvasItemMaterial.BLEND_MODE_ADD
	material = glow
	global_position = caster.global_position


func _physics_process(delta: float) -> void:
	_t += delta
	match _state:
		State.CHARGE:
			global_position = caster.global_position
			var side := signf(aim.x) if absf(aim.x) > 0.15 else signf(_orb.x)
			var over := Vector2(14.0 * side, -52.0)
			# Célzás közben finoman úszik át a másik oldalára.
			_orb = over if _orb == Vector2.ZERO else _orb.lerp(over, 1.0 - exp(-14.0 * delta))
			if _t >= CHARGE_TIME and not held:
				global_position += _orb
				_orb = Vector2.ZERO
				_state = State.FLY
				_t = 0.0
		State.FLY:
			# A fej fölül a célmagasságra ereszkedik, közben előrerepül.
			_heading = _steer()
			var step := _heading * SPEED * delta
			if _t < 0.2:
				step.y += 50.0 * delta / 0.2
			var query := PhysicsRayQueryParameters2D.create(
				global_position, global_position + step + _heading * 20.0
			)
			query.exclude = [caster.get_rid()]
			var hit := get_world_2d().direct_space_state.intersect_ray(query)
			if not hit.is_empty() or _t >= FLY_TIME or _enemies_within(HIT_RADIUS):
				_state = State.BLAST
				_t = 0.0
				# Víz alatt kiszorítja maga körül a vizet.
				var world := get_tree().get_first_node_in_group("world") as RoomWorld
				var pool: WaterZone = (caster as PlayerController).water if caster is PlayerController else null
				if world != null and pool != null and pool.holds(global_position):
					WaterBlast.burst(world.room, global_position, pool, world.room)
					world.camera.jolt(9.0)
				# A robbanás a körzetben mindenkit egyszer talál el.
				for enemy: RailEnemy in _enemies_within(BLAST_RADIUS):
					enemy.hit()
			else:
				global_position += step
		State.BLAST:
			if _t >= BLAST_TIME:
				queue_free()
	queue_redraw()


# Az előre lévő legközelebbi élő célpont felé húz egy kicsit.
func _steer() -> Vector2:
	var forward := aim
	var best := Vector2.ZERO
	for enemy: RailEnemy in get_tree().get_nodes_in_group("enemies"):
		var to := enemy.global_position - global_position
		if enemy.is_alive() and to.dot(aim) > 0.0:
			if best == Vector2.ZERO or to.length_squared() < best.length_squared():
				best = to
	if best == Vector2.ZERO:
		return forward
	return forward.rotated(forward.angle_to(best) * HOMING)


func _enemies_within(radius: float) -> Array:
	return get_tree().get_nodes_in_group("enemies").filter(
		func(enemy: RailEnemy) -> bool:
			return enemy.is_alive() and global_position.distance_to(enemy.global_position) <= radius
	)


func _draw() -> void:
	match _state:
		State.CHARGE:
			_draw_charge(minf(1.0, _t / CHARGE_TIME))
		State.FLY:
			_draw_flight()
		State.BLAST:
			_draw_blast(_t / BLAST_TIME)


func _draw_charge(p: float) -> void:
	# Forgó varázskör a talpa alatt.
	draw_set_transform(Vector2(0, 31), 0.0, Vector2(1.0, 0.28))
	for ring in 2:
		var radius := (58.0 - ring * 16.0) * minf(1.0, p * 2.5)
		var spin := _t * (3.0 if ring == 0 else -4.0)
		draw_arc(Vector2.ZERO, radius, 0.0, TAU, 48, Color(VIOLET, 0.8), 3.0, true)
		for i in 6:
			var a := spin + TAU * i / 6.0
			var b := spin + TAU * (i + 2) / 6.0
			draw_line(Vector2.from_angle(a) * radius, Vector2.from_angle(b) * radius,
				Color(BLUE, 0.6), 2.0, true)
	draw_set_transform(Vector2.ZERO)

	# A környező szikrák a gömbbe örvénylenek.
	for i in 28:
		var life := fposmod(_t * 1.8 + i * 0.137, 1.0)
		var a := i * 2.4 + life * 3.0
		var at := _orb + Vector2.from_angle(a) * (1.0 - life) * 75.0
		var tail := _orb + Vector2.from_angle(a - 0.25) * (1.0 - life * 0.85) * 75.0
		var color := BLUE if i % 2 == 0 else VIOLET
		draw_line(tail, at, Color(color, life * 0.9), 2.0, true)

	# Feltöltve lüktet, így látszik, hogy kész.
	_draw_orb(_orb, 4.0 + 17.0 * p + (2.0 * sin(_t * 9.0) if p >= 1.0 else 0.0))
	for i in 4:
		var a := _t * 5.0 + TAU * i / 4.0
		_draw_lightning(_orb, _orb + Vector2.from_angle(a) * (20.0 + 30.0 * p), i)


func _draw_flight() -> void:
	# Kilövéskor lökéshullám.
	if _t < 0.25:
		var w := _t / 0.25
		draw_arc(-_heading * SPEED * _t, 15.0 + 60.0 * w,
			0.0, TAU, 48, Color(CORE, 1.0 - w), 5.0 * (1.0 - w) + 1.0, true)
	var length := minf(_t * SPEED, 150.0)
	for i in range(14, 0, -1):
		var f := i / 14.0
		var at := -_heading * length * f + _heading.orthogonal() * sin(_t * 22.0 - i * 0.8) * 10.0 * f
		draw_circle(at, 19.0 * (1.0 - f) + 3.0, Color(VIOLET.lerp(BLUE, 1.0 - f), 0.4 * (1.0 - f)))
		var spark := at + Vector2.from_angle(i * 2.1 + _t * 9.0) * 22.0 * f
		draw_circle(spark, 2.5 * (1.0 - f) + 0.5, Color(CORE, 1.0 - f))
	_draw_orb(Vector2.ZERO, 21.0 + sin(_t * 40.0) * 2.0)
	for i in 3:
		var a := _t * 11.0 + TAU * i / 3.0
		_draw_lightning(Vector2.ZERO, Vector2.from_angle(a) * 40.0, i)


func _draw_blast(p: float) -> void:
	var fade := 1.0 - p
	var out := 1.0 - pow(1.0 - p, 3.0)
	if p < 0.2:
		draw_circle(Vector2.ZERO, 260.0, Color(BLUE, 0.3 * (1.0 - p / 0.2)))
	draw_circle(Vector2.ZERO, 55.0 * out + 20.0, Color(VIOLET, 0.35 * fade))
	draw_circle(Vector2.ZERO, 35.0 * fade, Color(CORE, fade))
	for ring in 3:
		var radius := (130.0 - ring * 30.0) * out
		draw_arc(Vector2.ZERO, radius, 0.0, TAU, 64,
			Color(BLUE if ring != 1 else VIOLET, fade), 8.0 * fade + 1.0, true)
	for i in 36:
		var a := TAU * i / 36.0 + (i % 3) * 0.1
		var reach := 70.0 + (i * 37 % 80)
		var at := Vector2.from_angle(a) * reach * out + Vector2(0, 60.0 * p * p)
		draw_line(at - Vector2.from_angle(a) * 14.0 * fade, at,
			Color(CORE if i % 3 == 0 else BLUE, fade), 2.5, true)
	for i in 8:
		var a := TAU * i / 8.0 + 0.3
		_draw_lightning(Vector2.ZERO, Vector2.from_angle(a) * 120.0 * out, i, fade)


func _draw_orb(at: Vector2, radius: float) -> void:
	draw_circle(at, radius * 2.2, Color(VIOLET, 0.18))
	draw_circle(at, radius * 1.5, Color(BLUE, 0.35))
	draw_circle(at, radius, Color(BLUE, 0.8), true, -1.0, true)
	draw_circle(at, radius * 0.6, CORE, true, -1.0, true)


func _draw_lightning(from: Vector2, to: Vector2, index: int, alpha := 1.0) -> void:
	var points := PackedVector2Array([from])
	var normal := (to - from).orthogonal().normalized()
	for i in range(1, 6):
		# Másodpercenként kb. 24-szer új alakot vesz fel.
		var noise := sin(floor(_t * 24.0) * 12.9 + index * 78.2 + i * 37.7)
		points.append(from.lerp(to, i / 6.0) + normal * noise * 9.0)
	points.append(to)
	draw_polyline(points, Color(BLUE, 0.6 * alpha), 4.0, true)
	draw_polyline(points, Color(CORE, alpha), 1.5, true)
