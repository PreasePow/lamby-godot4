class_name HdrMode
extends Node
## HDR: a fények a fehérnél fényesebbek lehetnek, és szétsugárzanak. Minden megjelenítőn működik, OpenGL-en is.
## HDR-es kijelzőre a Godot csak Direct3D 12-vel tud képet küldeni, ezért Windowson ez külön kapcsoló, és újraindul hozzá a játék.

# Ezt olvassa be a motor induláskor, a project.godot fölé (application/config/project_settings_override).
const OVERRIDE := "user://kep.cfg"
# Hagyományos kijelzőn ennyivel számol a fehér fölött; a többletet a ragyogás mutatja meg.
const PLAIN_GAIN := 2.6

var on := false
var display := false
var _gain := 0.0
var _wait := 0.0


func _ready() -> void:
	process_mode = PROCESS_MODE_ALWAYS
	RenderingServer.global_shader_parameter_set("canvas_linear", float(get_tree().root.use_hdr_2d))


## Van-e értelme a kijelzős kapcsolónak ezen a rendszeren.
static func can_display() -> bool:
	return OS.get_name() == "Windows"


## Most tényleg HDR-jelet kap-e a kijelző.
static func is_live() -> bool:
	return DisplayServer.window_is_hdr_output_enabled()


func apply() -> void:
	if display:
		DisplayServer.window_request_hdr_output(on)
	_gain = 0.0
	_measure()


func _process(delta: float) -> void:
	# A kijelző fényereje menet közben is változhat (másik monitor, Windows-beállítás).
	_wait -= delta
	if _wait <= 0.0:
		_wait = 1.0
		_measure()


func _measure() -> void:
	var gain := 1.0
	if on:
		gain = PLAIN_GAIN
		if is_live():
			gain = clampf(DisplayServer.window_get_hdr_output_current_max_luminance() / maxf(1.0, DisplayServer.window_get_hdr_output_current_reference_luminance()), 1.5, 6.0)
	if gain != _gain:
		_gain = gain
		get_tree().call_group("graphics", "set_hdr", gain)


## Mi a helyzet a kijelzővel, a Beállításokban kiírva.
func status() -> String:
	if not display:
		return "A kijelző most hagyományos képet kap."
	if is_live():
		return "HDR-kép megy a kijelzőre."
	if RenderingServer.get_current_rendering_method() == "gl_compatibility":
		return "A következő indításkor kapcsol be."
	return "Ez a kijelző nem HDR-es, vagy a Windowsban ki van kapcsolva rajta a HDR."


## Átállítja, mivel rajzoljon a motor a következő indításkor.
func set_display(wanted: bool) -> void:
	display = wanted
	if not wanted:
		DirAccess.remove_absolute(ProjectSettings.globalize_path(OVERRIDE))
		return
	var config := ConfigFile.new()
	config.set_value("rendering", "renderer/rendering_method", "mobile")
	config.set_value("rendering", "rendering_device/driver.windows", "d3d12")
	config.set_value("rendering", "viewport/hdr_2d", true)
	config.set_value("display", "window/hdr/request_hdr_output", true)
	config.save(OVERRIDE)


func restart() -> void:
	OS.set_restart_on_exit(true)
	get_tree().quit()
