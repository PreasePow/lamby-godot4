# Teljesítmény: mi volt a gond, mi vált be, mi nem

A mérések egy Mali-G720-as (MediaTek MT6899) telefonon készültek, 2712 × 1220-as, 120 Hz-es kijelzővel, a játék saját
mérőjével, képernyőfelvétel közben. Ahol más gép van, ott oda van írva. A mérőszkriptek: [`tools/meres`](../tools/meres).

## A telefon mérései

A videókártya ideje egy képre (ms), zárójelben az FPS.

| Hely | 0.119 | 0.120 | 0.122, 1080p | 0.122, 1440p | 0.122, 2160p |
| --- | --- | --- | --- | --- | --- |
| Város, száraz | 26,7 | 15,3–16,5 (40) | 10,5–11,3 (65–76) | 12,2–14,1 (56–65) | 15,3–17,2 (50–55) |
| Erdő, száraz | – | – | 16,0 (51) | 20,5–27,0 (32–41) | 30,6 (29) |
| Erdő, eső | – | 27–30 (24–30) | 18,4–19,5 (43–47) | 21,0–22,6 (38–42) | 34–35 (26–27) |
| Tó | – | 18,5–25 | – | 14,8–21,0 (41–57) | 20,9–28,3 (32–41) |
| Tó, raytracinggel | – | – | 29–31 (30) | 44 (21) | 80 (12) |

A processzor végig 5–12 százalékon járt, a videókártya 75–97 százalékon: mindig ő a szűk keresztmetszet.
A telefon 29–36 °C között maradt, a rendszer nem lassította a meleg miatt.

## Mi volt a gond, és mi lett vele

| Gond | Ok | Megoldás | Eredmény |
| --- | --- | --- | --- |
| Rengeteg háromszög (0.118: erdő 2,46 millió) | a fák minden ága, a házak soha nem látszó oldalai is kirajzolódtak | a hátsó oldalak kimaradnak, a távoli fák lapra vannak rajzolva, az árnyékhoz egyszerűbb formák mennek | 0,64–0,73 millió, ugyanazzal a képpel |
| Fenyők egymás mögött: ugyanazt a képpontot sokszor színezte | átlátszó szélű lapok | a lapok közepe tömör, elölről hátrafelé rajzolódik | 0.121 |
| 40 FPS-re beragadt, pedig 15 ms alatt kész volt egy kép | az Android-képütemező (Swappy) automatikus módja csak nagy tartalékkal gyorsít vissza | `swappy_mode=0`: mindig a beállított FPS-t célozza | a város 40 helyett 56–76 FPS |
| Raytracinggel negyedére esett az FPS a tónál | a tükröződéshez a félkész képet és a mélységet ki kell írni a memóriába, majd visszaolvasni; négyszeres élsimítással ez négyszer annyi adat | telefonon ilyenkor a kész képet simítja (FXAA), nem mintavételezi négyszeresen | 0.123, telefonon még mérni kell |
| A raytracing bekapcsolva sem látszott, ha a tóhoz átfutva érkeztél | a beállítás csak az épp látható pályának szólt | belépéskor minden pálya megkapja | 0.123 |
| Kicsi az 1% low, akadás pályaváltáskor | a pályák az első belépéskor épültek, és a shaderek egy része is csak akkor fordult le | induláskor minden pálya megépül, és egyszer takarásban ki is rajzolódik | belépés 1100 helyett 2–17 ms, játék közben 0 új shader (fejlesztői gépen) |
| A betöltés hosszú | egy szálon, egymás után épült a négy pálya | mind egyszerre épül, külön szálakon | 4,5 helyett 3,0 mp két magon, és közben nem áll meg a kép |
| Árnyék nélkül eltűnt a napfény is (OpenGL) | a nap fénye ott csak az árnyékos rajzolási körben jó | az árnyék „bekapcsolva” marad, csak nem ér el semmit | 0.123 |

## Ami nem vált be, vagy másként volt, mint gondoltuk

- **„A raytracing gyorsít.”** Nem: a városban és az erdőben semmit nem csinál, a tónál lassít. Valószínűleg a menü megnyitása
  zökkentette ki a képütemezőt a beragadt 40 FPS-ből.
- **„Kevés memóriát használ, azért lassú.”** A memória nem korlát. Az viszont igaz volt, hogy előre betöltve nincs akadás.
- **Blood nyelv.** A hálók simítása 8-szor gyorsabb lett vele (110 helyett 14 ms az erdőben), de ez a betöltésnek csak kis része:
  az erdő 1,15 helyett 1,09 mp, a tó 0,91 helyett 0,85, a bolt 0,34 helyett 0,29. FPS-t nem ad. Nem került be;
  a kódja a [`tools/blood_proba`](../tools/blood_proba) mappában van.
- **FSR.** A Godot saját FSR-je csak a Forward+ megjelenítőben van, OpenGL-en nincs. A 0.153-tól saját éles nagyítás pótolja
  (`SharpView`, `shaders/sharp_view.gdshader`): a térbeli kép külön, kisebb nézetbe készül, és egyetlen shader nagyítja. 720p-ből 1080p-re
  a képpontok közti különbség (élesség) az eredeti 1080p 100–114%-a, sima nagyítással 72–75%. Telefonon még nincs megmérve, mennyi idő.
- **Nagyítás Blood nyelven.** A Blood a processzoron fut, a kép viszont a videókártyán van. Ugyanez a számolás processzoron (C-ben, egy magon)
  98 ms egy 1080p-s képre, és ehhez még a kép oda-vissza másolása is hozzájön. A Blood `shader` csomagja WGSL-ben írt shadert kezel, és WGSL-t vagy
  Metalt ad ki, a Godotnak viszont GLSL-szerű shader kell.
- **Alacsonyabb prioritású szálak a betöltéshez.** Két magon semmit nem gyorsítottak, mert egyszerre csak egy futott.

## Folyamatos igazítás játék közben (0.144)

Az összes pálya betöltve 184 MB memóriát és 275 MB videómemóriát használ (fejlesztői gép); ebből a pályák 45, illetve 130 MB.
Ennyi a gyengébb gépeknek is jut, ezért minden pálya végig bent marad, és nincs betöltés pályaváltáskor. A szűk hely a videókártya,
ezért a `MachineCare` a felbontást állítja. A döntéseit kitalált gépeken a `tools/probak/gep.gd` próbálja; telefonon még mérni kell.

## Ami még hátravan

- A 0.123 telefonos mérése: raytracing a tónál, 1% low, és a mérőgomb táblázata az erdőben.
- Lamby figurája 56 ezer háromszög, és külön képbe rajzolódik.
- Az árnyék és a sűrű aljnövényzet ára: szoftveres rajzolással ez a kettő a legdrágább az erdőben.
- A tálca előhozása dedikált módban és az ablakméretek valódi Windowson.

## Tablet, Adreno 830 (SM8750P), város, MÉRÉS gomb, 2026-12-31

| | 720p | 1440p | 2160p |
|---|---|---|---|
| Egy kép összesen | 5,9 ms | 5,9 ms | 7,6 ms |
| Az egész 3D | 5,0 ms | 5,0 ms | 7,1 ms |
| Talaj, házak, növények | 2,8 ms | 3,4 ms | 4,9 ms |
| Árnyékok | 1,2 ms | 0,5 ms | 1,5 ms |
| FPS (a mérő szerint) | 120 | 60 | 84 |
| 1% low | 56 | 41 | 41 |

- A felbontás ezen a gépen alig számít. A legtöbbet a talaj, a házak és a növények viszik el.
- A mérés zaja kb. ±1 ms (mínuszos sorok is vannak), valószínűleg a videókártya változó órajele miatt. Az 1 ms alatti sorokból nem lehet következtetni.
- Az 1% low nem a felbontástól függ. Még nem tudni, hogy a mérés vagy a játék okozza-e.

## Poco X7 Pro (Mali-G720, MT6899), OpenGL-es próba a 0.125-tel, 2026-12-31

| Hely | Vulkan | OpenGL |
|---|---|---|
| Város, 1080p | 60–72 FPS | – |
| Város, 1440p | – | 87 FPS |
| Város, 2160p | – | 60–63 FPS |
| Erdő, 1440p, árnyékkal | 32–41 FPS (0.122) | 39–61 FPS, 1% low 21–34 |
| Erdő, árnyék nélkül | – | kb. 60, néha 70 FPS, 1% low 36–45 |
| Tó, 1440p | – | 80 FPS |

A tablet (Adreno 830) OpenGL-lel, árnyék nélkül 4K-ban 120 FPS-t ad, legalább 70-es minimummal. Esőben a telefonon alig változik az FPS.

## 0.126: mi változott, és miért

- **OpenGL-en minden napsütötte felület kétszer rajzolódott ki:** az árnyékot vető nap külön kört kap a motortól. A saját fényszámítás egy kör.
- **Az árnyéktérkép minden képnél újra elkészült.** Most csak a nap mozgásakor; ezért nem az FPS átlagát, hanem főleg az 1% low-t húzta le.
- **A 60-as korlát egy 120 Hz-es kijelzőn:** egy kép 8,3 ms-os lépésekben jelenhet meg, ezért a kis csúszásból 25 ms-os kép lesz, ami pont 40-es
  1% low. A `FramePace` ezért 60 Hz-et kér a kijelzőtől.
- **A MÉRÉS gomb félrevezetett:** az órajel változása elrejtette az árnyék árát. Most hat képet rajzol egymás után, és megvárja a végét.

Háromszög a képen (ezer), 1600 × 720, délután, árnyékkal és Lambyvel együtt:

| Hely | 0.125 | 0.126 | Rajzhívás |
|---|---|---|---|
| Város, x = 900 | 645 | 328 | 292 → 153 |
| Város, x = 2000 | 682 | 357 | 327 → 188 |
| Erdő, x = 1870 (0.126: átépített szoba) | 737 | 265 | 303 → 146 |
| Tó, x = 900 | 755 | 349 | 287 → 145 |

Szoftveres rajzolással egy kép 9–31 százalékkal gyorsabb; a telefonon ezt még mérni kell.
A mérőszkriptek: `tools/meres/reszek.gd` (mi hány háromszög), `tools/meres/helyek.gd` (rajzolási idő sok helyen).

## 0.142: kevesebb háromszög, és egy betöltési hiba

Háromszögek a körvonalakkal együtt, 1280 × 720-ban számolva:

| Mi | Előtte | 0.142 |
|---|---|---|
| Lamby a szárazon | 31 120 | 31 224 (az új sállal) |
| Lamby a vízben, maszkban | 44 516 (az első maszkkal) | 36 376 |
| Egy mélységi béka | 47 666 | kb. 22 200 |
| A falon lógó csontváz | 30 000 | 11 512 |
| Harc a barlangban, átlag | 242 139 | 198 163 |
| Egy béka halála, átlag | – | 198 513 |
| Futás a városban | – | 293 075 |
| Úszás a tóban | – | 228 498 |

A ritkítás (`tools/ritkitas`) előtte és utána képen alig különbözik: átlag 0,6–1,1 a 255-ből.

**Betöltés:** a pályákat építő szálak elfoglalhatták az összes munkaszálat, miközben a rajzolóra vártak, a rajzoló pedig egy szabad szálra. Kétmagos
gépen így kb. minden ötödik indulás megállt. Most mindig marad egy szabad szál (`RoomWorld._build_more`).
