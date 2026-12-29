class_name DesktopControls
extends Node
## Billentyűzet és egér számítógépen. Csak a PlayerHUD jeleit küldi, játéklogika nincs benne.
## Az érintős vezérlőket elrejti, de érintőképernyőnél az első érintésre visszahozza őket.

const HELP := {
	"A / D vagy ← →": "futás, kétszer gyorsan: Dash",
	"S vagy ↓": "guggolás, platformon leugrás",
	"Szóköz, W vagy ↑": "ugrás",
	"Shift": "Dash",
	"Bal egérgomb": "támadás az egér felé, mágiánál nyomva tartva tölt",
	"J": "támadás arra, amerre néz",
	"Q, jobb egérgomb vagy görgő": "fegyverváltás",
	"Esc": "beállítások",
	"F11": "ablak vagy teljes képernyő",
}
const LEFT: Array[Key] = [KEY_A, KEY_LEFT]
const RIGHT: Array[Key] = [KEY_D, KEY_RIGHT]
const DOWN: Array[Key] = [KEY_S, KEY_DOWN]
const JUMP: Array[Key] = [KEY_SPACE, KEY_W, KEY_UP]
# Ennyi ideig látszik induláskor a súgósor.
const HINT_SECONDS := 12.0

var _hud: PlayerHUD
var _menu: SettingsMenu
var _held := {}
var _side := 0.0
var _down := false
var _last_side := 1.0
# Mivel támad éppen: 0 = semmivel, különben az egérgomb vagy a J.
var _attack := 0
var _hint := Label.new()
var _weapon_place := Vector2.ZERO


func _ready() -> void:
	_hud = get_parent()
	_menu = _hud.get_node("%SettingsMenu")
	# Nyitott menü mellett is él, hogy az Esc be tudja zárni.
	process_mode = Node.PROCESS_MODE_ALWAYS
	var weapon: Button = _hud.get_node("%WeaponButton")
	_weapon_place = weapon.position
	for button: Button in [weapon, _hud.get_node("%JumpButton"), _hud.get_node("%HealButton")]:
		# A Szóköz ne az utoljára megkattintott gombot nyomja meg.
		button.focus_mode = Control.FOCUS_NONE
	_hint.text = "A/D futás    S guggolás    Szóköz ugrás    Shift Dash    Egér támadás    Q fegyver    Esc beállítások"
	_hint.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_hint.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_hint.add_theme_font_size_override("font_size", 18)
	_hint.add_theme_constant_override("outline_size", 6)
	_hint.add_theme_color_override("font_outline_color", Color(0, 0, 0, 0.7))
	_hud.add_child.call_deferred(_hint)
	_hint.set_anchors_and_offsets_preset.call_deferred(Control.PRESET_BOTTOM_WIDE, Control.PRESET_MODE_MINSIZE, 24)
	get_tree().create_timer(HINT_SECONDS).timeout.connect(_hint.hide)
	_show_touch(false)


func _show_touch(on: bool) -> void:
	for path: String in ["%MoveStick", "%AttackStick", "%JumpButton"]:
		(_hud.get_node(path) as Control).visible = on
	var weapon: Button = _hud.get_node("%WeaponButton")
	# Joystick nélkül a sarokba kerül, ahol nincs útban.
	weapon.position = _weapon_place if on else (weapon.get_parent() as Control).size - weapon.size
	if on:
		_hint.hide()


func _input(event: InputEvent) -> void:
	if event is InputEventScreenTouch and event.pressed:
		_show_touch(true)
	elif event is InputEventKey and not event.echo:
		_key(event)
	elif event is InputEventMouseButton and not event.pressed and event.button_index == _attack:
		_finish_attack(_aim())


# Ami eddig eljut, azt nem kapta el egyetlen gomb sem.
func _unhandled_input(event: InputEvent) -> void:
	if not event is InputEventMouseButton or not event.pressed or get_tree().paused:
		return
	# Az érintésből emulált egeret kihagyja.
	if event.device == InputEvent.DEVICE_ID_EMULATION:
		return
	match event.button_index:
		MOUSE_BUTTON_LEFT:
			_start_attack(MOUSE_BUTTON_LEFT)
		MOUSE_BUTTON_RIGHT, MOUSE_BUTTON_WHEEL_UP, MOUSE_BUTTON_WHEEL_DOWN:
			_hud.next_weapon()


func _process(_delta: float) -> void:
	if get_tree().paused:
		_release()
	elif _attack == MOUSE_BUTTON_LEFT:
		_hud.aim_changed.emit(_aim())


func _notification(what: int) -> void:
	if what == NOTIFICATION_APPLICATION_FOCUS_OUT and is_node_ready():
		_release()


func _key(event: InputEventKey) -> void:
	# A billentyű helye számít, nem a felirata, így más kiosztással is ugyanott van.
	var key := event.physical_keycode if event.physical_keycode != KEY_NONE else event.keycode
	if event.pressed:
		if key == KEY_ESCAPE:
			if _menu.visible:
				_menu.close()
			else:
				_menu.open()
		elif key == KEY_F11 or (key == KEY_ENTER and event.alt_pressed):
			_menu.toggle_fullscreen()
		if get_tree().paused:
			return
		_held[key] = true
		if key in JUMP:
			_hud.jump_requested.emit()
		elif key == KEY_SHIFT:
			_dash()
		elif key == KEY_Q:
			_hud.next_weapon()
		elif key == KEY_J:
			_start_attack(KEY_J)
	else:
		_held.erase(key)
		if key == KEY_J and _attack == KEY_J:
			_finish_attack(Vector2.ZERO)
	_update_move(key if event.pressed else KEY_NONE)


# Ha mindkét irány le van nyomva, a később lenyomott nyer.
func _update_move(pressed: Key) -> void:
	var left := _any_held(LEFT)
	var right := _any_held(RIGHT)
	var side := float(right) - float(left)
	if left and right:
		side = -1.0 if pressed in LEFT else 1.0 if pressed in RIGHT else _side
	var down := _any_held(DOWN)
	if down != _down:
		_down = down
		_hud.move_down_changed.emit(down)
	if side != _side:
		var before := _side
		_side = side
		# Előbb elengedi a régit, hogy sose legyen balra és jobbra egyszerre.
		_push(before, false)
		_push(side, true)


func _any_held(keys: Array[Key]) -> bool:
	return keys.any(func(key: Key) -> bool: return _held.has(key))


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


func _start_attack(with: int) -> void:
	if _attack != 0:
		return
	_attack = with
	_hud.attack_held_changed.emit(true)
	if with == MOUSE_BUTTON_LEFT:
		_hud.aim_changed.emit(_aim())


# Ugyanaz a sorrend, mint a célzó joysticknál.
func _finish_attack(direction: Vector2) -> void:
	_attack = 0
	_hud.aim_changed.emit(Vector2.ZERO)
	_hud.attack_requested.emit(direction)
	_hud.attack_held_changed.emit(false)


# Szünetnél és fókuszvesztésnél támadás nélkül enged el mindent.
func _release() -> void:
	if _attack != 0:
		_attack = 0
		_hud.aim_changed.emit(Vector2.ZERO)
		_hud.attack_held_changed.emit(false)
	if not _held.is_empty():
		_held.clear()
		_update_move(KEY_NONE)


# A játékostól az egér felé mutató irány.
func _aim() -> Vector2:
	var player := get_tree().get_first_node_in_group("player") as Node2D
	if player == null:
		return Vector2.ZERO
	return (player.get_global_mouse_position() - player.global_position).normalized()
