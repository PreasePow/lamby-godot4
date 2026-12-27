class_name SettingsMenu
extends Control
## Beállításpanel: hangerő, grafikai minőség, FPS-limit. Nincs benne játéklogika.
## Amíg nyitva van, a játék áll. A választás a user://settings.cfg-be kerül.

const PATH := "user://settings.cfg"
const QUALITY_NAMES: Array[String] = ["Alacsony", "Közepes", "Magas"]
const FPS_VALUES: Array[int] = [30, 60, 0]
const FPS_NAMES: Array[String] = ["30", "60", "Nincs"]

var _volume := 1.0
var _quality := 2
var _fps := 1
var _volume_label := Label.new()


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_load()
	_build()
	hide()
	# A figura később kerülhet a fába, mint a HUD.
	_apply.call_deferred()


func open() -> void:
	show()
	get_tree().paused = true


func close() -> void:
	hide()
	get_tree().paused = false
	_save()


func _build() -> void:
	var shade := ColorRect.new()
	shade.color = Color(0, 0, 0, 0.6)
	add_child(shade)
	shade.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)

	var center := CenterContainer.new()
	add_child(center)
	center.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var panel := PanelContainer.new()
	center.add_child(panel)
	var margin := MarginContainer.new()
	for side: String in ["left", "top", "right", "bottom"]:
		margin.add_theme_constant_override("margin_" + side, 28)
	panel.add_child(margin)
	var box := VBoxContainer.new()
	box.custom_minimum_size.x = 480
	box.add_theme_constant_override("separation", 16)
	margin.add_child(box)

	box.add_child(_title("BEÁLLÍTÁSOK", 30))

	box.add_child(_volume_label)
	var slider := HSlider.new()
	slider.name = "Volume"
	slider.max_value = 1.0
	slider.step = 0.05
	slider.value = _volume
	slider.custom_minimum_size.y = 56
	slider.value_changed.connect(func(value: float) -> void:
		_volume = value
		_apply())
	box.add_child(slider)

	box.add_child(_title("Grafikai minőség (figura)", 20))
	box.add_child(_choices("Quality", QUALITY_NAMES, _quality, func(i: int) -> void:
		_quality = i
		_apply()))
	box.add_child(_title("FPS-limit", 20))
	box.add_child(_choices("Fps", FPS_NAMES, _fps, func(i: int) -> void:
		_fps = i
		_apply()))

	var done := Button.new()
	done.name = "Close"
	done.text = "KÉSZ"
	done.custom_minimum_size.y = 72
	done.pressed.connect(close)
	box.add_child(done)


func _title(text: String, font_size: int) -> Label:
	var label := Label.new()
	label.text = text
	label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	label.add_theme_font_size_override("font_size", font_size)
	return label


func _choices(prefix: String, names: Array[String], selected: int, chosen: Callable) -> HBoxContainer:
	var row := HBoxContainer.new()
	var group := ButtonGroup.new()
	for i in names.size():
		var button := Button.new()
		button.name = prefix + str(i)
		button.text = names[i]
		button.toggle_mode = true
		button.button_group = group
		button.button_pressed = i == selected
		button.custom_minimum_size.y = 72
		button.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		button.pressed.connect(chosen.bind(i))
		row.add_child(button)
	return row


func _apply() -> void:
	_volume_label.text = "Hangerő: %d%%" % roundi(_volume * 100.0)
	_volume_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	var bus := AudioServer.get_bus_index("Master")
	AudioServer.set_bus_volume_db(bus, linear_to_db(_volume))
	AudioServer.set_bus_mute(bus, _volume <= 0.0)
	Engine.max_fps = FPS_VALUES[_fps]
	get_tree().call_group("graphics", "set_quality", _quality)


func _load() -> void:
	var config := ConfigFile.new()
	if config.load(PATH) != OK:
		return
	_volume = clampf(config.get_value("audio", "volume", _volume), 0.0, 1.0)
	_quality = clampi(config.get_value("graphics", "quality", _quality), 0, 2)
	_fps = clampi(config.get_value("graphics", "fps", _fps), 0, 2)


func _save() -> void:
	var config := ConfigFile.new()
	config.set_value("audio", "volume", _volume)
	config.set_value("graphics", "quality", _quality)
	config.set_value("graphics", "fps", _fps)
	config.save(PATH)
