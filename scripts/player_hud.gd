extends CanvasLayer
class_name PlayerHUD

signal move_left_changed(pressed: bool)
signal move_right_changed(pressed: bool)
signal jump_requested
signal attack_requested
signal slot_selected(slot_index: int)
signal heal_requested

@onready var _health_bar: ProgressBar = %HealthBar
@onready var _resource_bar: ProgressBar = %ResourceBar
@onready var _heal_button: Button = %HealButton
@onready var _shield_indicator: ProgressBar = %ShieldIndicator
@onready var _shield_label: Label = %ShieldLabel

var _heal_bag: HealBag
var _shield_controller: ShieldTimerController


func _ready() -> void:
	%LeftButton.button_down.connect(_on_left_button_down)
	%LeftButton.button_up.connect(_on_left_button_up)
	%RightButton.button_down.connect(_on_right_button_down)
	%RightButton.button_up.connect(_on_right_button_up)
	%JumpButton.pressed.connect(func() -> void: jump_requested.emit())
	%AttackButton.pressed.connect(func() -> void: attack_requested.emit())
	%SlotOneButton.pressed.connect(func() -> void: slot_selected.emit(0))
	%SlotTwoButton.pressed.connect(func() -> void: slot_selected.emit(1))
	_heal_button.pressed.connect(func() -> void: heal_requested.emit())
	_shield_indicator.hide()
	_shield_label.hide()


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


func _on_left_button_down() -> void:
	move_left_changed.emit(true)


func _on_left_button_up() -> void:
	move_left_changed.emit(false)


func _on_right_button_down() -> void:
	move_right_changed.emit(true)


func _on_right_button_up() -> void:
	move_right_changed.emit(false)


func _on_charges_changed(current_charges: int, maximum_charges: int) -> void:
	_heal_button.text = "%dx  HEAL" % current_charges
	_heal_button.tooltip_text = "Életputtony: %d/%d töltet" % [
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
	_shield_label.text = "SHIELD"


func _on_shield_tick(remaining_seconds: float) -> void:
	_shield_indicator.value = remaining_seconds


func _on_shield_ended() -> void:
	_shield_indicator.hide()
	_shield_label.hide()
