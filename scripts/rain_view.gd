class_name RainView
extends Node3D
## Az eső látványa és hangja: dőlt csíkokban hulló cseppek, és becsapódások a földön.
## A LevelStage mozgatja a kamerával; az erejét és a szelet a Weather adja.

const DROPS := preload("res://shaders/rain.gdshader")
const SPLASH := preload("res://shaders/rain_splash.gdshader")
const PATTER := preload("res://assets/audio/sfx/eso_loop.ogg")
const GURGLE := preload("res://assets/audio/sfx/csorgas_loop.ogg")
const DROP_COUNT := 2200
const SPLASH_COUNT := 240
# Ennyi csapódik be egyszerre a talajon; a többi hely az ereszcsatornák kifolyóié.
const ON_GROUND := 180
# Ilyen gyorsan hullik (méter/másodperc). A valódi eső 6–9 m/s; a játék léptékéhez ez illik.
const FALL := 11.5

# A talaj magassága (x, z) helyen, képpontban; a pálya adja. Érvénytelen, ha nincs.
var floor_at := Callable()
# A víz tartománya: from, to (x) és a felszíne (magasság felfelé), képpontban; üres, ha nincs víz.
var pond := {}
# Ahol az ereszcsatornákból kiömlik a víz (képpont, felfelé pozitív magassággal).
var spouts: Array[Vector3] = []

# Betöltéskor eső nélkül is kirajzolódik.
var warming := false

var _drops := MultiMeshInstance3D.new()
var _drops_look := ShaderMaterial.new()
var _splashes := MultiMesh.new()
var _splash_node := MultiMeshInstance3D.new()
var _splash_look := ShaderMaterial.new()
var _travel := Vector3.ZERO
var _now := 0.0
var _next := 0
var _due := 0.0
var _pour_due := 0.0
var _rng := RandomNumberGenerator.new()
var _patter := AudioStreamPlayer.new()
var _gurgle := AudioStreamPlayer.new()


func _ready() -> void:
	var many := MultiMesh.new()
	many.transform_format = MultiMesh.TRANSFORM_3D
	many.mesh = QuadMesh.new()
	many.instance_count = DROP_COUNT
	for i in DROP_COUNT:
		many.set_instance_transform(i, Transform3D.IDENTITY)
	many.custom_aabb = AABB(Vector3.ONE * -1000.0, Vector3.ONE * 2000.0)
	_drops_look.shader = DROPS
	_show(_drops, many, _drops_look)
	# Becsapódás: egy fekvő és egy álló lap.
	var tool := SurfaceTool.new()
	tool.begin(Mesh.PRIMITIVE_TRIANGLES)
	for part: Array in [[0.0, [Vector3(-1, 0, 1), Vector3(1, 0, 1), Vector3(1, 0, -1), Vector3(-1, 0, -1)]], [1.0, [Vector3(-0.8, -0.8, 0), Vector3(0.8, -0.8, 0), Vector3(0.8, 0.8, 0), Vector3(-0.8, 0.8, 0)]]]:
		for k: int in [0, 1, 2, 0, 2, 3]:
			tool.set_uv([Vector2(0, 1), Vector2(1, 1), Vector2(1, 0), Vector2(0, 0)][k])
			tool.set_uv2(Vector2(part[0], 0))
			tool.add_vertex(part[1][k])
	_splashes.transform_format = MultiMesh.TRANSFORM_3D
	_splashes.use_custom_data = true
	_splashes.mesh = tool.commit()
	_splashes.instance_count = SPLASH_COUNT
	for i in SPLASH_COUNT:
		_splashes.set_instance_transform(i, Transform3D.IDENTITY)
		_splashes.set_instance_custom_data(i, Color(-10, 0, 0, 0))
	_splashes.custom_aabb = AABB(Vector3.ONE * -1000.0, Vector3.ONE * 2000.0)
	_splash_look.shader = SPLASH
	_show(_splash_node, _splashes, _splash_look)
	for pair: Array in [[_patter, PATTER], [_gurgle, GURGLE]]:
		var loop := (pair[1] as AudioStreamOggVorbis).duplicate() as AudioStreamOggVorbis
		loop.loop = true
		(pair[0] as AudioStreamPlayer).stream = loop
		(pair[0] as AudioStreamPlayer).volume_db = -60.0
		add_child(pair[0])
	visible = false


func _show(node: MultiMeshInstance3D, many: MultiMesh, look: Material) -> void:
	node.multimesh = many
	node.material_override = look
	node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(node)


## Képkockánként hívja a színpad. A middle a kép közepe (méter), a deep: a kamera a víz alatt van-e (0..1).
func follow(middle: Vector3, weather: Weather, snow: float, deep: float, delta: float) -> void:
	var amount := weather.rain * (1.0 - snow)
	# Eső után az ereszekből még egy darabig csordogál.
	visible = warming or amount > 0.01 or (weather.wet > 0.2 and not spouts.is_empty() and snow < 0.5)
	_drops.visible = warming or amount > 0.01
	_trickle(middle, weather, deep)
	# Hang: a víz alatt tompa és halk.
	var loud := amount * (1.0 - 0.75 * deep)
	if loud > 0.01:
		if not _patter.playing:
			_patter.play(_rng.randf() * _patter.stream.get_length())
		_patter.volume_db = linear_to_db(loud) - 13.0
	elif _patter.playing:
		_patter.stop()
	if not visible:
		_travel = Vector3.ZERO
		return
	var push := weather.wind_at(middle.x / LevelStage.UNIT)
	var speed := Vector3(push.x * 1.25, -FALL, 0.0)
	_travel += speed * delta
	_drops_look.set_shader_parameter("middle", middle)
	_drops_look.set_shader_parameter("travel", _travel)
	_drops_look.set_shader_parameter("speed", speed)
	_drops_look.set_shader_parameter("amount", amount)
	_drops_look.set_shader_parameter("pond", Vector3(pond.from, pond.to, pond.level) * LevelStage.UNIT if not pond.is_empty() else Vector3.ZERO)
	_now += delta
	_splash_look.set_shader_parameter("now", _now)
	if not floor_at.is_valid():
		return
	_pour(middle, weather, delta)
	_due += delta * amount * ON_GROUND / 0.34
	while _due >= 1.0:
		_due -= 1.0
		var x := middle.x / LevelStage.UNIT + _rng.randf_range(-740, 740)
		# A közelebbi sávokban több látszik.
		var z := 96.0 - 420.0 * pow(_rng.randf(), 1.3)
		var y: float
		if not pond.is_empty() and x > pond.from and x < pond.to:
			y = pond.level
			z = -330.0 * _rng.randf()
		else:
			y = floor_at.call(x, z)
		_splash(Vector3(x, y + 2.0, z), _rng.randf_range(5.0, 9.0))


## Bent csak tompán hallatszik, ahogy veri a tetőt.
func muffle(amount: float) -> void:
	_gurgle.stop()
	if amount <= 0.01:
		_patter.stop()
		return
	if not _patter.playing:
		_patter.play(_rng.randf() * _patter.stream.get_length())
	_patter.volume_db = linear_to_db(amount) - 27.0


func _splash(at: Vector3, size: float) -> void:
	_splashes.set_instance_transform(_next, Transform3D(Basis.IDENTITY, at * LevelStage.UNIT))
	_splashes.set_instance_custom_data(_next, Color(_now, size * LevelStage.UNIT, _rng.randf(), 0))
	_next = (_next + 1) % SPLASH_COUNT


# Milyen erősen folyik a víz a csövekből; ugyanígy számol a runoff.gdshader is.
static func _run(weather: Weather) -> float:
	return smoothstep(0.12, 0.8, weather.wet) * lerpf(0.35, 1.0, weather.rain)


# A kifolyók alatt folyamatosan fröcsög.
func _pour(middle: Vector3, weather: Weather, delta: float) -> void:
	_pour_due += delta
	if _pour_due < 0.11 or spouts.is_empty():
		return
	_pour_due = 0.0
	var run := _run(weather)
	for spout in spouts:
		if absf(spout.x - middle.x / LevelStage.UNIT) < 760.0 - spout.z * 0.5 and _rng.randf() < run:
			_splash(spout + Vector3(_rng.randf_range(-3, 3), 0.5, _rng.randf_range(-2, 6)), _rng.randf_range(6.0, 10.0) * lerpf(0.6, 1.0, run))


# A legközelebbi cső csobogása: minél közelebb van, annál hangosabb.
func _trickle(middle: Vector3, weather: Weather, deep: float) -> void:
	var loud := 0.0
	for spout in spouts:
		var away := Vector2(spout.x - middle.x / LevelStage.UNIT, spout.z * 1.4).length()
		loud = maxf(loud, 1.0 - smoothstep(90.0, 620.0, away))
	loud *= _run(weather) * (1.0 - 0.8 * deep)
	if loud > 0.02:
		if not _gurgle.playing:
			_gurgle.play(_rng.randf() * _gurgle.stream.get_length())
		_gurgle.volume_db = linear_to_db(loud) - 15.0
	elif _gurgle.playing:
		_gurgle.stop()
