class_name SoftGlow
extends MeshInstance3D
## Lágy ragyogás egy világító dolog (gomba, slime) körül. A környezetét nem világítja meg, csak dereng.

const LOOK := preload("res://shaders/soft_glow.gdshader")
static var _quad := QuadMesh.new()


## tone: a színe, wide: a szélessége a szülője egységében, power: az ereje.
func _init(tone := Color.WHITE, wide := 1.0, power := 1.0, seed_ := 0.0) -> void:
	_quad.size = Vector2.ONE
	mesh = _quad
	scale = Vector3.ONE * wide
	cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var look := ShaderMaterial.new()
	look.shader = LOOK
	look.render_priority = 1
	look.set_shader_parameter("tone", Vector3(tone.r, tone.g, tone.b))
	look.set_shader_parameter("power", power)
	look.set_shader_parameter("seed", seed_)
	material_override = look
