extends "res://tools/probak/proba.gd"
# Az óriási terem: a páncélos rákszörny ébredése, szakaszai, támadásai és gyenge pillanatai, a gubók, a kulcs és a templom.
var giant: CrabGiant
const A := CrabGiant.Act


func lurkers() -> bool:
	return true


func at(p: Vector2) -> void:
	player.release()
	player.global_position = p
	player.velocity = Vector2.ZERO
	player.reset_physics_interpolation()
	await steps(2)


func heal() -> void:
	world.health.current = 500.0
	world.shield.current = 0.0


func ready_at(x: float, act: int, side := 1.0) -> void:
	heal()
	giant.lift = 0.0
	giant._rise = 0.0
	giant._pace = 0.0
	giant.position.x = x
	giant._side = side
	giant._hand = 0 if player.global_position.x > x else 1
	giant._do(act)


# Megnézi, mely támadásokat használja egy szakaszban, miközben Lamby a közelében lebeg.
func watch(stage: int, needed: Array) -> void:
	giant.stage = stage
	giant._plan = 0
	giant._do(A.STALK)
	giant._cool = 0.0
	var seen := {}
	for i in 4800:
		heal()
		if i % 30 == 0 and not player.is_held():
			player.global_position = Vector2(clampf(giant.position.x + 420.0, 2300, 8600), 1440)
			player.velocity = Vector2.ZERO
		seen[giant.act] = true
		if giant.act == A.GRAB:
			giant.press()
		giant.life = 90.0
		await steps(1)
		if needed.all(func(one: int) -> bool: return seen.has(one)):
			break
	check("%d. szakasz: a saját támadásai, és közben meg is pihen" % stage, needed.all(func(one: int) -> bool: return seen.has(one)), seen.keys().map(func(one: int) -> String: return A.keys()[one]))


# A csíkok saját fogásai, mindegyik ellen más segít.
func techniques() -> void:
	giant.begin()
	giant._do(A.STALK)
	# 0: ha a lecsapó ollója nem talál, beszorul, és megvágható.
	await at(Vector2(3350, 1500))
	ready_at(3000, A.RAISE)
	for i in 200:
		heal()
		player.global_position = Vector2(3350, 1500) if giant.act == A.RAISE else Vector2(3700, 1100)
		player.velocity = Vector2.ZERO
		await steps(1)
		if giant.act == A.STUCK:
			break
	var life := giant.life
	check("az elvétett csapás után beszorul az ollója", giant.act == A.STUCK)
	giant.pincer.hit()
	check("a beszorult olló megvágható", giant.life < life, giant.life)
	# A mag alulról mindig sebezhető.
	ready_at(3000, A.STALK)
	giant._cool = 9.0
	await at(giant.core.position + Vector2(0, 45))
	life = giant.life
	rig.attack(Vector2.UP)
	await steps(26)
	check("a hasa alatti mag alulról megvágható", giant.life < life, giant.life)
	# Ha sokáig alatta marad, ráül.
	ready_at(3000, A.STALK)
	giant._cool = 9.0
	giant._under = 0.0
	var sat := false
	var before: float = world.health.current
	for i in 300:
		player.global_position = giant.core.position + Vector2(0, 45) if giant.act == A.STALK else player.global_position
		await steps(1)
		sat = sat or giant.act == A.SQUASH
		if sat and giant.act != A.SQUASH:
			break
	check("aki sokáig alatta marad, arra ráül", sat and world.health.current < before - 5.0, world.health.current - before)
	# 1: a csattintás lökése elől ki lehet térni, utána az ollója védtelen.
	for dodge in [false, true]:
		heal()
		giant.stage = 1
		await at(Vector2(5750, 1450))
		ready_at(5000, A.SNAP)
		before = world.health.current
		for i in 150:
			player.velocity = Vector2.ZERO
			if giant._struck and giant.act == A.SNAP and dodge:
				player.global_position = Vector2(5750, 1000)
			elif not giant._struck:
				player.global_position = Vector2(5750, 1450)
			await steps(1)
			if giant.act == A.SPENT:
				break
		await steps(20)
		var lost: float = before - world.health.current
		check("a vízlökés elől ki lehet térni" if dodge else "a csattintás vízlökése eltalálja", lost < 1.0 if dodge else lost > 10.0, lost)
	life = giant.life
	check("a csattintás után kifárad az ollója", giant.act == A.SPENT)
	giant.pincer.hit()
	check("a kifáradt olló megvágható", giant.life < life, giant.life)
	# Az ollócsapda: elvétve összeakad.
	heal()
	await at(Vector2(5150, 1500))
	ready_at(5000, A.CLASP)
	before = world.health.current
	for i in 200:
		player.velocity = Vector2.ZERO
		player.global_position = Vector2(5150, 1500) if giant._a < 0.75 else Vector2(5150, 900)
		await steps(1)
		if giant.act != A.CLASP:
			break
	check("az elvétett ollócsapda után összeakadnak az ollói", giant.act == A.LOCKED and world.health.current > before - 1.0, A.keys()[giant.act])
	life = giant.life
	await steps(15)
	giant.pincer.hit()
	check("az összeakadt olló megvágható", giant.life < life, giant.life)
	await until(func() -> bool: return giant.act != A.LOCKED, 400)
	check("végül kiszabadítja magát", giant.act == A.STALK, A.keys()[giant.act])
	# 2: fiókák.
	giant.stage = 2
	await at(Vector2(3750, 1400))
	ready_at(3000, A.BROOD)
	check("kicsinyeket ont magából", await until(func() -> bool: return giant.brood.size() >= 4, 300), giant.brood.size())
	giant._cool = 99.0
	heal()
	before = world.health.current
	var clung := false
	for i in 900:
		giant._do(A.CALM)
		giant._lasts = 9.0
		player.velocity = Vector2.ZERO
		player.global_position = Vector2(3750, 1700)
		await steps(1)
		clung = clung or giant.brood.any(func(one: Crablet) -> bool: return is_instance_valid(one) and one.clings())
		if clung and world.health.current < before - 5.0:
			break
	check("ráugranak Lambyre, és marcangolják", clung and world.health.current < before - 5.0, [clung, world.health.current - before])
	key(KEY_SHIFT, true)
	await steps(4)
	key(KEY_SHIFT, false)
	await steps(3)
	check("a Dash lerázza őket", not giant.brood.any(func(one: Crablet) -> bool: return is_instance_valid(one) and one.clings()))
	var alive := giant.brood.filter(func(one: Crablet) -> bool: return is_instance_valid(one) and one.is_alive())
	for one: Crablet in alive:
		one.hit()
	check("egy suhintás legfeljebb kettőt vág szét", alive.filter(func(one: Crablet) -> bool: return one.is_alive()).size() == maxi(0, alive.size() - 2), alive.size())
	for one: Crablet in alive:
		if one.is_alive():
			one.burst()
	await steps(5)
	ready_at(3000, A.BROOD)
	check("a szétvágott fiókák után újakat is tud hozni", await until(func() -> bool: return giant.brood.size() >= 4 and is_instance_valid(giant.brood[0]) and giant.brood[0].is_alive(), 300), giant.brood.size())
	for one in giant.brood:
		if is_instance_valid(one):
			one.leave()
	# 3: beássa magát: a teste eltűnik, a homok fölpúposodik, aztán visszasimul.
	giant.stage = 3
	heal()
	await at(Vector2(5600, 1200))
	ready_at(5000, A.DIG)
	check("beássa magát", await until(func() -> bool: return giant.act == A.UNDER, 200) and giant.lift < -180.0 and world.room.sand.heap.z > 90.0, [giant.lift, world.room.sand.heap])
	check("a homokból előtör, és a halom eltűnik", await until(func() -> bool: return giant.act == A.DAZED, 600) and world.room.sand.heap.z == 0.0 and giant.lift == 0.0, giant.lift)
	# 4: ráveti magát; elvétve féloldalra dől, és védtelen a magja.
	giant.stage = 4
	heal()
	await at(Vector2(5500, 1500))
	ready_at(5000, A.POUNCE)
	before = world.health.current
	for i in 300:
		player.velocity = Vector2.ZERO
		player.global_position = Vector2(5500, 1500) if not giant._leapt else Vector2(6300, 1100)
		await steps(1)
		if giant.act != A.POUNCE:
			break
	check("ráveti magát, elvétve féloldalra dől", giant.act == A.SPRAWL and giant.position.x > 5150.0 and world.health.current > before - 1.0, [A.keys()[giant.act], giant.position.x])
	life = giant.life
	giant.core.hit()
	check("féloldalra dőlve a legtöbbet sebzi a mag", life - giant.life > CrabGiant.TODO_CORE * 1.3, life - giant.life)
	await until(func() -> bool: return giant.act != A.SPRAWL, 600)
	giant._cool = 30.0
	await steps(120)
	check("utána visszaáll a lábára", absf(giant._roll.x) < 0.3 and absf(giant._tip.x) < 0.3, [giant._roll.x, giant._tip.x])
	# A tombolás végén kifullad.
	heal()
	ready_at(5000, A.FRENZY)
	await at(Vector2(5300, 1000))
	check("a tombolás végén kifullad", await until(func() -> bool: return giant.act == A.DAZED, 500), A.keys()[giant.act])
	giant.begin()
	giant._do(A.STALK)


func run() -> void:
	check("a játék nem átvezetővel indul", world._stage == RoomWorld.Stage.PLAY and world.get_node_or_null("Bars") == null, stage_name())
	await put("arena", 9760, 1650)
	giant = world.room.giant
	for one in world.room.lurkers:
		one.set_physics_process(false)
	heal()
	check("a szörny alszik, nincs életcsíkja", giant.act == A.SLEEP and world.room.foe().is_empty())
	await at(Vector2(7200, 1600))
	check("közelről fölébred, átvezetővel", await until(func() -> bool: return giant.act == A.WAKE and world._stage == RoomWorld.Stage.SCENE, 60))
	check("az átvezető véget ér, és visszaadja az irányítást", await until(func() -> bool: return giant.act == A.STALK and world._stage == RoomWorld.Stage.PLAY, 500))
	check("látszik az életcsíkja", not world.room.foe().is_empty())
	for pod in world.room.pods:
		pod.mood = BurstPod.Mood.EMPTY
		pod.set_physics_process(false)
	await watch(0, [A.SLAM, A.CHARGE, A.CALM])
	await watch(1, [A.SNAP, A.SPENT, A.CLASP, A.GRAB, A.CALM])
	await watch(2, [A.BROOD, A.SLAM, A.CALM])
	await watch(3, [A.UNDER, A.ERUPT, A.CALM])
	await watch(4, [A.FRENZY, A.POUNCE, A.BROOD, A.CALM])
	await techniques()
	giant.stage = 0
	giant.life = 100.0
	# Amíg védekezik, nem fogja a penge; kábultan igen.
	await at(Vector2(3300, 1500))
	ready_at(3200, A.STALK)
	giant._cool = 9.0
	await at(giant.face.position + Vector2(-20, -60))
	rig.attack(Vector2.DOWN)
	await steps(26)
	check("amíg védekezik, lepattan róla a penge", giant.life == 100.0, giant.life)
	ready_at(3200, A.DAZED)
	giant._lasts = 5.0
	await steps(20)
	await at(giant.face.position + Vector2(-20, -60))
	rig.attack(Vector2.DOWN)
	await steps(26)
	check("kábultan sebezhető", giant.life < 100.0, giant.life)
	# A roham: lent elüt, fölötte át lehet úszni.
	for high in [false, true]:
		await at(Vector2(3500, 1250 if high else 1750))
		ready_at(2900, A.CHARGE)
		var life: float = world.health.current
		for i in 70:
			player.velocity = Vector2.ZERO
			if giant.position.x < 3500.0:
				player.global_position.y = 1250 if high else 1750
			await steps(1)
		var lost: float = life - world.health.current
		check("a roham fölött át lehet úszni" if high else "a fenéken elüti", lost < 1.0 if high else lost > 20.0, lost)
	# Gubó: a hátára fordul tőle.
	var pod: BurstPod = world.room.pods[1]
	pod.begin()
	pod.set_physics_process(true)
	await at(Vector2(3900, 1200))
	ready_at(pod.root.x - 420.0, A.CHARGE)
	giant.life = 100.0
	check("a gubónak rohanva fölfordul, és sebződik", await until(func() -> bool: return giant.act == A.FLIPPED, 90) and giant.life < 95.0, giant.life)
	await until(func() -> bool: return giant.act != A.FLIPPED, 500)
	check("utána visszafordul", giant.act == A.STALK and absf(giant._roll.x) < 1.2, giant._roll.x)
	# Lamby is begyújthatja: lüktet, aztán robban, és Lambyt is megsebzi.
	pod.begin()
	giant.position.x = 4500.0
	giant._cool = 30.0
	pod.hit()
	await steps(40)
	check("megvágva előbb lüktet", pod.mood == BurstPod.Mood.SWELL)
	await at(pod.heart() + Vector2(60, -40))
	heal()
	check("aztán robban, és Lambyt is éri", await until(func() -> bool: return pod.mood == BurstPod.Mood.EMPTY, 120) and world.health.current < 499.0, world.health.current)
	# Megragadja: nyomkodás nélkül földhöz vágja, nyomkodva kiszabadul.
	for mash in [false, true]:
		await at(Vector2(3520, 1420))
		ready_at(3200, A.REACH)
		giant.life = 60.0
		giant.stage = 1
		for i in 120:
			if not player.is_held():
				player.velocity = Vector2.ZERO
				player.global_position = Vector2(3520, 1420)
			await steps(1)
			if giant.act == A.GRAB:
				break
		await steps(2)
		check("elkapja az ollójával", giant.act == A.GRAB and player.is_held(), A.keys()[giant.act])
		var life: float = world.health.current
		if mash:
			await steps(20)
			for i in 26:
				await tap(KEY_E, 2)
				await steps(4)
				if giant.act != A.GRAB:
					break
			check("gyors nyomkodással szétfeszíti", giant.act == A.DAZED and not player.is_held() and giant.life < 60.0, [A.keys()[giant.act], giant.pried])
		else:
			await until(func() -> bool: return giant.act != A.GRAB, 500)
			check("ha nem nyomkod, a földhöz vágja", not player.is_held() and life - world.health.current > 90.0, life - world.health.current)
		await steps(40)
	# A homokból kilógó szeme sebezhető.
	await at(Vector2(3300, 1300))
	ready_at(3200, A.UNDER)
	giant.stage = 3
	giant.life = 30.0
	giant.lift = CrabGiant.BURIED
	await steps(10)
	giant.face.hit()
	await steps(3)
	check("a homokból kilógó szeménél eltalálva kiugrik", giant.act == A.DAZED and giant.life < 30.0, A.keys()[giant.act])
	check("visszaesik a talajra", await until(func() -> bool: return giant.lift == 0.0, 200), giant.lift)
	# Szakaszváltás: letörik a páncélja, és hosszan pihen.
	giant.begin()
	giant._do(A.DAZED)
	giant._lasts = 9.0
	giant.life = 1.0
	giant._cut()
	check("egy csík elfogytával letörik egy darab páncél, a következő csík tele van, és elmenekül pihenni", giant.stage == 1 and giant.life == 100.0 and world.room.foe().left == 3 and not giant._plates[0].visible and giant.act == A.SCUTTLE and giant._rests)
	# A vége: az utolsó csík.
	giant.stage = 4
	giant.life = 1.0
	giant._do(A.DAZED)
	giant._lasts = 9.0
	await steps(5)
	heal()
	giant._cut()
	check("legyőzve nem harcol tovább", giant.act == A.LEAVE, A.keys()[giant.act])
	check("beássa magát, és vége az átvezetőnek", await until(func() -> bool: return giant.act == A.GONE and world._stage == RoomWorld.Stage.PLAY, 600))
	check("a kulcs leér a talajra", await until(func() -> bool: return world.room.shape.at(giant.key_at + Vector2(0, 62)) <= 10.0, 900), giant.key_at)
	var temple: WaterTemple = world.room.temple
	await at(temple._foot + Vector2(0, -170))
	await steps(5)
	check("kulcs nélkül a kapu nem nyitható", world._find.is_empty() and not temple.open)
	await at(giant.key_at + Vector2(0, -30))
	await steps(5)
	world.act()
	await steps(3)
	check("a kulcsot föl lehet venni", RoomWorld.keys.has("viztemplom") and not giant.key.visible)
	await at(temple._foot + Vector2(0, -170))
	await steps(5)
	world.act()
	await steps(3)
	check("a kulcs nyitja a templomot", temple.open and world._stage == RoomWorld.Stage.SCENE)
	check("a nyitás után visszakapja az irányítást", await until(func() -> bool: return world._stage == RoomWorld.Stage.PLAY, 600))
	world.enter("cave", "terem")
	await steps(5)
	world.enter("arena", "barlang")
	await steps(5)
	check("visszatérve a szörny nincs ott, a templom nyitva", giant.act == A.GONE and temple.open)
	# A hínár cselez, de végül lecsap.
	var feints := 0
	for i in 30:
		seed(i)
		if randf() <= SnareWeed.TODO_FEINT:
			feints += 1
	check("a hínár néha cselez", feints > 3 and feints < 20, feints)
	await put("cave", 6905, 520)
	var room: CaveRoom = world.room
	check("a leső béka a maga termében él", room.loners.size() == 1 and room.in_den(room.loners[0], room.loners[0].position) and not room.in_hall(room.loners[0].position))
