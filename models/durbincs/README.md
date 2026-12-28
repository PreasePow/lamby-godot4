# Durbincs – 3D modell

Az első boss modellje. Még nem mozog, és nincs a játékban: a `models/` mappát a
Godot nem importálja. A játékhoz könnyebb változat kell (most 147 ezer háromszög),
telefonon még nem próbáltuk.

| Fájl | Mi ez |
| --- | --- |
| `durbincs_3d.glb` | a kész modell: test, úszók, tüskék, szemek, két láb szőrrel és körmökkel |
| `forras/paint.py` | a hal mintájának festése kódból |
| `forras/leg.py` | a láb alakja, bőre, szőre és körmei |
| `forras/model.py` | összerakja a modellt: `python3 model.py` → `durbincs.glb` |
| `nezo/` | kis Godot-projekt a képekhez: `godot --path . -s view.gd -- stills` (vagy `turn`) |

Kell hozzá: numpy, scipy, opencv, pycairo, Pillow, scikit-image, trimesh,
fast_simplification, xatlas.

A minta kódból festett, saját munka; a TikTok-videóban látható halrajz nincs benne.
A két láb külön darab, a forgáspontjuk a csípőnél van, hogy később járni tudjon.

Képek: [több nézet](../../docs/media/durbincs_3d_nezetek.png),
[elölnézet](../../docs/media/durbincs_3d.png), [körbeforgó videó](../../docs/media/durbincs_3d_korbe.mp4).
