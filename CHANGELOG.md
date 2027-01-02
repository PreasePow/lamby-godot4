# Changelog

Minden 2026-12-27. és 29. között készült. A 0.18-ig a verziószámok utólagos címkék: a köztes
állapotok nem kaptak külön commitot. A 0.19-től verziónként van commit
(a 0.23 és a 0.24 közös). A 0.37–0.45 képei és rövid videói utólag, a 0.45-ös állapotról
készültek, ezért mindegyiken látszik már a hátára csatolt szablya.

## 0.153 – Éles nagyítás

![Balra a sima, jobbra az éles nagyítás, ugyanakkora felbontásból](docs/media/v0.153_nagyitas.jpg)

- **Éles nagyítás (Beállítás, Teljesítmény):** ha a térbeli kép kisebb a kijelzőnél, nem elmosva nagyítja, hanem az élek mentén húzza ki, és óvatosan élesít. Így gyengébb gépen, kisebb felbontással is szép marad a kép. OpenGL-en is fut, az AMD FSR 1 nyílt módszere alapján. Számítógépen alapból be, telefonon ki van kapcsolva, mert telefonon még nincs megmérve, mennyibe kerül.

## 0.152 – Nagyobb terem, homok, új támadások

![A rákszörny előbújik a homokból](docs/media/v0.152_homok.jpg)

- **Nagyobb óriási terem:** majdnem kétszer olyan hosszú és magasabb. A háttérben a víztemplomhoz vezető hajdani oszlopsor romjai és lámpásai állnak.
- **Vándorló harc:** a rák átszalad máshová, és minden elvesztett életcsík után a terem egy másik részébe menekül.
- **Durranógubók:** a terem két szélén nőnek, a harc útjából; oda kell csalni a rákot.
- **Homok:** a terem alját igazi homok borítja. A rák billegve, három nekifeszüléssel fúrja bele magát, a lábai kihányják maga alól. Fölötte domb vándorol, amiből csak a szemei, a csápjai és a hátán lévő romok látszanak ki, mögötte járat marad. A csapásai krátert hagynak, ami lassan visszatelik.
- **Kődobálás helyett:** *ollócsattintás*, ami vízlökést lő ki, és *ollócsapda*, amikor két oldalról csap össze. Elvétve kifárad vagy összeakad az ollója, olyankor sebezhető.
- **Pörgés helyett:** *tombolás* váltott ollóval, és *ugrás*, amikor ráveti magát Lambyre. Ha elvéti, féloldalra dől, és kapálózik.
- **Új mozdulatok:** minden támadásnak van nekikészülése, kitartása, csapása és kifutása. Járás közben ring, elfordul arra, amerre megy, találatkor összerándul, pihenés közben eszik és a szemét törölgeti, ébredéskor egyenként nyitja ki a szemét, és lerázza magáról a homokot.

## 0.151 – A páncélos rákszörny kidolgozva, öt életcsík

![A rákszörny kicsinyeket ont magából](docs/media/v0.151_fiokak.jpg)

- **Új modell és 4K-s festés:** szemcsés, kopott páncél, ízületek, csápok, kacsakagylók, szőrök, romos kőpáncél mohával és korallal. Ahol letörik a páncél, izzó repedések látszanak.
- **Öt életcsík, mindegyikben más harcmodor:**
  1. *Kőpáncél:* lesújt és végigrohan. Ha az ollója mellémegy, beszorul, és ott megvágható; rohanás közben durranógubóba csalható.
  2. *Ollók:* követ hajít, ami karddal visszaüthető az arcába, és megragadja Lambyt.
  3. *Fiókák:* hátraágaskodik, és kicsinyeket lök ki magából; közben a hasán szabadon izzik a mag.
  4. *Homok:* beássa magát, csak a szeme lóg ki, és alulról robban elő.
  5. *Őrjöngés:* izzani kezd, pörögve pattog a falak közt, aztán elszédül, és a hátára esik.
- **Mag a hasán:** izzó gyenge pont, alulról mindig sebezhető. Aki viszont sokáig alatta marad, arra ráül.
- **Kis rákok:** odarohannak, ráugranak Lambyre, belecsípődnek és marcangolják. Egy vágás szétpukkasztja őket, a Dash mindet lerázza.
- **Nincs kiírás:** a játék nem írja ki, mit kell csinálni. A gyenge pontok fölizzanak, a támadások előtt pedig a mozdulat árulkodik.
- **Életcsík:** egyszerre egy csík látszik, fölötte gyöngyök mutatják, hány van még hátra.
- **Lamby mindig a rák előtt látszik,** nem tűnik el az ollója vagy a hasa mögött.

## 0.150 – Óriási terem, páncélos rákszörny, víztemplom

![A páncélos rákszörny](docs/media/v0.150_rak.jpg)

- **Óriási terem:** a kút alja mellett balra új járat nyílik. Hatalmas barlangterem vár benne, a túlsó végében a víztemplommal.
- **Páncélos rákszörny, az első minifőnök:** romokkal benőtt kőpáncélja van, oldalazva jár, mind a nyolc lábával külön lép, és lent látszik az életcsíkja. Sziklának látszik, amíg föl nem ébred.
- **Három szakasz:** az élete harmadainál letörik róla egy darab páncél, hosszan megnyugszik, aztán másképp harcol tovább. Előbb lesújt és végigrohan a fenéken, aztán követ dobál és megragadja Lambyt, végül beássa magát, és Lamby alól robban elő. Két-három támadás után mindig megpihen.
- **Megragadás:** ha elkapja Lambyt, gyors nyomkodással (bármelyik gomb, vagy koppintás) lehet szétfeszíteni az ollóját.
- **Durranógubó:** új növény. Ha a szörny nekirohan, a hátára fordul tőle; ha Lamby vágja meg, előbb lüktet, aztán robban, és őt is megsebzi. Lassan újranő.
- **Kulcs és templom:** a legyőzött szörnyről lehull a kulcs, a hátizsákba kerül, és a templom kapuját nyitja. A templom belseje még nincs kész.
- **A barlang szakaszai:** a hínárral, a slime-okkal és a békával Lamby most külön-külön teremben találkozik először, és csak utána együtt a nagy teremben.
- **Ötféle mélységi béka:** szarvas varangy, angolnaszerű vitorlás, vén, félszemű, és a két régi; mindnek más a teste és a színe.
- **Hínár:** kiszámíthatatlan lett, néha csak cselez, és a második mozdulatnál csap le.
- **Javítás:** átvezető alatt már nem fogy Lamby levegője és élete.

## 0.149 – HDR, ragyogó gombák és slime-ok

![HDR-rel éjjel](docs/media/v0.149_hdr.jpg)

- **HDR (Beállítás, Grafika):** a fények a fehérnél is fényesebbek lehetnek, és szétsugárzanak: ablakok, lámpák, a nap és a hold, kristályok, gombák, slime-ok, a békák szeme. OpenGL-en is működik, telefonon és számítógépen, újraindítás nélkül. Alapból ki van kapcsolva.
- **HDR-kép a kijelzőre (Windows):** ha a monitor HDR-es, és a Windowsban is be van kapcsolva, a játék valódi HDR-jelet küld. Ehhez Direct3D 12-vel indul újra, mert a Godot OpenGL-ből nem tud; a menü kiírja, hogy tényleg él-e. HDR-es monitoron még nincs kipróbálva. Androidra a Godot még nem tud HDR-jelet adni.
- **Gombák:** alig világítják meg a falat, inkább maguk derengenek, lágy, lélegző fénnyel.
- **Slime-ok:** mindegyik a saját színében ragyog, a nagy is.

## 0.148 – Új barlangfal, mélység

![A barlang új fala](docs/media/v0.148_barlang.jpg)

- **A barlang fala:** festett szikla halványan kirajzolódó tömbökkel, rétegekkel és repedésekkel a sima sötét foltok helyett. Lamby körül vele együtt vándorol rajta a fény.
- **Mélység:** az elülső szikla pereme tusvonalat és megvilágított élt kapott, mögé árnyék vetül, a hátfal pedig a víz párájában halványabb, kékebb és apróbb mintájú. Így egyből látszik, mi van elöl, mi hátul, és merre lehet úszni.
- **A slime-ok növénye:** ugyanolyan tompa olajzöld, és ugyanazt a fényt kapja, mint a többi hínár; már nem világít ki a barlangból.

## 0.147 – Kidolgozott növény, feszes nagy slime, kisebb flaska

![A slime-ok növénye](docs/media/v0.147_noveny.png)

- **A slime-ok növénye:** részletesen kidolgozva: domború, erezett levelek, amiken átszűrődik a fény, kétsoros, rózsás hegyű levélgallér, derengő bibék, lilás tövű, ízelt szárak. Lassan hajladozik az áramlásban.
- **A nagy slime:** feszes, mint a gumicukor: nem hullámzik és nem folyik szét, sűrűbb az anyaga, határozott a széle. Ütésre egyet rándul.
- A kuprit flaska és a mellette lévő szám negyedével kisebb, így kevesebbet takar a képből.

## 0.146 – Hátizsák, visszaszámláló, új növény

[Rövid videó](docs/media/v0.146_hatizsak.mp4)

- **Hátizsák:** Lambynek csatos bőr hátizsákja van, ami futás és ugrás közben puhán mozog a hátán. A szablya hüvelye a táska mellett, a kamera felőli oldalán lóg.
- **A táska ikonja:** az életcsík alatt, a bal szélen. Koppintásra (billentyűn B, kontrolleren View / Share / −) kinyílik, és megmutatja, mi van benne: egyelőre a barlangban gyűjtött gombák. Nyitva a játék áll. Bezárja az ×, a mellé koppintás, az Esc és a telefon vissza gombja.
- **Visszaszámláló:** az életcsík végén, a pajzs jele mellett mutatja, hány másodperc múlva kész a következő töltet, tele flaskánál pedig a pajzs. Nyugalomban 40-ről, harcban 80-ról indul; ha számolás közben harcba lépsz, duplázódik, ha kilépsz, feleződik.
- **Kisebb szám:** a töltetek száma kisebb a flaska mellett.
- **A slime-ok növénye:** két nagy, erezett levél, három hajló szár, a fejek mögött hegyes levélgallér. A slime-oknak nincs lábuk, a szemük nagy és cikkelyes, a fülük közepe rózsaszín.
- **Levegő:** buborékos lufik helyett kicsi, ívelt üvegcső réz foglalattal a fej fölött, tele apró buborékkal, amik sorban kipukkannak.

## 0.145 – Ragadozó hínár, slime-ok, vonósok a városban

[Videó a hínárról és a slime-okról](docs/media/v0.145_hinar_es_slime.mp4)

- **Rejtőző hínár (barlang):** olyan, mint a többi, amíg a közelébe nem érsz. Ekkor összehúzza magát, az erei fölizzanak, suhog, aztán lecsap, és kígyóként Lamby köré tekeredik. A szorításában egyre gyorsabban fogy az élet: 2,3 másodpercenként gyorsul. Három szablyavágás szabadít ki. Ha a harc előtti életed ötöde marad, a falhoz csap, és vége.
- **Slime-ok (barlang):** a vízi virágok három hajtásán egy-egy pici, lágy, macifülű slime nő. Ha közel mész, utánad szökdécselnek és rád tapadnak, ettől lassabb leszel. Ha öten rajtad vannak, fölmásznak a fejedre, és egy nagy slime-má olvadnak: fogy a levegőd (buborékok a fejed fölött), a felénél már sebződsz, és ha elfogy, meghalsz. A szablya vágásonként kettőt pukkaszt, a Dash lerázza őket, a nagyot négy vágás szedi szét.
- **Hangok:** minden hangjukból három változat van, és ugyanaz sosem szól kétszer egymás után. Amíg szólnak, a víz alatti zene félrehúzódik.
- **Elfogyó élet:** Lamby kiterül, a kép elsötétül, és a pálya elejéről indul újra, teli élettel (helyőrző, még nincs eldöntve).
- **A város zenéje:** az első ötven másodperc nyugodt építkezés, rétegről rétegre. Vonósok és szólóhegedű a bolt trombitájának áthajlásával, laza basszusgitár adja az alapot, magas furulya felelget, és 1:45-től emelkedik. [Meghallgatom](docs/media/varos_zene.mp3)
- **Pajzs jele:** a töltődő pajzs kicsiben a pajzscsík végénél látszik, a flaska mellett mindig a szám marad.
- **Flaska:** a vér jóval kevésbé leng ki, és hamarabb megnyugszik.

## 0.144 – Kuprit flaska, folyamatos gyógyulás, géphez igazodó kép

[Rövid videó a flaskáról](docs/media/v0.144_flaska.mp4)

- **Kuprit flaska:** a gyógyítás gombja egy kivájt kupritkristály, vastag, áttetsző falakkal, lila, szemcsés patinával, beforrt repedésekkel. Három telítettségi fokozata van, és üresen egy csepp vér marad az alján. Tele izzik, és fényudvara van.
- **Mozgó vér:** a flaskában a vér Lamby mozgására megdől, leng és elcsitul. Sötét és sűrű, a sűrűsége és a folyóssága a valódi véré, és lassú mozgásnál besűrűsödik; korty után vékony hártya csorog le a falon.
- **Töltetek száma:** nagy, rajzolt szám a flaska mellett (0X–3X), a 0X halványpiros. Ha mind a három megvan, és a pajzs még tölt, a szám helyén pajzs látszik.
- **Gyógyulás:** a gomb után Lamby fokozatosan gyógyul. Egy töltet harcban 80, harcon kívül 40 másodperc alatt jön vissza; tele flaskánál ugyanez az idő a pajzsot tölti. A gyógyulás sebessége másodpercenként 40 (helyőrző).
- **Életcsík:** a vér élethűbben mozog: veszteségkor kilendül és lefolyik az üvegen, gyógyuláskor friss vér ömlik be.
- **Beállítás Androidon:** a vissza gomb vagy a vissza mozdulat nyitja és zárja, külön gomb nincs a képen.
- **A felbontás a géphez igazodik:** játék közben a térbeli kép akkora, amekkorát a videókártya épp bír. Ha késik a kép, kicsit kisebb lesz, ha van tartalék, visszanő; számítógépen a kijelző teljes felbontásáig. Ha nem a videókártya a lassú, nem rontja a képet, és meleg telefonon nem kér többet. Kikapcsolható: Beállítás, Teljesítmény.
- **Betöltés:** kevés szabad memóriánál egyszerre kevesebb pálya épül.
- **A város zenéje:** új, nyugodt és misztikus, PreasePow dúdolt dallamából: zongora és elnyújtott zongora, marimba, klarinét, nagydob. [Meghallgatom](docs/media/varos_zene.mp3), [hogyan készült](docs/VAROS_ZENE.md).
- **A bolt zenéje:** PreasePow új, remasterelt keverése. A szaxofon hangjai: MTG, CC BY 4.0.

## 0.143 – Tükörpajzs, gyógyítás és szabad úszás

[Rövid videó a tükörpajzsról és a lebegésről](docs/media/v0.143_tukor_es_lebeges.mp4)

- **Életcsík:** kétszer olyan hosszú és jóval vaskosabb, mélyvörös, lassan áramló festett folyadékkal, apró buborékokkal és fényes, üvegszerű bevonattal, kovácsolt vas és kopott arany kerettel. Ha az élet nincs tele, a vér széle hullámzik és cseppek válnak le róla. Sérüléskor a veszített rész egy pillanatig halványabban ott marad, aztán elfogy.
- **Pajzs:** az életcsík folytatása, egyetlen tükör, osztás nélkül. Üresen halványkék és darabokra van törve. Töltéskor a darabok a helyükre siklanak; a törésekben közben éles fehér fény gyullad, és elalszik, amint a darab beilleszkedett. Az ütést előbb a pajzs fogja föl: a tükör megreped, de egyben marad, és amikor elfogy, egyszerre törik szét az egész.
- **Gyógyítás:** a gomb már működik. Először Lamby életét tölti, és ami fölötte marad, az rakja össze a tükröt. Egy töltet nyugalomban 40, harcban 80 másodperc alatt jön vissza. Ha minden tele van, nem vész el töltet. Egy gyógyítás egyelőre 50-et ad (helyőrző).
- **Kevesebb háromszög:** a falu képei 24–28, az erdőké 14–30, az ároké 28–33, a tóé 28–58, a barlangé 36–63, a bolté 22–28 százalékkal kevesebb háromszögből állnak, látható változás nélkül. Kimarad, ami takart, hátsó, föld alatti vagy képen kívüli; a távoli fű, virág és fa egyszerűbb.
- **Falu:** az ablakok, ajtók, gerendák és erkélyek nem lógnak egymásba; két háznak lett ajtaja; a félszer, a torony és a tornác nem lebeg. Az óratorony ablakokat, ajtót és falkötő vasakat kapott, a házak falilámpákat.
- **Erdő:** a távolabbi fák töve nem levágott csonk, a kidőlt fák nem lógnak sziklába; tobozok, gallyak és taplógombák.
- **Tó és barlang:** eltűntek a rések, a villódzó foltok, a lebegő kövek és a fűrészfogas falélek; a barlang alján kavicsok és csigaházak, a havas párkányokon jégcsapok.
- **Csontvázak a barlangban:** új, emberi koponya szemüreggel, orral és fogsorral; az ülő csontváz feje nem bukik előre, a vödör nem lóg a lábába.
- **Kristályok:** nincsenek bennük fekete lyukak és sávok, sárga folt vagy egészen kifehéredő lap; a nagyok tövét kövek fogják körbe.
- **Úszás a járatokban:** Lamby a mélyben gömbölyű testtel ütközik, és minden irányban végigcsúszik a falon; lefelé húzva a lejtő sem löki vissza.
- **A tó fenekén lévő barlang:** a jobb oldali fal ugyanolyan puha szélű, mint a bal; eltűnt a sziklán átfutó függőleges csík, és Lamby nem tűnik el a fal sötétjében.
- **Beállítás gomb:** nem takarja a pajzsot.
- **Bolt és udvar:** a tyúkok nem lógnak egymásba, és leér a csőrük csipegetéskor; az eladónő és a kovács arcfoltjai a bőrükre simulnak; a füzéreknek van zsinórja.
- **Javítva:** betöltés és átvezető közben az egér és a Szóköz már nem indít támadást vagy ugrást.
- **Lebegés a vízben:** egy helyben Lamby már nem ugrál föl-le. A törzse nyugodt, a keze vízszintes nyolcasokat ír le, a lábszára felváltva köröz.
- **Nincs kuprit csík:** a helyét a pajzs vette át.
- **Buborékok:** a vízben valószerűek, üvegesek, csillanással; a méretük és a mozgásuk a régi. A békák szájából is szállnak.

## 0.142 – Búvármaszk és mesebeli víz

- **Búvármaszk:** Lamby a vízben egyrészes, szürkésfekete maszkot hord, beépített szemüveggel és apró piros kopoltyúkkal. Amint a játék kiszámolja, hogy vízbe fog ugrani, futtában vagy a levegőben fölveszi, és a csobbanáskor már rajta van; a parton leteszi.
- **Csobbanás:** teljesen új. A gallér, a korona, a cseppek és az utánuk fölszökő vízoszlop valódi röppályán mozog, a víz átlátszik és megtöri, ami mögötte van.
- **A tó vize:** mesésebb színek, fentről beszűrődő fénykévék, festett hullámok, gyöngyöző hab a vízvonalon.
- **A tó fenekén nincs séta és guggolás:** Lamby lent is úszik, kicsivel a fenék fölött. A sekély vízben továbbra is gázol.
- **A tó partja:** a szögletes kőszegély helyett homok, ami lágyan megy át földbe. A föld metszetéből eltűntek a kavicsok, a kövek és a virágok.
- **Élet:** Lambynek 500 élete van. A számot a játék nem írja ki; a csíkon 50-enként halvány osztás látszik. Egy találat egyelőre 50-et visz el (helyőrző). Hogy mi történjen, ha elfogy, még nincs eldöntve.
- **Zene a víz alatt:** 96 másodperces kör egy apró bundos gitárral, ami lefelé haladva erősödik.
- **Láb:** igazi báránylába van: a nadrág alól gyapjúgallér látszik, alatta hasított pata, szárazon és úszás közben is.
- **Sál és nadrág:** a sál kötött anyagként tekeredik a nyakára és lobog a vízben; a nadrág a patájáig ér, a lába úszás közben nem lóg ki.
- **A békák bőre:** új, 4K-s pikkelyes felület, sugaras szivárványhártya.
- **Gyorsabb harc:** egy béka 47 666 helyett kb. 22 200, a falon lógó csontváz 30 000 helyett 11 512 háromszög, majdnem ugyanazzal a látvánnyal.
- **Javítva:** kétmagos gépen a betöltés néha örökre megállt.

## 0.141 – Kétféle úszás

- **Lábtempó (ez az alap):** Lamby lábai folyamatosan, felváltva pörögnek, a karja a teste mellett siklik, és pár másodpercenként egyet mellúszik: maga alá húzza a lábát, kirúg, előrenyúl, egy nagyot húz, és siklik tovább.
- **Hullám:** a 0.140-es delfinező úszás is megmaradt. A Beállítások Játék lapján lehet köztük váltani.
- **Hang:** a karcsapás hangja akkor szól, amikor tényleg húz a karjával.

## 0.140 – Egyetlen hullám

- **Úszás újraépítve:** Lamby teste egyetlen közös hullámból mozog. A feje nyugodt, a hullám a vállától a lábujjáig egyre nagyobb és egyre később ér oda; eddig fordítva volt, a feje bólogatott, a lába alig mozdult.
- **Rúgás:** a csípője vált irányt először, a térde csak követi, és kevésbé hajlik be.
- **Karcsapás:** a húzás végén a keze a csípője mellett kivár, és nyújtott testtel siklik, mielőtt újra előrenyúl. Mivel a két karja egyszerre húz, egyenes úszásnál már nem billeg oldalra.
- **Testhelyzet:** vízszintesebben fekszik, a lába nem lóg lejjebb. A pördülős forduló maradt.

## 0.139 – Pördülős forduló

- **Forduló:** ha Lamby úszás közben balról jobbra vagy jobbról balra vált, a hossztengelye körül átpördülve kanyarodik vissza, buborékspirált húzva. Vágás közben nem pördül.
- **Élénkebb úszás:** az egész teste delfinként hullámzik föl-le, minden húzástól meglódul, karcsapásonként oldalra dől, nagyobbat rúg, és a sálja is jobban lobog.

## 0.138 – Gyorsabb úszás

- **Úszás:** Lamby közel másfélszer olyan gyorsan úszik és merül, hamarabb gyorsul, és nagyobbat lök rajta a karcsapás.

## 0.137 – Gyönyörű úszás

- **Testhullám:** a mozdulat a mellkasából indul, és a csípőjén, a combján, a térdén át egyre később és egyre nagyobbat lendülve ér a spiccelő lábfejéig.
- **Ritmus:** a húzás gyors, a siklás kivár, ezért minden karcsapástól meglódul, aztán kisiklik belőle.
- **Kanyar:** a feje előre arra néz, amerre fordul, a teste beledől, a lába a régi irányban marad le utána.
- **Orsófordulat:** hosszú, nyugodt úszás közben néha átfordul a hossztengelye körül. Harc közben és fal előtt nem.
- **Buborékok:** gyöngysor marad a húzó keze és a csapó lába nyomában.

## 0.136 – Rajzolt füst

- **Füst:** a békák eltűnésekor valósághű köd helyett rajzfilmes pamacsok pöffennek ki, aztán összemennek és eltűnnek.

## 0.135 – Füst

- **Mélységi békák eltűnése:** az összegömbölyödött test alig zsugorodik, hanem füstben tűnik el: lágy gomolyok között kerek pamacsok és buborékok pöffennek ki belőle.
- **Füst és felkavart iszap:** kemény szélű körök helyett lágy, foszlányos gomolyok a barlangban mindenhol (kőomlás, láda, falnak csapódó békák).

## 0.134 – Folyékony úszás

- **Lamby úszása:** a testén hullám fut végig a mellkasától a lábáig. A karja kinyúl, lefelé húz, hátratol, aztán kisiklik; a lába ostorként csap. Ívben fordul az új irányba, egy helyben lassan tapossa a vizet, a sálja lágyan hullámzik, a hüvelye pedig a hátára simul.
- **Mélységi békák halála:** egy helyben megfeszülnek, sűrűn, aprón remegnek, közben összehúzzák magukat, és gombócban tűnnek el. Már nem csúszkálnak közben.

## 0.133 – Előre-hátra

- **Mélységi békák halála:** a testük előre-hátra rándul, a fejük, a karjaik és a farkuk lemaradva csapódik utána; minden visszarántással összébb húzódnak, végül összegömbölyödve eltűnnek.
- **Kristályok:** eltűnt a rikító piros-sárga-zöld folt a lapjaikról, a csillanások a kristály színéhez igazodnak.

## 0.132 – Sugárkövetett kristályok

- **Kristályok:** minden képpontjukból valódi sugár indul. Visszaverődik, megtörik, a kristályban lapról lapra pattan, és színekre bomlik, mint a prizmában. Látszik bennük a szikla, a többi kristály és Lamby is. Nagyobbak lettek.
- **Mélységi békák halála:** ívbe feszülnek, szabálytalanul rángatóznak, összegömbölyödnek, aztán magukba roskadva eltűnnek. A láda átvezetője megvárja, amíg az utolsó is eltűnik.
- **Negyedik fokozat:** könnyű, normál, nehéz és lehetetlen. A lehetetlen az eddigi nehéz, több életerővel; az új nehéz félúton van.

## 0.131 – Éhes mélység

- **Nagyobb, sötétebb barlang:** közel másfélszer akkora, jóval kevesebb fénnyel és apró tárggyal. A járatok szűkek maradtak.
- **Kristályos kristályok:** a fény megtörik a lapjaikon, látszanak bent a hátsó élek, a repedések és a felhők, és elúszva mellettük fel-felvillannak.
- **Nehézség:** könnyű, normál és nehéz a Beállítások Játék lapján. A mélységi békák több ütést bírnak; nehéz fokozaton sokkal gyorsabbak, jobban céloznak, többen támadnak egyszerre, a karmosok pedig alig pihennek.
- **Ostrom:** a karmos bepréselődik a szűk járatba Lamby után, a többiek kintről figyelik. Harapni is tud, és néha megnyalja a száját. Mindegyikük a fejével és a szemével követi a prédát.
- **Békák teste:** pikkelyek, tüskék, kidolgozottabb karok és lábak; nem úsznak egymásba, és a hínárt elkerülik.
- **Barlang:** ősi hüllő koszos, hiányos csontváza a falban, hal- és embercsontok, átvonuló apró halak, leveles hínár, ami elhajol az úszók elől.
- **Leszedhető gombák, láda:** ha minden béka legyőzve, átvezetővel egy láda ereszkedik le.
- **Kőomlás** zárja a továbbvezető járatot, karddal szétverhető.
- **Varázslat a vízben:** a robbanás egy pillanatra szétlöki a vizet; a kard apró buborékokat húz.
- **Hangkimenet:** a Beállítások Hang lapján váltható, hol szóljon a játék, ha egy kontroller elvinné a hangot.

## 0.130 – Hajlékony mélységi békák

- **Új mozgás:** a testük a mellkasuktól a farkuk végéig egyetlen hajlékony lánc. Úszás közben hátrafelé erősödő hullám fut végig rajta, kanyarban a csípőjük és a farkuk késve követi a fejüket.
- **Fordulás:** nem tükröződnek, hanem bukfencben vagy a hossztengelyük körül csavarodva fordulnak meg.
- **Karok, lábak:** gyors úszáskor a testükhöz simulnak, lebegve evickélnek, vadászat közben felváltva kapnak Lamby felé. Minden végtag rugón mozog, ezért lemarad és túllendül.
- **Támadás:** a karmos S alakba húzza össze magát, aztán megnyúlva kivágódik, minden második ütésénél dugóhúzóként pörögve. A lándzsás fölegyenesedik, hátrafeszül, és az egész testével dob.
- **Vadászat:** a karmos ütések között köröz Lamby körül, és nem úszik bele.

## 0.129 – Kormányfarok

- **Hosszú farok a mélységi békáknak:** nyolc ízből álló, úszószegélyes farokkal hajtják és kormányozzák magukat. Úszás közben hullámzik, kanyarban ellenkező irányba csap, ütés előtt fölcsavarodik, ütéskor kivágódik.

## 0.128 – Barlang a falu alatt

- **Kacskaringós víz alatti barlang:** a tó fenekén lévő járat végéből nyílik, és a falu alá vezet. Hol alig fér át rajta Lamby, hol hatalmas teremmé tágul; két út is visz a nagy terembe. Csak gombák, kristályok és egy fölülről leszűrődő fénysáv világít.
- **A falu alulról:** a terem mennyezetén a házak cölöpei és a gyökerek lógnak, a barlang végén pedig a falu kútjának az alja van, ráccsal elzárva.
- **Mélységi békák:** félig béka, félig hal lények a nagy teremben. Az egyik fajta hatalmas karmokkal ront rá Lambyre, a másik a hátán hordott tegezből húz elő lándzsát, és elhajítja. Négy van belőlük.
- **Nem csalnak:** csak azt tudják, amit látnak. Hínárban, sötétben és szikla mögött elveszítik Lambyt, a gyorsan körülöttük mozgót pedig késve követik és elvétik.
- **Lándzsa a vízben:** a víz a sebessége négyzetével fékezi, a haladás irányába fordítja, aztán a nehéz hegyével lefelé süllyed. A sziklába fúródva ott marad, és a gazdája visszaúszik érte.
- **Ütés:** ha Lambyt eltalálják, hátrasodródik és rövid ideig sebezhetetlen. Életereje még nincs a játéknak, ezért meghalni nem lehet.
- **Szebb sziklák** az árok szélén és a tó fenekén.

## 0.127 – Mély tó, barlang, szabad úszás

- **Nagyobb és mélyebb tó:** kétszer olyan hosszú, és 230 helyett 1450 képpont mély. Felülről nem látszik az alja: a víz lefelé egyre sötétebb, lent csak Lamby közvetlen környéke dereng.
- **Barlang a tó fenekén:** egy szűk hasadék visz le egy cseppköves járatba, ami kis kamrában végződik.
- **Rendes úszás:** a joystick (vagy a billentyűk, a kontroller) minden irányba viszi Lambyt, föl, le és ferdén is, és arra dől, amerre úszik. Elengedve lebeg, a felszín közelében magától feljön, a part felé úszva követi a medret.
- **Az árok kikerülhetetlen:** a fala magasabb és meredekebb, a bal végét függőleges sziklafal zárja le, a nagy kő pedig a két fal közé szorult, elöl sem fér el mellette senki.

## 0.126 – Gyorsabb játék, nagyobb erdő, a vakondember és a kontroller

- **Gyorsabb rajzolás:** a telefonokon is OpenGL rajzol. A napfény és az árnyék a felületekkel együtt, egyetlen rajzolással készül el, eddig minden napsütötte dolog kétszer rajzolódott ki.
- **Olcsó árnyék:** az álló dolgok árnyéktérképe csak akkor készül újra, ha a nap érezhetően arrébb ment. Lambyé, a tyúkoké és a vakondemberé továbbra is élő.
- **Kevesebb háromszög:** az erdő legsűrűbb helyén 682 ezer helyett 234 ezer, a városban 590 helyett 297 ezer, Lamby 56 helyett 31 ezer. A kép szabad szemmel ugyanaz.
- **Egyenletes képek:** Androidon a játék a beállított FPS-hez illő frissítést kér a kijelzőtől, így 60 FPS-nél nem váltakoznak a rövid és a hosszú képek.
- **Önbeállítás:** folyamatos 60 FPS-re állít (eddig 45 volt a cél), és a MÉRÉS gomb OpenGL-lel is mér. A frissítés után egyszer újra lefut.
- **Négyszer hosszabb erdő:** négy különböző szoba a falu és a tó között: ritkás erdőszél farakással, sűrű, ködös belső rész patakkal és kőhíddal, a megkarmolt fa erdeje, és a tóparti sziklás erdő.
- **Ösvény a dombra:** az egyetlen ösvény a megkarmolt fánál indul. Lamby felfut rajta a mélybe, onnan új helyszínre ér.
- **Az árok:** a dombtetőn az utat egy beszorult szikla zárja el. Ott áll a vakondember, aki papírok nélkül nem kezdhet neki. Kint is lehet beszélgetni.
- **Kontroller:** gépen és Androidon is irányítható vele a játék és a Beállítás. Gyártó szerinti gombjelek, átállítható gombok és billentyűk, holtsáv, rezgés, és betanítás, ha a játék nem ismeri a kontrollert.
- **Próbák:** új ellenőrzések az erdőkre, az árokra és a kontrollerre (`tools/probak`).

## 0.125 – Átnézett pályák, hibajavítások

- **Esőből a boltba:** Lamby két és fél másodperc után, amint megáll, röviden megrázza magát, és szétszórja a vizet a padlón.
- **Ereszcsatornák:** a házaknak elöl csak az egyik sarkán fut le cső; kettő a széles bolton maradt.
- **Egymásba csúszó tárgyak:** az utcai lámpák nem állnak bele az ereszekbe, a tetőablakok tövét bádogszegély takarja, a menedékház drótkötele nem megy át a korláton és az útjelzőn, a zászlaja nem ér a tetőbe.
- **Valósághűbb részletek:** az erdő két földlépcsőjének oldala kövekből van, a hegycsúcs sziklája havas.
- **Bolt:** ha belépéskor nyomva tartottad az irányt, Lamby azonnal kiment, vagy oldalra a falon át kicsúszott. Már bent marad.
- **Mozgás:** ha leugrasz egy platformról és rögtön visszaugrasz alulról, újra megtart. Alatta, talajt érve azonnal lehet guggolni és ugrani.
- **Ajtók:** a félbemaradt Dash, guggolás vagy ugrás nem folytatódik be- és kilépés után. Pályaváltáskor a kamera elengedi az épp olvasott táblát.
- **Beállítás:** betöltés, önbeállítás és mérés közben nem nyílik ki, így nem rontja el az eredményt.
- **Próbák:** 566 önműködő ellenőrzés mozgásra, harcra, vízre, boltra, átjárókra és menüre: `tools/probak/futtat.sh`.
- **Erdei táblák:** nyelvváltás után nem maradnak ott a régi nyelv betűi az új felirat alatt.

## 0.124 – Rendes tető az óratoronyra

- **Óratorony:** a görbe, kalapszerű tető helyett négyoldalú, meredek toronysisak, ugyanabban a lila színben: soronként eltolt zsindelyek, élcserepek a sarkokon, a csúcsán rézgomb és tüske.

## 0.123 – Előre betöltött pályák, önbeállítás, valósághű felhők

- **Nincs akadás pályaváltáskor:** induláskor minden pálya egyszerre, külön szálakon épül meg, és a shaderek is ekkor fordulnak le. Belépni egy pályára 1,1 mp helyett 0,02 mp. Ha a gép lassabb, közben a futó Lamby látszik fekete háttéren; gyors gépen ez kimarad.
- **Önbeállítás:** az első indításkor megméri a gépet az erdőben, esőben, és ahhoz választ felbontást, árnyékot és élsimítást, hogy legalább 45 FPS meglegyen. Később a Beállítás, Teljesítmény fülön újra elindítható. Gyengébb gépekre visszakerült a 720p.
- **Felhők:** térben kiszámolt gomolyfelhők, a napszak színeivel; esőben tömött, szürke felhőzet.
- **Raytracing telefonon:** a tónál jóval kevesebb adatot mozgat, és akkor is bekapcsolva marad, ha átfutsz a tóhoz.
- **Számítógépen több beállítás:** árnyékok, élsimítás, VSync, monitor, külön zenehangerő, némítás a háttérben.
- **Kijelzőmódok:** a dedikált mód pontosan akkora, mint a teljes képernyő, és ha az egér a kép alján marad, előjön a tálca. Az ablakos mód nagy ablakban nyílik, és megjegyzi a méretét és a helyét.
- **Mérőgomb** (Teljesítmény fül): sorban kikapcsol mindent, és kiírja, mi mennyi időt visz el egy képből.
- A mérések, a bevált és be nem vált próbálkozások: [`docs/TELJESITMENY.md`](docs/TELJESITMENY.md).

## 0.122 – Androidon nem ragad be alacsony FPS-re

- **Képütemezés Androidon:** eddig egy lassabb pillanat (eső, sok fa) után a rendszer 40 vagy 30 FPS-re állította a játékot, és ott is hagyta, amíg jókora tartaléka nem lett a videókártyának. Mostantól mindig a beállított FPS-t célozza, és magától visszaáll.
- Ha kilépsz a játékból és visszajössz, a beállított FPS-limit pontosan megmarad.

## 0.121 – 1080p, 1440p, 2160p, és kevesebb egymásra rajzolás

- **Felbontás:** 1080p, 1440p vagy 2160p. A térbeli kép tényleg ennyi soros, akkor is, ha a kijelző kisebb (olyankor simábbak az élek). A teljes FPS-mérő ki is írja a kép méretét.
- **Távoli fenyők:** a tömör belsejük átlátszóság nélkül rajzolódik, így eltakarja a mögötte állókat, és azokat a videókártya ki se színezi. Csak a szélük átlátszó.
- **Talaj és ég:** a foltok egy kis zajrajzból jönnek, nem képpontonként számolódnak. A színek átszámolása Vulkanon hatványozás nélkül megy, legfeljebb fél árnyalatnyi eltéréssel.

## 0.120 – Harmadannyi háromszög

- **Erdő: 2,46 millió helyett 0,70 millió, város: 1,61 helyett 0,61, tó: 1,87 helyett 0,78 millió háromszög** (a 0.118-hoz mérve), ugyanazzal a látvánnyal.
- **Fenyők:** a távoliak lapra rajzolva állnak, a mostani részletes fákról készült képpel, fánként 2-3 ezer helyett 6 háromszögből. A közelieknek kimaradnak a hátsó, takarásban lévő ágai.
- **Házak és tárgyak:** ami sosem fordul a kamera felé, ki sem kerül a pályára. Az árnyékhoz egyszerűbb formák mennek, cserepek és apróságok nélkül. Az ereszcsövek, a zöldségek és az utcakövek kevesebb lapból állnak.

## 0.119 – Teljes mérő, kevesebb poligon, Android

- **Androidra is letölthető** ([Lamby.apk](letoltes/Lamby.apk)). A vissza gomb a Beállításokat nyitja, a kép mindkét fekvő irányba elfordul, a hangok és betűk forrása a Névjegy fülön olvasható.
- **Teljes FPS-mérő** (Beállítás, Teljesítmény): a videókártya és a processzor terhelése, a dolgozó szálak, a játék és a gép memóriája, a videómemória, a rajzhívások és a háromszögek száma. Androidon az akku hőfoka is, és hogy a rendszer lassít-e a meleg miatt.
- **Negyedével kevesebb háromszög a városban** (1,60 millió helyett 1,21), ugyanazzal a képpel: a képernyőn kívüli részek már nem rajzolódnak ki, a távoli fenyők ágai kevesebb darabból állnak, és az egyforma sarokpontok összevonva kerülnek a videókártyára.
- **HD felbontás** is választható gyengébb telefonokra.

## 0.117 – A bolt zenéje térben

- **A bolt zenéje mostantól körülvesz:** a hangszerek helyét PreasePow állította be a Térfaragóban. Tizenkettő egyszerre több helyről szól, a szaxofon, a trombita, a marimba és a dob fölülről is. Fejhallgatóval az igazi.
- A hossza (2:40), a hangereje (-16 LUFS) és az ütemezése nem változott, így a kovács továbbra is a zenére kalapál.
- A letölthető csomagok (Windows, Linux, deb) is a 0.117-ből valók.
- Fent van a beállítás is ([projektfájl](tools/shop_music/A_bolt_zeneje.terfarago), a Térfaragóban nyitható meg), a [térbeli](docs/media/zene_verziok/bolt_v15_terben.mp3), a [sima](docs/media/zene_verziok/bolt_v14_sima.mp3) és az [előző](docs/media/zene_verziok/bolt_v13.mp3) változat. Szaxofonhangok: MTG, CC BY 4.0.

## Térfaragó 1.3 – saját repó, MIDI, auto balansz, festés a buborékon

- **Saját repóba költözött:** [PreasePow/terfarago-letolto](https://github.com/PreasePow/terfarago-letolto), letöltőgombokkal. Az újabb változatok bejegyzései már oda kerülnek.
- **MIDI betöltése:** minden hangszer külön sáv lesz, 35 beépített hangszerrel. Bármelyiket ki lehet cserélni másikra.
- **MIDI kimentése:** ami MIDI-ből jött, és a bolt zenéje, pontos kotta. A többi felvételt hallás után írja le (Basic Pitch modell, a gépen fut). Egy hangszernél nagyjából jó, sűrű zenénél sokat téved, a tubát alig ismeri fel.
- **Auto balansz:** megadod, hány legyen egy hangból (1–16), és a program egyensúlyban elrendezi. Csúszkával állítható a szélessége, a távolsága, a buborékban a magassága is.
- **Festés a buborék falára:** zölddel, hol szóljon, pirossal, hol tűnjön el.
- **Csapat szétszedése:** hosszan nyomva egy × jelenik meg mellette.
- **Hangerő és Erősség** minden sávnál legfelül. Az Erősség teltebbé teszi a hangot, de nem hangosabbá.
- **Akadozás javítva:** sok helyről szóló hangnál közös, virtuális hangfalak szólnak. 15 hangszer × 16 hely számolása ötöd annyi idő.
- **Javítva:** az export ritkán elindult, de 0%-on megállt; most magától újrakezdi. Gyors rajzolás vagy húzás után a program néha nem vette észre a következő koppintást.

## Térfaragó 1.2 – szétszedés, fülek, Play Áruház

- **Szétszedés:** egy kész zenét énekre és zenére, vagy énekre, dobra, basszusra és a többi hangszerre bont. A gépen fut, net nélkül. Az ének tiszta, a dob és a basszus közelítés.
- **Nagyobb középső rész:** a sávok, a beállítások és az idővonal füleken húzhatók ki és be. Telefonon a korong több mint kétszer akkora, mint eddig.
- **Mindig fekve fut,** akkor is, ha a telefont állva tartod.
- **Buborék:** az ujjaddal együtt fordul (eddig fordítva ment), és nincs rajta ablaktükröződés.
- **A korongon** csak akkor mozdul a hangszer, ha az ujjad a körön van.
- **Android:** a gombok kikerülik a kamera kivágását, és a billentyűzet nem takarja el, amit írsz. A felhőbe készülő mentésből kimaradnak a program adatai, így az API-kulcs is.
- **Android Studio-projekt** a Play Áruházhoz ([adatvédelem](tools/terfarago/ADATVEDELEM.md)).

## Térfaragó 1.1 – buborék, projektek, összegyúrás

- **Új név és új kinézet** ([buborék](tools/terfarago/buborek.png), [felülnézet](tools/terfarago/felulrol.png), [leírás](https://github.com/PreasePow/terfarago-letolto)): a Körhangból Térfaragó lett. Olyan, mint egy hangtechnikai pult, nyomógombokkal, tolópotméterekkel és két sötét képernyővel. Középen egy kapucnis pulcsis, fejhallgatós srác áll.
- **Buborék:** forgatható 3D nézet. A hangszereket a buborék falán lehet húzni, így fölé és alá is kerülhetnek. A kör megdönthető, a pontok között és kóborolva is a buborék falán mehetnek.
- **Több helyen egyszerre** (legfeljebb nyolc) és **csapatok:** a csapat tagjai egy helyről szólnak és együtt mozognak.
- **Kép, név és szín** minden sávhoz, saját fotó is. A fájl nevéből felismeri a hangszert, és szól, ha nem sikerült.
- **Összegyúrás:** két vagy akár több száz hangfájlból egy, áttűnéssel vagy egyszerre.
- **Projektek, importálás, exportálás:** kész zene, minden sáv külön, vagy az egész projekt egy fájlban. Androidon tovább is küldhető, és más alkalmazásból is lehet ide hangot küldeni.
- **Saját API-kulcs** a Claude-segítőhöz a Menüben.
- **Javítva:** az új hangok nem egymás tetejére kerülnek, és ha betöltés közben zárod be, nem vész el semmi.

## Körhang 1.0 – térhatású zenekeverő
- **Külön program a zenékhez** ([kép](tools/terfarago/felulrol.png), [leírás](https://github.com/PreasePow/terfarago-letolto)): egy emberi alak köré lehet tenni a hangszereket, és megadni, hogyan mozogjanak körülötte. Windowsra, Androidra és böngészőbe. A játékba nem kerül bele.
- A számolást végző magja **Blood** nyelven készült.

## 0.116 – A bolt zenéjének masterelése, és ami még kimaradt
- **A bolt zenéjének masterelése a [Térfaragóban](https://github.com/PreasePow/terfarago-letolto) készült:** a végső hangereje és a csúcsvédelme. A fájl most már magában is -16 LUFS, a játéknak nem kell halkítania. Ugyanúgy szól, mint eddig: a hossza és a hurokpontja azonos, a hangszíne legfeljebb 0,24 dB-lel tér el. Előállítása: [`tools/shop_music/master.py`](tools/shop_music/master.py).
- **Üllő** ([játék](docs/tervek/ullo_jatek/)): egygombos ritmusjáték böngészőbe, a kovács a bolt zenéjére kalapál. A nagy játékba nincs bekötve.
- **A bolt három első terve forgatható 3D-ben** ([oldal](docs/tervek/bolt_belseje_harom_terv/)). Eddig csak a képük volt fent.
- **Feltöltve, ami kimaradt:** [a bolt zenéje MP3-ban](docs/media/bolt_zene.mp3), [videó arról, hogyan mérem a zenét](docs/media/igy_merem_a_zenet.mp4), [a plüss Lamby videója](docs/media/v0.48_pluss.mp4), a bolt kívülről [nappal](docs/media/bolt_kivulrol_nappal.jpg) és [este](docs/media/bolt_kivulrol_este.jpg), és a harci zenének [az a változata](docs/media/zene_verziok/boss_v12_jatekban.mp3), ami elsőként került a játék mappájába.
- **Régi csomagok:** a 0.57 óta kiadott [összes letölthető változat](letoltes/regi/README.md) egy listában.
- A letölthető csomagok a 0.115-ből valók, mert a játékban hallani nem lehet különbséget.

## 0.115 – Bent is fut, és nincs két egyforma lépés
- **A boltban Lamby ugyanúgy fut, mint kint** ([videó](docs/media/v0.115_futas.mp4), [kép](docs/media/v0.115_futas.jpg)): ugyanaz a sebesség, ugyanaz a mozdulat. Eddig fele olyan gyorsan ment, ezért csak félig futott, és közben csúszott a lába: a megtett út felét. Most kint is, bent is csak a tizedét.
- **Bent is lobog a sála:** eddig a szoba mozgatta, a sál viszont nem tudott róla, ezért csak lógott.
- **Minden lépése más egy kicsit**, kint is: hol hosszabb, hol magasabbra lendül, és az üteme sem egyforma. Az egyik oldalával állandóan egy hajszállal nagyobbat lép, és néha jön egy nagyobb, ruganyosabb lépés.
- **Súlya van:** minden leérő lábnál egy kicsit összenyomódik, és mindig a talajon lévő lába fölé dől.
- Bútornak vagy falnak ferdén futva végigfut mellette, szemből megáll, de nem csoszog.
- Oldalra futva kicsit a néző felé fordítja a fejét, hogy látsszon az arca.
- **Letölthető csomagok** Windowsra és Linuxra a 0.115-ből.

## 0.114 – Be lehet menni a boltba
- **A bolt belseje** ([kép](docs/media/v0.114_bolt.jpg), [videó](docs/media/v0.114_bolt.mp4)): elöl az eladónő a pultnál, a fiókos fal előtt, a boltív mögött a férje, a dagi kovács, aki a bolt zenéjének ütemére kalapál. Beljebb szőttes szőnyeg, pad a falnál, zöldséges ládák, kohó lobogó tűzzel.
- **Bent más a nézet:** ferdén, fölülről látszik a szoba, a kamera közelről követi Lambyt, és a padlón minden irányba járhat. Bent maga a 3D-s modell áll a szobában, nem a képe: rá is esik a tűz fénye, és valódi árnyéka van.
- **Beszélgetés:** Lamby magától odamegy a szereplőhöz, az pedig ránéz. A kovács addig leteszi a kalapácsot. A mondatok még próbaszövegek.
- **A bolt zenéje végre szól**, -16 LUFS hangosan, beszélgetés közben halkabban. Ha esik, bentről csak tompán hallatszik.
- **A gomb ott van, ahol a dolga:** a tábla, az ajtó vagy a szereplő fölött lebeg, és rá van írva, mit lehet tenni. Számítógépen egy E billentyű látszik rajta.
- **FPS-mérő:** a részletes változat kiírja a processzor és a videókártya nevét.
- **Számítógépen** nincs többé Beállítás gomb a kép tetején, az Esc nyitja.
- **Letölthető csomagok** Windowsra és Linuxra a 0.114-ből.

## 0.113 – Zenekar a bolt zenéjéhez, halkabb seprű
- **Egy 13 tagú zenekar játssza el a bolt zenéjét** ([kép](docs/media/zenekar/zenekar_v01.jpg), [51 másodperces részlet](docs/media/zenekar/zenekar_v01_reszlet.mp4)). Minden mozdulat a zene valódi hangjaiból jön. Külön projekt (`tools/zenekar/`), a játékba nem kerül bele.
- **A bolt zenéje:** a seprűs dob két lépésben halkabb lett ([11.](docs/media/zene_verziok/bolt_v11.mp3), [12. változat](docs/media/zene_verziok/bolt_v12.mp3)), minden más hang ugyanaz maradt. Az `assets/audio/music/bolt.ogg` is a 12. változat.
- **Kódtérkép:** a [`docs/KODTERKEP.md`](docs/KODTERKEP.md) megmutatja, melyik fájlban és hányadik sorban van egy-egy függvény. A `tools/terkep.py` írja.

## 0.112 – Ami eddig kimaradt
- **A bolt zenéje kész**, a játékban használható formában is: `assets/audio/music/bolt.ogg`. Magától ismétlődik. Még nincs bekötve, mert a bolt sincs meg.
- Hangpróbák és kivágott részletek a [zeneváltozatok](docs/media/zene_verziok/README.md) között: seprűs dob, mély fúvósok, vékony hangszerek, a durbincs zenéjének szaxofonja és trombitája.
- Kimaradt képek: [Lamby 0.19-től 0.26-ig](docs/media/v0.19-0.26_osszehasonlitas.png), [drótváz](docs/media/v0.58_drotvaz.png), [a három letöltőgomb](docs/media/v0.73_gombok.png).
- Az első windowsos csomag (0.57) archívumként: `letoltes/regi/`.
- A projekt legelső beállító szkriptje: `tools/setup_ai_stack.sh`.
- `tools/shop_music/ellenorzes.py`: ezzel mértük a zenét változatról változatra.
- A letölthető csomagok a 0.94-esek. A játék azóta nem változott, csak a zenék, és azok még nincsenek bekötve.

## 0.111 – A bolt zenéje: a vége is a fő dallam
- 2:19 után nincs új dallam. Visszatér az 1:18-as futam a közös lecsapással, aztán a dallam elejét egymás után mondja el a klarinét, a szaxofon és a kontrafagott, az eredeti hangnemben és kísérettel.
- [Meghallgatom](docs/media/zene_verziok/bolt_v10.mp3).

## 0.110 – A bolt zenéje: átnyúló trombita, új befejezés
- A trombita minden hangja szünet nélkül, egyenletes erővel nyúlik át a következőbe. Megszűnt a hosszú, szirénaszerű csúszás 1:47-nél.
- 2:19-től új befejezés: a dallam ugyanabban a ritmusban lefelé lép, a trombita egyedül megismétli, aztán egyenként búcsúznak a hangszerek.
- [Meghallgatom](docs/media/zene_verziok/bolt_v09.mp3).

## 0.109 – A bolt zenéje: nyújtott trombita
- A trombita húzott hangon szól: minden hang átcsúszik a következőbe, a hosszúakba lassabban. A dallama és a pattogós ritmusa ugyanaz maradt, és a többi hangszer sem változott.
- [Meghallgatom](docs/media/zene_verziok/bolt_v08.mp3).

## 0.108 – A bolt zenéje: követhető dallam, csendes vég
- 1:37 után új folytatás: egyszerre mindig egy hangszer viszi a dallamot. Középrész trombitán, aztán visszatér a szaxofon dallama, végül az egész zenekar egy hanggal feljebb. 1:37-ig semmi nem változott.
- A végén nincs taps: a zene elcsendesül, pár másodpercre elnémul, és elölről kezdhető.
- [Meghallgatom](docs/media/zene_verziok/bolt_v07.mp3), [mi működik benne, és miért](docs/BOLT_ZENE.md#mi-működik-benne-és-miért).

## 0.107 – A bolt zenéje: a szaxofon dallama megy végig
- Az 1:06-kor megszólaló szaxofondallam a zene végéig játszik tovább, négy játékos alakban: pattogva, kézről kézre adva, szólóban, végül az egész zenekarral.
- A két rész között nincs többé szünet, és a tuba sokkal mélyebbre megy a szaxofon alatt. Az eleje változatlan.
- [Meghallgatom](docs/media/zene_verziok/bolt_v06.mp3), [leírás](docs/BOLT_ZENE.md).

## 0.106 – Szaxofonszóló a bolt zenéjében
- 1:22-nél megáll a zenekar, és a szaxofon tizenhat ütemes szólóba kezd: egy háromhangos ötletből indul, sok levegővel, aztán egyre feljebb és sűrűbben játszik a csúcsig. Az előtte lévő rész hangról hangra ugyanaz maradt.
- [Meghallgatom](docs/media/zene_verziok/bolt_v05.mp3), [leírás](docs/BOLT_ZENE.md).

## 0.105 – A bolt zenéje: minden lépcsőfokon új dallam
- Újraírt zene: gyorsabb (124 BPM), rövidebb (2:20), és a mélyek rögtön az elején jönnek. Mindig más hangszer mászik fel a saját dallamával, aztán leesik, és jön a következő.
- A végén kiderül, hogy a dallamok egyszerre is összeillenek, aztán az egész zenekar legurul a lépcsőn.
- Új hangszerek: harsona, marimba, klarinét, pengetett hegedű, nagydob, fadob, üllő.
- [Meghallgatom](docs/media/zene_verziok/bolt_v04.mp3), [leírás](docs/BOLT_ZENE.md).

## 0.104 – A bolt zenéje lépcsősen, mint egy koncert
- A zenekar tagjai egymás után lépnek be: tuba, kontrafagott, pengetett nagybőgő, zongora és dob, szaxofon, trombita. A végén fentről lefelé szállnak le, utoljára a tuba.
- Két új mély fúvós, valódi felvételekből: tuba és kontrafagott. A csendekben ők búgnak, a csúcson ők felelnek a riffre.
- Élőbb hangzás: emberien ingadozó tempó, közös terem, lélegzetvétel, taps.
- [Meghallgatom](docs/media/zene_verziok/bolt_v03.mp3), [csak a lépcső](docs/media/zene_verziok/bolt_v03_lepcso.mp3), [leírás](docs/BOLT_ZENE.md).

## 0.103 – A bolt zenéje igazi jazzfelépítéssel
- Hosszabb és változatosabb: előjáték, téma, középrész, zongoraszóló, nagybőgőszóló, felelgetés, csúcs. Közben kétszer megáll a zenekar, és csak a bolt faliórája ketyeg.
- A pengetett nagybőgő főszerepet kapott, a hangszerek időzítése és kísérete pedig a jazz-zenészek mért szokásait követi ([mit tanultunk](docs/BOLT_ZENE.md#amit-a-profiktól-tanultunk)).
- [Meghallgatom](docs/media/zene_verziok/bolt_v02.mp3), [csak a nagybőgő](docs/media/zene_verziok/bolt_v02_nagybogo.mp3).

## 0.102 – A bolt zenéje, első próba
- Lusta, meleg szving nagybőgővel, seprűs dobbal, puha zongorával, tompított trombitával és szaxofonnal. A játékban még nem szól, mert a bolt sincs kész.
- A bolt saját hangja egy megnyújtott, felhullámzó cintányér, ami lassan csúszva az akkordokkal együtt énekel.
- [Meghallgatom](docs/media/zene_verziok/bolt_v01.mp3), [csak a cintányér](docs/media/zene_verziok/bolt_v01_csak_cintanyer.mp3), [leírás](docs/BOLT_ZENE.md).

## 0.101 – Új szaxofonszóló, valódi szaxofon hangjával
- A szaxofon és a háttértrombita már nem gépi hang, hanem valódi hangszer egyenként felvett hangjaiból szól. A készítők és a licencek: [`tools/boss_music/mintak`](tools/boss_music/mintak/README.md).
- A szóló is új: énekelhető téma kevesebb hanggal, köztük levegővel. Négy kör, mindig egy kicsit másképp, és egyetlen nagy csúcs (1:04).
- [Meghallgatom](docs/media/boss_durbincs.mp3), [bevezetővel](docs/media/boss_durbincs_intro.mp3).

## 0.100 – Merészebb szaxofonszóló
- A szóló továbbra is a nyitó témából indul, de körről körre vadabb: felrántott és lezuhanó hangok, morgás, oktávugrások, egy mély böffenés, a végén a futam dupla tempóban.
- Ahol a szaxofon nagyon magasra megy, ott a háttértrombita alá húzódik.
- [Meghallgatom](docs/media/zene_verziok/boss_v24.mp3).

## 0.99 – A szaxofon a zene elejének témáját fújja
- A mély részben a szaxofon szólója a hegedű nyitó témája, ugyanazzal a ritmussal és ívvel, a mély rész akkordjaira igazítva. Négyszer jön vissza, a negyediknél a legmagasabban.
- A szüneteit a háttértrombita csúszásai töltik ki.
- [Meghallgatom](docs/media/zene_verziok/boss_v23.mp3).

## 0.98 – A trombita végig szól, és a csúcsokon kinyílik
- A mély részben a háttértrombita már nem hallgat el: elejétől a végéig szól, halkan. A szaxofon három drámai magas hangjánál (0:53, 0:54, 1:05) nekifutva felerősödik, aztán visszahúzódik.
- [Meghallgatom](docs/media/zene_verziok/boss_v22.mp3).

## 0.97 – A trombita halk háttér lett
- A mély részben a trombita már nem kíséri hangról hangra a szaxofont, hanem halk, távoli aláfestés: saját, lassú dallama van, és csak akkor vált hangot, amikor a szaxofon kitart vagy levegőt vesz.
- [Meghallgatom](docs/media/zene_verziok/boss_v21.mp3).

## 0.96 – A trombita a szaxofon párja
- A trombita a szaxofonnal együtt vesz levegőt, és vele egyszerre érkezik meg minden hosszú hangra, terccel fölötte, a második körben szélesebben, főleg szexttel. Amíg a szaxofon fut, ő megnyúlva csúszik a következő hangig.
- [Meghallgatom](docs/media/zene_verziok/boss_v20.mp3).

## 0.95 – Nyújtott trombita a durbincs zenéjében
- A mély részben trombita tartja a hosszú hangokat, és lassan, megnyúlva csúszik át egyikből a másikba. Alatta fut a szaxofon.
- [Meghallgatom](docs/media/zene_verziok/boss_v19.mp3), [szaxofon nélkül](docs/media/zene_verziok/boss_v19_csak_trombita.mp3).

## 0.94 – Durbincs zenéje: lábdob és tenorszaxofon
- Erős, hangolt lábdob minden negyeden, a többi hangszer az ütéseknél egy pillanatra hátralép.
- A mély részben füstös tenorszaxofon fújja a dúdolt dallamot a vonósok fölött, díszítve, pontosan a dobra.
- A korábbi próbák is megvannak: a [13-as](docs/media/zene_verziok/boss_v13.mp3) változatban a szaxofon még a szintis részben szól, a [14-esben](docs/media/zene_verziok/boss_v14.mp3) fényesebb hangú altszaxofon van a mély részben, a [15-ösben](docs/media/zene_verziok/boss_v15.mp3) a tenor ugyanezt fele ilyen gyorsan játssza, a [16-osban](docs/media/zene_verziok/boss_v16.mp3) másik dallamot.
- A letölthető csomagok (zip, tar.gz, deb) ezt a változatot tartalmazzák, a zene viszont még nincs bekötve a játékba.
- [Meghallgatom](docs/media/zene_verziok/boss_v18.mp3). A MIDI-fájlokban is benne vannak az új hangszerek.

## 0.93 – Ereszcsatornák és vizes Lamby
- A házakon ereszcsatorna és ejtőcső van. Esőben a tetőn lefut a víz, a cső végén kifolyik egy vájt kőlapra, fröccsen, és elfolyik a földön. Közelről hallani is, és eső után még csordogál egy darabig.
- Lamby megázik: az esőben lassan, a vízben azonnal. A bundája tincsekbe tapad, a ruhája sötétebb és csillog, csöpög róla a víz. A partra érve megrázza magát, aztán lassan megszárad.
- A pöttyös célzóvonal a szablyánál eltűnt, csak a varázslatnál látszik.
- Lamby csak 30 másodperc várakozás után kezd játszani a fülével vagy ábrándozni, és két ilyen között is ugyanennyi telik el.
- [Eresz](docs/media/v0.93_eresz.jpg), [vizes Lamby](docs/media/v0.93_vizes_lamby.jpg).

## 0.92 – Tyúkok sorban
- Este egyenként, sorban mennek be az ólba, reggel ugyanígy jönnek ki. Éjjel néha az egyik kidugja a fejét.
- Tíz különböző tyúkhang van, közelebb az igazihoz (`tools/tyuk_hangok.py`). Az ól rámpája egyenesen áll.
- [Képek](docs/media/v0.92_tyukok.jpg).

## 0.91 – Eső, szél és fizikás ruhaszárító
- Igazi eső: dőlt csíkokban hulló cseppek, becsapódások a földön és a tavon, borult ég, nedves talaj, saját hanggal. Magától jön és megy.
- A szél esőben a legerősebb, este gyengébb, nappal a leggyengébb. A füst, a fű, a vitorla és a ruhák is ehhez igazodnak.
- A kiteregetett ruha valódi anyagként leng, és a kötél is vele mozog.
- A városból eltűntek a lebegő fehér szemek, amik pattogó esőnek látszottak.
- [Eső](docs/media/v0.91_eso.jpg), [ruhaszárító](docs/media/v0.91_ruhak.jpg).

## 0.90 – A falu rendbe téve
- Fű, bokor és kő nem lóg már házba, falba vagy a levegőbe. A házak vízszintesre egyengetett telken állnak, egyiket sem takarja be a föld.
- Tetők: félköríves kúpcserepek a gerincen, helyükön ülő tetőablakok és kémények. Az erkélyeket könyökfák tartják és körbefut a korlátjuk, a virágládák konzolon állnak.
- Új kút tekerővel, kötéllel és igazi vödörrel, új ládák, lámpák betontalpon, méhes öt kaptárral és mézesasztallal, új kapuszárnyak.
- A hordók, a lámpák és a kövek nincsenek útban. Az utolsó ház ajtaja magasabb lett, a szélmalomnak talapzata és bejárata van.
- [Házak](docs/media/v0.90_hazak.jpg), [kút, méhes, ládák](docs/media/v0.90_reszletek.jpg).

## 0.89 – FPS-mérő
- Beállítás → Teljesítmény → FPS-mérő: Ki, Egyszerű vagy Részletes. Alapból ki van kapcsolva, a választást megjegyzi.
- Az egyszerű csak az FPS-t mutatja. A részletes a képidőt, a leglassabb 1% képkocka FPS-ét, a videókártya idejét (ahol a meghajtó méri) és a képidő grafikonját is.
- Zöld 55 FPS-től, sárga 30-tól, alatta piros. A bal felső sarokban van, a sávok alatt, és nem fogja el az érintést.
- [Kép](docs/media/v0.89_fps_mero.jpg) (próbaterheléssel, a számok nem egy készülék eredményei).

## 0.88 – Lankás mező az erdő lépcsőinél
- Az erdő lépcsőinél a mező elöl lankásan megy át egyik szintből a másikba, eltűnt az éles, függőleges fűperem.
- A letölthető csomagok (zip, tar.gz, deb) már ezt a változatot tartalmazzák.
- Videó a világról, hanggal: [város és erdő](docs/media/lamby_teszt-32_1_varos_erdo.mp4), [tó, hegy, este](docs/media/lamby_teszt-32_2_to_hegy_este.mp4).

## 0.87 – Magyar és angol nyelv
- Új fül: Beállítás → Nyelv, Magyar vagy English. Azonnal átvált, nem kell újraindítani.
- A gombok, a beállítások, a billentyűsúgó és a világ feliratai (bolt, menedékház, erdei tábla) is váltanak. Az erdei tábla domború betűit ilyenkor újrafaragja a játék.
- Első induláskor a készülék nyelvét követi: magyar rendszeren magyar, máshol angol.
- Magyarul a HEAL, a JUMP, az ATTACK és a SHIELD felirat is magyar lett: GYÓGYÍTÁS, UGRÁS, TÁMADÁS, PAJZS.
- A számítógépes billentyűsor már nem lóg rá a nyitott beállításokra.
- A letölthető Windows- és Linux-csomagok (zip, tar.gz, deb) is a 0.87-et tartalmazzák, hangokkal együtt. A Linux-csomagot a készítője (`tools/windows/build.sh`) próbaindítással ellenőrzi.
- [Képek](docs/media/v0.87_nyelv.jpg).

## 0.86 – Kidolgozott tópart, természetesebb fák, jobban látszó Lamby
- A tó túlpartján fű, nád, kövek és tavirózsák vannak, a talajnak, a sziklának és a gyepnek saját felülete van (`tools/feluletek.py`).
- A fenyők szabálytalanabbak: ötféle alak, finomabb tűlevelek, nem egyforma ágak.
- Lamby vastagabb körvonalat és a nap felőli oldalán világos szélfényt kapott, este pedig kevésbé sötétedik be, hogy mindig elsőre meglegyen a képen.
- [Képek](docs/media/v0.86_topart.jpg), [Lamby előtte és utána](docs/media/v0.86_lamby_elotte_utana.jpg).

## 0.85 – Raytracing a beállításokban
- Új kapcsoló: Beállítás → Grafika → Raytracing (alapból ki van kapcsolva).
- Bekapcsolva a tó vize sugárkövetéssel tükröz: a túlpart, a fák, a nád, a hegy és a rönkök képe a hullámokkal együtt remeg benne, nappal és éjjel is.
- Shaderben számolódik, ezért nem kell hozzá RTX-es videókártya. Csak az tükröződik, ami a képernyőn látszik.
- [Képek: nélküle és vele](docs/media/v0.85_raytracing.jpg), [nappal, este, erdő, alkonyat](docs/media/v0.85_hangulatok.jpg).

## 0.84 – Olvasható mesetábla az erdőben
- Az erdei táblák vastag, domború deszkából vannak, valódi 3D-s erezettel, csomókkal és kiemelkedő mesebetűkkel: „Earon völgyéből kifele”.
- A tábla közelében megjelenik az OLVASÁS gomb (számítógépen E is). A kamera ráközelít, Lamby közben elhalványul. Ugyanaz a gomb visz vissza, és elindulva is visszaáll.
- Saját mesebetű (`assets/fonts/EaronMese.ttf`), a szabad Milonga betűből vastagítva (`tools/mesebetu.py`).
- [Kép](docs/media/v0.84_tabla.jpg).

## 0.83 – Nincs két egyforma ház, és él a tyúkudvar
- A házak részekből állnak össze: magasított kőalap lépcsővel, kiugró emelet, tornác, kerek torony, oldalszárny, erkély, előtető, félszer, kőkémény, borostyán, hatféle favázminta és öt padlás. Két egyforma összeállítás nem lehet.
- A tyúkudvar körbe van kerítve, eltűnt belőle a bokor.
- A tyúkok többet mozognak, néha kotyognak vagy kotkodácsolnak, megijednek, ha Lamby odafut, este pedig bemennek az ólba. A hangjuk is saját készítésű (`tools/tyuk_hangok.py`).
- [Képek](docs/media/v0.83_hazak.jpg).

## 0.82 – Napszakok, üvegablakok, esti fények
- Múlik az idő: nappal, alkonyat, csillagos, holdas éjszaka és hajnal. Az óratorony mutatói a játékidőt mutatják.
- Az ablakok üvege tükröződik: az ég, a felhők és a fenyők képe Lamby mozgásával együtt vándorol rajta, a nap megcsillan, és Lamby halvány tükörképe is látszik.
- Sötétedéskor kigyulladnak az ablakok és az utcai lámpák, házanként máskor alszanak el. A boltban 21 óra után már nem ég a lámpa.
- [Képek](docs/media/v0.82_este.jpg).

## 0.81 – Vakolat, faerezet és igazi cserepek
- A falak vakoltak, a gerendák, ajtók, kerítések és hordók erezetesek, az alapok és a kémények kőből vannak (`tools/feluletek.py`).
- A tetőkön egyenként kirakott, egymásra lapolt hódfarkú cserepek, deszkaszegély és kúpcserepek.
- [Képek](docs/media/v0.81_hazak.jpg).

## 0.80 – Fenyők lelógó hajtások nélkül, leveles bokrok
- A fenyőkről lekerültek a lelógó hajtások: rétegzett, vízszintes ágaik vannak, elágazó oldalágakkal.
- Új, leveles bokrok, egymástól távolabb. Bogyós csak elvétve akad, apró bogyókkal.
- [Képek](docs/media/v0.80_fenyok_bokrok.jpg).

## 0.79 – Valósághű lucfenyők
- A fenyők az igazi lucfenyő felépítését követik: vízszintes ágak felkunkorodó véggel, róluk függönyként lógó hajtások, a felső ágak közt lelógó tobozok.
- A tűlevelek egyenként rajzoltak (`tools/fenyo_ag.py`), a törzsön vékony, pikkelyes kéreg és gyökérfők vannak.
- Az erdő elrendezése nem változott: minden fa, ösvény és virág a helyén maradt.
- [Képek](docs/media/v0.79_fenyok.jpg), [az erdő régi fákkal](docs/media/v0.78_falu_erdo.jpg).

## 0.78 – Élő falu, ösvények, virágok és vízhangok
- A házak mögött domboldalra épült falu, tyúkól kapirgáló tyúkokkal, pajta, szénaboglyák, veteményesek madárijesztővel, szárítókötelek, méhkasok és forgó szélmalom.
- A falut alacsony kőfal veszi körül, az erdő felé nyitott kapuval.
- Ösvények a házak között, az erdőben pedig a fák között a mélybe vezetnek.
- Fű minden zöld részen, a házak mögött is. Hatféle virág, virágzó és bogyós bokrok, a menedékháznál havasi virágok.
- A játék első hangjai: csobbanás, mély víz alatti zúgás, karcsapás és a vízből kiugrás. Mind saját készítésű (`tools/viz_hangok.py`).
- [Képek](docs/media/v0.78_falu_erdo.jpg).

## 0.77 – Város, erdő és átjárók
- Két új pálya: Lamby városa (óratorony, bolt, gyakorlótér) és a fenyves, ahol egy öreg fán még látszik a medve karmolása.
- Átjáró a pályák között: a széléhez érve Lamby magától kifut a képből, a kép fekete körré szűkül, a következő pályán pedig a széléről fut be, miközben a kör kitágul.
- A játék mostantól ezzel a világgal indul telefonon, tableten és számítógépen is. A régi próbapálya (`scenes/player_test.tscn`) megmaradt.
- [Videó](docs/media/v0.77_vilag.mp4), [képek](docs/media/v0.77_varos_erdo.jpg), [a szűkülő kör](docs/media/v0.77_atjaro.jpg).

## 0.76 – Úszás
- Mély vízben Lamby úszni tud, ha akar: ugrás gombbal karcsapás, oldalra húzva tempózik, lehúzva merül. A felszínen lebeg, onnan ki is tud ugrani.
- A fenék közelében magától lábra áll. Ha nem úszik, lassan lesüllyed, és a fenéken jár.
- Úszáshoz elteszi a szablyát. Buborékok, csobbanás és gyűrűk a vízen.
- [Képek](docs/media/v0.76_uszas.jpg).

## 0.75 – 3D-s pálya oldalnézetből
- A tavas pálya valódi 3D-s táj lett, mélységgel, árnyékokkal és párával. A játék továbbra is síkban zajlik: minden pont ott van, ahol eddig.
- A platformok, a part és az akna széle természetes, szabálytalan szikla. Fű, virágok, nád, hínár, gombák, lebegő pollen, a hegyen hóesés.
- Android (Vulkan) és számítógép (OpenGL) alatt ugyanúgy néz ki.
- [Képek](docs/media/v0.75_to_3d.jpg).

## 0.74 – Követő kamera és az első hosszú pálya
- Új jelenet: `scenes/world.tscn`. A kamera (`scripts/follow_camera.gd`) oldalra kicsit előrenéz, ugráskor nem mozog fel-le, zuhanáskor gyorsan követ, és a pálya szélén megáll.
- Tavas pálya (`scripts/rooms/lake_room.gd`): part, úszó rönkök, tómeder, lefelé vezető akna, és egy hatalmas hegy félúton menedékházzal. A hegyre sima ugrással nem lehet feljutni, ahhoz később egy eszköz kell.
- Lamby lejtőn is rendesen áll: a teste és a patái a talajhoz igazodnak.
- Ez a táj még síkban rajzolt, a következő változat már 3D-s.
- [Videó](docs/media/v0.74_kamera.mp4), [képek](docs/media/v0.74_to_rajzolt.jpg), [lába a lejtőn](docs/media/v0.74_lejto.jpg).

## 0.73 – Telepítőcsomag Ubuntura, Debianra és Mintre
- Új: [lamby.deb](https://github.com/PreasePow/lamby-godot4/raw/main/letoltes/lamby.deb). Telepítés után Lamby a menüben van, ikonnal, és a rendszer programkezelőjéből törölhető.
- A főoldalon saját gombot és két parancsot kapott. A játék ugyanaz, mint a 0.62.

## 0.72 – Linuxra tar.gz
- A linuxos csomag zip helyett `tar.gz`, mert Linuxon az a megszokott, és a kicsomagolója mindenhol ott van.
- A parancsok és a letöltőgomb is erre mutat.

## 0.71 – Linuxra három egyszerű paranccsal
- A telepítő fájl helyett három bemásolható parancs van a főoldalon, a letöltőgombok alatt.

## 0.70 – Telepítés Linuxra terminálból
- Új telepítő: `letoltes/lamby-linux.sh` (a 0.71 óta nincs meg). Letölti, ellenőrzi, a menübe teszi, frissíti és törli is a játékot.
- A parancsok a főoldalon vannak, telepítő nélkül is.

## 0.69 – Fekete letöltőgombok halvány krém fénnyel
- A gombok feketék lettek, Lamby felől halvány, meleg krém fény terül szét rajtuk (`ejfel` színezés).
- [Kép](docs/media/v0.69_gombok.png).

## 0.68 – Letöltőgombok csak krémben és feketében
- Lamby arca mögül eltűnt a kék, krémszínű lett.
- A `tools/letoltes_gombok.py` négy színezést tud: `szelek` (ekkor ez került fel), `fekete`, `krem`, `ejfel`.
- [Windows](docs/media/letoltes_windows.png), [Linux](docs/media/letoltes_linux.png), [mind a négy](docs/media/v0.68_gombok.png).

## 0.67 – Fekete átmenet mindkét oldalon
- A letöltőgombok bal széle, Lamby arcánál is feketébe megy át, nem csak a jobb.
- [Windows](docs/media/letoltes_windows.png), [Linux](docs/media/letoltes_linux.png).

## 0.66 – Krémszínű letöltőgombok
- A főoldal piros gombjai krémszínűek lettek, a jobb szélükön fekete átmenettel és letöltésnyíllal.
- [Windows](docs/media/letoltes_windows.png), [Linux](docs/media/letoltes_linux.png), a rajzuk: `tools/letoltes_gombok.py`.

## 0.65 – Kellékek
- Új mappa a régi elemeknek: [kellekek](kellekek/README.md). Elsőként a 0.11-es játék került bele, a régi Lambyvel, önállóan megnyitható projektként.
- A régi `lamby-player-test` ágra már nincs szükség, minden megvan belőle a `main`-ben.

## 0.64 – Letöltőgombok, linuxos változat
- A főoldal tetején külön gomb van a windowsos és a linuxos letöltéshez.
- Új: [Lamby-linux.tar.gz](https://github.com/PreasePow/lamby-godot4/raw/main/letoltes/Lamby-linux.tar.gz), 64 bites Linuxra. A játék ugyanaz, mint a 0.62.

## 0.63 – Frissített leírások
- A teljes repó átnézve. Újraírva a `README.md` és a `STATUS.md`, javítva a többi leírás elavult része.
- A játék nem változott, a windowsos letöltés a 0.62.
- [Friss kép a játékról](docs/media/jatek.png).

## 0.62 – Jobbra és balra ugyanúgy mozog a füle
- A két fül rugója eltérő erősségű volt, ezért jobbra nézve egy kicsit másképp lengett, mint balra. Most a két irány pontos tükörképe egymásnak.
- [Jobbra és balra egymás alatt](docs/media/v0.62_ful_jobbra_balra.png).

## 0.61 – Mozgás varázslás közben
- Töltés közben futhat, ugorhat, guggolhat és Dashelhet is.
- Célzás nélkül arra lő, amerre megy. Célozva a célja felé néz, és ha ellenkező irányba megy, hátrálva fut.
- [Kép](docs/media/v0.61_varazslas.png), [videó](docs/media/v0.61_varazslas.mp4).

## 0.60 – Könnyebb modell
- Lamby 87 ezer helyett 28 ezer háromszögből áll, a kinézete nem változott. A sima részek ritkultak, a tincsek és az élek maradtak.
- A `tools/bake_lamby.gd` elején részenként állítható, mennyi legyen.
- [Előtte és utána](docs/media/v0.60_haromszogek.png), [az eredeti drótváza](docs/media/v0.58_drotvaz.png).

## 0.59 – Nem csúszik el a füle
- Tableten a bal füle rossz helyre hajlott, és fekete folt maradt alatta. A shaderben kétszer szerepelt ugyanaz a név, és ez csak a Vulkan megjelenítőnél akadt össze. Számítógépen, OpenGL-lel nem látszott.
- Mostantól az ellenőrző képek és videók Vulkannal is készülnek.
- [Kép](docs/media/v0.59_ful.png), [régi és új egymás mellett](docs/media/v0.59_ful.mp4).

## 0.58 – Egyszerűbb billentyűk, kijelző a Grafika fülön
- Kikerült a W és a felfelé nyíl, a J, a jobb egérgomb, a görgő és az F11. Ugrás: Szóköz, fegyverváltás: Q.
- A Grafika fülön a kijelző lehet teljes, dedikált (közben a tálca is megnyitható) vagy ablak.
- [Letöltés Windowsra](https://github.com/PreasePow/lamby-godot4/raw/main/letoltes/Lamby-windows.zip).
- [Kijelző](docs/media/v0.58_kijelzo.png), [billentyűk](docs/media/v0.58_iranyitas.png).

## 0.57 – Windowsos változat
- Elkészült az exe, telepítés nélkül indul. A legfrissebb a `letoltes/` mappában van, ez az első a [`letoltes/regi/`](letoltes/regi) mappában.
- Számítógépen billentyűzettel és egérrel irányítható, az érintős gombok csak érintésre jelennek meg.
- A beállításokban számítógépen 165, 240 és 360 fps, ablak vagy teljes képernyő, billentyűsúgó és kilépés is van. Telefonon és tableten semmi nem változott.
- Valódi Windowson még nincs kipróbálva.
- [Kép](docs/media/v0.57_pc.png), [billentyűk](docs/media/v0.57_iranyitas.png).

## 0.56 – Újra nagyot lép
- Visszakerült a korábbi, jól kinyújtott futólépés. Csak az az egy pillanat más, amikor a lábát a teste alatt előrehúzza.
- [Kép](docs/media/v0.56_lepes.png), [0.55 és 0.56, lassítva](docs/media/v0.56_lepes.mp4).
- [30. tesztvideó](docs/media/lamby_teszt-30.mp4): balra a 0.53, jobbra a 0.56, futás, vágás és guggolás.

## 0.55 – Nem pördül át a lába futás közben
- Futás közben a lábfeje a csípője fölé csúszott, ezért eltűnt a testében, és átfordult a térde. Most végig a csípője alatt marad.
- Ebben a változatban kisebbet is lép, a 0.56 ezt visszaállítja.
- [Kép](docs/media/v0.55_lab.png), [régi és új, lassítva](docs/media/v0.55_lab.mp4).

## 0.54 – Nem remeg a keze vágás után
- A szablya és a saját karja lépésenként oda-vissza lökte egymást, ezért vágás után remegett a keze. Most simán megáll, guggolva is.
- A füle és a hátán a hüvely is puhábban tér ki és vissza.
- [Kép](docs/media/v0.54_kez.png), [régi és új, lassítva](docs/media/v0.54_kez.mp4).

## 0.53 – Összefoglaló videó
- [29. tesztvideó](docs/media/lamby_teszt-29.mp4): a 0.47 és 0.51 közötti változások egyben, feliratokkal.

## 0.52 – Simább mozgás 60 fps fölött
- A mozgást továbbra is másodpercenként 60-szor számolja, de a gyorsabb kijelző már a köztes képeket is megkapja. A játék sebessége nem változott.
- Új FPS-limit: 144.
- [Régi és új, lassítva](docs/media/v0.52_sima_mozgas.mp4), [a beállítás képe](docs/media/v0.52_fps_beallitas.png).

## 0.51 – Két kézzel a falnál
- A falnál mindkét kezével támaszkodik, szablyával is.
- A penge ilyenkor a markából lefelé lóg, és kicsit a néző felé dől, hogy ne érjen a földbe.
- [Kép](docs/media/v0.51_fal.png), [videó](docs/media/v0.51_fal.mp4).

## 0.50 – A szablya szilárd tárgy
- A penge és a hüvely kikerüli a fejét, a testét, a karját, a lábát, a farkát és a sálját.
- A füleit a szablya és a keze eltolja, aztán visszalendülnek.
- Guggolva a hüvely lejjebb és laposabban lóg, hogy ne érjen a füléhez.
- Gyors vágásnál és fegyverváltásnál egy-egy képkockára még súrolhatja a fülét vagy a felkarját.
- [Kép](docs/media/v0.50_szablya.png), [videó](docs/media/v0.50_szablya.mp4), [guggolva](docs/media/v0.50_szablya_guggolva.mp4).

## 0.49 – Új gondolatbuborék
- A kis buborékok ívben kanyarodnak a felhőhöz, a plüss középre került.
- A plüsst 3D-ben készült kéz simogatja (`models/pluss/forras/kez.py`). A felhő széle nagyításban is éles.
- [Kép](docs/media/v0.49_gondolatbuborek.png), [videó](docs/media/v0.49_gondolatbuborek.mp4).

## 0.48 – Kötés gézből
- A fekete csík helyett negyedik pánt fut a hajáig, ugyanolyan, mint a másik három.
- Az alsó pánt a füle alatt megy hátra, nem a fülébe.
- A kötés szövött géz, több rétegben, fekete cérnával összevarrva, a játékban és a plüssön is.
- A plüss új képei: [elölről](docs/media/v0.48_pluss.png), [oldalról](docs/media/v0.48_pluss_oldalrol.png), [videón](docs/media/v0.48_pluss.mp4).

## 0.47 – Csak lenéz a lábára
- Várakozás közben nem emeli fel a lábát, csak kicsit előrehajol és lenéz rá.
- [Kép](docs/media/v0.47_lab.png); a videó a 0.49-nél van.

## 0.46 – Összefoglaló videó
- [28. tesztvideó](docs/media/lamby_teszt-28.mp4): a 0.37 és 0.45 közötti változások egyben, feliratokkal.

## 0.45 – Szablya a háta mögül
- A szablya hüvelyben lóg a hátán. Szablyára váltva onnan húzza elő, mágiára váltva visszateszi.
- Támadni közben is azonnal lehet, az animáció nem késlelteti.
- [Kép](docs/media/v0.45_szablya.png), [videó](docs/media/v0.45_szablya.mp4).

## 0.44 – Fal: megtámaszkodás és ellökés
- Ha nekimegy a falnak, ráteszi a kezét.
- Ha ezután elfordul tőle, a kezével ellöki magát, és egy pillanatig gyorsabb. Levegőben is működik, guggolva nem.
- [Kép](docs/media/v0.44_fal.png), [videó](docs/media/v0.44_fal.mp4).

## 0.43 – Nem lóg bele a platformokba
- Platform alatt behúzza a fejét, a haja pedig a platformhoz simul, elhajlik, és kiérve visszarugózik.
- Ha platform alá ugrik, összekuporodik. Ha átugrik rajta, a feje a platform előtt bukik át.
- A füle és a szablyája sem lóg bele a falba, a Dash utóképei a platform mögött maradnak.
- A szablya csóvája továbbra is átér a platformon, mert ott is sebez.
- [Kép](docs/media/v0.43_haj.png), [videó](docs/media/v0.43_haj.mp4).

## 0.42 – Új várakozó animációk
- Ha pár másodpercig nem irányítják, Lamby játszik a fülével, nézegeti a lábát, vagy elábrándozik.
- Ábrándozáskor gondolatbuborék jelenik meg, amelyben a plüssét simogatják.
- Mozgásra, támadásra vagy közeli ellenfélre azonnal abbahagyja.
- [Kép](docs/media/v0.42_varakozas.png), [videó](docs/media/v0.42_varakozas.mp4).

## 0.41 – Plüss Lamby
- Lamby plüssfiguraként, ülve: [elölről](docs/media/v0.41_pluss.png), [oldalról](docs/media/v0.41_pluss_oldalrol.png).
- A forrása: [models/pluss](models/pluss/README.md).

## 0.40 – Guggolva járás
- Ferdén lehúzva guggolva megy, platformon is. Egyenesen lehúzva guggol, platformról leugrik.
- Új guggoló tartás: görnyedt hát, óvatos, lopakodó lépések, a feje szintben marad.
- [Kép](docs/media/v0.40_guggolas.png), [videó](docs/media/v0.40_guggolas.mp4), [27. tesztvideó](docs/media/lamby_teszt-27.mp4).

## 0.39 – Nyomva tartott varázslat
- Az ATTACK sticket nyomva tartva Lamby egy helyben tölti a varázslatot, és közben célozni lehet. Elengedéskor lő.
- A célzást rövid pontsor mutatja. Koppintásra továbbra is arra lő, amerre néz.
- [Kép](docs/media/v0.39_varazslat.png), [videó](docs/media/v0.39_varazslat.mp4).

## 0.38 – A farok színe
- Lamby farka nem fehér, hanem olyan színű, mint a bundája.
- [Kép](docs/media/v0.38_farok.png).

## 0.37 – Fülek beljebb
- A fülek közelebb kerültek a fejéhez, és a túlsó fül hegye is kilátszik a feje mögül.
- A szemkötő pántja körbeér a fején, és nem fut rá a fülére.
- [Kép](docs/media/v0.37_fulek.png), [videó](docs/media/v0.37_fulek.mp4), [26. tesztvideó](docs/media/lamby_teszt-26.mp4) (a fülek és a varázslat első változata).

## 0.36 – Durbincs 3D modellje
- Kész az első boss modellje: tüskés hal, valósághű, szőrös emberi lábakkal ([models/durbincs](models/durbincs/README.md)).
  Még nem mozog, és nincs a játékban.
- Képek: [több nézet](docs/media/durbincs_3d_nezetek.png), [körbeforgó videó](docs/media/durbincs_3d_korbe.mp4).
- A boss zenéje MIDI-ben is megvan (`tools/boss_music/midi/`), és fent vannak a [korábbi zenei változatok](docs/media/zene_verziok/README.md).

## 0.35 – Mozgató joystick, guggolás, új fül- és sálmozgás
- A LEFT és RIGHT gomb helyett mozgató joystick (`ui/move_stick.gd`). Dash: kétszer gyorsan ugyanarra koppintva vagy lökve.
- Lehúzva a földön guggol (alacsonyabb találati terület, guggolva is üt), platformon pedig leugrik alá.
- Az ATTACK stick koppintásra középen marad, és arra üt, amerre Lamby néz; célozni húzással kell.
- A szablya mindenkit sebez, akihez a látható csapás hozzáér, felül és hátul is, de csak azt. A `TODO_SLASH_REACH` megszűnt.
- A fülek nem csapkodnak: puhán lengenek, aztán megnyugszanak. A sál valódi kötélként lóg és lobog.
- Videók: [régi és új mozgás](docs/media/lamby_teszt-24.mp4), [joystick, guggolás, leugrás](docs/media/lamby_teszt-25.mp4).

## 0.34 – TikTok mappa, papucs nélkül
- Új mappa a TikTok videóknak: [marketing/tiktok](marketing/tiktok/README.md).
- Új videó: az első főellenség zenéje, nappal–éjszaka váltással.
- A durbincs nincs papucsban: a leírások javítva, a bevezetőben vizes, mezítlábas lépések szólnak.

## 0.33 – A durbincs bevezetőjének zenéje
- [Meghallgatás](docs/media/boss_durbincs_intro.mp3): nyugodt változat a rövidfilm alá, átvezetéssel a harcba.
- A rövidfilm terve: [docs/BOSS_ZENE.md](docs/BOSS_ZENE.md).

## 0.32 – Hanggyűjtemény
- `assets/audio/`: külön mappa a bossoknak, a szörnyhangoknak és a hangeffekteknek.

## 0.31 – Az első boss zenéje
- [Meghallgatás](docs/media/boss_durbincs.mp3): körbeforgó rész és külön befejezés, térhatással.
- Fájlok, felépítés és a tervezett átmenet: [docs/BOSS_ZENE.md](docs/BOSS_ZENE.md).
- A játék még nem játssza le: boss még nincs.

## 0.30 – Képek és videók
- [23. tesztvideó: vágások, 4K](docs/media/lamby_teszt-23.mp4) (4×-es közelítés; a figura ehhez teljes felbontáson készült)
- [Full HD és 4K összehasonlítás (0.28)](docs/media/fullhd_4k_v0.28.png)
- [Körvonal előtte és utána (0.29)](docs/media/korvonal_v0.29.png)
- [Teljes képernyő 4K-ban](docs/media/kepernyo_4k_v0.29.png)
- [Timelapse a fejlődésről (9:16)](marketing/tiktok/01_lamby_timelapse.mp4)

## 0.29 – Élesebb körvonalak
- A körvonal sötétebb, határozottabb lett.
- A figura képe előszorzott alfával kerül a képernyőre, nincs lágy sötét perem a szélén.

## 0.28 – Full HD és 4K felbontás
- A figura a kijelző tényleges képpontméretéhez igazodva renderelődik (kétszeres mintavétellel).
- A Grafika fülön: Full HD (gyengébb eszközre) vagy 4K (a kijelző felbontásáig, legfeljebb 4K).
- Képfájl-textúra nincs a játékban, a felületeket shader festi, ezért minden méretben élesek.

## 0.27 – Friss minőség-összehasonlító kép
- [Alacsony, közepes és magas figuraminőség a mostani Lambyvel](docs/media/minoseg_v0.27.png)

## 0.26 – Hosszabb szablya, új vágás
- Kb. harmadával hosszabb penge; a hatótáv 64-ről 90 képpontra nőtt (`TODO_SLASH_REACH`).
- Kilendítés a fej mögé, rövid megállás, gyors csapás; a törzs belefordul, a csóva a penge útját követi.
- [Videó](docs/media/lamby_teszt-22.mp4) (a végén lassítva)

## 0.25 – Lentebb tartott szablya
- Csípőmagasságban, hegyével lefelé viszi; csak vágáskor emeli fel.
- [Videó](docs/media/lamby_teszt-21.mp4)

## 0.24 – Igazi futás
- Repülő fázis, hosszabb lépés, rugózás, pumpáló kar. A lépés a megtett úthoz igazodik.
- [Videó](docs/media/lamby_teszt-20.mp4)

## 0.23 – Egyenes fej, térd és könyök
- Futás közben a fej nem bukik előre.
- A lábak térdben, a karok könyökben hajlanak.

## 0.22 – Breaktánc (vicc)
- Saját koreográfia és zene. Csak videó, a játékban nincs benne.
- [Videó](docs/media/lamby_teszt-19.mp4)

## 0.21 – Fülfizika
- A fülek rugón lógnak: futásnál hátracsapódnak, érkezéskor meglendülnek, néha megrándulnak.
- [Videó](docs/media/lamby_teszt-18.mp4) (a végén lassítva)

## 0.20 – Egybeolvasztott felület
- A fej, a törzs, a sál, a kezek és a paták egy-egy sima háló (`assets/lamby/`, sütő script: `tools/bake_lamby.gd`).
- Az arc, a tapasz és a ruha mintáját shader festi a felületre (`shaders/`).
- [Kép](docs/media/kinezet_v0.20.png) (későbbi pózokkal renderelve)

## 0.19 – Új kinézet a rajz alapján
- Lamby a saját rajz alapján: szemtapasz, egyenes vonal száj, piros sál, fekete-szürke sportos ruha.
- Még külön elemekből áll; a 0.20 olvasztja egybe.

## 0.18 – Több FPS-mód
- FPS-limit: 30, 45, 60, 75, 90, 120 vagy nincs.
- [Képen: alacsony, közepes és magas figuraminőség](docs/media/minoseg_v0.18.png)

## 0.17 – Fülek a beállításokban
- Teljes képernyős menü böngészőszerű fülekkel: Hang, Grafika, Teljesítmény.
- [Képek](docs/media/beallitasok_v0.17.png)

## 0.16 – Beállítások
- Beállítás gomb felül középen: hangerő, a figura grafikai minősége, FPS-limit. Nyitva a játék megáll, a választás megmarad.
- [Képernyőkép](docs/media/beallitasok_v0.16.png)

## 0.15 – Csillag nélkül
- Kikerült az induláskori csillag alakú villanás.
- [Videó](docs/media/lamby_teszt-17.mp4) (a végén lassítva)

## 0.14 – Szürke Dash
- Minden Dash-effekt halványszürke és átlátszó.
- [Videó](docs/media/lamby_teszt-16.mp4) (a végén lassítva)

## 0.13 – Látványosabb Dash
- Színes (kékeszöld-lila) utóképek, fénycsík, induló gyűrű csillanással, por a talajon és nyúlás Dash közben. Csak látvány.
- [Videó](docs/media/lamby_teszt-15.mp4) (a végén lassítva)

## 0.12 – Dash
- Duplakoppos Dash irányonként, cooldownnal és rövid pufferrel; levegőben is működik.
- Sebességcsíkok Dash közben. Minden időzítés és sebesség `TODO_` helyőrző.
- [Videó](docs/media/lamby_teszt-14.mp4)

## 0.11 – HUD-elrendezés
- Nagyobb ATTACK stick; JUMP a stick fölött balra, fegyverváltó jobbra.
- A gombcsoport közelebb került a jobb szélhez.
- Négyzetes HEAL gomb, a pajzsjelző alatta.
- Nagy, kerek LEFT / RIGHT gombok.
- [Videó](docs/media/lamby_teszt-13.mp4) · Képek: [JUMP jobbra](docs/media/hud_v0.11a_jump_jobbra.png) · [JUMP fent](docs/media/hud_v0.11b_jump_fent.png) · [kerek gombok](docs/media/hud_v0.11d_kerek_gombok.png) · [végső](docs/media/hud_v0.11_vegso.png)

## 0.10 – Célzás
- ATTACK joystick (`ui/aim_stick.gd`): húzás céloz, elengedés támad.
- Egyetlen SZABLYA / MÁGIA váltógomb a két slot helyett.
- A támadás lenyomás helyett elengedéskor indul.
- [Videó](docs/media/lamby_teszt-12.mp4)

## 0.9 – Ellenfelek
- Sínen mozgó próbacélpontok (`scripts/rail_enemy.gd`), 3 találat, visszatérés.
- A varázsgömb 18%-ban fordul a célpont felé.
- Harcállás: harc közben nem fut a pihenő animáció.
- Videók: [ellenfelek](docs/media/lamby_teszt-10.mp4) · [harcállás](docs/media/lamby_teszt-11.mp4)

## 0.8 – Pályajavítás
- A peremek feljebb kerültek és alulról átjárhatók; Lamby nem akad be.
- Ehhez a verzióhoz nincs videó.

## 0.7 – Látványos mágia
- Töltés varázskörrel és villámokkal, nagy gömb, robbanás (`scripts/magic_burst.gd`).
- [Videó](docs/media/lamby_teszt-09.mp4)

## 0.6 – Fegyverek
- Magyar szablya és varázslat (csak látvány, sebzés nélkül).
- [Videó](docs/media/lamby_teszt-08.mp4)

## 0.5 – Életjelek
- Légzés, lihegés, nézelődés, pislogás, fülrándítás, farokcsóválás, gyapjúrezgés.
- [Videó](docs/media/lamby_teszt-07.mp4)

## 0.4 – 3D figura
- 3D-ben renderelt Lamby a 2D pályán (`scripts/player_rig_3d.gd`).
- [Videó](docs/media/lamby_teszt-06.mp4)

## 0.3 – 2D figura
- Fej, nyak, karok, lábak rugós utánlengéssel (`scripts/player_rig.gd`, már nem használt).
- Törzsanimáció, körvonal, érkezési por.
- Videók: [végtagok](docs/media/lamby_teszt-01.mp4) · [törzsanimáció](docs/media/lamby_teszt-02.mp4) · [csiszolás](docs/media/lamby_teszt-03.mp4) · [nyak](docs/media/lamby_teszt-04.mp4) · [rövidebb nyak](docs/media/lamby_teszt-05.mp4)
- [Korai próbakép](docs/media/figura_2d_v0.3.png)

## 0.2 – Próbapálya
- Padló, peremek, falak, bekötött HUD.

## 0.1 – Mozgás
- Futás, ugrás, coyote time, ugrás-pufferelés (`scripts/player_controller.gd`).

## Megjegyzések
- A `TODO_` kezdetű számok (pl. futási sebesség, ugrás, Dash) csak ideiglenes próbaértékek. A végleges játékbeli erősséget még nem döntöttük el, szabadon átírhatók.
- A tesztvideók (`lamby_teszt-01.mp4`-től) sorban vannak számozva: a nagyobb szám újabb állapotot mutat. A 15–16-os videót utólag vettük fel újra.
- A régebbi verzióknál leírt dolgok azóta változhattak, a mostani működés a `docs/DOKUMENTACIO.md`-ben van.
