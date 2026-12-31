extends SceneTree
# Rajzolási idő és háromszög sok helyen
func _init(): run()
func run():
	change_scene_to_file("res://scenes/world.tscn"); await process_frame; await process_frame; var w = current_scene
	w.hud.settings()._tuned = SettingsMenu.machine(); RenderingServer.render_loop_enabled = false
	var t0 = Time.get_ticks_msec()
	while w.loading: await process_frame
	print("betöltés ", Time.get_ticks_msec() - t0)
	w.stage.clock.set_process(false); w.stage.clock.hour = 14.0; w.stage.weather.set_process(false); w.stage.weather.rain = 0.0
	for hely in OS.get_cmdline_user_args():
		var d = hely.split(":"); if not w.ROOMS.has(d[0]): continue
		w.enter(d[0]); w.player.global_position = Vector2(float(d[1]), -w.room.floor_height(float(d[1]), 0) - 34)
		for i in 50: await process_frame
		RenderingServer.render_loop_enabled = true; for i in 3: await process_frame
		RenderingServer.render_loop_enabled = false
		var t = Time.get_ticks_usec(); for i in 3: RenderingServer.force_draw(false)
		root.get_texture().get_image(); t = (Time.get_ticks_usec() - t) / 3000.0
		var v = root.get_viewport_rid(); var r = w.stage.rig.view_rid()
		print("%-20s %6.0f ms  kép %d e  árnyék %d e  Lamby %d e  hívás %d" % [hely, t, RenderingServer.viewport_get_render_info(v, 0, 1) / 1000, RenderingServer.viewport_get_render_info(v, 1, 1) / 1000, RenderingServer.viewport_get_render_info(r, 0, 1) / 1000, RenderingServer.viewport_get_render_info(v, 0, 2)])
	quit()
