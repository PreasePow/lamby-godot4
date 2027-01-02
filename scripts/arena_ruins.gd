class_name ArenaRuins
extends RefCounted
## A víztemplomhoz vezető hajdani oszlopsor maradványa az óriási terem hátterében. Megmutatja, mekkora a terem, és mennyit haladt benne a harc.

const MARBLE := Color(0.50, 0.60, 0.62)
const SHADE := Color(0.30, 0.38, 0.43)
const GLOW := Color(0.42, 0.95, 0.98)
# Oszloponként: hely, magasság (0: csak a talapzata maradt), dőlés, és összeér-e gerendával a következővel.
const ROW: Array[Array] = [[2960, 640, 0.0, true], [3330, 640, 0.01, false], [3880, 330, -0.05, false], [4440, 600, 0.02, false], [4820, 150, 0.0, false], [5260, 640, 0.0, true], [5630, 620, -0.01, true], [6000, 640, 0.0, false],
	[6620, 260, 0.07, false], [7040, 560, -0.02, false], [7560, 640, 0.0, true], [7930, 640, 0.01, false], [8420, 210, -0.06, false]]
# Lámpások az oszlopok tövében: hely és erő.
const LAMPS: Array[Array] = [[3145, 1.0], [4440, 0.9], [5445, 1.0], [6000, 0.8], [7040, 0.9], [7745, 1.0]]
const Z := -255.0


## A fényei még a szikla sütése előtt kellenek.
static func lights(room: ArenaRoom) -> Array[Dictionary]:
	var all: Array[Dictionary] = []
	for one in LAMPS:
		var foot := room.shape.reach(Vector2(one[0], 1450), Vector2.DOWN)
		all.append({"at": Vector3(foot.x, -foot.y + 190.0, -170.0), "tone": Color(0.20, 0.52, 0.62) * (one[1] as float), "wide": 400.0, "gem": true})
	return all


## Oszloponként külön háló készül (put), hogy ami nincs a képen, azt ne kelljen kirajzolni.
static func build(room: ArenaRoom, scene: Node3D, put: Callable) -> void:
	# Egyelemű tömb, hogy a lenti függvény is az épp készülő hálóba rajzoljon.
	var inks: Array[SolidMesh] = [SolidMesh.new()]
	var rng := RandomNumberGenerator.new()
	rng.seed = 77
	var tone := func(color: Color, at: Vector3, share := 1.0) -> Color:
		var light := room.light_at(at + Vector3(0, 0, 60))
		return Color(color.r * (light.r + 0.030) * share, color.g * (light.g + 0.048) * share, color.b * (light.b + 0.062) * share, 1.0)
	var block := func(at: Vector3, size: Vector3, color: Color, turn := Basis.IDENTITY) -> void:
		inks[0].box(at, size, tone.call(color.lightened(0.14), at), tone.call(color.darkened(0.2), at), turn)
	for i in ROW.size():
		inks[0] = SolidMesh.new()
		var ink := inks[0]
		var x: float = ROW[i][0]
		var tall: float = ROW[i][1]
		var foot := Vector3(x, -room.shape.reach(Vector2(x, 1450), Vector2.DOWN).y + 52.0, Z)
		var turn := Basis(Vector3.BACK, ROW[i][2])
		block.call(foot + Vector3(0, -24, 0), Vector3(150, 34, 110), MARBLE)
		block.call(foot + Vector3(0, 10, 0), Vector3(124, 20, 96), MARBLE.lightened(0.05))
		var drums := ceili(tall / 92.0)
		for d in drums:
			var low := 30.0 + d * 92.0
			var high := minf(low + 90.0, 30.0 + tall)
			var off := Vector3(rng.randf_range(-3, 3), 0, rng.randf_range(-3, 3))
			var worn := rng.randf_range(-0.06, 0.06)
			for k in 12:
				var a := TAU * k / 12.0
				var chip := rng.randf_range(0.0, 34.0) if d == drums - 1 and tall < 600.0 else 0.0
				var from := foot + off + turn * Vector3(cos(a) * 38.0, low, sin(a) * 30.0)
				var to := foot + off + turn * Vector3(cos(a) * 36.0, maxf(low + 12.0, high - chip), sin(a) * 28.0)
				ink.tube(PackedVector3Array([from, to]), PackedFloat32Array([13.5, 12.8]), tone.call(MARBLE.darkened(0.14 - worn), from), tone.call(MARBLE.lightened(worn + 0.02), to), 6)
			ink.ball(foot + off + turn * Vector3(0, high - 8.0, 0), Vector3(40, 9, 32), tone.call(SHADE, foot + Vector3(0, high, 0)), 10, 4)
		if tall >= 600.0:
			block.call(foot + turn * Vector3(0, tall + 30.0, 0), Vector3(104, 20, 84), MARBLE)
			block.call(foot + turn * Vector3(0, tall + 50.0, 0), Vector3(132, 26, 104), MARBLE.lightened(0.07))
			if ROW[i][3] as bool:
				var next: float = ROW[i + 1][0]
				var parts := 5
				for k in parts:
					var at := foot + Vector3(lerpf(0.0, next - x, (k + 0.5) / parts), tall + 76.0 + rng.randf_range(-2, 2), 0)
					block.call(at, Vector3((next - x) / parts - 3.0, 52, 92), SHADE.lightened(0.16 + rng.randf_range(-0.05, 0.05)), Basis(Vector3.BACK, rng.randf_range(-0.012, 0.012)))
					block.call(at + Vector3(0, 52, 6), Vector3((next - x) / parts - 2.0, 14, 108), MARBLE)
		else:
			# Ami letört róla, a tövében hever.
			for k in 3:
				var at := foot + Vector3((90.0 + k * 84.0) * (1.0 if i % 2 else -1.0), -18.0 + rng.randf_range(-8, 8), 46.0 + k * 9.0)
				var lie := Vector3(1, rng.randf_range(-0.16, 0.16), rng.randf_range(-0.5, 0.5)).normalized()
				var half := rng.randf_range(24, 38)
				ink.tube(PackedVector3Array([at - lie * half, at - lie * (half - 4.0), at + lie * (half - 4.0), at + lie * half]), PackedFloat32Array([22, 29, 29, 23]), tone.call(MARBLE.darkened(0.16), at), tone.call(MARBLE, at), 12)
		put.call(ink)
	for i in LAMPS.size():
		inks[0] = SolidMesh.new()
		var ink := inks[0]
		var x: float = LAMPS[i][0]
		var foot := Vector3(x, -room.shape.reach(Vector2(x, 1450), Vector2.DOWN).y + 40.0, Z + 62.0)
		block.call(foot, Vector3(46, 20, 40), MARBLE)
		ink.tube(PackedVector3Array([foot + Vector3(0, 18, 0), foot + Vector3(0, 120, 0), foot + Vector3(0, 132, 0)]), PackedFloat32Array([7, 5, 13]), tone.call(SHADE, foot), tone.call(MARBLE, foot + Vector3(0, 120, 0)), 8)
		ink.ball(foot + Vector3(0, 152, 0), Vector3(17, 22, 17), Color(0.34, 0.78, 0.82, 0.0), 10, 7)
		var halo := SoftGlow.new(GLOW, 250.0, 0.55 * (LAMPS[i][1] as float), i * 0.21)
		scene.add_child(halo)
		halo.position = foot + Vector3(0, 152, 30)
		put.call(ink)
