class_name PlayerHealth
extends Node
## Lamby életereje. Csak számol és szól: a kijelző a changed jelből rajzol, a számot a játékos sehol nem látja.

signal changed(current: float, maximum: float)
signal emptied

const MAXIMUM := 500.0
# Helyőrző, nem eldöntött érték: minden találat ennyit vesz el, akárki üti.
const TODO_HIT := 50.0

var current := MAXIMUM:
	set(value):
		var before := current
		current = clampf(value, 0.0, MAXIMUM)
		if current == before:
			return
		changed.emit(current, MAXIMUM)
		# TODO: Mi történjen, ha elfogy? Még nincs eldöntve, ezért most csak jelez.
		if current == 0.0:
			emptied.emit()


func hurt(amount := TODO_HIT) -> void:
	current -= maxf(0.0, amount)


## Ami már nem fér bele, azt visszaadja: az megy a pajzsba.
func heal(amount: float) -> float:
	var taken := minf(MAXIMUM - current, maxf(0.0, amount))
	current += taken
	return amount - taken
