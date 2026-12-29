# Lamby (`lamby-godot4`)

Kompakt, érintésre tervezett 2D akció-platformer Godot 4.8-ban, Androidra, Windowsra és Linuxra.
Egyszemélyes hobbiprojekt, fejlesztés alatt: most egy próbapálya játszható.

<p>
  <a href="https://github.com/PreasePow/lamby-godot4/raw/main/letoltes/Lamby-windows.zip"><img src="docs/media/letoltes_windows.png" width="332" alt="Letöltés Windowsra (0.62, 40 MB)"></a>
  <a href="https://github.com/PreasePow/lamby-godot4/raw/main/letoltes/Lamby-linux.zip"><img src="docs/media/letoltes_linux.png" width="332" alt="Letöltés Linuxra (0.62, 32 MB)"></a>
</p>

![A próbapálya: Lamby futás közben varázsol](docs/media/jatek.png)

## Mi van már meg?
- Lamby 3D-s figurája a 2D-s pályán: futás, ugrás, Dash, guggolás, falnak támaszkodás.
- Két fegyver: magyar szablya és varázslat, szabad célzással.
- Várakozó animációk, beállítások (Full HD / 4K, FPS-limit), érintős és billentyűs irányítás.
- Az első boss (durbincs) zenéje és 3D modellje. A játékba még nincs bekötve.

## Kipróbálás
- **Windows:** [Lamby-windows.zip](https://github.com/PreasePow/lamby-godot4/raw/main/letoltes/Lamby-windows.zip). Csomagold ki, és indítsd el a `Lamby.exe` fájlt. Ha a Windows figyelmeztet: További információ, majd Futtatás mindenképpen (az exe nincs aláírva).
- **Linux:** [Lamby-linux.zip](https://github.com/PreasePow/lamby-godot4/raw/main/letoltes/Lamby-linux.zip). Csomagold ki, és indítsd el a `Lamby.x86_64` fájlt. Ha nem indul, engedélyezd a futtatását a fájl tulajdonságainál.
- **Linux, terminálból:** lásd [lejjebb](#linux-terminálból).
- **Android vagy bármi más:** nyisd meg a projektet a Godot 4.8 szerkesztőben, majd a `scenes/player_test.tscn` jelenetnél nyomj **F6**-ot (vagy a jelenet indítása gombot).

Az irányítás és a fájlok leírása: [`docs/DOKUMENTACIO.md`](docs/DOKUMENTACIO.md).

### Linux, terminálból
A telepítő letölti és ellenőrzi a játékot, és a menübe is beteszi. Rendszergazdai jog nem kell hozzá.

```bash
curl -fLO https://github.com/PreasePow/lamby-godot4/raw/main/letoltes/lamby-linux.sh
less lamby-linux.sh        # nézd meg, mit csinál, kilépés: q
bash lamby-linux.sh
```

Frissítés: `bash lamby-linux.sh` újra. Törlés: `bash lamby-linux.sh torles`.

Telepítő nélkül:

```bash
curl -fLO https://github.com/PreasePow/lamby-godot4/raw/main/letoltes/Lamby-linux.zip
unzip Lamby-linux.zip
./Lamby/Lamby.x86_64
```

## Mit hol találsz?
| Fájl | Mi van benne |
| --- | --- |
| [`STATUS.md`](STATUS.md) | hol tart a projekt, mi hiányzik, mi jön |
| [`CHANGELOG.md`](CHANGELOG.md) | minden verzió, képekkel és videókkal |
| [`docs/DOKUMENTACIO.md`](docs/DOKUMENTACIO.md) | irányítás, fájlok, hangolható értékek |
| [`PROJECT_SPEC.md`](PROJECT_SPEC.md) | a játék specifikációja és a nyitott döntések |
| [`LORE_DRAFT.md`](LORE_DRAFT.md) | a történet vázlata és a Kuprit |
| [`OTLETEK.md`](OTLETEK.md) | tervek, amelyek még nincsenek a játékban |
| [`docs/BOSS_ZENE.md`](docs/BOSS_ZENE.md) | az első boss zenéje és bevezető filmjének terve |
| [`kellekek/`](kellekek/README.md) | régi elemek, például az első Lamby, hogy később is elővehetők legyenek |

A sebzés, az életerő és a többi erősség még nincs eldöntve: a `TODO_` kezdetű számok próbaértékek.

## Jogok

© 2026 PreasePow. Minden jog fenntartva. A kód, a figurák és a többi tartalom az engedélyem nélkül nem másolható, nem módosítható és nem használható fel.

Kivétel: a `marketing/tiktok/02_durbincs_boss_zene.mp4` videóban látható halrajz
nem saját munka, a jogai a rajzolóé.
