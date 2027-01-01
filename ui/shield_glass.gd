class_name ShieldGlass
extends Node2D
## A pajzs a csík végén: egyetlen tükör. Töltéskor darabonként összeáll; ha ütés éri, megreped, és amikor elfogy, egyszerre törik szét az egész.
## A darabokat egyszer vágja ki, a mozgásuk a shaderben van.

const LOOK := preload("res://shaders/shield_glass.gdshader")
# Ennyi sugárirányú repedés fut szét, és ezeknél a távolságoknál köti össze őket körbefutó repedés (képpont).
const RAYS := 11
const RINGS: PackedFloat32Array = [5.5, 15.0, 29.0, 52.0, 130.0]

var span := Vector2(108, 32)
# A csík rajza: az alatta lévő ágy is tudja, hol ég a fény.
var bed: ShaderMaterial
var _look := ShaderMaterial.new()
var _mesh := ArrayMesh.new()
var _shown := 0.0
var _goal := 0.0
var _flare := 0.0
var _heat := 0.0
# Egyben van-e; mennyire futottak szét rajta a repedések, és hol tart a széttörés (0..1).
var _whole := false
var _cracks := 0.0
var _fall := 0.0


func _ready() -> void:
	_look.shader = LOOK
	material = _look
	_look.set_shader_parameter("charge", _shown)


## Ekkora helyre vágja ki a darabokat.
func fit(room: Vector2) -> void:
	if room == span and _mesh.get_surface_count() > 0:
		return
	span = room
	_look.set_shader_parameter("span", span)
	_cut()
	queue_redraw()


func _draw() -> void:
	draw_mesh(_mesh, null)


## 0 = teljesen széttört, 1 = egyben van. A darabok odacsúsznak vagy szétesnek.
func show_share(share: float, at_once := false) -> void:
	_goal = clampf(share, 0.0, 1.0)
	if at_once:
		_shown = _goal
		_whole = _goal >= 1.0
		_cracks = 0.0
		_fall = 0.0
	set_process(true)


func _process(delta: float) -> void:
	var mending := false
	if _fall > 0.0:
		_fall += delta / 0.6
		if _fall >= 1.0:
			_shown = 0.0
			_whole = false
			_cracks = 0.0
			_fall = 0.0
	elif _goal <= 0.0 and _shown > 0.0:
		_fall = 0.001
	elif _whole:
		# Egyben marad, csak a repedései futnak szét, vagy forrnak be.
		var hurt := 1.0 - _goal
		mending = _cracks > hurt
		_cracks = move_toward(_cracks, hurt, delta * (0.75 if mending else 5.0))
		if mending and _cracks == 0.0:
			_flare = 1.0
	elif _shown < _goal:
		mending = true
		_shown = move_toward(_shown, _goal, delta * 0.75)
		if _shown >= 1.0:
			_whole = true
			_flare = 1.0
	else:
		_shown = move_toward(_shown, _goal, delta * 4.0)
	_heat = 1.0 if mending else move_toward(_heat, 0.0, delta * (2.6 if _fall == 0.0 else 20.0))
	_flare = move_toward(_flare, 0.0, delta * 1.8)
	_look.set_shader_parameter("flare", _flare * _flare)
	_look.set_shader_parameter("cracks", _cracks)
	_look.set_shader_parameter("fall", _fall)
	for look: ShaderMaterial in [_look, bed]:
		look.set_shader_parameter("charge", _shown)
		look.set_shader_parameter("heat", _heat)
	var still := _cracks == 1.0 - _goal if _whole else _shown == _goal
	if still and _fall == 0.0 and _flare == 0.0 and _heat == 0.0:
		set_process(false)


# Sugaras és körkörös repedések az ütés helyétől, mint a betört tükrön; a nagyobb darabok egy része még egyszer kettétörik.
func _cut() -> void:
	_mesh.clear_surfaces()
	var dice := RandomNumberGenerator.new()
	dice.seed = 5
	var blow := span * Vector2(0.38, 0.44)
	_look.set_shader_parameter("blow", blow)
	var turns := PackedFloat32Array()
	for i in RAYS:
		turns.append((i + dice.randf_range(-0.30, 0.30)) / RAYS * TAU)
	var knots: Array[PackedVector2Array] = []
	for ring in RINGS:
		var row := PackedVector2Array()
		for turn in turns:
			row.append(blow + Vector2.from_angle(turn + dice.randf_range(-0.07, 0.07)) * ring * dice.randf_range(0.82, 1.2) * Vector2(1.25, 0.9))
		knots.append(row)
	var pieces: Array[PackedVector2Array] = []
	for i in RAYS:
		var j := (i + 1) % RAYS
		pieces.append(PackedVector2Array([blow, knots[0][i], knots[0][j]]))
		for r in RINGS.size() - 1:
			var a := knots[r][i]
			var b := knots[r + 1][i]
			var c := knots[r + 1][j]
			var d := knots[r][j]
			if dice.randf() < 0.42:
				var cut := b.lerp(c, dice.randf_range(0.3, 0.7))
				pieces.append(PackedVector2Array([a, b, cut]))
				pieces.append(PackedVector2Array([a, cut, c, d]))
			else:
				pieces.append(PackedVector2Array([a, b, c, d]))
	var frame := PackedVector2Array([Vector2.ZERO, Vector2(span.x, 0), span, Vector2(0, span.y)])
	var points := PackedVector2Array()
	var tones := PackedColorArray()
	var middles := PackedVector2Array()
	for piece in pieces:
		for part in Geometry2D.intersect_polygons(piece, frame):
			if part.size() < 3:
				continue
			var middle := Vector2.ZERO
			for p in part:
				middle += p
			middle /= part.size()
			var luck := Vector2(dice.randf(), dice.randf())
			# Balról jobbra ér a helyére, kis szórással.
			var order := clampf(middle.x / span.x * 0.86 + dice.randf_range(0.0, 0.12), 0.0, 0.98)
			for k in part.size():
				for spot: Array in [[middle, 0.0], [part[k], 1.0], [part[(k + 1) % part.size()], 1.0]]:
					points.append(spot[0])
					tones.append(Color(luck.x, luck.y, order, spot[1]))
					middles.append(middle)
	var arrays := []
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX] = points
	arrays[Mesh.ARRAY_COLOR] = tones
	arrays[Mesh.ARRAY_TEX_UV] = middles
	_mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
