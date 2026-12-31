class_name PadTeacher
extends Control
## Kontroller betanítása: sorban kéri a gombokat és a karokat, és az eredményből SDL-leképezést készít.
## Egy rajzolt kontrolleren mutatja, mit kell megnyomni. A már megtanult alsó gombbal kihagyható egy lépés, a jobb oldalival vissza lehet lépni.

## Vége: a mapping üres, ha megszakították.
signal closed(device: int, mapping: String)
signal declined(device: int)

enum { OFF, OFFER, LEARN }

const STEPS: Array[Array] = [
	["a", "Nyomd meg az alsó gombot (A / kereszt)"],
	["b", "Nyomd meg a jobb oldali gombot (B / kör)"],
	["x", "Nyomd meg a bal oldali gombot (X / négyzet)"],
	["y", "Nyomd meg a felső gombot (Y / háromszög)"],
	["dpup", "Nyomd fölfelé a D-padot"],
	["dpdown", "Nyomd lefelé a D-padot"],
	["dpleft", "Nyomd balra a D-padot"],
	["dpright", "Nyomd jobbra a D-padot"],
	["leftx", "Told jobbra a bal kart, majd engedd el"],
	["lefty", "Told lefelé a bal kart, majd engedd el"],
	["rightx", "Told jobbra a jobb kart, majd engedd el"],
	["righty", "Told lefelé a jobb kart, majd engedd el"],
	["leftshoulder", "Nyomd meg a bal felső vállgombot (LB / L1)"],
	["rightshoulder", "Nyomd meg a jobb felső vállgombot (RB / R1)"],
	["lefttrigger", "Húzd meg a bal ravaszt (LT / L2), majd engedd el"],
	["righttrigger", "Húzd meg a jobb ravaszt (RT / R2), majd engedd el"],
	["leftstick", "Nyomd be a bal kart, mint egy gombot"],
	["rightstick", "Nyomd be a jobb kart, mint egy gombot"],
	["start", "Nyomd meg a Start (Menu, Options, +) gombot"],
	["back", "Nyomd meg a Select (View, Share, −) gombot"],
]
const STICKS: Array[String] = ["leftx", "lefty", "rightx", "righty"]
const OFFER_SECONDS := 20.0
# Két lépés között ennyit vár, hogy a visszaálló kar vagy ravasz ne számítson (másodperc).
const PAUSE := 0.25
# Ekkora elmozdulás számít, és ennyi ideig kell utána nyugodtan állnia.
const REACH := 0.6
const STILL := 0.12
const LIT := Color(1.0, 0.72, 0.28)

var _state := OFF
var _device := -1
var _guid := ""
var _pad_name := ""
var _at := 0
# Lépésenként: "" = kihagyva, különben a leképezés darabja.
var _parts: Array[String] = []
# Lépésenként a felismert bemenet ("b3", "a1"), hogy kétszer ne legyen ugyanaz.
var _used: Array[String] = []
var _lows := {}
var _highs := {}
var _nows := {}
var _still := {}
var _pause := 0.0
var _left := 0.0

var _title := Label.new()
var _asks := Label.new()
var _tip := Label.new()
var _picture := Control.new()
var _skip := Button.new()
var _back := Button.new()
var _stop := Button.new()


func _ready() -> void:
	hide()
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_STOP
	var shade := ColorRect.new()
	shade.color = Color(0.06, 0.06, 0.07, 0.98)
	shade.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(shade)
	shade.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var column := VBoxContainer.new()
	column.add_theme_constant_override("separation", 12)
	add_child(column)
	column.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT, Control.PRESET_MODE_MINSIZE, 40)
	for pair: Array in [[_title, 20], [_asks, 32], [_tip, 19]]:
		var label: Label = pair[0]
		label.auto_translate_mode = Node.AUTO_TRANSLATE_MODE_DISABLED
		label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		label.add_theme_font_size_override("font_size", pair[1])
		column.add_child(label)
	_title.add_theme_color_override("font_color", Color(0.72, 0.72, 0.75))
	_tip.add_theme_color_override("font_color", Color(0.72, 0.72, 0.75))
	_tip.custom_minimum_size.y = 56
	_picture.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_picture.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_picture.draw.connect(_draw_pad)
	column.add_child(_picture)
	column.move_child(_picture, 2)
	var line := HBoxContainer.new()
	line.alignment = BoxContainer.ALIGNMENT_CENTER
	line.add_theme_constant_override("separation", 14)
	column.add_child(line)
	for pair: Array in [[_back, "TeachBack"], [_skip, "TeachSkip"], [_stop, "TeachStop"]]:
		var button: Button = pair[0]
		button.name = pair[1]
		button.focus_mode = Control.FOCUS_NONE
		button.custom_minimum_size = Vector2(220, 72)
		line.add_child(button)
	_back.text = "VISSZA"
	_back.pressed.connect(back)
	_skip.pressed.connect(_on_skip)
	_stop.pressed.connect(stop)
	get_parent().visibility_changed.connect(func() -> void:
		if not (get_parent() as Control).visible:
			stop())


## offer = előbb megkérdezi, kéri-e.
func start(device: int, pad: Dictionary, offer: bool) -> void:
	_device = device
	_guid = pad.guid
	_pad_name = pad.name
	_state = OFFER
	_left = OFFER_SECONDS
	show()
	if not offer:
		_learn()
	_refresh()


func stop() -> void:
	if _state == OFFER:
		_end("", true)
	elif _state == LEARN:
		_end("", false)


## Lecsatlakozott közben.
func lost(device: int) -> void:
	if device == _device:
		stop()


func back() -> void:
	if _state != LEARN or _at == 0:
		return
	_at -= 1
	_parts.pop_back()
	_used.pop_back()
	_listen()


func skip() -> void:
	if _state == LEARN:
		_got("", "")


func _on_skip() -> void:
	if _state == OFFER:
		_learn()
	else:
		skip()


func _learn() -> void:
	_state = LEARN
	_at = 0
	_parts.clear()
	_used.clear()
	PadMapping.raw(_guid)
	_listen()


func _listen(note := "") -> void:
	_pause = PAUSE
	_lows.clear()
	_highs.clear()
	_still.clear()
	_refresh(note)


func _end(mapping: String, refused: bool) -> void:
	var was := _device
	_state = OFF
	_device = -1
	hide()
	if refused:
		declined.emit(was)
	else:
		closed.emit(was, mapping)


func _got(part: String, from: String) -> void:
	_parts.append(part)
	_used.append(from)
	_at += 1
	if _at < STEPS.size():
		_listen()
		return
	var found := _parts.filter(func(one: String) -> bool: return one != "")
	_end(PadMapping.build(_guid, _pad_name, found) if not found.is_empty() else "", false)


func button(from: int, index: int, pressed: bool) -> void:
	if from != _device or not pressed:
		return
	if _state == OFFER:
		_learn()
		return
	if _pause > 0.0:
		return
	var target: String = STEPS[_at][0]
	var what := "b%d" % index
	# A kalap (hat) irányai ugyanazt a számot kapják, mint néhány sima gomb, ezért a D-pad és a többi gomb száma egyezhet.
	var arms := target.begins_with("dp")
	var twice := false
	for i in _used.size():
		if _used[i] == what and not (PadMapping.HATS.has(index) and (STEPS[i][0] as String).begins_with("dp") != arms):
			twice = true
	if twice:
		# Az első két gomb már ismert: az alsó kihagy, a jobb oldali visszalép.
		if _at >= 2 and what == _used[0]:
			skip()
		elif _at >= 2 and what == _used[1]:
			back()
		else:
			_listen(tr("Ezt a gombot már megtanultam. Nyomj egy másikat!"))
		return
	if target in STICKS:
		_listen(tr("Ez egy gomb volt, most a kart mozdítsd el."))
		return
	_got(PadMapping.button(target, index), what)


# Egy tengely akkor számít, ha messzire elment, majd visszatért és megállt: így derül ki a nyugalmi helye.
func axis(from: int, index: int, value: float) -> void:
	if from != _device or _state != LEARN:
		return
	_nows[index] = value
	if _pause > 0.0:
		return
	_lows[index] = minf(_lows.get(index, value), value)
	_highs[index] = maxf(_highs.get(index, value), value)
	_still[index] = 0.0


func _process(delta: float) -> void:
	if _state == OFFER:
		var before := ceili(_left)
		_left -= delta
		if _left <= 0.0:
			stop()
		elif ceili(_left) != before:
			_refresh()
		return
	if _state != LEARN:
		return
	_pause -= delta
	if _pause > 0.0:
		return
	for index: int in _still.keys():
		_still[index] += delta
		if _still[index] >= STILL and _settled(index):
			return


func _settled(index: int) -> bool:
	var target: String = STEPS[_at][0]
	var trigger := target.ends_with("trigger")
	if not (trigger or target.begins_with("dp") or target in STICKS):
		return false
	var now: float = _nows[index]
	var peak: float = _highs[index] if absf(_highs[index] - now) > absf(_lows[index] - now) else _lows[index]
	if absf(peak - now) < REACH:
		return false
	# Középen nyugszik, vagy (ravasz) a tengely alsó végén. Kitérítve tartva még vár.
	if absf(now) > 0.3 and not (trigger and now < -0.7):
		return false
	var what := "a%d" % index
	if target.begins_with("dp"):
		what = "%sa%d" % ["+" if peak > now else "-", index]
	if what in _used:
		_listen(tr("Ezt a kart már megtanultam. Mozdíts egy másikat!"))
		return true
	_got(PadMapping.axis(target, index, now, peak), what)
	return true


func _refresh(note := "") -> void:
	if _state == OFFER:
		_title.text = _pad_name
		_asks.text = tr("Ezt a kontrollert még nem ismerem. Megtanítod, melyik gombja melyik?")
		_tip.text = tr("Kezdéshez nyomj meg rajta egy gombot. Ha most nem kéred, %d másodperc múlva eltűnik.") % ceili(_left)
		_skip.text = "BETANÍTOM"
		_stop.text = "MOST NEM"
	else:
		_title.text = "%s    %d / %d" % [_pad_name, _at + 1, STEPS.size()]
		_asks.text = tr(STEPS[_at][1])
		_tip.text = note if note != "" else tr("Nincs ilyen? Az alsó gombbal kihagyod, a jobb oldalival visszalépsz.") if _at >= 2 and _used[0] != "" and _used[1] != "" else ""
		_skip.text = "KIHAGYOM"
		_stop.text = "MÉGSE"
	_back.visible = _state == LEARN
	_back.disabled = _at == 0
	_picture.queue_redraw()


# Egyszerű kontrollerrajz; a kért rész világít.
func _draw_pad() -> void:
	var target: String = STEPS[_at][0] if _state == LEARN else ""
	var unit := minf(_picture.size.x / 420.0, _picture.size.y / 250.0)
	var middle := _picture.size * 0.5
	_picture.draw_set_transform(middle, 0.0, Vector2.ONE * unit)
	var plain := Color(0.36, 0.36, 0.4)
	var body := Color(0.17, 0.17, 0.2)
	var lit := func(name_: String) -> Color: return LIT if target == name_ else plain
	for side: float in [-1.0, 1.0]:
		var hand := "left" if side < 0.0 else "right"
		_box(Rect2(side * 115 - 32, -118, 64, 22), 9, lit.call(hand + "trigger"))
		_box(Rect2(side * 115 - 40, -92, 80, 18), 8, lit.call(hand + "shoulder"))
		_picture.draw_circle(Vector2(side * 130, 52), 58, body, true, -1.0, true)
	_box(Rect2(-188, -72, 376, 136), 56, body)
	for one: Array in [["a", 0, 1], ["b", 1, 0], ["x", -1, 0], ["y", 0, -1]]:
		_picture.draw_circle(Vector2(122, -18) + Vector2(one[1], one[2]) * 26.0, 13, lit.call(one[0]), true, -1.0, true)
	for one: Array in [["dpup", 0, -1], ["dpdown", 0, 1], ["dpleft", -1, 0], ["dpright", 1, 0]]:
		_picture.draw_rect(Rect2(Vector2(-122, -18) + Vector2(one[1], one[2]) * 21.0 - Vector2(10, 10), Vector2(20, 20)), lit.call(one[0]))
	_picture.draw_rect(Rect2(-132, -28, 20, 20), plain)
	_box(Rect2(-46, -44, 26, 12), 6, lit.call("back"))
	_box(Rect2(20, -44, 26, 12), 6, lit.call("start"))
	for side: float in [-1.0, 1.0]:
		var hand := "left" if side < 0.0 else "right"
		var at := Vector2(side * 56, 34)
		var way := Vector2.RIGHT if target == hand + "x" else Vector2.DOWN if target == hand + "y" else Vector2.ZERO
		_picture.draw_circle(at, 27, Color(0.1, 0.1, 0.12), true, -1.0, true)
		_picture.draw_circle(at + way * 11.0, 19, lit.call(hand + "stick") if way == Vector2.ZERO else LIT, true, -1.0, true)
		if way != Vector2.ZERO:
			var tip := at + way * 50.0
			var wing := way.orthogonal() * 10.0
			_picture.draw_polyline(PackedVector2Array([tip - way * 12.0 + wing, tip, tip - way * 12.0 - wing]), LIT, 5.0, true)


func _box(place: Rect2, round_: int, color: Color) -> void:
	var paper := StyleBoxFlat.new()
	paper.bg_color = color
	paper.set_corner_radius_all(round_)
	_picture.draw_style_box(paper, place)
