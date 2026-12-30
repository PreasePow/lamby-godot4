extends SceneTree
# Lamby 3D-s figurája nyolc irányból, a bolt ferde kamerájának szögéből: állás, és séta tíz fázisban.
# A docs/tervek/bolt_belseje/lamby.webp képei ezzel készültek. Futtatás a projekt mappájából, létező mappával:
#   godot --path . --fixed-fps 60 --rendering-method gl_compatibility -s tools/kepek/lamby_nyolc_irany.gd -- MAPPA
const E := deg_to_rad(42.0)
const FAZIS := 10
var rig: Node2D
var body: CharacterBody2D

func _initialize() -> void:
	var g := Node2D.new()
	root.add_child(g)
	var fold := StaticBody2D.new()
	var alak := CollisionShape2D.new()
	var sik := WorldBoundaryShape2D.new()
	alak.shape = sik
	fold.add_child(alak)
	fold.position = Vector2(0, 200)
	g.add_child(fold)
	var j: Node = load("res://scenes/player_test.tscn").instantiate()
	for n in j.find_children("*", "", true, false):
		if n is PlayerController:
			body = n
	body.get_parent().remove_child(body)
	body.owner = null
	body.position = Vector2(0, 150)
	g.add_child(body)
	for n in body.find_children("*", "", true, false):
		if n is PlayerRig3D:
			rig = n
	body.TODO_run_speed = 150.0
	rig.select_slot(PlayerRig3D.MAGIC)
	futtat()

func nyugi() -> void:
	rig._blink_timer = 99.0
	rig._look_timer = 99.0
	rig._look_target = Vector2.ZERO
	rig._idle = minf(rig._idle, 0.9)

func var_(s: int) -> void:
	for i in s:
		nyugi()
		await physics_frame

func fenykep(nev: String) -> void:
	rig.set_physics_process(false)
	rig.set_process(false)
	for g: Dictionary in rig._glides.values():
		for m: ShaderMaterial in g.mats:
			m.set_shader_parameter(g.name, g.to)
	rig._draw_scarf(1.0)
	rig._view.size = Vector2i(640, 640)
	var cam: Camera3D = rig._camera
	cam.size = 104.0
	var nap: DirectionalLight3D
	for n in rig._view.get_children():
		if n is DirectionalLight3D:
			nap = n
	var tm: float = rig._model.rotation.y
	var also := 0.0
	var cs: CollisionShape2D = body.get_node("Shape")
	also = -(cs.position.y + cs.shape.get_rect().end.y)
	for k in 8:
		var f := tm - k * TAU / 8.0
		var ir := Vector3(sin(f) * cos(E), sin(E), cos(f) * cos(E))
		var c := Vector3(0, also + 32.0, 0)
		cam.look_at_from_position(c + ir * 200.0, c, Vector3.UP)
		nap.rotation = Vector3(deg_to_rad(-42), f + deg_to_rad(43), 0)
		for q in 3:
			await process_frame
		await RenderingServer.frame_post_draw
		var kep: Image = rig._view.get_texture().get_image()
		kep.save_png("%s/%s_%d.png" % [OS.get_cmdline_user_args()[0], nev, k])
	if nev == "a0":
		print("talp a képen: ", cam.unproject_position(Vector3(0, also, 0)), " also=", also)
	rig.set_physics_process(true)
	rig.set_process(true)

func futtat() -> void:
	await var_(60)
	for q in 900:
		nyugi()
		await physics_frame
		if rig._drawn <= 0.0:
			break
	print('szablya: ', rig._drawn)
	await var_(20)
	await fenykep("a0")
	body.set_move_right(true)
	await var_(90)
	var elozo: float = rig._phase
	for i in FAZIS:
		var cel := i * TAU / FAZIS
		for q in 400:
			nyugi()
			await physics_frame
			var most: float = rig._phase
			var kesz := (elozo <= cel and most >= cel) or (most < elozo and (cel >= elozo or cel <= most))
			elozo = most
			if kesz:
				break
		await fenykep("s%d" % i)
	print("kész")
	quit()
