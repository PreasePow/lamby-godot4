# Lamby – állapot

Frissítve: 2026-12-29, a 0.73-as változatnál. Ez egy élő terv, nem kész játék: a mechanikák,
a számok, a nevek és a történet is változhat. A verziónkénti részletek: [`CHANGELOG.md`](CHANGELOG.md).

## Ami működik
A próbapálya (`scenes/player_test.tscn`) játszható:
- **Mozgás:** futás, ugrás, duplakoppos Dash, guggolás, guggolva járás, leugrás a platformról, ellökés a faltól.
- **Szablya:** a háta mögül húzza elő, mindenkit eltalál, akihez a csapás hozzáér. A penge kikerüli Lambyt.
- **Varázslat:** nyomva tartva tölt, közben futhat, ugorhat és célozhat.
- **Lamby:** 3D-s figura (28 ezer háromszög), mozgó fülek, sál és haj, várakozó animációk gondolatbuborékkal.
- **Ellenfelek:** három sínen mozgó próbacélpont.
- **Irányítás:** érintős joystickek és gombok, számítógépen billentyűzet és egér.
- **Beállítások:** hangerő, Full HD vagy 4K, FPS-limit, számítógépen kijelzőmód is. Nyitva a játék megáll.

Elkészült, de még nincs a játékban:
- az első boss, a durbincs zenéje és bevezetőjének zenéje ([`docs/BOSS_ZENE.md`](docs/BOSS_ZENE.md));
- a durbincs 3D modellje, mozgás nélkül ([`models/durbincs`](models/durbincs/README.md)).

## Hol futott már
- **Android-tableten** igen, a Godot szerkesztőből. A 0.59-ben javított fülhiba is ott derült ki.
  A 0.59 óta készült változások ott még nincsenek visszaigazolva.
- **Linuxon** a letölthető csomag (tar.gz és deb) elindul (szoftveres megjelenítővel próbálva, igazi videokártyán még nem).
- **Windowson** az exe még nem futott.

## Ismert hiányok
- Lambynak nincs életereje, ezért a HEAL gomb, a HP-sáv, a KUPRIT-sáv és a pajzsjelző még nem csinál semmit.
- A támadások csak a próbacélpontokra hatnak, és nincs köztük várakozás (csak a Dashnek van).
- Nincs hang a játékban, ezért a hangerő-csúszkának nincs hallható hatása.
- A projekt fő jelenete telefonon és tableten még a HUD, ezért ott a próbapályát külön kell elindítani. Számítógépen a próbapálya indul.
- A `scenes/main_game.tscn` a gyógyítás és a pajzs korai váza, a próbapálya nem használja.

## Következő lépések
1. **Döntések:** Lamby életereje, a gyógyítás mértéke, a pajzs indítása, ideje és hatása, a támadások ereje.
2. **Durbincs boss:** könnyebb modell (most 147 ezer háromszög), járás, harc, bevezető film, a zene bekötése.
3. **Hangok:** sebződés, ütés, ugrás, szörnyhangok (`assets/audio/`).
4. **Próba több készüléken:**
   - [ ] Kamerakivágás (notch): egyik gomb sem kerül alá.
   - [ ] Gesztussáv: a szélső gombok nem váltanak ki rendszergesztust.
   - [ ] Visszatérés háttérből és a beállításokból: a mozgás nem ragad be.
   - [ ] Kisebb telefonon is elférnek a gombok.
   - [ ] A windowsos exe elindul, és a kijelzőmódok váltása működik.

A távolabbi ötletek (küldetés, automata számszeríj, második boss): [`OTLETEK.md`](OTLETEK.md).
