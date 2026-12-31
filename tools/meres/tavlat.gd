extends SceneTree
# Távlati kép: -- pálya bal jobb magasság(m) név
func _init(): run()
func run():
	var a = OS.get_cmdline_user_args(); change_scene_to_file("res://scenes/world.tscn"); await process_frame; await process_frame; var w = current_scene; w.hud.settings()._tuned = RenderingServer.get_video_adapter_name(); RenderingServer.render_loop_enabled = false
	while w.loading: await process_frame
	for i in 20: await process_frame
	w.hud.visible = false; w.enter(a[0]); w.camera.set_physics_process(false); w.player.set_physics_process(false); w.set_physics_process(false)
	var from = float(a[1]); var to = float(a[2]); var view = root.get_visible_rect().size; var z = view.x / (to - from)
	var far = 12.0 / z; w.stage.distance = far; w.stage.raise = float(a[3]); w.camera.zoom = Vector2.ONE * z
	var m = w.stage._mood.duplicate(); var r = m.mist_range; m.mist_range = Vector4(r.x + far - 12.0, r.y + far - 12.0, r.z, r.w); w.stage._mood = m
	w.stage._sun.directional_shadow_max_distance = far + 40.0; RenderingServer.directional_shadow_atlas_set_size(8192, true); root.scaling_3d_scale = 1.0; root.msaa_3d = 2
	for i in 20:
		w.stage.clock.hour = 16.3; w.stage.weather.rain = 0.0; w.camera.global_position = Vector2((from + to) * 0.5, float(a[5])); w.camera.reset_physics_interpolation(); await process_frame
	RenderingServer.render_loop_enabled = true; for i in 3: await process_frame
	root.get_texture().get_image().save_png("/tmp/tav_%s.png" % a[4]); print("KÉP ", a[4], " távolság ", far, " kép ", root.size); quit()
