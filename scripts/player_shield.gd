class_name PlayerShield
extends Node
## Lamby pajzsa: az életcsík folytatása, annyi, mint három osztás az életen. Tele puttonynál magától töltődik (HealBag),
## és az is ide megy, ami egy gyógyításból az élete fölött marad.
## Csak számol és szól; a tükröt a ShieldGlass rajzolja.

signal changed(current: float, maximum: float)

const MAXIMUM := 150.0

var current := 0.0:
	set(value):
		var before := current
		current = clampf(value, 0.0, MAXIMUM)
		if current != before:
			changed.emit(current, MAXIMUM)


func charge(amount: float) -> void:
	current += maxf(0.0, amount)


## Amennyit bír, fölfogja; ami marad, azt visszaadja.
func absorb(amount: float) -> float:
	var held := minf(current, maxf(0.0, amount))
	current -= held
	return amount - held
