class_name ClockHands
extends Node3D
## Az óratorony mutatói: a játékvilág idejét mutatják.

var _hour := MeshInstance3D.new()
var _minute := MeshInstance3D.new()


## A look a mutatók anyaga.
func build(look: Material) -> void:
	for hand: Array in [[_hour, 33.0, 6.0, 0.0], [_minute, 48.0, 4.0, 2.4]]:
		var ink := SolidMesh.new()
		ink.box(Vector3(0, -6, hand[3]), Vector3(hand[2], hand[1], 2.2), TownHouse.INK, TownHouse.INK)
		var node: MeshInstance3D = hand[0]
		node.mesh = ink.mesh()
		node.material_override = look
		add_child(node)


func _process(_delta: float) -> void:
	var clock := get_tree().get_first_node_in_group("day_clock") as DayClock
	if clock == null:
		return
	_hour.rotation.z = -TAU * clock.hour / 12.0
	_minute.rotation.z = -TAU * fposmod(clock.hour, 1.0)
