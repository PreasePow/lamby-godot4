extends SceneTree
## Kiméri, a közeli fenyők melyik rajzolt lapját takarják el mindig az elülső ágak: laponként külön színnel, 75 nézetből
## lefényképezi őket. A kiírt öt sor a SpruceTree.COVERED. Akkor kell, ha a SpruceTree.grow() változik.
## Futtatás: godot --path . --rendering-method gl_compatibility -s tools/fenyolap/takaras.gd

# Ennél kevesebb képpont egyik nézetben sem látszik (1080 soros képen).
const LEAST := 20
const PAINT := """shader_type spatial; render_mode unshaded, cull_disabled, shadows_disabled;
uniform sampler2D sheet : filter_linear;
void fragment() { if (texture(sheet, UV2).a < 0.45) discard; ALBEDO = OUTPUT_IS_SRGB ? COLOR.rgb : mix(pow((COLOR.rgb + 0.055) / 1.055, vec3(2.4)), COLOR.rgb / 12.92, lessThan(COLOR.rgb, vec3(0.04045))); }"""


func _init() -> void:
	_run()


func _run() -> void:
	var view := SubViewport.new()
	view.size = Vector2i(900, 1300)
	view.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	view.own_world_3d = true
	root.add_child(view)
	var world := WorldEnvironment.new()
	world.environment = Environment.new()
	world.environment.background_mode = Environment.BG_COLOR
	world.environment.background_color = Color.BLACK
	view.add_child(world)
	var camera := Camera3D.new()
	view.add_child(camera)
	camera.make_current()
	var look := ShaderMaterial.new()
	look.shader = Shader.new()
	look.shader.code = PAINT
	look.set_shader_parameter("sheet", SpruceTree.SHEET)
	for kind in 5:
		var ink := SpruceTree.grown(kind, Color.WHITE, Color.WHITE, 2)
		var count := ink.count()
		var tones := PackedColorArray()
		for i in count * 3:
			var n := i / 3
			tones.append(Color8(40 + n % 40 * 5, 40 + n / 40 % 40 * 5, 40 + n / 1600 * 5))
		var arrays := []
		arrays.resize(Mesh.ARRAY_MAX)
		arrays[Mesh.ARRAY_VERTEX] = ink._points
		arrays[Mesh.ARRAY_COLOR] = tones
		arrays[Mesh.ARRAY_TEX_UV2] = ink._cells
		var node := MeshInstance3D.new()
		node.mesh = ArrayMesh.new()
		node.mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
		node.material_override = look
		node.scale = Vector3.ONE * 0.01
		view.add_child(node)
		var most := PackedInt32Array()
		most.resize(count)
		for turn: float in [-0.44, -0.22, 0.0, 0.22, 0.44]:
			node.rotation.y = turn
			for x: float in [-7.0, -3.5, 0.0, 3.5, 7.0]:
				for y: float in [1.0, 3.0, 6.0]:
					# Eltolt látómező, mint a játékban: a fa a kép közepén marad.
					camera.position = Vector3(x, y, 13.5)
					camera.set_frustum(6.6 / 13.5, Vector2(-x, 2.9 - y) / 13.5, 1.0, 40.0)
					await process_frame
					await RenderingServer.frame_post_draw
					var shot := view.get_texture().get_image()
					shot.convert(Image.FORMAT_RGB8)
					var data := shot.get_data()
					var sums := {}
					for i in range(0, data.size(), 3):
						if data[i] > 30:
							var n := roundi((data[i] - 40) / 5.0) + 40 * roundi((data[i + 1] - 40) / 5.0) + 1600 * roundi((data[i + 2] - 40) / 5.0)
							sums[n] = sums.get(n, 0) + 1
					for n: int in sums:
						if n < count:
							most[n] = maxi(most[n], sums[n])
		var marks := PackedByteArray()
		marks.resize((count + 7) / 8)
		for n in count:
			if most[n] < LEAST:
				marks[n / 8] |= 1 << (n % 8)
		print('\t"%s",' % Marshalls.raw_to_base64(marks))
		node.queue_free()
	quit()
