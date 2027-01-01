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
	for frog in cave.frogs + cave.loners:
		frog.set_physics_process(false)
		frog.position = Vector2(2610, 1015)
	# A továbbvezető járatot kőomlás zárja, karddal szétverhető.
	await at(Vector2(1392, 1131))
	for i in 160:
		go(Vector2(-0.776, -0.63))
		await steps(1)
	go(Vector2.ZERO)
	check("a kőomlás nem enged át", player.global_position.x > 1250.0, player.global_position)
	for i in 4:
		cave.rubble.hit()
		await steps(12)
	check("négy ütés szétveri", cave.rubble.broken)
	await steps(30)
	var narrow := INF
	var wide := 0.0
	for way in CAVE.WAYS:
		await at(Vector2(way[0].x, way[0].y + (346.0 if way == CAVE.WAYS[0] else 0.0)))
		var fine := true
		for spot: Vector3 in way.slice(1):
			if spot.x == CAVE.WELL and spot.y < CAVE.GRATE:
				break
			# A bal szélén már az óriási terem jön.
			if spot.x < 150.0:
				break
			fine = await swim_to(Vector2(spot.x, spot.y)) and fine
			narrow = minf(narrow, cave.shape.at(Vector2(spot.x, spot.y)))
		check("végigúszható a járat (%d pont)" % way.size(), fine, player.global_position)
	wide = cave.shape.at(Vector2(2610, 1305))
	check("van szűk és hatalmas része", narrow < 60.0 and wide > 160.0, [narrow, wide])
	await at(Vector2(CAVE.WELL, 1350))
	for i in 260:
		go(Vector2(0, -1))
		await steps(1)
	go(Vector2.ZERO)
	check("a kút rácsa megállítja", player.global_position.y > CAVE.GRATE, player.global_position.y)

	# A lándzsa: gyorsan lassul, a haladás irányába áll, aztán orral lefelé süllyed és megáll.
	await at(Vector2(5800, 1566))
	cave.throw_spear(Vector2(3625, 1305), Vector2.LEFT, 980.0)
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
	var bar: ProgressBar = world.hud._health_bar
	check("500 az élete, a csíkon szám nélkül", world.health.current == 500.0 and bar.max_value == 500.0 and bar.value == 500.0 and not bar.show_percentage, bar.value)
	check("induláskor a pajzs magától tölt", world.heal_bag.charges == 3 and world.shield.current > 0.0, world.shield.current)
	# Innen ne töltődjön közben.
	world.heal_bag.charges = 2
	world.shield.current = 0.0
	player.strike(Vector2(20, 0))
	check("a találat elvesz belőle, a csík követi", world.health.current == 500.0 - PlayerHealth.TODO_HIT and bar.value == world.health.current, bar.value)
	world.health.heal(1000.0)
	check("500 fölé nem gyógyul", world.health.current == 500.0 and bar.value == 500.0, bar.value)
	var glass: ShieldGlass = world.hud._life_look.glass
	await steps(90)
	check("a pajzs elfogyva törött", world.shield.current == 0.0 and not glass._whole, glass._shown)
	# Először az élete telik föl, és csak ami fölötte marad, az rakja össze a tükröt.
	world.health.hurt(80.0)
	world.mend(50.0)
	check("a gyógyítás először az életet tölti", world.health.current == 470.0 and world.shield.current == 0.0, world.health.current)
	world.mend(50.0)
	check("ami fölötte marad, a pajzsba megy", world.health.current == 500.0 and world.shield.current == 20.0, world.shield.current)
	var charges: int = world.heal_bag.charges
	world.hud.heal_requested.emit()
	check("a gyógyítás gomb egy töltetet használ", world.heal_bag.charges == charges - 1 and world.hud._charge_mark._count == charges - 1, world.heal_bag.charges)
	await steps(20)
	check("fokozatosan gyógyul, nem egyszerre", world._healing > 0.0 and world.shield.current > 20.0 and world.shield.current < 20.0 + world.TODO_HEAL, world.shield.current)
	await steps(90)
	check("a végére mind beér", world._healing == 0.0 and is_equal_approx(world.shield.current, 20.0 + world.TODO_HEAL), world.shield.current)
	world.heal_bag._ready_share = 0.0
	var spare: float = world.heal_bag.refill(HealBag.FIGHT_TIME * 0.5 + 1.0, true)
	check("harcban 40 mp még kevés", world.heal_bag.charges == charges - 1 and spare == 0.0, world.heal_bag.charges)
	world.heal_bag._ready_share = 0.0
	world.heal_bag.refill(HealBag.CALM_TIME + 0.5, false)
	check("nyugalomban 40 mp alatt visszatölt egyet", world.heal_bag.charges == charges, world.heal_bag.charges)
	# Tele puttonynál a pajzs tölt tovább, és a szám helyén pajzs áll.
	world.heal_bag.charges = HealBag.MAX_CHARGES
	check("tele puttonynál harcban fele olyan gyorsan megy a pajzsba", is_equal_approx(world.heal_bag.refill(8.0, true), 0.1) and is_equal_approx(world.heal_bag.refill(8.0, false), 0.2))
	var before: float = world.shield.current
	await steps(60)
	check("a pajzs magától töltődik, a csík végénél kis pajzs", world.shield.current > before and world.hud._shield_mark.visible, world.shield.current)
	world.shield.charge(1000.0)
	await steps(6)
	check("töltéskor ég a fény a törésekben", glass._heat > 0.9 and glass._shown < 1.0, glass._heat)
	await steps(150)
	check("tele pajzsnál eltűnik a kis pajzs", not world.hud._shield_mark.visible)
	check("összeállt, és elaludt a fény", world.shield.current == PlayerShield.MAXIMUM and glass._whole and glass._heat == 0.0, glass._heat)
	world.hud.heal_requested.emit()
	check("ha minden tele van, nem vész kárba töltet", world.heal_bag.charges == HealBag.MAX_CHARGES, world.heal_bag.charges)
	# A többi próba alatt ne töltődjön közben magától.
	world.heal_bag.charges = 0
	world._on_struck()
	await steps(40)
	check("az ütést előbb a pajzs fogja föl", world.health.current == 500.0 and world.shield.current == PlayerShield.MAXIMUM - PlayerHealth.TODO_HIT, world.shield.current)
	check("megreped, de egyben marad", glass._whole and glass._cracks > 0.3 and glass._cracks < 0.4, glass._cracks)
	world.shield.absorb(1000.0)
	await steps(4)
	check("az egész egyszerre törik szét", glass._fall > 0.0 and glass._shown == 1.0, glass._fall)
	await steps(60)
	check("elfogyva megint törött", glass._shown == 0.0 and not glass._whole, glass._shown)
	await steps(80)
	var score := {}
	var hard := {}
	for level in [1, 3]:
		DeepFrog.level = level
		for which in [DeepFrog.Kind.SPEAR, DeepFrog.Kind.CLAW]:
			for circles: bool in [false, true]:
				cave._notification(Node.NOTIFICATION_ENTER_TREE)
				var one: DeepFrog
				for frog in cave.frogs:
					frog.set_physics_process(false)
					frog.position = Vector2(3770, 1015)
					if frog.kind == which:
						one = frog
				one.position = Vector2(2552, 1305)
				one.set_physics_process(true)
				hits[0] = 0
				var middle := Vector2(2755, 1392) if which == DeepFrog.Kind.SPEAR else Vector2(2552, 1305)
				await at(middle + Vector2(0, 218))
				for i in 1500:
					var a := i / 60.0 * 2.3 + PI * 0.5
					player.global_position = (one.position if circles else middle) + Vector2.from_angle(a if circles else PI * 0.5) * 150.0
					player.velocity = Vector2.ZERO
					await steps(1)
				(score if level == 1 else hard)[[which, circles]] = hits[0]
				one.set_physics_process(false)
	DeepFrog.level = 1
	print("lehetetlen fokozaton: ", hard)
	check("lehetetlen fokozaton többet találnak", hard[[0, false]] + hard[[1, false]] > score[[0, false]] + score[[1, false]], hard)
	check("de lehetetlenen is el lehet kerülni", hard[[0, true]] < hard[[0, false]] * 0.7 and hard[[1, true]] < hard[[1, false]] * 0.7, hard)
	print("találatok 25 mp alatt: ", score)
	check("a lándzsás eltalálja az állót", score[[1, false]] >= 2, score)
	check("a karmos eltalálja az állót", score[[0, false]] >= 3, score)
	check("a gyorsan körözőt a lándzsás ritkábban", score[[1, true]] < score[[1, false]] * 0.6, score)
	check("a gyorsan körözőt a karmos ritkábban", score[[0, true]] < score[[0, false]] * 0.6, score)
	var scout: DeepFrog = cave.frogs[0]
	cave._notification(Node.NOTIFICATION_ENTER_TREE)
	var hide: Vector3 = CAVE.THICKETS[1]
	var foot := cave.shape.reach(Vector2(hide.x, 1450), Vector2.DOWN)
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

	# A gomba leszedhető, de csak egyszer.
	cave._notification(Node.NOTIFICATION_ENTER_TREE)
	for frog in cave.frogs:
		frog.set_physics_process(false)
		frog.position = Vector2(3770, 1015)
	var bunch: Dictionary = cave.finds[0]
	await at(bunch.at)
	check("LESZEDEM gomb", hud._prompt.visible and hud._prompt.text == "LESZEDEM", hud._prompt.text)
	await tap(KEY_E)
	await steps(6)
	var got := world.mushrooms
	check("leszedi a gombát", got > 0 and not bunch.ready.call(), got)
	await steps(90)
	check("egy csokrot csak egyszer", world.mushrooms == got)

	# A robbanás kiszorítja a vizet, aztán visszazárul.
	await at(Vector2(2755, 1305))
	WaterBlast.burst(cave, Vector2(2755, 1305), player.water, cave)
	await steps(14)
	check("az üregben nincs víz", player.water.hollow(Vector2(2755, 1305)) and not player.is_wet())
	await steps(120)
	check("a víz visszazárul", player.water.hollows.is_empty() and player.is_wet())

	# Ostrom: a szűk járatba menekülő Lamby után egy karmos préselődik, a többi nézi.
	cave._notification(Node.NOTIFICATION_ENTER_TREE)
	for frog in cave.frogs:
		frog.sure = 1.0
		frog.mark = Vector2(3915, 1363)
		frog.set_physics_process(true)
	var pries := {}
	var watchers := 0
	var deepest := 0.0
	var nearest := INF
	hits[0] = 0
	for i in 1500:
		player.global_position = Vector2(4437, 1392)
		player.velocity = Vector2.ZERO
		await steps(1)
		watchers = maxi(watchers, cave.frogs.filter(func(one: DeepFrog) -> bool: return one.mood == DeepFrog.Mood.WATCH).size())
		if cave.pryer != null:
			pries[cave.pryer] = true
			deepest = maxf(deepest, cave.pryer.position.x)
			check_once("egyszerre csak egy préselődik", cave.frogs.filter(func(one: DeepFrog) -> bool: return one.mood == DeepFrog.Mood.PRY).size() <= 1)
		if i > 120:
			for a: DeepFrog in cave.frogs:
				for b: DeepFrog in cave.frogs:
					if a != b:
						nearest = minf(nearest, a.position.distance_to(b.position))
	check("bepréselődik a járatba", deepest > 4040.0, deepest)
	check("mindkét karmos megpróbálja", pries.size() == 2, pries.size())
	check("a többi nézi", watchers >= 3, watchers)
	check("mélyen bent nem érik el", hits[0] == 0, hits[0])
	check("nem olvadnak egymásba", nearest > 85.0, nearest)

	# Lamby kardja a vízben is eléri.
	cave._notification(Node.NOTIFICATION_ENTER_TREE)
	scout.set_physics_process(false)
	scout.position = Vector2(2552, 1305)
	await at(Vector2(2482, 1310))
	var rig = world.player.get_node("Rig")
	# Szembefordul vele: háttal állva nem érné el.
	rig._facing = 1.0
	await steps(20)
	rig.attack(Vector2.RIGHT)
	for i in 60:
		player.global_position = Vector2(2482, 1310)
		await steps(1)
	check("a kard a vízben is eltalálja", scout._hits > 0 or scout.mood == DeepFrog.Mood.STAGGER, scout._hits)
	scout.set_physics_process(true)
	scout._hits = 0

	# Legyőzhető, és elsüllyed.
	for i in DeepFrog.life():
		scout.hit()
	check("legyőzhető", not scout.is_alive())
	await steps(150)
	check("összegömbölyödik", scout._body.visible and scout._balled > 0.5, scout._balled)
	await steps(150)
	check("eltűnik a sötétben", not scout._body.visible)
	check("addig nem számít célpontnak", not scout.is_alive())

	# Ha mind legyőzve, átvezető jön, és lezuhan a láda.
	# Az eddigi ütésektől Lamby majdnem halott lehet: ha itt meghalna, a barlang (helyesen) elölről kezdődne.
	print("élete ezen a ponton: ", world.health.current, ", kiterült: ", player.fallen)
	await until(func() -> bool: return world._stage == RoomWorld.Stage.PLAY and not player.fallen, 900)
	world.health.current = 500.0
	for frog in cave.frogs:
		frog.set_physics_process(true)
		while frog.is_alive():
			frog.hit()
	await steps(400)
	check("átvezető indul", world._stage == RoomWorld.Stage.SCENE and not hud.visible, [world._stage, cave._drop_time, cave.chest, cave.frogs.map(func(frog: DeepFrog) -> Array: return [frog.is_over(), DeepFrog.Mood.keys()[frog.mood], frog._t, frog._body.visible])])
	await steps(420)
	check("vége az átvezetőnek", world._stage == RoomWorld.Stage.PLAY and hud.visible and player.is_physics_processing(), world._stage)
	check("a láda a földön van", cave.chest != null and cave.chest.landed)
	await at(cave.chest.spot - Vector2(0, 49))
	await steps(4)
	check("KINYITOM gomb", hud._prompt.visible and hud._prompt.text == "KINYITOM", hud._prompt.text)
	got = world.mushrooms
	await tap(KEY_E)
	await steps(30)
	check("kinyílik, és van benne valami", cave.chest.opened and world.mushrooms > got)
	check("nem lehet újra kinyitni", not cave.finds[-1].ready.call())


var _told := {}


# Ismétlődő ellenőrzés: csak a hibát írja ki, és azt is egyszer.
func check_once(what: String, fine: bool) -> void:
	if not fine and not _told.has(what):
		_told[what] = true
		check(what, false)

