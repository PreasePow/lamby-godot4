extends SceneTree
# A hátizsák ikonja magából a 3D-s modellből: assets/ui/hatizsak.png. Futtatás: godot --path . -s tools/hatizsak/ikon.gd


func _init() -> void:
	run()


func run() -> void:
	var view := SubViewport.new()
	view.size = Vector2i(2048, 2048)
	view.transparent_bg = true
	view.own_world_3d = true
	view.msaa_3d = Viewport.MSAA_8X
	view.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	root.add_child(view)
	var bag := LambyBag.new()
	view.add_child(bag)
	bag.build(func(tone: Color, line: float) -> Material:
		var look := ShaderMaterial.new()
		look.shader = preload("res://shaders/lamby.gdshader")
		look.set_shader_parameter("part", 4)
		look.set_shader_parameter("plain", tone)
		var edge := ShaderMaterial.new()
		edge.shader = preload("res://shaders/lamby_outline.gdshader")
		edge.set_shader_parameter("width", line * 0.75)
		look.next_pass = edge
		return look)
	# A hátulja felől nézve látszik a fedele és a két csat.
	bag.rotation = Vector3(0.16, PI - 0.42, 0)
	var sun := DirectionalLight3D.new()
	sun.rotation = Vector3(-0.75, -0.55, 0)
	sun.light_energy = 0.85
	view.add_child(sun)
	var world := WorldEnvironment.new()
	world.environment = Environment.new()
	world.environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	world.environment.ambient_light_color = Color.WHITE
	world.environment.ambient_light_energy = 0.5
	view.add_child(world)
	var camera := Camera3D.new()
	camera.projection = Camera3D.PROJECTION_ORTHOGONAL
	camera.size = 70.0
	camera.current = true
	view.add_child(camera)
	camera.position = Vector3(0, 0, 60)
	for i in 6:
		await process_frame
	await RenderingServer.frame_post_draw
	var picture := view.get_texture().get_image()
	picture.convert(Image.FORMAT_RGBA8)
	var used := picture.get_used_rect()
	var wide := maxi(used.size.x, used.size.y) + 24
	var square := Image.create(wide, wide, false, Image.FORMAT_RGBA8)
	square.blit_rect(picture, used, Vector2i((wide - used.size.x) / 2, (wide - used.size.y) / 2))
	square.resize(256, 256, Image.INTERPOLATE_LANCZOS)
	square.save_png("res://assets/ui/hatizsak.png")
	quit()
