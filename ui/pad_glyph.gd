class_name PadGlyph
extends RefCounted
## Kontrollergombok jelei kódból rajzolva, gyártó szerint. A rajzoló vezérlő a saját _draw-jából hívja.

const DARK := Color(0.13, 0.13, 0.16)
const LIGHT := Color(0.95, 0.95, 0.97)
const FACE: Array[Color] = [Color(0.45, 0.82, 0.4), Color(0.95, 0.4, 0.36), Color(0.42, 0.65, 1.0), Color(0.98, 0.8, 0.3)]
const SHAPE: Array[Color] = [Color(0.55, 0.72, 1.0), Color(1.0, 0.48, 0.45), Color(0.95, 0.6, 0.85), Color(0.4, 0.85, 0.72)]
const LETTERS := {ControlBindings.Brand.XBOX: "ABXY", ControlBindings.Brand.NINTENDO: "BAYX"}
const SIDES := {
	JOY_BUTTON_LEFT_SHOULDER: ["LB", "L1", "L"], JOY_BUTTON_RIGHT_SHOULDER: ["RB", "R1", "R"],
	ControlBindings.TRIGGER + JOY_AXIS_TRIGGER_LEFT: ["LT", "L2", "ZL"],
	ControlBindings.TRIGGER + JOY_AXIS_TRIGGER_RIGHT: ["RT", "R2", "ZR"],
	JOY_BUTTON_LEFT_STICK: ["LS", "L3", "LS"], JOY_BUTTON_RIGHT_STICK: ["RS", "R3", "RS"],
}
const ARMS := {
	JOY_BUTTON_DPAD_UP: Vector2.UP, JOY_BUTTON_DPAD_DOWN: Vector2.DOWN,
	JOY_BUTTON_DPAD_LEFT: Vector2.LEFT, JOY_BUTTON_DPAD_RIGHT: Vector2.RIGHT,
}


## Milyen széles a jel, ha ilyen magas.
static func width(code: int, high: float) -> float:
	return high * 1.35 if SIDES.has(code) else high


static func paint(on: CanvasItem, at: Vector2, high: float, code: int, brand: ControlBindings.Brand) -> void:
	var size := Vector2(width(code, high), high)
	var middle := at + size * 0.5
	var r := high * 0.5
	var line := maxf(1.5, high * 0.09)
	if SIDES.has(code):
		var pill := StyleBoxFlat.new()
		pill.bg_color = DARK
		pill.set_corner_radius_all(roundi(high * 0.3))
		on.draw_style_box(pill, Rect2(at, size))
		_word(on, middle, SIDES[code][brand], high * 0.52, LIGHT)
		return
	if ARMS.has(code):
		# Világos kereszt sötét korongon, a kért ága sárga.
		on.draw_circle(middle, r, DARK, true, -1.0, true)
		var arm := high * 0.25
		on.draw_rect(Rect2(middle - Vector2.ONE * arm * 0.5, Vector2.ONE * arm), Color(0.6, 0.6, 0.65))
		for way: Vector2 in ARMS.values():
			var lit: bool = way == ARMS[code]
			on.draw_rect(Rect2(middle + way * arm - Vector2.ONE * arm * 0.5, Vector2.ONE * arm), Color(1.0, 0.75, 0.25) if lit else Color(0.6, 0.6, 0.65))
		return
	on.draw_circle(middle, r, DARK, true, -1.0, true)
	if code >= JOY_BUTTON_A and code <= JOY_BUTTON_Y:
		if brand == ControlBindings.Brand.PLAYSTATION:
			_shape(on, middle, r * 0.48, code, line)
		else:
			_word(on, middle, LETTERS[brand][code], high * 0.62, FACE[code] if brand == ControlBindings.Brand.XBOX else LIGHT)
		return
	var w := r * 0.45
	match code:
		JOY_BUTTON_START:
			if brand == ControlBindings.Brand.NINTENDO:
				on.draw_line(middle - Vector2(w, 0), middle + Vector2(w, 0), LIGHT, line)
				on.draw_line(middle - Vector2(0, w), middle + Vector2(0, w), LIGHT, line)
			else:
				for i in [-1, 0, 1]:
					on.draw_line(middle + Vector2(-w, i * w * 0.75), middle + Vector2(w, i * w * 0.75), LIGHT, line * 0.9)
		JOY_BUTTON_BACK:
			if brand == ControlBindings.Brand.NINTENDO:
				on.draw_line(middle - Vector2(w, 0), middle + Vector2(w, 0), LIGHT, line)
			else:
				on.draw_rect(Rect2(middle - Vector2(w, w), Vector2.ONE * w * 1.3), LIGHT, false, line * 0.7)
				on.draw_rect(Rect2(middle - Vector2(w, w) * 0.3, Vector2.ONE * w * 1.3), LIGHT, false, line * 0.7)
		JOY_BUTTON_GUIDE:
			on.draw_polyline(PackedVector2Array([middle + Vector2(-w, 0), middle + Vector2(0, -w), middle + Vector2(w, 0)]), LIGHT, line)
			on.draw_rect(Rect2(middle + Vector2(-w * 0.6, 0), Vector2(w * 1.2, w * 0.8)), LIGHT)
		_:
			# Név nélküli gomb: a száma, egytől.
			_word(on, middle, str(code + 1), high * 0.48, LIGHT)


static func _word(on: CanvasItem, middle: Vector2, words: String, size: float, color: Color) -> void:
	var font := ThemeDB.fallback_font
	var at := roundi(size)
	var wide := font.get_string_size(words, HORIZONTAL_ALIGNMENT_LEFT, -1, at).x
	var place := middle + Vector2(-wide * 0.5, (font.get_ascent(at) - font.get_descent(at)) * 0.5)
	on.draw_string_outline(font, place, words, HORIZONTAL_ALIGNMENT_LEFT, -1, at, 2, color)
	on.draw_string(font, place, words, HORIZONTAL_ALIGNMENT_LEFT, -1, at, color)


static func _shape(on: CanvasItem, middle: Vector2, r: float, code: int, line: float) -> void:
	var color := SHAPE[code]
	match code:
		JOY_BUTTON_A:
			on.draw_line(middle - Vector2(r, r) * 0.85, middle + Vector2(r, r) * 0.85, color, line, true)
			on.draw_line(middle + Vector2(-r, r) * 0.85, middle + Vector2(r, -r) * 0.85, color, line, true)
		JOY_BUTTON_B:
			on.draw_arc(middle, r, 0.0, TAU, 28, color, line, true)
		JOY_BUTTON_X:
			on.draw_rect(Rect2(middle - Vector2(r, r) * 0.85, Vector2(r, r) * 1.7), color, false, line)
		JOY_BUTTON_Y:
			var top := middle + Vector2(0, -r * 1.05)
			on.draw_polyline(PackedVector2Array([top, middle + Vector2(r, r * 0.7), middle + Vector2(-r, r * 0.7), top, middle + Vector2(r, r * 0.7)]), color, line, true)
