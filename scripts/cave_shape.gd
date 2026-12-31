class_name CaveShape
extends RefCounted
## Egy barlang alakja a játék síkjában: járatokból és termekből összeolvasztott üreg, benne sziklatömbökkel.
## Minden pontról tudja, milyen messze van a faltól: pozitív = üreg, negatív = szikla (képpont).

const CELL := 24.0

var size: Vector2i
var _far := PackedFloat32Array()


## A holes és a solids sorai: {from, to: Vector2, a, b: a két végének a sugara, flat: ennyiszer laposabb}.
func _init(area: Vector2, holes: Array, solids: Array, rough: FastNoiseLite) -> void:
	size = Vector2i(ceili(area.x / CELL) + 1, ceili(area.y / CELL) + 1)
	_far.resize(size.x * size.y)
	for y in size.y:
		for x in size.x:
			var p := Vector2(x, y) * CELL
			var best := -400.0
			for one: Dictionary in holes:
				var far := _within(p, one)
				# A járatok torkolata lekerekedve olvad össze.
				var mix := maxf(34.0 - absf(far - best), 0.0) / 34.0
				best = maxf(best, far) + mix * mix * 8.5
			best += rough.get_noise_2d(p.x * 1.6, p.y * 1.6) * 26.0 * clampf(best / 90.0 + 0.45, 0.25, 1.0)
			for one: Dictionary in solids:
				best = minf(best, -_within(p, one) + rough.get_noise_2d(p.x * 2.4, p.y * 2.4) * 16.0)
			# A pálya széle mindig szikla.
			if x < 2 or y < 2 or x > size.x - 3 or y > size.y - 3:
				best = minf(best, -40.0)
			_far[y * size.x + x] = best


static func _within(p: Vector2, one: Dictionary) -> float:
	var way: Vector2 = one.to - one.from
	var t := clampf((p - one.from).dot(way) / maxf(1.0, way.length_squared()), 0.0, 1.0)
	var off: Vector2 = p - one.from - way * t
	off.y *= float(one.get("flat", 1.0))
	return lerpf(one.a, one.b, t) - off.length()


func corner(x: int, y: int) -> float:
	return _far[clampi(y, 0, size.y - 1) * size.x + clampi(x, 0, size.x - 1)]


## Milyen messze van a faltól; sziklában negatív.
func at(p: Vector2) -> float:
	var g := p / CELL
	var x := floori(g.x)
	var y := floori(g.y)
	var f := g - Vector2(x, y)
	return lerpf(lerpf(corner(x, y), corner(x + 1, y), f.x), lerpf(corner(x, y + 1), corner(x + 1, y + 1), f.x), f.y)


## Merre van a szabad víz (egységvektor).
func away(p: Vector2) -> Vector2:
	const E := 14.0
	return Vector2(at(p + Vector2(E, 0)) - at(p - Vector2(E, 0)), at(p + Vector2(0, E)) - at(p - Vector2(0, E))).normalized()


## Átlátni-e az egyik pontból a másikba.
func clear(from: Vector2, to: Vector2) -> bool:
	var parts := maxi(1, int(from.distance_to(to) / 30.0))
	for i in range(1, parts):
		if at(from.lerp(to, float(i) / parts)) < 0.0:
			return false
	return true


## Lefelé vagy fölfelé a legközelebbi szikla széle.
func reach(p: Vector2, way: Vector2, most := 1200.0) -> Vector2:
	var far := 0.0
	while far < most and at(p + way * far) > 0.0:
		far += 8.0
	return p + way * far


## Egy rácsnégyzet üreg (hollow) vagy szikla része: körbejárható sokszög, és a fal rajta átmenő szakasza.
func piece(x: int, y: int, hollow: bool) -> Dictionary:
	var spots := PackedVector2Array()
	var edge := PackedVector2Array()
	var places: Array[Vector2i] = [Vector2i(x, y), Vector2i(x + 1, y), Vector2i(x + 1, y + 1), Vector2i(x, y + 1)]
	for k in 4:
		var a := places[k]
		var b := places[(k + 1) % 4]
		var va := corner(a.x, a.y)
		var vb := corner(b.x, b.y)
		if (va > 0.0) == hollow:
			spots.append(Vector2(a) * CELL)
		if (va > 0.0) != (vb > 0.0):
			var cut := (Vector2(a) + Vector2(b - a) * (va / (va - vb))) * CELL
			spots.append(cut)
			edge.append(cut)
	return {"spots": spots, "edge": edge}
