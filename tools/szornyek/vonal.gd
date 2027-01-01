extends SceneTree
# A békák körvonalának ritkább hálója (a test a részletes marad): vonal.gd SZOBOR.res KI_vonal.res
# A lapokat a ritkit.py válogatja; a megmaradó pontok a testéi, így a csontokkal is ugyanúgy mozognak.


func _init() -> void:
	var a := OS.get_cmdline_user_args()
	var full: ArrayMesh = load(a[0])
	var from := full.surface_get_arrays(0)
	var points: PackedVector3Array = from[Mesh.ARRAY_VERTEX]
	var order: PackedInt32Array = from[Mesh.ARRAY_INDEX]
	var file := FileAccess.open("user://ritkit_be.bin", FileAccess.WRITE)
	file.store_32(points.size())
	file.store_32(order.size())
	file.store_buffer(points.to_byte_array())
	file.store_buffer((from[Mesh.ARRAY_NORMAL] as PackedVector3Array).to_byte_array())
	file.store_buffer((from[Mesh.ARRAY_COLOR] as PackedColorArray).to_byte_array())
	file.store_buffer(order.to_byte_array())
	file.close()
	var out := []
	var code := OS.execute("python3", [ProjectSettings.globalize_path("res://tools/szornyek/ritkit.py"), ProjectSettings.globalize_path("user://ritkit_be.bin"), ProjectSettings.globalize_path("user://ritkit_ki.bin"), "2.2"], out, true)
	print(code, " ", out)
	order = FileAccess.get_file_as_bytes("user://ritkit_ki.bin").to_int32_array()
	# Csak a használt pontok maradnak.
	var seat := {}
	var kept := []
	kept.resize(Mesh.ARRAY_MAX)
	for kind: int in [Mesh.ARRAY_VERTEX, Mesh.ARRAY_NORMAL, Mesh.ARRAY_BONES, Mesh.ARRAY_WEIGHTS]:
		kept[kind] = from[kind].slice(0, 0)
	for i in order.size():
		var old := order[i]
		if not seat.has(old):
			seat[old] = seat.size()
			for kind: int in [Mesh.ARRAY_VERTEX, Mesh.ARRAY_NORMAL]:
				kept[kind].append(from[kind][old])
			for kind: int in [Mesh.ARRAY_BONES, Mesh.ARRAY_WEIGHTS]:
				kept[kind].append_array(from[kind].slice(old * 4, old * 4 + 4))
		order[i] = seat[old]
	kept[Mesh.ARRAY_INDEX] = order
	var mesh := ArrayMesh.new()
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, kept)
	ResourceSaver.save(mesh, a[1], ResourceSaver.FLAG_COMPRESS)
	print(a[1], " ", order.size() / 3, " háromszög, ", FileAccess.get_file_as_bytes(a[1]).size() / 1024, " kB")
	quit()
