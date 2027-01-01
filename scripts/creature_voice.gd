class_name CreatureVoice
extends RefCounted
## A víz alatti lények hangjai. Mindegyikből három változat van, és ugyanaz sosem szól kétszer egymás után.

const PATH := "res://assets/audio/sfx/%s_%d.ogg"
const KINDS := 3
const FAR := 900.0

# Amíg valamelyikük szól, és utána még ennyi ideig, a zene félrehúzódik (ezredmásodperc).
const LINGER := 1500

static var _last := {}
static var _until := 0


## Épp hallatszik-e valamelyik lény; a WaterSound ilyenkor lehalkítja a zenét.
static func busy() -> bool:
	return Time.get_ticks_msec() < _until


static func play(owner: Node2D, title: String, at: Vector2, loud := 0.0, pitch := 1.0) -> AudioStreamPlayer2D:
	var which := randi_range(1, KINDS)
	if which == int(_last.get(title, 0)):
		which = which % KINDS + 1
	_last[title] = which
	var path := PATH % [title, which]
	if not owner.is_inside_tree() or not ResourceLoader.exists(path):
		return null
	var voice := AudioStreamPlayer2D.new()
	voice.stream = load(path)
	voice.volume_db = loud
	voice.pitch_scale = pitch * randf_range(0.95, 1.06)
	voice.max_distance = FAR
	voice.finished.connect(voice.queue_free)
	owner.add_child(voice)
	voice.global_position = at
	voice.play()
	_until = maxi(_until, Time.get_ticks_msec() + int(voice.stream.get_length() * 1000.0) + LINGER)
	return voice
