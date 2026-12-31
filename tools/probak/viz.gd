extends "res://tools/probak/proba.gd"
# A tó: beugrás, merülés, úszás, felszín, rönkök, kimászás; és az átjárható platformok (leugrás, visszaugrás).
const LEVEL := 22.0


func depth() -> float:
	return player.global_position.y - LEVEL


func run() -> void:
	# Beugrás mindkét partról, úszás át, kimászás a túlsón.
	for side: float in [1.0, -1.0]:
		var code := KEY_D if side > 0.0 else KEY_A
		await put("lake", 1300.0 if side > 0.0 else 3640.0)
		key(code, true)
		# Oldalra tartva a fenéken gázol; a vízben egy ugrás indítja az úszást.
		await until(func() -> bool: return depth() > 60.0, 400)
		await tap(KEY_SPACE)
		await until(func() -> bool: return depth() < 26.0, 60)
		await steps(100)
		check("úszás a felszínen", player.is_swimming() and absf(depth() - 9.0) < 14.0 and absf(absf(player.velocity.x) - 175.0) < 10.0, "mélység %.0f, %.0f" % [depth(), player.velocity.x])
		var out := await until(func() -> bool: return (player.global_position.x - (3600.0 if side > 0.0 else 1500.0)) * side > 0.0, 1500)
		await steps(30)
		check("átúszik és kimászik a túlparton, %.0f" % side, out and not player.is_swimming(), player.global_position)
		key(code, false)
		await steps(30)
	# Dash a vízbe, és a víz alatt.
	for side: float in [1.0, -1.0]:
		var code := KEY_D if side > 0.0 else KEY_A
		await put("lake", 1470.0 if side > 0.0 else 3560.0)
		await tap(code, 2)
		await steps(2)
		key(code, true)
		await steps(40)
		check("Dash a vízbe", player.global_position.y < 200.0 and (player.global_position.x - (1470.0 if side > 0.0 else 3560.0)) * side > 100.0, player.global_position)
		key(code, false)
	# Merülés az akna fenekére, állás, járás, ugrás a fenékről, fel a felszínig, végig úszva.
	await put("lake", 2530.0, 100.0)
	key(KEY_S, true)
	await until(func() -> bool: return player.is_on_floor(), 1200)
	check("merülés az akna aljára", player.is_on_floor() and player.global_position.y > 940.0, player.global_position)
	key(KEY_S, false)
	await steps(20)
	check("a fenéken áll, nem úszik, nem guggol", not player.is_swimming() and not player.is_crouching() and player.is_on_floor())
	var from := player.global_position.x
	key(KEY_D, true)
	await steps(30)
	check("a fenéken jár", player.is_on_floor() and player.global_position.x - from > 50.0, "%.0f" % player.velocity.x)
	key(KEY_D, false)
	for i in 400:
		if i % 14 == 0:
			key(KEY_SPACE, true)
			key(KEY_SPACE, false)
		await physics_frame
		if depth() < 26.0:
			break
	check("karcsapásokkal felér", depth() < 30.0, "%.0f" % depth())
	await until(func() -> bool: return player.velocity.y > 0.0, 60)
	key(KEY_D, true)
	await steps(50)
	key(KEY_D, false)
	await steps(5)
	# Kiugrás a felszínről: elég magas-e a rönkre.
	var jumped := 0.0
	key(KEY_D, true)
	await steps(30)
	key(KEY_SPACE, true)
	key(KEY_SPACE, false)
	for i in 40:
		await physics_frame
		jumped = maxf(jumped, -depth())
	key(KEY_D, false)
	check("kiugrás a felszínről", jumped > 50.0, "%.0f" % jumped)

	# Minden rönk: rááll, leugrik, alulról visszaugrik, és a mellette lévőről újra tud ugrani.
	for i in 8:
		var at := 1690.0 + i * 236.0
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
	for case: Array in [[1690.0, 6.0, KEY_A, -1.0], [3342.0, 2.0, KEY_D, 1.0]]:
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
	# Az akna párkányai: lefelé egyik a másik után.
	await put("lake", 2665.0, 312.0)
	check("párkányon áll a víz alatt", player.is_on_floor(), player.global_position)
	var y := player.global_position.y
	key(KEY_S, true)
	await steps(60)
	key(KEY_S, false)
	check("párkányról le tud menni", player.global_position.y > y + 40.0, player.global_position)
	# A párkányok 78 képpontra vannak egymás alatt: a felső alatt állva is lehet ugrani és guggolni.
	await put("lake", 2665.0, 312.0)
	await tap(KEY_S, 3)
	await until(func() -> bool: return player.is_on_floor(), 200)
	await steps(5)
	key(KEY_S, true)
	key(KEY_D, true)
	await steps(6)
	var ducked := player.is_crouching()
	key(KEY_D, false)
	key(KEY_S, false)
	await put("lake", 2665.0, 312.0)
	await tap(KEY_S, 3)
	await until(func() -> bool: return player.is_on_floor(), 200)
	await steps(5)
	y = player.global_position.y
	await tap(KEY_SPACE)
	await steps(8)
	check("az alsó párkányon is tud guggolni és ugrani", ducked and player.global_position.y < y - 15.0, "%s, %.0f -> %.0f" % [ducked, y, player.global_position.y])

	# Az erdő kidőlt fái: leugrás, azonnali visszaugrás, és elmegy alóla.
	for log_: Array in [[1010.0, 2.0], [2470.0, 172.0], [3080.0, 214.0]]:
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
