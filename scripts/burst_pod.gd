class_name BurstPod
extends RailEnemy
## Durranógubó: a tengerfenéken ülő, levegővel telt, borostyánszínű hólyag bordás bőrrel, kunkorodó tüskés levelek között.
## Ha valami nagy nekimegy, azonnal szétdurran; ha Lamby vágja meg, előbb fölfúvódik és lüktet, tehát van idő elúszni. Aztán lassan újranő.
## A robbanás Lambyt is megsebzi. A TODO_ értékek helyőrzők, nem balanszdöntések.

enum Mood { RIPE, SWELL, EMPTY, GROW }

const TODO_FUSE := 1.5
const TODO_BACK := 9.0
const TODO_GROW := 3.0
const TODO_BLAST := 150.0

var room: CaveRoom
var mood := Mood.RIPE
var root := Vector2.ZERO
var _t := 0.0
var _body := Node3D.new()
var _sack := Node3D.new()
var _leaves: Array[Node3D] = []
var _look: ShaderMaterial
var _halo: SoftGlow
var _phase := 0.0


func _init() -> void:
	reach = 52.0


func _ready() -> void:
	add_to_group("enemies")


func settle(where: Vector2, number: int) -> void:
	root = where
	position = heart()
	_phase = number * 1.9
	_look = CrabGiant._shiny(Vector3(0.5, 0.55, 0.6))
	room.stage_of(self).add_child(_body)
	_body.position = Vector3(root.x, -root.y - 6.0, 74)
	_body.add_child(_sack)
	_sack.position = Vector3(0, 14, 0)
	# A hólyag: hosszában bordázott, fölül csücsökbe fut, a bordák közt átdereng a belseje.
	var ink := SolidMesh.new()
	ink.smooth = true
	var skin_ := Color(0.86, 0.42, 0.16)
	var inner := Color(1.0, 0.72, 0.30)
	var line := PackedVector3Array()
	var fat := PackedFloat32Array()
	for i in 15:
		var t := i / 14.0
		line.append(Vector3(4.0 * sin(t * 2.4), t * 62.0, 0))
		fat.append(maxf(0.6, 31.0 * pow(sin(PI * pow(t * 0.97 + 0.02, 0.78)), 0.72)))
	ink.tube(line, fat, skin_.darkened(0.35), skin_, 18)
	for k in 9:
		var a := TAU * k / 9.0
		var rib := PackedVector3Array()
		var thin := PackedFloat32Array()
		for i in 13:
			var t := 0.06 + 0.88 * i / 12.0
			var wide := 31.0 * pow(sin(PI * pow(t * 0.97 + 0.02, 0.78)), 0.72) + 0.8
			rib.append(Vector3(4.0 * sin(t * 2.4) + sin(a + t * 0.9) * wide, t * 62.0, cos(a + t * 0.9) * wide))
			thin.append(2.6 * sin(PI * t) + 0.5)
		ink.tube(rib, thin, Color(inner.r, inner.g, inner.b, 0.15), Color(1.0, 0.86, 0.5, 0.05), 5)
	ink.tube(PackedVector3Array([Vector3(3, 58, 0), Vector3(6, 72, 0), Vector3(14, 80, 0), Vector3(20, 76, 0)]), PackedFloat32Array([4.5, 3.0, 2.2, 1.2]), skin_.darkened(0.2), Color(0.35, 0.75, 0.78), 7)
	CrabGiant._piece(ink, _sack, _look)
	# Kunkorodó levelek, a hátukon puha tüskékkel: nyugalomban körülölelik.
	for k in 6:
		var a := TAU * k / 6.0 + 0.3
		var hold := Node3D.new()
		hold.rotation.y = a
		_body.add_child(hold)
		var leaf := Node3D.new()
		hold.add_child(leaf)
		var green := SolidMesh.new()
		green.smooth = true
		var spine := PackedVector3Array()
		var width := PackedFloat32Array()
		for i in 9:
			var t := i / 8.0
			spine.append(Vector3(16.0 + 30.0 * sin(t * 1.9), 46.0 * pow(t, 1.4) - 2.0, 0))
			width.append(7.0 * pow(1.0 - t, 0.6) + 0.5)
		green.tube(spine, width, Color(0.14, 0.34, 0.33), Color(0.30, 0.62, 0.52), 7)
		for i in 4:
			var foot := spine[2 + i]
			green.tube(PackedVector3Array([foot, foot + Vector3(9, 5, 0), foot + Vector3(15, 12, 0)]), PackedFloat32Array([2.4, 1.6, 0.3]), Color(0.30, 0.62, 0.52), Color(0.85, 0.50, 0.70), 5)
		CrabGiant._piece(green, leaf, _look)
		_leaves.append(leaf)
	_halo = SoftGlow.new(Color(1.0, 0.62, 0.24), 150.0, 0.7, number)
	_halo.position = Vector3(0, 48, 6)
	_body.add_child(_halo)
	begin()


func begin() -> void:
	mood = Mood.RIPE
	_t = 0.0
	_show()


## A hólyag közepe.
func heart() -> Vector2:
	return root - Vector2(0, 46)


func is_ripe() -> bool:
	return mood in [Mood.RIPE, Mood.SWELL]


func is_alive() -> bool:
	return mood == Mood.RIPE


func hit() -> void:
	if mood != Mood.RIPE:
		return
	mood = Mood.SWELL
	_t = 0.0
	CreatureVoice.play(self, "slime_ugras", heart(), -2.0, 0.55)


func burst() -> void:
	if not is_ripe():
		return
	mood = Mood.EMPTY
	_t = 0.0
	var at := heart()
	var player := room.player()
	WaterBlast.burst(room, at, room.water, room)
	room.slam(at, 9.0)
	CreatureVoice.play(self, "slime_pukkan", at, 5.0, 0.42)
	CreatureVoice.play(self, "hinar_csap", at, 1.0, 0.7)
	if player != null and player.global_position.distance_to(at) < TODO_BLAST:
		player.strike((player.global_position - at).normalized() * 560.0)
	for pod in room.pods:
		# A közeli gubók is meggyulladnak.
		if pod != self and pod.heart().distance_to(at) < 260.0:
			pod.hit()
	room.blasted(at)


func _physics_process(delta: float) -> void:
	_time += delta
	_t += delta
	match mood:
		Mood.SWELL:
			if _t >= TODO_FUSE:
				burst()
		Mood.EMPTY:
			if _t > TODO_BACK:
				mood = Mood.GROW
				_t = 0.0
		Mood.GROW:
			if _t > TODO_GROW:
				mood = Mood.RIPE
				_t = 0.0
	_show()


func _show() -> void:
	var breath := 0.03 * sin(_time * 1.7 + _phase)
	var big := 1.0 + breath
	var open := 0.06 * sin(_time * 1.1 + _phase)
	var glow := 0.9 + 0.1 * sin(_time * 1.7 + _phase)
	var flash := 0.0
	match mood:
		Mood.SWELL:
			# Egyre gyorsabban lüktet.
			var k := _t / TODO_FUSE
			var beat := 0.5 + 0.5 * sin(k * k * 34.0)
			big = 1.0 + 0.42 * k + 0.10 * beat
			open = 0.75 * smoothstep(0.0, 0.5, k)
			glow = 1.0 + 1.1 * beat * k
			flash = 0.55 * beat * k
		Mood.EMPTY:
			big = 0.001
			open = 0.95 - 0.7 * smoothstep(2.0, TODO_BACK, _t)
			glow = 0.0
		Mood.GROW:
			big = maxf(0.001, smoothstep(0.0, TODO_GROW, _t))
			open = 0.25 * (1.0 - _t / TODO_GROW)
			glow = big
	_sack.visible = big > 0.01
	_sack.scale = Vector3(big, big * (1.0 - 0.4 * breath), big)
	_sack.rotation.z = 0.06 * sin(_time * 0.9 + _phase)
	for i in _leaves.size():
		_leaves[i].rotation.z = -open + 0.04 * sin(_time * 1.3 + i * 1.1)
	_look.set_shader_parameter("flash", flash)
	_halo.visible = glow > 0.01
	_halo.scale = Vector3.ONE * 150.0 * glow


func _draw() -> void:
	pass
