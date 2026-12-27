# Changelog – próbapálya (`scenes/player_test.tscn`)

Minden 2026-12-27-én készült. A verziószámok utólagos címkék: a köztes állapotok
nem kaptak külön commitot, a fájlok a végső változatot tartalmazzák.

## 0.11 – HUD-elrendezés
- Nagyobb ATTACK stick; JUMP a stick fölött balra, fegyverváltó jobbra.
- A gombcsoport közelebb került a jobb szélhez.
- Négyzetes HEAL gomb, a pajzsjelző alatta.
- Nagy, kerek LEFT / RIGHT gombok.
- [Videó](docs/media/lamby_v0.11.mp4) · [Kép](docs/media/hud_v0.11.png)

## 0.10 – Célzás
- ATTACK joystick (`ui/aim_stick.gd`): húzás céloz, elengedés támad.
- Egyetlen SZABLYA / MÁGIA váltógomb a két slot helyett.
- A támadás lenyomás helyett elengedéskor indul.
- [Videó](docs/media/lamby_v0.10.mp4)

## 0.9 – Ellenfelek
- Sínen mozgó próbacélpontok (`scripts/rail_enemy.gd`), 3 találat, visszatérés.
- A varázsgömb 18%-ban fordul a célpont felé.
- Harcállás: harc közben nem fut a pihenő animáció.

## 0.8 – Pályajavítás
- A peremek feljebb kerültek és alulról átjárhatók; Lamby nem akad be.

## 0.7 – Látványos mágia
- Töltés varázskörrel és villámokkal, nagy gömb, robbanás (`scripts/magic_burst.gd`).

## 0.6 – Fegyverek
- Magyar szablya és varázslat (csak látvány, sebzés nélkül).

## 0.5 – Életjelek
- Légzés, lihegés, nézelődés, pislogás, fülrándítás, farokcsóválás, gyapjúrezgés.

## 0.4 – 3D figura
- 3D-ben renderelt Lamby a 2D pályán (`scripts/player_rig_3d.gd`).

## 0.3 – 2D figura
- Fej, nyak, karok, lábak rugós utánlengéssel (`scripts/player_rig.gd`, már nem használt).
- Törzsanimáció, körvonal, érkezési por.
- [Korai próbakép](docs/media/figura_2d_v0.3.png)

## 0.2 – Próbapálya
- Padló, peremek, falak, bekötött HUD.

## 0.1 – Mozgás
- Futás, ugrás, coyote time, ugrás-pufferelés (`scripts/player_controller.gd`).

## Megjegyzések
- A `TODO_` értékek helyőrzők, nem balanszdöntések.
- Valódi Android-eszközön még nem futott.
- A `PROJECT_SPEC.md` még két váltóslotot ír.
- A korábbi tesztvideók többségét a következő felvétel felülírta, ezért nincsenek itt.
