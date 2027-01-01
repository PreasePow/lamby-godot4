class_name DashFx
extends Node2D
## Dash látványa: utóképek, fénycsík, lökéshullám és por. Csak látvány.
## Világkoordinátában tárol, hogy a nyomok a helyükön maradjanak.

const GHOST_STEP := 0.022
const GHOST_LIFE := 0.32
const RING_LIFE := 0.28
const DUST_LIFE := 0.4

var _view: SubViewport
var _size := 144.0
var _raise := 0.0
var _snapshot: Texture2D
var _ghosts: Array[Dictionary] = []
var _rings: Array[Dictionary] = []
var _dust: Array[Dictionary] = []
var _streak_from := Vector2.ZERO
var _streak_to := Vector2.ZERO
var _streak_life := 0.0
var _ghost_timer := 0.0
var _was_dashing := false
var _drawn := false


func setup(view: SubViewport, world_size: float, raise := 0.0) -> void:
	_view = view
	_raise = raise
	_size = world_size
	# A pályához tartozik, nem a figurához: a nyomok így két lépés között sem mozdulnak el.
	top_level = true


func update(here: Vector2, dashing: bool, direction: float, on_floor: bool, delta: float) -> void:
	for list: Array[Dictionary] in [_ghosts, _rings, _dust]:
		for item in list:
			item.age += delta
	_ghosts = _ghosts.filter(func(g: Dictionary) -> bool: return g.age < GHOST_LIFE)
	_rings = _rings.filter(func(r: Dictionary) -> bool: return r.age < RING_LIFE)
	_dust = _dust.filter(func(d: Dictionary) -> bool: return d.age < DUST_LIFE)
	for d in _dust:
		d.at += d.velocity * delta
	_streak_life = maxf(0.0, _streak_life - delta * 4.0)

	if dashing:
		if not _was_dashing:
			_capture()
			_ghost_timer = 0.0
			_streak_from = here
			_rings.append({"at": here, "age": 0.0, "dir": direction})
			if on_floor:
				_kick_dust(here, -direction, 9)
		_streak_to = here
		_streak_life = 1.0
		_ghost_timer -= delta
		if _ghost_timer <= 0.0:
			_ghost_timer = GHOST_STEP
			_ghosts.append({"at": here, "age": 0.0})
	elif _was_dashing:
		_rings.append({"at": here, "age": RING_LIFE * 0.4, "dir": direction})
		if on_floor:
			_kick_dust(here, direction, 6)
	_was_dashing = dashing
	# Dash nélkül nincs mit rajzolni; az utolsó nyom eltűnéséhez még egyszer kell.
	var busy := _streak_life > 0.0 or not (_ghosts.is_empty() and _rings.is_empty() and _dust.is_empty())
	if busy or _drawn:
		queue_redraw()
	_drawn = busy


## Dashenként egyetlen visszaolvasás a GPU-ról; az utóképek ezt használják.
func _capture() -> void:
	var image := _view.get_texture().get_image()
	if image != null and not image.is_empty():
		# A halvány utóképhez elég a kisebb másolat, így 4K-n sem akad meg a Dash.
		if image.get_width() > 480:
			image.resize(480, 480, Image.INTERPOLATE_BILINEAR)
		# Szürkeárnyalatos másolat, hogy az utóképeknek ne legyen színe.
		image.convert(Image.FORMAT_LA8)
		_snapshot = ImageTexture.create_from_image(image)


func _kick_dust(at: Vector2, side: float, count: int) -> void:
	for i in count:
		_dust.append({"at": at + Vector2(randf_range(-10, 10), 30), "age": 0.0,
			"velocity": Vector2(side * randf_range(30, 150), randf_range(-70, -10))})


func _draw() -> void:
	if _streak_life > 0.0:
		var from := _streak_from
		var to := _streak_to
		for layer: Array in [[16.0, Color(0.7, 0.7, 0.7, 0.1)], [7.0, Color(0.75, 0.75, 0.75, 0.16)],
				[2.0, Color(0.85, 0.85, 0.85, 0.28)]]:
			var color: Color = layer[1]
			var half: float = layer[0] * _streak_life
			if from.distance_to(to) > 2.0 and half > 0.3:
				draw_polygon(PackedVector2Array([from, to + Vector2(0, -half), to + Vector2(0, half)]),
					PackedColorArray([Color(color, 0.0), Color(color, color.a * _streak_life),
						Color(color, color.a * _streak_life)]))
	if _snapshot != null:
		var size := Vector2(_size, _size)
		for g in _ghosts:
			var t: float = g.age / GHOST_LIFE
			var tint := Color(0.85, 0.85, 0.85, 0.28 * (1.0 - t))
			draw_texture_rect(_snapshot, Rect2(g.at - size / 2.0 - Vector2(0, _raise), size), false, tint)
	for r in _rings:
		var t: float = r.age / RING_LIFE
		draw_set_transform(r.at, 0.0, Vector2(0.4, 1.0))
		draw_arc(Vector2.ZERO, 14.0 + 46.0 * t, 0.0, TAU, 40, Color(0.75, 0.75, 0.75, 0.4 * (1.0 - t)), 5.0 * (1.0 - t), true)
		draw_set_transform(Vector2.ZERO)
	for d in _dust:
		var t: float = d.age / DUST_LIFE
		draw_circle(d.at, 3.0 + 5.0 * t, Color(0.55, 0.55, 0.55, 0.4 * (1.0 - t)))
