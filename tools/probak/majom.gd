extends "res://tools/probak/proba.gd"
# Majompróba: véletlen gombnyomások minden pályán (futtat.sh majom MAG LÉPÉSEK), közben figyeli, hogy nem kerül-e a talaj alá,
# nem lesz-e érvénytelen szám, nem ragad-e be, és elengedett gombok után újra irányítható-e.
const KEYS: Array[Key] = [KEY_A, KEY_D, KEY_A, KEY_D, KEY_S, KEY_W, KEY_SPACE, KEY_SPACE, KEY_SHIFT, KEY_Q, KEY_E, KEY_ESCAPE]
const PLACES := [["town", 200.0], ["town", 1600.0], ["town", -300.0], ["forest_edge", 1900.0], ["forest_deep", 1600.0], ["forest_deep", 2700.0], ["forest_shore", 1000.0], ["forest", 3060.0], ["forest", 250.0], ["forest", 1010.0], ["forest", 2470.0], ["forest", -300.0], ["lake", 300.0], ["lake", 1600.0], ["lake", 2530.0], ["lake", 3500.0]]
var chance := RandomNumberGenerator.new()
var held := {}
var faults := {}
var since := 0


func fault(what: String, detail: Variant) -> void:
	if not faults.has(what):
		print("HIBA  %s   (%s, %s:%s, %s)" % [what, detail, room_name(), player.global_position, stage_name()])
	faults[what] = faults.get(what, 0) + 1


func watch() -> void:
	if not player.global_position.is_finite() or not player.velocity.is_finite():
		fault("érvénytelen hely vagy sebesség", player.velocity)
	if world.room is not ShopRoom and not player.is_physics_processing():
		# Két lépésig, teljesen sötétben, még a régi helyén van az új pályán.
		pass
	elif world.room is not ShopRoom:
		var under := player.global_position.y - floor_at(player.global_position.x)
		if under > 3.0:
			fault("a talaj alatt van", under)
		var area := world.room.bounds
		if player.global_position.x < area.position.x - 500.0 or player.global_position.x > area.end.x + 500.0:
			fault("kiment a pályáról", player.global_position.x)
	else:
		var at: Vector2 = world.stage.inside.spot if world.stage.inside != null else Vector2(-57, 200)
		if not at.is_finite():
			fault("érvénytelen hely a boltban", at)
		for thing in ShopRoom.FULL:
			if thing.grow(ShopRoom.RADIUS - 1.5).has_point(at):
				fault("bútorban áll", at)
	since = 0 if world._stage in [RoomWorld.Stage.PLAY, RoomWorld.Stage.INSIDE] or paused else since + 1
	if since > 600:
		fault("beragadt a pályaváltás", since)
		since = 0
	if paused != hud.settings().visible:
		fault("a menü és a megállás nem tartozik össze", paused)
	for one: String in rig._pos:
		if not (rig._pos[one] as Vector3).is_finite() or (rig._pos[one] as Vector3).length() > 200.0:
			fault("a figura végtagja elszállt", "%s %s" % [one, rig._pos[one]])
	for i in 2:
		if not rig._ear_angle[i].is_finite() or not rig._ear_push[i].is_finite():
			fault("a füle elszállt", rig._ear_angle[i])
	if not rig._sabre.transform.is_finite() or not rig._model.transform.is_finite() or not is_finite(rig._pitch + rig._swim + rig._squash + rig._duck):
		fault("a szablya vagy a test helye érvénytelen", rig._sabre.transform)
	if not world.camera.global_position.is_finite() or not world.camera.zoom.is_finite():
		fault("a kamera elszállt", world.camera.global_position)


func press(code: Key, down: bool) -> void:
	key(code, down)
	if down:
		held[code] = true
	else:
		held.erase(code)


# Mindent elenged, és megnézi, hogy megáll-e, majd tud-e futni, ugrani, támadni.
func still_playable() -> void:
	free_keys()
	held.clear()
	if hud.settings().visible:
		await tap(KEY_ESCAPE)
	await until(func() -> bool: return world._stage in [RoomWorld.Stage.PLAY, RoomWorld.Stage.INSIDE], 700)
	await steps(150)
	if paused:
		fault("elengedett gombokkal áll a játék", "")
	if world._stage == RoomWorld.Stage.INSIDE:
		var shop := world._built.shop as ShopRoom
		for i in 6:
			if shop._talk.is_empty():
				break
			await tap(KEY_E)
			await steps(3)
		if not shop._talk.is_empty():
			fault("nem lehet befejezni a beszélgetést", shop._line)
		var from := shop.spot
		for code: Key in [KEY_W, KEY_S, KEY_A, KEY_D]:
			key(code, true)
			await steps(15)
			key(code, false)
			if from.distance_to(shop.spot) > 15.0 or world._stage != RoomWorld.Stage.INSIDE:
				return
		fault("a boltban nem tud elindulni", shop.spot)
		return
	if world._stage != RoomWorld.Stage.PLAY:
		fault("nem jön vissza az irányítás", stage_name())
		return
	if absf(player.velocity.x) > 6.0 or player._left or player._right or player._down or player.is_crouching() or player.is_led():
		fault("elengedett gombokkal is mozog vagy guggol", "%s %s" % [player.velocity, player.is_crouching()])
	if rig._holding or rig._charging() or rig._action != -1:
		fault("beragadt a támadás", rig._action)
	if rig._slot != hud._slot_index:
		fault("más fegyver van kiírva", rig._slot)
	var from := player.global_position
	await tap(KEY_SPACE)
	var up := 0.0
	for i in 20:
		await physics_frame
		up = maxf(up, from.y - player.global_position.y)
	if up < 15.0:
		fault("nem tud ugrani", "%.1f, úszik: %s, átesik: %s, talajon: %s" % [up, player.is_swimming(), player._dropping != null, player.is_on_floor()])
	await steps(50)
	from = player.global_position
	for code: Key in [KEY_A, KEY_D]:
		key(code, true)
		await steps(15)
		key(code, false)
		if absf(player.global_position.x - from.x) > 15.0:
			break
	if absf(player.global_position.x - from.x) <= 15.0:
		fault("nem tud elindulni", player.velocity)
	await steps(20)


func run() -> void:
	var args := OS.get_cmdline_user_args()
	chance.seed = int(args[0]) if args.size() > 0 else 1
	var most := int(args[1]) if args.size() > 1 else 1500
	var count := 0
	for place: Array in PLACES:
		var room: Rect2 = world._built[place[0]].bounds
		await put(place[0], place[1] if place[1] >= 0.0 else room.end.x + place[1])
		held.clear()
		for i in most:
			count += 1
			if chance.randf() < 0.13:
				var code := KEYS[chance.randi() % KEYS.size()]
				# A menüt ritkábban nyitja.
				if code != KEY_ESCAPE or paused or chance.randf() < 0.15:
					press(code, not held.has(code))
			if chance.randf() < 0.04:
				var at := Vector2(chance.randf_range(60, 1090), chance.randf_range(150, 600))
				point(at)
				if not paused:
					mouse(chance.randf() < 0.5, at)
			if chance.randf() < 0.002:
				root.propagate_notification(Node.NOTIFICATION_APPLICATION_FOCUS_OUT)
				root.propagate_notification(Node.NOTIFICATION_APPLICATION_FOCUS_IN)
			# Nyitva felejtett menü.
			if paused and chance.randf() < 0.05:
				key(KEY_ESCAPE, true)
				key(KEY_ESCAPE, false)
			await physics_frame
			watch()
			if i % 500 == 499:
				await still_playable()
	for what: String in faults:
		check(what, false, "%d-szer" % faults[what])
	check("majompróba, %d. mag, %d véletlen lépés" % [chance.seed, count], faults.is_empty())
