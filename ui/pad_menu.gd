class_name PadMenu
extends Control
## A Beállítás menü kezelése kontrollerrel: látható keret a kiválasztott gomb körül, D-pad vagy bal kar a lépkedéshez,
## LB/RB a fülekhez, a választó és a visszalépő gomb a gyártó szokása szerint.

const RING := Color(1.0, 0.72, 0.28)
# Nyomva tartva ennyi idő után, majd ilyen sűrűn lép tovább (másodperc).
const FIRST := 0.4
const NEXT := 0.11
const LEAN := Vector2(0.55, 0.35)

var pads: PadControls
var _menu: SettingsMenu
var _active := false
var _way := Vector2i.ZERO
var _wait := 0.0
var _ring := Rect2()


func _init(menu: SettingsMenu) -> void:
	_menu = menu
	mouse_filter = Control.MOUSE_FILTER_IGNORE


func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_menu.visibility_changed.connect(_on_menu)
	_on_menu()


func set_active(on: bool) -> void:
	_active = on
	_on_menu()


func _on_menu() -> void:
	_way = Vector2i.ZERO
	visible = _active and _menu.visible
	set_process(visible)
	_menu.show_pad_hint(visible)
	# A menü gyerekei csak ezután számítanak láthatónak.
	if visible:
		_find_place.call_deferred()


func _find_place() -> void:
	if visible and not _current_is_mine():
		_focus_first()


func press(code: int) -> void:
	match code:
		JOY_BUTTON_LEFT_SHOULDER:
			_turn(-1)
		JOY_BUTTON_RIGHT_SHOULDER:
			_turn(1)
		JOY_BUTTON_DPAD_LEFT, JOY_BUTTON_DPAD_RIGHT, JOY_BUTTON_DPAD_UP, JOY_BUTTON_DPAD_DOWN:
			_step(Vector2i(PadGlyph.ARMS[code]))
		_:
			if code == pads.accept_code():
				_accept()
			elif code == pads.cancel_code() or code == JOY_BUTTON_START or ControlBindings.shared().action(ControlBindings.PAD, code) == "settings":
				_menu.close()


## A bal kar állása (holtsáv után); nyomva tartva ismétel.
func steer(pull: Vector2) -> void:
	var held := _way != Vector2i.ZERO
	var way := Vector2i.ZERO
	if pull.length() > (LEAN.y if held else LEAN.x):
		way = Vector2i(signi(roundi(pull.x * 10.0)), 0) if absf(pull.x) > absf(pull.y) else Vector2i(0, signi(roundi(pull.y * 10.0)))
	if way != _way:
		_way = way
		_wait = FIRST
		if way != Vector2i.ZERO:
			_step(way)


func _process(delta: float) -> void:
	var way := _way
	if way == Vector2i.ZERO:
		way = _held_arm()
	if way == Vector2i.ZERO or BindList.listening != null:
		_wait = FIRST
	else:
		_wait -= delta
		if _wait <= 0.0:
			_wait = NEXT
			_step(way)
	var now := get_viewport().gui_get_focus_owner()
	var ring := now.get_global_rect() if now != null and _menu.is_ancestor_of(now) else Rect2()
	if ring != _ring:
		_ring = ring
		queue_redraw()


func _held_arm() -> Vector2i:
	for code: int in PadGlyph.ARMS:
		if pads.is_down(code):
			return Vector2i(PadGlyph.ARMS[code])
	return Vector2i.ZERO


func _draw() -> void:
	if not _ring.has_area():
		return
	var frame := StyleBoxFlat.new()
	frame.draw_center = false
	frame.border_color = RING
	frame.set_border_width_all(4)
	frame.set_corner_radius_all(12)
	draw_style_box(frame, _ring.grow(5.0))


func _turn(by: int) -> void:
	_menu.tabs.current_tab = posmod(_menu.tabs.current_tab + by, _menu.tabs.get_tab_count())
	# Az új lap elrendezése a következő képkockára készül el.
	await get_tree().process_frame
	if visible:
		_focus_first()


func _current_is_mine() -> bool:
	var now := get_viewport().gui_get_focus_owner()
	return now != null and now.is_visible_in_tree() and _menu.is_ancestor_of(now)


func _focus_first() -> void:
	var rows := _rows()
	if not rows.is_empty():
		_choose(rows[0], rows[0][0].get_global_rect().get_center().x)


func _accept() -> void:
	var button := get_viewport().gui_get_focus_owner() as BaseButton
	if button == null or button.disabled or not _menu.is_ancestor_of(button):
		return
	if button.toggle_mode:
		button.button_pressed = true
	button.pressed.emit()


# A lap sorai fentről lefelé, a végén a menü alsó gombjaival.
func _rows() -> Array:
	var rows := []
	for part: Control in [_menu.tabs.get_current_tab_control(), _menu.bottom]:
		var here: Array[Control] = []
		for control: Control in part.find_children("*", "Control", true, false):
			if (control is BaseButton and not control.disabled or control is Slider) and control.is_visible_in_tree():
				here.append(control)
		here.sort_custom(func(a: Control, b: Control) -> bool: return a.global_position.y < b.global_position.y)
		var bottom_ := -INF
		for control in here:
			var middle := control.get_global_rect().get_center().y
			if middle > bottom_:
				rows.append([])
				bottom_ = control.get_global_rect().end.y
			rows[-1].append(control)
	for row: Array in rows:
		row.sort_custom(func(a: Control, b: Control) -> bool: return a.global_position.x < b.global_position.x)
	return rows


# Egy sorban a bekapcsolt választás az első, különben a legközelebbi.
func _choose(row: Array, x: float) -> void:
	var best: Control = null
	for control: Control in row:
		if control is BaseButton and control.toggle_mode and control.button_pressed:
			best = control
			break
		if best == null or absf(control.get_global_rect().get_center().x - x) < absf(best.get_global_rect().get_center().x - x):
			best = control
	best.grab_focus()


func _step(way: Vector2i) -> void:
	if not _current_is_mine():
		_focus_first()
		return
	var now := get_viewport().gui_get_focus_owner()
	var rows := _rows()
	var at := rows.find_custom(func(row: Array) -> bool: return now in row)
	if at < 0:
		_focus_first()
	elif way.y != 0:
		_choose(rows[posmod(at + way.y, rows.size())], now.get_global_rect().get_center().x)
	elif now is Slider:
		now.value += now.step * way.x
	else:
		var place: int = rows[at].find(now) + way.x
		if place >= 0 and place < rows[at].size():
			(rows[at][place] as Control).grab_focus()
