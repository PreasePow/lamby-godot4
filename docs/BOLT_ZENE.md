# A bolt zenéje

Szving kis zenekarra, F-dúr, nagyjából 104 BPM. A próba úgy szól, mint egy kis koncert (4:00). A játékba ebből a lépcsős belépő (1:01) és az utána ismétlődő hurok (2:27) kerülhet. Egyelőre nincs bekötve, mert a bolt sincs kész.
[Meghallgatom](media/zene_verziok/bolt_v03.mp3) · [csak a lépcső](media/zene_verziok/bolt_v03_lepcso.mp3) · korábbi változatok: [2.](media/zene_verziok/bolt_v02.mp3), [1.](media/zene_verziok/bolt_v01.mp3)

| Idő | Mi történik |
| --- | --- |
| 0:01 | ketyeg a falióra, szól az ajtócsengő (a dallam első két hangja) |
| 0:06 | **1. lépcső:** tuba |
| 0:16 | **2. lépcső:** kontrafagott, a tuba szüneteibe felelget |
| 0:25 | **3. lépcső:** pengetett nagybőgő, halk seprűzéssel |
| 0:34 | **4. lépcső:** zongora és a teljes dob |
| 0:43 | **5. lépcső:** szaxofon |
| 0:52 | **6. lépcső:** trombita, a végén közös lecsapás és egy pillanat csend |
| 1:02 | a téma trombitán, a kontrafagott morogva válaszol |
| 1:18 | csend: az óra ketyeg, a cintányér nyílik, a tuba és a kontrafagott mélyen búg |
| 1:38 | a szaxofon középrésze |
| 1:57 | a téma két fúvóval |
| 2:15 | zongoraszóló |
| 2:33 | a nagybőgő szólója |
| 2:52 | **kis lépcső:** ugyanaz az ötlet száll tubáról kontrafagottra, szaxofonra, trombitára |
| 3:10 | a csúcs: rövid riff, a két mély fúvós felel rá |
| 3:29 | a téma még egyszer a teljes lépcső fölött, aztán fentről lefelé mindenki leszáll, utoljára a tuba |
| 3:48 | záró akkord, a kontrafagott utolsó szava és taps |

## A lépcső
Négy ütemenként új ember lép be, mindenki a saját rövid figurájával, a többiek szüneteiben. Aki belép, egy kicsit előrébb játszik, aztán hátrébb húzódik a következő kedvéért.
Alulról épül: előbb a legmélyebb hangszerek, a végén a trombita. Példák: Count Basie [One O'Clock Jump](https://www.wamc.org/2000-08-21/one-oclock-jump) című száma egymásra rakott riffekből építkezik, Ravel [Bolérójában](https://www.clevelandorchestra.com/works/bolro) egy végig változatlan dobritmus fölé lépnek be sorban a hangszerek. Itt a falióra a változatlan ritmus.

## Mitől koncert
- **Tempó:** nem gépi, lassan ingadozik, a csúcs felé kicsit siet, a végén lelassul. Az ingadozás alakja jazzfelvételek [mért tempóján](https://doi.org/10.1371/journal.pone.0186361) alapul, a mértéke becslés.
- **Terem:** mindenkinek helye van egy elképzelt, 13 × 9 méteres teremben, és két mikrofon hallgatja őket. A falakról visszaverődő hang ebből számolódik.
- **Emberek:** lélegzetvétel a fúvósoknál, halk alapzaj, és taps a két szóló után meg a végén. A taps igazi tapsokból van összerakva, a hurokban nincs benne.

## Amit a profiktól tanultunk
- **Időzítés.** A szólisták a leütéseken egy hajszállal a dob mögött játszanak, a szvingelt nyolcadon viszont pontosan vele. Itt 42 ezredmásodperc a késés.
  Források: [Nelias és mások, 2022](https://www.nature.com/articles/s42005-022-00995-z), [Friberg és Sundström, 2002](https://doi.org/10.1525/mp.2002.19.3.333).
- **Zongora.** A kíséret többnyire a 2 és a 4 „és”-én szól, rövid, halk akkordokkal, ahogy [Red Garland](https://blog.uvm.edu/tgcleary/?p=2226) játszotta.
- **Nagybőgő.** Előbb ketten lépked, aztán négyen sétál, félhangos lépéssel érkezik a következő akkordra, közben néha csak koppan a húr.
- **Seprűzés.** A bal kéz söpör, a jobb kopogja a szving ritmusát, a lábcin 2-re és 4-re zár, a lábdob inkább érezhető, mint hallható.
- **Hurok.** A csend és az óra a zene közepén is előjön, ezért nem tűnik fel, hol kezdődik elölről.

## A bolt saját hangjai
- **Falióra a metronóm helyett:** végig ketyeg, a 2-es és a 4-es ütésen hangosabban.
- **Cintányér:** puha verővel felhullámoztatott cintányér, a felvételnél jóval hosszabbra nyújtva. Felfelé csúszva nyílik ki egy új rész első ütésére, és halkan együtt énekel az akkordokkal.
- **Tuba, kontrafagott, nagybőgő:** valódi felvételek. A felhangjaik ki vannak emelve, hogy telefonon és tableten is hallatsszanak. A kontrafagott egy fagott felvétele, egy oktávval mélyebbre hangolva.

**Későbbre:** az ajtón kívülről tompán szűrődjön ki, éjjel csak zongora, nagybőgő és az óra szóljon.

Előállítás: `python3 tools/shop_music/make_bolt.py MAPPA`, aztán a `MAPPA`-ban `python3 …/tools/shop_music/keveres.py` (numpy, scipy, soundfile).
A felvett hangok forrása és licence: [`tools/shop_music/mintak`](../tools/shop_music/mintak/README.md).
