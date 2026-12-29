#!/usr/bin/env python3
"""Vastagabb, táblákra való mesebetű a szabad (SIL OFL) Milonga betűből: assets/fonts/EaronMese.ttf

Futtatás: python3 tools/mesebetu.py Milonga-Regular.ttf   (fonttools és shapely kell hozzá)
A vonalakat körben kihizlalja és egyesíti, így a játék 3D-s betűt is tud belőle készíteni.
"""
import sys
from pathlib import Path

from fontTools.fontBuilder import FontBuilder
from fontTools.pens.recordingPen import DecomposingRecordingPen
from fontTools.pens.ttGlyphPen import TTGlyphPen
from fontTools.ttLib import TTFont
from shapely.geometry import Polygon
from shapely.geometry.polygon import orient
from shapely.ops import unary_union

LETTERS = "aábcdeéfghiíjklmnoóöőpqrstuúüűvwxyzAÁBCDEÉFGHIÍJKLMNOÓÖŐPQRSTUÚÜŰVWXYZ0123456789 .,!?-:'’„”"
FAT = 0.021  # ennyivel vastagodik minden oldalon (em)
OUT = Path(__file__).resolve().parent.parent / "assets/fonts/EaronMese.ttf"


def outlines(glyphs, name):
    """A betű körvonalai pontsorokként, az íveket apró egyenesekre bontva."""
    pen = DecomposingRecordingPen(glyphs)
    glyphs[name].draw(pen)
    rings, ring, here = [], [], (0, 0)
    for op, args in pen.value:
        if op == "moveTo":
            ring, here = [args[0]], args[0]
        elif op == "lineTo":
            ring.append(args[0])
            here = args[0]
        elif op == "qCurveTo":
            points = list(args)
            for i, control in enumerate(points[:-1]):
                last = i == len(points) - 2
                end = points[-1] if last else ((control[0] + points[i + 1][0]) / 2, (control[1] + points[i + 1][1]) / 2)
                for k in range(1, 6):
                    t = k / 5
                    ring.append(tuple((1 - t) ** 2 * here[a] + 2 * t * (1 - t) * control[a] + t * t * end[a] for a in (0, 1)))
                here = end
        elif op == "curveTo":
            one, two, end = args
            for k in range(1, 9):
                t = k / 8
                ring.append(tuple((1 - t) ** 3 * here[a] + 3 * t * (1 - t) ** 2 * one[a] + 3 * t * t * (1 - t) * two[a] + t ** 3 * end[a] for a in (0, 1)))
            here = end
        elif op in ("closePath", "endPath") and len(ring) > 2:
            rings.append(ring)
    return rings


def solid(rings):
    """A körvonalakból kitöltött alakzat: a fordított irányúak lyukak."""
    def area(r):
        return sum(a[0] * b[1] - b[0] * a[1] for a, b in zip(r, r[1:] + r[:1])) / 2
    if not rings:
        return None
    big = max(rings, key=lambda r: abs(area(r)))
    sign = 1 if area(big) > 0 else -1
    body = unary_union([Polygon(r).buffer(0) for r in rings if area(r) * sign > 0])
    holes = [Polygon(r).buffer(0) for r in rings if area(r) * sign < 0]
    return body.difference(unary_union(holes)) if holes else body


def main():
    source = TTFont(sys.argv[1])
    em = source["head"].unitsPerEm
    glyphs, cmap, wide = source.getGlyphSet(), source.getBestCmap(), source["hmtx"]
    names, table, shapes, metrics = [".notdef"], {}, {".notdef": TTGlyphPen(None).glyph()}, {".notdef": (em // 2, 0)}
    fat = FAT * em
    for letter in LETTERS:
        if ord(letter) not in cmap:
            print("nincs benne:", letter)
            continue
        old, new = cmap[ord(letter)], f"uni{ord(letter):04X}"
        shape = solid(outlines(glyphs, old))
        pen = TTGlyphPen(None)
        if shape is not None:
            shape = shape.buffer(fat, quad_segs=4).simplify(em * 0.0016)
            for part in getattr(shape, "geoms", [shape]):
                part = orient(part, -1.0)
                for ring in [part.exterior, *part.interiors]:
                    points = [(round(x + fat), round(y)) for x, y in ring.coords[:-1]]
                    pen.moveTo(points[0])
                    for p in points[1:]:
                        pen.lineTo(p)
                    pen.closePath()
        names.append(new)
        table[ord(letter)] = new
        shapes[new] = pen.glyph()
        metrics[new] = (round(wide[old][0] + 2.2 * fat), 0)
    build = FontBuilder(em, isTTF=True)
    build.setupGlyphOrder(names)
    build.setupCharacterMap(table)
    build.setupGlyf(shapes)
    build.setupHorizontalMetrics({n: (metrics[n][0], getattr(shapes[n], "xMin", 0) or 0) for n in names})
    build.setupHorizontalHeader(ascent=source["hhea"].ascent, descent=source["hhea"].descent)
    build.setupNameTable({"familyName": "Earon Mese", "styleName": "Regular", "copyright": "Based on Milonga, Copyright (c) 2011 Pablo Impallari. Modified and renamed.", "licenseDescription": "SIL Open Font License, Version 1.1", "licenseInfoURL": "https://openfontlicense.org"})
    build.setupOS2(sTypoAscender=source["hhea"].ascent, sTypoDescender=source["hhea"].descent)
    build.setupPost()
    build.save(OUT)
    print(OUT, OUT.stat().st_size // 1024, "kB,", len(names) - 1, "betű")


if __name__ == "__main__":
    main()
