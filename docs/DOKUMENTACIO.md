# Próbapálya – dokumentáció

Állapot: 2026-12-29. A verziónkénti történet és a videók: [`../CHANGELOG.md`](../CHANGELOG.md).

## Futtatás
Godot 4.8-ban nyisd meg a `scenes/player_test.tscn` jelenetet, és nyomj **F6**-ot.
A projekt fő jelenete (`run/main_scene`) telefonon és tableten még a HUD, számítógépen a próbapálya.

## Irányítás
| Elem | Mit csinál |
| --- | --- |
| Mozgató stick (bal oldalt) | balra-jobbra futás; kétszer gyorsan ugyanarra koppintva vagy lökve: Dash |
| Mozgató stick lehúzva | a földön guggol, átjárható platformon leugrik alá |
| Mozgató stick ferdén le | guggolva megy, platformon is |
| Falnak futva, majd elfordulva | ráteszi a kezét, aztán ellöki magát |
| JUMP | ugrás (coyote time és pufferelés) |
| ATTACK stick | húzás céloz, elengedés támad; koppintás: a nézés irányába, a kar középen marad |
| ATTACK stick nyomva tartva (mágia) | tölt, közben célozható, futhat és ugorhat is, elengedéskor lő |
| SZABLYA / MÁGIA | fegyverváltás; a szablyát a háta mögül húzza elő, és oda teszi vissza |
| HEAL | a próbapályán még nem csinál semmit |
| BEÁLLÍTÁS (felül középen) | hangerő, felbontás (Full HD / 4K), FPS-limit (30–144 vagy nincs); nyitva a játék megáll |

### Számítógépen
| Elem | Mit csinál |
| --- | --- |
| A / D vagy balra, jobbra nyíl | futás, kétszer gyorsan: Dash |
| S vagy le nyíl | guggolás, platformon leugrás |
| Szóköz | ugrás |
| Shift | Dash |
| Bal egérgomb | támadás az egér felé, mágiánál nyomva tartva tölt |
| Q | fegyverváltás |
| Esc | beállítások, kilépés |

A Grafika fülön a kijelző lehet teljes, dedikált (keret nélküli, közben a tálca is megnyitható) vagy ablak.

## Letölthető változatok (Windows, Linux)
`tools/windows/build.sh GODOT VERZIO KIMENETI_MAPPA [windows|linux|deb]` készíti el, a Godot 4.8 export sablonjai kellenek hozzá.
A `.pc` végű sorok a `project.godot` fájlban csak számítógépen érvényesek: ott a próbapálya indul, OpenGL-lel.
A kész csomag a `letoltes/Lamby-windows.zip`, a `letoltes/Lamby-linux.tar.gz` és a `letoltes/lamby.deb`, mindig csak a legfrissebb.
A linuxos változathoz glibc 2.34 kell (Ubuntu 22.04, Debian 12, Mint 21 vagy újabb). A `.deb` leírója a `tools/windows/deb/` mappában van.
A linuxos terminálparancsok a főoldalon vannak, a gombok alatt.
Verzióváltáskor a főoldal gombjait is újra kell rajzolni: `python3 tools/letoltes_gombok.py VERZIO`, és a `README.md`-ben átírni a számot.
Az exe nincs digitálisan aláírva, ezért a Windows első indításkor figyelmeztethet.

## Fájlok
| Fájl | Szerep |
| --- | --- |
| `scripts/player_controller.gd` | mozgás, ugrás, Dash, guggolás, leugrás a platformról (`PlayerController`) |
| `scripts/player_rig_3d.gd` | 3D-s Lamby SubViewportban, animáció, szablya (`PlayerRig3D`) |
| `scripts/idle_fidgets.gd` | várakozó animációk: fül, láb, ábrándozás (`IdleFidgets`) |
| `scripts/thought_bubble.gd` | gondolatbuborék (`ThoughtBubble`) |
| `scripts/body_space.gd` | mennyi hely van a figura körül, ehhez hajlik a haja (`BodySpace`) |
| `scripts/sabre_guard.gd` | a szablya kikerüli a testet, és eltolja a füleket (`SabreGuard`) |
| `assets/lamby/`, `shaders/` | Lamby hálói és festő shaderei |
| `tools/bake_lamby.gd` | a hálók újrasütése: `godot --headless --path . -s tools/bake_lamby.gd` |
| `ui/settings_menu.gd` | beállításpanel: hangerő, minőség, FPS-limit (`SettingsMenu`) |
| `scripts/dash_fx.gd` | Dash látványa: utóképek, csík, gyűrű, por (`DashFx`) |
| `scripts/magic_burst.gd` | varázslat: töltés, repülés, robbanás (`MagicBurst`) |
| `scripts/rail_enemy.gd` | sínen mozgó próbacélpont (`RailEnemy`) |
| `ui/touch_stick.gd` | a két joystick közös alapja (`TouchStick`) |
| `ui/move_stick.gd` | mozgató joystick (`MoveStick`) |
| `ui/desktop_controls.gd` | billentyűzet és egér számítógépen (`DesktopControls`), csak a HUD jeleit küldi |
| `ui/aim_stick.gd` | célzó joystick (`AimStick`) |
| `ui/player_hud.tscn`, `scripts/player_hud.gd` | HUD (`PlayerHUD`), játéklogika nélkül |
| `scenes/player_test.tscn` | próbapálya |
| `assets/audio/` | hanggyűjtemény: `bosses/`, `monsters/`, `sfx/` |
| `tools/boss_music/` | a boss zenéjének előállítása, lásd [BOSS_ZENE.md](BOSS_ZENE.md) |
| `models/durbincs/` | az első boss 3D modellje és forrása, a játék nem tölti be ([leírás](../models/durbincs/README.md)) |
| `models/pluss/` | a plüss Lamby képeinek forrása ([leírás](../models/pluss/README.md)) |
| `tools/sziv_rajz.py` | a gondolatbuborék szívének rajza |
| `tools/windows/`, `letoltes/` | a windowsos és linuxos csomag készítése, és a kész csomagok |
| `kellekek/` | régi elemek, köztük az első Lamby önálló projektként ([leírás](../kellekek/README.md)) |
| `marketing/tiktok/` | a TikTokra szánt videók ([leírás](../marketing/tiktok/README.md)) |
| `scenes/main_game.tscn`, `scripts/main_game.gd` | a gyógyítás és a pajzs korai váza, a próbapálya nem használja |
| `scripts/heal_bag.gd`, `scripts/shield_timer_controller.gd` | gyógyító töltetek (`HealBag`) és pajzsidőzítő (`ShieldTimerController`), egyelőre csak a fenti vázban |
| `scripts/player_rig.gd` | korábbi 2D-s figura, nem használt |

## HUD-jelek
`move_left_changed(pressed)`, `move_right_changed(pressed)`,
`move_down_changed(pressed)`, `jump_requested`,
`aim_changed(direction)`, `attack_held_changed(pressed)`, `attack_requested(direction)`, `slot_selected(index)`
(0 = szablya, 1 = mágia), `heal_requested`. A nulla irány azt jelenti: amerre a figura néz.

## Hangolható értékek
A `TODO_` kezdetű számok csak ideiglenes próbaértékek, szabadon átírhatók; a végleges erősséget még nem döntöttük el.
- Mozgás: `TODO_run_speed`, `TODO_jump_velocity`, `TODO_gravity` stb.
- Guggolás: `TODO_crouch_height` (0.65 = ekkora részére csökken a test magassága), `TODO_crouch_speed` (80).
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
- A windowsos exe valódi Windowson még nem futott.
- Android-tableten futott már, de a 0.59 óta készült változások ott még nincsenek visszaigazolva.
- A támadások csak a próbaellenfelekre hatnak. Még nincs rendes sebzés, a játékos nem veszít életet, és a támadások között nincs várakozás (csak a Dashnek van).
- Nem néztük meg, hogy a nagy gombok kisebb vagy más alakú kijelzőn is jól elférnek-e.
- A játék még semmit nem játszik le (a boss zenéje elkészült, de nincs bekötve), ezért a hangerő-csúszkának nincs hallható hatása.
