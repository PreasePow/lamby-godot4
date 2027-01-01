extends SceneTree
# Közös alap a próbáknak: betölti a világot, lépteti, gombokat nyom, és kiírja, mi jó és mi hibás.
var world: RoomWorld
var player: PlayerController
var rig: PlayerRig3D
var hud: PlayerHUD
var bad := 0
var good := 0


func _init() -> void:
	_go()


func _go() -> void:
	seed(7)
	# Kép nélkül az ablak négyzet alakú; így is 16:9-es részt lásson.
	root.content_scale_aspect = Window.CONTENT_SCALE_ASPECT_KEEP
	CaveRoom.calm = not lurkers()
	change_scene_to_file("res://scenes/world.tscn")
	await process_frame
	await process_frame
	world = current_scene
	player = world.player
	hud = world.hud
	rig = player.get_node("Rig")
	if waits():
		await loaded()
	await run()
	print("ÖSSZESEN: %d jó, %d HIBÁS" % [good, bad])
	quit(1 if bad > 0 else 0)


# Kellenek-e a barlang rejtőző lényei: a többi próbát csak zavarnák.
func lurkers() -> bool:
	return false


# Megvárja-e a betöltést, mielőtt a run() elindul.
func waits() -> bool:
	return true


func run() -> void:
	pass


func loaded() -> void:
	while world.loading:
		await process_frame
	await steps(20)


func steps(count: int) -> void:
	for i in count:
		await physics_frame


func check(what: String, fine: bool, detail: Variant = "") -> void:
	if fine:
		good += 1
	else:
		bad += 1
	print("%s  %s%s" % ["jó   " if fine else "HIBA ", what, "" if str(detail) == "" else "   (%s)" % str(detail)])


# Egy pálya adott pontjára teszi a játékost, a talajra (vagy a megadott magasságba), elengedett gombokkal.
func put(room: String, x: float, feet := NAN) -> void:
	free_keys()
	if world.stage.inside != null:
		# A boltból rendesen, az ajtón át jön ki.
		await until(func() -> bool: return world._stage != RoomWorld.Stage.ENTERING)
		if world._stage == RoomWorld.Stage.INSIDE:
			world._on_left()
		await until(func() -> bool: return world._stage == RoomWorld.Stage.PLAY)
	elif world._stage != RoomWorld.Stage.PLAY:
		await until(func() -> bool: return world._stage in [RoomWorld.Stage.PLAY, RoomWorld.Stage.INSIDE])
		if world._stage == RoomWorld.Stage.INSIDE:
			await put(room, x, feet)
			return
	if world._built.find_key(world.room) != room:
		world.enter(room)
		await steps(2)
	player.lead(0.0)
	player._dash_left = 0.0
	# Ne az előző próba platformján essen át.
	if player._dropping != null:
		player.remove_collision_exception_with(player._dropping)
		player._dropping = null
	player.velocity = Vector2.ZERO
	player.global_position = Vector2(x, (feet if not is_nan(feet) else floor_at(x)) - 33.0)
	player.reset_physics_interpolation()
	world.camera.snap(1.0)
	world._stage = RoomWorld.Stage.PLAY
	await steps(12)


# A járható vonal magassága (képpont, lefelé).
func floor_at(x: float) -> float:
	var query := PhysicsRayQueryParameters2D.create(Vector2(x, world.room.bounds.position.y + 5.0), Vector2(x, 2000.0), 1, [player.get_rid()])
	var away: Array[RID] = [player.get_rid()]
	for i in 12:
		query.exclude = away
		var hit := player.get_world_2d().direct_space_state.intersect_ray(query)
		if hit.is_empty():
			return 0.0
		var solid := hit.collider as CollisionObject2D
		if solid.is_shape_owner_one_way_collision_enabled(solid.shape_find_owner(hit.shape)):
			away.append(hit.rid)
			continue
		return hit.position.y
	return 0.0


func key(code: Key, down: bool) -> void:
	var event := InputEventKey.new()
	event.physical_keycode = code
	event.keycode = code
	event.pressed = down
	Input.parse_input_event(event)
	Input.flush_buffered_events()


func tap(code: Key, held := 2) -> void:
	key(code, true)
	await steps(held)
	key(code, false)


func mouse(down: bool, at := Vector2(700, 200)) -> void:
	var event := InputEventMouseButton.new()
	event.button_index = MOUSE_BUTTON_LEFT
	event.pressed = down
	event.position = root.get_final_transform() * at
	event.global_position = event.position
	Input.parse_input_event(event)
	Input.flush_buffered_events()


func touch(finger: int, at: Vector2, down: bool) -> void:
	var event := InputEventScreenTouch.new()
	event.index = finger
	event.position = root.get_final_transform() * at
	event.pressed = down
	Input.parse_input_event(event)
	Input.flush_buffered_events()


func drag(finger: int, at: Vector2) -> void:
	var event := InputEventScreenDrag.new()
	event.index = finger
	event.position = root.get_final_transform() * at
	Input.parse_input_event(event)
	Input.flush_buffered_events()


func point(at: Vector2) -> void:
	var event := InputEventMouseMotion.new()
	event.position = root.get_final_transform() * at
	event.global_position = event.position
	Input.parse_input_event(event)
	Input.flush_buffered_events()


func free_keys() -> void:
	for code: Key in [KEY_A, KEY_D, KEY_S, KEY_W, KEY_LEFT, KEY_RIGHT, KEY_DOWN, KEY_UP, KEY_SPACE, KEY_SHIFT, KEY_Q, KEY_E, KEY_ESCAPE]:
		key(code, false)
	mouse(false)


# Vár, amíg a feltétel igaz lesz, legfeljebb ennyi lépést; visszaadja, sikerült-e.
func until(done: Callable, most := 600) -> bool:
	for i in most:
		if done.call():
			return true
		await physics_frame
	return done.call()


func stage_name() -> String:
	return RoomWorld.Stage.keys()[world._stage]


func room_name() -> String:
	return str(world._built.find_key(world.room))
