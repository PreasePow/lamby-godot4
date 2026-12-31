extends "res://tools/probak/proba.gd"
# A négy erdei szoba: végig a falutól a tóig és vissza egyetlen lenyomva tartott gombbal (ahol elakad, ugrik),
# a kőhíd, a sziklák teteje, és az ösvény föl a dombra és vissza.
const ORDER := ["town", "forest_edge", "forest_deep", "forest", "forest_shore", "lake"]


# Fut a side irányba, amíg a to pályán irányítható nem lesz. Visszaadja, hogy sikerült-e, és hol ugrott.
func travel(side: float, to: String) -> Array:
	var code := KEY_D if side > 0.0 else KEY_A
	var jumps: Array[int] = []
	var slow := 0
	key(code, true)
	for i in 2400:
		await physics_frame
		if room_name() == to and world._stage == RoomWorld.Stage.PLAY:
			return [true, jumps]
		if world._stage != RoomWorld.Stage.PLAY:
			slow = 0
			continue
		if player.global_position.y > floor_at(player.global_position.x) + 3.0:
			return [false, "a talaj alatt: %s" % player.global_position]
		slow = slow + 1 if absf(player.velocity.x) < 30.0 else 0
		if slow == 8:
			jumps.append(roundi(player.global_position.x))
			tap(KEY_SPACE)
		elif slow > 90:
			return [false, "elakadt: %s %s" % [room_name(), player.global_position]]
	return [false, "nem ért oda: %s" % player.global_position]


func run() -> void:
	for side: float in [1.0, -1.0]:
		var order := ORDER.duplicate()
		if side < 0.0:
			order.reverse()
			await put("lake", 500.0)
		else:
			await put("town", world._built.town.bounds.end.x - 400.0)
		for i in range(1, order.size()):
			var went := await travel(side, order[i])
			check("%s -> %s" % [order[i - 1], order[i]], went[0], "ugrás: %s" % str(went[1]))
			if not went[0]:
				free_keys()
				await put(order[i], 300.0)
		free_keys()
		await steps(20)
		check("a végén megáll", absf(player.velocity.x) < 1.0 and player.is_on_floor())

	# A kőhídon nem esik a patakba, és a felszíne egybeér a két parttal.
	await put("forest_deep", 1600.0)
	key(KEY_D, true)
	var lowest := -INF
	while player.global_position.x < 1900.0:
		await physics_frame
		lowest = maxf(lowest, player.global_position.y)
	key(KEY_D, false)
	check("a kőhídon átfut", lowest < 118.0, "%.0f" % lowest)

	# Minden egyirányú platform (szikla, rönk) elérhető valahonnan, és meg lehet rajta állni.
	for room: String in ["forest_edge", "forest_deep", "forest", "forest_shore"]:
		await put(room, 300.0)
		var tops: Array[Vector3] = []
		for body in world.room.get_children():
			if body is StaticBody2D and body.get_child(0).one_way_collision:
				var size: Vector2 = body.get_child(0).shape.size
				tops.append(Vector3(body.position.x, body.position.y - size.y * 0.5, size.x))
		for top in tops:
			await put(room, top.x, top.y)
			var stands := player.is_on_floor() and absf(player.global_position.y + 32.0 - top.y) < 1.5
			var near := maxf(floor_at(top.x - top.z * 0.5 - 40.0) * -1.0, floor_at(top.x + top.z * 0.5 + 40.0) * -1.0)
			for other in tops:
				if other != top and absf(other.x - top.x) < (other.z + top.z) * 0.5 + 90.0 and other.y > top.y:
					near = maxf(near, -other.y)
			check("%s, platform %d" % [room, top.x], stands and -top.y - near < 92.0, "%.0f magas" % (-top.y - near))

	var door: Dictionary = world._built.forest.doors[0]
	await put("forest", door.x + 20.0)
	if not RoomWorld.ROOMS.has("dig"):
		check("cél nélkül nem ajánlja fel az ösvényt", world._door.is_empty() and not hud._prompt.visible)
		return
	check("az ösvénynél felkínálja", hud._prompt.visible and hud._prompt.text == "FÖLMEGYEK", hud._prompt.text)
	for held: Key in [KEY_NONE, KEY_D, KEY_SPACE]:
		await put("forest", door.x - 30.0)
		await tap(KEY_E)
		if held != KEY_NONE:
			key(held, true)
		var lasted := 0
		while room_name() == "forest" and lasted < 400:
			await physics_frame
			lasted += 1
		check("fölfut a dombra", room_name() == "dig" and lasted > 120 and lasted < 215, "%.2f mp" % (lasted / 60.0))
		await until(func() -> bool: return world._stage == RoomWorld.Stage.PLAY)
		free_keys()
		await steps(20)
		check("megérkezik, újra a síkban van", player.is_on_floor() and rig.depth == 0.0 and is_nan(rig.heading) and rig.visible and world._stage == RoomWorld.Stage.PLAY, player.global_position)
		key(KEY_A, true)
		await until(func() -> bool: return room_name() == "forest", 600)
		if held != KEY_NONE:
			key(held, true)
		lasted = 0
		while world._stage != RoomWorld.Stage.PLAY and lasted < 500:
			await physics_frame
			lasted += 1
		free_keys()
		await steps(60)
		check("lefut az ösvényen, és visszakapja az irányítást", player.is_on_floor() and absf(player.global_position.x - door.x) < 260.0 and is_nan(rig.heading) and rig.depth == 0.0 and world.camera.closeness() == 0.0 and world._walk == null and rig.visible, "%.2f mp, %s" % [lasted / 60.0, player.global_position])
		check("utána irányítható", player.is_physics_processing() and not player.is_led())
	# Menü fölfelé futás közben.
	await put("forest", door.x)
	await tap(KEY_E)
	await steps(50)
	await tap(KEY_ESCAPE)
	await steps(30)
	var stopped := paused
	await tap(KEY_ESCAPE)
	check("menü az ösvényen: utána folytatja", stopped and await until(func() -> bool: return room_name() == "dig" and world._stage == RoomWorld.Stage.PLAY))
