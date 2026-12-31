# Mérések és próbák

Mind a [`futtat.sh`](futtat.sh)-val indul, például: `tools/meres/futtat.sh proci tools/meres/betoltes.gd`.
A képek a `/tmp` mappába kerülnek. Az eredmények: [`docs/TELJESITMENY.md`](../../docs/TELJESITMENY.md).

| Szkript | Mód | Mit néz |
| --- | --- | --- |
| `betoltes.gd` | proci | meddig tart a betöltés, és közben mekkora a leghosszabb megállás |
| `ugyanaz.gd sorban` / `egyszerre` | proci | ugyanaz-e minden háló, ha a pályák több szálon épülnek |
| `akadas.gd MÉRŐ PÁLYA ESŐ` | proci | a leglassabb lépések futás közben, például `0 town 0` |
| `shaderek.gd RT NÉV` | telefon | játék közben kell-e még shadert fordítani (`RT`: 0 vagy 1) |
| `reszek.gd pálya:x …` | pc | melyik anyagból hány háromszög és rajzhívás van a képen |
| `helyek.gd pálya:x …` | pc | rajzolási idő és háromszög sok helyen |
| `kep.gd NÉV pálya:x …` | pc, telefon | kép és háromszögszám, például `uj town:1200 forest:1500` |
| `elso_inditas.gd elso` / `gomb` | pc | az önbeállítás az első indításkor és a gombbal |
| `ablak.gd` | pc | a teljes képernyős, dedikált és ablakos mód mérete |
| `tavlat.gd PÁLYA BAL JOBB MAGASSÁG NÉV Y` | pc | a pálya távolról, például `town -300 3900 6 varos -500` |

A telefonon a játékba épített mérőgomb a pontos: Beállítás, Teljesítmény, „Mi mennyi időt visz el egy képből?”.
