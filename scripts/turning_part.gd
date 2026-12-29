class_name TurningPart
extends MeshInstance3D
## Lassan forgó alkatrész, például a szélmalom vitorlája.

# Fordulat szélcsendben és teljes szélben (radián/másodperc).
var speed := Vector2(0.16, 0.95)


func _process(delta: float) -> void:
	var weather := get_tree().get_first_node_in_group("weather") as Weather
	var power := weather.wind / weather.TODO_wind.z if weather != null else 0.3
	rotation.z += lerpf(speed.x, speed.y, power) * delta
