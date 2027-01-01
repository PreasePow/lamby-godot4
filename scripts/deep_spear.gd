class_name DeepSpear
extends Node2D
## A mélységi békák lándzsája a vízben. A víz a sebesség négyzetével fékezi: a hossztengelye mentén alig, keresztben
## nagyon. Ettől a hegye a haladás irányába fordul, gyorsan veszít a lendületéből, aztán orral lefelé süllyed.
## A sziklába fúródva ott marad, és a gazdája visszajön érte.

const LONG := 108.0
# Fékezés: 1 / képpont (hosszában és keresztben).
const DRAG_ALONG := 0.00105
const DRAG_ACROSS := 0.021
# A víz felhajtóereje után megmaradó súlya (képpont/s²).
const WEIGHT := 78.0
# Milyen erősen fordítja az áramlás a haladás irányába, és mennyire húzza le a kő hegye.
const VANE := 0.030
const NOSE := 0.95
const SPIN_DRAG := 3.4
# Ennél lassabban már nem sebez.
const HARMLESS := 170.0

static var _shaft: ArrayMesh

var room: CaveRoom
var model := MeshInstance3D.new()
var speed := Vector2.ZERO
var resting := false
var _spin := 0.0
var _look: ShaderMaterial
var _hit := false
var _trail: Array[Dictionary] = []
var _wait := 0.0


static func shaft() -> ArrayMesh:
	if _shaft != null:
		return _shaft
	var ink := SolidMesh.new()
	ink.smooth = true
	var wood := Color(0.5, 0.4, 0.3)
	ink.tube(PackedVector3Array([Vector3(-LONG * 0.52, 0, 0), Vector3(-20, 0.8, 0), Vector3(LONG * 0.36, 0, 0)]), PackedFloat32Array([1.7, 2.4, 2.1]), wood.darkened(0.2), wood, 6)
	# Kötés, aztán a pattintott hegy két szakállal.
	for i in 4:
		ink.tube(PackedVector3Array([Vector3(33 + i * 2.2, 0, 0), Vector3(34.6 + i * 2.2, 0, 0)]), PackedFloat32Array([3.2, 3.2]), Color(0.72, 0.66, 0.5), Color(0.6, 0.54, 0.4), 5)
	ink.done()
	ink.smooth = false
	var stone := Color(0.8, 0.86, 0.88)
	for side: float in [-1.0, 1.0]:
		for z: float in [-1.0, 1.0]:
			var a := Vector3(LONG * 0.36, 0, z * 2.4)
			var b := Vector3(LONG * 0.4, side * 6.5, 0)
			var tip := Vector3(LONG * 0.6, 0, 0)
			var beard := Vector3(LONG * 0.29, side * 10.0, 0)
			ink.face(a, b, tip, tip, Vector3(0, side * 0.4, z), stone.darkened(0.15), stone)
			ink.face(a, beard, b, b, Vector3(0, side * 0.4, z), stone.darkened(0.35), stone.darkened(0.1))
	# Uszonydarabok a végén.
	for turn in 3:
		var out := Vector3(0, cos(TAU * turn / 3.0), sin(TAU * turn / 3.0))
		for side: float in [-1.0, 1.0]:
			ink.face(Vector3(-LONG * 0.36, 0, 0), Vector3(-LONG * 0.5, 0, 0), Vector3(-LONG * 0.56, 0, 0) + out * 9.0, Vector3(-LONG * 0.44, 0, 0) + out * 7.0, Vector3(0, -out.z, out.y) * side, Color(0.62, 0.3, 0.34), Color(0.78, 0.45, 0.42))
	_shaft = ink.mesh()
	return _shaft


## Elhajítja. A way az iránya, a pace a kezdősebessége.
func launch(from: Vector2, way: Vector2, pace: float) -> void:
	position = from
	rotation = way.angle()
	speed = way * pace
	model.mesh = shaft()
	_look = DeepFrog.skin()
	model.material_override = _look
	model.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	room.stage_of(self).add_child(model)
	_show()


func tip() -> Vector2:
	return position + Vector2.from_angle(rotation) * LONG * 0.58


func _physics_process(delta: float) -> void:
	_wait -= delta
	for one in _trail:
		one.age += delta
		one.at.y -= 38.0 * delta
	_trail = _trail.filter(func(one: Dictionary) -> bool: return one.age < 0.9)
	queue_redraw()
	if resting:
		return
	var before := tip()
	var along := Vector2.from_angle(rotation)
	var across := along.orthogonal()
	var u := speed.dot(along)
	var v := speed.dot(across)
	# Négyzetes közegellenállás, a két irányban külön; így a lépés hosszától nem lesz instabil.
	u /= 1.0 + DRAG_ALONG * absf(u) * delta
	v /= 1.0 + DRAG_ACROSS * maxf(absf(v), 30.0) * delta
	# Az áramlás a farkánál fogva a haladás irányába fordítja; ahogy lassul, a nehéz hegye lebillen.
	var off := along.angle_to(speed) if speed.length() > 1.0 else 0.0
	_spin += (sin(off) * speed.length() * VANE + cos(rotation) * NOSE) * delta
	_spin /= 1.0 + SPIN_DRAG * delta
	speed = along * u + across * v + Vector2(0, WEIGHT * delta)
	rotation += _spin * delta
	position += speed * delta
	if speed.length() > 260.0 and _wait < 0.0:
		_wait = 0.03
		_trail.append({"at": position - along * randf_range(20, 50) + Vector2(randf_range(-3, 3), randf_range(-3, 3)), "age": 0.0, "size": randf_range(1.2, 3.4)})
	var now := tip()
	if not _hit and speed.length() > HARMLESS:
		var player: PlayerController = room.player()
		if player != null:
			var here := player.global_position
			var near := Geometry2D.get_closest_points_between_segments(before, now, here - Vector2(0, 16), here + Vector2(0, 18))
			if near[0].distance_to(near[1]) < 17.0:
				_hit = true
				if player.strike(speed.normalized() * 300.0):
					# A lendülete odalett, onnan már csak süllyed.
					speed *= 0.12
	if room.shape.at(now) < -5.0:
		resting = true
		speed = Vector2.ZERO
	_show()


func _show() -> void:
	model.transform = Transform3D(Basis(Vector3.BACK, -rotation), Vector3(position.x, -position.y, 4.0))
	var light := room.light_at(model.position)
	_look.set_shader_parameter("light", Vector3(light.r, light.g, light.b))


func _draw() -> void:
	for one in _trail:
		var at := (one.at as Vector2) - position
		draw_circle(at.rotated(-rotation), one.size, Color(0.75, 0.92, 0.95, 0.5 * (1.0 - one.age / 0.9)), false, 1.0, true)


func _exit_tree() -> void:
	if is_queued_for_deletion():
		model.queue_free()
