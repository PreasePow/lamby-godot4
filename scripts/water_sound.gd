class_name WaterSound
extends Node
## A víz hangjai: zúgás, amíg a feje a víz alatt van, csobbanás beugráskor, zubogás kiugráskor, karcsapás.

const UNDER := preload("res://assets/audio/sfx/viz_alatt_loop.ogg")
const SPLASH_IN := preload("res://assets/audio/sfx/viz_csobbanas.ogg")
const SPLASH_OUT := preload("res://assets/audio/sfx/viz_kiugras.ogg")
const STROKE := preload("res://assets/audio/sfx/viz_karcsapas.ogg")

var _under := AudioStreamPlayer.new()
var _splash := AudioStreamPlayer.new()
var _leave := AudioStreamPlayer.new()
var _stroke := AudioStreamPlayer.new()
# 0 = a víz fölött, 1 = teljesen a víz alatt.
var _deep := 0.0


func _ready() -> void:
	var under := UNDER.duplicate() as AudioStreamOggVorbis
	under.loop = true
	for pair: Array in [[_under, under], [_splash, SPLASH_IN], [_leave, SPLASH_OUT], [_stroke, STROKE]]:
		pair[0].stream = pair[1]
		add_child(pair[0])


## Beleugrott; a power 0 és 1 között a sebessége.
func enter(power: float) -> void:
	_play(_splash, lerpf(-15.0, 0.0, sqrt(power)), lerpf(1.18, 0.92, power))


## Kiugrott a vízből.
func leave(power: float) -> void:
	_play(_leave, lerpf(-14.0, -2.0, sqrt(power)), lerpf(1.12, 0.95, power))


func stroke(loud := 1.0) -> void:
	_play(_stroke, lerpf(-16.0, -7.0, loud), 1.0)


## Minden lépésben: milyen mélyen van a feje a felszín alatt (képpont).
func dive(depth: float, delta: float) -> void:
	var goal := smoothstep(0.0, 26.0, depth)
	_deep = move_toward(_deep, goal, delta * (5.0 if goal > _deep else 3.5))
	if _deep <= 0.0:
		if _under.playing:
			_under.stop()
		return
	if not _under.playing:
		_under.play(randf() * 10.0)
	_under.volume_db = linear_to_db(_deep) - 5.0 + 3.0 * smoothstep(60.0, 700.0, depth)
	# Mélyebben tompább és mélyebb.
	_under.pitch_scale = lerpf(1.0, 0.8, smoothstep(40.0, 800.0, depth))


func _play(player: AudioStreamPlayer, loud: float, pitch: float) -> void:
	player.volume_db = loud
	player.pitch_scale = pitch * randf_range(0.94, 1.06)
	player.play()
