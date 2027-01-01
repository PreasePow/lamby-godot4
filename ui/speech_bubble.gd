class_name SpeechBubble
extends PanelContainer
## Szövegbuborék egy beszélő feje fölött. Csak kiírja, amit kap; a helyét képernyőpontban kapja meg.

const PAPER := Color(1.0, 0.97, 0.92)
const TEXT := Color(0.17, 0.14, 0.19)
const WIDE := 330.0
const TAIL := 14.0

var _label := Label.new()
var _tip := Vector2.ZERO
# A csücsök helye a buborékon belül, ahogy utoljára kirajzolta.
var _tail_at := INF


func _init() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	var paper := StyleBoxFlat.new()
	paper.bg_color = PAPER
	paper.set_corner_radius_all(16)
	paper.set_content_margin_all(14)
	paper.content_margin_left = 18
	paper.content_margin_right = 18
	# Itt fér el a továbblépő gomb.
	paper.content_margin_bottom = 58.0 if OS.has_feature("pc") else 82.0
	paper.shadow_color = Color(0, 0, 0, 0.3)
	paper.shadow_size = 7
	paper.shadow_offset = Vector2(0, 3)
	add_theme_stylebox_override("panel", paper)
	_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_label.custom_minimum_size.x = WIDE
	_label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_label.add_theme_font_size_override("font_size", 22)
	_label.add_theme_color_override("font_color", TEXT)
	add_child(_label)
	hide()


## A words fordítási kulcs; üresen eltűnik. Az at az a pont, ahová a csücske mutat.
func say(words: String, at := Vector2.ZERO) -> void:
	visible = words != ""
	if not visible:
		return
	if _label.text != words:
		_label.text = words
		reset_size()
	var room := get_viewport_rect().size
	_tip = at.clamp(Vector2(40, 60), room - Vector2(40, 40))
	position = Vector2(clampf(_tip.x - size.x * 0.5, 16.0, room.x - size.x - 16.0), maxf(16.0, _tip.y - size.y - TAIL))
	# A buborék mozgása magától látszik; újrarajzolni csak akkor kell, ha a csücsök arrébb kerül rajta.
	if absf(_tip.x - position.x - _tail_at) > 0.1:
		_tail_at = _tip.x - position.x
		queue_redraw()


## A jobb alsó sarka belül: ide kerül a továbblépő gomb.
func corner() -> Vector2:
	return position + size - Vector2(10, 9)


func _draw() -> void:
	var x := clampf(_tip.x - position.x, 30.0, size.x - 30.0)
	draw_colored_polygon(PackedVector2Array([Vector2(x - 12, size.y - 1), Vector2(x + 12, size.y - 1), Vector2(x, size.y + TAIL - 2)]), PAPER)
