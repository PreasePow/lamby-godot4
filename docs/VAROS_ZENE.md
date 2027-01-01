# A város zenéje

Nyugodt, kicsit misztikus, 120-as lüktetés (félütemben számolva 60), c-moll. 2:16 hosszú, pontosan ismétlődik. A játékban az [`assets/audio/music/varos.ogg`](../assets/audio/music/varos.ogg) szól, a 0.144 óta. [Meghallgatom](media/varos_zene.mp3). A dallam PreasePow felvett dúdolása. Hangszerek: zongora, elnyújtott zongora, marimba, klarinét, nagydob.

| Idő | Mi szól | A felvételen |
| --- | --- | --- |
| 0:00 | páros „bum bum” a zongorán, a marimba felel rá, a nagydob puhán az ütem elején | 0:01 |
| 0:14 | a klarinét belép, fölkúszik, hosszan kitart, aztán lelép | 0:15 |
| 0:34 | páros hangok, egy pillanatra kiderül (C-dúr), majd várakozás | 0:34 |
| 0:50 | a marimba magában, a dobbal | 0:49, ahol csak koppintás hallatszik |
| 1:06 | páros hangok fölfelé, aztán lépésenként lefelé | 1:02 |
| 1:24 | a futam és a háromszor visszatérő hullám | 1:19 |
| 1:36 | két kérdés, hosszú lefutás, két kérdés | 1:30 |
| 1:48 | fölfelé futó törések háromnegyedben | 1:40 |
| 2:01 | hármasok, a teteje egyre feljebb, és hazaérkezés | 1:52 |

## Hogyan lett a dúdolásból kotta
A felvételen 201 énekelt hang van; mind benne van a zenében, ugyanabban a sorrendben és ritmusban. Az éneklés két szakaszának más volt a hangneme (a koppintós szünet után nagyjából fél oktávval arrébb folytatódott), ezért a második rész c-mollba lett áttéve. A gyorsuló-lassuló tempó egyenletes lett, kicsit nyugodtabb az eredeti 127–138-nál.
A lépések iránya 107 nagyobb lépésből 106-nál egyezik. Az énekelt és a leírt hang között a középső eltérés harmad félhang; 20 helyen egy félhangnál több, ott a környező akkord döntött. A kotta: [`varos.py`](../tools/town_music/varos.py), [`varos.mid`](../tools/town_music/varos.mid).

## Mitől misztikus
- **Elnyújtott zongora:** ugyanaz az eljárás, mint a bolt nyújtott trombitájánál: a közeli hangok átcsúsznak egymásba, távolabbinál gyors a váltás, és csak az utolsó félhang simul rá. A zongora hangja magától elhal, ezért a csengő részét előbb a színképéből nyújtja meg a program. A leütések megmaradtak, a nyújtott réteg mögöttük és köztük szól, egy halk oktávval fölötte is.
- Két lassan csúszó szólam az akkordokból, néha nónával; hosszú, sötét visszhang; a részek elé visszafelé beúszó zongora.

## Mit csinálnak a profik
- A nyugodt falutémák jellemzően 62–95-ös tempójúak, 4/4-ben, éneklő fafúvóval és tört akkordokkal; az ismétléskor kicsit teltebbek, és van egy szomorúbb közép ([Laced Records](https://www.lacedrecords.co/blogs/blog/recipe-how-to-cook-up-a-peaceful-jrpg-village-theme)).
- Egy ismétlődő zene attól nem fáraszt, ha elég hosszú, és vannak benne dallam nélküli szakaszok ([Game Developer](https://gamedeveloper.com/audio/rethinking-the-audio-loop-in-games)). Ezért játszik egyszer a marimba magában.

Hangerő: -18 LUFS, csúcs -2 dB. Minták: [VSCO 2 CE](https://github.com/sgossner/VSCO-2-CE) (CC0). Újrakészítés: `python3 tools/town_music/varos.py`.
