# A bolt zenéje

Gyors, dörmögős szving, 124 BPM. 2:40 hosszú: a végén elcsendesül, pár másodpercre elnémul, és elölről kezdődik. A zene kész, a játékban használható fájl az [`assets/audio/music/bolt.ogg`](../assets/audio/music/bolt.ogg). A 0.114 óta szól a boltban, -16 LUFS hangosan, beszélgetés közben még halkabban.

A bolt zenéjének masterelése, vagyis a végső hangereje és a csúcsvédelme a [Térfaragó](https://github.com/PreasePow/terfarago-letolto) programban készült (a 0.116 óta). A 0.117 óta a hangszerek térbeli helye is onnan jön: a beállítás a `tools/shop_music/A_bolt_zeneje.terfarago` projektfájl, bekapcsolt térhatással, WAV-ba mentve, 160,092 másodpercnél elvágva, hogy pontosan ismétlődjön. A 0.144 óta PreasePow remasterelt keverése szól, ugyanazzal a hosszal és ütemráccsal, ezért a kovács kalapácsa továbbra is pontosan üt.

[Meghallgatom](media/bolt_zene.mp3) · korábbi változatok: [15.](media/zene_verziok/bolt_v15_terben.mp3), [11.](media/zene_verziok/bolt_v11.mp3), [10.](media/zene_verziok/bolt_v10.mp3), [9.](media/zene_verziok/bolt_v09.mp3), [8.](media/zene_verziok/bolt_v08.mp3), [7.](media/zene_verziok/bolt_v07.mp3), [6.](media/zene_verziok/bolt_v06.mp3), [5.](media/zene_verziok/bolt_v05.mp3), [4.](media/zene_verziok/bolt_v04.mp3), [3.](media/zene_verziok/bolt_v03.mp3), [2.](media/zene_verziok/bolt_v02.mp3), [1.](media/zene_verziok/bolt_v01.mp3)

## A lépcső
Mindig valaki más mászik felfelé a saját dallamával. A tetején megkapaszkodik, aztán leesik, egy pillanatra csak a falióra ketyeg, és jön a következő. 1:06-kor megszólal a szaxofon dallama (ti – mi – szó), és onnantól ez vezet a zene végéig.

| Idő | Ki mászik | Hogyan esik le |
| --- | --- | --- |
| 0:01 | ketyeg az óra, szól az ajtócsengő, indul a marimba | |
| 0:05 | **tuba**, nagydobbal, üllővel és marimbával | végigpattog a lépcsőn |
| 0:20 | **kontrafagott**, lábujjhegyen, félhangonként | csuklik egyet, és már lent is van |
| 0:36 | **klarinét**, felszaladva | sikkant, és lecsúszik a korláton |
| 0:51 | **nagybőgő és pengetett hegedű**, kérdezz-felelek | lecsúszik a húron |
| 1:06 | **szaxofon**, titokzatos moll dallam a cintányérral | az egész zenekar egyszerre lecsap, és a szaxofon rögtön továbblendít |
| 1:22 | **ugyanaz a dallam pattogva:** a szaxofon oktávot ugrik és kacsint, a tuba a pincéből szól vissza | |
| 1:37 | **középrész** nyújtott trombitán, dúrban: a hangok átcsúsznak egymásba, de a ritmus pattogós marad; ugyanaz a hosszú–rövid–rövid mozdulat lépeget lefelé, aztán négy lépéssel felmegy, és várakozik | |
| 1:53 | **visszatér a dallam** a szaxofonon, kiénekelve, teljes szvinggel | |
| 2:08 | **mindenki**, egy hanggal feljebb: a szaxofon viszi, a trombita fölötte | |
| 2:19 | **visszatér az 1:18-as futam** a szaxofonon, eredeti hangnemben, a trombita fölötte hosszan kitart | ugyanaz a közös lecsapás, mint 1:21-nél |
| 2:23 | **a dallam eleje, külön hangszerekkel**, az 1:06-os kísérettel: klarinét | |
| 2:27 | szaxofon folytatja | |
| 2:31 | **kontrafagott** mondja ki utoljára a dallam első hangjait, és hazaér; az óra ketyeg még egy kicsit, aztán csend | |

## Mi működik benne, és miért
Kimértük, miben más az a rész, ami rögtön tetszett (1:06), és az, ahol egy korábbi változat elbicsaklott (6. változat, 1:37):

| | 1:06 (jó) | 6. változat 1:37 (elbicsaklott) | most 1:37 |
| --- | --- | --- | --- |
| hányszor vált gazdát a dallam nyolc ütem alatt | 0 | 28 | 0 |
| nagy ugrások aránya | 6% | 51% | 8% |
| egy hang átlagos hossza | 0,37 mp | 0,16 mp | 0,52 mp |
| az idő mekkora részében szól a dallam | 87% | 61% | 88% |
| hányféle ritmus van nyolc ütemben | 6 | 8 | 4 |

A szabály ebből: egyszerre egy hangszer vezet, kis lépésekkel, ismétlődő ritmussal, és minden új rész előtt felütés és dobátvezetés jelzi, mi jön.
A forma a jól ismert [AABA](https://viva.pressbooks.pub/openmusictheory/chapter/aaba-and-strophic-form/): a dallam kétszer, egy eltérő középrész, aztán a dallam újra.
Kutatások szerint a zene akkor a legélvezetesebb, ha a kiszámíthatóság és a meglepetés [egyensúlyban van](https://pmc.ncbi.nlm.nih.gov/articles/PMC6867811).

## Amit a profiktól tanultunk
- **Minden részhez új dallam:** a régi jazz a ragtime-tól örökölte, hogy egy számban több külön dallamrész követi egymást.
- **Tizenöt–húsz másodpercenként történjen valami új,** és a hirtelen csend erősebb lehet, mint egy újabb hangszer ([iZotope](https://www.izotope.com/en/learn/9-ways-to-make-sure-your-song-takes-us-on-a-journey)).
- **Nyújtott trombita:** a kürtösök főleg az egymáshoz közeli hangokat kötik csúszással ([International Horn Society](https://www.hornsociety.org/news-and-events/press-releases/2068-pedagogy-column-the-seamless-slur)). Nálunk is a közeli hangok csúsznak át egymásba, távolabbinál gyors a váltás, és a hangok szünet nélkül, egyenletes erővel érnek össze.
- **Befejezés:** a zárórész a fő dallamot hozza vissza, és közben fokozatosan fogynak a hangszerek ([Composing the Outro](https://kadobot.github.io/books/synthwave_cinematics__a_practical_guide_to_composing_trailer_music_across_retro-futuristic_genres/013.html)). Két korábbi változat a végére új dallamot kapott, és ettől más zenének hatott. Most 2:19 után a dallam az első szaxofonos részből való, és ugyanabban a hangnemben ér véget, amelyikben a zene újraindul.
- **Az egész íve:** kevés hanggal, halkan indul, és fokozatosan lesz hangosabb és sűrűbb a csúcsig ([Gary Burton, Berklee](https://online.berklee.edu/takenote/?p=13715)).
- **Időzítés:** a szólisták a leütéseken egy hajszállal a dob mögött játszanak, a szvingelt nyolcadon pontosan vele
  ([Nelias és mások, 2022](https://www.nature.com/articles/s42005-022-00995-z), [Friberg és Sundström, 2002](https://doi.org/10.1525/mp.2002.19.3.333)).

## Hangszerek
Tuba, kontrafagott, harsona, pengetett nagybőgő, marimba, nagydob, fadob, üllő, seprűs dob, zongora, pengetett hegedű, klarinét, trombita, tenorszaxofon. Mind felvett hangszerhang, a dallamok sajátok.
A bolt két saját hangja a **falióra** (ez a metronóm) és a **megnyújtott cintányér**, ami halkan együtt énekel az akkordokkal.
A tempó kicsit ingadozik, és mindenkinek helye van egy elképzelt teremben, ettől szól úgy, mintha emberek játszanák.

A seprűs dob a 10. változatban a halk részeken (0:20, 0:51) hangosabb volt a magas hangok között, mint a többi hangszer együtt. A 12. változatban mindenhol jóval a dallam alatt marad.

## A zenekar
Tizenhárom 3D-s zenész el is játssza, a valódi hangokból mozgatva: [kép](media/zenekar/zenekar_v01.jpg), [részlet 1:49-től](media/zenekar/zenekar_v01_reszlet.mp4), [hogyan készül](../tools/zenekar/README.md).

**Későbbre:** az ajtón kívülről tompán szűrődjön ki, éjjel csak néhány hangszer és az óra szóljon.

Előállítás: `python3 tools/shop_music/make_bolt.py MAPPA`, aztán a `MAPPA`-ban `python3 …/tools/shop_music/keveres.py` (numpy, scipy, soundfile).
Masterelés: `python3 tools/shop_music/master.py MAPPA/demo.wav assets/audio/music/bolt.ogg CÍM`, ahol a CÍM a böngészőben futó Térfaragó címe (playwright kell hozzá).
Ellenőrzés: `python3 tools/shop_music/ellenorzes.py MAPPA [KORÁBBI_MAPPA]` megméri, mi változott, súrlódnak-e a hangszerek, hol csúszik túl sokáig a trombita, és mennyire hasonlít egy-egy rész az 1:06-osra.
Videó erről: [így mérem a zenét](media/igy_merem_a_zenet.mp4).
Hangpróbák és kivágott részletek: [`zene_verziok`](media/zene_verziok/README.md).
A felvett hangok forrása és licence: [`tools/shop_music/mintak`](../tools/shop_music/mintak/README.md).
