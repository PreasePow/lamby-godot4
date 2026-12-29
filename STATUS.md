# Lamby (`lamby-godot4`) — Állapot-, koncepció- és tervezés-összefoglaló

> Fontos: Ez NEM egy kész vagy végleges játék leírása, hanem egy élő, bővíthető koncepciós váz a 2026-12-24-es indulási állapothoz. A mechanikák, számok, elnevezések és a történeti keret bármikor változhatnak.

## Legfrissebb (2026-12-29)
Elkészült egy játszható próbapálya (`scenes/player_test.tscn`): mozgás, 3D-s Lamby,
szablya, mágia, mozgó próbacélpontok és célzó joystick. A HUD elrendezése
megváltozott, a két váltóslot helyett egy fegyverváltó gomb van. Az alábbi, korábbi
HUD-leírás ahol eltér, elavult. Részletek: `docs/DOKUMENTACIO.md`, `CHANGELOG.md`.

Azóta: Full HD / 4K felbontás a figurához, élesebb körvonalak, és elkészült az
első boss (durbincs) zenéje, még bekötés nélkül (`docs/BOSS_ZENE.md`), valamint az
első 3D modellje (`models/durbincs/`). A mozgás bal oldali joystickkel megy,
lehúzva Lamby guggol, platformon leugrik.

A 0.37–0.45 óta: guggolva járás, nyomva tartott varázslat, várakozó animációk,
platformhoz simuló haj, ellökés a faltól, és a háta mögül előhúzott szablya. A 0.47–0.52 óta a szablya nem megy át
Lambyn, a falnál két kézzel támaszkodik, és 60 fps fölött is sima a mozgás.
A 0.54–0.56 óta vágás után nem remeg a keze, és futás közben nem csúszik a testébe a lába.
A 0.57-tel elkészült az első windowsos exe, billentyűzettel és egérrel.
A 0.59–0.61 óta tableten is a helyén van a füle, a modellje 28 ezer háromszög, és varázslás közben is mozoghat.

## Koncepció és működés (jelenlegi váz)
- Műfaj és cél: Kompakt, touch-first 2D flow-alapú akció-platformer Androidra, Godot 4-ben.
- Irányítás: Bal oldalon mozgató joystick (lehúzva guggolás, platformon leugrás) duplakoppos Dash-sel (`double_tap_window`, cooldown, levegőbeli buffer); jobb oldalon Ugrás, célzó Támadás-joystick és egy váltógomb (szablya/mágia) közös animációs vázon.
- HUD: Biztonsági margós, 5 zónás horgonyzás (`TopLeft`, `TopRight`, `BottomLeft`, `BottomRight`, `TopCenter` a beállítás gombbal), overlay elemeken `mouse_filter = 2`. Bal fent HP-sáv + kisebb erőforrás-/kuprit-sáv; jobb fent `3/3` töltetjelző + kattintható heal-gomb, elkülönített `ShieldTimerController` visszajelzéssel (pl. 60%-os sebzéscsökkentés gyűrű/sáv/shader) és rejtett/tiszta debug jelöléssel. `PlayerHUD` csak jelbekötés, játéklogika nélkül.

## Történet, lore és elnevezés
- Főhős: Lamby (Bárányka; korábbi munkanév: Kuprit).
- Motívum: Életputtony (LifeBag), `3/3` töltet.
- Semleges kódnevek: `HealBag`, `ShieldTimerController`, `PlayerHUD`.
- Nyitott / változható pontok (TODO): pajzs pontos időtartama, heal/visszatöltés számai, aktív pajzs alatti heal-szabály, 50% HP-s második esély triggerje, 2. fegyverslot költsége, későbbi lore-részletek.

## A tervezés eddigi menete
1. Koncepció és `PROJECT_SPEC` váz (Android touch-first, 4 zónás HUD, semleges nevek).
2. Névváltás Kuprit -> Lamby / Életputtony a kódszintű semlegesség megőrzésével.
3. Copilot cloud session előkészítés (`/root/lamby-godot4`), `403` jogosultsági akadály után kézi repó-létrehozás és első push (`c6998043a2dfb7add426cd4b35f0bcf07527ef4f`).
4. `AGENTS.md` és `PROJECT_SPEC.md` fejlécfrissítés (`d3d8115ae875259e946114873a7f89d26293d3a4`, `main...origin/main`).
5. Godot 4.8 projektfájl, `.uid` fájlok és fő jelenet (`res://ui/player_hud.tscn`), majd a HUD- és inputkörök (lásd lent).

## Elkészült HUD- és inputmunka
- `01aad67e771221adce361d07f1bcc42082785ae1` — Corner-Anchored Safe Margin + Thumb-Arc HUD:
  - `canvas_items` + `expand` stretch; a 4 zóna és az overlay elemek `mouse_filter = 2` értéke megmaradt.
  - A zónák a kijelző biztonsági területéhez igazodnak; asztali gépen az eltolás 0.
  - Mobilon a legkisebb gomb legalább 48 dp, tableten a méret felülről korlátozott. Ezek érintés-ergonómiai értékek, nem játékbalansz.
- `19d8b71a11dc5acfc0a0d97e088dcf258da54279` — szünet és fókuszvesztés elengedi a lenyomott HUD-gombokat, akció kiváltása nélkül (`scripts/player_hud.gd`).
- `3f1269a174488316c52aeddaf9e8d80ba74a914b` — a JUMP és az ATTACK lenyomáskor aktiválódik (`action_mode = 0`, `ui/player_hud.tscn`); a HEAL és a két slot továbbra is felengedéskor.
- `9f541191d9a9846a484fd8873b6a52d522f71bb3` — a pajzssáv maximuma együtt nő a meghosszabbított idővel, ezért a sáv rögtön csökken tovább (`scripts/player_hud.gd`; csak visszajelzés, sebzésszámítás nélkül).
- Többujjas érintés: a Godot 4.8 `Button` ujjanként kezeli, saját érintéskód nem kell hozzá.

Ellenőrizve headless Godot 4.8-ban, szimulált érintésekkel, 2400×1080, 1920×1080 és 2048×1536 méreten. **Valódi Android-eszközön még nem futott.**

## Ismert hiányok
- A `scenes/main_game.tscn` beköti a `HealBag` és a `ShieldTimerController` node-ot a `PlayerHUD`-hoz, de a fő jelenet (`run/main_scene`) még maga a HUD.
- A pajzsot még semmi sem indítja el, a HEAL pedig csak töltetet fogyaszt, mert a játékosnak nincs HP-ja.
- A `scripts/main_game.gd` `TODO_` konstansai helyőrzők, nem balanszdöntések.

## Következő lépések (külön, szűk commitokban)
1. **Valódi Android-eszközös próba.** Ha hibát talál, a javítás külön commit.
   - [ ] Kamerakivágás (notch): egyik zóna sem kerül alá, és a gombok mérete kényelmes.
   - [ ] Gesztussáv: a szélső gombok nem váltanak ki rendszergesztust (a biztonsági terület ezt nem feltétlenül fedi le).
   - [ ] Visszatérés háttérből: a mozgás nem ragad be, az elrendezés helyes marad.
   - [ ] Visszatérés szünetből: ugyanez; ehhez előbb szünet funkció vagy ideiglenes tesztkapcsoló kell.
   - [ ] Többujjas érintés: mozgás közben JUMP, ATTACK és slotváltás.
2. **A játékjelenet folytatása.** Döntés kell a pajzs indításáról, a játékos HP-járól és a helyőrző értékekről; utána a `scenes/main_game.tscn` lehet a fő jelenet.

## Repó-állapot (2026-12-26)
- URL: https://github.com/PreasePow/lamby-godot4 (`main`)
- Alap commit: `c6998043a2dfb7add426cd4b35f0bcf07527ef4f`
- Frissített spec/agent commit: `d3d8115ae875259e946114873a7f89d26293d3a4`
- Legutóbbi kódcommit: `9f541191d9a9846a484fd8873b6a52d522f71bb3` (`main...origin/main`, `--force` nélkül; a `.godot/` nincs verziókezelve)
