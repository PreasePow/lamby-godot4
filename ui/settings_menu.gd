class_name SettingsMenu
extends Control
## Beállításpanel: hangerő, hangkimenet, nehézség, grafikai minőség, FPS-limit, nyelv, kontroller. Nincs benne játéklogika.
## Számítógépen több minden állítható: élsimítás, kijelzőmód, monitor, VSync, háttérhang; átállítható billentyűzet és kilépés is.
## Amíg nyitva van, a játék áll. A választás a user://settings.cfg-be kerül.

const PATH := "user://settings.cfg"
const QUALITY_NAMES: Array[String] = ["720p", "1080p", "1440p", "2160p"]
const MOBILE_FPS: Array[int] = [30, 45, 60, 75, 90, 120, 144, 0]
const DESKTOP_FPS: Array[int] = [30, 60, 75, 120, 144, 165, 240, 360, 0]
const METER_NAMES: Array[String] = ["Ki", "Egyszerű", "Részletes", "Teljes"]
const SMOOTH_NAMES: Array[String] = ["Ki", "2x", "4x", "8x"]
const SHADOW_NAMES: Array[String] = ["Ki", "Alacsony", "Közepes", "Magas"]
const LEVEL_NAMES: Array[String] = ["Könnyű", "Normál", "Nehéz", "Lehetetlen"]
const SWIM_NAMES: Array[String] = ["Lábtempó", "Hullám"]
const SCREEN_NAMES: Array[String] = ["Teljes kijelző", "Dedikált", "Ablak"]

var _volume := 1.0
var _quality := 1
var _raytracing := false
var _desktop := OS.has_feature("pc")
var _fps_values := DESKTOP_FPS if _desktop else MOBILE_FPS
var _max_fps := 60
var _meter := 0
var _screen := 0
var _music := 1.0
var _shadows := 2
var _smoothing := 2
# Telefonon alapból ki van kapcsolva: ott a nagyítás maga is sokba kerülhet.
var _sharpen := OS.has_feature("pc")
var _vsync := true
# Hallatszik-e, amikor más ablak van elöl.
var _behind := true
var _away := false
var _windows := WindowModes.new()
var _pace := FramePace.new()
var _paced := -1
# Játék közben magától igazodik-e a felbontás a géphez.
var _care := true
var _machine_care := MachineCare.new()
var _hdr := HdrMode.new()
var _hdr_words := Label.new()
# Melyik videókártyához állította be magát a játék; üres, ha még egyikhez sem.
var _tuned := ""
var _language := Languages.guess()
var _volume_label := Label.new()
var _music_label := Label.new()
var _output := SoundOutput.new()
var _output_button := Button.new()
# A mélységi lények nehézsége: 0 = könnyű, 1 = normál, 2 = nehéz, 3 = lehetetlen.
var _level := 1
var _swim_style := int(SwimMotion.Style.FLUTTER)
var tabs := TabContainer.new()
var bottom := HBoxContainer.new()
var pad_page := PadPage.new()
var navigator := PadMenu.new(self)
var _pad_hint := Control.new()


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	if AudioServer.get_bus_index("Music") < 0:
		AudioServer.add_bus()
		AudioServer.set_bus_name(AudioServer.bus_count - 1, "Music")
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(_windows)
	add_child(_pace)
	_machine_care.process_mode = Node.PROCESS_MODE_PAUSABLE
	add_child(_machine_care)
	add_child(_hdr)
	add_child(_output)
	_output.gave_up.connect(func() -> void:
		_show_output()
		_apply_sound())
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
		_pace.again()
	elif what == NOTIFICATION_WM_CLOSE_REQUEST:
		_save()
	elif what == NOTIFICATION_APPLICATION_FOCUS_OUT or what == NOTIFICATION_APPLICATION_FOCUS_IN:
		_away = what == NOTIFICATION_APPLICATION_FOCUS_OUT
		_apply_sound()


## Amihez a mérés tartozik: a videókártya és a megjelenítő.
static func machine() -> String:
	return RenderingServer.get_video_adapter_name() + ", " + RenderingServer.get_current_rendering_method()


## Kell-e még a géphez igazítani: az első induláskor, vagy ha más videókártya van benne.
func needs_tuning() -> bool:
	return _tuned != machine()


## A SelfTuner által választott fokozat: felbontás, árnyék, élsimítás. A gombokat is átállítja.
func tuned(step: Vector3i) -> void:
	_tuned = machine()
	_quality = step.x
	_shadows = step.y
	_smoothing = step.z
	_max_fps = 60
	for pair: Array in [["Quality", _quality], ["Shadows", _shadows], ["Smoothing", _smoothing], ["Fps", _fps_values.find(_max_fps)]]:
		var button := find_child(pair[0] + str(pair[1]), true, false) as Button
		if button != null:
			button.button_pressed = true
	_apply()
	_save()


func open() -> void:
	# Betöltés, önbeállítás és mérés közben nem nyílik ki: azt is megállítaná, és hamis lenne az eredménye.
	if get_tree().paused or not (get_parent() as CanvasLayer).visible:
		return
	show()
	get_tree().paused = true


## A Kontroller lapra vált.
func show_pad_page() -> void:
	tabs.current_tab = tabs.get_tab_idx_from_control(pad_page)


## Kontrollernél a menü alján látszik, melyik gomb mit csinál.
func show_pad_hint(on: bool) -> void:
	_pad_hint.visible = on
	_pad_hint.queue_redraw()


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
	body.content_margin_top = 20
	body.content_margin_bottom = 14
	tabs.add_theme_stylebox_override("panel", body)
	column.add_child(tabs)

	var sound := _tab(tabs, "Hang")
	_row(sound, _volume_label, _slider("Volume", _volume, func(value: float) -> void:
		_volume = value
		_apply_sound()))
	_row(sound, _music_label, _slider("Music", _music, func(value: float) -> void:
		_music = value
		_apply_sound()))
	_output_button.name = "Output"
	_output_button.custom_minimum_size = Vector2(420, _button_height())
	_output_button.clip_text = true
	_output_button.auto_translate_mode = Node.AUTO_TRANSLATE_MODE_DISABLED
	_output_button.pressed.connect(_next_output)
	_row(sound, _title("Hol szóljon (koppints a váltáshoz)", 24), _output_button)
	_show_output()
	if _desktop:
		_row(sound, _title("Hang, ha más ablak van elöl", 24), _choices("Behind", ["Néma", "Szól"] as Array[String], int(_behind), func(i: int) -> void:
			_behind = i == 1
			_apply_sound()))

	var graphics := _tab(tabs, "Grafika")
	_row(graphics, _title("Felbontás", 24), _choices("Quality", QUALITY_NAMES, _quality, func(i: int) -> void:
		_quality = i
		_apply()))
	_row(graphics, _title("Árnyékok", 24), _choices("Shadows", SHADOW_NAMES, _shadows, func(i: int) -> void:
		_shadows = i
		_apply()))
	if _desktop:
		_row(graphics, _title("Élsimítás", 24), _choices("Smoothing", SMOOTH_NAMES, _smoothing, func(i: int) -> void:
			_smoothing = i
			_apply()))
	_row(graphics, _title("Raytracing (tükröződő víz)", 24), _choices("Raytracing", ["Ki", "Be"] as Array[String], int(_raytracing), func(i: int) -> void:
		_raytracing = i == 1
		_apply()))
	_row(graphics, _title("HDR (ragyogó fények)", 24), _choices("Hdr", ["Ki", "Be"] as Array[String], int(_hdr.on), func(i: int) -> void:
		_hdr.on = i == 1
		_hdr.apply()))
	if HdrMode.can_display():
		_hdr_words = _title("HDR-kép a kijelzőre (a játék újraindul)", 24)
		_row(graphics, _hdr_words, _choices("HdrScreen", ["Ki", "Be"] as Array[String], int(_hdr.display), func(i: int) -> void:
			_hdr.on = _hdr.on or i == 1
			_hdr.set_display(i == 1)
			_save()
			_hdr.restart()))
		visibility_changed.connect(func() -> void: _hdr_words.text = _hdr.status() if _hdr.display else "HDR-kép a kijelzőre (a játék újraindul)")
	if _desktop:
		var screens := _choices("Screen", SCREEN_NAMES, _screen, func(i: int) -> void:
			_screen = i
			_windows.choose(_screen))
		screens.custom_minimum_size.x = 540
		_row(graphics, _title("Kijelző", 24), screens)
		if DisplayServer.get_screen_count() > 1:
			var monitors: Array[String] = []
			for i in DisplayServer.get_screen_count():
				monitors.append(str(i + 1))
			_row(graphics, _title("Monitor", 24), _choices("Monitor", monitors, get_window().current_screen, func(i: int) -> void:
				_windows.move_to(i)))
		_row(graphics, _title("Képszinkron (VSync)", 24), _choices("Vsync", ["Ki", "Be"] as Array[String], int(_vsync), func(i: int) -> void:
			_vsync = i == 1
			_apply_sync()))

	var performance := _tab(tabs, "Teljesítmény")
	var names: Array[String] = []
	for value in _fps_values:
		names.append(str(value) if value > 0 else "Nincs")
	var rates := _choices("Fps", names, _fps_values.find(_max_fps), func(i: int) -> void:
		_max_fps = _fps_values[i]
		_apply())
	rates.custom_minimum_size.x = 780 if _desktop else 720
	_row(performance, _title("FPS-limit", 24), rates)
	_row(performance, _title("A felbontás igazodjon a géphez játék közben", 24), _choices("Care", ["Ki", "Be"] as Array[String], int(_care), func(i: int) -> void:
		_care = i == 1
		_apply()))
	_row(performance, _title("Éles nagyítás kisebb felbontásnál", 24), _choices("Sharpen", ["Ki", "Be"] as Array[String], int(_sharpen), func(i: int) -> void:
		_sharpen = i == 1
		_apply()))
	var meters := _choices("Meter", METER_NAMES, _meter, func(i: int) -> void:
		_meter = i
		_apply())
	meters.custom_minimum_size.x = 640
	_row(performance, _title("FPS-mérő", 24), meters)
	var again := Button.new()
	again.name = "Tune"
	again.text = "INDÍTÁS"
	again.custom_minimum_size = Vector2(220, _button_height())
	again.pressed.connect(func() -> void:
		close()
		get_tree().call_group("world", "tune"))
	_row(performance, _title("Beállítás a gépemhez: folyamatos 60 FPS", 24), again)
	var probe := Button.new()
	probe.name = "Probe"
	probe.text = "MÉRÉS"
	probe.custom_minimum_size = Vector2(220, _button_height())
	probe.pressed.connect(func() -> void:
		close()
		get_tree().call_group("world", "probe"))
	_row(performance, _title("Mi mennyi időt visz el egy képből? (fél perc)", 24), probe)

	var game := _tab(tabs, "Játék")
	_row(game, _title("Nehézség", 24), _choices("Level", LEVEL_NAMES, _level, func(i: int) -> void:
		_level = i
		_apply()))
	_row(game, _title("Lamby úszása", 24), _choices("Swim", SWIM_NAMES, _swim_style, func(i: int) -> void:
		_swim_style = i
		_apply()))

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
	bottom.alignment = BoxContainer.ALIGNMENT_END
	bottom.add_theme_constant_override("separation", 14)
	column.add_child(bottom)
	_pad_hint.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_pad_hint.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_pad_hint.draw.connect(_draw_pad_hint)
	bottom.add_child(_pad_hint)
	pad_page.name = "Kontroller"
	pad_page.add_theme_constant_override("separation", 6)
	tabs.add_child(pad_page)
	pad_page.build(self)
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
	add_child(navigator)


func _build_help(page: VBoxContainer) -> void:
	var head := HBoxContainer.new()
	page.add_child(head)
	var words := _title("", 18)
	words.auto_translate_mode = Node.AUTO_TRANSLATE_MODE_DISABLED
	words.add_theme_color_override("font_color", BindList.SWAP_COLOR)
	words.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	head.add_child(words)
	var reset := Button.new()
	reset.name = "KeyReset"
	reset.text = "ALAPHELYZET"
	reset.custom_minimum_size = Vector2(170, _button_height())
	reset.pressed.connect(func() -> void: ControlBindings.shared().reset(ControlBindings.KEYS))
	head.add_child(reset)
	var list := BindList.new()
	list.build(ControlBindings.KEYS, _button_height())
	list.said.connect(words.set_text)
	page.add_child(list)
	for line: String in [
		"Bal egérgomb: támadás az egér felé, mágiánál nyomva tartva tölt.",
		"A nyilak is mozgatnak. Kétszer gyorsan oldalra: Dash. Beállítások: Esc.",
	]:
		page.add_child(_title(line, 20))


# LB RB: fülek, választó és visszalépő gomb, a kontroller jeleivel.
func _draw_pad_hint() -> void:
	if navigator.pads == null:
		return
	var brand := navigator.pads.brand()
	var x := 6.0
	var font := get_theme_default_font()
	for part: Array in [[[JOY_BUTTON_LEFT_SHOULDER, JOY_BUTTON_RIGHT_SHOULDER], "Lapok"], [[navigator.pads.accept_code()], "Választ"], [[navigator.pads.cancel_code()], "Bezár"]]:
		for code: int in part[0]:
			PadGlyph.paint(_pad_hint, Vector2(x, 21), 30.0, code, brand)
			x += PadGlyph.width(code, 30.0) + 6.0
		_pad_hint.draw_string(font, Vector2(x + 2, 43), tr(part[1]), HORIZONTAL_ALIGNMENT_LEFT, -1, 20, Color(0.8, 0.8, 0.82))
		x += font.get_string_size(tr(part[1]), HORIZONTAL_ALIGNMENT_LEFT, -1, 20).x + 26.0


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
		"Éles nagyítás: az AMD FidelityFX Super Resolution 1.0 (© 2021 Advanced Micro Devices, Inc.) és atyuwen változata (© 2021) alapján, MIT licenc; a feltételei ugyanazok, mint lent a Godoté.",
		"Godot Engine: " + Engine.get_license_text(),
	]:
		var line := _title(text, 20)
		line.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		list.add_child(line)


func _apply_screen() -> void:
	# A szerkesztőbe ágyazva és ablak nélkül futtatva nem nyúl hozzá.
	if not _desktop or OS.has_feature("editor") or DisplayServer.get_name() == "headless":
		return
	_windows.choose(_screen)
	_apply_sync()


func _apply_sync() -> void:
	DisplayServer.window_set_vsync_mode(DisplayServer.VSYNC_ENABLED if _vsync else DisplayServer.VSYNC_DISABLED)


func _tab_style(color: Color, selected: bool) -> StyleBoxFlat:
	var style := StyleBoxFlat.new()
	style.bg_color = color
	style.corner_radius_top_left = 18
	style.corner_radius_top_right = 18
	style.content_margin_left = 22
	style.content_margin_right = 22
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
	page.add_theme_constant_override("separation", 6 if _desktop else 10)
	tabs.add_child(page)
	return page


# Egy beállítássor: balra a név, jobbra a vezérlő.
func _row(page: VBoxContainer, label: Label, control: Control) -> void:
	var row := PanelContainer.new()
	var style := StyleBoxFlat.new()
	style.bg_color = Color(1, 1, 1, 0.04)
	style.set_content_margin_all(5 if _desktop else 14)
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


# Egérrel kisebb gomb is elég, így több sor fér el.
func _button_height() -> float:
	return 42.0 if _desktop else 72.0


func _slider(name_: String, value: float, changed: Callable) -> HSlider:
	var slider := HSlider.new()
	slider.name = name_
	slider.max_value = 1.0
	slider.step = 0.05
	slider.value = value
	slider.custom_minimum_size = Vector2(420, 56)
	slider.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	slider.value_changed.connect(changed)
	return slider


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
		button.custom_minimum_size.y = _button_height()
		button.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		button.add_theme_stylebox_override("pressed", active)
		button.add_theme_stylebox_override("hover_pressed", active)
		button.add_theme_color_override("font_pressed_color", Color.BLACK)
		button.add_theme_color_override("font_hover_pressed_color", Color.BLACK)
		button.pressed.connect(chosen.bind(i))
		row.add_child(button)
	return row


# A következő hangeszközre vált; az utolsó után újra a rendszerre bízza.
func _next_output() -> void:
	var all: Array[String] = [SoundOutput.AUTO]
	all.append_array(_output.names())
	_output.choose(all[(all.find(_output.chosen) + 1) % all.size()])
	_show_output()
	_apply_sound()


func _show_output() -> void:
	_output_button.text = tr("Automatikus") if _output.chosen == SoundOutput.AUTO else _output.chosen


func _apply_sound() -> void:
	for label: Label in [_volume_label, _music_label]:
		label.add_theme_font_size_override("font_size", 24)
	_volume_label.text = tr("Hangerő: %d%%") % roundi(_volume * 100.0)
	_music_label.text = tr("Zene: %d%%") % roundi(_music * 100.0)
	var levels := {"Master": 0.0 if _away and not _behind else _volume, "Music": _music}
	# Átirányított hangnál a motor saját kimenete néma, a hangerőt az átirányító állítja.
	_output.loudness(levels["Master"])
	for title: String in levels:
		var bus := AudioServer.get_bus_index(title)
		AudioServer.set_bus_volume_db(bus, linear_to_db(levels[title]) if title != "Master" or not _output.rerouted() else -80.0)
		AudioServer.set_bus_mute(bus, levels[title] <= 0.0)


func _apply() -> void:
	DeepFrog.level = _level
	SwimMotion.style = _swim_style as SwimMotion.Style
	_apply_sound()
	if _paced != _max_fps:
		_paced = _max_fps
		_pace.choose(_max_fps)
	get_tree().call_group("fps_meter", "show_level", _meter)
	get_tree().call_group("graphics", "set_quality", _quality)
	get_tree().call_group("graphics", "set_details", _shadows, _smoothing)
	get_tree().call_group("raytracing", "set_raytracing", _raytracing)
	get_tree().call_group("graphics", "set_sharpen", _sharpen)
	_machine_care.manage(_care, _quality, _max_fps)
	_hdr.apply()


func _load() -> void:
	var config := ConfigFile.new()
	if config.load(PATH) != OK:
		return
	_volume = clampf(config.get_value("audio", "volume", _volume), 0.0, 1.0)
	# A 0.122-ig 720p nélkül számozta a felbontásokat, „lines” néven.
	_quality = clampi(config.get_value("graphics", "size", int(config.get_value("graphics", "lines", 0)) + 1), 0, QUALITY_NAMES.size() - 1)
	_music = clampf(config.get_value("audio", "music", _music), 0.0, 1.0)
	_swim_style = clampi(config.get_value("game", "swim", _swim_style), 0, SWIM_NAMES.size() - 1)
	_level = clampi(config.get_value("game", "level", _level), 0, LEVEL_NAMES.size() - 1)
	_output.choose(str(config.get_value("audio", "output", SoundOutput.AUTO)))
	_behind = bool(config.get_value("audio", "behind", _behind))
	_shadows = clampi(config.get_value("graphics", "shadows", _shadows), 0, SHADOW_NAMES.size() - 1)
	_smoothing = clampi(config.get_value("graphics", "smoothing", _smoothing), 0, SMOOTH_NAMES.size() - 1)
	_vsync = bool(config.get_value("graphics", "vsync", _vsync))
	_raytracing = bool(config.get_value("graphics", "raytracing", _raytracing))
	_sharpen = bool(config.get_value("graphics", "sharpen", _sharpen))
	_hdr.on = bool(config.get_value("graphics", "hdr", false))
	_hdr.display = HdrMode.can_display() and FileAccess.file_exists(HdrMode.OVERRIDE)
	var saved := int(config.get_value("graphics", "max_fps", _max_fps))
	if saved in _fps_values:
		_max_fps = saved
	_meter = clampi(config.get_value("graphics", "fps_meter", _meter), 0, METER_NAMES.size() - 1)
	_screen = clampi(config.get_value("graphics", "screen", _screen), 0, SCREEN_NAMES.size() - 1)
	_windows.kept = config.get_value("graphics", "window", Rect2i())
	_windows.kept_maximized = config.get_value("graphics", "maximized", false)
	_care = bool(config.get_value("graphics", "care", _care))
	_tuned = str(config.get_value("graphics", "tuned", ""))
	_language = maxi(0, Languages.CODES.find(str(config.get_value("game", "language", Languages.CODES[_language]))))


func _save() -> void:
	var config := ConfigFile.new()
	config.set_value("audio", "volume", _volume)
	config.set_value("audio", "music", _music)
	config.set_value("audio", "behind", _behind)
	config.set_value("audio", "output", _output.chosen)
	config.set_value("game", "level", _level)
	config.set_value("game", "swim", _swim_style)
	config.set_value("graphics", "size", _quality)
	config.set_value("graphics", "shadows", _shadows)
	config.set_value("graphics", "smoothing", _smoothing)
	config.set_value("graphics", "vsync", _vsync)
	config.set_value("graphics", "raytracing", _raytracing)
	config.set_value("graphics", "sharpen", _sharpen)
	config.set_value("graphics", "hdr", _hdr.on)
	config.set_value("graphics", "max_fps", _max_fps)
	config.set_value("graphics", "fps_meter", _meter)
	config.set_value("graphics", "screen", _screen)
	_windows.remember()
	config.set_value("graphics", "window", _windows.kept)
	config.set_value("graphics", "maximized", _windows.kept_maximized)
	config.set_value("graphics", "care", _care)
	config.set_value("graphics", "tuned", _tuned)
	config.set_value("game", "language", Languages.CODES[_language])
	config.save(PATH)
