extends SceneTree
# A szobor.py kimenetéből csontozott hálót készít: ment.gd BE.bin KI.res


func _init() -> void:
	var a := OS.get_cmdline_user_args()
	var file := FileAccess.open(a[0], FileAccess.READ)
	var head: Dictionary = JSON.parse_string(file.get_buffer(file.get_32()).get_string_from_utf8())
	var count := int(head.points)
	var arrays := []
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX] = file.get_buffer(count * 12).to_vector3_array()
	arrays[Mesh.ARRAY_NORMAL] = file.get_buffer(count * 12).to_vector3_array()
	arrays[Mesh.ARRAY_COLOR] = file.get_buffer(count * 16).to_color_array()
	arrays[Mesh.ARRAY_BONES] = file.get_buffer(count * 16).to_int32_array()
	arrays[Mesh.ARRAY_WEIGHTS] = file.get_buffer(count * 16).to_float32_array()
	# A pikkelyek helye (CUSTOM0), UV: a két vetület aránya és a borítás, UV2.x: a méretük.
	arrays[Mesh.ARRAY_CUSTOM0] = file.get_buffer(count * 12).to_float32_array()
	arrays[Mesh.ARRAY_TEX_UV] = file.get_buffer(count * 8).to_vector2_array()
	arrays[Mesh.ARRAY_TEX_UV2] = file.get_buffer(count * 8).to_vector2_array()
	arrays[Mesh.ARRAY_INDEX] = file.get_buffer(int(head.faces) * 12).to_int32_array()
	var mesh := ArrayMesh.new()
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays, [], {}, Mesh.ARRAY_CUSTOM_RGB_FLOAT << Mesh.ARRAY_FORMAT_CUSTOM0_SHIFT)
	var joints := {}
	for one: Array in head.bones:
		joints[one[0]] = Vector3(one[1], one[2], one[3])
	mesh.set_meta("joints", joints)
	ResourceSaver.save(mesh, a[1], ResourceSaver.FLAG_COMPRESS)
	print(a[1], " ", FileAccess.get_file_as_bytes(a[1]).size() / 1024, " kB")
	quit()
