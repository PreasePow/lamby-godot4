extends SceneTree
# Hol akad meg a proci: a leglassabb lépések a városban futás közben. -- mérő(0..3) pálya eső(0/1)
var most := 0; var idok := []
func _init(): run()
func run():
	var a = OS.get_cmdline_user_args(); change_scene_to_file("res://scenes/world.tscn"); for i in 60: await process_frame
	var w = current_scene; w.enter(a[1]); for i in 10: await process_frame
	call_group("fps_meter", "show_level", int(a[0]))
	if a[2] == "1":
		var we = w.stage.weather; print("időjárás: ", we.get_property_list().filter(func(p): return p.usage & 4096).map(func(p): return p.name)); we.rain = 1.0; we.wet = 1.0
	Engine.max_fps = 60; for i in 120: await process_frame
	w.player.set_move_right(true); var p := []; var q := []
	for i in 1200:
		await process_frame
		p.append(Performance.get_monitor(Performance.TIME_PROCESS) * 1000.0); q.append(Performance.get_monitor(Performance.TIME_PHYSICS_PROCESS) * 1000.0)
		if i == 600: w.player.set_move_right(false); w.player.set_move_left(true)
	for l in [["process", p], ["fizika", q]]:
		var s = l[1].duplicate(); s.sort(); s.reverse(); print("mérő=%s %s eső=%s %s: átlag %.2f  legnagyobb %s" % [a[0], a[1], a[2], l[0], l[1].reduce(func(x, y): return x + y) / 1200.0, s.slice(0, 200, 12).map(func(x): return snappedf(x, 0.1))])
	quit()
