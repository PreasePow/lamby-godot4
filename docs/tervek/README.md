# Tervek

## A bolt belseje
**Az A terv lett a nyertes, és a 0.114-ben be is került a játékba.** A bejárható terv: [`bolt_belseje/`](bolt_belseje/) ([kép](bolt_belseje_bejarhato.jpg)). Helyben nézni: a mappában `python3 -m http.server`, aztán böngészőben a kiírt cím (internet kell hozzá).

### Amit eldöntöttünk
- Egy szoba. Elöl egy nő árul, a pult mögött boltíven át nyílik a műhely, ott dolgozik a férje, egy dagi, hordószerű kovács. Lamby be tud menni hozzá.
- Ferde nézet, a kamera közelről követi Lambyt, de nem túl közelről. 16 fokkal balról és 42 fokkal föntről néz, a távolsága a 4. fokozat.
- Beszélgetéskor Lamby az üllő bal oldalához áll, az eladónőnél a pult előtti lépcsőre.
- Akivel beszél, az ránéz. A kovács addig a vason hagyja a kalapácsot, utána ütemre folytatja.
- A várakozók padja a bal oldali falnál áll. A kovács elé, a boltív elé nagy szőttes szőnyeg kerül, az ajtónál csak lábtörlő van.
- A zene -16 LUFS hangos, beszélgetés alatt 6 dB-lel halkabb.
- A kémény kívülről bal oldalt van, ezért a kohó is balra, hátra kerül.

### Ami nyitott
- A párbeszédek: a tervben csak próbaszövegek vannak.

### A zene hangereje
A zene első keverése magában -12,2 LUFS volt, ez egy boltba túl hangos. Mobiljátékoknál az egész hangkép ajánlott hangossága -18 (Sony) és -16 LUFS (Game Audio Network Guild) körül van, konzolon -24. A nyugodt játékzenék ennél halkabbak: a Minecraft „Sweden” című száma -26,8, az Animal Crossing „New Horizons” száma -25,3 LUFS.

**A döntés: -16 LUFS.** A 0.116 óta a `bolt.ogg` maga is ennyi (előtte 3,8 dB-lel halkítva szólt). Beszélgetés alatt még 6 dB-lel lejjebb megy (-22 LUFS), utána lassan visszajön.
Ez már magában eléri a mobiljátékok teljes hangképére ajánlott szintet, ezért a boltban a többi hang (kalapács, léptek) ehhez igazodjon, és a végén együtt is meg kell mérni.
Források: [Wwise, PlayStation-ajánlás](https://audiokinetic.com/ko/blog/mastering-a-game-with-wwise-part1), [GANG](https://www.audiogang.org/wp-content/uploads/2015/04/IESD-Mix-Ref-Levels-v03.02.pdf), [Geek Native](https://www.geeknative.com/241447/minecraft-and-animal-crossing-sound-design-ranked-top-for-concentration/). A zene szaxofonhangjai: MTG, CC BY 4.0.

### Amit a próba megmutatott
- Lamby 3D-s figurája minden irányból jól néz ki, ezért a ferde nézethez nem kell új modell. A képeit a [`tools/kepek/lamby_nyolc_irany.gd`](../../tools/kepek/lamby_nyolc_irany.gd) készítette.
- A mostani irányítás oldalnézetre készült (jobbra, balra, ugrás). A boltban a padlón, minden irányba kell járni, ehhez külön mozgás kell.
- Amikor Lamby a műhelyben van, a boltíves falnak el kell halványulnia, különben kitakarja a kovácsot.

A modellek csak a tervezéshez kellenek, a játékba a falu stílusában készülnek sajátok. A bútorok és áruk Kay Lousberg KayKit-csomagjaiból valók (CC0). A kovács, az eladónő, a kohó, az üllő, a pult és a fiókos fal saját vázlat.

### A három első terv
[Kép mindháromról](bolt_belseje_tervek.jpg), és forgatható 3D-ben: [`bolt_belseje_harom_terv/`](bolt_belseje_harom_terv/). Helyben nézni: a mappában `python3 -m http.server`, aztán a kiírt cím a böngészőben (net kell hozzá, a 3D-s könyvtárt onnan tölti).

| Terv | Lényege |
| --- | --- |
| **A** | egy szoba, a pult mögött boltíven át látszik a műhely |
| B | két helyiség egymás mellett, félajtóval |
| C | lent a műhely, fent karzat, ugrálható |

## Üllő, a kalapálós ritmusjáték
[`ullo_jatek/`](ullo_jatek/): a kovács a bolt zenéjére kalapál, és akkor kell koppintani, amikor a fénykarika ráér az izzó vasra. Patkó, kard, fejsze, kulcs és pajzs készül belőle. Külön kis játék böngészőbe, a nagy játékba nincs bekötve, erről még nincs döntés.
Helyben játszani: a mappában `python3 -m http.server`, aztán a kiírt cím a böngészőben.
A találatokat és a szikrákat Blood nyelvű kód számolja. Zene: a bolt zenéje, saját szerzemény, a szaxofonhangok: MTG, CC BY 4.0. Pár kellék Kay Lousberg KayKit-csomagjaiból való (CC0).
