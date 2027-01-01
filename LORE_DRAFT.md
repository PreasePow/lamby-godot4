# Lamby — parázs mellett mesélve

Ha egyszer a parázs mellett kérdezné valaki, ki is Lamby, talán csak ennyit
mondanánk: egy bárányka, akinek a neve valaha Kuprit volt, és aki egyelőre egy
formálódó játékvilág felé indul. Az oldalán ott az Életputtony, vagyis a
`LifeBag`: három apró töltet, `3/3`. Kevésnek látszik, mégis súlya van —
mintha minden jel azt súgná, hogy az életet őrizni kell, bár azt még nem tudjuk,
pontosan mit jelent ez Lamby számára. Egy kompakt, Androidra szánt, touch-first
Godot 4-es 2D flow-platformer körvonalazódik körülötte; nem kész világ, inkább
néhány jól látható ösvény a hamuszürke térképen.

És az isten? Nos, erről egyelőre csak halkan lehet beszélni. Nincs kész
mitológia, nincs eldöntött isten–Lamby viszony, és nincs lezárt kánon sem.
Lehetnek sejtések, jelképek, egy-egy kérdés, amely ott marad a tűz pattogása
után — de ezek még nem válaszok. Talán ezért is maradnak a kódban a semleges
nevek: `HealBag`, `ShieldTimerController`, `PlayerHUD`. A történet majd
változhat, anélkül hogy a játékrendszereknek vele együtt új nevet kellene
ölteniük.

A mozdulatok már adnak valami ritmust ennek a vázlatnak: balra vagy jobbra
koppintás, aztán egy újabb koppintás és jöhet a Dash — a pontos időzítése még
nyitott. Egyetlen gomb váltja a szablyát és a varázslatot. A HUD öt, biztonsági
margóhoz igazított zónában rendeződik; díszítő overlay-ei `mouse_filter = 2`
beállítással nem állnak az érintés útjába. A pajzshoz külön időalapú
visszaszámlálás társulhat: jelzés, amely mutatja, meddig tart valami, nem
eldöntött magyarázat arra, mit tesz a sebzéssel.

Hogy pontosan meddig tart a pajzs, mennyi gyógyítás vagy visszatöltés jár, lehet-e
aktív pajzs alatt gyógyítani, mit jelent az 50% HP-nál felmerült második esély,
és mibe kerül a második slot — mindez még kérdés. A történet folytatása is
nyitva marad. Ez tehát nem kánon, hanem egy tábortűznél továbbadott, élő
koncepciós váz: bármelyik sora átírható, ahogy új ötlet lobban fel a parázsban.

## A város és a medve

Lamby egy kisebb, békés városban lakik. A lakókat zavarja valamiért a hal (a durbincs)
tevékenysége a közeli tóban.

A sebhelyét régebben szerezte: bement a város határán lévő fenyőerdőbe, és egy barnamedve
rátámadott. Túlélte, és ez egy ilyen békés helyen nagy dolognak számít. Azóta egy kis
csoportban tanul, akik imádják ezért. A városban mágiát gyakorol, és alapszinten kardot forgat.

A térkép balról jobbra: a város az óratoronnyal, a fenyőerdő, a tó, mögötte a hatalmas hegy.
A tó alján egy akna vezet lefelé.

Az erdő szélén egy régi fatábla mutatja az utat: „Earon völgyéből kifele”.

**Még nincs eldöntve:** pontosan mi zavarja a lakókat, kik vannak a csoportban, hová vezet az akna, és honnan kapta a völgy az Earon nevet.

## Kuprit — fő motívum

**Mi ez?** Faragott kristályflaska, benne Lamby vére. Ha a `3/3` életereje
túlcsordul, a vére mágiával beleömlik.

**Hol látszik?** Lamby övén, fénylő vöröses kristályflaskaként. A HUD jobb felső
körében, a 3-as számnál is megjelenik, folyamatosan animált rajzként.

**Töltés:** harcon kívül 40 másodpercenként +1 felhasználható gyógyítás, harcban
80 másodpercenként. Ez nem megy egyből az életcsíkba. Ha mind a három feltöltött,
pajzsot ad.

**Az isten:** egy kimerült isten a Kuprittal táplálkozhat, hogy ne haljon meg,
Lamby pedig cserébe plusz képességet kap.

**Most a játékban:** a gyógyítás gomb, a töltetek visszatöltődése, és a pajzs az életcsík végén (törött tükör, ami
feltöltve összeáll). Először az élet telik föl, a maradék a pajzs. Az övén lévő flaska még terv.

**Még nincs eldöntve:** a pajzs erőssége és időtartama, és hogy egy gyógyítás
mennyit tölt vissza.
