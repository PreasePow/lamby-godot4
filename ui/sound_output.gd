class_name SoundOutput
extends Node
## Melyik eszközön szóljon a játék. Egy bekötött kontroller sokszor elviszi a hangot, mert hangkártyaként is bejelentkezik.
## Számítógépen a motor maga tud eszközt váltani. Androidon nem: ott a kész hangot egy saját AudioTrack kapja meg,
## és annak lehet megmondani, hová szóljon. Alapesetben (AUTO) semmihez nem nyúl.

## Nem sikerült a választott eszközre váltani: a hang visszakerült a rendszerhez.
signal gave_up

const AUTO := ""
# Android AudioDeviceInfo típusai, amikre érdemes váltani.
const KINDS := {2: "Telefon hangszórója", 3: "Vezetékes fülhallgató", 4: "Vezetékes fülhallgató", 7: "Bluetooth", 8: "Bluetooth", 9: "HDMI", 11: "USB-eszköz", 22: "USB-fülhallgató", 26: "Bluetooth", 27: "Bluetooth"}

## A választott eszköz neve; üres = a rendszerre bízza.
var chosen := AUTO
var _android := OS.has_feature("android")
var _track: Object
var _capture: AudioEffectCapture
var _gain: AudioEffectAmplify
var _thread: Thread
var _running := false


## A most elérhető eszközök nevei.
func names() -> Array[String]:
	var found: Array[String] = []
	if _android:
		for one: Object in _devices():
			var title := _title(one)
			if title != "" and title not in found:
				found.append(title)
	else:
		for title in AudioServer.get_output_device_list():
			if title != "Default":
				found.append(title)
	return found


## Ezen az eszközön szól tovább; ha épp nincs bekötve, a rendszerre bízza, de megjegyzi.
func choose(title: String) -> void:
	chosen = title
	if not _android:
		AudioServer.output_device = title if title in AudioServer.get_output_device_list() else "Default"
		return
	_stop()
	if title == AUTO:
		return
	for one: Object in _devices():
		if _title(one) == title and _start(one):
			return


func _give_up() -> void:
	_stop()
	chosen = AUTO
	gave_up.emit()


## Igaz, ha a hang a saját csatornán megy: ilyenkor a fő hangerőt az erősítő állítja, a motor kimenete néma.
func rerouted() -> bool:
	return _running


func loudness(value: float) -> void:
	if _gain != null:
		_gain.volume_db = linear_to_db(maxf(value, 0.0001))


func _manager() -> Object:
	var runtime := Engine.get_singleton("AndroidRuntime") if Engine.has_singleton("AndroidRuntime") else null
	var activity: Object = runtime.getActivity() if runtime != null else null
	return activity.getSystemService("audio") if activity != null else null


func _devices() -> Array:
	var manager := _manager()
	if manager == null:
		return []
	# 2 = GET_DEVICES_OUTPUTS
	var all: Variant = manager.getDevices(2)
	return all if all is Array else []


func _title(one: Object) -> String:
	var kind := int(one.getType())
	if not KINDS.has(kind):
		return ""
	if kind == 2:
		return tr(KINDS[kind])
	var product: Variant = one.getProductName()
	var text: String = product if product is String else (str(product.toString()) if product is Object and product != null else "")
	return tr(KINDS[kind]) + (": " + text if text != "" else "")


func _start(device: Object) -> bool:
	var maker: Object = JavaClassWrapper.wrap("android.media.AudioTrack")
	if maker == null:
		return false
	var rate := int(AudioServer.get_mix_rate())
	# STREAM_MUSIC = 3, sztereó = 12, lebegőpontos minták = 4, folyamatos lejátszás = 1. Kb. 80 ms tartalék.
	var size := maxi(int(maker.getMinBufferSize(rate, 12, 4)), rate / 12 * 8)
	_track = maker.AudioTrack(3, rate, 12, 4, size, 1)
	if _track == null or int(_track.getState()) != 1:
		_track = null
		return false
	_track.setPreferredDevice(device)
	_gain = AudioEffectAmplify.new()
	_capture = AudioEffectCapture.new()
	_capture.buffer_length = 0.3
	AudioServer.add_bus_effect(0, _gain)
	AudioServer.add_bus_effect(0, _capture)
	_track.play()
	_running = true
	_thread = Thread.new()
	_thread.start(_pump, Thread.PRIORITY_HIGH)
	return true


# Külön szálon tölti át a kész hangot, hogy egy lassabb képkocka ne szakítsa meg.
func _pump() -> void:
	while _running:
		var ready := _capture.get_frames_available()
		if ready < 128:
			OS.delay_msec(3)
			continue
		var sound := _capture.get_buffer(mini(ready, 2048)).to_byte_array().to_float32_array()
		# 0 = WRITE_BLOCKING: megvárja, amíg elfér, így tartja az ütemet.
		var went: Variant = _track.write(sound, 0, sound.size(), 0)
		if not went is int or went < 0:
			# Inkább szóljon rossz helyen, mint sehol.
			_give_up.call_deferred()
			return


func _stop() -> void:
	if not _running:
		return
	_running = false
	_thread.wait_to_finish()
	_track.stop()
	_track.release()
	_track = null
	for i in range(AudioServer.get_bus_effect_count(0) - 1, -1, -1):
		if AudioServer.get_bus_effect(0, i) in [_gain, _capture]:
			AudioServer.remove_bus_effect(0, i)
	_gain = null
	_capture = null


func _exit_tree() -> void:
	_stop()
