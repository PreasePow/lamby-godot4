extends CanvasLayer
class_name PlayerHUD

signal move_left_changed(pressed: bool)
signal move_right_changed(pressed: bool)
signal move_down_changed(pressed: bool)
# A kar teljes állása: x jobbra, y lefelé (0..1).
signal move_changed(pull: Vector2)
signal jump_requested
signal attack_held_changed(pressed: bool)
signal attack_requested(direction: Vector2)
signal aim_changed(direction: Vector2)
signal slot_selected(slot_index: int)
signal heal_requested
# A helyszínen lebegő gomb: tábla, ajtó, beszélgetés.
signal act_requested

# Touch ergonomics, not gameplay balance. One dp is 1/160 inch.
# The smallest button is 72 canvas units, so the lower bound keeps it at 48 dp.
const WEAPON_NAMES: Array[String] = ["SZABLYA", "MÁGIA"]

const MIN_DP_PER_UNIT: float = 48.0 / 72.0
# Upper bound: stops the controls from growing with the screen on tablets.
const MAX_DP_PER_UNIT: float = 0.8
# Keeps the zones from colliding on very small or misreported screens.
const MAX_ZONE_SCALE: float = 1.25

@onready var _zones: Array[Control] = [$TopLeft, $TopRight, $BottomLeft, $BottomRight, $TopCenter]
@onready var _health_bar: ProgressBar = %HealthBar
@onready var _life_look: LifeBar = %Look
@onready var _heal_button: Button = %HealButton
@onready var _charge_mark: ChargeMark = %ChargeMark
@onready var _flask: FlaskLook = %Flask
@onready var _shield_indicator: ProgressBar = %ShieldIndicator
@onready var _shield_label: Label = %ShieldLabel

var _heal_bag: HealBag
var _shield_controller: ShieldTimerController
var _zone_base_positions: Array[Vector2] = []
var _slot_index := 0
var _shield_share := 0.0
# A töltődő pajzs kis jele a pajzscsík végénél.
var _shield_mark := ChargeMark.new()
# Visszaszámláló a pajzs jele mellett.
var _countdown := ChargeMark.new()
var _fought := false
var bag := BagPanel.new()
var _bag_button := Button.new()
var _things := {}
var _bubble := SpeechBubble.new()
var _prompt := ActPrompt.new()
var _peaceful := false
var _weapon_place := Vector2.ZERO
var _foe := FoeBar.new()


func _enter_tree() -> void:
	get_window().size_changed.connect(_update_safe_layout)
	if is_node_ready():
		_update_safe_layout()


func _exit_tree() -> void:
	get_window().size_changed.disconnect(_update_safe_layout)


func _ready() -> void:
	for zone in _zones:
		_zone_base_positions.append(Vector2(zone.offset_left, zone.offset_top))
		# Scale each zone from its own screen corner.
		zone.pivot_offset = zone.size * Vector2(zone.anchor_left, zone.anchor_top)
	_update_safe_layout()

	%MoveStick.left_changed.connect(move_left_changed.emit)
	%MoveStick.right_changed.connect(move_right_changed.emit)
	%MoveStick.down_changed.connect(move_down_changed.emit)
	%MoveStick.moved.connect(move_changed.emit)
	%JumpButton.pressed.connect(func() -> void: jump_requested.emit())
	%AttackStick.held_changed.connect(attack_held_changed.emit)
	%AttackStick.released.connect(func(direction: Vector2) -> void: attack_requested.emit(direction))
	%AttackStick.aim_changed.connect(func(direction: Vector2) -> void: aim_changed.emit(direction))
	%WeaponButton.pressed.connect(next_weapon)
	_heal_button.pressed.connect(func() -> void: heal_requested.emit())
	_shield_mark.size = Vector2(122, 120)
	_shield_mark.small = 0.46
	_shield_mark.hide()
	_health_bar.get_parent().add_child(_shield_mark)
	_countdown.size = Vector2(250, 108)
	_countdown.small = 0.34
	_health_bar.get_parent().add_child(_countdown)
	_add_bag()
	_charge_mark.small = 0.42
	_charge_mark.scale = Vector2.ONE * 0.42
	_charge_mark.pivot_offset = Vector2.ZERO
	_heal_button.button_down.connect(func() -> void: _flask.self_modulate = Color(0.82, 0.82, 0.82))
	_heal_button.button_up.connect(func() -> void: _flask.self_modulate = Color.WHITE)
	_prompt.pressed.connect(func() -> void: act_requested.emit())
	add_child(_prompt)
	move_child(_prompt, 0)
	add_child(_bubble)
	move_child(_bubble, 0)
	add_child(_foe)
	move_child(_foe, 0)
	_shield_indicator.hide()
	_shield_label.hide()
	%SettingsButton.pressed.connect(%SettingsMenu.open)
	%SettingsButton.visible = _needs_settings_button()
	# A menü a többi vezérlő fölött legyen.
	move_child(%SettingsMenu, -1)
	_weapon_place = %WeaponButton.position
	if OS.has_feature("pc"):
		add_child(DesktopControls.new())
	else:
		# Megfordított tableten a kamera kivágása a másik oldalra kerül.
		DisplayServer.orientation_changed.connect(_on_orientation_changed)
	add_child(PadControls.new())


func _notification(what: int) -> void:
	if what == NOTIFICATION_TRANSLATION_CHANGED and _heal_bag != null:
		_on_charges_changed(_heal_bag.charges, HealBag.MAX_CHARGES)
	# The cutout may only be known, or may change, once the app has focus.
	if what == NOTIFICATION_APPLICATION_FOCUS_IN and is_node_ready():
		_update_safe_layout()
	# The release of a held button may never arrive in these states.
	elif (
		(what == NOTIFICATION_APPLICATION_FOCUS_OUT or what == NOTIFICATION_PAUSED)
		and is_node_ready()
	):
		_release_held_buttons()
	# Androidon a vissza gomb a Beállításokat nyitja és zárja, nem lép ki a játékból.
	elif what == NOTIFICATION_WM_GO_BACK_REQUEST and is_node_ready():
		if bag.visible:
			bag.close()
		elif %SettingsMenu.visible:
			%SettingsMenu.close()
		else:
			%SettingsMenu.open()


# Androidon a vissza gomb vagy gesztus hozza elő a Beállításokat, ott nem kell külön gomb a képre.
func _needs_settings_button() -> bool:
	return not OS.has_feature("android")


func settings() -> SettingsMenu:
	return %SettingsMenu


func _on_orientation_changed(_orientation: int) -> void:
	_update_safe_layout.call_deferred()


# Hiding a button makes it drop its press: it emits button_up, but not pressed.
# Toggling `disabled` instead would leave it stuck while the tree is paused.
func _release_held_buttons() -> void:
	for zone in _zones:
		if zone.visible:
			zone.hide()
			zone.show()


func _update_safe_layout() -> void:
	var window := get_window()
	var window_rect := Rect2(window.position, window.size)
	if OS.has_feature("mobile"):
		_apply_safe_layout(
			window_rect,
			Rect2(DisplayServer.get_display_safe_area()),
			DisplayServer.screen_get_dpi()
		)
	else:
		# Desktop: no cutout, and no touch size to honour.
		_apply_safe_layout(window_rect, window_rect, 0)


# Rects are in screen pixels. A dpi of 0 leaves the zones unscaled.
func _apply_safe_layout(window_rect: Rect2, safe_rect: Rect2, dpi: int) -> void:
	if not window_rect.has_area():
		return
	var units_per_pixel := get_window().get_visible_rect().size / window_rect.size

	var inset_start := Vector2.ZERO
	var inset_end := Vector2.ZERO
	var safe := window_rect.intersection(safe_rect)
	if safe.has_area():
		inset_start = (safe.position - window_rect.position) * units_per_pixel
		inset_end = (window_rect.end - safe.end) * units_per_pixel

	var zone_scale := 1.0
	if dpi > 0:
		var dp_per_unit := 160.0 / (dpi * units_per_pixel.x)
		zone_scale = minf(
			clampf(dp_per_unit, MIN_DP_PER_UNIT, MAX_DP_PER_UNIT) / dp_per_unit,
			MAX_ZONE_SCALE
		)

	_prompt.scale = Vector2.ONE * zone_scale
	for i in _zones.size():
		var zone := _zones[i]
		var zone_size := zone.size
		# A középre horgonyzott zóna a biztonságos terület közepére kerül.
		var shift := Vector2(
			lerpf(inset_start.x, -inset_end.x, zone.anchor_left),
			inset_start.y if zone.anchor_top == 0.0 else -inset_end.y
		)
		var start := _zone_base_positions[i] + shift
		zone.offset_left = start.x
		zone.offset_top = start.y
		zone.offset_right = start.x + zone_size.x
		zone.offset_bottom = start.y + zone_size.y
		zone.scale = Vector2.ONE * zone_scale


## Amit most tehet (fordítási kulcs), és hogy a képernyőn hol: az at pont fölött lebeg a gomb. Üresen eltűnik.
func offer(words: String, at := Vector2.ZERO) -> void:
	if _bubble.visible:
		_prompt.offer(words, _bubble.corner(), false)
	else:
		_prompt.offer(words, at)


## A lebegő gombon a cselekvés gombjának jele: kontrollernél a gombé, billentyűzetnél a billentyűé, érintésnél semmi.
func show_sign(pad_code := ControlBindings.NONE, brand := ControlBindings.Brand.XBOX) -> void:
	_prompt.show_sign(pad_code, brand)


## A képernyő vezérlői: érintésre látszanak, billentyűzetnél és kontrollernél eltűnnek.
func show_touch(on: bool) -> void:
	for control: Control in [%MoveStick, %AttackStick, %JumpButton]:
		control.visible = on
	%SettingsButton.visible = on and _needs_settings_button()
	# Joystick nélkül a sarokba kerül, ahol nincs útban.
	%WeaponButton.position = _weapon_place if on else (%WeaponButton.get_parent() as Control).size - %WeaponButton.size


## Átvezető alatt minden gomb és csík eltűnik.
func show_all(on: bool) -> void:
	visible = on
	if not on:
		_release_held_buttons()


## Bent nincs harc: eltűnnek a támadás, az ugrás és a fegyver gombjai, a joystick pedig minden irányba mutat.
func set_peaceful(on: bool) -> void:
	if on == _peaceful:
		return
	_peaceful = on
	$BottomRight.visible = not on
	%MoveStick.all_ways = on


## A pálya főnöke (üres: nincs): az életcsíkja, és ha fogja Lambyt, a nyomkodás jele.
func set_foe(foe: Dictionary) -> void:
	_foe.tell(foe)


## Szövegbuborék a képernyő egy pontja fölött; üres szöveggel eltűnik.
func say(words: String, at := Vector2.ZERO) -> void:
	_bubble.say(words, at)


func bind_heal_bag(heal_bag: HealBag) -> void:
	if _heal_bag != null:
		if _heal_bag.charges_changed.is_connected(_on_charges_changed):
			_heal_bag.charges_changed.disconnect(_on_charges_changed)
		if _heal_bag.heal_applied.is_connected(_on_heal_applied):
			_heal_bag.heal_applied.disconnect(_on_heal_applied)
		if _heal_bag.heal_denied.is_connected(_on_heal_denied):
			_heal_bag.heal_denied.disconnect(_on_heal_denied)

	_heal_bag = heal_bag
	_heal_bag.charges_changed.connect(_on_charges_changed)
	_heal_bag.heal_applied.connect(_on_heal_applied)
	_heal_bag.heal_denied.connect(_on_heal_denied)
	_on_charges_changed(_heal_bag.charges, HealBag.MAX_CHARGES)


func bind_shield_controller(controller: ShieldTimerController) -> void:
	if _shield_controller != null:
		if _shield_controller.shield_started.is_connected(_on_shield_started):
			_shield_controller.shield_started.disconnect(_on_shield_started)
		if _shield_controller.shield_tick.is_connected(_on_shield_tick):
			_shield_controller.shield_tick.disconnect(_on_shield_tick)
		if _shield_controller.shield_ended.is_connected(_on_shield_ended):
			_shield_controller.shield_ended.disconnect(_on_shield_ended)

	_shield_controller = controller
	_shield_controller.shield_started.connect(_on_shield_started)
	_shield_controller.shield_tick.connect(_on_shield_tick)
	_shield_controller.shield_ended.connect(_on_shield_ended)
	if _shield_controller.is_running:
		_on_shield_started(_shield_controller.remaining_seconds)
	else:
		_on_shield_ended()


func set_health(current: float, maximum: float) -> void:
	_set_bar_value(_health_bar, current, maximum)


func set_shield(current: float, maximum: float) -> void:
	_shield_share = current / maximum if maximum > 0.0 else 0.0
	_life_look.glass.show_share(_shield_share)


## Lamby mozgása meglötyögteti a vért a flaskában.
func carry_flask(velocity: Vector2, delta: float) -> void:
	_flask.carry(velocity, delta)


# A hátizsák gombja az életcsík alatt, és az ablaka.
func _add_bag() -> void:
	_bag_button.name = "BagButton"
	_bag_button.position = Vector2(-6, 50)
	_bag_button.size = Vector2(84, 84)
	_bag_button.focus_mode = Control.FOCUS_NONE
	_bag_button.tooltip_text = "Hátizsák"
	for style: String in ["normal", "hover", "pressed", "disabled", "focus"]:
		_bag_button.add_theme_stylebox_override(style, StyleBoxEmpty.new())
	var picture := TextureRect.new()
	picture.texture = preload("res://assets/ui/hatizsak.png")
	picture.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	picture.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	picture.mouse_filter = Control.MOUSE_FILTER_IGNORE
	picture.size = _bag_button.size
	picture.pivot_offset = picture.size * 0.5
	_bag_button.add_child(picture)
	_bag_button.button_down.connect(func() -> void: picture.scale = Vector2.ONE * 0.9)
	_bag_button.button_up.connect(func() -> void: picture.scale = Vector2.ONE)
	_bag_button.pressed.connect(toggle_bag)
	$TopLeft.add_child(_bag_button)
	add_child(bag)


## Kinyitja vagy becsukja a hátizsákot.
func toggle_bag() -> void:
	if bag.visible:
		bag.close()
	else:
		bag.fill(_things)
		bag.open()


## Mit gyűjtött eddig: {mi: hány darab}.
func set_things(things: Dictionary) -> void:
	_things = things


## Ennyi idő múlva tölt meg egy töltet (drop) vagy a pajzs; negatív: nincs mit várni.
func set_countdown(seconds: float, drop: bool, fights: bool) -> void:
	_countdown.show_time(seconds, drop, seconds >= 0.0 and fights != _fought)
	_fought = fights
	var place := _life_look.get_global_rect()
	var beside := 66.0 * _shield_mark.small + 34.0 if _shield_mark.visible else 10.0
	_countdown.global_position = Vector2(place.end.x + beside, place.get_center().y - 54.0 * _countdown.small)


## Tele flaskánál a pajzs tölt: addig a pajzscsík végénél kis pajzs látszik.
func set_shield_filling(filling: bool) -> void:
	_shield_mark.show_shield(filling, _shield_share)
	_shield_mark.visible = filling
	if filling:
		var place := _life_look.get_global_rect()
		_shield_mark.global_position = Vector2(place.end.x + 6.0, place.get_center().y) - Vector2(0, 60.0 * _shield_mark.small)


func _set_bar_value(bar: ProgressBar, current: float, maximum: float) -> void:
	bar.max_value = maxf(0.0, maximum)
	bar.value = clampf(current, 0.0, bar.max_value)


func weapon() -> int:
	return _slot_index


func next_weapon() -> void:
	_slot_index = (_slot_index + 1) % WEAPON_NAMES.size()
	%WeaponButton.text = WEAPON_NAMES[_slot_index]
	slot_selected.emit(_slot_index)


func _on_charges_changed(current_charges: int, maximum_charges: int) -> void:
	if current_charges > _charge_mark.count():
		_flask.flare()
	_flask.show_stage(current_charges)
	_charge_mark.show_count(current_charges)
	_heal_button.tooltip_text = tr("Életputtony: %d/%d töltet") % [
		current_charges, maximum_charges
	]
	_heal_button.disabled = current_charges <= 0
	_heal_button.modulate = Color.WHITE


func _on_heal_applied(_heal_amount: float) -> void:
	_heal_button.modulate = Color.WHITE


func _on_heal_denied(_reason: StringName) -> void:
	_heal_button.modulate = Color(1.0, 0.55, 0.55)


func _on_shield_started(duration_seconds: float) -> void:
	_shield_indicator.max_value = duration_seconds
	_shield_indicator.value = duration_seconds
	_shield_indicator.show()
	_shield_label.show()
	_shield_label.text = "PAJZS"


func _on_shield_tick(remaining_seconds: float) -> void:
	# A running shield can be extended past its original duration.
	_shield_indicator.max_value = maxf(_shield_indicator.max_value, remaining_seconds)
	_shield_indicator.value = remaining_seconds


func _on_shield_ended() -> void:
	_shield_indicator.hide()
	_shield_label.hide()
