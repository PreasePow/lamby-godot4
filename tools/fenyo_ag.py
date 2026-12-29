#!/usr/bin/env python3
"""A lucfenyő ágainak rajza, tűlevelenként. Futtatás: python3 tools/fenyo_ag.py

Kimenet: assets/world/fenyo_ag.png (1024 x 1024)
  felső sor:  két ág fölülről (a tövétől jobbra a hegyéig), kétoldalt hajtásokkal
  középső sor: két ágról lelógó hajtásfüggöny
  bal alsó sarok: teli szürke folt a törzsnek
A szürke érték (0.5 = változatlan) a fa színét szorozza, ezért egy rajz minden fához jó.
"""
import math
import random
from pathlib import Path

import numpy as np
from PIL import Image, ImageDraw, ImageFilter

S = 4  # ekkorában rajzol, aztán kicsinyít
W, H = 512, 400
TWIG = (0.50, 0.40, 0.33)


class Sheet:
    def __init__(self, seed):
        self.rng = random.Random(seed)
        self.color = Image.new("RGB", (W * S, H * S), (90, 90, 90))
        self.mask = Image.new("L", (W * S, H * S), 0)
        self.pen = ImageDraw.Draw(self.color)
        self.cut = ImageDraw.Draw(self.mask)

    def line(self, a, b, wide, tone):
        rgb = tone if isinstance(tone, tuple) else (tone, tone, tone * 0.96)
        fill = tuple(max(0, min(255, int(c * 255))) for c in rgb)
        pts = [a[0] * S, a[1] * S, b[0] * S, b[1] * S]
        self.pen.line(pts, fill=fill, width=max(1, round(wide * S)))
        self.cut.line(pts, fill=255, width=max(1, round(wide * S)))

    def shoot(self, path, long, light, dense=2.5):
        """Egy hajtás a path pontjai mentén: sötét alap, aztán a tűlevelek a tövétől a hegyéig."""
        r = self.rng
        steps = []
        for (x0, y0), (x1, y1) in zip(path, path[1:]):
            d = math.hypot(x1 - x0, y1 - y0)
            a = math.atan2(y1 - y0, x1 - x0)
            for k in range(max(1, int(d / dense))):
                f = k * dense / max(d, 0.01)
                steps.append((x0 + (x1 - x0) * f, y0 + (y1 - y0) * f, a))
        needles = []
        for i, (x, y, a) in enumerate(steps):
            u = i / max(1, len(steps) - 1)
            size = long * (0.72 + 0.4 * math.sin(math.pi * min(1.0, 0.25 + u * 0.7))) * r.uniform(0.85, 1.12)
            for side in (-1, 1):
                needles.append((x, y, a + side * r.uniform(0.62, 0.98), size, u))
            if i % 2 == 0:
                needles.append((x, y, a + r.uniform(-0.45, 0.45), size * 0.8, u))
        # A csúcs legyezője.
        x, y, a = steps[-1]
        for k in range(5):
            needles.append((x, y, a + (k - 2) * 0.24, long * 0.95, 1.0))
        for x, y, a, size, u in needles:
            self.line((x - math.cos(a), y - math.sin(a)), (x + math.cos(a) * (size + 1.2), y + math.sin(a) * (size + 1.2)), 2.9, 0.17)
        for p, q in zip(path, path[1:]):
            self.line(p, q, 1.8, TWIG)
        for x, y, a, size, u in needles:
            tone = light * (0.66 + 0.42 * u) * r.uniform(0.84, 1.14)
            self.line((x, y), (x + math.cos(a) * size, y + math.sin(a) * size), 1.45, tone)

    def finish(self):
        color = np.asarray(self.color.resize((W, H), Image.BOX), float)
        alpha = np.asarray(self.mask.resize((W, H), Image.BOX), float) / 255
        # A színeket kifelé folyatja, hogy kicsinyítve se legyen idegen szegélye.
        fill = Image.fromarray(np.clip(color * alpha[..., None], 0, 255).astype("uint8"))
        soft = np.asarray(fill.filter(ImageFilter.GaussianBlur(7)), float)
        area = np.asarray(Image.fromarray((alpha * 255).astype("uint8")).filter(ImageFilter.GaussianBlur(7)), float) / 255
        near = np.where(area[..., None] > 0.004, soft / np.maximum(area[..., None], 0.004), 88)
        rgb = np.where(alpha[..., None] > 0.35, color, near)
        return np.dstack([np.clip(rgb, 0, 255), alpha * 255]).astype("uint8")


def curve(x, y, angle, long, bend, parts=7):
    points = [(x, y)]
    for i in range(parts):
        angle += bend / parts
        x += math.cos(angle) * long / parts
        y += math.sin(angle) * long / parts
        points.append((x, y))
    return points


def spray(seed):
    """Ág fölülről: a gerincből kétoldalt előrefelé álló hajtások, rajtuk kisebbek."""
    s = Sheet(seed)
    r = s.rng
    middle = H / 2
    stem = [(4 + i * 48.5, middle + math.sin(i * 0.8 + seed) * 5) for i in range(11)]

    def at(u):
        f = u * (len(stem) - 1)
        i = min(int(f), len(stem) - 2)
        return tuple(stem[i][k] + (stem[i + 1][k] - stem[i][k]) * (f - i) for k in (0, 1))

    twigs = []
    count = 13
    for i in range(count):
        for side in (-1, 1):
            u = 0.05 + 0.87 * (i + (0.5 if side > 0 else 0.0)) / count
            shape = (0.42 + 0.58 * min(1.0, u / 0.34)) * (1.0 - 0.84 * max(0.0, (u - 0.34) / 0.66) ** 1.15)
            long = 236 * shape * r.uniform(0.84, 1.08)
            x, y = at(u)
            twigs.append((abs(u - 1.0), curve(x, y, side * (1.06 - 0.34 * u), long, -side * 0.3), long, side))
    # A tövénél lévők vannak alul.
    twigs.sort(key=lambda t: -t[0])
    for _, path, long, side in twigs:
        for k in range(1, 6):
            if long < 60 or k * 34 > long * 0.8:
                break
            x, y = path[k * 7 // 6]
            a = math.atan2(path[k + 1][1] - y, path[k + 1][0] - x)
            for way in (-1, 1):
                s.shoot(curve(x, y, a + way * 0.72, long * (0.33 - 0.042 * k) * r.uniform(0.8, 1.15), -way * 0.3, 4), 11, 0.52)
        s.shoot(path, 13, 0.62)
    s.shoot([at(0.02 + 0.098 * i) for i in range(11)], 13, 0.64)
    return s.finish()


def curtain(seed):
    """Az ágról lelógó hajtások: elöl világosabbak, mögöttük egy sötétebb réteg."""
    s = Sheet(seed)
    r = s.rng
    for layer, light, many in ((0, 0.37, 19), (1, 0.55, 18)):
        for i in range(many):
            u = (i + r.uniform(0.2, 0.8)) / many
            shape = (0.55 + 0.45 * min(1.0, u / 0.3)) * (1.0 - 0.66 * max(0.0, (u - 0.45) / 0.55) ** 1.3)
            long = (372 if layer == 0 else 330) * shape * r.uniform(0.55, 1.0)
            path = curve(8 + u * 494, 6, math.pi / 2 - r.uniform(-0.05, 0.3), long, r.uniform(0.0, 0.22))
            for k in range(1, 6):
                if k * 40 > long * 0.84:
                    break
                x, y = path[k]
                a = math.atan2(path[k + 1][1] - y, path[k + 1][0] - x)
                way = 1 if (k + i) % 2 else -1
                s.shoot(curve(x, y, a + way * 0.55, long * r.uniform(0.16, 0.26), -way * 0.4, 4), 10.5, light * 0.94)
            s.shoot(path, 12.5, light)
    s.shoot([(4 + i * 50, 7 + math.sin(i * 1.3) * 2) for i in range(11)], 10, 0.42)
    return s.finish()


def main():
    page = np.zeros((1024, 1024, 4), "uint8")
    page[..., :3] = 88
    for i in range(2):
        page[0:H, i * W:(i + 1) * W] = spray(3 + i)
        page[H + 32:2 * H + 32, i * W:(i + 1) * W] = curtain(11 + i)
    page[896:1024, 0:128] = (128, 128, 128, 255)
    path = Path(__file__).resolve().parent.parent / "assets/world/fenyo_ag.png"
    path.parent.mkdir(parents=True, exist_ok=True)
    Image.fromarray(page, "RGBA").save(path)
    print(path, path.stat().st_size // 1024, "kB")


if __name__ == "__main__":
    main()
