extends "res://tools/probak/proba.gd"
# Átjárók minden irányba: futva, Dashelve, ugorva, guggolva, visszafordulva, menüvel közben; és a beragadó gombok.
const WAYS := [["town", 1.0, "forest_edge"], ["forest_edge", -1.0, "town"], ["forest_shore", 1.0, "lake"], ["lake", -1.0, "forest_shore"]]


func code(side: float) -> Key:
	return KEY_D if side > 0.0 else KEY_A


func near(room: String, side: float, off := 300.0) -> void:
	var area: Rect2 = world._built[room].bounds
	await put(room, area.end.x - off if side > 0.0 else area.position.x + off)


# Igaz, ha az új pályán, a talajon, a széltől beljebb, irányítható állapotban van.
func arrived(to: String, side: float) -> bool:
	var fine := await until(func() -> bool: return room_name() == to and world._stage == RoomWorld.Stage.PLAY, 500)
	await steps(5)
	var x := player.global_position.x
	return fine and not player.is_led() and world.room.bounds.grow(0.0).has_point(Vector2(x, 0)) and player.is_on_floor()


func run() -> void:
	for way: Array in WAYS:
		var side: float = way[1]
		var name_ := "%s -> %s" % [way[0], way[2]]
		for how: String in ["futva", "Dashelve", "ugorva", "guggolva", "elengedve", "ellenkezőt nyomva"]:
			await near(way[0], side)
			await steps(40)
			key(code(side), true)
			if how == "Dashelve":
				await steps(30)
				key(KEY_SHIFT, true)
				key(KEY_SHIFT, false)
			elif how == "ugorva":
				await until(func() -> bool: return world._outside(side) > -150.0, 200)
				await tap(KEY_SPACE)
			elif how == "guggolva":
				key(KEY_S, true)
			await until(func() -> bool: return world._stage == RoomWorld.Stage.LEAVING, 400)
			if how == "elengedve":
				key(code(side), false)
			elif how == "ellenkezőt nyomva":
				key(code(side), false)
				key(code(-side), true)
			var fine := await arrived(way[2], side)
			# Ellenkezőt nyomva rögtön vissza is mehet; akkor is rendben kell lennie.
			check("%s %s" % [name_, how], fine or how == "ellenkezőt nyomva" and await until(func() -> bool: return world._stage == RoomWorld.Stage.PLAY and room_name() in [way[0], way[2]], 600), "%s %s %s" % [room_name(), stage_name(), player.global_position])
			free_keys()
			await steps(30)
			check("%s %s: utána megáll" % [name_, how], absf(player.velocity.x) < 1.0 and not player._left and not player._right and not player._down and not player.is_crouching(), player.velocity)
		# Végig nyomva tartva megy tovább az új pályán is, és elengedve megáll.
		await near(way[0], side)
		key(code(side), true)
		var over := await arrived(way[2], side)
		var from := player.global_position.x
		await steps(30)
		check("%s: nyomva tartva fut tovább" % name_, over and (player.global_position.x - from) * side > 80.0)
		key(code(side), false)
		await steps(20)
		check("%s: elengedve megáll" % name_, absf(player.velocity.x) < 1.0)
		# Menü minden szakaszban, közben elengedett gombbal.
		for stop: int in [RoomWorld.Stage.LEAVING, RoomWorld.Stage.CLOSING, RoomWorld.Stage.ENTERING]:
			for late in 6:
				await near(way[0], side, 180.0)
				key(code(side), true)
				await until(func() -> bool: return world._stage == stop, 400)
				await steps(late if late < 5 else 20)
				await tap(KEY_ESCAPE)
				await steps(30)
				var stands := paused and hud.settings().visible
				key(code(side), false)
				await steps(5)
				await tap(KEY_ESCAPE)
				var goes := await arrived(way[2], side)
				await steps(30)
				if not (stands and goes and absf(player.velocity.x) < 1.0):
					check("%s, menü közben (%s, %d. lépés)" % [name_, RoomWorld.Stage.keys()[stop], late], false, "%s %s %s %s" % [stands, room_name(), stage_name(), player.global_position])
				else:
					good += 1
	# Ajtó és menü ugyanígy: a boltba belépés közben megállítva is a talajon áll.
	for late in 45:
		await put("town", world._built.town.doors[0].x)
		await tap(KEY_E, 1)
		await steps(late)
		hud.settings().open()
		await steps(8)
		hud.settings().close()
		var inside := await until(func() -> bool: return world._stage == RoomWorld.Stage.INSIDE, 200)
		await steps(20)
		if inside and player.is_on_floor() and world._built.shop.spot.y < 290.0:
			good += 1
		else:
			check("menü a belépés %d. lépésében" % late, false, "%s talajon: %s %s" % [stage_name(), player.is_on_floor(), player.global_position])
		world._built.shop._path = PackedVector2Array()
		world._built.shop.spot = Vector2(-57, 200)
		key(KEY_S, true)
		await until(func() -> bool: return world._stage == RoomWorld.Stage.CLOSING, 200)
		key(KEY_S, false)
		await steps(late)
		hud.settings().open()
		await steps(8)
		hud.settings().close()
		var outside := await until(func() -> bool: return world._stage == RoomWorld.Stage.PLAY, 200)
		await steps(30)
		if outside and player.is_on_floor() and room_name() == "town":
			good += 1
		else:
			check("menü a kilépés %d. lépésében" % late, false, "%s %s" % [stage_name(), player.global_position])
	# Beragadó gombok: menüben, háttérben elengedve.
	for held: Key in [KEY_A, KEY_D, KEY_S]:
		await put("town", 1500.0)
		key(held, true)
		await steps(10)
		await tap(KEY_ESCAPE)
		await steps(5)
		key(held, false)
		await steps(5)
		await tap(KEY_ESCAPE)
		await steps(20)
		check("menüben elengedett gomb nem ragad be", not player._left and not player._right and not player._down and absf(player.velocity.x) < 1.0)
		key(held, true)
		await steps(5)
		root.propagate_notification(Node.NOTIFICATION_APPLICATION_FOCUS_OUT)
		await steps(20)
		check("háttérbe kerülve elengedi", not player._left and not player._right and not player._down)
		key(held, false)
		root.propagate_notification(Node.NOTIFICATION_APPLICATION_FOCUS_IN)
		key(held, true)
		await steps(5)
		check("utána újra működik", player._left or player._right or player._down)
		key(held, false)
		await steps(20)
	# A mozgató kar érintéssel: menü, pályaváltás, háttér.
	touch(5, Vector2(600, 100), true)
	touch(5, Vector2(600, 100), false)
	await steps(3)
	var stick: Control = hud.get_node("%MoveStick")
	var middle := stick.get_global_transform_with_canvas() * (stick.size * 0.5)
	touch(1, middle + Vector2(60, 0), true)
	await steps(10)
	check("a kar jobbra futtat", player._right)
	drag(1, middle + Vector2(5, 80))
	await steps(10)
	check("a kar lehúzva guggol", player._down and not player._right and player.is_crouching())
	drag(1, middle + Vector2(-80, 30))
	await steps(10)
	check("a kar balra", player._left and not player._down and not player.is_crouching())
	hud.settings().open()
	await steps(3)
	touch(1, middle, false)
	hud.settings().close()
	await steps(20)
	check("a kar a menüben elengedve nem ragad be", not player._left and absf(player.velocity.x) < 1.0)
	await near("town", 1.0)
	touch(1, middle + Vector2(60, 0), true)
	var crossed := await arrived("forest_edge", 1.0)
	touch(1, middle, false)
	await steps(20)
	check("pályaváltás karral, utána elengedve megáll", crossed and absf(player.velocity.x) < 1.0)
	# Dupla lökés a karral.
	await put("town", 1500.0)
	await steps(40)
	touch(1, middle + Vector2(-60, 0), true)
	await steps(4)
	touch(1, middle, false)
	await steps(4)
	touch(1, middle + Vector2(-60, 0), true)
	await steps(3)
	check("Dash dupla koppintással a karon", player.is_dashing() and player.velocity.x < 0.0)
	touch(1, middle, false)
	await steps(20)
