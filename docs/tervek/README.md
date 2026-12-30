# Tervek

## A bolt belseje
**Az A terv lett a nyertes**, és már be lehet járni: [`bolt_belseje/`](bolt_belseje/) ([kép](bolt_belseje_bejarhato.jpg)). Helyben nézni: a mappában `python3 -m http.server`, aztán böngészőben a kiírt cím (internet kell hozzá).

### Amit eldöntöttünk
- Egy szoba. Elöl egy nő árul, a pult mögött boltíven át nyílik a műhely, ott dolgozik a férje, egy dagi, hordószerű kovács. Lamby be tud menni hozzá.
- Ferde nézet, a kamera közelről követi Lambyt, de nem túl közelről. A tervben 16 fokkal balról és 42 fokkal föntről néz, öt távolság közül lehet választani.
- Beszélgetéskor Lamby az üllő bal oldalához áll, az eladónőnél a pult előtti lépcsőre.
- Akivel beszél, az ránéz. A kovács addig a vason hagyja a kalapácsot, utána ütemre folytatja.
- A várakozók padja a bal oldali falnál áll. A kovács elé, a boltív elé nagy szőttes szőnyeg kerül, az ajtónál csak lábtörlő van.
- A zene -16 LUFS hangos, beszélgetés alatt 6 dB-lel halkabb.
- A kémény kívülről bal oldalt van, ezért a kohó is balra, hátra kerül.

### Ami nyitott
- Melyik kameratávolság a végleges.
- A párbeszédek: a tervben csak próbaszövegek vannak.

### A zene hangereje
A `bolt.ogg` magában -12,2 LUFS, ez egy boltba túl hangos. Mobiljátékoknál az egész hangkép ajánlott hangossága -18 (Sony) és -16 LUFS (Game Audio Network Guild) körül van, konzolon -24. A nyugodt játékzenék ennél halkabbak: a Minecraft „Sweden” című száma -26,8, az Animal Crossing „New Horizons” száma -25,3 LUFS.

**A döntés: -16 LUFS**, vagyis a `bolt.ogg` 3,8 dB-lel halkítva szól. Beszélgetés alatt még 6 dB-lel lejjebb megy (-22 LUFS), utána lassan visszajön.
Ez már magában eléri a mobiljátékok teljes hangképére ajánlott szintet, ezért a boltban a többi hang (kalapács, léptek) ehhez igazodjon, és a végén együtt is meg kell mérni.
Források: [Wwise, PlayStation-ajánlás](https://audiokinetic.com/ko/blog/mastering-a-game-with-wwise-part1), [GANG](https://www.audiogang.org/wp-content/uploads/2015/04/IESD-Mix-Ref-Levels-v03.02.pdf), [Geek Native](https://www.geeknative.com/241447/minecraft-and-animal-crossing-sound-design-ranked-top-for-concentration/). A zene szaxofonhangjai: MTG, CC BY 4.0.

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
