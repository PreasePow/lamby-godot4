class_name WaterFx
extends Node2D
## Buborékok a víz alatt, csobbanás és gyűrűk a felszínen, és ezek hangja.

var player: PlayerController
var bubbles := WaterBubbles.new()
var _drops: Array[Dictionary] = []
var _rings: Array[Dictionary] = []
var _timer := 0.0
# Volt-e mit rajzolni az előző lépésben: az üres lapot nem kell újra meg újra kirajzolni.
var _drawn := false
# Hány gombát szedett le: egy pillanatra a feje fölött látszik.
var _count := ""
var _count_age := 9.0
var _was := -INF
var _sound := WaterSound.new()
# Mikor jön a következő karcsapás hangja úszás közben.
var _next_stroke := 0.0


func _ready() -> void:
	add_child(_sound)
	add_child(bubbles)
	add_to_group("water_fx")


func _physics_process(delta: float) -> void:
	_count_age += delta
	bubbles.water = player.water if player != null else null
	if player == null or player.water == null:
		_drops.clear()
		_rings.clear()
		_was = -INF
		_sound.dive(-INF, delta)
		_redraw()
		return
	var here := player.global_position
	var depth := player.water.depth(here)
	var level := player.water.level
	# Átlépte a felszínt: csobbanás, a sebességéhez mérten.
	if depth > -200.0 and _was > -200.0 and signf(depth) != signf(_was):
		var power := clampf(absf(player.velocity.y) / 520.0 + absf(player.velocity.x) / 1900.0, 0.12, 1.0)
		_splash(Vector2(here.x, level), power, depth > 0.0)
		# A felszínen ringatózva nem csobban minden kis hullámnál.
		if absf(player.velocity.y) > 90.0:
			if depth > 0.0:
				_sound.enter(power)
			else:
				_sound.leave(power)
	_was = depth
	# A feje kb. 16 képponttal van a közepe fölött.
	_sound.dive(depth - 16.0, delta)
	_paddle(delta)
	if depth > 30.0:
		_timer -= delta
		if _timer <= 0.0:
			_timer = randf_range(0.25, 1.3)
			bubbles.breathe(here + Vector2(12.0 * signf(player.velocity.x), -18.0))
	elif player.is_swimming() and absf(player.velocity.x) > 60.0:
		_timer -= delta
		if _timer <= 0.0:
			_timer = 0.22
			_rings.append({"at": Vector2(here.x - 20.0 * signf(player.velocity.x), level), "age": 0.3, "wide": 22.0})
	for d in _drops:
		d.speed.y += 900.0 * delta
		d.at += d.speed * delta
	_drops = _drops.filter(func(d: Dictionary) -> bool: return d.at.y < level + 6.0 or d.speed.y < 0.0)
	for r in _rings:
		r.age += delta
	_rings = _rings.filter(func(r: Dictionary) -> bool: return r.age < 1.0)
	_redraw()


func _redraw() -> void:
	var busy := _count_age < 1.9 or not _drops.is_empty() or not _rings.is_empty()
	if busy or _drawn:
		queue_redraw()
	_drawn = busy


## Egy másik szereplő lélegzik a vízben: a szájától buborékok szállnak föl. A size a nagyobb állatoké.
func breathe(at: Vector2, size := 1.0) -> void:
	if player != null and player.water != null and player.water.holds(at):
		bubbles.breathe(at, size)


## A penge a vízben a from-tól a to-ig ér, és push sebességgel suhan: apró buborékok pezsegnek a nyomában.
func blade(from: Vector2, to: Vector2, push: Vector2) -> void:
	if player == null or player.water == null or bubbles.count() > 260:
		return
	for i in 9:
		var at := from.lerp(to, randf_range(0.2, 1.02)) + Vector2(randf_range(-2.5, 2.5), randf_range(-2.5, 2.5))
		if player.water.holds(at):
			bubbles.fizz(at, push * randf_range(0.05, 0.3) + Vector2(randf_range(-22, 22), randf_range(-22, 22)), randf_range(0.5, 1.7), randf_range(0.45, 1.5))


## Egyetlen apró buborék Lamby keze vagy lába nyomában.
func trail(at: Vector2, push: Vector2) -> void:
	if player == null or player.water == null or bubbles.count() > 200 or not player.water.holds(at):
		return
	bubbles.fizz(at + Vector2(randf_range(-3, 3), randf_range(-3, 3)), push + Vector2(randf_range(-14, 14), randf_range(-14, 14)), randf_range(0.5, 1.5), randf_range(0.5, 1.4))


## Lamby húzni kezd a karjával: halk karcsapás.
func pull() -> void:
	if _next_stroke < 0.55:
		_next_stroke = 0.7
		_sound.stroke(0.35)


func count_up(got: int, all: int) -> void:
	_count = "+%d %s  (%d)" % [got, tr("gomba"), all]
	_count_age = 0.0


# Úszás közben a tempó hangja; karcsapáskor hangosabb.
func _paddle(delta: float) -> void:
	_next_stroke -= delta
	if not player.is_swimming():
		_next_stroke = 0.25
		return
	var kicks := player.velocity.y < -200.0
	if kicks and _next_stroke < 0.55:
		_next_stroke = 0.95
		_sound.stroke(1.0)


func _splash(at: Vector2, power: float, enters: bool) -> void:
	for i in int(6 + 18 * power):
		_drops.append({"at": at + Vector2(randf_range(-14, 14), 0), "speed": Vector2(randf_range(-150, 150) + player.velocity.x * 0.12, randf_range(-420, -130)) * lerpf(0.45, 1.0, power), "size": randf_range(1.0, 3.0)})
	# A felszínen ringatózva csak apró gyűrű marad.
	if absf(player.velocity.y) < 70.0 and absf(player.velocity.x) < 140.0:
		_rings.append({"at": at, "age": 0.0, "wide": 60.0 * power + 24.0})
		return
	WaterSplash.burst(self, at, power if enters else power * 0.55, player.velocity.x)
	if enters:
		# A test levegőt ránt magával: sűrű buborékfelhő követi lefelé, aztán fölszáll.
		for i in int(10 + 30 * power):
			bubbles.fizz(at + Vector2(randf_range(-15, 15), randf_range(3, 16)), player.velocity * randf_range(0.25, 0.95) + Vector2(randf_range(-70, 70), randf_range(-20, 60)), randf_range(0.7, 2.7), randf_range(0.5, 1.7))


func _draw() -> void:
	if _count_age < 1.9 and player != null:
		var font := ThemeDB.fallback_font
		var wide := font.get_string_size(_count, HORIZONTAL_ALIGNMENT_LEFT, -1, 17).x
		var at := player.global_position + Vector2(-wide * 0.5, -56.0 - 26.0 * (1.0 - exp(-_count_age * 3.0)))
		var fade := 1.0 - smoothstep(1.3, 1.9, _count_age)
		draw_string_outline(font, at, _count, HORIZONTAL_ALIGNMENT_LEFT, -1, 17, 6, Color(0.03, 0.05, 0.08, 0.85 * fade))
		draw_string(font, at, _count, HORIZONTAL_ALIGNMENT_LEFT, -1, 17, Color(0.8, 1.0, 0.92, fade))
	for d in _drops:
		draw_circle(d.at, d.size, Color(0.9, 0.97, 1.0, 0.85), true, -1.0, true)
	for r in _rings:
		var wide: float = r.wide * (0.4 + 0.9 * r.age)
		draw_set_transform(r.at, 0.0, Vector2(1.0, 0.16))
		draw_arc(Vector2.ZERO, wide, 0.0, TAU, 32, Color(0.94, 0.99, 1.0, 0.7 * (1.0 - r.age)), 2.6 * (1.0 - r.age) + 0.4, true)
		draw_set_transform(Vector2.ZERO)
