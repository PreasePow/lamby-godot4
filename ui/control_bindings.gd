class_name ControlBindings
extends RefCounted
## Az irányítás beállításai: melyik műveletet melyik gomb vagy billentyű végzi, holtsáv, rezgés, gombjelek,
## és a betanított kontrollerek leképezése. A user://controls.cfg-be kerül. Egyetlen közös példánya van: shared().

signal changed

const PATH := "user://controls.cfg"

enum { PAD, KEYS }
enum Brand { XBOX, PLAYSTATION, NINTENDO }

# A két elemlő tengely is gombnak számít: ennyivel nagyobb a kódjuk a tengely számánál.
const TRIGGER := 200
const NONE := -1

## A műveletek neve (fordítási kulcs), a listák sorrendjében.
const NAMES := {
	"jump": "Ugrás",
	"attack": "Támadás",
	"dash": "Dash",
	"act": "Olvasás, belépés, beszéd",
	"weapon": "Fegyverváltás",
	"heal": "Gyógyítás",
	"left": "Balra",
	"right": "Jobbra",
	"down": "Guggolás, leugrás",
	"up": "Befelé (boltban)",
	"settings": "Beállítások",
}
const DEFAULTS: Array[Dictionary] = [{
	"jump": JOY_BUTTON_A,
	"attack": JOY_BUTTON_X,
	"dash": JOY_BUTTON_B,
	"act": JOY_BUTTON_Y,
	"weapon": JOY_BUTTON_RIGHT_SHOULDER,
	"heal": JOY_BUTTON_LEFT_SHOULDER,
	"left": JOY_BUTTON_DPAD_LEFT,
	"right": JOY_BUTTON_DPAD_RIGHT,
	"down": JOY_BUTTON_DPAD_DOWN,
	"up": JOY_BUTTON_DPAD_UP,
	"settings": JOY_BUTTON_START,
}, {
	"jump": KEY_SPACE,
	"dash": KEY_SHIFT,
	"act": KEY_E,
	"weapon": KEY_Q,
	"left": KEY_A,
	"right": KEY_D,
	"down": KEY_S,
	"up": KEY_W,
}]
const DEAD := 0.2
const DEAD_RANGE := Vector2(0.05, 0.5)
# Gyártók azonosítói (USB).
const VENDORS := {"1118": Brand.XBOX, "1356": Brand.PLAYSTATION, "1406": Brand.NINTENDO}
const BRAND_WORDS := {
	Brand.XBOX: ["xbox", "xinput"],
	Brand.PLAYSTATION: ["playstation", "dualshock", "dualsense", "sony", "ps3", "ps4", "ps5"],
	Brand.NINTENDO: ["nintendo", "switch", "joy-con", "joycon", "pro controller"],
}
const KEY_WORDS := {
	KEY_SPACE: "Szóköz", KEY_LEFT: "←", KEY_RIGHT: "→", KEY_UP: "↑", KEY_DOWN: "↓",
}

var dead := DEAD
var rumble := true
# Felcserélve a jobb karral fut, a ballal céloz.
var swapped := false
# Melyik gyártó jeleit mutassa; -1: a kontroller neve alapján.
var look := -1
# GUID -> SDL-leképezés.
var maps := {}
var _bound: Array[Dictionary] = [DEFAULTS[PAD].duplicate(), DEFAULTS[KEYS].duplicate()]

static var _shared: ControlBindings


static func shared() -> ControlBindings:
	if _shared == null:
		_shared = ControlBindings.new()
		_shared.load_all()
	return _shared


func actions(kind: int) -> Array:
	return DEFAULTS[kind].keys()


## A művelet gombjának vagy billentyűjének kódja.
func code(kind: int, action: String) -> int:
	return _bound[kind][action]


## Az a művelet, amelyik ezen a gombon van; üres, ha semmi.
func action(kind: int, at: int) -> String:
	var found: Variant = _bound[kind].find_key(at)
	return found if found != null else ""


## Átteszi a műveletet erre a gombra. Ha a gomb foglalt volt, a két művelet gombot cserél;
## annak a műveletnek a nevét adja vissza, amelyikkel cserélt.
func assign(kind: int, which: String, to: int) -> String:
	var other := action(kind, to)
	if other == which:
		return ""
	if other != "":
		_bound[kind][other] = _bound[kind][which]
	_bound[kind][which] = to
	save_all()
	return other


func reset(kind: int) -> void:
	_bound[kind] = DEFAULTS[kind].duplicate()
	if kind == PAD:
		dead = DEAD
		swapped = false
	save_all()


## Körkörös holtsáv: azon belül nulla, azon kívül egyenletesen nő nulláról egyig, az irány nem torzul.
func past_dead(stick: Vector2) -> Vector2:
	var far := stick.length()
	if far <= dead:
		return Vector2.ZERO
	return stick / far * minf(1.0, (far - dead) / (1.0 - dead))


static func brand_of(pad_name: String, vendor := "") -> Brand:
	if VENDORS.has(vendor):
		return VENDORS[vendor]
	var low := pad_name.to_lower()
	for brand: Brand in BRAND_WORDS:
		for word: String in BRAND_WORDS[brand]:
			if low.contains(word):
				return brand
	return Brand.XBOX


## Egy billentyű felirata a gép saját kiosztása szerint.
static func key_label(key: int) -> String:
	if KEY_WORDS.has(key):
		return TranslationServer.translate(KEY_WORDS[key])
	# Csak a gépek kijelzőkezelője tudja a kiosztást.
	var asks := OS.has_feature("pc") and DisplayServer.get_name() != "headless"
	var shown := DisplayServer.keyboard_get_label_from_physical(key as Key) if asks else KEY_NONE
	return OS.get_keycode_string(shown if shown != KEY_NONE else key as Key)


func load_all() -> void:
	var config := ConfigFile.new()
	if config.load(PATH) != OK:
		return
	dead = clampf(float(config.get_value("pad", "dead", dead)), DEAD_RANGE.x, DEAD_RANGE.y)
	rumble = bool(config.get_value("pad", "rumble", rumble))
	swapped = bool(config.get_value("pad", "swapped", swapped))
	look = clampi(int(config.get_value("pad", "look", look)), -1, Brand.size() - 1)
	for kind: int in [PAD, KEYS]:
		var read := {}
		for which: String in DEFAULTS[kind]:
			read[which] = int(config.get_value("bind%d" % kind, which, DEFAULTS[kind][which]))
		# Kétszer szereplő gombbal az egyik művelet elérhetetlen lenne.
		var used := {}
		for at: int in read.values():
			used[at] = true
		if used.size() == read.size():
			_bound[kind] = read
	if config.has_section("maps"):
		for guid: String in config.get_section_keys("maps"):
			maps[guid] = str(config.get_value("maps", guid))


func save_all() -> void:
	var config := ConfigFile.new()
	config.set_value("pad", "dead", dead)
	config.set_value("pad", "rumble", rumble)
	config.set_value("pad", "swapped", swapped)
	config.set_value("pad", "look", look)
	for kind: int in [PAD, KEYS]:
		for which: String in _bound[kind]:
			config.set_value("bind%d" % kind, which, _bound[kind][which])
	for guid: String in maps:
		config.set_value("maps", guid, maps[guid])
	config.save(PATH)
	changed.emit()
