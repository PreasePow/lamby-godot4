extends Node
class_name HealBag

signal charges_changed(current_charges: int, maximum_charges: int)
signal heal_applied(heal_amount: float)
signal heal_denied(reason: StringName)

const MAX_CHARGES: int = 3

var charges: int = MAX_CHARGES:
	set(value):
		charges = clampi(value, 0, MAX_CHARGES)
		charges_changed.emit(charges, MAX_CHARGES)


func _ready() -> void:
	charges_changed.emit(charges, MAX_CHARGES)


func use_charge(heal_amount: float) -> bool:
	if not is_finite(heal_amount) or heal_amount <= 0.0:
		heal_denied.emit(&"invalid_amount")
		return false
	if charges <= 0:
		heal_denied.emit(&"empty")
		return false

	charges -= 1
	heal_applied.emit(heal_amount)
	return true
