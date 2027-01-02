# Lamby (`lamby-godot4`)

Kompakt, érintésre tervezett 2D akció-platformer Godot 4.8-ban, Androidra, Windowsra és Linuxra.
Egyszemélyes hobbiprojekt, fejlesztés alatt: most három pálya járható be.

<p>
  <a href="https://github.com/PreasePow/lamby-godot4/raw/main/letoltes/Lamby-windows.zip"><img src="docs/media/letoltes_windows.png" width="332" alt="Letöltés Windowsra (0.152, 94 MB)"></a>
  <a href="https://github.com/PreasePow/lamby-godot4/raw/main/letoltes/Lamby.apk"><img src="docs/media/letoltes_android.png" width="332" alt="Letöltés Androidra (0.152, 83 MB)"></a>
  <a href="https://github.com/PreasePow/lamby-godot4/raw/main/letoltes/Lamby-linux.tar.gz"><img src="docs/media/letoltes_linux.png" width="332" alt="Letöltés Linuxra (0.152, 86 MB)"></a>
  <a href="https://github.com/PreasePow/lamby-godot4/raw/main/letoltes/lamby.deb"><img src="docs/media/letoltes_deb.png" width="332" alt="Letöltés Ubuntura, Debianra, Mintre (deb, 0.152, 78 MB)"></a>
</p>

Linuxon terminálból is letöltheted és elindíthatod:

```bash
curl -fLO https://github.com/PreasePow/lamby-godot4/raw/main/letoltes/Lamby-linux.tar.gz
tar -xzf Lamby-linux.tar.gz
./Lamby/Lamby.x86_64
```

Ubuntun, Debianon és Linux Minten telepítheted is, így a menübe is bekerül:

```bash
curl -fLO https://github.com/PreasePow/lamby-godot4/raw/main/letoltes/lamby.deb
sudo apt install ./lamby.deb
```

![Lamby a városban](docs/media/jatek.png)

![](docs/media/v0.142_lamby_bekak_kozt_4k.png)

## Mi van már meg?
- Három 3D-s pálya oldalnézetből: a város, a fenyves és a tó a hatalmas heggyel, átjárókkal összekötve.
- A város boltjába be is lehet menni: bent ferde nézetben lehet járkálni, és beszélgetni az eladónővel meg a kovács férjével.
- Napszakok és időjárás: este kigyulladnak az ablakok és a lámpák, éjjel csillagos az ég, néha pedig esik az eső.
- Lamby 3D-s figurája: futás, ugrás, úszás, Dash, guggolás, falnak támaszkodás.
- Búvármaszk a vízhez, 500 pontos élet, tükörpajzs, kuprit flaska mozgó vérrel, zene a városban, a boltban és a tó mélyén.
- Rejtőző, rád tekeredő hínár, macifülű slime-ok és ötféle mélységi béka a víz alatti barlangban.
- Óriási barlangterem páncélos rákszörnnyel: öt életcsík, mindegyikben más harcmodor. A végében a víztemplom kapuja.
- Két fegyver: magyar szablya és varázslat, szabad célzással.
- Várakozó animációk, beállítások (Full HD / 4K, raytracing, FPS-limit, FPS-mérő), magyar és angol nyelv, érintős és billentyűs irányítás.
- Az első boss (durbincs) zenéje és 3D modellje. A játékba még nincsenek bekötve.

## Kipróbálás
- **Windows:** [Lamby-windows.zip](https://github.com/PreasePow/lamby-godot4/raw/main/letoltes/Lamby-windows.zip). Csomagold ki, és indítsd el a `Lamby.exe` fájlt. Ha a Windows figyelmeztet: További információ, majd Futtatás mindenképpen (az exe nincs aláírva).
- **Linux:** [Lamby-linux.tar.gz](https://github.com/PreasePow/lamby-godot4/raw/main/letoltes/Lamby-linux.tar.gz). Csomagold ki, és indítsd el a `Lamby.x86_64` fájlt. Ha nem indul, engedélyezd a futtatását a fájl tulajdonságainál.
- **Ubuntu, Debian, Linux Mint:** [lamby.deb](https://github.com/PreasePow/lamby-godot4/raw/main/letoltes/lamby.deb). Dupla kattintás és Telepítés, vagy a fenti két parancs. Utána a menüből indul. Törlés: `sudo apt remove lamby`. Ubuntu 22.04, Debian 12, Mint 21 vagy újabb kell hozzá.
- **Android vagy bármi más:** nyisd meg a projektet a Godot 4.8 szerkesztőben, majd nyomj **F5**-öt (vagy a lejátszás gombot).

Az irányítás és a fájlok leírása: [`docs/DOKUMENTACIO.md`](docs/DOKUMENTACIO.md).

## Mit hol találsz?
| Fájl | Mi van benne |
| --- | --- |
| [`STATUS.md`](STATUS.md) | hol tart a projekt, mi hiányzik, mi jön |
| [`CHANGELOG.md`](CHANGELOG.md) | minden verzió, képekkel és videókkal |
| [`docs/DOKUMENTACIO.md`](docs/DOKUMENTACIO.md) | irányítás, fájlok, hangolható értékek |
| [`docs/TELJESITMENY.md`](docs/TELJESITMENY.md) | mérések: mi volt a gond, mi vált be, mi nem |
| [`docs/KODTERKEP.md`](docs/KODTERKEP.md) | melyik függvény melyik fájl hányadik sorában van |
| [`PROJECT_SPEC.md`](PROJECT_SPEC.md) | a játék specifikációja és a nyitott döntések |
| [`LORE_DRAFT.md`](LORE_DRAFT.md) | a történet vázlata és a Kuprit |
| [`OTLETEK.md`](OTLETEK.md) | tervek, amelyek még nincsenek a játékban |
| [`docs/BOSS_ZENE.md`](docs/BOSS_ZENE.md) | az első boss zenéje és bevezető filmjének terve |
| [`docs/BOLT_ZENE.md`](docs/BOLT_ZENE.md) | a bolt zenéje |
| [`docs/tervek/`](docs/tervek/README.md) | készülő helyek tervei, most a bolt belseje |
| [`kellekek/`](kellekek/README.md) | régi elemek, például az első Lamby, hogy később is elővehetők legyenek |

A sebzés, az életerő és a többi erősség még nincs eldöntve: a `TODO_` kezdetű számok próbaértékek.

## Jogok

© 2026 PreasePow. Minden jog fenntartva. A kód, a figurák és a többi tartalom az engedélyem nélkül nem másolható, nem módosítható és nem használható fel.

A durbincs zenéjében a tenorszaxofon hangjai a Music Technology Group (MTG) felvételei, CC BY 4.0 licenccel,
a trombitáé a Versilian Studios VSCO 2 CE gyűjteménye (CC0). Részletek: [`tools/boss_music/mintak`](tools/boss_music/mintak/README.md).

A bolt zenéjében ugyanez a szaxofon és trombita szól, a többi hangszer felvétele CC0. Részletek: [`tools/shop_music/mintak`](tools/shop_music/mintak/README.md).
A bolt zenéjének masterelése (végső hangereje és csúcsvédelme) a saját zenekeverő programomban, a [Térfaragóban](https://github.com/PreasePow/terfarago-letolto) készült.

A táblák betűje (`assets/fonts/`) a szabad Milonga betűn alapul, a SIL Open Font License szerint használható.

Kivétel: a `marketing/tiktok/02_durbincs_boss_zene.mp4` videóban látható halrajz
nem saját munka, a jogai a rajzolóé.
