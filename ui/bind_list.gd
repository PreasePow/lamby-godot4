class_name BindList
extends GridContainer
## Művelet → gomb lista (kontroller vagy billentyűzet). Egy sort kiválasztva a következő lenyomott gomb kerül a műveletre;
## ha az foglalt volt, a két művelet gombot cserél.

signal said(words: String)

const WAIT := 6.0
const SWAP_COLOR := Color(1.0, 0.72, 0.28)

## Az a lista, amelyik épp gombra vár.
static var listening: BindList

var kind := ControlBindings.PAD
var pads: PadControls
var _bindings := ControlBindings.shared()
var _buttons := {}
var _waiting := ""
var _left := 0.0
# Az utolsó cserében részt vevő műveletek.
var _marked: Array[String] = []


func build(which: int, high: float) -> void:
	kind = which
	columns = 2
	size_flags_horizontal = Control.SIZE_EXPAND_FILL
	add_theme_constant_override("h_separation", 12)
	add_theme_constant_override("v_separation", 6)
	for action: String in _bindings.actions(kind):
		var cell := PanelContainer.new()
		cell.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		var paper := StyleBoxFlat.new()
		paper.bg_color = Color(1, 1, 1, 0.04)
		paper.set_corner_radius_all(10)
		paper.set_content_margin_all(4)
		paper.content_margin_left = 18
		cell.add_theme_stylebox_override("panel", paper)
		var line := HBoxContainer.new()
		cell.add_child(line)
		var label := Label.new()
		label.text = ControlBindings.NAMES[action]
		label.add_theme_font_size_override("font_size", 20)
		label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		label.clip_text = true
		line.add_child(label)
		var button := Button.new()
		button.name = "Bind_" + action
		button.custom_minimum_size = Vector2(130, high)
		button.auto_translate_mode = Node.AUTO_TRANSLATE_MODE_DISABLED
		button.add_theme_font_size_override("font_size", 20)
		button.pressed.connect(_listen.bind(action))
		button.draw.connect(_draw_sign.bind(button, action))
		line.add_child(button)
		add_child(cell)
		_buttons[action] = button
	_bindings.changed.connect(refresh)
	visibility_changed.connect(_on_visibility)
	set_process(false)
	refresh()


func refresh() -> void:
	for action: String in _buttons:
		var button: Button = _buttons[action]
		if action == _waiting:
			button.text = "…"
		else:
			button.text = "" if kind == ControlBindings.PAD else ControlBindings.key_label(_bindings.code(kind, action))
		button.modulate = SWAP_COLOR if action in _marked else Color.WHITE
		button.queue_redraw()


func _draw_sign(button: Button, action: String) -> void:
	if kind != ControlBindings.PAD or action == _waiting:
		return
	var code := _bindings.code(kind, action)
	var high := 32.0
	PadGlyph.paint(button, (button.size - Vector2(PadGlyph.width(code, high), high)) * 0.5, high, code, pads.brand() if pads != null else ControlBindings.Brand.XBOX)


func _listen(action: String) -> void:
	if kind == ControlBindings.PAD and (pads == null or pads.device == -1):
		said.emit(tr("Előbb csatlakoztass egy kontrollert."))
		return
	if listening != null:
		listening.stop()
	_marked.clear()
	_waiting = action
	_left = WAIT
	listening = self
	set_process(true)
	refresh()


func stop() -> void:
	if _waiting == "":
		return
	_waiting = ""
	listening = null
	set_process(false)
	refresh()
	said.emit("")


## A várt gomb vagy billentyű megérkezett.
func take(code: int) -> void:
	var action := _waiting
	stop()
	var other := _bindings.assign(kind, action, code)
	if other != "":
		_marked = [action, other]
		refresh()
		said.emit(tr("Csere: a gomb foglalt volt, ezért %s és %s helyet cserélt.") % ["„%s”" % tr(ControlBindings.NAMES[action]), "„%s”" % tr(ControlBindings.NAMES[other])])
	else:
		said.emit(tr("Kész: %s átállítva.") % ("„%s”" % tr(ControlBindings.NAMES[action])))


func _process(delta: float) -> void:
	_left -= delta
	if _left <= 0.0:
		stop()
		return
	var asks := "Nyomd meg az új gombot: %s (%d)" if kind == ControlBindings.PAD else "Nyomd meg az új billentyűt: %s (%d)"
	said.emit(tr(asks) % [tr(ControlBindings.NAMES[_waiting]), ceili(_left)])


func _input(event: InputEvent) -> void:
	if listening != self:
		return
	if event is InputEventKey and event.pressed and not event.echo:
		get_viewport().set_input_as_handled()
		var key: Key = event.physical_keycode if event.physical_keycode != KEY_NONE else event.keycode
		if key == KEY_ESCAPE or kind == ControlBindings.PAD:
			stop()
		elif key in DesktopControls.ARROWS.values():
			stop()
			said.emit(tr("A nyilak mindig a mozgásé."))
		else:
			take(key)
	elif event is InputEventMouseButton and event.pressed:
		stop()


func _on_visibility() -> void:
	if not is_visible_in_tree():
		stop()
		_marked.clear()
		refresh()


func _notification(what: int) -> void:
	if what == NOTIFICATION_TRANSLATION_CHANGED and not _buttons.is_empty():
		refresh()


func _exit_tree() -> void:
	if listening == self:
		listening = null
