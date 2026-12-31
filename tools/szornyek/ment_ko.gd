extends SceneTree
# Az osleny.py domborművéből hálót készít: ment_ko.gd BE.bin KI.res
# COLOR.a: 1 = csont, 0 = kőzet; UV.x: takarás. A játék színezi és simítja a falra.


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
	arrays[Mesh.ARRAY_TEX_UV] = file.get_buffer(count * 8).to_vector2_array()
	arrays[Mesh.ARRAY_INDEX] = file.get_buffer(int(head.faces) * 12).to_int32_array()
	var mesh := ArrayMesh.new()
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
	ResourceSaver.save(mesh, a[1], ResourceSaver.FLAG_COMPRESS)
	print(a[1], " ", FileAccess.get_file_as_bytes(a[1]).size() / 1024, " kB")
	quit()
