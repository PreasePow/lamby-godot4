# Plüss Lamby

Lamby plüssfigura változata, mintha a valóságban lenne. Ülő, szőrös plüss, cérnával varrt géz kötéssel.
A képek kódból készültek (Python, Blender Cycles), külső modell nélkül.

- [Elölről](../../docs/media/v0.48_pluss.png), [oldalról](../../docs/media/v0.48_pluss_oldalrol.png)
- `forras/sdf.py`: a formák, `forras/halok.py`: hálókészítés, `forras/plush.py`: szőr, anyagok, fények és render
- A játékban a gondolatbuborék használja, lekicsinyítve: `assets/lamby/pluss.png`

A simogató kéz képe: `python3 kez.py KIMENET.png 1500 1100 32`, kicsinyítve `assets/lamby/kez.png`.

Render a `forras` mappából: előbb `python3 halok.py`, aztán
`python3 plush.py KIMENET.png 1200 1600 44 1 elol -0.32`
(a nézet `elol` vagy `felold`; kell hozzá a `bpy`, a `numpy`, a `scipy`, a `scikit-image` és a `pycairo` csomag)
