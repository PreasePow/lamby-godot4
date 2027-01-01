extends "res://tools/probak/proba.gd"
# A barlang rejtőző lényei: a hínár támadása, szorítása, levágása és a falhoz csapás; a slime-ok ragadása, összeolvadása és a fulladás.
var weed: SnareWeed
var bloom: SlimeBloom


func lurkers() -> bool:
	return true


func at(p: Vector2) -> void:
	player.global_position = p
	player.velocity = Vector2.ZERO
	player.reset_physics_interpolation()
	await steps(3)


func heal() -> void:
	world.health.current = 500.0
	world.shield.current = 0.0
	world.heal_bag.charges = 2


func run() -> void:
	SnareWeed.fickle = false
	await put("cave", 6905, 520)
	weed = world.room.lurkers[0]
	bloom = world.room.lurkers[3]
	check("a hínár rejtőzik", weed.mood == SnareWeed.Mood.HIDE)
	heal()
	await at(weed.root + Vector2(70, -130))
	var warned := await until(func() -> bool: return weed.mood == SnareWeed.Mood.STIR, 200)
	check("közelről fölébred, és előbb jelez", warned)
	# Aki elúszik, azt nem éri el.
	await at(weed.root + Vector2(-20, -60) + Vector2(420, -60))
	await until(func() -> bool: return weed.mood == SnareWeed.Mood.MISS, 200)
	check("aki elúszik, azt nem kapja el", weed.mood == SnareWeed.Mood.MISS and not player.is_held(), SnareWeed.Mood.keys()[weed.mood])
	await until(func() -> bool: return weed.mood == SnareWeed.Mood.HIDE, 200)
	heal()
	await at(weed.root + Vector2(70, -130))
	check("aki marad, azt elkapja", await until(func() -> bool: return weed.mood == SnareWeed.Mood.WRAP, 400) and player.is_held())
	await steps(30)
	var was: float = world.health.current
	await steps(138)
	var first: float = was - world.health.current
	was = world.health.current
	await steps(138)
	var second: float = was - world.health.current
	check("szorít, és 2,3 mp-enként gyorsabban fogy az élet", first > 15.0 and second > first * 1.3, [first, second])
	player.pull = Vector2(1, 0)
	await steps(30)
	check("kiúszni nem lehet belőle", player.is_held() and player.global_position.distance_to(weed.root) < 260.0)
	player.pull = Vector2.ZERO
	for i in 3:
		rig.attack(Vector2.RIGHT)
		await steps(40)
	check("három vágás után elengedi", not player.is_held() and weed.mood == SnareWeed.Mood.STUB, [weed._cuts, SnareWeed.Mood.keys()[weed.mood]])
	check("megúszta", world.health.current > 0.0, world.health.current)
	# A falhoz csapás.
	weed.begin()
	heal()
	world.health.current = 200.0
	await at(weed.root + Vector2(70, -130))
	await until(func() -> bool: return weed.mood == SnareWeed.Mood.WRAP, 400)
	var swung := await until(func() -> bool: return weed.mood == SnareWeed.Mood.SWING, 1200)
	check("a harc előtti élete ötödénél meglendíti", swung and world.health.current <= 41.0, world.health.current)
	check("a falhoz csapja, és meghal", await until(func() -> bool: return player.fallen, 120) and world._stage == RoomWorld.Stage.FALLEN)
	check("a falnál terül ki", world.room.shape.at(player.global_position) < 70.0, world.room.shape.at(player.global_position))
	check("utána újrakezdi, teli élettel", await until(func() -> bool: return world._stage == RoomWorld.Stage.PLAY, 900) and world.health.current == 500.0 and not player.fallen and not player.is_held())
	# Slime-ok.
	heal()
	await steps(30)
	check("hat slime ül a virágon", bloom.slimes.size() == 6 and bloom.slimes.all(func(one: Slime) -> bool: return one.mood == Slime.Mood.SIT))
	await at(bloom.root + Vector2(70, -150))
	check("követik", await until(func() -> bool: return bloom.slimes.any(func(one: Slime) -> bool: return one.mood == Slime.Mood.CHASE), 60))
	check("rátapadnak", await until(func() -> bool: return bloom.stuck() >= 2, 600), bloom.stuck())
	var some := bloom.stuck()
	check("ettől lassabb", player.slowed > 0.1, player.slowed)
	rig.attack(Vector2.RIGHT)
	await steps(40)
	var gone := bloom.slimes.filter(func(one: Slime) -> bool: return one.mood == Slime.Mood.GONE).size()
	check("egy vágás legfeljebb kettőt pukkaszt", gone >= 1 and gone <= 2, [some, gone])
	bloom.begin()
	heal()
	check("öttől összeolvadnak a fején", await until(func() -> bool: return bloom.is_big(), 1500))
	var head := rig.head_at()
	await steps(40)
	check("a fején ül", bloom._head.distance_to(rig.head_at()) < 12.0 and head != Vector2.ZERO)
	was = world.health.current
	await steps(120)
	check("előbb csak a levegő fogy", world.health.current == was and bloom.air < 0.85, bloom.air)
	for i in 4:
		rig.attack(Vector2.RIGHT)
		await steps(40)
	check("négy vágás szétszedi", not bloom.is_big(), bloom._hits_big)
	await steps(150)
	check("visszajön a levegője", bloom.air == 1.0, bloom.air)
	bloom.begin()
	heal()
	await at(bloom.root + Vector2(70, -150))
	await until(func() -> bool: return bloom.is_big(), 1500)
	await until(func() -> bool: return bloom.air < 0.4, 900)
	check("fél levegő alatt már sebződik", world.health.current < 500.0 and world.health.current > 0.0, world.health.current)
	check("ha elfogy a levegő, meghal", await until(func() -> bool: return player.fallen, 900) and bloom.air <= 0.01, bloom.air)
	check("ebből is újrakezdi", await until(func() -> bool: return world._stage == RoomWorld.Stage.PLAY, 900) and not bloom.is_big() and bloom.air == 1.0)
