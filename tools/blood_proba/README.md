# Próba: a hálók simítása Blood nyelven

A `SolidMesh.done()` számolását (a közös pontokban folytonos normálok) átírva Bloodra, és GDExtensionként
a játékba kötve. **Nem került a játékba**, mert keveset hoz; az eredmények a [`docs/TELJESITMENY.md`](../../docs/TELJESITMENY.md)-ben vannak.

| Fájl | Mi |
| --- | --- |
| `main.blood`, `package.blood` | a számolás (`blood test`, `blood build . --emit staticlib`) |
| `kapocs.c` | vékony C kapocs a Godothoz (`gdextension_interface.h` kell hozzá: `godot --headless --dump-gdextension-interface`) |
| `meres.c`, `adat.gd` | ugyanaz a számolás GDScriptben és Bloodban, ugyanazokon az adatokon |
| `palyak.gd` | a pályák betöltési ideje a játékban, vele és nélküle |

Linuxra és Androidra lefordult, Windowsra ezen a gépen nem (a Microsoft futtatókönyvtára hiányzott hozzá).
