extends SceneTree
# A festett (textúrás) szobrokból csontozott hálót készít: ment_festett.gd BE.bin KI.res


func _init() -> void:
	var a := OS.get_cmdline_user_args()
	var file := FileAccess.open(a[0], FileAccess.READ)
	if file == null:
		printerr("nincs meg: ", a[0])
		quit(1)
		return
	var head: Dictionary = JSON.parse_string(file.get_buffer(file.get_32()).get_string_from_utf8())
	var count := int(head.points)
	var arrays := []
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX] = file.get_buffer(count * 12).to_vector3_array()
	arrays[Mesh.ARRAY_NORMAL] = file.get_buffer(count * 12).to_vector3_array()
	arrays[Mesh.ARRAY_TANGENT] = file.get_buffer(count * 16).to_float32_array()
	arrays[Mesh.ARRAY_TEX_UV] = file.get_buffer(count * 8).to_vector2_array()
	arrays[Mesh.ARRAY_BONES] = file.get_buffer(count * 16).to_int32_array()
	arrays[Mesh.ARRAY_WEIGHTS] = file.get_buffer(count * 16).to_float32_array()
	arrays[Mesh.ARRAY_INDEX] = file.get_buffer(int(head.faces) * 12).to_int32_array()
	# A vonal.gd színt is vár; itt végig fehér.
	var white := PackedColorArray()
	white.resize(count)
	white.fill(Color.WHITE)
	arrays[Mesh.ARRAY_COLOR] = white
	var mesh := ArrayMesh.new()
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
	var joints := {}
	for one: Array in head.bones:
		joints[one[0]] = Vector3(one[1], one[2], one[3])
	mesh.set_meta("joints", joints)
	ResourceSaver.save(mesh, a[1], ResourceSaver.FLAG_COMPRESS)
	print(a[1], " ", FileAccess.get_file_as_bytes(a[1]).size() / 1024, " kB")
	quit()
