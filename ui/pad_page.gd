class_name PadPage
extends VBoxContainer
## A Beállítás „Kontroller" lapja: a csatlakozott kontroller, a gombok kiosztása, betanítás, holtsáv, rezgés, gombjelek.

const LOOKS: Array[String] = ["Magától", "Xbox", "PlayStation", "Nintendo"]

var pads: PadControls:
	set(value):
		pads = value
		_list.pads = value
		pads.pads_changed.connect(_refresh)
		_refresh()
var _bindings := ControlBindings.shared()
var _menu: SettingsMenu
var _status := Label.new()
var _words := Label.new()
var _teach := Button.new()
var _list := BindList.new()
var _dead_label := Label.new()
var _dead: HSlider
var _sticks := Control.new()


func build(menu: SettingsMenu) -> void:
	_menu = menu
	var high := menu._button_height()
	var head := HBoxContainer.new()
	head.add_theme_constant_override("separation", 12)
	add_child(head)
	_status.auto_translate_mode = Node.AUTO_TRANSLATE_MODE_DISABLED
	_status.add_theme_font_size_override("font_size", 22)
	_status.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_status.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	head.add_child(_status)
	_sticks.custom_minimum_size = Vector2(96, 44)
	_sticks.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_sticks.draw.connect(_draw_sticks)
	head.add_child(_sticks)
	_teach.name = "Teach"
	_teach.text = "BETANÍTÁS"
	_teach.custom_minimum_size = Vector2(170, high)
	_teach.pressed.connect(func() -> void: pads.teach())
	head.add_child(_teach)
	var reset := Button.new()
	reset.name = "PadReset"
	reset.text = "ALAPHELYZET"
	reset.custom_minimum_size = Vector2(170, high)
	reset.pressed.connect(func() -> void:
		_bindings.reset(ControlBindings.PAD)
		say(tr("Minden gomb újra az eredeti helyén van.")))
	head.add_child(reset)

	_words.auto_translate_mode = Node.AUTO_TRANSLATE_MODE_DISABLED
	_words.add_theme_font_size_override("font_size", 18)
	_words.add_theme_color_override("font_color", BindList.SWAP_COLOR)
	_words.custom_minimum_size.y = 26
	_words.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	add_child(_words)

	var scroll := ScrollContainer.new()
	scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	scroll.follow_focus = true
	add_child(scroll)
	# A görgetősáv ne érjen a gombokhoz.
	var edge := MarginContainer.new()
	edge.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	edge.add_theme_constant_override("margin_right", 14)
	scroll.add_child(edge)
	var inside := VBoxContainer.new()
	inside.add_theme_constant_override("separation", 6)
	edge.add_child(inside)
	_list.build(ControlBindings.PAD, high)
	_list.said.connect(say)
	inside.add_child(_list)
	menu._row(inside, menu._title("Karok", 24), menu._choices("Sticks", ["Bal fut, jobb céloz", "Fordítva"] as Array[String], int(_bindings.swapped), func(i: int) -> void:
		_bindings.swapped = i == 1
		_bindings.save_all()))
	_dead_label.auto_translate_mode = Node.AUTO_TRANSLATE_MODE_DISABLED
	_dead_label.add_theme_font_size_override("font_size", 24)
	_dead = menu._slider("DeadZone", _bindings.dead, func(value: float) -> void:
		_bindings.dead = value
		_bindings.save_all())
	_dead.max_value = ControlBindings.DEAD_RANGE.y
	_dead.min_value = ControlBindings.DEAD_RANGE.x
	_dead.custom_minimum_size.y = high
	menu._row(inside, _dead_label, _dead)
	menu._row(inside, menu._title("Rezgés", 24), menu._choices("Rumble", ["Ki", "Be"] as Array[String], int(_bindings.rumble), func(i: int) -> void:
		_bindings.rumble = i == 1
		_bindings.save_all()
		pads.rumble(0.4, 0.4, 0.2)))
	menu._row(inside, menu._title("Gombok jele", 24), menu._choices("Look", LOOKS, _bindings.look + 1, func(i: int) -> void:
		_bindings.look = i - 1
		_bindings.save_all()))
	_bindings.changed.connect(_refresh)
	visibility_changed.connect(func() -> void:
		set_process(is_visible_in_tree())
		say(""))
	set_process(false)


func say(words: String) -> void:
	_words.text = words


func _refresh() -> void:
	var one := pads.pad() if pads != null else {}
	_teach.disabled = one.is_empty()
	if one.is_empty():
		_status.text = tr("Nincs csatlakoztatott kontroller.")
	elif not one.known:
		_status.text = tr("%s (ismeretlen)") % one.name
	elif _bindings.maps.has(one.guid):
		_status.text = tr("%s (betanítva)") % one.name
	else:
		_status.text = one.name
	_dead_label.text = tr("Holtsáv: %d%%") % roundi(_bindings.dead * 100.0)
	_dead.set_value_no_signal(_bindings.dead)
	for pair: Array in [["Sticks", int(_bindings.swapped)], ["Rumble", int(_bindings.rumble)], ["Look", _bindings.look + 1]]:
		(find_child(pair[0] + str(pair[1]), true, false) as Button).set_pressed_no_signal(true)
	_list.refresh()
	_sticks.queue_redraw()


func _notification(what: int) -> void:
	if what == NOTIFICATION_TRANSLATION_CHANGED and _dead != null:
		_refresh()


var _seen: Array[Vector2] = []


# Csak akkor rajzol újra, ha mozdult egy kar.
func _process(_delta: float) -> void:
	if pads != null and pads.sticks() != _seen:
		_seen = pads.sticks()
		_sticks.queue_redraw()


# A két kar mostani állása a holtsávval: látszik, ha a kar magától elmászik.
func _draw_sticks() -> void:
	if pads == null or pads.device == -1:
		return
	var now := pads.sticks()
	for i in 2:
		var middle := Vector2(22 + i * 50, 22)
		_sticks.draw_circle(middle, 20, Color(0, 0, 0, 0.35), true, -1.0, true)
		_sticks.draw_circle(middle, 20.0 * _bindings.dead, Color(1, 1, 1, 0.22), true, -1.0, true)
		_sticks.draw_circle(middle + now[i].limit_length(1.0) * 20.0, 4.0, BindList.SWAP_COLOR if now[i].length() > _bindings.dead else Color.WHITE, true, -1.0, true)
