extends SceneTree
## Lefényképezi a fenyőket szemből, két elfordítással, a távoli fák lapjaihoz (SpruceCard).
## Futtatás: godot --path . --rendering-method gl_compatibility -s tools/fenyolap/fotoz.gd -- MAPPA
## Utána: python3 tools/fenyolap/osszerak.py MAPPA

const SIZE := Vector2i(1200, 1920)
const DARK := Color(0.19, 0.33, 0.33)
const LIGHT := Color(0.43, 0.59, 0.46)


func _init() -> void:
	_run()


func _run() -> void:
	var folder := OS.get_cmdline_user_args()[0]
	var view := SubViewport.new()
	view.size = SIZE
	view.own_world_3d = true
	view.transparent_bg = true
	view.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	root.add_child(view)
	var camera := Camera3D.new()
	view.add_child(camera)
	camera.projection = Camera3D.PROJECTION_ORTHOGONAL
	camera.size = SpruceCard.HIGH
	camera.position = Vector3(0, SpruceCard.LOW + SpruceCard.HIGH * 0.5, 500)
	camera.far = 1000.0
	camera.make_current()
	var look := ShaderMaterial.new()
	look.shader = load("res://tools/fenyolap/lap.gdshader")
	look.set_shader_parameter("sheet", SpruceTree.SHEET)
	var tree := MeshInstance3D.new()
	tree.material_override = look
	view.add_child(tree)
	for n in 10:
		tree.mesh = SpruceTree.leaves(n % 5, DARK, LIGHT, 1).mesh()
		tree.rotation.y = n / 5 * 2.2 + n * 0.7
		for directions: bool in [false, true]:
			look.set_shader_parameter("directions", directions)
			for i in 3:
				await process_frame
			view.get_texture().get_image().save_png("%s/%s_%d.png" % [folder, "irany" if directions else "szin", n])
	print("kész")
	quit()
