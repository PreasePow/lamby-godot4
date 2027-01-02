class_name SharpView
extends CanvasLayer
## Éles nagyítás: amíg be van kapcsolva, a pálya térbeli képe egy kisebb, külön nézetbe készül, és a shaders/sharp_view.gdshader nagyítja a
## kijelzőre. A Godot saját FSR-je csak a Forward+ megjelenítőben létezik, ez OpenGL-en is fut. Ha a kép nem kisebb a kijelzőnél, nincs rá szükség.

const LOOK := preload("res://shaders/sharp_view.gdshader")

var view := SubViewport.new()
var on := false
# Kikapcsolható az egész 3D (betöltés, mérés).
var resting := false:
	set(value):
		resting = value
		_choose()
var _sheet := TextureRect.new()
var _look := ShaderMaterial.new()
var _camera: Camera3D
var _home: Node


func _init() -> void:
	# Minden más 2D elem mögött.
	layer = -120


## A kamera, amit a két nézet közt mozgat, és a szülője, ahol egyébként lakik.
func build(camera: Camera3D, home: Node) -> void:
	_camera = camera
	_home = home
	view.size = Vector2i(64, 36)
	view.render_target_update_mode = SubViewport.UPDATE_DISABLED
	view.gui_disable_input = true
	view.handle_input_locally = false
	view.positional_shadow_atlas_size = 0
	add_child(view)
	_look.shader = LOOK
	_sheet.material = _look
	_sheet.texture = view.get_texture()
	_sheet.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
	_sheet.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_sheet.stretch_mode = TextureRect.STRETCH_SCALE
	_sheet.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_sheet)
	_sheet.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	hide()


## wanted: legyen-e, size: a kisebb kép mérete.
func set_up(wanted: bool, size: Vector2i) -> void:
	if wanted:
		view.size = size
		view.use_hdr_2d = get_tree().root.use_hdr_2d
		_look.set_shader_parameter("small", Vector2(size))
	if wanted != on:
		on = wanted
		# A kamera abba a nézetbe költözik, amelyik rajzol.
		var at := _camera.global_transform
		_camera.get_parent().remove_child(_camera)
		(view as Node if on else _home).add_child(_camera)
		_camera.global_transform = at
		_camera.reset_physics_interpolation()
		_camera.make_current()
	_choose()


func _choose() -> void:
	visible = on
	get_tree().root.disable_3d = on or resting
	view.render_target_update_mode = SubViewport.UPDATE_ALWAYS if on and not resting else SubViewport.UPDATE_DISABLED


## Amelyik nézet most a teret rajzolja.
func active() -> Viewport:
	return view if on else get_tree().root


## A videókártya ideje (ezredmásodperc) a térre és a felületre együtt. Előbb a measure(true) kell.
static func spent(tree: SceneTree) -> float:
	var all := RenderingServer.viewport_get_measured_render_time_gpu(tree.root.get_viewport_rid())
	var world := tree.get_first_node_in_group("world") as RoomWorld
	if world != null and world.stage.sharp.on:
		all += RenderingServer.viewport_get_measured_render_time_gpu(world.stage.sharp.view.get_viewport_rid())
	return all


static func measure(tree: SceneTree, yes: bool) -> void:
	RenderingServer.viewport_set_measure_render_time(tree.root.get_viewport_rid(), yes)
	var world := tree.get_first_node_in_group("world") as RoomWorld
	if world != null:
		RenderingServer.viewport_set_measure_render_time(world.stage.sharp.view.get_viewport_rid(), yes)
