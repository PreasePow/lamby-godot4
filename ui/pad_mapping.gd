class_name PadMapping
extends RefCounted
## SDL-leképezés készítése a betanításból, és átadása a Godotnak.

const PLATFORMS := {"macOS": "Mac OS X"}
# Kalap (hat) irányai ott, ahol a Godot leképezés nélkül a D-pad gombjaiként jelzi őket.
const HATS := {
	JOY_BUTTON_DPAD_UP: "h0.1", JOY_BUTTON_DPAD_RIGHT: "h0.2",
	JOY_BUTTON_DPAD_DOWN: "h0.4", JOY_BUTTON_DPAD_LEFT: "h0.8",
}
# Az SDL nevei a Godot gombjainak és tengelyeinek sorrendjében.
const BUTTONS: Array[String] = [
	"a", "b", "x", "y", "back", "guide", "start", "leftstick", "rightstick", "leftshoulder", "rightshoulder",
	"dpup", "dpdown", "dpleft", "dpright", "misc1", "paddle1", "paddle2", "paddle3", "paddle4", "touchpad",
	"misc2", "misc3", "misc4", "misc5", "misc6",
]
const AXES: Array[String] = ["leftx", "lefty", "rightx", "righty", "lefttrigger", "righttrigger"]


## Egy megnyomott gomb leírása.
static func button(target: String, index: int) -> String:
	var parts := PackedStringArray()
	if target.begins_with("dp") and HATS.has(index):
		# Lehet kalap és sima gomb is: mindkettő bekerül.
		parts.append("%s:%s" % [target, HATS[index]])
	parts.append("%s:b%d" % [target, index])
	return ",".join(parts)


## Egy elmozdított tengely leírása: honnan (rest) hová (peak) mozdult.
static func axis(target: String, index: int, rest: float, peak: float) -> String:
	var way := peak > rest
	if target.begins_with("dp"):
		return "%s:%sa%d" % [target, "+" if way else "-", index]
	# A középről induló ravasznak csak az egyik fele él. Androidon a Godot nem számolja át a ravaszt.
	var half := target.ends_with("trigger") and absf(rest) < 0.5 and not OS.has_feature("android")
	return "%s:%sa%d%s" % [target, "+" if half else "", index, "" if way else "~"]


static func build(guid: String, pad_name: String, parts: Array) -> String:
	var system := OS.get_name()
	var all := ",".join(PackedStringArray(parts)).split(",")
	var taken := {}
	for one in all:
		if not one.begins_with("dp"):
			taken[one.get_slice(":", 1)] = true
	# Ha a D-pad iránya kalap, és a száma egy sima gombé is, akkor a sima gomb a másiké.
	parts = Array(all).filter(func(one: String) -> bool: return not (one.begins_with("dp") and one.contains(":b") and taken.has(one.get_slice(":", 1))))
	return "%s,%s,%s,platform:%s," % [guid, pad_name.replace(",", " "), ",".join(PackedStringArray(parts)), PLATFORMS.get(system, system)]


## Mostantól ez érvényes erre a kontrollerre. A régi törlése kell, mert újracsatlakozáskor az első találat nyer.
static func use(guid: String, mapping: String) -> void:
	forget(guid)
	if mapping != "":
		Input.add_joy_mapping(mapping, true)


static func forget(guid: String) -> void:
	if guid != "":
		Input.remove_joy_mapping(guid)


## A betanítás idejére a kontroller nyers gombjai és tengelyei érkeznek.
static func raw(guid: String) -> void:
	forget(guid)
	if guid == "" or not OS.has_feature("android"):
		return
	# Androidon a törölt helyére a Godot általános leképezése lépne, ezért olyat kap, ami semmit sem cserél meg.
	var parts := []
	for i in BUTTONS.size():
		parts.append("%s:b%d" % [BUTTONS[i], i])
	for i in AXES.size():
		parts.append("%s:a%d" % [AXES[i], i])
	Input.add_joy_mapping(build(guid, "raw", parts), true)
