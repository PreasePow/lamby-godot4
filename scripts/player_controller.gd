class_name PlayerController
extends CharacterBody2D
## Futás, ugrás, úszás, guggolás, leugrás a platformról, elrugaszkodás a faltól és duplakoppos Dash. A bemenetet a PlayerHUD jelei adják.
## A TODO_ értékek kipróbálható helyőrzők, nem balanszdöntések.

@export var TODO_run_speed := 260.0
@export var TODO_acceleration := 2200.0
@export var TODO_jump_velocity := -520.0
@export var TODO_gravity := 1400.0
@export var TODO_coyote_time := 0.1
@export var TODO_jump_buffer := 0.12
# Dash: a spec szerint ezek még nyitott értékek.
@export var TODO_double_tap_window := 0.25
@export var TODO_dash_speed := 720.0
@export var TODO_dash_time := 0.16
@export var TODO_dash_cooldown := 0.6
@export var TODO_dash_buffer := 0.15
# Guggolva ekkora részére csökken a test magassága.
@export var TODO_crouch_height := 0.65
@export var TODO_crouch_speed := 80.0
# A faltól elfordulva egy rövid ideig ennyivel gyorsabban indul.
@export var TODO_wall_push_speed := 380.0
@export var TODO_wall_push_time := 0.2
# Úszás minden irányba: oldalra és fölfelé ennyivel halad, lefelé húzva ennyivel merül; az ugrás gomb egy erős karcsapás.
@export var TODO_swim_speed := 250.0
@export var TODO_swim_kick := -350.0
@export var TODO_dive_speed := 300.0
# A part menti sekély vízben a futásának ekkora részével gázol.
@export var TODO_wade := 0.72
# Ennél mélyebben nincs járás és guggolás: a fenéken is úszik, legalább ennyivel fölötte.
@export var TODO_swim_depth := 26.0
@export var TODO_bottom_gap := 18.0
# Úszás közben a testének sugara.
@export var TODO_swim_girth := 20.0

# Ellökte magát a faltól; side = melyik oldalon volt a fal.
signal pushed_off_wall(side: float)

# Eltalálták. Az ütés meglöki; az életerejéből a PlayerHealth vesz el.
signal struck
# Lassan fogy az élete (szorítás, fulladás); az INF mindent elvisz.
signal drained(amount: float)

# A pálya vize; ha nincs, null.
var water: WaterZone
var _swimming := false
## A joystick állása: a vízben ez mondja meg, merre úszik.
var pull := Vector2.ZERO
# Pályaváltáskor magától fut: -1 = balra, 1 = jobbra, 0 = a játékos irányít.
var _led := 0.0
var _left := false
var _right := false
var _down := false
var _crouching := false
# Melyik oldalon ért falhoz: -1 = balra, 1 = jobbra, 0 = nincs fal.
var _wall := 0.0
var _push_left := 0.0
# Az a platform, amelyiken éppen átesik.
var _dropping: PhysicsBody2D
var _drop_from := 0.0
var _coyote_left := 0.0
var _buffer_left := 0.0
var _clock := 0.0
# Irányonként az utolsó lenyomás ideje.
var _last_tap := {-1.0: -INF, 1.0: -INF}
var _dash_direction := 0.0
var _dash_left := 0.0
var _cooldown_left := 0.0
var _dash_buffer_left := 0.0
var _stand_height := 0.0
# A mélyben gömbölyű testtel ütközik: így semelyik sarka nem akad el a ferde járatokban.
var _upright: Shape2D
var _round := CircleShape2D.new()
# Ennyi ideig sodorja az ütés, és ennyi ideig nem lehet újra eltalálni.
var _reeling := 0.0
var _safe := 0.0
## Mennyi élete van épp; a RoomWorld írja, hogy a lények tudják, meddig bírja.
var vitality := 0.0
## Kiterült: nem irányítható, lassan lesüllyed.
var fallen := false
## Rátapadt dolgok lassítják (0..1).
var burden := 0.0
## Ennyit érzett belőle az utolsó lépésben.
var slowed := 0.0
# Ahol egy lény fogva tartja; INF = szabad.
var _held := Vector2.INF
var _grip := 10.0
var _ache := 0.0

@onready var _shape: CollisionShape2D = $Shape


func _ready() -> void:
	add_to_group("player")
	# Saját alak, mert guggoláskor változik.
	_shape.shape = _shape.shape.duplicate()
	_stand_height = _shape.shape.size.y
	_upright = _shape.shape
	_round.radius = TODO_swim_girth
	# Úszva bármilyen szögben végigcsúszik a falon, nem áll meg rajta.
	wall_min_slide_angle = 0.0
	# Lejtőn lefelé futva is a talajon marad, nem pattog.
	floor_snap_length = 14.0


func set_move_left(pressed: bool) -> void:
	if pressed and not _left:
		_register_tap(-1.0)
	_left = pressed


func set_move_right(pressed: bool) -> void:
	if pressed and not _right:
		_register_tap(1.0)
	_right = pressed


# Lehúzva a földön guggol, átjárható platformról pedig leugrik. Oldalra is húzva guggolva megy.
func set_move_down(pressed: bool) -> void:
	_down = pressed


func request_jump() -> void:
	if is_led():
		return
	_buffer_left = TODO_jump_buffer


## Átveszi az irányítást, és ebbe az irányba futtatja (0 = visszaadja a játékosnak).
func lead(side: float) -> void:
	_led = side
	_buffer_left = 0.0
	_dash_buffer_left = 0.0


## Megáll, feláll, és elfelejti a félbemaradt Dasht, ugrást és koppintást (ajtón be- és kilépéskor).
func calm_down() -> void:
	lead(0.0)
	velocity = Vector2.ZERO
	_dash_left = 0.0
	_last_tap = {-1.0: -INF, 1.0: -INF}
	_set_crouch(false)


## Mint a calm_down(), de a lendülete megmarad.
func calm_down_softly() -> void:
	var carried := velocity
	calm_down()
	velocity = carried


## Eltalálja valami, és a push irányába löki. Hamis, ha épp nem sebezhető.
func strike(push: Vector2) -> bool:
	if _safe > 0.0 or fallen or is_led() or not is_physics_processing():
		return false
	_safe = 1.1
	_reeling = 0.24
	_dash_left = 0.0
	velocity = push
	struck.emit()
	return true


## Egy lény megfogja, és itt tartja; a grip a rántás ereje.
func hold(at: Vector2, grip := 10.0) -> void:
	_held = at
	_grip = grip
	_dash_left = 0.0


func release() -> void:
	_held = Vector2.INF


func is_held() -> bool:
	return _held.is_finite()


func can_be_held() -> bool:
	return not is_held() and not fallen and not is_led() and is_physics_processing()


## Fogy az élete, lökés nélkül.
func drain(amount: float) -> void:
	_ache = 1.0
	drained.emit(amount)


## Mennyire látszik rajta az ütés (0..1, villogva halványul).
func soreness() -> float:
	if _safe <= 0.0 and _ache > 0.0:
		return _ache * (0.22 + 0.16 * sin(_clock * 9.0))
	return _safe / 1.1 * (0.65 + 0.35 * sin(_clock * 34.0)) if _safe > 0.0 else 0.0


func is_led() -> bool:
	return _led != 0.0


func is_dashing() -> bool:
	return _dash_left > 0.0


func is_crouching() -> bool:
	return _crouching


func is_swimming() -> bool:
	return _swimming


## A teste közepe a víz alatt van.
func is_wet() -> bool:
	return _depth() > 4.0


## A feje is a víz alatt van.
func is_under() -> bool:
	return _depth() > 24.0


## A teste magasságának fele.
func half_height() -> float:
	return _stand_height * 0.5


## Merre akar menni: -1 balra, 1 jobbra, 0 sehová.
func wish() -> float:
	return _led if is_led() else float(_right) - float(_left)


# Milyen mélyen van a teste közepe; 0 vagy kevesebb, ha a víz fölött.
func _depth() -> float:
	return water.depth(global_position) if water != null else -INF


# Úszás: arra halad, amerre a joystick húzza, föl, le és ferdén is; elengedve egy helyben lebeg.
# A fenékre nem áll rá: kicsivel fölötte úszik tovább. A víz alatti párkányon lefelé húzva átmerül.
func _swim(direction: float, depth: float, delta: float) -> void:
	_set_crouch(false)
	_coyote_left = 0.0
	var want := Vector2(direction, float(_down)) if is_led() or pull.length() < 0.25 else pull
	if _buffer_left > 0.0:
		_buffer_left = 0.0
		_swimming = true
		# A felszín közelében kiugrik a vízből.
		velocity.y = TODO_jump_velocity if depth < 26.0 else TODO_swim_kick
	else:
		_buffer_left = maxf(0.0, _buffer_left - delta)
	_swimming = true
	want = want.limit_length(1.0)
	var rise := want.y * (TODO_dive_speed if want.y > 0.0 else TODO_swim_speed)
	if want.y < 0.3 and depth < 34.0 and velocity.y > -60.0 - TODO_swim_speed:
		# A felszínen fennmarad, a feje kint van a vízből.
		rise = (9.0 - depth) * 7.0
	elif absf(want.y) < 0.12:
		# A felszín közelében magától emelkedik, a mélyben lebeg; lejtőnek úszva követi a medret.
		rise = -26.0 if depth < 300.0 else 6.0
		if want.x != 0.0 and is_on_wall() and signf(get_wall_normal().x) == -signf(want.x) and absf(get_wall_normal().x) > 0.3:
			rise = -TODO_swim_speed * 0.8
	slowed = clampf(burden, 0.0, 1.0)
	want *= 1.0 - 0.45 * slowed
	velocity.x = move_toward(velocity.x, want.x * TODO_swim_speed, TODO_acceleration * 0.4 * delta)
	# Ha lefelé húzza, nem tartja el a fenéktől: különben a lejtős járatokban nem lehetne lefelé úszni.
	if rise > -40.0 and depth > TODO_swim_depth:
		var bottom := KinematicCollision2D.new()
		if test_move(global_transform, Vector2(0, TODO_bottom_gap), bottom):
			var platform := _sieve(bottom)
			if want.y > 0.5 and platform != null and _dropping == null:
				_drop_through(platform)
			elif _dropping == null and (want.y < 0.25 or (absf(want.x) < 0.2 and bottom.get_normal().y < -0.9)):
				# (Egyenesen lefelé húzva a lapos fenéken is megáll, nem csúszik el rajta oldalra.)
				rise = -40.0 * (1.0 - bottom.get_travel().y / TODO_bottom_gap)
				velocity.y = minf(velocity.y, 60.0)
	velocity.y = move_toward(velocity.y, rise, (720.0 if velocity.y < rise else 950.0) * delta)


func wall_side() -> float:
	return _wall


# Akkor támaszkodik a falnak, ha nekiment; addig tart, amíg mellette marad.
func _touch_wall(direction: float) -> void:
	if direction != 0.0 and is_on_wall() and signf(get_wall_normal().x) == -direction:
		_wall = direction
	elif _wall != 0.0 and not test_move(global_transform, Vector2(_wall * 3.0, 0)):
		_wall = 0.0


# A faltól elfordulva ellöki magát.
func _push_off_wall(direction: float, delta: float) -> void:
	_push_left = maxf(0.0, _push_left - delta)
	if direction == 0.0:
		_push_left = 0.0
	elif direction == -_wall and not _crouching:
		_push_left = TODO_wall_push_time
		pushed_off_wall.emit(_wall)
		_wall = 0.0


# Az átjárható (egyirányú) platform, amelyiken áll, vagy null.
func _platform_below() -> PhysicsBody2D:
	var touch := KinematicCollision2D.new()
	if not is_on_floor() or not test_move(global_transform, Vector2(0, 4), touch):
		return null
	return _sieve(touch)


# Aminek nekiért, ha az átjárható (egyirányú), különben null.
static func _sieve(touch: KinematicCollision2D) -> PhysicsBody2D:
	var shape := touch.get_collider_shape() as CollisionShape2D
	return touch.get_collider() as PhysicsBody2D if shape != null and shape.one_way_collision else null


func _drop_through(platform: PhysicsBody2D) -> void:
	_dropping = platform
	_drop_from = global_position.y
	add_collision_exception_with(platform)
	_coyote_left = 0.0
	_buffer_left = 0.0
	velocity.y = maxf(velocity.y, 0.0)


# Amint a teste már nem ér a platformhoz, az újra szilárd lesz, akkor is, ha alulról ugrott vissza fölé.
func _finish_drop() -> void:
	if _dropping == null:
		return
	# Az első pár képponton még épp csak érinti, ott nem lehet a mérésre hagyatkozni.
	var fallen := global_position.y - _drop_from
	if fallen >= 0.0 and fallen < 8.0 and not is_on_floor():
		return
	var query := PhysicsShapeQueryParameters2D.new()
	query.shape = _shape.shape
	query.transform = _shape.global_transform
	query.exclude = [get_rid()]
	for hit in get_world_2d().direct_space_state.intersect_shape(query):
		if hit.collider == _dropping:
			return
	remove_collision_exception_with(_dropping)
	_dropping = null


# A talpa a helyén marad, csak a teteje lesz alacsonyabb. Alacsony helyen nem tud felállni.
func _set_crouch(crouch: bool) -> void:
	if crouch == _crouching:
		return
	var low := _stand_height * TODO_crouch_height
	if not crouch and test_move(global_transform, Vector2(0, low - _stand_height)):
		return
	_crouching = crouch
	_upright.size.y = low if crouch else _stand_height
	_shape.position.y = (_stand_height - _upright.size.y) * 0.5


# A mélyben gömbölyű, a parton megint álló alak. Ahol az álló nem fér el, ott előbb kicsit följebb emelkedik.
func _curl(round_: bool) -> void:
	if round_ == (_shape.shape == _round):
		return
	motion_mode = MOTION_MODE_FLOATING if round_ else MOTION_MODE_GROUNDED
	_shape.shape = _round if round_ else _upright
	if round_:
		return
	for up: float in [0.0, 6.0, 12.0, 18.0]:
		if not test_move(global_transform.translated(Vector2(0, -up)), Vector2.ZERO):
			position.y -= up
			return
	_shape.shape = _round
	motion_mode = MOTION_MODE_FLOATING


func _register_tap(direction: float) -> void:
	# Guggolva az irányváltás nem Dash.
	if _down:
		return
	if _clock - float(_last_tap[direction]) <= TODO_double_tap_window:
		_dash_direction = direction
		_dash_buffer_left = TODO_dash_buffer
		# A harmadik koppintás ne számítson újabb duplának.
		_last_tap[direction] = -INF
	else:
		_last_tap[direction] = _clock


func _physics_process(delta: float) -> void:
	_clock += delta
	_finish_drop()
	_safe = maxf(0.0, _safe - delta)
	_ache = maxf(0.0, _ache - delta * 2.5)
	if fallen:
		var sunk := _depth() > 4.0
		velocity.x *= exp(-(1.6 if sunk else 6.0) * delta)
		velocity.y = move_toward(velocity.y, 62.0, 260.0 * delta) if sunk else velocity.y + TODO_gravity * delta
		move_and_slide()
		return
	if is_held():
		_swimming = _depth() > 4.0
		_reeling = 0.0
		_buffer_left = 0.0
		_dash_buffer_left = 0.0
		# Vergődik, de nem jut messzire.
		var tug := pull.limit_length(1.0) * 7.0
		velocity = ((_held + tug - global_position) * _grip).limit_length(2400.0)
		move_and_slide()
		return
	if _reeling > 0.0:
		_reeling -= delta
		velocity *= exp(-3.0 * delta)
		move_and_slide()
		return
	_cooldown_left = maxf(0.0, _cooldown_left - delta)
	# A cooldown vége előtt kért Dash rövid ideig megmarad a pufferben.
	if _dash_buffer_left > 0.0 and _cooldown_left <= 0.0 and not is_led():
		_dash_left = TODO_dash_time
		_cooldown_left = TODO_dash_cooldown
		_dash_buffer_left = 0.0
	else:
		_dash_buffer_left = maxf(0.0, _dash_buffer_left - delta)
	if is_dashing():
		_dash_left -= delta
		_set_crouch(false)
		velocity = Vector2(_dash_direction * TODO_dash_speed, 0.0)
		_buffer_left = maxf(0.0, _buffer_left - delta)
		move_and_slide()
		_touch_wall(_dash_direction)
		if not is_dashing():
			velocity.x = _dash_direction * TODO_run_speed
		return

	var direction := _led if is_led() else float(_right) - float(_left)
	var down := _down and not is_led()
	# A leugrás lépésében még a platformon áll; utána, ha talajt ért, alatta is guggolhat és ugorhat.
	var grounded := is_on_floor()
	var depth := _depth()
	# A mély vízben nincs se járás, se guggolás: a fenéken is úszik.
	var deep := depth > TODO_swim_depth
	if down and direction == 0.0 and grounded and not deep and _dropping == null:
		var platform := _platform_below()
		if platform != null:
			_drop_through(platform)
			grounded = false
	_set_crouch(down and grounded and not deep)

	# Úszás közben a felszínen egy kicsit a vízvonal fölé is emelkedhet.
	if (not is_on_floor() or deep) and depth > (-14.0 if _swimming else 4.0) and velocity.y > TODO_jump_velocity * 0.8:
		_curl(deep)
		_swim(direction, depth, delta)
		move_and_slide()
		_touch_wall(0.0)
		return
	_swimming = false
	_curl(false)

	_push_off_wall(direction, delta)
	var speed := TODO_crouch_speed if _crouching else TODO_run_speed
	if _push_left > 0.0:
		speed = TODO_wall_push_speed
	if depth > 20.0:
		speed *= TODO_wade
	velocity.x = move_toward(velocity.x, direction * speed, TODO_acceleration * delta)

	if grounded:
		_coyote_left = TODO_coyote_time
	else:
		_coyote_left = maxf(0.0, _coyote_left - delta)
		velocity.y += TODO_gravity * delta

	if _buffer_left > 0.0 and _coyote_left > 0.0:
		velocity.y = TODO_jump_velocity
		_buffer_left = 0.0
		_coyote_left = 0.0
	else:
		_buffer_left = maxf(0.0, _buffer_left - delta)

	move_and_slide()
	_touch_wall(direction)
