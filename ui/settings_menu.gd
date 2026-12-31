class_name SettingsMenu
extends Control
## Beállításpanel: hangerő, grafikai minőség, FPS-limit, nyelv. Nincs benne játéklogika.
## Számítógépen több FPS-limit, kijelzőmód, billentyűsúgó és kilépés is van.
## Amíg nyitva van, a játék áll. A választás a user://settings.cfg-be kerül.

const PATH := "user://settings.cfg"
const QUALITY_NAMES: Array[String] = ["1080p", "1440p", "2160p"]
const MOBILE_FPS: Array[int] = [30, 45, 60, 75, 90, 120, 144, 0]
const DESKTOP_FPS: Array[int] = [30, 60, 75, 120, 144, 165, 240, 360, 0]
const METER_NAMES: Array[String] = ["Ki", "Egyszerű", "Részletes", "Teljes"]
const SCREEN_NAMES: Array[String] = ["Teljes kijelző", "Dedikált", "Ablak"]
# Dedikált: keret nélkül kitölti a kijelzőt, de a tálca közben is megnyitható.
const SCREEN_MODES: Array[Window.Mode] = [
	Window.MODE_EXCLUSIVE_FULLSCREEN, Window.MODE_FULLSCREEN, Window.MODE_WINDOWED,
]

var _volume := 1.0
var _quality := 0
var _raytracing := false
var _desktop := OS.has_feature("pc")
var _fps_values := DESKTOP_FPS if _desktop else MOBILE_FPS
var _max_fps := 60
var _meter := 0
var _screen := 0
var _language := Languages.guess()
var _volume_label := Label.new()


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_load()
	Languages.choose(_language)
	_build()
	hide()
	# A figura később kerülhet a fába, mint a HUD.
	_apply.call_deferred()
	_apply_screen.call_deferred()


func _notification(what: int) -> void:
	# Androidon a visszatérés után új felület készül, és az már nem tud a beállított FPS-ről.
	if what == NOTIFICATION_APPLICATION_RESUMED and is_inside_tree():
		await get_tree().create_timer(0.5).timeout
		Engine.max_fps = _max_fps


func open() -> void:
	show()
	get_tree().paused = true


func close() -> void:
	hide()
	get_tree().paused = false
	_save()


const PANEL := Color(0.15, 0.15, 0.17)
const BACK := Color(0.05, 0.05, 0.06, 0.97)
const ACCENT := Color(0.85, 0.82, 0.7)


func _build() -> void:
	var shade := ColorRect.new()
	shade.color = BACK
	add_child(shade)
	shade.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)

	# Teljes képernyős menü, széles margóval (a kijelzőkivágás miatt is).
	var margin := MarginContainer.new()
	add_child(margin)
	margin.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	for side: String in ["left", "right"]:
		margin.add_theme_constant_override("margin_" + side, 72)
	for side: String in ["top", "bottom"]:
		margin.add_theme_constant_override("margin_" + side, 24)
	var column := VBoxContainer.new()
	column.add_theme_constant_override("separation", 14)
	margin.add_child(column)

	var tabs := TabContainer.new()
	tabs.name = "Tabs"
	tabs.size_flags_vertical = Control.SIZE_EXPAND_FILL
	tabs.add_theme_font_size_override("font_size", 26)
	tabs.add_theme_color_override("font_selected_color", Color.WHITE)
	tabs.add_theme_color_override("font_unselected_color", Color(0.6, 0.6, 0.62))
	tabs.add_theme_constant_override("side_margin", 18)
	# Böngészőfül: lekerekített tető, az aktív egybeolvad a lappal.
	tabs.add_theme_stylebox_override("tab_selected", _tab_style(PANEL, true))
	tabs.add_theme_stylebox_override("tab_unselected", _tab_style(Color(0.09, 0.09, 0.1), false))
	tabs.add_theme_stylebox_override("tab_hovered", _tab_style(Color(0.11, 0.11, 0.12), false))
	tabs.add_theme_stylebox_override("tab_focus", StyleBoxEmpty.new())
	var body := StyleBoxFlat.new()
	body.bg_color = PANEL
	body.set_corner_radius_all(18)
	body.set_content_margin_all(28)
	tabs.add_theme_stylebox_override("panel", body)
	column.add_child(tabs)

	var sound := _tab(tabs, "Hang")
	var slider := HSlider.new()
	slider.name = "Volume"
	slider.max_value = 1.0
	slider.step = 0.05
	slider.value = _volume
	slider.custom_minimum_size = Vector2(420, 56)
	slider.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	slider.value_changed.connect(func(value: float) -> void:
		_volume = value
		_apply())
	_row(sound, _volume_label, slider)

	var graphics := _tab(tabs, "Grafika")
	_row(graphics, _title("Felbontás", 24), _choices("Quality", QUALITY_NAMES, _quality, func(i: int) -> void:
		_quality = i
		_apply()))
	_row(graphics, _title("Raytracing (tükröződő víz)", 24), _choices("Raytracing", ["Ki", "Be"] as Array[String], int(_raytracing), func(i: int) -> void:
		_raytracing = i == 1
		_apply()))
	if _desktop:
		var screens := _choices("Screen", SCREEN_NAMES, _screen, func(i: int) -> void:
			_screen = i
			_apply_screen())
		screens.custom_minimum_size.x = 540
		_row(graphics, _title("Kijelző", 24), screens)

	var performance := _tab(tabs, "Teljesítmény")
	var names: Array[String] = []
	for value in _fps_values:
		names.append(str(value) if value > 0 else "Nincs")
	var rates := _choices("Fps", names, _fps_values.find(_max_fps), func(i: int) -> void:
		_max_fps = _fps_values[i]
		_apply())
	rates.custom_minimum_size.x = 780 if _desktop else 720
	_row(performance, _title("FPS-limit", 24), rates)
	var meters := _choices("Meter", METER_NAMES, _meter, func(i: int) -> void:
		_meter = i
		_apply())
	meters.custom_minimum_size.x = 640
	_row(performance, _title("FPS-mérő", 24), meters)

	var language := _tab(tabs, "Nyelv")
	var tongues := _choices("Language", Languages.NAMES, _language, func(i: int) -> void:
		_language = i
		Languages.choose(i)
		_apply())
	# A nyelvek neve mindig a saját nyelvükön olvasható.
	for button: Button in tongues.get_children():
		button.auto_translate_mode = Node.AUTO_TRANSLATE_MODE_DISABLED
	_row(language, _title("A játék nyelve", 24), tongues)

	var done := Button.new()
	done.name = "Close"
	done.text = "KÉSZ"
	done.custom_minimum_size = Vector2(220, 72)
	done.size_flags_horizontal = Control.SIZE_SHRINK_END
	done.pressed.connect(close)
	var bottom := HBoxContainer.new()
	bottom.alignment = BoxContainer.ALIGNMENT_END
	bottom.add_theme_constant_override("separation", 14)
	column.add_child(bottom)
	if _desktop:
		_build_help(_tab(tabs, "Irányítás"))
		var quit := Button.new()
		quit.name = "Quit"
		quit.text = "KILÉPÉS"
		quit.custom_minimum_size = Vector2(220, 72)
		quit.pressed.connect(func() -> void:
			_save()
			get_tree().quit())
		bottom.add_child(quit)
	else:
		_build_credits(_tab(tabs, "Névjegy"))
	bottom.add_child(done)


func _build_help(page: VBoxContainer) -> void:
	var grid := GridContainer.new()
	grid.columns = 2
	grid.add_theme_constant_override("h_separation", 40)
	grid.add_theme_constant_override("v_separation", 8)
	page.add_child(grid)
	for keys: String in DesktopControls.HELP:
		var name_label := _title(keys, 20)
		name_label.add_theme_color_override("font_color", ACCENT)
		grid.add_child(name_label)
		grid.add_child(_title(DesktopControls.HELP[keys], 20))


# Androidon nincs a játék mellett licencfájl, ezért itt olvasható.
func _build_credits(page: VBoxContainer) -> void:
	var scroll := ScrollContainer.new()
	scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	page.add_child(scroll)
	var list := VBoxContainer.new()
	list.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	list.add_theme_constant_override("separation", 16)
	scroll.add_child(list)
	for text: String in [
		"Lamby, © 2026 PreasePow. Minden jog fenntartva.",
		"Szaxofonhangok: MTG, CC BY 4.0 (freesound.org/people/MTG), rövidítve és átalakítva.",
		"A többi hangszer: VSCO 2 CE, War Tuba és Swirly Drums (CC0). A táblák betűje: EaronMese (OFL).",
		"Godot Engine: " + Engine.get_license_text(),
	]:
		var line := _title(text, 20)
		line.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		list.add_child(line)


func _apply_screen() -> void:
	# A szerkesztőbe ágyazva és ablak nélkül futtatva nem nyúl hozzá.
	if not _desktop or OS.has_feature("editor") or DisplayServer.get_name() == "headless":
		return
	get_window().mode = SCREEN_MODES[_screen]


func _tab_style(color: Color, selected: bool) -> StyleBoxFlat:
	var style := StyleBoxFlat.new()
	style.bg_color = color
	style.corner_radius_top_left = 18
	style.corner_radius_top_right = 18
	style.content_margin_left = 40
	style.content_margin_right = 40
	style.content_margin_top = 20
	style.content_margin_bottom = 20
	if selected:
		style.border_width_top = 4
		style.border_color = ACCENT
	return style


# A fül neve a csomópont neve.
func _tab(tabs: TabContainer, title: String) -> VBoxContainer:
	var page := VBoxContainer.new()
	page.name = title
	page.add_theme_constant_override("separation", 10)
	tabs.add_child(page)
	return page


# Egy beállítássor: balra a név, jobbra a vezérlő.
func _row(page: VBoxContainer, label: Label, control: Control) -> void:
	var row := PanelContainer.new()
	var style := StyleBoxFlat.new()
	style.bg_color = Color(1, 1, 1, 0.04)
	style.set_content_margin_all(14)
	style.content_margin_left = 28
	style.set_corner_radius_all(10)
	row.add_theme_stylebox_override("panel", style)
	var line := HBoxContainer.new()
	row.add_child(line)
	label.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
	label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	line.add_child(label)
	line.add_child(control)
	page.add_child(row)


func _title(text: String, font_size: int) -> Label:
	var label := Label.new()
	label.text = text
	label.add_theme_font_size_override("font_size", font_size)
	return label


func _choices(prefix: String, names: Array[String], selected: int, chosen: Callable) -> HBoxContainer:
	var row := HBoxContainer.new()
	row.custom_minimum_size.x = 420
	var group := ButtonGroup.new()
	var active := StyleBoxFlat.new()
	active.bg_color = ACCENT
	active.set_corner_radius_all(8)
	for i in names.size():
		var button := Button.new()
		button.name = prefix + str(i)
		button.text = names[i]
		button.toggle_mode = true
		button.button_group = group
		button.button_pressed = i == selected
		button.custom_minimum_size.y = 72
		button.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		button.add_theme_stylebox_override("pressed", active)
		button.add_theme_stylebox_override("hover_pressed", active)
		button.add_theme_color_override("font_pressed_color", Color.BLACK)
		button.add_theme_color_override("font_hover_pressed_color", Color.BLACK)
		button.pressed.connect(chosen.bind(i))
		row.add_child(button)
	return row


func _apply() -> void:
	_volume_label.add_theme_font_size_override("font_size", 24)
	_volume_label.text = tr("Hangerő: %d%%") % roundi(_volume * 100.0)
	var bus := AudioServer.get_bus_index("Master")
	AudioServer.set_bus_volume_db(bus, linear_to_db(_volume))
	AudioServer.set_bus_mute(bus, _volume <= 0.0)
	Engine.max_fps = _max_fps
	get_tree().call_group("fps_meter", "show_level", _meter)
	get_tree().call_group("graphics", "set_quality", _quality)
	get_tree().call_group("raytracing", "set_raytracing", _raytracing)


func _load() -> void:
	var config := ConfigFile.new()
	if config.load(PATH) != OK:
		return
	_volume = clampf(config.get_value("audio", "volume", _volume), 0.0, 1.0)
	# A korábbi beállításokból csak a 4K marad meg, a többi 1080p.
	var before := 2 if int(config.get_value("graphics", "resolution", int(config.get_value("graphics", "quality", 0)) + 1)) == 2 else 0
	_quality = clampi(config.get_value("graphics", "lines", before), 0, 2)
	_raytracing = bool(config.get_value("graphics", "raytracing", _raytracing))
	var saved := int(config.get_value("graphics", "max_fps", _max_fps))
	if saved in _fps_values:
		_max_fps = saved
	_meter = clampi(config.get_value("graphics", "fps_meter", _meter), 0, METER_NAMES.size() - 1)
	_screen = clampi(config.get_value("graphics", "screen", _screen), 0, SCREEN_MODES.size() - 1)
	_language = maxi(0, Languages.CODES.find(str(config.get_value("game", "language", Languages.CODES[_language]))))


func _save() -> void:
	var config := ConfigFile.new()
	config.set_value("audio", "volume", _volume)
	config.set_value("graphics", "lines", _quality)
	config.set_value("graphics", "raytracing", _raytracing)
	config.set_value("graphics", "max_fps", _max_fps)
	config.set_value("graphics", "fps_meter", _meter)
	config.set_value("graphics", "screen", _screen)
	config.set_value("game", "language", Languages.CODES[_language])
	config.save(PATH)
