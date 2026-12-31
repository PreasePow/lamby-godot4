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
	"LESZEDEM": "PICK",
	"KINYITOM": "OPEN",
	"gomba": "mushrooms",
	"FÖLMEGYEK": "GO UP",
	"MEGSZÓLÍTOM": "TALK",
	"TOVÁBB": "NEXT",
	"VISZLÁT": "GOODBYE",
	"BESZÉLGETÉS": "TALK",
	# Mérés (CostProbe)
	"Beállítás a gépemhez: folyamatos 60 FPS": "Set up for my device: steady 60 FPS",
	"INDÍTÁS": "START",
	"MÉRÉS": "MEASURE",
	"Mi mennyi időt visz el egy képből? (fél perc)": "What takes how long in a frame? (half a minute)",
	"Mérés… %d / %d": "Measuring… %d / %d",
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
	"Játék": "Game",
	"Nehézség": "Difficulty",
	"Könnyű": "Easy",
	"Normál": "Normal",
	"Nehéz": "Hard",
	"Lehetetlen": "Impossible",
	"Hol szóljon (koppints a váltáshoz)": "Sound output (tap to change)",
	"Automatikus": "Automatic",
	"Telefon hangszórója": "Phone speaker",
	"Vezetékes fülhallgató": "Wired headphones",
	"USB-eszköz": "USB device",
	"USB-fülhallgató": "USB headset",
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
	# Irányítás: billentyűzet és kontroller
	"Szóköz": "Space",
	"Ugrás": "Jump",
	"Támadás": "Attack",
	"Olvasás, belépés, beszéd": "Read, enter, talk",
	"Gyógyítás": "Heal",
	"Balra": "Left",
	"Jobbra": "Right",
	"Guggolás, leugrás": "Crouch, drop down",
	"Befelé (boltban)": "Further in (shop)",
	"Beállítások": "Settings",
	"Bal egérgomb: támadás az egér felé, mágiánál nyomva tartva tölt.": "Left mouse button: attack towards the mouse, hold to charge magic.",
	"A nyilak is mozgatnak. Kétszer gyorsan oldalra: Dash. Beállítások: Esc.": "The arrow keys move her too. Double tap sideways: Dash. Settings: Esc.",
	"%s/%s futás    %s guggolás    %s ugrás    %s Dash    Egér támadás    %s fegyver    Esc beállítások":
		"%s/%s run    %s crouch    %s jump    %s Dash    Mouse attack    %s weapon    Esc settings",
	"ALAPHELYZET": "RESET",
	"Nyomd meg az új billentyűt: %s (%d)": "Press the new key: %s (%d)",
	"A nyilak mindig a mozgásé.": "The arrow keys always move her.",
	"Kontroller": "Controller",
	"Kontroller: %s": "Controller: %s",
	"Névtelen kontroller": "Unnamed controller",
	"Nincs csatlakoztatott kontroller.": "No controller connected.",
	"%s (ismeretlen)": "%s (unknown)",
	"%s (betanítva)": "%s (taught)",
	"Előbb csatlakoztass egy kontrollert.": "Connect a controller first.",
	"Nyomd meg az új gombot: %s (%d)": "Press the new button: %s (%d)",
	"Kész: %s átállítva.": "Done: %s changed.",
	"Csere: a gomb foglalt volt, ezért %s és %s helyet cserélt.": "Swapped: that button was taken, so %s and %s traded places.",
	"Minden gomb újra az eredeti helyén van.": "Every button is back in its original place.",
	"BETANÍTÁS": "TEACH",
	"Karok": "Sticks",
	"Bal fut, jobb céloz": "Left runs, right aims",
	"Fordítva": "Swapped",
	"Holtsáv: %d%%": "Dead zone: %d%%",
	"Rezgés": "Vibration",
	"Gombok jele": "Button symbols",
	"Magától": "Automatic",
	"Xbox": "Xbox",
	"PlayStation": "PlayStation",
	"Nintendo": "Nintendo",
	"Lapok": "Tabs",
	"Választ": "Select",
	"Bezár": "Close",
	# Kontroller betanítása
	"Ismeretlen kontroller. Ha valami nem jó gombon van: Beállítás, Kontroller, Betanítás.": "Unknown controller. If something is on the wrong button: Settings, Controller, Teach.",
	"Ezt a kontrollert még nem ismerem. Megtanítod, melyik gombja melyik?": "I don't know this controller yet. Will you teach me which button is which?",
	"Kezdéshez nyomj meg rajta egy gombot. Ha most nem kéred, %d másodperc múlva eltűnik.": "Press a button on it to begin. If not now, this goes away in %d seconds.",
	"BETANÍTOM": "TEACH IT",
	"MOST NEM": "NOT NOW",
	"KIHAGYOM": "SKIP",
	"MÉGSE": "CANCEL",
	"Nincs ilyen? Az alsó gombbal kihagyod, a jobb oldalival visszalépsz.": "Not there? The bottom button skips it, the right one goes back.",
	"Ezt a gombot már megtanultam. Nyomj egy másikat!": "I already know this button. Press another one!",
	"Ezt a kart már megtanultam. Mozdíts egy másikat!": "I already know this stick. Move another one!",
	"Ez egy gomb volt, most a kart mozdítsd el.": "That was a button, now move the stick.",
	"Nyomd meg az alsó gombot (A / kereszt)": "Press the bottom button (A / cross)",
	"Nyomd meg a jobb oldali gombot (B / kör)": "Press the right button (B / circle)",
	"Nyomd meg a bal oldali gombot (X / négyzet)": "Press the left button (X / square)",
	"Nyomd meg a felső gombot (Y / háromszög)": "Press the top button (Y / triangle)",
	"Nyomd fölfelé a D-padot": "Press up on the D-pad",
	"Nyomd lefelé a D-padot": "Press down on the D-pad",
	"Nyomd balra a D-padot": "Press left on the D-pad",
	"Nyomd jobbra a D-padot": "Press right on the D-pad",
	"Told jobbra a bal kart, majd engedd el": "Push the left stick right, then let go",
	"Told lefelé a bal kart, majd engedd el": "Push the left stick down, then let go",
	"Told jobbra a jobb kart, majd engedd el": "Push the right stick right, then let go",
	"Told lefelé a jobb kart, majd engedd el": "Push the right stick down, then let go",
	"Nyomd meg a bal felső vállgombot (LB / L1)": "Press the upper left shoulder button (LB / L1)",
	"Nyomd meg a jobb felső vállgombot (RB / R1)": "Press the upper right shoulder button (RB / R1)",
	"Húzd meg a bal ravaszt (LT / L2), majd engedd el": "Pull the left trigger (LT / L2), then let go",
	"Húzd meg a jobb ravaszt (RT / R2), majd engedd el": "Pull the right trigger (RT / R2), then let go",
	"Nyomd be a bal kart, mint egy gombot": "Click the left stick like a button",
	"Nyomd be a jobb kart, mint egy gombot": "Click the right stick like a button",
	"Nyomd meg a Start (Menu, Options, +) gombot": "Press the Start (Menu, Options, +) button",
	"Nyomd meg a Select (View, Share, −) gombot": "Press the Select (View, Share, −) button",
	# Feliratok a világban
	"BOLT": "SHOP",
	"MENEDÉKHÁZ": "MOUNTAIN HUT",
	"Earon völgyéből\nkifele": "Earon's Valley\nway out",
	"A tó\nfelé": "To the\nlake",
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
