# Lamby – dokumentáció

Állapot: 2026-12-31. A verziónkénti történet és a videók: [`../CHANGELOG.md`](../CHANGELOG.md).

## Futtatás
Godot 4.8-ban nyisd meg a projektet, és nyomj **F5**-öt: a világ (`scenes/world.tscn`) indul el, a városban.
A régi próbapálya a `scenes/player_test.tscn`, azt **F6**-tal lehet külön elindítani.

## Irányítás
| Elem | Mit csinál |
| --- | --- |
| Mozgató stick (bal oldalt) | balra-jobbra futás; kétszer gyorsan ugyanarra koppintva vagy lökve: Dash |
| Mozgató stick lehúzva | a földön guggol, átjárható platformon leugrik alá |
| Mozgató stick ferdén le | guggolva megy, platformon is |
| Falnak futva, majd elfordulva | ráteszi a kezét, aztán ellöki magát |
| UGRÁS | ugrás (coyote time és pufferelés); vízben karcsapás, a felszínen kiugrás |
| Mozgató stick a vízben | oldalra úszik, lehúzva merül; a fenéknél magától lábra áll |
| TÁMADÁS stick | húzás céloz, elengedés támad; koppintás: a nézés irányába, a kar középen marad |
| TÁMADÁS stick nyomva tartva (mágia) | tölt, közben célozható, futhat és ugorhat is, elengedéskor lő |
| SZABLYA / MÁGIA | fegyverváltás; a szablyát a háta mögül húzza elő, és oda teszi vissza |
| flaska | egy töltetért gyógyít, fokozatosan: először az élet telik föl, a maradék a pajzsot rakja össze. Egy töltet harcban 80, különben 40 mp alatt jön vissza; a csík végén látszik, hány másodperc van még hátra (harcba lépve duplázódik, kilépve feleződik) |
| OLVASÁS, BEMEGYEK, MEGSZÓLÍTOM | a tábla, az ajtó vagy a szereplő fölött lebeg; beszélgetés közben a buborékban van a TOVÁBB |
| Mozgató stick a boltban | minden irányba fut |
| vissza gomb vagy vissza mozdulat (Androidon), BEÁLLÍTÁS gomb (más érintőképernyőn) | hangerő, zene hangereje, felbontás (720p / 1080p / 1440p / 2160p), árnyékok, raytracing (tükröződő víz), FPS-limit (30–144 vagy nincs), FPS-mérő (egyszerű, részletes vagy teljes), önbeállítás, mérőgomb, nyelv (magyar, angol); nyitva a játék megáll |

### Számítógépen
| Elem | Mit csinál |
| --- | --- |
| A / D vagy balra, jobbra nyíl | futás, kétszer gyorsan: Dash |
| S vagy le nyíl | guggolás, platformon leugrás |
| Szóköz | ugrás |
| Shift | Dash |
| Bal egérgomb | támadás az egér felé, mágiánál nyomva tartva tölt |
| Q | fegyverváltás |
| E | olvasás, belépés, beszélgetés |
| W / S vagy fel, le nyíl | a boltban befelé és kifelé |
| Esc | beállítások, kilépés |
| B | hátizsák (kontrolleren a View / Share / − gomb, érintésnél az ikon) |

A Grafika fülön a kijelző lehet teljes, dedikált (keret nélküli, közben a tálca is megnyitható) vagy ablak.

## Nyelvek
A kódban és a jelenetekben a magyar szöveg áll, és ez a fordítás kulcsa is. A szótár a `scripts/languages.gd` fájlban van.
- **Új felirat:** elég a magyar szöveget beírni a gombra, címkére vagy táblára, és felvenni a fordítását az `ENGLISH` szótárba. Ha a szövegbe szám kerül, a `tr("%dx  GYÓGYÍTÁS") % szám` forma kell.
- **Új nyelv:** egy új szótár, és egy-egy sor a `CODES`, a `NAMES` és a `BOOKS` listába. A gomb magától megjelenik a beállításokban.
- A választás a `user://settings.cfg` fájlba kerül. Az erdei táblák betűit váltáskor a `LevelRoom` faragja újra.

## Letölthető változatok (Windows, Linux)
`tools/windows/build.sh GODOT VERZIO KIMENETI_MAPPA [windows|linux|deb]` készíti el, a Godot 4.8 export sablonjai kellenek hozzá.
A `.pc` végű sorok a `project.godot` fájlban csak számítógépen érvényesek: ott OpenGL-lel fut a játék.
A kész csomag a `letoltes/Lamby-windows.zip`, a `letoltes/Lamby-linux.tar.gz`, a `letoltes/lamby.deb` és a `letoltes/Lamby.apk` (`tools/windows/build.sh … android`, az aláíró kulcs nincs a repóban), mindig csak a legfrissebb.
A linuxos változathoz glibc 2.34 kell (Ubuntu 22.04, Debian 12, Mint 21 vagy újabb). A `.deb` leírója a `tools/windows/deb/` mappában van.
A linuxos terminálparancsok a főoldalon vannak, a gombok alatt.
Verzióváltáskor a főoldal gombjait is újra kell rajzolni: `python3 tools/letoltes_gombok.py VERZIO`, és a `README.md`-ben átírni a számot.
Az exe nincs digitálisan aláírva, ezért a Windows első indításkor figyelmeztethet.

## Pályák
A világ pályái a `scripts/rooms/` mappában vannak, mindegyik kódból épül fel.

| Pálya | Mi van rajta |
| --- | --- |
| `town_room.gd` | a város: házak, óratorony, bolt, kút, szalmabábuk, méhes, mögötte a falu tyúkóllal, pajtával, szélmalommal, ruhaszárítókkal, körben kőfal; jobbra a kapun túl az erdő |
| `forest_room.gd` | fenyves: olvasható útjelző táblák, kidőlt fák, tisztás a karmolásos fenyővel, a mélybe vezető ösvények; balra a város, jobbra a tó |
| `shop_room.gd` | a bolt belseje, a város boltjának ajtaján át: elöl az eladónő, a boltív mögött a kovács; ferde nézet |
| `forest_edge_room.gd`, `forest_deep_room.gd`, `forest_room.gd`, `forest_shore_room.gd` | a négy erdő a falutól a tóig (`woodland_room.gd` a közös alapjuk); a harmadikban van a megkarmolt fa és az ösvény a dombra |
| `dig_room.gd` | a dombtető: a sziklával elzárt árok és a vakondember |
| `cave_room.gd` | víz alatti barlang a falu alatt: járatok (`WAYS`), nagy terem (`HALL`), hínárosok (`THICKETS`), a kút alja; az alakját a `CaveShape` rácsa adja, a gombák fénye a csúcsok színébe van sütve. A lakói: `DeepFrog` (látás, célzás, mozdulatok) és `DeepSpear` (közegellenállás). A testüket a `tools/szornyek/szobor.py` készíti |
| `arena_room.gd` | az óriási terem a barlang végén: ugyanaz a szikla (`CaveRoom`), más adatokkal (`_plan()`); itt él a `CrabGiant`, és itt áll a `WaterTemple` |
| `lake_room.gd` | part, hosszú, mély tó úszó rönkökkel, a fenekén barlanggal (`BED`, `CAVE`, `ROOF`), hatalmas hegy félúton menedékházzal; balra az erdő |

- **Új pálya:** új szkript az `OutdoorRoom` alapján. A `_build()` adja meg a `bounds` területet, a járható vonalat (`_prepare`), a hangulatot (`mood`) és az átjárókat (`exits`), majd fel kell venni a `RoomWorld.ROOMS` listába.
- **Átjáró:** `"kelet": {"side": 1.0, "to": "lake", "door": "nyugat"}` = a jobb szélén a tóhoz vezet, ott a `nyugat` nevű átjárónál jön ki.
- **Ösvény a háttérbe:** `_trail([(x, z) pontok], fél szélesség)`, még a `_meadow()` előtt. Fű, fa és virág nem nő rajta.
- **Növények:** `_grass`, `_far_grass`, `_flowers`, `_shrubs`, `_woods`; mindnek megadható egy `place(x, z)` függvény, hogy hová nem nőhet.
- **Napszak:** a világ `DayClock` csomópontja. A `hour` a kezdőóra (17 = délután öt), az Inspectorban átírható, például 20-ra az esti kipróbáláshoz. A pályák `mood` értéke a nappali hangulat, ebből számol alkonyatot és éjszakát.
- **Időjárás:** a világ `Weather` csomópontja. A `mode` az Inspectorban `AUTO` (magától esik néha), `DRY` vagy `RAIN`; az eső kipróbálásához állítsd `RAIN`-re. A shaderek a `weather` globális értéket olvassák: x = eső, y = nedvesség, z = szél. A szél egy helyen: `Weather.wind_at(x)`.
- **Ruhaszárító:** `WashingLine.build(egyik oszlop, másik oszlop, ["ing", "nadrag", ...])`. A fajták a `KINDS` listában vannak, a rajzuk az `assets/world/ruhak.png`.
- **Ereszcsatorna:** ha az `ink.water` egy `RoofWater`, a `TownHouse.shell()` és a `HouseKinds.build()` magától rászereli a csatornát és az ejtőcsövet. Kihagyni a `"gutters": []` kulccsal lehet.
- **Változatos lépések:** a `StepVariety` elején lévő tartományok mondják meg, mennyit térhet el egy lépés (`REACH`, `HIGH`, `RATE`, `HOP`), és milyen sűrűn jön egy nagyobb (`LEAP_EVERY`). A talajon lévő lábhoz nem nyúl, ezért az nem csúszik el.
- **Vizes Lamby:** a `PlayerRig3D` számolja (`_wet`, 0..1), a látványa a `lamby_wet.gdshaderinc`, a cseppek a `DripFx`.
- **Hol nő növény a városban:** az épületek helyét a `_plots`, a vízszintes telkeket a `_terraces` tárolja; mindkettőt a `_plan()` tölti ki, még a talaj előtt.
- **Ablakok és lámpák:** az `ink.lights = Vector2(18.6, 22.2)` a következő ablakokra szól: mikor gyulladnak ki és alszanak el (éjfél után 24 fölött folytatódik).
- **Felületek:** az `ink.stuff` a következő formák anyaga: `PLASTER`, `WOOD`, `STONE` vagy `SMOOTH`.
- **Ház:** `HouseKinds.design()` választ még nem használt összeállítást, `HouseKinds.build()` megépíti. Kézzel is megadható a `body`, `timber`, `panes`, `attic`, `extra`, `trim`, `base` kulcsokkal.
- **Bemenni valahová:** a pálya `doors` listájába kerül az ajtó (`x`, `y`, `to`, és `high`, `deep`: hol lebegjen a gomb). A `RoomWorld` intézi a be- és kilépést, és kijövetelkor ugyanoda teszi Lambyt.
- **A bolt:** a `ShopRoom` mozgatja Lambyt a padlón (`steer`, `step`), és ő adja a kamera helyét is. A kamera iránya `TURN` és `LIFT`, a távolsága `SEEN` (6,4 Lamby magas a kép, ez a 4. fokozat), beszélgetéskor `TALK_CLOSE`.
- **Futás a boltban:** a sebességet és a gyorsulást a `RoomWorld` adja át a játékostól (`run_speed`, `quickening`), így mindig a kintivel egyezik. A sála a `stand()` helyét kapja meg, a feje a `glance()` szerint fordul a kamera felé.
- **Bútor a boltban:** ami útban van, annak a téglalapja a `FULL` listába kell; ebből készül az ütközés és az útkeresés rácsa is.
- **Szereplők a boltban:** `ShopFolk`; a mondataik a `ShopRoom._people()` függvényben vannak, egyelőre próbaszövegek. A kovács a `BARS` ütemeire kalapál, a zene lejátszási helyéből számolva.
- **Bent Lamby maga a 3D-s modell:** kint a képe kerül a térbe, bent a `PlayerRig3D.stand_in()` a szobába állítja a modellt. A fényét a `ShopRoom.light_on_figure()` adja.
- **A szoba fénye:** `room.gdshaderinc`: a kintről jövő fény, és négy lámpa (a tűz is az). A csúcsszín alfája 0 = magától világít, 0,5 = ablaküveg. A boltíves fal áttűnik, ha Lamby mögötte van.
- **Olvasható tábla:** `sign_post(ink, hely, "első sor\nmásodik sor")`. A gombot és a ráközelítést a `RoomWorld` intézi (`READ_REACH`, `READ_CLOSE`).
- **Raytracing:** a `water_top_traced.gdshader` minden vízképpontból egy sugarat követ a képernyőn látszó térben. Hardveres (RTX) sugárkövetést a Godot 4.8 csak alacsony szinten ad, és a játék két megjelenítőjével nem használható.
- **Térbeli kép:** a játék a z = 0 síkban zajlik, a 3D-s kamera úgy van beállítva, hogy ez pontosan egybeessen a 2D-s ütközőkkel. Lamby képe egy lapon kerül a térbe, ezért a víz és a tárgyak eltakarhatják.
- **Kamera:** `look_ahead` (120), `ground_line` (0.7 = hol áll a talaj a képen), `jump_room`, `fall_look`.
- **Átjáró ideje:** `CLOSE_TIME` (0.5 s), `OPEN_TIME` (0.6 s).
- **Önbeállítás** (`ui/self_tuner.gd`): a célidő a `BUDGET` (21 ms), a fokozatok a `DESKTOP` és a `MOBILE` listában. Az első indításkor fut, vagy ha más videókártya van a gépben.
- **Betöltés** (`RoomWorld._build_all`): a pályák `LevelRoom.prepare()`-je háttérszálon fut, ezért a `_build()` nem nyúlhat a fához (`get_tree()`, `get_world_2d()`). A közös fákat a `SpruceTree.grove` zár védi.
- **Mérések és tapasztalatok:** [`TELJESITMENY.md`](TELJESITMENY.md), a szkriptek: [`tools/meres`](../tools/meres).
- **Sebesség mérése:** kapcsold be a részletes FPS-mérőt, és állítsd az FPS-limitet Nincsre. A „1% low” az utolsó 1000 képkocka leglassabb századából számol: ha ez jóval kisebb az FPS-nél, akadozik a játék. Androidon a képütemezés (`swappy_mode=0`) a beállított FPS-t célozza; az alapértelmezett automatikus mód 120 Hz-en 60-ról 40-re, majd 30-ra váltott, és csak nagy tartalékkal ment vissza.
- **Fény és árnyék kint:** a felületek a motor fényei nélkül, egy rajzolással készülnek (`sunlight.gdshaderinc`). Az álló dolgok árnyéka
  a `ShadeMap` képéről jön: a nap felől nézve minden árnyékvető távolsága, két színcsatornában. Csak a `ShadeMap.LAYER` rétegen lévő
  formák kerülnek rá, és csak akkor készül újra, ha a nap vagy a kamera eleget mozdult. Lamby árnyékát a saját képéből számolja,
  a többi mozgó figura alá `ContactShadow` kerül.
- **Ösvény:** a `doors` egy eleme `path` pontokat kaphat (és `name`, `door`, `words` mezőt): ott a `HillWalk` futtatja fel vagy le Lambyt a mélységben.
- **Kinti beszélgetés:** a pálya `folk` listája `{who, x, y, reach, lines, again}`; a `RoomWorld` kezeli a gombot és a buborékot.
- **Képütemezés:** a `FramePace` Androidon a beállított FPS-hez illő frissítést kér a kijelzőtől; ha az átáll, a motor korlátja kikapcsol.
- **Kontroller:** a `PadControls` a `PlayerHUD` jeleit küldi. A kiosztás és a betanított leképezések a `user://controls.cfg`-ben vannak (`ControlBindings`).
- **Víz:** a `water_cut.gdshader` sötétíti a mélységet, és Lamby körül (`figure_spot`) átlátszóbb marad; a nyílt víz háttere a `water_back.gdshader`. A fénykévék és a fényháló közösek (`water_light.gdshaderinc`). Úszni a `PlayerController.pull` irányába lehet.
- **Terhelés:** egy képkocka kb. 0,2–0,35 millió háromszög. Kint a kamera mindig szemből néz, erre épül a takarékosság: a `LevelRoom.put()` külön hálót tesz ki a képhez, a körvonalhoz és az árnyékhoz, és ami sosem látszhat, azt kihagyja (`SolidMesh.slices`). Apró, felületre simuló részletnél az `ink.casts = false` kiveszi az árnyékból. A fák és füvek 700 képpontos szeletekben kerülnek ki. A z = -300-nál távolabbi fenyők egy-egy lapon állnak (`SpruceCard`); a rajzlapjukat a `tools/fenyolap/fotoz.gd` és `osszerak.py` készíti a `SpruceTree` fáiból, ha azok változnak, újra kell futtatni.

## Fájlok
| Fájl | Szerep |
| --- | --- |
| `scenes/world.tscn`, `scripts/room_world.gd` | a világ: pályák betöltése és az átjárók (`RoomWorld`) |
| `scripts/follow_camera.gd` | követő kamera (`FollowCamera`) |
| `scripts/screen_iris.gd` | a szűkülő fekete kör (`ScreenIris`) |
| `scripts/level_stage.gd` | térbeli színpad: 3D-s kamera, nap, ég, Lamby képe a térben (`LevelStage`) |
| `scripts/level_room.gd`, `scripts/outdoor_room.gd` | a pályák közös alapja, és a szabadtéri táj: fű, fák, dombok (`LevelRoom`, `OutdoorRoom`) |
| `scripts/landscape.gd`, `scripts/solid_mesh.gd` | talaj a járható vonalból, és a 3D-s formák (`Landscape`, `SolidMesh`) |
| `scripts/spruce_tree.gd`, `shaders/needles.gdshader`, `assets/world/fenyo_ag.png` | a lucfenyők: törzs, ágak, rajzolt lomb (`SpruceTree`) |
| `scripts/day_clock.gd`, `scripts/clock_hands.gd` | a játékvilág órája és az óratorony mutatói (`DayClock`, `ClockHands`) |
| `scripts/weather.gd`, `scripts/rain_view.gd`, `shaders/rain.gdshader`, `shaders/rain_splash.gdshader` | időjárás: eső, szél, nedvesség, és az eső látványa és hangja (`Weather`, `RainView`) |
| `scripts/rain_gutter.gd`, `scripts/roof_water.gd`, `shaders/runoff.gdshader` | ereszcsatornák, és a tetőről lefolyó víz (`RainGutter`, `RoofWater`) |
| `scripts/washing_line.gd`, `shaders/cloth.gdshader` | ruhaszárító fizikával mozgó ruhákkal és kötéllel (`WashingLine`) |
| `scripts/rooms/shop_room.gd`, `scripts/shop_folk.gd`, `shaders/room.gdshaderinc` | a bolt belseje, a két embere és a lámpafény (`ShopRoom`, `ShopFolk`) |
| `scripts/town_things.gd` | lámpa, hordó, kút, láda, muskátli, kaptárak (`TownThings`) |
| `shaders/glass.gdshader`, `shaders/halo.gdshader`, `shaders/lights_on.gdshaderinc` | tükröződő ablaküveg, esti fényudvarok, a napszak közös számításai |
| `scripts/cave_bands.gd` | a barlang hálóinak sávokra bontása, hogy a képen kívüli rész ne rajzolódjon ki (`CaveBands`) |
| `scripts/town_house.gd`, `scripts/house_kinds.gd`, `scripts/mountain_hut.gd` | a házak részei, az egyedi összeállítások és a menedékház (`TownHouse`, `HouseKinds`, `MountainHut`) |
| `scripts/wood_sign.gd` | domború fatábla kiemelkedő betűkkel (`WoodSign`) |
| `shaders/water_top.gdshaderinc` | a tó felszíne, egyszerű és sugárkövetett változatban |
| `scripts/farm_yard.gd`, `scripts/yard_hen.gd`, `scripts/hen_house.gd`, `scripts/turning_part.gd` | a falu udvarai, a tyúkok, az ól sora és a forgó vitorla (`FarmYard`, `YardHen`, `HenHouse`, `TurningPart`) |
| `scripts/water_zone.gd`, `scripts/water_fx.gd`, `scripts/water_sound.gd` | hol van víz, buborékok és csobbanás, a víz hangjai (`WaterZone`, `WaterFx`, `WaterSound`) |
| `scripts/water_bubbles.gd`, `shaders/bubble.gdshader` | a buborékok mozgása és üveges rajza (`WaterBubbles`) |
| `scripts/player_controller.gd` | mozgás, ugrás, úszás, Dash, guggolás, leugrás a platformról (`PlayerController`) |
| `scripts/player_rig_3d.gd` | 3D-s Lamby SubViewportban, animáció, szablya (`PlayerRig3D`) |
| `scripts/step_variety.gd` | nincs két egyforma futólépés: a lépések hossza, magassága, üteme (`StepVariety`) |
| `scripts/idle_fidgets.gd` | várakozó animációk: fül, láb, ábrándozás; 30 másodperc után kezdődnek (`IdleFidgets`) |
| `scripts/drip_fx.gd`, `shaders/lamby_wet.gdshaderinc` | a vizes Lamby: csöpögés, és a nedves bunda és ruha (`DripFx`) |
| `scripts/thought_bubble.gd` | gondolatbuborék (`ThoughtBubble`) |
| `scripts/body_space.gd` | mennyi hely van a figura körül, ehhez hajlik a haja (`BodySpace`) |
| `scripts/sabre_guard.gd` | a szablya kikerüli a testet, és eltolja a füleket (`SabreGuard`) |
| `assets/lamby/`, `shaders/` | Lamby hálói és festő shaderei |
| `tools/bake_lamby.gd` | a hálók újrasütése: `godot --headless --path . -s tools/bake_lamby.gd` |
| `scripts/deep_frog.gd`, `scripts/deep_spear.gd` | mélységi békák: látás, vadászat, ostrom, rugós testlánc; a nehézségük a `level` (`DeepFrog`, `DeepSpear`) |
| `scripts/cave_bones.gd`, `scripts/cave_plants.gd`, `scripts/fish_shoal.gd` | csontok, hínárok, átvonuló apró halak |
| `scripts/glow_mushroom.gd`, `scripts/cave_rubble.gd`, `scripts/cave_chest.gd` | leszedhető gomba, szétverhető kőomlás, láda |
| `scripts/water_blast.gd`, `shaders/water_blast.gdshader` | a varázslat szétlöki a vizet |
| `shaders/crystal.gdshader` | sugárkövetett kristály: tükröződés, fénytörés, színekre bomlás; az alakjuk táblázatát a `cave_room.gd` készíti |
| `scripts/player_health.gd`, `ui/life_bar.gd`, `shaders/life_bar.gdshader` | Lamby élete, és az életcsík rajza (`PlayerHealth`, `LifeBar`) |
| `scripts/player_shield.gd`, `ui/shield_glass.gd`, `shaders/shield_glass.gdshader` | Lamby pajzsa, és a törött üveg, ami töltéskor összeáll (`PlayerShield`, `ShieldGlass`) |
| `scripts/dive_sense.gd` | előre kiszámolja, mikor csobban Lamby a vízbe; ebből tudja, mikor vegye föl a maszkot (`DiveSense`) |
| `scripts/water_splash.gd`, `tools/csobbanas/` | a csobbanás, és a képsorának elkészítése (`assets/world/csobbanas.png`) |
| `tools/kellekek.gd` | a maszk, a lencséje, a kopoltyúk és a sál hálója: `godot --headless --path . -s tools/kellekek.gd` |
| `tools/ritkitas/` | hálók ritkítása úgy, hogy a kép alig változzon |
| `tools/town_music/` | a város zenéje, lásd a [leírását](VAROS_ZENE.md) |
| `tools/barlang/szikla.py` | a barlang falának festett, domború sziklafelülete (`assets/world/barlang_szikla.png`), a `shaders/cave.gdshader` teszi a falra |
| `tools/flaska/` | a kuprit flaska képeinek sugárkövetője |
| `tools/water_music/` | a víz alatti zene elkészítése, lásd a [leírását](../tools/water_music/README.md) |
| `scripts/swim_motion.gd` | Lamby kétféle úszása: lábtempó mellúszó karcsapásokkal, és delfinező testhullám (`SwimMotion`) |
| `ui/sound_output.gd` | melyik hangeszközön szóljon a játék (`SoundOutput`) |
| `ui/settings_menu.gd` | beállításpanel: hangerő, minőség, raytracing, FPS-limit, nyelv (`SettingsMenu`) |
| `scripts/spruce_card.gd`, `shaders/tree_card.gdshader` | a távoli fenyők lapjai |
| `ui/window_modes.gd` | teljes képernyő, dedikált és ablakos mód, monitorváltás (`WindowModes`) |
| `ui/loading_screen.gd` | fekete töltőkép, lassabb gépen a futó Lambyvel (`LoadingScreen`) |
| `ui/self_tuner.gd` | az első indításkor a géphez állítja a képet (`SelfTuner`) |
| `ui/cost_probe.gd` | mérőgomb: mi mennyi időt visz el egy képből (`CostProbe`) |
| `ui/fps_meter.gd` | FPS-mérő a bal felső sarokban (`FpsMeter`) |
| `ui/machine_load.gd` | a teljes mérőhöz a processzor, a szálak és a memória mérése (`MachineLoad`) |
| `scripts/languages.gd` | a nyelvek és a szótáraik (`Languages`) |
| `scripts/dash_fx.gd` | Dash látványa: utóképek, csík, gyűrű, por (`DashFx`) |
| `scripts/magic_burst.gd` | varázslat: töltés, repülés, robbanás (`MagicBurst`) |
| `scripts/rail_enemy.gd` | sínen mozgó próbacélpont (`RailEnemy`) |
| `ui/act_prompt.gd`, `ui/speech_bubble.gd` | a helyszínen lebegő gomb és a szövegbuborék (`ActPrompt`, `SpeechBubble`) |
| `ui/touch_stick.gd` | a két joystick közös alapja (`TouchStick`) |
| `ui/move_stick.gd` | mozgató joystick (`MoveStick`) |
| `ui/desktop_controls.gd` | billentyűzet és egér számítógépen (`DesktopControls`), csak a HUD jeleit küldi |
| `ui/aim_stick.gd` | célzó joystick (`AimStick`) |
| `ui/player_hud.tscn`, `scripts/player_hud.gd` | HUD (`PlayerHUD`), játéklogika nélkül |
| `scenes/player_test.tscn` | régi próbapálya a három próbacélponttal |
| `assets/audio/` | hanggyűjtemény: `bosses/`, `music/`, `monsters/`, `sfx/` |
| `tools/boss_music/` | a boss zenéjének előállítása, lásd [BOSS_ZENE.md](BOSS_ZENE.md) |
| `tools/shop_music/` | a bolt zenéjének előállítása és masterelése, lásd [BOLT_ZENE.md](BOLT_ZENE.md) |
| `tools/terfarago/` | csak egy útmutató: a Térfaragó zenekeverő a [saját repójába](https://github.com/PreasePow/terfarago-letolto) költözött |
| `tools/zenekar/` | a bolt zenéjét játszó 3D-s zenekar, külön Godot-projekt a videókhoz ([leírás](../tools/zenekar/README.md)) |
| `tools/terkep.py` | a [kódtérképet](KODTERKEP.md) írja: melyik függvény hol van |
| `tools/setup_ai_stack.sh` | a projekt legelső beállító szkriptje: létrehozza az `AGENTS.md`-t és a fájltérképet, ha hiányoznak |
| `models/durbincs/` | az első boss 3D modellje és forrása, a játék nem tölti be ([leírás](../models/durbincs/README.md)) |
| `models/pluss/` | a plüss Lamby képeinek forrása ([leírás](../models/pluss/README.md)) |
| `tools/fenyo_ag.py`, `tools/feluletek.py` | a fenyőágak és a házak felületeinek rajza (`assets/world/`) |
| `tools/ruhak.py` | a kiteregetett ruhák rajza (`assets/world/ruhak.png`) |
| `tools/viz_hangok.py`, `tools/tyuk_hangok.py`, `tools/eso_hang.py`, `tools/csorgas_hang.py` | a víz, a tyúkok, az eső és az ereszcsatorna hangjainak előállítása |
| `tools/mesebetu.py`, `assets/fonts/` | a táblák mesebetűje és a licence |
| `tools/sziv_rajz.py` | a gondolatbuborék szívének rajza |
| `tools/windows/`, `letoltes/` | a windowsos és linuxos csomag készítése, és a kész csomagok |
| `kellekek/` | régi elemek, köztük az első Lamby önálló projektként ([leírás](../kellekek/README.md)) |
| `marketing/tiktok/` | a TikTokra szánt videók ([leírás](../marketing/tiktok/README.md)) |
| `scenes/main_game.tscn`, `scripts/main_game.gd` | a gyógyítás és a pajzs korai váza, a játék nem használja |
| `ui/flask_look.gd`, `shaders/flask.gdshader`, `shaders/flask_glow.gdshader` | a kuprit flaska: három fokozat, és a benne lötyögő vér. A képei (`assets/ui/flaska_*.png`) a `tools/flaska/kuprit.py` sugárkövetőjéből jönnek |
| `ui/charge_mark.gd` | a töltetek rajzolt száma, a töltődő pajzs jele és a visszaszámláló |
| `scripts/slime_plant.gd`, `shaders/slime_plant.gdshader` | a slime-ok növénye: a hálója, és a festett erek, átszűrődő fény, tusvonal |
| `scripts/lamby_bag.gd` | Lamby hátizsákja: a modell, a rugós mozgása, és az ikonja (`tools/hatizsak/ikon.gd` → `assets/ui/hatizsak.png`) |
| `ui/hdr_mode.gd` | HDR: a fehér fölötti fény (`hdr` globális shader-érték) és a ragyogás be- és kikapcsolása; Windowson a Direct3D 12-es újraindítás a kijelzős HDR-hez (`user://kep.cfg`) |
| `scripts/soft_glow.gd`, `shaders/soft_glow.gdshader` | lágy ragyogás a gombák és a slime-ok körül |
| `ui/bag_panel.gd` | a hátizsák ablaka: rekeszek, bennük amit gyűjtött |
| `scripts/snare_weed.gd`, `shaders/snare_weed.gdshader` | a rejtőző, rátekeredő hínár: 36 rugós gerincpont, a hálót a shader hajlítja köréjük |
| `scripts/crab_giant.gd` | a páncélos rákszörny: öt életcsík (`stage`), támadások, gyenge pontok (`face`, `core`, `pincer`), megragadás, kulcs; a lábai a talajon állnak és felváltva lépnek, az ollói rugón követik a célt. A testét, a letörő páncélját, a kicsinyeit és a közös 4K-s textúrát a `tools/szornyek/rak.py` készíti (formázás: `agyag.py`, festés: `festo.py`, kell hozzá numba és xatlas), a hálót a `ment_festett.gd`, a körvonalát a `vonal.gd` |
| `scripts/sand_bed.gd`, `shaders/sand_bed.gdshader` | az óriási terem homokja: dűnék, a beásott rák dombja és járata, a csapások kráterei; a formáját a shader számolja |
| `scripts/sand_spray.gd`, `shaders/sand_spray.gdshader` | a fölvert homok szemcséi és az iszapfelhők |
| `scripts/claw_jet.gd`, `shaders/claw_jet.gdshader` | az ollócsattintás vízlökése |
| `scripts/rooms/arena_room.gd`, `scripts/arena_ruins.gd` | az óriási terem és a háttér romos oszlopsora |
| `scripts/sharp_view.gd`, `shaders/sharp_view.gdshader` | éles nagyítás: a térbeli kép kisebb nézetbe készül, és a shader nagyítja a kijelzőre; a `LevelStage._fit_lines()` kapcsolja, csak ha a kép kisebb a kijelzőnél. Az aktív 3D nézet: `stage.sharp.active()` |
| `scripts/crablet.gd` | a rákszörny kicsinye: kirepül, odarohan, ráugrik Lambyre és rágja; a Dash lerázza |
| `shaders/crab.gdshader` | a rákok festett páncélja: domborzat, nedves csillogás, izzó mag és repedések, az utolsó csíkban izzás |
| `scripts/burst_pod.gd` | durranógubó: nekirohanásra vagy vágásra robban |
| `scripts/water_temple.gd`, `shaders/temple_mark.gdshader` | a víztemplom homlokzata és a kapu nyitása |
| `ui/foe_bar.gd` | a főnök életcsíkja és a nyomkodás jele; a `LevelRoom.foe()` mondja meg, mit mutasson |
| `scripts/slime.gd`, `scripts/slime_bloom.gd`, `shaders/slime.gdshader` | a kis slime-ok, a virágjuk, és a fejre olvadó nagy slime a levegővel |
| `scripts/creature_voice.gd` | a vízi lények hangjai, három változatból (`tools/vizi_lenyek_hangjai.py` készíti) |
| `scripts/place_music.gd` | a szabadtéri pályák zenéje, egyelőre a városé |
| `scripts/machine_care.gd` | játék közben a géphez igazítja a térbeli kép felbontását, és megmondja, hány pálya épülhet egyszerre |
| `scripts/heal_bag.gd`, `scripts/shield_timer_controller.gd` | gyógyító töltetek (`HealBag`, a játék is ezt használja) és pajzsidőzítő (`ShieldTimerController`, egyelőre csak a fenti vázban) |
| `scripts/player_rig.gd` | korábbi 2D-s figura, nem használt |

## HUD-jelek
`move_left_changed(pressed)`, `move_right_changed(pressed)`,
`move_down_changed(pressed)`, `move_changed(pull)` (a kar teljes állása, a boltban ez számít), `jump_requested`,
`aim_changed(direction)`, `attack_held_changed(pressed)`, `attack_requested(direction)`, `slot_selected(index)`
(0 = szablya, 1 = mágia), `heal_requested`, `act_requested` (a lebegő gomb: olvasás, belépés, beszélgetés). A nulla irány azt jelenti: amerre a figura néz.

## Hangolható értékek
A `TODO_` kezdetű számok csak ideiglenes próbaértékek, szabadon átírhatók; a végleges erősséget még nem döntöttük el.
- Mozgás: `TODO_run_speed`, `TODO_jump_velocity`, `TODO_gravity` stb.
- Guggolás: `TODO_crouch_height` (0.65 = ekkora részére csökken a test magassága), `TODO_crouch_speed` (80).
- Úszás: `TODO_swim_speed` (175), `TODO_swim_kick` (-265), `TODO_dive_speed` (210), `TODO_wade` (0.72 = ennyivel lassabb a sekély vízben), `TODO_swim_depth` (26 = ennél mélyebben nincs járás és guggolás), `TODO_bottom_gap` (12 = ennyivel a fenék fölött úszik).
- Élet: `PlayerHealth.MAXIMUM` (500), `PlayerHealth.TODO_HIT` (50 = ennyit visz el egy találat).
- Idő: `TODO_hour_seconds` (45 = ennyi másodperc egy játékbeli óra), a bolt lámpája: `TODO_SHOP_LIGHTS` (17.9–21.0).
- Időjárás: `TODO_dry_hours` (6–12 játékbeli óra két eső között), `TODO_rain_hours` (1.6–3), `TODO_wind` (0.9, 1.5, 3.1 m/s: nappal, este, esőben).
- Vizes Lamby: `TODO_soak_seconds` (16 = ennyi alatt ázik át az esőben), `TODO_dry_seconds` (50 = ennyi alatt szárad meg).
- Hegy: `TODO_STEP` (162 = a pici platformok távolsága; sima ugrással 96 érhető el).
- Fal: `TODO_wall_push_speed` (380), `TODO_wall_push_time` (0.2 s).
- Dash: `TODO_double_tap_window` (0.25 s), `TODO_dash_speed`, `TODO_dash_time`, `TODO_dash_cooldown`, `TODO_dash_buffer`.
- Ellenfél: `TODO_speed`, `TODO_hits_to_defeat` (3), `TODO_respawn_seconds`.
- Varázslat: `HOMING` (0.18), `CHARGE_TIME` (0.7 s), `FLY_TIME`, `BLAST_RADIUS`.
- Harcállás: `COMBAT_HOLD` (2.5 s), `ALERT_RADIUS`.

## Képfrissítés
A fizika és az animáció 60 lépés/mp. A köztes képeket a Godot fizikai simítása adja (`physics/common/physics_interpolation`),
a shaderek értékeit és a sálat a `PlayerRig3D._process`. Ha valamit áthelyezel a pályán, utána hívd meg rajta a
`reset_physics_interpolation()` függvényt, különben egy lépésig átcsúszik a képen.

## Ismert hiányok
- Android-tableten futott már, de a 0.59 óta készült változások ott még nincsenek visszaigazolva.
- A támadások csak a próbaellenfelekre hatnak. Még nincs rendes sebzés, a játékos nem veszít életet, és a támadások között nincs várakozás (csak a Dashnek van).
- Nem néztük meg, hogy a nagy gombok kisebb vagy más alakú kijelzőn is jól elférnek-e.
- Egyelőre csak a víz, az eső és a tyúkok hangjai szólnak. A boss zenéje elkészült, de nincs bekötve.

## A vér mozgása a flaskában

A `FlaskLook` két lengésformát számol: a felszín billenését, és a közepe–széle hullámot. A frekvenciájuk a hengeres edény
képletéből jön, a csillapodásuk a fal menti súrlódásból. A vér adatai 37 °C-on: 1064 kg/m³ és 3,35 mPa·s
([Wesołowski és Młynarczak, 2019](https://www.preprints.org/manuscript/201907.0090), nem lektorált kézirat).
Lassú mozgásnál a vér besűrűsödik, ezt is követi. Az üreg sugara 4,5 cm-nek van véve; Lamby mozgásából 1 képpont 1 cm.
