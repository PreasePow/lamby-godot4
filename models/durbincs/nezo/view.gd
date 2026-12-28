extends SceneTree
# használat: godot --path . -s view.gd -- stills|turn [modell.glb] [kimeneti mappa]
func _initialize() -> void:
	_run()
func _run() -> void:
	var args := OS.get_cmdline_user_args()
	var mode := args[0]
	var here := ProjectSettings.globalize_path("res://")
	var model := args[1] if args.size() > 1 else here.path_join("../durbincs_3d.glb")
	var out := args[2] if args.size() > 2 else here.path_join("kepek")
	DirAccess.make_dir_recursive_absolute(out)
	var size := Vector2i(1600, 1300) if mode == "stills" else Vector2i(1080, 1080)
	RenderingServer.directional_shadow_atlas_set_size(8192, true)
	RenderingServer.directional_soft_shadow_filter_set_quality(RenderingServer.SHADOW_QUALITY_SOFT_HIGH)
	var vp := SubViewport.new()
	vp.size = size * 2 if mode == "stills" else size
	vp.msaa_3d = Viewport.MSAA_4X
	vp.own_world_3d = true
	vp.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	root.add_child(vp)
	var doc := GLTFDocument.new()
	var st := GLTFState.new()
	doc.append_from_file(model, st)
	var fish := doc.generate_scene(st)
	var pivot := Node3D.new()
	vp.add_child(pivot)
	pivot.add_child(fish)
	fish.position = Vector3(0, 0, 1.2)
	var line := ShaderMaterial.new()
	line.shader = load("res://line.gdshader")
	for m: MeshInstance3D in fish.find_children("*", "MeshInstance3D", true, false):
		for i in m.mesh.get_surface_count():
			var mat: StandardMaterial3D = m.mesh.surface_get_material(i)
			if mat == null:
				mat = StandardMaterial3D.new()
			mat = mat.duplicate()
			mat.diffuse_mode = BaseMaterial3D.DIFFUSE_LAMBERT_WRAP
			if mat.albedo_texture == null:
				mat.vertex_color_use_as_albedo = true
				mat.vertex_color_is_srgb = true
				mat.roughness = 0.3 if m.name.begins_with("korom") else 0.75
			mat.metallic_specular = 0.35
			if m.name.begins_with("szor"):
				var hair := ShaderMaterial.new()
				hair.shader = load("res://hair.gdshader")
				var im := mat.albedo_texture.get_image()
				im.clear_mipmaps()
				im.generate_mipmaps()
				hair.set_shader_parameter("tuft", ImageTexture.create_from_image(im))
				hair.render_priority = 1
				m.set_surface_override_material(i, hair)
				m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
				continue
			if String(m.name).begins_with("uszo"):
				mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA_DEPTH_PRE_PASS
				mat.cull_mode = BaseMaterial3D.CULL_DISABLED
				mat.albedo_color = Color(0.93, 0.90, 0.83)
				mat.emission_enabled = true
				mat.emission = Color.BLACK
				mat.emission_operator = BaseMaterial3D.EMISSION_OP_ADD
				mat.emission_texture = mat.albedo_texture
				mat.emission_energy_multiplier = 0.05
			mat.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS_ANISOTROPIC
			if m.name.begins_with("test") or m.name.begins_with("lab"):
				mat.next_pass = line
			m.set_surface_override_material(i, mat)
	var env := Environment.new()
	env.background_mode = Environment.BG_COLOR
	env.background_color = Color(0.90, 0.93, 0.94)
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color(0.93, 0.96, 1.0)
	env.ambient_light_energy = 0.56
	var we := WorldEnvironment.new()
	we.environment = env
	vp.add_child(we)
	var sun := DirectionalLight3D.new()
	sun.light_energy = 0.50
	sun.light_color = Color(1, 0.97, 0.9)
	sun.rotation_degrees = Vector3(-44, 52, 0)
	sun.shadow_enabled = true
	sun.shadow_blur = 2.0
	sun.directional_shadow_max_distance = 60
	vp.add_child(sun)
	var fill := DirectionalLight3D.new()
	fill.light_energy = 0.22
	fill.rotation_degrees = Vector3(-20, -125, 0)
	vp.add_child(fill)
	var ground := MeshInstance3D.new()
	var disc := CylinderMesh.new()
	disc.top_radius = 7.2
	disc.bottom_radius = 7.2
	disc.height = 0.2
	disc.radial_segments = 128
	ground.mesh = disc
	ground.position.y = -0.1
	var gm := StandardMaterial3D.new()
	gm.albedo_color = Color(0.55, 0.60, 0.61)
	gm.roughness = 1.0
	ground.material_override = gm
	vp.add_child(ground)
	var cam := Camera3D.new()
	cam.fov = 24
	vp.add_child(cam)
	await process_frame
	if mode == "stills":
		var shots := {"oldal": [90, 5, 40], "haromnegyed": [50, 10, 42], "szembol": [8, 6, 40], "hatulrol": [215, 14, 42], "lab": [62, 8, 19], "labfej": [40, 22, 8], "comb": [128, 3, 19], "fej": [58, 6, 17]}
		for key: String in shots:
			var s: Array = shots[key]
			_place(cam, s[0], s[1], s[2], Vector3(0, 6.3, 0) if s[2] > 20 else (Vector3(0, 3.0, 1.8) if key == "lab" else (Vector3(0, 4.6, 1.2) if key == "comb" else (Vector3(0.6, 0.5, 2.6) if key == "labfej" else Vector3(0, 8.6, 4.0)))))
			for i in 4: await process_frame
			var im := vp.get_texture().get_image()
			im.resize(size.x, size.y, Image.INTERPOLATE_LANCZOS)
			im.save_png(out.path_join("%s.png" % key))
	else:
		var n := 240
		for i in n + 3:
			_place(cam, 90.0 - 360.0 * i / n, 7.0, 40, Vector3(0, 6.3, 0))
			await process_frame
			await RenderingServer.frame_post_draw
			vp.get_texture().get_image().save_jpg(out.path_join("%04d.jpg" % i), 0.95)
	quit()
func _place(cam: Camera3D, yaw: float, pitch: float, dist: float, at: Vector3) -> void:
	var y := deg_to_rad(yaw)
	var p := deg_to_rad(pitch)
	cam.position = at + Vector3(sin(y) * cos(p), sin(p), cos(y) * cos(p)) * dist
	cam.look_at(at)
