extends "res://tools/probak/proba.gd"
# A MachineCare döntései kitalált gépeken: hol áll meg a felbontás, ingázik-e, és mit csinál, ha nem a videókártya a lassú.


func waits() -> bool:
	return false


# seconds másodpercig fut egy gép: gpu ezredmásodperc 1080 sornál, cpu a többi; timer: látszik-e a videókártya ideje.
func drive(care: MachineCare, seconds: int, gpu: float, cpu: float, timer: bool, aim := 16.667, sync := true, heat := 0) -> int:
	var turns := 0
	var skip := false
	for i in seconds:
		var drawn := gpu * pow(care.lines() / 1080.0, 2.0)
		var frame := maxf(drawn, cpu)
		if sync:
			# Ami lekési a kijelző frissítését, a következőig vár; a valóságban a kettő keveréke látszik.
			frame = aim if frame <= aim else lerpf(frame, ceilf(frame / aim) * aim, 0.5)
		if skip:
			skip = false
			continue
		if care.judge(frame, drawn if timer else 0.0, aim, 1.0, heat):
			turns += 1
			skip = true
	return turns


func made(chosen: float, most: float) -> MachineCare:
	var care := MachineCare.new()
	care.set_ladder(chosen, most)
	return care


func run() -> void:
	while world.loading:
		await process_frame
	var care := made(1080.0, 1080.0)
	check("erős telefon: marad a beállítotton", drive(care, 120, 8.0, 3.0, false) == 0 and care.lines() == 1080.0, care.lines())
	care = made(1080.0, 1080.0)
	drive(care, 60, 24.0, 3.0, false)
	check("lassú telefon: addig csökken, amíg befér", 24.0 * pow(care.lines() / 1080.0, 2.0) <= 16.667 * 1.07 and care.lines() > 700.0, care.lines())
	var turns := drive(care, 600, 24.0, 3.0, false)
	check("tíz percig nem ingázik", turns <= 14, turns)
	drive(care, 60, 9.0, 3.0, false)
	drive(care, 180, 9.0, 3.0, false)
	check("könnyebb helyen visszanő", care.lines() == 1080.0, care.lines())
	care = made(1080.0, 1080.0)
	drive(care, 40, 5.0, 24.0, false)
	check("ha a processzor a lassú, nem rontja a képet", care.lines() == 1080.0, care.lines())
	care = made(1080.0, 2160.0)
	drive(care, 200, 3.0, 3.0, true)
	check("erős PC: fölmegy a kijelzőéig", care.lines() == 2160.0, care.lines())
	care = made(1080.0, 2160.0)
	turns = drive(care, 600, 7.0, 3.0, true)
	check("közepes PC: tartalékkal áll meg, ingázás nélkül", care.lines() > 1080.0 and 7.0 * pow(care.lines() / 1080.0, 2.0) < 16.667 * 0.83 and turns < 6, [care.lines(), turns])
	care = made(720.0, 2160.0)
	drive(care, 60, 60.0, 3.0, true)
	check("nagyon gyenge PC: a 720 alá is mehet", care.lines() < 720.0, care.lines())
	care = made(1080.0, 1080.0)
	care.step = 2
	drive(care, 120, 5.0, 3.0, false, 16.667, true, 2)
	check("meleg telefonon nem kér többet", care.step == 2, care.lines())
	check("8 mag, sok memória: 7 pálya épül egyszerre", MachineCare.builders(8, 4000.0) == 7)
	check("kevés szabad memória: kettő", MachineCare.builders(8, 250.0) == 2)
	check("egy mag: egy", MachineCare.builders(1, 4000.0) == 1)
	# A beállítás tényleg a képre hat.
	world.stage.set_sharpen(false)
	world.stage.set_lines(root.size.y)
	var before: float = root.scaling_3d_scale
	world.stage.set_lines(root.size.y * 0.5)
	check("a kért sorok számával rajzol", is_equal_approx(root.scaling_3d_scale, before * 0.5), root.scaling_3d_scale)
	world.stage.set_lines(0.0)
	check("nullára visszaáll a beállított", is_equal_approx(root.scaling_3d_scale, clampf(PlayerRig3D.TIERS[world.stage._quality] / root.size.y, 0.25, 2.0)), root.scaling_3d_scale)
	# Éles nagyítás: a kisebb kép külön nézetbe kerül, és ha nincs rá szükség, visszaáll.
	var sharp: SharpView = world.stage.sharp
	world.stage.set_sharpen(true)
	world.stage.set_lines(root.size.y * 0.5)
	check("kisebb képnél bekapcsol az éles nagyítás", sharp.on and root.disable_3d and absi(sharp.view.size.y - maxi(36, root.size.y / 2)) <= 1 and sharp.view.get_camera_3d() != null, sharp.view.size)
	check("ugyanazt a teret rajzolja", sharp.view.find_world_3d() == root.find_world_3d())
	world.stage.set_lines(root.size.y)
	check("teljes képnél visszaadja a gyökérnézetnek", not sharp.on and not root.disable_3d and root.get_camera_3d() != null)
	world.stage.set_lines(0.0)
	# A város zenéje.
	var music: PlaceMusic = world.place_music
	check("a városban szól a zene, ismétlődve", music.playing and not music.stream_paused and (music.stream as AudioStreamOggVorbis).loop)
	world.enter("forest_edge")
	await steps(150)
	check("az erdőben elhallgat", music.stream_paused, music.volume_db)
	world.enter("town")
	await steps(240)
	check("visszatérve folytatja", not music.stream_paused and music.volume_db > PlaceMusic.LOUD - 0.1, music.volume_db)
	# A vér a flaskában.
	var flask: FlaskLook = world.hud._flask
	check("tele van a flaska", flask.stage() == 3)
	world.heal_bag.charges = 1
	await steps(90)
	check("egy töltetnél az első fokozaton áll", flask.stage() == 1 and absf(flask._surface - FlaskLook.SURFACES[1]) < 0.02, flask._surface)
	await steps(500)
	check("nyugalomban elcsitul", absf(flask._lean) < 0.01 and absf(flask._lean_speed) < 0.1, flask._lean)
	player.set_move_left(true)
	var most := 0.0
	for i in 30:
		await steps(1)
		most = maxf(most, absf(flask._lean))
	player.set_move_left(false)
	check("induláskor megdől a vér", most > 0.03 and most < 0.25, most)
	# HDR: a kapcsoló tényleg átállítja a képet, és megmarad a beállításokban.
	var hdr: HdrMode = hud.settings()._hdr
	check("HDR alapból ki van kapcsolva", not hdr.on and not world.stage._environment.glow_enabled)
	(hud.settings().find_child("Hdr1", true, false) as Button).pressed.emit()
	await process_frame
	check("bekapcsolva HDR-ben számol és ragyog", hdr.on and world.stage._environment.glow_enabled and hdr._gain > 2.0, hdr._gain)
	hud.settings()._save()
	var kept := ConfigFile.new()
	kept.load(SettingsMenu.PATH)
	check("a beállítás megmarad", kept.get_value("graphics", "hdr", false))
	(hud.settings().find_child("Hdr0", true, false) as Button).pressed.emit()
	await process_frame
	check("kikapcsolva visszaáll", not hdr.on and not world.stage._environment.glow_enabled)
	hdr.set_display(true)
	var over := ConfigFile.new()
	check("a kijelzős HDR Direct3D 12-t kér a következő induláskor", over.load(HdrMode.OVERRIDE) == OK and over.get_value("rendering", "rendering_device/driver.windows") == "d3d12" and over.get_value("rendering", "renderer/rendering_method") == "mobile")
	hdr.set_display(false)
	check("kikapcsolva visszatér az OpenGL-hez", not FileAccess.file_exists(HdrMode.OVERRIDE))
