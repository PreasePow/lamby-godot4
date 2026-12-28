# Az első boss zenéje: a durbincs

A boss még nincs a játékban; ez a zene és a terv hozzá.

## A boss (ötlet)
Durbincs: szúrós hal, a horgászok rémálma, nagy szőrös lábakkal, papucsban.
A modellje még nem készült el.

## Fájlok
| Fájl | Mire való |
| --- | --- |
| `assets/audio/bosses/durbincs/durbincs_loop.ogg` (67,2 s) | ismétlődik, amíg a boss él (importban `loop=true`) |
| `assets/audio/bosses/durbincs/durbincs_outro.ogg` (6,7 s) | befejezés, ha a boss legyőzve |
| [`docs/media/boss_durbincs.mp3`](media/boss_durbincs.mp3) | meghallgatásra: egy kör és a befejezés |
| `tools/boss_music/` | a zene előállítása: `python3 make_boss.py` (numpy, scipy, soundfile, librosa) |

## Átmenet a játékban (még nincs megírva)
A loop 150 BPM, egy ütem 1,6 s. Legyőzéskor meg kell várni a következő ütem elejét,
a loopot kb. 0,12 s alatt elhalkítani, és elindítani a befejezést.

## Felépítés
- Lágy hawaii reggae alap, 150 BPM: ukulele, basszus, one drop dob, orgona, steelgitár.
- A dallam dúdolt felvételek alapján készült; hegedű, majd síkító szinti.
- Mély rész (kb. 44,8 s-tól): gordonka és brácsa, bongó, kasztanyetta
  („tik-ti-tik – tí-tik-ti-tik – tik”, majd szünet).
- Víz alatti bugyborékolás.

## Térhatás (fülhallgatóhoz)
| Hang | Honnan |
| --- | --- |
| a zene nagy része | elöl és kétoldalt |
| szinti, mély vonós szólam | elöl és hátul |
| kasztanyetta, bongó | balhátul és jobbhátul, ütemenként cserélve |
| bugyborékok | balról vagy jobbról |

Az „elöl/hátul” hatás sztereóban csak közelítés, hangszórón gyengén érződik.
Minden hangszer saját szintézis, hangminta nincs benne.
