# Lamby – Projekt specifikáció

## Cél és hangulat

Kompakt, touch-first, flow-alapú 2D akció-platformer Godot 4-hez, Androidra.
Főhős: Lamby (Bárányka). Fő motívum: Életputtony (`LifeBag`), kezdetben 3/3
töltettel.

## Kód- és névkonvenciók

GDScript osztály- és node-nevek legyenek lore/UI szempontból semlegesek:
`HealBag`, `ShieldTimerController`, `PlayerHUD`. A megjelenített szöveg és
motívum később átnevezhető legyen a kód átírása nélkül.

## Irányítás és harc

- Bal oldali mozgató joystick: balra/jobbra futás, lehúzva a földön guggolás,
  átjárható platformon leugrás.
- Irányonkénti duplakopp Dash: `double_tap_window`, cooldown és levegőbeli
  buffer. Időzítések és távolságok: **TODO – nincs végleges balanszdöntés**.
- Jobb oldalon Ugrás, célzó Támadás-joystick (húzás céloz, elengedés támad),
  valamint egy váltógomb a fegyver (szablya) és a varázslat között.
- Fegyver- és varázslat-akciók közös animációs vázat használjanak.

## HUD és visszajelzés

- Android biztonsági margóval elhelyezett HUD-régiók: `TopLeft`, `TopRight`,
  `BottomLeft`, `BottomRight`.
- Bal felül HP-sáv és kisebb erőforrás-/kuprit-sáv.
- Jobb felül 3x töltetjelző és kattintható gyógyításgomb.
- A `ShieldTimerController` külön időzítő-visszajelzést ad (gyűrű/sáv/shader
  lehet). A példaként említett 60%-os sebzéscsökkentés **TODO / példa, nem
  végleges balanszérték**; a timer nem valósít meg sebzésszámítást.
- Belső debug jelölő legyen egyértelmű, de alapértelmezetten rejtett.
- Dekoratív/overlay elemek ne fogják el az érintést (`mouse_filter = 2`);
  interaktív gombok továbbra is fogadják azt.

## Nyitott balanszértékek

Gyógyítás mennyisége, HP- és erőforrás-tartományok, Dash ablak/cooldown/
sebesség/távolság, támadásértékek, pajzsidőtartam és pajzshatás: **TODO**.
Ne kerüljenek be végleges konstansok vagy állítások döntés nélkül.
