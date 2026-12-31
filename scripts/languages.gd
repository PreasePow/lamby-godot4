class_name Languages
extends RefCounted
## A játék nyelvei. A kódban és a jelenetekben a magyar szöveg áll, ez egyben a kulcs is;
## a többi nyelv szótár. A feliratok a váltáskor maguktól átíródnak (a Godot fordítórendszerével).
## Új nyelv: egy új szótár, egy sor a NAMES és a BOOKS listába.

const CODES: Array[String] = ["hu", "en"]
const NAMES: Array[String] = ["Magyar", "English"]

const ENGLISH := {
	# HUD
	"UGRÁS": "JUMP",
	"TÁMADÁS": "ATTACK",
	"SZABLYA": "SABRE",
	"MÁGIA": "MAGIC",
	"BEÁLLÍTÁS": "SETTINGS",
	"OLVASÁS": "READ",
	"VISSZA": "BACK",
	"PAJZS": "SHIELD",
	"3x  GYÓGYÍTÁS": "3x  HEAL",
	"%dx  GYÓGYÍTÁS": "%dx  HEAL",
	"Életputtony: %d/%d töltet": "Life bag: %d/%d charges",
	"Életputtony: 3/3 töltet": "Life bag: 3/3 charges",
	"Fegyverváltás": "Switch weapon",
	"BEMEGYEK": "GO IN",
	"MEGSZÓLÍTOM": "TALK",
	"TOVÁBB": "NEXT",
	"VISZLÁT": "GOODBYE",
	"BESZÉLGETÉS": "TALK",
	# Mérés (CostProbe)
	"Beállítás a gépemhez: legalább 45 FPS": "Set up for my device: at least 45 FPS",
	"INDÍTÁS": "START",
	"MÉRÉS": "MEASURE",
	"Mi mennyi időt visz el egy képből? (fél perc)": "What takes how long in a frame? (half a minute)",
	"Mérés… %d / %d": "Measuring… %d / %d",
	"Ezen a gépen a videókártya ideje nem mérhető.": "GPU time cannot be measured on this device.",
	"Egy kép összesen": "One frame in total",
	"Talaj, házak, növények": "Ground, houses, plants",
	"Körvonalak": "Outlines",
	"Közeli fenyők": "Near spruces",
	"Távoli fenyők": "Far spruces",
	"Víz": "Water",
	"Eső": "Rain",
	"Ég": "Sky",
	"A bolt": "The shop",
	"Egyéb": "Other",
	"Árnyékok": "Shadows",
	"Élsimítás": "Edge smoothing",
	"Raytracing": "Raytracing",
	"Fele akkora felbontás": "Half the resolution",
	"Az egész 3D": "All of the 3D",
	"Gombok és feliratok": "Buttons and labels",
	# Beállítások
	"Hang": "Sound",
	"Hangerő: %d%%": "Volume: %d%%",
	"Zene: %d%%": "Music: %d%%",
	"Hang, ha más ablak van elöl": "Sound when another window is in front",
	"Néma": "Muted",
	"Szól": "On",
	"Alacsony": "Low",
	"Közepes": "Medium",
	"Magas": "High",
	"2x": "2x",
	"4x": "4x",
	"8x": "8x",
	"Monitor": "Monitor",
	"Képszinkron (VSync)": "VSync",
	"Fénysugarak": "Sun rays",
	"Ablakok": "Windows",
	"Éjjeli fények": "Night lights",
	"Füst": "Smoke",
	"Ruhák a kötélen": "Washing line",
	"Grafika": "Graphics",
	"Felbontás": "Resolution",
	"Raytracing (tükröződő víz)": "Ray tracing (water reflections)",
	"Ki": "Off",
	"Be": "On",
	"Kijelző": "Display",
	"Teljes kijelző": "Fullscreen",
	"Dedikált": "Borderless",
	"Ablak": "Window",
	"Teljesítmény": "Performance",
	"FPS-limit": "FPS limit",
	"FPS-mérő": "FPS counter",
	"Egyszerű": "Simple",
	"Részletes": "Detailed",
	"Képidő": "Frame",
	"GPU-idő": "GPU time",
	"Teljes": "Full",
	"GPU-terhelés": "GPU load",
	"CPU-terhelés": "CPU load",
	"Dolgozó szál": "Busy threads",
	"RAM, játék": "RAM, game",
	"RAM, gép": "RAM, device",
	"Kép": "Picture",
	"Videómemória": "Video memory",
	"Akku hőfoka": "Battery temp",
	"Melegedés": "Throttling",
	"nincs": "none",
	"enyhe": "light",
	"közepes": "moderate",
	"erős": "severe",
	"veszélyes": "critical",
	"Rajzhívás": "Draw calls",
	"Háromszög": "Triangles",
	"Nincs": "None",
	"Nyelv": "Language",
	"A játék nyelve": "Game language",
	"Irányítás": "Controls",
	"Névjegy": "About",
	"Lamby, © 2026 PreasePow. Minden jog fenntartva.": "Lamby, © 2026 PreasePow. All rights reserved.",
	"Szaxofonhangok: MTG, CC BY 4.0 (freesound.org/people/MTG), rövidítve és átalakítva.": "Saxophone samples: MTG, CC BY 4.0 (freesound.org/people/MTG), shortened and modified.",
	"A többi hangszer: VSCO 2 CE, War Tuba és Swirly Drums (CC0). A táblák betűje: EaronMese (OFL).": "Other instruments: VSCO 2 CE, War Tuba and Swirly Drums (CC0). Sign lettering: EaronMese (OFL).",
	"KÉSZ": "DONE",
	"KILÉPÉS": "QUIT",
	# Billentyűk
	"A / D vagy ← →": "A / D or ← →",
	"futás, kétszer gyorsan: Dash": "run, double tap: Dash",
	"S vagy ↓": "S or ↓",
	"guggolás, platformon leugrás": "crouch, drop through platforms",
	"Szóköz": "Space",
	"ugrás": "jump",
	"Bal egérgomb": "Left mouse button",
	"támadás az egér felé, mágiánál nyomva tartva tölt": "attack towards the mouse, hold to charge magic",
	"fegyverváltás": "switch weapon",
	"olvasás, belépés, beszélgetés": "read, enter, talk",
	"W / S vagy ↑ ↓": "W / S or ↑ ↓",
	"a boltban befelé és kifelé": "in the shop: further in and back out",
	"beállítások": "settings",
	"A/D futás    S guggolás    Szóköz ugrás    Shift Dash    Egér támadás    Q fegyver    Esc beállítások":
		"A/D run    S crouch    Space jump    Shift Dash    Mouse attack    Q weapon    Esc settings",
	# Feliratok a világban
	"BOLT": "SHOP",
	"MENEDÉKHÁZ": "MOUNTAIN HUT",
	"Earon völgyéből\nkifele": "Earon's Valley\nway out",
	# A bolt
	"Szia! Állj csak fel a lépcsőre, úgy jobban látlak.": "Hello! Just hop up on the step, I can see you better that way.",
	"Nézz körül nyugodtan.": "Take your time and look around.",
	"A férjem hátul van, a boltív mögött. Menj be hozzá bátran!": "My husband is in the back, behind the arch. Go right in!",
	"Hm? Várj, leteszem a kalapácsot.": "Hm? Wait, let me put down the hammer.",
	"Na, most már rád nézek. Mondjad!": "There, now I'm looking at you. Go on!",
	"Ha végeztünk, ütöm tovább, mert kihűl.": "When we're done I'll keep hammering, before it cools down.",
	# A vakondember az ároknál
	"Hát, fiam, erre aztán nem mész el.": "Well, kid, you sure aren't getting through here.",
	"A munkálatokba bele se tudok kezdeni, mert a polgármester egyszerűen eltűnt.": "I can't even start the work, because the mayor has simply vanished.",
	"Papírok nélkül lószart se tudok kezdeni ezzel a kővel.": "Without the papers I can't do jack shit about this rock.",
	"Mondtam már, fiam: papírok nélkül ez a kő itt marad.": "I told you already, kid: without the papers this rock stays right here.",
}
const BOOKS := {"en": ENGLISH}

static var _ready := false


## Betölti a szótárakat. Többször is hívható.
static func prepare() -> void:
	if _ready:
		return
	_ready = true
	for code: String in BOOKS:
		var book := Translation.new()
		book.locale = code
		for words: String in BOOKS[code]:
			book.add_message(words, BOOKS[code][words])
		TranslationServer.add_translation(book)


## A készülék nyelve szerint: magyar rendszeren magyar, máshol angol.
static func guess() -> int:
	return maxi(0, CODES.find("hu" if OS.get_locale_language() == "hu" else "en"))


static func choose(index: int) -> void:
	var code := CODES[clampi(index, 0, CODES.size() - 1)]
	if not _ready:
		prepare()
		# A Godot csak valódi váltáskor szól a feliratoknak. Ha a gép eleve ezen a nyelven indul,
		# a szótár betöltése előtt kiírt szövegek enélkül magyarul maradnának.
		TranslationServer.set_locale(CODES[(CODES.find(code) + 1) % CODES.size()])
	TranslationServer.set_locale(code)
