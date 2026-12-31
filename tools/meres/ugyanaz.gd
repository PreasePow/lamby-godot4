extends SceneTree
# Ugyanaz-e minden háló, akár egymás után, akár egyszerre épülnek a pályák?
func _init(): run()
func ujj(room):
	var h := []; var n := 0
	for m in room.find_children("*", "MeshInstance3D", true, false) + room.find_children("*", "MultiMeshInstance3D", true, false):
		var mesh = m.mesh if m is MeshInstance3D else m.multimesh.mesh
		if mesh is ArrayMesh:
			for s in mesh.get_surface_count(): var a = mesh.surface_get_arrays(s); h.append(hash(a[0])); h.append(hash(a[1])); h.append(hash(a[3])); n += a[0].size()
		if m is MultiMeshInstance3D: h.append(hash(m.multimesh.buffer))
	return [hash(h), h.size(), n]
func run():
	await process_frame; var R = load("res://scripts/room_world.gd").ROOMS; LevelRoom.glass_look(); var mod = OS.get_cmdline_user_args()[0]; var made := {}; var ids := []; var t = Time.get_ticks_msec()
	for k in R: made[k] = R[k].new()
	for k in R:
		if mod == "egyszerre": ids.append(WorkerThreadPool.add_task(made[k].prepare, true))
		else: made[k].prepare()
	for i in ids:
		while not WorkerThreadPool.is_task_completed(i): await process_frame
		WorkerThreadPool.wait_for_task_completion(i)
	t = Time.get_ticks_msec() - t
	print("UJJ ", mod, " ", t, " ms"); for k in R: print("UJJ ", k, " ", ujj(made[k]))
	quit()
