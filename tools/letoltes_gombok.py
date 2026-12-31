"""A főoldal letöltőgombjai, csak krémszín és fekete.

Futtatás a repó gyökeréből: python3 tools/letoltes_gombok.py VERZIO  (Pillow és numpy kell hozzá)
"""
import os
import sys

import numpy as np
from PIL import Image, ImageDraw, ImageFont

FONTS = "/usr/share/fonts/truetype/liberation/LiberationSans-"
S = 4
W, H = 332 * S, 76 * S
CREAM, WARM, BLACK = (250, 240, 219), (236, 216, 182), (20, 16, 15)
INK, SOFT, PALE = (38, 28, 24), (98, 78, 64), (206, 188, 160)
# Hol mennyire fekete a gomb (hely, feketeség). A többi szín ehhez igazodik.
STYLES = {
    "szelek": dict(stops=[(38, 1), (94, 0), (256, 0), (312, 1)], tile=(CREAM, WARM), title=INK, detail=SOFT, arrow=CREAM),
    "fekete": dict(stops=[(0, 0), (40, 0), (96, 1), (332, 1)], tile=(BLACK, (52, 42, 38)), title=CREAM, detail=PALE, arrow=CREAM),
    "krem": dict(stops=[(0, 0), (332, 0)], tile=(BLACK, (52, 42, 38)), title=INK, detail=SOFT, arrow=INK),
    "ejfel": dict(glow=True, stops=[(0, 1), (332, 1)], tile=(CREAM, WARM), title=CREAM, detail=PALE, arrow=CREAM),
}


def blend(a, b, t):
    return np.array(a) + (np.array(b) - np.array(a)) * t[..., None]


def rounded(size, radius):
    mask = Image.new("L", size, 0)
    ImageDraw.Draw(mask).rounded_rectangle((0, 0, size[0] - 1, size[1] - 1), radius, fill=255)
    return mask


def button(title, detail, style):
    look = STYLES[style]
    y, x = np.mgrid[0:H, 0:W] / S
    at, dark = zip(*look["stops"])
    # Kicsit ferdén megy át egyik színből a másikba.
    tilt = (y - 38) * 0.25 * np.sign(x - 166)
    t = np.interp(x + tilt, at, dark)
    t = t * t * (3 - 2 * t)
    face = blend(CREAM, WARM, y / 76)
    face += (blend((34, 27, 25), BLACK, y / 76) - face) * t[..., None]
    if look.get("glow"):
        # A sima krém feketén szürkének látszana, ezért ez egy melegebb árnyalat.
        # Halvány krém fény a feketén: Lamby felől szétterül, a jobb alsó sarokban csak dereng.
        near = np.exp(-(((x - 40) / 88) ** 2 + ((y - 34) / 62) ** 2))
        far = np.exp(-(((x - 318) / 95) ** 2 + ((y - 84) / 46) ** 2))
        face += (np.array((236, 196, 138)) - face) * np.clip(0.46 * near + 0.24 * far, 0, 1)[..., None]
    face = Image.fromarray(face.round().astype("uint8"))
    side = 56 * S
    tile = Image.fromarray(blend(*look["tile"], np.mgrid[0:side, 0:side][0] / side).round().astype("uint8"))
    lamby = Image.open("tools/kepek/lamby_arc.png").resize((side, side), Image.LANCZOS)
    tile.paste(lamby, (0, 0), lamby)
    face.paste(tile, (12 * S, 10 * S), rounded((side, side), 13 * S))
    draw = ImageDraw.Draw(face)
    draw.text((94 * S, 29 * S), title, font=ImageFont.truetype(FONTS + "Bold.ttf", round(17.5 * S)), fill=look["title"], anchor="lm")
    draw.text((94 * S, 51 * S), detail, font=ImageFont.truetype(FONTS + "Regular.ttf", round(12.5 * S)), fill=look["detail"], anchor="lm")
    cx, pen = 309 * S, dict(fill=look["arrow"], width=3 * S)
    draw.line((cx, 25 * S, cx, 43 * S), **pen)
    draw.line((cx - 7 * S, 37 * S, cx, 44 * S, cx + 7 * S, 37 * S), joint="curve", **pen)
    draw.line((cx - 9 * S, 51 * S, cx + 9 * S, 51 * S), **pen)
    # Vékony szegély, hogy sötét háttéren is látszódjon a széle.
    draw.rounded_rectangle((0, 0, W - 1, H - 1), 14 * S, outline=WARM, width=round(1.5 * S))
    face.putalpha(rounded((W, H), 14 * S))
    return face.resize((W // 2, H // 2), Image.LANCZOS)


if __name__ == "__main__":
    for system, pack, title, detail in [
        ("windows", "Lamby-windows.zip", "Letöltés Windowsra", "Windows 10, 11"),
        ("linux", "Lamby-linux.tar.gz", "Letöltés Linuxra", "tar.gz, 64 bites"),
        ("android", "Lamby.apk", "Letöltés Androidra", "Android 7-től"),
        ("deb", "lamby.deb", "Letöltés Ubuntura", "Debian, Mint"),
    ]:
        size = round(os.path.getsize(f"letoltes/{pack}") / 1e6)
        button(title, f"{sys.argv[1]} · {size} MB · {detail}", "ejfel").save(f"docs/media/letoltes_{system}.png")
