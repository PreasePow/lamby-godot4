extends Node2D
class_name MainGame

# TODO: Placeholders only, NOT balance decisions (see PROJECT_SPEC.md).
# The first two are 1.0 only because HealBag and ShieldTimerController reject zero.
const TODO_HEAL_AMOUNT: float = 1.0
const TODO_SHIELD_DURATION_SECONDS: float = 1.0
# Not used yet: the rules behind these are undecided too.
const TODO_SECOND_SLOT_COST: float = 0.0
const TODO_SECOND_CHANCE_HP_RATIO: float = 0.5 # The "50% HP" idea, not final.

@onready var _heal_bag: HealBag = $HealBag
@onready var _shield_controller: ShieldTimerController = $ShieldTimerController
@onready var _player_hud: PlayerHUD = $PlayerHUD


# _ready runs once per instance, so every signal is connected exactly once.
func _ready() -> void:
	_player_hud.bind_heal_bag(_heal_bag)
	_player_hud.bind_shield_controller(_shield_controller)
	_player_hud.heal_requested.connect(_on_heal_requested)


# TODO: Decide what triggers the shield; nothing calls this yet.
func start_shield() -> void:
	_shield_controller.start_shield(TODO_SHIELD_DURATION_SECONDS)


# TODO: Apply HealBag.heal_applied to the player's health once that exists.
func _on_heal_requested() -> void:
	_heal_bag.use_charge(TODO_HEAL_AMOUNT)
