extends SceneTree
# Első indulás: önbeállítás, aztán újraindítás és a gomb
func _init(): run()
func run():
	var t = Time.get_ticks_msec(); change_scene_to_file("res://scenes/world.tscn"); await process_frame; await process_frame; var w = current_scene; var k := 0
	while w.loading:
		await process_frame
		if Time.get_ticks_msec() - t > 6000 and k == 0: k = 1; root.get_texture().get_image().save_png("/tmp/toltes.png")
	print("KÉP kész ", Time.get_ticks_msec() - t, " ms; limit ", Engine.max_fps, " lépték ", root.scaling_3d_scale, " eső ", w.stage.weather.rain, " pálya ", w._built.find_key(w.room), " ", w.player.global_position)
	print("KÉP ", FileAccess.get_file_as_string("user://settings.cfg").replace("\n", " "))
	if OS.get_cmdline_user_args()[0] == "gomb":
		w.enter("lake"); w.player.global_position = Vector2(1200, -w.room.floor_height(1200, 0) - 34); for i in 20: await process_frame
		var p = w.player.global_position; w.tune(); while w.loading: await process_frame
		for i in 5: await process_frame
		print("KÉP gomb után: ", w._built.find_key(w.room), " ", p, " -> ", w.player.global_position)
	quit()
