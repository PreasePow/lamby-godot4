extends "res://tools/probak/proba.gd"
# Beállítások: nyitás betöltés, önbeállítás, mérés, olvasás, ugrás, víz közben; nyelvváltás; táblaolvasás.


func waits() -> bool:
	return false


func back() -> void:
	# Androidon a vissza gomb.
	root.propagate_notification(Node.NOTIFICATION_WM_GO_BACK_REQUEST)


# A térbeli kamera a mostani pályát mutatja-e; ha áll a játék, nem követi.
func picture_follows() -> bool:
	var middle := root.get_canvas_transform().affine_inverse() * (root.get_visible_rect().size * 0.5)
	return absf(world.stage._camera.position.x / LevelStage.UNIT - middle.x) < 3.0


func run() -> void:
	# Betöltés közben nyomkodott Esc, vissza gomb, E, Szóköz, egér.
	var n := 0
	var halted := 0
	while world.loading:
		n += 1
		if n == 5 or n == 60:
			key(KEY_ESCAPE, true)
			key(KEY_ESCAPE, false)
		elif n == 30:
			back()
		elif n % 7 == 0:
			key(KEY_E, true)
			key(KEY_E, false)
			key(KEY_SPACE, true)
			key(KEY_SPACE, false)
		if paused:
			halted += 1
		await process_frame
	check("betöltés közben az Esc nem állítja meg a végignézést", halted == 0, "%d / %d képkocka" % [halted, n])
	check("betöltés után a játék megy", not paused and not hud.settings().visible and world._stage == RoomWorld.Stage.PLAY)
	if hud.settings().visible:
		hud.settings().close()
	await steps(60)
	check("betöltés után a talajon áll", player.is_on_floor(), player.global_position)

	# Önbeállítás: közben Esc, E az ajtónál, olvasás.
	for what: String in ["semmi", "Esc", "vissza gomb", "E az ajtónál", "olvasás közben indítva", "ugrás közben indítva", "a boltból"]:
		await put("town", world._built.town.doors[0].x)
		if what == "olvasás közben indítva":
			await put("forest", world._built.forest.signs[1].x)
			await tap(KEY_E)
			await steps(60)
			check("a tábla ráközelít", world._reading and world.camera.closeness() > 0.9)
		elif what == "ugrás közben indítva":
			await tap(KEY_SPACE)
			await steps(6)
		elif what == "a boltból":
			await tap(KEY_E)
			await until(func() -> bool: return world._stage == RoomWorld.Stage.INSIDE, 200)
			await steps(60)
		var place := player.global_position
		var where := room_name()
		hud.settings().open()
		await steps(3)
		(hud.settings().find_child("Tune", true, false) as Button).pressed.emit()
		var frames := 0
		var lost := 0
		while world.loading:
			frames += 1
			if frames == 12:
				if what == "Esc":
					key(KEY_ESCAPE, true)
					key(KEY_ESCAPE, false)
				elif what == "vissza gomb":
					back()
				elif what == "E az ajtónál":
					key(KEY_E, true)
					key(KEY_E, false)
			if frames > 16 and room_name() == "forest" and not picture_follows():
				lost += 1
			await process_frame
		check("önbeállítás (%s): végig a mért helyet mutatja" % what, lost == 0, "%d / %d képkocka máshol" % [lost, frames])
		check("önbeállítás (%s): utána nem áll a játék" % what, not paused and not hud.settings().visible)
		if hud.settings().visible:
			hud.settings().close()
		await steps(40)
		if what == "a boltból":
			check("a boltból nem indul el", world._stage == RoomWorld.Stage.INSIDE and frames == 0)
			world._built.shop.spot = Vector2(-57, 200)
			key(KEY_S, true)
			await until(func() -> bool: return world._stage == RoomWorld.Stage.PLAY, 300)
			key(KEY_S, false)
			continue
		check("önbeállítás (%s): ugyanott folytatódik" % what, room_name() == where and world._stage == RoomWorld.Stage.PLAY and player.is_on_floor() and absf(player.global_position.x - place.x) < 3.0, "%s %s %s" % [room_name(), stage_name(), player.global_position])
		await until(func() -> bool: return world._stage == RoomWorld.Stage.PLAY or world._stage == RoomWorld.Stage.INSIDE, 300)
		if what == "olvasás közben indítva":
			check("utána a gomb azt írja, ami igaz", (hud._prompt.text == "VISSZA") == (world.camera.closeness() > 0.5), "%s, közelítés %.1f" % [hud._prompt.text, world.camera.closeness()])
			await tap(KEY_E)
			await steps(60)
			check("utána elsőre olvasható a tábla", world.camera.closeness() > 0.9, "%.1f" % world.camera.closeness())
			await tap(KEY_E)
			await steps(60)
		if world._stage == RoomWorld.Stage.INSIDE:
			world._built.shop.spot = Vector2(-57, 200)
			world._built.shop._path = PackedVector2Array()
			key(KEY_S, true)
			await until(func() -> bool: return world._stage == RoomWorld.Stage.PLAY, 300)
			key(KEY_S, false)
			player.set_physics_process(true)
			await steps(10)

	# A mérőgomb: közben Esc, majd bezárás.
	for what: String in ["semmi", "Esc", "Esc kétszer"]:
		await put("town", 1500.0)
		hud.settings().open()
		await steps(3)
		(hud.settings().find_child("Probe", true, false) as Button).pressed.emit()
		await process_frame
		var frames := 0
		var runs := 0
		var shows := false
		while world.has_node("CostProbe") and Engine.max_fps == 0 and frames < 4000:
			frames += 1
			if frames == 20 and what != "semmi" or frames == 60 and what == "Esc kétszer":
				key(KEY_ESCAPE, true)
				key(KEY_ESCAPE, false)
			if not paused:
				runs += 1
			await process_frame
		shows = hud.settings().visible
		check("mérés (%s): közben áll a játék" % what, runs == 0, "%d / %d képkockán ment" % [runs, frames])
		check("mérés (%s): a menü és a megállás összetartozik" % what, paused == shows, "áll: %s, menü: %s" % [paused, shows])
		if hud.settings().visible:
			hud.settings().close()
		for i in 70:
			await process_frame
		mouse(true)
		for i in 5:
			await process_frame
		mouse(false)
		if world.has_node("CostProbe"):
			world.get_node("CostProbe").free()
		await steps(20)

	# Mérés a boltban: utána minden a helyén van.
	await put("town", world._built.town.doors[0].x)
	await tap(KEY_E)
	await until(func() -> bool: return world._stage == RoomWorld.Stage.INSIDE, 200)
	await steps(70)
	hud.settings().open()
	(hud.settings().find_child("Probe", true, false) as Button).pressed.emit()
	await process_frame
	while Engine.max_fps == 0:
		await process_frame
	check("mérés a boltban: utána megy és látszik minden", not paused and hud.visible and world._stage == RoomWorld.Stage.INSIDE)
	world.get_node("CostProbe").free()

	# Táblák: mindegyik elolvasható, és elindulva magától visszanagyít.
	var signs: Array = world._built.forest.signs
	for i in signs.size():
		for side: float in [-60.0, 0.0, 60.0]:
			await put("forest", signs[i].x + side)
			check("%d. tábla: felkínálja" % i, hud._prompt.visible and hud._prompt.text == "OLVASÁS")
			await tap(KEY_E)
			await steps(60)
			var near := world.camera.closeness()
			await tap(KEY_E)
			await steps(60)
			check("%d. tábla: közelít és vissza" % i, near > 0.95 and world.camera.closeness() < 0.05)
		await tap(KEY_E)
		await steps(60)
		Languages.choose(1)
		await steps(5)
		check("%d. tábla: nyelvváltás olvasás közben" % i, signs[i].shown != signs[i].words and world._reading)
		Languages.choose(0)
		await steps(5)
		check("%d. tábla: vissza magyarra" % i, signs[i].shown == signs[i].words)
		key(KEY_D if i % 2 == 0 else KEY_A, true)
		await steps(60)
		check("%d. tábla: elindulva magától elengedi" % i, not world._reading and world.camera.closeness() < 0.4)
		key(KEY_D if i % 2 == 0 else KEY_A, false)
		await steps(40)
		# Gyorsan kétszer, és olvasás közben ugrás, guggolás, menü.
		await put("forest", signs[i].x)
		await tap(KEY_E, 1)
		await tap(KEY_E, 1)
		await steps(60)
		check("%d. tábla: kétszer gyorsan nyomva nem ragad közel" % i, not world._reading and world.camera.closeness() < 0.05)
		await tap(KEY_E)
		await steps(20)
		await tap(KEY_SPACE)
		await steps(90)
		check("%d. tábla: ugrás után visszanagyít" % i, world.camera.closeness() < 0.05 and not world._reading)
	# Nyelvváltás másik pályán: visszatérve már az új nyelven áll a tábla.
	await put("town", 1500.0)
	Languages.choose(1)
	await steps(3)
	await put("forest", signs[0].x)
	check("máshol váltott nyelv a táblán is látszik", signs[0].shown != signs[0].words)
	Languages.choose(0)
	await steps(5)

	# Menü ugrás, Dash és víz közben: onnan folytatja.
	await put("town", 1500.0)
	await tap(KEY_SPACE)
	await steps(8)
	var up := player.global_position
	await tap(KEY_ESCAPE)
	await steps(30)
	check("menü ugrás közben: áll", player.global_position.distance_to(up) < 20.0 and paused)
	await tap(KEY_SPACE)
	await steps(3)
	await tap(KEY_ESCAPE)
	await steps(70)
	check("utána földet ér", player.is_on_floor() and not paused)
	await put("lake", 2530.0, 300.0)
	key(KEY_S, true)
	await steps(20)
	back()
	await steps(20)
	check("menü a víz alatt a vissza gombbal", paused and hud.settings().visible)
	key(KEY_S, false)
	back()
	await steps(20)
	check("vissza gombbal be is zárul", not paused and not hud.settings().visible and not player._down)
	# Gyorsan nyitogatva.
	for i in 25:
		key(KEY_ESCAPE, true)
		key(KEY_ESCAPE, false)
		if i % 3 == 0:
			await process_frame
	await steps(3)
	check("huszonöt gyors Esc után a menü és a megállás összetartozik", paused == hud.settings().visible and paused)
	key(KEY_ESCAPE, true)
	key(KEY_ESCAPE, false)
	await steps(3)
	# Minden gomb a menüben, minden lapon.
	hud.settings().open()
	var pushed := 0
	for button: Button in hud.settings().find_children("*", "Button", true, false):
		if button.name in ["Quit", "Tune", "Probe", "Close"]:
			continue
		button.button_pressed = true
		button.pressed.emit()
		pushed += 1
		await process_frame
	check("a menü minden gombja lefut (%d)" % pushed, pushed > 30)
	Languages.choose(0)
	hud.settings().close()
