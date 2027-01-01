class_name GlowMushroom
extends Node3D
## Egy leszedhető gombacsokor kalapjai; a szárak csonkja a falon marad. Leszedve a kalapok Lambyhez úsznak.

var many := 0
## Ennyi ideig még a helyén lebeg, mielőtt elindul.
var slow := 0.0
var picked := false
var _caps: Array[Node3D] = []
var _age := 0.0
var _hand: PlayerController


## caps: {at: a kalap helye, mesh: a formája (a helye körül)}.
func build(caps: Array[Dictionary], look: Material, line: Material, tone: Color) -> void:
	many = caps.size()
	for one in caps:
		var node := MeshInstance3D.new()
		node.mesh = one.mesh
		node.position = one.at
		node.material_override = look
		node.material_overlay = line
		node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		add_child(node)
		var box := (one.mesh as Mesh).get_aabb()
		var glow := SoftGlow.new(tone, box.size.x * 4.6, 0.85, node.position.x)
		glow.position = box.get_center()
		node.add_child(glow)
		_caps.append(node)


func _ready() -> void:
	set_process(picked)


func pick(player: PlayerController) -> int:
	if picked:
		return 0
	picked = true
	_hand = player
	_age = 0.0
	for cap in _caps:
		cap.set_meta("from", cap.position)
	set_process(true)
	return many


func _process(delta: float) -> void:
	_age += delta
	var goal := Vector3(_hand.global_position.x, -_hand.global_position.y + 6.0, 20.0)
	for i in _caps.size():
		# Előbb lepattan a száráról, aztán ívben a kezébe úszik.
		var t := clampf((_age - slow - i * 0.07) / 0.62, 0.0, 1.0)
		var from: Vector3 = _caps[i].get_meta("from")
		if slow > 0.0:
			# Fölemelkednek és szétnyílnak, mint egy csokor.
			var rise := 1.0 - exp(-_age * 4.0)
			from += Vector3((i - (_caps.size() - 1) * 0.5) * 15.0 * rise, (52.0 + 9.0 * sin(_age * 5.0 + i)) * rise, 14.0 * rise)
		var hop := Vector3(sin(i * 2.1) * 26.0, 24.0, 18.0) * sin(PI * t)
		_caps[i].position = from.lerp(goal, t * t * (3.0 - 2.0 * t)) + hop
		_caps[i].rotation.z = t * 5.0 * (1.0 if i % 2 else -1.0)
		_caps[i].scale = Vector3.ONE * maxf(0.01, (1.0 + 0.25 * sin(PI * minf(1.0, t * 3.0))) * (1.0 - smoothstep(0.8, 1.0, t)))
	if _age > slow + 0.7 + _caps.size() * 0.07:
		visible = false
		set_process(false)
