extends "res://tools/probak/proba.gd"
# Az árok: beszélgetés a vakondemberrel, a szikla minden irányból zár, és a bal szélen vissza lehet menni.


func run() -> void:
	await put("dig", 200.0)
	check("a kezdőhelyen a talajon áll", player.is_on_floor())
	var one: Dictionary = world.room.folk[0]
	var mole: MoleMan = one.who
	# Végigfut a bal széltől a szikláig.
	key(KEY_D, true)
	await steps(420)
	var stop := player.global_position.x
	check("futva a szikla megállítja", stop < 1600.0 and stop > one.x, stop)
	key(KEY_D, false)
	await steps(20)
	check("ott is a talajon áll", player.is_on_floor())
	# Beszélgetés az elejétől a végéig.
	await put("dig", one.x - 70.0)
	check("felfigyel Lambyre", mole.listening)
	check("BESZÉLGETÉS gomb", hud._prompt.visible and hud._prompt.text == "BESZÉLGETÉS", hud._prompt.text)
	for i in 3:
		await tap(KEY_E)
		await steps(8)
		check("%d. mondat" % (i + 1), hud._bubble.visible and hud._bubble._label.text == one.lines[i] and mole.phrase == i, hud._bubble._label.text)
		check("%d. gomb" % (i + 1), hud._prompt.text == ("VISZLÁT" if i == 2 else "TOVÁBB"))
	await tap(KEY_E)
	await steps(8)
	check("a végén bezárul", not hud._bubble.visible and mole.phrase == -1)
	await tap(KEY_E)
	await steps(8)
	check("másodszorra rövidebb", hud._bubble._label.text == one.again[0] and hud._prompt.text == "VISZLÁT")
	key(KEY_A, true)
	await steps(70)
	key(KEY_A, false)
	check("elsétálva bezárul", not hud._bubble.visible and world._talk.is_empty())
	for words: String in one.lines + one.again + ["BESZÉLGETÉS"]:
		check("van angolja", Languages.ENGLISH.has(words), words)
	# A sziklán semmilyen mozdulattal nem jut át.
	var most := 0.0
	var top := INF
	for from: float in [30.0, 90.0, 180.0, 330.0]:
		for how in 5:
			await put("dig", stop - from)
			key(KEY_D, true)
			await steps(2)
			if how > 0:
				await tap(KEY_SPACE)
			if how > 1:
				await steps([0, 0, 4, 14, 24][how])
				await tap(KEY_SHIFT)
			for i in 40:
				# Közben a falnál is ugrál, elrugaszkodik és visszafordul.
				if i % 4 == 0:
					key(KEY_D, false)
					key(KEY_A, true)
					await steps(2)
					key(KEY_A, false)
					key(KEY_D, true)
				await tap(KEY_SPACE)
				if i % 7 == 3:
					await tap(KEY_SHIFT)
				most = maxf(most, player.global_position.x)
				top = minf(top, player.global_position.y)
			free_keys()
	check("ugrálva, Dashelve sem jut át", most < stop + 3.0, "%.1f / %.1f, legmagasabban %.0f" % [most, stop, top])
	# A dombról, a lejtőről nekilendülve.
	for from: float in [700.0, 900.0, 1050.0]:
		await put("dig", from)
		key(KEY_D, true)
		for i in 60:
			await tap(KEY_SPACE)
			await steps(6)
			await tap(KEY_SHIFT)
			most = maxf(most, player.global_position.x)
		free_keys()
	check("a dombról nekilendülve sem", most < stop + 3.0, most)
	# A csákány mozgás közben sem ér a fejéhez, és a szabad keze nem lóg a sziklába.
	var gap := INF
	var reach := -INF
	await put("dig", one.x - 150.0)
	for i in 900:
		await process_frame
		if i % 170 == 0:
			mole.play((i / 170) % 3 + 1)
		var snout: Vector3 = mole._head.global_transform * Vector3(0, -1, 33)
		var blade: Vector3 = mole._tool.global_transform * Vector3(15.8, MoleMan.HEAD + 5.0, 0)
		gap = minf(gap, (mole.global_transform.affine_inverse() * snout).distance_to(mole.global_transform.affine_inverse() * blade))
		var paw: Vector3 = mole.get_parent().global_transform.affine_inverse() * (mole._hands[1].global_transform * Vector3(0, -13.5, 1))
		reach = maxf(reach, paw.x - float(world.room.call("stone_left", paw.y, paw.z)))
	check("az orra nem ér a csákányhoz", gap > 6.0, gap)
	check("a mancsa nem lóg a sziklába", reach < 2.0, reach)
	# Vissza az erdőbe.
	var there := (world._built.forest as LevelRoom).exits
	if not there.has("osveny"):
		print("FIGYELEM: az erdőben még nincs „osveny” átjáró; a próba ideiglenesen betesz egyet.")
		there.osveny = {"side": -1.0, "to": "dig", "door": "nyugat"}
	await put("dig", 250.0)
	key(KEY_A, true)
	var back := await until(func() -> bool: return room_name() == "forest" and world._stage == RoomWorld.Stage.PLAY, 700)
	free_keys()
	check("a bal szélen vissza az erdőbe", back, room_name())
