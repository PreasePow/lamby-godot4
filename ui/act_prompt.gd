class_name ActPrompt
extends Button
## A helyszínen lebegő gomb: ott jelenik meg, amivel Lamby épp tehet valamit (szereplő, tábla, ajtó),
## és ki van írva rajta, mit. Számítógépen egy billentyű rajza is látszik rajta. Érinteni és kattintani is lehet.

const PAPER := Color(1.0, 0.72, 0.28, 0.96)
const TEXT := Color(0.2, 0.1, 0.05)
const KEY_SIZE := 30.0
const TAIL := 10.0

var _keyed := OS.has_feature("pc")
# Van-e csücske, ami a szereplőre mutat.
var _points := true


func _init() -> void:
	focus_mode = Control.FOCUS_NONE
	for state: String in ["normal", "hover", "pressed", "hover_pressed"]:
		var paper := StyleBoxFlat.new()
		paper.bg_color = PAPER if state == "normal" else PAPER.lightened(0.18)
		paper.set_corner_radius_all(14)
		paper.set_content_margin_all(8)
		paper.content_margin_right = 16
		paper.content_margin_left = 16.0 + (KEY_SIZE + 2.0 if _keyed else 0.0)
		paper.shadow_color = Color(0, 0, 0, 0.32)
		paper.shadow_size = 5
		paper.shadow_offset = Vector2(0, 2)
		add_theme_stylebox_override(state, paper)
	for state: String in ["font_color", "font_hover_color", "font_pressed_color", "font_hover_pressed_color"]:
		add_theme_color_override(state, TEXT)
	add_theme_font_size_override("font_size", 20)
	custom_minimum_size.y = 46.0 if _keyed else 72.0
	hide()


## A words fordítási kulcs; üresen eltűnik. Az at az a pont, ami fölött lebeg; points = csücsök is mutat rá.
func offer(words: String, at := Vector2.ZERO, points := true) -> void:
	visible = words != ""
	if not visible:
		return
	if text != words:
		text = words
	# A nyelv is változhat, ezért mindig a mostani szöveghez igazodik.
	size = get_combined_minimum_size()
	_points = points
	var room := get_viewport_rect().size
	var wide := size * scale
	var place := at - Vector2(wide.x * 0.5, wide.y + TAIL * scale.y) if points else at - wide
	position = place.clamp(Vector2(12, 12), room - wide - Vector2(12, 12))
	queue_redraw()


func _draw() -> void:
	if _points:
		var x := size.x * 0.5
		draw_colored_polygon(PackedVector2Array([Vector2(x - 9, size.y - 1), Vector2(x + 9, size.y - 1), Vector2(x, size.y + TAIL - 1)]), PAPER)
	if not _keyed:
		return
	var cap := Rect2(9, (size.y - KEY_SIZE) * 0.5, KEY_SIZE, KEY_SIZE)
	var face := StyleBoxFlat.new()
	face.bg_color = Color(1.0, 0.98, 0.94)
	face.set_corner_radius_all(6)
	face.border_color = Color(0.55, 0.38, 0.2)
	face.set_border_width_all(1)
	face.border_width_bottom = 4
	draw_style_box(face, cap)
	var font := get_theme_font("font")
	var wide := font.get_string_size("E", HORIZONTAL_ALIGNMENT_LEFT, -1, 19).x
	draw_string(font, cap.position + Vector2((KEY_SIZE - wide) * 0.5, 20.5), "E", HORIZONTAL_ALIGNMENT_LEFT, -1, 19, TEXT)
