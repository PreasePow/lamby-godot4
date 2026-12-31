extends SceneTree
func _init(): run()
func run():
	var S = load("res://scripts/solid_mesh.gd"); S.blood = OS.get_cmdline_user_args()[0] == "blood"; var ki := ""; var t = Time.get_ticks_usec()
	change_scene_to_file("res://scenes/world.tscn"); await process_frame; await process_frame
	ki += "varos %d ms (normal %d)  " % [(Time.get_ticks_usec() - t) / 1000, S.ido / 1000]
	for r in ["forest", "lake", "shop"]:
		S.ido = 0; t = Time.get_ticks_usec(); current_scene.enter(r); ki += "%s %d ms (normal %d)  " % [r, (Time.get_ticks_usec() - t) / 1000, S.ido / 1000]
		await process_frame
	print(OS.get_cmdline_user_args()[0], ": ", ki); quit()
