# A bolt zenéje

Gyors, dörmögős szving, 124 BPM. A próba 2:38, ebből a játékba egy 2:26-os hurok kerülhet. Egyelőre nincs bekötve, mert a bolt sincs kész.
[Meghallgatom](media/zene_verziok/bolt_v06.mp3) · korábbi változatok: [5.](media/zene_verziok/bolt_v05.mp3), [4.](media/zene_verziok/bolt_v04.mp3), [3.](media/zene_verziok/bolt_v03.mp3), [2.](media/zene_verziok/bolt_v02.mp3), [1.](media/zene_verziok/bolt_v01.mp3)

## A lépcső
Mindig valaki más mászik felfelé a saját dallamával. A tetején megkapaszkodik, aztán leesik, egy pillanatra csak a falióra ketyeg, és jön a következő. 1:06-kor megszólal a szaxofon dallama (ti – mi – szó), és onnantól ez megy tovább a zene végéig, egyre játékosabban.

| Idő | Ki mászik | Hogyan esik le |
| --- | --- | --- |
| 0:01 | ketyeg az óra, szól az ajtócsengő, indul a marimba | |
| 0:05 | **tuba**, nagydobbal, üllővel és marimbával | végigpattog a lépcsőn |
| 0:20 | **kontrafagott**, lábujjhegyen, félhangonként | csuklik egyet, és már lent is van |
| 0:36 | **klarinét**, felszaladva | sikkant, és lecsúszik a korláton |
| 0:51 | **nagybőgő és pengetett hegedű**, kérdezz-felelek | lecsúszik a húron |
| 1:06 | **szaxofon**, titokzatos moll dallam a cintányérral | az egész zenekar egyszerre lecsap, és a szaxofon rögtön továbblendít |
| 1:22 | **ugyanaz a dallam pattogva:** a szaxofon oktávot ugrik és kacsint, a tuba a pincéből szól vissza | |
| 1:37 | **kézről kézre:** egy ütem klarinét és pengetett hegedű fent, egy ütem kontrafagott és tuba lent | |
| 1:53 | **szaxofonszóló** a dallam három hangjából; 1:57-nél egy ütemre mindenki megáll alatta | |
| 2:08 | **mindenki:** a dallam kiénekelve, egy hanggal feljebb, trombitával, alatta dübörgés | a nagy gurulás (2:23): huszonnégy hang a klarinéttól a tubáig |
| 2:27 | ketyeg az óra, a kontrafagott dúrban eldörmögi a dallam első három hangját, és kezdődik elölről; a próba végén taps | |

## Amit a profiktól tanultunk
- **Minden részhez új dallam:** a régi jazz a ragtime-tól örökölte, hogy egy számban több külön dallamrész követi egymást.
- **Tizenöt–húsz másodpercenként történjen valami új,** és a hirtelen csend erősebb lehet, mint egy újabb hangszer ([iZotope](https://www.izotope.com/en/learn/9-ways-to-make-sure-your-song-takes-us-on-a-journey)).
- **A szóló íve:** kevés hanggal, halkan indul, és fokozatosan lesz hangosabb és sűrűbb a csúcsig ([Gary Burton, Berklee](https://online.berklee.edu/takenote/?p=13715)). Egyetlen háromhangos ötletből nő ki.
  A háttérfúvósok csak a [második körben](https://www.evanrogersmusic.com/blog-contents/big-band-arranging/solos-and-backgrounds) szállnak be, és van egy ütem [megállás](https://nerd.wwnorton.com/ebooks/epub/jazz2/OPS/xhtml/Chapter1-5.xhtml), ahol csak a szaxofon fut.
- **Időzítés:** a szólisták a leütéseken egy hajszállal a dob mögött játszanak, a szvingelt nyolcadon pontosan vele
  ([Nelias és mások, 2022](https://www.nature.com/articles/s42005-022-00995-z), [Friberg és Sundström, 2002](https://doi.org/10.1525/mp.2002.19.3.333)).

## Hangszerek
Tuba, kontrafagott, harsona, pengetett nagybőgő, marimba, nagydob, fadob, üllő, seprűs dob, zongora, pengetett hegedű, klarinét, trombita, tenorszaxofon. Mind felvett hangszerhang, a dallamok sajátok.
A bolt két saját hangja a **falióra** (ez a metronóm) és a **megnyújtott cintányér**, ami halkan együtt énekel az akkordokkal.
A tempó kicsit ingadozik, és mindenkinek helye van egy elképzelt teremben, ettől szól úgy, mintha emberek játszanák.

**Későbbre:** az ajtón kívülről tompán szűrődjön ki, éjjel csak néhány hangszer és az óra szóljon.

Előállítás: `python3 tools/shop_music/make_bolt.py MAPPA`, aztán a `MAPPA`-ban `python3 …/tools/shop_music/keveres.py` (numpy, scipy, soundfile).
A felvett hangok forrása és licence: [`tools/shop_music/mintak`](../tools/shop_music/mintak/README.md).
