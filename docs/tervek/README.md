# Tervek

## A bolt belseje
**Az A terv lett a nyertes**, és már be lehet járni: [`bolt_belseje/`](bolt_belseje/) ([kép](bolt_belseje_bejarhato.jpg)). Helyben nézni: a mappában `python3 -m http.server`, aztán böngészőben a kiírt cím (internet kell hozzá).

### Amit eldöntöttünk
- Egy szoba. Elöl egy nő árul, a pult mögött boltíven át nyílik a műhely, ott dolgozik a férje, egy dagi, hordószerű kovács. Lamby be tud menni hozzá.
- Ferde nézet, a kamera közelről követi Lambyt, de nem túl közelről. A tervben 16 fokkal balról és 42 fokkal föntről néz, öt távolság közül lehet választani.
- Beszélgetéskor Lamby az üllő bal oldalához áll, az eladónőnél a pult előtti lépcsőre.
- Akivel beszél, az ránéz. A kovács addig a vason hagyja a kalapácsot, utána ütemre folytatja.
- A várakozók padja a bal oldali falnál áll. A kovács elé, a boltív elé nagy szőttes szőnyeg kerül, az ajtónál csak lábtörlő van.
- A kémény kívülről bal oldalt van, ezért a kohó is balra, hátra kerül.

### Ami nyitott
- Melyik kameratávolság a végleges.
- A párbeszédek: a tervben csak próbaszövegek vannak.

### Amit a próba megmutatott
- Lamby 3D-s figurája minden irányból jól néz ki, ezért a ferde nézethez nem kell új modell. A képeit a [`tools/kepek/lamby_nyolc_irany.gd`](../../tools/kepek/lamby_nyolc_irany.gd) készítette.
- A mostani irányítás oldalnézetre készült (jobbra, balra, ugrás). A boltban a padlón, minden irányba kell járni, ehhez külön mozgás kell.
- Amikor Lamby a műhelyben van, a boltíves falnak el kell halványulnia, különben kitakarja a kovácsot.

A modellek csak a tervezéshez kellenek, a játékba a falu stílusában készülnek sajátok. A bútorok és áruk Kay Lousberg KayKit-csomagjaiból valók (CC0). A kovács, az eladónő, a kohó, az üllő, a pult és a fiókos fal saját vázlat.

### A három első terv
[Kép mindháromról](bolt_belseje_tervek.jpg).

| Terv | Lényege |
| --- | --- |
| **A** | egy szoba, a pult mögött boltíven át látszik a műhely |
| B | két helyiség egymás mellett, félajtóval |
| C | lent a műhely, fent karzat, ugrálható |
