extends "res://tools/probak/proba.gd"
# Hátizsák és visszaszámláló: mit mutat, mi nyitja és csukja, és hogyan változik az idő, ha harcba lép vagy kilép.


func shown() -> String:
	return hud._countdown._clock if hud._countdown.visible else ""


func run() -> void:
	# A visszaszámláló.
	world.heal_bag.charges = HealBag.MAX_CHARGES
	world.health.current = world.health.MAXIMUM
	world.shield.current = PlayerShield.MAXIMUM
	await steps(5)
	check("ha minden tele, nincs számláló", shown() == "", shown())
	world.heal_bag.charges = 1
	world.heal_bag._ready_share = 0.0
	await steps(3)
	check("nyugalomban 40-ről indul", shown() == "40", shown())
	check("csepp jelzi, hogy a flaska tölt", hud._countdown._drop)
	await steps(600)
	var calm := int(shown())
	check("másodpercenként egyet fogy", absi(calm - 30) <= 1, calm)
	rig.attack(Vector2.RIGHT)
	await steps(3)
	check("harcba lépve duplájára nő", absi(int(shown()) - calm * 2) <= 2, [calm, shown()])
	await until(func() -> bool: return not rig.is_fighting(), 400)
	await steps(3)
	check("kilépve feleződik", absi(int(shown()) - calm) <= 3, [calm, shown()])
	world.heal_bag._ready_share = 0.0
	rig.attack(Vector2.RIGHT)
	await steps(3)
	check("harcban 80-ról indul", shown() == "80", shown())
	world.heal_bag.charges = HealBag.MAX_CHARGES
	world.shield.current = 0.0
	await until(func() -> bool: return not rig.is_fighting(), 400)
	await steps(3)
	check("tele flaskánál a pajzsot számolja", not hud._countdown._drop and int(shown()) > 30 and int(shown()) <= 40, shown())

	# A hátizsák.
	check("csukva indul", not hud.bag.visible)
	hud._bag_button.pressed.emit()
	await process_frame
	check("az ikon kinyitja, és áll a játék", hud.bag.visible and paused)
	check("üresen megmondja, hogy üres", hud.bag._words.visible and hud.bag._cells[0]._count == 0)
	key(KEY_ESCAPE, true)
	key(KEY_ESCAPE, false)
	await process_frame
	check("az Esc becsukja, a Beállítás nem nyílik ki", not hud.bag.visible and not hud.settings().visible and not paused)
	world.mushrooms = 4
	await steps(3)
	key(KEY_B, true)
	key(KEY_B, false)
	await process_frame
	check("a B is nyitja, és benne van a négy gomba", hud.bag.visible and hud.bag._cells[0]._what == "gomba" and hud.bag._cells[0]._count == 4)
	root.propagate_notification(Node.NOTIFICATION_WM_GO_BACK_REQUEST)
	await process_frame
	check("a vissza gomb csak a táskát csukja be", not hud.bag.visible and not hud.settings().visible and not paused)
	hud.settings().open()
	hud.toggle_bag()
	check("a Beállítás fölé nem nyílik", not hud.bag.visible and paused)
	hud.settings().close()
	hud._bag_button.pressed.emit()
	(hud.bag.find_child("Close", true, false) as Button).pressed.emit()
	check("a bezáró gomb is csukja", not hud.bag.visible and not paused)
	# A hüvely a táska mellett lóg, nem mögötte.
	player.set_move_right(true)
	await steps(40)
	player.set_move_right(false)
	await steps(60)
	var away: float = absf(rig._scabbard.position.x)
	check("a hüvely a táska oldalán lóg", away > 11.0 and absf(rig._scabbard.position.z - LambyBag.SEAT.z) < 14.0, rig._scabbard.position)
	# Kontrolleren a View gomb nyitja, a B csukja.
	for code: int in [JOY_BUTTON_BACK, JOY_BUTTON_B]:
		for down: bool in [true, false]:
			var event := InputEventJoypadButton.new()
			event.button_index = code as JoyButton
			event.pressed = down
			Input.parse_input_event(event)
		Input.flush_buffered_events()
		await process_frame
		check("kontroller: %s" % ("a View kinyitja" if code == JOY_BUTTON_BACK else "a B becsukja"), hud.bag.visible == (code == JOY_BUTTON_BACK))
	hud.settings().close()
