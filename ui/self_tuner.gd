class_name SelfTuner
extends Node
## Az első induláskor megméri, mit bír a gép, és ahhoz választ felbontást, árnyékot és élsimítást.
## A legnehezebb helyen mér (erdő, esőben), hogy játék közben mindenhol meglegyen legalább 45 FPS.

# Egy kép ennél tovább nem tarthat a mérés helyén (ezredmásodperc); 21 ms = 48 FPS.
const BUDGET := 21.0
# Váltás után ennyi képkockát hagy ki, és ennyi másodpercig mér (de legalább LEAST képkockát).
const SETTLE := 10
const SECONDS := 0.45
const LEAST := 8
const WHERE := 1500.0

# Fokozatok a legszebbtől a leggyorsabbig: felbontás, árnyék, élsimítás (a SettingsMenu sorszámai).
const DESKTOP: Array[Vector3i] = [
	Vector3i(3, 3, 2), Vector3i(3, 2, 2), Vector3i(2, 3, 2), Vector3i(2, 2, 2), Vector3i(1, 2, 2),
	Vector3i(1, 1, 1), Vector3i(0, 1, 1), Vector3i(0, 0, 0),
]
const MOBILE: Array[Vector3i] = [
	Vector3i(2, 2, 2), Vector3i(1, 2, 2), Vector3i(1, 1, 2), Vector3i(0, 1, 2), Vector3i(0, 0, 2),
]
const MIDDLE := Vector3i(1, 2, 2)


## Végigpróbálja a fokozatokat a középsőtől fölfelé vagy lefelé, és a legszebb elég gyorsat adja vissza.
func tune(world: RoomWorld) -> Vector3i:
	world.enter("forest")
	world.player.global_position = Vector2(WHERE, -world.room.floor_height(WHERE, 0.0))
	world.camera.snap(1.0)
	var weather := world.stage.weather
	var before := Vector2(weather.rain, weather.wet)
	var limit := Engine.max_fps
	Engine.max_fps = 0
	var sync := DisplayServer.window_get_vsync_mode()
	if OS.has_feature("pc"):
		DisplayServer.window_set_vsync_mode(DisplayServer.VSYNC_DISABLED)

	var steps := _steps()
	var at := steps.find(MIDDLE)
	var spent := await _time(world, steps[at])
	var fast := spent <= BUDGET
	# Ha elég gyors, addig megy fölfelé, amíg bírja; ha nem, addig lefelé, amíg kell.
	while fast and at > 0:
		if await _time(world, steps[at - 1]) > BUDGET:
			break
		at -= 1
	while not fast and at < steps.size() - 1:
		# Ha nagyon messze van a céltól, nagyobbat lép.
		at = mini(at + (2 if spent > BUDGET * 2.0 else 1), steps.size() - 1)
		if at == steps.size() - 1:
			break
		spent = await _time(world, steps[at])
		fast = spent <= BUDGET

	weather.rain = before.x
	weather.wet = before.y
	Engine.max_fps = limit
	DisplayServer.window_set_vsync_mode(sync)
	return steps[at]


# A kijelzőnél jóval nagyobb kép már csak lassítana, magától nem választja.
func _steps() -> Array[Vector3i]:
	var lines := float(get_window().size.y)
	var all := DESKTOP if OS.has_feature("pc") else MOBILE
	return all.filter(func(step: Vector3i) -> bool: return step.x <= 1 or PlayerRig3D.TIERS[step.x - 1] < lines)


# Egy kép átlagos ideje ezzel a beállítással.
func _time(world: RoomWorld, step: Vector3i) -> float:
	get_tree().call_group("graphics", "set_quality", step.x)
	get_tree().call_group("graphics", "set_details", step.y, step.z)
	for i in SETTLE:
		world.stage.weather.rain = 1.0
		await get_tree().process_frame
	var start := Time.get_ticks_usec()
	var frames := 0
	while frames < LEAST or Time.get_ticks_usec() - start < SECONDS * 1000000.0:
		world.stage.weather.rain = 1.0
		await get_tree().process_frame
		frames += 1
	var spent := (Time.get_ticks_usec() - start) / 1000.0 / frames
	print("Mérés: %dp, árnyék %d, élsimítás %d: %.1f ms" % [roundi(PlayerRig3D.TIERS[step.x]), step.y, step.z, spent])
	return spent
