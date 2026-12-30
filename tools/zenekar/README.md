# A bolt zenéjét játszó zenekar

Tizenhárom 3D-s zenész játssza el a [bolt zenéjét](../../docs/BOLT_ZENE.md). Külön Godot-projekt, a játék nem tölti be.
[Kép](../../docs/media/zenekar/zenekar_v01.jpg) · [51 másodperces részlet](../../docs/media/zenekar/zenekar_v01_reszlet.mp4)

Minden mozdulat a zene valódi hangjaiból jön: a szaxofonos azt a billentyűt fogja, a harsonás odáig tolja a tolókát, a bőgős ott nyomja le a húrt, ahol az a hang tényleg van.
A verők, seprűk és kalapácsok pontosan a hang pillanatában érnek le. Aki épp nem játszik, a szólistát nézi.

## Használat
| Parancs | Mit csinál |
| --- | --- |
| `./epits.sh` | letölti az emberek adatait (kb. 100 MB), és felépíti a zenészeket |
| `python3 kotta.py` | a `make_bolt.py`-ból újra kiírja, ki mikor mit játszik; a zene minden módosítása után kell |
| `./kep.sh "114.6+130"` | állóképek a zene megadott másodperceiről, a `kepek/lap.png` egyben mutatja őket |
| `./felvesz.sh ZENE.wav 109 160.1 ki.mp4` | videó a zene egy részéről |

Ha a `godot` parancs nincs meg, a `GODOT=/út/a/godothoz` változóval adható meg (4.8). Kell még: python3 (numpy, scipy, soundfile, pillow), npm, ffmpeg, képernyő nélkül `xvfb-run`.
Videókártya nélkül egy képkocka kb. egy másodperc, tehát egy perc videó kb. fél óra.

## Fájlok
| Fájl | Mi van benne |
| --- | --- |
| `godot/zenekar.gd` | színpad, fények, a zenészek helye és mozgása, a kameravágások (`VAGAS`) |
| `godot/ember.gd` | egy ember: bőr, ruha, haj, csontváz, karok és ujjak a célpontjukhoz igazítva |
| `godot/hangszer.gd`, `godot/h.gd` | a hangszerek formája |
| `godot/adat.json` | a `kotta.py` kimenete |
| `emberek.py` | a zenészek testének, arcának, ruhájának összeállítása (a szereplők leírása a `Z` táblában) |

## Ami még hiányzik
- A két tapsot (1:53, 2:08) és az ajtócsengőt (0:01) senki nem játssza el.
- 1:49 előtt csak az óra látszik: oda még nincsenek kameravágások.
- A hajak közelről kicsit tömbszerűek.

## Jogok
Az emberek a MakeHuman adataiból készültek, az `ara3d-data` csomagon keresztül: CC0, szabadon használható.
A hangszerek, a színpad és a mozgás saját munka. A videókban ott kell lennie: „Szaxofonhangok: MTG, CC BY 4.0”.
