# Kellékek

Régi, a mostani játékból már kikerült elemek, hogy később is elővehetők legyenek.
A játék nem tölti be őket.

| Mappa | Mi ez |
| --- | --- |
| [`regi_lamby_0.11/`](regi_lamby_0.11) | a játék 2026-12-27-i állapota (0.11), önállóan megnyitható Godot-projektként |

## Mi van a régi Lamby mappájában?
![A régi próbapálya](regi_lamby_0.11.png)

- **A régi karakter:** az első 3D-s Lamby (`scripts/player_rig_3d.gd`) és a még régebbi 2D-s figura (`scripts/player_rig.gd`).
- **A régi szablya és varázslat** (`scripts/player_rig_3d.gd`, `scripts/magic_burst.gd`).
- **A régi irányítás:** LEFT és RIGHT gomb, JUMP, célzó joystick (`ui/`).
- **A próbapálya és a próbaellenfelek** (`scenes/player_test.tscn`, `scripts/rail_enemy.gd`).

Megnyitás: a Godot 4.8 projektlistájában **Importálás**, majd a `kellekek/regi_lamby_0.11/project.godot`.
A videói a `docs/media/` mappában vannak: `lamby_teszt-06.mp4`-től `lamby_teszt-13.mp4`-ig a 3D-s, előtte a 2D-s figura.
