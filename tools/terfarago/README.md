# Térfaragó

Térhatású zenekeverő fejhallgatóhoz. Egy buborék közepén áll egy srác, körülötte a zene hangszerei: meg lehet adni, honnan szóljanak, hogyan mozogjanak, és hol tűnjenek el. A bolt zenéjének 15 hangszere előre benne van, de saját zenét is be lehet tölteni. Windowson, Androidon és böngészőben ugyanaz a program fut.

![Buborék: a hangszerek a falán ülnek, elöl, hátul, fent és lent](buborek.png)

![Felülnézet: a piros részen elhallgat a szaxofon](felulrol.png)

## Mit tud

- **Hely és mozgás:** egy helyen, egyszerre legfeljebb nyolc helyen, körbe (akár megdöntve, a fejed fölött is), ide-oda, pontról pontra, rajzolt úton, vagy magától.
- **Buborék:** forgatható 3D nézet. A hangszereket a buborék falán lehet húzni, fölé és alá is.
- **Csapatok:** a csapat tagjai egy helyről szólnak és együtt mozognak, a hangerejük külön állítható.
- **Szétszedés:** egy kész zenéből külön sáv lesz az ének és a zene, vagy az ének, a dob, a basszus és a többi hangszer. A gépeden fut, net és bejelentkezés nélkül. Az éneket betanított hálózat választja le (Spleeter), a dob és a basszus számolással készül, azok csak közelítések.
- **Összegyúrás:** két vagy akár több száz hangfájlból egy lesz, egymás után áttűnéssel vagy egyszerre.
- **Projektek:** mindegyik külön, magától mentődik, és egy `.terfarago` fájlban másik gépre vihető.
- **Exportálás:** kész zene (MP3, OGG, WAV), minden sáv külön, vagy az egész projekt. Androidon azonnal tovább is küldhető, és más alkalmazásból is lehet ide hangot küldeni.
- **Claude:** leírod, mit szeretnél hallani, ő beállítja. A böngészős változatban a saját Claude-fiókoddal megy, a letöltött programban saját API-kulcs kell hozzá (Menü, Claude és API-kulcs).

## Mi hol van

| Mappa | Mi van benne |
| --- | --- |
| `blood/` | a program magja Blood nyelven: mozgás, zónák, visszhang, hangosságmérés, csúcsvédelem, WAV-fájl. WebAssemblyre fordul (`web/terfarago.wasm`) |
| `web/` | a felület: `app.js` (gombok, korong, idővonal), `buborek.js` (3D nézet), `figura.js` (a srác, képletekből), `hang.js` (lejátszás), `projekt.js` (projektek, export, küldés), `gyuro.js` (összegyúrás), `szedo.js` (szétszedés), `kepernyo.js` (fülek, elforgatás, képernyőméretek), `mozgas.js` (híd a Blood-maghoz), `segito.js` (Claude) |
| `web/zene/` | a hangszerek külön sávjai, a `savok.py` készíti a `tools/shop_music` kimenetéből |
| `szetszedo/` | a szétszedő hálózat futtatója Blood nyelven (`web/szetszedo/szetszedo.wasm`), a súlyok a Deezer Spleeter 2stems modelljéből valók (MIT) |
| `windows/` | az exe: magában hordja a `web/` mappát, és Edge-ablakban nyitja meg |
| `android/` | az APK ablaka, fájlválasztója, mentője, küldés és fogadás |
| `android/studio/` | az Android Studio-projekt sablonja, a lépések leírása: `LEPESEK.txt` |
| `bolt/` | a Play Áruház képei és szövegei, a képeket a `bolt.py` készíti |
| `epit.sh` | elkészíti az APK-t és az exét |
| `studio.sh` | összerakja az Android Studio-projektet a Play Áruházhoz |

**Próba böngészőben:** a `web/` mappában `python3 -m http.server`, aztán a kiírt címet kell megnyitni.

**Építés:** `./epit.sh 1.2 KIMENET KULCSTAR JELSZO`, a Play Áruházhoz `./studio.sh 1.2 KIMENET`. Az Android aláíró kulcsa nincs a repóban. Ugyanazzal a kulccsal kell aláírni minden új változatot, különben a telefon nem frissíti a régit.

A program 1.0-ban Körhang néven futott. Az Android-csomag neve és a mentések belső neve ezért maradt `korhang`: így a frissítés után is megvan minden korábbi munka.

Adatvédelem: [`ADATVEDELEM.md`](ADATVEDELEM.md).

A hangok forrása: [`OLVASS_EL.txt`](OLVASS_EL.txt).
