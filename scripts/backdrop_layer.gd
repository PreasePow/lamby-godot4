class_name BackdropLayer
extends Node2D
## Egy tájréteg. Minél messzebb van, annál lassabban mozog a kamerával.
## Egy hálót rajzol ki; a helyét minden képkockában a kamera mostani helyéhez igazítja.

# 1 = együtt mozog a pályával, 0 = mozdulatlan a képernyőn.
var scroll := Vector2.ONE
# Ha a kamera közepe itt áll, a réteg pontosan a helyén van.
var anchor := Vector2.ZERO
var drawing: ArrayMesh


func _ready() -> void:
	physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	# A kamera után frissül, így nem marad le róla.
	process_priority = 100
	set_process(scroll != Vector2.ONE)
	_process(0.0)


func _process(_delta: float) -> void:
	var middle := get_viewport().get_canvas_transform().affine_inverse() * (get_viewport_rect().size * 0.5)
	position = (middle - anchor) * (Vector2.ONE - scroll)


func _draw() -> void:
	if drawing != null:
		draw_mesh(drawing, null)
