class_name PadControls
extends Node
## Kontroller telefonon és gépen. Csak a PlayerHUD jeleit küldi, játéklogika nincs benne.
## Tartja a csatlakozott kontrollerek listáját, a menüben a PadMenu-nek, betanításkor a PadTeacher-nek adja tovább a gombokat.

signal pads_changed

# Célzás a jobb karral: ettől kezd támadni, és ez alatt számít elengedettnek (a holtsáv után).
const AIM := Vector2(0.45, 0.25)
# A visszapattanó kar ennyi ideig nem indít újabb támadást (másodperc).
const BOUNCE := 0.1
const PULL := Vector2(0.5, 0.35)
# Másik kontroller karja ettől veszi át az irányítást.
const TAKEOVER := 0.7
const NOTE_SECONDS := 5.0

## Az utoljára használt kontroller; -1, ha nincs.
var device := -1
## Kontrollerrel játszik-e épp.
var in_use := false
# Eszköz -> {name, guid, known, brand}.
var _pads := {}
# Akiknek a betanítását most nem kérte (GUID).
var _declined := {}
var _bindings := ControlBindings.shared()
var _hud: PlayerHUD
var _menu: SettingsMenu
var _navigator: PadMenu
var _teacher := PadTeacher.new()
var _note := Label.new()
var _note_left := 0.0
var _clock := 0.0

var _axes := {}
var _pulled := {}
# Ami le van nyomva, és ami ebből a játéknak szólt (menüben lenyomott gomb nem).
var _downs := {}
var _held := {}
var _pull := Vector2.ZERO
var _side := 0.0
var _down := false
var _last_side := 1.0
var _by_button := false
var _by_stick := false
var _way := Vector2.ZERO
var _quiet_until := 0.0
# Menü után a karnak előbb középre kell érnie.
var _move_spent := false
var _aim_spent := false
var _lost := false


func _ready() -> void:
	_hud = get_parent()
	_menu = _hud.settings()
	_navigator = _menu.navigator
	_navigator.pads = self
	_menu.pad_page.pads = self
	process_mode = Node.PROCESS_MODE_ALWAYS
	Input.ignore_joypad_on_unfocused_application = true
	# A mérés eredményét a jobb oldali gomb is bezárja.
	var back := InputEventJoypadButton.new()
	back.device = -1
	back.button_index = JOY_BUTTON_B
	InputMap.action_add_event("ui_cancel", back)
	_menu.add_child(_teacher)
	_teacher.closed.connect(_on_taught)
	_teacher.declined.connect(func(which: int) -> void: _declined[_pads[which].guid if _pads.has(which) else ""] = true)
	_note.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_note.auto_translate_mode = Node.AUTO_TRANSLATE_MODE_DISABLED
	_note.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_note.add_theme_font_size_override("font_size", 20)
	_note.add_theme_constant_override("outline_size", 6)
	_note.add_theme_color_override("font_outline_color", Color(0, 0, 0, 0.7))
	_note.hide()
	_hud.add_child.call_deferred(_note)
	_hud.move_child.call_deferred(_note, _menu.get_index())
	_note.set_anchors_and_offsets_preset.call_deferred(Control.PRESET_BOTTOM_WIDE, Control.PRESET_MODE_MINSIZE, 24)
	Input.joy_connection_changed.connect(_on_connection)
	_bindings.changed.connect(_refresh_sign)
	for which in Input.get_connected_joypads():
		_find(which)


func pad() -> Dictionary:
	return _pads.get(device, {})


func brand() -> ControlBindings.Brand:
	if _bindings.look >= 0:
		return _bindings.look as ControlBindings.Brand
	return pad().get("brand", ControlBindings.Brand.XBOX)


## A menü elfogadó és visszalépő gombja: a Nintendo kontrollerein a jobb oldali gomb (A) fogad el.
func accept_code() -> int:
	return JOY_BUTTON_B if brand() == ControlBindings.Brand.NINTENDO else JOY_BUTTON_A


func cancel_code() -> int:
	return JOY_BUTTON_A if brand() == ControlBindings.Brand.NINTENDO else JOY_BUTTON_B


## A két kar nyers állása: x = futás, y = célzás (a felcserélést is figyelembe véve).
func sticks() -> Array[Vector2]:
	var at: PackedFloat32Array = _axes.get(device, PackedFloat32Array([0, 0, 0, 0]))
	var pair: Array[Vector2] = [Vector2(at[0], at[1]), Vector2(at[2], at[3])]
	if _bindings.swapped:
		pair.reverse()
	return pair


func is_down(code: int) -> bool:
	return _downs.has(code)


func rumble(weak: float, strong: float, seconds: float) -> void:
	if _bindings.rumble and in_use and device in Input.get_connected_joypads():
		Input.start_joy_vibration(device, weak, strong, seconds)


## Elkezdi a használatban lévő kontroller betanítását.
func teach() -> void:
	if _pads.has(device):
		_teacher.start(device, _pads[device], false)


# --- Csatlakozás ---

func _on_connection(which: int, connected: bool) -> void:
	if connected:
		_find(which)
		note(tr("Kontroller: %s") % _pads[which].name)
	else:
		unplug(which)


func _find(which: int) -> void:
	plug(which, Input.get_joy_name(which), Input.get_joy_guid(which), Input.is_joy_known(which), str(Input.get_joy_info(which).get("vendor_id", "")))


func plug(which: int, pad_name: String, guid: String, known: bool, vendor := "") -> void:
	_axes.erase(which)
	if _bindings.maps.has(guid):
		PadMapping.use(guid, _bindings.maps[guid])
		known = true
	_pads[which] = {
		"name": pad_name if pad_name != "" else tr("Névtelen kontroller"), "guid": guid, "known": known,
		"brand": ControlBindings.brand_of(pad_name, vendor),
	}
	if device == -1:
		device = which
	pads_changed.emit()


func unplug(which: int) -> void:
	_teacher.lost(which)
	_pads.erase(which)
	_axes.erase(which)
	for key: Vector2i in _pulled.keys():
		if key.x == which:
			_pulled.erase(key)
	if which == device:
		_release()
		_downs.clear()
		device = _pads.keys()[0] if not _pads.is_empty() else -1
		if in_use:
			_use(false)
			if not OS.has_feature("pc"):
				_hud.show_touch(true)
			# Játék közben megáll és kinyitja a menüt; betöltés alatt megvárja a végét.
			_lost = true
	pads_changed.emit()


func _on_taught(which: int, mapping: String) -> void:
	if not _pads.has(which):
		return
	var one: Dictionary = _pads[which]
	if mapping != "":
		_bindings.maps[one.guid] = mapping
		one.known = true
		_bindings.save_all()
	PadMapping.use(one.guid, _bindings.maps.get(one.guid, ""))
	_axes.erase(which)
	pads_changed.emit()


# --- Bejövő gombok ---

func _input(event: InputEvent) -> void:
	if event is InputEventJoypadMotion:
		get_viewport().set_input_as_handled()
		_axis(event.device, event.axis, event.axis_value)
	elif event is InputEventJoypadButton:
		get_viewport().set_input_as_handled()
		if _teacher.visible:
			_teacher.button(event.device, event.button_index, event.pressed)
		else:
			_button(event.device, event.button_index, event.pressed)
	elif event is InputEventScreenTouch and event.pressed:
		_use(false)
		_hud.show_touch(true)
	elif event is InputEventKey or event is InputEventMouseButton:
		if in_use and event.is_pressed() and event.device != InputEvent.DEVICE_ID_EMULATION:
			_use(false)
	elif event is InputEventMouseMotion and Input.mouse_mode == Input.MOUSE_MODE_HIDDEN and event.relative.length() > 2.0:
		Input.mouse_mode = Input.MOUSE_MODE_VISIBLE


func _axis(from: int, axis: int, value: float) -> void:
	if _teacher.visible:
		_teacher.axis(from, axis, value)
		return
	if axis == JOY_AXIS_TRIGGER_LEFT or axis == JOY_AXIS_TRIGGER_RIGHT:
		# Két határ, hogy a félig húzott ravasz ne kapcsolgasson.
		var key := Vector2i(from, axis)
		var was := _pulled.has(key)
		if not was and value > PULL.x:
			_pulled[key] = true
			_button(from, ControlBindings.TRIGGER + axis, true)
		elif was and value < PULL.y:
			_pulled.erase(key)
			_button(from, ControlBindings.TRIGGER + axis, false)
		return
	if axis > JOY_AXIS_RIGHT_Y:
		return
	if not _axes.has(from):
		_axes[from] = PackedFloat32Array([0, 0, 0, 0])
	_axes[from][axis] = value
	if from != device or not in_use:
		if absf(value) < TAKEOVER:
			return
		_take(from)
	_steer()


func _button(from: int, code: int, pressed: bool) -> void:
	if not pressed:
		if from == device:
			_downs.erase(code)
		if from == device and _held.erase(code):
			_let_go(code)
		return
	_take(from)
	_downs[code] = true
	var one: Dictionary = pad()
	if BindList.listening != null:
		if BindList.listening.kind == ControlBindings.PAD:
			BindList.listening.take(code)
		return
	if not one.is_empty() and not one.known and not _declined.has(one.guid) and _offer(one):
		return
	if _menu.visible:
		_navigator.press(code)
	elif _hud.bag.visible:
		if code in [cancel_code(), JOY_BUTTON_BACK, JOY_BUTTON_START]:
			_hud.toggle_bag()
	elif code == JOY_BUTTON_BACK and _bindings.action(ControlBindings.PAD, code) == "" and not _blocked():
		_hud.toggle_bag()
	elif not _blocked():
		_held[code] = true
		_press(_bindings.action(ControlBindings.PAD, code))


# Androidon az általános leképezés legtöbbször jó, ott elég egy felirat; máshol felkínálja a betanítást.
func _offer(one: Dictionary) -> bool:
	if OS.has_feature("android"):
		_declined[one.guid] = true
		note(tr("Ismeretlen kontroller. Ha valami nem jó gombon van: Beállítás, Kontroller, Betanítás."))
		return false
	if not _menu.visible:
		_menu.open()
		if not _menu.visible:
			return false
		_release()
	_menu.show_pad_page()
	_teacher.start(device, one, true)
	return true


func _take(from: int) -> void:
	if from != device:
		_release()
		_downs.clear()
		device = from
		if not _pads.has(from):
			plug(from, "", "", true)
		pads_changed.emit()
	_use(true)


func _use(on: bool) -> void:
	if on == in_use:
		return
	in_use = on
	_navigator.set_active(on)
	if on:
		_hud.show_touch(false)
		get_tree().call_group("key_hint", "hide")
	else:
		_release()
	if OS.has_feature("pc"):
		Input.mouse_mode = Input.MOUSE_MODE_HIDDEN if on else Input.MOUSE_MODE_VISIBLE
	_refresh_sign()


func _refresh_sign() -> void:
	if in_use:
		_hud.show_sign(_bindings.code(ControlBindings.PAD, "act"), brand())
	else:
		_hud.show_sign()


# Betöltés, önbeállítás, mérés és nyitott menü alatt semmi nem jut a játékba.
func _blocked() -> bool:
	return get_tree().paused or not _hud.visible


func _process(delta: float) -> void:
	_clock += delta
	if _note_left > 0.0:
		_note_left -= delta
		if _note_left <= 0.0:
			_note.hide()
	if _aim_spent and _clock >= _quiet_until:
		_aim_spent = _aim_out()
	if not _blocked():
		if _lost:
			_menu.open()
			_menu.show_pad_page()
	else:
		_release()
		if _menu.visible:
			_lost = false


func _notification(what: int) -> void:
	if what == NOTIFICATION_APPLICATION_FOCUS_OUT and is_node_ready():
		_release()


func note(words: String) -> void:
	_note.text = words
	_note.show()
	_note_left = NOTE_SECONDS


# --- Játék ---

func _press(action: String) -> void:
	match action:
		"jump":
			_hud.jump_requested.emit()
		"dash":
			_dash()
		"attack":
			if not _by_stick:
				_hud.attack_held_changed.emit(true)
			_by_button = true
		"weapon":
			_hud.next_weapon()
		"heal":
			_hud.heal_requested.emit()
		"act":
			_hud.act_requested.emit()
		"settings":
			_menu.open()
			_release()
		"left", "right", "up", "down":
			_move()


func _let_go(code: int) -> void:
	var action := _bindings.action(ControlBindings.PAD, code)
	if action == "attack" and _by_button:
		_by_button = false
		_finish_attack()
	elif action in ["left", "right", "up", "down"]:
		_move()


func _steer() -> void:
	if _blocked():
		_navigator.steer(_bindings.past_dead(sticks()[0]) if _menu.visible else Vector2.ZERO)
		return
	_move()
	_aim(_bindings.past_dead(sticks()[1]))


func _is_held(action: String) -> float:
	return float(_held.has(_bindings.code(ControlBindings.PAD, action)))


func _move() -> void:
	var pull := _bindings.past_dead(sticks()[0])
	if _move_spent:
		_move_spent = pull != Vector2.ZERO
		pull = Vector2.ZERO
	if pull == Vector2.ZERO:
		pull = Vector2(_is_held("right") - _is_held("left"), _is_held("down") - _is_held("up")).limit_length(1.0)
	_go(pull)


func _go(pull: Vector2) -> void:
	if pull != _pull:
		_pull = pull
		_hud.move_changed.emit(pull)
	var state := MoveStick.read(pull, _side, _down)
	if (state.y > 0.0) != _down:
		_down = state.y > 0.0
		_hud.move_down_changed.emit(_down)
	if state.x != _side:
		var before := _side
		_side = state.x
		# Előbb elengedi a régit, hogy sose legyen balra és jobbra egyszerre.
		_push(before, false)
		_push(_side, true)


func _push(side: float, pressed: bool) -> void:
	if side == 0.0:
		return
	if pressed:
		_last_side = side
	if side < 0.0:
		_hud.move_left_changed.emit(pressed)
	else:
		_hud.move_right_changed.emit(pressed)


# A Dash a játékban dupla lökés, a gomb ezt teszi meg.
func _dash() -> void:
	var side := _side if _side != 0.0 else _last_side
	for i in 2:
		_push(side, false)
		_push(side, true)
	if _side == 0.0:
		_push(side, false)
	rumble(0.35, 0.0, 0.1)


# A jobb kar úgy viselkedik, mint a képernyő célzó joystickja: kihúzva tölt és céloz, elengedve lő.
func _aim(stick: Vector2) -> void:
	var far := stick.length()
	if _aim_spent:
		return
	if far > AIM.x:
		if not _by_stick and not _by_button:
			_hud.attack_held_changed.emit(true)
		_by_stick = true
		# A visszaengedett kar útja már nem célzás.
		_way = stick / far
		_hud.aim_changed.emit(_way)
	elif _by_stick and far < AIM.y:
		_by_stick = false
		if not _by_button:
			_finish_attack()
		else:
			_way = Vector2.ZERO
			_hud.aim_changed.emit(_way)


# Ugyanaz a sorrend, mint a célzó joysticknál. Célzás nélkül nulla irány megy: amerre néz.
func _finish_attack() -> void:
	var way := _way
	_end_aim()
	_hud.aim_changed.emit(Vector2.ZERO)
	_hud.attack_requested.emit(way)
	_hud.attack_held_changed.emit(false)
	var magic := _hud.weapon() == PlayerRig3D.MAGIC
	rumble(0.3, 0.6 if magic else 0.0, 0.16 if magic else 0.08)


func _end_aim() -> void:
	_by_button = false
	_by_stick = false
	_way = Vector2.ZERO
	_aim_spent = true
	_quiet_until = _clock + BOUNCE


func _aim_out() -> bool:
	return _bindings.past_dead(sticks()[1]).length() > AIM.y


# Támadás nélkül enged el mindent.
func _release() -> void:
	if _by_button or _by_stick:
		_end_aim()
		_hud.aim_changed.emit(Vector2.ZERO)
		_hud.attack_held_changed.emit(false)
	_held.clear()
	# Amelyik kar most ki van térítve, annak előbb középre kell érnie.
	_move_spent = _bindings.past_dead(sticks()[0]) != Vector2.ZERO
	_aim_spent = _aim_spent or _aim_out()
	if _pull != Vector2.ZERO or _side != 0.0 or _down:
		_go(Vector2.ZERO)
