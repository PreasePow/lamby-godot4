# A víz alatti zene

Lebegő, kíváncsi kör a tóhoz és a víz alatti barlanghoz. Egy különös gitár viszi a dallamot: a nyakán másfél száz apró bund sorakozik, ezért a rendes hangok közé is odatalál, és minden csúszása sok pici lépcsőből áll.

| | |
| --- | --- |
| Tempó, hossz | 80 BPM, 4/4, 32 ütem, pontosan 96 mp (4 233 600 minta, 44,1 kHz) |
| Hangnem | E-dúr, lágy jazzes akkordokkal; az emelt negyedik foktól lebeg |
| Hangerő | −20 LUFS, a valódi csúcs −7 dB körül |

## Felépítés
| Idő | Rész | Mi történik |
| --- | --- | --- |
| 0:00 | **A1** | a téma; alatta hárfa, nagybőgő, puha párna és pár buborék. 0:10: hosszú csúszás fel |
| 0:24 | **A2** | a téma előbbre csúszó nyolcadokkal; belép a ringatós kíséret: ukulele a súlytalan nyolcadokon, fadob a harmadik ütésen |
| 0:48 | **B** | egy ütem levegő, aztán lejjebb: kérdés, 0:52-nél hosszú merülés, 0:54–1:02 között a durbincs dúdolt dallama nagyjából fele olyan gyorsan, a harci zene kíséretének árnyékával. Innen lépésenként felfelé, 1:10-nél lassú csúszás a fény felé |
| 1:12 | **A3** | a téma két húron, tercekben; a végén elfogy a kíséret, és a felütés visszavezet az elejére |

A téma háromszor szól, mindig kicsit másképp. A dallam lépéseinek 86%-a szomszédos hangra visz, és egy hang átlagosan egy másodpercig tart.

## A gitár
- **Húr:** számított, felvétel nincs benne. A rezgés egy késleltetővonalban jár körbe, és a magas hangok hamarabb elfogynak belőle.
- **Bundok:** az ujj milliméterben mozog, a hang mindig a legközelebbi bundhoz ugrik. A bundok kb. 3,1 mm-re vannak: lent 12 jut egy félhangra, az oktávnál 6, feljebb 4. Egy lépcső 8–25 cent.
- **Csúszás:** minden bundon picit újrakoppan a húr, közben halkan surlódik az ujjbegy. Hullámzáskor a guruló ujj a bundok között is hajlít, ezért az simább.
- **Negyedhangok:** pár hosszú hang 40 centtel lejjebbről simul a helyére, vagy egyszer lassan körbehullámzik.
- Utána két hangszedő, kompresszor, enyhén telített erősítő, hangfal, kórus, tompuló visszhang és zengés.

## Amit a profiktól tanultunk
- Víz alatt minden lassabb: laza lüktetés, hosszan zengő hangszerek, kitartott dúr akkordok, folyékony csúszások. Jó sok zengés kell, de a túl sok péppé mossa az egészet ([cikk a víz alatti zenékről](https://www.gamedeveloper.com/audio/getting-making-game-music-that-fits-classic-genre-series-underwater-music)).
- Marimba, hosszabbra nyújtott dallam, tompított magasak és buborékok: ezektől hallatszik víznek ([cikk a vizes pályák hangzásáról](https://annatimofeeva.substack.com/p/what-makes-a-video-game-soundtrack)).
- Számított elektromos gitár: a pengetés helye, a húr csillapítása, a telítődés és a hangfal sávja adja a hangját ([tanulmány](https://ccrma.stanford.edu/~jos/pdf/LAC2008-jos.pdf)).
- Bund nélkül a csúszás folyamatos, közben elhalnak a magas felhangok, a koppanásoktól él ([tanulmány](https://pureadmin.qub.ac.uk/ws/files/219489904/DAFx2020_paper_68.pdf)). Bundokon a húr minden ütközésnél koppan egyet ([tanulmány](https://www.dafx14.fau.de/papers/dafx14_stefan_bilbao_numerical_simulation_of_s.pdf)). Ezért lépcsős és koppanó itt minden csúszás.
- Pattanásmentes ismétléshez a zengés végét az elejére kell keverni ([beszélgetés](https://gamedev.net/forums/topic/654979-looping-a-sound-with-reverb-causes-a-34pop34-at-loop/5144554/)). Itt minden számítás körbemegy, ezért a zene vége magától az elejébe folyik.

## Fájlok
| Fájl | Mire való |
| --- | --- |
| `viz_zene.ogg`, `viz_zene.wav` | a kész kör, ismétlésre |
| `viz_alap.ogg`, `viz_gitar.ogg` | ugyanez két sávon: kíséret és gitár. Egyszerre indítva a mélységgel halkítható a gitár |
| `viz_zene.mp3` | meghallgatásra: kétszer végig, a végén elhalkul |
| `gitar_proba.mp3` | csak a gitár: négy külön hang, csúszás fel, csúszás le, hullámzó hang, aztán a téma eleje |
| `spektrum.png` | a zene képe a részekkel |

Előállítás (kb. egy perc): `python3 make_viz.py MAPPA`. Kell hozzá numpy, scipy, soundfile, numba, matplotlib és ffmpeg.

**Felvett hangok:** nagybőgő, marimba, kétféle fadob, cintányér. Mind a [bolt zenéjének mintái](../shop_music/mintak/README.md) közül való, licencük CC0 1.0. Ha máshol vannak: `MINTAK=… python3 make_viz.py MAPPA`.
