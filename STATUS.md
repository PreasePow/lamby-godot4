# Lamby (`lamby-godot4`) — Állapot-, koncepció- és tervezés-összefoglaló

> Fontos: Ez NEM egy kész vagy végleges játék leírása, hanem egy élő, bővíthető koncepciós váz a 2026-12-24-es indulási állapothoz. A mechanikák, számok, elnevezések és a történeti keret bármikor változhatnak.

## Koncepció és működés (jelenlegi váz)
- Műfaj és cél: Kompakt, touch-first 2D flow-alapú akció-platformer Androidra, Godot 4-ben.
- Irányítás: Bal oldalon bal/jobb nyilak duplakoppos Dash-sel (`double_tap_window`, cooldown, levegőbeli buffer); jobb oldalon Ugrás, Támadás és 2 váltóslot (fegyver/varázslat) közös animációs vázon.
- HUD: Biztonsági margós, 4 zónás horgonyzás (`TopLeft`, `TopRight`, `BottomLeft`, `BottomRight`), overlay elemeken `mouse_filter = 2`. Bal fent HP-sáv + kisebb erőforrás-/kuprit-sáv; jobb fent `3/3` töltetjelző + kattintható heal-gomb, elkülönített `ShieldTimerController` visszajelzéssel (pl. 60%-os sebzéscsökkentés gyűrű/sáv/shader) és rejtett/tiszta debug jelöléssel. `PlayerHUD` csak jelbekötés, játéklogika nélkül.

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

## Repó-állapot (2026-12-24)
- URL: https://github.com/PreasePow/lamby-godot4 (`main`)
- Alap commit: `c6998043a2dfb7add426cd4b35f0bcf07527ef4f`
- Frissített spec/agent commit: `d3d8115ae875259e946114873a7f89d26293d3a4`
