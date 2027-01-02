class_name LevelStage
extends Node3D
## A pálya térbeli színpada: kamera, fény, ég, és Lamby képe a térben.
## A játék továbbra is síkban zajlik. A z = 0 sík minden pontja pontosan oda esik a képernyőn,
## ahová a 2D-s kamera teszi, ezért az ütközések és a látvány együtt mozognak.

# Egy képpont ennyi a térben.
const UNIT := 0.01
const FIGURE := preload("res://shaders/figure.gdshader")
const SKY := preload("res://shaders/sky.gdshader")
const FLECKS := preload("res://shaders/flecks.gdshader")
const CLOUDS := preload("res://assets/world/felhok.png")
const FAR := 160.0
const FLECK_COUNT := 90
# Eddig vetnek árnyékot a dolgok a kamerától (méter).
const SHADE_REACH := 34.0

# A kamera távolsága a játék síkjától: minél nagyobb, annál laposabb a kép.
@export var distance := 12.0
# Ennyivel néz fölülről, ettől látszik a talaj teteje.
@export var raise := 1.7

var rig: PlayerRig3D
var clock: DayClock
var weather: Weather
var rain := RainView.new()

var _camera := Camera3D.new()
## Az éles nagyítás; kikapcsolva a gyökérnézet rajzol.
var sharp := SharpView.new()
var _sharpen := false
var _shade := ShadeMap.new()
# A nap a boltban világít és vet árnyékot; kint a felületek maguk számolják (sunlight.gdshaderinc).
var _sun := DirectionalLight3D.new()
var _environment := Environment.new()
var _sky := MeshInstance3D.new()
var _sky_look := ShaderMaterial.new()
var _flecks := MultiMeshInstance3D.new()
var _flecks_look := ShaderMaterial.new()
# A pálya nappali hangulata; a clock ebből számolja a mostanit.
var _mood := {}
# E fölött a magasság fölött (méter) havazik; ha nincs ilyen, sosem.
var _snow_line := INF
var _figure := MeshInstance3D.new()
# Milyen közel van a nézőhöz: úszás közben a rönkök előtt halad el.
var _depth := 0.14
# Bent ezen áll Lamby modellje; kint a képe (_figure) látszik.
var _stand := Node3D.new()
# Ha bent van egy szobában, azt ferdén fölülről mutatja; különben null.
var inside: ShopRoom:
	set(value):
		inside = value
		var out := inside == null
		for node: Node3D in [_sky, _flecks, rain, _figure]:
			node.visible = out
		_camera.basis = Basis.IDENTITY
		_sun.visible = not out
		_environment.background_color = Color.BLACK if out else Color(0.085, 0.07, 0.1)
		rig.stand_in(null if out else _stand)
## HDR: a gain annyiszorosa lehet a fehérnek a legfényesebb pont (1 = nincs HDR).
func set_hdr(gain: float) -> void:
	RenderingServer.global_shader_parameter_set("hdr", gain)
	_environment.glow_enabled = gain > 1.0


# Van-e tó az épp látható pályán.
# A pálya területe (méter, felfelé), az árnyéktérképhez.
var area := Rect2(-1000, -1000, 2000, 2000):
	set(value):
		area = value
		_shade.refresh()
var has_lake := false:
	set(value):
		has_lake = value
		_smooth_edges()
var _quality := 1
var _lines := 0.0
var _shadows := 2
var _casting := true
# Ennyi idő múlva számolja újra a napszak fényeit.
var _light_wait := 0.0
var _smoothing := 2
# Kér-e tükröződő vizet a játékos (Beállítás, Raytracing).
var traced := false
# Betöltéskor az is kirajzolódik, ami most nem látszana (eső, éjjeli fények), hogy játék közben már kész legyen.
var warming := false:
	set(value):
		warming = value
		rain.warming = value
# Mennyire halványul el Lamby (0..1), hogy tábla olvasásakor ne takarja el a feliratot.
var fade := 0.0
# Mennyire látszik Lambyn, hogy megütötték.
var sore := 0.0


func _ready() -> void:
	add_to_group("graphics")
	add_to_group("raytracing")
	# Az ablak átméretezése után is ugyanannyi soros legyen a kép.
	get_window().size_changed.connect(_fit_lines)
	# Mindent a képkockánként kiszámolt helyére tesz, nem kell külön simítás.
	physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	process_priority = 100
	_camera.keep_aspect = Camera3D.KEEP_HEIGHT
	add_child(_camera)
	_camera.cull_mask &= ~ShadeMap.LAYER
	_camera.make_current()
	add_child(sharp)
	sharp.build(_camera, self)
	add_child(_shade)

	_sun.shadow_enabled = true
	_sun.directional_shadow_mode = DirectionalLight3D.SHADOW_PARALLEL_2_SPLITS
	_sun.directional_shadow_max_distance = SHADE_REACH
	_sun.directional_shadow_split_1 = 0.45
	_sun.shadow_bias = 0.1
	_sun.shadow_normal_bias = 2.6
	_sun.visible = false
	add_child(_sun)

	_environment.background_mode = Environment.BG_COLOR
	_environment.background_color = Color.BLACK
	_environment.ambient_light_source = Environment.AMBIENT_SOURCE_DISABLED
	# HDR-ben ami a fehérnél fényesebb, az szétsugárzik a képen.
	_environment.glow_hdr_threshold = 1.0
	_environment.glow_hdr_scale = 2.0
	_environment.glow_intensity = 0.9
	_environment.glow_strength = 1.0
	_environment.glow_bloom = 0.0
	_environment.glow_blend_mode = Environment.GLOW_BLEND_MODE_ADDITIVE
	var world := WorldEnvironment.new()
	world.environment = _environment
	add_child(world)

	_sky_look.shader = SKY
	_sky_look.set_shader_parameter("noise_map", LevelRoom.NOISE)
	_sky_look.set_shader_parameter("clouds", CLOUDS)
	var plane := QuadMesh.new()
	_sky.mesh = plane
	_sky.material_override = _sky_look
	_sky.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(_sky)

	var many := MultiMesh.new()
	many.transform_format = MultiMesh.TRANSFORM_3D
	many.mesh = QuadMesh.new()
	many.instance_count = FLECK_COUNT
	for i in many.instance_count:
		many.set_instance_transform(i, Transform3D.IDENTITY)
	# A shader teszi őket a helyükre, ezért sosem szabad kihagyni a rajzolásukat.
	many.custom_aabb = AABB(Vector3.ONE * -1000.0, Vector3.ONE * 2000.0)
	_flecks_look.shader = FLECKS
	_flecks.multimesh = many
	_flecks.material_override = _flecks_look
	_flecks.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(_flecks)
	add_child(rain)
	_stand.scale = Vector3.ONE * UNIT
	add_child(_stand)

	_figure.mesh = QuadMesh.new()
	var look := ShaderMaterial.new()
	look.shader = FIGURE
	_figure.material_override = look
	_figure.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(_figure)


## Átveszi Lamby képét: innentől a térben látszik, nem a síkban.
func show_rig(which: PlayerRig3D) -> void:
	rig = which
	rig.leave_canvas()
	(_figure.material_override as ShaderMaterial).set_shader_parameter("picture", rig.picture())
	RenderingServer.global_shader_parameter_set("figure_map", rig.picture().get_rid())
	LevelRoom.glass_look().set_shader_parameter("picture", rig.picture())


## A pálya nappali hangulata: fény, árnyék, pára, ég.
func set_mood(mood: Dictionary) -> void:
	_mood = mood
	_snow_line = mood.get("snow_line", INF)
	_light_up()


# A napszaknak megfelelő fények.
func _light_up() -> void:
	# Bent nem süt be a nap és nincs pára; a szoba maga világít.
	var mood := _mood if inside != null or _mood.get("closed", false) else clock.mood_now(_mood, weather.rain if weather != null else 0.0)
	_sun.rotation_degrees = mood.sun_angle
	RenderingServer.global_shader_parameter_set("shade_tone", mood.shade)
	RenderingServer.global_shader_parameter_set("sun_tone", mood.sun)
	RenderingServer.global_shader_parameter_set("mist_tone", mood.mist)
	RenderingServer.global_shader_parameter_set("mist_range", mood.mist_range)
	for key: String in ["high", "middle", "low", "glow", "cloud", "light"]:
		_sky_look.set_shader_parameter(key, mood[key])
	_sky_look.set_shader_parameter("night", mood.night)
	_sky_look.set_shader_parameter("overcast", mood.overcast)
	for key: String in ["high", "middle", "low", "glow", "cloud"]:
		var tone: Color = mood[key]
		LevelRoom.glass_look().set_shader_parameter(key, Vector4(tone.r, tone.g, tone.b, tone.a))
	var tint: Color = mood.day_tint
	RenderingServer.global_shader_parameter_set("day_tint", Vector4(tint.r, tint.g, tint.b, mood.night))
	RenderingServer.global_shader_parameter_set("day_hour", clock.running_hour())
	get_tree().set_group("night_only", "visible", mood.night > 0.0 or warming)
	get_tree().set_group("rain_only", "visible", weather != null and weather.wet > 0.12 or warming)
	for text: Label3D in get_tree().get_nodes_in_group("signs"):
		text.modulate = (text.get_meta("tone", TownHouse.SIGN) as Color) * tint


## A pálya egy térbeli pontja (képpont) hová néző kamerával kerül pontosan a kép közepére.
func aim_at(point: Vector3) -> Vector2:
	var closer := distance / (distance - point.z * UNIT)
	return Vector2(point.x, -point.y - (raise / closer - raise) / UNIT)


## 0 = 720p, 1 = 1080p, 2 = 1440p, 3 = 2160p: ennyi soros felbontással készül a térbeli kép, akkor is,
## ha a kijelző ennél kisebb (olyankor simábbak az élek) vagy nagyobb.
func set_quality(level: int) -> void:
	_quality = level
	_lines = 0.0
	_fit_lines()


## A MachineCare által épp választott felbontás sorokban; 0: a beállított.
func set_lines(lines: float) -> void:
	_lines = lines
	_fit_lines()


func _fit_lines() -> void:
	var height := maxf(1.0, float(get_window().size.y))
	var scale_ := clampf((_lines if _lines > 0.0 else PlayerRig3D.TIERS[_quality]) / height, 0.25, 2.0)
	# Csak akkor nagyít élesen, ha van mit nagyítani.
	var wanted := _sharpen and scale_ < 0.97
	sharp.set_up(wanted, Vector2i((Vector2(get_window().size) * scale_).round().max(Vector2(64, 36))))
	if wanted:
		scale_ = 1.0
	if not is_equal_approx(get_viewport().scaling_3d_scale, scale_):
		get_viewport().scaling_3d_scale = scale_
	_smooth_edges()


## Éles nagyítás, ha a kép kisebb a kijelzőnél (Beállítás, Grafika).
func set_sharpen(on: bool) -> void:
	_sharpen = on
	_fit_lines()


## Árnyékok: 0 = nincs, 1–3 = egyre élesebb. A smoothing az élsimítás (0, 2, 4 vagy 8 minta); telefonon magától dől el.
func set_details(shadows: int, smoothing: int) -> void:
	_shadows = shadows
	_smoothing = smoothing
	shade(true)
	_shade.set_detail(shadows)
	_smooth_edges()


## A nap árnyékainak ki- és bekapcsolása (a CostProbe méréséhez is).
func shade(on: bool) -> void:
	_casting = on and _shadows > 0


func has_shade() -> bool:
	return _shadows > 0


func set_raytracing(on: bool) -> void:
	traced = on
	_smooth_edges()


# Az élek simítása. Ha a kép jóval nagyobb a kijelzőnél, a kicsinyítés már önmagában simít.
# A telefonok videókártyáján a tükröződő víz miatt a képet félúton ki kell írni a memóriába és
# visszaolvasni; négyszeres simítással ez négyszer annyi adat, ezért ott a kész képet simítja.
func _smooth_edges() -> void:
	if not is_inside_tree():
		return
	var view := sharp.active()
	if not OS.has_feature("mobile"):
		view.msaa_3d = _smoothing as Viewport.MSAA
		view.screen_space_aa = Viewport.SCREEN_SPACE_AA_DISABLED
		return
	var large := view.scaling_3d_scale >= 1.5
	var halfway := traced and has_lake
	view.msaa_3d = Viewport.MSAA_DISABLED if halfway else Viewport.MSAA_2X if large else Viewport.MSAA_4X
	view.screen_space_aa = Viewport.SCREEN_SPACE_AA_FXAA if halfway and not large else Viewport.SCREEN_SPACE_AA_DISABLED


func _process(delta: float) -> void:
	# Az idő lassan halad: másodpercenként tízszer is folyamatosnak látszik.
	_light_wait -= delta
	if not _mood.is_empty() and (_light_wait <= 0.0 or warming):
		_light_wait = 0.1
		_light_up()
	if inside != null:
		_show_inside()
		return
	var view := get_viewport().get_visible_rect().size
	var canvas := get_viewport().get_canvas_transform().affine_inverse()
	var middle := canvas * (view * 0.5)
	# Ferdén eltolt látómező: fölülről néz, de a játék síkja nem torzul.
	var height := (canvas.basis_xform(Vector2(0, view.y))).y * UNIT
	var near := 1.0
	_camera.set_frustum(height * near / distance, Vector2(0, -raise * near / distance), near, FAR)
	_camera.position = Vector3(middle.x * UNIT, -middle.y * UNIT + raise, distance)

	# Az ég egy nagy lap a látómező végén.
	var back := FAR * 0.94
	var wide := height * view.x / view.y
	_sky.scale = Vector3(wide * back / distance, height * back / distance, 1.0)
	_sky.position = _camera.position + Vector3(0, -raise * back / distance, -back)
	var way := _sun.global_basis.z
	RenderingServer.global_shader_parameter_set("sun_way", Vector4(way.x, way.y, way.z, 1.0 if _casting else 0.0))
	if _casting:
		_shade.follow(way, Vector2(_camera.position.x, _camera.position.y - raise), area)
	_sky_look.set_shader_parameter("aspect", view.x / view.y)
	_sky_look.set_shader_parameter("drift", Vector2(middle.x * 0.00006, clampf(-middle.y / 4200.0, -0.1, 1.0)))

	_flecks_look.set_shader_parameter("middle", Vector3(middle.x * UNIT, -middle.y * UNIT, 0.0))
	var snow := smoothstep(_snow_line - 4.0, _snow_line + 5.0, -middle.y * UNIT) if is_finite(_snow_line) else 0.0
	_flecks_look.set_shader_parameter("snow", snow)
	# Pollen csak ott és akkor száll, ahol a nap megvilágítja: éjjel, esőben és a városban nem.
	var sunny := float(_mood.get("flecks", 1.0)) * (1.0 - clock.night()) * (1.0 - (weather.rain if weather != null else 0.0))
	_flecks_look.set_shader_parameter("dust", sunny)
	_flecks.visible = snow > 0.0 or sunny > 0.01 or warming
	var dry := 1.0 if _mood.get("closed", false) else snow
	if weather != null:
		rain.follow(Vector3(middle.x * UNIT, -middle.y * UNIT, 0.0), weather, dry, 1.0 if rig != null and rig.is_swimming() else 0.0, delta)

	if rig == null:
		return
	rig.rained_on = weather.rain * (1.0 - dry) if weather != null else 0.0
	var place := rig.shown_at()
	var size := PlayerRig3D.VIEW * UNIT
	var at := Vector3(place.x * UNIT, (-place.y + PlayerRig3D.LOOK_UP) * UNIT, rig.shown_depth() * UNIT)
	LevelRoom.glass_look().set_shader_parameter("figure", Vector4(at.x, at.y, size, 1.0))
	# Kicsit közelebb hozva, hogy a talaj ne vágjon bele a patájába; a képernyőn ugyanott marad.
	_depth = move_toward(_depth, 0.66 if rig.is_swimming() else 0.14, delta * 2.4)
	var closer := _depth / distance
	_figure.position = at.lerp(_camera.position, closer)
	_figure.scale = Vector3(size, size, 1.0) * (1.0 - closer)
	var look := _figure.material_override as ShaderMaterial
	look.set_shader_parameter("fade", fade)
	look.set_shader_parameter("sore", sore)
	look.set_shader_parameter("unit", 1.0 / PlayerRig3D.VIEW)
	# A fény iránya a képernyőn: a nap felől kap peremfényt.
	var light := way
	look.set_shader_parameter("sun_side", Vector2(light.x, light.y).normalized())
	look.set_shader_parameter("rim", Color(1.0, 0.94, 0.8, 0.75).lerp(Color(0.72, 0.84, 1.0, 0.9), clock.night()))
	RenderingServer.global_shader_parameter_set("figure_spot", Vector4(at.x, at.y, size, 1000.0 + at.z if fade < 0.5 and _casting else 0.0))


# A szoba képe: ferde, fölülről néző kamera, és benne Lamby modellje, amerre épp fordul.
func _show_inside() -> void:
	var seen := inside.view()
	var middle: Vector3 = seen.middle
	var back := Vector3(sin(ShopRoom.TURN) * cos(ShopRoom.LIFT), sin(ShopRoom.LIFT), cos(ShopRoom.TURN) * cos(ShopRoom.LIFT))
	_camera.set_perspective(ShopRoom.FOV, 0.5, 60.0)
	_camera.look_at_from_position((middle + back * float(seen.away)) * UNIT, middle * UNIT)
	rain.muffle(weather.rain if weather != null else 0.0)
	rig.rained_on = 0.0
	_stand.transform = Transform3D(Basis(Vector3.UP, inside.shown_heading() - PI * 0.5).scaled(Vector3.ONE * UNIT), (inside.foot() + Vector3(0, 32, 0)) * UNIT)
	var light := inside.light_on_figure()
	rig.light_inside(light.way, light.key, light.fill)


## A tér egy pontja (képpont) hol látszik a képernyőn.
func on_screen(point: Vector3) -> Vector2:
	return _camera.unproject_position(point * UNIT)
