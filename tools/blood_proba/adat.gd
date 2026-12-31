extends SceneTree
# A város háromszögei és lapnormálisai egy fájlba, és ugyanez a számítás GDScriptben mérve.
func _init():
	var ink = SolidMesh.new(); var rng = RandomNumberGenerator.new(); rng.seed = 4
	var pts := PackedVector3Array(); var nor := PackedVector3Array()
	for i in 1200: ink.rock(Vector3(rng.randf_range(-900, 900), rng.randf_range(0, 400), rng.randf_range(-900, 0)), Vector3(30, 20, 26), Color.GRAY, rng, 9, 6)
	pts = ink._points; nor = ink._normals
	var f = FileAccess.open("/tmp/bl/adat.bin", FileAccess.WRITE); f.store_32(pts.size()); f.store_buffer(pts.to_byte_array()); f.store_buffer(nor.to_byte_array()); f.close()
	var t := Time.get_ticks_usec(); var sums := {}
	for i in pts.size():
		var key := Vector3i((pts[i] * 8.0).round()); sums[key] = sums.get(key, Vector3.ZERO) + nor[i]
	var out := PackedVector3Array(); out.resize(pts.size())
	for i in pts.size():
		var n: Vector3 = sums[Vector3i((pts[i] * 8.0).round())]; out[i] = n.normalized() if n.length_squared() > 0.0001 else nor[i]
	print("GDScript: ", pts.size(), " pont, ", (Time.get_ticks_usec() - t) / 1000.0, " ms")
	f = FileAccess.open("/tmp/bl/gd.bin", FileAccess.WRITE); f.store_buffer(out.to_byte_array()); f.close(); quit()
