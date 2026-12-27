# Changelog – próbapálya (`scenes/player_test.tscn`)

Minden 2026-12-27-én készült. A verziószámok utólagos címkék: a köztes állapotok
nem kaptak külön commitot, a fájlok a végső változatot tartalmazzák.

## 0.17 – Fülek a beállításokban
- Teljes képernyős menü böngészőszerű fülekkel: Hang, Grafika, Teljesítmény.
- [Képek](docs/media/beallitasok_v0.17.png)

## 0.16 – Beállítások
- Beállítás gomb felül középen: hangerő, a figura grafikai minősége, FPS-limit. Nyitva a játék megáll, a választás megmarad.
- [Képernyőkép](docs/media/beallitasok_v0.16.png)

## 0.15 – Csillag nélkül
- Kikerült az induláskori csillag alakú villanás.
- [Videó](docs/media/17_v0.15_dash_vegso.mp4) (a végén lassítva)

## 0.14 – Szürke Dash
- Minden Dash-effekt halványszürke és átlátszó.
- [Videó](docs/media/16_v0.14_dash_szurke.mp4) (a végén lassítva)

## 0.13 – Látványosabb Dash
- Színes (kékeszöld-lila) utóképek, fénycsík, induló gyűrű csillanással, por a talajon és nyúlás Dash közben. Csak látvány.
- [Videó](docs/media/15_v0.13_dash_fx.mp4) (a végén lassítva)

## 0.12 – Dash
- Duplakoppos Dash irányonként, cooldownnal és rövid pufferrel; levegőben is működik.
- Sebességcsíkok Dash közben. Minden időzítés és sebesség `TODO_` helyőrző.
- [Videó](docs/media/14_v0.12_dash.mp4)

## 0.11 – HUD-elrendezés
- Nagyobb ATTACK stick; JUMP a stick fölött balra, fegyverváltó jobbra.
- A gombcsoport közelebb került a jobb szélhez.
- Négyzetes HEAL gomb, a pajzsjelző alatta.
- Nagy, kerek LEFT / RIGHT gombok.
- [Videó](docs/media/13_v0.11_hud.mp4) · Képek: [JUMP jobbra](docs/media/hud_v0.11a_jump_jobbra.png) · [JUMP fent](docs/media/hud_v0.11b_jump_fent.png) · [kerek gombok](docs/media/hud_v0.11d_kerek_gombok.png) · [végső](docs/media/hud_v0.11_vegso.png)

## 0.10 – Célzás
- ATTACK joystick (`ui/aim_stick.gd`): húzás céloz, elengedés támad.
- Egyetlen SZABLYA / MÁGIA váltógomb a két slot helyett.
- A támadás lenyomás helyett elengedéskor indul.
- [Videó](docs/media/12_v0.10_joystick.mp4)

## 0.9 – Ellenfelek
- Sínen mozgó próbacélpontok (`scripts/rail_enemy.gd`), 3 találat, visszatérés.
- A varázsgömb 18%-ban fordul a célpont felé.
- Harcállás: harc közben nem fut a pihenő animáció.
- Videók: [ellenfelek](docs/media/10_v0.9a_ellenfelek.mp4) · [harcállás](docs/media/11_v0.9b_harcallas.mp4)

## 0.8 – Pályajavítás
- A peremek feljebb kerültek és alulról átjárhatók; Lamby nem akad be.
- Ehhez a verzióhoz nincs videó.

## 0.7 – Látványos mágia
- Töltés varázskörrel és villámokkal, nagy gömb, robbanás (`scripts/magic_burst.gd`).
- [Videó](docs/media/09_v0.7_nagy_magia.mp4)

## 0.6 – Fegyverek
- Magyar szablya és varázslat (csak látvány, sebzés nélkül).
- [Videó](docs/media/08_v0.6_szablya_magia.mp4)

## 0.5 – Életjelek
- Légzés, lihegés, nézelődés, pislogás, fülrándítás, farokcsóválás, gyapjúrezgés.
- [Videó](docs/media/07_v0.5_eletjelek.mp4)

## 0.4 – 3D figura
- 3D-ben renderelt Lamby a 2D pályán (`scripts/player_rig_3d.gd`).
- [Videó](docs/media/06_v0.4_3d.mp4)

## 0.3 – 2D figura
- Fej, nyak, karok, lábak rugós utánlengéssel (`scripts/player_rig.gd`, már nem használt).
- Törzsanimáció, körvonal, érkezési por.
- Videók: [végtagok](docs/media/01_v0.3a_vegtagok.mp4) · [törzsanimáció](docs/media/02_v0.3b_torzsanimacio.mp4) · [csiszolás](docs/media/03_v0.3c_csiszolas.mp4) · [nyak](docs/media/04_v0.3d_nyak.mp4) · [rövidebb nyak](docs/media/05_v0.3e_rovidebb_nyak.mp4)
- [Korai próbakép](docs/media/figura_2d_v0.3.png)

## 0.2 – Próbapálya
- Padló, peremek, falak, bekötött HUD.

## 0.1 – Mozgás
- Futás, ugrás, coyote time, ugrás-pufferelés (`scripts/player_controller.gd`).

## Megjegyzések
- A `TODO_` kezdetű számok (pl. futási sebesség, ugrás, Dash) csak ideiglenes próbaértékek. A végleges játékbeli erősséget még nem döntöttük el, szabadon átírhatók.
- Valódi Android-eszközön még nem futott.
- A videófájlok elején lévő szám (01–17) a verziók szerinti sorrend: a nagyobb szám újabb állapotot mutat. A 15–16-os videót utólag vettük fel újra.
- Az új videók neve a feltöltött tesztvideók mintáját követi, sorban számozva: `lamby_teszt-18.mp4`, `lamby_teszt-19.mp4` stb.
