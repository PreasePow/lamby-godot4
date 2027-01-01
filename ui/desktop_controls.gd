class_name DesktopControls
extends Node
## Billentyűzet és egér számítógépen. Csak a PlayerHUD jeleit küldi, játéklogika nincs benne.
## Az érintős vezérlőket elrejti, de érintőképernyőnél az első érintésre visszahozza őket.

# A nyilak mindig ugyanazt teszik, mint a beállított mozgatóbillentyűk.
const ARROWS := {"left": KEY_LEFT, "right": KEY_RIGHT, "down": KEY_DOWN, "up": KEY_UP}
# Ennyi ideig látszik induláskor a súgósor.
const HINT_SECONDS := 12.0

var _hud: PlayerHUD
var _menu: SettingsMenu
var _held := {}
var _side := 0.0
var _down := false
var _last_side := 1.0
var _attacking := false
var _hint := Label.new()
var _bindings := ControlBindings.shared()


func _ready() -> void:
	_hud = get_parent()
	_menu = _hud.get_node("%SettingsMenu")
	# Nyitott menü mellett is él, hogy az Esc be tudja zárni.
	process_mode = Node.PROCESS_MODE_ALWAYS
	for button: Button in [_hud.get_node("%WeaponButton"), _hud.get_node("%JumpButton"), _hud.get_node("%HealButton")]:
		# A Szóköz ne az utoljára megkattintott gombot nyomja meg.
		button.focus_mode = Control.FOCUS_NONE
	_hint.add_to_group("key_hint")
	_hint.auto_translate_mode = Node.AUTO_TRANSLATE_MODE_DISABLED
	_say_keys()
	_bindings.changed.connect(_say_keys)
	_hint.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_hint.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_hint.add_theme_font_size_override("font_size", 18)
	_hint.add_theme_constant_override("outline_size", 6)
	_hint.add_theme_color_override("font_outline_color", Color(0, 0, 0, 0.7))
	_hud.add_child.call_deferred(_hint)
	# A beállításpanel alá kerül, hogy nyitva ne lógjon a gombjaira.
	_hud.move_child.call_deferred(_hint, _menu.get_index())
	_hint.set_anchors_and_offsets_preset.call_deferred(Control.PRESET_BOTTOM_WIDE, Control.PRESET_MODE_MINSIZE, 24)
	get_tree().create_timer(HINT_SECONDS).timeout.connect(_hint.hide)
	_show_touch(false)


func _show_touch(on: bool) -> void:
	_hud.show_touch(on)
	if on:
		_hint.hide()


func _say_keys() -> void:
	var names := []
	for action: String in ["left", "right", "down", "jump", "dash", "weapon"]:
		names.append(ControlBindings.key_label(_bindings.code(ControlBindings.KEYS, action)))
	_hint.text = tr("%s/%s futás    %s guggolás    %s ugrás    %s Dash    Egér támadás    %s fegyver    Esc beállítások") % names


func _input(event: InputEvent) -> void:
	if event is InputEventScreenTouch and event.pressed:
		_show_touch(true)
	elif event is InputEventKey and not event.echo:
		_key(event)
	elif _attacking and event is InputEventMouseButton and not event.pressed and event.button_index == MOUSE_BUTTON_LEFT:
		_finish_attack()


# Ami eddig eljut, azt nem kapta el egyetlen gomb sem.
func _unhandled_input(event: InputEvent) -> void:
	if not event is InputEventMouseButton or not event.pressed or event.button_index != MOUSE_BUTTON_LEFT:
		return
	# Az érintésből emulált egeret kihagyja.
	if event.device != InputEvent.DEVICE_ID_EMULATION and not get_tree().paused and _hud.visible:
		_attacking = true
		_hud.attack_held_changed.emit(true)
		_hud.aim_changed.emit(_aim())


func _process(_delta: float) -> void:
	if get_tree().paused:
		_release()
	elif _attacking:
		# Átvezető alatt a HUD eltűnik: a megkezdett támadás elmarad.
		if _hud.visible:
			_hud.aim_changed.emit(_aim())
		else:
			_cancel_attack()


func _notification(what: int) -> void:
	if what == NOTIFICATION_APPLICATION_FOCUS_OUT and is_node_ready():
		_release()
	elif what == NOTIFICATION_TRANSLATION_CHANGED and is_node_ready():
		_say_keys()


func _key(event: InputEventKey) -> void:
	# A billentyű helye számít, nem a felirata, így más kiosztással is ugyanott van.
	var key := event.physical_keycode if event.physical_keycode != KEY_NONE else event.keycode
	# Az átállításhoz lenyomott billentyűt a lista kapja.
	if BindList.listening != null:
		return
	var action := _bindings.action(ControlBindings.KEYS, key)
	if event.pressed:
		if key == KEY_ESCAPE and _hud.bag.visible:
			_hud.toggle_bag()
		elif key == KEY_B and action == "" and not _menu.visible and _hud.visible:
			_hud.toggle_bag()
		elif key == KEY_ESCAPE:
			if _menu.visible:
				_menu.close()
			else:
				_menu.open()
		if get_tree().paused:
			return
		_held[key] = true
		if action == "jump":
			_hud.jump_requested.emit()
		elif action == "dash":
			_dash()
		elif action == "weapon":
			_hud.next_weapon()
		elif action == "act":
			_hud.act_requested.emit()
	else:
		_held.erase(key)
	_update_move(key if event.pressed else KEY_NONE)


# Ha mindkét irány le van nyomva, a később lenyomott nyer.
func _update_move(pressed: Key) -> void:
	var left := _any_held("left")
	var right := _any_held("right")
	var side := float(right) - float(left)
	if left and right:
		side = -1.0 if _moves(pressed, "left") else 1.0 if _moves(pressed, "right") else _side
	var down := _any_held("down")
	_hud.move_changed.emit(Vector2(side, float(down) - float(_any_held("up"))).limit_length(1.0))
	if down != _down:
		_down = down
		_hud.move_down_changed.emit(down)
	if side != _side:
		var before := _side
		_side = side
		# Előbb elengedi a régit, hogy sose legyen balra és jobbra egyszerre.
		_push(before, false)
		_push(side, true)


func _any_held(action: String) -> bool:
	return _held.has(ARROWS[action]) or _held.has(_bindings.code(ControlBindings.KEYS, action))


func _moves(key: Key, action: String) -> bool:
	return key == ARROWS[action] or key == _bindings.code(ControlBindings.KEYS, action)


func _push(side: float, pressed: bool) -> void:
	if side == 0.0:
		return
	if pressed:
		_last_side = side
	if side < 0.0:
		_hud.move_left_changed.emit(pressed)
	else:
		_hud.move_right_changed.emit(pressed)


# A Dash a játékban dupla lökés, a Shift ezt teszi meg egy gombbal.
func _dash() -> void:
	var side := _side if _side != 0.0 else _last_side
	for i in 2:
		_push(side, false)
		_push(side, true)
	if _side == 0.0:
		_push(side, false)


# Ugyanaz a sorrend, mint a célzó joysticknál.
func _finish_attack() -> void:
	_attacking = false
	_hud.aim_changed.emit(Vector2.ZERO)
	_hud.attack_requested.emit(_aim())
	_hud.attack_held_changed.emit(false)


# Szünetnél és fókuszvesztésnél támadás nélkül enged el mindent.
func _release() -> void:
	_cancel_attack()
	if not _held.is_empty():
		_held.clear()
		_update_move(KEY_NONE)


func _cancel_attack() -> void:
	if _attacking:
		_attacking = false
		_hud.aim_changed.emit(Vector2.ZERO)
		_hud.attack_held_changed.emit(false)


# A játékostól az egér felé mutató irány.
func _aim() -> Vector2:
	var player := get_tree().get_first_node_in_group("player") as Node2D
	if player == null:
		return Vector2.ZERO
	return (player.get_global_mouse_position() - player.global_position).normalized()
