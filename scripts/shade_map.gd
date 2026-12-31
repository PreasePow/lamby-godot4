class_name ShadeMap
extends SubViewport
## A pálya álló dolgainak árnyéktérképe: egy kép a nap felől nézve, a távolságokkal (shade_caster.gdshader).
## Csak akkor készül újra, ha a nap érezhetően arrébb ment, vagy a kamera kiért a lefedett részből.
## A rajzolók a sunlight.gdshaderinc-kel olvassák.

# Az árnyékvetők rétege; a játék kamerája ezt nem látja.
const LAYER := 1 << 19
# Ekkora részt fed le a kamera körül (méter): fél szélesség, fél magasság, és a mélység eleje és vége.
const WIDE := 25.0
const HIGH := 11.0
const FRONT := 2.6
const BACK := -23.0
# Ennyivel mehet arrébb a kamera, mielőtt újra kell rajzolni.
const SLACK := Vector2(4.0, 3.0)
# Ennyit fordulhat a nap (radián), mielőtt újra kell rajzolni.
const TURN := 0.0025
# A nap felé ennyivel messzebbről is számítanak az árnyékvetők.
const BEFORE := 14.0
# A térkép szélessége az Árnyékok beállítás szerint; a magassága ennek a fele.
const SIZES := [64, 2048, 4096, 8192]

static var _look: ShaderMaterial

var _camera := Camera3D.new()
var _sun := Vector3.ZERO
var _middle := Vector2.INF
var _wait := 0


static func look() -> ShaderMaterial:
	if _look == null:
		_look = ShaderMaterial.new()
		_look.shader = preload("res://shaders/shade_caster.gdshader")
	return _look


func _init() -> void:
	size = Vector2i(4096, 2048)
	render_target_update_mode = UPDATE_DISABLED
	msaa_3d = MSAA_DISABLED
	positional_shadow_atlas_size = 0
	gui_disable_input = true
	physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	# Ahol nincs semmi, ott végtelen messze van az árnyékvető.
	var empty := Environment.new()
	empty.background_mode = Environment.BG_COLOR
	empty.background_color = Color.WHITE
	_camera.environment = empty
	_camera.projection = Camera3D.PROJECTION_ORTHOGONAL
	_camera.cull_mask = LAYER
	add_child(_camera)


func _ready() -> void:
	_camera.make_current()
	RenderingServer.global_shader_parameter_set("shade_map", get_texture().get_rid())


func set_detail(level: int) -> void:
	var wide: int = mini(SIZES[level], 4096 if OS.has_feature("mobile") else 8192)
	size = Vector2i(wide, wide / 2)
	refresh()


## A következő képnél mindenképp újrarajzolja (pályaváltáskor).
func refresh() -> void:
	_middle = Vector2.INF


## Képkockánként: a sun a nap felé mutat, a middle a kép közepe, a room a pálya területe (méter, felfelé).
func follow(sun: Vector3, middle: Vector2, room: Rect2) -> void:
	_wait -= 1
	# A pálya széleinél nem kell túlnyúlni.
	var low := room.position + Vector2(WIDE, HIGH) - Vector2.ONE * 7.0
	var high := room.end - Vector2(WIDE, HIGH) + Vector2.ONE * 7.0
	for axis in 2:
		middle[axis] = (low[axis] + high[axis]) * 0.5 if low[axis] > high[axis] else clampf(middle[axis], low[axis], high[axis])
	var away := (middle - _middle).abs()
	if away.x <= SLACK.x and away.y <= SLACK.y and (sun.angle_to(_sun) < TURN or _wait > 0):
		return
	# Alkonyatkor folyamatosan mozog a nap: ilyenkor minden harmadik képnél frissül.
	_wait = 3
	_sun = sun
	if not (away.x <= SLACK.x and away.y <= SLACK.y):
		_middle = middle
	_aim()
	render_target_update_mode = UPDATE_ONCE


# A térkép hossza a pálya irányában fekszik, hogy minél jobban kitöltse a képet.
func _aim() -> void:
	var right := (Vector3.RIGHT - _sun * _sun.x).normalized()
	var up := _sun.cross(right)
	var from := Vector3.INF
	var to := -Vector3.INF
	for i in 8:
		var corner := Vector3(_middle.x + (WIDE if i & 1 else -WIDE), _middle.y + (HIGH if i & 2 else -HIGH), FRONT if i & 4 else BACK)
		var at := Vector3(corner.dot(right), corner.dot(up), corner.dot(_sun))
		from = from.min(at)
		to = to.max(at)
	to.z += BEFORE
	var span := to - from
	var center := (from + to) * 0.5
	# A kamera a nap felől néz; a széltében összenyomott képet a mátrix adja, nem a képarány.
	_camera.global_transform = Transform3D(Basis(right, up, _sun), right * center.x + up * center.y + _sun * (to.z + 1.0))
	_camera.keep_aspect = Camera3D.KEEP_HEIGHT
	var tall := maxf(span.y, span.x * size.y / size.x)
	_camera.set_orthogonal(tall, 1.0, span.z + 1.0)
	var wide := tall * size.x / size.y
	RenderingServer.global_shader_parameter_set("shade_right", _row(right / wide, 0.5 - center.x / wide))
	RenderingServer.global_shader_parameter_set("shade_up", _row(-up / tall, 0.5 + center.y / tall))
	RenderingServer.global_shader_parameter_set("shade_deep", _row(-_sun / span.z, to.z / span.z))


static func _row(way: Vector3, more: float) -> Vector4:
	return Vector4(way.x, way.y, way.z, more)
