extends SceneTree
func _init(): run()
func run():
	change_scene_to_file("res://scenes/world.tscn"); await process_frame; await process_frame; var w = current_scene; w.hud.settings()._tuned = RenderingServer.get_video_adapter_name(); RenderingServer.render_loop_enabled = false
	while w.loading: await process_frame
	var m = w.hud.settings()._windows
	for i in [2, 0, 2, 1, 2]:
		await m.choose(i); for k in 5: await process_frame
		print("KÉP mód ", i, " ablak ", root.position, " ", root.size, " keret nélküli ", root.borderless, " lépték ", snappedf(root.scaling_3d_scale, 0.001), " megjegyzett ", m.kept)
	m.which = 1; await m._cover(); print("KÉP dedikált: ", root.position, " ", root.size, " kijelző ", DisplayServer.screen_get_size()); quit()
