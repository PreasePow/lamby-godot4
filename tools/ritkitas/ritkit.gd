extends SceneTree
# Lamby részeinek ritkítása a Godot beépített egyszerűsítőjével: ritkit.gd HIBA  (alak eltérése a mérethez képest, pl. 0.004)
# Az eredeti hálók a gitben, a 0.125-ös változatban vannak meg.
func _init() -> void:
	var limit := float(OS.get_cmdline_user_args()[0])
	for part: String in ["head", "torso", "scarf", "foot", "hand", "tail"]:
		var path := "res://assets/lamby/%s.res" % part
		var mesh: ArrayMesh = load(path)
		var made := ArrayMesh.new()
		for i in mesh.get_surface_count():
			var arrays := mesh.surface_get_arrays(i)
			var ink := ImporterMesh.new()
			ink.add_surface(Mesh.PRIMITIVE_TRIANGLES, arrays, [], {}, null, "", mesh.surface_get_format(i) & ~Mesh.ARRAY_FLAG_COMPRESS_ATTRIBUTES)
			ink.generate_lods(60.0, 25.0, [])
			var full: int = arrays[Mesh.ARRAY_INDEX].size() / 3 if arrays[Mesh.ARRAY_INDEX] != null else arrays[Mesh.ARRAY_VERTEX].size() / 3
			var best: PackedInt32Array = arrays[Mesh.ARRAY_INDEX]
			var list := []
			for k in ink.get_surface_lod_count(0):
				var size := ink.get_surface_lod_size(0, k) / mesh.get_aabb().get_longest_axis_size()
				var some := ink.get_surface_lod_indices(0, k)
				list.append([some.size() / 3, snappedf(size, 0.0001)])
				if k == 0 and size <= limit:
					best = some
			print(part, " ", full, " → ", best.size() / 3, "  fokozatok: ", list)
			arrays[Mesh.ARRAY_INDEX] = best
			var tool := SurfaceTool.new()
			tool.create_from_arrays(arrays)
			tool.deindex()
			tool.index()
			tool.optimize_indices_for_cache()
			made.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, tool.commit_to_arrays(), [], {}, mesh.surface_get_format(i) & (0xFFF << Mesh.ARRAY_FORMAT_CUSTOM0_SHIFT))
			made.surface_set_name(i, mesh.surface_get_name(i))
		if limit > 0.0:
			ResourceSaver.save(made, path, ResourceSaver.FLAG_COMPRESS)
	quit()
