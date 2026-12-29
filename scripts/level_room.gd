class_name LevelRoom
extends Node2D
## Egy pálya: a területe, a talaja, a platformjai és a tájrétegei.
## A leszármazottak a _build() függvényben rakják össze.

const SWAY := preload("res://shaders/sway.gdshader")
const SKY := preload("res://shaders/sky.gdshader")

# Ezen kívülre a kamera nem lát ki.
var bounds := Rect2(0, 0, 1152, 648)
# Itt kezd Lamby, ha nem átjárón érkezik (a talpa helye).
var start := Vector2(200, 0)
# A tájrétegek ehhez a kameraálláshoz vannak megrajzolva.
var anchor := Vector2.ZERO

var _sway: ShaderMaterial
var _sky: ShaderMaterial


func _ready() -> void:
	_sway = ShaderMaterial.new()
	_sway.shader = SWAY
	_build()


func _build() -> void:
	pass


## Járható talaj vagy sziklafal: egy törtvonal, balról jobbra megadva a felszín van fölül.
func ground(line: PackedVector2Array) -> StaticBody2D:
	var pairs := PackedVector2Array()
	for i in line.size() - 1:
		pairs.append_array([line[i], line[i + 1]])
	var shape := ConcavePolygonShape2D.new()
	shape.segments = pairs
	return _solid(shape, Vector2.ZERO, false)


## Platform; az at a felszínének a közepe. Az átjárhatóra alulról fel lehet ugrani.
func platform(at: Vector2, width: float, one_way := true, thick := 16.0) -> StaticBody2D:
	var shape := RectangleShape2D.new()
	shape.size = Vector2(width, thick)
	return _solid(shape, at + Vector2(0, thick * 0.5), one_way)


func _solid(shape: Shape2D, at: Vector2, one_way: bool) -> StaticBody2D:
	var body := StaticBody2D.new()
	body.position = at
	var part := CollisionShape2D.new()
	part.shape = shape
	part.one_way_collision = one_way
	body.add_child(part)
	add_child(body)
	return body


## Kirajzol egy réteget. A z a sorrendje: negatív = Lamby mögött, pozitív = előtte.
func layer(ink: InkMesh, z: int, scroll := Vector2.ONE) -> BackdropLayer:
	var node := BackdropLayer.new()
	node.drawing = ink.mesh()
	node.scroll = scroll
	node.anchor = anchor
	node.z_index = z
	node.material = _sway
	add_child(node)
	return node


func sky(high: Color, middle: Color, low: Color, glow: Color, light: Vector2, disc := 0.07) -> void:
	var under := CanvasLayer.new()
	under.layer = -10
	add_child(under)
	var rect := ColorRect.new()
	rect.set_anchors_preset(Control.PRESET_FULL_RECT)
	rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_sky = ShaderMaterial.new()
	_sky.shader = SKY
	for pair: Array in [["high", high], ["middle", middle], ["low", low], ["glow", glow], ["light", light], ["disc", disc]]:
		_sky.set_shader_parameter(pair[0], pair[1])
	rect.material = _sky
	rect.resized.connect(func() -> void: _sky.set_shader_parameter("aspect", rect.size.x / maxf(1.0, rect.size.y)))
	under.add_child(rect)
