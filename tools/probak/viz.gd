extends "res://tools/probak/proba.gd"
# A tó: beugrás, merülés, úszás, felszín, rönkök, kimászás; és az átjárható platformok (leugrás, visszaugrás).
const LEVEL := 22.0


func depth() -> float:
	return player.global_position.y - LEVEL


func run() -> void:
	# Beugrás mindkét partról, úszás át, kimászás a túlsón.
	for side: float in [1.0, -1.0]:
		var code := KEY_D if side > 0.0 else KEY_A
		await put("lake", 1300.0 if side > 0.0 else 5140.0)
		key(code, true)
		# A sekélyben gázol, aztán magától úszni kezd.
		await until(func() -> bool: return player.is_swimming(), 400)
		await steps(100)
		check("úszás a felszínen", player.is_swimming() and absf(depth() - 9.0) < 14.0 and absf(absf(player.velocity.x) - player.TODO_swim_speed) < 10.0, "mélység %.0f, %.0f" % [depth(), player.velocity.x])
		var out := await until(func() -> bool: return (player.global_position.x - (5100.0 if side > 0.0 else 1500.0)) * side > 0.0, 2600)
		await steps(30)
		check("átúszik és kimászik a túlparton, %.0f" % side, out and not player.is_swimming(), player.global_position)
		key(code, false)
		await steps(30)
	# Vízbe ugorva a csobbanásra már rajta a maszk; a parton nincs.
	await put("lake", 1250.0)
	await steps(150)
	check("a parton nincs rajta maszk", rig._masked == 0.0 and not rig._mask.visible, rig._masked)
	key(KEY_D, true)
	var early := 1.0
	for jumps in 6:
		await tap(KEY_SPACE, 1)
		var wet := await until(func() -> bool: return depth() > 0.0, 70)
		if wet:
			early = rig._masked
			break
	check("a csobbanás előtt fölveszi a maszkot", depth() > 0.0 and early > 0.95, "%.2f" % early)
	check("csobban", world.get_node("WaterFx").get_child_count() > 1)
	# A víz alatti zene: lent szól, a parton elhallgat.
	var sound: WaterSound = world.get_node("WaterFx")._sound
	await put("lake", 3100.0, 300.0)
	await steps(150)
	check("lent szól a zene", sound._music.playing and not sound._music.stream_paused and sound._tune > 0.9, "%.2f" % sound._tune)
	key(KEY_D, false)
	await steps(30)
	await put("lake", 1250.0)
	await steps(120)
	check("a partra érve leveszi", rig._masked == 0.0, rig._masked)
	await steps(120)
	check("a parton elhallgat a víz zenéje", sound._tune == 0.0, "%.2f" % sound._tune)
	# Dash a vízbe, és a víz alatt.
	for side: float in [1.0, -1.0]:
		var code := KEY_D if side > 0.0 else KEY_A
		await put("lake", 1470.0 if side > 0.0 else 5060.0)
		await tap(code, 2)
		await steps(2)
		key(code, true)
		await steps(40)
		check("Dash a vízbe", player.global_position.y < 200.0 and (player.global_position.x - (1470.0 if side > 0.0 else 5060.0)) * side > 100.0, player.global_position)
		key(code, false)
	# Merülés a tó fenekére, állás, járás, ugrás a fenékről, fel a felszínig, végig úszva.
	await put("lake", 3100.0, 100.0)
	key(KEY_S, true)
	await until(func() -> bool: return player.global_position.y > 1300.0 and absf(player.velocity.y) < 20.0, 1200)
	await steps(30)
	check("merülés a tó aljára", player.global_position.y > 1360.0, player.global_position)
	check("a fenéken lefelé húzva se guggol", player.is_swimming() and not player.is_crouching())
	key(KEY_S, false)
	await steps(60)
	check("a fenéken nem áll le, lebeg", player.is_swimming() and not player.is_on_floor() and player.velocity.length() < 25.0, player.velocity)
	var from := player.global_position.x
	key(KEY_D, true)
	var walked := 0
	for i in 60:
		await physics_frame
		walked += int(player.is_on_floor() or not player.is_swimming())
	check("a fenék fölött úszik, nem jár", walked == 0 and player.global_position.x - from > 120.0, "%d lépés, %.0f" % [walked, player.velocity.x])
	key(KEY_D, false)
	for i in 700:
		if i % 14 == 0:
			key(KEY_SPACE, true)
			key(KEY_SPACE, false)
		await physics_frame
		if depth() < 26.0:
			break
	check("karcsapásokkal felér", depth() < 30.0, "%.0f" % depth())
	await until(func() -> bool: return player.velocity.y > 0.0, 60)
	key(KEY_D, true)
	await steps(35)
	key(KEY_D, false)
	await steps(5)
	# Kiugrás a felszínről: elég magas-e a rönkre.
	var jumped := 0.0
	key(KEY_D, true)
	# Az erős karcsapástól kibukkant és visszamerült: megvárja, míg magától feljön.
	await until(func() -> bool: return depth() < 20.0, 200)
	await steps(8)
	key(KEY_SPACE, true)
	key(KEY_SPACE, false)
	for i in 40:
		await physics_frame
		jumped = maxf(jumped, -depth())
	key(KEY_D, false)
	check("kiugrás a felszínről", jumped > 50.0, "%.0f" % jumped)

	# Minden rönk: rááll, leugrik, alulról visszaugrik, és a mellette lévőről újra tud ugrani.
	for i in 14:
		var at := 1690.0 + i * 245.0
		var top := 6.0 if i % 2 == 0 else 2.0
		await put("lake", at, top)
		check("%d. rönk: megáll rajta" % i, player.is_on_floor() and absf(player.global_position.y + 32.0 - top) < 1.0, player.global_position)
		key(KEY_S, true)
		await steps(25)
		key(KEY_S, false)
		check("%d. rönk: átesik rajta a vízbe" % i, player.global_position.y > top, player.global_position)
		await steps(40)
		# Karcsapásokkal a felszín közelébe, onnan egyetlen ugrás.
		for k in 12:
			await tap(KEY_SPACE)
			if player.velocity.y < -400.0:
				break
			await steps(12)
		await steps(110)
		check("%d. rönk: alulról vissza tud ugrani rá" % i, player.is_on_floor() and player.global_position.y < top, player.global_position)
	# Leugrás a rönkről, aztán kiugrás a partra: ott is kell tudni ugrani és guggolni.
	for case: Array in [[1690.0, 6.0, KEY_A, -1.0], [4875.0, 2.0, KEY_D, 1.0]]:
		await put("lake", case[0] + 60.0 * case[3], case[1])
		key(KEY_S, true)
		await steps(22)
		key(KEY_S, false)
		key(case[2], true)
		await tap(KEY_SPACE)
		for i in 150:
			await physics_frame
			if i % 25 == 24 and not player.is_on_floor():
				key(KEY_SPACE, true)
				key(KEY_SPACE, false)
		key(case[2], false)
		await steps(30)
		var where := player.global_position
		await tap(KEY_SPACE)
		await steps(6)
		check("a rönkről a partra jutva is tud ugrani", player.global_position.y < where.y - 20.0, "%s, %s" % [where, "a platform még átjárható" if player._dropping != null else ""])
		await steps(60)
		key(KEY_S, true)
		await steps(10)
		check("a rönkről a partra jutva is tud guggolni", player.is_crouching())
		key(KEY_S, false)
	# A mélyben kiálló sziklákon nem áll meg, és lefelé húzva átmerül rajtuk.
	await put("lake", 2325.0, 700.0)
	await steps(90)
	check("a víz alatti párkány fölött lebeg", player.is_swimming() and player.global_position.y + 32.0 < 700.0 and player.global_position.y + 32.0 > 660.0, player.global_position)
	var y := player.global_position.y
	key(KEY_S, true)
	await steps(60)
	key(KEY_S, false)
	check("párkányról le tud menni", player.global_position.y > y + 40.0, player.global_position)
	# Szabad úszás a mélyben, minden irányba.
	for way: Array in [[[KEY_W], Vector2(0, -1)], [[KEY_S], Vector2(0, 1)], [[KEY_D], Vector2(1, 0)], [[KEY_A], Vector2(-1, 0)], [[KEY_W, KEY_D], Vector2(1, -1)], [[KEY_S, KEY_A], Vector2(-1, 1)]]:
		await put("lake", 3300.0, 700.0)
		await steps(5)
		for code: Key in way[0]:
			key(code, true)
		await steps(70)
		var went := player.velocity
		for code: Key in way[0]:
			key(code, false)
		check("úszik: %s" % way[1], player.is_swimming() and went.normalized().dot((way[1] as Vector2).normalized()) > 0.96 and went.length() > 160.0, went)
	await steps(90)
	check("elengedve lebeg", player.is_swimming() and player.velocity.length() < 25.0, player.velocity)
	# Végig fölfelé húzva felér, és ott marad.
	await put("lake", 3300.0, 1100.0)
	key(KEY_W, true)
	await until(func() -> bool: return depth() < 20.0, 900)
	await steps(120)
	check("fölfelé húzva felér, és a felszínen marad", player.is_swimming() and absf(depth() - 9.0) < 14.0, "%.0f" % depth())
	key(KEY_W, false)
	# A barlang: a hasadékon le, a járaton végig a kamráig, és vissza.
	await put("lake", 3487.0, 1420.0)
	key(KEY_S, true)
	await until(func() -> bool: return player.global_position.y > 1765.0, 400)
	key(KEY_S, false)
	check("a hasadékon leúszik a barlangba", player.global_position.y > 1765.0, player.global_position)
	key(KEY_D, true)
	await until(func() -> bool: return player.global_position.x > 4040.0, 600)
	key(KEY_D, false)
	check("a járaton végig a kamráig", player.global_position.x > 4030.0 and depth() > 1500.0, player.global_position)
	key(KEY_W, true)
	await steps(150)
	check("a mennyezeten nem megy át", player.global_position.y > 1570.0, player.global_position)
	key(KEY_W, false)
	key(KEY_S, true)
	await steps(90)
	key(KEY_S, false)
	key(KEY_A, true)
	await until(func() -> bool: return player.global_position.x < 3500.0, 700)
	key(KEY_A, false)
	key(KEY_W, true)
	await until(func() -> bool: return player.global_position.y < 1380.0, 400)
	key(KEY_W, false)
	check("kiúszik a barlangból", player.global_position.y < 1380.0, player.global_position)
	# A fenékről is el lehet rugaszkodni.
	await put("lake", 3200.0, 1420.0)
	await until(func() -> bool: return player.is_on_floor(), 200)
	var floor_y := player.global_position.y
	key(KEY_W, true)
	await steps(60)
	key(KEY_W, false)
	check("a fenékről fölfelé húzva elindul", player.global_position.y < floor_y - 80.0, player.global_position)

	# Az erdő kidőlt fái: leugrás, azonnali visszaugrás, és elmegy alóla.
	for log_: Array in [[1010.0, 2.0], [2470.0, 194.0], [3500.0, 230.0]]:
		for off: float in [-60.0, 0.0, 60.0]:
			await put("forest", log_[0] + off, log_[1])
			var fine := player.is_on_floor() and absf(player.global_position.y + 32.0 - float(log_[1])) < 1.0
			key(KEY_S, true)
			await steps(3)
			key(KEY_S, false)
			await until(func() -> bool: return player.is_on_floor(), 60)
			await steps(5)
			var under := player.global_position.y + 32.0 > float(log_[1]) + 10.0
			await tap(KEY_SPACE)
			await steps(4)
			var rises := player.velocity.y < -100.0
			await steps(70)
			# Ahol a talaj mélyebben van, mint amekkorát ugrik, ott nem kell visszaérnie.
			if floor_at(player.global_position.x) - float(log_[1]) > 95.0:
				continue
			check("kidőlt fa %d%+d: leugrik, és rögtön vissza tud ugrani rá" % [log_[0], off], fine and under and rises and absf(player.global_position.y + 32.0 - float(log_[1])) < 1.0, "%s %s %s %s" % [fine, under, rises, player.global_position])
		for code: Key in [KEY_A, KEY_D]:
			await put("forest", log_[0], log_[1])
			await tap(KEY_S, 3)
			await steps(20)
			key(code, true)
			await steps(75)
			key(code, false)
			await steps(20)
			var low := player.global_position.y
			await tap(KEY_SPACE)
			await steps(8)
			check("kidőlt fa %d: alóla kimenve tud ugrani" % log_[0], player.global_position.y < low - 20.0)
