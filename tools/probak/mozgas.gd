extends "res://tools/probak/proba.gd"
# Futás, megállás, fordulás, ugrás, Dash, guggolás, fal, a pálya széle.


func run() -> void:
	for side: float in [-1.0, 1.0]:
		var code := KEY_A if side < 0.0 else KEY_D
		var other := KEY_D if side < 0.0 else KEY_A
		var name_ := "balra" if side < 0.0 else "jobbra"
		for spot: Array in [["town", 1200.0], ["town", 2600.0], ["forest", 1700.0], ["forest", 3000.0], ["forest_edge", 700.0], ["forest_deep", 1750.0], ["forest_shore", 2700.0], ["lake", 700.0]]:
			await put(spot[0], spot[1])
			var from := player.global_position.x
			key(code, true)
			await steps(30)
			var speed := player.velocity.x
			key(code, false)
			await steps(20)
			check("futás és megállás %s, %s:%d" % [name_, spot[0], spot[1]], absf(speed - side * 260.0) < 15.0 and absf(player.velocity.x) < 1.0 and (player.global_position.x - from) * side > 90.0, "%.0f" % speed)
			# Fordulás elengedés nélkül: a később lenyomott nyer.
			key(code, true)
			await steps(12)
			key(other, true)
			await steps(20)
			var turned := player.velocity.x
			key(other, false)
			await steps(20)
			var back := player.velocity.x
			key(code, false)
			await steps(10)
			check("fordulás két gombbal %s, %s:%d" % [name_, spot[0], spot[1]], turned * side < -200.0 and back * side > 200.0, "%.0f, %.0f" % [turned, back])
			# Dash dupla koppintással.
			await steps(40)
			from = player.global_position.x
			await tap(code, 3)
			await steps(3)
			key(code, true)
			await steps(3)
			var dashing := player.is_dashing()
			key(code, false)
			await steps(20)
			check("Dash dupla koppintással %s, %s:%d" % [name_, spot[0], spot[1]], dashing and not player.is_dashing(), "%.0f képpont" % (player.global_position.x - from))
			await steps(40)
			key(KEY_SHIFT, true)
			await steps(3)
			check("Dash Shifttel, arra, amerre utoljára ment, %s, %s:%d" % [name_, spot[0], spot[1]], player.is_dashing() and player.velocity.x * side > 0.0)
			key(KEY_SHIFT, false)
			await steps(30)
			check("Shift után megáll", absf(player.velocity.x) < 1.0 and not player._left and not player._right)

	# Ugrás: sima, pufferelt és a perem után késve kért.
	await put("town", 1500.0)
	var ground := player.global_position.y
	key(KEY_SPACE, true)
	var highest := 0.0
	for i in 60:
		await physics_frame
		highest = maxf(highest, ground - player.global_position.y)
	key(KEY_SPACE, false)
	check("ugrás magassága", highest > 85.0 and player.is_on_floor(), "%.0f" % highest)
	await tap(KEY_SPACE)
	await until(func() -> bool: return player.velocity.y > 420.0)
	key(KEY_SPACE, true)
	key(KEY_SPACE, false)
	var again := await until(func() -> bool: return player.velocity.y < -300.0, 12)
	check("földet érés előtt kért ugrás megmarad", again)
	await steps(60)
	await put("forest", 1190.0)
	key(KEY_D, true)
	await until(func() -> bool: return not player.is_on_floor(), 60)
	await steps(4)
	var before := player.velocity.y
	key(KEY_SPACE, true)
	await steps(2)
	key(KEY_SPACE, false)
	check("a perem után még elugrik (coyote)", before > 0.0 and player.velocity.y < -300.0, "%.0f -> %.0f" % [before, player.velocity.y])
	key(KEY_D, false)
	await steps(60)

	# Guggolás, guggolva járás mindkét irányba, felállás.
	for code: Key in [KEY_A, KEY_D]:
		await put("town", 1500.0)
		key(KEY_S, true)
		await steps(10)
		var low := player.is_crouching()
		key(code, true)
		await steps(20)
		check("guggolva járás", low and player.is_crouching() and absf(absf(player.velocity.x) - 80.0) < 5.0, "%.0f" % player.velocity.x)
		key(KEY_S, false)
		await steps(20)
		check("felállás futás közben", not player.is_crouching() and absf(player.velocity.x) > 240.0)
		key(code, false)
		await steps(20)

	# Fal: a város bal széle; megtámaszkodik, elfordulva ellöki magát.
	await put("town", 200.0)
	key(KEY_A, true)
	await until(func() -> bool: return player.wall_side() != 0.0, 90)
	await steps(20)
	var held := player.wall_side()
	var at := player.global_position.x
	key(KEY_A, false)
	await steps(20)
	var kept := player.wall_side()
	var pushed := [0]
	player.pushed_off_wall.connect(func(_side: float) -> void: pushed[0] += 1)
	key(KEY_D, true)
	await steps(6)
	var fast := player.velocity.x
	await steps(30)
	key(KEY_D, false)
	check("fal: megtámaszkodik és ellöki magát", held == -1.0 and kept == -1.0 and pushed[0] == 1 and fast > 200.0 and player.wall_side() == 0.0, "x=%.0f, %.0f" % [at, fast])
	# Dash a falnak, több magasságban is: nem megy át rajta.
	for jump in 2:
		await put("town", 260.0)
		await steps(40)
		if jump == 1:
			await tap(KEY_SPACE)
			await steps(8)
		await tap(KEY_A, 2)
		await steps(2)
		key(KEY_A, true)
		await steps(50)
		key(KEY_A, false)
		check("Dash a falnak", player.global_position.x > 114.0 and player.global_position.x < 125.0, "x=%.0f" % player.global_position.x)
	# A tó jobb széle (a hegy) és az erdő két függőleges lépcsője Dash közben.
	await put("forest", 1330.0)
	await tap(KEY_A, 2)
	await steps(2)
	key(KEY_A, true)
	await steps(40)
	key(KEY_A, false)
	check("Dash az erdő lépcsőjének", player.global_position.x > 1260.0, "x=%.0f" % player.global_position.x)
	await put("lake", 5000.0)
	await tap(KEY_D, 2)
	await steps(2)
	key(KEY_D, true)
	await steps(80)
	check("Dash a hegynek", player.global_position.x < 5400.0 and player.global_position.y > -400.0, player.global_position)
	key(KEY_D, false)

	# Kiesés: visszakerül a pálya elejére.
	for room: String in ["town", "forest_edge", "forest_deep", "forest", "forest_shore", "lake"]:
		await put(room, 900.0)
		player.global_position = Vector2(900.0, world.room.bounds.end.y + 250.0)
		await steps(120)
		check("kiesés után visszakerül, " + room, player.is_on_floor() and absf(player.global_position.x - world.room.start.x) < 5.0, player.global_position)
