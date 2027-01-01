class_name WaterSound
extends Node
## A víz hangjai: zúgás, amíg a feje a víz alatt van, csobbanás beugráskor, zubogás kiugráskor, karcsapás.
## Lent zene is szól, két egyszerre futó sávon: a kíséret mindenhol, a gitár lefelé haladva erősödik.

const UNDER := preload("res://assets/audio/sfx/viz_alatt_loop.ogg")
const SPLASH_IN := preload("res://assets/audio/sfx/viz_csobbanas.ogg")
const SPLASH_OUT := preload("res://assets/audio/sfx/viz_kiugras.ogg")
const STROKE := preload("res://assets/audio/sfx/viz_karcsapas.ogg")
# A tools/water_music készíti; a kettő együtt -20 LUFS.
const TUNE := preload("res://assets/audio/music/viz_alap.ogg")
const GUITAR := preload("res://assets/audio/music/viz_gitar.ogg")

var _under := AudioStreamPlayer.new()
var _splash := AudioStreamPlayer.new()
var _leave := AudioStreamPlayer.new()
var _stroke := AudioStreamPlayer.new()
var _music := AudioStreamPlayer.new()
var _score := AudioStreamSynchronized.new()
# Mennyire húzódik félre a zene a lények hangja elől (0..1), és ennyivel halkul ilyenkor.
var _aside := 0.0
const ASIDE_DB := -12.0
# Mennyire szól a zene: lassabban jön és megy, mint a víz zúgása.
var _tune := 0.0
# 0 = a víz fölött, 1 = teljesen a víz alatt.
var _deep := 0.0


func _ready() -> void:
	var under := UNDER.duplicate() as AudioStreamOggVorbis
	under.loop = true
	for pair: Array in [[_under, under], [_splash, SPLASH_IN], [_leave, SPLASH_OUT], [_stroke, STROKE]]:
		pair[0].stream = pair[1]
		add_child(pair[0])
	_score.stream_count = 2
	for i in 2:
		var part := [TUNE, GUITAR][i].duplicate() as AudioStreamOggVorbis
		part.loop = true
		_score.set_sync_stream(i, part)
	_music.stream = _score
	_music.bus = &"Music"
	add_child(_music)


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
	_play_tune(depth, goal, delta)
	if _deep <= 0.0:
		if _under.playing:
			_under.stop()
		return
	if not _under.playing:
		_under.play(randf() * 10.0)
	_under.volume_db = linear_to_db(_deep) - 5.0 + 3.0 * smoothstep(60.0, 700.0, depth)
	# Mélyebben tompább és mélyebb.
	_under.pitch_scale = lerpf(1.0, 0.8, smoothstep(40.0, 800.0, depth))


# Kibukkanva a zene elhalkul, de nem kezdődik elölről: visszamerülve onnan folytatódik, ahol tart.
func _play_tune(depth: float, goal: float, delta: float) -> void:
	_tune = move_toward(_tune, goal, delta * (0.5 if goal > _tune else 0.35))
	if _tune <= 0.0:
		_music.stream_paused = true
		return
	if not _music.playing:
		_music.play()
	_music.stream_paused = false
	_aside = move_toward(_aside, float(CreatureVoice.busy()), delta * (4.0 if CreatureVoice.busy() else 0.5))
	_music.volume_db = linear_to_db(_tune * _tune) + ASIDE_DB * _aside
	_score.set_sync_stream_volume(1, lerpf(-9.0, 0.0, smoothstep(40.0, 420.0, depth)))


func _play(player: AudioStreamPlayer, loud: float, pitch: float) -> void:
	player.volume_db = loud
	player.pitch_scale = pitch * randf_range(0.94, 1.06)
	player.play()
