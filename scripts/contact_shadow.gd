class_name ContactShadow
extends MeshInstance3D
## Egy mozgó figura árnyéka a földön. A figura alá kell tenni, a talpa helyére; a nap irányát magától követi.


## A tall a figura magassága, a wide a szélessége (képpont).
static func under(tall: float, wide: float) -> ContactShadow:
	var node := ContactShadow.new()
	var plane := QuadMesh.new()
	plane.size = Vector2(2, 2)
	node.mesh = plane
	var look := ShaderMaterial.new()
	look.shader = preload("res://shaders/contact_shadow.gdshader")
	look.set_shader_parameter("body", Vector2(tall, wide * 0.5) * LevelStage.UNIT)
	node.material_override = look
	node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	# Az árnyaló teszi a helyére, a saját mérete nem számít.
	node.custom_aabb = AABB(Vector3.ONE * -120.0, Vector3.ONE * 240.0)
	return node
