extends SceneTree
# Mikor mi készül el, és mekkora a leghosszabb megállás töltés közben
func _init(): run()
func run():
	change_scene_to_file("res://scenes/world.tscn"); await process_frame; await process_frame; var t = Time.get_ticks_msec(); var w = current_scene; var u = t; var most = 0; var megjelent = -1; var volt = 0
	while w.loading:
		await process_frame; var n = Time.get_ticks_msec(); most = max(most, n - u); u = n
		var c = w.find_children("*", "LoadingScreen", true, false)
		if c and c[0]._goal > 0 and megjelent < 0: megjelent = n - t
		if w._built.size() != volt: volt = w._built.size(); print("KÉP ", w._built.keys()[-1], " ", n - t)
	print("KÉP kész ", u - t, " ms, leghosszabb megállás ", most, " ms, Lamby megjelent: ", megjelent); quit()
