extends "res://tools/probak/proba.gd"
# Végigfutás minden pályán oda-vissza, tétlenség, több ujj egyszerre, lefordítatlan feliratok, éjszaka és eső.


# Végigfut a pályán, és csak ott ugrik, ahol megakadt. Visszaadja, hol akadt meg ugrással is.
func across(room: String, from: float, to: float) -> void:
	var side := signf(to - from)
	await put(room, from)
	var code := KEY_D if side > 0.0 else KEY_A
	key(code, true)
	var last := player.global_position.x
	var slow := 0
	var jumps := 0
	var hops := 0
	var at := []
	for i in 3000:
		await physics_frame
		var x := player.global_position.x
		if (x - to) * side > 0.0:
			break
		if not player.is_on_floor() and player.velocity.y >= 0.0 and player.velocity.y < 60.0 and slow == 0:
			hops += 1
		slow = slow + 1 if absf(x - last) < 1.0 else 0
		last = x
		if slow == 10:
			jumps += 1
			at.append(roundi(x))
			key(KEY_SPACE, true)
			key(KEY_SPACE, false)
		elif slow > 60:
			break
	key(code, false)
	check("%s végig %s" % [room, "jobbra" if side > 0.0 else "balra"], (player.global_position.x - to) * side > 0.0, "ugrás kellett itt: %s, elszakadt a talajtól: %d lépés, x=%.0f" % [at, hops, player.global_position.x])


func run() -> void:
	for pair: Array in [["town", 130.0, 6500.0], ["forest_edge", 150.0, 3350.0], ["forest_deep", 150.0, 3550.0], ["forest", 150.0, 3550.0], ["forest_shore", 150.0, 3150.0], ["lake", 150.0, 1500.0]]:
		var far: float = minf(pair[2], world._built[pair[0]].bounds.end.x - 140.0)
		await across(pair[0], pair[1], far)
		await across(pair[0], far, pair[1])

	# Lejtőn megállva nem csúszik.
	for spot: Array in [["forest", 130.0], ["forest", 980.0], ["forest", 2150.0], ["forest", 2460.0], ["lake", 420.0], ["lake", 3620.0], ["town", 700.0]]:
		await put(spot[0], spot[1])
		await steps(20)
		var x := player.global_position.x
		await steps(120)
		check("lejtőn áll, %s:%d" % spot, absf(player.global_position.x - x) < 0.5 and player.is_on_floor(), "%.2f" % (player.global_position.x - x))

	# Több ujj: fut, közben ugrik, támad, fegyvert vált.
	await put("town", 1200.0)
	touch(5, Vector2(600, 100), true)
	touch(5, Vector2(600, 100), false)
	await steps(3)
	var spots := {}
	for name_: String in ["MoveStick", "AttackStick", "JumpButton", "WeaponButton", "HealButton"]:
		var control: Control = hud.get_node("%" + name_)
		spots[name_] = control.get_global_transform_with_canvas() * (control.size * 0.5)
	touch(0, spots.MoveStick + Vector2(60, 0), true)
	await steps(10)
	touch(1, spots.JumpButton, true)
	await steps(4)
	check("futás közben a másik ujj ugrat", player.velocity.y < -200.0 and player.velocity.x > 200.0, player.velocity)
	touch(1, spots.JumpButton, false)
	await steps(60)
	var slot := rig._slot
	touch(1, spots.WeaponButton, true)
	await steps(2)
	touch(1, spots.WeaponButton, false)
	await steps(2)
	check("futás közben a másik ujj fegyvert vált", rig._slot != slot)
	touch(1, spots.AttackStick, true)
	await steps(20)
	touch(2, spots.JumpButton, true)
	await steps(4)
	check("futás és támadás közben a harmadik ujj ugrat", player.velocity.y < -200.0 and player.velocity.x > 200.0, player.velocity)
	touch(2, spots.JumpButton, false)
	touch(1, spots.AttackStick, false)
	touch(0, spots.MoveStick, false)
	await steps(90)
	check("minden ujj fent: áll", absf(player.velocity.x) < 1.0 and rig._action == -1 and not rig._holding)

	# Angolul nem maradhat magyar felirat a képen.
	Languages.choose(1)
	await steps(3)
	var left := []
	for control: Control in hud.find_children("*", "Control", true, false):
		if control.auto_translate_mode == Node.AUTO_TRANSLATE_MODE_DISABLED or not (control is Label or control is Button):
			continue
		var words: String = control.text
		if words != "" and control.tr(words) == words and RegEx.create_from_string("[áéíóöőúüűÁÉÍÓÖŐÚÜŰ]").search(words) != null:
			left.append("%s: %s" % [control.name, words])
	check("angolul minden felirat le van fordítva", left.is_empty(), left)
	Languages.choose(0)

	# Tétlenül, két percig, mindenhol, éjjel és esőben is; utána azonnal indul.
	var clock: DayClock = world.get_node("DayClock")
	var weather: Weather = world.get_node("Weather")
	for spot: Array in [["town", 900.0, 21.0, 0.0], ["town", 2200.0, 5.5, 1.0], ["forest", 1500.0, 23.0, 1.0], ["lake", 1690.0, 12.0, 1.0]]:
		await put(spot[0], spot[1])
		clock.hour = spot[2]
		weather.rain = spot[3]
		var broken := false
		for i in 7200:
			await physics_frame
			for one: String in rig._pos:
				broken = broken or not (rig._pos[one] as Vector3).is_finite()
		key(KEY_D, true)
		await steps(20)
		check("két perc tétlenség után, %s:%d" % [spot[0], spot[1]], not broken and player.velocity.x > 180.0, player.velocity.x)
		key(KEY_D, false)
		await steps(20)
