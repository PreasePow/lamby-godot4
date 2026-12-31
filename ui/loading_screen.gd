class_name LoadingScreen
extends CanvasLayer
## Induláskor fekete, amíg a pályák épülnek. Közben méri, milyen gyors a gép: ha gyors, csak egy pillanatig
## sötét a kép; ha látja, hogy tovább fog tartani, középen megjelenik a futó Lamby.

const BACK := Color(0.015, 0.012, 0.025)
const RUN := preload("res://assets/ui/lamby_fut.png")
const COLUMNS := 8
const FRAMES := 16
# Egy teljes kör (két lépés) ideje, mint a játékban.
const LAP := 0.5
const SIZE := 150.0
# Ennyi mérés után dönt, és ha az egész ennél tovább tart, megmutatja a futást (másodperc).
const LISTEN := 0.4
const LONG := 1.0
const FADE := 0.35

var _all := Control.new()
var _runner := TextureRect.new()
var _picture := AtlasTexture.new()
var _time := 0.0
var _start := Time.get_ticks_msec()
var _goal := 0.0


func _init() -> void:
	# Mindennél fölül, a pályaváltó körnél is.
	layer = 70
	process_mode = PROCESS_MODE_ALWAYS


func _ready() -> void:
	_all.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(_all)
	var back := ColorRect.new()
	back.color = BACK
	back.set_anchors_preset(Control.PRESET_FULL_RECT)
	_all.add_child(back)
	_picture.atlas = RUN
	_runner.texture = _picture
	_runner.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_runner.set_anchors_preset(Control.PRESET_CENTER)
	_runner.size = Vector2.ONE * SIZE
	_runner.position = -_runner.size * 0.5
	_runner.modulate.a = 0.0
	var middle := Control.new()
	middle.set_anchors_preset(Control.PRESET_CENTER)
	middle.add_child(_runner)
	_all.add_child(middle)
	for node: Control in [_all, back, middle, _runner]:
		node.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_step()


## A soon: a munka mekkora része (0..1) lesz kész, ha a most készülő darab elkészül. Az eltelt időből ez
## megmondja, legalább meddig fog tartani az egész; ha sokáig, kell a futó Lamby.
func expect(soon: float) -> void:
	if _time > LISTEN and _time / soon > LONG:
		_goal = 1.0


## Biztosan sokáig fog tartani: rögtön jöhet a futó Lamby.
func run() -> void:
	_goal = 1.0


func finish() -> void:
	var fade := create_tween()
	fade.tween_property(_all, "modulate:a", 0.0, FADE)
	fade.tween_callback(queue_free)


func _process(_delta: float) -> void:
	# A _delta lassú gépen nem a valódi időt mutatja, ezért az órát nézi.
	var before := _time
	_time = (Time.get_ticks_msec() - _start) / 1000.0
	_runner.modulate.a = move_toward(_runner.modulate.a, _goal, (_time - before) / 0.25)
	_step()


func _step() -> void:
	var frame := floori(_time / LAP * FRAMES) % FRAMES
	var side := RUN.get_width() / float(COLUMNS)
	_picture.region = Rect2(frame % COLUMNS * side, frame / COLUMNS * side, side, side)
