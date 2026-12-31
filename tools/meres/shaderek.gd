extends SceneTree
# Betöltés után játék közben kell-e még shadert fordítani? -- RT kép
func _init(): run()
func szam(): return ["CANVAS", "MESH", "SURFACE", "DRAW", "SPECIALIZATION"].map(func(n): return int(Performance.get_monitor(ClassDB.class_get_integer_constant("Performance", "PIPELINE_COMPILATIONS_" + n))))
func run():
	var a = OS.get_cmdline_user_args(); change_scene_to_file("res://scenes/world.tscn"); await process_frame; await process_frame
	var w = current_scene; w.hud.settings()._tuned = RenderingServer.get_video_adapter_name(); call_group("raytracing", "set_raytracing", a[0] == "1"); if w.get("loading") == true: await w.loaded
	for i in 3: await process_frame
	print("KÉP betöltés után fordítva (canvas, mesh, felület, rajz, külön): ", szam())
	for q in [["town", 1200], ["forest", 1500], ["lake", 1500], ["lake", 1900]]:
		w.enter(q[0]); w.player.global_position = Vector2(q[1], -w.room.floor_height(q[1], 0.0) - 40); w.camera.snap(1.0)
		if q[0] == "forest": w.stage.weather.rain = 1.0; w.stage.weather.wet = 1.0
		for i in 4: await process_frame
		root.get_texture().get_image().save_png("/tmp/c_%s_%s_%d.png" % [a[1], q[0], q[1]])
		print("KÉP ", q, " ", szam(), " msaa ", root.msaa_3d, " fxaa ", root.screen_space_aa)
	quit()
