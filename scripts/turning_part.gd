class_name TurningPart
extends MeshInstance3D
## Lassan forgó alkatrész, például a szélmalom vitorlája.

var speed := 0.35


func _process(delta: float) -> void:
	rotation.z += speed * delta
