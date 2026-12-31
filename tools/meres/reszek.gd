extends SceneTree
# Mennyi háromszög és rajzhívás jut egyes dolgokra (kép és árnyék külön)
func _init(): run()
func info(v, t): return [RenderingServer.viewport_get_render_info(v, t, RenderingServer.VIEWPORT_RENDER_INFO_PRIMITIVES_IN_FRAME), RenderingServer.viewport_get_render_info(v, t, RenderingServer.VIEWPORT_RENDER_INFO_DRAW_CALLS_IN_FRAME)]
func shot(v):
	RenderingServer.render_loop_enabled = true; for i in 2: await process_frame
	var r = info(v, RenderingServer.VIEWPORT_RENDER_INFO_TYPE_VISIBLE) + info(v, RenderingServer.VIEWPORT_RENDER_INFO_TYPE_SHADOW)
	RenderingServer.render_loop_enabled = false
	return r
func run():
	change_scene_to_file("res://scenes/world.tscn"); await process_frame; await process_frame; var w = current_scene; w.hud.settings()._tuned = SettingsMenu.machine(); RenderingServer.render_loop_enabled = false; load("res://scripts/languages.gd").choose(0)
	while w.loading: await process_frame
	w.stage.clock.hour = 14.0; w.stage.clock.set_process(false); w.stage.weather.rain = 0.0
	var probe = CostProbe.new()
	for hely in OS.get_cmdline_user_args():
		var d = hely.split(":"); w.enter(d[0]); w.player.global_position = Vector2(float(d[1]), -w.room.floor_height(float(d[1]), 0) - 34)
		for i in 60: await process_frame
		var v = root.get_viewport_rid(); var all = await shot(v)
		print("== ", hely, "  kép: ", all[0], " (", all[1], " hívás)  árnyék: ", all[2], " (", all[3], ")  Lamby képe: ", info(w.stage.rig.view_rid(), 0))
		var groups := {}
		for n: GeometryInstance3D in w.find_children("*", "GeometryInstance3D", true, false):
			if not n.is_visible_in_tree(): continue
			var look = n.material_override; var t = "?"
			if look is ShaderMaterial: t = look.shader.resource_path.get_file().get_basename()
			if n is MultiMeshInstance3D: t += " MM" + str(n.multimesh.mesh.get_faces().size() / 3)
			if n.cast_shadow == 3: t += " csak-árnyék"
			elif n.cast_shadow == 1: t += " +árnyék"
			if not groups.has(t): groups[t] = []
			groups[t].append(n)
		var rows = []
		for t in groups:
			for n in groups[t]: n.visible = false
			var r = await shot(v)
			for n in groups[t]: n.visible = true
			rows.append([all[0] - r[0], all[1] - r[1], all[2] - r[2], all[3] - r[3], t])
		rows.sort_custom(func(a, b): return a[0] + a[2] > b[0] + b[2])
		for r in rows.slice(0, 22): print("%8d %4d | %8d %4d  %s" % r)
	quit()
