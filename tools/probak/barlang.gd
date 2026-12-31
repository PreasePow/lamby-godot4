extends "res://tools/probak/proba.gd"
# A falu alatti barlang: be- és kiút a tó felől, minden járaton átfér, a kút rácsa zár; a mélységi békák
# látása, célzása és a lándzsa mozgása a vízben.

const CAVE := preload("res://scripts/rooms/cave_room.gd")


# A joystick egyszerre adja az úszás irányát és a jobbra-balra jeleket.
func go(pull: Vector2) -> void:
	world.steer(pull)
	player._left = pull.x < -0.35
	player._right = pull.x > 0.35


func swim_to(to: Vector2, most := 400) -> bool:
	for i in most:
		var way := to - player.global_position
		if way.length() < 26.0:
			break
		go(way.normalized())
		await steps(1)
	go(Vector2.ZERO)
	return player.global_position.distance_to(to) < 40.0


func at(spot: Vector2) -> void:
	player.global_position = spot
	player.velocity = Vector2.ZERO
	player.reset_physics_interpolation()
	await steps(3)


func run() -> void:
	# Be a tóból és vissza.
	await put("lake", 3300.0)
	await at(Vector2(4080, 1790))
	var tries := 0
	while world.room is not CaveRoom and tries < 300:
		go(Vector2(1, 0.25))
		await steps(1)
		tries += 1
	go(Vector2.ZERO)
	check("a tó fenekéről bejut", world.room is CaveRoom, player.global_position)
	await steps(90)
	check("bent úszik és irányítható", player.is_physics_processing() and world._stage == RoomWorld.Stage.PLAY)
	var cave: CaveRoom = world.room
	check("kényelmes helyen jön ki", cave.shape.at(player.global_position) > 30.0)
	tries = 0
	while world.room is CaveRoom and tries < 400:
		go(Vector2(0, -1))
		await steps(1)
		tries += 1
	go(Vector2.ZERO)
	check("fölfelé visszajut a tóba", world.room is not CaveRoom)
	await steps(90)
	check("a tóban is a vízben van", player.is_wet(), player.global_position)

	# Végig minden járaton; közben a békák ne zavarjanak.
	world.enter("cave")
	for frog in cave.frogs:
		frog.set_physics_process(false)
		frog.position = Vector2(1800, 700)
	var narrow := INF
	var wide := 0.0
	for way in CAVE.WAYS:
		await at(Vector2(way[0].x, way[0].y + (260.0 if way == CAVE.WAYS[0] else 0.0)))
		var fine := true
		for spot: Vector3 in way.slice(1):
			if spot.x == CAVE.WELL and spot.y < CAVE.GRATE:
				break
			fine = await swim_to(Vector2(spot.x, spot.y)) and fine
			narrow = minf(narrow, cave.shape.at(Vector2(spot.x, spot.y)))
		check("végigúszható a járat (%d pont)" % way.size(), fine, player.global_position)
	wide = cave.shape.at(Vector2(1800, 900))
	check("van szűk és hatalmas része", narrow < 60.0 and wide > 160.0, [narrow, wide])
	await at(Vector2(CAVE.WELL, 700))
	for i in 260:
		go(Vector2(0, -1))
		await steps(1)
	go(Vector2.ZERO)
	check("a kút rácsa megállítja", player.global_position.y > CAVE.GRATE, player.global_position.y)

	# A lándzsa: gyorsan lassul, a haladás irányába áll, aztán orral lefelé süllyed és megáll.
	await at(Vector2(4000, 1080))
	cave.throw_spear(Vector2(2500, 900), Vector2.LEFT, 980.0)
	var spear: DeepSpear = cave._spears()[0]
	await steps(30)
	var half := spear.speed.length()
	check("fél másodperc alatt sokat lassul", half < 720.0 and half > 380.0, half)
	check("addig egyenesen repül", absf(angle_difference(spear.rotation, PI)) < 0.25, spear.rotation)
	await steps(150)
	check("a végén lefelé billen", spear.resting or sin(spear.rotation) > 0.3, spear.rotation)
	await steps(500)
	check("megáll a sziklában", spear.resting, spear.position)

	# Az álló Lambyt eltalálják, a gyorsan körözőt ritkábban; hínárban és kő mögött elveszítik.
	var hits := [0]
	player.struck.connect(func() -> void: hits[0] += 1)
	var score := {}
	for which in [DeepFrog.Kind.SPEAR, DeepFrog.Kind.CLAW]:
		for circles: bool in [false, true]:
			cave._notification(Node.NOTIFICATION_ENTER_TREE)
			var one: DeepFrog
			for frog in cave.frogs:
				frog.set_physics_process(false)
				frog.position = Vector2(2600, 700)
				if frog.kind == which:
					one = frog
			one.position = Vector2(1760, 900)
			one.set_physics_process(true)
			hits[0] = 0
			var middle := Vector2(1900, 960) if which == DeepFrog.Kind.SPEAR else Vector2(1760, 900)
			await at(middle + Vector2(0, 150))
			for i in 1500:
				var a := i / 60.0 * 2.3 + PI * 0.5
				player.global_position = (one.position if circles else middle) + Vector2.from_angle(a if circles else PI * 0.5) * 150.0
				player.velocity = Vector2.ZERO
				await steps(1)
			score[[which, circles]] = hits[0]
			one.set_physics_process(false)
	print("találatok 25 mp alatt: ", score)
	check("a lándzsás eltalálja az állót", score[[1, false]] >= 3, score)
	check("a karmos eltalálja az állót", score[[0, false]] >= 3, score)
	check("a gyorsan körözőt a lándzsás ritkábban", score[[1, true]] < score[[1, false]] * 0.6, score)
	check("a gyorsan körözőt a karmos ritkábban", score[[0, true]] < score[[0, false]] * 0.6, score)
	var scout: DeepFrog = cave.frogs[0]
	cave._notification(Node.NOTIFICATION_ENTER_TREE)
	var hide: Vector3 = CAVE.THICKETS[1]
	var foot := cave.shape.reach(Vector2(hide.x, 1000), Vector2.DOWN)
	scout.position = Vector2(hide.x + 330, foot.y - 120)
	scout.home = scout.position
	scout.set_physics_process(true)
	await at(Vector2(hide.x, foot.y - 90))
	var seen := 0.0
	for i in 120:
		player.global_position = Vector2(hide.x, foot.y - 90)
		await steps(1)
		seen = maxf(seen, scout.sight)
	check("a hínárban alig látják", seen < 0.2 and scout.mood == DeepFrog.Mood.LURK, [seen, scout.mood])

	# Lamby kardja a vízben is eléri.
	cave._notification(Node.NOTIFICATION_ENTER_TREE)
	scout.set_physics_process(false)
	scout.position = Vector2(1760, 900)
	await at(Vector2(1690, 905))
	world.player.get_node("Rig").attack()
	for i in 60:
		player.global_position = Vector2(1690, 905)
		await steps(1)
	check("a kard a vízben is eltalálja", scout._hits > 0 or scout.mood == DeepFrog.Mood.STAGGER, scout._hits)
	scout.set_physics_process(true)
	scout._hits = 0

	# Legyőzhető, és elsüllyed.
	for i in scout.TODO_hits_to_defeat:
		scout.hit()
	check("legyőzhető", not scout.is_alive())
	await steps(220)
	check("eltűnik a sötétben", not scout._body.visible)
	check("addig nem számít célpontnak", not scout.is_alive())
