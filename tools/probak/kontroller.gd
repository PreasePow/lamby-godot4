extends "res://tools/probak/proba.gd"
# Kontroller: minden művelet gombbal és karral, menü, átállítás, betanítás mentéssel, lecsatlakozás, bolt, billentyűzet átállítása.

const PAD := 40
var pads: PadControls
var bindings: ControlBindings
var menu: SettingsMenu


func waits() -> bool:
	return false


func press(code: JoyButton, down: bool, which := PAD) -> void:
	var event := InputEventJoypadButton.new()
	event.device = which
	event.button_index = code
	event.pressed = down
	Input.parse_input_event(event)
	Input.flush_buffered_events()


func hit(code: JoyButton, held := 2, which := PAD) -> void:
	press(code, true, which)
	await steps(held)
	press(code, false, which)
	await steps(1)


func lean(axis: JoyAxis, value: float, which := PAD) -> void:
	var event := InputEventJoypadMotion.new()
	event.device = which
	event.axis = axis
	event.axis_value = value
	Input.parse_input_event(event)
	Input.flush_buffered_events()


func spells() -> Array:
	return rig.get_children().filter(func(node: Node) -> bool: return node is MagicBurst and not node.is_queued_for_deletion())


func calm() -> void:
	await until(func() -> bool: return rig._action == -1 and spells().is_empty(), 240)


func bind(action: String) -> Button:
	return menu.pad_page.find_child("Bind_" + action, true, false)


func focus() -> Control:
	return root.gui_get_focus_owner()


# A Godot leképezésének mása: a nyers bemenetből (b3, +a1, h0.1) melyik kimenet lesz, és mekkora.
func mapped(mapping: String, raw: String, value := 1.0) -> Array:
	for part in mapping.split(",").slice(2):
		var out := part.get_slice(":", 0)
		var input := part.get_slice(":", 1)
		if out in ["", "platform"]:
			continue
		if not raw.begins_with("a"):
			if input == raw:
				return [out, 1.0]
			continue
		var turned := input.ends_with("~")
		var core := input.trim_suffix("~").trim_prefix("+").trim_prefix("-")
		var v := -value if turned else value
		if core != raw or input.begins_with("+") and v < 0.0 or input.begins_with("-") and v >= 0.0:
			continue
		var half := input.begins_with("+") or input.begins_with("-")
		if out.begins_with("dp"):
			return [out, absf(v)]
		if half:
			v = v * 2.0 - 1.0
		if out.ends_with("trigger"):
			v = 0.5 + v * 0.5
		return [out, v]
	return ["", 0.0]


func run() -> void:
	pads = hud.get_children().filter(func(node: Node) -> bool: return node is PadControls)[0]
	bindings = ControlBindings.shared()
	menu = hud.settings()
	var n := 0
	var halted := false
	while world.loading:
		n += 1
		if n % 9 == 0:
			press(JOY_BUTTON_START, true)
			press(JOY_BUTTON_START, false)
			press(JOY_BUTTON_A, true)
			press(JOY_BUTTON_A, false)
		halted = halted or paused or menu.visible
		await process_frame
	await steps(20)
	check("betöltés alatt nem nyílik ki a menü", not halted and not menu.visible and n > 9, n)
	check("kontrollernél eltűnnek a képernyőgombok", not hud.get_node("%MoveStick").visible and not hud.get_node("%SettingsButton").visible)
	await moving()
	await fighting()
	await reading()
	await shopping()
	await in_menu()
	await rebinding()
	await teaching()
	await leaving()
	await keys()


func moving() -> void:
	for side: float in [-1.0, 1.0]:
		await put("town", 1500.0)
		lean(JOY_AXIS_LEFT_X, 0.15 * side)
		await steps(10)
		check("holtsávon belül áll", absf(player.velocity.x) < 1.0)
		lean(JOY_AXIS_LEFT_X, side)
		await steps(30)
		check("bal karral fut", absf(player.velocity.x - 260.0 * side) < 15.0, player.velocity.x)
		lean(JOY_AXIS_LEFT_X, 0.0)
		await steps(20)
		check("elengedve megáll", absf(player.velocity.x) < 1.0)
		var arm := JOY_BUTTON_DPAD_LEFT if side < 0.0 else JOY_BUTTON_DPAD_RIGHT
		press(arm, true)
		await steps(30)
		check("D-paddal fut", absf(player.velocity.x - 260.0 * side) < 15.0, player.velocity.x)
		press(arm, false)
		await steps(40)
		press(JOY_BUTTON_B, true)
		await steps(3)
		check("Dash arra, amerre utoljára ment", player.is_dashing() and player.velocity.x * side > 0.0)
		press(JOY_BUTTON_B, false)
		await steps(40)
		check("Dash után megáll", absf(player.velocity.x) < 1.0 and not player._left and not player._right)
	press(JOY_BUTTON_A, true)
	await steps(4)
	check("ugrik", player.velocity.y < -200.0)
	press(JOY_BUTTON_A, false)
	await steps(60)
	lean(JOY_AXIS_LEFT_Y, 1.0)
	await steps(10)
	check("lehúzva guggol", player.is_crouching())
	lean(JOY_AXIS_LEFT_X, 0.8)
	await steps(20)
	check("ferdén guggolva megy", player.is_crouching() and absf(player.velocity.x - 80.0) < 5.0, player.velocity.x)
	lean(JOY_AXIS_LEFT_X, 0.0)
	lean(JOY_AXIS_LEFT_Y, 0.0)
	await steps(20)
	check("feláll", not player.is_crouching())
	# Fókuszvesztés: minden elenged, és a karnak előbb középre kell érnie.
	lean(JOY_AXIS_LEFT_X, 1.0)
	await steps(10)
	root.propagate_notification(Node.NOTIFICATION_APPLICATION_FOCUS_OUT)
	await steps(20)
	check("háttérben elengedi a kart", absf(player.velocity.x) < 1.0)
	root.propagate_notification(Node.NOTIFICATION_APPLICATION_FOCUS_IN)
	lean(JOY_AXIS_LEFT_X, 0.0)
	lean(JOY_AXIS_LEFT_X, 1.0)
	await steps(10)
	check("utána újra fut", player.velocity.x > 100.0)
	lean(JOY_AXIS_LEFT_X, 0.0)
	await steps(20)


func fighting() -> void:
	await put("town", 1500.0)
	await hit(JOY_BUTTON_X)
	await steps(2)
	check("gombbal vág", rig._action == PlayerRig3D.SABRE)
	await calm()
	await hit(JOY_BUTTON_RIGHT_SHOULDER)
	check("fegyvert vált", rig._slot == PlayerRig3D.MAGIC and hud.weapon() == PlayerRig3D.MAGIC)
	for side: float in [-1.0, 1.0]:
		lean(JOY_AXIS_RIGHT_X, 0.9 * side)
		lean(JOY_AXIS_RIGHT_Y, -0.4)
		await steps(60)
		check("jobb karral tölt és céloz", rig._charging() and rig._facing == side and rig._aim.y < -0.2, rig._aim)
		await hit(JOY_BUTTON_A, 4)
		check("töltés közben ugrik", player.velocity.y < 0.0 and rig._charging())
		await steps(60)
		lean(JOY_AXIS_RIGHT_X, 0.0)
		lean(JOY_AXIS_RIGHT_Y, 0.0)
		# A kar visszapattan a másik oldalra.
		lean(JOY_AXIS_RIGHT_X, -0.7 * side)
		await steps(1)
		lean(JOY_AXIS_RIGHT_X, 0.0)
		await steps(3)
		check("elengedve egyszer lő, arra, amerre célzott", spells().size() == 1 and not rig._charging() and rig._aim.x * side > 0.8, rig._aim)
		await calm()
	press(JOY_BUTTON_X, true)
	await steps(60)
	check("gombbal is tölt", rig._charging())
	press(JOY_BUTTON_X, false)
	await steps(3)
	check("arra lő, amerre néz", spells().size() == 1 and not rig._charging() and rig._aim.x * rig._facing > 0.9)
	await calm()
	lean(JOY_AXIS_RIGHT_X, 1.0)
	await steps(50)
	await hit(JOY_BUTTON_START)
	await steps(3)
	check("töltés közben nyitott menü: elmarad a lövés", paused and menu.visible and not rig._holding)
	await hit(JOY_BUTTON_B)
	await steps(20)
	check("menü után a kitérített kar nem támad", not paused and not rig._holding and spells().is_empty())
	lean(JOY_AXIS_RIGHT_X, 0.0)
	await steps(10)
	var asked := [0]
	hud.heal_requested.connect(func() -> void: asked[0] += 1)
	await hit(JOY_BUTTON_LEFT_SHOULDER)
	check("gyógyít", asked[0] == 1)
	await hit(JOY_BUTTON_RIGHT_SHOULDER)


func reading() -> void:
	await put("forest", world._built.forest.signs[0].x)
	check("a lebegő gombon a felső gomb jele van", hud._prompt.visible and hud._prompt._pad == JOY_BUTTON_Y and hud._prompt._key == "")
	await hit(JOY_BUTTON_Y)
	await steps(60)
	check("elolvassa a táblát", world._reading)
	await hit(JOY_BUTTON_Y)
	await steps(60)
	check("visszalép", not world._reading)
	key(KEY_Q, true)
	key(KEY_Q, false)
	await steps(2)
	check("billentyűre a jel is billentyű lesz", hud._prompt._pad == ControlBindings.NONE and hud._prompt._key == "E" and not pads.in_use, hud._prompt._key)
	await tap(KEY_Q)
	touch(3, Vector2(600, 100), true)
	touch(3, Vector2(600, 100), false)
	await steps(2)
	check("érintésre visszajönnek a képernyőgombok", hud.get_node("%MoveStick").visible and hud.get_node("%SettingsButton").visible)
	await hit(JOY_BUTTON_RIGHT_SHOULDER)
	await hit(JOY_BUTTON_RIGHT_SHOULDER)
	check("kontrollerre újra eltűnnek", not hud.get_node("%MoveStick").visible)


func shopping() -> void:
	await put("town", world._built.town.doors[0].x)
	await hit(JOY_BUTTON_Y)
	await until(func() -> bool: return world._stage == RoomWorld.Stage.INSIDE, 200)
	await steps(70)
	var shop: ShopRoom = world._built.shop
	var good_ways := 0
	for i in 8:
		var way := Vector2.RIGHT.rotated(i * TAU / 8.0)
		lean(JOY_AXIS_LEFT_X, way.x)
		lean(JOY_AXIS_LEFT_Y, way.y)
		await steps(2)
		if shop._pull.normalized().dot(way) > 0.99:
			good_ways += 1
		lean(JOY_AXIS_LEFT_X, 0.0)
		lean(JOY_AXIS_LEFT_Y, 0.0)
		await steps(1)
	check("a boltban nyolc irányba mozgat", good_ways == 8, good_ways)
	shop.spot = Vector2(-57, 200)
	shop._path = PackedVector2Array()
	press(JOY_BUTTON_DPAD_DOWN, true)
	await until(func() -> bool: return world._stage == RoomWorld.Stage.PLAY, 400)
	press(JOY_BUTTON_DPAD_DOWN, false)
	await steps(60)
	check("D-paddal kimegy a boltból", world._stage == RoomWorld.Stage.PLAY and room_name() == "town")


func in_menu() -> void:
	await put("town", 1500.0)
	await hit(JOY_BUTTON_START)
	await steps(3)
	check("Startra kinyílik, van kijelölés", paused and menu.visible and focus() != null and menu.navigator.visible, focus())
	var tabs := menu.tabs
	var seen := {}
	for i in tabs.get_tab_count():
		seen[tabs.current_tab] = true
		# Minden sor elérhető lefelé lépkedve, és körbeér.
		var rows: int = menu.navigator._rows().size()
		var visited := {}
		for k in rows:
			visited[focus()] = true
			await hit(JOY_BUTTON_DPAD_DOWN, 1)
		check("%s: mind a(z) %d sor elérhető" % [tabs.get_tab_title(tabs.current_tab), rows], visited.size() == rows, visited.size())
		await hit(JOY_BUTTON_RIGHT_SHOULDER)
		await steps(2)
	check("RB végigmegy a füleken", seen.size() == tabs.get_tab_count() and tabs.current_tab == 0)
	await hit(JOY_BUTTON_LEFT_SHOULDER)
	check("LB visszafelé lép", tabs.current_tab == tabs.get_tab_count() - 1)
	tabs.current_tab = 0
	await steps(2)
	menu.navigator._focus_first()
	var before := (focus() as HSlider).value
	await hit(JOY_BUTTON_DPAD_LEFT)
	check("a csúszka léptethető", (focus() as HSlider).value < before)
	await hit(JOY_BUTTON_DPAD_RIGHT)
	var first := focus()
	lean(JOY_AXIS_LEFT_Y, 1.0)
	await steps(2)
	check("bal karral is lép", focus() != first)
	lean(JOY_AXIS_LEFT_Y, 0.0)
	for i in tabs.get_tab_count():
		if tabs.get_tab_control(i).name == &"Nyelv":
			tabs.current_tab = i
	await steps(2)
	menu.navigator._focus_first()
	await hit(JOY_BUTTON_DPAD_RIGHT)
	await hit(JOY_BUTTON_A)
	check("A-val választ (nyelv)", TranslationServer.get_locale() == "en", TranslationServer.get_locale())
	await hit(JOY_BUTTON_DPAD_LEFT)
	await hit(JOY_BUTTON_A)
	check("és vissza", TranslationServer.get_locale() == "hu")
	var y := player.global_position.y
	(menu.find_child("Close", true, false) as Button).grab_focus()
	press(JOY_BUTTON_A, true)
	await steps(6)
	check("a KÉSZ gombra nyomott A nem ugrat", not paused and absf(player.global_position.y - y) < 1.0)
	press(JOY_BUTTON_A, false)
	await hit(JOY_BUTTON_START)
	press(JOY_BUTTON_DPAD_LEFT, true)
	await steps(2)
	press(JOY_BUTTON_B, true)
	await steps(20)
	check("B bezár, a menüben nyomott gombok nem jutnak a játékba", not paused and absf(player.velocity.x) < 1.0 and not player.is_dashing())
	press(JOY_BUTTON_B, false)
	press(JOY_BUTTON_DPAD_LEFT, false)


func rebinding() -> void:
	await hit(JOY_BUTTON_START)
	menu.show_pad_page()
	await steps(3)
	bind("jump").grab_focus()
	await hit(JOY_BUTTON_A)
	check("a sor gombra vár", BindList.listening != null and bind("jump").text == "…")
	await hit(JOY_BUTTON_B)
	check("ütközéskor cserél", bindings.code(ControlBindings.PAD, "jump") == JOY_BUTTON_B and bindings.code(ControlBindings.PAD, "dash") == JOY_BUTTON_A and menu.visible)
	check("és kiírja", menu.pad_page._words.text.contains("Ugrás") and menu.pad_page._words.text.contains("Dash"), menu.pad_page._words.text)
	bind("attack").grab_focus()
	await hit(JOY_BUTTON_A)
	lean(JOY_AXIS_TRIGGER_RIGHT, 1.0)
	await steps(2)
	lean(JOY_AXIS_TRIGGER_RIGHT, 0.0)
	check("ravaszra is tehető", bindings.code(ControlBindings.PAD, "attack") == ControlBindings.TRIGGER + JOY_AXIS_TRIGGER_RIGHT)
	bind("heal").grab_focus()
	await hit(JOY_BUTTON_A)
	await steps(400)
	check("gomb nélkül magától abbahagyja", BindList.listening == null)
	await hit(JOY_BUTTON_START)
	await steps(20)
	var fresh := ControlBindings.new()
	fresh.load_all()
	check("a kiosztás mentve van", fresh.code(ControlBindings.PAD, "jump") == JOY_BUTTON_B and fresh.code(ControlBindings.PAD, "attack") == ControlBindings.TRIGGER + JOY_AXIS_TRIGGER_RIGHT)
	press(JOY_BUTTON_B, true)
	await steps(4)
	check("az új gomb ugrik", player.velocity.y < -200.0 and not player.is_dashing())
	press(JOY_BUTTON_B, false)
	await steps(60)
	lean(JOY_AXIS_TRIGGER_RIGHT, 0.4)
	await steps(2)
	check("félig húzott ravasz még nem támad", rig._action == -1 and not rig._holding)
	lean(JOY_AXIS_TRIGGER_RIGHT, 0.9)
	await steps(2)
	lean(JOY_AXIS_TRIGGER_RIGHT, 0.0)
	await steps(2)
	check("a ravasz támad", rig._action != -1)
	await calm()
	(menu.pad_page.find_child("PadReset", true, false) as Button).pressed.emit()
	check("alaphelyzet", bindings.code(ControlBindings.PAD, "jump") == JOY_BUTTON_A and bindings.code(ControlBindings.PAD, "attack") == JOY_BUTTON_X)
	bindings.swapped = true
	lean(JOY_AXIS_RIGHT_X, 1.0)
	await steps(20)
	check("felcserélt karokkal a jobb fut", player.velocity.x > 200.0)
	lean(JOY_AXIS_RIGHT_X, 0.0)
	bindings.swapped = false
	await steps(20)
	# Gyártók.
	for one: Array in [["PS5 Controller", "", ControlBindings.Brand.PLAYSTATION], ["Wireless Controller", "1356", ControlBindings.Brand.PLAYSTATION], ["Nintendo Switch Pro Controller", "", ControlBindings.Brand.NINTENDO], ["Xbox Series X Controller", "1118", ControlBindings.Brand.XBOX], ["USB Gamepad", "", ControlBindings.Brand.XBOX]]:
		check("gyártó: " + one[0], ControlBindings.brand_of(one[0], one[1]) == one[2])
	bindings.look = ControlBindings.Brand.NINTENDO
	await hit(JOY_BUTTON_START)
	await hit(JOY_BUTTON_A)
	check("Nintendo jeleknél az alsó gomb (B) lép vissza", not menu.visible)
	bindings.look = -1


func teaching() -> void:
	const NEW := 41
	const GUID := "03000000ffff0000ffff000000000000"
	pads.plug(NEW, "Fura, bot", GUID, false)
	await hit(JOY_BUTTON_X, 2, NEW)
	var teacher := pads._teacher
	check("ismeretlen kontroller: felajánlja a betanítást", teacher.visible and teacher._state == PadTeacher.OFFER and paused)
	await hit(JOY_BUTTON_X, 2, NEW)
	check("gombnyomásra elkezdi", teacher._state == PadTeacher.LEARN and teacher._at == 0)
	# a=2, b=1, x=3, y=0; kalapos D-pad; bal kar a0, a1 fordítva; jobb kar kimarad; b4, b5;
	# a bal ravasz -1-ről indul (a2), a jobb 0-ról negatív irányba (a4); L3 kimarad, R3 = b11, ami a kalap száma is; start b9; back kimarad.
	for code: int in [2, 1, 3, 0]:
		await steps(20)
		await hit(code as JoyButton, 2, NEW)
	check("négy gomb után a D-pad jön", teacher._at == 4, teacher._at)
	await steps(20)
	await hit(1 as JoyButton, 2, NEW)
	check("a jobb oldali gomb visszalép", teacher._at == 3)
	await steps(20)
	await hit(3 as JoyButton, 2, NEW)
	check("kétszer ugyanaz a gomb nem megy", teacher._at == 3 and teacher._tip.text != "")
	await steps(20)
	await hit(0 as JoyButton, 2, NEW)
	for code: int in [11, 12, 13, 14]:
		await steps(20)
		await hit(code as JoyButton, 2, NEW)
	await steps(20)
	for value: float in [0.3, 0.9, 1.0]:
		lean(JOY_AXIS_LEFT_X, value, NEW)
		await steps(4)
	await steps(20)
	check("kitartott karnál még vár", teacher._at == 8)
	lean(JOY_AXIS_LEFT_X, 0.02, NEW)
	await steps(30)
	check("elengedve megtanulja", teacher._at == 9, teacher._at)
	lean(JOY_AXIS_LEFT_Y, -1.0, NEW)
	await steps(4)
	lean(JOY_AXIS_LEFT_Y, 0.0, NEW)
	await steps(30)
	for i in 2:
		await hit(2 as JoyButton, 2, NEW)
		await steps(20)
	check("az alsó gomb kihagy", teacher._at == 12, teacher._at)
	for code: int in [4, 5]:
		await hit(code as JoyButton, 2, NEW)
		await steps(20)
	for value: float in [-0.9, 0.2, 1.0, 0.1, -1.0]:
		lean(JOY_AXIS_RIGHT_X, value, NEW)
		await steps(3)
	await steps(30)
	for value: float in [-0.5, -1.0, 0.0]:
		lean(JOY_AXIS_TRIGGER_LEFT, value, NEW)
		await steps(3)
	await steps(30)
	check("a két ravasz is megvan", teacher._at == 16, teacher._at)
	await hit(2 as JoyButton, 2, NEW)
	for code: int in [11, 9, 2]:
		await steps(20)
		await hit(code as JoyButton, 2, NEW)
	check("a végén bezárul, és ismert", not teacher.visible and pads.pad().known and bindings.maps.has(GUID))
	var mapping: String = bindings.maps.get(GUID, "")
	print("      ", mapping)
	var fine := true
	for one: Array in [["b2", 1.0, "a", 1.0], ["b1", 1.0, "b", 1.0], ["b3", 1.0, "x", 1.0], ["b0", 1.0, "y", 1.0], ["h0.1", 1.0, "dpup", 1.0], ["h0.2", 1.0, "dpright", 1.0], ["b11", 1.0, "rightstick", 1.0], ["b9", 1.0, "start", 1.0], ["a0", 1.0, "leftx", 1.0], ["a1", -1.0, "lefty", 1.0], ["a2", -1.0, "lefttrigger", 0.0], ["a2", 1.0, "lefttrigger", 1.0], ["a4", 0.0, "righttrigger", 0.0], ["a4", -1.0, "righttrigger", 1.0]]:
		var got := mapped(mapping, one[0], one[1])
		if got[0] != one[2] or absf(got[1] - one[3]) > 0.01:
			fine = false
			print("      rossz: ", one, " -> ", got)
	check("a leképezés mindent a helyére tesz", fine and mapping.begins_with(GUID + ",Fura  bot,"))
	var fresh := ControlBindings.new()
	fresh.load_all()
	check("mentve van és visszatöltődik", fresh.maps.get(GUID, "") == mapping)
	await hit(JOY_BUTTON_B, 2, NEW)
	pads.unplug(NEW)
	await steps(3)
	menu.close()
	pads.plug(NEW, "Fura, bot", GUID, false)
	await hit(JOY_BUTTON_A, 4, NEW)
	check("újracsatlakoztatva ismeri, nem kérdez", not teacher.visible and not menu.visible and pads.pad().known and player.velocity.y < 0.0)
	await steps(60)
	# Újratanítás a beállításokból, megszakítva: a régi marad.
	await hit(JOY_BUTTON_START, 2, NEW)
	menu.show_pad_page()
	await steps(3)
	(menu.pad_page.find_child("Teach", true, false) as Button).grab_focus()
	await hit(JOY_BUTTON_A, 2, NEW)
	check("ismert kontroller is újratanítható", teacher.visible and teacher._state == PadTeacher.LEARN)
	(teacher.find_child("TeachStop", true, false) as Button).pressed.emit()
	check("megszakítva a régi leképezés marad", bindings.maps[GUID] == mapping and not teacher.visible and menu.visible)
	# Betanítás közben lecsatlakozik.
	pads.teach()
	pads.unplug(NEW)
	await steps(3)
	check("betanítás közbeni lecsatlakozás nem ragad be", not teacher.visible)
	menu.close()
	# Ismeretlen, nem kéri.
	pads.plug(NEW, "Másik", "0300aa", false)
	await hit(JOY_BUTTON_A, 2, NEW)
	(teacher.find_child("TeachStop", true, false) as Button).pressed.emit()
	menu.close()
	await steps(3)
	await hit(JOY_BUTTON_A, 4, NEW)
	check("elutasítva nem kérdez újra, és játszható", not teacher.visible and player.velocity.y < 0.0)
	pads.unplug(NEW)
	await steps(3)
	menu.close()
	await steps(60)


func leaving() -> void:
	await put("town", 1500.0)
	while hud.weapon() != PlayerRig3D.MAGIC:
		await hit(JOY_BUTTON_RIGHT_SHOULDER)
	lean(JOY_AXIS_LEFT_X, 1.0)
	press(JOY_BUTTON_X, true)
	await steps(40)
	check("fut és tölt", player.velocity.x > 200.0 and rig._charging())
	pads.unplug(PAD)
	await steps(3)
	check("lecsatlakozáskor megáll és kinyílik a menü", paused and menu.visible and not rig._holding and not player._right)
	menu.close()
	await steps(40)
	check("utána nem fut és nem tölt", absf(player.velocity.x) < 1.0 and spells().is_empty() and rig._action == -1)
	lean(JOY_AXIS_LEFT_X, 0.0)
	press(JOY_BUTTON_X, false)
	pads.unplug(PAD)
	await steps(3)
	menu.close()


func keys() -> void:
	await steps(10)
	menu.open()
	menu.tabs.current_tab = menu.tabs.get_tab_count() - 1
	await steps(2)
	var page := menu.tabs.get_current_tab_control()
	(page.find_child("Bind_jump", true, false) as Button).pressed.emit()
	await tap(KEY_K)
	check("billentyű átállítása", bindings.code(ControlBindings.KEYS, "jump") == KEY_K and (page.find_child("Bind_jump", true, false) as Button).text == "K")
	(page.find_child("Bind_act", true, false) as Button).pressed.emit()
	await tap(KEY_ESCAPE)
	check("az Esc csak a várakozást szakítja meg", menu.visible and BindList.listening == null)
	menu.close()
	await steps(5)
	await tap(KEY_K, 4)
	check("az új billentyű ugrik", player.velocity.y < 0.0)
	await steps(60)
	await tap(KEY_SPACE, 4)
	check("a régi már nem", player.is_on_floor())
	bindings.reset(ControlBindings.KEYS)
