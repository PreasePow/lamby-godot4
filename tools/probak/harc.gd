extends "res://tools/probak/proba.gd"
# Szablya és mágia: koppintás, célzás, töltés futás, ugrás, guggolás, úszás, fegyverváltás, menü, háttér, pályaváltás közben.


func spells() -> Array:
	return rig.get_children().filter(func(node: Node) -> bool: return node is MagicBurst and not node.is_queued_for_deletion())


func calm() -> void:
	mouse(false)
	await until(func() -> bool: return rig._action == -1 and spells().is_empty(), 240)


func weapon(slot: int) -> void:
	while hud._slot_index != slot:
		await tap(KEY_Q)
	check("a gomb és a figura ugyanazt a fegyvert tudja", rig._slot == slot)


func enemy(at: Vector2) -> RailEnemy:
	var one := RailEnemy.new()
	one.rail_length = 0.0
	one.TODO_speed = 0.0
	one.position = at
	world.add_child(one)
	return one


# Hová kell vinni az egeret, hogy a játékostól ebbe az irányba nézzen.
func aim_mouse(way: Vector2) -> Vector2:
	var at := root.get_canvas_transform() * (player.global_position + way * 150.0)
	point(at)
	return at


func run() -> void:
	# Szablya: koppintás jobbra és balra, talál; hátrafelé nem.
	for side: float in [1.0, -1.0]:
		await put("town", 1500.0)
		await weapon(PlayerRig3D.SABRE)
		var front := enemy(player.global_position + Vector2(50.0 * side, 0))
		var behind := enemy(player.global_position - Vector2(75.0 * side, 0))
		await steps(2)
		mouse(true, aim_mouse(Vector2(side, 0)))
		await steps(2)
		mouse(false, aim_mouse(Vector2(side, 0)))
		await steps(2)
		check("a szablya vág", rig._action == PlayerRig3D.SABRE and rig._facing == side)
		await calm()
		check("szablya: az előtte lévőt egyszer találja el, a mögötte lévőt nem", front._hits == 1 and behind._hits == 0, "%d, %d" % [front._hits, behind._hits])
		front.free()
		behind.free()
	# Mágia: koppintás és nyomva tartott töltés, futva, ugorva, guggolva.
	for side: float in [1.0, -1.0]:
		await put("town", 1500.0)
		await weapon(PlayerRig3D.MAGIC)
		hud.attack_held_changed.emit(true)
		hud.attack_requested.emit(Vector2(side, 0))
		hud.attack_held_changed.emit(false)
		await steps(3)
		check("mágia koppintásra: elindul és nem ragad töltésben", spells().size() == 1 and not rig._charging())
		await calm()
		check("a varázslat lecseng", spells().is_empty())
		mouse(true, aim_mouse(Vector2(side, -0.3)))
		await steps(80)
		check("nyomva tartva feltöltve vár", rig._charging() and spells().size() == 1)
		key(KEY_D if side < 0.0 else KEY_A, true)
		await steps(20)
		check("töltés közben hátrálva fut", absf(player.velocity.x) > 240.0 and rig._facing == side and rig._charging())
		await tap(KEY_SPACE)
		await steps(10)
		check("töltés közben ugrik", not player.is_on_floor() and rig._charging())
		await until(func() -> bool: return player.is_on_floor(), 90)
		key(KEY_D if side < 0.0 else KEY_A, false)
		key(KEY_S, true)
		await steps(10)
		check("töltés közben guggol", player.is_crouching() and rig._charging())
		key(KEY_S, false)
		var foe := enemy(player.global_position + Vector2(230.0 * side, -60.0))
		mouse(false, aim_mouse(Vector2(side, -0.3)))
		await steps(3)
		check("elengedve lő", not rig._charging() and spells().size() == 1 and spells()[0]._state != MagicBurst.State.CHARGE)
		await calm()
		check("a varázslat eltalálja, amire céloztak", foe._hits == 1, foe._hits)
		foe.free()
		# Fegyverváltás töltés közben: lő vagy eláll, de nem ragad be.
		mouse(true, aim_mouse(Vector2(side, 0)))
		await steps(60)
		await tap(KEY_Q)
		await steps(10)
		mouse(false, aim_mouse(Vector2(side, 0)))
		await calm()
		check("fegyverváltás töltés közben: nem ragad be", rig._action == -1 and not rig._holding and spells().is_empty())
		# Menünyitás és háttérbe kerülés töltés közben: lövés nélkül elmarad.
		await weapon(PlayerRig3D.MAGIC)
		for way: String in ["menü", "háttér"]:
			mouse(true, aim_mouse(Vector2(side, 0)))
			await steps(60)
			if way == "menü":
				await tap(KEY_ESCAPE)
				await steps(5)
				mouse(false)
				check("töltés közben nyitott menüben áll a játék", paused and hud.settings().visible)
				await tap(KEY_ESCAPE)
			else:
				root.propagate_notification(Node.NOTIFICATION_APPLICATION_FOCUS_OUT)
				await steps(5)
				root.propagate_notification(Node.NOTIFICATION_APPLICATION_FOCUS_IN)
			await steps(5)
			check("%s töltés közben: a varázslat elmarad, semmi nem ragad be" % way, not paused and spells().is_empty() and rig._action == -1 and not rig._holding, "%s %d %s" % [paused, rig._action, rig._holding])
			mouse(false)
			await calm()
	# Támadás és töltés a vízben, a felszínen és mélyen.
	for slot: int in [PlayerRig3D.SABRE, PlayerRig3D.MAGIC]:
		for deep: float in [60.0, 400.0]:
			await put("lake", 2530.0, deep)
			await weapon(slot)
			key(KEY_D, true)
			mouse(true, aim_mouse(Vector2(1, 0)))
			await steps(60)
			mouse(false, aim_mouse(Vector2(1, 0)))
			await steps(3)
			check("támadás a vízben", rig._action == slot)
			await calm()
			key(KEY_D, false)
			check("támadás után úszik tovább", rig._action == -1 and player.global_position.y < 1000.0)
	# Pályaváltás töltés közben, elengedve a váltás előtt, közben és utána.
	for wait: int in [5, 40, 75, 200]:
		await put("town", world._built.town.bounds.end.x - 250.0)
		await weapon(PlayerRig3D.MAGIC)
		mouse(true, aim_mouse(Vector2(1, 0)))
		await steps(50)
		key(KEY_D, true)
		await until(func() -> bool: return world._stage == RoomWorld.Stage.LEAVING, 200)
		await steps(wait)
		mouse(false)
		await until(func() -> bool: return world._stage == RoomWorld.Stage.PLAY and room_name() == "forest_edge", 400)
		key(KEY_D, false)
		await steps(120)
		check("pályaváltás töltés közben, elengedve %d lépéssel később" % wait, room_name() == "forest_edge" and rig._action == -1 and not rig._holding and spells().is_empty(), "%s %d" % [room_name(), rig._action])
	# Váltás közben lenyomva és nyomva tartva: utána is működik.
	await put("town", world._built.town.bounds.end.x - 150.0)
	key(KEY_D, true)
	await until(func() -> bool: return world._stage == RoomWorld.Stage.CLOSING, 200)
	mouse(true)
	await until(func() -> bool: return world._stage == RoomWorld.Stage.PLAY and room_name() == "forest_edge", 400)
	key(KEY_D, false)
	await steps(30)
	mouse(false)
	await steps(3)
	check("váltás közben lenyomott támadás utána elengedve lő", spells().size() == 1)
	await calm()
	# Belépés a boltba töltés közben, bent elengedve vagy végig nyomva tartva.
	for inside: bool in [true, false]:
		var door: Dictionary = world._built.town.doors[0]
		await put("town", door.x)
		await weapon(PlayerRig3D.MAGIC)
		mouse(true, aim_mouse(Vector2(1, 0)))
		await steps(50)
		await tap(KEY_E)
		await until(func() -> bool: return world._stage == RoomWorld.Stage.INSIDE, 200)
		await steps(90)
		if inside:
			mouse(false)
			await steps(5)
			check("boltban elengedve nem lő", spells().is_empty() and rig._action == -1, "%d %d" % [spells().size(), rig._action])
		key(KEY_S, true)
		await until(func() -> bool: return world._stage == RoomWorld.Stage.PLAY, 400)
		key(KEY_S, false)
		await steps(60)
		if not inside:
			mouse(false)
			await calm()
		check("bolt után nem ragad töltésben", rig._action == -1 and not rig._holding and spells().is_empty())
	# Végig lenyomott szablya nem ismétel, gyors koppintásokra nem akad el.
	await put("town", 1500.0)
	await weapon(PlayerRig3D.SABRE)
	for i in 30:
		mouse(true)
		await steps(1 + i % 4)
		mouse(false)
		await steps(1 + i % 3)
	await calm()
	check("harminc gyors koppintás után is nyugalomba kerül", rig._action == -1)
	# Ugyanez érintéssel, a célzó karral: koppintás, húzás, menü alatta elengedve.
	touch(5, Vector2(600, 100), true)
	touch(5, Vector2(600, 100), false)
	await steps(3)
	var stick: Control = hud.get_node("%AttackStick")
	check("érintésre megjelenik a célzó kar", stick.is_visible_in_tree())
	await weapon(PlayerRig3D.MAGIC)
	var middle := stick.get_global_transform_with_canvas() * (stick.size * 0.5)
	touch(1, middle, true)
	await steps(20)
	drag(1, middle + Vector2(-70, 0))
	await steps(50)
	check("érintve tölt és balra céloz", rig._charging() and rig._facing == -1.0)
	touch(1, middle + Vector2(-70, 0), false)
	await steps(5)
	check("felengedve balra lő", spells().size() == 1 and not rig._charging() and rig._aim.x < -0.9)
	await calm()
	touch(1, middle, true)
	await steps(50)
	hud.settings().open()
	await steps(5)
	touch(1, middle, false)
	hud.settings().close()
	await steps(10)
	check("érintve töltés közben nyitott menü: elmarad", spells().is_empty() and rig._action == -1 and stick._finger == TouchStick.NO_FINGER)
	hud.settings().open()
	await steps(3)
	touch(1, middle, true)
	hud.settings().close()
	await steps(3)
	touch(1, middle, false)
	await steps(5)
	check("menü alatt megérintett kar nem ragad be", stick._finger == TouchStick.NO_FINGER and not rig._holding)
	await calm()
	# Két ujj ugyanazon a karon.
	touch(1, middle, true)
	touch(2, middle, true)
	await steps(5)
	touch(2, middle, false)
	await steps(5)
	check("a második ujj nem lövi el", rig._charging())
	touch(1, middle, false)
	await calm()
	check("a végén nyugalom", rig._action == -1 and spells().is_empty())
