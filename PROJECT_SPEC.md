# Lamby – Projekt specifikáció

## Cél és hangulat

Kompakt, touch-first, flow-alapú 2D akció-platformer Godot 4-hez, Androidra,
billentyűzettel és egérrel Windowsra és Linuxra is.
Főhős: Lamby (Bárányka). Fő motívum: Életputtony (`LifeBag`), kezdetben 3/3
töltettel.

## Kód- és névkonvenciók

GDScript osztály- és node-nevek legyenek lore/UI szempontból semlegesek:
`HealBag`, `ShieldTimerController`, `PlayerHUD`. A megjelenített szöveg és
motívum később átnevezhető legyen a kód átírása nélkül.

## Irányítás és harc

- Bal oldali mozgató joystick: balra/jobbra futás, lehúzva a földön guggolás,
  átjárható platformon leugrás, ferdén lehúzva guggolva járás.
- Falnak futva megtámaszkodik, elfordulva ellöki magát.
- Mély vízben úszás: Ugrás = karcsapás, oldalra = tempózás, lehúzva = merülés. A fenék
  közelében magától lábra áll.
- Irányonkénti duplakopp Dash: `double_tap_window`, cooldown és levegőbeli
  buffer. Időzítések és távolságok: **TODO – nincs végleges balanszdöntés**.
- Jobb oldalon Ugrás, célzó Támadás-joystick (húzás céloz, elengedés támad,
  koppintás arra támad, amerre Lamby néz; varázslatnál nyomva tartva tölt; célzóvonal csak a varázslathoz látszik),
  valamint egy váltógomb a fegyver (szablya) és a varázslat között.
- Támadás és varázslás közben is lehet mozogni és ugrani.
- Fegyver- és varázslat-akciók közös animációs vázat használjanak.

## Pályák és kamera

- 3D-s táj, 2D-s játékmenet oldalnézetből. Az ütközők síkban vannak, a látvány hozzájuk igazodik.
- A pályák mérete Lamby mozgásához van szabva: 64 magas, 96 képpontot ugrik fel és kb. 190-et előre.
  Az elérhető lépcsők legfeljebb 80–85 magasak; ami ennél magasabb, az szándékosan akadály.
- A játék síkja kontrasztos és körvonalas, a háttér távolodva egyre fakóbb és párásabb, hogy Lamby
  mindig jól látsszon.
- Napszakok: nappal, alkonyat, éjszaka, hajnal. Az ablakok csak este világítanak, a bolté késő este már nem.
- Időjárás: magától váltakozó eső. A szél esőben a legerősebb, este gyengébb, nappal a leggyengébb. Az idők **TODO** próbaértékek.
- Lamby esőben és vízben átázik, aztán megszárad. Ennek nincs hatása a játékmenetre.
- A táblák, ajtók és szereplők fölött lebegő gomb mondja meg, mit lehet ott tenni (olvasás, belépés, beszélgetés).
  Számítógépen egy E billentyű is látszik rajta.
- A boltba be lehet menni. Bent ferdén, fölülről látszik a szoba, a kamera közelről követi Lambyt, és ő a padlón
  minden irányba futhat, ugyanolyan gyorsan és ugyanazzal a mozdulattal, mint kint. Nem támad, a szablyát elteszi,
  a két füle csak kicsit emelkedik meg futás közben.
- A futólépések nem egyformák: mindegyik kicsit más hosszú, magas és ütemű, és érezni a súlyát.
- Akivel Lamby beszél, az ránéz. A kovács addig leteszi a kalapácsot.
- A bolt zenéje -16 LUFS hangos, beszélgetés alatt 6 dB-lel halkabb.
- Nyelv: magyar és angol, a beállításokban váltható. A világ feliratai is váltanak.
- Pályaváltás: Lamby magától kifut a képből, fekete kör szűkül be, majd a következő pálya széléről befut.

## HUD és visszajelzés

- Android biztonsági margóval elhelyezett HUD-régiók: `TopLeft`, `TopRight`,
  `BottomLeft`, `BottomRight` és `TopCenter` a beállítás gombbal. Számítógépen nincs beállítás gomb, ott az Esc nyitja.
- Bal felül az életcsík (500, szám nélkül, 50-enként halvány osztással), a folytatása a pajzs: egyetlen tükör, osztás
  nélkül, akkora, mint három osztás az életen. Üresen halványkék és törött, feltöltve összeáll, ütéstől megreped, és
  elfogyva egyszerre törik szét. Kuprit-sáv nincs.
- Jobb felül a kuprit flaska: kattintható, három telítettségi fokozattal, mellette rajzolt szám (0X–3X). Egy töltet harcban 80, különben 40 mp alatt jön vissza; tele flaskánál ugyanez a pajzsot tölti. A csík végén visszaszámláló mutatja a hátralévő másodpercet; harcba lépve duplázódik, kilépve feleződik. Az életcsík alatt a hátizsák ikonja: megnyitva a gyűjtött dolgokat mutatja, közben áll a játék. A gyógyítás fokozatos, először az életet tölti, a maradék a pajzsot.
- A `ShieldTimerController` külön időzítő-visszajelzést ad (gyűrű/sáv/shader
  lehet). A példaként említett 60%-os sebzéscsökkentés **TODO / példa, nem
  végleges balanszérték**; a timer nem valósít meg sebzésszámítást.
- Bekapcsolható FPS-mérő a `TopLeft` régióban, a sávok alatt; alapból rejtett.
- Belső debug jelölő legyen egyértelmű, de alapértelmezetten rejtett.
- Dekoratív/overlay elemek ne fogják el az érintést (`mouse_filter = 2`);
  interaktív gombok továbbra is fogadják azt.

## Nyitott balanszértékek

Gyógyítás mennyisége, HP- és erőforrás-tartományok, Dash ablak/cooldown/
sebesség/távolság, támadásértékek, pajzsidőtartam és pajzshatás: **TODO**.
Ne kerüljenek be végleges konstansok vagy állítások döntés nélkül.
