# Az első boss zenéje: a durbincs

A boss még nincs a játékban; ez a zene és a terv hozzá.

## A boss (ötlet)
Durbincs: szúrós hal, a horgászok rémálma, nagy szőrös lábakkal, mezítláb.
A [3D modellje](../models/durbincs/README.md) elkészült, de még nem mozog.

## A bevezető rövidfilm (terv, még nincs megcsinálva)
Lamby belép a tó szobájába (a tó kb. a szegedi Vértó méretű, 2,4 ha; a harc a parton van).

| Idő | Mi történik |
| --- | --- |
| 0–3 mp | a tó bugyborékol |
| 3–6 mp | csend |
| 6–8 mp | bugyborékol |
| 8–10 mp | csend (a hossza még nem végleges) |
| 10–15 mp | a durbincs a két nagy lábán kisétál, cuppognak a lépései, megáll a parton |
| 15–19 mp | megnéz az egyik, majd a másik oldalról (a szeme oldalt van) |
| 19–21,6 mp | négy hatalmas trappolás, indul a harc és a boss zene |

A film zenéje a boss téma lassú (100 BPM), nyugodt változata; 15 mp-től visszaerősödik.
Ötlet: a film újrapróbálkozáskor átugorható legyen.

## Fájlok
| Fájl | Mire való |
| --- | --- |
| `assets/audio/bosses/durbincs/durbincs_loop.ogg` (67,2 s) | ismétlődik, amíg a boss él (importban `loop=true`) |
| `assets/audio/bosses/durbincs/durbincs_outro.ogg` (6,7 s) | befejezés, ha a boss legyőzve |
| [`docs/media/boss_durbincs.mp3`](media/boss_durbincs.mp3) | meghallgatásra: egy kör és a befejezés |
| `assets/audio/bosses/durbincs/durbincs_intro.ogg` | a rövidfilm zenéje és zajai |
| `tools/boss_music/midi/` | hangjegyek MIDI-ben: harc, bevezető, a kettő egyben (`export_midi.py`) |
| [`docs/media/boss_durbincs_intro.mp3`](media/boss_durbincs_intro.mp3) | meghallgatásra: film, majd a harc eleje |
| `tools/boss_music/` | a zene előállítása: `python3 make_boss.py`, majd `python3 intro.py` (numpy, scipy, soundfile, librosa) |

## Átmenet a játékban (még nincs megírva)
A loop 150 BPM, egy ütem 1,6 s. Legyőzéskor meg kell várni a következő ütem elejét,
a loopot kb. 0,12 s alatt elhalkítani, és elindítani a befejezést.

## Felépítés
- Lágy hawaii reggae alap, 150 BPM: ukulele, basszus, orgona, steelgitár.
- Erős, hangolt lábdob minden negyeden („dum-dum-dum-dum”): 300 Hz fölül csúszik 130-ra, alatta 50 Hz-es ütés.
  Az ütéseknél a többi hangszer egy pillanatra halkabb. A bevezető végén közeledik, onnan végig szól.
- A dallam dúdolt felvételek alapján készült; hegedű, majd síkító szinti.
- Mély rész (kb. 44,8 s-tól): gordonka és brácsa, bongó, kasztanyetta
  („tik-ti-tik – tí-tik-ti-tik – tik”, majd szünet).
- A mély részben tenorszaxofon szól a vonósok fölött: a szólója a zene elejének (a hegedű) témájából indul,
  és négy kör alatt egyre merészebb: felrántott hangok, morgás, oktávugrások, dupla tempójú futam (`labdob_szax.py`).
  Egyik íve sem lóghat át a 42. ütemen, mert ott vált a kör a befejezésre; a szkript ezt ellenőrzi.
- Ugyanitt halk, tompított trombita a háttér: saját, lassú dallama van, megnyúlva csúszó hangokkal. Csak akkor vált hangot,
  amikor a szaxofon kitart vagy levegőt vesz, és igyekszik távol maradni tőle: fölötte szól, a legmagasabb hangoknál alatta.
  Végig szól; a szaxofon legmagasabb hangjainál (`CSUCS`) nekifutva felerősödik (`trombita.py`).
- Víz alatti bugyborékolás.

## Térhatás (fülhallgatóhoz)
| Hang | Honnan |
| --- | --- |
| a zene nagy része | elöl és kétoldalt |
| szinti, mély vonós szólam | elöl és hátul |
| lábdob | elöl, középen |
| szaxofon | elöl, kicsit jobbra |
| trombita | balról, távolabbról |
| kasztanyetta, bongó | balhátul és jobbhátul, ütemenként cserélve |
| bugyborékok | balról vagy jobbról |

Az „elöl/hátul” hatás sztereóban csak közelítés, hangszórón gyengén érződik.
Minden hangszer saját szintézis, hangminta nincs benne.
