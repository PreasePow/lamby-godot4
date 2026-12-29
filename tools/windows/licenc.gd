extends SceneTree
# Kiírja a Godot és a benne lévő könyvtárak licencét, ezt a letöltés mellé kell tenni.
func _initialize() -> void:
	var out := FileAccess.open(OS.get_cmdline_user_args()[0], FileAccess.WRITE)
	out.store_string("A Lamby a Godot játékmotorral készült (https://godotengine.org).\nEz a fájl csak a motor és a könyvtárai licencét tartalmazza, a játékét nem.\n\n" + Engine.get_license_text() + "\n\n")
	for part: Dictionary in Engine.get_copyright_info():
		out.store_string("== %s\n" % part.name)
		for piece: Dictionary in part.parts:
			for owner: String in piece.copyright:
				out.store_string("(c) %s\n" % owner)
			out.store_string("Licenc: %s\n" % piece.license)
		out.store_string("\n")
	var texts := Engine.get_license_info()
	for title: String in texts:
		out.store_string("==== %s ====\n%s\n\n" % [title, texts[title]])
	quit()
