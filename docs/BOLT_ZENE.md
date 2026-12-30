# A bolt zenéje

Szving kis zenekarra, F-dúr, 104 BPM. A hurok 64 ütem (2:28), a próbához előjáték és befejezés is tartozik (2:46). A játékban még nem szól, mert a bolt sincs kész.
[Meghallgatom](media/zene_verziok/bolt_v02.mp3) · [csak a nagybőgő szólója](media/zene_verziok/bolt_v02_nagybogo.mp3) · [az első változat](media/zene_verziok/bolt_v01.mp3)

| Idő a próbában | Mi történik |
| --- | --- |
| 0:00 | ketyeg a falióra, szól az ajtócsengő (a dallam első két hangja), aztán a pengetett nagybőgő kezdi a zenét |
| 0:09 | a téma tompított trombitán |
| 0:25 | a zenekar egyszerre elhallgat: csak az óra ketyeg, és nyílik a cintányér |
| 0:28 | a téma másodszor, alatta halk szaxofon |
| 0:46 | a szaxofon középrésze |
| 1:05 | a téma két fúvóval, két szólamban |
| 1:23 | zongoraszóló |
| 1:42 | a nagybőgő szólója |
| 2:00 | a trombita és a szaxofon felelget egymásnak |
| 2:18 | a csúcs: rövid riff, a trombita itt leveszi a tompítót |
| 2:35 | megint csak az óra; a hurok innen ugrik a téma elejére |

## Amit a profiktól tanultunk
- **Időzítés.** A szólisták a leütéseken egy hajszállal a dob mögött játszanak, a szvingelt nyolcadon viszont pontosan vele. Itt 42 ezredmásodperc a késés.
  Források: [Nelias és mások, 2022](https://www.nature.com/articles/s42005-022-00995-z), [Friberg és Sundström, 2002](https://doi.org/10.1525/mp.2002.19.3.333).
- **Zongora.** A kíséret többnyire a 2 és a 4 „és”-én szól, rövid, halk akkordokkal, ahogy [Red Garland](https://blog.uvm.edu/tgcleary/?p=2226) játszotta.
- **Nagybőgő.** Előbb ketten lépked, aztán négyen sétál, félhangos lépéssel érkezik a következő akkordra, közben néha csak koppan a húr.
- **Seprűzés.** A bal kéz söpör, a jobb kopogja a szving ritmusát, a lábcin 2-re és 4-re zár, a lábdob inkább érezhető, mint hallható.
- **Fúvósok.** Az egyik viszi a dallamot, a másik lassú ellenszólamot fúj alatta. Két szólamban csak a fontos helyeken játszanak.
- **Hurok.** A csend és az óra a zene közepén is előjön, ezért nem tűnik fel, hol kezdődik elölről.

## A bolt saját hangjai
- **Falióra a metronóm helyett:** végig ketyeg, a 2-es és a 4-es ütésen hangosabban. A jazz-zenészek is gyakran erre a két ütésre állítják a metronómot gyakorláskor.
- **Cintányér:** puha verővel felhullámoztatott cintányér, a felvételnél jóval hosszabbra nyújtva. Felfelé csúszva nyílik ki egy új rész első ütésére, és halkan együtt énekel az akkordokkal.
- **Nagybőgő:** valódi, felvett pengetések. A húr pattanása és a felhangjai ki vannak emelve, hogy telefonon és tableten is hallatsszon.

**Későbbre:** az ajtón kívülről tompán szűrődjön ki, éjjel csak zongora, nagybőgő és az óra szóljon.

Előállítás: `python3 tools/shop_music/make_bolt.py MAPPA`, aztán a `MAPPA`-ban `python3 …/tools/shop_music/keveres.py` (numpy, scipy, soundfile).
A felvett hangok forrása és licence: [`tools/shop_music/mintak`](../tools/shop_music/mintak/README.md).
