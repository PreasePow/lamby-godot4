class_name BagPanel
extends Control
## Lamby hátizsákjának tartalma: rekeszek, bennük amit eddig gyűjtött. Nyitva a játék áll. Csak mutat, nincs benne játéklogika.

const SLOTS := 12
const COLUMNS := 4
const CELL := 104.0
const LEATHER := Color(0.33, 0.20, 0.12, 0.97)
const SEAM := Color(0.74, 0.54, 0.32)
const POCKET := Color(0.17, 0.10, 0.07, 0.95)
const CREAM := Color(1.0, 0.95, 0.84)

var _grid := GridContainer.new()
var _title := Label.new()
var _words := Label.new()
var _cells: Array[BagCell] = []
var _paused_before := false


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	# A háttér: sötétít, és ha mellé koppint, bezár.
	var shade := ColorRect.new()
	shade.color = Color(0.02, 0.02, 0.04, 0.62)
	shade.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	shade.gui_input.connect(func(event: InputEvent) -> void:
		if event is InputEventMouseButton and event.pressed:
			close())
	add_child(shade)
	var center := CenterContainer.new()
	center.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	center.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(center)
	var panel := PanelContainer.new()
	var look := StyleBoxFlat.new()
	look.bg_color = LEATHER
	look.border_color = SEAM
	look.set_border_width_all(4)
	look.set_corner_radius_all(26)
	look.set_content_margin_all(26)
	look.shadow_color = Color(0, 0, 0, 0.5)
	look.shadow_size = 14
	panel.add_theme_stylebox_override("panel", look)
	center.add_child(panel)
	var column := VBoxContainer.new()
	column.add_theme_constant_override("separation", 16)
	panel.add_child(column)
	var head := HBoxContainer.new()
	column.add_child(head)
	_title.text = "HÁTIZSÁK"
	_title.add_theme_font_size_override("font_size", 30)
	_title.add_theme_color_override("font_color", CREAM)
	_title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	head.add_child(_title)
	var shut := Button.new()
	shut.name = "Close"
	shut.text = "×"
	shut.auto_translate_mode = Node.AUTO_TRANSLATE_MODE_DISABLED
	shut.custom_minimum_size = Vector2(72, 72)
	shut.flat = true
	shut.add_theme_font_size_override("font_size", 44)
	shut.add_theme_color_override("font_color", CREAM)
	shut.pressed.connect(close)
	head.add_child(shut)
	_grid.columns = COLUMNS
	_grid.add_theme_constant_override("h_separation", 12)
	_grid.add_theme_constant_override("v_separation", 12)
	column.add_child(_grid)
	for i in SLOTS:
		var cell := BagCell.new()
		cell.custom_minimum_size = Vector2(CELL, CELL)
		_grid.add_child(cell)
		_cells.append(cell)
	_words.add_theme_font_size_override("font_size", 22)
	_words.add_theme_color_override("font_color", SEAM.lightened(0.25))
	_words.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	column.add_child(_words)
	hide()


## Mi van benne: {mi: hány darab}. Egyelőre csak gomba gyűjthető.
func fill(things: Dictionary) -> void:
	var kinds := things.keys().filter(func(what: String) -> bool: return int(things[what]) > 0)
	for i in SLOTS:
		_cells[i].show_thing(kinds[i] if i < kinds.size() else "", int(things[kinds[i]]) if i < kinds.size() else 0)
	_words.text = "Még üres." if kinds.is_empty() else ""
	_words.visible = kinds.is_empty()


func open() -> void:
	if visible or get_tree().paused:
		return
	show()
	get_tree().paused = true


func close() -> void:
	if not visible:
		return
	hide()
	get_tree().paused = false


# Egy rekesz: varrott szélű bőrzseb, benne a dolog rajza és a darabszáma.
class BagCell extends Control:
	var _what := ""
	var _count := 0

	func show_thing(what: String, count: int) -> void:
		_what = what
		_count = count
		queue_redraw()

	func _draw() -> void:
		var box := StyleBoxFlat.new()
		box.bg_color = BagPanel.POCKET
		box.set_corner_radius_all(16)
		box.border_color = Color(0.46, 0.30, 0.18)
		box.set_border_width_all(2)
		draw_style_box(box, Rect2(Vector2.ZERO, size))
		# Öltések.
		for side in 4:
			for k in 8:
				var t := (k + 0.5) / 8.0
				var a := Vector2(lerpf(14, size.x - 14, t), 7) if side < 2 else Vector2(7, lerpf(14, size.y - 14, t))
				if side == 1:
					a.y = size.y - 7
				elif side == 3:
					a.x = size.x - 7
				var half := Vector2(3, 0) if side < 2 else Vector2(0, 3)
				draw_line(a - half, a + half, Color(0.74, 0.54, 0.32, 0.55), 1.6, true)
		if _what == "gomba":
			_mushroom(size * 0.5 + Vector2(0, 2), size.x / 104.0)
		elif _what == "kulcs":
			_key(size * 0.5, size.x / 104.0)
		if _count > 1 or _count == 1 and _what != "kulcs":
			var font := ThemeDB.fallback_font
			var words := "×%d" % _count
			draw_string_outline(font, Vector2(0, size.y - 13), words, HORIZONTAL_ALIGNMENT_RIGHT, size.x - 13, 24, 7, Color(0.10, 0.05, 0.07))
			draw_string(font, Vector2(0, size.y - 13), words, HORIZONTAL_ALIGNMENT_RIGHT, size.x - 13, 24, BagPanel.CREAM)

	# A víztemplom kulcsa: csepp alakú fej kék kővel, arany szár.
	func _key(at: Vector2, big: float) -> void:
		draw_set_transform(at, 0.62, Vector2.ONE * big)
		var ink := Color(0.10, 0.06, 0.06)
		var gold := Color(0.95, 0.72, 0.30)
		var bow := PackedVector2Array()
		for i in 33:
			var a := TAU * i / 32.0
			bow.append(Vector2(sin(a) * 17.0 * pow(0.5 - 0.5 * cos(a), 0.55), -18.0 - cos(a) * 20.0))
		for pass_: Array in [[ink, 5.0], [gold, 0.0]]:
			var more: float = pass_[1]
			draw_polyline(bow, pass_[0], 6.0 + more, true)
			draw_line(Vector2(0, 1), Vector2(0, 38 + more * 0.4), pass_[0], 6.5 + more, true)
			for one: Vector2 in [Vector2(19, 14), Vector2(27, 9), Vector2(35, 15)]:
				draw_line(Vector2(0, one.x), Vector2(one.y + more * 0.4, one.x), pass_[0], 4.5 + more, true)
		draw_circle(Vector2(0, -13), 8.0, Color(0.36, 0.84, 1.0), true, -1.0, true)
		draw_circle(Vector2(-2, -16), 2.6, Color(0.90, 1.0, 1.0), true, -1.0, true)
		draw_set_transform(Vector2.ZERO)

	# A barlang világító gombája.
	func _mushroom(at: Vector2, big: float) -> void:
		draw_set_transform(at, -0.06, Vector2.ONE * big)
		var ink := Color(0.06, 0.05, 0.09)
		var stem := PackedVector2Array([Vector2(-7, 4), Vector2(7, 4), Vector2(9, 32), Vector2(4, 36), Vector2(-4, 36), Vector2(-9, 32)])
		var cap := PackedVector2Array()
		for i in 21:
			var a := PI + PI * i / 20.0
			cap.append(Vector2(cos(a) * 34.0, 4.0 + sin(a) * 31.0))
		for i in 11:
			var t := i / 10.0
			cap.append(Vector2(lerpf(34, -34, t), 4.0 + 7.0 * sin(PI * t)))
		for shape: PackedVector2Array in [stem, cap]:
			var loop := shape.duplicate()
			loop.append(shape[0])
			draw_polyline(loop, ink, 7.0, true)
			draw_colored_polygon(shape, Color(0.62, 0.93, 0.86) if shape == stem else Color(0.20, 0.76, 0.68))
		draw_circle(Vector2(-13, -11), 6.0, Color(0.66, 1.0, 0.94), true, -1.0, true)
		draw_circle(Vector2(9, -17), 4.5, Color(0.66, 1.0, 0.94), true, -1.0, true)
		draw_circle(Vector2(18, -4), 3.5, Color(0.66, 1.0, 0.94), true, -1.0, true)
		draw_set_transform(Vector2.ZERO)
