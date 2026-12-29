extends CanvasLayer
class_name PlayerHUD

signal move_left_changed(pressed: bool)
signal move_right_changed(pressed: bool)
signal move_down_changed(pressed: bool)
signal jump_requested
signal attack_held_changed(pressed: bool)
signal attack_requested(direction: Vector2)
signal aim_changed(direction: Vector2)
signal slot_selected(slot_index: int)
signal heal_requested
signal read_requested

# Touch ergonomics, not gameplay balance. One dp is 1/160 inch.
# The smallest button is 72 canvas units, so the lower bound keeps it at 48 dp.
const WEAPON_NAMES: Array[String] = ["SZABLYA", "MÁGIA"]

const MIN_DP_PER_UNIT: float = 48.0 / 72.0
# Upper bound: stops the controls from growing with the screen on tablets.
const MAX_DP_PER_UNIT: float = 0.8
# Keeps the zones from colliding on very small or misreported screens.
const MAX_ZONE_SCALE: float = 1.25

@onready var _zones: Array[Control] = [$TopLeft, $TopRight, $BottomLeft, $BottomRight, $TopCenter, $BottomCenter]
@onready var _health_bar: ProgressBar = %HealthBar
@onready var _resource_bar: ProgressBar = %ResourceBar
@onready var _heal_button: Button = %HealButton
@onready var _shield_indicator: ProgressBar = %ShieldIndicator
@onready var _shield_label: Label = %ShieldLabel

var _heal_bag: HealBag
var _shield_controller: ShieldTimerController
var _zone_base_positions: Array[Vector2] = []
var _slot_index := 0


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
	%JumpButton.pressed.connect(func() -> void: jump_requested.emit())
	%AttackStick.held_changed.connect(attack_held_changed.emit)
	%AttackStick.released.connect(func(direction: Vector2) -> void: attack_requested.emit(direction))
	%AttackStick.aim_changed.connect(func(direction: Vector2) -> void: aim_changed.emit(direction))
	%WeaponButton.pressed.connect(next_weapon)
	_heal_button.pressed.connect(func() -> void: heal_requested.emit())
	%ReadButton.pressed.connect(func() -> void: read_requested.emit())
	%ReadButton.hide()
	_shield_indicator.hide()
	_shield_label.hide()
	%SettingsButton.pressed.connect(%SettingsMenu.open)
	# A menü a többi vezérlő fölött legyen.
	move_child(%SettingsMenu, -1)
	if OS.has_feature("pc"):
		add_child(DesktopControls.new())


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


## Olvasható tábla közelében megjelenik a gomb; olvasás közben ugyanaz a gomb visz vissza.
func offer_read(near: bool, reading: bool) -> void:
	%ReadButton.visible = near
	%ReadButton.text = tr("VISSZA" if reading else "OLVASÁS") + (" (E)" if OS.has_feature("pc") else "")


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


func set_resource(current: float, maximum: float) -> void:
	_set_bar_value(_resource_bar, current, maximum)


func _set_bar_value(bar: ProgressBar, current: float, maximum: float) -> void:
	bar.max_value = maxf(0.0, maximum)
	bar.value = clampf(current, 0.0, bar.max_value)


func next_weapon() -> void:
	_slot_index = (_slot_index + 1) % WEAPON_NAMES.size()
	%WeaponButton.text = WEAPON_NAMES[_slot_index]
	slot_selected.emit(_slot_index)


func _on_charges_changed(current_charges: int, maximum_charges: int) -> void:
	_heal_button.text = tr("%dx  GYÓGYÍTÁS") % current_charges
	_heal_button.tooltip_text = tr("Életputtony: %d/%d töltet") % [
		current_charges, maximum_charges
	]
	_heal_button.disabled = current_charges <= 0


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
