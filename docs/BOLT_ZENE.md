# A bolt zenéje

Gyors, dörmögős szving, 124 BPM. A próba 2:49, ebből a játékba egy 2:38-as hurok kerülhet. Egyelőre nincs bekötve, mert a bolt sincs kész.
[Meghallgatom](media/zene_verziok/bolt_v05.mp3) · korábbi változatok: [4.](media/zene_verziok/bolt_v04.mp3), [3.](media/zene_verziok/bolt_v03.mp3), [2.](media/zene_verziok/bolt_v02.mp3), [1.](media/zene_verziok/bolt_v01.mp3)

## A lépcső
Mindig valaki más mászik felfelé a saját dallamával. A tetején megkapaszkodik, aztán leesik, egy pillanatra csak a falióra ketyeg, és jön a következő. A hangnem is lépcsőzik: F, G, A.

| Idő | Ki mászik | Hogyan esik le |
| --- | --- | --- |
| 0:01 | ketyeg az óra, szól az ajtócsengő, indul a marimba | |
| 0:05 | **tuba**, nagydobbal, üllővel és marimbával | végigpattog a lépcsőn |
| 0:20 | **kontrafagott**, lábujjhegyen, félhangonként | csuklik egyet, és már lent is van |
| 0:36 | **klarinét**, felszaladva | sikkant, és lecsúszik a korláton |
| 0:51 | **nagybőgő és pengetett hegedű**, kérdezz-felelek | lecsúszik a húron |
| 1:06 | **szaxofon**, titokzatos moll rész a cintányérral | az egész zenekar egyszerre megáll |
| 1:22 | **szaxofonszóló**, tizenhat ütem: egyedül kezdi, aztán egyre feljebb és sűrűbben | a csúcson megint megáll mindenki |
| 1:53 | **trombita**: a bolt főtémája, a tuba és a harsona beleszól | most nem esik le, hanem továbbmegy |
| 2:08 | **mindenki egyszerre:** a tuba, a kontrafagott és a klarinét dallama összeillik, fölöttük új trombitaszólam | |
| 2:23 | a téma feje együtt, megállásokkal | a nagy zuhanás (2:35): huszonnégy hang a klarinéttól a tubáig |
| 2:38 | ketyeg az óra, a kontrafagott már kezdi is elölről; a próba végén taps | |

## Amit a profiktól tanultunk
- **Minden részhez új dallam:** a régi jazz a ragtime-tól örökölte, hogy egy számban több külön dallamrész követi egymást.
- **A dallamok a végén egyszerre is szólnak:** ez a [quodlibet](https://en.wikipedia.org/wiki/Quodlibet), évszázados zenei tréfa. Azért működik, mert a három dallam ugyanarra az akkordmenetre készült.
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
