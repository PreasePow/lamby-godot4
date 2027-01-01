class_name BarNotches
extends Control
## Halvány osztások egy csíkon: minden step egységnél egy vonal. Számot nem ír ki.

@export var step := 50.0
@export var tone := Color(0.0, 0.0, 0.0, 0.34)
@export var shine := Color(1.0, 1.0, 1.0, 0.16)


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	(get_parent() as Range).changed.connect(queue_redraw)
	resized.connect(queue_redraw)


func _draw() -> void:
	var bar := get_parent() as Range
	var parts := int(round(bar.max_value / step)) if step > 0.0 else 0
	for i in range(1, parts):
		var x := roundf(size.x * i * step / bar.max_value)
		draw_rect(Rect2(x - 0.75, 1.0, 1.5, size.y - 2.0), tone)
		draw_rect(Rect2(x + 0.75, 1.0, 1.0, size.y - 2.0), shine)
