class_name CaveBands
extends RefCounted
## Magas pályák (barlang, tó) hálóit vízszintes sávokra bontja, hogy a képernyő fölötti és alatti részüket ne kelljen
## kirajzolni. A kép ugyanaz marad: minden háromszög megvan, csak több darabban.

const TALL := 560.0


## A színpad összes nagyobb, magas hálója; a mozgó vagy csontozott dolgokra nem való.
static func split(scene: Node3D) -> void:
	for node: Node in scene.get_children():
		for one: Node in [node] + node.get_children():
			if one is MeshInstance3D and one.mesh is ArrayMesh and one.mesh.get_surface_count() == 1 and one.skeleton == NodePath("..") and one.mesh.get_aabb().size.y > TALL * 1.5 and one.mesh.surface_get_array_index_len(0) > 900:
				_cut(one)


static func _cut(node: MeshInstance3D) -> void:
	var mesh: ArrayMesh = node.mesh
	var arrays := mesh.surface_get_arrays(0)
	var points: PackedVector3Array = arrays[Mesh.ARRAY_VERTEX]
	var order: PackedInt32Array = arrays[Mesh.ARRAY_INDEX]
	var bands := {}
	for i in range(0, order.size(), 3):
		var key := floori((points[order[i]].y + points[order[i + 1]].y + points[order[i + 2]].y) / 3.0 / TALL)
		if not bands.has(key):
			bands[key] = PackedInt32Array()
		bands[key].append_array(order.slice(i, i + 3))
	if bands.size() < 2:
		return
	var flags := mesh.surface_get_format(0) & (Mesh.ARRAY_FORMAT_CUSTOM_MASK << Mesh.ARRAY_FORMAT_CUSTOM0_SHIFT)
	for key: int in bands:
		var piece := node
		if bands.size() > 1 and key != bands.keys()[0]:
			piece = node.duplicate() as MeshInstance3D
			for child in piece.get_children():
				child.free()
			node.add_child(piece)
			piece.transform = Transform3D.IDENTITY
		var part := ArrayMesh.new()
		part.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, _kept(arrays, bands[key]), [], {}, flags)
		piece.mesh = part


# Ugyanazok a tömbök, de csak az order által használt pontokkal.
static func _kept(arrays: Array, order: PackedInt32Array) -> Array:
	var count: int = arrays[Mesh.ARRAY_VERTEX].size()
	var seats := PackedInt32Array()
	seats.resize(count)
	seats.fill(-1)
	var used := PackedInt32Array()
	for i in order.size():
		var old := order[i]
		if seats[old] < 0:
			seats[old] = used.size()
			used.append(old)
		order[i] = seats[old]
	var some := []
	some.resize(Mesh.ARRAY_MAX)
	for kind in arrays.size():
		if arrays[kind] == null or kind == Mesh.ARRAY_INDEX:
			continue
		var step: int = arrays[kind].size() / count
		var list: Variant = arrays[kind].slice(0, 0)
		list.resize(used.size() * step)
		for i in used.size():
			for n in step:
				list[i * step + n] = arrays[kind][used[i] * step + n]
		some[kind] = list
	some[Mesh.ARRAY_INDEX] = order
	return some
