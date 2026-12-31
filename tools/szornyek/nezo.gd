extends SceneTree
# Közeli képek a kész hálóról: nezo.gd KI.png HÁLÓ.res...


func _init() -> void:
	run()


func run() -> void:
	var a := OS.get_cmdline_user_args()
	var world := Node3D.new()
	root.add_child(world)
	var env := WorldEnvironment.new()
	env.environment = Environment.new()
	env.environment.background_mode = Environment.BG_COLOR
	env.environment.background_color = Color(0.07, 0.12, 0.16)
	world.add_child(env)
	RenderingServer.global_shader_parameter_set("figure_spot", Vector4(1.2, 0.2, 2, 0))
	var row := 0
	for path in a.slice(1):
		for k in 3:
			var node := MeshInstance3D.new()
			node.mesh = load(path)
			var look := ShaderMaterial.new()
			look.shader = load("res://shaders/deep_frog.gdshader")
			look.set_shader_parameter("scales", load("res://assets/world/pikkely.png"))
			look.set_shader_parameter("light", Vector3(0.62, 0.78, 0.86))
			var line := ShaderMaterial.new()
			line.shader = load("res://shaders/deep_line.gdshader")
			look.next_pass = line
			node.material_override = look
			node.scale = Vector3.ONE * 0.01
			node.position = Vector3([-2.0, 0.75, 2.6][k], -row * 1.75, 0)
			node.rotation.y = [-0.5, 0.0, -1.25][k]
			world.add_child(node)
		row += 1
	var camera := Camera3D.new()
	camera.projection = Camera3D.PROJECTION_ORTHOGONAL
	camera.size = 1.75 * row
	camera.position = Vector3(0, -0.875 * (row - 1) - 0.05, 10)
	world.add_child(camera)
	for i in 4:
		await process_frame
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png(a[0])
	quit()
