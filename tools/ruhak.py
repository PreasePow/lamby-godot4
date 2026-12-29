#!/usr/bin/env python3
"""A száradó ruhák rajza: assets/world/ruhak.png (4x2 mező). Minden vonal és szövésminta számított.

Futtatás: python3 tools/ruhak.py   (numpy és Pillow kell hozzá)
A ruhák fejjel lefelé, az aljuknál vannak a kötélre csíptetve: a mező teteje a kötél.
"""
import pathlib

import numpy as np
from PIL import Image, ImageDraw, ImageFilter

CELL = 256
S = 4
OUT = pathlib.Path(__file__).resolve().parent.parent / "assets/world/ruhak.png"
INK = (58, 46, 52, 255)
rng = np.random.default_rng(4)


def blank():
    return Image.new("RGBA", (CELL * S, CELL * S), (0, 0, 0, 0))


def p(*points):
    return [(x * S, y * S) for x, y in points]


def shape(draw, points, fill, width=5):
    draw.polygon(p(*points), fill=fill)
    draw.line(p(*points, points[0], points[1]), fill=INK, width=width * S, joint="curve")


def seam(draw, points, tone, width=2, dash=7):
    """Varrás: szaggatott vonal."""
    pts = np.array(points, float)
    for a, b in zip(pts[:-1], pts[1:]):
        n = max(1, int(np.hypot(*(b - a)) / dash))
        for i in range(n):
            q, r = a + (b - a) * i / n, a + (b - a) * (i + 0.55) / n
            draw.line(p(tuple(q), tuple(r)), fill=tone, width=width * S // 2)


def shirt(base, trim):
    """Ing: az alja fent, a gallérja lent, az ujjai lelógnak."""
    im = blank()
    d = ImageDraw.Draw(im)
    body = [(70, 4), (186, 4), (190, 150), (196, 176), (244, 238), (212, 252), (170, 212), (148, 226), (108, 226), (86, 212), (44, 252), (12, 238), (60, 176), (66, 150)]
    shape(d, body, base)
    # Ujjak töve, gallér, gombolás, zseb.
    d.line(p((66, 150), (86, 212)), fill=trim, width=3 * S)
    d.line(p((190, 150), (170, 212)), fill=trim, width=3 * S)
    shape(d, [(104, 206), (128, 222), (152, 206), (150, 236), (128, 244), (106, 236)], tuple(min(255, c + 14) for c in base[:3]) + (255,), 3)
    d.line(p((128, 8), (128, 214)), fill=trim, width=3 * S)
    for y in range(24, 210, 32):
        d.ellipse([(124.5 * S), (y - 3.5) * S, 131.5 * S, (y + 3.5) * S], fill=(250, 246, 236, 255), outline=INK, width=S)
    shape(d, [(148, 128), (174, 128), (174, 158), (148, 158)], base, 2)
    seam(d, [(72, 14), (184, 14)], trim)
    seam(d, [(22, 232), (50, 244)], trim)
    seam(d, [(234, 232), (206, 244)], trim)
    return im


def trousers():
    im = blank()
    d = ImageDraw.Draw(im)
    base, dark = (92, 108, 146, 255), (66, 78, 112, 255)
    shape(d, [(28, 4), (228, 4), (238, 250), (146, 250), (130, 84), (124, 84), (108, 250), (18, 250)], base)
    d.rectangle([20 * S, 4 * S, 236 * S, 26 * S], fill=dark)
    d.line(p((26, 26), (230, 26)), fill=INK, width=3 * S)
    d.line(p((128, 26), (128, 84)), fill=dark, width=4 * S)
    for x in (56, 104, 152, 200):
        d.rectangle([(x - 4) * S, 4 * S, (x + 4) * S, 30 * S], fill=base, outline=INK, width=S)
    d.ellipse([122 * S, 10 * S, 134 * S, 22 * S], fill=(212, 178, 96, 255), outline=INK, width=S)
    seam(d, [(40, 34), (72, 66), (24, 74)], (206, 184, 132, 255))
    seam(d, [(216, 34), (184, 66), (232, 74)], (206, 184, 132, 255))
    seam(d, [(24, 240), (106, 240)], (206, 184, 132, 255))
    seam(d, [(150, 240), (234, 240)], (206, 184, 132, 255))
    # Térdfolt.
    shape(d, [(168, 150), (212, 146), (216, 190), (172, 194)], (142, 92, 78, 255), 2)
    seam(d, [(172, 154), (208, 151), (211, 186), (176, 189), (172, 154)], (236, 214, 170, 255))
    return im


def towel():
    im = blank()
    d = ImageDraw.Draw(im)
    shape(d, [(6, 4), (250, 4), (250, 236), (6, 236)], (236, 226, 204, 255))
    for y, h, tone in ((150, 10, (178, 74, 66, 255)), (166, 24, (200, 96, 80, 255)), (196, 10, (178, 74, 66, 255)), (24, 8, (200, 96, 80, 255))):
        d.rectangle([9 * S, y * S, 247 * S, (y + h) * S], fill=tone)
    # Rojtok.
    for x in range(10, 250, 8):
        d.line(p((x, 236), (x + rng.integers(-2, 3), 252)), fill=(214, 200, 172, 255), width=3 * S)
    return im


def checked():
    im = blank()
    d = ImageDraw.Draw(im)
    shape(d, [(4, 4), (252, 4), (252, 252), (4, 252)], (246, 240, 228, 255))
    over = Image.new("RGBA", im.size, (0, 0, 0, 0))
    o = ImageDraw.Draw(over)
    for k in range(0, 252, 42):
        o.rectangle([(k + 6) * S, 6 * S, (k + 26) * S, 250 * S], fill=(190, 62, 58, 120))
    im.alpha_composite(over)
    over = Image.new("RGBA", im.size, (0, 0, 0, 0))
    o = ImageDraw.Draw(over)
    for k in range(0, 252, 42):
        o.rectangle([6 * S, (k + 6) * S, 250 * S, (k + 26) * S], fill=(190, 62, 58, 120))
    im.alpha_composite(over)
    d = ImageDraw.Draw(im)
    d.line(p((4, 4), (252, 4), (252, 252), (4, 252), (4, 4)), fill=INK, width=5 * S)
    seam(d, [(12, 12), (244, 12), (244, 244), (12, 244), (12, 12)], (190, 62, 58, 255))
    return im


def sheet():
    im = blank()
    d = ImageDraw.Draw(im)
    shape(d, [(4, 4), (252, 4), (252, 252), (4, 252)], (240, 238, 232, 255))
    seam(d, [(12, 14), (244, 14)], (176, 186, 200, 255))
    # Hímzett szegély: hullámvonal és kis virágok.
    for y0 in (224,):
        wave = [(x, y0 + 5 * np.sin(x * 0.12)) for x in range(8, 250, 3)]
        d.line(p(*wave), fill=(96, 130, 164, 255), width=2 * S)
        for x in range(22, 246, 26):
            for a in np.linspace(0, 2 * np.pi, 6)[:-1]:
                cx, cy = x + 5 * np.cos(a), y0 - 16 + 5 * np.sin(a)
                d.ellipse([(cx - 3) * S, (cy - 3) * S, (cx + 3) * S, (cy + 3) * S], fill=(112, 146, 180, 255))
            d.ellipse([(x - 2.4) * S, (y0 - 18.4) * S, (x + 2.4) * S, (y0 - 13.6) * S], fill=(236, 200, 110, 255))
    return im


def socks():
    im = blank()
    d = ImageDraw.Draw(im)
    for dx, base in ((0, (196, 92, 82, 255)), (128, (196, 92, 82, 255))):
        q = [(34 + dx, 4), (86 + dx, 4), (88 + dx, 132), (112 + dx, 186), (104 + dx, 224), (70 + dx, 226), (36 + dx, 160)]
        shape(d, q, base)
        for y in (34, 70, 106):
            d.line(p((36 + dx, y), (86 + dx, y)), fill=(244, 232, 210, 255), width=10 * S)
        d.line(p((34 + dx, 4), (86 + dx, 4)), fill=INK, width=5 * S)
        shape(d, [(36 + dx, 160), (62 + dx, 150), (70 + dx, 184), (54 + dx, 192)], (244, 232, 210, 255), 2)
    return im


def rope_and_peg():
    """Utolsó mező: fent a kötél színe, alatta a csipesz."""
    im = blank()
    d = ImageDraw.Draw(im)
    d.rectangle([0, 0, CELL * S, 60 * S], fill=(226, 212, 178, 255))
    for x in range(-60, CELL, 9):
        d.line(p((x, 60), (x + 60, 0)), fill=(176, 156, 118, 255), width=2 * S)
    d.rectangle([12 * S, 74 * S, 64 * S, 254 * S], fill=(198, 152, 102, 255), outline=INK, width=6 * S)
    d.line(p((38, 74), (38, 254)), fill=INK, width=4 * S)
    d.rectangle([12 * S, 130 * S, 64 * S, 146 * S], fill=(120, 124, 134, 255), outline=INK, width=2 * S)
    return im


def weave(cell):
    """Szövés: finom szálrács, puha gyűrődések és kis egyenetlenség a színekben."""
    small = cell.resize((CELL, CELL), Image.LANCZOS)
    data = np.asarray(small).astype(float)
    y, x = np.mgrid[0:CELL, 0:CELL]
    threads = 1 + 0.045 * np.sin(x * np.pi) * 0 + 0.05 * (((x // 2) + (y // 2)) % 2 - 0.5) + 0.03 * (((x + 2 * y) // 3) % 2 - 0.5)
    noise = Image.fromarray((rng.random((20, 20)) * 255).astype("uint8")).resize((CELL, CELL), Image.BICUBIC)
    folds = np.asarray(noise.filter(ImageFilter.GaussianBlur(6))).astype(float) / 255
    data[..., :3] *= (threads * (0.93 + 0.14 * folds))[..., None]
    return Image.fromarray(np.clip(data, 0, 255).astype("uint8"), "RGBA")


def bleed(im):
    """Az átlátszó részek kapják a szomszéd színét, hogy kicsinyítve ne legyen világos szegély."""
    data = np.asarray(im).copy()
    mask = data[..., 3] > 127
    rgb = data[..., :3].astype(float)
    for _ in range(10):
        total, weight = np.zeros_like(rgb), np.zeros(mask.shape)
        for dy, dx in ((0, 1), (1, 0), (0, -1), (-1, 0)):
            m = np.roll(mask, (dy, dx), (0, 1))
            total += np.roll(rgb, (dy, dx), (0, 1)) * m[..., None]
            weight += m
        grow = (~mask) & (weight > 0)
        rgb[grow] = total[grow] / weight[grow][:, None]
        mask = mask | grow
    data[..., :3] = rgb.astype("uint8")
    return Image.fromarray(data, "RGBA")


def main():
    sheet_ = Image.new("RGBA", (CELL * 4, CELL * 2), (0, 0, 0, 0))
    cells = [shirt((240, 232, 214, 255), (196, 176, 144, 255)), trousers(), towel(), checked(), sheet(), shirt((122, 158, 184, 255), (84, 112, 140, 255)), socks(), rope_and_peg()]
    for i, cell in enumerate(cells):
        sheet_.paste(bleed(weave(cell)), ((i % 4) * CELL, (i // 4) * CELL))
    sheet_.save(OUT)
    print(OUT.name, sheet_.size, OUT.stat().st_size // 1024, "kB")


if __name__ == "__main__":
    main()
