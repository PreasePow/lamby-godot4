class_name ClawJet
extends Node2D
## A páncélos rákszörny csattintása: az ollója olyan gyorsan csukódik, hogy habos vízlökést lő ki. Végigszalad egy egyenes mentén, és akit eltalál, elsodorja.

const LOOK := preload("res://shaders/claw_jet.gdshader")
const TODO_REACH := 1250.0
const TODO_TIME := 0.62
const WIDE := 330.0

var room: ArenaRoom
var _way := Vector2.RIGHT
var _t := 0.0
var _hit := false
var _sheet := MeshInstance3D.new()
var _look := ShaderMaterial.new()


func fire(where: ArenaRoom, from: Vector2, way: Vector2) -> void:
	room = where
	position = from
	_way = way.normalized()
	var quad := QuadMesh.new()
	quad.size = Vector2(1, 1)
	_sheet.mesh = quad
	_look.shader = LOOK
	_look.render_priority = 3
	_look.set_shader_parameter("noise_map", preload("res://assets/world/zaj.png"))
	_look.set_shader_parameter("seed", randf() * 9.0)
	_look.set_shader_parameter("ratio", TODO_REACH / WIDE)
	_sheet.material_override = _look
	_sheet.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_sheet.physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	room.stage_of(self).add_child(_sheet)
	var x := Vector3(_way.x, -_way.y, 0)
	_sheet.transform = Transform3D(Basis(x * TODO_REACH, Vector3.BACK.cross(x) * WIDE, Vector3.BACK), Vector3(from.x, -from.y, 20) + x * TODO_REACH * 0.5)
	_show()


func head() -> float:
	return 1.0 - pow(1.0 - minf(1.0, _t / TODO_TIME), 1.7)


func tail() -> float:
	return smoothstep(0.10, TODO_TIME * 1.35, _t) * 0.96


func _show() -> void:
	_look.set_shader_parameter("head", head())
	_look.set_shader_parameter("tail", tail())
	_look.set_shader_parameter("fade", 1.0 - smoothstep(TODO_TIME * 0.9, TODO_TIME * 1.5, _t))


func _physics_process(delta: float) -> void:
	_t += delta
	_show()
	var player := room.player()
	if player != null and not _hit and _t < TODO_TIME * 1.1:
		var to := player.global_position - position
		var along := to.dot(_way) / TODO_REACH
		var half := WIDE * 0.5 * lerpf(0.16, 0.74, sqrt(clampf(along, 0.0, 1.0))) + 18.0
		if along > tail() - 0.03 and along < head() and absf(to.cross(_way)) < half:
			_hit = player.strike(_way * 760.0 + Vector2(0, -60))
	if _t < TODO_TIME and room.is_inside_tree():
		for i in 2:
			get_tree().call_group("water_fx", "trail", position + _way * TODO_REACH * randf_range(tail(), head()) + _way.orthogonal() * randf_range(-60, 60), _way * 160.0)
	if _t > TODO_TIME * 1.5:
		_sheet.queue_free()
		queue_free()
