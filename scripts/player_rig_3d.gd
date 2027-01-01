class_name PlayerRig3D
extends Node2D
## 3D-s Lamby a 2D játékban: a modell egy SubViewportban renderelődik.
## Csak látvány, a játékmenetet nem befolyásolja. 1 egység = 1 2D pixel.

const VIEW := 144.0
# Felbontás-fokozatok a képernyő magassága szerint: Full HD és 4K.
const TIERS: Array[float] = [720.0, 1080.0, 1440.0, 2160.0]
# A figura kétszeres méretben renderelődik, és pontosan felezve kerül ki: éles és sima.
const SUPERSAMPLE := 2.0
const SABRE := 0
const MAGIC := 1
# Kinyújtja a kezét valamiért (gomba, láda).
const REACH := 2
## Ennyi egyenletes úszás után fordul át egyszer (mp).
const TODO_twirl_seconds := 5.5
const REACH_TIME := 0.55
# Látványidőzítések, nem harci balanszértékek.
# Harci készenlét: ennyi ideig az utolsó támadás után, vagy ha ellenfél van a közelben.
const COMBAT_HOLD := 2.5
const ALERT_RADIUS := 220.0
const TODO_SLASH_TIME := 0.38
# A suhintás látható szakasza a vágás idejéhez képest: eddig sebez, és eddig látszik a csóva.
const SLASH_FROM := 0.43
const SLASH_TO := 0.6
const SLASH_FADE := 0.8
# A penge hossza és görbülete a modellben.
const BLADE_LENGTH := 44.0
const BLADE_CURVE := 10.0
# Ennyi ideig tart előhúzni vagy eltenni a szablyát. Csak látvány: ütni közben is azonnal lehet.
const DRAW_TIME := 0.5
# Ennyi ideig tart föltenni vagy levenni a búvármaszkot. Csak látvány: közben is ugyanúgy úszik.
const MASK_TIME := 0.7
# Megvan-e már a búvármaszkja. A durbincs kopoltyújából készül majd, ezért később a legyőzésekor kapja meg;
# amíg az a harc nincs a játékban, mindig nála van, hogy ki lehessen próbálni.
static var TODO_has_mask := true
# Ennyit tud a tok irányában kihúzni belőle a karjával.
const PULL := 13.0
# A farok helye: a hüvely fölötte fér el.
const TAIL := Vector3(0, -10.5, -12.5)
const TODO_CAST_TIME := MagicBurst.CHARGE_TIME + 0.2

@export var turn_angle := 55.0
@export var lean_angle := 0.2
@export var bob_height := 8.0
@export var squash_amount := 0.25
# Ennyi idő alatt ázik át az esőben, és ennyi alatt szárad meg (másodperc). Ideiglenes próbaértékek.
@export var TODO_soak_seconds := 16.0
@export var TODO_dry_seconds := 50.0
# Bent, a fedél alatt ennyi idő után rázza le magáról az esőt.
@export var TODO_shake_inside_seconds := 2.5

const PAINT := preload("res://shaders/lamby.gdshader")
const OUTLINE := preload("res://shaders/lamby_outline.gdshader")
const HEAD_MESH := preload("res://assets/lamby/head.res")
const TORSO_MESH := preload("res://assets/lamby/torso.res")
const SCARF_MESH := preload("res://assets/lamby/scarf.res")
const FOOT_MESH := preload("res://assets/lamby/foot.res")
const HAND_MESH := preload("res://assets/lamby/hand.res")
const TAIL_MESH := preload("res://assets/lamby/tail.res")
const MASK_MESH := preload("res://assets/lamby/mask.res")
const LENS_MESH := preload("res://assets/lamby/mask_lens.res")
const GILLS_MESH := preload("res://assets/lamby/gills.res")
const LENS := preload("res://shaders/lamby_lens.gdshader")
# A festő shader "part" értékei.
enum Paint { HEAD, TORSO, FOOT, HAND, PLAIN, LEG, ARM, SCARF, MASK, GILLS }
# A comb és a lábszár, illetve a felkar és az alkar hossza.
const LEG_BONE := 9.5
const ARM_BONE := 8.4
# Ennyivel áll magasabban a test, hogy a lábnak legyen helye behajlani.
const STAND := 4.5
# Guggoláskor ennyivel ereszkedik lejjebb a teste.
const CROUCH_DROP := 12.8
# Lopakodáskor egy teljes lépéspár hossza, és ebből mennyi ideig van a láb a földön.
const CREEP_LENGTH := 50.0
const CREEP_STANCE := 0.58
# Ennyi ideig marad a keze a falon, amikor ellöki magát, és ilyen magasan van a tenyere.
const PUSH_HOLD := 0.12
const WALL_HAND := 1.5
# Futáskor egy láb a lépés ekkora részében van a talajon; a két láb között repül.
const STANCE := 0.24
# A kamera ennyivel néz feljebb, hogy a feje ugrálás közben se vágódjon le.
const LOOK_UP := 14.0
# A fül töve (oldalra, hátra), hossza és alap hátrahajlása, a tools/bake_lamby.gd szerint.
const EAR_ROOT := Vector2(8.0, 3.2)
const EAR_LENGTH := 14.0
const EAR_SWEEP := 0.28
const EAR_PEEK := 17.5

const SKIN := Color(0.82, 0.745, 0.665)
const CLOTH := Color(0.15, 0.15, 0.17)
# Ugyanaz, mint a feje bundája a festő shaderben.
const FLEECE := Color(0.885, 0.84, 0.74)
const SCARF := Color(0.6, 0.05, 0.08)

var _model := Node3D.new()
var _torso := Node3D.new()
var _head := MeshInstance3D.new()
var _neck: MeshInstance3D
# A sál két lobogó végének anyagai; az alakjukat a lamby_cloth.gdshaderinc hajlítja.
var _scarf_skins: Array[ShaderMaterial] = []
var _limbs := {}
var _ends := {}

var _pos := {}
var _vel := {}
var _prev_velocity := Vector2.ZERO
var _phase := 0.0
var _steps := StepVariety.new()
var _time := 0.0
var _squash := 0.0
# 0 = áll, 1 = teljesen leguggolt.
var _crouch := 0.0
var _crouch_vel := 0.0
var _squash_vel := 0.0
var _facing := 1.0
var _aim := Vector2.RIGHT
var _aim_preview := Vector2.ZERO
var _was_on_floor := true
# Életjelek: légzés, nézelődés, fülrándítás, gyapjúrezgés.
var _breath_phase := 0.0
var _tired := 0.0
var _idle := 0.0
var _combat := 0.0
var _look := Vector2.ZERO
var _look_target := Vector2.ZERO
var _look_timer := 1.0
var _blink_timer := 2.0
var _twitch_timer := 1.5
# Fülfizika fülenként (0 = bal, 1 = jobb): x = emelkedés, y = hátrahajlás.
var _ear_angle: Array[Vector2] = [Vector2.ZERO, Vector2.ZERO]
var _ear_speed: Array[Vector2] = [Vector2.ZERO, Vector2.ZERO]
var _ear_tip: Array[Vector2] = [Vector2.ZERO, Vector2.ZERO]
var _ear_tip_speed: Array[Vector2] = [Vector2.ZERO, Vector2.ZERO]
var _ear_drive := Vector3.ZERO
var _ear_wind := Vector3.ZERO
var _ear_turn := 0.0
# A két sálvég pontjai a világban: most és egy lépéssel korábban.
var _scarf_now: Array[PackedVector3Array] = []
var _scarf_was: Array[PackedVector3Array] = []
var _jiggle := Vector3.ZERO
var _jiggle_vel := Vector3.ZERO
var _tail: Node3D
var _slot := SABRE
var _action := -1
var _action_t := 0.0
# A nyomva tartott támadás gomb, és az éppen töltődő varázslat.
var _holding := false
# Célzás nélkül varázsol: arra lő, amerre éppen megy.
var _free_aim := true
var _spell: MagicBurst
var _sabre := Node3D.new()
var _sabre_angle := -25.0
# Fal előtt hátrafelé fordítva tartja a szablyát.
var _blade_back := false
var _slashed: Array[RailEnemy] = []
var _blade: MeshInstance3D
var _guard := SabreGuard.new()
# A hüvely tényleges helye a törzshöz képest, miután kikerülte a teste többi részét.
var _sheath := Transform3D(Basis.IDENTITY, Vector3(-10.5, 8.5, -12.5))
# A végtagok töve, hajlata és vége a modell terében.
var _bones := {}
# Ennyivel tolják el a füleket a saját lengésükön felül.
var _ear_push: Array[Vector2] = [Vector2.ZERO, Vector2.ZERO]
# Ennyivel tér el a szablya a kívánt helyétől, hogy kikerülje a testét.
var _dodge := Vector3.ZERO
var _dodge_turn := Quaternion.IDENTITY
var _scabbard := Node3D.new()
var bag := LambyBag.new()
# 0 = a hüvelyben, a hátán, 1 = a kezében. A kihúzás és az elrakás ugyanaz a mozdulat oda-vissza.
var _drawn := 1.0
# Merre dől a hüvely a hátán; forduláskor átlendül a másik vállához.
var _sling := 1.0
# Kézváltáskor rövid idő alatt adja át a másik kezébe.
var _grip := "hand_l"
var _swap_from := Vector3.ZERO
var _swap_t := 1.0
var _trail := Node2D.new()
var _trail_drawn := false
var _camera: Camera3D
# Bent, békés helyen: nem támad, elteszi a szablyát, és egyenesen arra néz, amerre megy.
var at_ease := false
# Bent hol áll a szobában, és merre néz (képpont, y fölfelé): a sála ehhez képest lobog.
var inside_at := Transform3D.IDENTITY
# Bent futás közben ennyivel fordítja a fejét a jobb keze felé (radián), hogy látsszon az arca.
var glance := 0.0
# Ül a földön, átkarolt térddel (0..1), és a szél, ami a sálát viszi (képpont/mp).
var sitting := 0.0
var breeze := Vector3.ZERO
# Jelenetben merre néz (oldalra, fölfelé; INF = magától nézelődik), és mennyire hunyja le a szemét.
var gaze := Vector2.INF
var lids := 0.0
# Ennyivel fordul el a dereka, ha hátranéz (radián).
var twisted := 0.0
# Kiterülve hanyatt fekszik (0..1).
var _sprawl := 0.0
# Ösvényen a mélybe futva: merre néz (radián, 0 = a néző felé, PI = háttal); NAN = a játék síkjában mozog.
var heading := NAN
# Milyen mélyen van a játék síkja mögött (képpont, a mélybe negatív).
var depth := 0.0
var _depth_from := 0.0
var _depth_to := 0.0
var _sprite := Sprite2D.new()
var _view := SubViewport.new()
var _pixels := 480
var _tier := 1
var _dash_fx := DashFx.new()
var _space := BodySpace.new()
# Minden festett felület és körvonal: ezek igazodnak a pályához.
var _skins: Array[ShaderMaterial] = []
var _duck := 0.0
var _hair := 0.0
var _hair_vel := 0.0
var _roof_before := PackedFloat32Array()
# A shadereknek adott értékek és a sál előző és mostani állapota: a képernyő frissítése
# ezek közé eső, köztes képeket mutat (lásd _process).
var _glides := {}
var _scarf_from: Array[PackedVector3Array] = []
var _scarf_to: Array[PackedVector3Array] = []
# Merre áll a szövet szélessége az egyes pontjain (a térben, illetve a figurához képest).
var _scarf_flat: Array[PackedVector3Array] = []
var _scarf_flat_from: Array[PackedVector3Array] = []
var _scarf_flat_to: Array[PackedVector3Array] = []
# Mennyire van a sál vízben (0..1).
var _afloat := 0.0
# Melyik oldalon támaszkodik a falnak, mennyire, és hol a keze a pályán.
var _wall_side := 0.0
var _wall_hold := 0.0
var _wall_hand := Vector2.ZERO
var _push_t := 1.0
# Lejtőn: mennyit emelkedik a talaj jobbra képpontonként, és mennyivel van a teste közepe alatt.
var _slope := 0.0
var _dip := 0.0
# Úszás: mennyire úszik éppen (0..1), mennyire dől előre a teste, és hol tart a tempója.
var _swim := 0.0
# A búvármaszk: 0 = nincs nála, 1 = rajta van.
var _mask: MeshInstance3D
var _masked := 0.0
var _dive := DiveSense.new()
var _mask_keep := 0.0
var _gills: MeshInstance3D
var _glass: ShaderMaterial
# Mennyire nyílt ki a maszk kopoltyúja.
var _unfurled := 0.0
var _pitch := 0.0
var _pitch_vel := 0.0
var _yaw_vel := 0.0
# Az úszómozdulatok; a _glide_by a karcsapások lendületétől való kis elmozdulás a képen.
var _motion := SwimMotion.new()
var _wave := Vector3.ZERO
var _glide_by := Vector2.ZERO
# Hossztengely körüli dőlés; a nagy, ritka orsófordulat (_twirl: 0..1, 1 fölött nincs) is ebben fut. A _yaw a dőlés nélküli irány.
var _roll := 0.0
var _twirl := 2.0
var _twirl_time := 1.35
var _twirl_way := 1.0
# Fordul-e épp a másik oldalra pördülve; a _side lágyan követi, merre néz.
var _flips := false
var _side := 1.0
var _swam_to := 1.0
var _cruise := 0.0
var _yaw := 0.0
# Állva töltés közben ennyire emelkedik el a földtől.
var _lift := 0.0
var _place_from := Vector2.ZERO
var _place_to := Vector2.ZERO
var _fidgets := IdleFidgets.new()
var _bubble := ThoughtBubble.new()
# Mennyire esik rá most az eső (0..1); a LevelStage adja, mert ő tudja, hol havazik.
var rained_on := 0.0
# Mennyire vizes (0..1), és mennyi látszik belőle már a képén.
var _wet := 0.0
var _wet_shown := 0.0
var _drips := DripFx.new()
# A bent szétrepülő cseppek; a szoba terébe kerül.
var _spray := ShakeSpray.new()
# Mikor kezdte megrázni magát (0..1), és mióta van a szárazon; 1 fölött nem ráz.
var _shake := 2.0
var _on_land := 0.0
var _sheltered := 0.0

@onready var _body: CharacterBody2D = get_parent()


func _ready() -> void:
	add_to_group("graphics")
	var view := _view
	view.size = Vector2i(_pixels, _pixels)
	view.transparent_bg = true
	view.own_world_3d = true
	view.msaa_3d = Viewport.MSAA_2X
	view.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	add_child(view)

	var camera := Camera3D.new()
	camera.projection = Camera3D.PROJECTION_ORTHOGONAL
	camera.size = VIEW
	camera.position = Vector3(0, LOOK_UP, 200)
	view.add_child(camera)
	_camera = camera

	var sun := DirectionalLight3D.new()
	sun.rotation_degrees = Vector3(-40, -35, 0)
	sun.light_energy = 0.9
	view.add_child(sun)
	var environment := Environment.new()
	environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	environment.ambient_light_color = Color.WHITE
	environment.ambient_light_energy = 0.45
	var world := WorldEnvironment.new()
	world.environment = environment
	view.add_child(world)

	view.add_child(_model)
	_build()

	# A sprite elé kerül a fában, így mögötte rajzolódik ki.
	_dash_fx.setup(view, VIEW, LOOK_UP)
	# Az utóképek a platformok mögött maradnak.
	_dash_fx.z_index = -1
	add_child(_dash_fx)
	_sprite.texture = view.get_texture()
	# A SubViewport képe előszorzott alfájú; enélkül elmosódott sötét perem lesz a szélén.
	var blend := CanvasItemMaterial.new()
	blend.blend_mode = CanvasItemMaterial.BLEND_MODE_PREMULT_ALPHA
	_sprite.material = blend
	_sprite.scale = Vector2.ONE * VIEW / _pixels
	_sprite.offset.y = -LOOK_UP * _pixels / VIEW
	add_child(_sprite)

	add_child(_trail)
	add_child(_bubble)
	add_child(_drips)
	_trail.draw.connect(_draw_trail)

	var player := _body as PlayerController
	if player != null:
		player.pushed_off_wall.connect(_on_pushed_off_wall)

	var targets := _targets()
	for key: String in targets:
		_pos[key] = targets[key]
		_vel[key] = Vector3.ZERO


## 0 = 720p, 1 = 1080p, 2 = 1440p, 3 = 2160p. Csak a figura renderelését érinti.
func set_quality(level: int) -> void:
	_tier = clampi(level, 0, TIERS.size() - 1)
	_fit_resolution()


# A render mérete a kijelzőhöz igazodik, legfeljebb a választott fokozatig.
func _fit_resolution() -> void:
	var on_screen := (get_viewport().get_final_transform() * get_global_transform_with_canvas()).get_scale().y
	var base: float = ProjectSettings.get_setting("display/window/size/viewport_height")
	var pixels := roundi(VIEW * minf(absf(on_screen), TIERS[_tier] / base) * SUPERSAMPLE / 2.0) * 2
	pixels = clampi(pixels, 288, 960)
	if pixels == _pixels:
		return
	_pixels = pixels
	_view.size = Vector2i(pixels, pixels)
	_sprite.scale = Vector2.ONE * VIEW / pixels
	_sprite.offset.y = -LOOK_UP * pixels / VIEW
	_sprite.reset_physics_interpolation()


func select_slot(slot_index: int) -> void:
	_slot = slot_index


# Közös akcióváz: a szablya és a varázslat ugyanazt az időzítőt használja.
func preview_aim(direction: Vector2) -> void:
	if at_ease:
		direction = Vector2.ZERO
	_aim_preview = direction
	_trail.queue_redraw()


# Nyomva tartva a varázslat tölteni kezd, és elengedésig várakozik. A szablyát nem érinti.
func hold_attack(pressed: bool) -> void:
	if pressed and _led():
		return
	_holding = pressed
	if not pressed and _charging():
		# Lövés nélkül engedték el (szünet, háttérbe kerülés): a varázslat elmarad.
		_spell.queue_free()
		_spell = null
		_action = -1


# Pályaváltás közben és bent nem támad.
func _led() -> bool:
	return at_ease or not is_nan(heading) or _body is PlayerController and (_body as PlayerController).is_led()


func _charging() -> bool:
	return is_instance_valid(_spell) and _spell.held


# Töltés közben követi a célzást. Közben futhat és ugorhat is: célzás nélkül arra néz és lő,
# amerre megy, célozva pedig a célja felé néz, és ha kell, hátrálva fut.
func _hold_spell() -> void:
	if _holding and _slot == MAGIC and _action == -1 and not _led():
		attack(_aim_preview)
		_spell.held = true
	if _action != MAGIC:
		return
	if _charging():
		_free_aim = _aim_preview == Vector2.ZERO
	if _free_aim and absf(_body.velocity.x) > 5.0:
		_facing = signf(_body.velocity.x)
	if is_instance_valid(_spell) and _action_t < MagicBurst.CHARGE_TIME and (_charging() or _free_aim):
		_aim_at(_aim_preview if _charging() else Vector2.ZERO)
		_spell.aim = _aim


func _aim_at(direction: Vector2) -> void:
	_aim = direction.normalized() if direction != Vector2.ZERO else Vector2(_facing, 0)
	if absf(_aim.x) > 0.15:
		_facing = signf(_aim.x)


## Előrenyúl, megfog valamit, és magához húzza.
func reach_out() -> void:
	if _action == -1 and not _led():
		_action = REACH
		_action_t = 0.0


## Harcban van: az előbb ütött, vagy ellenség van a közelében.
func is_fighting() -> bool:
	return _combat > 0.0


# Nulla irány = vízszintesen arra, amerre néz.
func attack(direction := Vector2.ZERO) -> void:
	if _led():
		return
	if _charging():
		# Elengedték: feltöltve azonnal lő, különben a töltés végén.
		_free_aim = direction == Vector2.ZERO
		_aim_at(direction)
		_spell.aim = _aim
		_spell.held = false
		return
	if _action != -1:
		return
	_free_aim = direction == Vector2.ZERO
	_aim_at(direction)
	_action = _slot
	_action_t = 0.0
	_combat = COMBAT_HOLD
	_slashed.clear()
	if _action == MAGIC:
		_spell = MagicBurst.new()
		_spell.caster = _body
		_spell.aim = _aim
		add_child(_spell)


func _build() -> void:
	_model.add_child(_torso)
	_mesh_node(_torso, TORSO_MESH, Vector3.ZERO, _paint(Paint.TORSO))
	var wrap := _paint(Paint.SCARF, SCARF)
	for skin: ShaderMaterial in [wrap, wrap.next_pass]:
		skin.set_shader_parameter("cloth_wrap", true)
	_mesh_node(_torso, SCARF_MESH, Vector3.ZERO, wrap)
	_tail = _mesh_node(_torso, TAIL_MESH, TAIL, _paint(Paint.PLAIN, FLEECE))
	_neck = _capsule(3.6, _paint(Paint.PLAIN, SKIN))

	var strip := _scarf_strip()
	for tail in 2:
		var wool := _paint(Paint.SCARF, SCARF, 1.0, 0.75)
		(wool.next_pass as ShaderMaterial).set_shader_parameter("cloth_strip", true)
		for skin: ShaderMaterial in [wool, wool.next_pass]:
			skin.set_shader_parameter("cloth_kind", float(tail))
		_scarf_skins.append(wool)
		_mesh_node(_model, strip, Vector3.ZERO, wool)
	_scarf_skins.append(wrap)

	# A fej, a fülek, az üstök és az arc egyetlen háló; az arcot a shader festi rá.
	_head.mesh = HEAD_MESH
	_head.scale = Vector3.ONE * 1.36
	_head.material_override = _paint(Paint.HEAD)
	_head.material_override.next_pass.set_shader_parameter("push", 4.0)
	_head.material_override.next_pass.set_shader_parameter("head", true)
	_model.add_child(_head)

	_mask = _mesh_node(_model, MASK_MESH, Vector3.ZERO, _paint(Paint.MASK))
	_mask.visible = false
	_mask.material_override.next_pass.set_shader_parameter("mask_shell", true)
	_mask.material_override.next_pass.set_shader_parameter("push", 1.0)
	_glass = ShaderMaterial.new()
	_glass.shader = LENS
	_skins.append(_glass)
	_mesh_node(_mask, LENS_MESH, Vector3.ZERO, _glass)
	_gills = _mesh_node(_mask, GILLS_MESH, Vector3.ZERO, _paint(Paint.GILLS))
	# A lemezkék a maszkon fekszenek, körvonal nélkül puhábbak.
	_skins.erase(_gills.material_override.next_pass)
	_gills.material_override.next_pass = null

	for key: String in ["hand_l", "hand_r", "foot_l", "foot_r"]:
		var side := -1.0 if key.ends_with("l") else 1.0
		if key.begins_with("foot"):
			var leg := _paint(Paint.LEG, CLOTH, side)
			for skin: ShaderMaterial in [leg, leg.next_pass]:
				skin.set_shader_parameter("limb_tuck", 0.16)
			_limbs[key] = _limb(Vector2(5.0, 4.6), leg)
			_ends[key] = _mesh_node(_model, FOOT_MESH, Vector3.ZERO, _paint(Paint.FOOT, CLOTH, side))
		else:
			_limbs[key] = _limb(Vector2(3.8, 3.5), _paint(Paint.ARM, CLOTH))
			_ends[key] = _mesh_node(_model, HAND_MESH, Vector3.ZERO, _paint(Paint.HAND))
	_build_sabre()
	_torso.add_child(bag)
	bag.build(func(tone: Color, line: float) -> Material: return _paint(Paint.PLAIN, tone, 1.0, line))


func _mesh_node(parent: Node3D, mesh: Mesh, at: Vector3, mat: Material) -> MeshInstance3D:
	var node := MeshInstance3D.new()
	node.mesh = mesh
	node.material_override = mat
	node.position = at
	parent.add_child(node)
	return node


# A mozgást 60-szor számolja másodpercenként. A gyorsabb kijelző a köztes képeket kapja:
# a csomópontokat a Godot simítja, a shaderek értékeit és a sálat pedig ez.
func _process(_delta: float) -> void:
	var part := Engine.get_physics_interpolation_fraction()
	for glide: Dictionary in _glides.values():
		var value: Variant = lerp(glide.from, glide.to, part)
		for mat: ShaderMaterial in glide.mats:
			mat.set_shader_parameter(glide.name, value)
	_draw_scarf(part)


# A 3D-s pályán a képe a térbe kerül (lásd LevelStage), a síkban nem kell kirajzolni.
func leave_canvas() -> void:
	_sprite.hide()


func is_swimming() -> bool:
	return _swim > 0.0


func picture() -> ViewportTexture:
	return _view.get_texture()


func view_rid() -> RID:
	return _view.get_viewport_rid()


## A mérés idejére nem rajzolja újra a képét.
func rest(on: bool) -> void:
	_view.render_target_update_mode = SubViewport.UPDATE_DISABLED if on or _model.get_parent() != _view else SubViewport.UPDATE_ALWAYS


## Bent nem a képe, hanem maga a modell áll a szobában, a stand alatt; null = vissza a saját nézetébe.
## A modell közepe 32 képponttal van a talpa fölött, és a stand +x tengelye felé néz.
func stand_in(stand: Node3D) -> void:
	_model.get_parent().remove_child(_model)
	_model.physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_ON
	(_view if stand == null else stand).add_child(_model)
	if stand != null and _spray.get_parent() == null:
		_spray.scale = Vector3.ONE * LevelStage.UNIT
		stand.get_parent().add_child(_spray)
	_view.render_target_update_mode = SubViewport.UPDATE_ALWAYS if stand == null else SubViewport.UPDATE_DISABLED
	for skin in _skins:
		skin.set_shader_parameter("unit", 1.0 if stand == null else LevelStage.UNIT)
		skin.set_shader_parameter("indoors", stand != null)


## Bent a szoba fénye: merről jön (a térben), a színe, és az árnyékos oldal színe.
func light_inside(way: Vector3, key: Color, fill: Color) -> void:
	for skin in _skins:
		skin.set_shader_parameter("key_way", way)
		skin.set_shader_parameter("key_tone", Vector3(key.r, key.g, key.b))
		skin.set_shader_parameter("fill_tone", Vector3(fill.r, fill.g, fill.b))


## Hol látszik most a teste közepe, két lépés között simítva.
func shown_at() -> Vector2:
	return _place_from.lerp(_place_to, Engine.get_physics_interpolation_fraction())


## Milyen mélyen látszik most a játék síkja mögött, két lépés között simítva.
func shown_depth() -> float:
	return lerpf(_depth_from, _depth_to, Engine.get_physics_interpolation_fraction())


## Merre fordul most a síkban: 1 = jobbra, -1 = balra.
func side() -> float:
	return _facing


## A feje közepe a pályán (képpont).
func head_at() -> Vector2:
	return _body.global_position + _on_screen(_head.position + Vector3(0, 2, 2))


func _glide(key: String, mats: Array, param: StringName, value: Variant) -> void:
	var before: Variant = _glides[key].to if _glides.has(key) else value
	_glides[key] = {"mats": mats, "name": param, "from": before, "to": value}


func _physics_process(delta: float) -> void:
	_fit_resolution()
	_place_from = _place_to
	_place_to = _body.global_position
	# Áthelyezéskor nem csúszik át a képen.
	if _place_from.distance_to(_place_to) > 120.0:
		_place_from = _place_to
	_depth_from = _depth_to if absf(depth - _depth_to) < 120.0 else depth
	_depth_to = depth
	var gravity := (_body as PlayerController).TODO_gravity if _body is PlayerController else 1400.0
	_space.sense(_body, gravity, _duck, delta)
	_feel_slope(delta)
	_feel_water(delta)
	_feel_wet(delta)
	_wear_mask(delta)
	_animate_dash(delta)
	_time += delta
	_hold_spell()
	_advance_action(delta)
	_carry_sabre(delta)
	var velocity := _body.velocity
	var on_floor := _body.is_on_floor()
	_touch_wall(delta)
	# Amíg a faltól löki el magát, a fal felé néz.
	if at_ease:
		_facing = 1.0
	elif _action == -1 and absf(velocity.x) > 5.0 and _push_t >= PUSH_HOLD:
		_facing = signf(velocity.x)
	# A lépés hossza a megtett úthoz igazodik, ezért a pata nem csúszkál a talajon.
	if on_floor:
		# Hátrálva visszafelé lép.
		var ahead := velocity.x * _facing * delta * lerpf(0.052 * _steps.rate, TAU / CREEP_LENGTH, minf(1.0, _crouch))
		# Minden leérő lábnál érezni a súlyát: egy kicsit összenyomódik.
		_squash_vel += squash_amount * 4.0 * _steps.advance(_phase, _phase + ahead, STANCE) * clampf(absf(velocity.x) / 260.0, 0.0, 1.0) * maxf(0.0, 1.0 - _crouch)
		_phase = fposmod(_phase + ahead, TAU)

	if on_floor and not _was_on_floor:
		_squash_vel += squash_amount * 14.0 * clampf(_prev_velocity.y / 520.0, 0.3, 1.0)
	elif _was_on_floor and not on_floor and velocity.y < 0.0:
		_squash_vel -= squash_amount * 12.0
	_was_on_floor = on_floor
	_squash_vel += (-_squash * 220.0 - _squash_vel * 14.0) * delta
	_squash = clampf(_squash + _squash_vel * delta, -squash_amount, squash_amount)

	var player := _body as PlayerController
	var low := 1.0 if player != null and player.is_crouching() else 0.0
	# Rugózva ereszkedik le: kicsit túllendül és összenyomódik, aztán megáll.
	if low > 0.5 and _crouch < 0.05 and _crouch_vel < 1.0:
		_squash_vel += squash_amount * 7.0
	_crouch_vel += ((low - _crouch) * 480.0 - _crouch_vel * 27.0) * delta
	_crouch = clampf(_crouch + _crouch_vel * delta, 0.0, 1.15)

	_live(velocity, on_floor, delta)

	# Ha egy ideje áll, kicsit a néző felé fordul.
	var turn := turn_angle - 22.0 * smoothstep(1.0, 2.5, _idle) + 10.0 * clampf(absf(velocity.x) / 260.0, 0.0, 1.0)
	# Vágás közben oldalra fordul, hogy az ív jól látsszon.
	turn += 18.0 * absf(_slash_weight())
	# Unatkozás közben jobban a néző felé fordul, hogy látsszon, mit csinál.
	turn -= 12.0 * _fidgets.any_weight()
	turn = lerpf(turn, -16.0, _fidgets.weight(IdleFidgets.Kind.EAR))
	# A falnál félig a néző felé fordul, és karnyújtásnyira áll tőle.
	turn = lerpf(turn, 52.0, _wall_hold)
	# Úszás közben oldalról látszik.
	turn = lerpf(turn, 76.0, _swim)
	var bent := sin(PI * clampf(_push_t / 0.1, 0.0, 1.0))
	_model.position.x = -2.0 * _wall_side * _wall_hold * (1.0 - bent)
	_model.basis = Basis(Vector3.UP, _yaw) if _roll != 0.0 else _model.basis
	if _swim > 0.5 and is_nan(heading) and not at_ease:
		# A vízben nem pördül, hanem ívben, a néző felé kerülve fordul át.
		var away := deg_to_rad(turn) * _facing - _model.rotation.y
		_yaw_vel += (away * 85.0 - _yaw_vel * 15.5) * delta
		_model.rotation.y += _yaw_vel * delta
	else:
		_yaw_vel = 0.0
		_model.rotation.y = PI * 0.5 if at_ease else rotate_toward(_model.rotation.y, heading, delta * 9.0) if not is_nan(heading) else rotate_toward(
			_model.rotation.y, deg_to_rad(turn) * _facing, delta * 12.0
		)
	_model.position.x += _glide_by.x
	_sprawl = move_toward(_sprawl, float(_body is PlayerController and (_body as PlayerController).fallen), delta * (1.5 if _sprawl < 1.0 else 9.0))
	_model.rotation.x = lerpf(_pitch + _swim * _motion.lean(), -1.46, smoothstep(0.0, 1.0, _sprawl))
	_yaw = _model.rotation.y
	if _roll != 0.0:
		_model.basis = _model.basis * Basis(Vector3.UP, _roll)

	# Guggolva nem fut, hanem kúszó léptekkel megy.
	var run := clampf(absf(velocity.x) / 260.0, 0.0, 1.0) * maxf(0.0, 1.0 - _crouch)
	var creep := _creep_weight()
	var breath := sin(_breath_phase) * (0.05 + 0.04 * _tired) * (1.0 - 0.7 * _swim)
	# Futás: a talajon belerugózik a lépésbe, aztán a két láb között felrepül.
	_torso.position.y = STAND - _squash * 16.0 - CROUCH_DROP * _crouch - _duck * 0.75
	_torso.position.y = lerpf(_torso.position.y, -13.5, sitting)
	var twist := 0.0
	if on_floor:
		var bounce := 0.5 - 0.5 * cos(2.0 * (_phase - STANCE * PI))
		_torso.position.y += (bounce * _steps.hop - 0.4) * bob_height * run
		twist = -0.22 * cos(_phase) * _steps.pump[0] * run
	# Falnál a vállával is arra fordul, hogy mindkét keze elérje.
	twist += 0.62 * _wall_side * _wall_hold + twisted
	# Az előző lépés úszóhullámát leveszi, mielőtt a többi mozdulat hozzásimul.
	_torso.rotation -= _wave
	_wave = Vector3.ZERO
	_torso.rotation.y = lerpf(_torso.rotation.y, twist, 1.0 - exp(-20.0 * delta))
	# Előre futva előredől, hátrálva kicsit hátra.
	var backwards := velocity.x * _facing < -5.0
	var lean := lean_angle * run * (-0.35 if backwards else 1.0)
	_torso.rotation.x = lerpf(_torso.rotation.x, (lean if backwards else maxf(lean, 0.14 if _combat > 0.0 else 0.0)) + 0.016 * _duck + _fidgets.bow(), 1.0 - exp(-10.0 * delta))
	# A falnak nekidől, elrugaszkodáskor pedig hátrahajol tőle.
	var push := sin(PI * clampf(_push_t / 0.24, 0.0, 1.0))
	_torso.rotation.x += (0.03 * _wall_hold * (1.0 - push) - 0.075 * push)
	# Vágás: a törzse hátracsavarodik, aztán az egész teste belefordul a csapásba.
	var swing := _slash_weight()
	if _action == SABRE:
		_torso.rotation.y = twist + swing * _facing * (0.5 if swing < 0.0 else 0.38)
		_torso.rotation.x = lean + swing * (0.14 if swing < 0.0 else 0.26)
		_torso.position.y -= 2.5 * maxf(0.0, swing) * (1.0 - _crouch)
	# Guggolva görnyedt a háta. Lopakodva érkezéskor süllyed, átlépéskor kicsit emelkedik.
	_torso.rotation.x = lerpf(_torso.rotation.x, 0.5 + 0.25 * minf(0.0, swing), minf(1.0, _crouch))
	_torso.position.y -= 1.3 * cos(2.0 * _phase - 1.0) * creep
	_torso.rotation.y -= 0.16 * cos(_phase) * creep
	_torso.rotation.x = lerpf(_torso.rotation.x, 0.12, sitting)
	# Belégzéskor a mellkas előre és felfelé tágul.
	var wide := 1.0 + _squash
	_torso.scale = Vector3(
		wide + breath * 0.3, 1.0 - _squash + breath * 0.7, wide + breath
	)
	# Álló helyzetben lassan áthelyezi a súlyát egyik lábáról a másikra.
	var sway := sin(_time * 1.1) * smoothstep(0.3, 1.5, _idle)
	# Futás közben a súlya mindig a talajon lévő lába fölé kerül.
	var over := cos(_phase - STANCE * PI) * run * float(on_floor)
	_torso.position.x = sway * 1.6 - 1.1 * over
	_torso.rotation.z = -sway * 0.05 + 0.035 * over
	_torso.rotation.y += 0.2 * _shiver(0.04)

	_torso.position.z = 0.0
	if _swim > 0.0:
		_wave = _swim * _motion.trunk()
		_torso.position.z = _motion.shift() * _swim
		var longer := _motion.stretch() * _swim
		_torso.scale *= Vector3(1.0 - longer * 0.5, 1.0 + longer, 1.0 - longer * 0.5)
		_torso.rotation += _wave

	# Sebességváltáskor a fej és a végtagok késve követik a testet.
	var change := velocity - _prev_velocity
	_prev_velocity = velocity
	var kick := _model.basis.inverse() * Vector3(change.x, -change.y, 0) * 0.5
	bag.carry(_torso.basis.inverse() * kick * 2.0, delta)

	var targets := _targets()
	for key: String in targets:
		var target: Vector3 = targets[key]
		var v: Vector3 = _vel[key] - kick
		# Akció közben a kéz, futáskor a fej és a kéz is feszesebben követi a célt.
		var stiff := 900.0 if _action != -1 and key.begins_with("hand") else lerpf(lerpf(260.0, 800.0, run), 800.0 if key != "head" else 340.0, _swim)
		# A szablyás kéz vágáskor pontosan a pályán halad, rugózás nélkül.
		var sword_hand := "hand_l" if _facing > 0.0 else "hand_r"
		if _action == SABRE and key == sword_hand:
			_vel[key] = Vector3.ZERO
			_pos[key] = target
			continue
		if key == sword_hand and _drawn > 0.2 and _drawn < 1.0:
			_pos[key] = _pos[key].lerp(target, 1.0 - exp(-50.0 * delta))
			_vel[key] = Vector3.ZERO
			continue
		if key.begins_with("hand") and _wall_hold > 0.5 and _hand_on_wall(-1.0 if key == "hand_l" else 1.0) > 0.5:
			# A falon tartott keze nem rugózik.
			_pos[key] = _pos[key].lerp(target, 1.0 - exp(-45.0 * delta))
			_vel[key] = Vector3.ZERO
			continue
		if _swim > 0.5 and _action == -1:
			# Úszáskor a mozdulat maga a hullám: a rugók csak szétzilálnák az ütemét.
			_pos[key] = _pos[key].lerp(target, 1.0 - exp(-(55.0 if key.begins_with("foot") else 32.0) * delta))
			_vel[key] = Vector3.ZERO
			continue
		if key.begins_with("foot") and on_floor:
			var step: Vector3 = _pos[key].lerp(target, 1.0 - exp(-40.0 * delta))
			_vel[key] = ((step - _pos[key]) / delta).limit_length(200.0)
			_pos[key] = step
			continue
		# Futáskor a fej nem válik el a rugózó testtől, így nem nyúlik meg a nyaka.
		var slack := lerpf(10.0, 1.5, maxf(run, 0.75 * _swim)) if key == "head" else 10.0
		v += ((target - _pos[key]) * stiff - v * sqrt(stiff) * 1.2) * delta
		var p: Vector3 = target + (_pos[key] + v * delta - target).limit_length(slack)
		_pos[key] = p
		_vel[key] = v
	_fit_space(velocity, delta)
	_swing_ears(velocity, run, delta)
	_swing_scarf(run, delta)
	_pose()


# Úszás közben előredől, és annál gyorsabban tempózik, minél gyorsabban halad.
func _feel_water(delta: float) -> void:
	var player := _body as PlayerController
	var swims := player != null and player.is_swimming()
	_swim = move_toward(_swim, float(swims), delta * (4.0 if swims else 5.0))
	if swims and _swim > 0.5 and _facing != _swam_to and _twirl >= 1.0 and _action == -1 and is_nan(heading) and not at_ease:
		# Oldalváltás: a hossztengelye körül átpördülve kanyarodik vissza.
		_flips = true
		_twirl = 0.0
		_twirl_time = 0.8
		_twirl_way = _facing
	_swam_to = _facing
	_flips = _flips and _twirl < 1.0 and swims
	_side = lerpf(_side, _facing, 1.0 - exp(-7.0 * delta))
	var speed := clampf(_body.velocity.length() / (player.TODO_swim_speed * 0.97 if player != null else 240.0), 0.0, 1.0)
	if _flips:
		# A forduló közben sem áll fel és nem áll meg: végig úszó testhelyzetben marad.
		speed = maxf(speed, 0.85)
	_motion.advance(speed, swims, _twirl >= 1.0 and _action == -1, delta)
	if _motion.pulled:
		get_tree().call_group("water_fx", "pull")
	var way := _body.velocity.limit_length(1.0) * Vector2(1, -1)
	var across := Vector2(-way.y, way.x) * (1.0 if way.x >= 0.0 else -1.0)
	var drift := _motion.drift() * _swim
	_glide_by = _glide_by.lerp(way * drift.x + across * drift.y, 1.0 - exp(-16.0 * delta))
	_bank(swims, speed, delta)
	if swims and _motion.flow > 0.5 and _ends.has("hand_l"):
		# Gyöngysor buborék a húzó keze és a csapó lába nyomában; orsófordulatnál sűrűbb.
		var behind := _body.velocity * 0.35
		for key: String in ["hand_l", "hand_r", "foot_l", "foot_r"]:
			var much := _motion.pulling() * 0.4 if key.begins_with("hand") else 0.1
			if randf() < much + (0.35 if _twirl < 1.0 else 0.0):
				var spot: Vector3 = _model.basis * (_pos[key] as Vector3)
				get_tree().call_group("water_fx", "trail", _body.global_position + Vector2(spot.x, -spot.y), behind)
	# Arra dől, amerre úszik: fölfelé egyenes, oldalra vízszintes, merüléskor fejjel lefelé megy.
	var goal := lerpf(0.28, 0.06 + 0.86 * atan2(absf(_body.velocity.x), -_body.velocity.y), speed)
	if _flips:
		goal = lerpf(goal, 1.2, sin(PI * clampf(_twirl * 1.1, 0.0, 1.0)))
	# Fal előtt felegyenesedik, hogy a feje ne lógjon bele.
	goal *= smoothstep(24.0, 46.0, _space.ahead(_facing))
	if swims:
		# Lágy rugó: a teste ívben fordul be az új irányba, és egy hajszálnyit túllendül.
		_pitch_vel += ((goal - _pitch) * 30.0 - _pitch_vel * 9.6) * delta
		_pitch += _pitch_vel * delta
	else:
		_pitch_vel = 0.0
		_pitch = lerpf(_pitch, 0.0, 1.0 - exp(-11.0 * delta))


# Merüléskor az övéről előveszi és az arcára húzza a maszkot, a partra érve leveszi és elteszi.
# Ha a vízbe ugrik, a DiveSense előre szól, és annyira siet vele, hogy a csobbanáskor már rajta legyen.
func _wear_mask(delta: float) -> void:
	var player := _body as PlayerController
	var dives := false
	var haste := 1.0 / MASK_TIME
	if TODO_has_mask and player != null and not at_ease:
		_dive.watch(player, player.wish())
		dives = player.is_swimming() or player.is_under() or _masked > 0.5 and player.is_wet()
		# Amíg a talajon fut, még átugorhatja a vizet (rönkről rönkre), ezért ott csak az utolsó pillanatban kap hozzá.
		if not dives and _dive.left >= 0.0 and _dive.left < (0.36 if player.is_on_floor() else MASK_TIME):
			dives = true
			haste = maxf(haste, (1.0 - _masked) / maxf(_dive.left - 0.06, delta))
	# Ha mégsem csobban (például rönkre érkezik), nem kapkodja rögtön le.
	_mask_keep = 0.45 if dives else maxf(0.0, _mask_keep - delta)
	_masked = 0.0 if at_ease else move_toward(_masked, float(_mask_keep > 0.0 and _masked > 0.0 or dives), delta * haste)
	_mask.visible = _masked > 0.06
	if not _mask.visible:
		return
	# A víztől nyílik ki a kopoltyúja; kiérve becsukódik.
	_unfurled = clampf(_unfurled + delta / (0.6 if _masked >= 0.9 and player.is_wet() else -0.25), 0.0, 1.0)
	# Gyorsan nyílik, lassan csukódik, és kilégzéskor buborék száll belőle.
	var breath := fmod(_time * (0.42 + 0.25 * _motion.flow), 1.0)
	var open := smoothstep(0.0, 0.18, breath) * smoothstep(0.95, 0.35, breath) * _unfurled
	var shell: ShaderMaterial = _mask.material_override
	var combs: ShaderMaterial = _gills.material_override
	_glide("gills", [shell, shell.next_pass, combs], "gill_breath", open)
	_glide("gill_open", [combs], "gill_open", _unfurled)
	_glide("gill_time", [combs], "gill_time", _time)
	_glide("sweep", [_glass], "sweep", _unfurled)
	_glide("shine", [_glass], "shine", _unfurled * (0.12 + 0.4 * open))
	if open > 0.7 and randf() < 0.3:
		var cheek: Vector3 = _model.basis * (_mask.transform * Vector3(11.0 * signf(_model.basis.x.z + 0.001), -8.0, 5.5))
		get_tree().call_group("water_fx", "trail", _body.global_position + Vector2(cheek.x, -cheek.y), _body.velocity * 0.3 + Vector2(0, -20))


# Hol van épp a maszk: előbb a kezében, aztán az arcán, végül a helyére pattan.
func _pose_mask() -> void:
	if not _mask.visible:
		return
	var held: Vector3 = _pos["hand_l" if _facing < 0.0 else "hand_r"]
	var on := smoothstep(0.38, 0.78, _masked)
	var snap := 1.0 + 0.07 * sin(PI * smoothstep(0.62, 0.95, _masked))
	var size := lerpf(0.3, 1.0, smoothstep(0.05, 0.6, _masked)) * snap
	# A kezében a maszk alját fogja, ezért az arca elé emelve előbb az álla ér a helyére.
	var turn := _head.transform.basis * Basis(Vector3.RIGHT, lerpf(-1.1, 0.0, on))
	var from := held - turn * Vector3(0, -9.0, 11.0) * size
	_mask.transform = Transform3D(turn * size, from.lerp(_head.position, on))


# Mennyire van a szabad keze a maszkkal elfoglalva.
func _mask_hold() -> float:
	return smoothstep(0.0, 0.2, _masked) * smoothstep(0.98, 0.78, _masked)


# Dőlés: a két karja egyszerre húz, ezért egyenes úszásnál alig billen. Kanyarban beledől, és hosszú, nyugodt úszás közben néha átfordul a hossztengelye körül.
func _bank(swims: bool, speed: float, delta: float) -> void:
	var steady := swims and speed > 0.75 and _action == -1 and _combat <= 0.0 and absf(_pitch_vel) < 0.6 and absf(_yaw_vel) < 0.6 and _space.ahead(_facing) > 60.0
	_cruise = _cruise + delta if steady else 0.0
	if _cruise > TODO_twirl_seconds and _twirl >= 1.0:
		_twirl = 0.0
		_twirl_time = 1.35
		_twirl_way = _facing
		_cruise = 0.0
	# Ha közben vágni kezd, gyorsan befejezi a pördülést.
	_twirl = minf(2.0, _twirl + delta / _twirl_time * (2.5 if _action != -1 else 1.0))
	var spin := 0.0
	if _twirl < 1.0:
		# Előbb ellentétes irányba dől egy hajszálnyit, aztán lendül át.
		spin = TAU * smoothstep(0.0 if _flips else 0.12, 0.96, _twirl) - (0.0 if _flips else 0.22) * sin(PI * minf(1.0, _twirl / 0.3))
	var sway := (0.07 * sin(_time * 0.8) + clampf(_pitch_vel * 0.09, -0.3, 0.3)) * _swim
	_roll = sway * _side + spin * _swim * _twirl_way if _swim > 0.0 else 0.0


# Az esőben lassan, a vízben azonnal átázik, aztán csöpögve megszárad. Partra érve megrázza magát, ha épp nem csinál mást.
func _feel_wet(delta: float) -> void:
	var player := _body as PlayerController
	var under := player.water.depth(_body.global_position) if player != null and player.water != null else -INF
	# Derékig vagy fejig ér-e a víz.
	var bath := smoothstep(-26.0, 12.0, under)
	_on_land = 0.0 if bath > 0.0 else _on_land + delta
	if bath > _wet:
		_wet = move_toward(_wet, bath, delta * 2.6)
	elif rained_on > 0.05:
		_wet = move_toward(_wet, maxf(_wet, rained_on), delta * rained_on / TODO_soak_seconds)
	else:
		_wet = move_toward(_wet, 0.0, delta / TODO_dry_seconds)
	# Ennyi ideje van fedél alatt; pár másodperc után, amint megáll, lerázza magáról az esőt.
	_sheltered = _sheltered + delta if at_ease else 0.0
	var out_of_rain := _sheltered > TODO_shake_inside_seconds and _wet > 0.3 and _idle > 0.2
	var ashore := _wet > 0.7 and rained_on < 0.05 and _on_land > 0.8 and _on_land < 60.0 and _idle > 0.7 and not at_ease
	if (out_of_rain or ashore) and _shake > 1.0 and _action == -1:
		_shake = 0.0
		_sheltered = 0.0
	if _shake <= 1.0:
		var before := _shake
		_shake += delta / 0.95
		var power := sin(PI * minf(_shake, 1.0))
		for i in 2:
			_ear_speed[i].x += 9.0 * power * cos(_shake * 40.0) * (1.0 if i == 0 else -1.0)
		if fmod(_shake, 0.12) < fmod(before, 0.12):
			if at_ease:
				_spray.burst(inside_at.origin, inside_at.origin.y - 32.0, int(12.0 * power))
			else:
				_drips.spray(_body.global_position, int(9.0 * power * _wet))
		# Bent a legnagyját lerázza, a parton csak egy részét.
		_wet = maxf(0.0, _wet - (0.75 if at_ease else 0.42) * delta / 0.95)
	_drips.floor_y = _body.global_position.y + 32.0 + _dip if _body.is_on_floor() else INF
	var lake := (_body as PlayerController).water if _body is PlayerController else null
	if lake != null and lake.depth(Vector2(_body.global_position.x, lake.level + 3.0)) > 0.0:
		_drips.floor_y = minf(_drips.floor_y, lake.level)
	if _wet > 0.12 and bath < 0.5:
		# A vízből kilépve ömlik róla, később már csak csöpög.
		var fresh := exp(-_on_land * 1.6) if rained_on < 0.05 else 0.0
		_drips.drip(_body.global_position, _body.velocity, _wet * (5.0 + 34.0 * fresh), delta)
	if absf(_wet - _wet_shown) > 0.004 or (_wet == 0.0 and _wet_shown > 0.0):
		_wet_shown = _wet
		for skin in _skins:
			skin.set_shader_parameter("soaked", _wet)


# Rázkódás ide-oda, amikor megrázza magát (-1..1).
func _shiver(late: float) -> float:
	var power := 1.5 if at_ease else 1.0
	return power * sin((_shake - late) * 40.0) * sin(PI * clampf(_shake, 0.0, 1.0)) if _shake < 1.0 else 0.0


# A teste egyenes aljú doboz, ezért lejtőn csak a sarka ér le. A figura ennyivel lejjebb kerül,
# a patái pedig a lejtőhöz igazodnak.
func _feel_slope(delta: float) -> void:
	var slope := 0.0
	var dip := 0.0
	if _body.is_on_floor():
		var from := _body.global_position
		var query := PhysicsRayQueryParameters2D.create(from, from + Vector2(0, 56), _body.collision_mask, [_body.get_rid()])
		var hit := _body.get_world_2d().direct_space_state.intersect_ray(query)
		if not hit.is_empty() and hit.normal.y < -0.6:
			slope = hit.normal.x / hit.normal.y
			dip = clampf(hit.position.y - from.y - 32.0, 0.0, 20.0)
	var follow := 1.0 - exp(-30.0 * delta)
	_slope = lerpf(_slope, slope, follow)
	_dip = lerpf(_dip, dip, follow)


# Ha nekiment a falnak, ráteszi a tenyerét, és ott tartja, amíg mellette áll.
func _touch_wall(delta: float) -> void:
	var player := _body as PlayerController
	if player == null:
		return
	_push_t += delta
	var side := player.wall_side() if _action == -1 else 0.0
	if side != 0.0:
		_wall_side = side
		_facing = side
		_wall_hand = _body.global_position + Vector2(side * _space.ahead(side), 0)
	var hold := 1.0 if side != 0.0 or _push_t < PUSH_HOLD else 0.0
	hold *= 1.0 - _fidgets.any_weight()
	_wall_hold = move_toward(_wall_hold, hold, delta * (10.0 if hold > _wall_hold else 7.0))


func _on_pushed_off_wall(side: float) -> void:
	_push_t = 0.0
	_wall_side = side
	_wall_hold = 1.0
	_squash_vel += squash_amount * 7.0


# A tenyere helye a falon, a törzshöz képest. Addig marad rajta, ameddig a karja elér.
func _wall_point(side: float) -> Vector3:
	var away := _wall_hand - _body.global_position
	# A kamera felőli karja vízszintesen nyúlik, a másik keze kicsit följebb látszik mögötte.
	var near := side == -_wall_side
	var at := Vector3(away.x - 3.6 * _wall_side, WALL_HAND + (1.0 if near else 4.5) - away.y - _model.position.y, 11.0 if near else -3.0)
	var shoulder: Vector3 = _torso.transform * Vector3(9.0 * side, -2, 0)
	var reach := _model.basis.inverse() * (at - Vector3(_model.position.x, 0, 0)) - shoulder
	return _torso.transform.affine_inverse() * (shoulder + reach.limit_length(ARM_BONE * 2.3))


# Mennyire van ez a keze a falon. Amíg a szablyát húzza elő vagy teszi el, az a keze nem ér rá.
func _hand_on_wall(side: float) -> float:
	var busy := 0.0
	if side == -_facing:
		busy = smoothstep(0.0, 0.15, _drawn) * (1.0 - smoothstep(0.85, 1.0, _drawn))
	return smoothstep(0.0, 1.0, _wall_hold) * (1.0 - busy)


# Alacsony helyen behúzza a fejét. A haja a platformhoz simul, a mozgással ellentétesen
# elhajlik, és kiérve rugózva áll vissza.
func _fit_space(velocity: Vector2, delta: float) -> void:
	_duck = lerpf(_duck, _space.duck() * maxf(0.0, 1.0 - _crouch) * (1.0 - _swim), 1.0 - exp(-20.0 * delta))
	var rub := _space.rubbing()
	var drag := clampf(-velocity.x * 0.03, -7.0, 7.0) * rub
	_hair_vel += ((drag - _hair) * 260.0 - _hair_vel * lerpf(9.0, 22.0, rub)) * delta
	_hair += _hair_vel * delta
	var tight := _space.is_tight()
	# A tincsek egyenként is megmozdulnak, ahogy végigsúrolják.
	var ruffle := 1.1 * rub * minf(1.0, absf(velocity.x) / 120.0) * sin(_body.global_position.x * 0.45)
	var head := [_head.material_override, _head.material_override.next_pass]
	_glide("sway", head, "hair_sway", _hair)
	_glide("ruffle", head, "hair_ruffle", ruffle)
	# Két lépés között a szűkebb hely számít, így a köztes képeken sem lóg bele semmibe.
	var roof := _space.roof.duplicate()
	for i in roof.size():
		roof[i] = minf(roof[i], _roof_before[i]) if _roof_before.size() == roof.size() else roof[i]
	_roof_before = _space.roof.duplicate()
	for skin in _skins:
		skin.set_shader_parameter("confined", tight)
		if tight:
			skin.set_shader_parameter("roof", roof)
			skin.set_shader_parameter("walls", _space.walls)


# A fülek súlyosan, puhán lógnak: a légellenállás lassan hátra- vagy felviszi őket,
# ugráskor és érkezéskor egyet lendülnek, aztán megnyugszanak. A hegyük késve követi a tövüket.
func _swing_ears(velocity: Vector2, run: float, delta: float) -> void:
	var drive: Vector3 = _model.basis.inverse() * Vector3(velocity.x, -velocity.y, 0)
	var jerk := (drive - _ear_drive).limit_length(320.0)
	_ear_drive = drive
	_ear_wind = _ear_wind.lerp(drive, 1.0 - exp(-9.0 * delta))
	var facing := (_yaw if _swim > 0.0 else _model.rotation.y) + _head.rotation.y
	var turned := angle_difference(_ear_turn, facing)
	_ear_turn = facing
	var wind := Vector2(
		-0.12 + clampf(-_ear_wind.y * 0.0007, -0.14, 0.34),
		clampf(_ear_wind.z * 0.001, -0.06, 0.24)
	)
	# Futás közben a lépések ütemére alig láthatóan rugóznak.
	wind.x += 0.05 * sin(2.0 * _phase) * run
	# Bent minden oldalról látszik: mindkét füle ugyanabból az alaphelyzetből mozdul, és csak annyi
	# történik velük, hogy futás közben kicsit megemelkednek.
	var calm := 0.0 if at_ease else 1.0
	for i in 2:
		var side := -1.0 if i == 0 else 1.0
		# A kamera felőli és a túlsó füle nem egyszerre leng, de jobbra és balra nézve ugyanúgy.
		var stiff := 100.0 if side == signf(facing) else 92.0
		var goal := wind
		var low := -0.1
		var droop := -0.34
		if side == _facing and _fidgets.weight(IdleFidgets.Kind.EAR) > 0.0:
			droop = -1.0
		if at_ease:
			goal = Vector2(-0.12 + 0.19 * run, 0.0)
		elif side == signf(facing):
			# A túlsó fül: éppen annyira kerül előre, hogy a hegye kilátsszon a feje mögül.
			goal.y = _peek_angle(absf(facing)) + wind.y * 0.3
			low = -1.15
		else:
			# Ha a fal mellett áll, a füle nem kifelé áll, hanem lecsüng.
			var squeeze := smoothstep(30.0, 21.0, _space.ahead(side))
			goal.x = lerpf(goal.x, -0.85, squeeze)
			droop = minf(droop, lerpf(-0.34, -1.0, squeeze))
		var speed := _ear_speed[i] + Vector2(-jerk.y * 0.0045, jerk.z * 0.004) * calm
		speed.y -= turned * side * 2.0
		speed += ((goal - _ear_angle[i]) * stiff - speed * 12.0) * delta
		_ear_angle[i] += speed * delta
		_ear_speed[i] = _limit_swing(_ear_angle, i, speed, Vector2(droop, low), Vector2(0.42, 0.32) if not at_ease else Vector2(0.12, 0.05))

		var tip := _ear_tip_speed[i]
		tip += ((_ear_angle[i] - _ear_tip[i]) * 70.0 - (tip - speed) * 9.0) * delta
		_ear_tip[i] += tip * delta
		var home := _ear_angle[i]
		_ear_tip_speed[i] = _limit_swing(_ear_tip, i, tip, home - Vector2(0.24, 0.1) * maxf(calm, 0.25), home + Vector2(0.24, 0.14) * maxf(calm, 0.25))
		if side == _facing and _fidgets.kind == IdleFidgets.Kind.EAR:
			# A kezében tartja: lehúzza, elengedéskor pedig a rugó visszalendíti.
			var held := Vector2(-0.5 - 0.26 * _fidgets.ear_pull(), 0.02)
			var grip := 1.0 - exp(-14.0 * delta * _fidgets.weight(IdleFidgets.Kind.EAR))
			_ear_angle[i] = _ear_angle[i].lerp(held, grip)
			_ear_tip[i] = _ear_tip[i].lerp(held, grip)
			_ear_speed[i] = Vector2.ZERO
			_ear_tip_speed[i] = Vector2.ZERO


# A fül hegye a törzshöz képest: ide nyúl, amikor a fülével játszik.
# Ugyanúgy hajlik, mint a shaderben, ezért a keze pontosan a fülén marad.
func _ear_hold_point() -> Vector3:
	var i := 0 if _facing < 0.0 else 1
	var angle := _ear_tip[i] * _facing
	var root := Vector3(8.3 * _facing, 1.5, -3.2)
	var tip := Vector3(16.8 * _facing, -4.6, -5.4)
	var bent := Basis(Vector3.UP, angle.y) * (Basis(Vector3.BACK, angle.x) * (tip - root)) + root
	# Kívülről fogja meg, hogy a keze a füle előtt látsszon.
	var at := _head.transform * bent + Vector3(0.8 * _facing, -0.5, 5.5)
	return _torso.transform.affine_inverse() * at


# Mennyire kell a túlsó fülnek előre vagy hátra állnia, hogy ebből a szögből nézve
# a hegye EAR_PEEK távolságra legyen a fej közepétől (a fej sugara kb. 12).
func _peek_angle(turn: float) -> float:
	var reach := EAR_PEEK - cos(turn) * EAR_ROOT.x + sin(turn) * EAR_ROOT.y
	return clampf(acos(clampf(reach / EAR_LENGTH, -1.0, 1.0)) - turn - EAR_SWEEP, -1.1, 0.1)


# A határon megállítja a lengést, hogy a fül ne forduljon bele a fejbe.
func _limit_swing(angles: Array[Vector2], i: int, speed: Vector2, low: Vector2, high: Vector2) -> Vector2:
	var limited := angles[i].clamp(low, high)
	if limited.x != angles[i].x:
		speed.x *= -0.2
	if limited.y != angles[i].y:
		speed.y *= -0.2
	angles[i] = limited
	return speed


func _animate_dash(delta: float) -> void:
	var player := _body as PlayerController
	if player == null:
		return
	var dashing := player.is_dashing()
	_dash_fx.update(_body.global_position, dashing, signf(player.velocity.x), player.is_on_floor(), delta)
	# Megnyúlik Dash közben, utána rugalmasan visszaáll.
	# Fal előtt nem, hogy ne érjen bele.
	var free := _space.ahead(signf(player.velocity.x)) > 50.0
	var stretch := Vector2(1.35, 0.78) if dashing and free else Vector2.ONE
	_sprite.scale = _sprite.scale.lerp(stretch * VIEW / _pixels, minf(1.0, delta * 22.0))


func _live(velocity: Vector2, on_floor: bool, delta: float) -> void:
	var still := on_floor and absf(velocity.x) < 5.0
	_combat = maxf(0.0, _combat - delta)
	if _action != -1:
		_combat = COMBAT_HOLD
	for enemy: RailEnemy in get_tree().get_nodes_in_group("enemies"):
		if enemy.is_alive() and _body.global_position.distance_to(enemy.global_position) < ALERT_RADIUS:
			_combat = maxf(_combat, 0.5)
	# Harc közben nincs nézelődés, hintázás és kifelé fordulás.
	_idle = _idle + delta if still and _combat <= 0.0 else 0.0
	# Futás közben kifullad, állva lassan megnyugszik.
	var effort := 0.0 if still else 1.0
	_tired = move_toward(_tired, effort, delta * (0.6 if effort > _tired else 0.3))
	_breath_phase += delta * lerpf(2.6, 8.0, _tired)

	_look_timer -= delta
	if _look_timer <= 0.0:
		_look_timer = randf_range(0.9, 2.4)
		_look_target = Vector2(randf_range(-0.6, 0.6), randf_range(-0.2, 0.25))
	var goal := _look_target if _idle > 0.6 else Vector2.ZERO
	_fidgets.update(_idle if _crouch < 0.1 else 0.0, delta)
	_bubble.update(_fidgets.weight(IdleFidgets.Kind.DREAM), _facing, delta)
	goal = _fidgets.look(goal, _facing)
	_look = _look.lerp(gaze if gaze.is_finite() else goal, 1.0 - exp(-7.0 * delta))

	_blink_timer -= delta
	if _blink_timer < -0.12:
		# Néha kettőt pislog egymás után.
		_blink_timer = 0.18 if randf() < 0.2 else randf_range(1.8, 4.0)

	_twitch_timer -= delta
	if _twitch_timer <= 0.0:
		_twitch_timer = randf_range(1.0, 3.0)
		# Fülrándítás: egy kis lökés, a többit a rugó intézi.
		_ear_speed[randi() % 2].x += 3.0 if not at_ease else 1.0

	var change := velocity - _prev_velocity
	var push := Vector3(change.x, -change.y, 0) * 0.35
	_jiggle_vel -= _model.basis.inverse() * push
	_jiggle_vel += (-_jiggle * 320.0 - _jiggle_vel * 9.0) * delta
	_jiggle = (_jiggle + _jiggle_vel * delta).limit_length(3.0)


func _advance_action(delta: float) -> void:
	# Vágáson kívül a hegye lefelé néz, harcban csak egy kicsit emeli meg.
	var rest := -28.0 if _combat > 0.0 else -32.0
	# Guggolva feljebb tartja, hogy a hegye ne érjen a földbe.
	rest = lerpf(rest, 4.0, _crouch)
	rest = _blade_room(rest)
	if _action == SABRE:
		var t := _action_t / TODO_SLASH_TIME
		_sabre_angle = _slash_angle(t, rest)
		if t >= SLASH_FROM and t <= SLASH_FADE:
			_slash_hits(t)
	else:
		_sabre_angle = lerpf(_sabre_angle, rest, 1.0 - exp(-24.0 * delta))
	if _action == -1:
		_redraw_trail()
		return
	_action_t += delta
	if _charging():
		# Feltöltve is fent tartja a kezét, amíg el nem engedik.
		_action_t = minf(_action_t, MagicBurst.CHARGE_TIME - 0.01)
	if _action_t >= (TODO_SLASH_TIME if _action == SABRE else REACH_TIME if _action == REACH else TODO_CAST_TIME):
		_action = -1
	_redraw_trail()


# A csóva és a célzóvonal lapja: csak akkor rajzol újra, ha van rajta valami, vagy épp eltűnt róla.
func _redraw_trail() -> void:
	var busy := _action == SABRE or _aim_preview != Vector2.ZERO
	if busy or _trail_drawn:
		_trail.queue_redraw()
	_trail_drawn = busy


# Úgy tartja a szablyát, hogy a hegye ne érjen se a földbe, se a falba.
func _blade_room(rest: float) -> float:
	var tip := Vector2(4.0 + BLADE_LENGTH, BLADE_CURVE)
	var bow := rad_to_deg(tip.angle())
	var hand: Vector3 = _pos["hand_l" if _facing > 0.0 else "hand_r"]
	if _body.is_on_floor():
		rest = maxf(rest, rad_to_deg(asin(clampf((-26.0 - hand.y) / tip.length(), -1.0, 1.0))) - bow)
	# Fal előtt átfordítja, és a hegyével hátrafelé tartja.
	var room := _space.ahead(_facing) - _facing * (_model.basis * hand).x
	var need := tip.length() * sin(deg_to_rad(turn_angle)) * cos(deg_to_rad(rest + bow))
	_blade_back = room < need + (24.0 if _blade_back else 8.0)
	return 187.0 if _blade_back else rest


# Fegyverváltáskor előhúzza a szablyát a háta mögül, vagy visszateszi.
func _carry_sabre(delta: float) -> void:
	if _action != -1:
		_drawn = 1.0 if _action == SABRE else 0.0
	else:
		# Úszáshoz elteszi a szablyát, hogy mindkét keze szabad legyen.
		_drawn = move_toward(_drawn, float(_slot == SABRE and _swim < 0.5 and not at_ease), delta / DRAW_TIME)
	_sling = lerpf(_sling, _facing, 1.0 - exp(-16.0 * delta))
	var grip := "hand_l" if _facing > 0.0 else "hand_r"
	if grip != _grip:
		_grip = grip
		_swap_from = _sabre.position
		_swap_t = 0.0
	_swap_t = minf(1.0, _swap_t + delta / 0.12)


# A hüvely a törzshöz képest: a hátizsák kamera felőli oldalán, a táska mellett lóg, a markolata a válla mögött.
func _scabbard_place() -> Transform3D:
	# Guggolva (és bent is, ahol minden oldalról látszik) laposabban és lejjebb lóg, hogy a markolata ne a fülénél legyen.
	var low := minf(1.0, _crouch) if not at_ease else 1.0
	var beside := absf(_sling)
	# A vége hátrafelé dől; úszás közben a gerincével párhuzamos.
	var tilt := deg_to_rad(lerpf(30.0 + 24.0 * low, 9.0, _swim))
	var along := Vector3(0.10 * _sling, -cos(tilt), -sin(tilt)).normalized()
	# Forduláskor a táska mögött kerül át a másik oldalára.
	var curve := Vector3(0, 0, -1).slide(along).normalized()
	return Transform3D(Basis(curve.cross(along), curve, along), Vector3(-LambyBag.BESIDE * _sling, lerpf(7.5 - 6.5 * low, 7.0, _swim), lerpf(-14.6 - LambyBag.DEEP, lerpf(-7.5, -12.0, _swim), smoothstep(0.35, 0.9, beside))))


# A szablyás kéz útja: hátranyúl a válla fölött, kirántja, és előrehozza.
func _sabre_hand(side: float, free: Vector3, carried: Vector3) -> Vector3:
	var place := _sheath
	var hilt := place.origin
	# A tok irányában húzza ki, ameddig a karja engedi, csak aztán lendíti át.
	var pulled := hilt - place.basis.z * PULL
	var over := Vector3(20.0 * side, 13.0, 4.0)
	if _drawn < 0.38:
		return _arc(free, Vector3(22.0 * side, 3.0, -7.0), hilt, smoothstep(0.0, 0.38, _drawn))
	if _drawn < 0.55:
		return hilt.lerp(pulled, smoothstep(0.38, 0.55, _drawn))
	if _drawn < 0.75:
		return _arc(pulled, Vector3(24.0 * side, 15.0, -6.0), over, smoothstep(0.55, 0.75, _drawn))
	return _arc(over, Vector3(22.0 * side, 4.0, 10.0), carried, smoothstep(0.75, 1.0, _drawn))


func _arc(a: Vector3, middle: Vector3, b: Vector3, t: float) -> Vector3:
	return a.lerp(middle, t).lerp(middle.lerp(b, t), t)


# A szablya helye: a hüvelyben, kihúzás közben a kezével együtt átfordulva, vagy a kezében.
# A végén kikerüli a figura testét, a földet és a falat.
func _place_sabre() -> void:
	var side := _facing
	var low := -27.0 - _lift if _body.is_on_floor() else -1000.0
	var normal := _model.basis.inverse() * Vector3(-side, 0, 0)
	var wall := Plane(normal, normal.dot(_model.basis.inverse() * Vector3(side * (_space.ahead(side) - 1.0) - _model.position.x, 0, 0)))
	_hang_sheath(low)
	var rest := _sheath
	# Forduláskor a hüvely a testétől kicsit eltávolodva lendül át, ezért rövidebbnek látszik.
	_scabbard.transform = rest.scaled_local(Vector3(1, 1, 0.72 + 0.28 * absf(_sling)))
	_blade.scale = Vector3.ONE
	if _drawn < 0.38:
		_sabre.transform = _torso.transform * _scabbard.transform
		return
	var sheathed := Basis((_torso.basis * rest.basis).orthonormalized())
	var at: Vector3 = _pos[_grip]
	if _drawn < 0.55:
		# Kihúzás közben a penge hátralévő része a tokban van.
		_blade.scale.z = lerpf(1.0, PULL / 48.0, smoothstep(0.38, 0.55, _drawn))
		_sabre.transform = Transform3D(sheathed, at)
		return
	var turn: Basis
	if _drawn < 0.7:
		_blade.scale.z = lerpf(PULL / 48.0, 1.0, smoothstep(0.55, 0.68, _drawn))
		turn = Basis(sheathed.get_rotation_quaternion().slerp(
			_held_basis(170.0).get_rotation_quaternion(), smoothstep(0.55, 0.7, _drawn)))
	else:
		turn = _held_basis(lerpf(170.0, _sabre_angle, smoothstep(0.7, 1.0, _drawn)))
	turn = Basis(turn.get_rotation_quaternion().slerp(_wall_grip().get_rotation_quaternion(), _hand_on_wall(-_facing)))
	var away := Vector3(-_facing, 0, 0)
	if _swap_t < 1.0:
		# Egyik kezéből a másikba a teste előtt adja át.
		at = _swap_from.lerp(at, smoothstep(0.0, 1.0, _swap_t)) + Vector3(0, 0, 17.0 * sin(PI * _swap_t))
		away = Vector3(0, 0, 1)
	_gather_body([_grip])
	# A saját felkarját is kerüli. A kar kívánt helyével számol, nem a szablyához igazítottal:
	# különben a kettő lépésenként oda-vissza lökné egymást, és remegne a keze.
	var shoulder: Vector3 = _torso.transform * Vector3(-9.0 * _facing, -2, 0)
	_guard.add(shoulder, _joint(shoulder, _pos[_grip], ARM_BONE, Vector3(-0.5 * _facing, -0.4, -1)), 4.6)
	_guard.add(_torso.transform * TAIL, _torso.transform * TAIL, 7.0)
	if _drawn > 0.75:
		var back := _torso.transform * _scabbard.transform
		_guard.add(back * Vector3(0, 0, 4), back * Vector3(0, 2.5, 26), 3.8)
		_guard.add(back * Vector3(0, 2.5, 26), back * Vector3(0, 10, 48), 3.8)
	# Az előző kitérésből indul, és abból enged vissza puhán: így nem ugrál két megoldás között.
	_dodge *= 0.7
	_dodge_turn = _dodge_turn.slerp(Quaternion.IDENTITY, 0.3)
	_sabre.transform = _guard.settle(
		Transform3D(Basis(_dodge_turn) * turn, at + _dodge), _blade.scale.z, away, low, wall)
	_dodge = _sabre.position - at
	_dodge_turn = (_sabre.basis.orthonormalized() * turn.orthonormalized().inverse()).get_rotation_quaternion()


# A hüvely a hátán lóg, és elmozdul a karja, a lába, a feje és a haja útjából.
# A farka puha: azt inkább ő tolja arrébb.
func _hang_sheath(low: float) -> void:
	_gather_body([_grip] if _drawn > 0.0 else [])
	var hung := _guard.settle(
		_torso.transform * _scabbard_place(), 1.0, _torso.basis * Vector3(-_sling * 1.6, 0, -1.0 + 0.8 * absf(_sling)).normalized(), low, Plane(Vector3.UP, -1000.0), 1.4)
	hung = _torso.transform.affine_inverse() * hung
	if _swim > 0.0:
		# Úszva a szíj a hátához szorítja: a karcsapások és a lábtempó nem lökdösik.
		hung = Transform3D(hung.basis.orthonormalized(), hung.origin).interpolate_with(_scabbard_place(), _swim)
	# Puhán csúszik a helyére, nem ugrik.
	_sheath = Transform3D(_sheath.basis.orthonormalized(), _sheath.origin).interpolate_with(
		Transform3D(hung.basis.orthonormalized(), hung.origin), 0.35)
	for part: Array in [[Vector3(0, 0, 4), Vector3(0, 2.5, 26)], [Vector3(0, 2.5, 26), Vector3(0, 10, 48)]]:
		_tail.position = SabreGuard.clear_point(_tail.position, _sheath * (part[0] as Vector3), _sheath * (part[1] as Vector3), 9.4)


# A teste és a végtagjai rudakként, a penge vastagságával megnövelve.
func _gather_body(skip: Array) -> void:
	_guard.clear()
	var head := _head.transform
	_guard.add(head * Vector3(0, -1.5, 1.5), head * Vector3(0, 7.0, -1.0), 18.3)
	_guard.add(_torso.transform * Vector3(0, 3.0, 0.5), _torso.transform * Vector3(0, -12.0, 0), 11.4)
	# Tarkó, arc és vállak: ezek állnak ki leginkább.
	_guard.add(head * Vector3(-5.6, 4.5, -8.4), head * Vector3(5.6, 4.5, -8.4), 7.2)
	_guard.add(head * Vector3(-5.0, -0.5, -8.8), head * Vector3(5.0, -0.5, -8.8), 6.9)
	_guard.add(head * Vector3(-4.8, -4.8, 2.8), head * Vector3(4.8, -4.8, 2.8), 12.2)
	_guard.add(_torso.transform * Vector3(-8.4, -1.8, 0), _torso.transform * Vector3(8.4, -1.8, 0), 6.2)
	for ear: float in [-1.0, 1.0]:
		# A fülek töve nem tud kitérni, azt is kerüli.
		_guard.add(head * Vector3(9.0 * ear, 0.5, -3.4), head * Vector3(12.0 * ear, 0.3, -4.4), 6.6)
	for key: String in ["foot_l", "foot_r", "hand_l", "hand_r"]:
		if key in skip or not _bones.has(key):
			continue
		var bones: PackedVector3Array = _bones[key]
		var radius := 6.2 if key.begins_with("foot") else 5.2
		_guard.add(bones[0], bones[1], radius)
		_guard.add(bones[1], bones[2], radius)


# A fülei puhák: a szablya, a markolata és a kezei eltolják őket az útból.
func _push_ears() -> void:
	var rods := []
	var sheath := _torso.transform * _scabbard.transform
	rods.append([sheath * Vector3(0, 0, 4), sheath * Vector3(0, 2, 24), 3.4])
	var held := _sabre.transform
	rods.append([held * Vector3(0, 0, -8), held * Vector3(0, 0, 5), 2.8])
	rods.append([held * Vector3(0, 5, 4.2), held * Vector3(0, -5, 4.2), 1.8])
	if _drawn > 0.38:
		var long := _blade.scale.z
		rods.append([held * Vector3(0, 0, 4), held * Vector3(0, 2.5, 26) if long > 0.99 else held * Vector3(0, 0, 4.0 + 44.0 * long), 1.9])
		if long > 0.99:
			rods.append([held * Vector3(0, 2.5, 26), held * Vector3(0, 10, 48), 1.7])
	for key: String in ["hand_l", "hand_r"]:
		# Amikor a fülével játszik, éppen ő fogja meg.
		if key != _grip and _fidgets.weight(IdleFidgets.Kind.EAR) > 0.0:
			continue
		var bones: PackedVector3Array = _bones[key]
		rods.append([bones[1], bones[2], 3.6])
	for i in 2:
		var side := -1.0 if i == 0 else 1.0
		var near := []
		var center := _head.transform * Vector3(16.0 * side, -2.0, -5.0)
		for rod: Array in rods:
			if Geometry3D.get_closest_point_to_segment(center, rod[0], rod[1]).distance_to(center) < 24.0:
				near.append(rod)
		# Puhán tér vissza, de csak annyira, hogy ne érjen hozzá semmihez.
		var pushed := _ear_push[i]
		for keep: float in [0.78, 0.9, 1.0]:
			_ear_push[i] = pushed * keep
			if near.is_empty() or SabreGuard.ear_free(_head.transform, side, _ear_angle[i] + _ear_push[i], near):
				break
			if keep == 1.0:
				_ear_push[i] = SabreGuard.clear_ear(_head.transform, side, _ear_angle[i] + pushed, pushed, near) - _ear_angle[i]


# A falnak támaszkodva a penge a markából lefelé lóg a fal mentén. Kicsit a néző felé is dől,
# mert egyenesen lefelé a földbe érne.
func _wall_grip() -> Basis:
	var along := Vector3(-0.06 * _wall_side, -0.58, 0.81).normalized()
	var curve := Vector3(-0.75 * _wall_side, 0, 0.55)
	curve = (curve - along * curve.dot(along)).normalized()
	return (_model.basis.inverse() * Basis(curve.cross(along), curve, along)).orthonormalized()


func _held_basis(angle: float) -> Basis:
	return Basis(Vector3.RIGHT, -deg_to_rad(angle))


# Mindenkit eltalál egyszer, akihez a csóva vagy a penge éppen hozzáér, bárhol legyen az íven.
func _slash_hits(t: float) -> void:
	const STEPS := 16
	var span := _slash_span(t)
	var blades: Array[PackedVector2Array] = []
	for i in STEPS + 1:
		blades.append(_blade_at(lerpf(span.x, span.y, i / float(STEPS))))
	# A vízben pezseg a penge nyoma.
	var water := (_body as PlayerController).water if _body is PlayerController else null
	if water != null and water.holds(_body.global_position):
		var fx := get_tree().get_first_node_in_group("water_fx") as WaterFx
		var hilt := _trail.to_global(blades[-1][0])
		var tip := _trail.to_global(blades[-1][1])
		if fx != null:
			fx.blade(hilt, tip, (tip - _trail.to_global(blades[-3][1])) * 60.0)
	for enemy: RailEnemy in get_tree().get_nodes_in_group("enemies"):
		if enemy in _slashed:
			continue
		var at := _trail.to_local(enemy.global_position)
		for blade in blades:
			var near := Geometry2D.get_closest_point_to_segment(at, blade[0], blade[1])
			if near.distance_to(at) <= enemy.reach:
				_slashed.append(enemy)
				enemy.hit()
				break


# A csóva eleje és vége a vágás idejében: a rajz és a sebzés is ezt használja.
func _slash_span(t: float) -> Vector2:
	return Vector2(clampf(t - 0.2, SLASH_FROM, SLASH_TO), clampf(t, SLASH_FROM, SLASH_TO))


# A markolat és a penge hegye a 2D-s figurához képest, a vágás egy adott pillanatában.
func _blade_at(t: float) -> PackedVector2Array:
	var hand: Vector3 = _torso.transform * _slash_hand(t, -_facing, Vector3.ZERO)
	var turn := Basis(Vector3.RIGHT, -deg_to_rad(_slash_angle(t, -30.0)))
	return PackedVector2Array([
		_on_screen(hand), _on_screen(hand + turn * Vector3(0, BLADE_CURVE, 4.0 + BLADE_LENGTH))
	])


func _action_hand(side: float, rest: Vector3) -> Vector3:
	# A kamerához közelebbi kéz fogja a szablyát és lövi a varázslatot.
	if _action == MAGIC:
		# Töltéskor mindkét kéz a magasban, kilövéskor előrecsap.
		if _action_t < MagicBurst.CHARGE_TIME:
			return Vector3(17.0 * side, 22.0 + sin(_time * 40.0), 6.0)
		return Vector3(10.0 * side, 0.0, 22.0)
	if side != -_facing:
		return rest
	if _action == REACH:
		var p := _action_t / REACH_TIME
		var out := smoothstep(0.0, 0.34, p) * (1.0 - smoothstep(0.5, 1.0, p))
		return rest.lerp(Vector3(9.0 * side, 15.0, 25.0), out)
	return _slash_hand(_action_t / TODO_SLASH_TIME, side, rest)


# A vágás szakaszai: nagy kilendítés a fej mögé, egy pillanat megállás,
# villámgyors suhintás előre-le, kifutás, majd vissza alaphelyzetbe.
func _slash_hand(t: float, side: float, rest: Vector3) -> Vector3:
	var back := Vector3(18.0 * side, 10.0, -6.0)
	var top := Vector3(17.0 * side, 11.0, -6.0)
	var through := Vector3(17.0 * side, -6.0, 14.0)
	var low := Vector3(16.0 * side, -10.0, 11.0)
	if t < 0.3:
		return rest.lerp(back, ease(t / 0.3, 0.45))
	if t < 0.42:
		return back.lerp(top, (t - 0.3) / 0.12)
	if t < 0.58:
		# Ívben csap le, nem a vállán keresztül.
		var f := smoothstep(0.0, 1.0, (t - 0.42) / 0.16)
		var bow := Vector3(18.0 * side, 13.0, 15.0)
		return top.lerp(bow, f).lerp(bow.lerp(through, f), f)
	if t < 0.76:
		return through.lerp(low, ease((t - 0.58) / 0.18, 0.4))
	return low.lerp(rest, smoothstep(0.76, 1.0, t))


func _slash_angle(t: float, rest: float) -> float:
	var angle: float
	if t < 0.3:
		angle = lerpf(rest, 150.0, ease(t / 0.3, 0.45))
	elif t < 0.42:
		angle = lerpf(150.0, 162.0, (t - 0.3) / 0.12)
	elif t < 0.58:
		angle = lerpf(162.0, -18.0, smoothstep(0.0, 1.0, (t - 0.42) / 0.16))
	elif t < 0.76:
		angle = lerpf(-18.0, -28.0, ease((t - 0.58) / 0.18, 0.4))
	else:
		angle = lerpf(-28.0, rest, smoothstep(0.76, 1.0, t))
	angle = maxf(angle, lerpf(-90.0, -2.0, _crouch))
	# A vágás íve a célzás magassága felé billen.
	return angle + rad_to_deg(_elevation()) * sin(PI * clampf(t, 0.0, 1.0))


# -1 = teljes kilendítés, 1 = teljes rácsapás, 0 = alaphelyzet.
func _slash_weight() -> float:
	if _action != SABRE:
		return 0.0
	var t := _action_t / TODO_SLASH_TIME
	if t < 0.3:
		return -ease(t / 0.3, 0.45)
	if t < 0.42:
		return -1.0
	if t < 0.58:
		return lerpf(-1.0, 1.0, smoothstep(0.0, 1.0, (t - 0.42) / 0.16))
	return 1.0 - smoothstep(0.72, 1.0, t)


# A modell egy pontja a 2D-s figurához képest, a csóva rajzolásához.
func _on_screen(point: Vector3) -> Vector2:
	var pixel := _camera.unproject_position(_model.to_global(point))
	return (pixel - Vector2.ONE * _pixels * 0.5) * VIEW / _pixels + Vector2(0, -LOOK_UP)


# A célzás szöge a vízszinteshez képest, felfelé pozitív.
func _elevation() -> float:
	return atan2(-_aim.y, absf(_aim.x))


func _draw_trail() -> void:
	# A pöttyös célzóvonal csak a varázslathoz kell, a szablyához nem.
	if _aim_preview != Vector2.ZERO and (_slot == MAGIC or _charging()):
		for i in range(2, 12):
			_trail.draw_circle(_aim_preview * i * 17.0, 2.5, Color(1, 1, 1, 0.75 - i * 0.05))
	if _action == SABRE:
		var t := _action_t / TODO_SLASH_TIME
		if t < SLASH_FROM or t > SLASH_FADE:
			return
		# Félhold alakú csóva, pontosan a penge útján.
		var span := _slash_span(t)
		var alpha := 1.0 - smoothstep(0.62, SLASH_FADE, t)
		const STEPS := 12
		var outer := PackedVector2Array()
		var inner := PackedVector2Array()
		for i in STEPS + 1:
			var f := i / float(STEPS)
			var blade := _blade_at(lerpf(span.x, span.y, f))
			outer.append(blade[1])
			inner.append(blade[0].lerp(blade[1], lerpf(0.95, 0.5, f)))
			# A csóva sem lóg bele a falba.
			outer[i].x = clampf(outer[i].x, _space.walls.x, _space.walls.y)
			inner[i].x = clampf(inner[i].x, _space.walls.x, _space.walls.y)
		for i in STEPS:
			var strength := alpha * (i + 1.0) / STEPS
			_trail.draw_colored_polygon(
				PackedVector2Array([outer[i], outer[i + 1], inner[i + 1]]),
				Color(0.8, 0.9, 1.0, 0.55 * strength))
			_trail.draw_colored_polygon(
				PackedVector2Array([outer[i], inner[i + 1], inner[i]]),
				Color(0.8, 0.9, 1.0, 0.55 * strength))
			_trail.draw_line(outer[i], outer[i + 1], Color(1, 1, 1, strength), 1.5, true)


# Magyar szabja: ívelt penge, egyenes keresztvas pengenyelvekkel, markolatkupak.
func _build_sabre() -> void:
	var steel := _paint(Paint.PLAIN, Color(0.82, 0.86, 0.92), 1.0, 0.55)
	var brass := _paint(Paint.PLAIN, Color(0.86, 0.68, 0.25), 1.0, 0.55)
	var leather := _paint(Paint.PLAIN, Color(0.35, 0.12, 0.1), 1.0, 0.55)
	_model.add_child(_sabre)
	_box(_sabre, Vector3(0, 0, -1), Vector3(2.6, 2.6, 9), leather)
	_box(_sabre, Vector3(0, -1.0, -6.5), Vector3(3.2, 4.2, 2.4), brass)
	_box(_sabre, Vector3(0, 0, 4.2), Vector3(2.4, 11, 1.8), brass)
	_box(_sabre, Vector3(0, 0, 6.5), Vector3(2.8, 1.4, 5), brass)
	_blade = _mesh_node(_sabre, _blade_mesh(), Vector3.ZERO, steel)
	# A hüvely a hátán: bőr, réz torkolat, gyűrű és vasalt vég, a penge ívét követve.
	_torso.add_child(_scabbard)
	_mesh_node(_scabbard, _scabbard_mesh(0.05, 1.03, 1.0), Vector3.ZERO, leather)
	for band: Vector2 in [Vector2(0.03, 0.12), Vector2(0.4, 0.46), Vector2(0.88, 1.05)]:
		_mesh_node(_scabbard, _scabbard_mesh(band.x, band.y, 1.18), Vector3.ZERO, brass)


# Egyetlen, ívelt és hegyes penge.
func _blade_mesh() -> ArrayMesh:
	const STEPS := 16
	var tool := SurfaceTool.new()
	tool.begin(Mesh.PRIMITIVE_TRIANGLES)
	for i in STEPS + 1:
		var f := i / float(STEPS)
		var middle := Vector3(0, BLADE_CURVE * f * f, 4 + BLADE_LENGTH * f)
		var across := Vector3(0, BLADE_LENGTH, -2.0 * BLADE_CURVE * f).normalized()
		var width := 2.1 * sqrt(clampf((1.0 - f) / 0.3, 0.0, 1.0)) + 0.05
		for corner: Vector3 in [across * width, Vector3(0.75, 0, 0), -across * width, Vector3(-0.75, 0, 0)]:
			tool.set_normal(corner.normalized())
			tool.add_vertex(middle + corner * (1.0 if f < 1.0 else 0.1))
	for i in STEPS:
		for k in 4:
			var a := i * 4 + k
			var b := i * 4 + (k + 1) % 4
			for corner: int in [a, b, a + 4, b, b + 4, a + 4]:
				tool.add_index(corner)
	return tool.commit()


# Ívelt, lapított cső a penge körül; from és to a penge hosszának aránya.
func _scabbard_mesh(from: float, to: float, grow: float) -> ArrayMesh:
	const RING := 12
	# Csak annyi gyűrű, amennyi az ívéhez kell: a rövid vasalásokhoz egy is elég.
	var steps := ceili((to - from) * 11.0)
	var tool := SurfaceTool.new()
	tool.begin(Mesh.PRIMITIVE_TRIANGLES)
	for i in steps + 3:
		# Az első és az utolsó gyűrű egy pontba húzódva zárja le a végét.
		var cap := i == 0 or i == steps + 2
		var f := lerpf(from, to, clampf((i - 1) / float(steps), 0.0, 1.0))
		var middle := Vector3(0, BLADE_CURVE * f * f, 4 + BLADE_LENGTH * f)
		var across := Vector3(0, BLADE_LENGTH, -2.0 * BLADE_CURVE * f).normalized()
		var narrow := lerpf(1.0, 0.72, f * f) * grow
		for k in RING:
			var a := TAU * k / RING
			var out := across * cos(a) * 2.9 + Vector3(sin(a) * 1.7, 0, 0)
			var end := Vector3(0, 0, -1.0 if i == 0 else 1.0)
			tool.set_normal(end if cap else (across * cos(a) / 2.9 + Vector3(sin(a) / 1.7, 0, 0)).normalized())
			tool.add_vertex(middle + out * (0.05 if cap else narrow))
	for i in steps + 2:
		# A hosszú bőrtok két vége a réz vasalások belsejében van: az a két zárás sosem látszik.
		if to - from > 0.5 and (i == 0 or i == steps + 1):
			continue
		for k in RING:
			var a := i * RING + k
			var b := i * RING + (k + 1) % RING
			for corner: int in [a, b, a + RING, b, b + RING, a + RING]:
				tool.add_index(corner)
	return tool.commit()


func _box(parent: Node3D, at: Vector3, size: Vector3, mat: Material) -> MeshInstance3D:
	var mesh := BoxMesh.new()
	mesh.size = size
	var node := MeshInstance3D.new()
	node.mesh = mesh
	node.material_override = mat
	node.position = at
	parent.add_child(node)
	return node


func _targets() -> Dictionary:
	var run := clampf(absf(_body.velocity.x) / 260.0, 0.0, 1.0) * maxf(0.0, 1.0 - _crouch)
	var creep := _creep_weight()
	var air := not _body.is_on_floor()
	# A fej a test fölött marad, a dőlést csak kicsit követi.
	var upright := Basis.from_euler(_torso.rotation * Vector3(0.35, 1, 1))
	var t := {"head": _torso.position + upright * Vector3(0, 21.0 * _torso.scale.y - 5.0 * _crouch - 0.25 * _duck, 1.8 + 5.0 * _crouch + 0.2 * _duck)}
	if _swim > 0.0:
		t["head"] = t["head"].lerp(Vector3(0, STAND + 21.0, 1.8 + _motion.head_shift()), _swim * maxf(_motion.flow, 0.8))
	# Lopakodás közben a feje szintben marad, nem bólogat a testével.
	t["head"].y += 0.9 * cos(2.0 * _phase - 1.0) * creep
	for side: float in [-1.0, 1.0]:
		var s := "l" if side < 0.0 else "r"
		var step := _phase + (0.0 if side < 0.0 else PI)
		var foot := Vector3(6.0 * side, -28, 0) + _stride(step, 0 if side < 0.0 else 1) * run
		# Behajlított könyökkel pumpál, mindig az ellenkező lábával együtt.
		var pump := Vector3(16.5 * side, -8, -11).lerp(Vector3(13.0 * side, 1, 14), 0.5 - 0.5 * cos(step) * _steps.pump[0 if side < 0.0 else 1])
		var hand := Vector3(19.0 * side, -12, 0).lerp(pump, run)
		if _combat > 0.0 and run < 0.05:
			# Harcállás: terpesz, egyik láb elöl, a szabad kéz védésben.
			foot = Vector3(9.0 * side, -28.0, -7.0 * side * _facing)
			hand = Vector3(17.0 * side, -3.0, 9.0)
		if air:
			# Felfelé az egyik térdét felhúzza, esés közben a talajért nyúl.
			var rising := clampf(-_body.velocity.y / 300.0, 0.0, 1.0)
			var tucked := Vector3(6.5 * side, -19, 7) if side > 0.0 else Vector3(6.5 * side, -25, -8)
			foot = Vector3(7.0 * side, -26, 3.0 * side).lerp(tucked, rising)
			# Platform alatt összekuporodik: a lábát maga alá húzza.
			foot = foot.lerp(Vector3(7.5 * side, -31.0, 7.0 if side > 0.0 else -4.0), clampf(_duck / 16.0, 0.0, 1.0))
			hand = Vector3(22.0 * side, 4.0 if _body.velocity.y < 0.0 else 10.0, 0.0)
		if _crouch > 0.01 and not air:
			# Guggolás: egyik láb elöl, a másik hátrébb, mindkét keze lent, a teste előtt.
			var low := minf(1.0, _crouch)
			foot = foot.lerp(Vector3(7.0 * side, -28.0, -6.5 * side * _facing), low).lerp(
				Vector3(5.5 * side, -28.0, 0.0) + _creep_step(step), creep)
			var paw := Vector3(13.0 * side, -8.0, 9.0 - 4.5 * cos(step) * creep)
			hand = hand.lerp(paw, low)
		# Rácsapáskor az elülső lábával előrelép.
		var strike := maxf(0.0, _slash_weight())
		if not air and run < 0.3:
			var ahead := 12.0 if side == -_facing else -11.0
			foot = foot.lerp(Vector3(8.0 * side, -28.0, ahead), strike)
		hand = _fidgets.hand(side, hand, _facing)
		if side == _facing:
			hand = hand.lerp(_ear_hold_point(), _fidgets.weight(IdleFidgets.Kind.EAR))
		if _swim > 0.0:
			foot = foot.lerp(_motion.foot(side, _facing, _torso.transform * Vector3(6.0 * side, -12, 0), _trailing()), _swim)
			hand = hand.lerp(_motion.hand(side, _facing), _swim)
		if not air:
			foot.y += _slope * (_model.basis * foot).x
		t["foot_" + s] = foot
		if not air:
			hand.y += sin(_breath_phase - 0.8) * (1.0 - run)
		if _drawn > 0.0 and side == -_facing:
			# A szablyát csípőmagasságban viszi, csak vágáskor emeli fel.
			var carried := Vector3(19.0 * side, -12, 3)
			carried = carried.lerp(Vector3(20.5 * side, -11, lerpf(-3.0, 8.0, 0.5 - 0.5 * cos(step))), run)
			if _combat > 0.0 and run < 0.05:
				carried = Vector3(18.0 * side, -9, 9)
			if air:
				carried = Vector3(21.0 * side, -8, 2)
			if not air:
				carried = carried.lerp(Vector3(19.5 * side, -7.0, 3.0 - 2.0 * cos(step) * creep), minf(1.0, _crouch))
			if not air:
				carried.y += sin(_breath_phase - 0.8) * (1.0 - run)
			if _swim > 0.0:
				# A szablyás keze a teste mellett, kisebb ívben evez.
				var beat := _motion.beat - 0.5 if _motion.flow > 0.5 else _time * 1.5
				carried = carried.lerp(Vector3((19.5 + 1.5 * sin(beat)) * side, -8.5 + 4.5 * cos(beat) * _motion.flow, 1.0 + lerpf(3.0, 5.0, _motion.flow) * cos(beat - 0.8)), _swim)
			hand = _sabre_hand(side, hand, carried)
		if sitting > 0.0:
			# Ülve fölhúzza a térdét, és átkulcsolja.
			foot = foot.lerp(Vector3(5.5 * side, -28.0, 15.5), sitting)
			t["foot_" + s] = foot
			hand = hand.lerp(Vector3(5.2 * side, -9.5 + 1.2 * side, 17.5), sitting)
		if _wall_hold > 0.0:
			hand = hand.lerp(_wall_point(side), _hand_on_wall(side))
		if _action != -1:
			hand = _action_hand(side, hand)
		if _sprawl > 0.0:
			# Elernyedve, széttárt tagokkal.
			hand = hand.lerp(Vector3(21.0 * side, 6.0 + 4.0 * side, -4.0), _sprawl)
			foot = foot.lerp(Vector3(11.0 * side, -27.0, -2.0 - 3.0 * side), _sprawl)
			t["foot_" + s] = foot
		t["hand_" + s] = _torso.transform * hand
		if side == _facing and _masked > 0.0 and _action == -1:
			# Az övétől az arcáig viszi a maszkot.
			var hip := _torso.transform * Vector3(11.0 * side, -11.0, 5.0)
			var chin := _head.transform * Vector3(3.0 * side, -10.5, 13.5)
			t["hand_" + s] = (t["hand_" + s] as Vector3).lerp(hip.lerp(chin, smoothstep(0.1, 0.6, _masked)), _mask_hold())
	return t


# Kanyarban a lába a régi irányban marad le.
func _trailing() -> float:
	return clampf(_pitch_vel * 0.09, -0.35, 0.35)


# Egy láb útja futás közben: rövid elrugaszkodás a talajon, aztán a sarka
# felcsapódik, magas térddel előrelendül, és előrenyúlva érkezik.
const SWING_TIMES: Array[float] = [0.0, 0.24, 0.5, 0.74, 0.92, 1.0]
const SWING_PATH: Array[Vector3] = [
	Vector3(0, 0, -17), Vector3(0, 12, -20), Vector3(0, 16, -4),
	Vector3(0, 13, 13), Vector3(0, 6, 18), Vector3(0, 0, 14),
]


func _creep_step(step: float) -> Vector3:
	# Óvatos lépés: a talpa a földön marad, a végén a sarka megemelkedik, aztán
	# magasra húzott térddel előrelép, és finoman leteszi. A térde sosem egyenesedik ki.
	const REACH := CREEP_LENGTH * CREEP_STANCE * 0.5
	var cycle := fposmod(step, TAU) / TAU
	if cycle < CREEP_STANCE:
		var s := cycle / CREEP_STANCE
		return Vector3(0, 2.0 * smoothstep(0.75, 1.0, s), lerpf(REACH, -REACH, s))
	var t := (cycle - CREEP_STANCE) / (1.0 - CREEP_STANCE)
	return Vector3(0, 2.0 * (1.0 - t) + 6.5 * sin(PI * t), lerpf(-REACH, REACH, smoothstep(0.0, 1.0, t)))


# Mennyire lopakodik éppen: 0 = áll vagy fut, 1 = guggolva megy.
func _creep_weight() -> float:
	return smoothstep(5.0, 60.0, absf(_body.velocity.x)) * minf(1.0, _crouch) * float(_body.is_on_floor())


func _stride(step: float, leg: int) -> Vector3:
	var cycle := fposmod(step, TAU) / TAU
	var from := _steps.landed[leg]
	var pace := 31.0 / _steps.paced[leg]
	if cycle < STANCE:
		# A talajjal együtt halad hátra, bármilyen ütemű a lépés.
		return from + Vector3(0, 0, 14.0 - pace * cycle / STANCE)
	var t := (cycle - STANCE) / (1.0 - STANCE)
	var i := 0
	while i < SWING_TIMES.size() - 2 and t > SWING_TIMES[i + 1]:
		i += 1
	var a := SWING_TIMES[i]
	var b := SWING_TIMES[i + 1]
	var before := maxi(i - 1, 0)
	var after := mini(i + 2, SWING_PATH.size() - 1)
	from.z += 31.0 - pace
	var path := SWING_PATH[i].cubic_interpolate_in_time(
		SWING_PATH[i + 1], SWING_PATH[before], SWING_PATH[after], (t - a) / (b - a),
		b - a, SWING_TIMES[before] - a if before < i else -0.1, SWING_TIMES[after] - a if after > i + 1 else b - a + 0.1
	)
	path.y *= _steps.high[leg]
	return path + from.lerp(_steps.landing[leg], smoothstep(0.0, 1.0, t))


func _pose() -> void:
	var head: Vector3 = _pos["head"]
	_head.position = head
	# Ülve maga elé néz, nem forgatja a fejét.
	_look *= 1.0 - sitting
	# Futás közben az arcát kicsit a néző felé tartja.
	var show := (glance if at_ease else 0.24 * _facing) * clampf(absf(_body.velocity.x) / 260.0, 0.0, 1.0)
	# Úszva a feje nyugodt: előrenéz, a teste alatta hullámzik; kanyarban előbb fordul, mint a teste.
	var chin := -0.78 * minf(_pitch, 1.3) - 0.12 * _swim * minf(_pitch, 1.3) + _swim * (_motion.nod() + clampf(_pitch_vel * 0.12, -0.4, 0.4))
	_head.rotation = Vector3(-_look.y + chin, _look.x - show * (1.0 - _swim) + _swim * clampf(_yaw_vel * 0.07, -0.45, 0.45), _look.x * 0.2 + _fidgets.roll(_facing) + 0.24 * _shiver(0.0))
	var wag := sin(_time * 14.0) * maxf(0.0, sin(_time * 1.7)) * 3.0
	_tail.position = TAIL + Vector3(wag, 0, 0) + _jiggle * 1.5
	_between(_neck, _torso.transform * Vector3(0, 4, 2), head + Vector3(0, -6, -1))
	# A szablyás keze a végére marad: a szablya előbb kikerüli a teste többi részét.
	for key: String in ["foot_l", "foot_r", "hand_r" if _grip == "hand_l" else "hand_l", _grip]:
		var side := -1.0 if key.ends_with("l") else 1.0
		var target: Vector3 = _pos[key]
		if key == _grip:
			_place_sabre()
			if _drawn >= 0.55 and _swap_t >= 1.0:
				target = _sabre.position
		var limb: MeshInstance3D = _limbs[key]
		var end: MeshInstance3D = _ends[key]
		if key.begins_with("foot"):
			var hip: Vector3 = _torso.transform * Vector3(6.0 * side, -12, 0)
			# A lába nem húzódhat fel a testébe: a csípője alatt marad, amennyire a talaj engedi.
			var across := minf(1.0, absf(target.z - hip.z) / 12.0)
			var rise := _slope * (_model.basis * target).x if _body.is_on_floor() else 0.0
			target.y = minf(target.y, maxf(-28.0 + rise if _body.is_on_floor() else -32.0, hip.y - 2.2 - lerpf(8.5, 3.0, across * across)))
			# Ha a láb nem éri el a talajt, a pata elemelkedik: ettől valódi az elrugaszkodás.
			var ankle := hip + (target + Vector3(0, 2.2, 0) - hip).limit_length(LEG_BONE * 2.15)
			target = ankle - Vector3(0, 2.2, 0)
			var knee := _joint(hip, ankle, LEG_BONE, Vector3(0.12 * side, 0, 1))
			# A nadrágszár a gyapjúgallérig ér; úszva kicsit följebb csúszik, hogy látsszon a bokája.
			_bend(limb, hip, knee, ankle - (knee - ankle).normalized() * lerpf(0.4, -0.9, _swim))
			_bones[key] = PackedVector3Array([hip, knee, target])
			# A talajon laposan áll, a levegőben a lábszárral együtt billen.
			var planted := smoothstep(-24.0, -27.0, target.y - rise) if _body.is_on_floor() else 0.0
			var shin := (knee - ankle).normalized()
			var up := shin.lerp(_model.basis.inverse() * Vector3(-_slope, 1, 0).normalized(), lerpf(0.15, 0.0, _swim) + 0.8 * planted)
			# Úszva a passzé a lábszár egyenes folytatása, csak a patája feszül hátra.
			end.transform = Transform3D(_limb_basis(up), target.lerp(ankle - shin * 2.0, _swim))
			_glide(key + "_point", [end.material_override, end.material_override.next_pass], "foot_point", _motion.point(side, _facing, _trailing()) * _swim)
		else:
			var shoulder: Vector3 = _torso.transform * Vector3(9.0 * side, -2, 0)
			var elbow := _joint(shoulder, target, ARM_BONE, Vector3(0.5 * side, -0.4, -1))
			var up := (elbow - target).normalized()
			_bend(limb, shoulder, elbow, target + up * 6.2)
			_bones[key] = PackedVector3Array([shoulder, elbow, target])
			end.transform = Transform3D(_limb_basis(up), target)

	# Állva töltés közben a figura megemelkedik a földről.
	var lifting := _action == MAGIC and _action_t < MagicBurst.CHARGE_TIME and _body.is_on_floor() and absf(_body.velocity.x) < 20.0
	_lift = move_toward(_lift, 7.0 if lifting else 0.0, 0.6)
	_model.position.y = _lift - _dip + _glide_by.y - 15.0 * smoothstep(0.3, 1.0, _sprawl)

	_pose_mask()
	_pose_scarf()
	_push_ears()

	var paint: ShaderMaterial = _head.material_override
	for i in 2:
		# Az első kettő a fül tövének, a második kettő a hegyének a szöge.
		var bend := _ear_tip[i] - _ear_angle[i]
		var shown := _ear_angle[i] + _ear_push[i]
		var angles := Vector4(shown.x, shown.y, bend.x, bend.y)
		if i == 0:
			angles = -angles
		var ear := "ear_left" if i == 0 else "ear_right"
		_glide(ear, [paint, paint.next_pass], ear, angles)
	var blink := sin(PI * clampf(-_blink_timer / 0.12, 0.0, 1.0))
	_glide("blink", [paint], "blink", maxf(maxf(blink, maxf(lids, smoothstep(0.35, 0.8, _sprawl))), _fidgets.eyes_closed()))


# Két sálvég: a középvonaluk pontokból álló lánc. Szárazon súlyuk van, a levegő fékezi őket, futáskor maguktól lobognak hátra,
# megálláskor puhán visszahullanak. Vízben szinte súlytalanok: lapjával alig, élével könnyen szelik a vizet, ezért a sál a
# nyakának útját követi, lassú hullámokban úszik utána, és kiterül.
const SCARF_POINTS := 13
const SCARF_LINK: Array[float] = [2.35, 1.95]
const SCARF_AFLOAT: Array[float] = [3.5, 2.9]


func _swing_scarf(run: float, delta: float) -> void:
	var place := _place_in_space()
	var wet := float(_body is PlayerController and (_body as PlayerController).is_wet())
	_afloat = move_toward(_afloat, wet * _swim, delta * 1.6)
	var frame := place * Transform3D(_model.basis, _model.position)
	var back := frame.basis * Vector3(0, -0.55, -0.83)
	var head: Vector3 = frame * (_pos["head"] + Vector3(0, 2, 0))
	const PARTS := 2
	var step := delta / PARTS
	for tail in 2:
		var link := lerpf(SCARF_LINK[tail], SCARF_AFLOAT[tail], _afloat)
		# Úszva a néző felőli válla fölött lép ki, hogy a hüvely ne takarja el.
		var from := Vector3(-5.0 + 3.5 * tail, 1.5, -5.0).lerp(Vector3((-6.5 + 3.5 * tail) * _side, 3.0, -5.5), _afloat)
		var root := frame * (_torso.transform * from)
		if _scarf_now.size() <= tail or _scarf_now[tail][0].distance_to(root) > 80.0:
			# Induláskor és áthelyezéskor nyugodtan lóg.
			var line := PackedVector3Array()
			for i in SCARF_POINTS:
				line.append(root + (back * minf(i, 3) + Vector3.DOWN * maxf(0.0, i - 3)) * link)
			if _scarf_now.size() <= tail:
				_scarf_now.append(line)
				_scarf_was.append(line.duplicate())
				_scarf_flat.append(PackedVector3Array())
			else:
				_scarf_now[tail] = line
				_scarf_was[tail] = line.duplicate()
			_scarf_flat[tail].clear()
		var now := _scarf_now[tail]
		var was := _scarf_was[tail]
		var start := now[0]
		for part in PARTS:
			for i in range(1, SCARF_POINTS):
				var f := i / (SCARF_POINTS - 1.0)
				var speed := (now[i] - was[i]) / step
				if _afloat < 1.0:
					# Álló helyzetben alig érezhető szellő, futás közben lágy hullám fut végig rajta.
					var air := breeze * (1.0 + 0.5 * sin(_time * 3.1 - i * 0.5 + tail * 2.0)) + Vector3(0, sin(_time * 5.3 - i * 0.7 + tail) * breeze.length() * 0.4, 0) + Vector3(sin(_time * 1.3 + tail) * 7.0, 0, 0) + Vector3(0.3, 1, 0.5) * (
						sin(_time * 9.0 - i * 0.45 + tail * 1.7) * 60.0 * f * run * (1.0 - _swim))
					# Függőlegesen kevésbé kap bele a szél, így eséskor nem csapódik az arcába.
					var dry := speed + Vector3(0, -520.0 + 480.0 * wet, 0) * step
					dry += (air - dry) * Vector3(1, 0.45, 1) * minf(1.0, (9.0 - 3.0 * tail) * (1.0 - 0.4 * wet) * step)
					speed = dry.lerp(_float_speed(speed, now, i, tail, step), _afloat)
				else:
					speed = _float_speed(speed, now, i, tail, step)
				was[i] = now[i]
				now[i] += speed.limit_length(900.0) * step
			now[0] = start.lerp(root, (part + 1.0) / PARTS)
			# A szövet hajlékonyabb egy kötélnél: vízben szűkebb ívekbe is behajlik.
			var stiff := lerpf(1.92, 1.72, _afloat)
			for pass_ in 8:
				now[1] = now[1].lerp(now[0] + back * link, lerpf(0.35, 0.16, _afloat))
				for i in range(2, SCARF_POINTS):
					# Nem törik meg élesen: a másodszomszédok nem kerülhetnek túl közel.
					var bend := now[i] - now[i - 2]
					var short := link * stiff - bend.length()
					if short > 0.0:
						var push := bend.normalized() * short * 0.5
						now[i] += push
						if i > 2:
							now[i - 2] -= push
				for i in range(1, SCARF_POINTS):
					var gap := now[i] - now[i - 1]
					var fix := gap.normalized() * (gap.length() - link)
					if i == 1:
						now[i] -= fix
					else:
						now[i] -= fix * 0.5
						now[i - 1] += fix * 0.5
			var inverse := frame.affine_inverse()
			var rods := _scarf_rods(frame)
			var ground := place.origin.y - 29.0 - _dip if _body.is_on_floor() else -INF
			for i in range(1, SCARF_POINTS):
				now[i].y = maxf(now[i].y, ground)
				for rod: PackedVector3Array in rods:
					now[i] = SabreGuard.clear_point(now[i], rod[0], rod[1], 4.6)
				# Nem megy át a testén és a fején, és forduláskor a háta mögé simul.
				var out := now[i] - head
				if out.length() < 17.0:
					now[i] = head + out.normalized() * 17.0
				var local := inverse * now[i] - _torso.position
				var ring := Vector2(local.x, local.z)
				if local.y < 4.0 and local.y > -18.0 and ring.length() < 10.0:
					ring = ring.normalized() * 10.0 if ring.length() > 0.01 else Vector2(0, -10)
				if ring.y > -7.0:
					ring.y = lerpf(ring.y, -7.0, minf(1.0, 14.0 * step))
				now[i] = frame * (Vector3(ring.x, local.y, ring.y) + _torso.position)
			now[0] = start.lerp(root, (part + 1.0) / PARTS)
		_scarf_now[tail] = now
		_scarf_was[tail] = was
		_turn_scarf(tail, frame, delta)


# Egy pont sebessége a vízben: a víz lassan örvénylik, a sál lapjára merőlegesen erősen visz, hosszában alig fog.
func _float_speed(speed: Vector3, line: PackedVector3Array, i: int, tail: int, step: float) -> Vector3:
	var f := i / (SCARF_POINTS - 1.0)
	var axis := (line[i] - line[i - 1]).normalized()
	var at := line[i]
	var swirl := Vector3(sin(_time * 0.9 + at.y * 0.05 + tail), sin(_time * 1.2 + at.x * 0.045 + tail * 2.0), 0.7 * sin(_time * 0.8 + at.x * 0.03)) * 13.0 * f
	# A teste mögött leváló örvények hullámot küldenek végig rajta.
	var water := swirl + Vector3(-axis.y, axis.x, 0.25 * sin(_time + tail)) * _motion.scarf(i, tail) * f
	var beside := speed - water
	var along := axis * beside.dot(axis)
	return water + along * exp(-2.4 * step) + (beside - along) * exp(-12.0 * step) + Vector3(0, 9.0 * step, 0)


# Merre néz a szövet lapja: a nyakánál a testéhez igazodik, lejjebb egyre később fordul utána, ezért pördüléskor megcsavarodik.
func _turn_scarf(tail: int, frame: Transform3D, delta: float) -> void:
	var line := _scarf_now[tail]
	var flat := _scarf_flat[tail]
	var fresh := flat.is_empty()
	if fresh:
		flat.resize(SCARF_POINTS)
	var rate := 1.0 - exp(-lerpf(40.0, 11.0, _afloat) * delta)
	var lead := frame.basis.x
	for i in SCARF_POINTS:
		var axis := (line[mini(i + 1, SCARF_POINTS - 1)] - line[maxi(i - 1, 0)]).normalized()
		var want := axis.cross(lead) if i == 0 else flat[i - 1]
		want = (want - axis * want.dot(axis)).normalized()
		var now := want if fresh or i == 0 else flat[i].lerp(want, rate)
		now -= axis * now.dot(axis)
		flat[i] = now.normalized() if now.length_squared() > 0.02 else want
	_scarf_flat[tail] = flat


# Hol áll a térben (y fölfelé). Bent a szoba mozgatja, ezért onnan jön a helye és az iránya.
func _place_in_space() -> Transform3D:
	return inside_at if at_ease else Transform3D(Basis.IDENTITY, Vector3(_body.global_position.x, -_body.global_position.y, depth))


# A szablya és a hüvelye a pályán: a sál ezeken sem mehet át.
func _scarf_rods(frame: Transform3D) -> Array[PackedVector3Array]:
	var rods: Array[PackedVector3Array] = []
	var sheath := frame * _torso.transform * _scabbard.transform
	rods.append(PackedVector3Array([sheath * Vector3(0, 0, -7), sheath * Vector3(0, 2.5, 26)]))
	rods.append(PackedVector3Array([sheath * Vector3(0, 2.5, 26), sheath * Vector3(0, 10, 49)]))
	rods.append(bag.rod(frame * _torso.transform))
	if _drawn > 0.6:
		var held := frame * _sabre.transform
		rods.append(PackedVector3Array([held * Vector3(0, 0, -7), held * Vector3(0, 2.5, 26)]))
		rods.append(PackedVector3Array([held * Vector3(0, 2.5, 26), held * Vector3(0, 10, 48)]))
	return rods


# A sál helye a figurához képest, ebben a lépésben. Vízben a szövet hosszában lassan ide-oda csavarodik.
func _pose_scarf() -> void:
	var inverse := (_place_in_space() * Transform3D(_model.basis, _model.position)).affine_inverse()
	_scarf_from = _scarf_to
	_scarf_flat_from = _scarf_flat_to
	_scarf_to = []
	_scarf_flat_to = []
	var run := clampf(absf(_body.velocity.x) / 260.0, 0.0, 1.0) * (1.0 - _swim)
	for tail in _scarf_now.size():
		var line := inverse * _scarf_now[tail]
		var flat := PackedVector3Array()
		for i in SCARF_POINTS:
			var f := i / (SCARF_POINTS - 1.0)
			var axis := (line[mini(i + 1, SCARF_POINTS - 1)] - line[maxi(i - 1, 0)]).normalized()
			var twist := lerpf(0.16 * run * sin(_time * 7.0 - i * 0.5), 0.85 * sin(_time * 1.25 - i * 0.3 + tail * 2.1), _afloat) * f
			flat.append((inverse.basis * _scarf_flat[tail][i]).rotated(axis, twist))
		_scarf_to.append(line)
		_scarf_flat_to.append(flat)
	if _scarf_from.size() != _scarf_to.size():
		_scarf_from = _scarf_to
		_scarf_flat_from = _scarf_flat_to
	var wave := lerpf(0.12 + 0.35 * run, 0.75, _afloat)
	for tail in _scarf_skins.size():
		var skins := [_scarf_skins[tail], _scarf_skins[tail].next_pass]
		_glide("scarf_wave%d" % tail, skins, "cloth_wave", wave)
		_glide("scarf_wide%d" % tail, skins, "cloth_wide", lerpf(0.86, 1.12, _afloat))
		_glide("scarf_phase%d" % tail, skins, "cloth_phase", _time * lerpf(lerpf(1.6, 9.0, run), 3.4, _afloat))


# A két fizikai lépés közti helye; az alakját a shader számolja ki belőle.
func _draw_scarf(part: float) -> void:
	for tail in mini(_scarf_to.size(), _scarf_skins.size()):
		var line := _scarf_to[tail].duplicate()
		var flat := _scarf_flat_to[tail].duplicate()
		for i in SCARF_POINTS:
			line[i] = _scarf_from[tail][i].lerp(line[i], part)
			flat[i] = _scarf_flat_from[tail][i].lerp(flat[i], part)
		for skin: ShaderMaterial in [_scarf_skins[tail], _scarf_skins[tail].next_pass]:
			skin.set_shader_parameter("cloth_line", line)
			skin.set_shader_parameter("cloth_across", flat)


# Vékony, széles csík, a végén rojtokkal. Csak a helyüket jelöli ki (UV, UV2), az alakját a lamby_cloth.gdshaderinc adja.
func _scarf_strip() -> ArrayMesh:
	const ROWS := 20
	const COLUMNS := 9
	const TASSELS := 6
	var tool := SurfaceTool.new()
	tool.begin(Mesh.PRIMITIVE_TRIANGLES)
	var ring: Array[Vector3] = []
	for k in COLUMNS:
		ring.append(Vector3(lerpf(-0.97, 0.97, k / (COLUMNS - 1.0)), 1, 0))
	ring.append(Vector3(1, 0, 1))
	for k in COLUMNS:
		ring.append(Vector3(lerpf(0.97, -0.97, k / (COLUMNS - 1.0)), -1, 0))
	ring.append(Vector3(-1, 0, -1))
	var rows: Array[Array] = []
	for row in ROWS + 1:
		rows.append(ring.map(func(one: Vector3) -> Array: return [Vector2(row / float(ROWS), one.x), Vector2(one.y, one.z)]))
	var count := _strip_rows(tool, rows, 0)
	for k in TASSELS:
		var middle := lerpf(-0.86, 0.86, k / (TASSELS - 1.0))
		var strand: Array[Array] = []
		for row in 3:
			var thin := 0.085 * (1.0 - 0.45 * row / 2.0)
			var far := 0.985 + 0.075 * row
			strand.append([[Vector2(far, middle - thin), Vector2(0, -1)], [Vector2(far, middle), Vector2(1, 0)],
					[Vector2(far, middle + thin), Vector2(0, 1)], [Vector2(far, middle), Vector2(-1, 0)]])
		count = _strip_rows(tool, strand, count)
	var mesh := tool.commit()
	# A shader mozgatja a csúcsokat, ezért a látható tartományt kézzel adjuk meg.
	mesh.custom_aabb = AABB(Vector3.ONE * -90.0, Vector3.ONE * 180.0)
	return mesh


# Egymás utáni gyűrűk összekötve és két végükön lezárva. Visszaadja, hány csúcs van már a hálóban.
func _strip_rows(tool: SurfaceTool, rows: Array[Array], first: int) -> int:
	var ring: int = rows[0].size()
	for row: Array in rows:
		for one: Array in row:
			tool.set_uv(one[0])
			tool.set_uv2(one[1])
			tool.set_normal(Vector3.UP)
			tool.add_vertex(Vector3.ZERO)
	for row in rows.size() - 1:
		for k in ring:
			var a := first + row * ring + k
			var b := first + row * ring + (k + 1) % ring
			for corner: int in [a, a + ring, b, b, a + ring, b + ring]:
				tool.add_index(corner)
	var last := first + (rows.size() - 1) * ring
	for k in range(1, ring - 1):
		for corner: int in [first, first + k, first + k + 1, last, last + k + 1, last + k]:
			tool.add_index(corner)
	return last + ring


# Függőleges tengelye az "up" irány, az eleje előrefelé marad.
func _limb_basis(up: Vector3) -> Basis:
	var y := up.normalized()
	var z := Vector3.RIGHT.cross(y).normalized()
	return Basis(y.cross(z), y, z)


# Kétcsontos végtag: hol van a térd vagy a könyök, ha a két vége adott.
func _joint(from: Vector3, to: Vector3, bone: float, pole: Vector3) -> Vector3:
	var axis := to - from
	var half := axis.length() * 0.5
	var direction := axis.normalized()
	var out := (pole - direction * pole.dot(direction)).normalized()
	return from + axis * 0.5 + out * sqrt(maxf(0.0, bone * bone - half * half))


func _bend(limb: MeshInstance3D, from: Vector3, joint: Vector3, to: Vector3) -> void:
	var mat: ShaderMaterial = limb.material_override
	var key := str(limb.get_instance_id())
	_glide(key + "a", [mat, mat.next_pass], "limb_from", from)
	_glide(key + "b", [mat, mat.next_pass], "limb_joint", joint)
	_glide(key + "c", [mat, mat.next_pass], "limb_to", to)


func _limb(radius: Vector2, mat: ShaderMaterial) -> MeshInstance3D:
	mat.set_shader_parameter("limb_radius", radius)
	var outline: ShaderMaterial = mat.next_pass
	outline.set_shader_parameter("limb_radius", radius)
	outline.set_shader_parameter("limb", true)
	return _mesh_node(_model, _limb_mesh(), Vector3.ZERO, mat)


# Lekerekített végű egységcső; a hajlítást a shader végzi.
func _limb_mesh() -> ArrayMesh:
	const SIDES := 12
	const CAP := 2
	# A hajlatnál sűrűbb, máshol elég a ritka.
	const AT: Array[float] = [0.0, 0.15, 0.3, 0.4, 0.5, 0.6, 0.7, 0.85, 1.0]
	var tool := SurfaceTool.new()
	tool.begin(Mesh.PRIMITIVE_TRIANGLES)
	var rows := AT.size() + 2 * CAP
	for row in rows:
		var t := AT[clampi(row - CAP, 0, AT.size() - 1)]
		var over := (row - CAP if row < CAP else maxi(0, row - CAP - AT.size() + 1)) / float(CAP)
		var cap := sin(over * PI / 2.0)
		var width := cos(over * PI / 2.0)
		for k in SIDES + 1:
			var a := TAU * k / SIDES
			tool.set_uv(Vector2(t, cap))
			tool.set_normal(Vector3(cos(a), 0, sin(a)))
			tool.add_vertex(Vector3(cos(a) * width, 0, sin(a) * width))
	for row in rows - 1:
		for k in SIDES:
			var a := row * (SIDES + 1) + k
			var b := a + SIDES + 1
			# A két hegy egyetlen pont: ott a négyszög egyik fele elfajult, azt kihagyja.
			if row > 0:
				for corner: int in [a, b, a + 1]:
					tool.add_index(corner)
			if row < rows - 2:
				for corner: int in [a + 1, b, b + 1]:
					tool.add_index(corner)
	var mesh := tool.commit()
	# A shader mozgatja a csúcsokat, ezért a látható tartományt kézzel adjuk meg.
	mesh.custom_aabb = AABB(Vector3.ONE * -80.0, Vector3.ONE * 160.0)
	return mesh


func _between(limb: MeshInstance3D, from: Vector3, to: Vector3) -> void:
	var axis := to - from
	var length := maxf(axis.length(), 0.1)
	(limb.mesh as CapsuleMesh).height = length + 2.0 * (limb.mesh as CapsuleMesh).radius
	limb.transform = Transform3D(_limb_basis(-axis), (from + to) * 0.5)


func _capsule(radius: float, mat: Material) -> MeshInstance3D:
	var mesh := CapsuleMesh.new()
	mesh.radius = radius
	mesh.radial_segments = 10
	mesh.rings = 1
	var node := MeshInstance3D.new()
	node.mesh = mesh
	node.material_override = mat
	_model.add_child(node)
	return node


func _paint(part: Paint, plain := Color(0.8, 0.78, 0.76), side := 1.0, line := 0.9) -> ShaderMaterial:
	var mat := ShaderMaterial.new()
	mat.shader = PAINT
	mat.set_shader_parameter("part", part)
	mat.set_shader_parameter("plain", plain)
	mat.set_shader_parameter("side", side)
	mat.next_pass = _outline(line)
	_skins.append(mat)
	return mat


func _outline(width: float) -> ShaderMaterial:
	var mat := ShaderMaterial.new()
	mat.shader = OUTLINE
	mat.set_shader_parameter("width", width)
	_skins.append(mat)
	return mat
