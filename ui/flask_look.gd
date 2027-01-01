class_name FlaskLook
extends TextureRect
## A kuprit flaska a gyógyítás gombon: kifúrt kristály, benne vér, három telítettségi fokozattal (és üresen).
## A vér úgy lötyög, ahogy a valódi egy ekkora üvegben: a felszíne a gyorsulásra megdől, leng, és a saját súrlódásától nyugszik el.

const FULL := preload("res://assets/ui/flaska_tele.png")
const BARE := preload("res://assets/ui/flaska_ures.png")
const SHEET := preload("res://assets/ui/flaska_felszin.png")
const DEPTHS := preload("res://assets/ui/flaska_terkep.png")
const LOOK := preload("res://shaders/flask.gdshader")
const HALO := preload("res://shaders/flask_glow.gdshader")

# A vér felszínének magassága fokozatonként: üres (egy csepp marad az alján), egy, kettő, tele.
const SURFACES: Array[float] = [-0.60, -0.34, -0.11, 0.20]
const BOTTOM := -0.68

# A valódi vér (37 °C): sűrűség kg/m³, belső súrlódás Pa·s. Forrás: docs/DOKUMENTACIO.md.
const DENSITY := 1064.0
const VISCOSITY := 0.00335
# Lassú mozgásnál a vörösvértestek összetapadnak, és a vér ennyiszer sűrűbben folyik; ettől nyugszik el hamar.
const THICKENING := 9.0
const GRAVITY := 9.81
# A szűk, szögletes üregben a falak is fékezik: ennyivel gyorsabban csitul (1/mp).
const CORK := 2.2
# Az üreg sugara méterben (tenyérnyi flaska), és ugyanez a képen mért egységben.
const RADIUS := 0.045
const DRAWN_RADIUS := 0.365
# Hengeres edényben a két legerősebb lengés alakszáma: billenés, illetve közép és szél.
const TILTING := 1.841
const HEAVING := 3.832
# Lamby mozgásából ennyi méter egy képpont.
const PIXEL := 0.01

var _look := ShaderMaterial.new()
var _halo := ShaderMaterial.new()
var _stage := 3
var _surface := SURFACES[3]
var _lean := 0.0
var _lean_speed := 0.0
var _heave := 0.0
var _heave_speed := 0.0
var _ripple := 0.0
var _flash := 0.0
var _film := 0.0
var _film_top := SURFACES[3]
# 0..1: mennyire izzik. Csak telve ég teljes fénnyel.
var _glow := 1.0
# Lamby gyorsulása g-ben, simítva.
var _push := Vector2.ZERO
var _velocity := Vector2.ZERO


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	texture = FULL
	expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	_look.shader = LOOK
	_look.set_shader_parameter("empty_look", BARE)
	_look.set_shader_parameter("sheet_look", SHEET)
	_look.set_shader_parameter("depths", DEPTHS)
	material = _look
	# A fényudvar nagyobb a flaskánál, és mögötte ég.
	var halo := ColorRect.new()
	halo.mouse_filter = Control.MOUSE_FILTER_IGNORE
	halo.show_behind_parent = true
	_halo.shader = HALO
	halo.material = _halo
	add_child(halo)
	halo.size = size * Vector2(1.9, 1.6)
	halo.position = (size - halo.size) * 0.5
	pivot_offset = size * Vector2(0.5, 0.6)
	_show()
	set_process(false)


## Hány töltet van benne (0–3).
func show_stage(stage: int) -> void:
	stage = clampi(stage, 0, SURFACES.size() - 1)
	if stage == _stage:
		return
	if stage < _stage:
		# Kortyol belőle: fölkavarodik, és a falon vékony hártya marad.
		_film = 1.0
		_film_top = _surface
		_lean_speed += 0.5
		_ripple = 0.5
	else:
		_heave_speed += 0.16
		_ripple = maxf(_ripple, 0.3)
	_stage = stage
	set_process(true)


func stage() -> int:
	return _stage


## Új töltet lett kész.
func flare() -> void:
	_flash = 1.0
	set_process(true)


## Lamby sebessége (képpont/mp): ahogy indul, megáll, ugrik vagy földet ér, a vér megindul a flaskában.
func carry(velocity: Vector2, delta: float) -> void:
	if delta <= 0.0:
		return
	var push := (velocity - _velocity) * PIXEL / delta / GRAVITY
	_velocity = velocity
	_push = _push.lerp(push, 1.0 - exp(-delta * 22.0))
	if _push.length_squared() > 0.0004:
		set_process(true)


## Egy lengésforma körfrekvenciája (rad/mp) és csillapodása (1/mp) adott vérmélységnél (m).
static func slosh(shape: float, depth: float, pace := 10.0) -> Vector2:
	var k := shape / RADIUS
	var omega := sqrt(GRAVITY * k * tanh(k * maxf(depth, 0.002)))
	# A fal mentén ilyen vastag rétegben súrlódik a folyadék; minél sűrűbben folyik, annál hamarabb áll meg.
	var thick := VISCOSITY * (1.0 + THICKENING / (1.0 + absf(pace) * 2.5))
	var skin := sqrt(2.0 * thick / DENSITY / omega)
	return Vector2(omega, omega * skin / (2.0 * RADIUS) * (1.0 + 2.0 * shape / 1.841 * 0.8) + CORK)


func _process(delta: float) -> void:
	delta = minf(delta, 1.0 / 30.0)
	var goal := SURFACES[_stage]
	_surface = lerpf(_surface, goal, 1.0 - exp(-delta * 3.4))
	var depth := (_surface - BOTTOM) * RADIUS / DRAWN_RADIUS
	var tilt := slosh(TILTING, depth, _lean_speed)
	var swell := slosh(HEAVING, depth, _heave_speed * 6.0)
	# Nagy lökésnél sem csap ki: a dőlés egy határhoz simul.
	var lean_goal := -0.15 * tanh(_push.x * 0.30)
	var heave_goal := 0.014 * tanh(_push.y * 0.3)
	for i in 4:
		var step := delta / 4.0
		_lean_speed += ((lean_goal - _lean) * tilt.x * tilt.x - _lean_speed * 2.0 * tilt.y) * step
		_lean += _lean_speed * step
		_heave_speed += ((heave_goal - _heave) * swell.x * swell.x - _heave_speed * 2.0 * swell.y) * step
		_heave += _heave_speed * step
	_lean = clampf(_lean, -0.24, 0.24)
	_heave = clampf(_heave, -0.02, 0.02)
	_push = _push.lerp(Vector2.ZERO, 1.0 - exp(-delta * 6.0))
	_ripple = maxf(move_toward(_ripple, 0.0, delta * 0.9), minf(absf(_lean_speed) * 0.03, 0.25))
	_flash = move_toward(_flash, 0.0, delta * 1.6)
	_film = move_toward(_film, 0.0, delta * 0.28)
	var wanted := 1.0 if _stage == SURFACES.size() - 1 else 0.10 * _stage
	_glow = move_toward(_glow, wanted, delta * 1.1)
	scale = Vector2.ONE * (1.0 + 0.07 * _flash * _flash)
	var still := absf(goal - _surface) < 0.0005 and absf(_lean) + absf(_heave) * 8.0 < 0.002 and absf(_lean_speed) + absf(_heave_speed) < 0.02
	if still and _flash == 0.0 and _film == 0.0 and _glow == wanted and _push.length_squared() < 0.0004:
		_surface = goal
		_lean = 0.0
		_heave = 0.0
		_ripple = 0.0
		set_process(false)
	_show()


func _show() -> void:
	_look.set_shader_parameter("surface", _surface)
	_look.set_shader_parameter("lean", _lean)
	_look.set_shader_parameter("heave", _heave)
	_look.set_shader_parameter("ripple", _ripple)
	_look.set_shader_parameter("film", _film)
	_look.set_shader_parameter("film_top", _film_top)
	_look.set_shader_parameter("level", clampf(inverse_lerp(SURFACES[0], SURFACES[3], _surface), 0.0, 1.0))
	_look.set_shader_parameter("flash", _flash * _flash)
	_look.set_shader_parameter("glow", _glow)
	_halo.set_shader_parameter("power", _glow)
