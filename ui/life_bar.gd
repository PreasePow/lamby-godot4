class_name LifeBar
extends ColorRect
## Az életcsík rajza a szülő ProgressBar fölött, a végén a pajzzsal. Az értéket onnan veszi, számot nem ír ki.
## A vér folyadékként mozog: a széle csillapított rugón jár, így sérüléskor visszarántja magát, túllendül és lötyög, gyógyuláskor
## lökésekben áramlik be balról. A szélén kilenc pont hullámot vet, és ahonnan elfogyott, ott az üvegen lecsorgó hártya marad.

const LOOK := preload("res://shaders/life_bar.gdshader")
# Ennyi élet jut egy osztásra; a pajzs ennyi osztásnyi; ennyivel nagyobb a rajz a csíknál.
@export var step := 50.0
@export var shield_parts := 3
@export var rim := Vector2(24, 16)

const WAVES := 9

var glass := ShieldGlass.new()
var _last := 1.0
var _look := ShaderMaterial.new()
var _ghost := 1.0
var _wait := 0.0
var _stir := 0.0
# A vér széle: hol tart (0..1), milyen gyors, és mennyire dől.
var _front := 1.0
var _front_speed := 0.0
var _lean := 0.0
var _lean_speed := 0.0
# A szél hullámai fentről lefelé (képpont), és a sebességük.
var _wave := PackedFloat32Array()
var _wave_speed := PackedFloat32Array()
# Mennyit áramlott összesen (képpont), és az éppen beömlő adag helye (0..1) és ereje.
var _drift := 0.0
var _pour := -1.0
var _pour_force := 0.0


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	_look.shader = LOOK
	material = _look
	var bar := get_parent() as ProgressBar
	for part: String in ["background", "fill"]:
		bar.add_theme_stylebox_override(part, StyleBoxEmpty.new())
	_ghost = _share()
	_front = _share()
	_last = _front
	_wave.resize(WAVES)
	_wave_speed.resize(WAVES)
	glass.bed = _look
	add_child(glass)
	_fit()
	bar.value_changed.connect(_on_value_changed)
	bar.changed.connect(_fit)
	bar.resized.connect(_fit)


func _share() -> float:
	var bar := get_parent() as ProgressBar
	return bar.value / bar.max_value if bar.max_value > 0.0 else 0.0


# A pajzs egy osztása ugyanolyan széles, mint az életé.
func _fit() -> void:
	var bar := get_parent() as ProgressBar
	var wide := bar.size.x / maxf(1.0, round(bar.max_value / step)) * shield_parts if bar.max_value >= step else bar.size.x * 0.1 * shield_parts
	position = -rim
	size = bar.size + Vector2(wide, 0) + rim * 2.0
	# A vaspánt és a cső lekerekített vége mellett marad hely.
	glass.fit(Vector2(wide - 9.0, bar.size.y - 2.0))
	glass.position = rim + Vector2(bar.size.x + 6.0, 1.0)
	_look.set_shader_parameter("box", size)
	_look.set_shader_parameter("rim", rim)
	_look.set_shader_parameter("shield", wide)
	_refresh()


func _refresh() -> void:
	_look.set_shader_parameter("parts", maxf(1.0, round((get_parent() as ProgressBar).max_value / step)))
	_look.set_shader_parameter("fill", clampf(_front, 0.0, 1.0))
	_look.set_shader_parameter("lean", _lean)
	_look.set_shader_parameter("rush", clampf(_front_speed * 2.2, -1.0, 1.0))
	_look.set_shader_parameter("drift", _drift)
	_look.set_shader_parameter("pour", _pour)
	_look.set_shader_parameter("pour_force", _pour_force)
	_look.set_shader_parameter("wave", _wave)
	_look.set_shader_parameter("ghost", _ghost)


func _on_value_changed(_value: float) -> void:
	var step_ := _share() - _last
	_last = _share()
	if step_ < 0.0:
		# Ütés: a vér hátraugrik, a széle szétfröccsen.
		_wait = 0.5
		_stir = 1.0
		_front_speed += step_ * 7.0
		_lean_speed -= 190.0
		for i in WAVES:
			_wave_speed[i] += randf_range(-150.0, 150.0)
	else:
		# Gyógyulás: apró lökésekben jön; egyszerre egy adag fut végig a csövön.
		_stir = maxf(_stir, 0.45)
		if _pour < 0.0:
			_pour = 0.0
		_pour_force = 1.0
		_wave_speed[randi() % WAVES] += randf_range(4.0, 22.0)
	_ghost = maxf(_ghost, _front)
	set_process(true)
	_refresh()


func _process(delta: float) -> void:
	_wait -= delta
	_stir = move_toward(_stir, 0.0, delta * 0.55)
	# Kis lépésekben, hogy lassú képnél se szálljon el a rugó.
	var steps := clampi(ceili(delta * 120.0), 1, 8)
	for i in steps:
		_flow(minf(delta, 0.066) / steps)
	if _wait <= 0.0:
		_ghost = move_toward(_ghost, _front, delta * 0.22)
	_ghost = maxf(_ghost, _front)
	_look.set_shader_parameter("ghost", _ghost)
	_look.set_shader_parameter("stir", _stir * _stir)
	_refresh()
	if _ghost <= _front and _stir == 0.0 and _pour < 0.0 and absf(_front - _share()) + absf(_front_speed) < 0.0004 and absf(_lean) + absf(_lean_speed) < 0.05:
		_front = _share()
		_refresh()
		set_process(false)


# A vér egy pillanata. Sűrűbb a víznél: gyorsan indul, néhány lengés után megnyugszik.
func _flow(dt: float) -> void:
	var before := _front_speed
	_front_speed += ((_share() - _front) * 130.0 - _front_speed * 7.5) * dt
	_front += _front_speed * dt
	# A gyorsulás megdönti a szélét: fékezéskor előrelódul az alja.
	_lean_speed += (-_lean * 110.0 - _lean_speed * 4.2 - (_front_speed - before) / dt * 34.0) * dt
	_lean = clampf(_lean + _lean_speed * dt, -15.0, 15.0)
	_drift += _front_speed * 300.0 * dt
	for i in WAVES:
		var near := _wave[maxi(i - 1, 0)] + _wave[mini(i + 1, WAVES - 1)] - 2.0 * _wave[i]
		_wave_speed[i] += (near * 420.0 - _wave[i] * 70.0 - _wave_speed[i] * 4.6) * dt
	for i in WAVES:
		_wave[i] = clampf(_wave[i] + _wave_speed[i] * dt, -9.0, 9.0)
	if _pour >= 0.0:
		_pour += dt * 1.15
		_drift += 34.0 * _pour_force * dt
		if _pour > 1.15:
			_pour = -1.0
	_pour_force = move_toward(_pour_force, 0.0, dt * 0.8)
