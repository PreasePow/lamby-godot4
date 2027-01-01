class_name FoeBar
extends Control
## A főnök életcsíkja lent középen, a szakaszai rovátkákkal; és ha a szájában tartja Lambyt, a „nyomkodd” jel, rajta mennyire feszítette már szét.
## Csak azt rajzolja, amit a PlayerHUD mond neki.

const INK := Color(0.05, 0.03, 0.06)
const BRASS := Color(0.80, 0.60, 0.27)
const BLOOD := Color(0.86, 0.42, 0.16)
const PALE := Color(1.0, 0.95, 0.84)
const WIDE := 560.0
const TALL := 20.0

var _life := 0.0
var _late := 0.0
var _marks: Array = []
var _open := false
var _pried := -1.0
var _there := 0.0
var _on := false
var _clock := 0.0
var _beat := 0.0
var _word := ""


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)


## Üres szótár: nincs főnök. Különben {life 0..1, marks, open, pried (-1: nem fogja)}.
func tell(foe: Dictionary) -> void:
	_on = not foe.is_empty()
	if not _on:
		_pried = -1.0
		return
	if foe.pried > _pried + 0.01 and _pried >= 0.0:
		_beat = 1.0
	_life = foe.life
	_marks = foe.marks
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
	for part: Array in [[_late, PALE], [_life, BLOOD]]:
		if part[0] > 0.02:
			var full := Rect2(box.position, Vector2(WIDE * part[0], TALL))
			draw_colored_polygon(shape.call(full, -1.0), part[1])
	if _life > 0.06:
		draw_rect(Rect2(box.position + Vector2(12, 4), Vector2(WIDE * _life - 24.0, 4)), Color(1.0, 0.80, 0.50, 0.55))
	for mark: float in _marks:
		var x := box.position.x + WIDE * mark
		draw_line(Vector2(x, box.position.y - 6), Vector2(x, box.end.y + 6), INK, 7.0, true)
		draw_line(Vector2(x, box.position.y - 4), Vector2(x, box.end.y + 4), BRASS.lightened(0.2), 3.0, true)
	# Kis lámpás a bal végén.
	var bulb := Vector2(box.position.x - 24.0, middle.y)
	draw_circle(bulb, 15.0, INK, true, -1.0, true)
	draw_circle(bulb, 11.0, Color(0.45, 0.92, 0.95), true, -1.0, true)
	draw_circle(bulb + Vector2(-3, -4), 3.5, Color(0.9, 1.0, 1.0), true, -1.0, true)
	draw_arc(bulb + Vector2(10, -14), 14.0, PI * 0.95, PI * 1.75, 12, INK, 5.0, true)
	if _pried >= 0.0:
		_draw_press()


func _draw_press() -> void:
	var at := Vector2(size.x * 0.5, maxf(170.0, size.y * 0.25))
	var big := 1.0 + 0.07 * sin(_clock * 13.0) + 0.14 * _beat
	# A két állkapocs, ahogy szétnyílik, köztük a töltődő gyűrű.
	draw_circle(at, 46.0 * big, Color(INK, 0.82), true, -1.0, true)
	draw_arc(at, 39.0 * big, 0.0, TAU, 48, Color(0.30, 0.18, 0.20), 9.0, true)
	draw_arc(at, 39.0 * big, -PI * 0.5, -PI * 0.5 + TAU * clampf(_pried, 0.0, 1.0), 48, Color(1.0, 0.76, 0.32), 9.0, true)
	var gap := 5.0 + 13.0 * _pried + 5.0 * _beat
	for side: float in [-1.0, 1.0]:
		var jaw := PackedVector2Array()
		for i in 9:
			var x := lerpf(-22.0, 22.0, i / 8.0)
			jaw.append(at + Vector2(x, side * (gap + (0.0 if i % 2 else 9.0))) * Vector2(big, big) - Vector2(0, side * 7.0))
		draw_polyline(jaw, PALE, 4.0, true)
	var font := get_theme_default_font()
	var word := tr("NYOMKODD!")
	for pass_: Array in [[INK, 12], [PALE, 0]]:
		if pass_[1] > 0:
			draw_string_outline(font, at + Vector2(-200, -62), word, HORIZONTAL_ALIGNMENT_CENTER, 400, 34, pass_[1], pass_[0])
		else:
			draw_string(font, at + Vector2(-200, -62), word, HORIZONTAL_ALIGNMENT_CENTER, 400, 34, pass_[0])
