class_name FoeBar
extends Control
## A főnök életcsíkja lent középen: egyszerre az aktuális csík látszik, alatta a következő színe, fölötte gyöngyök mutatják, hány van még; és ha fogja Lambyt, két lüktető fogsor, rajta mennyire feszítette már szét.
## Csak azt rajzolja, amit a PlayerHUD mond neki.

const INK := Color(0.05, 0.03, 0.06)
const BRASS := Color(0.80, 0.60, 0.27)
# A csíkok színe: az utolsótól az elsőig.
const TONES: Array[Color] = [Color(0.86, 0.16, 0.14), Color(0.90, 0.46, 0.15), Color(0.80, 0.66, 0.22), Color(0.36, 0.62, 0.48), Color(0.42, 0.55, 0.66)]
const PALE := Color(1.0, 0.95, 0.84)
const WIDE := 560.0
const TALL := 20.0

var _life := 0.0
var _late := 0.0
var _left := 0
var _of := 1
var _open := false
var _pried := -1.0
var _there := 0.0
var _on := false
var _clock := 0.0
var _beat := 0.0


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)


## Üres szótár: nincs főnök. Különben {life 0..1, left: hány csík van még ezen kívül, of: összesen, open, pried (-1: nem fogja)}.
func tell(foe: Dictionary) -> void:
	_on = not foe.is_empty()
	if not _on:
		_pried = -1.0
		return
	if foe.pried > _pried + 0.01 and _pried >= 0.0:
		_beat = 1.0
	_life = foe.life
	if foe.left != _left:
		_late = 1.0
	_left = foe.left
	_of = foe.of
	_open = foe.open
	_pried = foe.pried


func _process(delta: float) -> void:
	_clock += delta
	_beat = move_toward(_beat, 0.0, delta * 6.0)
	_there = move_toward(_there, 1.0 if _on else 0.0, delta * 2.5)
	_late = _life if _late < _life else move_toward(_late, _life, delta * 0.25)
	visible = _there > 0.0
	if visible:
		queue_redraw()


func _draw() -> void:
	var middle := Vector2(size.x * 0.5, size.y - 40.0 + 46.0 * (1.0 - _there))
	var box := Rect2(middle - Vector2(WIDE, TALL) * 0.5, Vector2(WIDE, TALL))
	var shape := func(rect: Rect2, grow: float) -> PackedVector2Array:
		var r := rect.grow(grow)
		var h := r.size.y * 0.5
		return PackedVector2Array([r.position + Vector2(h, 0), Vector2(r.end.x - h, r.position.y), Vector2(r.end.x, r.position.y + h), Vector2(r.end.x - h, r.end.y), Vector2(r.position.x + h, r.end.y), Vector2(r.position.x, r.position.y + h)])
	draw_colored_polygon(shape.call(box, 7.0), INK)
	draw_colored_polygon(shape.call(box, 4.5), BRASS.darkened(0.15) if not _open else BRASS.lightened(0.25 + 0.2 * sin(_clock * 10.0)))
	draw_colored_polygon(shape.call(box, 1.0), Color(0.13, 0.07, 0.10))
	if _left > 0:
		draw_colored_polygon(shape.call(box, -1.0), TONES[(_left - 1) % TONES.size()].darkened(0.45))
	for part: Array in [[_late, PALE], [_life, TONES[_left % TONES.size()]]]:
		if part[0] > 0.02:
			var full := Rect2(box.position, Vector2(WIDE * part[0], TALL))
			draw_colored_polygon(shape.call(full, -1.0), part[1])
	if _life > 0.06:
		draw_rect(Rect2(box.position + Vector2(12, 4), Vector2(WIDE * _life - 24.0, 4)), Color(1.0, 0.80, 0.50, 0.55))
	# Gyöngyök: ahány csík hátravan; az elfogyottak üresek.
	for i in _of:
		var at := Vector2(middle.x + (i - (_of - 1) * 0.5) * 26.0, box.position.y - 20.0)
		var diamond := func(r: float) -> PackedVector2Array: return PackedVector2Array([at + Vector2(0, -r), at + Vector2(r, 0), at + Vector2(0, r), at + Vector2(-r, 0)])
		draw_colored_polygon(diamond.call(11.0), INK)
		draw_colored_polygon(diamond.call(8.5), BRASS.darkened(0.2))
		draw_colored_polygon(diamond.call(6.0), TONES[i % TONES.size()] if i <= _left else Color(0.13, 0.07, 0.10))
	if _pried >= 0.0:
		_draw_press()


func _draw_press() -> void:
	var at := Vector2(size.x * 0.5, maxf(170.0, size.y * 0.25))
	var big := 1.0 + 0.07 * sin(_clock * 13.0) + 0.14 * _beat
	# A két állkapocs, ahogy szétnyílik, köztük a töltődő gyűrű.
	draw_circle(at, 58.0 * big, Color(INK, 0.82), true, -1.0, true)
	draw_arc(at, 50.0 * big, 0.0, TAU, 48, Color(0.30, 0.18, 0.20), 11.0, true)
	draw_arc(at, 50.0 * big, -PI * 0.5, -PI * 0.5 + TAU * clampf(_pried, 0.0, 1.0), 48, Color(1.0, 0.76, 0.32), 9.0, true)
	var gap := 5.0 + 13.0 * _pried + 5.0 * _beat
	for side: float in [-1.0, 1.0]:
		var jaw := PackedVector2Array()
		for i in 9:
			var x := lerpf(-22.0, 22.0, i / 8.0)
			jaw.append(at + Vector2(x, side * (gap + (0.0 if i % 2 else 9.0))) * Vector2(big, big) - Vector2(0, side * 7.0))
		draw_polyline(jaw, PALE, 4.0, true)
