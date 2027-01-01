# A város zenéje

Nyugodt, kicsit misztikus, 120-as lüktetés (félütemben számolva 60), c-moll. 2:16 hosszú, pontosan ismétlődik. A játékban az [`assets/audio/music/varos.ogg`](../assets/audio/music/varos.ogg) szól. [Meghallgatom](media/varos_zene.mp3), [furulya nélkül](media/zene_verziok/varos_furulya_nelkul.mp3). A dallam PreasePow felvett dúdolása.
Hangszerek: klarinét, zongora, elnyújtott zongora, marimba, vonósok (szólóhegedű, hegedűk, brácsák, csellók), basszusgitár, sopraninofurulya, nagydob.

| Idő | Mi szól | A felvételen |
| --- | --- | --- |
| 0:00 | egyedül az elnyújtott és a leütött zongora, messziről | 0:01 |
| 0:07 | halkan felel a marimba | |
| 0:14 | belép a klarinét, fölkúszik és hosszan kitart | 0:15 |
| 0:22 | beúsznak a mély vonósok | |
| 0:35 | páros hangok, egy pillanatra kiderül (C-dúr); felel a szólóhegedű | 0:34 |
| 0:42 | becsúszik a basszusgitár, 0:50-től ő viszi a lüktetést; a dob csak 0:46-kor jön | |
| 0:50 | megérkezés: marimba, basszus és dob, fölötte a furulya, majd a szólóhegedű | 0:49, ahol csak koppintás hallatszik |
| 1:06 | páros hangok fölfelé, aztán lépésenként lefelé | 1:02 |
| 1:24 | a futam és a háromszor visszatérő hullám | 1:19 |
| 1:36 | két kérdés, hosszú lefutás, két kérdés | 1:30 |
| 1:48 | fölfelé futó törések háromnegyedben, alattuk lépkedő basszus (Asz–G–F–Esz–D), fölöttük egyre magasabbra kúszó hegedű | 1:40 |
| 1:57 | a tető: Asz–B–Esz-dúr fordulat | 1:47 |
| 2:01 | hármasok, lassan ereszkedve | 1:52 |
| 2:10 | hazaérkezés, a rétegek elfogynak, és csendben összeér az elejével | 2:00 |

## Hogyan lett a dúdolásból kotta
A felvételen 201 énekelt hang van; mind benne van a zenében, ugyanabban a sorrendben és ritmusban. Az éneklés két szakaszának más volt a hangneme (a koppintós szünet után nagyjából fél oktávval arrébb folytatódott), ezért a második rész c-mollba lett áttéve. A gyorsuló-lassuló tempó egyenletes lett, kicsit nyugodtabb az eredeti 127–138-nál.
A lépések iránya 107 nagyobb lépésből 106-nál egyezik. Az énekelt és a leírt hang között a középső eltérés harmad félhang; 20 helyen egy félhangnál több, ott a környező akkord döntött. A kotta: [`varos.py`](../tools/town_music/varos.py), [`varos.mid`](../tools/town_music/varos.mid).

## Mitől él
- **Vonósok a bolt nyújtott trombitájának szabályaival:** a közeli hangra átcsúsznak, távolabbinál gyorsan váltanak, és csak az utolsó félhangot simítják rá; öt félhangnál nagyobb ugrásnál új vonót kezdenek. Igazi vonósfelvételek, az átmeneteknél egymáshoz igazított rezgéssel.
- **Szólóhegedű:** a klarinét szüneteiben felel, a hullám harmadik körében és a hosszú lefutásnál oktávval fölötte énekel. A hosszú hangjai kinyílnak és visszaengednek, később indul a vibratója, és apró váltóhangok díszítik. A felvett dallam hangjai változatlanok.
- **Vonóskar:** három szólam, mindig a legközelebbi akkordhangra lép, a nagyobb lépéseket átmenőhang köti össze.
- **Lélegző tempó:** legfeljebb két tized másodpercet siet vagy késik, a hurok hossza így is pontosan 136 mp.
- **Basszusgitár, lazán:** átlagban 2-3 századmásodperccel a leütés mögött jár, de sosem ugyanannyival; félig lefogott kísértethangok, rácsúszások a szomszéd hangról, változó hosszú hangok, négyféle figura váltakozik. Az ilyen szándékos pontatlanságtól él egy basszusmenet ([Premier Guitar](https://www.premierguitar.com/articles/25314-on-bass-humanity-schmutz-and-intentional-imperfection)).
- **Sopraninofurulya:** a dallam szüneteiben felel, apró váltóhangokkal; a harmadik hullámot és a tetőt két oktávval a dallam fölött kíséri.

## Mitől misztikus
- **Elnyújtott zongora:** ugyanaz az eljárás, mint a bolt nyújtott trombitájánál: a közeli hangok átcsúsznak egymásba, távolabbinál gyors a váltás, és csak az utolsó félhang simul rá. A zongora hangja magától elhal, ezért a csengő részét előbb a színképéből nyújtja meg a program. A leütések megmaradtak, a nyújtott réteg mögöttük és köztük szól, egy halk oktávval fölötte is.
- Két lassan csúszó szólam az akkordokból, néha nónával; hosszú, sötét visszhang; a részek elé visszafelé beúszó zongora.

## Mit csinálnak a profik
- A nyugodt falutémák jellemzően 62–95-ös tempójúak, 4/4-ben, éneklő fafúvóval és tört akkordokkal; az ismétléskor kicsit teltebbek, és van egy szomorúbb közép ([Laced Records](https://www.lacedrecords.co/blogs/blog/recipe-how-to-cook-up-a-peaceful-jrpg-village-theme)).
- Egy ismétlődő zene attól nem fáraszt, ha elég hosszú, és vannak benne dallam nélküli szakaszok ([Game Developer](https://gamedeveloper.com/audio/rethinking-the-audio-loop-in-games)). Ezért játszik egyszer a marimba magában.

Hangerő: -18 LUFS, csúcs -2 dB.

## Hangminták (mind CC0)
- [VSCO 2 CE](https://github.com/sgossner/VSCO-2-CE): zongora (pianínó), marimba, klarinét, vonósok, nagydob.
- [Black And Blue Basses](https://github.com/sfzinstruments/karoryfer.black-and-blue-basses) (Karoryfer Samples): valódi, öthúros, ujjal pengetett elektromos basszusgitár, külön felvett kísértethangokkal.
- [VCSL](https://github.com/sgossner/VCSL): barokk szopránfurulya. Valódi sopranino nincs a szabad készletekben, ezért ez szól egy kvarttal följebb hangolva, mert a sopranino ennyivel kisebb a szopránnál.

Újrakészítés: `python3 tools/town_music/varos.py`, furulya nélkül: `python3 varos.py nelkule`. A vonósok, a basszus és a furulya mintái a `mintak.py`-val készíthetők el (21 MB, ezért nincsenek a repóban), a többi a bolt zenéjének mintái közt.
