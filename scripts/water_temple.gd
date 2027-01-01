class_name WaterTemple
extends Node3D
## A víztemplom homlokzata az óriási terem végében: lépcső, oszlopsor, kétszárnyú kapu, fölötte a víz jele.
## A mélység óriásának a kulcsa nyitja. Nyitáskor sorban kigyulladnak a lámpásai, a jel és a kapu vonalai.

const MARBLE := Color(0.62, 0.74, 0.76)
const SHADE := Color(0.34, 0.44, 0.50)
const GOLD := Color(0.90, 0.70, 0.32)
const LIGHT := Color(0.42, 0.95, 0.98)
const WARM := Color(1.0, 0.78, 0.40)
# Félszélesség, a kapu félszélessége és magassága, az oszlopok magassága.
const WIDE := 540.0
const DOOR := Vector2(112, 372)
const TALL := 520.0
const STEPS := 8
const GABLE := 210.0
const RISE := 15.0
# A két saroktorony helye és magassága.
const TOWER := Vector2(640, 900)

var room: ArenaRoom
var open := false
var _foot := Vector2.ZERO
# Hol tart a kinyílás (negatív = zárva).
var _t := -1.0
var _leaves: Array[Node3D] = []
var _glows: Array[SoftGlow] = []
var _lines := ShaderMaterial.new()
var _key: Node3D
var _windows: Array[Vector3] = []


func build(foot: Vector2, look: ShaderMaterial, inked: ShaderMaterial) -> void:
	_foot = foot
	position = Vector3(foot.x, -foot.y, -150)
	var tone := func(color: Color, at: Vector3, share := 1.0) -> Color:
		var light := room.light_at(Vector3(foot.x + at.x, at.y - foot.y, 0))
		# A kő magától is dereng egy kicsit, hogy a terem végéből is látszódjon.
		return Color(color.r * (light.r * 1.1 + 0.15) * share, color.g * (light.g * 1.1 + 0.22) * share, color.b * (light.b * 1.1 + 0.25) * share, 1.0)
	var ink := SolidMesh.new()
	var block := func(at: Vector3, size: Vector3, color: Color) -> void:
		ink.box(at, size, tone.call(color.lightened(0.14), at), tone.call(color.darkened(0.18), at))
	# Lépcsők, mindegyik kicsit beljebb; a szélük kopott.
	for i in STEPS:
		var half := WIDE + 150.0 - i * 19.0
		var low := i * RISE - 8.0
		var near := 146.0 - i * 11.0
		for k in 22:
			var a := lerpf(-half, half, k / 22.0)
			var b := lerpf(-half, half, (k + 1) / 22.0)
			var stone := MARBLE.lerp(SHADE, 0.10 * (i % 2) + 0.05 * sin(k * 2.7 + i))
			var shade := func(x: float, more: float) -> Color: return tone.call(stone.darkened(0.30 - more), Vector3(x, low, 0))
			ink.quad(Vector3(a, low, near), Vector3(b, low, near), Vector3(b, low + RISE, near), Vector3(a, low + RISE, near), shade.call(a, 0.0), shade.call(b, 0.0), shade.call(b, 0.14), shade.call(a, 0.14))
			ink.quad(Vector3(a, low + RISE, near), Vector3(b, low + RISE, near), Vector3(b, low + RISE, near - 190.0), Vector3(a, low + RISE, near - 190.0), shade.call(a, 0.34), shade.call(b, 0.34), shade.call(b, 0.24), shade.call(a, 0.24))
		ink.done()
	var base := STEPS * RISE - 7.0
	# Hátfal kváderekből, középen a kapu nyílásával.
	var row := 0
	var y := base
	while y < base + TALL:
		var x := -WIDE + 30.0 - (54.0 if row % 2 else 0.0)
		while x < WIDE - 30.0:
			var left := maxf(x, -WIDE + 30.0)
			var right := minf(x + 108.0, WIDE - 30.0)
			var middle := (left + right) * 0.5
			var arch := DOOR.y - DOOR.x + 12.0 + sqrt(maxf(0.0, 1.0 - pow(clampf(middle / (DOOR.x + 20.0), -1.0, 1.0), 2.0))) * (DOOR.x + 10.0)
			if right - left > 12.0 and (absf(middle) > DOOR.x + 42.0 or y - base > arch + 12.0):
				var worn := 0.10 * sin(middle * 0.37 + row * 2.1)
				block.call(Vector3(middle, y, -44.0 + 2.0 * sin(middle + row)), Vector3(right - left - 2.0, 45.0, 54.0), SHADE.lightened(0.08 + worn))
			x += 108.0
		y += 47.0
		row += 1
	# Faragott fülkék, bennük hullámdíszes vázák.
	for x: float in [-366.0, 366.0]:
		var dark := Color(0.03, 0.07, 0.09)
		ink.quad(Vector3(x - 46, base + 70, -15), Vector3(x + 46, base + 70, -15), Vector3(x + 46, base + 250, -15), Vector3(x - 46, base + 250, -15), dark, dark, dark.lightened(0.05), dark.lightened(0.05))
		for side: float in [-1.0, 1.0]:
			block.call(Vector3(x + side * 50.0, base + 62, -8), Vector3(13, 200, 26), MARBLE)
		block.call(Vector3(x, base + 250, -8), Vector3(124, 16, 30), MARBLE.lightened(0.05))
		block.call(Vector3(x, base + 54, -6), Vector3(124, 16, 34), MARBLE)
		ink.tube(PackedVector3Array([Vector3(x, base + 70, -4), Vector3(x, base + 84, -4), Vector3(x, base + 128, -4), Vector3(x, base + 160, -4), Vector3(x, base + 172, -4), Vector3(x, base + 182, -4)]), PackedFloat32Array([16, 20, 34, 24, 13, 19]), tone.call(GOLD.darkened(0.35), Vector3(x, base + 90, 0)), tone.call(GOLD, Vector3(x, base + 180, 0)), 14)
	# Oszlopok: talapzat, bordás törzs, levélgalléros fejezet.
	for x: float in [-490.0, -366.0 - 76.0, -290.0, -186.0, 186.0, 290.0, 366.0 + 76.0, 490.0]:
		block.call(Vector3(x, base, 34), Vector3(76, 14, 76), MARBLE)
		block.call(Vector3(x, base + 14, 34), Vector3(66, 12, 66), MARBLE.lightened(0.06))
		for k in 12:
			var a := TAU * k / 12.0
			var at := Vector3(x + cos(a) * 21.0, base + 26.0, 34 + sin(a) * 21.0)
			ink.tube(PackedVector3Array([at, at + Vector3(0, (TALL - 76.0) * 0.5, 0), at + Vector3(-cos(a) * 3.6, TALL - 76.0, -sin(a) * 3.6)]), PackedFloat32Array([7.8, 7.6, 6.6]), tone.call(MARBLE.darkened(0.10), at), tone.call(MARBLE.lightened(0.10), at + Vector3(0, TALL, 0)), 6)
			var leaf := Vector3(x + cos(a) * 20.0, base + TALL - 54.0, 34 + sin(a) * 20.0)
			ink.tube(PackedVector3Array([leaf, leaf + Vector3(cos(a) * 9.0, 15, sin(a) * 9.0), leaf + Vector3(cos(a) * 19.0, 20, sin(a) * 19.0), leaf + Vector3(cos(a) * 22.0, 12, sin(a) * 22.0)]), PackedFloat32Array([7, 6, 4, 1.5]), tone.call(GOLD.darkened(0.4), leaf), tone.call(GOLD, leaf), 5)
		block.call(Vector3(x, base + TALL - 28.0, 34), Vector3(82, 28, 82), MARBLE)
	# Gerenda, fogazott párkány és háromszögű oromzat.
	var top := base + TALL
	block.call(Vector3(0, top, 14), Vector3(WIDE * 2.0, 40, 120), MARBLE)
	block.call(Vector3(0, top + 40, 20), Vector3(WIDE * 2.0 + 56.0, 16, 140), MARBLE.lightened(0.08))
	for i in 29:
		block.call(Vector3((i - 14) * 36.0, top + 22, 80), Vector3(18, 17, 10), MARBLE.darkened(0.08))
	# A gerendán végigfutó aranyozott hullám.
	var frieze := PackedVector3Array()
	var slim := PackedFloat32Array()
	for i in 97:
		var t := i / 96.0
		frieze.append(Vector3(lerpf(-WIDE + 24.0, WIDE - 24.0, t), top + 12.0 + 6.0 * sin(t * TAU * 12.0), 76))
		slim.append(2.8)
	ink.tube(frieze, slim, tone.call(GOLD, Vector3(0, top, 60), 1.2), tone.call(GOLD, Vector3(0, top, 60), 1.2), 5)
	var gable := PackedVector2Array([Vector2(-WIDE - 22.0, top + 56), Vector2(WIDE + 22.0, top + 56), Vector2(0, top + 56 + GABLE)])
	ink.prism(gable, 50.0, -50.0, tone.call(SHADE.lightened(0.12), Vector3(0, top + 120, 30)), tone.call(SHADE, Vector3(0, top + 120, 0)))
	for side: float in [-1.0, 1.0]:
		var from := Vector3(side * (WIDE + 40.0), top + 56, 28)
		var to := Vector3(0, top + 62 + GABLE, 28)
		ink.beam(from, to, 30.0, tone.call(MARBLE.lightened(0.12), to), tone.call(MARBLE.darkened(0.12), from))
		_statue(ink, tone, Vector3(side * (WIDE + 30.0), top + 56, 20), -side)
	# Saroktornyok: kváderek, ablakrések, kupola, a csúcsán aranycsepp.
	for side: float in [-1.0, 1.0]:
		var x := side * TOWER.x
		var level := 0
		var h := 0.0
		while h < TOWER.y:
			var half := 92.0 - 10.0 * smoothstep(0.0, TOWER.y, h)
			for k in 3:
				var w := half * 2.0 / 3.0
				block.call(Vector3(x - half + w * (k + 0.5) + (8.0 if level % 2 else -8.0) * (0.0 if k == 1 else 0.5), h, -30.0 + 2.0 * sin(k + level * 1.7)), Vector3(w - 2.0, 48.0, 150.0), SHADE.lightened(0.14 + 0.07 * sin(level * 1.9 + k * 2.3)))
			h += 50.0
			level += 1
		for ring: float in [0.30, 0.62, 1.0]:
			block.call(Vector3(x, TOWER.y * ring, -30), Vector3(206, 20, 172), MARBLE)
		for hole: float in [0.40, 0.72]:
			var at := Vector3(x, TOWER.y * hole, 46.5)
			var night_ := Color(0.02, 0.05, 0.07)
			ink.quad(at + Vector3(-17, 0, 0), at + Vector3(17, 0, 0), at + Vector3(17, 96, 0), at + Vector3(-17, 96, 0), night_, night_, night_, night_)
			block.call(at + Vector3(0, 96, 2), Vector3(54, 13, 16), MARBLE)
			block.call(at + Vector3(0, -13, 2), Vector3(54, 13, 20), MARBLE)
			_windows.append(at + Vector3(0, 48, 14))
		_dome(ink, tone, Vector3(x, TOWER.y + 20.0, -30), 92.0)
	# Középen, hátrébb a nagy kupola egy dobon.
	for k in 16:
		var a := PI * k / 15.0
		var at := Vector3(cos(a) * 205.0, top + 90.0, -96.0 + sin(a) * 30.0)
		block.call(at, Vector3(34, 190, 30), SHADE.lightened(0.12 if k % 2 else 0.22))
	_dome(ink, tone, Vector3(0, top + 276.0, -96), 226.0)
	# A boltív mögötti fal: ne maradjon rés a kváderek és az ív között.
	for i in 13:
		var a := PI * i / 12.0
		var at := Vector3(cos(a) * (DOOR.x + 74.0), base + DOOR.y - DOOR.x + sin(a) * (DOOR.x + 74.0), -48)
		ink.box(at - Vector3(0, 46, 0), Vector3(104, 92, 46), tone.call(SHADE.lightened(0.10), at), tone.call(SHADE.lightened(0.02), at))
	# A kapu kerete boltozattal.
	for i in 17:
		var a := PI * i / 16.0
		var at := Vector3(cos(a) * (DOOR.x + 18.0), base + DOOR.y - DOOR.x + sin(a) * (DOOR.x + 18.0), -4)
		var worn := 0.05 * sin(i * 2.3)
		ink.box(at - Vector3(0, 14, 0), Vector3(34, 27, 52), tone.call(MARBLE.lightened(0.08 + worn), at), tone.call(MARBLE.darkened(0.14), at), Basis(Vector3.BACK, a))
	for side: float in [-1.0, 1.0]:
		for k in 7:
			block.call(Vector3(side * (DOOR.x + 19.0), base + k * 37.2, -4), Vector3(36, 36.0, 54), MARBLE)
	# Mögötte a sötét csarnok és a belső fény helye.
	var night := Color(0.015, 0.035, 0.05)
	ink.quad(Vector3(-DOOR.x - 10, base, -70), Vector3(DOOR.x + 10, base, -70), Vector3(DOOR.x + 10, base + DOOR.y + 16, -70), Vector3(-DOOR.x - 10, base + DOOR.y + 16, -70), night, night, night, night)
	_add(ink, self, look, inked.next_pass)
	_doors(base, tone, look, inked.next_pass)
	_marks(base, top)
	# Lámpások a lépcsőn, kétoldalt kettő-kettő.
	for x: float in [-250.0, -150.0, 150.0, 250.0]:
		var lamp := SolidMesh.new()
		var at := Vector3(x, RISE * (2.0 if absf(x) > 200.0 else 5.0), 130.0 if absf(x) > 200.0 else 96.0)
		lamp.box(at, Vector3(20, 10, 20), tone.call(MARBLE, at), tone.call(SHADE, at))
		lamp.tube(PackedVector3Array([at + Vector3(0, 8, 0), at + Vector3(0, 92, 0)]), PackedFloat32Array([4.2, 3.2]), tone.call(GOLD.darkened(0.3), at), tone.call(GOLD, at), 8)
		lamp.ball(at + Vector3(0, 104, 0), Vector3(13, 15, 13), Color(WARM.r, WARM.g, WARM.b, 0.0) * Color(0.20, 0.16, 0.14, 1.0), 10, 7)
		lamp.box(at + Vector3(0, 117, 0), Vector3(20, 5, 20), tone.call(GOLD, at), tone.call(GOLD.darkened(0.3), at))
		_add(lamp, self, look, inked.next_pass)
		_glow(at + Vector3(0, 104, 16), WARM, 190.0, 1.0)


# Bordás kupola, a csúcsán aranyozott cseppel.
func _dome(ink: SolidMesh, tone: Callable, foot: Vector3, wide: float) -> void:
	const AROUND := 18
	const ROWS := 7
	for r in ROWS:
		for k in AROUND:
			var spot := func(row: int, turn: int) -> Vector3:
				var t := row / float(ROWS)
				var a := TAU * turn / AROUND
				var out := wide * cos(t * PI * 0.5) * (1.0 + 0.05 * sin(t * PI))
				return foot + Vector3(cos(a) * out, sin(t * PI * 0.5) * wide * 1.05, sin(a) * out * 0.55)
			var low := MARBLE.lerp(Color(0.24, 0.52, 0.56), 0.75).darkened(0.16 if k % 2 else 0.0)
			ink.quad(spot.call(r, k + 1), spot.call(r, k), spot.call(r + 1, k), spot.call(r + 1, k + 1), tone.call(low.darkened(0.15), spot.call(r, k)), tone.call(low.darkened(0.15), spot.call(r, k + 1)), tone.call(low.lightened(0.05), spot.call(r + 1, k + 1)), tone.call(low.lightened(0.05), spot.call(r + 1, k)))
	ink.done()
	var tip := foot + Vector3(0, wide * 1.05, 0)
	var big := 0.5 + wide / 226.0 * 0.5
	ink.tube(PackedVector3Array([tip - Vector3(0, 6, 0), tip + Vector3(0, 12, 0) * big, tip + Vector3(0, 30, 0) * big, tip + Vector3(0, 52, 0) * big, tip + Vector3(0, 84, 0) * big]), PackedFloat32Array([14.0 * big, 8.0 * big, 19.0 * big, 14.0 * big, 0.6]), tone.call(GOLD.darkened(0.2), tip, 1.3), tone.call(GOLD.lightened(0.15), tip, 1.3), 12)


# Ágaskodó kőhal az oromzat sarkán; side: merre néz.
func _statue(ink: SolidMesh, tone: Callable, foot: Vector3, side: float) -> void:
	var stone := MARBLE.darkened(0.05)
	var line := PackedVector3Array()
	var fat := PackedFloat32Array()
	for i in 12:
		var t := i / 11.0
		line.append(foot + Vector3(side * (26.0 * sin(t * 4.4) - 10.0 * t), 12.0 + 118.0 * t, 8.0 * sin(t * 3.0)))
		fat.append(lerpf(5.0, 20.0, smoothstep(0.0, 0.75, t)) * (1.0 - 0.45 * smoothstep(0.86, 1.0, t)))
	ink.box(foot, Vector3(60, 14, 60), tone.call(MARBLE, foot), tone.call(SHADE, foot))
	ink.tube(line, fat, tone.call(stone.darkened(0.25), foot), tone.call(stone, foot + Vector3(0, 120, 0)), 9)
	for k in 5:
		var root := line[2 + k * 2]
		ink.tube(PackedVector3Array([root, root + Vector3(-side * (18.0 + 4.0 * k), 12, 0), root + Vector3(-side * (30.0 + 5.0 * k), 30, 0)]), PackedFloat32Array([7, 4.5, 0.8]), tone.call(stone.darkened(0.2), root), tone.call(stone.lightened(0.1), root), 5)


func _add(ink: SolidMesh, parent: Node3D, look: Material, line: Material) -> MeshInstance3D:
	var node := MeshInstance3D.new()
	node.mesh = ink.mesh()
	node.material_override = look
	node.material_overlay = line
	node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	parent.add_child(node)
	return node


func _glow(at: Vector3, tone: Color, wide: float, power: float) -> void:
	var glow := SoftGlow.new(tone, wide, power, at.x * 0.01)
	glow.position = at
	glow.visible = false
	add_child(glow)
	_glows.append(glow)


# Két kőszárny, rajtuk hullámvonalas faragás; középen a zár.
func _doors(base: float, tone: Callable, look: Material, line: Material) -> void:
	for side: float in [-1.0, 1.0]:
		var leaf := Node3D.new()
		leaf.position = Vector3(0, base, -28)
		add_child(leaf)
		_leaves.append(leaf)
		var ink := SolidMesh.new()
		var face := PackedVector2Array([Vector2(0, 0), Vector2(DOOR.x, 0), Vector2(DOOR.x, DOOR.y - DOOR.x)])
		for i in range(1, 7):
			var a := PI * 0.5 * i / 6.0
			face.append(Vector2(cos(a) * DOOR.x, DOOR.y - DOOR.x + sin(a) * DOOR.x))
		if side < 0.0:
			for i in face.size():
				face[i].x = -face[i].x
			face.reverse()
		ink.prism(face, 9.0, -9.0, tone.call(SHADE.lightened(0.20), Vector3(0, 120, 0), 1.15), tone.call(SHADE, Vector3(0, 120, 0)))
		for k in 4:
			var wave := PackedVector3Array()
			var fat := PackedFloat32Array()
			for i in 13:
				var t := i / 12.0
				wave.append(Vector3(side * lerpf(12.0, DOOR.x - 12.0, t), 44.0 + k * 62.0 + sin(t * TAU + k * 0.8) * 10.0, 10.0))
				fat.append(3.8)
			ink.tube(wave, fat, tone.call(GOLD, Vector3(0, 80, 0), 1.2), tone.call(GOLD, Vector3(0, 80, 0), 1.2), 5)
		_add(ink, leaf, look, line)


# A víz jele az oromzaton, és a kapu körüli vonalak: nyitásig sötétek.
func _marks(base: float, top: float) -> void:
	_lines.shader = preload("res://shaders/temple_mark.gdshader")
	_lines.set_shader_parameter("lit", 0.0)
	_lines.set_shader_parameter("tone", Vector3(LIGHT.r, LIGHT.g, LIGHT.b))
	var ink := SolidMesh.new()
	ink.smooth = true
	var drop := PackedVector3Array()
	var fat := PackedFloat32Array()
	for i in 33:
		var a := TAU * i / 32.0
		var narrow := pow(0.5 - 0.5 * cos(a), 0.62)
		drop.append(Vector3(sin(a) * 52.0 * narrow, top + 140.0 + cos(a) * 66.0, 54))
		fat.append(5.2)
	ink.tube(drop, fat, Color(0.2, 0, 0), Color(0.2, 0, 0), 6)
	for k in 2:
		var wave := PackedVector3Array()
		var thin := PackedFloat32Array()
		for i in 15:
			var t := i / 14.0
			wave.append(Vector3(lerpf(-33, 33, t), top + 112.0 + k * 25.0 + sin(t * TAU) * 7.0, 55))
			thin.append(3.8)
		ink.tube(wave, thin, Color(0.3, 0, 0), Color(0.3, 0, 0), 5)
	# A kapu két oldalán fölfutó vonal; a COLOR.r mondja meg, mikor gyullad ki (0..1).
	for side: float in [-1.0, 1.0]:
		for i in 14:
			var t := i / 14.0
			var a := PI * 0.5 * maxf(0.0, (t - 0.55) / 0.45)
			var b := PI * 0.5 * maxf(0.0, (t + 1.0 / 14.0 - 0.55) / 0.45)
			var out := DOOR.x + 44.0
			var from := Vector3(side * out * cos(a), base + minf(t / 0.55, 1.0) * (DOOR.y - DOOR.x) + sin(a) * out, 26)
			var to := Vector3(side * out * cos(b), base + minf((t + 1.0 / 14.0) / 0.55, 1.0) * (DOOR.y - DOOR.x) + sin(b) * out, 26)
			ink.tube(PackedVector3Array([from, to]), PackedFloat32Array([4.4, 4.4]), Color(0.45 + 0.5 * t, 0, 0), Color(0.45 + 0.5 * t, 0, 0), 5)
	var node := _add(ink, self, _lines, null)
	node.material_overlay = null
	_glow(Vector3(0, top + 140.0, 72), LIGHT, 620.0, 0.9)
	for at in _windows:
		_glow(at, LIGHT, 210.0, 0.8)
	_glow(Vector3(0, base + 170.0, 10), Color(0.75, 0.98, 1.0), 860.0, 1.1)


## Amit Lamby a kapunál tehet: ha nála van a kulcs, kinyitja.
func offer() -> Dictionary:
	return {"at": _foot + Vector2(0, -100), "high": Vector3(_foot.x, -_foot.y + 230.0, 0), "reach": 230.0, "first": true, "words": "KINYITOM",
		"ready": func() -> bool: return not open and RoomWorld.keys.has("viztemplom"), "use": func(_who: PlayerController) -> int:
			unlock()
			return 0}


func unlock() -> void:
	if open:
		return
	open = true
	_t = 0.0
	_key = CrabGiant.key_model()
	_key.scale = Vector3.ONE * 1.6
	add_child(_key)
	var from := room.player().global_position
	_key.position = Vector3(from.x - _foot.x, _foot.y - from.y + 10.0, 180)
	_key.set_meta("from", _key.position)


func _physics_process(delta: float) -> void:
	if _t < 0.0:
		return
	_t += delta
	# 0–1,6: a kulcs a zárhoz úszik és elfordul; utána fény fut végig, 3,2-től nyílnak a szárnyak.
	var middle := Vector3(0, STEPS * RISE + 150.0, 0)
	if _key != null:
		var k := smoothstep(0.2, 1.3, _t)
		_key.position = (_key.get_meta("from") as Vector3).lerp(middle, k) + Vector3(0, 26.0 * sin(PI * k), 0)
		_key.rotation = Vector3(0, TAU * k, PI * 0.5 * smoothstep(1.4, 1.8, _t))
		_key.visible = _t < 2.3
	_lines.set_shader_parameter("lit", clampf((_t - 1.7) / 1.5, 0.0, 1.2))
	for i in _glows.size():
		_glows[i].visible = _t > (1.8 + 0.28 * i if i < 4 else 2.0 if i == 4 else 2.4 + 0.2 * (i - 5) if i < _glows.size() - 1 else 3.2)
	var wide := smoothstep(3.2, 6.0, _t)
	for i in 2:
		_leaves[i].position.x = (-1.0 if i == 0 else 1.0) * wide * (DOOR.x - 8.0)
	if _t > 3.2 and _t < 6.0:
		if Engine.get_physics_frames() % 6 == 0:
			room.jolt.emit(1.6)
			room.puff(_foot + Vector2(randf_range(-150, 150), -60), 2)
	if _t < 7.4:
		room.scene.emit({"at": _foot + Vector2(0, lerpf(-270.0, -470.0, smoothstep(2.6, 4.6, _t))), "close": lerpf(0.95, 0.64, smoothstep(2.6, 4.6, _t))})
	elif _t - delta < 7.4:
		room.scene.emit({})
