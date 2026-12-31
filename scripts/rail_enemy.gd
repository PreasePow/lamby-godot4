class_name RailEnemy
extends Node2D
## Próbacélpont: sínen jár oda-vissza, reagál a találatra, majd visszatér.
## A TODO_ értékek helyőrzők, nem balanszdöntések. A játékost nem sebzi.

# A tüskés test sugara: eddig számít találatnak, ha hozzáér a penge.
const BODY_RADIUS := 20.0

@export var rail_length := 200.0
@export var TODO_speed := 90.0
@export var TODO_hits_to_defeat := 3
@export var TODO_respawn_seconds := 2.5

# Ilyen közel számít találatnak a penge.
var reach := BODY_RADIUS
var _start := Vector2.ZERO
var _offset := 0.0
var _direction := 1.0
var _hits := 0
var _flash := 0.0
var _down := 0.0
var _time := 0.0


func _ready() -> void:
	add_to_group("enemies")
	_start = position


func is_alive() -> bool:
	return _down <= 0.0


func hit() -> void:
	if not is_alive():
		return
	_hits += 1
	_flash = 0.25
	if _hits >= TODO_hits_to_defeat:
		_down = TODO_respawn_seconds


func _physics_process(delta: float) -> void:
	_time += delta
	_flash = maxf(0.0, _flash - delta)
	if _down > 0.0:
		_down -= delta
		if _down <= 0.0:
			_hits = 0
	else:
		_offset += TODO_speed * _direction * delta
		if _offset >= rail_length or _offset <= 0.0:
			_direction = -_direction
			_offset = clampf(_offset, 0.0, rail_length)
		position = _start + Vector2(_offset, 0)
	queue_redraw()


func _draw() -> void:
	# A sín helyben marad, miközben a célpont mozog rajta.
	var from := _start - position + Vector2(0, 18)
	draw_line(from, from + Vector2(rail_length, 0), Color(0.75, 0.7, 0.55), 3.0)
	for end: float in [0.0, rail_length]:
		draw_circle(from + Vector2(end, 0), 4.0, Color(0.75, 0.7, 0.55))
	if not is_alive():
		return
	var color := Color.WHITE if _flash > 0.0 else Color(0.6, 0.2, 0.32)
	var shake := Vector2(sin(_time * 80.0) * 3.0, 0) if _flash > 0.0 else Vector2.ZERO
	for i in 9:
		var a := TAU * i / 9.0 + _time * 2.0 * _direction
		draw_colored_polygon(PackedVector2Array([
			shake + Vector2.from_angle(a - 0.25) * 13.0,
			shake + Vector2.from_angle(a) * 23.0,
			shake + Vector2.from_angle(a + 0.25) * 13.0,
		]), color)
	draw_circle(shake, 15.0, color, true, -1.0, true)
	var eye := shake + Vector2(5.0 * _direction, -2)
	draw_circle(eye, 6.0, Color(1.0, 0.92, 0.5), true, -1.0, true)
	draw_circle(eye + Vector2(2.0 * _direction, 0), 2.5, Color.BLACK, true, -1.0, true)
	# Hátralévő találatok.
	for i in TODO_hits_to_defeat - _hits:
		draw_circle(Vector2((i - (TODO_hits_to_defeat - 1) * 0.5) * 9.0, -32), 3.0, color)
