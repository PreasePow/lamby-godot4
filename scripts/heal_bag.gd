extends Node
class_name HealBag

signal charges_changed(current_charges: int, maximum_charges: int)
signal heal_applied(heal_amount: float)
signal heal_denied(reason: StringName)

const MAX_CHARGES: int = 3
# Ennyi idő alatt töltődik vissza egy: nyugalomban, illetve harc közben.
const CALM_TIME := 40.0
const FIGHT_TIME := 80.0

var charges: int = MAX_CHARGES:
	set(value):
		charges = clampi(value, 0, MAX_CHARGES)
		charges_changed.emit(charges, MAX_CHARGES)
var _ready_share := 0.0


func _ready() -> void:
	charges_changed.emit(charges, MAX_CHARGES)


## Telik az idő: visszatölt egyet, ha kész. Ha már tele van, azt adja vissza, ami kárba menne: egy töltet hányad részét.
func refill(delta: float, fighting: bool) -> float:
	var gained := delta / (FIGHT_TIME if fighting else CALM_TIME)
	if charges >= MAX_CHARGES:
		_ready_share = 0.0
		return gained
	_ready_share += gained
	if _ready_share >= 1.0:
		_ready_share = 0.0
		charges += 1
	return 0.0


## Ennyi másodperc múlva lesz kész a következő, ha így marad; tele flaskánál -1. A haladás megmarad, ezért harcba lépve duplájára nő, kilépve feleződik.
func wait(fighting: bool) -> float:
	return -1.0 if charges >= MAX_CHARGES else (1.0 - _ready_share) * (FIGHT_TIME if fighting else CALM_TIME)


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
