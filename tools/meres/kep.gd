extends SceneTree
# -- NÉV pálya:x pálya:x ...
func _init(): run()
func run():
	var a = OS.get_cmdline_user_args()
	seed(5); RenderingServer.render_loop_enabled = false
	change_scene_to_file("res://scenes/world.tscn")
	await process_frame; await process_frame
	var w = current_scene; w.hud.settings()._tuned = RenderingServer.get_video_adapter_name()
	while w.loading: await process_frame
	for i in 20: await process_frame
	for q in a.slice(1):
		var r = q.split(":")[0]; var x = float(q.split(":")[1])
		w.enter(r); for i in 5: await process_frame
		var p = root.find_child("Player", true, false); p.global_position.x = x
		var land = w.find_children("*", "", true, false).filter(func(n): return n is LevelRoom)
		p.global_position.y = -9999.0
		var ray = PhysicsRayQueryParameters2D.create(Vector2(x, -3000), Vector2(x, 3000)); await physics_frame
		var hit = p.get_world_2d().direct_space_state.intersect_ray(ray); p.global_position.y = (hit.position.y - 40.0) if hit else 0.0
		for i in 90: await process_frame
		RenderingServer.render_loop_enabled = true
		for i in 3: await process_frame
		var im = root.get_texture().get_image(); im.save_png("/tmp/p_%s_%s_%d.png" % [a[0], r, x])
		var id = root.get_viewport_rid()
		print("KÉP ", a[0], " ", q, " kép ", RenderingServer.viewport_get_render_info(id, 0, 1), " árnyék ", RenderingServer.viewport_get_render_info(id, 1, 1), " hívás ", Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME), " össz ", Performance.get_monitor(Performance.RENDER_TOTAL_PRIMITIVES_IN_FRAME))
		RenderingServer.render_loop_enabled = false
	quit()
