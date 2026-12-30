# Körhang

Térhatású zenekeverő fejhallgatóhoz. Középen egy emberi alak ül, körülötte a zene hangszerei: meg lehet adni, honnan szóljanak, hogyan mozogjanak, és be lehet festeni, hol szóljanak és hol tűnjenek el. A bolt zenéjének 15 hangszere előre benne van, de saját zenét is be lehet tölteni. Windowson, Androidon és böngészőben ugyanaz a program fut.

![A Körhang képernyője](korhang.png)

| Mappa | Mi van benne |
| --- | --- |
| `blood/` | a program magja Blood nyelven: mozgás, zónák, visszhang, hangosságmérés, csúcsvédelem, WAV-fájl. WebAssemblyre fordul (`web/korhang.wasm`) |
| `web/` | a felület: `app.js` (gombok, rajz), `hang.js` (lejátszás), `mozgas.js` (híd a Blood-maghoz), `segito.js` (Claude) |
| `web/zene/` | a hangszerek külön sávjai, a `savok.py` készíti a `tools/shop_music` kimenetéből |
| `windows/` | az exe: magában hordja a `web/` mappát, és Edge-ablakban nyitja meg |
| `android/` | az APK ablaka, fájlválasztója és mentője |
| `epit.sh` | elkészíti mindkét csomagot |

**Próba böngészőben:** a `web/` mappában `python3 -m http.server`, aztán a kiírt címet kell megnyitni.

**Építés:** `./epit.sh 1.0 KIMENET KULCSTAR JELSZO`. Az Android aláíró kulcsa nincs a repóban. Ugyanazzal a kulccsal kell aláírni minden új változatot, különben a telefon nem frissíti a régit.

**Claude:** a böngészős változatban a saját Claude-fiókoddal működik, a letöltött programban API-kulcs kell hozzá.

A hangok forrása: [`OLVASS_EL.txt`](OLVASS_EL.txt).
