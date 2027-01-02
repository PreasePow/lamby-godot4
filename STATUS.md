# Lamby – állapot

Frissítve: 2027-01-02, a 0.152-es változatnál. Ez egy élő terv, nem kész játék: a mechanikák,
a számok, a nevek és a történet is változhat. A verziónkénti részletek: [`CHANGELOG.md`](CHANGELOG.md).

## Ami működik
A világ (`scenes/world.tscn`) bejárható, ez indul el mindenhol:
- **Pályák:** a város, négy erdő, a tó a hatalmas heggyel, és a dombtetőn a sziklával elzárt árok, 3D-s tájjal, oldalnézetből. Átjárókkal kapcsolódnak.
- **Napszakok:** múlik az idő, este kigyulladnak az ablakok és a lámpák, a bolt 21 óráig világít.
- **Időjárás:** időnként esik, ilyenkor erősebb a szél, vizes a talaj, a tetőkről az ereszcsatornán folyik le a víz.
- **Kamera:** követi Lambyt, előrenéz, és a pályák szélén megáll.
- **Mozgás:** futás (minden lépés egy kicsit más), ugrás, duplakoppos Dash, guggolás, guggolva járás, leugrás a platformról, ellökés a faltól, szabad úszás minden irányba.
- **Szablya:** a háta mögül húzza elő, mindenkit eltalál, akihez a csapás hozzáér. A penge kikerüli Lambyt.
- **Varázslat:** nyomva tartva tölt, közben futhat, ugorhat és célozhat.
- **Lamby:** 3D-s figura (31 ezer háromszög a körvonalával együtt), mozgó fülek, sál és haj, várakozó animációk gondolatbuborékkal. Esőben és a tóban vizes lesz, aztán megszárad.
- **Ellenfelek:** három sínen mozgó próbacélpont a régi próbapályán (`scenes/player_test.tscn`), a világban még nincs egy sem.
- **Irányítás:** érintős joystickek és gombok, számítógépen billentyűzet és egér, mindenhol kontroller, átállítható gombokkal.
- **Búvármaszk:** a vízbe ugrás előtt magától fölveszi. Később a durbincs kopoltyújából készül majd; addig mindig nála van (`PlayerRig3D.TODO_has_mask`).
- **Hangok:** zene a víz alatt, csobbanás, víz alatti zúgás, karcsapás, kiugrás a vízből, eső, az ereszcsatornák csobogása, tíz különböző tyúkhang.
- **Táblák:** az erdei útjelzők közelről elolvashatók, a kamera rájuk közelít.
- **A bolt:** a városban be lehet menni. Bent ferde nézetben, minden irányba lehet futni, szól a zene, és meg lehet szólítani az eladónőt és a kovácsot. Venni még nem lehet, és a mondataik próbaszövegek.
- **Beállítások:** hangerő, Full HD vagy 4K, raytracing (tükröződő víz), FPS-limit, FPS-mérő, nyelv (magyar, angol), számítógépen kijelzőmód is. Nyitva a játék megáll.

Elkészült, de még nincs a játékban:
- egy egygombos kalapálós ritmusjáték a bolt zenéjére, böngészőben ([`docs/tervek/ullo_jatek`](docs/tervek/ullo_jatek/));
- az első boss, a durbincs zenéje és bevezetőjének zenéje ([`docs/BOSS_ZENE.md`](docs/BOSS_ZENE.md));
- a videókhoz egy zenekar, ami eljátssza a bolt zenéjét ([`tools/zenekar`](tools/zenekar/README.md));
- a durbincs 3D modellje, mozgás nélkül ([`models/durbincs`](models/durbincs/README.md)).

## Hol futott már
- **Android-tableten** igen, a Godot szerkesztőből. A 0.59-ben javított fülhiba is ott derült ki.
  A 0.59 óta készült változások ott még nincsenek visszaigazolva.
- **Dimensity 8400-Ultra (Mali-G720) telefonon** igen. A 0.125 OpenGL-es próbája árnyékkal a városban 87, az erdőben 39–61 FPS volt
  1440p-ben. A 0.126 gyorsítása ott még nincs lemérve.
- **Kontrollerrel** csak szimulált gombnyomásokkal próbáltuk, valódi eszközzel (Windows, Android) még nem.
- **Linuxon** a letölthető csomag (tar.gz és deb) elindul (szoftveres megjelenítővel próbálva, igazi videokártyán még nem).
- **Windowson** futott már igazi videokártyán: 2560×1440-ben 175 FPS-sel (egy gép, egy hely a városban).

## Ismert hiányok
- A falu alatti barlangban (`cave_room.gd`) a mélységi békák ütése meglöki Lambyt, és 50-et elvesz az 500 életéből. Az ütés ereje, a gyorsaságuk, a találataik száma és a visszatérésük `TODO_` helyőrző, a kút rácsa mögé egyelőre nem lehet jutni.
- A páncélos rákszörny (`crab_giant.gd`) és a kicsinyei (`crablet.gd`) minden száma `TODO_` helyőrző: a csíkok élete, a vágás, a mag és a gubó sebzése, a vízlökés ereje, a nyomkodás ereje, a pihenések hossza, a fiókák száma és rágása. Saját zenéje még nincs. A víztemplom kapuja nyílik, de a belseje még nincs megépítve.
- Az árok a dombtetőn zsákutca: a polgármester és a papírok folytatása nyitott.
- Ha Lamby élete elfogy, még nem történik semmi (`PlayerHealth.emptied`). A GYÓGYÍTÁS gomb működik: előbb az életet tölti, a maradék a pajzsba megy (`RoomWorld.mend`); hogy mennyit ad, az helyőrző (`TODO_HEAL`).
- A támadások csak a próbacélpontokra hatnak, és nincs köztük várakozás (csak a Dashnek van).
- Egyelőre csak a víznek, az esőnek és a tyúkoknak van hangja, a boltban pedig zene szól; a futás, az ütés és a varázslat még néma.
- A városban az utcán még nincsenek lakók, a menedékház nem nyitható, küldetések és tárgyak sincsenek. A bolt éjjel is nyitva van, erről még nincs döntés.
- A hegyre még nem lehet feljutni: ahhoz egy később megszerezhető eszköz kell. A tó aknájának az alja zsákutca.
- A víz alatt nincs levegő-korlát, ez még nincs eldöntve.
- A `scenes/main_game.tscn` a gyógyítás és a pajzs korai váza, a próbapálya nem használja.

## Következő lépések
1. **Döntések:** mi történjen, ha elfogy Lamby élete, a gyógyítás mértéke, a pajzs indítása, ideje és hatása, a támadások ereje.
2. **Durbincs boss:** könnyebb modell (most 147 ezer háromszög), járás, harc, bevezető film, a zene bekötése.
3. **A történet eleje:** Bozontos Mikha, a „Válj hőssé” küldetés, a bolt, a pénz, a tábor ([`OTLETEK.md`](OTLETEK.md)).
4. **Hangok:** sebződés, ütés, ugrás, szörnyhangok (`assets/audio/`).
5. **Próba több készüléken:**
   - [ ] A 3D-s pályák telefonon és tableten is folyamatosan futnak.
   - [ ] Kamerakivágás (notch): egyik gomb sem kerül alá.
   - [ ] Gesztussáv: a szélső gombok nem váltanak ki rendszergesztust.
   - [ ] Visszatérés háttérből és a beállításokból: a mozgás nem ragad be.
   - [ ] Kisebb telefonon is elférnek a gombok.
   - [ ] A windowsos exe elindul letöltés után, és a kijelzőmódok váltása működik.

A távolabbi ötletek (küldetések, emlékek, automata számszeríj, második boss): [`OTLETEK.md`](OTLETEK.md).
