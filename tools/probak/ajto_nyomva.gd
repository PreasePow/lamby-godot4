extends "res://tools/probak/proba.gd"
# Belépés a boltba nyomva tartott iránnyal (kar és billentyű, 16 irány): nem dobja ki, és nem fut ki a falon át.


func run() -> void:
	var shop: ShopRoom = world._built.shop
	var thrown := []
	var outside := []
	for i in 16:
		var way := Vector2.from_angle(TAU * i / 16.0)
		await put("town", world._built.town.doors[0].x)
		await tap(KEY_E)
		await until(func() -> bool: return world._stage == RoomWorld.Stage.INSIDE, 200)
		var out := false
		for k in 60:
			hud.move_changed.emit(way)
			await physics_frame
			var at := shop.spot
			out = out or not shop.leaving and not (at.y > 240.0 and at.x > ShopRoom.DOOR_X.x - 1.0 and at.x < ShopRoom.DOOR_X.y + 1.0) and not ShopRoom.OPEN.any(func(area: Rect2) -> bool: return area.grow(1.0).has_point(at))
			if world._stage != RoomWorld.Stage.INSIDE:
				break
		if world._stage != RoomWorld.Stage.INSIDE and way.y < 0.9:
			thrown.append(roundi(rad_to_deg(way.angle())))
		if out:
			outside.append("%d fok: %s" % [roundi(rad_to_deg(way.angle())), shop.spot])
		hud.move_changed.emit(Vector2.ZERO)
	check("belépéskor nyomva tartott irány nem dobja ki", thrown.is_empty(), thrown)
	check("belépéskor nyomva tartott irányban nem megy ki a falon át", outside.is_empty(), outside)
