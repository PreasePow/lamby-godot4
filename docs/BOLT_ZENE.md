# A bolt zenéje

Lusta, meleg szving, F-dúr, 100 BPM, 32 ütem (76,8 mp-es hurok). Első próba, a játékban még nem szól, mert a bolt sincs kész.
[Meghallgatom](media/zene_verziok/bolt_v01.mp3) · [csak a cintányér](media/zene_verziok/bolt_v01_csak_cintanyer.mp3)

| Idő a próbában | Mi történik |
| --- | --- |
| 0:00 | a megnyújtott cintányér felhullámzik, mintha kinyílna az ajtó |
| 0:05 | a téma tompított trombitán, a nagybőgő ketten lépked |
| 0:24 | ugyanaz kicsit másképp mesélve, a nagybőgő már sétál |
| 0:43 | a szaxofon középrésze, itt énekel leghosszabban a cintányér |
| 1:02 | visszatér a téma, a szaxofon a szünetekben felel; a csúcs 1:14-nél van |
| 1:22 | záró akkord, csak a próbában: a hurok itt az elejére ugrik |

- **A bolt saját hangja a cintányér:** egy puha verővel felhullámoztatott cintányér, a felvételnél jóval hosszabbra nyújtva.
  Felfelé csúszva nyílik ki, a csúcsa mindig egy új rész első ütésére esik, és halkan egy lassan csúszó kétszólamú vonalat énekel az akkordokkal.
- **A téma** egy gyerekmondókákból ismerős lépésre épül (szó–mi–lá–szó–mi), hogy elsőre dúdolható legyen.
- **Későbbre:** az ajtón kívülről tompán szűrődjön ki, éjjel csak zongora és nagybőgő szóljon, az ajtócsengő és a pénz hangja illeszkedjen a hangnemhez.

Előállítás: `python3 tools/shop_music/make_bolt.py MAPPA`, aztán a `MAPPA`-ban `python3 …/tools/shop_music/keveres.py` (numpy, scipy, soundfile).
A felvett hangok forrása és licence: [`tools/shop_music/mintak`](../tools/shop_music/mintak/README.md).
