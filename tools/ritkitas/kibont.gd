extends SceneTree
# Egy kész hálót visszaír abba az alakba, amit a ritkit.py olvas: kibont.gd HÁLÓ.res KI.bin
# A sorrend ugyanaz, mint a szobor.py és az osleny.py kimenetében, ezért utána a ment.gd vagy a ment_ko.gd készít belőle újra hálót.


func _init() -> void:
	var a := OS.get_cmdline_user_args()
	var mesh: ArrayMesh = load(a[0])
	var arrays := mesh.surface_get_arrays(0)
	var bones := []
	var joints: Dictionary = mesh.get_meta("joints", {})
	for bone: String in joints:
		var at: Vector3 = joints[bone]
		bones.append([bone, at.x, at.y, at.z])
	var head := JSON.stringify({"points": arrays[Mesh.ARRAY_VERTEX].size(), "faces": arrays[Mesh.ARRAY_INDEX].size() / 3, "bones": bones}).to_utf8_buffer()
	var file := FileAccess.open(a[1], FileAccess.WRITE)
	file.store_32(head.size())
	file.store_buffer(head)
	var kinds := [Mesh.ARRAY_VERTEX, Mesh.ARRAY_NORMAL, Mesh.ARRAY_COLOR, Mesh.ARRAY_BONES, Mesh.ARRAY_WEIGHTS, Mesh.ARRAY_CUSTOM0, Mesh.ARRAY_TEX_UV, Mesh.ARRAY_TEX_UV2, Mesh.ARRAY_INDEX]
	for kind: int in kinds:
		if arrays[kind] != null:
			# A színek lebegőpontosan kellenek, a többi már az.
			file.store_buffer(arrays[kind].to_byte_array())
	file.close()
	print(a[1], " ", head.get_string_from_utf8().left(60))
	quit()
