extends "res://tools/probak/proba.gd"
# A bolt: belépés, bútorok, beszélgetés, kilépés, gyorsan kétszer megnyomott gombok, belépés Dash és guggolás közben.
var shop: ShopRoom


func door_x() -> float:
	return world._built.town.doors[0].x


func go_in() -> bool:
	await put("town", door_x())
	await tap(KEY_E)
	return await until(func() -> bool: return world._stage == RoomWorld.Stage.INSIDE, 200)


func go_out() -> bool:
	free_keys()
	shop._talk = {}
	shop._goal = {}
	shop.spot = Vector2(-57, 200)
	shop._path = PackedVector2Array()
	await steps(2)
	key(KEY_S, true)
	var fine := await until(func() -> bool: return world._stage == RoomWorld.Stage.PLAY, 400)
	key(KEY_S, false)
	await steps(5)
	return fine


# Mennyire lóg bele egy bútorba vagy falba a teste.
func deep(at: Vector2) -> float:
	var most := 0.0
	for thing in ShopRoom.FULL:
		var room_ := thing.grow(ShopRoom.RADIUS)
		if room_.has_point(at):
			most = maxf(most, minf(minf(at.x - room_.position.x, room_.end.x - at.x), minf(at.y - room_.position.y, room_.end.y - at.y)))
	return most


func in_room(at: Vector2) -> bool:
	return ShopRoom.OPEN.any(func(area: Rect2) -> bool: return area.grow(1.0).has_point(at)) or (at.y > 230.0 and at.y < 520.0 and at.x > ShopRoom.DOOR_X.x - 1.0 and at.x < ShopRoom.DOOR_X.y + 1.0)


func run() -> void:
	shop = world._built.shop
	check("belépés", await go_in())
	await steps(100)
	check("belépés után bent áll", shop.spot.y < 200.0 and shop._path.is_empty() and not rig._body.is_queued_for_deletion() and player.is_on_floor(), shop.spot)
	check("a harc gombjai eltűnnek", not (hud.get_node("BottomRight") as Control).visible)

	# Mindkét szereplő: odamegy, végigbeszéli, közben a mozgás és a gyors kétszeri gomb.
	for who in shop._folk.size():
		for twice: bool in [false, true]:
			shop.spot = Vector2(20, 180) if who == 0 else Vector2(-300, -20)
			await steps(3)
			check("%d. szereplő: felkínálja" % who, shop.offer().get("words", "") == "MEGSZÓLÍTOM", shop.offer())
			await tap(KEY_E, 1)
			if twice:
				await steps(1)
				await tap(KEY_E, 1)
			check("%d. szereplő: odamegy és beszél" % who, await until(func() -> bool: return not shop._talk.is_empty(), 300), shop.spot)
			check("%d. szereplő: az első mondatnál kezd" % who, shop._line == 0)
			key(KEY_D, true)
			await steps(20)
			var still := shop.spot
			await steps(20)
			key(KEY_D, false)
			check("beszélgetés közben helyben marad", still.distance_to(shop.spot) < 1.0)
			for i in 3:
				await tap(KEY_E)
				await steps(3)
			check("%d. szereplő: három mondat után vége" % who, shop._talk.is_empty())
	# Elindul egy szereplőhöz, de közben máshová húzzák: nem szólal meg.
	shop.spot = Vector2(-20, 200)
	await steps(3)
	await tap(KEY_E)
	key(KEY_A, true)
	await steps(20)
	key(KEY_A, false)
	await steps(200)
	check("útközben elhúzva nem kezd beszélni", shop._talk.is_empty() and shop._goal.is_empty())

	# Véletlen séta: sosem mehet bútorba, falon át, és nem ragadhat be.
	var chance := RandomNumberGenerator.new()
	chance.seed = 11
	var worst := 0.0
	var worst_at := Vector2.ZERO
	var out := 0
	var out_at := Vector2.ZERO
	var frozen := 0
	var stuck_at := Vector2.ZERO
	shop.spot = Vector2(-57, 180)
	for i in 700:
		var way := Vector2.from_angle(chance.randf() * TAU) if chance.randf() < 0.6 else Vector2([-1, 0, 1][chance.randi() % 3], [-1, 0, 1][chance.randi() % 3]).limit_length(1.0)
		# Ne menjen ki.
		if shop.spot.y > 205.0 and absf(shop.spot.x + 57.0) < 60.0:
			way = Vector2(0, -1)
		hud.move_changed.emit(way)
		var from := shop.spot
		if chance.randf() < 0.25:
			key(KEY_E, true)
			key(KEY_E, false)
		var moved := 0.0
		for k in chance.randi_range(4, 40):
			var last := shop.spot
			await physics_frame
			moved += last.distance_to(shop.spot)
			var into := deep(shop.spot)
			if into > worst:
				worst = into
				worst_at = shop.spot
			if not in_room(shop.spot):
				out += 1
				out_at = shop.spot
			if world._stage != RoomWorld.Stage.INSIDE:
				break
		if world._stage != RoomWorld.Stage.INSIDE:
			await until(func() -> bool: return world._stage == RoomWorld.Stage.PLAY, 300)
			await go_in()
			await steps(60)
		# Ha négyfelé sem tud elmozdulni, beragadt.
		if moved < 1.0 and way != Vector2.ZERO and shop._talk.is_empty() and shop._path.is_empty():
			var free_ := 0
			for one: Vector2 in [Vector2.LEFT, Vector2.RIGHT, Vector2.UP, Vector2.DOWN]:
				if shop._is_free(shop.spot + one * 6.0):
					free_ += 1
			if free_ == 0:
				frozen += 1
				stuck_at = shop.spot
	hud.move_changed.emit(Vector2.ZERO)
	check("véletlen séta: nem megy bele a bútorokba", worst < 2.0, "%.1f képpont, itt: %s" % [worst, worst_at])
	check("véletlen séta: nem megy át a falakon", out == 0, "%d lépés, itt: %s" % [out, out_at])
	check("véletlen séta: nem ragad be", frozen == 0, "%d, itt: %s" % [frozen, stuck_at])

	# Megszólítás rengeteg helyről, mindkét szereplőnél.
	var never := 0
	var deepest := 0.0
	var deepest_from := Vector2.ZERO
	var tries := 0
	for who in shop._folk.size():
		var one: Dictionary = shop._folk[who]
		for i in 90:
			var spot: Vector2 = one.at + Vector2.from_angle(chance.randf() * TAU) * chance.randf() * float(one.reach)
			if not shop._is_free(spot):
				continue
			tries += 1
			shop._talk = {}
			shop._goal = {}
			shop.spot = spot
			shop._going = Vector2.ZERO
			shop.act()
			var there := false
			for k in 300:
				await physics_frame
				if deep(shop.spot) > deepest:
					deepest = deep(shop.spot)
					deepest_from = spot
				if not shop._talk.is_empty():
					there = true
					break
			if not there or shop.spot.distance_to(one.at) > 12.0:
				never += 1
	check("megszólítás bárhonnan (%d hely): odaér" % tries, never == 0, never)
	check("megszólítás bárhonnan: nem vág át bútoron", deepest < 3.0, "%.1f képpont, innen indulva: %s" % [deepest, deepest_from])
	shop._talk = {}

	# Kilépés, rögtön vissza, és kétszer nyomott gomb az ajtónál.
	check("kilépés", await go_out())
	check("kilépés után az ajtó előtt áll", absf(player.global_position.x - door_x()) < 5.0 and rig.visible and not rig.at_ease and room_name() == "town", player.global_position)
	check("a harc gombjai visszajönnek", (hud.get_node("BottomRight") as Control).visible)
	await tap(KEY_E, 1)
	await steps(1)
	await tap(KEY_E, 1)
	check("kilépés után rögtön vissza, kétszer nyomva", await until(func() -> bool: return world._stage == RoomWorld.Stage.INSIDE, 300))
	await steps(80)
	check("ilyenkor is kinyílik a kép", world.iris.is_open() and world._stage == RoomWorld.Stage.INSIDE)
	# Kilépés közben nyomkodott E.
	shop.spot = Vector2(-57, 200)
	key(KEY_S, true)
	for i in 200:
		if i % 5 == 0:
			key(KEY_E, true)
			key(KEY_E, false)
		await physics_frame
		if world._stage == RoomWorld.Stage.PLAY:
			break
	key(KEY_S, false)
	check("kilépés nyomkodott E mellett", world._stage == RoomWorld.Stage.PLAY and room_name() == "town", stage_name())
	await steps(80)

	# Belépés guggolva: bent nem maradhat guggolva.
	await put("town", door_x())
	key(KEY_S, true)
	await steps(15)
	await tap(KEY_E)
	await until(func() -> bool: return world._stage == RoomWorld.Stage.INSIDE, 200)
	key(KEY_S, false)
	await steps(60)
	check("guggolva belépve bent feláll", not player.is_crouching() and rig._crouch < 0.1, "%s %.2f" % [player.is_crouching(), rig._crouch])
	await go_out()
	check("guggolva belépés után kint állva jön ki", not player.is_crouching())
	# Belépés Dash közben: bent nem Dashel tovább, és kijövet sem indul el magától.
	await steps(60)
	await put("town", door_x() - 90.0)
	await tap(KEY_D, 1)
	await put("town", door_x() - 60.0)
	await steps(60)
	key(KEY_SHIFT, true)
	key(KEY_SHIFT, false)
	await until(func() -> bool: return player.is_dashing() and absf(player.global_position.x - door_x()) < 36.0, 20)
	var in_dash := player.is_dashing()
	key(KEY_E, true)
	key(KEY_E, false)
	in_dash = in_dash and world._stage == RoomWorld.Stage.CLOSING
	await until(func() -> bool: return world._stage == RoomWorld.Stage.INSIDE, 200)
	await steps(60)
	check("Dash közben is be lehet lépni", in_dash)
	check("Dash közben belépve bent nem Dashel", not player.is_dashing())
	shop.spot = Vector2(-57, 200)
	await steps(2)
	key(KEY_S, true)
	await until(func() -> bool: return world._stage == RoomWorld.Stage.PLAY, 400)
	key(KEY_S, false)
	var stood := player.global_position.x
	await steps(40)
	check("utána kint egy helyben áll", absf(player.global_position.x - stood) < 2.0, "%.0f" % (player.global_position.x - stood))
	# Bent koppintgatva kint ne legyen belőle Dash.
	await go_in()
	await steps(60)
	shop.spot = Vector2(-57, 200)
	key(KEY_S, true)
	await until(func() -> bool: return world._stage == RoomWorld.Stage.CLOSING, 400)
	key(KEY_S, false)
	await tap(KEY_D, 1)
	await until(func() -> bool: return world._stage == RoomWorld.Stage.PLAY, 400)
	await steps(4)
	key(KEY_D, true)
	await steps(3)
	check("bent egyszer koppintva, kint egyszer: nem Dash", not player.is_dashing())
	key(KEY_D, false)
	# Tízszer be és ki, nyomva tartott gombokkal.
	var rounds := 0
	for i in 10:
		await put("town", door_x())
		key([KEY_A, KEY_D, KEY_SPACE, KEY_W][i % 4], true)
		await tap(KEY_E, 1)
		if not await until(func() -> bool: return world._stage == RoomWorld.Stage.INSIDE, 200):
			free_keys()
			continue
		await steps(70)
		if await go_out() and room_name() == "town" and player.is_physics_processing():
			rounds += 1
	check("tízszer be és ki nyomva tartott gombokkal", rounds >= 9, rounds)
	free_keys()
	# Nyelvváltás beszélgetés közben.
	await go_in()
	await steps(70)
	shop.spot = Vector2(60, 180)
	await steps(2)
	await tap(KEY_E)
	await until(func() -> bool: return not shop._talk.is_empty(), 300)
	Languages.choose(1)
	await steps(5)
	check("nyelvváltás beszélgetés közben", hud._bubble._label.visible and hud._bubble._label.tr(hud._bubble._label.text) != hud._bubble._label.text, hud._bubble._label.tr(hud._bubble._label.text))
	Languages.choose(0)
	await steps(5)
	check("menü a boltban", not paused)
	await tap(KEY_ESCAPE)
	await steps(5)
	check("menü a boltban kinyílik", paused and hud.settings().visible)
	await tap(KEY_ESCAPE)
	await steps(5)
	check("menü után a beszélgetés ugyanott áll", not paused and not shop._talk.is_empty() and shop._line == 0)
