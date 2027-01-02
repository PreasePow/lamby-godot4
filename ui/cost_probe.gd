class_name CostProbe
extends CanvasLayer
## Megméri, mi mennyi időt visz el egy képből: sorban kikapcsol egy-egy dolgot, és nézi, mennyivel
## lesz gyorsabb a kirajzolás. Minden mérés előtt újraméri a teljes képet is, mert a telefon közben
## állítgatja a sebességét. A játék addig áll. Az eredmény a képernyőn és a vágólapon is ott van.

# Ennyi képkockát hagy ki váltás után, és ennyit mér.
const SETTLE := 4
const SAMPLE := 6
# Ennyiszer méri meg; a leggyorsabb számít, mert a rendszer közbeszólása csak lassíthat.
const ROUNDS := 4
const FONT_SIZE := 20
const BACK := Color(0.03, 0.03, 0.05, 0.9)
const LABEL := Color(1.0, 0.62, 0.25)
# Melyik shader minek a képe; ami nincs itt, az „Egyéb”.
const LOOKS := {
	"land": "Talaj, házak, növények", "land_outline": "Körvonalak", "needles": "Közeli fenyők",
	"tree_card": "Távoli fenyők", "tree_card_edge": "Távoli fenyők",
	"water_top": "Víz", "water_top_traced": "Víz", "water_cut": "Víz",
	"rain": "Eső", "rain_splash": "Eső", "runoff": "Eső", "sky": "Ég",
	"figure": "Lamby", "figure_shadow": "Lamby", "lamby": "Lamby", "lamby_outline": "Lamby",
	"sunray": "Fénysugarak", "glass": "Ablakok", "halo": "Éjjeli fények", "smoke": "Füst", "cloth": "Ruhák a kötélen",
	"room": "A bolt", "room_see_through": "A bolt",
}

var _world: RoomWorld
var _panel := PanelContainer.new()
var _text := Label.new()
var _values := Label.new()


func _init() -> void:
	layer = 65
	process_mode = PROCESS_MODE_ALWAYS


func _ready() -> void:
	var style := StyleBoxFlat.new()
	style.bg_color = BACK
	style.set_content_margin_all(18)
	style.set_corner_radius_all(12)
	_panel.add_theme_stylebox_override("panel", style)
	add_child(_panel)
	_panel.set_anchors_and_offsets_preset(Control.PRESET_CENTER_TOP, Control.PRESET_MODE_MINSIZE, 16)
	_panel.grow_horizontal = Control.GROW_DIRECTION_BOTH
	var line := HBoxContainer.new()
	line.add_theme_constant_override("separation", 40)
	_panel.add_child(line)
	for label: Label in [_text, _values]:
		label.add_theme_font_size_override("font_size", FONT_SIZE)
		label.auto_translate_mode = AUTO_TRANSLATE_MODE_DISABLED
		line.add_child(label)
	_text.add_theme_color_override("font_color", LABEL)
	_values.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT


## Lefuttatja a mérést a világ mostani képén, majd koppintásig mutatja az eredményt.
func run(world: RoomWorld) -> void:
	_world = world
	get_tree().paused = true
	var limit := Engine.max_fps
	# Korlát nélkül a videókártya végig teljes sebességen jár, így összevethetők a számok.
	Engine.max_fps = 0
	var parts := _parts()
	var found: Array[Array] = []
	var whole := 0.0
	var number := 0
	for title: String in parts:
		number += 1
		_say(tr("Mérés… %d / %d") % [number, parts.size()], "")
		var with_it := await _measure()
		(parts[title] as Callable).call(true)
		var without := await _measure()
		(parts[title] as Callable).call(false)
		whole += with_it / parts.size()
		found.append([tr(title), with_it - without])
	Engine.max_fps = limit
	get_tree().paused = false
	_show(found, whole)
	await get_tree().create_timer(1.0).timeout
	while not (Input.is_mouse_button_pressed(MOUSE_BUTTON_LEFT) or Input.is_action_pressed("ui_cancel")):
		await get_tree().process_frame
	queue_free()


func _show(found: Array[Array], whole: float) -> void:
	found.sort_custom(func(a: Array, b: Array) -> bool: return a[1] > b[1])
	var root := _world.get_viewport()
	var lines := roundi(root.get_visible_rect().size.y * root.get_final_transform().get_scale().y * root.scaling_3d_scale) if not _world.stage.sharp.on else _world.stage.sharp.view.size.y
	var names := "%s, %dp" % [tr("Egy kép összesen"), lines]
	var values := "%.1f ms" % whole
	for row in found:
		names += "\n" + str(row[0])
		values += "\n%.1f ms" % row[1]
	_say(names, values)
	var copy := PackedStringArray()
	for i in found.size() + 1:
		copy.append(names.split("\n")[i] + ": " + values.split("\n")[i])
	DisplayServer.clipboard_set("\n".join(copy))
	print("\n".join(copy))


func _say(names: String, values: String) -> void:
	_text.text = names
	_values.text = values
	_panel.reset_size()


func _measure() -> float:
	return await draw_time(_world.get_viewport(), SETTLE, ROUNDS)


## Egy kép kirajzolásának ideje (ezredmásodperc), a pálya és Lamby saját képe együtt. Az OpenGL a telefonokon nem méri
## a videókártyát, ezért egymás után többször kirajzolja a képet a kijelző nélkül, és megvárja, amíg az utolsó is kész.
static func draw_time(view: Viewport, settle: int, rounds: int) -> float:
	for i in settle:
		await view.get_tree().process_frame
	var best := INF
	for round_ in rounds:
		var start := Time.get_ticks_usec()
		for i in SAMPLE:
			RenderingServer.force_draw(false)
		# A kész kép visszaolvasása megvárja a videókártyát.
		view.get_texture().get_image()
		best = minf(best, (Time.get_ticks_usec() - start) / 1000.0 / SAMPLE)
		await view.get_tree().process_frame
	return best


# Név → kapcsoló (true = ki). Csak az kerül bele, ami most a képen van.
func _parts() -> Dictionary:
	var stage := _world.stage
	var root := _world.get_viewport()
	var made := {}
	var groups := {}
	for node: GeometryInstance3D in _world.find_children("*", "GeometryInstance3D", true, false):
		if node.is_visible_in_tree():
			var title := _title_of(node)
			if not groups.has(title):
				groups[title] = []
			groups[title].append(node)
	for title: String in groups:
		var nodes: Array = groups[title]
		made[title] = func(off: bool) -> void:
			for node: GeometryInstance3D in nodes:
				node.visible = not off
			if title == "Lamby":
				stage.rig.rest(off)
	if stage.has_shade():
		made["Árnyékok"] = func(off: bool) -> void: stage.shade(not off)
	var drawn := stage.sharp.active()
	var smooth := drawn.msaa_3d
	if smooth != Viewport.MSAA_DISABLED:
		made["Élsimítás"] = func(off: bool) -> void: drawn.msaa_3d = Viewport.MSAA_DISABLED if off else smooth
	if stage.traced and stage.has_lake:
		made["Raytracing"] = func(off: bool) -> void:
			_world.room.set_raytracing(not off)
	var scale_3d := drawn.scaling_3d_scale
	made["Fele akkora felbontás"] = func(off: bool) -> void: drawn.scaling_3d_scale = scale_3d * 0.5 if off else scale_3d
	made["Az egész 3D"] = func(off: bool) -> void: stage.sharp.resting = off
	made["Gombok és feliratok"] = func(off: bool) -> void: _world.hud.visible = not off
	return made


func _title_of(node: GeometryInstance3D) -> String:
	var look := node.material_override
	if look == null and node is MeshInstance3D and (node as MeshInstance3D).mesh != null and (node as MeshInstance3D).mesh.get_surface_count() > 0:
		look = (node as MeshInstance3D).get_active_material(0)
	var shader := (look as ShaderMaterial).shader if look is ShaderMaterial else null
	return LOOKS.get(shader.resource_path.get_file().get_basename(), "Egyéb") if shader != null else "Egyéb"
