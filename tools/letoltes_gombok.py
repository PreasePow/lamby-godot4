"""A főoldal letöltőgombjai: krémszín, mindkét szélén fekete átmenettel.

Futtatás a repó gyökeréből: python3 tools/letoltes_gombok.py VERZIO  (Pillow kell hozzá)
"""
import os
import sys

from PIL import Image, ImageDraw, ImageFont

FONTS = "/usr/share/fonts/truetype/liberation/LiberationSans-"
S = 4
W, H = 332 * S, 76 * S
CREAM, WARM, BLACK = (250, 240, 219), (238, 220, 188), (20, 16, 15)


def smooth(a, b, x):
    t = max(0.0, min(1.0, (x - a) / (b - a)))
    return t * t * (3 - 2 * t)


def mix(a, b, t):
    return tuple(round(p + (q - p) * t) for p, q in zip(a, b))


def button(system, title):
    size = round(os.path.getsize(f"letoltes/Lamby-{system}.zip") / 1e6)
    detail = {"windows": "Windows 10, 11", "linux": "64 bites"}[system]
    face = Image.new("RGB", (W, H))
    pixels = face.load()
    for x in range(W):
        for y in range(H):
            # Kicsit ferdén megy át, felülről lefelé pedig egy árnyalattal melegebb.
            slant = (y - H / 2) * 0.25
            dark = max(smooth(256 * S, 312 * S, x + slant), 1 - smooth(38 * S, 94 * S, x - slant))
            pixels[x, y] = mix(mix(CREAM, WARM, y / H), BLACK, dark)
    draw = ImageDraw.Draw(face)
    icon = Image.open("assets/icon.png").convert("RGBA").resize((56 * S, 56 * S), Image.LANCZOS)
    face.paste(icon, (12 * S, 10 * S), icon)
    draw.text((94 * S, 29 * S), title, font=ImageFont.truetype(FONTS + "Bold.ttf", round(17.5 * S)), fill=(38, 28, 24), anchor="lm")
    draw.text((94 * S, 51 * S), f"{sys.argv[1]} · {size} MB · {detail}",
              font=ImageFont.truetype(FONTS + "Regular.ttf", round(12.5 * S)), fill=(98, 78, 64), anchor="lm")
    # Letöltésnyíl a fekete részen.
    cx = 309 * S
    pen = dict(fill=CREAM, width=3 * S)
    draw.line((cx, 25 * S, cx, 43 * S), **pen)
    draw.line((cx - 7 * S, 37 * S, cx, 44 * S, cx + 7 * S, 37 * S), joint="curve", **pen)
    draw.line((cx - 9 * S, 51 * S, cx + 9 * S, 51 * S), **pen)
    # Vékony szegély, hogy sötét háttéren is látszódjon a széle.
    draw.rounded_rectangle((0, 0, W - 1, H - 1), 14 * S, outline=WARM, width=round(1.5 * S))
    mask = Image.new("L", (W, H), 0)
    ImageDraw.Draw(mask).rounded_rectangle((0, 0, W - 1, H - 1), 14 * S, fill=255)
    face.putalpha(mask)
    face.resize((W // 2, H // 2), Image.LANCZOS).save(f"docs/media/letoltes_{system}.png")


button("windows", "Letöltés Windowsra")
button("linux", "Letöltés Linuxra")
